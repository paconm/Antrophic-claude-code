# Phase 1 playtest sheet

**Status: written, compile-checked and code-reviewed. Not yet run in Roblox Studio.** Every box below is still open until someone plays it.

## How to run it
1. On a computer with Roblox Studio, install Rojo and its Studio plugin (owner's step; nothing has been installed).
2. In this folder run `rojo serve`, open an empty Baseplate in Studio and press Connect in the Rojo plugin.
3. In Game Settings, set Avatar type to R15.
4. Press Play. You start in the lobby and are moved to a small starter arena against 5 bots. After that the main rounds run: 15 s wait, 3 s countdown, play.
5. For the phone check: Test tab, Device, pick a phone at 667 × 375 landscape.
6. For the measurements: give Workspace a boolean attribute `GW_Measure` = true and press Run. The Output window prints walk speed, jump height and jump distance.

## What to look at (done-check)
- [ ] No red errors in Output during a full round.
- [ ] Measured numbers match 16 / 7.2 / about 8.7. A one-row trench can be jumped at its widest point; a two-row trench cannot at its narrowest.
- [ ] Stepping on a light tile: yellow flash, orange, gone after about 0.85 s. Dark, thick, patterned tiles never break.
- [ ] Falling into the goo costs one life (not two) and puts you back on the top layer with a 2 s shield.
- [ ] After the second fall you are a see-through ghost with PUSH and SHAKE buttons; living players walk through you.
- [ ] The goo starts to rise at 75 s and ends the round even if players camp on dark tiles.
- [ ] Last one standing gets "<name> wins!", then everyone returns to the lobby and a new round starts.
- [ ] A new player is on the starter arena within 10 s of joining.
- [ ] With 6 test clients (Test tab, Clients and Servers) the round still runs; the arena has 12 participants.
- [ ] On the phone screen nothing covers the thumbstick, the jump button or the screen centre.
- [ ] Frame rate with 25 participants (set `Config.Bots.FillTo` to return 25 for the test).

## Things I expect to need tuning once it runs
- **Ghost push strength.** Roblox characters resist small pushes on the ground. The push lifts the target first, but 12 studs/s may still feel like nothing or like too much.
- **Bots.** They wander, drift toward players and hop gaps from the tile edge. Their jump timing is a guess until seen.
- **Bots may slide without a walk animation.** Roblox's built-in animation script does not run for server-controlled characters. Cosmetic; fixed with the art pass or earlier if it bothers you.
- **Moving a player to the arena.** The first move after joining may show a short loading pause on slow phones.

## Known limits of this greybox
- Tiles are three grey slabs forming a hexagon (about 4,000 parts in the largest arena). One mesh per tile replaces them in the art pass.
- The break warning is a colour change only. The wobble animation and non-colour warning come with effects.
- A cheating client still controls its own character's position (true for every Roblox game). A cheating ghost could ignore range limits; server-side speed checks come in Phase 2 with grief credit.
- If the last two players are swallowed by the goo in the same tenth of a second, the winner between them is arbitrary. Phase 2 defines the tie rule.
- "First-time player" means first time on this server until saving exists in Phase 5.
