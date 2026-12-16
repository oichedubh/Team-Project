# Tasks

Kept up to date by Tom (`tom-project-manager`).

**Goal:** build a small, original 2D game in **Godot 4** (a free game engine), using GDScript (Godot's own simple scripting language). The Godot project lives in `game/`.

**Where we are:** Milestone 1. Paul is pitching concepts. Once Ciaran picks one, Tom fills in the `[concept]` gaps below and adds game-specific tasks.

## How to read this

- **Milestone**: a checkpoint where something new can be seen or played. We finish one before starting the next.
- **Done when**: the simple check that proves a task is finished.
- **Status**: `To do`, `In progress`, `Done` or `Blocked` (waiting on something).
- One task = one teammate, one sitting. If a task feels bigger, Tom splits it.

## Milestones

| # | Milestone | You can… |
|---|-----------|----------|
| M1 | Pick the idea | read a one-page design for the game we chose |
| M2 | First playable | press Play in Godot and play it with coloured boxes |
| M3 | Looks and sounds | play it with real sprites, colours and sound |
| M4 | Tested and fixed | play it with no known major bugs |
| M5 | Polish and share | send a friend a link to play it in their browser |

## Tasks

### M1: Pick the idea

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-001 | Paul | Pitch 3 short, original game concepts | Ciaran has 3 pitches to choose from | In progress |
| T-002 | Ciaran | Choose one concept | The chosen concept is named here | To do |
| T-003 | Paul | Write `docs/GAME_DESIGN.md` for the chosen concept, including "First playable version" | All 9 headings filled in, with real numbers | To do |
| T-004 | Tom | Turn the design into game-specific tasks for M2–M5 | The `[concept]` gaps below are replaced with real tasks | To do |

### M2: First playable (placeholder shapes, no art yet)

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-009 | Ciaran | Install Godot 4 (latest stable, standard version) from godotengine.org | Godot opens on your computer |
| T-010 | Dave | Set up the Godot project in `game/`: main scene, player scene and a settings script for all the game numbers | Project opens in Godot and Play (F5) runs with no errors in the Output panel | To do |
| T-011 | Dave | Player moves with the controls in the design (set up in Godot's Input Map) | Player box moves on screen with the right keys | To do |
| T-012 | Dave | [concept] Main object(s): enemies, items or obstacles | They appear and behave as the design says | To do |
| T-013 | Dave | Win, lose and score rules | Score shows on screen; the game ends and can restart | To do |
| T-014 | Mike | Play the first version and report bugs | Bugs listed in `docs/BUGS.md` | To do |

### M3: Looks and sounds

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-020 | Steve | Colour palette and player sprite | Files in `assets/images/`, listed in `docs/ASSETS.md` | To do |
| T-021 | Steve | [concept] Sprites for the other objects and background | Files in `assets/images/`, listed in `docs/ASSETS.md` | To do |
| T-022 | Steve | Sound effects (for example jump, hit, score) and one short music loop | Files in `assets/sounds/`, listed in `docs/ASSETS.md` | To do |
| T-023 | Dave | Import Steve's art and sounds into Godot and swap out the boxes | The game uses the new assets with no errors | To do |

### M4: Tested and fixed

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-030 | Mike | Full test pass, in Godot and in a web export | Every problem is in `docs/BUGS.md` | To do |
| T-031 | Dave | Fix Critical and Major bugs | Those bugs are `Fixed (needs retest)` | To do |
| T-032 | Mike | Retest the fixes | No open Critical or Major bugs | To do |
| T-033 | Paul | Tune the numbers (speed, difficulty) from Mike's notes | Settings updated; Mike agrees it feels fair | To do |

### M5: Polish and share

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-040 | Dave | Title screen and "how to play" text | Game starts on a title screen | To do |
| T-041 | Dave | Export to web (HTML5) and publish it (for example on itch.io, free) | A link opens the game in a browser | To do |
| T-042 | Mike | Final check on the live link | Mike signs it off |

## Notes

- Godot words: a **scene** is a reusable piece of the game (the player, an enemy, a level); a **node** is one building block inside a scene; **export** means turning the project into something people can play without Godot. To do |

## Later

Ideas parked so the first version stays small. Paul's "Later ideas" go here once the design exists.
