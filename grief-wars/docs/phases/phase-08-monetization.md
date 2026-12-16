# Phase 8: shop, capsules, passes, Divine items

## Goal
Fair, clearly labelled ways to pay, in which a free player can still win every round.

## In scope
- Gacha capsules with skins, trails, grief effects, fall animations and emotes. Duplicates become shards.
- Real odds shown on everything random, on the screen where it is bought.
- PolicyService check on join. Where paid random items are restricted, everything that is random and reachable with Robux is hidden: Robux capsules, the 2x Luck pass, the Extra Reroll pass, VIP's extra daily spin, and any Robux route to coins or tickets that buy spins or capsules. Proposed replacement there: the same cosmetics at fixed prices. I will check Roblox's current policy text when this phase starts; treat this list as a reading to confirm.
- Purchases, cosmetics and shards saved in DataStores.
- Game passes, proposed:
  - **Legendary Pass**: all Legendary items can be equipped at round start without the 3 wins.
  - **Mythic Pass**: all Mythic items can be equipped at round start without the 10-win streak.
  - **VIP**: cosmetic tag and trail, +1 daily spin, +20% coins. No power in a round.
  - **2x Luck**: doubles the Epic, Legendary and Mythic spin chances, with the doubled odds shown on the spin screen.
  - **Extra Reroll**: once per round, redraw the 3 choices.
- Legendary and Mythic items buyable one by one, and still earnable for free.
- Five Divine items, paid only, strongest tier, each with a clear counter that works with a Common item. Proposed concepts and full sheets are written at the start of this phase for the owner's approval before any is built.
- A confirm step of our own before every Robux prompt. On Robux offers: no countdowns, no "only 2 left" labels, no pop-ups that interrupt play.
- Paid battle pass track switched on.
- Purchases handled on the server with receipt processing, so a purchase is never lost or given twice.

## Out of scope
- Anything paid that touches raiding.
- Trading between players (proposed to leave out entirely: the brief does not ask for it, and trading in a game for children brings scam risks).

## What changes while the player is away?
The coin shop restocks and the season moves on. Nothing paid changes, disappears or gets more expensive while the player is away: that would be pressure.

## Done-check
- [ ] Odds shown equal odds measured by simulation.
- [ ] With restricted-policy test settings, no paid random item is visible anywhere.
- [ ] A test purchase that is interrupted is delivered exactly once on the next join.
- [ ] Bots with Common items, played well, beat a Divine item using its counter in a recorded test.
- [ ] No fake scarcity or pressure wording anywhere.
- [ ] Reviewer pass, then the roast test (picky artist, bug tester, animator, bored ten-year-old).
- [ ] Played on the 667 × 375 phone screen before showing the owner.
- [ ] Stopped here and shown to the owner as a playtest. The next phase does not start before the owner says so.

## Open questions
- Robux prices for every pass, item and capsule.
- Can coins be bought with Robux? (Proposed: no. Then everything coins buy stays a free random item, which keeps the policy rules simple.)
- The Legendary and Mythic passes make buying those items one by one pointless. Keep both, or sell only one of the two ways?
- A paid battle pass track ends with the season, which is a deadline on a paid product. Is that inside your "no pressure" rule?
- Do the pass descriptions above match what you had in mind? In particular: 2x Luck applies to the round spin only, or also to capsules? (Proposed: the round spin only.)
- Honest warning to decide on: Legendary and Mythic passes, direct item sales and Divine items all sell power in a game for children. Counters keep it winnable, but some players and parents will call it pay-to-win. Do you want Divine items allowed in ranked rounds, or only in unranked ones?
