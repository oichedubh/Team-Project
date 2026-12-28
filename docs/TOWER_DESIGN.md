# Game 5: The Tower

Box 5 on the start menu. An idle tower defence game: your tower stands in the middle and shoots by itself while shapes close in from every side. You decide what to upgrade. It always falls in the end; the aim is to get further each time.

## A run

- Enemies arrive for 20 seconds, then there's a 4-second breather, then the next wave starts whether or not the field is clear.
- The tower shoots the nearest enemy inside the dashed ring (its range). It won't waste shots on an enemy that bolts in the air will already finish off.
- Enemies that reach the tower hit it once a second. The run ends when its health reaches 0.
- Each wave has more enemies (up to 45). Their health grows 13% a wave and their hits 11%.
- Every 10th wave is led by an **Overlord**, the boss.

## Two kinds of money

| Money | Comes from | Buys | After the run |
|-------|-----------|------|---------------|
| **Cash** ($) | beating enemies, surviving waves, interest | upgrades for this run | gone |
| **Coins** | sometimes from enemies, always from Overlords and survived waves | permanent upgrades in the **Workshop** | kept |

Workshop levels are where every later run starts. They don't make cash prices go up.

## Enemies

| Enemy | Looks like | From wave | What it does |
|-------|-----------|-----------|--------------|
| **Drifter** | orange square | 1 | the ordinary one |
| **Dart** | yellow arrowhead | 3 | fast but weak |
| **Brute** | purple hexagon | 6 | slow, 4 times the health, hits hard |
| **Spitter** | green triangle | 12 | stops at a distance and shoots |
| **Overlord** | big red star | every 10th | 16 times the health, can't be pushed back, drops 10 coins |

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

All the numbers are in `game/scripts/game_settings.gd` under "Game 5: The Tower". To see how a change affects difficulty, run the practice player, which plays 15 runs in a row and prints how far each got:

```
godot --headless --path game -s res://tests/tower_balance.gd
```

With the current numbers it reaches wave 10 to 20 in its first few runs (4 to 8 minutes each at ×1), wave 30 around run 5 or 6 and wave 60 around run 15. The Overlord waves are the walls it gets stuck at, as intended.

## Ideas for later

- Coins for time away, like Gatewarden.
- Tougher tiers with better coin rewards, unlocked by reaching a wave.
- Buying several levels at once.
- Special weapons to unlock, such as mines or a slowing field.
