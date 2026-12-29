# EzFishing

Instructions for any AI coding agent (and a good read for humans) working on this repo. This is the single source: `CLAUDE.md` and `GEMINI.md` only import it, so edit this file, not those.

EzFishing is a World of Warcraft addon for **WoW Forever**: one key to cast and hook, lures, fishing food, pole swap, catch stats. Plain Lua 5.1, no libraries, no build step. `README.md` describes what it does for players.

## Check your work

- Run `luacheck .` from the repo root. CI runs it on every pull request and it must report no warnings. When you use a new WoW global, add it to `.luacheckrc` (`read_globals`, or `globals` if the addon writes it); don't silence warnings inline.
- `git config core.hooksPath .githooks` runs the same check before each commit.
- There are no automated tests, and an agent can't run the game. Never claim something works in-game unless a person tried it. Say in the pull request what was tested in the client and what wasn't.
- To try it: put the repo folder, named `EzFishing`, in the client's `Interface\AddOns\` and type `/reload`.

## Files

Loaded in this order by `EzFishing.toc`; a new file must be added there.

| File | What's in it |
|---|---|
| `Data.lua` | Static tables: spells, lures, food, poles, zone skill, defaults, binding labels |
| `Core.lua` | Events, API compat, cached lure/food/skill, fishing mode, slash commands |
| `CVars.lua` | Temporary CVar changes that always get undone |
| `Cast.lua` | Cast key, interact while the bobber is out, double right-click |
| `Gear.lua` | Sound preset and music fade, lure/food/pole buttons, weapon swap |
| `Stats.lua` | Catch log, rates, catch value |
| `HUD.lua` | The HUD bar and its tooltip |
| `Settings.lua` | Options page |
| `API.lua` | `EzFishingAPI`, for other addons |
| `Bindings.xml` | Key bindings |

## Code conventions

- Files share state through the addon namespace: `local _, ns = ...`. Don't add globals.
- Listen with `ns.On(event, fn)`, for game events and for our own `EZF_*` messages (sent with `ns.Fire`). Use `ns.OnPlayer(event, fn)` for player-only `UNIT_*` events, and `ns.On(event, fn, true)` with `ns.SetEvent(event, active)` for events that are only registered when needed. Anything time-based uses the shared one-second `EZF_TICK`, which only runs while fishing mode is active or the HUD is shown.
- Match the code around you: small local functions, and comments that say why, not what.
- Keep idle cost near zero: read bags, auras and item data on events or on demand, cache the result, and don't build tables or strings on every tick.
- An option needs a default in `ns.DEFAULTS` (`Data.lua`) and a control in `Settings.lua`. Saved variables hold players' real data, so don't rename or repurpose a key without migrating it.
- Text players see is short and plain. Text on the HUD is ASCII only, because custom fonts can lack other symbols.

## WoW Forever rules

Forever runs the modern (Mainline 12.x) API with classic content, interface `16001`. Don't trust memory of the old Classic API: check a function in Blizzard's UI source, https://github.com/Gethe/wow-ui-source, branch `forever`.

- **Prefer `C_*` namespaces**, with a fallback to the old global where one exists (see the compat section of `Core.lua`).
- **Secret values.** Auras, GUIDs, names, chat text and more can come back "secret" in combat or instances, and comparing or doing math on one raises an error. Test with `ns.issecret(value)` first, and treat secret as "unknown", not as "missing".
- **Combat lockdown.** Secure buttons and key bindings can't change in combat. Wrap those changes in `ns.OutOfCombat(fn)`, or return early on `InCombatLockdown()`.
- **Protected actions.** Casting, interacting, using items and swapping gear need a real key press through a `SecureActionButtonTemplate` button. Addon code can't do them, and automating them is botting: no auto-cast, no auto-reel.
- **CVars.** Never change a player's setting directly. Use `ns.CVars.Push(tag, values)` and `Pop(tag)`, which remember the original and restore it, even after a `/reload` mid-cast.

## Design notes

- **`EzFishingAPI` is public and read-only**; EzCinematic's Fishing scene uses it. Don't rename or remove anything in it.
  - `Register(fn)` calls fn(kind, …) for "start", "cast", "stop" (reason "idle", "combat" or "unequip"), "stats" and "lure". Each listener is pcall'd and its errors go to `geterrorhandler()`.
  - `IsActive()`, and `Session()`: casts, catches, escapes, perHour (rounded integer), last, lure.
- **Sound preset.** It is a `CVars` Push/Pop, and a hook on `SetCVar` adopts any outside change to a pushed CVar as the value to restore, so a player can move a volume slider while fishing. The cost: another addon writing volumes during fishing mode corrupts the backup.
- **Fishing food.** `ns.FOODS` (`Data.lua`) is listed best first: every item that gives the buff in build 1.60.1.71619. They share one aura, `ns.FOOD_BUFF` (1249521). `ns.SyncFoodWatch` listens to `UNIT_AURA` only while fishing, holding a pole or with the HUD on Always, and pauses in combat. `EzFishingFoodButton` sets its macro in PreClick. The HUD slot (`SetFoodShown`) appears once you have food or the buff and stays until the HUD closes, so buttons don't shift.
- **Catch value.** `Stats.SessionValue` and `ValuePerHour` use the higher of vendor and Auctionator price per item, cached until loot, item data or an Auctionator scan marks it dirty. Auctionator is an optional dependency and must stay one: without it they return 0 and nil, and no text changes.
- **HUD width** is 420 so lure, food and gold per hour fit on one line.

Not yet confirmed in-game (v1.2.0):

- The 420 width was picked by adding up the parts.
- An aura the client hides out of combat may read as missing and fire a false "expired" food warning.

## Commits and pull requests

- Conventional Commits (`feat:`, `fix:`, `docs:`, `refactor:` …), with a body that says why.
- One topic per pull request. Leave unrelated code alone.
- Describe what changes for the player and what was tested in-game. Screenshots help for anything visible.
- Update this file when a change makes it wrong, and `README.md` when players would notice the change.
- Leave the version, tags and releases to the maintainer. `CHANGELOG.md` is written for players at release time.
- A new dev-only file goes in `.pkgmeta` `ignore`, so it isn't shipped to players.
