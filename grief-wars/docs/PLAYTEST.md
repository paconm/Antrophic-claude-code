# First playtest: all phases

**Status: every phase is written, compile-checked and reviewed on paper. Nothing has run in Roblox Studio.** This will be the first real run, so expect red errors in the first minutes. Write down the first error text from the Output window; that is the most useful thing to send back.

The older sheet `PLAYTEST-phase-01.md` has more detail on the arena and movement checks.

## 1. Set up (owner's steps; nothing was installed for you)

1. On a computer with Roblox Studio, install Rojo and the Rojo Studio plugin yourself.
2. In the `grief-wars` folder run `rojo serve`.
3. In Studio open an empty Baseplate, open the Rojo plugin and press Connect.
4. Game Settings, Avatar: set the avatar type to R15.
5. Saving: publish the place (File, Publish to Roblox, as a private place), then Game Settings, Security: switch on "Enable Studio Access to API Services". Without this the game still runs, with a "Saving is paused" toast, and nothing is kept.
6. Press Play.
7. Phone-size check in Studio: Test tab, Device, a phone at 667 x 375 landscape.
8. Real phone check: with the place published and private, open it from the Roblox app on your phone.
9. More players: Test tab, Clients and Servers, 2 to 6 players.

## 2. What to look at, per phase

Tick a box only after seeing it happen.

### Phase 1: arena, lives, ghosts
- [ ] No red errors in Output during one full round.
- [ ] Light tiles flash and break about 0.85 s after you step on them. Dark tiles never break.
- [ ] One fall costs one life (not two). You come back on the top layer with a 2 s shield.
- [ ] After the second fall you are a ghost with PUSH and SHAKE buttons.
- [ ] The goo starts rising after 75 s and ends a stalled round.
- [ ] Standing outside the arena or far above it for about 2 s costs a life.
- [ ] A new player is in the starter round within 10 seconds of joining.

### Phase 2: grief credit, kill feed, score
- [ ] Hit someone, they fall within 6 s: you get the grief and a kill-feed line.
- [ ] A grief gives 1 point, a win gives 3. Griefs on bots count for round points and coins only.
- [ ] The round-end card shows points, griefs, coins and "Rank +n" or "No rank points this round".

### Phase 3: items
- [ ] The item button works, shows its cooldown, and never comes back in under 12 s.
- [ ] Try one item of each type: tile breaker, knockback, debuff, trap. Each can be avoided the way its "Beat it" line says.
- [ ] Bots use items. They are much more active since the last fix: too much, too little?
- [ ] Pickups on the arena give a single-use Common or Rare item.

### Phase 4: spin, pity, unlocks
- [ ] The spin shows the rarity, three cards and the real odds strip. All card text is readable.
- [ ] You can pick in time (8 s; 9 s in the starter round). No pick: the middle card is taken.
- [ ] Win with a Common, Rare or Epic item: it shows under MY ITEMS as owned. A Common or Rare gains a level.
- [ ] Lose: the kept item is gone.

### Phase 5: saving, rank, battle pass
- [ ] Leave and rejoin: coins, items and rank points are still there, and no second tutorial.
- [ ] RANK screen: your rank, points to the next one, the boards.
- [ ] PASS screen: play a round, the bar moves, a reached level can be claimed.

### Phase 6: modes and chaos
- [ ] Every 5th round is a chaos round: tag on screen, card says "just for fun, no rank".
- [ ] In a private server the owner sees the mode picker under SETTINGS (Solo, Duos, Squads), and rounds there give no progress.

### Phase 7: HUD and menus
- [ ] On the phone-size screen nothing covers the thumbstick, the jump button or the screen centre.
- [ ] The eight lobby buttons and SIT OUT are visible in the lobby and can be tapped with a thumb.
- [ ] SIT OUT keeps you in the lobby with the menus open while a round runs. Tapping it again puts you in the next round.
- [ ] With a menu open and not sitting out, it closes just before you are placed, with "Round starting!".
- [ ] Open every screen once: no empty screens, no text running out of its box, close button works.
- [ ] Outlines look normal (not doubled) and scrolling lists are sharp.
- [ ] SETTINGS, REDUCED EFFECTS: wobble and shake stop.

### Phase 8: store
- [ ] Every Robux button says COMING SOON (all product and pass ids are 0). Nothing can be bought yet.
- [ ] CAPSULES: the odds table is visible before opening. A Goofy Capsule (coins) opens and shows what you got. OPEN 10 asks first.
- [ ] PICK ONE: trails can be bought and worn, and the trail shows behind your character. Other kinds say COMING SOON.

### Phase 9: garden and dailies
- [ ] GARDEN: plant a seed, see the timer, harvest when ripe (shortest seed first).
- [ ] FRIENDS tab: friends who are online show up (needs a second account that is your friend). Water, gift, raid preview with odds, raid.
- [ ] Raids off and on again work, with the 24 h wait explained.
- [ ] BOUNTIES: login reward can be claimed, the daily spin shows its odds and spins, bounty progress moves after a round.

### Phase 10: first 30 seconds
- [ ] Use a brand-new account (or clear the saved data): join, spin, pick, starter round against bots, three hint toasts, first fall, round-end card, then "Joining the round in progress!".
- [ ] Time it: from pressing Play to standing on the arena.

## 3. Numbers most likely to need tuning

All in `src/shared/Config.luau` unless stated.

| Number | Now | Why it may be wrong |
| --- | --- | --- |
| Ghost push strength | 12 studs/s | May feel like nothing, or like too much |
| Bot item use | 60% per think | Bots may now spam items |
| Bot jump timing and wandering | guessed | Never seen running |
| Tile break time | about 0.85 s | Feel |
| Goo start and speed | 75 s, 1 stud/s (4 when no real player is left) | Round length |
| Fly check | about 2 s outside, or 14 studs above the top layer | A high knock may trip it |
| Knock powers per rarity | see `docs/ITEMS.md` | Calculated, not felt |
| Starter pick time | 9 s | Reading time for a new player |
| Coins per round and all prices | see `docs/CORE_NUMBERS.md`, `GARDEN.md`, `STORE.md` | Economy has never been played |
| Season start | 1 December 2026 (`Config.Season.Epoch`) | Must be set to the launch date |

## 4. Known not to exist yet

- **Sound:** every sound id is 0. The game is silent. No music.
- **Robux:** every game pass and product id is 0. Create them in the Creator Dashboard and fill the ids in `src/shared/StoreDefs.luau`. Do not create the Mega Capsule products before the other cosmetic kinds are built.
- **Art:** the arena is a greybox (grey hex slabs, a flat lobby). No arena theme, no 3D models, no item models: items are coloured shapes and effects.
- **Bots:** they copy a default avatar; if that fails they are plain block figures. They may slide without a walk animation.
- **Cosmetics:** only trails and the VIP tag are visible. Skins, grief effects, fall animations, emotes and hats are kept but cannot be worn.
- **Battle-pass cosmetics** have generic names ("Season 1 Pass Trail").
- **Anti-cheat:** knockback and three debuffs (blind, inverted controls, forced walk) run on the player's own device and can be ignored by a cheater.
- **Launch material:** icon, thumbnails and clips are plans in `docs/LAUNCH.md`, not files.

## 5. What to send back

1. The first red error from Output, if any (copy the text).
2. Which boxes above failed.
3. What felt wrong (too fast, too slow, unfair, boring), per phase.
