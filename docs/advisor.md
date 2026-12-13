# Using the combat guide

[Setup](../README.md) · [Spell positions](buttons.md) · [Recovery](setup.md#undo-or-uninstall)

On **Set 1**, a pulse marks a suggested action. The text above the bar names the button and move. You make each cast yourself. Try `/acdps demo` in town first. It cycles through the builder, Shank, Garrote, Eviscerate, Throw, Cheap Shot, Kidney Shot and Kick. A missing spell can leave a gap in the preview.

## Read the prompt

| Signal | Meaning | What to do |
|---|---|---|
| Gold | PvE | Build points, recover energy with Shank when appropriate and look for a finisher. Longer fights can favor Slice and Dice. |
| Teal | PvP | Look for a stealth opener or control opportunity. Cheap Shot and Kidney Shot can take priority over immediate damage. |
| Red | Kick | Check the enemy cast. Release triggers and press D-pad Right on the default layout when you want to interrupt. |
| Gray | Waiting for energy, range or facing | Read the message. Turn, move or wait for the active prompt to return. A facing reminder can also name Throw. |

**Practice with one enemy.** Release the targeting bumper. From Stealth, get into position for an available opener. For a normal builder, hold the right trigger and press the left face button. Eviscerate uses the same trigger with the right face button. The guide can favor finishing a low-health opponent early. It pauses during control loss and can pause to avoid breaking crowd control.

**If the target runs**, face it and check the bottom face button under the right trigger. Throw can appear when melee is out of range and the game confirms Throw is in range during an existing fight. A first pull is up to you. A brief missing melee reading can preserve the cue for 0.25 seconds. When the cooldown is hidden, the fallback is 1.2 seconds. Returning to melee lets the guide reassess the finisher.

**If the target changes**, the estimated combo count resets. The game can hide points, health, energy, ranges and cooldowns. The add-on estimates some values from successful casts. Misses, bonus points, changing talents and positioning can make estimates inaccurate. This is a single-target guide. Use your judgment about damage, crowd control and defensive play.

## Commands

| Command | Effect |
|---|---|
| `/acdps auto` | Default. PvP for enemy players, player-controlled targets, battlegrounds and arenas. PvE otherwise. |
| `/acdps pve` or `/acdps pvp` | Force a mode until you change it. |
| `/acdps keys xbox`, `/acdps keys switch`, `/acdps keys ps` | Change the physical button names on the suggestion panel. |
| `/acdps keys off` | Keep the pulse alone. Choose a label style to restore the panel. |
| `/acdps off` | Disable suggestions and clear the review and trace. Use `/acdps auto` to resume. |
| `/acdps status` | Show version, mode, current state, detected builder and any last issue. |
| `/acdps demo` | Start the 16-second preview out of combat. |
| `/acdps review` | Show the last completed fight. |
| `/acdps review 1` | Show the first six timeline events. Use 2, 3 and so on for later pages. |
| `/acdps trace` | Show up to eight recent decisions and casts, oldest first. |

## Review a fight

After combat, run `/acdps review`. It compares tracked successful casts with the recommendations. **Matched cue** means the suggested move was cast. **Previous** gives you 0.85 seconds after a change to finish the previous suggestion. **Other** means you chose a different action. **No cue** includes manual openers. **Conditional** means WoW controlled the visible interrupt prompt and the add-on could not tell which option appeared.

**Throw shown** gives total highlighted time and the number of successful Throw casts. If a runner escapes, check the timeline for range, facing, energy and loss of control. Automatic attacks, failed attempts and physical button presses are outside this count. A successful cast can still miss. The report measures timing and does not calculate DPS.

The timeline keeps the latest 120 events in memory without target names. Read the report before another fight, a loading screen, a UI reload or disabling the guide. The trace uses `~` for estimated points, `HP?` and `E?` for hidden values and `Kick?` for a conditional interrupt prompt.

## Troubleshooting

Start with `/acdps status`. If the layout is inactive, follow [setup](setup.md#apply-the-layout). If the status reports no builder, check your learned spells and the right-trigger row of Set 1. Keep an actual builder spell on the bar. The scanner skips macros and refreshes positions outside combat. Close menus and chat, release the bumpers, dismount, stop casting and select a live hostile target. If problems persist, report your version, button style, set and the relevant trace lines. Leave names and account details out of reports.
