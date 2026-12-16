# Game design: Cape Camp

Kept up to date by Paul (`paul-game-designer`). All numbers are **starting values, tune after testing**.

**Engine: Godot 4** (2D). **Genre**: idle auto-battler. The game is an original design; it borrows only the general genre idea (fights happen by themselves, you spend what you earn on upgrades, progress continues while you're away).

## 1. Pitch
You run a tiny summer camp for brand-new superheroes. Your rookie hero fights wave after wave of mischievous wind-up robots all by themselves; you spend the coins they drop on training and new superpowers, and the hero keeps earning even while the game is closed.

## 2. Core loop
1. The hero automatically fights the robot in front of them.
2. Beaten robots drop coins.
3. You spend coins on upgrades (stronger, tougher, faster) and superpowers.
4. Waves get harder; every 10th wave is a boss.
5. If the hero loses, they drop back a wave and keep earning until you've upgraded enough to push on.
6. Close the game, come back later, collect "while you were away" coins.

## 3. Controls
Mouse only (works with a touchscreen later with no changes).

| Input | What it does |
|-------|--------------|
| Click an upgrade button | Buy that upgrade if you have enough coins |
| Click the robot | A "cheer" hit: extra damage equal to 25% of the hero's Power. Optional fun, never needed to progress |
| Click "Try boss again" | Appears after losing to a boss; sends the hero back to the boss wave |
| Esc | Pause menu (resume, sound on/off, quit) |

## 4. Rules
- **No game over.** Losing a fight just moves the hero back one wave. This is an idle game: progress always goes up.
- **Waves**: each wave is 5 robots, one at a time. Beat all 5 to go to the next wave.
- **Boss waves**: every 10th wave (10, 20, 30, ...) is one boss with a 30-second timer. Beat it in time to continue. If the timer runs out or the hero is knocked out, the hero goes back to the previous wave and keeps fighting it on repeat ("farming") until you click "Try boss again".
- **Healing**: the hero heals to full between waves (not between robots inside a wave).
- **Losing a normal wave**: the hero heals and restarts the previous wave.
- **Scoring**: there is no score; progress is shown by **Best wave reached** and total coins earned.
- **Saving**: auto-save every 10 seconds and when the game closes, to `user://save.json`.

## 5. Objects

Screen: 720 × 1280 pixels (portrait, phone-shaped, so it can go to mobile later). Set in Project Settings → Display → Window.

Layout, top to bottom:
- **Top bar** (about 120 px): coins, current wave, best wave.
- **Arena** (about 600 px): hero on the left, robot on the right, each with a health bar and damage numbers that float up.
- **Upgrade panel** (the rest): three stat buttons and three superpower slots.

### The hero
| Stat | Starting value |
|------|----------------|
| Health | 100 |
| Power (damage per hit) | 10 |
| Attack time | 1.0 second between hits |

### Robots (wave number = n, starting at 1)
| Stat | Formula | Wave 1 | Wave 10 (boss) |
|------|---------|--------|----------------|
| Health | 20 × 1.18^(n−1) | 20 | about 89, ×10 for boss = 890 |
| Damage per hit | 4 × 1.14^(n−1) | 4 | about 13, ×1.5 for boss = 20 |
| Attack time | 1.5 seconds | 1.5 s | 1.5 s |
| Coins dropped | 5 × 1.15^(n−1), rounded | 5 | about 18, ×10 for boss = 176 |

Round health, damage and coins to whole numbers. Boss: health × 10, damage × 1.5, coins × 10. Robots change colour every 10 waves so progress is visible.

### Stat upgrades
Cost of the next level = base cost × growth^(level). Starting level is 0.

| Upgrade | Each level gives | Base cost | Growth |
|---------|------------------|-----------|--------|
| Power | +3 damage | 10 | 1.15 |
| Toughness | +20 health | 10 | 1.15 |
| Speed | attack time × 0.95 (never below 0.3 seconds) | 50 | 1.35 |

### Superpowers
Each fires automatically on its own timer during fights. Unlock by reaching the wave **and** paying the cost. Each can then be levelled up.

| Power | Unlocks at | Cost | What it does | Each level |
|-------|-----------|------|--------------|------------|
| Thunder Clap | Wave 5 | 100 | Every 8 s, a hit for 5 × Power | +1 × Power (cost × 1.6) |
| Bubble Shield | Wave 15 | 1,000 | Every 15 s, blocks all damage for 3 s | +0.5 s shield (cost × 1.8) |
| Magnet Hands | Wave 25 | 5,000 | All coins dropped × 1.5 | +0.25 × coins (cost × 2) |

Show each power's cooldown as a ring filling up around its icon.

### While you were away (offline earnings)
- When the game opens, work out how long it was closed (cap at 8 hours).
- Coins earned = seconds away × (coins per second) × 0.5.
- "Coins per second": keep a running average of coins earned over the last 60 seconds of play and save it.
- Show a pop-up: "While you were away, your hero earned 1,234 coins!" with a "Collect" button.

## 6. Levels and difficulty
There are no hand-made levels: difficulty comes from the formulas above.
- Robot health grows 18% per wave, but a Power upgrade adds a flat +3, so the player must keep upgrading to keep up. This is what makes the boss walls appear.
- Rough check: beating the wave 10 boss in 30 s needs about Power level 10 and Toughness level 10, roughly 400 coins, which waves 1 to 9 give in a few minutes with a little farming.
- Aim (to check in testing): wave 10 boss beatable after about 5 minutes of play; wave 20 after about 20 minutes; wave 30 needs some offline time.
- If bosses are too hard, lower robot health growth from 1.18 to 1.16 first.

## 7. Look and sound brief (for Steve)
- **Mood**: bright, cheerful, Saturday-morning comic. Friendly, nothing scary or violent: robots pop into springs and bolts, not explode.
- **Palette ideas**: sky blue and grass green camp background, a bold red-and-yellow hero cape, robots in tin grey with a different accent colour every 10 waves (orange, teal, purple, ...), gold coins.
- **Sprites needed**: hero (idle, hit, hurt, 2 frames each), robot (idle, hit, broken), boss robot (bigger), coin, three superpower icons, simple camp background, buttons and health bars.
- **Sounds needed**: punch "thwack", robot "boing" when beaten, coin "clink", upgrade bought "ding", boss alarm, Thunder Clap crack, shield "bloop", "while you were away" jingle. Optional: a short upbeat music loop.
- **Formats**: PNG for sprites, `.wav` for sound effects, `.ogg` for music.

## 8. First playable version
The smallest version worth building:
- Hero vs robot auto-fight with health bars and floating damage numbers.
- Waves with the formulas above, boss every 10 waves, drop back on losing.
- Coins and the three stat upgrades.
- Plain coloured rectangles and labels instead of art, no sound.

Then, in this order: saving, superpowers, offline earnings, Steve's art, sound.

Suggested Godot scenes for Dave: `Main` (game flow and saving), `Battle` (fight logic and timers), `Fighter` (shared by hero and robot: health, damage, attack timer), `UpgradePanel` (buttons), `HUD` (top bar). Keep every number above in one `GameSettings` script so it's easy to tune.

## 9. Later ideas
- **Retire and restart**: after wave 50, retire the hero for "Camp Stars" that give a permanent +10% coins each, then start again from wave 1 (a "prestige" system).
- A squad of up to 3 heroes fighting together.
- More superpowers and robot types (shielded robots, healing robots).
- Achievements ("Beat 1,000 robots").
- Phone export.

## Open questions for Ciaran
- Is portrait (phone-shaped) right, or would you rather a wide PC window?
- One hero to start, with a squad as a later idea: is that the right level of simple?
- Which Godot version do you have installed? I've assumed Godot 4.
