# Bugs

Kept up to date by Mike (`mike-qa-tester`). Dave (`dave-programmer`) marks fixes as `Fixed (needs retest)`.

<!-- Example:
## B-001 Player falls through the floor
- Severity: Major
- Steps to reproduce: 1. Start level 1. 2. Jump at the left edge.
- Expected: Player lands on the floor.
- Actual: Player drops off the bottom of the screen.
- Status: Closed (fix in PR 11, retested on the PR 16 branch on 16 December 2026)
-->

## B-001 Speed upgrade can still be bought after attack time hits the 0.3 s floor
- Severity: Minor
- Found in: first playable (PR 9)
- Steps to reproduce: 1. Buy Speed up to level 23 (Knight attack time 0.307 s). 2. Buy Speed again, and again.
- Expected: Once attack time is at 0.3 s, the Speed button is disabled and says it's maxed (test T-408).
- Actual: Level 24 costs 49,733 coins for 0.007 s. Every level after that costs more and does nothing.
- Status: Closed (fix in PR 11, retested on the PR 16 branch on 16 December 2026)

## B-002 Knocked-out hero comes back to life if Toughness is bought during the short pause
- Severity: Minor
- Found in: first playable (PR 9)
- Steps to reproduce: 1. Let the hero be knocked out (e.g. on a wave that's too hard). 2. In the half-second before the hero drops back a wave, buy Toughness.
- Expected: The hero stays knocked out until the next wave starts.
- Actual: The hero's health goes from 0 to 20 and the health bar fills a little, so the knocked-out hero looks alive. The next wave still starts normally, so this is only a visual glitch for now, but it could matter once special powers fire on timers.
- Status: Closed (fix in PR 11, retested on the PR 16 branch on 16 December 2026)

## B-003 Numbers just under a billion show as "1000.0M"
- Severity: Minor
- Found in: first playable (PR 9)
- Steps to reproduce: Show 999,950,000 coins (or any number from 999,950,000 to 999,999,999).
- Expected: "1.0B".
- Actual: "1000.0M". The same happens just under a trillion ("1000.0B"). Rare and cosmetic.
- Status: Closed (fix in PR 11, retested on the PR 16 branch on 16 December 2026)

## B-004 Hero gets stuck replaying the wave after a boss if the game was saved just after losing to that boss
- Severity: Major
- Found in: PR 16 branch (includes PRs 11 and 14)
- Steps to reproduce: 1. Lose to a boss (e.g. wave 10). 2. In the half-second before the hero drops back to wave 9, the game saves (an auto-save lands then, or you close the window). 3. Reopen the game. 4. Upgrade enough to beat the wave 10 boss.
- Expected: The hero beats the boss and carries on to wave 12, 13 and so on.
- Actual: The save holds wave 10 with "practising" still switched on. After reopening, the boss is shown with the "Try boss again" button. When the hero beats the boss, they go to wave 11 but keep repeating wave 11 forever, still marked "(practising)", and never move on. Clicking "Try boss again" sends them back to wave 10. Seen in a scripted run: still on wave 11 after 80 seconds.
- Likely cause: practising mode (`Game.farming`) is only switched off by "Try boss again". Beating a boss doesn't switch it off.
- Suggested fix: switch practising mode off whenever a boss is beaten. Possibly also save the wave below the boss while practising.
- Status: Open
