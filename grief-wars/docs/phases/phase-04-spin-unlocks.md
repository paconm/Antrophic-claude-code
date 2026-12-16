# Phase 4: spin, pity, pick 1 of 3, unlocks, upgrades

## Goal
Every round starts with a spin that feels great and is honest. Winning with an item makes it yours.

## In scope
- Server-side spin with the base odds 60 / 27.5 / 10 / 2 / 0.5.
- Three pity counters (Epic, Legendary, Mythic): +0.1% per grief, +0.1% per round played, +0.3% per win; reset when that rarity drops.
- Pick 1 of 3 random items of the rolled rarity, with a timer and an auto-pick.
- The player's real current odds shown on the spin screen.
- Unlock rules: Common, Rare, Epic after 1 win with it; Legendary after 3 wins with it; Mythic after 10 wins in a row with it.
- Keep-on-win: the winner keeps the item next round; below Epic it gains 1 level.
- Equip an unlocked item at round start instead of the spin result.
- No unlock progress in private servers or chaos rounds (the flags are built now, the modes come in Phase 9).
- Greybox spin screen with the motion beats timed in (wobble, squash, stretch, slam), without final art.
- Until Phase 9 only 3 items exist per rarity, so the three cards are always the same three. That is expected.
- A simulation script that runs 1,000,000 spins and prints the measured odds next to the stated ones.

## Out of scope
- Saving between sessions (Phase 5; this phase keeps progress in memory). Final spin art, effects and sound (Phases 7 and 10). Rerolls and luck passes (Phase 8).

## Done-check
- [ ] The simulation matches the stated odds within 0.05 percentage points, with and without pity.
- [ ] A counter resets only when its own rarity drops.
- [ ] Unlock counters behave exactly as the brief says, including the Mythic streak breaking on a loss.
- [ ] The client cannot choose its own rarity or item.
- [ ] The spin plus pick takes 8 s or less.
- [ ] A new player is playing within 10 s of joining, by the route the owner chose in question 5.
- [ ] Each of the 3 cards has the same chance; the screen says so.
- [ ] Reviewer pass, then the roast test (picky artist, bug tester, animator, bored ten-year-old).
- [ ] Played on the 667 × 375 phone screen before showing the owner.
- [ ] Stopped here and shown to the owner as a playtest. The next phase does not start before the owner says so.

## Open questions
- Questions 7 and 8 in `CORE_NUMBERS.md` (item levels and pity details).
- "Mythic: permanent after 10 wins in a row with it": does a round where you equip a different item break the streak, or only a loss with the Mythic?
- When you keep an item after a win, do you still get to spin and choose between the kept item and the new one? (Proposed: yes, the kept item is offered as a fourth card.)
- If you equip an unlocked item instead of the spin result, do pity counters still reset for the rarity you rolled? (Proposed: yes, the drop happened.)
