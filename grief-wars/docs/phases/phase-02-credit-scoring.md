# Phase 2: grief credit, scoring, kill feed, leaderboard

## Goal
Every fall has an owner. Players see who griefed whom, and the round has a score.

## In scope
- An "affected by" record per player on the server: who, how, when. Credit goes to the last entry inside 6 seconds.
- Sources that write to the record: knockback, tile break under the victim, trap, debuff. In this phase only ghost push, ghost shake and stepped tiles exist; items plug in later through the same call.
- Self-falls with no credit.
- Points: 1 per grief, 3 per win. Ghost griefs give coins, not points.
- Bot griefs count in the round score and are kept out of anything global.
- Kill feed: short original joke lines, several per cause, chosen at random. Greybox text.
- Per-server leaderboard for the session: griefs and win streak. Greybox.

## Out of scope
- Global leaderboards and saving (Phase 5). Hit-stop, fall animations and sounds for the grief moment (Phase 10). Final kill-feed design (Phase 7).

## Done-check
- [ ] Push a player off, they fall within 6 s: you get the grief. They fall after 7 s: nobody does.
- [ ] Two players affect the same victim: the later one gets it.
- [ ] A ghost grief pays coins and no points.
- [ ] A bot's griefs show in the round score and nowhere else.
- [ ] Kill-feed lines contain nothing harsh or scary and no existing meme references.
- [ ] The kill feed stays out of the screen centre and the thumbstick area on a phone.
- [ ] Reviewer pass, then the roast test.

## Open questions
- When two players fall in the same instant and both were the last two alive, who wins? (Proposed: whoever crossed the fall-out line later; if truly equal, a draw with 3 points each.)
- Should assists exist (a second player who also affected the victim)? The brief only names the last player, so the default is no.
