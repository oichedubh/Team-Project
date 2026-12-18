# Game design: Gatewarden

Kept up to date by Paul (`paul-game-designer`). All numbers are **starting values, tune after testing**.

**Engine: Godot 4.8** (2D), matching the starter project in `game/`. **Genre**: idle auto-battler. The game is an original design; it borrows only the general genre idea (fights happen by themselves, you spend what you earn on upgrades, progress continues while you're away).

## 1. Pitch
You are the newest warden of a small village gate at the edge of a dark forest. Pick your hero's class, and they hold the gate against wave after wave of monsters all by themselves; you spend the gold the monsters drop on training and new special powers, and the hero keeps earning even while the game is closed.

## 2. Core loop
0. Pick a hero class (you can switch later).
1. The hero automatically fights the monster in front of them.
2. Beaten monsters drop coins.
3. You spend coins on upgrades (stronger, tougher, faster) and special powers.
4. Waves get harder; every 10th wave is a boss.
5. If the hero loses, they drop back a wave and keep earning until you've upgraded enough to push on.
6. Close the game, come back later, collect "while you were away" coins.

## 3. Controls
Mouse, in a PC window, or a controller (gamepad). Both work at any time; using one hides the other's highlights.

| Input | What it does |
|-------|--------------|
| Click an upgrade button | Buy that upgrade if you have enough coins |
| Click the monster | A "cheer" hit: extra damage equal to 10% of the hero's Power (rounded, at least 1). At most 5 cheer hits count per second. Optional fun, never needed to progress |
| Click "Class" | Open the class screen to switch class (only between waves) |
| Click "Try boss again" | Appears after losing to a boss; sends the hero back to the boss wave |
| Esc | Pause menu (resume, sound on/off, quit) |

**Controller** (Xbox names; other pads use the same positions). Using any controller button shows a white frame round one button on screen.

| Button | What it does |
|--------|--------------|
| D-pad or left stick | Move the frame to the next button in that direction (holds repeat). It stays on the screen at the front |
| A | Press the framed button (buy, equip, choose...) |
| B | Back: close the Character or Equipment screen, the class screen (not on first launch), a pop-up menu, or the pause menu |
| X | Cheer hit on the monster (same limits as clicking). Only when no screen is open over the fight |
| Y | On an inventory item or bag: its options (like right-click) |
| LB / RB | Switch between the Combat, Character and Equipment screens |
| Right stick | Scroll long lists (the inventory, the character stats) |
| Start | Pause menu, which also lists these buttons |

Leaving the frame on a button for a moment shows its tooltip. The keyboard can do the same: arrow keys move, Enter or Space presses, C cheers, Q / E switch screens.

## 4. Rules
- **No game over.** Losing a fight just moves the hero back one wave. This is an idle game: progress always goes up.
- **Waves**: each wave is 5 monsters, one at a time. Beat all 5 to go to the next wave.
- **Boss waves**: every 10th wave (10, 20, 30, ...) is one boss with a 30-second timer. Beat it in time to continue. If the timer runs out or the hero is knocked out, the hero goes back to the previous wave and keeps fighting it on repeat ("farming") until you click "Try boss again".
- **Healing**: the hero heals to full between waves (not between monsters inside a wave).
- **Losing a normal wave**: the hero heals and restarts the previous wave.
- **Scoring**: there is no score; progress is shown by **Best wave reached** and total coins earned.
- **Saving**: auto-save every 10 seconds and when the game closes, to `user://save.json`.

## 5. Objects

Screen: 1280 × 720 pixels, landscape PC window (16:9, so it scales cleanly with the starter project's `canvas_items` stretch mode). Set in Project Settings → Display → Window.

Layout, top to bottom:
- **Top bar** (full width, about 80 px): coins, current wave, best wave, "Class" button.
- **Arena** (left, about 800 × 640 px): hero on the left, monster on the right, each with a health bar and damage numbers that float up.
- **Upgrade panel** (right, about 480 × 640 px): three stat buttons and three special power slots.

### The hero and classes
There is one hero at a time, but you choose their **class**. Each class has different starting stats and its own signature special power (it takes the first special power slot).

| Class | Health | Power (base damage) | Base attack time | Special | Signature power (wave 5, 100 coins) |
|-------|--------|---------------------|------------------|---------|-------------------------------------|
| **Knight** (tough, slow) | 130 | 33 | 3.0 s | none | **Mighty Swing**: every 8 s, a hit for 5 × Power. Each level +1 × Power |
| **Ranger** (fast, fragile) | 90 | 18 | 2.4 s | none | **Hunter's Focus**: every 10 s, attack twice as fast for 3 s. Each level +0.5 s |
| **Alchemist** (rich, clever) | 100 | 30 | 3.0 s | +20% coins | **Fire Flask**: every 6 s, a hit for 3 × Power. Each level +0.5 × Power |

- The first time the game opens, show a class picker with the three heroes, their stats and their signature power.
- **Switching class**: free, from the "Class" button, only between waves. Stat upgrades, coins and Stone Ward and Lucky Charm are kept. Each class's signature power is unlocked and levelled separately.
- Upgrades build on the class's starting stats (formulas in "Stat upgrades" below). Speed multiplies the class's attack time.

### Skills
A **skill** is how the hero attacks. Its numbers are shares of the hero's base stats. Every hero starts with one skill:

| Skill | Damage | Attack speed | Knight / Alchemist | Ranger |
|-------|--------|--------------|--------------------|--------|
| **Default attack** | 100% of Power | 90% of base speed | a hit every 3 / 0.9 = **3.33 s** | every 2.4 / 0.9 = **2.67 s** |

- Base attack speed is 1 hit every 3 seconds (Ranger keeps its 0.8× "fast" time, 2.4 s).
- Speed upgrades and the 0.3 s floor apply to the base time first; the skill then slows it to 90% (so the fastest Default attack is 0.33 s). Hunter's Focus halves the result.
- Special powers ("× Power") and cheer hits use plain Power, not the skill's damage share.
- More skills can be added later in `GameSettings.SKILLS`.

### Monsters (wave number = n, starting at 1)
| Stat | Formula | Wave 1 | Wave 10 (boss) |
|------|---------|--------|----------------|
| Health | 30 × 1.18^(n−1) | 30 | 133.06 × 10 = **1,331** |
| Damage per hit | 4 × 1.13^(n−1) | 4 | 12.02 × 1.25 = **15** |
| Attack time | 1.5 seconds | 1.5 s | 1.5 s |
| Coins dropped | 3 × 1.15^(n−1) | 3 | 10.55 × 10 = **106** |

**Rounding rule (everywhere in the game):** work everything out with decimals, apply every multiplier (boss, class, Lucky Charm), and round to a whole number **once, at the very end**, using Godot's `round()`. Boss: health × 10, damage × 1.25, coins × 10. A new monster type appears every 10 waves (see section 7) so progress is visible.

### Stat upgrades
Cost of the next level = base cost × growth^(level). Starting level is 0.

| Upgrade | Each level gives | Base cost | Growth |
|---------|------------------|-----------|--------|
| Power | +11 damage, then the total × 1.02 | 10 | 1.15 |
| Toughness | +20 health, then the total × 1.02 | 10 | 1.15 |
| Speed | attack time × 0.95 (never below 0.3 seconds) | 50 | 1.35 |

As formulas: Power = (class Power + 11 × level) × 1.02^level, and Health = (class Health + 20 × level) × 1.02^level. The small 2% growth on top of the flat bonus lets the hero keep pace with monsters in later waves.

### Special powers
Each fires automatically on its own timer during fights. Unlock by reaching the wave **and** paying the cost. Each can then be levelled up.

| Power | Unlocks at | Cost | What it does | Each level |
|-------|-----------|------|--------------|------------|
| Class signature power | Wave 5 | 100 | See the class table above | Cost × 1.6 per level |
| Stone Ward | Wave 15 | 1,000 | Every 15 s, blocks all damage for 3 s | +0.5 s shield (cost × 1.8) |
| Lucky Charm | Wave 25 | 5,000 | +50% coins | +25% more per level (cost × 2) |

Show each power's cooldown as a ring filling up around its icon.

### While you were away (offline earnings)
- When the game opens, work out how long it was closed (cap at 8 hours).
- Coins earned = seconds away × (coins per second) × 0.5.
- "Coins per second": keep a running average of coins earned over the last 60 seconds of play and save it.
- Show a pop-up: "While you were away, your hero earned 1,234 coins!" with a "Collect" button.

## 6. Levels and difficulty
There are no hand-made levels: difficulty comes from the formulas above.
- Monster health grows 18% and damage 12% per wave. Power and Toughness grow by a flat amount plus 2% per level, so the player must keep upgrading to keep up. This is what makes the boss walls appear.
- (Numbers in this paragraph are from before balance pass 2; see that section for the current simulation.) Simulated check (a bot that always buys the cheapest upgrade, with signature powers and Stone Ward): Knight reaches the wave 10 boss win at about 5 minutes and wave 20 at about 18 minutes; Alchemist about the same; Ranger a little faster (about 4.5 and 15 minutes). Wave 30 takes over 90 minutes of active play, so it needs offline time. Without special powers, wave 20 takes about 35 minutes, so powers matter.
- Aim (to check in testing): wave 10 boss beatable after about 5 minutes of play; wave 20 after about 20 minutes; wave 30 needs some offline time.
- If bosses are too hard, lower monster damage growth from 1.13 to 1.12 first; if too easy, raise it to 1.14. `tools/balance/sim.py` re-runs the pacing simulation.

## 7. Look and sound brief (for Steve)
- **Mood**: storybook medieval fantasy. Warm and adventurous, more fairy tale than grim. Nothing gory: beaten monsters vanish in a puff of smoke and drop gold.
- **Palette ideas**: stone grey village gate and wooden palisade, dark forest greens behind, warm torchlight oranges, each class with its own colour (Knight steel and royal blue, Ranger forest green and brown, Alchemist purple and gold), monsters in earthy greens and browns with a new type every 10 waves, shiny gold coins.
- **Sprites needed**: hero in three class looks: Knight (armour, sword and shield), Ranger (hooded, bow), Alchemist (robes, satchel of flasks); each idle, attack, hurt, 2 frames each. Monsters, one new type every 10 waves: goblin (waves 1–9), wolf (11–19), bog troll (21–29), stone golem (31–39), then repeat with a darker tint; each idle, hit, beaten. Boss for each type, bigger and crowned or armoured (Goblin Chief, Alpha Wolf, Troll King, Golem Lord). Gold coin, three special power icons, gate background, wooden-and-parchment buttons and health bars.
- **Sounds needed**: sword clang, arrow thwip, monster grunt and smoke "poof" when beaten, coin "clink", upgrade bought "ding", boss war-horn, Mighty Swing whoosh-thud, Hunter's Focus bowstring hum, Fire Flask smash and fizz, ward shimmer, "while you were away" fanfare. Optional: a short lute-and-drum music loop.
- **Formats**: PNG for sprites, `.wav` for sound effects, `.ogg` for music.

## 8. First playable version
The smallest version worth building:
- Hero vs monster auto-fight with health bars and floating damage numbers.
- Waves with the formulas above, boss every 10 waves, drop back on losing.
- Coins and the three stat upgrades.
- One class (Knight) only; the class picker and the other two classes come next.
- Plain coloured rectangles and labels instead of art, no sound.

Then, in this order: classes and the class picker, saving, special powers, offline earnings, Steve's art, sound.

Suggested Godot scenes for Dave: `Main` (game flow and saving), `Battle` (fight logic and timers), `Fighter` (shared by hero and monster: health, damage, attack timer), `ClassPicker` (choose or switch class), a `HeroClass` Resource per class holding its stats, `UpgradePanel` (buttons), `HUD` (top bar). Keep every number above in one `GameSettings` script so it's easy to tune.

## 9. Later ideas
- **Retire and restart**: after wave 50, retire the hero for "Crowns of Honour" that give a permanent +10% coins each, then start again from wave 1 (a "prestige" system).
- More classes (a healer, a shape-shifter).
- More special powers and monster types (shielded monsters, healing monsters).
- Achievements ("Beat 1,000 monsters").
- Phone export.

## Clarifications (answers to Mike's test plan questions)
These settle the gaps Mike found. Where this section and an earlier one disagree, this section wins.

1. **Rounding**: see the rounding rule in section 5. Wave 10 boss: 1,331 health, 15 damage, 106 coins (after balance pass 2 below).
2. **Wave 10 margin**: boss damage is × 1.25 (was × 1.5). See section 6 for the simulated pacing after the balance pass.
3. **Hunter's Focus and the speed floor**: the 0.3 s floor applies to Speed upgrades only. Hunter's Focus halves the attack time on top of that, so it can go down to 0.15 s, never lower.
4. **Both knocked out on the same hit**: the hero wins. The monster counts as beaten and the hero is left on 1 health.
5. **Cheer hit damage**: 3% of Power, rounded, at least 1 (a new Knight does 1). Was 10% before balance pass 2 raised Power; 25% before that, because of point 6.
6. **Click limit**: at most 5 cheer hits count per second (ignore clicks less than 0.2 s after the last counted one). At most that adds about half of the hero's normal damage early on, and much less later.
7. **"Try boss again" mid-fight**: the current monster is dropped (no coins for it), the hero heals to full, and the boss wave starts with a fresh 30 s timer.
8. **Buying Toughness mid-fight**: current health goes up by the same amount as maximum health.
9. **Coin bonuses**: they add together. Alchemist +20% and Lucky Charm +50% gives +70% (× 1.7). Each Lucky Charm level adds another +25%.
10. **Coins per second with under 60 s played**: average over the time played so far. If nothing has been earned yet, it's 0, so no offline coins.
11. **Closing mid-fight (including a boss)**: the fight in progress isn't saved. On reopening, the hero starts the same wave again from monster 1 at full health; for a boss wave that means a fresh 30 s timer.
12. **Losing on wave 1**: the hero stays on wave 1. The wave number is never below 1.
13. **"Best wave"** only ever goes up.
14. **Class button mid-wave**: you can choose a class at any time, but the switch happens when the current wave ends. Show "Switching after this wave".
15. **First launch class picker**: can't be closed without choosing a class.
16. **Special power timers**: they only count down while a monster is on screen, and they restart from empty at the start of each wave and after the hero loses.
17. **Pause**: the pause menu covers the screen; upgrades can't be bought while paused. Everything stops, including the boss timer and power timers.
18. **Big numbers**: show with commas up to 999,999, then as 1.2M, 3.4B, 5.6T.
19. **Computer clock set backwards**: treat negative time away as 0.

## Balance pass 1 (after Mike's first QA run)
Mike found the wave 10 boss fell in about 2 minutes (aim: 5) and the wave 20 boss was a wall, because Toughness added a flat +20 while monster damage grew 14% a wave. Changes:
- Monster health base 20 → **30** (growth unchanged at 18%).
- Monster damage growth 14% → **12%** a wave.
- Monster coins base 5 → **3**.
- Power and Toughness levels now also give **+2%** on top of the flat bonus (compounding).
- Ranger 80 health / 6 Power / 0.6 s → **90 / 5 / 0.8 s**, because fast attacks made every Power level worth much more.

## Balance pass 2 (Default attack skill)
Ciaran set the hero's base attack speed to 1 hit every 3 s and added the Default attack skill (100% damage, 90% speed, so a hit every 3.33 s). That cut the hero's normal damage per second to about a third, and a simulation put the wave 10 boss at about 35–40 minutes. To get back near the aim (wave 10 in about 5 minutes, wave 20 in about 20):
- Class Power: Knight 9 → **33**, Ranger 5 → **18**, Alchemist 8 → **30** (about × 3.7, so hits are bigger but slower).
- Power upgrade: +3 → **+11** a level (same × 3.7).
- Gear Power (added later by the equipment system): base 1 → **3.7** and the flat "+Power" attribute 0.4 → **1.5** a tier, so gear keeps the same share of the hero's damage.
- Monster damage growth 12% → **13%** a wave, because special powers ("× Power") got relatively stronger with the bigger Power numbers and made waves 20–30 too quick.
- Cheer hit 10% → **3%** of Power, so clicking stays about half of normal damage, not more than it.
- Simulated (bot buys the cheapest upgrade, uses powers, no clicking): wave 10 boss at about 6 / 5 / 5 minutes (Knight / Ranger / Alchemist), wave 20 at about 16 / 23 / 13, wave 30 at about 56 / 86 / 60. Paul and Mike: worth checking the Alchemist's wave 20 (a bit quick) in play.

## Decided with Ciaran
- Godot 4.8, PC window (landscape), one hero with a choice of classes.
- Medieval fantasy theme (was a superhero camp; only names and looks changed, not the rules or numbers).
