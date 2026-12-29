-- EzFishingAPI: lets other addons follow fishing mode (EzCinematic's Fishing scene hides the
-- interface while you fish). Read-only: nothing here casts, hooks or changes a setting.
local _, ns = ...

local listeners = {}

-- A listener's error goes to the error handler (BugSack) and never stops fishing or the others.
local function Tell(kind, ...)
    for _, fn in ipairs(listeners) do
        local ok, err = pcall(fn, kind, ...)
        if not ok then geterrorhandler()(err) end
    end
end

EzFishingAPI = {
    -- fn(kind, ...) on: "start" (fishing mode begins, first cast), "cast" (every cast, after
    -- "start"), "stop" (mode ends; reason "idle", "combat" or "unequip"), "stats" (a catch or a
    -- getaway), "lure" (the lure ran out).
    Register = function(fn)
        if type(fn) == "function" then listeners[#listeners + 1] = fn end
    end,
    IsActive = function() return ns.active == true end,
    -- This login's catches: { casts, catches, escapes, perHour (rounded integer, or nil under a
    -- minute or with no catch), last (item name in its quality color, or nil), lure (seconds left,
    -- or nil) }.
    Session = function()
        local s = ns.Stats.session
        return {
            casts = s.casts,
            catches = s.catches,
            escapes = s.escapes,
            perHour = ns.Stats.PerHour(),
            last = s.last and ns.Stats.ItemName(s.last),
            lure = ns.LureTimeLeft(),
        }
    end,
}

ns.On("EZF_MODE_START", function() Tell("start") end)
ns.On("EZF_CAST_START", function() Tell("cast") end)
ns.On("EZF_MODE_END", function(reason) Tell("stop", reason) end)
ns.On("EZF_STATS_CHANGED", function() Tell("stats") end)
ns.On("EZF_LURE_EXPIRED", function() Tell("lure") end)
