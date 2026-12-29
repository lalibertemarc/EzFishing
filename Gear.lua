-- Gear and comfort: fishing sound preset, auto-loot, lures, fishing food, pole swap.
local _, ns = ...

local Gear = {}
ns.Gear = Gear

---------------------------------------------------------------------------
-- Auto-loot lives for the whole fishing session. The sound preset only while you're actually
-- fishing: it goes back as soon as you move off, or db.soundGrace seconds after the last cast
-- ended (the grace covers loot + recast, so the music doesn't restart between casts).
---------------------------------------------------------------------------
local LOOT_CVARS = { autoLootDefault = 1 }
local soundOn = false
local soundGen = 0 -- bumped on every change, so a stale grace timer does nothing

-- Switched at once. Music and ambience (ns.FADED_SOUND) fade instead, under their own tag.
local function SoundCVars()
    local v = {
        Sound_EnableAllSound = 1,
        Sound_EnableSFX = 1,
        Sound_SFXVolume = 1,
        Sound_EnablePetSounds = 0,
    }
    if ns.db.backgroundSound then v.Sound_EnableSoundWhenGameIsInBG = 1 end
    if ns.db.masterBoost then v.Sound_MasterVolume = ns.db.masterVolume end
    return v
end

---------------------------------------------------------------------------
-- Music fade. Fading out lowers the volume to silence, then switches the channel off and puts
-- your volume back behind the switch; fading in switches it on at silence and raises it to your
-- volume. A new fade starts from wherever the last one stopped. Your values stay in the "music"
-- backup until a fade-in ends, so a /reload halfway through restores them at login.
---------------------------------------------------------------------------
local FADED_NAMES = {}
for _, ch in ipairs(ns.FADED_SOUND) do
    FADED_NAMES[#FADED_NAMES + 1] = ch.vol
    FADED_NAMES[#FADED_NAMES + 1] = ch.on
end

local fader = CreateFrame("Frame")
local fade -- { steps = { { cvar, from, to } }, done = function, elapsed, wait }

local function Volume(name) return tonumber(C_CVar.GetCVar(name)) or 0 end

local function StopFade()
    fader:SetScript("OnUpdate", nil)
    fade = nil
end

-- Smoothstep: starts and ends gently, so neither end of the fade has an audible corner.
local function Ease(x) return x * x * (3 - 2 * x) end

local function OnFadeUpdate(_, elapsed)
    fade.elapsed = fade.elapsed + elapsed
    if fade.elapsed >= ns.db.soundFade then
        local done = fade.done
        StopFade()
        return done()
    end
    fade.wait = fade.wait - elapsed
    if fade.wait > 0 then return end
    fade.wait = ns.SOUND_FADE_STEP
    local k = Ease(fade.elapsed / ns.db.soundFade)
    for _, step in ipairs(fade.steps) do
        ns.CVars.Set(step[1], format("%.3f", step[2] + (step[3] - step[2]) * k))
    end
end

-- `target(ch)` gives the volume a channel ends at (0 = silent). Channels already there skip
-- the fade; `done` runs at the end, at once when nothing needs fading.
local function Fade(target, done)
    StopFade()
    local steps = {}
    for _, ch in ipairs(ns.FADED_SOUND) do
        if C_CVar.GetCVar(ch.vol) ~= nil and C_CVar.GetCVar(ch.on) ~= nil then
            local from = C_CVar.GetCVar(ch.on) == "1" and Volume(ch.vol) or 0
            local to = target(ch)
            if from ~= to then
                if from == 0 then -- off: switch it on at silence first
                    ns.CVars.Set(ch.vol, 0)
                    ns.CVars.Set(ch.on, 1)
                end
                steps[#steps + 1] = { ch.vol, from, to }
            end
        end
    end
    if #steps == 0 or (ns.db.soundFade or 0) <= 0 then return done() end
    fade = { steps = steps, done = done, elapsed = 0, wait = 0 }
    fader:SetScript("OnUpdate", OnFadeUpdate)
end

local function MusicOut()
    local saved = ns.CVars.Save("music", FADED_NAMES)
    local function Off()
        for _, ch in ipairs(ns.FADED_SOUND) do
            if saved[ch.on] ~= nil then
                ns.CVars.Set(ch.on, 0)
                if saved[ch.vol] ~= nil then ns.CVars.Set(ch.vol, saved[ch.vol]) end
            end
        end
    end
    -- With all sound off you heard no music before, and the preset is about to switch sound on:
    -- fading would play it. Switch it off at once instead. (Called with "sound" popped, so this
    -- is your own setting.)
    if C_CVar.GetCVar("Sound_EnableAllSound") == "0" then
        StopFade()
        return Off()
    end
    Fade(function() return 0 end, Off)
end

local function MusicIn()
    local saved = ns.CVars.Saved("music")
    if not saved then return StopFade() end
    -- Pop at the end sets the saved values exactly, so a volume you moved meanwhile is kept.
    Fade(function(ch)
        return saved[ch.on] == "1" and (tonumber(saved[ch.vol]) or 0) or 0
    end, function() ns.CVars.Pop("music") end)
end

local function ApplySound()
    soundGen = soundGen + 1
    ns.SetEvent("PLAYER_STARTED_MOVING", soundOn)
    local want = soundOn and ns.active and ns.db.soundPreset
    ns.CVars.Pop("sound")
    if want then
        MusicOut()
        ns.CVars.Push("sound", SoundCVars())
    else
        MusicIn()
    end
end

ns.On("PLAYER_LOGOUT", StopFade)

local function SoundOff()
    if not soundOn then return end
    soundOn = false
    ApplySound()
end

-- Re-applies the session CVars from current settings (also called when settings change).
function Gear.ApplySession()
    ns.CVars.Pop("loot")
    if not ns.active then soundOn = false end
    ApplySound()
    if ns.active and ns.db.autoLoot then ns.CVars.Push("loot", LOOT_CVARS) end
end

ns.On("EZF_MODE_START", Gear.ApplySession)
ns.On("EZF_MODE_END", Gear.ApplySession)

ns.On("EZF_CAST_START", function()
    if soundOn then
        soundGen = soundGen + 1 -- cancels the grace timer
    else
        soundOn = true
        ApplySound()
    end
end)

ns.On("EZF_CAST_STOP", function()
    if not soundOn then return end
    if IsPlayerMoving() or ns.db.soundGrace <= 0 then return SoundOff() end
    soundGen = soundGen + 1
    local gen = soundGen
    C_Timer.After(ns.db.soundGrace, function()
        if gen == soundGen and not ns.IsFishing() then SoundOff() end
    end)
end)

-- Walking off is the clearest "done fishing": sound back at once.
ns.On("PLAYER_STARTED_MOVING", function()
    if soundOn and not ns.IsFishing() then SoundOff() end
end, true)

---------------------------------------------------------------------------
-- Lures, fishing food and poles
---------------------------------------------------------------------------
local bestPole, poleDirty = nil, true

-- Returns the best usable lure entry from ns.LURES.
function Gear.BestLure()
    local rank = ns.FishingSkill()
    for _, lure in ipairs(ns.LURES) do
        if (not rank or rank >= lure.req) and ns.ItemCount(lure.id) > 0 then return lure end
    end
end

function Gear.BestFood()
    local level = UnitLevel("player")
    for _, food in ipairs(ns.FOODS) do
        if level >= food.level and ns.ItemCount(food.id) > 0 then return food end
    end
end

-- Returns the itemID of the best fishing pole in the bags.
function Gear.BestPole()
    if poleDirty then
        poleDirty = false
        local bestBonus
        bestPole = nil
        for bag = 0, NUM_BAG_SLOTS do
            for slot = 1, C_Container.GetContainerNumSlots(bag) do
                local id = C_Container.GetContainerItemID(bag, slot)
                if id and ns.IsPole(id) then
                    local bonus = ns.POLE_BONUS[id] or 0
                    if not bestPole or bonus > bestBonus then bestPole, bestBonus = id, bonus end
                end
            end
        end
    end
    return bestPole
end

function Gear.LureMacro()
    local lure = Gear.BestLure()
    if not lure then return nil end
    lure.macro = lure.macro or format("/use item:%d\n/use %d", lure.id, INVSLOT_MAINHAND)
    return lure.macro
end

function Gear.FoodMacro()
    local food = Gear.BestFood()
    if not food then return nil end
    food.macro = food.macro or format("/use item:%d", food.id)
    return food.macro
end

---------------------------------------------------------------------------
-- Lure and food buttons and expiry warnings
---------------------------------------------------------------------------
local function SetMacro(btn, macro)
    if btn:GetAttribute("macrotext") == macro then return end
    btn:SetAttribute("type", macro and "macro" or nil)
    btn:SetAttribute("macrotext", macro)
end

local lureBtn = CreateFrame("Button", "EzFishingLureButton", UIParent, "SecureActionButtonTemplate")
lureBtn:RegisterForClicks("AnyUp", "AnyDown")
lureBtn:SetScript("PreClick", function(self)
    if not InCombatLockdown() then SetMacro(self, Gear.LureMacro()) end
end)
Gear.lureButton = lureBtn

local foodBtn = CreateFrame("Button", "EzFishingFoodButton", UIParent, "SecureActionButtonTemplate")
foodBtn:RegisterForClicks("AnyUp", "AnyDown")
foodBtn:SetScript("PreClick", function(self)
    if not InCombatLockdown() then SetMacro(self, Gear.FoodMacro()) end
end)
Gear.foodButton = foodBtn

-- Warn once when the lure or food buff runs out mid-session.
local hadLure, hadFood = false, false

ns.On("EZF_MODE_START", function()
    local hasPole = ns.PoleEquipped()
    hadLure = hasPole and ns.LureTimeLeft() ~= nil
    hadFood = hasPole and ns.FoodTimeLeft() ~= nil
end)

ns.On("EZF_MODE_END", function()
    hadLure, hadFood = false, false
end)

ns.On("EZF_TICK", function()
    if not ns.active or not ns.PoleEquipped() then
        hadLure, hadFood = false, false
        return
    end
    local left = ns.LureTimeLeft()
    if hadLure and not left and ns.db.lureWarning then
        ns.Print(ns.COLOR.bad .. "Lure expired.|r")
        PlaySound(SOUNDKIT.RAID_WARNING)
        ns.Fire("EZF_LURE_EXPIRED")
    end
    hadLure = left ~= nil

    local food = ns.FoodTimeLeft()
    if hadFood and not food and ns.db.foodWarning then
        ns.Print(ns.COLOR.bad .. "Food buff expired.|r")
        PlaySound(SOUNDKIT.RAID_WARNING)
        ns.Fire("EZF_FOOD_EXPIRED")
    end
    hadFood = food ~= nil
end)

---------------------------------------------------------------------------
-- Pole swap (Forever keeps the pole in the main hand). Forever blocks EquipItemByName from addon
-- code, even from a key binding, so the swap is a secure macro button running /equipslot: the HUD's
-- pole icon, the "Swap pole / weapons" key (override-clicked onto it) and /click EzFishingPoleButton.
-- While a pole is equipped, the weapon-swap and lure macros are kept ready out of combat so both
-- buttons work in combat.
---------------------------------------------------------------------------
local poleBtn = CreateFrame("Button", "EzFishingPoleButton", UIParent, "SecureActionButtonTemplate")
poleBtn:RegisterForClicks("AnyUp", "AnyDown")
Gear.poleButton = poleBtn

-- Item ID, enchant, gems and suffix from a link: what stays the same for one weapon. The rest
-- changes on its own (the 9th field is your level, the 10th your spec; the name is empty when the
-- item wasn't cached yet), so a link saved before a level-up or relog never equals the bag's.
local function ItemKey(link)
    local s = link and link:match("item:([%-%d:]+)")
    if not s then return nil end
    local fields, n = {}, 0
    for f in (s .. ":"):gmatch("([^:]*):") do
        if n == 7 then break end
        n = n + 1
        fields[n] = f
    end
    return table.concat(fields, ":", 1, n)
end

-- Where a saved weapon is: "bag slot" of the same weapon (ItemKey), else of any copy of its item ID
-- (skip = a spot already taken by the main hand), else its item ID.
-- /equipslot turns "bag slot" back into the item's link and equips by link (SecureCmdItemParse +
-- C_Item.EquipItemByName), so with two copies of one weapon it grabs the copy just put in the
-- main hand and moves it; the identical off hand goes on with /use on its exact bag slot instead.
local function ItemArg(link, skip)
    local key, id = ItemKey(link), link:match("item:(%d+)")
    local anyCopy
    for bag = 0, NUM_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local where = bag .. " " .. slot
            local bagLink = where ~= skip and C_Container.GetContainerItemLink(bag, slot)
            if bagLink then
                if ItemKey(bagLink) == key then return where end
                if not anyCopy and bagLink:match("item:(%d+)") == id then anyCopy = where end
            end
        end
    end
    return anyCopy or (id and "item:" .. id)
end

function Gear.PoleMacro()
    local pole = Gear.BestPole()
    return pole and format("/equipslot %d item:%d", INVSLOT_MAINHAND, pole)
end

-- Two links of one item ID (enchants may differ: equipping by link could still pick the wrong one).
function Gear.SameItem(a, b)
    local idA, idB = a:match("item:(%d+)"), b:match("item:(%d+)")
    return idA ~= nil and idA == idB
end

-- Both weapons in one press, main hand first, so the two-handed pole is off before the off hand goes on.
function Gear.WeaponsMacro()
    local w = ns.char.weapons
    if not w then return nil end
    local lines = {}
    local main = w.main and ItemArg(w.main)
    if main then lines[#lines + 1] = format("/equipslot %d %s", INVSLOT_MAINHAND, main) end
    local off = w.off and ItemArg(w.off, main)
    if off then
        -- Same weapon in both hands: /use equips that exact copy, and a one-hander goes to the
        -- off hand, which is empty once the main hand is on (the pole is two-handed).
        local inBags = main and main:find(" ", 1, true) and off:find(" ", 1, true)
        if inBags and Gear.SameItem(w.main, w.off) then
            lines[#lines + 1] = "/use " .. off
        else
            lines[#lines + 1] = format("/equipslot %d %s", INVSLOT_OFFHAND, off)
        end
    end
    return lines[1] and table.concat(lines, "\n")
end

-- Remembers the weapons in hand (never the pole). Empty hands keep the last weapons saved, so
-- taking a weapon off before putting the pole on still swaps back to it.
function Gear.SaveWeapons()
    if ns.PoleEquipped() then return end
    local main = GetInventoryItemLink("player", INVSLOT_MAINHAND)
    local off = GetInventoryItemLink("player", INVSLOT_OFFHAND)
    if not main and not off then return end
    ns.char.weapons = { main = main, off = off }
end

local function SyncLureButton()
    SetMacro(lureBtn, ns.PoleEquipped() and Gear.LureMacro() or nil)
end

local function SyncHeldPoleButtons()
    local hasPole = ns.PoleEquipped()
    SetMacro(lureBtn, hasPole and Gear.LureMacro() or nil)
    SetMacro(poleBtn, hasPole and Gear.WeaponsMacro() or nil)
end

local function OnEquippedWeaponsChanged()
    poleDirty = true
    Gear.SaveWeapons()
    ns.OutOfCombat(SyncHeldPoleButtons)
    ns.Fire("EZF_GEAR_CHANGED")
end

-- The weapons in hand are remembered on every change while no pole is equipped (and kept after
-- swapping back), so the swap back also works when the pole was put on by hand from the bags.
ns.On("PLAYER_LOGIN", OnEquippedWeaponsChanged)
ns.On("PLAYER_EQUIPMENT_CHANGED", function(slot)
    if slot == INVSLOT_MAINHAND or slot == INVSLOT_OFFHAND then OnEquippedWeaponsChanged() end
end)
ns.On("BAG_UPDATE_DELAYED", function()
    poleDirty = true
    if ns.PoleEquipped() then ns.OutOfCombat(SyncHeldPoleButtons) end
    ns.Fire("EZF_BAGS_CHANGED")
end)
ns.On("EZF_SKILL_CHANGED", function()
    if ns.PoleEquipped() then ns.OutOfCombat(SyncLureButton) end
end)

-- PreClick runs for both halves of a click; act once.
local lastPress = 0
poleBtn:SetScript("PreClick", function(self)
    local now = GetTime()
    if now - lastPress < 0.5 then return end
    lastPress = now
    local hasPole = ns.PoleEquipped()
    if hasPole then
        if not ns.char.weapons then ns.Print("No saved weapons to swap back to.") end
    elseif Gear.BestPole() then
        Gear.SaveWeapons()
    else
        ns.Print("No fishing pole in your bags.")
    end
    if not InCombatLockdown() then
        local macro
        if hasPole then macro = Gear.WeaponsMacro() else macro = Gear.PoleMacro() end
        SetMacro(self, macro)
    end
end)

-- Keys bound to "Swap pole / weapons" click the button instead of running the binding's Lua.
-- Override bindings are protected in combat; only reapplied when the keys change, since setting
-- them fires UPDATE_BINDINGS again.
local boundKeys = ""
local function BindPoleKeys()
    local keys = { GetBindingKey("EZFISHING_POLE") }
    local list = table.concat(keys, " ")
    if list == boundKeys then return end
    boundKeys = list
    ClearOverrideBindings(poleBtn)
    for _, key in ipairs(keys) do SetOverrideBindingClick(poleBtn, false, key, poleBtn:GetName()) end
end

ns.On("EZF_READY", function() ns.OutOfCombat(BindPoleKeys) end)
ns.On("UPDATE_BINDINGS", function() ns.OutOfCombat(BindPoleKeys) end)

local function KeyText()
    local key = GetBindingKey("EZFISHING_POLE")
    return key and (ns.COLOR.accent .. GetBindingText(key) .. "|r") or "the HUD's pole button"
end

-- Addon code can't swap gear, so /ezf pole (and the binding, before its key is set up) only explains.
function Gear.SwapHint()
    ns.Print(format("Swap with %s, or %s/click EzFishingPoleButton|r (works in macros).", KeyText(), ns.COLOR.accent))
end

-- Global for the key binding in Bindings.xml.
EzFishing_TogglePole = Gear.SwapHint

local function Remind(text)
    if ns.PoleEquipped() and ns.char.weapons then ns.Print(format(text, KeyText())) end
end

ns.On("PLAYER_REGEN_DISABLED", function()
    if ns.db.swapBackCombat then Remind(ns.COLOR.bad .. "Still holding the pole.|r Press %s for your weapons.") end
end)

ns.On("EZF_MODE_END", function(reason)
    if reason == "idle" and ns.db.swapBackOnEnd then Remind("Done fishing? Press %s for your weapons.") end
end)
