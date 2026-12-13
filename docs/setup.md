# Setup, customization and recovery

[Start here](../README.md) · [Spell and button index](buttons.md) · [Combat guide](advisor.md)

## Before you change anything

Use the English client for **WoW Forever**. The add-on looks up English spell names and reads English item descriptions. It needs the native Gamepad UI and a Rogue who has learned Stealth or Sinister Strike. A new Rogue can start with a partial spellbook.

1. With the game closed, extract [the release ZIP](https://github.com/AdamQJSmith/wow-rogue-controller/releases/latest/download/AdamController.zip). Open the folder containing your Forever installation. The final structure should look like this.

   ```text
   World of Warcraft/
   └── _forever_/
       └── Interface/
           └── AddOns/
               └── AdamController/
                   ├── AdamController.toc
                   ├── Layout.lua
                   ├── Rotation.lua
                   ├── Review.lua
                   ├── Advisor.lua
                   └── START-HERE.txt
   ```

2. If you used GitHub's **Code → Download ZIP**, open the extracted repository and copy just the inner `AdamController` directory. Avoid a second nested folder or an extra `-main` suffix. The add-on needs no separate installer, account settings or profile import.
3. Plug in or pair your controller. On Windows you can run `joy.cpl`, select the device and open **Properties** to check its sticks, D-pad, face buttons and both triggers. Check that both triggers can be held together. If you see two copies of the same device, test with one input path at a time.
4. Start Forever. At character select, open **AddOns** and enable **Adam Controller Layout - Rogue** on the intended Rogue. In game use **Esc → Options → Gameplay → Gamepad** and turn on the Gamepad UI. Start with the default targeting buttons and hold behavior for the HUD modifier. Follow the game's reload prompt if shown. [Blizzard documents the controls and XInput support here](https://news.blizzard.com/en-us/article/24316974/explore-wow-forever-with-a-gamepad).
5. Check that WoW itself sees the controller. You should see the gamepad legend and groups of action buttons. Holding the left trigger, right trigger and both together should bring up three different groups. If the pad needs an XInput-compatible mode, enable that mode before launching the game. The add-on uses the buttons WoW receives. It has no driver or hardware configuration.

## Learn the native controls

| Action | Xbox | Switch-style | PlayStation |
|---|---|---|---|
| Move / look | Left / right stick | Left / right stick | Left / right stick |
| Target friendly / enemy | LB / RB | L / R | L1 / R1 |
| Choose a trigger layer | LT / RT / both | ZL / ZR / both | L2 / R2 / both |
| Change sets | LB + RB + D-pad ← or → | L + R + D-pad ← or → | L1 + R1 + D-pad ← or → |
| Interact / inspect | X / Y | Y / X | Square / Triangle |
| Back / jump | B / A | A / B | Circle / Cross |
| Open chat | LB + RB + D-pad ↓ | L + R + D-pad ↓ | L1 + R1 + D-pad ↓ |
| Open bags | LB + RB + B | L + R + A | L1 + R1 + Circle |
| Zoom | Both bumpers + right stick up/down | Same | Same |

Release the bumpers after switching sets or targeting. For spells, hold the trigger first, tap the action, then release the trigger. If your HUD modifier toggles, follow the on-screen legend to exit the shortcut layer. The unmodified face buttons belong to the game.

## Apply the layout

Type one slash command per line into WoW chat. Close chat with Escape when done.

| Step | Command | Expected result |
|---|---|---|
| 1 | `/aclayout preview` | Checks class, language, gamepad bars, spellbook and available macro space. Reports counts without writing bars or macros. |
| 2 | `/aclayout install` | Saves a snapshot, applies the three sets and enables out-of-combat updates for this character. Existing spell, item and managed macro placements may change or be cleared. |
| 3 | `/acdps keys xbox`, `/acdps keys switch` or `/acdps keys ps` | Chooses the words on the suggestion panel. The default is Switch. This does not change the game's own icons or swap physical buttons. |
| 4 | `/aclayout check` | Compares your slots with the layout for your current skills and supplies. Lists up to six mismatches as set/slot and role. |
| 5 | `/acdps auto` then `/acdps demo` | Enables automatic PvE/PvP selection. Shows a 16-second demonstration on Set 1 while dismounted, alive and out of combat. |

**Save your starting point.** Take screenshots of each set before the first install if you want a second copy. The add-on stores slot assignments and the gamepad stance override per character. It sets `GamepadStanceBarOverride` to `1` when the layout is applied. After setup, log out normally so WoW can save your character settings. Keep those files if you update.

### What goes where

The [full slot table](buttons.md) includes the spell at each position. You do not have to drag 84 spells individually. Check the left face button under the right trigger to identify the current set.

| Set | Right trigger + left face | Both triggers + bottom face |
|---|---|---|
| 1 · Combat | Your builder | Ambush |
| 2 · Special | Backstab | Bottom trinket |
| 3 · Utility | Fishing | Hearthstone |

- **Training** fills managed slots as eligible skills appear. Blind has a non-casting placeholder on right trigger + D-pad Down. Most other unavailable spells stay blank. Some races and professions will never have every listed skill.
- **Items** come from your bags and equipment. The add-on looks for a usable journal mount or a mount item. A collected mount can stay visible indoors. It selects eligible healing potions, bandages and ordinary food by required level and item level. Equipped trinkets need an on-use effect. The Hearthstone button refers to item 6948 even if you have no stone.
- **Character macros** have names beginning with `AC `. They handle stopping attacks on control or escape moves, self-bandaging, mounting and using items. Up to eleven distinct macros can be needed. The add-on checks for conflicting names and free space before placing the layout. A preview counts slot differences. It cannot predict every change in the body of an existing managed macro.
- **Customization** works best out of combat. Use the [button chart](buttons.md) to find the set and trigger group. Place a learned spell from your spellbook on the desired gamepad button using the game's action-bar editor. The advisor follows native spell actions on Set 1. A custom macro can still work as a button, but it won't receive a spell recommendation. Automatic refresh leaves moved slots and edited macro bodies alone. Repeating install can replace manually moved spells and items.

## When something looks wrong

| Symptom | What to check |
|---|---|
| Add-on missing or unknown command | Confirm the exact folder structure above and restart the game. Check the character-specific enable box and that the client is Forever. This release targets interface 16001. |
| Gamepad UI warning or ordinary keyboard bars | Enable the native UI, reload out of combat and check both triggers again. Try with other bar replacements disabled to isolate conflicts. |
| Wrong button letters | Check the physical left face button. Xbox uses X, Switch uses Y and PlayStation uses Square. Choose the matching `/acdps keys` command above. If pressing it also triggers another action, check for duplicate input devices or a remapping layer. |
| No macro space or a name in use | Open `/macro`. Check both General and character tabs for the exact name. Back up any custom text before renaming or freeing slots. Run preview again. Do not remove macros you rely on. |
| Missing move after training | Wait until combat ends, put down the cursor, run `/aclayout refresh` and then `/aclayout check`. Look up the reported set/slot in [the table](buttons.md). Check talents, race, spellbook and bags. |
| Fewer than 84 matches | Check for intentional changes first. Unknown macros and certain special action types are protected even during install. The audit compares macro names, so inspect edited bodies separately. |
| Demo works but fights show no cue | Return to Set 1, dismount, close chat and menus, select a live hostile target and check `/acdps status`. See [advisor troubleshooting](advisor.md#troubleshooting). |
| Setup stopped partway | Check the reported slot. If a placement fails the add-on tries to put changed buttons back. Macro creation can remain. Inspect your bars and use the recovery commands below before trying again. |

## Update

Close WoW. Save a copy of the old add-on folder outside AddOns, then replace the folder with the one from the latest release. Keep your character's saved settings. Log in and use `/acdps status` and `/aclayout check`. Use `/aclayout refresh` for managed slots. Use `/aclayout install` only when you want to reapply the template.

## Undo or uninstall

1. To hide just the suggestions, type `/acdps off`. To keep the marker but hide text, use `/acdps keys off`.
2. To undo the most recent explicit layout application, use `/aclayout previous`. To return to the earliest saved positions, use `/aclayout restore`. Run one while the add-on and Gamepad UI are still enabled and you are out of combat. Both disable automatic updates and restore the saved stance setting.
3. Check the result in chat and inspect all sets. Restoring positions cannot recover deleted macros, old macro bodies, missing items or removed skills. Generated character macros remain. Review any `AC ` macros in `/macro` before removing ones you no longer use.
4. Log out normally. Disable the add-on at character select or close WoW and remove just the `AdamController` folder. Removing the folder alone leaves the gamepad positions in place.
