# Game 4: Runestack

Box 4 on the start menu. A falling-block puzzle to sit beside Gatewarden and
Snake: carved runestones drop into an old stone well, and you slide and turn
them to fill whole rows. A full row glows and crumbles away. Let the stones
reach the top and the run is over.

It's our own take on the genre: its own name, stones, colours, runes,
sounds and music.

## Rules

- The well is 10 squares wide and 20 deep, with 2 hidden rows on top where new stones appear.
- There are 7 stones, each made of 4 squares: Pillar (amber), Block (rose quartz), Arch (jade), Step (lapis), Stair (copper), Crook (amethyst) and Hook (moonstone). Each has its own carved rune.
- Stones come from a shuffled "bag" of all 7, so you never wait long for any one stone. The next 3 are shown in the Next box.
- A stone falls one row at a time. When it can't fall any further it waits 0.5 s, then settles. Sliding or turning it in that time restarts the wait, up to 15 times per stone.
- Turning: if a turned stone would overlap a wall or another stone, it tries a small nudge (left, right, up, two left, two right) before giving up.
- Hold puts the falling stone aside (and brings in the next one, or swaps the held one back). Once per stone.
- Filling a whole row clears it and drops everything above.
- The run ends when a new stone has no room at the top, or a stone settles entirely above the well.
- Your best score is saved and shown on the right.

## Scoring and speed

| Rows at once | Points (× level) |
|---|---|
| 1 | 100 |
| 2 | 300 |
| 3 | 600 |
| 4 | 1000 |

- Holding Down scores 1 point a row; a drop (Space) scores 2 points a row.
- Every 10 rows is a new level.
- Level 1 falls one row every 0.8 s. Each level multiplies that by 0.85, down to 0.05 s at the fastest (level 18 or so).

## Controls

| Action | Keyboard | Controller |
|--------|----------|------------|
| Slide left / right (hold to repeat) | ← → or A D | D-pad or left stick |
| Fall faster | ↓ or S | D-pad down or stick down |
| Drop | Space | D-pad up |
| Turn right | ↑, W or X | A |
| Turn left | Z | B |
| Hold | C or Shift | X |
| Pause / carry on | Esc | Start |
| Menu buttons | Mouse, or arrows + Enter | D-pad + A |

Holding left or right waits 0.17 s, then slides a square every 0.05 s.

## Screens

- **Ready**: the empty well with a "Press any game key to start" box.
- **Playing**: Hold and Controls on the left, the well in the middle with a ghost outline showing where the stone will land, Next and Score / Best / Level / Rows on the right.
- **Paused**: Resume, Restart, All games.
- **The well is full** (game over): score, rows and level, "New best score!" when it is, then Play again and All games.

## Sounds and music

Its own music (a bright marimba-and-harp puzzle tune) and four sounds: turn, land, row clear and a bigger chime for four rows. See `docs/ASSETS.md`.

## Tuning

Every number is in `game/scripts/game_settings.gd` under "Game 4: Runestack".

## Ideas for later

- A "marathon" goal (clear 150 rows) and a 2-minute "sprint" mode.
- Gold runes hidden in the stack that give bonus points when their row clears.
- Rising "rubble" rows in a harder mode.
