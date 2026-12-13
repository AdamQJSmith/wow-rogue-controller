# WoW Forever · Rogue Controller

**[Download the add-on ZIP](https://github.com/AdamQJSmith/wow-rogue-controller/releases/latest/download/AdamController.zip)**   ·   [Find any spell or slot](docs/buttons.md)   ·   [Setup and recovery](docs/setup.md)   ·   [Combat guide](docs/advisor.md)

Put your Rogue's abilities on three native gamepad sets with one command. Set 1 highlights a suggested move for your current target. You choose when to press it. Set 2 holds special abilities and trinkets. Set 3 keeps professions, food and Hearthstone out of the way.

**You need** an English WoW Forever client, a Rogue, a controller the game recognizes and a keyboard for setup. The add-on uses Blizzard's Gamepad UI and works on its own. The charts and prompts cover Xbox, Switch-style and PlayStation button positions.

## Start here

1. **Close WoW.** Extract [AdamController.zip](https://github.com/AdamQJSmith/wow-rogue-controller/releases/latest/download/AdamController.zip). Copy the single **AdamController** folder to `World of Warcraft\_forever_\Interface\AddOns\`. Check that the file is directly inside `AddOns\AdamController\AdamController.toc`. If you downloaded the source code, [follow these folder instructions](docs/setup.md#before-you-change-anything).
2. **Connect your pad.** Start Forever, enable **Adam Controller Layout - Rogue** for your Rogue at character select and log in. Under **Esc → Options → Gameplay → Gamepad**, enable the Gamepad UI. Follow any reload prompt. Check that your sticks work and holding a trigger changes the bar. [Blizzard's controller guide](https://news.blizzard.com/en-us/article/24316974/explore-wow-forever-with-a-gamepad) covers the native controls.
3. **Preview before changing bars.** Safely out of combat, clear anything on your cursor. Type `/aclayout preview` into chat. This reports the number of changes, protected slots, new character macros and expected gaps. If you like your current bars, take a screenshot of each set first.
4. **Apply once** with `/aclayout install`. This saves your original controller positions, replaces eligible spell and item positions across all three sets, enables automatic updates and sets the gamepad stance override to 1. It may clear positions reserved for skills you haven't learned. [Read how to undo it](docs/setup.md#undo-or-uninstall).
5. **Choose your labels** with one command from the table below. Run `/aclayout check`, then try `/acdps demo` on Set 1 while dismounted and out of combat. The preview lasts 16 seconds. It only highlights learned spells on your bar.

| Controller | Type in chat | Change sets | Build points on Set 1 | Eviscerate |
|---|---|---|---|---|
| Xbox | `/acdps keys xbox` | LB + RB + ← or → | RT + X | RT + B |
| Switch / PowerA (default) | `/acdps keys switch` | L + R + ← or → | ZR + Y | ZR + A |
| PlayStation | `/acdps keys ps` | L1 + R1 + ← or → | R2 + Square | R2 + Circle |

**What success looks like** · The native bar changes with the triggers. The check normally says **84/84 positions match**, counting deliberately empty positions. In the demo, the marker and text agree. If you have custom macros or missing abilities, [check the setup notes](docs/setup.md#when-something-looks-wrong).

## Set 1 · Combat

Read across the row for the trigger you are holding. The D-pad is on the left. The four face buttons on the right mirror their positions in your hand.

![Combat layout showing the four trigger combinations and the spell at each button](docs/combat.svg)

\* The left face button under the right trigger uses Mutilate if learned, then Hemorrhage, then Sinister Strike. **Blind** stays visible as a placeholder until you train it. The other slots fill as you learn abilities, acquire items or equip usable trinkets.

**Try it in town.** Hold both bumpers and tap D-pad Right to visit [Set 2 · Special](docs/buttons.md#special), then Right again for [Set 3 · Utility](docs/buttons.md#utility). Release both bumpers. Check where Hearthstone sits without pressing it. Return to Set 1. Holding triggers changes the active row inside your current set.

| Frequent actions | Xbox | Switch | PlayStation |
|---|---|---|---|
| Stealth / Kick | D-pad Up / Right | D-pad Up / Right | D-pad Up / Right |
| Throw on Set 1 | RT + A | ZR + B | R2 + Cross |
| Mount on any set | LT + RT + X | ZL + ZR + Y | L2 + R2 + Square |
| Pick Pocket in Stealth on any set | LT + RT + Y | ZL + ZR + X | L2 + R2 + Triangle |
| Hearthstone on Set 3 | LT + RT + A | ZL + ZR + B | L2 + R2 + Cross |

## Your first fight

Select an enemy with the right bumper, release it and approach. In Set 1, watch for **gold** PvE suggestions, **teal** PvP suggestions and **red** Kick prompts. A gray message explains a pause. After the fight, type `/acdps review` to compare your casts with the prompts. Use `/acdps off` to keep the layout alone and `/acdps auto` to resume suggestions.

- [All 84 positions with diagrams, controller buttons and slot IDs](docs/buttons.md)
- [Controller detection, custom spells, macro space, updates and restoring your bars](docs/setup.md)
- [What the advisor considers, command reference and fight reviews](docs/advisor.md)
- [Run the tests and build a release](Tests/README.md)

Built for WoW Forever's native interface (16001). This is a community project. The advisor uses estimates when the game hides information and cannot guarantee optimal damage.
