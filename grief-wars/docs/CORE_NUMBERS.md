# GRIEF WARS: core numbers

Every tuning number lives here. Code reads a Luau mirror of this file (`src/shared/Config`), so a number is changed in one place.

Status marks:
- **spec**: fixed by the owner's brief. Not changed without the owner.
- **proposed**: my starting value. Tuned in playtests.
- **calculated**: worked out from other numbers, not yet measured in Studio. Must be measured with a test rig in Phase 1 before a layout depends on it.
- **needs owner**: depends on an open question at the bottom of this file.

## 1. Movement (fixed before anything else)

| Number | Value | Status |
| --- | --- | --- |
| Walk speed | 16 studs/s (Roblox default) | owner decision |
| Jump height | 7.2 studs (Roblox default) | owner decision |
| Gravity | 196.2 studs/s² (Roblox default) | proposed |
| Time in the air for one jump | 0.54 s | calculated |
| Flat jump distance at full speed | 8.7 studs | calculated |
| Character height / width | about 5 / 2 studs (R15, default scale) | calculated |
| Avatar scaling | locked to default body scale so hitboxes are equal | proposed |

Why defaults: Roblox phone players already have the feel of 16 and 7.2 in their thumbs, and items that slow, speed up or flip gravity read more clearly against a familiar baseline.

## 2. Tiles

| Number | Value | Status |
| --- | --- | --- |
| Tile shape | hexagon, flat sides touching | spec |
| Tile width, flat side to flat side | 8 studs | proposed |
| Tile side length / corner-to-corner width | 4.6 / 9.2 studs | calculated |
| Distance between tile centres | 8 studs | calculated |
| Tile thickness | 1 stud | proposed |
| One missing tile | a hole to fall through; it can be walked around or hopped over | calculated |
| One whole row of tiles missing | a zigzag trench 4.6 to 9.2 studs wide: jumpable, easy at the corners | calculated |
| Two whole rows missing | at least 12.2 studs wide: not jumpable without an item | calculated |
| Break after being stepped on | 0.15 s crack flash, 0.7 s wobble, then it drops | proposed |
| Break after an item hit | 0.25 s | proposed |
| Tiles grow back | no | proposed |
| Vertical gap between layers | 20 studs (0.45 s fall) | proposed |
| Fall-out line | 30 studs below the bottom layer | proposed |

Why 8 studs: a single hole is a trap for the careless, a one-row trench can still be jumped, and a two-row trench cuts the layer in two. The margin between the 8.7-stud jump and the 12.2-stud trench is the part to check: a character's real reach is longer than the calculated jump, because feet overhang the edge. **The tile width is not final until that is measured with a test rig in Phase 1.**

## 3. Arena size by player count

Each layer is one large hexagon made of rings of tiles around a centre tile. Tiles per layer = 3 × rings × (rings + 1) + 1. The aim is 10 to 14 tiles per participant per layer. Widths are measured across the flat sides; across the corners a layer is about 12% narrower.

| Participants (players plus bots) | Rings | Tiles per layer | Layer width | Time to run across | Layers |
| --- | --- | --- | --- | --- | --- |
| 12 | 6 | 127 | 104 studs | 6.5 s | 3 |
| 13 to 16 | 7 | 169 | 120 studs | 7.5 s | 3 |
| 17 to 19 | 8 | 217 | 136 studs | 8.5 s | 4 |
| 20 to 22 | 9 | 271 | 152 studs | 9.5 s | 4 |
| 23 to 25 | 10 | 331 | 168 studs | 10.5 s | 4 |

All rows: proposed, with widths and times calculated.

Permanent sections (proposed):
- About 8% of the tiles on each layer, in islands of 3 or 4 tiles. About 4% on the bottom layer.
- Islands sit in different places on each layer, so falling through a hole does not land you on a safe island.
- Permanent tiles look clearly different (colour and a rim shape, not colour alone).
- Items cannot break them. Knockback, traps and debuffs still work on players standing on them.

## 4. Round

| Number | Value | Status |
| --- | --- | --- |
| Lives per player | 2 | spec |
| Respawn place | the top layer (spec). Which tile: a random standing one; if the top layer is gone, the highest layer that still has tiles (proposed) | spec and proposed |
| Respawn protection | 2 s: cannot be pushed or debuffed, and nothing in those 2 s counts toward grief credit | owner decision |
| Winner | last living player | spec |
| Target server size | 20 to 25 players (spec); server limit set to 25 (proposed) | spec and proposed |
| Bots | fill to 12 when there are 6 to 11 players; fill to 16 when there are 12 to 15; none from 16 up | proposed, inside the spec's "about 12-16" |
| Fewer than 6 real players | bots fill the round to 12 | owner decision |
| Intermission between rounds | 15 s | proposed |
| Spin and pick 1 of 3 | 8 s, inside the intermission; auto-picks the middle card if the timer runs out | proposed |
| Countdown on the arena | 3 s, tiles do not break yet | proposed |
| Longest allowed round | set by the rising goo: starts at 75 s, 1 stud/s | owner decision; numbers proposed |
| Time from joining to first round for a new player | 10 s or less | spec; done with a starter round against bots (owner decision) |

## 5. Ghosts

| Number | Value | Status |
| --- | --- | --- |
| Becomes a ghost | after the second fall | spec |
| Ghost push | a quarter of the Common knockback strength, 20 s cooldown | proposed |
| Ghost tile shake | the tile cracks, warns for 1.5 s, then breaks; 25 s cooldown | proposed |
| Ghost grief reward | 15 coins, no points | spec for "coins, not points"; amount proposed |
| Ghosts and living players | ghosts pass through players and cannot block them | proposed |

## 6. Grief credit and scoring

| Number | Value | Status |
| --- | --- | --- |
| Grief | taking one life | spec |
| Credit window | 6 s before the fall | spec |
| Who gets credit | the last player who affected the victim in that window | spec |
| What counts as affecting | your knockback hit them, your trap triggered on them, your debuff was on them, or a tile you broke was under them when it broke | spec list; the tile rule's exact wording is proposed |
| Nobody affected them | a self-fall: no credit, the kill feed still shows a joke line | proposed |
| Points per grief | 1 | spec |
| Points per win | 3 | spec |
| Bot griefs | count for round points, never for global leaderboards | spec. Griefs on bots: round points and coins only (owner decision) |

## 7. Spin and pity

| Rarity | Base chance | Status |
| --- | --- | --- |
| Common | 60% | spec |
| Rare | 27.5% | spec |
| Epic | 10% | spec |
| Legendary | 2% | spec |
| Mythic | 0.5% | spec |

- Three pity counters: Epic, Legendary, Mythic. **spec**
- Each counter gains 0.1% per grief, 0.1% per round played and 0.3% per win. **spec**
- A counter returns to 0 when its rarity drops. **spec**
- The added chance is taken away from Common, and after that from Rare if Common reaches 0. **proposed**
- After the spin the player picks 1 of 3 random items of that rarity. **spec**
- The spin runs on the server. The client only plays the animation of a result the server already decided. **spec** (server-authoritative)
- The spin screen shows the player's real current odds, pity included. **spec** (real odds)

## 8. Item rules

| Number | Value | Status |
| --- | --- | --- |
| Item types | knockback, tile breaking, placed trap, debuff | spec |
| Start item cooldown | 12 s for every rarity | proposed; "rarity does not shorten cooldown" is spec |
| Level gain | +1 per win, below Epic only | spec |
| Level effect | about +10% of the item's main number per level | proposed |
| Level cap | needs owner (question 4) | needs owner |
| Pickups | single use, Common or Rare, removed at round end | spec |
| Pickup spawn rate | 1 every 8 s per 12 participants, on standing tiles, at most 6 at once | proposed |
| Pickup mix | 75% Common, 25% Rare | proposed |
| Debuff lengths | stun 1 s, slow 3 s, blind 2 s, inverted controls 3 s at Common level | proposed |
| Blind for kids | a silly overlay with a clear view of your own feet, never a black screen | proposed |

Full item sheets (type, effect, numbers, cooldown, level 2, counter) are written in Phase 3 for the first 15 items, in Phase 8 for the five Divine items and in Phase 9 for the rest.

## 9. Rarity colours and shapes (the same everywhere)

Colour never stands alone: each rarity also has its own shape.

| Rarity | Colour | Hex | Shape |
| --- | --- | --- | --- |
| Common | grey | `#B8BDC7` | circle |
| Rare | blue | `#3D9BFF` | diamond |
| Epic | purple | `#B45CFF` | triangle |
| Legendary | gold | `#FFC93C` | star |
| Mythic | hot pink | `#FF3D7F` | crown |
| Divine | white with a cyan rim | `#EFFFFF` / `#39E6E0` | sunburst |

All proposed. The owner confirms them with the UI mockups in Phase 7; until then greybox uses them as they are.

## 10. Technical limits

| Number | Value | Status |
| --- | --- | --- |
| Phone test screen | 667 × 375 landscape in the Studio device emulator, plus one small tablet | proposed |
| Frame rate target | 60 fps on a mid-range phone with 25 players | proposed |
| Tile instances in the largest arena | 1,324 (4 × 331), anchored, one shared mesh | calculated |
| Tile break messages | sent as batches of tile numbers, not one event per tile | proposed |
| Player input | the client sends "I used my item, aiming here"; the server decides the result (spec). The checks: cooldown, range, line of sight (proposed) | spec and proposed |
| Saved data | DataStores; no unlock or rank progress from private servers or chaos rounds (spec). Session locking so two servers never write one player at once (proposed) | spec and proposed |

## Owner decisions (16 December 2026)

These answer the Phase 1 questions and now count as spec.

1. Bots may fill a round for 1 to 5 real players.
2. A rising hazard ends rounds that would never end. Proposed numbers: the goo starts to rise 75 s into the round at 1 stud per second (4 per second once only bots are alive). It swallows layers from the bottom, permanent tiles included, so every round ends within about 4 minutes.
3. Respawn protection of 2 seconds is approved.
4. Griefs a player makes on a bot count for round points and for coins. They do not count for rank, battle pass XP, pity or global leaderboards.
5. A player's very first join starts a short starter round against bots on a small separate arena. After that, a player who joins mid-round drops into the running round with 2 lives. Proposed limit: dropping in closes once the goo starts to rise; later joiners wait in the lobby.
6. Walk speed 16 and jump height 7.2 are confirmed.
7. The Rojo layout is approved and is in the project (`default.project.json`, `src/`). Rojo itself is not installed anywhere yet.

## Open questions for the owner

Still open from Phase 0:

- **Rounds with fewer than 6 real players:** do they count for unlocks and rank, or only for round points and coins? (Needed in Phase 4.) The same goes for private servers.
- **Item levels.** A win gives +1 level below Epic. Is there a top level, and is the level lost when you lose a round or kept forever?
- **Pity details.** Does a win also count as a round played (+0.4% in total)? Does pity build in private servers and chaos rounds? Is there a ceiling?
- **Greybox screens before the mockups.** I am building plain grey text and buttons in Phases 1 to 6 so the game can be tested, and nothing designed before you choose a direction in Phase 7. Say so if you read your brief differently.
- **Where this project lives.** These files sit in a `grief-wars/` folder inside The Seven Crowns repository. Do you want a separate repository for GRIEF WARS?
- **How Studio is connected.** Nothing can be playtested until a computer with Roblox Studio and Rojo is connected to the session.
