# Game 5: The Tower

Box 5 on the start menu. An idle tower defence game: your tower stands in the middle and shoots by itself while shapes close in from every side. You decide what to upgrade. It always falls in the end; the aim is to get further each time.

## A run

- Enemies arrive for 26 seconds, then there's a 9-second breather, then the next wave starts whether or not the field is clear.
- The tower shoots the nearest enemy inside the dashed ring (its range). It won't waste shots on an enemy that bolts in the air will already finish off.
- Enemies that reach the tower hit it once a second. The run ends when its health reaches 0.
- Each wave has more and tougher enemies: see the wave table below.
- Every 10th wave is led by an **Overlord**, the boss.

## Two kinds of money

| Money | Comes from | Buys | After the run |
|-------|-----------|------|---------------|
| **Cash** ($) | beating enemies, surviving waves, interest | upgrades for this run | gone |
| **Coins** | sometimes from enemies, always from Overlords and survived waves | permanent upgrades in the **Workshop** | kept |

Workshop levels are where every later run starts. They don't make cash prices go up.

## Enemies

All kinds hit equally hard. Speed 1 is 46 pixels a second.

| Enemy | Looks like | From wave | Health | Speed | Mass | What it does |
|-------|-----------|-----------|--------|-------|------|--------------|
| **Drifter** | orange square | 1 | ×1 | ×1 | 1.05 | the ordinary one |
| **Dart** | yellow arrowhead | 3 | ×1 | its own, about ×2 to ×2.7 | 1.05 | fast |
| **Brute** | purple hexagon | 6 | ×5 | ×0.6 | 5.1 | slow and tough |
| **Spitter** | green triangle | 12 | ×1 | ×1.2 | 1.05 | stops at a distance and shoots |
| **Overlord** | big red star | every 10th | ×20 | ×0.4 | 13 | the boss, drops 10 coins |

Mass is how hard an enemy is to push: knockback moves it 45 pixels divided by its mass.

### Wave table

Waves 50, 114, 226 and 250 are Ciaran's balance targets (28 Dec). The game fills in the waves between them smoothly.

| Wave | Health | Hit | Drifter speed | Dart speed | Drifter / Dart / Brute / Spitter | Enemies |
|------|--------|-----|---------------|------------|----------------------------------|---------|
| 1 | 2 | 1 | 1.00 | 2.00 | 100 / 0 / 0 / 0% | 8 |
| 10 | 22 | 8 | 1.01 | 2.03 | 98 / 1 / 1 / 0% | 10 |
| 50 | 477 | 81 | 1.03 | 2.16 | 82 / 8 / 7 / 3% | 17 |
| 114 | 6,190 | 544 | 1.08 | 2.63 | 74 / 10 / 10 / 6% | 22 |
| 226 | 84,290 | 3,360 | 1.17 | 3.20 | 69 / 11 / 13 / 7% | 26 |
| 250 | 142,350 | 4,610 | 1.21 | 3.31 | 67 / 12 / 14 / 7% | 28 |

After wave 250 health and hits keep growing along the same curve, and the rest stays as it is.

## Upgrades

- **Attack:** Damage, Attack speed, Critical chance, Critical factor, Range, Multishot (chance to shoot 3 at once).
- **Defence:** Health, Health regen, Defence (ignores a share of each hit), Thorns (hurts enemies that touch the tower), Life steal, Knockback.
- **Utility:** Cash bonus, Cash per wave, Interest, Coin bonus, Coins per wave, Free upgrade (chance after each wave).

Hover over an upgrade (or stop on it with a controller) to see what it does and its next value.

## Controls

| Action | Keyboard / mouse | Controller |
|--------|------------------|------------|
| Buy an upgrade | click it, or 1 to 6 | d-pad or stick, then A |
| Change tab | click it, or Q / E | LB / RB |
| Game speed (×1, ×1.5, ×2, ×3) | the - and + buttons or keys | X |
| Pause / carry on | Esc | Start (B also works) |

## Screens

- **Workshop** (the game opens here): spend coins, then Start run.
- **Playing**: the field on the left, upgrades on the right.
- **Paused**: Resume, Give up (back to the Workshop, coins kept), All games.
- **The tower has fallen**: the wave reached, enemies beaten and coins earned, then Workshop, Play again or All games.

Coins, Workshop levels and the best wave are saved in `settings.cfg`. A run itself isn't saved: leaving ends it, but its coins are kept.

## Tuning

All the numbers are in `game/scripts/game_settings.gd` under "Game 5: The Tower". To see how a change affects difficulty, run the practice player, which plays 20 runs in a row and prints how far each got:

```
godot --headless --path game -s res://tests/tower_balance.gd
```

Three practice games with the current numbers: the first runs fall at the Overlords on waves 10 and 20, wave 30 comes around run 5 or 6, wave 100 around run 13 or 14 and wave 250 around runs 18 to 20. The Overlord waves are the walls it gets stuck at, as intended. To make that climb work with Ciaran's enemy numbers, Damage, Health and Health regen now gain an extra 1.5% a level instead of 3%.

A long run takes a while: a wave is 35 seconds at ×1, so wave 250 is nearly 2 and a half hours, or about 50 minutes at ×3.

## Ideas for later

- More enemy kinds, such as ones that shield others or heal by attacking.
- A wave information screen showing the current enemy numbers.
- Saving a run in progress, now that good runs are long.
- Coins for time away, like Gatewarden.
- Tougher tiers with better coin rewards, unlocked by reaching a wave.
- Buying several levels at once.
- Special weapons to unlock, such as mines or a slowing field.
