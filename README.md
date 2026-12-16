# Team Project

A game built by a small team of AI agents, each with its own job.

## The team

| Agent | Role | What they look after |
|-------|------|----------------------|
| **Tom** (`tom-project-manager`) | Project manager | Plans the work, splits it into tasks, says who does what next. Keeps `docs/TASKS.md`. |
| **Paul** (`paul-game-designer`) | Game designer | The game idea, rules, controls, levels and balance. Keeps `docs/GAME_DESIGN.md`. |
| **Dave** (`dave-programmer`) | Programmer | Writes the game in Godot 4.8 (GDScript) in `game/` and fixes bugs. |
| **Steve** (`steve-art-sound`) | Art and sound | Original sprites, colours, sound effects and music in `assets/`. Keeps `docs/ASSETS.md`. |
| **Mike** (`mike-qa-tester`) | QA tester | Tests the game and writes bug reports in `docs/BUGS.md`. |

Each agent is a "subagent": a helper with its own instructions that Claude Code can hand a job to. Their instructions live in `.claude/agents/`, one file each, and you can edit them like any text file.

## How to use them

1. Open this repository in Claude Code (terminal, desktop app or claude.ai/code).
2. Ask for a teammate by name, for example:
   - `Ask Paul to design a small original game about a lighthouse keeper.`
   - `Ask Tom to turn the design into tasks.`
   - `Ask Dave to do task T-001.`
   - `Ask Steve to make the sprites for task T-004.`
   - `Ask Mike to test what Dave just built.`
3. Type `/agents` in Claude Code to see the team, or to change an agent's tools or instructions.

## How work moves between them

The agents can't talk to each other directly. They pass work through shared files, and you (with the main Claude session) decide who goes next:

```
Paul (design) → Tom (tasks) → Dave (code) + Steve (art/sound) → Mike (test)
                                  ↑                                   |
                                  └──────── bugs in docs/BUGS.md ─────┘
```

- `docs/GAME_DESIGN.md`: what the game is (Paul)
- `docs/TASKS.md`: who is doing what (Tom)
- `docs/ASSETS.md`: list of art and sound (Steve)
- `docs/BUGS.md`: problems found and their status (Mike, Dave)

Each agent finishes by saying which teammate should go next, so a simple way to work is to follow that suggestion each time.

## House rules

- Every game is an original design: no copies of existing games, characters, art or music.
- Plain language and UK spelling.
