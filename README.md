# EzFishing

*One key to cast, the same key to hook.*

A fishing helper for **WoW Forever**. Bind one key: press it to cast, press it again when the bobber splashes. EzFishing turns the sound up so you hear the splash, handles lures and your fishing pole, and keeps a log of what you caught, all from a small HUD bar.

## Features

- **Cast / Hook key.** One binding casts Fishing. While the bobber is out, the same key becomes Interact and loots the bobber through soft targeting, so you don't have to click it.
- **Double right-click** in the world to cast (pole equipped). While fishing, a double right-click hooks the bobber.
- **Fishing sound preset.** While you're fishing, music and ambience fade out and sound effects are at max. Your settings come back when you stop (when you walk off, or a few seconds after your last cast), and the music fades back in.
- **Auto-loot** while fishing and a **bobber icon** above the bobber.
- **Lures.** A lure button applies the best lure in your bags. It shows the time left and warns you when it runs out. The Cast key can also apply a lure on its own.
- **Fishing food.** When you carry fishing-skill food for your level, a food button (or key) eats the best one in your bags, shows the time left, and warns you when it runs out.
- **Pole swap.** Equip the best pole in your bags and swap back to your weapons with the button, a key or `/click EzFishingPoleButton` in a macro. The Cast key equips the pole if you forgot, and a reminder tells you which key swaps back when combat starts or you're done.
- **Catch log.** Catches per session, per zone and all time, catches per hour, session value and gold per hour (with Auctionator installed), getaways, typical bite time, and fishing skill-ups.
- **Zone hint.** Shows the skill you need for no getaways in this zone: green means you're fine, yellow is close, red means fish will get away.
- **Compact HUD.** By default it only shows while fishing or holding a pole. Hover it for stats.
- **Fishing scene with EzCinematic.** With [EzCinematic](https://github.com/lalibertemarc/EzCinematic) installed, turn on its **Fishing scene**: the interface hides itself while you fish, and your keys and fishing sound keep working. A small card shows your catches and lure time instead of the HUD.

## What it can't do (and why)

- **No auto-cast and no auto-reel.** Casting and interacting both need a real key press. The game blocks addons from doing either by themselves, and doing it with outside tools is botting.
- **No bite detection.** The game doesn't tell addons when a fish bites. The sound preset and the "typical bite" marker on the cast bar are the next best thing.

## Install

Get it from CurseForge, Wago or the GitHub releases page, and unzip it into `World of Warcraft\_classic_beta_\Interface\AddOns\`.

Then type `/ezf config` (or Esc > Options > AddOns > EzFishing) and bind **Cast / Hook** at the top of the page. The same keys are also in the EzFishing section near the bottom of the Key Bindings page.

## Commands

| Command | |
|---|---|
| `/ezf config` | Open the options |
| `/ezf show` / `hide` / `auto` | HUD always shown, hidden, or only while fishing |
| `/ezf lock` / `unlock` | Lock the HUD (shift-drag always moves it) |
| `/ezf reset` | Reset the HUD position |
| `/ezf pole` | How to swap pole and weapons |
| `/ezf stats` | Print catch stats |
| `/ezf clear` | Clear this character's catch stats |
| `/ezf zone` | Show the zone, its map ID and the skill requirement used |
| `/ezf debug` | Show interact settings and what the interact key would hit |

## Notes

- The Cast key hooks the bobber through the game's soft-target interact. When the bobber isn't soft-targeted, the game interacts with your current target instead ("too far to interact"). The Cast button border turns green once the bobber is picked up. If it never does, clear your target and turn on **Options > Controls > Enable Interact Key**.
- The zone table uses classic skill values (Riverglades is an estimate). Zones are found by map ID, so zone hints work in every client language.
- Bindings can't change in combat. If combat starts mid-cast, EzFishing clears them on the way in and puts everything back afterwards.

## Releasing (maintainer notes)

1. CurseForge project ID is in the toc (`## X-Curse-Project-ID: 1729414`, listed as "EzFishing Forever"); add `## X-Wago-ID` once that project exists, and set the repo secrets `CF_API_KEY`, `WAGO_API_TOKEN`, `WOWI_API_TOKEN`.
2. Update `CHANGELOG.md`, then `git tag vX.Y.Z && git push origin vX.Y.Z`.

## License

MIT

Feedback, bug reports and update pings: join the EzAddons Discord, https://discord.com/invite/bZrAYqbsD8
