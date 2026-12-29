# Game 5: The Tower

Box 5 on the start menu. An idle tower defence game: your tower stands in the middle and shoots by itself while shapes close in from every side. You decide what to upgrade. It always falls in the end; the aim is to get further each time.

## A run

- Enemies arrive for 26 seconds, then there's a 9-second breather, then the next wave starts whether or not the field is clear.
- The tower shoots the nearest enemy inside the dashed ring (its range). It won't waste shots on an enemy that bolts in the air will already finish off.
- Enemies that reach the tower hit it once a second. The run ends when its health reaches 0.
- Each wave has more and tougher enemies: see the wave table below.
- Every 10th wave is led by an **Overlord**, the boss.

## Main menu

The game opens here. It shows your coins, a close-up of the tower, and:

- **Milestones**: see below. The button says how many are ready to claim.
- **Total coin bonus**: what every coin you earn is multiplied by (Coin bonus in the Workshop × Coins in the Lab × the Treasure map card × the tier).
- **Difficulty**: pick a tier, and see your highest wave on it.
- **Start battle**, or **Resume battle** when a run is saved. **New run** then sits under it, and asks before ending the saved run.
- Tabs for the **Workshop**, **Lab** and **Cards**, a cog for **Settings**, and **All games**.

The layout follows Ciaran's screenshot. The icons and the tower are our own, drawn in code. Ads, a shop, gems, tournaments, events, guilds, leaderboards and mail are left out.

## Difficulty tiers

Reaching wave 100 on a tier opens the next one. Our own numbers:

| Tier | Enemy health | Enemy hits | Coins |
|------|--------------|------------|-------|
| 1 | ×1 | ×1 | ×1 |
| 2 | ×4 | ×3 | ×1.5 |
| 3 | ×12 | ×7 | ×2 |
| 4 | ×40 | ×18 | ×2.75 |
| 5 | ×130 | ×45 | ×3.5 |
| 6 | ×400 | ×110 | ×5 |

A saved run keeps the tier it started on. In a test with one upgraded tower, tiers 2, 4 and 6 all paid 15 to 30% more coins a minute than tier 1, in shorter runs.

## Milestones

One-off rewards the first time you reach a wave, on every tier. There are two columns and both are free: the second is a paid pass in the game the screenshots came from, and Ciaran asked for it as a free extra. Tier 1:

| Wave | Reward | Bonus |
|------|--------|-------|
| 10 | 40 coins | 50 coins |
| 20 | 1 card* | 1 card* |
| 30 | opens the Lab | 1 card* |
| 40 | 150 coins | 300 coins |
| 50 | 1 card* | 1 card* |
| 60 | 300 coins* | 1 card* |
| 70 | 400 coins* | 600 coins |
| 80 | 1,500 coins | 8,000 coins |
| 90 | 1 card* | 1 card* |
| 100 | opens tier 2 | 3 cards* |
| 150 | Lab speed +3 levels* | 2,500 coins |
| 200 | 1 card* | 1 card* |
| 250 | 10,000 coins* | 30,000 coins |
| 300 | 1 card* | 1 card* |
| 400 | 25,000 coins* | 100,000 coins |
| 500 | 1 card* | 2 cards* |
| 750, 1000, 1250, 2000 | 2 cards* | 2 cards* |
| 1500 | 100,000 coins* | 200,000 coins* |
| 2500 | 300,000 coins* | 200,000 coins* |
| 4500 | 500,000 coins* | 300,000 coins* |

Rewards marked * are our swaps, for things this game doesn't have: gems became cards, stones became coins, and the tournament, event, extra statistics, presets, skin and relic became coins. The rest are the numbers in the screenshots.

Higher tiers use the same list with coins multiplied by the tier's coin bonus. There, wave 30 gives a card, and wave 100 on the last tier gives 3 cards.

The Lab opens at wave 30 on tier 1. Anyone who used the Lab before this rule keeps it.

## Two kinds of money

| Money | Comes from | Buys | After the run |
|-------|-----------|------|---------------|
| **Cash** ($) | beating enemies, surviving waves, interest | upgrades for this run | gone |
| **Coins** | sometimes from enemies, always from Overlords and survived waves | permanent upgrades in the **Workshop**, research in the **Lab**, more card slots | kept |

Workshop levels are where every later run starts. They don't make cash prices go up.

## Enemies

These kinds all hit equally hard. Speed 1 is 46 pixels a second.

| Enemy | Looks like | From wave | Health | Speed | Mass | What it does |
|-------|-----------|-----------|--------|-------|------|--------------|
| **Drifter** | orange square | 1 | ×1 | ×1 | 1.05 | the ordinary one |
| **Dart** | yellow arrowhead | 3 | ×1 | its own, about ×2 to ×3.2 | 1.05 | fast |
| **Brute** | purple hexagon | 6 | ×5 | ×0.6 | 5.1 | slow and tough |
| **Spitter** | green triangle | 12 | ×1 | ×1.2 | 1.05 | stops at a distance and shoots |
| **Overlord** | big red star | every 10th | ×20 | ×0.4 | 13 | the boss, drops 10 coins |

Mass is how hard an enemy is to push: knockback moves it 45 pixels divided by its mass.

### Rare late enemies

Each of these starts to appear after wave 451 and is about 1 in 300 enemies (0.33%) from wave 502, so one of the three turns up about every 3 waves. They come on top of the shares in the wave table. Their health, hits, speed, mass and chance are from Ciaran's wave 502 target; what they do is our own design. All three are almost impossible to push back, and each drops 3 coins.

| Enemy | Looks like | Health | Hit | Speed | Mass | What it does |
|-------|-----------|--------|-----|-------|------|--------------|
| **Leech** | pink crescent | ×2 | ×1 | ×0.4 | 200 | heals 15% of its full health each time it hits the tower |
| **Splitter** | blue ball of triangles | ×2 | ×0.5 | ×0.6 | 200 | breaks into 3 fast little Shards when beaten (half a Drifter's health and hit each) |
| **Lancer** | white needle | ×1 | ×2 | ×0.4 | 500 | stops at a distance, charges for 2.5 seconds, then fires a beam |

### Wave table

Waves 50, 114, 226, 250, 451, 502 and 525 are Ciaran's balance targets. The game fills in the waves between them smoothly.

| Wave | Health | Hit | Drifter speed | Dart speed | Drifter / Dart / Brute / Spitter | Enemies |
|------|--------|-----|---------------|------------|----------------------------------|---------|
| 1 | 2 | 1 | 1.00 | 2.00 | 100 / 0 / 0 / 0% | 8 |
| 10 | 22 | 8 | 1.01 | 2.03 | 98 / 1 / 1 / 0% | 10 |
| 50 | 477 | 81 | 1.03 | 2.16 | 82 / 8 / 7 / 3% | 17 |
| 114 | 6,190 | 544 | 1.08 | 2.63 | 74 / 10 / 10 / 6% | 22 |
| 226 | 84,290 | 3,360 | 1.17 | 3.20 | 69 / 11 / 13 / 7% | 26 |
| 250 | 142,350 | 4,610 | 1.21 | 3.31 | 67 / 12 / 14 / 7% | 28 |
| 451 | 2,539,500 | 27,620 | 1.35 | 4.33 | 62 / 13 / 16 / 9% | 32 |
| 502 | 4,563,500 | 39,250 | 1.37 | 4.70 | 62 / 13 / 16 / 9% | 32 |
| 525 | 5,514,500 | 45,030 | 1.38 | 4.73 | 62 / 13 / 16 / 9% | 32 |

After wave 525 health and hits keep rising along the same curve, and speeds rise gently (a Dart gains about 0.13 every 100 waves). The mix and the number of enemies stay as they are.

## Upgrades

- **Attack:** Damage, Attack speed, Critical chance, Critical factor, Range, Multishot (chance to shoot 3 at once).
- **Defence:** Health, Health regen, Defence (ignores a share of each hit), Thorns (hurts enemies that touch the tower), Life steal, Knockback.
- **Utility:** Cash bonus, Cash per wave, Interest, Coin bonus, Coins per wave, Free upgrade (chance after each wave).

Hover over an upgrade (or stop on it with a controller) to see what it does and its next value.

## The Lab

The Lab opens at wave 30. Research costs coins and takes real time. It carries on during runs and while the game is closed, and its bonus is permanent. You can start research at any time, even in the middle of a run.

- 8 kinds: Damage, Health, Health regen, Cash and Coins (+2% a level), Attack speed (+1%), Starting cash (+$20) and Lab speed (research 5% faster). Each has 30 levels, except Lab speed with 20.
- The first level takes 5 minutes. Each level takes 20% longer than the last, up to a day, and costs 25% more coins.
- One piece of research runs at a time. A second slot costs 200 coins and a third 2,000.

The Lab goes by the computer's clock, so moving the clock forward finishes research early. That's fine for a game you play by yourself.

## Cards

Every Overlord you beat drops one random card. Copies of the same card level it up: levels 2 to 5 need 3, 6, 10 and 15 copies in total. Spare copies after that pay 25 coins.

Equip cards in the Workshop; they work for the whole run and can't be changed until it ends. You start with 2 slots. More cost 150, 1,000 and 5,000 coins, up to 5.

| Card | Rarity | What it does | Level 1 | Level 5 |
|------|--------|--------------|---------|---------|
| **Keen edge** | common | Damage | ×1.20 | ×1.60 |
| **Thick walls** | common | Health | ×1.20 | ×1.60 |
| **Fresh mortar** | common | Health regen | ×1.30 | ×1.90 |
| **Quick hands** | common | Attack speed | ×1.10 | ×1.30 |
| **Deep pockets** | common | cash from enemies | ×1.20 | ×1.60 |
| **Spyglass** | rare | Range | ×1.10 | ×1.26 |
| **Weak spots** | rare | Critical chance | +5% | +17% |
| **Treasure map** | rare | coins earned | ×1.15 | ×1.35 |
| **Second wind** | epic | once a run, stops the tower falling, pushes enemies back and recovers some health | 30% | 70% |
| **Cold ring** | epic | enemies in range move slower | 12% | 28% |

A drop is common 70% of the time, rare 24% and epic 6%.

## Controls

| Action | Keyboard / mouse | Controller |
|--------|------------------|------------|
| Buy, research or equip | click it, or 1 to 9 and 0 | d-pad or stick, then A |
| Change tab | click it, or Q / E | LB / RB |
| Game speed (×1, ×1.5, ×2, ×3, ×4, ×5) | the - and + buttons or keys | X |
| Change tier (main menu) | the < and > buttons, or Q / E | LB / RB |
| Pause / carry on | Esc | Start (B also works) |

## Screens

- **Main menu** (the game opens here): see above. Esc goes to All games.
- **Workshop**: spend coins, research, equip cards, then Start run. With a saved run it shows Continue run and New run, and New run asks before ending the saved one. Esc or Main menu goes back.
- **Playing**: the field on the left, upgrades on the right.
- **Paused**: Resume, Workshop (the run is saved), Give up (ends the run, coins kept), Main menu (the run is saved).
- **The tower has fallen**: the wave reached, enemies beaten and coins earned, then Workshop, Play again or Main menu.

## Saving

Everything is saved in `settings.cfg`, including one run in progress: its tier, wave, enemies, health, cash, upgrades and cards. A run saves every 10 seconds and whenever you leave, so closing the game never loses it. If the computer crashes you lose 10 seconds at most. Workshop and Lab upgrades you get while a run is saved also help that run.

## Tuning

All the numbers are in `game/scripts/game_settings.gd` under "Game 5: The Tower". To see how a change affects difficulty, run the practice player, which plays 20 runs in a row and prints how far each got:

```
godot --headless --path game -s res://tests/tower_balance.gd
```

Three practice games with the current numbers, all on tier 1: the first runs fall at the Overlords on waves 10 and 20, wave 30 comes around run 3 to 5, wave 100 around run 6 to 8, wave 250 around run 7 or 8 and wave 451 around run 9 to 11. Milestones make a big difference: before them, wave 250 took 12 to 16 runs. The jump comes at wave 80, where the bonus column pays 8,000 coins and a run pays about 500. The practice player claims milestones, researches in the Lab and equips the cards it finds.

A long run takes a while: a wave is 35 seconds at ×1, so wave 250 is nearly 2 and a half hours, or about half an hour at ×5. Wave 451 is about 4 hours 20 minutes at ×1, or 53 minutes at ×5, and wave 502 just under an hour at ×5.

## Ideas for later

- More enemy kinds, such as ones that shield others.
- A wave information screen showing the current enemy numbers.
- Coins for time away, like Gatewarden.
- Buying several levels at once.
- Special weapons to unlock, such as mines or a slowing field.
