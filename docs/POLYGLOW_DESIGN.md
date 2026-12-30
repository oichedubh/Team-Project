# Game 6: Polyglow

Box 6 on the start menu. A match-3 puzzle: swap two neighbouring neon shapes so that three or more alike line up, and they burst. It has the same look as The Tower (game 5), and its own name, shapes, levels, sounds and music.

## The pieces

Ciaran chose the seven shapes and colours. They're plain outlines with nothing in the middle.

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

- The board is 8 by 8. Swapping two neighbours costs one move. A swap that would match nothing slips back and costs nothing.
- Matched pieces burst, the ones above fall, and new ones come in at the top. If that makes another match, the chain goes on.
- Each piece scores 10, times the chain (the second match from one swap scores double, and so on).
- If no swap would match anything, the board mixes itself up for free.

### Special pieces

| Made by | Piece | What it does when it bursts |
|---|---|---|
| 4 in a line | Beam | Clears its whole row or column (its arrows show which) |
| An L or T | Nova | Clears the 3 by 3 round it |
| 5 in a line | Prism | Swap it with any shape to clear every piece of that shape |

Specials set each other off. Swapping two together always works: two Beams clear a cross, a Beam and a Nova a cross three wide, two Novas 5 by 5, a Prism with a Beam or Nova turns that whole shape into them, and two Prisms clear the board.

### Things in the way

- **Static**: flickering lines behind a piece. A match on top clears it. Thick static takes two.
- **Steel blocks**: they fall but can't be swapped. A match beside them, or a blast, breaks them.

## The menu

- **Campaign**: 24 levels. Each asks for some shapes, all the static, all the blocks, or a mix, in a limited number of moves. Clearing one opens the next. 1 star for clearing it, 2 with 15% of the moves left, 3 with 35% left. Each move left also scores 100. Level 1 has all seven shapes; later ones have 5 to 7.
- **Endless**: play for a high score. It starts with 20 moves. Bursting pieces fills a bar, and a full bar is a new stage with 10 more moves. Each stage needs 6 more pieces than the last (50 for the first). The hexagon joins at stage 4 and the septagon at stage 8, and from stage 3 steel blocks sometimes fall in. The best score and stage are kept, even if you leave part way.
- **Daily challenge**: one puzzle a day, made from the date by the computer's own clock. It's the same board every time you try it that day. It counts how many days in a row you've finished one.
- **Options**: hints on or off, normal or fast speed, and the shared sound, screen and buttons settings.
- **Quit**: back to the nine games.

## Controls

| Action | Mouse or touch | Keyboard | Controller |
|---|---|---|---|
| Swap | Drag a piece, or press it and then its neighbour | Arrows or WASD to move, Space or Enter to pick, then a direction | D-pad or left stick, A, then a direction |
| Let go | Press it again | Space again | B |
| Hint | Hint button | H | X |
| Pause | Pause button | Esc | Start |

After 8 seconds without a press, a possible swap wiggles (unless hints are off).

## Balance

`game/tests/polyglow_balance.gd` plays every level with a simple robot that looks one swap ahead and misses the best swap about a third of the time. The moves are set so it clears most levels most of the time, and finds the last ones harder. A person who plans ahead should do better.

## Tuning

Numbers are in `game/scripts/game_settings.gd` under "Game 6: Polyglow", and the levels are in `game/scripts/polyglow_levels.gd`.
