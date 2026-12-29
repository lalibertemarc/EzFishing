-- Catch log: what you caught, where, how fast and what it's worth, plus fishing skill-ups.
local _, ns = ...

local Stats = {}
ns.Stats = Stats

-- This login only.
local session = { casts = 0, catches = 0, escapes = 0, items = {}, fishTime = 0 }
Stats.session = session

local castStart, castLooted, modeStart
local lastRank
local auctionatorAPI
local cachedValue, valueDirty = 0, true

local function ZoneEntry()
    local zone = ns.ZoneName()
    local z = ns.char.zones[zone]
    if not z then
        z = { catches = 0, escapes = 0 }
        ns.char.zones[zone] = z
    end
    return z
end

-- Seconds spent in fishing mode this login, including the current stretch.
function Stats.FishingTime()
    return session.fishTime + (modeStart and GetTime() - modeStart or 0)
end

function Stats.PerHour()
    local t = Stats.FishingTime()
    if t < 60 or session.catches == 0 then return nil end
    return floor(session.catches / t * 3600 + 0.5)
end

local GOLD_UNIT   = "|cffffd700g|r"
local SILVER_UNIT = "|cffc7c7cfs|r"
local COPPER_UNIT = "|cffeda55fc|r"

local function ItemPrice(api, id)
    local vendorPrice = 0
    local name, _, _, _, _, _, _, _, _, _, sellPrice = C_Item.GetItemInfo(id)
    -- Uncached items return nil name; RequestLoadItemDataByID triggers ITEM_DATA_LOAD_RESULT.
    if not name then
        C_Item.RequestLoadItemDataByID(id)
    elseif type(sellPrice) == "number" and not ns.issecret(sellPrice) and sellPrice > 0 then
        vendorPrice = sellPrice
    end

    local ahPrice = 0
    local ok, price = pcall(api.GetAuctionPriceByItemID, "EzFishing", id)
    if ok and type(price) == "number" and not ns.issecret(price) and price > 0 then
        ahPrice = price
    end
    return vendorPrice >= ahPrice and vendorPrice or ahPrice
end

function Stats.SessionValue()
    if not auctionatorAPI then return 0 end
    if valueDirty then
        valueDirty = false
        local total = 0
        for id, count in pairs(session.items) do
            total = total + ItemPrice(auctionatorAPI, id) * count
        end
        cachedValue = total
    end
    return cachedValue
end

function Stats.ValuePerHour()
    local t = Stats.FishingTime()
    if t < 60 or session.catches == 0 then return nil end
    local val = Stats.SessionValue()
    if val <= 0 then return nil end
    return floor(val / t * 3600 + 0.5)
end

function Stats.RoundMoney(copper)
    copper = floor((copper or 0) + 0.5)
    if copper <= 0 then return 0 end
    if copper < 100 then return copper end
    if copper < 1000000 then return floor(copper / 100 + 0.5) * 100 end
    return floor(copper / 10000 + 0.5) * 10000
end

function Stats.FormatMoney(copper)
    copper = Stats.RoundMoney(copper)
    if copper <= 0 then return "0" .. COPPER_UNIT end
    if copper < 100 then return format("%d%s", copper, COPPER_UNIT) end
    local silver = copper / 100
    if silver < 100 then return format("%d%s", silver, SILVER_UNIT) end
    local g, s = floor(silver / 100), silver % 100
    if s == 0 then return format("%d%s", g, GOLD_UNIT) end
    return format("%d%s %d%s", g, GOLD_UNIT, s, SILVER_UNIT)
end

-- Rolling average of seconds from cast to loot (the bite usually comes just before that).
function Stats.AvgBite()
    return ns.char.biteAvg
end

ns.On("EZF_MODE_START", function()
    modeStart = GetTime()
    ns.SetEvent("UI_ERROR_MESSAGE", true)
    ns.SetEvent("UI_INFO_MESSAGE", true)
end)
ns.On("EZF_MODE_END", function()
    if modeStart then session.fishTime = session.fishTime + GetTime() - modeStart end
    modeStart = nil
    ns.SetEvent("UI_ERROR_MESSAGE", false)
    ns.SetEvent("UI_INFO_MESSAGE", false)
end)

ns.On("EZF_CAST_START", function()
    castStart, castLooted = GetTime(), false
    session.casts = session.casts + 1
    ns.char.casts = ns.char.casts + 1
end)

ns.On("LOOT_OPENED", function()
    if castLooted or not IsFishingLoot() then return end
    castLooted = true

    session.catches = session.catches + 1
    ns.char.catches = ns.char.catches + 1
    local z = ZoneEntry()
    z.catches = z.catches + 1

    for i = 1, GetNumLootItems() do
        local link = GetLootSlotLink(i)
        if link and not ns.issecret(link) then
            local id = C_Item.GetItemInfoInstant(link)
            local qty = select(3, GetLootSlotInfo(i)) or 1
            if id then
                if i == 1 then session.last = id end -- the catch itself comes first
                session.items[id] = (session.items[id] or 0) + qty
                ns.char.items[id] = (ns.char.items[id] or 0) + qty
            end
        end
    end

    if castStart then
        local dt = GetTime() - castStart
        if dt > 1 and dt < 30 then
            local avg = ns.char.biteAvg
            ns.char.biteAvg = avg and (avg * 0.8 + dt * 0.2) or dt
        end
    end
    valueDirty = true
    ns.Fire("EZF_STATS_CHANGED")
end)

ns.On("PLAYER_LOGIN", function()
    local api = type(Auctionator) == "table" and Auctionator.API and Auctionator.API.v1
    if not (api and type(api.GetAuctionPriceByItemID) == "function") then return end
    auctionatorAPI = api

    ns.On("ITEM_DATA_LOAD_RESULT", function(itemID, success)
        if not success or not itemID or ns.issecret(itemID) or not session.items[itemID] then return end
        valueDirty = true
    end)

    if type(api.RegisterForDBUpdate) == "function" then
        pcall(api.RegisterForDBUpdate, "EzFishing", function()
            if next(session.items) ~= nil then valueDirty = true end
        end)
    end
end)

-- "Your fish got away!" arrives as an error or info message depending on client.
local function OnMessage(_, message)
    if not ERR_FISH_ESCAPED or ns.issecret(message) or message ~= ERR_FISH_ESCAPED then return end
    session.escapes = session.escapes + 1
    local z = ZoneEntry()
    z.escapes = z.escapes + 1
    ns.Fire("EZF_STATS_CHANGED")
end
ns.On("UI_ERROR_MESSAGE", OnMessage, true)
ns.On("UI_INFO_MESSAGE", OnMessage, true)

ns.On("EZF_SKILL_CHANGED", function()
    local rank, maxRank = ns.FishingSkill()
    if rank and lastRank and rank > lastRank then
        if ns.db.announceSkill then
            ns.Print(format("Fishing skill %s%d|r / %d", ns.COLOR.good, rank, maxRank))
        end
        ns.Fire("EZF_SKILL_UP", rank)
    end
    lastRank = rank or lastRank
end)

---------------------------------------------------------------------------
-- Reporting
---------------------------------------------------------------------------
function Stats.ItemName(id)
    local name = C_Item.GetItemNameByID(id)
    local quality = C_Item.GetItemQualityByID(id)
    if not name then return "item:" .. id end
    local color = quality and ITEM_QUALITY_COLORS[quality]
    return color and color.hex .. name .. "|r" or name
end

-- Top n items from an itemID -> count table, as { {name, count}, ... }.
function Stats.Top(items, n)
    local list = {}
    for id, count in pairs(items) do list[#list + 1] = { id = id, count = count } end
    table.sort(list, function(a, b) return a.count > b.count end)
    local out = {}
    for i = 1, math.min(n, #list) do out[i] = { Stats.ItemName(list[i].id), list[i].count } end
    return out
end

local function PrintTop(items)
    for _, row in ipairs(Stats.Top(items, 5)) do ns.Print(format("  %s x%d", row[1], row[2])) end
end

function Stats.PrintSummary()
    local rate = Stats.PerHour()
    local suffix = rate and format(", %d/h", rate) or ""
    local val = Stats.SessionValue()
    if val > 0 then
        local vph = Stats.ValuePerHour()
        suffix = format("%s, %s%s", suffix, Stats.FormatMoney(val),
            vph and format(" (%s/h)", Stats.FormatMoney(vph)) or "")
    end
    ns.Print(format("This session: %d casts, %d catches, %d got away%s.", session.casts, session.catches,
        session.escapes, suffix))
    PrintTop(session.items)
    ns.Print(format("All time: %d casts, %d catches.", ns.char.casts, ns.char.catches))
    PrintTop(ns.char.items)
end

function Stats.Clear()
    wipe(ns.char.items)
    wipe(ns.char.zones)
    ns.char.casts, ns.char.catches, ns.char.biteAvg = 0, 0, nil
    session.casts, session.catches, session.escapes, session.fishTime, session.last = 0, 0, 0, 0, nil
    if modeStart then modeStart = GetTime() end
    wipe(session.items)
    cachedValue, valueDirty = 0, false
    ns.Fire("EZF_STATS_CHANGED")
end
