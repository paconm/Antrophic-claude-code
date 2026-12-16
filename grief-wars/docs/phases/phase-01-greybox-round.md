# Phase 1: greybox arena and round loop

## Goal
A complete, ugly, playable round: join, drop onto grey hex tiles, tiles break, fall twice, become a ghost, last one standing wins, next round starts. Bots fill the arena.

## In scope
- Measure walk speed, jump height and jump distance with a test rig; correct `CORE_NUMBERS.md` if the calculated values are off.
- Hex arena generator: layers, ring count from participant count, permanent islands, all from Config.
- Tile breaking on step, with the crack and wobble warning. Server decides; clients animate.
- 2 lives, fall-out line, respawn on the top layer, respawn protection.
- Ghost state with the two weak actions (small push, shake a tile) on long cooldowns.
- Round loop: intermission, countdown, play, winner, back to intermission.
- Bots: walk to standing tiles, avoid holes, jump one-tile gaps, wander toward players. Simple on purpose.
- A grey test HUD only: lives, players left. Plain text.
- A rig left in the scene as a ruler.

## Out of scope
- Items, the spin, credit for griefs, points, saving, any art, sound or final UI.

## Done-check
- [ ] A round runs start to finish with 1 player and bots, and with 6 test clients, with no errors in the output.
- [ ] One missing tile can be jumped with a run-up; two in a row cannot.
- [ ] Permanent tiles never break and are recognisable without colour.
- [ ] The arena changes size between 12, 16, 20 and 25 participants.
- [ ] A client cannot break a tile, add a life or move another player by sending its own messages.
- [ ] Played on the 667 × 375 phone emulator: the thumbstick and jump button never cover anything needed.
- [ ] Frame rate holds with 25 participants on the largest arena in the emulator's low-end profile.
- [ ] Reviewer pass against the brief, then the roast test.

## Open questions
- Answers to questions 1 to 3 in `CORE_NUMBERS.md` are needed before this phase starts.
- Do bots have joke names (original ones), and are they marked as bots to players?
- How good should bots be: easy targets always, or a little smarter in fuller servers?
