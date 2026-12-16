# Game design: Lamplighter

Kept up to date by Paul (`paul-game-designer`). All numbers are **starting values, tune after testing**.

**Engine: Godot 4** (2D). Sizes are in pixels and speeds in pixels per second, which is how Godot's 2D nodes measure things.

## 1. Pitch
You are a small glow-worm in a garden at night. The wind keeps blowing the lanterns out, and you have to dart around relighting them so the garden stays bright until dawn.

## 2. Core loop
1. Spot a lantern that has gone dark (or is flickering low).
2. Fly to it, dodging moths.
3. Touch it to relight it, and earn points for every lantern still lit.
4. Repeat until the sun comes up.

## 3. Controls
| Key | What it does |
|-----|--------------|
| Arrow keys (or W A S D) | Move the glow-worm up, down, left, right. Diagonals allowed. |
| P or Esc | Pause and unpause |
| Enter or Space | Start the game from the title screen; continue to the next night; restart after losing |

No mouse is needed. Touch controls are a later idea.

In Godot, set these up as Input Map actions (Project Settings → Input Map) called `move_up`, `move_down`, `move_left`, `move_right`, `pause` and `confirm`, so keys can be changed later without touching code.

## 4. Rules
- **Win a night**: keep at least one lantern lit until the dawn timer reaches 0.
- **Lose**: if every lantern is dark at the same moment, the night has won. Show "The garden went dark" and the score, then Enter to try that night again.
- **Win the game**: survive all three nights.
- **Scoring**
  - +1 point per lit lantern, every second.
  - +10 points each time you relight a lantern that was fully dark.
  - Dawn bonus: +50 points for each lantern still lit when the night ends.
  - Score carries over between nights. Show the best score on the title screen (saved to a small file in Godot's `user://` folder so it survives closing the game).

## 5. Objects

Play area: 800 × 600 pixels (set as the window size in Project Settings), one screen, no scrolling.

Suggested Godot scenes for Dave: `Main` (game flow, timer, score), `GlowWorm` (CharacterBody2D or Area2D), `Lantern` (Area2D), `Moth` (Area2D), and a `HUD` (CanvasLayer with labels). Touching is done with Area2D overlap signals.

### Glow-worm (the player)
- Size: 20 px circle with a soft glow of 60 px radius around it.
- Speed: 200 px per second. Moving diagonally uses the same speed (not faster).
- Cannot leave the screen.
- **Dazed**: touching a moth dazes the glow-worm for 1.5 seconds. It can't move, and it flashes. After that it can't be dazed again for 1 second.

### Lantern
- Size: 30 × 40 px. Placed at fixed spots for each night (see section 6), at least 120 px apart.
- Each lantern has **oil**: 0 to 100.
  - A lit lantern loses 5 oil per second (so a full lantern lasts 20 seconds on its own).
  - At 30 oil or below it **flickers**, so the player can see it needs help.
  - At 0 it goes **dark**.
- Touching a lantern (glow-worm within 30 px of its centre) refills it to 100 instantly, whether it was dark or just low.
- All lanterns start the night full and lit.

### Wind gust
- Every few seconds (see section 6) a gust picks **one random lit lantern** and blows it out (oil to 0).
- Warning first: 1 second before the gust, that lantern wobbles and a "whoosh" plays, so the player has a fair chance to react. The gust still happens even if the worm reaches it in time, but the worm can relight it straight after.

### Moth
- Size: 24 px.
- Moths drift towards the glow-worm at 80 px per second, wobbling a little side to side so they don't move in a perfectly straight line.
- They enter from a random screen edge at the start of the night.
- Touching the worm dazes it (see above); the moth then flutters away to a random edge and comes back 3 seconds later.

### Dawn timer
- Each night lasts 60 seconds. Show it as a sun icon rising along a bar at the top of the screen.

## 6. Levels and difficulty

| Night | Lanterns | Moths | Gust every | Gust strength | Oil drain per second |
|-------|----------|-------|-----------|---------------|----------------------|
| 1 | 4 | 1 | 6 seconds | 1 lantern | 5 |
| 2 | 5 | 2 | 5 seconds | 1 lantern | 6 |
| 3 | 6 | 3 | 4 seconds | 2 lanterns at once | 7 |

Suggested lantern spots (x, y), Night 1: (150, 150), (650, 150), (150, 450), (650, 450). Night 2 adds (400, 300). Night 3 adds (400, 100). Dave can adjust these freely as long as they stay at least 120 px apart and 60 px from the edges.

Between nights, show "Night 2: the wind is picking up" and wait for Enter.

## 7. Look and sound brief (for Steve)
- **Mood**: calm and cosy, a little bit magical, never scary. Think quiet summer garden at night.
- **Palette ideas**: deep navy and indigo background, dark green hedge shapes around the edges, warm amber and gold for lantern light and the glow-worm, soft lilac for moths. Dawn tints the background slightly lighter as the timer runs out.
- **Sprites needed**: glow-worm (with a small 2-frame wiggle), lantern in three states (lit, flickering, dark), moth (2-frame wing flap), sun icon for the timer, simple garden background.
- **Sounds needed**:
  - Relight: a soft warm "ping"
  - Gust warning: short "whoosh"
  - Lantern goes dark: gentle "puff"
  - Dazed: a little "bonk" or wobble sound
  - Dawn reached: a short happy chime
  - Game over: a soft falling tune
  - Optional: a quiet looping night music track with crickets
- Keep everything original. Simple shapes are fine for the first version.
- Formats that drop straight into Godot: PNG for sprites, `.ogg` for music, `.wav` for short sound effects.

## 8. First playable version
The smallest version worth building:
- Night 1 only (4 lanterns, 1 moth, gusts, oil draining, 60-second timer).
- Arrow-key movement, relighting, dazing, win and lose screens, score on screen.
- Coloured circles and rectangles instead of art (Godot's ColorRect or simple drawn shapes), and no sound yet.
- Runs from the Godot editor with F5. Exporting (Windows, Mac or web) comes later.

Once that plays well, add nights 2 and 3, then Steve's art, then sound, then the saved best score.

## 9. Later ideas
- Touch controls (tap where you want the worm to go) for phones.
- Power-ups: a "big glow" that relights every lantern within 150 px for 5 seconds.
- Rain nights where oil drains twice as fast.
- A friendly hedgehog that sometimes blocks the wind for one lantern.
- An endless mode that keeps going until the garden goes dark.

## Open questions for Ciaran
- Is one-screen, keyboard-only right for now, or do you want it playable on a phone from the start?
- Which Godot version do you have installed? I've assumed Godot 4.
- Three nights of 60 seconds each: does that feel like the right length (about 3 to 4 minutes in total)?
