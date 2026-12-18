# Game 3: Brick Smash

Box 3 on the start menu. A quick arcade game: bounce a ball off your paddle,
like a game of tennis against a wall of bricks, and break them all.

## Rules

- The play area is 960 × 600 pixels with walls on the left, right and top. The bottom is open.
- The ball starts sitting on your paddle. Launch it and it flies up at a slight angle, away from the nearer wall.
- The ball bounces off the walls and the bricks. Where it lands on the paddle sets its angle: the middle sends it straight up, the edges send it out at up to 60°, so you can aim.
- Each brick breaks in one hit. **Tough bricks** (steel rim and rivets) take 2 hits and show a crack after the first.
- Points: a bottom-row brick is worth 10, and each row up adds 10 (so the top row of 5 is worth 50). Tough bricks are worth double. Clearing a level adds 100 × the level number.
- You have 3 balls. Letting the ball fall past the paddle loses one, and a new one waits on the paddle. Losing the last one ends the game.
- The ball starts at 420 pixels a second, gets 6 faster with each paddle hit (reset when you lose a ball), and each level starts 40 faster. It never goes past 760.
- Your best score is saved and shown in the top bar.

## Power-ups

Each broken brick has a 15% chance to drop a capsule (at most 3 falling at once). Capsules fall at 170 pixels a second. Catch one with the paddle to use it and score 50; miss it and it's gone. Catching the same kind again restarts its time. Losing a ball switches every power off and clears falling capsules.

| Capsule | Colour | Power | How long |
|---------|--------|-------|----------|
| **W** | green | **Wide paddle**: the paddle is 1.6 times as wide | 15 s |
| **M** | blue | **Three balls**: two more balls fly off from the first. You only lose a life when the last ball falls | until they're lost |
| **S** | purple | **Slow ball**: balls move at 60% speed | 10 s |
| **C** | orange | **Catch**: the ball sticks to the paddle where it lands; launch it again to aim from that spot (only with one ball in play) | 15 s |
| **+** | red | **Extra ball**: one more life, up to 5 | at once |

Wide paddle and Three balls drop most often, then Slow ball and Catch; Extra ball is the rarest (weights 3, 3, 2, 2, 1). Timed powers show in the top-left corner of the play area with their seconds left, and each power's name floats up from the paddle when it's caught.

## Levels

1. **Warm-up**: 5 full rows.
2. **Stripes**: tough and normal rows with a gap in the middle.
3. **Diamond**: a diamond with a tough centre.
4. **Castle**: a tough wall round normal bricks, with battlements on top.

After level 4 the layouts repeat with a faster ball each time.

## Controls

| Action | Keyboard / mouse | Controller |
|--------|------------------|------------|
| Move the paddle | Left/Right arrows, A/D, or move the mouse | D-pad or left stick |
| Launch the ball | Space, Up, W, Enter or left click | A (or d-pad up) |
| Pause / carry on | Esc | Start (B also carries on) |
| Menu buttons | Mouse, or arrows + Enter | D-pad + A |

## Screens

- **Playing**: the ball waits on the paddle with "Space, Up or click to launch" until you launch it.
- **Paused**: Resume, Restart, All games.
- **Level cleared**: the bonus and score, then Next level or All games.
- **Game over**: score and level, "New best score!" when it is, then Play again and All games.

## Tuning

Every number and the level layouts are in `game/scripts/game_settings.gd` under "Game 3: Brick Smash". In a layout, `1` is a normal brick, `2` a tough one and `.` a gap; adding a layout adds a level.

## Ideas for later

- More power-ups: a laser paddle, a fireball that smashes through bricks, or bad ones like a shrinking paddle.
- Bricks that can't be broken, to make trickier layouts.
- A level picker once you've reached a level.
