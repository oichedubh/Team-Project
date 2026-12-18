# Game 2: Snake

Box 2 on the start menu. A quick arcade game to sit beside Gatewarden: steer a
snake round a garden, eat apples to grow, and don't crash.

## Rules

- The board is 30 × 18 squares. The snake starts 3 squares long on the left side, facing right, and waits for your first direction press.
- The snake moves one square at a time. Each apple adds 1 to your score and 1 square to the snake, and a new apple appears on a random empty square.
- The edges wrap round: going off one side brings the snake back in on the opposite side (the bright edge round the board shows this). Running into any part of your own body ends the run. Moving into the square your tail is just leaving is safe.
- Solid walls are still in the code: set `SNAKE_WRAP_WALLS` to `false` in `game_settings.gd` to bring them back.
- Filling the whole board ends the run as a win.
- It starts at about 6.7 squares a second (0.15 s a square). Each apple takes 0.003 s off, down to 0.06 s a square (about 16.7 a second) after 30 apples.
- Your best score is saved and shown in the top bar.

## Controls

| Action | Keyboard | Controller |
|--------|----------|------------|
| Steer | Arrow keys or WASD | D-pad or left stick |
| Start a run | Any direction, Space or Enter | D-pad, stick or A |
| Pause / carry on | Esc | Start (B also pauses and carries on) |
| Menu buttons | Mouse, or arrows + Enter | D-pad + A |

Turning straight back into your own neck is ignored. Up to 2 quick turns are remembered, so a fast U-turn (for example up then left) isn't lost between two steps.

## Screens

- **Ready**: the board with a "Press a direction to start" box.
- **Paused**: Resume, Restart, All games.
- **Game over**: score and length, "New best score!" when it is, then Play again and All games.

## Tuning

Every number is in `game/scripts/game_settings.gd` under "Game 2: Snake".

## Ideas for later

- Golden apples worth more that vanish after a few seconds.
- Obstacles or garden levels.
