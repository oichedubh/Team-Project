# Tasks

Kept up to date by Tom (`tom-project-manager`).

**Game:** **Gatewarden**, an original idle auto-battler with a medieval fantasy theme. Your hero guards a village gate against waves of monsters all by themselves, and you spend the coins the monsters drop on upgrades. Full design: `docs/GAME_DESIGN.md`. (It started as "Cape Camp". PR 8 changed the theme and names, not the rules.)

**Tools:** **Godot 4.8** (a free game engine), using GDScript (Godot's own simple scripting language). The project lives in `game/` and runs in a 1280 × 720 PC window.

**Where we are (16 Dec):** Milestones 1 and 2 are done. The first playable version works and passed Mike's testing. In progress now:

- Dave's fixes for Mike's three minor bugs (PR 11).
- Milestone 3, classes and saving, with Paul's new balance numbers (PR 14). It includes the PR 11 fixes, so merge PR 11 first.
- Steve's art and sound (PR 13), made early so it's ready for Milestone 5.

**Next up:** Mike tests PRs 11 and 14 (T-034), then Dave starts Milestone 4 (special powers and idle coins).

## How to read this

- **Milestone**: a checkpoint where something new can be seen or played. We finish one before starting the next.
- **Done when**: the simple check that proves a task is finished.
- **Status**: `To do`, `In progress`, `Done` or `Blocked` (waiting on something). "In progress (PR 14)" means the work is in that pull request, waiting to be merged.
- One task = one teammate, one sitting. If a task feels bigger, Tom splits it.
- "Section 5" and so on point to the headings in `docs/GAME_DESIGN.md`.

## Milestones

| # | Milestone | You can… | Status |
|---|-----------|----------|--------|
| M1 | Pick the idea | read the design and open the Godot project | Done |
| M2 | First playable | watch the Knight fight monsters, earn coins and buy upgrades (coloured boxes, no sound) | Done |
| M3 | Classes and saving | pick from 3 classes, close the game and carry on where you left off | In progress |
| M4 | Special powers and idle coins | unlock special powers and collect "while you were away" coins | To do |
| M5 | Looks and sounds | play with real sprites, background and sound | Art made, not yet in the game |
| M6 | Tested and tuned | play with no known major bugs, and bosses that feel fair | To do |
| M7 | Share | send a friend a link to play in their browser | To do |

## Tasks

### M1: Pick the idea

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-001 | Paul | Pitch original game concepts | Ciaran has pitches to choose from | Done |
| T-002 | Ciaran | Choose one concept | Chosen: Cape Camp, then re-themed as Gatewarden | Done |
| T-003 | Paul | Write `docs/GAME_DESIGN.md` | PR 3 merged | Done |
| T-004 | Tom | Turn the design into tasks | PR 6 merged | Done |
| T-005 | Mike | Test plan from the design (`docs/TEST_PLAN.md`) | PR 7 merged | Done |
| T-006 | Paul | Re-theme as Gatewarden and answer Mike's design questions | PR 8 merged | Done |
| T-009 | Ciaran | Install Godot 4.8 (standard version) from godotengine.org | Godot opens on your computer | To do (if not done yet) |
| T-010 | Dave | Starter Godot project in `game/` | PR 4 merged; Play (F5) runs with no errors | Done |

### M2: First playable (Knight only, coloured boxes, no sound)

Built by Dave in PR 9 and tested by Mike in PR 10. Both are merged.

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-011 | Dave | `GameSettings` script holding every number from the design | All numbers live in one file | Done |
| T-012 | Dave | Screen layout: top bar, arena and upgrade panel | Layout matches section 5 at 1280 × 720 | Done |
| T-013 | Dave | `Fighter` scene (health, damage, attack timer, health bar) used by hero and monster | Two boxes fight until one's health reaches 0 | Done |
| T-014 | Dave | Knight stats and monster stats from the wave formulas | Numbers match the design | Done |
| T-015 | Dave | Waves: 5 monsters each, heal between waves, drop back a wave on losing | Wave number goes up and down correctly | Done |
| T-016 | Dave | Boss every 10th wave with a 30 s timer, farming and "Try boss again" | Losing to a boss farms the wave before | Done |
| T-017 | Dave | Coins and floating damage numbers | Coins show in the top bar | Done |
| T-018 | Dave | Power, Toughness and Speed upgrade buttons with rising costs | Buying works only with enough coins | Done |
| T-019 | Dave | Click the monster for a "cheer" hit; Esc opens a pause menu | Both work | Done |
| T-020 | Mike | Test the first playable version | Passed; 3 minor bugs (B-001 to B-003) in `docs/BUGS.md` | Done |

### M3: Classes and saving

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-021 | Dave | Fix B-001 (Speed bought past the cap), B-002 (Toughness revives a knocked-out hero), B-003 ("1000.0M" instead of "1.0B") | Bugs marked `Fixed (needs retest)` | In progress (PR 11) |
| T-022 | Paul | Balance pass: wave 10 boss was too quick, wave 20 boss a wall | PR 12 merged | Done |
| T-023 | Dave | Put Paul's new balance numbers into `GameSettings` | Wave 10 boss: 1,331 health, 14 damage, 106 coins | In progress (PR 14) |
| T-030 | Dave | `HeroClass` Resource (a small data file Godot can store) for Knight, Ranger and Alchemist | Each class's stats come from its own file | In progress (PR 14) |
| T-031 | Dave | Alchemist's +20% coins bonus | Alchemist earns 4 coins from a wave 1 monster (3 × 1.2, rounded) | In progress (PR 14) |
| T-032 | Dave | Class picker on first launch and from the "Class" button | Switching keeps coins and upgrades | In progress (PR 14) |
| T-033 | Dave | Save every 10 s and on close to `user://save.json`; load on start | Close and reopen: same wave, coins, class and upgrades | In progress (PR 14) |
| T-034 | Mike | Retest B-001 to B-003, then test all three classes, switching and saving | Results in `docs/BUGS.md` and `docs/TEST_PLAN.md` | To do (after PRs 11 and 14) |

### M4: Special powers and idle coins

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-040 | Dave | Special power slots with unlock wave, cost and a cooldown ring | Locked slots show the wave and cost needed | To do |
| T-041 | Dave | Signature powers: Mighty Swing (Knight), Hunter's Focus (Ranger), Fire Flask (Alchemist), levelled per class | Each fires on its timer for its class | To do |
| T-042 | Dave | Stone Ward (wave 15) and Lucky Charm (wave 25) | Both work and level up | To do |
| T-043 | Dave | "While you were away" coins (cap 8 hours, half rate) with a pop-up | Close for 2 minutes, reopen, pop-up shows coins | To do |
| T-044 | Mike | Test special powers and offline coins | Results in `docs/BUGS.md` | To do |

### M5: Looks and sounds

Steve made T-050 to T-053 early, in PR 13. Every file is listed in `docs/ASSETS.md`, and the scripts that made them are in `tools/`.

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-050 | Steve | Village-gate background, wooden buttons, parchment panel, health bars, cooldown ring | PNGs listed in `docs/ASSETS.md` | In progress (PR 13) |
| T-051 | Steve | Knight, Ranger and Alchemist sprites (idle, attack, hurt; 2 frames each) | PNGs listed in `docs/ASSETS.md` | In progress (PR 13) |
| T-052 | Steve | Goblin, wolf, bog troll and stone golem, their bosses, coin and power icons | PNGs listed in `docs/ASSETS.md` | In progress (PR 13) |
| T-053 | Steve | 13 sound effects (`.wav`) and a lute-and-drum music loop (`.ogg`) | Files listed in `docs/ASSETS.md` | In progress (PR 13) |
| T-054 | Dave | Swap the boxes for Steve's art | Game uses the art with no errors | To do (after PR 13) |
| T-055 | Dave | Add the sounds, with sound on/off in the pause menu | Each sound plays at the right moment | To do (after PR 13) |

### M6: Tested and tuned

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-060 | Mike | Full test pass, timing how long the wave 10 and 20 bosses take | Bugs and timings in `docs/BUGS.md` | To do |
| T-061 | Dave | Fix Critical and Major bugs | Those bugs are `Fixed (needs retest)` | To do |
| T-062 | Paul | Second tuning pass from Mike's timings (aim: wave 10 in about 5 min, wave 20 in about 18 min) | Design and `GameSettings` updated | To do |
| T-063 | Mike | Retest fixes and tuning | No open Critical or Major bugs | To do |

### M7: Share

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-070 | Dave | Title screen | Game starts on a title screen | To do |
| T-071 | Dave | Export to web (HTML5) and publish it (for example on itch.io, free) | A link opens the game in a browser | To do |
| T-072 | Mike | Final check on the live link, including saving in the browser | Mike signs it off | To do |

## Later

From Paul's "Later ideas", parked so the first version stays small:
- Retire and restart after wave 50 for "Crowns of Honour", a permanent coin bonus (a "prestige" system).
- More classes (a healer, a shape-shifter).
- More special powers and monster types.
- Achievements.
- Phone version.

## Notes

- Godot words: a **scene** is a reusable piece of the game (the hero, a monster, the upgrade panel); a **node** is one building block inside a scene; a **Resource** is a data file (like a class's stats); **export** means turning the project into something people can play without Godot.
