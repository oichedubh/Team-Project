# Lanternmoor (game 7)

A top-down RPG (role-playing game): walk round a small fantasy town, talk to people, take jobs, and fight monsters on the moor in turn-based battles. Box 7 on the start menu. All names, art and music are original.

**You are** Maren, a road warden: an adult adventurer in light travelling clothes. Her big portrait stays on the right of the screen, with her bars below it.

## Chapter one (built)

1. Read the notice board by the Wardens' Hall and take the job.
2. Go out through the south gate and beat 3 monsters on the moor.
3. Report to Captain Idris (60 coins). He sends you after Old Thornhide.
4. Rest, repair and stock up, then beat Old Thornhide at the stone circle.
5. Report back (150 coins). You can keep playing afterwards.

## Controls

| | Keyboard | Controller |
|---|---|---|
| Walk | WASD or arrow keys | Left stick or d-pad |
| Talk, press a button | E, Enter or Space (or click) | A |
| Back, or leave a talk | Esc | B |
| Pause and bag | Esc | Start |

## The bars

| Bar | What it does |
|---|---|
| HP | Health. At 0 you wake at the church with half HP, and lose a tenth of your coins. |
| MP | Magic points, spent on Lantern Flare and Mend. |
| TP | Technique points. Attacking, guarding and being hit fill them; Sundering Blow spends 40. |
| Gear | Durability. Fighting wears it down. At 30 or less you attack and defend at 80%, at 0 at 55%. |

## Battles

You and the monster take turns. Pick Attack, a skill, an item, Guard (half damage, +20 TP, +4 MP) or Run (works 7 times in 10).

| Skill | Cost | Effect |
|---|---|---|
| Lantern Flare | 8 MP | 1.6 × attack, ignores defence, half as much again on boglings |
| Mend | 10 MP | Heals 45% of HP |
| Sundering Blow | 40 TP | 2.4 × attack |

| Monster | HP | Attack | Notes |
|---|---|---|---|
| Bogling | 42 | 15 | Hates light |
| Gloomcap | 56 | 18 | Spores also take 6 MP |
| Old Thornhide | 340 | 34 | Paws the ground every third turn, then charges for double. Guard! |

Damage is attack minus defence, give or take a tenth. In 200 simulated fights each, a level 1 hero won every bogling and gloomcap fight but never beat Old Thornhide; at level 3 she always did.

## In town

| Who | What |
|---|---|
| Hesper Vane, the inn | Rest: full HP and MP for 10 coins |
| Corrin, the smithy | Repairs gear, 2 coins for every 5 points |
| Fenn, the market | Red Tonic (60 HP) 12, Moonwater (20 MP) 18, Repair Kit (40 gear) 15 |
| Bram, Old Pim and others | Hints and stories |

The game saves after every talk and battle, on changing map and when you pause, in `user://rpg_save.json`.

## Possible next steps

- Buildings you can walk into.
- Weapons and armour to find and buy.
- Chapter two: a new area, new monsters and a companion.
- More skills to choose from as you level up.

Numbers are in `game/scripts/game_settings.gd` (`RPG_...`), the maps in `rpg_maps.gd` and the words in `rpg_story.gd`.
