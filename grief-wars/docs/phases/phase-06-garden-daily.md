# Phase 6: Grief Garden, visits, raids, daily systems

## Goal
A reason to come back every day: a personal base that grows while you are gone, and friends and rivals who touch it.

## In scope
- Grief Garden: a personal plot. Seeds bought with coins grow in real time, also offline, into coins, spin tickets, item shards and skins.
- Visits: friends can enter, water plants and send gifts. Proposed: watering gives a small growth boost, limited per day. Gifts are picked from a fixed list with no typed text, so nothing needs chat filtering.
- Raids: other players may grief a base and take part of the unharvested crop.
  - Raiding is always free and can never be bought, sped up or improved with Robux.
  - The owner loses at most 20% of the unharvested crop per day, counted on the server.
  - The owner places defensive traps. Proposed: they are the arena's trap items, with garden-only stand-ins until more traps exist in Phase 9.
  - A revenge button. Proposed: it takes the owner to the raider's garden for one raid back.
  - Proposed raid format: the raider plays a short silly obstacle run through the owner's traps; nothing is destroyed, and the owner gets a funny line about it, not a threat.
  - Proposed limits against picking on one child: the same raider can raid the same garden once a day, revenge works once per raid, and players you have blocked on Roblox can never raid or visit you.
- Daily spin, login streak with growing rewards, daily bounties, and a coin shop that restocks every few hours.
- Coin-bought spins: coins and spin tickets buy extra turns of the daily spin (proposed; see open questions).
- All of this phase's data saved in DataStores: garden, raid log, login streak, bounties, shop stock.
- Real odds shown on the daily spin and on any seed with a random yield.
- Offline growth worked out from timestamps on the server, never from the player's device clock.
- Greybox garden and screens.

## Out of scope
- Robux purchases of any kind in the garden. Final garden art.

## What changes while the player is away?
- Garden: plants grow, friends water them, gifts arrive, a raid may have happened (with a revenge button waiting).
- Shop: the stock has changed.
- Bounties and daily spin: new ones are ready.
- Login streak: the next, bigger reward is waiting.

## Done-check
- [ ] A seed planted before leaving is grown on return after the right real time.
- [ ] Changing the device clock gives nothing.
- [ ] No sequence of raids takes more than 20% of a day's unharvested crop.
- [ ] No Robux product touches raiding in any way.
- [ ] The raid limits above hold, and a blocked player cannot reach your garden.
- [ ] Odds shown on the daily spin and random seeds equal the odds measured by simulation.
- [ ] Every feature in this phase has a written answer to "what changes while the player is away?".
- [ ] Reviewer pass, then the roast test (picky artist, bug tester, animator, bored ten-year-old).
- [ ] Played on the 667 × 375 phone screen before showing the owner.
- [ ] Stopped here and shown to the owner as a playtest. The next phase does not start before the owner says so.

## Open questions
- Is the garden a separate place you teleport to, or a corner of the lobby in the same server?
- Can strangers raid, or only players you met in a round? Can a player switch raids off for themselves?
- A missed day: does the login streak reset or pause?
- What do coin-bought spins and spin tickets spin: the daily spin (proposed), or an extra round spin?
- What are item shards for? (Proposed: a set number of shards of an item unlocks it, as a slow free road to Legendary and Mythic.)
- What does the coin shop sell? (Proposed: seeds, garden traps, spin tickets and a rotating pair of cosmetics. Robux items live in a separate tab built in Phase 8.)
- A restocking shop, a login streak and raids all lean on "come back or miss out". The brief asks for them and also says "no pressure". I read "no pressure" as a rule for Robux offers. Is any of these too pushy for your audience?
- Gifts between players: only free items, to keep it safe for young players? (Proposed: yes.)
