-- EzFishing: one-key fishing helper for WoW Forever.
-- Forever runs the modern (Midnight 12.x) API with classic content, so this targets C_* namespaces.
local addonName, ns = ...

local COLOR = ns.COLOR

---------------------------------------------------------------------------
-- Events: ns.On(event, fn) for game events and internal "EZF_*" messages
---------------------------------------------------------------------------
local handlers = {}
local ev = CreateFrame("Frame")

function ns.On(event, fn, manual)
    local list = handlers[event]
    if not list then
        list = {}
        handlers[event] = list
        if not manual and not event:find("^EZF_") then ev:RegisterEvent(event) end
    end
    list[#list + 1] = fn
end

function ns.OnPlayer(event, fn)
    local list = handlers[event]
    if not list then
        list = {}
        handlers[event] = list
        ev:RegisterUnitEvent(event, "player")
    end
    list[#list + 1] = fn
end

function ns.SetEvent(event, active)
    if active then ev:RegisterEvent(event) else ev:UnregisterEvent(event) end
end

function ns.Fire(event, ...)
    local list = handlers[event]
    if not list then return end
    for i = 1, #list do list[i](...) end
end

ev:SetScript("OnEvent", function(_, event, ...) ns.Fire(event, ...) end)

-- Runs fn now, or once when combat ends if secure frames and bindings are locked.
local afterCombat = {}
function ns.OutOfCombat(fn)
    if InCombatLockdown() then
        afterCombat[fn] = true
    else
        fn()
    end
end

ns.On("PLAYER_REGEN_ENABLED", function()
    for fn in pairs(afterCombat) do
        afterCombat[fn] = nil
        fn()
    end
end)

---------------------------------------------------------------------------
-- API compat: prefer C_* namespaces, fall back to old globals
---------------------------------------------------------------------------
-- Forever can hand addons "secret" values in restricted situations (combat, instances).
local issecret = issecretvalue or function() return false end
ns.issecret = issecret

function ns.SpellName(id)
    if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
    return GetSpellInfo and (GetSpellInfo(id))
end

function ns.ItemCount(id)
    if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(id) end
    return GetItemCount(id)
end

function ns.ItemIcon(item)
    if C_Item and C_Item.GetItemIconByID then return C_Item.GetItemIconByID(item) end
    return GetItemIcon and GetItemIcon(item)
end

local function ReadLure()
    if C_PaperDollInfo and C_PaperDollInfo.GetTemporaryEnchantmentInfo then
        local info = C_PaperDollInfo.GetTemporaryEnchantmentInfo(INVSLOT_MAINHAND)
        if info and not issecret(info) and info.remainingTimeMs then return info.remainingTimeMs / 1000 end
        return nil
    end
    if GetWeaponEnchantInfo then
        local has, ms = GetWeaponEnchantInfo()
        if has and ms then return ms / 1000 end
    end
end

local function ReadFood()
    local aura = C_UnitAuras.GetPlayerAuraBySpellID(ns.FOOD_BUFF)
    if issecret(aura) then return false end
    if not aura then return true, nil end
    local exp = aura.expirationTime
    if issecret(exp) then return false end
    return true, exp and exp > 0 and exp or nil
end

local function ReadSkill()
    if C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID then
        local ok, info = pcall(C_SkillInfo.GetSkillLineInfoByID, ns.FISHING_SKILL_LINE)
        if ok and type(info) == "table" and (info.maxRank or 0) > 0 then
            return info.rank, info.maxRank, info.modifier or 0
        end
    end
    if GetProfessions then
        local fish = select(4, GetProfessions())
        if fish then
            local _, _, rank, maxRank, _, _, _, modifier = GetProfessionInfo(fish)
            return rank, maxRank, modifier or 0
        end
    end
end

---------------------------------------------------------------------------
-- Cached lure, food and skill: those APIs build a new table per call, so read them on events only
---------------------------------------------------------------------------
local LURE_RESYNC = 10 -- re-read now and then in case an event was missed
local lureExpires, lureReadAt = nil, -math.huge

-- Seconds left on the lure applied to the pole (main hand), or nil.
function ns.LureTimeLeft()
    local now = GetTime()
    if now - lureReadAt > LURE_RESYNC then
        local left = ReadLure()
        lureExpires, lureReadAt = left and now + left, now
    end
    local left = lureExpires and lureExpires - now
    return left and left > 0 and left or nil
end

local foodExpires, foodWatching, inCombat = nil, false, false

function ns.FoodTimeLeft()
    local left = foodExpires and foodExpires - GetTime()
    return left and left > 0 and left or nil
end

local skillRank, skillMax, skillMod

-- Returns rank, maxRank, modifier (pole + lure + food bonus) or nil if Fishing isn't learned.
function ns.FishingSkill()
    return skillRank, skillMax, skillMod
end

local function RefreshSkill()
    local rank, maxRank, mod = ReadSkill()
    if rank == skillRank and maxRank == skillMax and mod == skillMod then return end
    skillRank, skillMax, skillMod = rank, maxRank, mod
    ns.Fire("EZF_SKILL_CHANGED")
end

local function RefreshFood()
    local ok, nextExp = ReadFood()
    if not ok or nextExp == foodExpires then return end
    foodExpires = nextExp
    RefreshSkill()
    ns.Fire("EZF_FOOD_CHANGED")
end

local function InvalidateLure() lureReadAt = -math.huge end

local function OnGearChanged()
    InvalidateLure()
    RefreshSkill()
end

local playerAuraFrame = CreateFrame("Frame")
playerAuraFrame:SetScript("OnEvent", RefreshFood)

-- Watch player auras only when fishing or showing the HUD, and pause in combat (can't eat anyway).
function ns.SyncFoodWatch()
    local want = not inCombat
        and (ns.active or ns.PoleEquipped() or (ns.db and ns.db.hudMode == ns.HUD_ALWAYS))
    if not want and not inCombat then foodExpires = nil end
    if want == foodWatching then return end
    foodWatching = want
    if want then
        playerAuraFrame:RegisterUnitEvent("UNIT_AURA", "player")
        RefreshFood()
    else
        playerAuraFrame:UnregisterEvent("UNIT_AURA")
    end
end

ns.On("PLAYER_LOGIN", RefreshSkill)
ns.On("PLAYER_LOGIN", function()
    inCombat = InCombatLockdown()
    ns.SyncFoodWatch()
end)
ns.On("PLAYER_ENTERING_WORLD", function()
    if foodWatching then RefreshFood() end
end)
ns.On("PLAYER_REGEN_DISABLED", function()
    inCombat = true
    ns.SyncFoodWatch()
end)
ns.On("PLAYER_REGEN_ENABLED", function()
    inCombat = false
    ns.SyncFoodWatch()
end)
ns.On("EZF_MODE_START", ns.SyncFoodWatch)
ns.On("EZF_MODE_END", ns.SyncFoodWatch)
ns.On("SKILL_LINES_CHANGED", RefreshSkill)
ns.On("PLAYER_EQUIPMENT_CHANGED", function(slot)
    OnGearChanged()
    if slot == INVSLOT_MAINHAND then ns.SyncFoodWatch() end
end)
ns.On("WEAPON_ENCHANT_CHANGED", OnGearChanged)
ns.OnPlayer("UNIT_INVENTORY_CHANGED", InvalidateLure)

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
function ns.IsPole(item)
    if not item then return false end
    local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(item)
    return classID == Enum.ItemClass.Weapon and subclassID == Enum.ItemWeaponSubclass.Fishingpole
end

function ns.PoleEquipped()
    return ns.IsPole(GetInventoryItemID("player", INVSLOT_MAINHAND))
end

local function IsFishingSpell(spellID)
    return spellID ~= nil and not issecret(spellID) and ns.FISHING_SPELLS[spellID] == true
end

-- Fishing channel info: startSeconds, endSeconds (nil when not fishing).
function ns.FishingChannel()
    local _, _, _, startMs, endMs, _, _, spellID = UnitChannelInfo("player")
    if IsFishingSpell(spellID) then return startMs / 1000, endMs / 1000 end
end

function ns.IsFishing()
    return ns.FishingChannel() ~= nil
end

function ns.ZoneName()
    return GetRealZoneText() or ""
end

local function Readable(v)
    if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
    return v
end

-- Skill needed where you are (subzone, dungeon, then zone), plus the place's name (in the client's
-- language). Data.lua keys everything by ID, so any language works.
function ns.ZoneRequirement()
    local sub = Readable(GetSubZoneText())
    if sub and sub ~= "" and C_Map and C_Map.GetAreaInfo then
        for areaID, req in pairs(ns.SUBZONE_SKILL) do
            if C_Map.GetAreaInfo(areaID) == sub then return req, sub end
        end
    end
    local inInstance = IsInInstance()
    if inInstance then
        local name, _, _, _, _, _, _, instanceID = GetInstanceInfo()
        local req = ns.INSTANCE_SKILL[Readable(instanceID) or -1]
        if req then return req, Readable(name) or ns.ZoneName() end
    end
    local mapID = C_Map and C_Map.GetBestMapForUnit and Readable(C_Map.GetBestMapForUnit("player"))
    local hops = 0
    while mapID and hops < 10 do
        local info = C_Map.GetMapInfo(mapID)
        local req = ns.ZONE_SKILL[mapID]
        if req then return req, info and Readable(info.name) or ns.ZoneName() end
        mapID, hops = info and Readable(info.parentMapID), hops + 1
    end
end

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage(COLOR.accent .. "EzFishing|r: " .. msg)
end

function ns.FormatTime(sec)
    sec = floor(sec + 0.5)
    if sec >= 3600 then return format("%dh%02d", floor(sec / 3600), floor(sec % 3600 / 60)) end
    return format("%d:%02d", floor(sec / 60), sec % 60)
end

---------------------------------------------------------------------------
-- Saved variables and key binding labels
---------------------------------------------------------------------------
for _, binding in ipairs(ns.BINDINGS) do
    _G["BINDING_NAME_" .. binding.action] = binding.label
end

ns.On("ADDON_LOADED", function(name)
    if name ~= addonName then return end
    EzFishingDB = EzFishingDB or {}
    for k, v in pairs(ns.DEFAULTS) do
        if EzFishingDB[k] == nil then EzFishingDB[k] = v end
    end
    EzFishingDB.cvarBackup = EzFishingDB.cvarBackup or {}

    EzFishingCharDB = EzFishingCharDB or {}
    local c = EzFishingCharDB
    c.items = c.items or {}   -- itemID -> count, all time
    c.zones = c.zones or {}   -- zone -> { catches, escapes }
    c.casts = c.casts or 0
    c.catches = c.catches or 0

    ns.db, ns.char = EzFishingDB, EzFishingCharDB
    ns.Fire("EZF_READY")
end)

---------------------------------------------------------------------------
-- Fishing mode: starts on the first cast, ends after idle timeout, combat,
-- or when the pole comes off. Sound preset and auto-loot live for its duration.
---------------------------------------------------------------------------
ns.active = false
local lastActivity = 0
local ticker

local function OnTick()
    if ns.active and not ns.IsFishing() and GetTime() - lastActivity > ns.db.idleTimeout then
        ns.StopMode("idle")
    end
    if ticker then ns.Fire("EZF_TICK") end
end

function ns.SyncTick()
    local want = ns.db ~= nil and (ns.active or (ns.HUD and ns.HUD.IsShown()))
    if want and not ticker then
        ticker = C_Timer.NewTicker(1, OnTick)
    elseif not want and ticker then
        ticker:Cancel()
        ticker = nil
    end
end

function ns.StopMode(reason)
    if not ns.active then return end
    ns.active = false
    ns.Fire("EZF_MODE_END", reason)
    ns.SyncTick()
end

ns.OnPlayer("UNIT_SPELLCAST_CHANNEL_START", function(_, _, spellID)
    if not IsFishingSpell(spellID) then return end
    lastActivity = GetTime()
    if not ns.active then
        ns.active = true
        ns.SyncTick()
        ns.Fire("EZF_MODE_START")
    end
    ns.Fire("EZF_CAST_START")
end)

ns.OnPlayer("UNIT_SPELLCAST_CHANNEL_STOP", function(_, _, spellID)
    if not IsFishingSpell(spellID) then return end
    lastActivity = GetTime()
    ns.Fire("EZF_CAST_STOP")
end)

ns.On("PLAYER_REGEN_DISABLED", function() ns.StopMode("combat") end)

ns.On("PLAYER_EQUIPMENT_CHANGED", function(slot)
    if slot == INVSLOT_MAINHAND and not ns.PoleEquipped() then ns.StopMode("unequip") end
end)

ns.On("EZF_READY", ns.SyncTick)

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------
local HELP = {
    "/ezf config - open settings",
    "/ezf show | hide | auto - HUD always shown, hidden, or only while fishing",
    "/ezf lock | unlock - lock HUD position (shift-drag always moves)",
    "/ezf reset - reset HUD position",
    "/ezf pole - swap fishing pole / weapons",
    "/ezf stats - print catch stats",
    "/ezf clear - clear this character's catch stats",
    "/ezf zone - show the zone name and skill requirement used",
    "/ezf debug - show interact settings and what the interact key would hit",
}

local function SetHudMode(mode, text)
    ns.db.hudMode = mode
    ns.SyncFoodWatch()
    ns.HUD.Refresh()
    ns.Print(text)
end

local function SetLocked(locked, text)
    ns.db.locked = locked
    ns.Print(text)
end

local COMMANDS = {
    config = function() Settings.OpenToCategory(ns.settingsCategory:GetID()) end,
    show   = function() SetHudMode(ns.HUD_ALWAYS, "HUD always shown.") end,
    hide   = function() SetHudMode(ns.HUD_NEVER, "HUD hidden.") end,
    auto   = function() SetHudMode(ns.HUD_AUTO, "HUD shown while fishing or holding a pole.") end,
    lock   = function() SetLocked(true, "Locked.") end,
    unlock = function() SetLocked(false, "Unlocked.") end,
    reset  = function()
        ns.db.pos = nil
        ns.HUD.ApplyPosition()
        ns.Print("Position reset.")
    end,
    pole   = function() ns.Gear.SwapHint() end,
    stats  = function() ns.Stats.PrintSummary() end,
    clear  = function()
        ns.Stats.Clear()
        ns.Print("Catch stats cleared.")
    end,
    zone   = function()
        local req, where = ns.ZoneRequirement()
        local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
        ns.Print(format("Zone: %s (map %s), subzone: %s -> %s", ns.ZoneName(), tostring(mapID), GetSubZoneText() or "",
            req and format("needs %d (%s)", req, where) or "no data"))
    end,
    debug  = function()
        for _, cvar in ipairs({ "SoftTargetInteract", "SoftTargetInteractArc", "SoftTargetInteractRange" }) do
            ns.Print(format("%s = %s", cvar, tostring(C_CVar.GetCVar(cvar))))
        end
        ns.Print(format("Fishing: %s, soft target: %s, target: %s", tostring(ns.IsFishing()),
            tostring(UnitName("softinteract") or "none"), tostring(UnitName("target") or "none")))
    end,
}

SLASH_EZFISHING1 = "/ezf"
SLASH_EZFISHING2 = "/ezfishing"
SlashCmdList.EZFISHING = function(msg)
    local fn = COMMANDS[msg:match("^(%S*)"):lower()]
    if fn then
        fn()
    else
        for _, line in ipairs(HELP) do ns.Print(line) end
    end
end
