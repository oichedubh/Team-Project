# Game 2: Snake

Box 2 on the start menu. A quick arcade game to sit beside Gatewarden: steer a
snake round a garden, eat apples to grow, and don't crash.

## Snake menu

Clicking box 2 opens Snake's own menu:

- **Normal game**: an open garden, endless. Beat your best score.
- **Level select**: 9 levels with stone walls. Each has a score to reach; reaching it clears the level and opens the next one. Only level 1 is open at first.
- **Maze**: endless, round a maze of stone walls, with its own best score.
- **Options**: Walls (Wrap round / Solid), Speed (Slow / Normal / Fast), Bonus fruit (On / Off). Saved between plays.
- **Back**: to all games.

The top of the menu shows the normal best, the maze best and how many levels are open.

## Rules

- The board is 30 × 18 squares. The snake starts 3 squares long on the left side, facing right, and waits for your first direction press.
- The snake moves one square at a time. Each apple is worth 1 point and adds 1 square to the snake, and a new apple appears on a random empty square.
- **Bonus fruit**: after each apple there's a 1 in 4 chance a golden pear appears (if there isn't one already). It's worth 3 points and grows the snake by 1, but it vanishes after 6 seconds. A ring round it runs down with its time, and it blinks in its last 2 seconds.
- **Walls**: by default the edges wrap round, so going off one side brings the snake back in on the opposite side (a bright edge round the board shows this). With Solid walls in Options, the edges end the run. Stone walls in levels and the maze always end the run; a gap in an outside stone wall lets you wrap through it.
- Running into your own body ends the run. Moving into the square your tail is just leaving is safe.
- Filling the whole board ends the run as a win.
- Normal speed starts at about 6.7 squares a second (0.15 s a square). Each apple or pear takes 0.003 s off, down to 0.06 s a square after 30. Slow is 1.3 times the time per square, Fast is 0.75 times. Later levels are a little faster too.

## Levels

| # | Name | Score to clear | Speed |
|---|------|----------------|-------|
| 1 | Garden | 10 | normal |
| 2 | Hedges | 12 | normal |
| 3 | Pillars | 14 | 3% faster |
| 4 | Courtyard | 16 | 5% faster |
| 5 | Columns | 18 | 7% faster |
| 6 | Rooms | 20 | 10% faster |
| 7 | Zigzag | 22 | 12% faster |
| 8 | Spiral | 24 | 15% faster |
| 9 | Fortress | 26 | 18% faster |

The maps (and the maze) are drawn as text in `game/scripts/snake_levels.gd`, so they're easy to change: `#` is a wall and `.` is grass. Keep the starting row (row 10, squares 8 to 17) clear.

## Controls

| Action | Keyboard | Controller |
|--------|----------|------------|
| Steer | Arrow keys or WASD | D-pad or left stick |
| Start a run | Any direction, Space or Enter | D-pad, stick or A |
| Pause / carry on | Esc | Start (B also pauses and carries on) |
| Menu buttons | Mouse, or arrows + Enter | D-pad + A, B to go back |

Turning straight back into your own neck is ignored. Up to 2 quick turns are remembered, so a fast U-turn (for example up then left) isn't lost between two steps.

## Game screens

- **Ready**: the board with a box saying how to play (and the level's goal).
- **Paused**: Resume, Restart, Snake menu.
- **Game over**: score and length, "New best score!" when it is (or how many more points a level needed), then Play again and Snake menu.
- **Level complete**: Next level, Play again, Snake menu.

## Tuning

Numbers are in `game/scripts/game_settings.gd` under "Game 2: Snake"; levels and the maze are in `game/scripts/snake_levels.gd`.
