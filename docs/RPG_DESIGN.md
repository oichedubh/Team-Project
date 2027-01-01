# Lanternmoor (game 7)

A top-down RPG (role-playing game): walk round a small fantasy town, talk to people, take jobs, and fight monsters on the moor in turn-based battles. Box 7 on the start menu. All names, art and music are original.

**You are** Maren, a road warden: an adult adventurer in light travelling clothes. Her big portrait stays on the right of the screen, with her bars below it.

## Chapter one (built)

1. Read the notice board by the Wardens' Hall and take the job.
2. Go out through the south gate and beat 3 monsters on the moor.
3. Report to Captain Idris (60 coins). He sends you after Old Thornhide.
4. Rest, repair and stock up, then beat Old Thornhide at the stone circle.
5. Report back (150 coins and the Tusk Charm). You can keep playing afterwards.

## Controls

| | Keyboard | Controller |
|---|---|---|
| Walk | WASD or arrow keys | Left stick or d-pad |
| Talk, press a button | E, Enter or Space (or click) | A |
| Back, or leave a talk | Esc | B |
| Menu | Esc or M | Start or Y |
| Dash (hold) | Shift | X |

Walk, Talk, Dash and M / Y can be changed in the menu, under Option.

## The menu

| Screen | What it does |
|---|---|
| Main | Maren's numbers, and what to do next |
| Item | Use a tonic, moonwater or repair kit |
| Skill | What each skill costs and does. Mend also works here. |
| Equipment | One weapon, one suit of armour, three accessories. Shows each number before and after. Optimise puts on the best (all numbers added up); Remove all takes everything off. |
| Mission | In progress, completed and all missions, with the steps ticked off |
| Option | Always dash, command memory, light effects, music and sound volume, keyboard and gamepad controls |
| Save | The autosave, and five files of your own |
| Quit | To the title screen or all games. It saves first. |

On a controller, B goes back and LB / RB change tab in Mission.

## The bars

| Bar | What it does |
|---|---|
| HP | Health. At 0 you wake at the church with half HP, and lose a tenth of your coins. |
| MP | Magic points, spent on Lantern Flare and Mend. |
| TP | Technique points. Attacking, guarding and being hit fill them; Sundering Blow spends 40. |
| Gear | Durability. Fighting wears it down. At 30 or less you attack and defend at 80%, at 0 at 55%. |

## Battles

You and the monster take turns. Pick Attack, a skill, an item, Guard (half damage, +20 TP, +4 MP) or Run (works about 7 times in 10).

- **Magic attack** powers Lantern Flare. Worn-out gear doesn't weaken it.
- **Magic defence** stops spores, instead of defence.
- **Agility:** each point above the monster's is a 1 in 100 chance to dodge a blow (25 at most) and to run away.

| Skill | Cost | Effect |
|---|---|---|
| Lantern Flare | 8 MP | 1.6 × magic attack, ignores defence, half as much again on boglings |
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
| Corrin, the smithy | Repairs gear, 2 coins for every 5 points, and sells weapons and armour |
| Fenn, the market | Red Tonic (60 HP) 12, Moonwater (20 MP) 18, Repair Kit (40 gear) 15, and accessories |
| Bram, Old Pim and others | Hints and stories |

| Equipment | Cost | Numbers |
|---|---|---|
| Warden's Blade, Warden's Leathers | (you start with them) | +4 attack; +2 defence, +1 magic defence |
| Moor Falchion | 70 | +8 attack, -1 agility |
| Lantern Steel | 130 | +7 attack, +6 magic attack |
| Studded Leathers | 60 | +6 defence, +1 magic defence, -1 agility |
| Waxed Coat | 95 | +4 defence, +6 magic defence, +1 agility |
| Swift Ribbon | 40 | +5 agility |
| Ember Ring | 50 | +4 magic attack |
| Moss Ward | 35 | +5 magic defence |
| Iron Band | 45 | +2 defence |
| Tusk Charm | (for beating Old Thornhide) | +3 attack, +2 defence |

## Saving

The game saves by itself after every talk and battle, on changing map and when you open the menu. That autosave is `user://rpg_save.json`, the same file as before there were save files, so older games carry on. Files 1 to 5 are `user://rpg_save_1.json` and so on, and are only written when you choose them.

## Possible next steps

- Buildings you can walk into.
- Weapons and armour to find on the moor.
- Chapter two: a new area, new monsters and a companion.
- More skills to choose from as you level up.

Numbers are in `game/scripts/game_settings.gd` (`RPG_...`), the maps in `rpg_maps.gd` and the words in `rpg_story.gd`.
