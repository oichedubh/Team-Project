# Game 6: Polyglow

Box 6 on the start menu. A match-3 puzzle: swap two neighbouring neon shapes so that three or more alike line up, and they burst. It has the same look as The Tower (game 5), and its own name, shapes, levels, sounds and music.

## The pieces

Ciaran chose the seven shapes and colours. They're plain shapes with nothing in the middle, filled with their own colour, with a bright neon outline and a soft glow.

The look, since 30 December 2026: the pieces are the brightest things on the board. Barriers, bulbs, glass, locks and the other machines are darker and calmer, so they never compete with the pieces. Behind everything is a night sky with faint shapes drifting past (`game/scripts/polyglow_backdrop.gd`), and the bars are see-through dark glass. Bursts and blasts are drawn as light that adds up; when many go off at once each one is dimmer, so the screen never goes white. With Flashing effects off, blasts are softer and the sky stands still.

| Shape | Colour |
|---|---|
| Circle | Red |
| Lens (upright) | Orange |
| Triangle | Yellow |
| Square | Green |
| Pentagon | Blue |
| Hexagon | Indigo |
| Septagon | Violet |

## Rules

- The board is 8 by 8 unless a level has its own shape (up to 9 across and 11 down). Swapping two neighbours costs one move. A swap that would match nothing slips back and costs nothing.
- Matched pieces burst, the ones above fall, and new ones come in at the top. If that makes another match, the chain goes on.
- Each piece scores 10, times the chain (the second match from one swap scores double, and so on).
- If no swap would match anything, the board mixes itself up for free.

### Special pieces

| Made by | Piece | What it does when it bursts |
|---|---|---|
| 4 in a line | Beam | Clears its whole row or column (its arrows show which). It points the way you swapped, or either way if falling pieces made it |
| An L or T | Nova | Clears the 3 by 3 round it, then again once everything has fallen |
| 5 in a line, even if it crosses another line | Prism | Swap it with any shape to clear every piece of that shape. If a blast hits it, it clears the shape there is most of |
| A 2 by 2 square | Dart | Flies to one piece and clears it (or a layer of it). It picks static first, then what the goals still need, then anything |

If a move makes more than one of these, five in a line comes first, then the L or T, then four in a line, then the square.

Specials set each other off. Swapping two together always works: two Beams clear a cross and a Beam and a Nova a cross three wide, both centred where the swap ended; two Novas clear 5 by 5 round each of them; a Prism with a Beam or Nova turns every piece of that shape into them, special ones too, and sets them all off; and two Prisms clear the board. Two Darts send off three. A Dart with a Beam or a Nova carries it along: a whole line, or 5 by 5, goes where it lands. A Prism with a Dart turns that whole shape into Darts. Novas made by a Prism go off twice; two specials swapped together go off once. The new piece appears where you swapped to.

### Things in the way

- **Static**: flickering lines behind a piece. A match on top clears it. Thick static takes two.
- **Steel blocks**: they fall but can't be swapped. A match beside them, or a blast, breaks them.
- **Barriers**: panels that stay where they are. A match beside them, or a blast, takes off a layer. They have one to five layers, each number in its own colour (pale, pink, violet, orange, red; three or more also show dots), and a barrier goal counts layers. Static can hide under a barrier, which then has a teal rim. Pieces slide in diagonally to fill the squares underneath.

- **Bulbs**: glowing bulbs held in place by one to four corner plates (a fifth layer is a cap over the bulb). They stay put, like barriers. A match beside one, or a blast, knocks off a plate. When the last plate goes the bulb bursts and hits the 3 by 3 round it, which can set off more bulbs. A bulb goal counts plates. A card shows how they work the first time a level has them (level 11).

- **Clamps**: a gold band on a barrier, worth one more layer. It comes off first (level 20).
- **The lockbox**: a box under the board on level 20, with a star behind bars and the number of barrier layers left. It opens when they're all gone. It's only for show: the goal is the barriers. On level 35 it's set into the board.
- **Comets**: bring them down to the arrows by clearing what's under them. There are arrows wherever the board ends, which can be part way up a column (levels 31 and 34). They can be swapped as part of a match, but nothing matches or breaks them, and a Prism or Zap does nothing to them. Each is worth 100 points (level 21).

- **Glass**: an amber pane over a piece, comet, barrier or bulb. What's inside can't be swapped and doesn't fall. A shape in glass can still be matched where it is. A match with it or beside it, or a blast, breaks the glass and leaves what's inside alone (level 29).
- **Generators**: they stay put and give one spark each time a match beside them or a blast hits them, as often as you like. A spark goal says how many are wanted. Once it's met, they all switch off and go (level 36).

- **Locks**: two pink laser bars crossed over a piece. What's locked can't be swapped and doesn't fall. A match beside a lock does nothing. Matching a locked shape where it is, or hitting it with a special piece or a Zap, opens the lock and leaves the piece alone (level 51).
- **Vortexes**: dark holes that can be swapped and fall, but never match. A match beside one, or a blast, clears it. A Beam that meets one stops there: the vortex goes and nothing past it is hit. They can be shut in glass or a lock, and can be a goal (level 55).
- **Portals**: a pair of glowing rings of one colour. What falls into one comes out of the other (level 53).
- **Gaps**: from level 43, boards with a gap in a column are "closed": nothing falls over the gap. New pieces come in at the top of each column and under each dispenser. Squares that neither can reach stay empty unless something slides in diagonally, and a blast or a Dart there still clears their static.

Clamps, comets, glass, generators, locks, vortexes and portals each have a card that shows how they work the first time.

### Dispensers

A hatch over a column shows what it drops. One in every few pieces that come in there is a Beam (levels 2, 7 and 15, every 4th), a Nova (level 14, every 4th) or a Prism (levels 4 and 18, every 6th). From level 22 some hatches drop Beams that all point one way: their arrows show which. The later levels keep to every 4th for Beams and Novas and every 6th for Prisms (every 4th on level 62). From level 43 a hatch can be over a gap inside the board, and some drop Darts, or a mix that shows both. On levels 66 and 67 they drop vortexes, every 6th piece. On level 67 one drops the comets the goal asks for. The pictures don't say how often any of them drop, so these numbers are guesses.

## The screen

Laid out like the phone pictures Ciaran sent (30 December 2026), drawn in our own neon style:

- **Top**: the level and moves left; the star bar with the goals under it, each with how many are left; and a turning Prism with the score. In Endless the bar is the charge, with the stage and best score under it.
- **Middle**: the board, with a frame that follows its shape.
- **Bottom**: the settings button (it pauses, and shows help) and five round places for boosters. The first is the Nudge, the middle one the Zap and the last the Brush. The other two are locked: what they'll do isn't decided yet.
- **Hard levels**: the top bar turns orange and says Hard (level 55), or red and says Very hard (levels 59 and 64).

It fits a wide window (a computer or Steam Deck) and a tall one (a phone). There's no limit on lives, and no first-try crown.

## Boosters and Lumens

- **Zap** (Campaign only): clears any one piece, or takes a layer off a barrier or block, without using a move. A special piece that's zapped goes off. It comes in at level 7 with 3 free, and works on every Campaign level from then on.
- **Nudge**: swaps any two neighbours, even if they don't match, without using a move. It comes in at level 43 with 3 free.
- **Brush**: turns any plain shape into a Beam without using a move. Press it once for a sideways Beam and again for one that points up and down. It comes in at level 58 with 1 free.
- **Lumens** are the game's coins. They only come from playing, never from real money: 50 as a welcome gift, 2 for each star a level hadn't given before, and 5 for finishing the day's Daily challenge.
- **Spending:** a Zap or a Nudge costs 10 and a Brush 15. When a Campaign level runs out of moves, 10 buys 5 more and puts a Prism on the board. These prices are guesses, to be adjusted after some play.

## Events

A button in the corner of Polyglow's menu opens a page with a card for each event. The button turns gold when something is ready to collect. Our own versions of the events in Ciaran's pictures, with no real money. All the numbers below are guesses unless they say they're from a picture.

### Circuit Race

`game/scripts/polyglow_race.gd`. Be first of five to clear 15 Campaign levels (15 and five are from the pictures). Any level counts, new or old, once in each race. The four rivals are the computer's: each gets a finishing time when the race starts, from 4 to 48 hours, and they move on while the game is closed. The race ends when you finish or when three rivals have.

| Place | Prize |
|---|---|
| 1st | 25 Lumens (from the picture), 1 of each booster and 6 pins |
| 2nd | 12 Lumens, 1 Zap and 4 pins |
| 3rd | 6 Lumens and 2 pins |

Winning within 2 hours of the start is a quick finish, for 5 more Lumens. Three wins in a row open one Champions Race: rivals are twice as fast, first place gives twice the Lumens, and a quick finish gives 7. Anything but first, or a finished Champions Race, sets the trophies back to none.

### Daily Dial

`game/scripts/polyglow_dial.gd`. One random booster a day, out of those that have come in. Each day turns the dial a step, from 1 to 7 (Max). At Max there's a 34% chance each day of the jackpot (40 Lumens, 1 of each booster and 6 pins), which sets the dial back. A missed day loses nothing.

### Pins

`game/scripts/polyglow_pins.gd`. 27 pins in three sets of nine: Shapes, Sparks and Machines. Packs of 2 to 6 come from the other events. Each pin in a pack is common (72%), rare (23%) or brilliant (5%), and a pack of 4 or more has at least one rare or better. One you have already is worth 1 Lumen. A full set gives a booster. All 27 give 60 Lumens (from the picture), 1 of each booster and the crown.

A booster that hasn't come in yet is paid in Lumens instead, at its price.

### Daily Lights

Our version of the daily stamps in Ciaran's pictures. It's on the Events page. There are three cards with six lamps each. Every card has one task a day, picked by the date, and finishing it lights one lamp. A card can light one lamp a day.

| Card | Tasks, one a day in turn | Chest |
|---|---|---|
| Starter | Clear 1 level, make 8 special pieces, clear 200 pieces | 15 Lumens, 1 Zap and 2 pins |
| Bright | Make 25 special pieces, clear 600 pieces, clear 3 levels | 30 Lumens, 2 Zaps and 3 pins |
| Brilliant | Clear 6 levels, finish the Daily challenge, make 4 Prisms | 60 Lumens, 3 Zaps and 5 pins |

Everything played counts, in any mode; a finished Daily challenge is a level too. A card that isn't full after 14 days starts again. A full one waits until its chest is opened, then starts again. Before level 7 brings in the Zap, a chest gives 10 Lumens for each Zap instead. There's no real money. The tasks and chests are guesses, in `game/scripts/polyglow_lights.gd`.

## The menu

- **Campaign**: 81 levels. Each asks for some shapes, all the static, all the blocks or barriers, or a mix, in a limited number of moves. Clearing one opens the next. Stars go by score: 1 for clearing the level, 2 for two thirds of its star score and 3 for all of it. Each move left also scores 100. Levels 1 to 67 use the board shapes, goals and moves in Ciaran's pictures, with four or five shapes in play, except 23, 32, 33, 45 and 65, which are ours until there are pictures of them. Level 24's number was hidden in its picture, so it might be 23, and level 40's was too. The rest are our own.
- **Endless**: play for a high score. It starts with 20 moves. Bursting pieces fills a bar, and a full bar is a new stage with 10 more moves. Each stage needs 6 more pieces than the last (50 for the first). The hexagon joins at stage 4 and the septagon at stage 8, and from stage 3 steel blocks sometimes fall in. The best score and stage are kept, even if you leave part way.
- **Daily challenge**: one puzzle a day, made from the date by the computer's own clock. It's the same board every time you try it that day. It counts how many days in a row you've finished one.
- **Options**: hints, speed (normal or fast), music, sound effects, vibration, flashing effects and a plain grey board, and the shared sound, screen and buttons settings.
- **Quit**: back to the nine games.

## Controls

| Action | Mouse or touch | Keyboard | Controller |
|---|---|---|---|
| Swap | Drag a piece, or press it and then its neighbour | Arrows or WASD to move, Space or Enter to pick, then a direction | D-pad or left stick, A, then a direction |
| Let go | Press it again | Space again | B |
| Hint | Wait 8 seconds | H | X |
| Zap | Zap button, then a piece | Z, then Space on a piece | Y, then A on a piece |
| Nudge | Nudge button, then swap two | N, then swap two | LB, then swap two |
| Brush | Brush button (again to turn it), then a piece | B (again to turn it), then Space on a piece | RB (again to turn it), then A on a piece |
| Pause | Settings button | Esc | Start |

After 8 seconds without a press, a possible swap wiggles (unless hints are off).

## Balance

`game/tests/polyglow_balance.gd` plays every level with a simple robot that looks one swap ahead and misses the best swap about a third of the time. The moves are set so it clears most levels most of the time, and finds the last ones harder. A person who plans ahead should do better.

## Tuning

Numbers are in `game/scripts/game_settings.gd` under "Game 6: Polyglow", and the levels are in `game/scripts/polyglow_levels.gd`.
