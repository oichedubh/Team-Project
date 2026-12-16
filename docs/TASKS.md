# Tasks

Kept up to date by Tom (`tom-project-manager`).

**Game:** **Cape Camp**, an original idle auto-battler: your rookie superhero fights wind-up robots by themselves, and you spend the coins they drop on upgrades. Full design: `docs/GAME_DESIGN.md`.

**Tools:** **Godot 4.8** (a free game engine), using GDScript (Godot's own simple scripting language). The project lives in `game/` and runs in a 1280 × 720 PC window.

**Where we are:** Milestone 1 is nearly done. The design (PR 3) and Dave's starter project (PR 4) are waiting to be merged. Next up: Milestone 2, the first playable version.

## How to read this

- **Milestone**: a checkpoint where something new can be seen or played. We finish one before starting the next.
- **Done when**: the simple check that proves a task is finished.
- **Status**: `To do`, `In progress`, `Done` or `Blocked` (waiting on something).
- One task = one teammate, one sitting. If a task feels bigger, Tom splits it.
- "Section 5" and so on point to the headings in `docs/GAME_DESIGN.md`.

## Milestones

| # | Milestone | You can… |
|---|-----------|----------|
| M1 | Pick the idea | read the design and open the empty Godot project |
| M2 | First playable | watch the Brawler fight robots, earn coins and buy upgrades (coloured boxes, no sound) |
| M3 | Classes and saving | pick from 3 classes, close the game and carry on where you left off |
| M4 | Superpowers and idle coins | unlock superpowers and collect "while you were away" coins |
| M5 | Looks and sounds | play with real sprites, background and sound |
| M6 | Tested and tuned | play with no known major bugs, and bosses that feel fair |
| M7 | Share | send a friend a link to play in their browser |

## Tasks

### M1: Pick the idea

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-001 | Paul | Pitch original game concepts | Ciaran has pitches to choose from | Done |
| T-002 | Ciaran | Choose one concept | Cape Camp chosen | Done |
| T-003 | Paul | Write `docs/GAME_DESIGN.md` | PR 3 merged | In progress |
| T-004 | Tom | Turn the design into tasks | This plan is merged | In progress |
| T-009 | Ciaran | Install Godot 4.8 (standard version) from godotengine.org | Godot opens on your computer | To do |
| T-010 | Dave | Starter Godot project in `game/` | PR 4 merged; Play (F5) runs with no errors | In progress |

### M2: First playable (Brawler only, coloured boxes, no sound)

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-011 | Dave | `GameSettings` script holding every number from the design (sections 5 and 6) and the 1280 × 720 window | All numbers live in one file; window opens at 1280 × 720 | To do |
| T-012 | Dave | Screen layout: top bar, arena and upgrade panel as plain boxes and labels (section 5) | Layout matches the design at 1280 × 720 | To do |
| T-013 | Dave | `Fighter` scene (health, damage, attack timer, health bar) used by both hero and robot | Two boxes hit each other until one's health reaches 0 | To do |
| T-014 | Dave | Brawler stats (130 health, 9 power, 1.0 s) and robot stats from the wave formulas | Wave 1 robot has 20 health and hits for 4 | To do |
| T-015 | Dave | Waves: 5 robots each, heal between waves, drop back a wave on losing | Wave number goes up and down correctly | To do |
| T-016 | Dave | Boss every 10th wave: ×10 health, ×1.5 damage, 30 s timer, farming and "Try boss again" | Losing to the wave 10 boss farms wave 9 until the button is clicked | To do |
| T-017 | Dave | Coins drop from robots and show in the top bar; floating damage numbers | Coins go up by 5 per wave 1 robot | To do |
| T-018 | Dave | Three stat upgrade buttons (Power, Toughness, Speed) with rising costs | Buying works only with enough coins; cost grows each level | To do |
| T-019 | Dave | Click the robot for a "cheer" hit (25% of Power); Esc opens a pause menu | Both work | To do |
| T-020 | Mike | Play the first version for 10 minutes and report bugs | Bugs in `docs/BUGS.md`; note what wave you reached | To do |

### M3: Classes and saving

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-030 | Dave | `HeroClass` Resource (a small data file Godot can store) for Brawler, Speedster and Gadgeteer | Each class's stats come from its own file | To do |
| T-031 | Dave | Gadgeteer's +20% coins bonus | Gadgeteer earns 6 coins from a wave 1 robot | To do |
| T-032 | Dave | `ClassPicker` screen: on first launch, and from the "Class" button between waves | Switching keeps coins and upgrades | To do |
| T-033 | Dave | Save every 10 s and on close to `user://save.json`; load on start | Close and reopen: same wave, coins, class and upgrades | To do |
| T-034 | Mike | Test all three classes and saving | Bugs in `docs/BUGS.md` | To do |

### M4: Superpowers and idle coins

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-040 | Dave | Superpower slots with unlock wave, cost and a cooldown ring | Locked slots show the wave and cost needed | To do |
| T-041 | Dave | Signature powers: Ground Pound, Blur Rush, Zap Drone, levelled per class | Each fires on its timer for its class | To do |
| T-042 | Dave | Bubble Shield (wave 15) and Magnet Hands (wave 25) | Both work and level up | To do |
| T-043 | Dave | "While you were away" coins (cap 8 hours, half rate) with a pop-up | Close for 2 minutes, reopen, pop-up shows coins | To do |
| T-044 | Mike | Test superpowers and offline coins | Bugs in `docs/BUGS.md` | To do |

### M5: Looks and sounds

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-050 | Steve | Palette, camp background, buttons and health bars | PNGs in `assets/images/`, listed in `docs/ASSETS.md` | To do |
| T-051 | Steve | Hero in three class looks (idle, hit, hurt; 2 frames each) | PNGs in `assets/images/`, listed in `docs/ASSETS.md` | To do |
| T-052 | Steve | Robot, boss robot, coin and three superpower icons, accent colour per 10 waves | PNGs in `assets/images/`, listed in `docs/ASSETS.md` | To do |
| T-053 | Steve | Sound effects from section 7 (`.wav`) and an optional music loop (`.ogg`) | Files in `assets/sounds/`, listed in `docs/ASSETS.md` | To do |
| T-054 | Dave | Swap the boxes for Steve's art | Game uses the art with no errors | To do |
| T-055 | Dave | Add the sounds, with sound on/off in the pause menu | Each sound plays at the right moment | To do |

### M6: Tested and tuned

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-060 | Mike | Full test pass, timing how long the wave 10 and 20 bosses take to beat | Bugs and timings in `docs/BUGS.md` | To do |
| T-061 | Dave | Fix Critical and Major bugs | Those bugs are `Fixed (needs retest)` | To do |
| T-062 | Paul | Tune the numbers from Mike's timings (aim: wave 10 in about 5 min, wave 20 in about 20 min) | `GameSettings` updated | To do |
| T-063 | Mike | Retest fixes and tuning | No open Critical or Major bugs | To do |

### M7: Share

| ID | Owner | Task | Done when | Status |
|----|-------|------|-----------|--------|
| T-070 | Dave | Title screen | Game starts on a title screen | To do |
| T-071 | Dave | Export to web (HTML5) and publish it (for example on itch.io, free) | A link opens the game in a browser | To do |
| T-072 | Mike | Final check on the live link, including saving in the browser | Mike signs it off | To do |

## Later

From Paul's "Later ideas", parked so the first version stays small:
- Retire and restart for "Camp Stars" after wave 50 (a "prestige" system: start over with a permanent bonus).
- More classes (a healer, a shape-shifter).
- More superpowers and robot types.
- Achievements.
- Phone version.

## Notes

- Godot words: a **scene** is a reusable piece of the game (the hero, a robot, the upgrade panel); a **node** is one building block inside a scene; a **Resource** is a data file (like a class's stats); **export** means turning the project into something people can play without Godot.
