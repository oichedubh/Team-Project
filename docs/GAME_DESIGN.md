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
Mouse only, in a PC window.

| Input | What it does |
|-------|--------------|
| Click an upgrade button | Buy that upgrade if you have enough coins |
| Click the monster | A "cheer" hit: extra damage equal to 10% of the hero's Power (rounded, at least 1). At most 5 cheer hits count per second. Optional fun, never needed to progress |
| Click "Class" | Open the class screen to switch class (only between waves) |
| Click "Try boss again" | Appears after losing to a boss; sends the hero back to the boss wave |
| Esc | Pause menu (resume, sound on/off, quit) |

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

| Class | Health | Power (damage per hit) | Attack time | Special | Signature power (wave 5, 100 coins) |
|-------|--------|------------------------|-------------|---------|-------------------------------------|
| **Knight** (tough, slow) | 130 | 9 | 1.0 s | none | **Mighty Swing**: every 8 s, a hit for 5 × Power. Each level +1 × Power |
| **Ranger** (fast, fragile) | 80 | 6 | 0.6 s | none | **Hunter's Focus**: every 10 s, attack twice as fast for 3 s. Each level +0.5 s |
| **Alchemist** (rich, clever) | 100 | 8 | 1.0 s | +20% coins | **Fire Flask**: every 6 s, a hit for 3 × Power. Each level +0.5 × Power |

- The first time the game opens, show a class picker with the three heroes, their stats and their signature power.
- **Switching class**: free, from the "Class" button, only between waves. Stat upgrades, coins and Stone Ward and Lucky Charm are kept. Each class's signature power is unlocked and levelled separately.
- Upgrades add on top of the class's starting stats. Speed multiplies the class's attack time.

### Monsters (wave number = n, starting at 1)
| Stat | Formula | Wave 1 | Wave 10 (boss) |
|------|---------|--------|----------------|
| Health | 20 × 1.18^(n−1) | 20 | 88.71 × 10 = **887** |
| Damage per hit | 4 × 1.14^(n−1) | 4 | 13.01 × 1.25 = **16** |
| Attack time | 1.5 seconds | 1.5 s | 1.5 s |
| Coins dropped | 5 × 1.15^(n−1) | 5 | 17.59 × 10 = **176** |

**Rounding rule (everywhere in the game):** work everything out with decimals, apply every multiplier (boss, class, Lucky Charm), and round to a whole number **once, at the very end**, using Godot's `round()`. Boss: health × 10, damage × 1.25, coins × 10. A new monster type appears every 10 waves (see section 7) so progress is visible.

### Stat upgrades
Cost of the next level = base cost × growth^(level). Starting level is 0.

| Upgrade | Each level gives | Base cost | Growth |
|---------|------------------|-----------|--------|
| Power | +3 damage | 10 | 1.15 |
| Toughness | +20 health | 10 | 1.15 |
| Speed | attack time × 0.95 (never below 0.3 seconds) | 50 | 1.35 |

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
- Monster health grows 18% per wave, but a Power upgrade adds a flat +3, so the player must keep upgrading to keep up. This is what makes the boss walls appear.
- Rough check: beating the wave 10 boss in 30 s needs about Power level 10 and Toughness level 10, roughly 400 coins, which waves 1 to 9 give in a few minutes with a little farming.
- Aim (to check in testing): wave 10 boss beatable after about 5 minutes of play; wave 20 after about 20 minutes; wave 30 needs some offline time.
- If bosses are too hard, lower monster health growth from 1.18 to 1.16 first.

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

1. **Rounding**: see the rounding rule in section 5. Wave 10 boss: 887 health, 16 damage, 176 coins.
2. **Wave 10 margin**: boss damage is now × 1.25 (was × 1.5) so a hero with Power 10 and Toughness 10 survives about 30 s instead of 25 s. Rough check per class at Power 10 / Toughness 10: Knight kills in about 23 s, Ranger about 15 s, Alchemist about 23 s, and all survive past 26 s. Tune after testing.
3. **Hunter's Focus and the speed floor**: the 0.3 s floor applies to Speed upgrades only. Hunter's Focus halves the attack time on top of that, so it can go down to 0.15 s, never lower.
4. **Both knocked out on the same hit**: the hero wins. The monster counts as beaten and the hero is left on 1 health.
5. **Cheer hit damage**: 10% of Power, rounded, at least 1 (a new Knight does 1). Lowered from 25% because of point 6.
6. **Click limit**: at most 5 cheer hits count per second (ignore clicks less than 0.2 s after the last counted one). At most that adds about half of the hero's normal damage early on, and much less later.
7. **"Try boss again" mid-fight**: the current monster is dropped (no coins for it), the hero heals to full, and the boss wave starts with a fresh 30 s timer.
8. **Buying Toughness mid-fight**: adds 20 to both maximum and current health.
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

## Decided with Ciaran
- Godot 4.8, PC window (landscape), one hero with a choice of classes.
- Medieval fantasy theme (was a superhero camp; only names and looks changed, not the rules or numbers).
