# Bugs

Kept up to date by Mike (`mike-qa-tester`). Dave (`dave-programmer`) marks fixes as `Fixed (needs retest)`.

<!-- Example:
## B-001 Player falls through the floor
- Severity: Major
- Steps to reproduce: 1. Start level 1. 2. Jump at the left edge.
- Expected: Player lands on the floor.
- Actual: Player drops off the bottom of the screen.
- Status: Open
-->

## B-001 Speed upgrade can still be bought after attack time hits the 0.3 s floor
- Severity: Minor
- Found in: first playable (PR 9)
- Steps to reproduce: 1. Buy Speed up to level 23 (Knight attack time 0.307 s). 2. Buy Speed again, and again.
- Expected: Once attack time is at 0.3 s, the Speed button is disabled and says it's maxed (test T-408).
- Actual: Level 24 costs 49,733 coins for 0.007 s. Every level after that costs more and does nothing.
- Status: Open

## B-002 Knocked-out hero comes back to life if Toughness is bought during the short pause
- Severity: Minor
- Found in: first playable (PR 9)
- Steps to reproduce: 1. Let the hero be knocked out (e.g. on a wave that's too hard). 2. In the half-second before the hero drops back a wave, buy Toughness.
- Expected: The hero stays knocked out until the next wave starts.
- Actual: The hero's health goes from 0 to 20 and the health bar fills a little, so the knocked-out hero looks alive. The next wave still starts normally, so this is only a visual glitch for now, but it could matter once special powers fire on timers.
- Status: Open

## B-003 Numbers just under a billion show as "1000.0M"
- Severity: Minor
- Found in: first playable (PR 9)
- Steps to reproduce: Show 999,950,000 coins (or any number from 999,950,000 to 999,999,999).
- Expected: "1.0B".
- Actual: "1000.0M". The same happens just under a trillion ("1000.0B"). Rare and cosmetic.
- Status: Open
