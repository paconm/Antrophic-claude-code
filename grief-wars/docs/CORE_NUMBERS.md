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
| Walk speed | 16 studs/s (Roblox default) | proposed |
| Jump height | 7.2 studs (Roblox default) | proposed |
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
| Distance between tile centres | 8 studs | calculated |
| Tile thickness | 1 stud | proposed |
| Gap from one missing tile | 8 studs: jumpable, but only with a running start | calculated |
| Gap from two missing tiles in a row | 16 studs: never jumpable without an item | calculated |
| Break after being stepped on | 0.15 s crack flash, 0.7 s wobble, then it drops | proposed |
| Break after an item hit | 0.25 s | proposed |
| Tiles grow back | no | proposed |
| Vertical gap between layers | 20 studs (0.45 s fall) | proposed |
| Fall-out line | 30 studs below the bottom layer | proposed |

The 8-stud width is chosen so the two gap rules above hold: one hole is a risk, two holes are a wall.

## 3. Arena size by player count

Each layer is one large hexagon made of rings of tiles around a centre tile. Tiles per layer = 3 × rings × (rings + 1) + 1. The aim is about 13 tiles per participant per layer.

| Participants (players plus bots) | Rings | Tiles per layer | Layer width | Time to run across | Layers |
| --- | --- | --- | --- | --- | --- |
| 12 | 6 | 127 | 104 studs | 6.5 s | 3 |
| 13 to 16 | 7 | 169 | 120 studs | 7.5 s | 3 |
| 17 to 20 | 9 | 271 | 152 studs | 9.5 s | 4 |
| 21 to 25 | 10 | 331 | 168 studs | 10.5 s | 4 |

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
| Respawn place | random standing tile on the top layer; if the top layer is gone, the highest layer that still has tiles | spec, with the fallback proposed |
| Respawn protection | 2 s: cannot be pushed, debuffed or credited | proposed |
| Winner | last living player | spec |
| Target server size | 25 | spec |
| Bots | fill to 12 when there are 6 to 11 players; fill to 16 when there are 12 to 15; none from 16 up | proposed, inside the spec's "about 12-16" |
| Fewer than 6 real players | needs owner (question 1) | needs owner |
| Intermission between rounds | 15 s | proposed |
| Spin and pick 1 of 3 | 8 s, auto-picks the middle card if the timer runs out | proposed |
| Countdown on the arena | 3 s, tiles do not break yet | proposed |
| Longest allowed round | needs owner (question 2) | needs owner |
| Time from joining to first round for a new player | 10 s or less | spec |

## 5. Ghosts

| Number | Value | Status |
| --- | --- | --- |
| Becomes a ghost | after the second fall | spec |
| Ghost push | a quarter of the Common knockback strength, 12 s cooldown | proposed |
| Ghost tile shake | the tile cracks, warns for 1.5 s, then breaks; 15 s cooldown | proposed |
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
| Bot griefs | count for round points, never for global leaderboards | spec |
| Griefs on bots by players | count the same as griefs on players, in the round only | proposed |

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

Full item sheets (type, effect, numbers, cooldown, level 2, counter) are written in Phase 3 for the first 15 items and in Phase 9 for the rest.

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
| Player input | the client sends "I used my item, aiming here"; the server checks cooldown, range and line of sight and decides the result | spec (server-authoritative) |
| Saved data | DataStores with session locking; nothing saved from private servers or chaos rounds for unlocks and rank | spec |

## Open questions for the owner

These are not covered by the brief. Phase 1 needs answers 1 to 3.

1. **Fewer than 6 real players.** The brief says a round starts from 6, but also that a new player is in a round within 10 seconds and gets a first grief on a bot. In an empty server those two clash. Does "6" mean 6 real players, or may bots fill a round for 1 to 5 real players too? And if bots may fill it, do those rounds count for unlocks and rank?
2. **Rounds that never end.** Permanent tiles cannot be destroyed, so two careful players could stand on them forever. Which stall-breaker do you want: a round timer followed by sudden death, a hazard that rises from below, or none?
3. **Respawn protection.** I propose 2 seconds in which a respawned player cannot be pushed. Is that fine, or should respawning be dangerous?
4. **Item levels.** A win gives +1 level below Epic. Is there a top level, and is the level lost when you lose a round or kept forever?
5. **Where this project lives.** These files sit in a `grief-wars/` folder inside The Seven Crowns repository, because that is the only repository this session can write to. Do you want a separate repository for GRIEF WARS?
