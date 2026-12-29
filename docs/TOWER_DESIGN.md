# Game 5: The Tower

Box 5 on the start menu. An idle tower defence game: your tower stands in the middle and shoots by itself while shapes close in from every side. You decide what to upgrade. It always falls in the end; the aim is to get further each time.

## A run

- Enemies arrive for 26 seconds, then there's a 9-second breather, then the next wave starts whether or not the field is clear.
- The tower shoots the nearest enemy inside the dashed ring (its range). It won't waste shots on an enemy that bolts in the air will already finish off.
- Enemies that reach the tower hit it once a second. The run ends when its health reaches 0.
- Each wave has more and tougher enemies: see the wave table below.
- Every 10th wave is led by an **Overlord**, the boss. From tier 14 on they come more often.

## Main menu

The game opens here. It shows your coins, gems and stones, a close-up of the tower, and:

- **Milestones** and **Missions**: see below. The buttons say how many are ready to claim.
- **Total coin bonus**: what every coin you earn is multiplied by (the Coins card × the tier × Store packs × modules). Coins from enemies are multiplied by Coins / kill as well, and in a run the number at the bottom includes it.
- **Difficulty**: pick a tier, and see your highest wave on it.
- **Start battle**, or **Resume battle** when a run is saved. **New run** then sits under it, and asks before ending the saved run.
- Tabs along the bottom for the **Workshop**, **Cards**, **Modules**, **Lab** and **Store**, a cog for **Settings**, and **All games**.

The layout follows Ciaran's screenshot. The icons and the tower are our own, drawn in code. Ads, tournaments, events, guilds, leaderboards and mail are left out.

## Difficulty tiers

There are 24. Reaching wave 100 on a tier opens the next one; from tier 16 on, it takes wave 300 on the one before. The coin bonuses and those waves are Ciaran's.

| Tier | Enemy health | Enemy hits | Coins | Waves between Overlords |
|------|--------------|------------|-------|----|
| 1 | ×1 | ×1 | ×1 | 10 |
| 2 | ×20 | ×20 | ×1.8 | 10 |
| 3 | ×60 | ×60 | ×2.6 | 10 |
| 4 | ×120 | ×120 | ×3.4 | 10 |
| 5 | ×240 | ×240 | ×4.2 | 10 |
| 6 | ×480 | ×480 | ×5 | 10 |
| 7 | ×960 | ×960 | ×5.8 | 10 |
| 8 | ×1,920 | ×1,920 | ×6.6 | 10 |
| 9 | ×5,760 | ×5,760 | ×7.5 | 10 |
| 10 | ×42,048 | ×17,856 | ×8.7 | 10 |
| 11 | ×2.9M | ×232,128 | ×10.3 | 10 |
| 12 | ×2.4B | ×14.9M | ×12.2 | 10 |
| 13 | ×2.1T | ×163.4M | ×14.7 | 10 |
| 14 | ×1.2q | ×1.1B | ×17.6 | 9 |
| 15 | ×682.5q | ×7.6B | ×21.3 | 8 |
| 16 | ×34.1Q | ×62.7B | ×25.2 | 7 |
| 17 | ×1.0s | ×376.3B | ×29.1 | 6 |
| 18 | ×25.6s | ×1.9T | ×33 | 5 |
| 19 | ×33.3S | ×489.2T | ×40 | 5 |
| 20 | ×39.9O | ×117.4q | ×48 | 5 |
| 21 | ×47.9N | ×28.2Q | ×60 | 5 |
| 22 | ×5.7aa | ×676.3s | ×72 | 5 |
| 23 | ×690.0ab | ×16.2O | ×86 | 5 |
| 24 | ×82.8ad | ×389.5N | ×103 | 5 |

The big numbers go M, B, T, q, Q, s, S, O, N, D, aa, ab and so on, each 1,000 times the last.

Health and hits were looked up at [towerstats.org](https://towerstats.org/guide/tier-progression/), which compares the tiers at wave 100. **Estimated:** using the same multipliers for every wave. **Left out:** the extra rules late tiers have there, such as enemies that resist orbs or thorns.

Late waves are fitted to Ciaran's tier 24, wave 4500 screenshot: enemies there have 45.7ah health and hit for 11.5ab.

A saved run keeps the tier it started on.

## Milestones

One-off rewards the first time you reach a wave, on every tier. There are two columns and both are free: the second is a paid pass in the game the screenshots came from, and Ciaran asked for it as a free extra. Tier 1:

| Wave | Reward | Bonus |
|------|--------|-------|
| 10 | 40 coins | 50 coins |
| 20 | 10 gems | 10 gems |
| 30 | opens the Lab | 10 gems |
| 40 | 150 coins | 300 coins |
| 50 | 15 gems | 15 gems |
| 60 | 300 coins* | 20 gems |
| 70 | 400 coins* | 600 coins |
| 80 | 1,500 coins | 8,000 coins |
| 90 | 20 gems | 20 gems |
| 100 | opens tier 2 | 50 gems |
| 150 | opens Lab speed research | 2,500 coins |
| 200 | 20 gems | 25 gems |
| 250 | opens More round stats research | 30,000 coins |
| 300 | 25 gems | 25 gems |
| 400 | opens Presets research | 100,000 coins |
| 500 | 25 gems | 30 gems |
| 750 | 30 gems | 35 gems |
| 1000, 1250, 2000 | 30 gems | 40 gems |
| 1500 | 5 stones | 10 stones |
| 2500 | 300,000 coins* | 10 stones |
| 4500 | 500,000 coins* | 15 stones |

Rewards marked * are our swaps for things this game didn't have when the list was made (a tournament, an event, a skin and a relic). The rest are from the screenshots. Wave 4,500 now gives a [relic](#relics) too, and still pays the swap.

Tiers 2 to 18 have lists of their own for the same waves. Tiers 2 and 3 are from the table Ciaran sent, and the rest from Game Vault ([tiers 1 to 3](https://the-tower-idle-tower-defense.game-vault.net/wiki/Milestones/1_2_3) and its later pages). They are `TOWER_TIER_MILESTONES` in `game_settings.gd`. Rewards for things this game doesn't have pay gems instead: 20 on tier 2, and 5 more for each tier up to 100. **Estimated:** tiers 19 to 24, which use tier 18's list with 3 times the coins for each tier.

Anyone who used the Lab or Lab speed research before these rules keeps them.

## Daily missions

Small jobs that pay coins, gems and, once they're open, keys and module shards. From Ciaran's screenshot and page.

- They start once you've started 3 runs on tier 1. Anyone who had them already keeps them.
- 2 new missions arrive at 00:00, 08:00 and 16:00, even while the game is closed. You can hold 8, all different. None arrive while you have 8, so after 3 days away they're full. They stay until you claim them.
- **Weekly challenge:** every 5th mission you claim opens a box, up to 35. It starts again at 00:00 on Monday.
- **The clock:** missions, the week, events, the Event shop's prices and daily gems all go by the clock of the player's own computer or phone.
- Each pays 3 gems, and coins by the highest tier you've opened: 25, 100, 1K, 10K, 25K, 80K, 250K, 500K, 1M, 3M, 5M, 8M, 15M, 30M, 75M, 150M, 300M, 500M, 750M, 1.25B, 2B, 10B, 50B and 100B for tiers 1 to 24.
- **Swapping:** *Swap missions* research (tier 4, wave 30) lets you swap an unfinished mission for one you don't have, for 5 gems. The Vault's Swap missions makes it free, with no research.

| Missions | Coins | Gems | Medals | Stones |
|----------|-------|------|--------|--------|
| 5 | ×3 | 10 | | |
| 10 | ×4 | 15 | 10 | |
| 15 | ×5 | 20 | 15 | |
| 20 | ×7 | 25 | 20 | |
| 25 | ×10 | 30 | 25 | 10 |
| 30 | ×15 | 35 | 30 | 15 |
| 35 | ×20 | 50 | 35 | 20 |

Coins are that many times what one mission pays.

One of the goals is picked at random.

| Mission | Goals | Needs |
|---------|-------|-------|
| Beat Overlords | 1, 2, 3, 4, 5 | |
| Beat Drifters | 50, 75, 100, 150, 200 | |
| Beat Darts | 20, 35, 50 | tier 2 |
| Beat Brutes | 20, 35, 50 | tier 3 |
| Beat Spitters | 2, 4, 6 | tier 4 |
| Press floating gems | 1, 2, 3 | |
| Survive waves in total | 30, 50, 70 | |
| Start a run | 1 | |
| Critical hits | 100, 150, 200 | tier 4 |
| Bounce shots | 100, 150, 200 | Bounce shot open |
| Super critical hits | 10, 20, 30 | Super critical open |
| Knock back enemies | 40, 60, 80 | Knockback open |
| Beat enemies with orbs, or with Land mines | 60, 80, 100, 120 | each open |
| Skip enemy levels | 3, 5, 7, 10 | Enemy level skips open |
| Buy a Workshop upgrade | 1 | something left to buy |
| Buy upgrades during runs | 10, 20, 30 | something left to buy |
| Hit enemies with Storm arc | 25, 40, 60, 80 | that weapon |
| Beat enemies with Reaper wave, with Spark mines, or in Searchlights | 15, 25, 35, 50 | that weapon |
| Poison enemies with Mire | 60, 100, 150, 200 | that weapon |
| Beat enemies with Seekers | 25, 40, 60, 80 | that weapon |
| Beat enemies during Gold rush, or slowed by Time field | 50, 75, 100, 150 | that weapon |
| Skip waves | 3, 5, 7, 10 | Wave skip card |
| Beat enemies with Death ray | 50, 75, 100, 150 | that card |
| Catch Overlords with Energy net | 1, 2, 3, 4, 5 | that card |
| Beat enemies in Demon mode | 40, 60, 80, 100 | that card |
| Buy a card | 1 | a card below its top level |

**Our own estimates:** a skipped enemy level counts once for attack and once for health. An enemy is poisoned the first time the Mire hurts it. **Left out:** missions about skins and tournaments, and guild tokens. Two old kinds of ours (beat 300 enemies, start research) don't arrive any more, but a save that holds one keeps it.

## Events

Two weeks of missions that pay medals, from Ciaran's Events page. They open when you claim tier 1's wave 70 milestone.

- A new event starts every other Monday at 00:00 on the player's own clock, straight after the last one.
- 7 missions come on the first day and 2 more on each of the next 7 days, 21 in all. Everyone gets the same ones, apart from any they can't do yet; new ones take those places as things unlock. So a new player may have fewer than 21.
- Each mission has three goals, which pay 20, 30 and 40 medals: up to 1,890 an event. That's double the page's 10, 15 and 20, because its paid Event boost is on for everyone.
- Goals you reached but didn't claim are paid when the event ends. They don't count towards that event's medals, which its relics need.
- Four missions finish by themselves when there's nothing left to do: all cards at the top, the Workshop maxed, fewer than 5 pieces of research left, or the Vault's Shatter Rares owned (for merging).

| Mission | Goals | Needs |
|---------|-------|-------|
| Play on days | 7 / 10 / 13 | in every event |
| Buy cards | 20 / 40 / 80 | in every event |
| Claim the daily gems in the Store, on this many days | 7 / 10 / 13 | in every event |
| Finish this many days of research (rushed counts) | 12 / 30 / 90 | in every event |
| Beat Drifters | 50,000 / 200,000 / 900,000 |  |
| Beat Darts | 6,000 / 20,000 / 150,000 |  |
| Beat Spitters | 4,000 / 15,000 / 100,000 |  |
| Beat Overlords | 150 / 500 / 2,500 |  |
| Beat Leeches | 150 / 500 / 2,500 |  |
| Beat Splitters, or their pieces | 4,500 / 15,000 / 75,000 |  |
| Beat Lancers | 150 / 500 / 2,500 |  |
| Reach a wave on any tier | 600 / 2,000 / 3,500 |  |
| Press floating gems | 12 / 24 / 50 |  |
| Buy Workshop upgrades | 50 / 150 / 400 |  |
| Reach a wave with no cards, on a tier 2 below your highest (14 at most), or above | 20 / 40 / 60 |  |
| Take no damage for this many waves in a row | 100 / 250 / 1,200 |  |
| Beat Overlords outside your range | 3 / 8 / 15 |  |
| Get modules (merging doesn't count) | 40 / 80 / 160 | modules open |
| Merge modules | 10 / 20 / 40 | modules open |
| Earn reroll shards | 1,000 / 7,500 / 25,000 | modules open |
| Land critical hits | 15,000 / 400,000 / 30,000,000 |  |
| Get free upgrades | 3,000 / 6,000 / 15,000 | Free upgrades open |
| Get the most interest for this many waves in a row | 60 / 300 / 500 | Interest open |
| Hit enemies with Land mines | 3,000 / 10,000 / 40,000 | Land mines open |
| Beat enemies with Land mines | 750 / 2,500 / 10,000 | Land mines open |
| Beat enemies with orbs | 1,000 / 4,000 / 40,000 | Orbs open |
| Get recovery packages | 400 / 2,000 / 6,000 | Recovery packages open |
| Stun enemies with Mine stun | 50,000 / 200,000 / 900,000 | Land mines open, that card |
| Beat enemies with Death ray | 3,000 / 15,000 / 75,000 | that card |
| Beat enemies with Nuke | 100 / 250 / 2,000 | that card |
| Catch Overlords in Energy net | 25 / 80 / 250 | that card |
| Let Energy shield block hits | 10 / 30 / 80 | that card |
| Beat enemies in Demon mode | 300 / 2,000 / 20,000 | that card |
| Skip waves, with Wave skip or Intro sprint | 30 / 100 / 500 | either card |
| Hit one enemy with this many Seekers | 4 / 10 / 25 | that weapon |
| Beat enemies with Seekers | 250 / 1,000 / 15,000 | that weapon |
| Beat enemies in Searchlights | 5,000 / 50,000 / 500,000 | that weapon |
| Beat enemies during Gold rush | 4,000 / 25,000 / 250,000 | that weapon |
| Beat enemies with Spark mines | 30 / 80 / 250 | that weapon |
| Hit enemies with Spark mines | 75 / 250 / 1,000 | that weapon |
| Beat enemies with Reaper wave | 250 / 2,500 / 25,000 | that weapon |
| Hit enemies with Reaper wave | 2,500 / 25,000 / 250,000 | that weapon |
| Beat enemies slowed by Time field | 2,500 / 20,000 / 120,000 | that weapon |
| Hold this many enemies in one Gravity well | 5 / 13 / 21 | that weapon |
| Poison enemies with Mire | 2,000 / 10,000 / 60,000 | that weapon |
| Hit enemies with Storm arc | 3,000 / 20,000 / 400,000 | that weapon |

**Our reading, where the page doesn't say:** waves skipped don't count as waves without damage; a Splitter's pieces count as Splitters (that's how the page gets 148 to 4,500); hits from Reaper's marking waves count; "no cards" means none at any point in the run. **Left out:** the tournament mission, themes, backgrounds and songs.

## The Store

Everything is free. There are no prices or payments anywhere. From Ciaran's screenshot:

| Item | Gives | How often |
|------|-------|-----------|
| Daily gems | 50 gems | once a day, from 00:00 on your own clock |
| Holiday bundle | 375 stones, 375 gems | twice |
| Module tickets | 10 tickets for drawing modules (our own size) | once |
| Starter pack | all coins ×2 for good, 150 gems | once |
| Epic pack | all coins ×3 for good, 750 gems | once |
| Bonus pack | all coins ×1.5 for good | once |

The three coin packs multiply to ×9. Ciaran wants them at full strength, with nothing else changed to make up for them.

**Swapped:** the bundle's 375 medals are gems, and the pack that turned off adverts is the Bonus pack, because there are no adverts. **Left out:** the stone packs, which are cut off in the screenshot and whose sizes couldn't be found.

### Event shop

Medals come from events and the weekly boxes (135 a week), and never run out of date. In the Store they buy:

| For | You get |
|-----|---------|
| Gems | 150 |
| Stones | 15 |
| Module shards, of a kind you pick (once modules are open) | 250 |

The first trade costs 40 medals, then 65, 90, 130, 175, 230, and 380 for each one after. Gems, stones and shards each have their own count, and the four kinds of shards share one. Prices start again with each new event.

## Relics

Small bonuses that last for good and work by themselves. All 300 are from Ciaran's pages, with the page's bonuses, rarity and medals. The names and pictures are our own; each picture is drawn from the relic's number. The list is `tower_relic_list.gd`.

| Where from | How many | Rarity |
|---|---|---|
| Claiming wave 4,500 on each tier | 24 | tiers 1 to 5 Rare, 6 to 10 Epic, the rest Legendary |
| Earning 350 or 550 medals in an event | 137 | Rare |
| Earning 700 or 1,100 medals in an event | 137 | Epic |
| Sold for medals during one event | 2 | one of each |

- There are 89 events, two weeks each, then the list starts again. The first in the list starts on Monday 4 January 2027. The first 41 have two relics to earn, at 350 and 700 medals; the rest have four.
- Medals count for a relic when you claim them during the event. You keep the medals.
- When an event with the same name comes back, its other relics are sold for medals: 200 for Rare, 500 for Epic.
- 4 older ones are sold for gems: 600 for Rare, 1,200 for Epic. They change on Mondays, and each comes round once before any comes back.
- Relics with the same bonus add together, and the total multiplies everything else. Critical chance, Super critical chance, Defence % and both level skips add points instead; Wall rebuild takes seconds off; Bot range adds metres. The game's usual limits still hold, such as the most Defence %.

With all of them: Damage +119%, Health +107%, Coins +95%, Critical factor +86%, Damage / metre and Research speed +79%, Defence absolute +78%, Ultimate weapon damage +52%.

**Our reading, where the page doesn't say:** when an event comes back; that gem offers change weekly; that every event but the one on now counts as older, so there's something to buy from the first day; and that the two event marks that need the paid boost are open to everyone, as with the paid pass. One relic (321) is listed at 1% ultimate damage, but the page's own total only fits 2%, so it's 2%. **Left out:** 44 relics from tournaments, guilds, years of play and gifts.

## Bots

Five little machines circle the tower and work by themselves. They're bought with medals, on the Bots screen behind the Event shop. The 1st costs 150 medals, then 300, 600, 900 and 1,200, in any order. A part's first level costs 100 medals, and each one after 40 more.

| Bot | What it does | Its parts, from new to the top |
|---|---|---|
| **Ember** | Sets enemies near it on fire each time it starts. Burning ones lose health every second and hit less hard. | Weaker hits 20% to 95%, Cooldown 75 s to 30 s, Damage ×50 to ×290, Range 30 m to 90 m |
| **Static** | Stuns enemies near it each time it starts, and then they're slow for 3 seconds. Half of both for Overlords, elites and fleets. | Stun 5 s to 15 s, Cooldown 120 s to 75 s, Linger 20% to 80%, Range 25 m to 70 m |
| **Midas** | While it's on, enemies beaten near it drop more coins. | Duration 20 s to 35 s, Cooldown 120 s to 75 s, Bonus ×2 to ×8, Range 20 m to 60 m |
| **Lens** | While it's on, enemies near it take more damage from bolts and weapons. | Duration 20 s to 35 s, Cooldown 120 s to 75 s, Bonus ×3.5 to ×15.5, Range 25 m to 61 m |
| **Helper** | While it's on, other bots near it work better. | Duration 20 s to 35 s, Cooldown 120 s to 75 s, Bonus ×1.05 to ×1.5, Range 25 m to 61 m |

**Something new for each**, once you own all five: 1,250 stones each, then raised with medals. They only work while you own all five in the set you're using.

| Bot | What it learns | From and to | Medals in all |
|---|---|---|---|
| Ember | **Wild fire**: enemies it catches take more damage from everything for a while | ×1.5 to ×3.5 | 11,500 |
| Static | **Titan shock**: enemies it stuns wait longer between hits for good, by this much for each digit of their mass | 5% to 25% | 11,500 |
| Midas | **Bonus cells**: elites beaten near it drop more cells | ×1.25 to ×2.5 | 17,500 |
| Lens | **Echo**: each bolt that hits an enemy near it counts as several, and weapons get a third of that | 3 to 12 | 8,100 |
| Helper | **Full power**: makes the others' new tricks stronger too | ×1.25 to ×2.25 | 11,500 |

- **Shared path:** once all five have learned something, 1,500 stones let 2 bots go round together, and 1,500 more each let a 3rd, 4th and 5th join.
- **Medals back:** 300 gems return every medal spent on bots, once in each event. Research and anything bought with stones stays. The Vault makes it cheaper and takes the limit away.
- **Sets:** the second level of Presets research gives 2, and the Vault 3 more. Medals are in one set at a time, so switching costs or returns the difference.
- A bot can be switched off. That, the shared path and sets only change between runs.
- **Area of effect** adds to Ember's damage, and **Bigger bangs** to its reach.

Everything is from Ciaran's pages except these. **Our reading** (the pages don't say exactly how these work):

- A cooldown runs from one start to the next, and every bot starts as the run begins.
- A burn lasts 10 seconds, and catching the enemy again starts the 10 seconds again. Without research there's only ever one burn.
- Wild fire lasts a tenth of Ember's Damage in seconds: 5 at first, 29 at the top.
- Titan shock can't slow hits by more than 80%, and doesn't add up. Our masses have 1 digit for ordinary enemies, 2 for Overlords, 3 for elites and 4 for fleets.
- Lens works on the same hits as Searchlights, and multiplies with them. Midas multiplies with other coin bonuses.
- "Range is amplified by tower range" means the square root of how many times the tower's first Range it has now.
- Where bots go, which is a loop inside the tower's Range.

**Our own estimate:** there's no page for the Helper, so only its first numbers are from a page. Its steps, limits and research follow Lens. It multiplies Ember's Damage, Static's Stun, and the Bonus of Midas and Lens.

## Money

| Money | Comes from | Buys | After the run |
|-------|-----------|------|---------------|
| **Cash** ($) | $80 to start, beating enemies, the end of each wave from wave 2 (Cash / wave, then interest) | upgrades for this run | gone |
| **Coins** | most enemies, the start of each wave from wave 2, missions, milestones, 50 on your first visit to the Workshop | permanent upgrades and unlocks in the **Workshop**, research in the **Lab** | kept |
| **Gems** | 5 from every Overlord, gem gifts, floating gems, milestones, missions, the Store | **cards**, card slots, more labs, modules, rushing research, swapping missions | kept |
| **Stones** | every Overlord (one for each tier, but none during Intro sprint), milestones, weekly boxes, the Event shop, the Holiday bundle | **ultimate weapons**, card mastery, assist slots | kept |
| **Medals** | events, weekly boxes | the **Event shop** | kept |
| **Keys** | milestones, missions and weekly boxes | the **Vault** | kept |

- **Cash from an enemy** is its number in the table below × the wave's value × Cash bonus and the rest. The wave's value is $1, and $1 more every 10 waves. From wave 200 it's $20, and $1 more every 20 waves.
- **Late enemies:** one that's beaten 3 or more waves after it came pays half its coins. The page says "late"; the 3 waves are our own estimate.
- **A skipped wave** pays Cash / wave, interest and Coins / wave, and 1.1 times what the last wave's enemies paid.
- **Gem gift:** 6 gems about every 10 minutes you play, at any game speed. One waits at a time (5 with the Vault's Gem stack), and 60 a day at most. In the original these come from adverts. Here there are none.
- **Floating gem:** press it for 2 gems. The first in a run comes from wave 10, if it's 11 minutes since you last pressed one. After that it takes 30 minutes and 400 waves, up to 10 a run. **Our own estimate:** those minutes go on while the game is closed.
- **Big purchases ask first:** 200 gems or 100 stones and up. Settings > Display turns that off.
- 5 gems from every Overlord isn't on Ciaran's page. It's ours, and stays. Daily gems stay at 50, as he asked before (the page says 20).

**How fast stones come in.** Playing 2 hours a day at ×5 is about 7,200 waves a week.

| Tier | From Overlords | Boxes and medals | A week | Top level for all weapon parts (263,502 stones) |
|------|----------------|------------------|--------|------|
| 1 | 720 | 67 | 787 | 6 and a half years |
| 5 | 3,600 | 67 | 3,667 | 1 year 5 months |
| 10 | 7,200 | 67 | 7,267 | 8 months |
| 14 | 11,200 | 67 | 11,267 | 5 and a half months |

Ciaran chose this on 29 December 2026. On the page only the Overlord on every 50th wave drops stones, which made it about 5 times slower.

That leaves out what's paid once: 750 from the Holiday bundle and 13,605 from all the milestones. Buying the weapons (13,355), their pluses (162,740) and card mastery (28,500) comes on top.

Nothing is for sale for real money. Workshop levels are where every later run starts. They don't make cash prices go up.

## Enemies

Health, speed, coins, cash and spawn rules are from the enemy table and descriptions Ciaran sent. The names and looks are our own. "×1" means the same as a Drifter; speed 1 is 46 pixels a second. Coins and cash are before bonuses, and every enemy but a Drifter drops coins.

### Normal enemies

Their shares of a wave always add up to 100%. At most 120 are on screen at once.

| Enemy (in the table) | Looks like | From wave | Health | Speed | Coins | Cash | What it does |
|-------|-----------|-----------|--------|-------|-------|------|--------------|
| **Drifter** (Basic) | orange square | 1 | ×1 | ×1 | 0 | ×1 | nothing special |
| **Dart** (Fast) | yellow arrowhead | 2 | ×1 | ×2.1, rising to ×3.9 from wave 750 | 2 | ×1.5 | fast |
| **Brute** (Tank) | purple hexagon | 5 | ×5 | ×0.6 | 4 | ×3 | slow and tough |
| **Spitter** (Ranged) | green triangle | 11 | ×1 | ×1.2 | 2 | ×1.5 | stops at a distance and shoots |
| **Bulwark** (Protector) | teal shield in a ring | 80, on tier 2 and up | ×0.6 | ×0.4 | 3 | ×1.5 | everything in its ring, itself included, takes 40% less damage and can't be destroyed outright by Extra orb, Death ray or Nuke |

Only one Bulwark comes in a wave, then none for 10 waves (9 from tier 4, 8 from tier 7, 7 from tier 10). At most 10 are on screen.

### Overlords (Boss)

A big red star with ×20 health and ×0.4 speed, worth 5 coins and ×5 cash. One leads every 10th wave. It can't be destroyed by Extra orb, Death ray or Nuke, and takes half of Thorn damage. At most 10 are on screen.

### Elites

At most one comes in a wave, or two much later on. They can't be destroyed by Extra orb or Death ray. Each has 4 coins and ×3 cash. At most 8 of a kind and 20 in all are on screen; Shards don't count.

| Enemy (in the table) | Looks like | Health | Speed | What it does |
|-------|-----------|--------|-------|--------------|
| **Leech** (Vampire) | pink crescent | ×2 | ×0.4 | stops at a distance and drains 2% of the tower's full health a second, whatever its defences. Health regen and Life steal stop while it does |
| **Lancer** (Ray) | white needle | ×1 | ×0.4 | charges for 30 seconds, then fires a beam that hits twice as hard as a Drifter. Can't be knocked back |
| **Splitter** (Scatter) | blue ball of triangles | ×2 | ×0.6 | breaks in two, 4 times over. The Shards have 1, 1/4, 1/9 and 1/16 of a Drifter's health |

Chance of an elite in a wave, shared equally by the three kinds. Waves are for tier 1; each tier brings them 10% sooner.

| Chance | 1% | 4% | 9% | 16% | 25% | 36% | 49% | 64% | 81% | 100% |
|---|---|---|---|---|---|---|---|---|---|---|
| First elite, from wave | 500 | 1,000 | 1,500 | 2,000 | 3,000 | 4,000 | 5,000 | 6,000 | 7,000 | 8,000 |
| Second elite, from wave | 8,000 | 9,000 | 10,000 | 11,000 | 12,000 | 13,000 | 14,000 | 15,000 | 16,000 | 17,000 |

The percentages are Ciaran's, and fit the 0.33% each on the wave 502 and 525 screenshots. The waves were looked up at [Game Vault](https://the-tower-idle-tower-defense.game-vault.net/wiki/Enemies) and [tower-hub.com](https://www.tower-hub.com/wiki/enemy/enemies).

### Fleets

One of three kinds, with 10 to 15 escorts. All have ×20 health, 4 coins and ×3 cash. They can't be knocked back or destroyed by Extra orb or Death ray, and Thorns do only 15% of their damage, based on the health they have left.

| Enemy (in the table) | Looks like | Speed | Escorts | What it does |
|-------|-----------|-------|---------|--------------|
| **Gremlin** (Saboteur) | lime spiky imp | as fast as a Dart | Darts | does no damage. Each hit takes a level off an ultimate weapon, and turns it off once it has none left. The levels come back when the Gremlin is beaten |
| **Herald** (Commander) | gold pennant in a ring | ×0.2 | Brutes | gives enemies near it more health: ×1.15 a pulse, up to 8 times |
| **Dynamo** (Overcharge) | violet core with coils | ×0.2 | Spitters | shoots from a distance. It starts as weak as wave 1, but each hit is 1.4 times the last. It fires one more shot when beaten |

When they come was looked up on [tower-hub.com](https://www.tower-hub.com/wiki/enemy/fleet-enemies).

**Our own estimates:** when Bulwarks start and how common they are (1% of enemies at wave 80, 4% by wave 500), the size of a Bulwark's ring and a Herald's reach, how often fleets attack or pulse, and the size of a Herald's boost, because the websites disagree.

What Overlords, fleets and elites leave for modules is under Modules.

### Wave table

Waves 50, 114, 226, 250, 451, 502, 525 and 870 are Ciaran's balance targets. The game fills in the waves between them smoothly.

| Wave | Health | Hit | Drifter speed | Dart speed | Drifter / Dart / Brute / Spitter | Enemies |
|------|--------|-----|---------------|------------|----------------------------------|---------|
| 1 | 2 | 1 | 1.00 | 2.10 | 100 / 0 / 0 / 0% | 8 |
| 10 | 8 | 3 | 1.01 | 2.11 | 90 / 6 / 4 / 0% | 10 |
| 20 | 30 | 10 | | | | |
| 35 | 150 | 35 | | | | |
| 50 | 477 | 81 | 1.03 | 2.16 | 82 / 8 / 7 / 3% | 17 |
| 114 | 6,190 | 544 | 1.08 | 2.63 | 74 / 10 / 10 / 6% | 22 |
| 226 | 84,290 | 3,360 | 1.17 | 3.20 | 69 / 11 / 13 / 7% | 26 |
| 250 | 142,350 | 4,610 | 1.21 | 3.31 | 67 / 12 / 14 / 7% | 28 |
| 451 | 2,539,500 | 27,620 | 1.35 | 4.33 | 62 / 13 / 16 / 9% | 32 |
| 502 | 4,563,500 | 39,250 | 1.37 | 4.70 | 62 / 13 / 16 / 9% | 32 |
| 525 | 5,514,500 | 45,030 | 1.38 | 4.73 | 62 / 13 / 16 / 9% | 32 |
| 870 | 179,790,000 | 267,440 | - | - | - | - |

The numbers between wave 2 and wave 50 are our own. They're gentler than before, because Drifters don't pay coins any more and a new player would never get past wave 10. Past wave 870 health and hits rise along a curve to wave 4500, from the tier 24 screenshot. Past wave 525 speeds rise gently (a Dart reaches 3.9 times a Drifter at wave 750). The mix and the number of enemies stay as they are.

## The Workshop

Four tabs, from Ciaran's screenshots. Some upgrades stay hidden until you unlock their group, in order:

- **Attack:** Damage, Attack speed, Critical chance, Critical factor. Then Range and Damage / metre (50 coins for both), then Multishot chance and Multishot targets (400 for both), then Rapid fire chance and duration (1,500 for both). Rapid fire makes the tower shoot 4 times as fast; each shot can start it, unless it's already going. Then Bounce shot chance, targets and range (10,000 for all three), then Super critical chance and factor (100M for both), then Rend armour chance and factor (500B for both). A multishot shoots at several enemies at once.
- **Defence:** Health and Health regen. Then Defence % (ignores a share of each hit) and Defence absolute (takes a fixed amount off each hit), 75 coins for both. Then Thorn damage (500): an enemy loses a share of its full health with each hit it lands, including shots and beams from a distance, and Overlords lose half as much. Then Life steal (2,000), then Knockback chance and force (5,000 for both), Orb speed and Orbs (15,000), Shockwave size and frequency (100,000), Land mine chance, damage and radius (400,000), Defy death (1.5M), and Wall health and rebuild (500M).
- **Utility:** Cash bonus and Cash / wave (40 coins for both), then Coins / kill and Coins / wave (100 for both), then the Free attack, defence and utility upgrades (800 for all three), then Interest / wave (5,000), then Recovery packages (1.5M): a chance after each wave to repair the tower, by how much, and how far past full health. Then Enemy level skips (1B).
- **Ultimate:** weapons bought with stones: see below.

Values and coin prices were looked up at [towerstats.org](https://towerstats.org/guide/workshop/), [tower-hub.com](https://www.tower-hub.com/wiki/workshop/attack-upgrades) and [Game Vault](https://the-tower-idle-tower-defense.game-vault.net/wiki/Workshop), because the Fandom page Ciaran linked couldn't be opened. Every Damage, Attack speed, Critical chance, Range, Multishot, Rapid fire, Bounce shot, Super critical chance, Defence %, Thorn damage, Life steal, Free upgrade, Interest and Package chance level is from the tables Ciaran sent: values, prices and running totals. His Critical factor table lists every 10th level, and the prices between are worked out so the running totals match to within 0.2% from level 20 on. Its price jumps at levels 101, 111, 121, 131 and 141. His Damage / metre table is the same kind: levels 1 to 79 cost the same as Range, the rest fit his running totals, and prices jump at the start of every ten levels from 101. Super critical factor is worked out the same way, and jumps from level 81. So is Rend armour: its totals match to within 0.6%, and prices jump at levels 41, 81, 121, 161, 201, 241 and 281. His Health, Health regen and Defence absolute tables list level 1 and every 100th level; values, prices and totals all match. Level 1 of Health regen shows as 0 in the table and as 0.04 a second in his screenshot, so we use 0.04. Past level 5,000 the prices of Damage, Health and Health regen jump at the start of each hundred levels, because that is what the running totals add up to. The rest match every price in Ciaran's Workshop screenshots to within 0.3%. Three of the values there include a bonus: Cash bonus ×1.32 is ×1.10 with the Cash card, Coins / wave 33 is 30 with ×1.10, and Defence absolute 55 is about 45 with ×1.21 from the Lab.

| Upgrade | Levels | Level 1 | Top level | Coins for them all |
|---------|--------|---------|-----------|--------------------|
| Damage | 6,000 | 6 | 71.11M | 816T |
| Attack speed | 99 | 1.05 | 5.95 | 3.6M |
| Critical chance | 79 | 2% | 80% | 1.41M |
| Critical factor | 150 | ×1.3 | ×16.2 | 259B |
| Range | 79 | 30.5 m | 69.5 m | 1.46M |
| Damage / metre | 200 | ×0.00079 | ×0.059 | 315.6T |
| Multishot chance | 99 | 0.5% | 49.5% | 4.26M |
| Multishot targets | 7 | 3 | 9 | 530K |
| Rapid fire chance | 85 | 0.4% | 34% | 2.79M |
| Rapid fire duration | 99 | 0.65 s | 5.55 s | 4.63M |
| Bounce shot chance | 85 | 0.8% | 68% | 3.23M |
| Bounce shot targets | 7 | 2 | 8 | 971K |
| Bounce shot range | 60 | 2.1 m | 8 m | 3.82T |
| Super critical chance | 100 | 0.2% | 20% | 5.63T |
| Super critical factor | 120 | ×1.3 | ×13.2 | 214.5T |
| Rend armour chance, Rend armour factor | 299 | 0.2%, ×0.002 | 30%, ×0.3 | 419q each |
| Health | 6,000 | 10 | 6.71B | 748T |
| Health regen | 6,000 | 0.04 | 10.17B | 74.8T |
| Defence % | 99 | 0.5% | 49.5% | 2.77M |
| Defence absolute | 5,000 | 1 | 80.21M | 1.23T |
| Thorn damage | 99 | 1% | 99% | 2.33M |
| Life steal | 80 | 0.1% | 4.46% | 1.48M |
| Knockback chance | 80 | 1% | 80% | 1.6M |
| Knockback force | 40 | 0.142 | 6.08 | 184K |
| Orb speed | 38 | 0.15 | 6.1 turns a minute | 343K |
| Orbs | 4 | 1 | 4 | 493K |
| Shockwave size | 35 | 0.05 | 2.35 | 600K |
| Shockwave frequency | 40 | -0.15 s | 14 s | 974K |
| Land mine chance | 50 | 0.6% | 30% | 15.5M |
| Land mine damage | 200 | 10% | 2,100% | 2.45q |
| Land mine radius | 50 | 0.02 | 1.5 | 77.5B |
| Defy death | 75 | 0.4% | 30% | 1.72B |
| Wall health | 1,800 | 0.1% | 200% | 3.21q |
| Wall rebuild | 300 | -2 s | 600 s | 40.4T |
| Cash bonus, Cash / wave | 149 | ×1.01, $4 | ×2.49, $596 | 14.82M each |
| Coins / kill, Coins / wave | 149 | ×1.01, 2 | ×2.49, 150 | 19.47M each |
| Free upgrades | 99 | 0.5% | 49.5% | 4.05M each |
| Interest / wave | 99 | 0.06% | 5.94% | 7.36M |
| Package chance | 60 | 6.4% | 30% | 321M |
| Package repair | 300 | 14.4% | 134% | 1.33T |
| Max recovery | 500 | ×1.53 | ×16.50 | 15.77T |
| Enemy attack and health level skip | 699 | 0.10% | 35% | 123.43Q each |

**Estimated:**

- The websites only list some levels (the first 10 of most upgrades, then every 10th or 100th). The ones between follow a smooth curve.
- Damage, Health, Health regen and Defence absolute have nothing listed from level 2 to 99, so those are a curve that fits both ends, the total, and the 55 coins for level 2 in Ciaran's screenshots.
- Cash prices inside a run: no site gives them. Damage, Attack speed, Critical chance, Critical factor, Thorn damage, the three Free upgrades and Interest follow a curve through the prices in Ciaran's screenshots: the first price + rise × (levels bought in the run)^2.82. Its shape comes from six Thorn damage prices ($328 at 34% to $1.37K at 57%). The others only have one price each, and we assume Workshop levels don't count. Every other cash price is still our own guess.
- Damage / metre between the levels Ciaran listed: a smooth curve up to level 70 that hits every listed value. Its cash price in a run, and the ones for Multishot targets, Rapid fire, Bounce shot, Super criticals, Rend armour, and everything in Defence from Knockback force on, are our own guess.
- A metre is 4.67 pixels, so the starting 30 m is the same ring as before.

Defence %, Defence absolute, Thorn damage and everything in Utility but Recovery packages used to be open from the start, so a save from before that changed keeps them open.

**Damage shown** = Workshop × Lab × Damage card × module × perks, plus what Berserker adds, with no rounding on the way. The perk part is (1 + 0.15 × how many) × (1 + Standard perk bonus). Berserker adds at most 7 times the rest, so 8 times in all. **Attack speed** = Workshop × Lab × card, plus module sub-effects. **Damage / metre** makes a bolt hit for damage × (1 + Damage / metre × metres), counting whole metres from the tower to the enemy, rounded down. The Lab multiplies the Workshop value, and module sub-effects add to it. It works on bolts, not ultimate weapons. The formulas are from Ciaran; relics and enhancements aren't in this game.

Press an upgrade's name to see what it does, its value now and next, its level and its top level. Pressing the price buys it. See "What things do" under Screens.

**Bounce shot:** when a bolt first hits, there's a chance that it bounces on to the nearest enemy within Bounce shot range (measured from edge to edge), up to as many times as Bounce shot targets says. It does its full damage each time, never hits the same enemy twice, and follows its target even if that's knocked further away. Knockback always pushes away from the tower, so a bounce can't push an enemy towards it. Ciaran's text doesn't say when the chance is rolled or what damage a bounce does, so those two are our choice. Module sub-effects are from [towerstats.org](https://towerstats.org/guide/modules/).

**Super criticals:** when a shot is critical, there's a chance that it's super critical too. It then does Critical factor × Super critical factor times the damage, and its number shows with two exclamation marks. Research adds to the chance and multiplies the whole factor: 13.2 × 1.80 = ×23.76 at most. That's our reading: only Coins / kill has the formula spelled out, and we use the same one here. Bolts can be super critical; ultimate weapons can't.

**Rend armour:** each bolt that hits has a chance to weaken that enemy's armour for good. Each time adds Rend armour factor to what bolts do to it, so three times at ×0.3 makes them do ×1.9. The most is 8 times (800%), or 15.5 with all the research. It counts from the next hit, which is our choice. Only bolts gain from it, not ultimate weapons, thorns or orbs.

**Defence %** adds up the Workshop (49.5% at most), research (10%), the Extra defence card (11%), the perk (25% with research) and module sub-effects (8%, and as much again from an assist slot). It stops at 98%.

**Thorns** work even when a hit does no damage. Enemies in a Bulwark's field take 60% less from them. A Leech drains instead of hitting, so it takes none until you research Bitter thorns: then 0.5% to 5% of Thorn damage each second. Thorns never bring Life steal.

**Life steal** repairs the tower by a share of the whole damage of each bolt, including Multishot and bounces, and counting any beyond what the enemy had left.

**Knockback** pushes an enemy straight away from the tower, even after a bounce. The push is 45 pixels × Knockback force ÷ the enemy's mass, so a Drifter moves 17 pixels (about 4 m) with no levels and 261 (56 m) at level 40. Fleets and Lancers never move. Prices are from Ciaran's tables. Force is 0.4 + 0.142 × level, as his text says. His rows 1 to 29 go up by 0.15 instead, which would make level 30 weaker than level 29.

| Mass | Drifter, Dart, Spitter | Bulwark | Brute | Overlord | Leech, Splitter, Shard | Lancer | Fleets |
|---|---|---|---|---|---|---|---|
| to wave 525 | 1.05 | 2.1 | 5.1 | 13 | 200 | 500 | 1,000 |

These are the same on all seven of Ciaran's screenshots, from wave 50 to 525. His text says enemies get heavier later on. **Our own estimates:** the 45 pixels, and that mass grows by 0.1% of itself a wave after wave 525 (double at wave 1,525).

**Orbs** go clockwise, and destroy any normal enemy they touch, unless a Bulwark protects it. There can be 10: 4 from the Workshop, 2 from perks, 2 from an armour module and 2 from its assist slot. They circle 60 m out, even when Range is less, and half of any Range past 60 m is added to that (**our own estimate**: Ciaran's text only says it's less than all of it). The **Extra orb** card's go the other way at (Orb speed + the card's number) turns a minute, at the edge of Range. Two pieces of research add one more each, and each slows them by 5%. With the **adjuster** researched, - and + (or [ and ]) in a run move them between 60 m, or the edge of Range if that's nearer, and 1.3 times Range, but not while an Overlord is alive. With research, an orb takes up to 2% of an Overlord's full health each time it reaches it.

**Shockwave** pushes everything it reaches away from the tower, except Overlords. It's never more often than every 7 seconds. **Our own estimates:** it reaches Shockwave size × Range, and pushes 15 m whatever an enemy weighs.

**Land mines:** a beaten enemy may leave one where it was ([Game Vault](https://the-tower-idle-tower-defense.game-vault.net/wiki/Land_Mine) says they come from kills). It blows up as soon as an enemy is within its radius, or when its time is up, and hits everything within it. Damage is Land mine damage × Damage × (1 + Critical factor × Critical chance) × (1 + Super critical factor × Super critical chance × Critical chance). Research adds to the Workshop's percentage. The perk (×3.5, up to 5) was looked up at [towerstats.org](https://towerstats.org/guide/perks/). **Our own estimates:** a radius of 1 is 10 m, a mine waits 10 seconds before research, and at most 60 lie about at once.

**What saves the tower**, in this order: **Defy death** may ignore a hit that would destroy it. **Energy shield** blocks any hit that would do damage. **Second wind** brings it back. Demon mode and Nuke can do it too with the Vault, which can also change the order.

**The Wall** holds enemies back until its health is gone. Its health is a share of the tower's, 300% at most with research. While it's rebuilt it stops nothing, and when it's back it pushes everything inside out. That never takes less than 150 seconds. It only repairs itself with Wall regen research, and only goes past full with Thicker wall as well. Enemies that hit it take no Thorn damage without Wall thorns. A run starts with it up. **Our own estimates**, because neither Ciaran's text nor the websites say: it stands 13 m from the tower, shots stop at it, Defence % and Defence absolute protect it, a Lancer's beam and a Leech's drain go over it, and a Gremlin can't get past it.

**Cash bonus** multiplies the cash enemies drop and Cash / wave, but not Interest. Cash / wave is paid first, so that wave's Interest counts it. Research multiplies the whole value: 2.49 × 2.98 = ×7.42 at most. That's our reading, from the formula for Coins / kill.

**Coins / kill** multiplies coins from enemies. Its value is (Workshop × Lab + module sub-effect) × Coins card × the All coins and Coins or health perks, which is Ciaran's formula without what this game doesn't have. The tier, relics, Store packs, a Generator's main effect and ultimate weapons multiply it after that, without changing the number shown.

**Coins / wave** is Workshop × Lab (447 at most) plus a module sub-effect, times the total coin bonus and the All coins perk. Coins / kill doesn't change it. That the Coins card does is our reading.

**Free upgrades:** after each wave, each tab has its own chance to raise one of its upgrades by a level, for this run. It only picks from upgrades that are unlocked and not at their top level. Each wave that Wave skip skips gives all three another go. Past 100%, the rest is the chance of a second one, but the most you can reach is 49.5% + 10% (card) + 31.25% (perk) = 90.75%, the same as in Ciaran's text, plus up to 12% from module sub-effects.

**Recovery packages** apply themselves as soon as they appear. They can lift health past full, up to Max recovery; Health regen and Life steal stop at full. Their chance is at most 30% + 4% (research) + 33% (card) + 15% (module sub-effect) = 82%. Ciaran's text says Max recovery starts at ×1.00 with +0.031 a level, but his table fits ×1.50 with +0.03, so we use the table. **Our estimate:** each level of Max recovery research adds 0.01 to it, so ×16.70 at most.

**Enemy level skips** have no luck in them. After each wave, and for each one Wave skip skips, the share is added up, and every whole 100% keeps enemies' attack or health at the same level for one wave. So 50% skips every other wave. The two are separate, and module sub-effects add to them.

**Interest / wave** is a share of the cash you hold after Cash / wave (× Cash bonus) is paid. Research multiplies it, and Cash bonus doesn't. One wave pays $50 at most, or up to $15,000 with Max interest research. The $ at the top turns bright green when the wave would pay the most if it ended now.

**Enemies heat up:** each hit an enemy lands on the tower makes its own next one ×1.04 as hard, with no limit. A Dynamo has ×1.4 instead. A Leech takes a share of full health, so it stays the same.

**A hit on the tower** loses Defence % first, then Defence absolute, as in the health formula Ciaran sent. Its last part, less damage in the Time field, isn't in this game yet.

**Long ranges:** once the ring would reach past the edge, the view moves further out so it always fits, and enemies start further away, just outside it. Range research can be set to any lower level between runs, with - and + in its box. A run in progress keeps its setting. Module Range and Damage / metre use the same metres; a Gravity well's size is its width, on its own scale.

### Enhancements

A second set of upgrades that multiply the first. One piece of research, Enhancements (tier 9, wave 10), opens them. They follow each tab's upgrades in the Workshop, cost coins, and all start at ×1. The next one opens when you've spent enough on the Enhancements in the same tab.

| Tab | Enhancement | Coins to spend first | A level | Levels | At the top |
|---|---|---|---|---|---|
| Attack | Damage | none | +0.01 | 400 | ×5 |
| Attack | Rend armour (chance, factor and limit) | 50B | +0.01 | 400 | ×5 |
| Attack | Critical factor | 500B | +0.01 | 400 | ×5 |
| Attack | Damage / metre | 5T | +0.01 | 400 | ×5 |
| Attack | Super critical factor | 50T | +0.01 | 400 | ×5 |
| Attack | Attack speed | 500T | +0.01 | 100 | ×2 |
| Defence | Health | none | +0.01 | 400 | ×5 |
| Defence | Health regen | 50B | +0.01 | 400 | ×5 |
| Defence | Defence absolute | 500B | +0.01 | 400 | ×5 |
| Defence | Land mine damage | 5T | +0.06 | 400 | ×25 |
| Defence | Wall health | 50T | +0.01 | 400 | ×5 |
| Defence | Orb size | 500T | +0.01 | 200 | ×3 |
| Utility | Cash bonus (also Cash / wave, Interest and its limit) | none | +0.01 | 400 | ×5 |
| Utility | Coin bonus (the tier's bonus and Coins / kill, so squared for enemies you beat) | 50B | +0.01 | 200 | ×3 |
| Utility | Cells / kill | 500B | +0.01 | 200 | ×3 |
| Utility | Free upgrades (all three) | 5T | +0.01 | 100 | ×2 |
| Utility | Recovery packages (Package repair and Max recovery) | 50T | +0.01 | 300 | ×4 |
| Utility | Enemy level skips (attack and health) | 500T | +0.01 | 60 | ×1.6 |

The first level always costs 5B coins. After that Coin bonus, Free upgrades and Enemy level skips have their own prices. Level 100 of most costs 2.63q, which is 2.63 million billion. The Vault takes up to 22.5% off.

Nearly everything is from Ciaran's pages. **Our own estimates:**

- **Damage** and **Attack speed**, which have no table. Damage copies the other big ones, and Attack speed copies Free upgrades. They're `TOWER_ENHANCE` in `game_settings.gd`, ready to change.
- The research that opens them: where it is, 10B coins and 10 days.
- Prices of levels 2 to 9, 11 to 19 and so on for the ones with 300 or 400 levels, because the page lists every tenth. Ours add up to within 3% of its total for the first 100.
- Coins spent are counted before the Vault's discount, so buying the discount never sets you back.

No level costs more than 9Q coins, because this game can't count much further. The page's prices pass that near level 260 of the biggest, level 59 of Free upgrades and level 44 of Enemy level skips.

## Ultimate weapons

Bought with stones, on the Workshop's Ultimate tab. The first costs 5, then 50, 150, 300, 800, 1,250, 1,750, 2,400, 3,000 and 3,650. You pick from 3 at random. You can close the choice without buying, and the same 3 stay until you buy one.

All the weapons you own work by themselves, at once. Each waits for its cooldown before its first use, then fires and starts waiting again straight away. In a run, the Ultimate tab switches them on and off, as often as you like. Switching one on starts its wait again.

Each has 3 parts to upgrade with stones:

| Weapon | What it does | First to top level |
|--------|--------------|--------------------|
| **Storm arc** | A bolt that hits can set off lightning, which leaps to the nearest enemies. | Damage ×2.00 to ×7,961, Strikes 1 to 5, Chance 5% to 27.5% |
| **Seekers** | Launches missiles that chase enemies. | Damage ×10.00 to ×9,219, Missiles 5 to 20, Cooldown 3m 0s to 0m 20s |
| **Reaper wave** | Sends out marking waves, then a wave of damage that keeps going until it's spent. Marked enemies take far more damage from it, drop ×1.5 coins, and add to your health. | Damage ×2.00 to ×9,119, Marking waves 1 to 5, Cooldown 5m 0s to 0m 50s |
| **Time field** | Slows every enemy inside the tower's range. A new field replaces the old one. | Duration 5 s to 40 s, Slow 20% to 75%, Cooldown 3m 0s to 1m 0s |
| **Spark mines** | Lays mines that circle the tower. They blow up when touched and hurt everything near. Mines still there keep their place, and new ones fill the gaps. | Damage ×10.00 to ×9,219, Mines 3 to 6, Cooldown 3m 20s to 0m 50s |
| **Gold rush** | The tower turns gold, and every enemy it beats pays far more cash and coins. | Bonus ×5.00 to ×21.00, Duration 15 s to 53 s, Cooldown 5m 0s to 1m 40s |
| **Mire** | A swamp round the tower hurts everything in it, more every second, and slows it by 25%. | Damage ×10.00 to ×9,219, Duration 30 s to 100 s, Cooldown 2m 5s to 0m 50s |
| **Gravity well** | Opens near the tower and drags ordinary enemies in, out of its reach. Spitters can still fire. | Size 30 m to 70 m, Duration 15 s to 38 s, Cooldown 3m 20s to 0m 50s |
| **Searchlights** | Lights turn round the tower. Enemies in them take more damage from everything that isn't a share of their health. | Bonus ×8.00 to ×50.00, Angle 30° to 90°, Lights 1 to 4 |
| **Aegis** | Blocks part of every hit. It gets stronger with time, until a hit does damage. | Block 25% to 80%, Amplification 1% to 20%, Cooldown 5m 0s to 0m 50s |

Damage is the weapon's multiplier × the tower's Damage × (1 + Critical factor × Critical chance) × (1 + Super critical factor × Super critical chance × Critical chance).

**A fourth upgrade** opens on a weapon once you own all ten, free at its lowest value:

- **Thunderclap** (Storm arc): each strike has another go at Chance. If it works, it also does ×0.0005 to ×0.006 of the wave's enemy health, up to 100 times to each enemy.
- **Cover fire** (Seekers): one more Seeker every 13 seconds, down to 2. Both of these have 11 levels, for 12,650 stones: Ciaran's cost table goes on to 14, but gives no values past 11.
- **Gathering wave** (Reaper wave): each enemy a marking wave hits adds ×3 to ×108 of the weapon's damage to the last wave. 14 levels.
- **Merry-go-round** (Time field): enemies in the field circle the tower, once every 126 seconds down to 17, and are slowed another 2.5% to 65%. 13 levels, because the table has no value for 14.
- **Slow charge** (Spark mines): each mine adds ×0.5 to ×50.9 of the weapon's damage every second until it blows up. 14 levels.
- **Gold streak** (Gold rush): when it ends, pays income × ((1 + 0.03% × (level + 1)) ^ enemies beaten − 1). Only enemies that arrived during it count. If a new rush starts first, the old one pays then. 14 levels.
- **Rising bog** (Mire): its damage grows by 120% to 1,110% a second instead of 50%. 14 levels.
- **Last gulp** (Gravity well): when a well closes, everything it's holding takes ×0.05 to ×0.75 of the health of the wave's enemies. Wells also pull faster. 14 levels.
- **Long beam** (Searchlights): the Bonus grows with distance, by 1% to 15% of Damage / metre for each whole metre to the enemy. 14 levels.
- The Aegis doesn't have one yet: Ciaran's page mentions it but gives no details.

**Research for Storm arc:** *Storm arc shock* gives each strike a chance (2.5% to 17.5%) to shock an enemy, which then takes ×1.10 to ×1.66 damage from everything. *Weakening arc* makes an enemy hit 10% less hard for each 6% of its health lost to Storm arc, up to 3% a level. *Splitter arc* adds ×1.25 a level of the first hit's damage for each time the same Splitter or Shard has been hit before. The last two had no names in Ciaran's paste, so these are ours. **Our reading:** a shock lasts as long as the enemy does.

**Research for Seekers:** a Seeker only hurts its target until *Seeker explosions*, then others within 3 m, up to 13 m with *Seeker blast size*. *Seeker amplifier* makes the next Seeker to hit the same enemy stronger by ×2.5 to ×38.5 of the basic damage for each hit before it. *Seeker barrage* is a button (J) that launches 20 at once, up to 50, once a run; *Barrage recharge* lets you use it again after 1,500 waves, down to 200. **Our own estimates:** Seekers fizzle out after 5 seconds with nothing to hit, before *Seeker flight time* adds up to 20; a radius of 1 is 10 m, as for Land mines; and the amplifier's numbers are multiples, because the text gives no unit.

**Reaper wave:** the marking waves reach everything on the field. The last wave stays inside the tower's range, goes round again until its damage is spent, and only spends what each enemy's health takes. Damage from a second use is added to what's left, and the ring turns blue. Each marking wave that hit an enemy adds ×5 to what the last wave does to it. Every marked enemy you beat adds 0.05% to your health for the run, up to 500%. *Reaper amplifier* raises the ×5 to ×50, *Reaper health* the limit to 1,250%, and *Reaper coins* the coins to ×2.50. **Estimated:** the starting ×1.50 coins and 500% are worked back from the research tables, and Gathering wave's numbers are multiples of the weapon's damage, because the text gives no unit.

**Research for Time field:** *Time field duration* (up to +30 s, so it can stay on all the time), *Time field range* (up to 60 m past the tower's range), and *Time field shelter*: the tower takes 10% less damage while it's on, after Defence and Flat defence, or up to 25% with *Shelter strength*. **Our reading:** Merry-go-round's slow multiplies with the main one, so together they can pass the 90% limit, and fleets get half of it. A Leech's drain ignores the shelter, as it does every defence.

**Research for Spark mines:** *Spark mine blast* (up to 20 m wider), *Spark mine spin* (up to 16° a second faster), *Spark mine stun* (2.4 s, and half for fleets) and *Charge jump*, which counts a mine as charged for 5 to 50 seconds more for each time the enemy was hit by one before. Charge jump opens with the fourth upgrade, because the page gives no milestone. **Estimated:** the starting blast (about 12 m) and spin (4° a second), and that the page's radius of 1 is 10 m and its speeds are degrees a second.

**Research for Gold rush:** *Gold rush bonus* (up to +3.75, before the perk's ×1.5) and *Gold rush duration* (up to +20 s).

**Mire:** at Damage ×100 an enemy takes ×100, ×150, ×300, ×450 and so on, a step more each second. An enemy the Mire has hurt counts as poisoned until it's beaten, which is what Swamp fever looks for. Research: *Mire size* (up to 12 m further), *Mire stun* (a 5% chance to stop for 1 second on entering, up to 80% and 10 seconds with *Mire stun chance* and *Mire stun time*), and *Mire rend*, which adds 3% to 90% of the Rend armour on an enemy to the Mire's damage. That starts with Drifters, and *Mire rend: more enemies* adds the others in the order on Ciaran's page. **Our reading:** Rising bog replaces the 50%, the count carries on if an enemy leaves and comes back, a new Mire counts as entering again, and fleets stop for half as long. Ours always sits round the tower, so when Duration passes Cooldown it simply never stops: there's no second swamp elsewhere.

**Gravity well:** it opens further out as the range grows, a little faster than the range itself. Research: *Gravity well damage* (0.2% to 2% of an enemy's full health a second, for everything in a well, and Bulwarks can't block it), *Gravity well coins* (×1.50 to ×11.00 for anything beaten in a well), *Second Gravity well* on the other side of the tower, and *Quiet Gravity well*, which stops Spitters firing out of one. With both that research and the Twin wells module there are three. **Estimated:** its distance grows 10% faster than the range, Last gulp's pull is 1.5 times as fast, and the damage reaches Overlords, elites and fleets even though the pull doesn't.

**Searchlights:** *Searchlight Seekers* launches a Seeker every 19 seconds, down to 2, at Seekers' Damage, or ×14 if you don't own Seekers. *Searchlight coins* is ×1.10 to ×3.00 for anything beaten in a light. The stone prices add up to 53,486; the page says 53,236, but its rows don't. **Estimated:** how fast they turn, and Long beam's formula, bonus × (1 + share × Damage / metre × metres). [tower-hub.com](https://www.tower-hub.com/wiki/workshop/damage-per-meter) describes the effect, but we found no formula.

**Aegis:** damage that gets through = hit × (1 − Block) × (1 − Amplification) ^ steps, before Defence (our reading). It takes a step each time its cooldown runs out, and one for each wave that Wave skip skips if it has already taken one in this wave. Fully upgraded and never hurt, it reaches 99.99% after 35 steps, 29 minutes and 10 seconds. **Our reading:** a hit that the defences stop completely doesn't reset it.

- The Aegis starts again from its basic Block when a hit does damage. It never stops more than 99.99% of a hit.
- Time field slows fleets half as much. Gravity well doesn't pull Overlords, elites or fleets.
- Gremlins take levels from a random weapon.

The list, the first and top values and the shop's rules are Ciaran's. The steps between and the prices were looked up at [towerstats.org](https://towerstats.org/guide/ultimate-weapons/), [tower-hub.com](https://www.tower-hub.com/wiki/uw/the-dome) and [Game Vault](https://the-tower-idle-tower-defense.game-vault.net/wiki/Golden_Tower). The names and looks are our own.

All the prices are from Ciaran's tables. **Estimated:** how far and fast each weapon reaches in our units.

The first Aegis was a different weapon: a shell that went up for 20 seconds. Anyone who has it keeps it with at least the same Block, and it counts as the first weapon.

## The Lab

The Lab opens at wave 30. Research costs coins and takes real time. It carries on during runs and while the game is closed, and its bonus is permanent. Research that isn't open yet is hidden, with a line at the bottom saying how much there is.

- You start with one lab. Four more cost 100, 400, 1,400 and 3,000 gems. Each lab runs one piece of research.
- **Rush** finishes research now for gems: about 7 for an hour, 163 for a day, 1,000 for a week.

| Group | Research | A level gives | Levels |
|-------|----------|---------------|--------|
| Main | Starting cash | +$5 | 99 |
| Main | Lab coin discount | 0.3% off all research | 99 |
| Main | Lab speed (from wave 150) | +0.02 | 99 |
| Main | Attack, Defence and Utility discount (tier 2, waves 40, 50 and 60) | 0.3% off that tab in the Workshop | 99 |
| Main | More round stats (from wave 250) | more numbers when a run ends, and a history of the last 20 | 1 |
| Main | Presets (from wave 400) | first 5 sets of equipped cards and 2 of modules, then 2 of bots | 2 |
| Main | Enhancements (tier 9, wave 10) | opens them in the Workshop | 1 |
| Attack | Damage, Attack speed | +0.02 | 100, 99 |
| Attack | Critical factor | +0.03 | 99 |
| Attack | Range (tier 2, wave 30) | +0.02 | 80 |
| Attack | Damage / metre (tier 3, wave 30) | +0.02 | 99 |
| Attack | Super critical chance (tier 5, wave 200) | +0.1% | 50 |
| Attack | Super critical factor (tier 5, wave 200) | +0.02 | 40 |
| Attack | Rend armour limit (tier 13, wave 10) | +25%, from 800% | 30 |
| Defence | Health, Health regen, Defence absolute | +0.03 | 100 |
| Defence | Defence % (tier 5, wave 30) | +0.2% | 50 |
| Defence | Bitter thorns (tier 2, wave 1,000) | +0.5% of Thorn damage to a draining Leech each second | 10 |
| Defence | Orb speed (tier 3, wave 80) | +0.1 | 20 |
| Defence | Orb hits on Overlords (tier 6, wave 750) | +0.2% of full health a hit | 10 |
| Defence | Extra orb adjuster (tier 6, wave 50) | - and + in a run | 1 |
| Defence | More Extra orbs (tier 6, wave 80) | +1 | 2 |
| Defence | Shockwave size (tier 3, wave 50) | +0.05, and can be set lower between runs | 20 |
| Defence | Land mine decay (tier 6, wave 30) | +0.5 s | 35 |
| Defence | Land mine damage (tier 6, wave 30) | +10% | 20 |
| Defence | Wall health (tier 8, wave 10) | +2% | 50 |
| Defence | Wall rebuild (tier 8, wave 10) | -10 s | 20 |
| Defence | Wall regen (tier 10, wave 70) | +10% of Health regen | 30 |
| Defence | Wall thorns (tier 10, wave 70) | +1% of Thorn damage | 20 |
| Defence | Unbreakable wall (tier 12, wave 10) | +1 s | 10 |
| Defence | Thicker wall (tier 14, wave 60) | +20% past full | 60 |
| Utility | Cash bonus, Cash / wave, Coins / kill, Coins / wave | +0.02 | 99 |
| Utility | Interest (tier 2, wave 80) | +0.02 | 99 |
| Ultimate | Storm arc shock (tier 7, wave 60), then Shock chance and Shock strength | 2.5% and ×1.10, then +0.5% and +0.04 | 1, 30, 14 |
| Ultimate | Weakening arc, Splitter arc (tier 16, wave 60) | +3%, +×1.25 | 30 |
| Ultimate | Seeker flight time, Seeker amplifier (tier 7, wave 30) | +1 s, +×1.5 | 20, 25 |
| Ultimate | Seeker explosions (tier 7, wave 30), then Seeker blast size | 3 m, then +0.5 m | 1, 20 |
| Ultimate | Seeker barrage (tier 8, wave 50), then Barrage size | 20 Seekers, then +5 | 1, 6 |
| Ultimate | Barrage recharge (tier 14, wave 60) | 1,500 waves down to 200 | 7 |
| Ultimate | Reaper health, Reaper coins, Reaper amplifier, Reaper cells (tier 3, wave 250) | +25%, +×0.05, +×1.5, +×0.1 | 30, 20, 30, 20 |
| Ultimate | Time field duration, Time field range (tier 7, wave 90) | +1 s, +3 m | 30, 20 |
| Ultimate | Time field shelter (tier 7, wave 90), then Shelter strength | 10%, then +0.5% | 1, 30 |
| Ultimate | Spark mine blast, Spark mine spin, Spark mine stun (tier 7, wave 40) | +1 m, +0.8° a second, 2.4 s | 20, 20, 1 |
| Ultimate | Charge jump (all ten weapons) | +5 s | 10 |
| Ultimate | Gold rush bonus, Gold rush duration (tier 4, wave 200) | +×0.15, +1 s | 25, 20 |
| Ultimate | Mire size (tier 7, wave 50) | +0.4 m | 30 |
| Ultimate | Mire stun (tier 7, wave 50), then Mire stun chance and Mire stun time | 5% for 1 s, then +2.5% and +0.3 s | 1, 30, 30 |
| Ultimate | Mire rend, Mire rend: more enemies (tier 16, wave 50) | +3%, one more kind | 30, 11 |
| Ultimate | Gravity well damage, Gravity well coins (tier 5, wave 150) | +0.2%, +×0.5 | 10, 20 |
| Ultimate | Second Gravity well (tier 5, wave 500), Quiet Gravity well (tier 14, wave 20) | opens them | 1 |
| Ultimate | Searchlight Seekers (tier 3, wave 400), Searchlight coins (tier 7, wave 80) | 1 s sooner, +×0.1 | 18, 20 |
| Bot | Cooldown for each bot (tier 5, waves 60, 70, 80 and 90) | 1 s sooner | 25 |
| Bot | Burn stacks (tier 10, wave 50) | +1 | 5 |
| Bot | Static linger time (tier 10, wave 50) | +0.5 s, from 3 s | 20 |
| Bot | Midas, Lens and Helper duration (tier 10, wave 50) | +0.5 s | 20 |
| Utility | Max interest (tier 2, wave 80) | $50 to $15,000 | 15 |
| Utility | Package after boss (tier 3, wave 200) | always one after an Overlord's wave | 1 |
| Utility | Package repair (tier 6, wave 150) | +0.4% | 20 |
| Utility | Max recovery (tier 6, wave 150) | +0.01 | 20 |
| Utility | Package chance (tier 6, wave 150) | +0.2% | 20 |
| Utility | Enemy attack and health level skip (tier 11, wave 200) | +0.1% | 20 |

What a level costs, before any discount or Lab speed:

| Level | 1 | 2 | 5 | 10 | 20 | 50 | 100 |
|-------|---|---|---|----|----|----|-----|
| Lab speed, Lab coin discount | 40, 20 s | 83, 9 m | 1,120, 1 h 13 m | 12,120, 6 h 31 m | 120,310, 1.6 days | 2.26M, 17 days | 19.36M, 97 days (level 99) |
| Most research | 30, 15 s | 71, 6 m | 772, 52 m | 6,170, 4 h 32 m | 46,540, 1 day | 623,890, 9 days | 4.31M, 50 days |

More round stats costs 250,000 coins and 12 hours, and the first level of Presets 350,000 and nearly 14. Its second level, 3.5M and 2 days, is our own estimate: in the original, bots are level 3.

The bonus multiplies the whole upgrade, so each Workshop level adds more and the most it can reach goes up too. At level 100, Damage research makes it ×3.

All 100 levels of Damage, 99 of Critical factor, Damage / metre and Lab speed, and 80 of Range are from Ciaran's tables, and so are all the levels of Cash bonus, Cash / wave, Coins / kill, Coins / wave, Interest, Max interest, Recovery package, Enemy level skip, the ultimate weapons, and the orb, Shockwave, Land mine and Wall research. Level 18 of Wall thorns was cut short in the paste ("182.B"), so its 182.4B is a guess. Lab coin discount uses the Lab speed table. The other research on the "Most research" line uses the same table, because the websites say it costs the same and it fits Ciaran's Labs screenshots, once their Lab speed (×1.10) and discount (0.9%) are taken off. The rest was looked up at [towerstats.org](https://towerstats.org/guide/labs/) and [tower-hub.com](https://tower-hub.com/wiki/lab/lab-upgrades). **Estimated:** the size and prices of the three Workshop discounts and Orb speed, the seconds for level 1 (the tables round them to 0 minutes) and Rush prices between known points.

Left out: **Game speed** research (Ciaran wants ×5 open to everyone from the start) and **Speed up**, which needs another kind of money.

The Lab goes by the computer's clock, so moving the clock forward finishes research early. That's fine for a game you play by yourself.

### Cells and Lab boosts

Elites drop cells, which make a lab work faster for a while. From Ciaran's Elite Cell, Cards and Card Mastery pages.

| Tier | Cells from each elite |
|---|---|
| 1 to 13 | 1 to the tier's number |
| 14, 15, 16, 17, 18 | 7–14, 11–15, 12–16, 12–17, 12–18 |
| 19 to 24 | 15 to the tier's number |

- **More cells:** *Reaper cells* research (×1.1 to ×3, for elites a Reaper wave has marked), then the Cells card (+2 to +14), then its mastery (×1.05 to ×1.32). A skipped wave pays 1.1 times what this wave's elites dropped. Intro sprint cuts them to a fifth.
- **Boosts** are bought for one lab at a time, for 1, 8 or 24 hours, and tick on with the game closed:

| Speed | ×1.5 | ×2 | ×3 | ×4 | ×5 | ×6 | ×7 | ×8 |
|---|---|---|---|---|---|---|---|---|
| Cells an hour | 15 | 100 | 840 | 3,360 | 11,900 | 60,000 | 250,000 | 1,000,000 |

**Our reading, where the page doesn't say:** a boost multiplies with Lab speed; buying the same speed again adds time, up to 7 days; a different speed waits until the boost ends, so nothing you paid for is lost; Rush counts the time that's really left; the pieces a Splitter breaks into drop none.

## Cards

Cards cost 20 gems each, or 200 for 10, and are random: 80% common, 17% rare and 3% epic. Copies raise a card's level (its stars): levels 1 to 7 need 1, 3, 8, 16, 28, 48 and 80 copies in total. A finished card is never drawn again.

Equip cards on the Cards screen. There are 22 slots. The first is free, and the rest cost 58,400 gems in all: 50, 100, 200, 300, 400, 500, 600, 750, 1,000, 1,200, 1,400, 1,600, 1,800, 2,500, 3,500, 4,500, 5,500, 6,500, 7,500, 8,500 and 10,000.

**Changing cards in a run:** press Esc, then Cards. What you change there changes in the run when you go back. Cards marked 🔒 can't be put on or taken off until the run ends, and nothing can change while an Overlord or a fleet is on the field.

**Sets:** Presets research gives 5 sets to switch between. Hold a set's button to rename it. In a run you can only switch to a set with exactly the same 🔒 cards.

| Card | Rarity | What it does | Level 1 | Level 7 |
|------|--------|--------------|---------|---------|
| **Damage** | common | Multiplies Damage | ×1.50 | ×4.00 |
| **Attack speed** | common | Multiplies Attack speed | ×1.25 | ×2.15 |
| **Health** | common | Multiplies Health | ×1.50 | ×4.00 |
| **Health regen** | common | Multiplies Health regen | ×1.40 | ×2.60 |
| **Range** | common | Multiplies Range | ×1.15 | ×1.45 |
| **Cash** | common | Multiplies the cash enemies drop | ×1.20 | ×2.40 |
| **Coins** | common | Multiplies all the coins you earn | ×1.15 | ×1.45 |
| **Slow aura** | common | Enemies inside the tower's range move this much slower | 13% | 31% |
| **Critical chance** | common | Adds to Critical chance | +5% | +11% |
| **Enemy balance** 🔒 | common | Each Drifter has an 80% chance to bring another, and enemies drop this much more cash | ×1.30 | ×1.90 |
| **Extra defence** | common | Adds to Defence % | +5% | +11% |
| **Fortress** | common | Multiplies Defence absolute | ×1.30 | ×2.20 |
| **Free upgrades** | rare | Adds to all three Free upgrade chances | +4% | +10% |
| **Extra orb** | rare | An orb circles the tower the other way round from the Workshop's, at this many turns a minute plus Orb speed. It destroys ordinary enemies it touches, but not Overlords, elites or anything a Bulwark protects | 2.6 | 5.1 |
| **Plasma cannon** 🔒 | rare | One big shot at each Overlord, just before it comes into range, takes off this share of its full health | 30% | 54% |
| **Critical coin** | rare | This share of Drifters carry 1 extra coin | 15% | 33% |
| **Mine stun** | rare | Land mines have a 40% chance to stun an enemy for this long, but not Overlords. Fleets are stunned for half as long | 1.4 s | 3.8 s |
| **Wave skip** | rare | Chance after a wave to skip the next one. You're paid for it, plus 1.1 times what the last one earned, and it can happen again straight away. Overlord waves aren't skipped | 9% | 19% |
| **Intro sprint** 🔒 | rare | Jumps ahead 10 waves at a time, up to this wave or your best on this tier. Every wave on the way has an Overlord and pays no coins | Wave 20 | Wave 100 |
| **Recovery package** | rare | Adds to Package chance | +15% | +33% |
| **Death ray** | epic | Every 11 seconds, a beam sweeps a quarter circle for this long. It destroys ordinary enemies it touches, but not Overlords, elites or anything a Bulwark protects | 2.3 s | 4.9 s |
| **Energy net** 🔒 | epic | Holds each Overlord still for this long when it comes into range | 2.5 s | 4.3 s |
| **Super tower** 🔒 | epic | Multiplies Damage for 15 seconds, after every 30 seconds of rest | ×2.50 | ×5.00 |
| **Second wind** 🔒 | epic | Once a run, when the tower would fall, it gets half its health back and can't be hurt for this long. The Wall is rebuilt too | 10 s | 40 s |
| **Demon mode** 🔒 | epic | Once a run, press its button (or F): the tower can't be hurt and its bolts do 300 times the damage for this long. Not during Intro sprint | 180 s | 300 s |
| **Energy shield** 🔒 | epic | Blocks one hit completely, then takes this long to recharge | 20 min | 8 min |
| **Wave accelerator** 🔒 | epic | Shortens the breather between waves by this much | 30% | 54% |
| **Berserker** | epic | This share of all the damage the tower has taken this run is added to its own, up to 7 times its Damage (8 in all) | 0.8% | 1.4% |
| **Ultimate crit** | epic | Chance for ultimate weapon hits to be critical: Storm arc, Seekers, Spark mines, Reaper wave and Mire | 1.00% | 3.00% |
| **Area of effect** | epic | More damage from Seekers, Land mines, Spark mines and Mire | 5% | 25% |
| **Nuke** 🔒 | epic | Once a run, press its button (or G): destroys this share of the enemies on the field, except Overlords and anything a Bulwark protects. The tower can't be hurt for 15 seconds after. Not during Intro sprint | 25% | 100% |

The Cards screen opens after your first two runs, with 40 gems on the first visit. The first card is always Damage or Attack speed.

Five cards only join the draw once you claim a milestone: Recovery package (tier 2, wave 750), Mine stun (tier 7, wave 250), Nuke (tier 11, wave 10), Ultimate crit (tier 14, wave 50) and Area of effect (tier 20, wave 80). Anyone who already had one keeps it and can still draw it.

The effects, values, 🔒 cards and set rules are from Ciaran's list. The slot prices were looked up at [towerstats.org](https://towerstats.org/guide/cards/) and match his total. **Our own:** what counts as "just before" Overlords come into range for Plasma cannon, and Wave skip never skipping an Overlord.

All the page's cards are in. Lab research that boosts or recharges cards is left out too: the page gives no numbers for it.

## Card mastery

A card at level 7 can be mastered for stones, from its box on the Cards screen and between runs only. That adds an effect while the card is equipped, and opens 9 levels of research that make it stronger. Mastery opens once you claim tier 16's wave 100 milestone and have 30 cards at level 7.

| Card | Mastery | Stones | What it does | At first | Top |
|---|---|---|---|---|---|
| Damage | **Sharper edge** | 750 | Multiplies Damage again. | ×1.40 | ×5.00 |
| Attack speed | **Faster still** | 750 | Multiplies Attack speed again. | ×1.03 | ×1.30 |
| Health | **Thicker walls** | 750 | Multiplies Health again. | ×1.20 | ×3.00 |
| Health regen | **Quick mortar** | 750 | Multiplies Health regen again. | ×1.40 | ×5.00 |
| Range | **Long shots** | 750 | Multiplies Damage / metre. | ×1.20 | ×3.00 |
| Cash | **Scavenger** | 500 | Chance that a beaten elite leaves reroll shards, for modules. | 0.4% | 4% |
| Coins | **Golden map** | 1,250 | Multiplies all your coins again. | ×1.03 | ×1.30 |
| Slow aura | **Cold hands** | 1,000 | Enemies wait this much longer between hits. | 5% | 50% |
| Cells | **Rich elites** | 1,000 | Multiplies the cells from every elite, after what the card adds. | ×1.05 | ×1.32 |
| Critical chance | **Weaker spots** | 750 | Adds to Critical chance and Super critical chance, and makes Super critical factor this much bigger. | 1% | 10% |
| Enemy balance | **Elite company** | 1,000 | Chance that each elite brings another of its kind. | 6% | 60% |
| Extra defence | **Tougher hide** | 1,000 | Adds to Defence % again. | 0.7% | 7% |
| Fortress | **Fast masons** | 750 | The Wall is rebuilt this much sooner. | -10 s | -100 s |
| Free upgrades | **Hands off** | 500 | How many upgrades you can keep out of the free ones. Choose them in the Workshop, with an upgrade's small i. | 1 | 10 |
| Extra orb | **Gilded orbs** | 750 | What the coins from enemies an orb has touched are multiplied by. | ×1.04 | ×1.40 |
| Plasma cannon | **Elite hunter** | 1,250 | Plasma cannon also fires once at each elite, for this share of its usual shot. | 5% | 50% |
| Critical coin | **Double coin** | 1,000 | Chance that a Drifter with an extra coin drops twice as many coins. | 10% | 100% |
| Wave skip | **Double skip** | 1,000 | Chance that a skipped wave skips one more. | 10% | 55% |
| Intro sprint | **Long sprint** | 1,250 | Intro sprint goes on for this many times as many waves, still only up to your best. | ×1.80 | ×18.00 |
| Mine stun | **Seeing stars** | 1,000 | Chance that enemies a Land mine has stunned miss their hits. | 2.5% | 25% |
| Recovery package | **Gift wrap** | 1,000 | Chance that a recovery package also brings a common module. | 0.4% | 4% |
| Death ray | **Piercing ray** | 750 | Bulwarks, and what they protect, lose this share of their full health when the ray touches them. | 5% | 50% |
| Energy net | **Live net** | 750 | What damage to an Overlord is multiplied by while it's in a net, and for 10 seconds after. | ×2.00 | ×20.00 |
| Super tower | **Super weapons** | 1,000 | Super tower rests for less time, and gives 35% of its bonus to ultimate weapons. | -3 s | -30 s |
| Second wind | **New lungs** | 1,000 | Multiplies Health regen for 400 waves after Second wind. | ×1.90 | ×10.00 |
| Demon mode | **Old grudge** | 1,000 | Multiplies Damage for 300 waves after you use Demon mode. | ×1.50 | ×6.00 |
| Energy shield | **Push back** | 1,000 | Each hit the shield blocks pushes every enemy back by this share of your range, clears shots out of the air and makes Lancers charge up again. | 5% | 50% |
| Wave accelerator | **Crowded waves** | 1,000 | The mix of enemies in a wave is the one from this many times as far on. | ×1.10 | ×2.00 |
| Berserker | **Last fury** | 750 | After Defy death saves the tower, Berserker can reach 500 times the Damage for this long. | 30 s | 300 s |
| Ultimate crit | **Keener weapons** | 750 | Adds to the chance that ultimate weapon hits are critical. | 0.3% | 3.3% |
| Nuke | **Fallout** | 750 | Enemies hit this much less often for 300 waves after you use Nuke. | 5% | 50% |
| Area of effect | **Bigger bangs** | 1,000 | Land mines, Seeker explosions and Mire reach this much further. | 2.5% | 25% |

**Research:** all 32 cost the same: 1.10q, 1.30q, 2.00q, 3.40q, 5.60q, 7.70q, 9.10q, 9.80q and 10.00q coins, and take 20 days 20 hours for the first level up to 104 days 4 hours for the last. Everything here is from Ciaran's page.

All 32 masteries cost 28,500 stones.

**Our reading, where the page doesn't say:**
- Elite company's extra elites count towards the limit on how many are on the field.
- Piercing ray hurts each enemy once each time the ray sweeps, and also anything a Bulwark protects, Overlords included.
- Double skip can't skip an Overlord, like Wave skip itself.
- Scavenger's shards are as many as an Overlord leaves on that tier.
- Super weapons multiplies weapon damage by 35% of Super tower's number, so ×1.75 at level 7.
- Cold hands and Fallout both make the wait between hits longer, and multiply together.

## The Vault

The Vault has upgrades bought with **keys**. **Harmony** changes how things work, and **Power** makes the tower stronger. It opens when you claim tier 5's wave 100 milestone, with a button on the main menu. No real money is involved.

**Where keys come from** (all ours, in `TOWER_KEYS` and next to it):

- Milestones at waves 100, 500, 1,000, 2,000 and 4,500 pay 5, 5, 10, 15 and 25 keys on tiers 1 to 3. Every 3 tiers after that pay once more of the same, so tiers 22 to 24 pay 8 times as many. All 24 tiers add up to 6,480 keys.
- Once the Vault is open, each daily mission pays 10 keys and each of the 7 weekly boxes 30. That's up to 630 a week (42 missions), and it never runs out.
- Everything costs 72,897 keys: 1,260 for Harmony (what's in the game), 11,505 for Power and 60,132 for Enemies. With every mission done, that's about 2 years. Harmony takes 1 to 2 weeks, and Power about 4 months more, or less with milestones from higher tiers.
- Keys are counted from the milestones you've claimed, so ones claimed before there was a Vault pay as well.

**Starting again:** once per save, you can get back every key you've spent. All upgrades go and all sections close, and it asks first. **Our own estimate:** the keys for opening sections come back too.

**Gameplay, open from the start**

| Upgrade | Keys | What it does |
|---|---|---|
| **Auto restart** | 20 | Starts a new run by itself when the tower falls. Give up in the pause menu still stops. |
| **Gem stack** | 10, 20, 40, 60 | Each level lets one more gem gift wait for you, up to 5. |
| **Damage limit** | 25 | A bolt can't take more than this share of an enemy's full health. It lets orbs and other things finish them. Off during Intro sprint. |
| **Loadouts** | 20 | Three loadouts. Each remembers which set of cards, modules and perks you use, and switches to all of them at once. |
| **Perk sets** | 20 | Three more sets of choices on the Perks screen. |

**Cards, 5 keys to open**

| Upgrade | Keys | What it does |
|---|---|---|
| **More card slots** | 5, 10, 20, 40, 60, 80 | Each level lets you equip one more card, on top of the slots you buy with gems. |
| **Hungry Berserker** | 5 | 0.1% of the damage of every enemy you beat is added to Berserker, as if the tower had taken it. |
| **Automatic Demon mode** | 10, 25 | Uses Demon mode for you. Level 2 can wait for a hit that would destroy the tower, and leaves it at 1 health. |
| **Automatic Nuke** | 10, 25 | Uses Nuke for you. Level 2 can wait for a hit that would destroy the tower, and leaves it at 1 health. |
| **Soft Death ray** | 15 | Death ray can take 99% of the health enemies have left, so something else gets to beat them. |
| **Crowded waves switch** | 20 | Switches off Crowded waves, the mastery of Wave accelerator. |
| **Order of rescues** | 50 | Which of these gets the first try at saving the tower. Press one to move it to the top. |
| **Careful shield** | 50 | Energy shield can keep its block for a hit that would destroy the tower. |

**Ultimate weapons, 5 keys to open**

| Upgrade | Keys | What it does |
|---|---|---|
| **Automatic barrage** | 10, 25 | Launches the Seeker barrage for you, once it's researched. |
| **Gravity well size** | 25 | Makes Gravity wells smaller, if you want to pull fewer enemies in. |
| **Mire size** | 25 | Makes the Mire smaller, if you want enemies to come closer first. |

**Modules, 5 keys to open**

| Upgrade | Keys | What it does |
|---|---|---|
| **Shatter Rares** | 5 | Turns new Rare modules into shards as soon as you get them. You can't get them back. |
| **Mission shards** | 10 | Which kind of module shards daily missions pay. |
| **Swap missions** | 15 | Swap daily missions for free, with no research needed. |
| **Cheaper rerolls** | 5, 10, 15, 20, 25, 30, 35, 40 | Each level takes 2.5% off the price of rerolling a module. |
| **Module sets** | 20 | Three more sets of equipped modules. |

**Bots, 10 keys to open**

| Upgrade | Keys | What it does |
|---|---|---|
| **Cheaper bot respecs** | 5, 10, 15 | Getting your medals back costs 201 gems, then 102, then nothing. |
| **Bot sets** | 20 | Three more sets of bots, and no limit on how often you can get your medals back. |
| **Bot range** | 10, 20, 30, 40 | Every bot reaches 2 m further. |
| **Bot cooldown sliders** | 15 | Lets you make each bot's cooldown longer, so that bots can start together. |

**Workshop, 10 keys to open**

| Upgrade | Keys | What it does |
|---|---|---|
| **Cheaper Enhancements** | 2, 4, 6, 8, 10, 12, 14, 16, 18 | Each level takes 2.5% off the price of Enhancements. |
| **Orb adjuster** | 15 | How far from the tower the Workshop's orbs circle. |

**Power.** Each section costs 25 keys to open. A level costs 10, 20, 40, 70, then 110 keys unless the table says otherwise.

| Section | Upgrade | Each level | Keys |
|---|---|---|---|
| Attack | Damage | +5% of the final value | usual |
| Attack | Attack speed | +5% of the final value | usual |
| Attack | Critical chance | +1% | usual |
| Attack | Critical factor | +5% of the final value | usual |
| Attack | Damage / metre | +5% of the final value | usual |
| Attack | Multishot chance | +4% | usual |
| Attack | Rapid fire chance | +4% | usual |
| Attack | Bounce shot chance | +4% | usual |
| Attack | Super critical chance | +2% | usual |
| Attack | Super critical factor | +5% of the final value | usual |
| Attack | Rend armour chance | +4% | usual |
| Attack | Rend armour factor | +5% of the final value | usual |
| Defence | Health | +5% of the final value | usual |
| Defence | Health regen | +5% of the final value | usual |
| Defence | Defence | +0.5% | 20, 40, 70 |
| Defence | Defence absolute | +5% of the final value | usual |
| Defence | Thorn damage | +5% of the final value | usual |
| Defence | Knockback chance | +1% | usual |
| Defence | Knockback force | +5% of the final value | usual |
| Defence | Orb speed | +5% of the final value | usual |
| Defence | Orbs | +1 | 20, 40 |
| Defence | Shockwave size | +5% of the final value | usual |
| Defence | Shockwave frequency | -1 s | 20, 40 |
| Defence | Defy death | +2% | 20, 40, 80, 140, 220 |
| Defence | Wall health | +5% of the final value | usual |
| Defence | Wall rebuild | -20 s | 20, 40, 80, 140, 220 |
| Utility | Cash bonus | +5% of the final value | usual |
| Utility | Cash / wave | +100% of the final value | usual |
| Utility | Coins / kill | +5% of the final value | usual |
| Utility | Coins / wave | +100% of the final value | usual |
| Utility | Free attack upgrade | +5% | usual |
| Utility | Free defence upgrade | +5% | usual |
| Utility | Free utility upgrade | +5% | usual |
| Utility | Interest / wave | +100% of the final value | usual |
| Utility | Package repair | +5% of the final value | usual |
| Utility | Max recovery | +20%, +40%, +80%, +100%, +120% in all | usual |
| Utility | Enemy attack level skip | +0.5% | 20, 40, 80 |
| Utility | Enemy health level skip | +0.5% | 20, 40, 80 |
| Ultimate weapons | Ultimate damage | +5% of the final value | 5, 10, 20, 35, 55 |
| Ultimate weapons | Storm arc damage | +5% of the final value | usual |
| Ultimate weapons | Seeker damage | +5% of the final value | usual |
| Ultimate weapons | Reaper wave damage | +5% of the final value | usual |
| Ultimate weapons | Spark mine damage | +5% of the final value | usual |
| Ultimate weapons | Gold rush bonus | +1% of the final value | usual |
| Ultimate weapons | Mire damage | +5% of the final value | usual |
| Ultimate weapons | Searchlight bonus | +5% of the final value | usual |
| Ultimate weapons | Gravity well size | +5% of the final value | usual |

**Enemies.** Simple is free to open, Advanced costs 50 keys, Elites 100 and Fleets 150. Each enemy has three upgrades with 30 levels, and each of those costs 25 keys for the first level up to 103 for the last (1,662 in all). A level is 1%, up to 30%, unless the table says otherwise. Every enemy also has less **health**.

| Section | Enemy | First | Third |
|---|---|---|---|
| Simple | Drifter | less attack | +0.01 coins each, up to +0.30 |
| Simple | Dart | less attack | slower |
| Simple | Brute | less attack | less mass, so Knockback pushes it further |
| Advanced | Overlord | less attack | +0.1% chance of a Common module, up to +3% |
| Advanced | Spitter | less attack | shorter range, so it comes closer |
| Advanced | Bulwark | less attack | less mass |
| Elites | Leech | drains less | attacks less often |
| Elites | Splitter | less attack, and its halves | attacks less often |
| Elites | Lancer | less attack | takes longer to charge |
| Fleets | Gremlin | tries less often to switch a weapon off | chance that it fails |
| Fleets | Herald | pulses give less extra health | pulses less often |
| Fleets | Dynamo | less attack | its hits grow more slowly |

**Our reading, where the page doesn't say:** reductions multiply the enemy's final value. 30% less attack speed means 1.43 times the wait. 30% off a Herald's pulse is off the extra health it gives. 30% off a Dynamo's exponent makes each hit 1.4 ^ 0.7 = 1.27 times the last, not 1.4. The page's total of 129 at level 8 is a typo for 239.

**Our reading for Power:** chances, Defence %, Defy death and Orbs add to the final value, seconds come off it, and everything else multiplies it, Thorn damage included. Shockwaves and the Wall keep their shortest times (7 s and 150 s). Max recovery's percentages add to its own, because it's a share of Health. Gold rush's bonus multiplies.
- Free upgrade chances can pass 100% with the Vault. The part above that is the chance of a second one, as before.
- Any limit on Interest still applies.

- **Damage limit** works on bolts, as a share of an enemy's full health. It's set in the Vault, not during a run.
- **Automatic Demon mode** and **Nuke** act once a run, because we have no research that recharges them (the page has no numbers for it).
- Sizes (Gravity well, Mire, Orbs) have a few steps to choose from instead of a slider.
- Loadouts can't be used during a run.

**Left out:** the Guardian, because the game has none. Workshop presets and respecs, because Workshop levels are never undone here, so there's nothing to swap between.

## Perks

Perks are picked during a run and last until it ends. **Unlock perks** research opens them: it's a tier 2, wave 150 milestone, and costs 1.5M coins and 3 days 11 hours.

- The first perk comes at wave 200. The first 20 are 200 waves apart, then 250 up to the 30th, 300 up to the 40th, and 350 after that. **Waits:** (that number - Waves required research) × (1 - Waves between perks), rounded down.
- Press P, or the button on the field, to choose. The game waits while you do. The offer stays the same until you take one, and the next perk waits if it's due as well.
- You choose from 2 perks, or up to 4 with research. Each place on offer is 68% a standard perk, 20% an ultimate weapon perk and 12% a trade-off, or 85% and 15% when no weapon perk is left. An offer never has the same perk twice.

| Standard perk | Each one | Most |
|---|---|---|
| Health | ×1.20 | 5 |
| Damage, All coins, Defence absolute, Cash bonus | ×1.15 | 5 of each |
| Health regen | ×1.75 | 5 |
| Interest | ×1.50 | 5 |
| Free upgrade chances | +5% | 5 |
| Defence % | +4% | 5 |
| Bounce shot targets (once it's unlocked) | +2 | 3 |
| Waves between perks | -20% | 3 |
| One more orb (joins the Workshop's, even if there are none) | +1 | 2 |
| Land mine damage (once it's unlocked) | ×3.50 | 5 |
| Borrow a weapon: a partly upgraded ultimate weapon you don't own | | 1 |
| Top game speed | +1.00 | 1 |

Perks that multiply are (1 + step × how many) × (1 + Standard perk bonus). Ones that add are step × how many × (1 + Standard perk bonus). Bounce shot targets, more orbs and Borrow a weapon don't get the bonus.

**Ultimate weapon perks**, one of each, for weapons you own: 4 more Seekers, Mire reaches 1.5 times as far, 1 more Reaper marking wave, a second ring of Spark mines, Gold rush bonus ×1.5, Storm arc damage ×2, Time field +5 s, Gravity well +12 s, Searchlights bonus ×1.5.

| Trade-off | Good | With all the research | Bad |
|---|---|---|---|
| Damage or Overlords | Damage ×1.5 | ×1.65 | Overlords have ×8 health |
| Coins or health | all coins ×1.8 | ×1.98 | Health -70% |
| Weak enemies, slow repairs | enemies have 50% less health | 55% | Health regen and Life steal -90% |
| Softer fight | enemies do 50% less damage | 55% | Damage -50% |
| Close-up Spitters | Spitters come closer before they shoot | the same | they do ×3 damage |
| Slow but strong enemies | enemies are 40% slower | 44% | they do ×2.5 damage |
| Cash for waves only | Cash / wave ×12 | ×13.2 | beaten enemies drop no cash |
| Regen or health | Health regen ×8 | ×8.8 | Health -60% |
| Weak but fast Overlords | Overlords have 70% less health | 73.5% | they are 1.5 times as fast |
| Life steal or Knockback | Life steal ×2.5 | ×2.75 | Knockback pushes 70% less far |

Changes to enemies apply to the ones that arrive after you take the perk.

**The Perks screen** on the main menu has the choices you make between runs. They can't change while a run is saved:

- **First choice:** the standard perk that heads your first offer, and the second and third with more research.
- **Ban:** perks that are never offered. You can only ban a weapon's perk if you own the weapon.
- **Ranking:** Auto pick takes the highest one on offer, or the first if none are ranked. Auto pick can be turned on and off at any time.

| Research | A level gives | Levels | Opens | First to last price |
|---|---|---|---|---|
| Waves required | 1 wave less | 100 | with Unlock perks | 100,000 to 190.2T |
| Standard perk bonus | +1% | 25 | with Unlock perks | 100,000 to 238.9B |
| First perk choice | 1 more offer | 3 | tier 2, wave 250 | 1B to 1q |
| Improve trade-off perks | +1% | 10 | tier 2, wave 400 | 600M to 4.9B |
| Auto pick perks | | 1 | tier 4, wave 50 | 100M |
| Perk option quantity | 1 more choice | 2 | tier 4, wave 80 | 200M and 2B |
| Ban perks | 1 more ban | 9 | tier 5, wave 40 | 10M to 10q |
| Auto pick ranking | 1 more place | 32 | tier 6, wave 10 | 100,000 to 154.3B |

The rules and numbers are Ciaran's. Research prices and times, and what a borrowed weapon has, were looked up at [Game Vault](https://the-tower-idle-tower-defense.game-vault.net/wiki/Perks) and [towerstats.org](https://towerstats.org/guide/perks/). **Estimated:** how much closer Spitters come (half the distance), the price of the 9th ban, and the times for two levels of Waves required that looked like misprints.

All 79 are here.

## Modules

Modules open at wave 90 on tier 2, with 10 free tickets. There are four kinds: Cannon (damage), Armour (health), Generator (all coins) and Core (ultimate weapon damage). Each has one slot. The rules are Ciaran's, and the names and art are ours.

- **Drawing:** a ticket or 20 gems each. Common 68.5%, Rare 29%, Epic 2.5%. The first 10 draws have an epic for certain, every 10 at once have a rare, and an epic is never more than 150 draws away.
- **Slots have the levels**, up to 300, for shards of that kind and coins. A module counts only as many as its rarity allows. Restore gives everything back.
- **Sub-effects:** a common starts with 1, the rest with 2. More open at slot levels 41, 101, 141, 161, 201 and 241. Reroll shards change them; each one you lock makes that dearer (10 up to 3,000). Auto goes on until it gets the effect and rarity you pick.
- **Merging** raises the rarity, with Ciaran's recipes: a rare as far as Legendary+, an epic as far as Ancestral with 5 stars. It uses up the least useful modules first, never favourites or ones in use, and always asks.
- **Shattering** turns modules into shards: 1,000 for a natural epic, whatever its rarity now, once you have another of it at its top. Research lets you undo a merge for 20 gems.
- **Module shards** come from daily missions (3 on tier 2, rising to 105 on tier 24, and up to 50 more with research), shattering, the Event shop, and fleets: a 20% chance of 5 to 25 of a random kind. **Our own estimate:** fleets leave 10% more for each 1,000 waves past the tier's first fleet.
- **Reroll shards** come from Overlords, a 15% chance with a rest of 5 waves, by the run's tier; from fleets, an 80% chance of 1,080 up to tier 14, rising to 2,750 on tier 24; and from elites, only with Scavenger.
- **Modules** come from draws, and from Overlords and fleets: a 2% chance of a common one, with a rest of 5 waves, and 0.5% of a rare one. Elites and recovery packages have a quarter of that.
- **Two sets** of equipped modules, with Presets research.
- **350** at most.

**Unique effects**, which only modules drawn as epics have, at Epic / Legendary / Mythic / Ancestral:

| Module | Kind | What it does |
|---|---|---|
| Grim notice | Cannon | 5 / 8 / 11 / 15% of ordinary enemies arrive marked. The first bolt to hit one destroys it. |
| Feather shot | Cannon | Bolts have a 1% chance to make an enemy 10 / 20 / 30 / 40% lighter, so Knockback pushes it further. |
| Trophy hunter | Cannon | Beating an Overlord, elite or fleet makes bolts do 5 times the damage for 5 / 11 / 18 / 26 seconds. |
| Leaden orbit | Armour | Each time an orb touches an enemy it can't destroy, that enemy gets 1 / 1.5 / 2 / 2.5% slower and weaker, up to 50%. |
| Moonlets | Armour | 2 / 4 / 6 / 8 moonlets circle the tower. Each touch takes 15% of an enemy's health, or a quarter of that from Overlords and fleets. |
| Standing guard | Armour | Orbs from cards, perks or sub-effects stand still. Each fires 1 / 2 / 3 / 4 small orbs every 2 seconds instead. |
| Quick parcel | Generator | Each recovery package takes 10 / 13 / 17 / 20 seconds off the wait of every ultimate weapon but Mire. |
| Slow leak | Generator | Bolts have a 1 / 1.5 / 2 / 2.5% chance to make an enemy as weak as one from the wave before. |
| Lucky dip | Generator | Enemies drop 3 / 5 / 7 / 10% more coins for each free upgrade the last wave gave. |
| Deep ledger | Generator | Damage is multiplied by 12.5 / 25 / 50 / 100% of the number of digits in your cash, when that's more than 1. |
| Second breath | Generator | A recovery package makes the tower shoot 50% faster for 15 / 20 / 25 / 30 seconds. Then it wears off. |
| Watchful eye | Core | A Searchlight follows an Overlord in range, and other enemies near it take 2 / 4 / 7 / 15 times the damage from bolts and weapons. |
| Swamp fever | Core | Hits from enemies the Mire has hurt miss 15 / 20 / 25 / 30% of the time. Half that for Overlords. |
| Static charge | Core | Each Storm arc strike makes an enemy take 5% more damage, up to 5 / 10 / 15 / 20 times over. |
| Three as one | Core | Reaper wave, Gold rush and Gravity well fire together, once you own all three. Their wait is the average of the three, changed by 20 / 10 / 1 / -10 seconds. |
| Welcome mat | Core | Fires 1 / 2 / 3 / 4 Spark mines at each Overlord and fleet that comes into range, and at a quarter of elites. |
| Twin wells | Core | Opens one more Gravity well. Enemies in a well do 60 / 65 / 75 / 90% less damage. |

**Assist slots** open at tier 19, wave 40, for 1,000 stones each. They hold a second module of the same kind, with a different name, at 1% of its main effect and sub-effects. Stones and research raise that. Counts such as orbs are rounded down.

**Research** (24 pieces): better drop chances, more reroll and mission shards, undoing merges, cheaper levels, bans on sub-effects, more from shattering, and stronger main and assist slots.

**Looked up:** level prices ([atwiki](https://w.atwiki.jp/the_tower/pages/35.html), [towerstats.org](https://towerstats.org/guide/modules/) and [tower-loop.com](https://tower-loop.com/the-tower/modules/generator/)), main and sub-effect values, unique effects, research totals and [assist slots](https://towerstats.org/guide/modules/assist-modules/).

**Our own estimates:**
- Main effects between the levels we found numbers for (up to 127, and 200), and everything past 200.
- Research prices for each level, where only the total was given. The four "main bonus" ones cost far more in the original (38.35S in all) than this game can count, so ours are 1 to 9Q a level. For the same reason no slot level costs more than 9Q.
- Shards from missions (10, and 2 more a tier) and fleets (5, and 1 more a tier).
- The chances for elites and packages, and how much less often an epic comes once you have it at 5 stars (half).
- Rapid fire sub-effects add to the Workshop's chance and duration, and work before those are unlocked. The reach and timing of moonlets, small orbs, Watchful eye and Second breath are ours too.

**Left out:** the Vault, guilds, events, mail, the Guardian and featured banners; the sub-effect for max recovery; and 11 unique effects. Most need things this game doesn't have. Two could be added now: one that turns some Land mines into Spark mines, and one that strengthens the Wall.

## Controls

| Action | Keyboard / mouse | Controller |
|--------|------------------|------------|
| Buy an upgrade | click it, or 1 to 9 and 0 | d-pad or stick, then A |
| Change tab | click it, or Q / E | LB / RB |
| Game speed (×1 to ×5 in steps of 0.5) | the - and + buttons or keys | X |
| Change tier (main menu) | the < and > buttons, or Q / E | LB / RB |
| Demon mode, Nuke | their buttons, or F and G | d-pad or stick, then A |
| Perks | the Perks button, or P; then click one, or 1 to 4 | d-pad or stick, then A |
| Collect the gem gift and the floating gem | press them, or K | d-pad or stick, then A |
| Hide or show upgrades at their top level (in a run, the Workshop and the Lab; remembered) | the Hide maxed button, or H outside the Lab | d-pad or stick, then A |
| Draw, equip, merge and reroll modules | click on the Modules screen | d-pad or stick, then A |
| Wave information | the wave box, or I | d-pad or stick, then A |
| What something does (upgrade, ultimate weapon, perk, module) | its name, the i on a perk or module slot, or T | Y |
| Auto buy an upgrade (in a run; remembered) | the Auto box on it, or B on the marked one | Y, then the Auto buy button |
| Lab during a run | the flask at the top, or L | d-pad or stick, then A |
| Pause / carry on | Esc, or the menu button | Start (B also works) |

## Screens

The whole game is drawn as a tall phone-shaped screen, 540 wide and at least 960 high, in the middle of the window. A window that's already tall is filled. It follows Ciaran's screenshots: a purple bar on top with coins, gems and stones, near-black neon buttons, thin glowing boxes, and six tabs along the bottom (Battle, Workshop, Cards, Modules, Lab, Store). A red dot on a tab means something's waiting there: free gems, module tickets, or on Battle a milestone or mission to claim. The pictures, enemies and names are our own. The colours and boxes are in `tower_ui.gd` and `tower_neon.gd`.

- **Main menu** (the game opens here): see above. Esc goes to All games.
- **Milestones**: a line up the middle with the waves on it, and a reward each side.
- **Auto buy** (in a run): every upgrade has its own Auto box. Ticked ones are bought whenever there's cash for them, on every tab, the cheapest first.
- **Lab in a run**: opens over the run, which waits. The run's coins are banked first, so you can spend them. New research works in the run as soon as it finishes.
- **Auto** beside Rush in a lab: it goes straight on to the next level each time one finishes, even while the game is closed. Without enough coins it waits, and starts once you have them. It stops at the top level.
- **Workshop**: spend coins and stones, then Start run. Each ultimate weapon you own is one card with its three upgrades. With a saved run it shows Continue run and New run, and New run asks before ending the saved one. Esc goes back.
- **Lab**: one box for each lab. Pressing an empty one, or All research, opens Select research. Research is red when you can't afford it.
- **Cards**: pressing a card shows what it does at each level, with Equip. The i button lists the chance of each card in the next draw.
- **Modules**: pressing a module, or a slot that's already picked, opens everything about it. The tab has a padlock until modules open.
- **Store**, **Daily missions** and **Perks**: Esc goes back.
- **Bots**: opens from the Event shop in the Store, and Esc goes back there.
- **Playing**: the field on top, upgrades below, and the money over the field. An Overlord's health shows at the top.
- **Wave information**: press the wave box, or I, in a run. It lists every enemy's chance, health, attack, speed and mass now, and a second page shows how the run has gone. The game waits while it's open.
- **What things do**: a box with a name, a plain description, the value now and next, and the level out of the top level. It opens from an upgrade's name, an ultimate weapon's name or picture, the name of one of its parts, and the i on a perk or a module slot. Pressing any research opens one with its price and time too, and nothing starts until you press Research. If you can't start it, the box says why. A run waits while a box is open. Modules and cards have their own boxes.
- **Paused**: Resume, Cards and Workshop (the run is saved), Give up (ends the run, coins kept), Main menu (the run is saved).
- **The tower has fallen**: the wave reached, enemies beaten and coins earned, then Workshop, Play again or Main menu.

## Saving

Everything is saved in `settings.cfg`, including one run in progress: its tier, wave, enemies, health, cash, upgrades, cards and perks. A run saves every 10 seconds and whenever you leave, so closing the game never loses it. If the computer crashes you lose 10 seconds at most. Modules can't be swapped until the run ends. Workshop and Lab upgrades you get while a run is saved also help that run.

Saves from before the Workshop, Cards and Lab were rebuilt carry over: Workshop, card and Lab levels, card slots, labs and running research are all kept, and anything already bought counts as unlocked. The old Free upgrade level goes to all three new ones. Where a level is now worth less (such as Range, Multishot and Cash bonus in the Workshop, and Starting cash and Lab speed in the Lab), you get more levels to make up for it. Health and Health regen follow a new curve, so low levels of those are weaker than they were.

## Tuning

All the numbers are in `game/scripts/game_settings.gd` under "Game 5: The Tower". To see how a change affects difficulty, run the practice player, which plays 20 runs in a row and prints how far each got:

```
godot --headless --path game -s res://tests/tower_balance.gd
```

Practice games on tier 1, before bots. The practice player stops at wave 474:

| | Wave 100 | Wave 250 | Wave 474 |
|---|---|---|---|
| Nothing from the Store, 2 games of 20 runs | not reached: they stayed at waves 40 to 50 | | |
| Everything claimed first, 2 games | run 3 and 6 | run 4 and 6 | run 5 and 7 |

Overlords and other enemies pay coins by the pages Ciaran sent, which is less than before: the old numbers got to wave 474 on run 4 with the Store, and on run 16 without. Ciaran's page numbers stay, and real play is quicker, because the practice player does no missions or milestones.

Add `-- 1 store` to the command to try the second.

A long run takes a while: a wave is 35 seconds at ×1, so wave 250 is nearly 2 and a half hours, or about half an hour at ×5. Wave 451 is about 4 hours 20 minutes at ×1, or 53 minutes at ×5, and wave 502 just under an hour at ×5.

## Ideas for later

- Coins for time away, like Gatewarden.
- Buying several levels at once.
