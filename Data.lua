-- EzFishing static data. Edit lures, foods, poles and zone requirements here.
local _, ns = ...

ns.FISHING_SKILL_LINE = 356
ns.FISHING_SPELL = 7620 -- base Fishing; the secure button casts it by name so the highest rank is used
ns.FISHING_SPELL_FALLBACK = 131474 -- modern Fishing, in case 7620 has no name on this client

-- Every spell ID the Fishing channel can show up as (classic ranks + modern IDs, just in case).
ns.FISHING_SPELLS = {
    [7620] = true, [7731] = true, [7732] = true, [18248] = true, [33095] = true, [51294] = true,
    [88868] = true, [110410] = true, [131474] = true, [131476] = true, [131490] = true, [158743] = true,
}

-- Lures, best first. bonus = skill added, req = fishing skill needed to use it.
ns.LURES = {
    { id = 6533, bonus = 100, req = 100 }, -- Aquadynamic Fish Attractor
    { id = 7307, bonus = 75,  req = 100 }, -- Flesh Eating Worm
    { id = 6532, bonus = 75,  req = 100 }, -- Bright Baubles
    { id = 6811, bonus = 50,  req = 50 },  -- Aquadynamic Fish Lens
    { id = 6530, bonus = 50,  req = 50 },  -- Nightcrawlers
    { id = 6529, bonus = 25,  req = 1 },   -- Shiny Bauble
}

-- Cooked fish that grant Forever's Fishing Well Fed buff (15m after 10s seated), best bonus first.
-- Filet of Redgill precedes Spinefin Halibut at +18 so the cheaper lv35 fish is used first.
ns.FOODS = {
    { id = 13930, bonus = 18, level = 35 }, -- Filet of Redgill
    { id = 8957,  bonus = 18, level = 45 }, -- Spinefin Halibut
    { id = 4594,  bonus = 12, level = 25 }, -- Rockscale Cod
    { id = 4593,  bonus = 8,  level = 15 }, -- Bristle Whisker Catfish
    { id = 5476,  bonus = 5,  level = 5 },  -- Fillet of Frenzy
    { id = 6316,  bonus = 3,  level = 5 },  -- Loch Frenzy Delight
}
ns.FOOD_BUFF = 1249521 -- Forever's Fishing "Well Fed" aura across all tiers
ns.FOOD_EATING = { 1249502, 1249505, 1249508, 1249511, 1249514, 1249517 } -- "Nutritious Food" seated auras

-- Fishing pole skill bonus, used to pick the best pole in your bags. Unknown poles count as 0.
ns.POLE_BONUS = {
    [6256]  = 0,  -- Fishing Pole
    [12225] = 3,  -- Blump Family Fishing Pole
    [6365]  = 5,  -- Strong Fishing Pole
    [6366]  = 15, -- Darkwood Fishing Pole
    [6367]  = 20, -- Big Iron Fishing Pole
    [19022] = 25, -- Nat Pagle's Extreme Angler FC-5000
    [19970] = 35, -- Arcanite Fishing Pole
}

-- Effective fishing skill (skill + pole + lure + food) needed so fish never get away. Classic values.
-- Keyed by IDs, not names, so every client language works (zone names come back translated).
-- IDs from Forever 1.60.1.70707's UiMap, Map and AreaTable tables on wago.tools.

-- Zones by uiMapID (C_Map.GetBestMapForUnit, walked up its parents: towns and caves sit on their zone).
ns.ZONE_SKILL = {
    -- 25: Durotar, Mulgore, Tirisfal Glades, Dun Morogh, Elwynn Forest, Teldrassil, Zephras Isle (Forever's
    -- Skyborne start, two maps)
    [1411] = 25, [1412] = 25, [1420] = 25, [1426] = 25, [1429] = 25, [1438] = 25, [2521] = 25, [2665] = 25,
    -- 75: The Barrens, Silverpine Forest, Loch Modan, Westfall, Darkshore, Stormwind City, Orgrimmar,
    -- Ironforge, Thunder Bluff, Darnassus, Undercity
    [1413] = 75, [1421] = 75, [1432] = 75, [1436] = 75, [1439] = 75, [1453] = 75, [1454] = 75,
    [1455] = 75, [1456] = 75, [1457] = 75, [1458] = 75,
    -- 150: Hillsbrad Foothills, Duskwood, Redridge Mountains, Wetlands, Ashenvale, Stonetalon Mountains
    [1424] = 150, [1431] = 150, [1433] = 150, [1437] = 150, [1440] = 150, [1442] = 150,
    -- 225: Alterac Mountains, Arathi Highlands, Stranglethorn Vale, Swamp of Sorrows, Thousand Needles,
    -- Desolace, Dustwallow Marsh
    [1416] = 225, [1417] = 225, [1434] = 225, [1435] = 225, [1441] = 225, [1443] = 225, [1445] = 225,
    -- Riverglades (Forever, level 35-45): no published value, estimated like Dustwallow/Stranglethorn.
    [2548] = 225,
    -- 300: Western Plaguelands, The Hinterlands, Feralas, Tanaris, Azshara, Felwood, Un'Goro Crater, Moonglade
    [1422] = 300, [1425] = 300, [1444] = 300, [1446] = 300, [1447] = 300, [1448] = 300, [1449] = 300,
    [1450] = 300,
    -- 425: Eastern Plaguelands, Deadwind Pass, Silithus, Winterspring
    [1423] = 425, [1430] = 425, [1451] = 425, [1452] = 425,
}

-- Dungeons (no world map inside) by instance ID (GetInstanceInfo's 8th return).
ns.INSTANCE_SKILL = {
    [36] = 75,   -- The Deadmines
    [43] = 75,   -- Wailing Caverns
    [48] = 75,   -- Blackfathom Deeps
    [189] = 225, -- Scarlet Monastery
    [109] = 300, -- The Temple of Atal'Hakkar
    [349] = 300, -- Maraudon
    [289] = 425, -- Scholomance
    [329] = 425, -- Stratholme
}

-- Subzones, checked before their zone, by AreaTable ID: C_Map.GetAreaInfo gives the name in the client's
-- language, compared with GetSubZoneText.
ns.SUBZONE_SKILL = {
    [297] = 300, -- Jaguero Isle (Stranglethorn Vale)
}

-- Key bindings from Bindings.xml with their labels (shown on the Key Bindings page).
ns.BINDING_CAST = "CLICK EzFishingCastButton:LeftButton"
ns.BINDING_LURE = "CLICK EzFishingLureButton:LeftButton"
ns.BINDINGS = {
    { action = ns.BINDING_CAST, label = "Cast / Hook" },
    { action = ns.BINDING_LURE, label = "Apply lure / fishing food" },
    { action = "EZFISHING_POLE", label = "Swap pole / weapons" },
}

-- Items whose icons stand in on the HUD when you have no lure / food / pole.
ns.PLACEHOLDER_LURE, ns.PLACEHOLDER_FOOD, ns.PLACEHOLDER_POLE = 6529, 6316, 6256

-- Chat and HUD color codes.
ns.COLOR = {
    accent = "|cff4fc3f7",
    good   = "|cff7cfc00",
    warn   = "|cffffd100",
    bad    = "|cffff5555",
    dim    = "|cff808080",
}

-- HUD visibility modes (Settings dropdown values).
ns.HUD_AUTO, ns.HUD_ALWAYS, ns.HUD_NEVER = 1, 2, 3

-- Channels the fishing sound preset fades out (and back in) instead of switching off at once.
ns.FADED_SOUND = {
    { vol = "Sound_MusicVolume",    on = "Sound_EnableMusic" },
    { vol = "Sound_AmbienceVolume", on = "Sound_EnableAmbience" },
}
ns.SOUND_FADE_STEP = 0.03 -- seconds between volume steps while fading

ns.DEFAULTS = {
    -- Casting
    doubleClick = true,
    doubleClickSpeed = 0.4,
    keyHook = true,
    bobberIcon = true,
    -- Sound
    soundPreset = true,
    backgroundSound = true,
    masterBoost = false,
    masterVolume = 1,
    -- Sound preset goes back this many seconds after a cast ends with no new cast (at once if you
    -- move). Long enough to loot and recast without the music restarting between casts.
    soundGrace = 6,
    -- Music and ambience fade out and back in over this many seconds (0 = switch at once).
    soundFade = 2,
    -- Helpers
    autoLoot = true,
    smartPole = true,
    smartLure = false,
    lureWarning = true,
    foodWarning = true,
    swapBackCombat = true,
    swapBackOnEnd = false,
    idleTimeout = 60,
    -- HUD
    hudMode = 1,
    locked = true,
    scale = 1,
    -- Stats
    announceSkill = true,
}
