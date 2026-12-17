# Test plan: Cape Camp

Kept up to date by Mike (`mike-qa-tester`). Written from `docs/GAME_DESIGN.md`. Bugs found go in `docs/BUGS.md`.

Each test has an ID (`T-...`), what to do, and what should happen. **First** marks tests for the first playable version (section 8 of the design: Brawler only, waves, bosses, coins, three stat upgrades, plain rectangles, no sound). The rest wait until that feature is built.

## How tests are run

1. **Automatic checks** (every build): open the project in Godot's headless mode (Godot running with no window) and check it loads with no script errors. If Dave adds GUT tests (GUT is a free testing add-on for Godot), run those too.
2. **Formula checks**: compare the numbers in `GameSettings` with the design, and the numbers on screen with the tables below.
3. **Play-through**: play the game as a player would, with a stopwatch, and try the edge cases.

## Expected numbers (from the design formulas)

Robots, normal waves (rounded to whole numbers):

| Wave | Health | Damage per hit | Coins |
|------|--------|----------------|-------|
| 1 | 20 | 4 | 5 |
| 2 | 24 | 5 | 6 |
| 5 | 39 | 7 | 9 |
| 9 | 75 | 11 | 15 |
| 11 | 105 | 15 | 20 |

Bosses: see design question Q1 below, because the design gives two different answers.

Stat upgrade costs for levels 0 to 5:

| Upgrade | Costs |
|---------|-------|
| Power | 10, 12, 13, 15, 17, 20 |
| Toughness | 10, 12, 13, 15, 17, 20 |
| Speed | 50, 68, 91, 123, 166, 224 |

Buying Power or Toughness levels 0 to 9 costs about 203 coins each, so about 406 for both. That matches the design's "roughly 400 coins" for the wave 10 boss.

Speed hits the 0.3 s floor after 23 levels for the Brawler (1.0 s) and 13 levels for the Speedster (0.6 s).

## 1. Start-up and screen

| ID | Test | Expected | First |
|----|------|----------|-------|
| T-101 | Run the project headless | Loads with no errors or warnings in the output | ✓ |
| T-102 | Open the game | 1280 × 720 window, landscape | ✓ |
| T-103 | Resize the window, then go full screen | Everything scales evenly; nothing is cut off or stretched out of shape | ✓ |
| T-104 | Look at the layout | Top bar (coins, wave, best wave, class level and XP bar), side menu on the far left, arena, upgrade panel on the right | ✓ |
| T-105 | Check `GameSettings` | Every number in the design is in this one script, and they match the design | ✓ |

## 2. Fighting

| ID | Test | Expected | First |
|----|------|----------|-------|
| T-201 | Watch wave 1 | Hero and robot attack on their own; Brawler hits for 9 every 1.0 s, robot hits for 4 every 1.5 s | ✓ |
| T-202 | Watch health bars | Bars go down by the right amount on each hit and never below empty | ✓ |
| T-203 | Watch damage numbers | A number floats up on every hit and shows the real damage | ✓ |
| T-204 | Beat a robot | It is replaced by the next robot; the hero does **not** heal | ✓ |
| T-205 | Beat robot 5 of a wave | Wave number goes up by 1; hero heals to full | ✓ |
| T-206 | Hero and robot both reach 0 health on the same frame | Something sensible happens (see Q4); the game doesn't freeze | ✓ |
| T-207 | Click the robot | Extra hit for 25% of Power (2 for a new Brawler, see Q5) | ✓ |
| T-208 | Click the robot very fast (10+ clicks a second) | Game doesn't break; check whether clicking makes upgrades pointless (see Q6) | ✓ |
| T-209 | Click the robot while it's breaking or between robots | No error, no damage to the next robot, no double coins | ✓ |

## 3. Waves, bosses and losing

| ID | Test | Expected | First |
|----|------|----------|-------|
| T-301 | Check robot stats on waves 1, 2, 5, 9, 11 | Match the table above | ✓ |
| T-302 | Reach wave 10 | One boss, a 30 s timer is shown, boss alarm (once sound exists) | ✓ |
| T-303 | Beat the boss in time | Go to wave 11; robots change colour | ✓ |
| T-304 | Let the boss timer run out | Hero goes back to wave 9 and repeats it; "Try boss again" button appears | ✓ |
| T-305 | Let the boss knock the hero out | Same as T-304 | ✓ |
| T-306 | After losing to a boss, wait | Hero keeps repeating wave 9 and earning coins; never moves to wave 10 alone | ✓ |
| T-307 | Click "Try boss again" | Hero goes to wave 10 at full health with a fresh 30 s timer; the button disappears | ✓ |
| T-308 | Click "Try boss again" in the middle of a wave 9 robot | Clear, sensible result (see Q7); no stuck state | ✓ |
| T-309 | Lose a normal wave (e.g. wave 7) | Hero heals and replays wave 6, then carries on | ✓ |
| T-310 | Lose on wave 1 (set Toughness low or robot damage high for the test) | Hero stays on wave 1; wave never shows 0 or a negative number | ✓ |
| T-311 | Check "Best wave" | Goes up when a new wave is reached, never goes down after losing | ✓ |
| T-312 | Play waves 1 to 10 with the timer from a fresh start | Wave 10 boss beatable after about 5 minutes (design aim) | ✓ |
| T-313 | Keep playing | Wave 20 boss after about 20 minutes; wave 30 needs offline time | |

## 4. Coins and upgrades

| ID | Test | Expected | First |
|----|------|----------|-------|
| T-401 | Beat robots and watch coins | Right number of coins per robot (table above) | ✓ |
| T-402 | Check upgrade costs | Match the cost table above; the button shows the next cost | ✓ |
| T-403 | Click an upgrade with exactly enough coins | Bought; coins go to 0, not negative | ✓ |
| T-404 | Click an upgrade without enough coins | Nothing bought; button looks disabled | ✓ |
| T-405 | Double-click an upgrade quickly | Buys at most what you can afford; coins never go negative | ✓ |
| T-406 | Buy Power | Next hit does 3 more damage | ✓ |
| T-407 | Buy Toughness mid-fight | Max health +20; check what happens to current health (see Q8) | ✓ |
| T-408 | Buy Speed until the floor | Attack time × 0.95 each level, never below 0.3 s; button stops selling at the floor | ✓ |
| T-409 | Earn a very large number of coins (e.g. set 10 million in a test) | Shown clearly (e.g. "10,000,000" or "10M"), no overflow or cut-off text | ✓ |

## 5. Classes (after the first version)

| ID | Test | Expected |
|----|------|----------|
| T-501 | First launch | Class picker shows three heroes with stats and signature power |
| T-502 | Pick each class | Starting stats match the class table; Gadgeteer gets +20% coins |
| T-503 | Click "Class" mid-wave | Not allowed, with a clear message, or waits until the wave ends |
| T-504 | Switch class between waves | Coins and stat upgrades kept; upgrades add on top of new class's stats |
| T-505 | Switch away and back | Each signature power keeps its own unlock and level |
| T-506 | Close the picker without choosing (first launch) | Can't start with no class, or a sensible default |

## 6. Superpowers (after the first version)

| ID | Test | Expected |
|----|------|----------|
| T-601 | Before wave 5 | Signature power locked, even with 100+ coins |
| T-602 | At wave 5 with 100 coins | Can unlock; next level costs 160 |
| T-603 | Ground Pound / Blur Rush / Zap Drone | Fire on their timers with the right damage or speed; ring fills to show cooldown |
| T-604 | Bubble Shield (wave 15, 1,000 coins) | Blocks all damage for 3 s every 15 s; +0.5 s per level |
| T-605 | Magnet Hands (wave 25, 5,000 coins) | Coins × 1.5; check how it combines with Gadgeteer (see Q9) |
| T-606 | Blur Rush with Speed near the floor | Attack time stays sensible (see Q3) |
| T-607 | Power timers between waves and after losing | Timers reset or carry on in a consistent way; no power fires at an empty arena |

## 7. Saving and offline earnings (after the first version)

| ID | Test | Expected |
|----|------|----------|
| T-701 | Play 15 s, force-quit, reopen | Progress from the last auto-save (within 10 s) is back |
| T-702 | Quit normally, reopen | Everything is exactly as it was |
| T-703 | Delete or corrupt `user://save.json` | Game starts fresh without crashing |
| T-704 | Close for 1 hour | Pop-up offers about 3,600 × coins per second × 0.5 coins; "Collect" adds them once |
| T-705 | Close for more than 8 hours | Capped at 8 hours |
| T-706 | Set the computer clock backwards, reopen | No negative coins, no crash |
| T-707 | Close within the first 60 s of a brand-new game | Offline coins are small and sensible (see Q10) |
| T-708 | Reopen during a boss fight | Sensible resume (see Q11) |

## 8. Pause and polish

| ID | Test | Expected | First |
|----|------|----------|-------|
| T-801 | Press Esc | Fight and all timers (including the boss timer) stop; menu shows resume, sound on/off, quit | |
| T-802 | Click upgrades while paused | Not allowed, or clearly fine either way | |
| T-803 | Sound on/off | Setting works and is remembered after restart | |
| T-804 | Leave running for 30 minutes | No slow-down, growing memory or pile-up of old damage numbers | ✓ |

## Questions for Paul (design gaps found while writing this)

- **Q1 Boss rounding.** The design's wave 10 example rounds before multiplying for health (89 × 10 = 890) but after for coins (17.6 × 10 = 176). Pick one rule. Rounding first gives 890 health and 180 coins; multiplying first gives 887 and 176.
- **Q2 Wave 10 margin is tight.** With Power 10 and Toughness 10, the Brawler kills the boss in about 23 s and would be knocked out at about 25.5 s. Fine, but very little room for error, and the Speedster and Gadgeteer will differ.
- **Q3 Blur Rush and the 0.3 s floor.** Does "twice as fast" let attack time go below 0.3 s?
- **Q4** Hero and robot knocked out on the same hit: who wins?
- **Q5 Cheer damage rounding.** 25% of 9 is 2.25. Round down, round normally, or allow decimals?
- **Q6 Click limit.** Nothing limits how fast the player can click. Fast clicking may make the game far too easy early on.
- **Q7** What happens to the current fight when "Try boss again" is clicked?
- **Q8** Does buying Toughness mid-fight also add 20 to current health?
- **Q9** Do Magnet Hands and the Gadgeteer bonus add (+70%) or multiply (× 1.8)?
- **Q10** How is "coins per second" worked out when less than 60 s has been played?
- **Q11** Is a boss fight in progress saved, or does the player resume on the wave before?

## Results: first playable (PR 9, tested 16 December 2026)

**Verdict: PASS.** The first playable works and matches the design. Three minor bugs (B-001 to B-003) and one balance finding for Paul, below.

How it was tested: Godot 4.8 headless with Dave's tests (27 of 27 passed), my own extra checks script, two 25 to 30-minute simulated play-throughs with a bot that buys upgrades, and screenshots under a virtual display.

| Area | Tests | Result |
|------|-------|--------|
| Start-up and screen | T-101 to T-105 | Pass. Loads with no script errors; layout matches the design |
| Fighting | T-201 to T-209 | Pass. Knight hits for 9 at 1.0 s, monster for 4 at 1.5 s; cheer hit 1, at most 5 a second; tie goes to the hero |
| Waves, bosses, losing | T-301 to T-311 | Pass. All formula values match the clarified design (wave 10 boss 887 / 16 / 176); "Try boss again" mid-fight gives no coins, full heal, fresh 30 s |
| Coins and upgrades | T-401 to T-409 | Pass, except B-001 (Speed past the floor) and B-003 (number format edge case). Toughness mid-fight adds to current health as designed |
| Pause | T-801, T-802 | Pass |
| Long run | T-804 | Pass. Damage numbers clean themselves up; no pile-up after 2 minutes |
| Pacing | T-312, T-313 | See balance finding |

### Balance finding for Paul (not a bug)
- **Wave 10 boss is beaten after about 2 minutes 20 seconds**, faster than the design's aim of about 5 minutes. Fine for a first version.
- **Wave 20 boss is a wall.** A bot that keeps buying the best-value upgrade reached wave 20 after about 8 minutes, then still couldn't beat the boss after 30 minutes (Power 31, Toughness 30, Speed 9). The design aims for about 20 minutes.
- **Why**: the wave 20 boss hits for 60 every 1.5 s (40 damage a second). With 730 health the hero lasts about 18 s, but needs about 29 s to deal 4,643 damage. Toughness adds a flat +20 a level while monster damage grows 14% a wave, so health falls behind.
- Special powers (Stone Ward at wave 15, signature powers at wave 5) are not in this build yet and may close the gap, so re-check after Milestone 4 before tuning.

## Results: classes, saving, balance pass 1, art and sound (PR 16 branch, tested 16 December 2026)

**Verdict: PASS with one Major bug (B-004).** The PR 16 branch includes PRs 11 and 14. I tested it merged with the latest main.

- **Automatic checks**: all 54 of Dave's tests pass on Godot 4.8 headless.
- **B-001, B-002, B-003**: fixed and closed.
- **Classes and picker (T-501 to T-506)**: pass. The picker shows on first launch and can't be closed without choosing; a class switch mid-wave waits for the wave to end; upgrades are kept.
- **Saving (T-701 to T-703)**: pass, apart from B-004. A broken save file means a fresh start, not a crash.
- **Art and sound**: all 14 sound files load. Screenshots show the right monster names (Goblin, Alpha Wolf), boss crowns, upgrade icons and locked power slots.
- **Not tested yet**: special powers and offline earnings (Milestone 4).

### Balance after pass 1 (no special powers yet)
The same bot as before ran for 45 simulated minutes per class. It buys the best-value upgrade every second and tries the boss again after 2 minutes of practising.

| Class | Wave 10 boss beaten | Wave 20 boss beaten | Best wave after 45 min |
|-------|--------------------|---------------------|------------------------|
| Knight | 5.8 min | 24.9 min | 29 |
| Ranger | 5.8 min | 19.3 min | 30 (wave 30 reached at 41 min) |
| Alchemist | 5.7 min | 22.1 min | 29 |

This meets the design aims (wave 10 at about 5 minutes, wave 20 at about 20 minutes), even without special powers. The three classes are close, and the Ranger is slightly ahead. Special powers will speed things up, so I'll re-check once they're in. Paul expected about 18 minutes for wave 20 with powers.

## Results: special powers and away coins (PR 19 branch with PR 18, tested 16 December 2026)

**Verdict: PASS with one Major bug (B-005).**

- **Automatic checks**: all 76 of Dave's tests pass on Godot 4.8 headless.
- **B-004**: fixed and closed.
- **Special powers (T-601 to T-607)**: pass.
  - Mighty Swing hits for 5 × Power every 8 s, and the next level costs 160.
  - Stone Ward blocked the monster hits at 15.0 s and 16.5 s, and the hit at 18.0 s landed.
  - Lucky Charm gives the Knight × 1.5 and the Alchemist × 1.7.
  - Cooldown rings fill as expected.
- **Away coins (T-704 to T-707)**: the pop-up and Collect work, and the amount is right for the first away session. Fails on B-005 (a short session wipes out the next away coins) and B-006 (coins lost if you close without collecting).

### Balance with special powers
Same bot as before (it tries the boss again after 2 minutes of practising), which now also buys powers when they cost no more than 4 × the cheapest stat upgrade.

| Class | Wave 10 boss beaten | Wave 20 boss beaten | Wave 30 reached | Best after 45 min |
|-------|--------------------|---------------------|-----------------|-------------------|
| Knight | 5.8 min | 16.8 min | 37 min | 30 |
| Ranger | 5.8 min | 16.4 min | 30 min | 30 |
| Alchemist | 5.7 min | 16.6 min | 27 min | 30 |

This meets the design aims: wave 10 at about 5 minutes, wave 20 at about 20, and wave 30 needing some time away (no class beat the wave 30 boss in 45 minutes of play). The classes are well matched; the Alchemist is slightly ahead later because of its coin bonus.
