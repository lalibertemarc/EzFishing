# EzFishing

## v1.2.0

Our first features from the community: everything below was built by **wrager** on GitHub. Thank you!

- **New: fishing food.** Carry one of the cooked fish that raise your Fishing (+3 to +18 for 15 minutes) and a food button appears on the HUD. It eats the best one for your level, counts down the time left, and warns you when the buff runs out while you're fishing. No fishing food? The button stays hidden.
- New **Eat fishing food** key in the Key Bindings page, and a **Warn when fishing food expires** option.
- **New: what your catch is worth.** With **Auctionator** installed, the HUD shows the value of your session, then your gold per hour after the first minute. Both are in the HUD's tooltip and `/ezf stats` too. Each fish counts at its auction or vendor price, whichever is higher. Auctionator is optional: without it, EzFishing works as before.
- The HUD is wider, so the new timer and gold per hour fit.
- Fixed an empty box next to the catch count on the HUD with some custom fonts.
- `/ezf clear` now also restarts the fishing time, so your catches per hour start fresh.
- **Lighter when you aren't fishing.** EzFishing now does almost nothing in the background until you hold a pole or cast. It still works everywhere, dungeons included.
- In combat, the pole button no longer puts your fishing pole on by accident. Swapping from the pole back to your weapons still works.

## v1.1.0

- Works with **EzCinematic**'s new **Fishing scene**: turn it on there and the interface hides itself while you fish, leaving just you, the water and the bobber. EzFishing's own fishing sound and keys keep working as usual.

## v1.0.8

- **Music fades instead of cutting.** When you start fishing, music and ambience now fade out gently, and fade back in when you stop, instead of switching off and on at once.
- New **Music fade** slider (Sound section of the options, 0–5 seconds, default 2). Set it to 0 to switch them at once as before.

## v1.0.7

- **Your music comes back right away.** The fishing sound preset now switches back as soon as you stop fishing: the moment you walk off, or a few seconds after your last cast. It no longer waits for the session to time out. Looting and recasting still keep the music off, so it doesn't restart between casts.
- New **Sound back after** slider (Sound section of the options, 0–30 seconds, default 6): how long after your last cast your sound comes back.

## v1.0.6

- **Zone hints in every language.** The skill you need for no getaways now shows on French, German, Spanish and every other client, not just English.
- `/ezf zone` also shows the zone's map ID.

## v1.0.5

- The pole button's tooltip names your weapons again instead of showing "[] + []".

## v1.0.4

- Fixed swapping back from the pole when you dual wield two copies of the same weapon: only one of them went back on. Both hands are filled again.
- Fixed swapping back after logging in or leveling up with the pole in your hands: your saved weapons weren't found in your bags anymore.

## v1.0.3

- Knows the fishing skill for two Forever zones: Zephras Isle (25) and Riverglades (225). Riverglades' number is an estimate until it's confirmed in game; tell us on Discord if fish keep getting away there.

## v1.0.2

- Listed under **Professions** in the game's AddOns list.

## v1.0.1

- The pole swap now always remembers your last weapons, so swapping back also works when you put the pole on by hand from your bags. Your weapons are no longer forgotten after swapping back.

## v1.0.0

EzFishing 1.0: tested and working on WoW Forever.

- Fixed the pole swap: Forever blocked it ("EzFishing has been blocked from an action only available to the Blizzard UI"). The pole button on the HUD, the "Swap pole / weapons" key and the Cast key's pole equip all work again, and your existing key binding is kept.
- Swapping back puts both weapons on in one press, each in the right hand even if you carry two of the same weapon.
- New: `/click EzFishingPoleButton` swaps pole and weapons from a macro.
- Forever doesn't let addons change your gear on their own, so EzFishing no longer swaps your weapons back by itself when combat starts or when you stop fishing. Those two options now remind you which key swaps back instead.
- `/ezf pole` now tells you how to swap (addons can't swap gear from a slash command).

## v0.1.2

- Fixed "EzFishing has been blocked from an action only available to the Blizzard UI" when searching the game options (e.g. "scr"). The key binding rows on the EzFishing options page tainted the search; they are replaced by a button that opens the Key Bindings page.

## v0.1.1

- Fixed the HUD's skill line running into the zone requirement when a pole or lure bonus is shown. The HUD is a little wider and its texts can no longer overlap.

## v0.1.0

- One key to cast and hook: bind "Cast / Hook", press to cast, press again when the bobber splashes.
- Double right-click in the world to cast (and to hook while fishing).
- Fishing sound preset: music and ambience off, effects at max while fishing, restored afterwards.
- Auto-loot while fishing, bobber soft-target icon.
- Lure button and timer, optional auto-lure on the Cast key, expiry warning.
- Pole swap: equip the best pole in your bags and swap back to your weapons (button, key, combat or idle).
- Catch log: per session, per zone and all-time catches, catches per hour, typical bite time, skill-ups.
- Zone hint: shows the skill needed for no getaways in your zone.
- Compact HUD bar and an options page under Esc > Options > AddOns.
