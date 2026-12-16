# Phase 8: shop, capsules, passes, Divine items

## Goal
Fair, clearly labelled ways to pay, in which a free player can still win every round.

## In scope
- Gacha capsules with skins, trails, grief effects, fall animations and emotes. Duplicates become shards.
- Real odds shown on everything random, on the screen where it is bought.
- PolicyService check on join: where paid random items are restricted, capsules bought with Robux are hidden and the same cosmetics are offered at fixed prices.
- Game passes, proposed:
  - **Legendary Pass**: all Legendary items can be equipped at round start without the 3 wins.
  - **Mythic Pass**: all Mythic items can be equipped at round start without the 10-win streak.
  - **VIP**: cosmetic tag and trail, +1 daily spin, +20% coins. No power in a round.
  - **2x Luck**: doubles the Epic, Legendary and Mythic spin chances, with the doubled odds shown on the spin screen.
  - **Extra Reroll**: once per round, redraw the 3 choices.
- Legendary and Mythic items buyable one by one, and still earnable for free.
- Five Divine items, paid only, strongest tier, each with a clear counter that works with a Common item. Proposed concepts and full sheets are written at the start of this phase for the owner's approval before any is built.
- A confirm step of our own before every Robux prompt. No timers, "only 2 left" labels or pop-ups that interrupt play.
- Paid battle pass track switched on.
- Purchases handled on the server with receipt processing, so a purchase is never lost or given twice.

## Out of scope
- Anything paid that touches raiding. Trading between players.

## Done-check
- [ ] Odds shown equal odds measured by simulation.
- [ ] With restricted-policy test settings, no paid random item is visible anywhere.
- [ ] A test purchase that is interrupted is delivered exactly once on the next join.
- [ ] Bots with Common items, played well, beat a Divine item using its counter in a recorded test.
- [ ] No fake scarcity or pressure wording anywhere.
- [ ] Reviewer pass, then the roast test.

## Open questions
- Robux prices for every pass, item and capsule.
- Do the pass descriptions above match what you had in mind? In particular: 2x Luck applies to the round spin only, or also to capsules? (Proposed: the round spin only.)
- Honest warning to decide on: Legendary and Mythic passes, direct item sales and Divine items all sell power in a game for children. Counters keep it winnable, but some players and parents will call it pay-to-win. Do you want Divine items allowed in ranked rounds, or only in unranked ones?
