# Phase 5: saving, rank, seasons, battle pass

## Goal
Progress survives leaving the game, and points start to matter outside the round.

## In scope
- Player data in DataStores with session locking, retries, a versioned layout and a safe default profile. Saved: unlocks, unlock counters, pity counters, levels, coins, points, rank, pass progress, settings. The layout is built so later phases add their own data (garden, raid log, login streak, bounties, cosmetics, shards, purchases) without a migration.
- Points feed three things: seasonal rank, leaderboards, battle pass XP.
- Seasonal rank ladder from Bronze up to Grief God, with a reset and rewards at season end.
- Leaderboards: per server and global, for most griefs and longest win streak. Bot griefs never reach the global boards.
- Battle pass with a free and a paid track, driven by XP from points. The paid track is only switched on in Phase 8.
- Coins as a separate currency. Sources from the brief: coin tiles in the arena, ghost griefs, daily bounties, the base, streak bonuses. Two more proposed sources:
  1. **Round awards**: after each round, small coin prizes for funny titles (Most Griefs, Longest Survivor, Biggest Fail).
  2. **Outlast pay**: a few coins for every participant you outlive, so careful players earn too.
- Coin tiles (proposed design): marked tiles that pay when stepped on and break faster than normal tiles, which is what makes them risky.
- Streak bonus (proposed reading): extra coins for a win streak. The login streak is a separate thing in Phase 6.
- Greybox screens for rank and pass.

## Out of scope
- Shop, capsules and anything bought with Robux (Phase 8). The garden and daily systems (Phase 6).

## What changes while the player is away?
The season clock runs, global leaderboards move, and friends can pass your rank. On return the player sees what changed since last time.

## Done-check
- [ ] Leave and rejoin: everything listed above is still there.
- [ ] Two servers cannot both write the same player's data.
- [ ] A DataStore outage does not wipe or duplicate anything; the player is told progress is paused.
- [ ] Private servers and chaos rounds add no unlock or rank progress.
- [ ] A season reset can be run on test data and gives the right rewards.
- [ ] Reviewer pass, then the roast test (picky artist, bug tester, animator, bored ten-year-old).
- [ ] Played on the 667 × 375 phone screen before showing the owner.
- [ ] Stopped here and shown to the owner as a playtest. The next phase does not start before the owner says so.

## Open questions
- Season length (proposed: 4 weeks) and the rank names between Bronze and Grief God.
- Points needed per rank and per pass level.
- Are the two proposed coin sources what you want?
- Do private servers earn coins and pass XP, or nothing at all?
- What the free and paid pass tracks and the season rewards contain. Cosmetics only arrive in Phase 8, so this phase uses coins and placeholder rewards unless you say otherwise.
- Is "streak bonus" the win streak, as I read it?
