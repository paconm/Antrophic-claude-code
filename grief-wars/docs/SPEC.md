# GRIEF WARS: owner's brief

This is the owner's brief, kept word for word. It is the reference the reviewer checks each phase against. Change it only when the owner changes it.

## How to work
- First write one short design file per phase (goal, in/out of scope, done-check, open questions). Do not build a phase without its file.
- Greybox first, art later. Playtest every phase on a phone-size screen before showing me.
- Builder and critic are separate: a reviewer checks each phase against this spec. Before showing me, run the roast test (picky artist, bug tester, animator, bored ten-year-old).
- Server-authoritative logic, all data in DataStores, mobile-first.
- Propose file sync for the code, but do not install anything unasked.
- Stop and ask me before deciding anything this prompt does not cover.

## Positioning
- Promise: "Win by making everyone else fall."
- Style: meme / brainrot. Absurd items, silly sounds, big reactions, built to be clipped. Only original jokes and characters: no existing meme characters, songs or other games' assets.
- Players are mostly kids on phones: nothing harsh or scary.

## Arena
- Stacked layers of hex tiles, like Fall Guys' Hex-A-Gone. Most tiles break when stepped on or hit.
- Some sections are permanent: they never break and no item can destroy them.
- Arena size scales with player count. Target 20-25 players; a round can start from 6, with bots filling up to about 12-16 in a smaller arena.
- Bot griefs count for round points, not for global leaderboards.
- Build 1 arena first, then 2 more themes. Fix player speed and jump numbers before sizing tiles.

## Round rules
- Each player has 2 lives. Falling below the bottom layer costs a life; you respawn on the top layer.
- After the second fall you become a ghost: you can use weak ghost actions (small push, shake a tile) on a long cooldown. Ghost griefs give coins, not points.
- Last living player wins.
- Grief = taking a life. Credit goes to the last player who affected the victim in the 6 seconds before the fall (knockback, tile break, trap, debuff).
- Scoring: 1 point per grief, 3 points per win.

## Grief items
- Four types: knockback, tile breaking, placed traps, debuffs (stun, slow, blind, inverted controls).
- Every player has one start item on a cooldown. Higher rarity = stronger effect, not shorter cooldown.
- Pickups also spawn on the map: single-use, Common or Rare level, gone when the round ends.
- Round start spin: Common 60%, Rare 27.5%, Epic 10%, Legendary 2%, Mythic 0.5%.
- Pity: separate counters for Epic, Legendary, Mythic. +0.1% per grief and per round played, +0.3% per win. A counter resets when that rarity drops.
- After the spin, pick 1 of 3 random items of that rarity.

## Unlocks and upgrades
- Win with a Common, Rare or Epic item: permanently unlocked.
- Legendary: permanent after 3 wins with it.
- Mythic: permanent after 10 wins in a row with it.
- A win lets you keep your item next round. Below Epic it also gains 1 level (same item, slightly stronger).
- Unlocked items can be equipped at round start instead of the spin result.
- No unlock or rank progress in private servers or chaos rounds.

## Seed items (expand to at least 12 per rarity, all four types in each)
- Common: Flying Slipper, Banana Peel, Bonk Hammer (1 tile), Stink Cloud, Bubblegum Puddle, Air Horn, Whoopee Spring.
- Rare: Yoink Hook, Skill Issue Drill (line of 3 tiles), Uno Reverse Orb (swap places), Ice Cream Floor, Fake Tile, Fridge Magnet, Lag Spike Dart (inverted controls).
- Epic: Toilet Vortex, Fat Stomp (ring of tiles), Leaf Blower Tornado, Buffering Ray (freeze), Decoy NPC, Boxing Glove Cannon.
- Legendary: Orbital Slipper (hole through 2 layers), Mind Control Remote (2s), Gravity Flip, Giant Goose, Sigma Mode (giant player).
- Mythic: Delete Key (erase a layer section), The Hand (flicks players), Screen Off (others blinded), Ban Hammer.
- Divine (Robux only, strongest tier): propose 5, each with a clear counter so free players can still win.
- For every item give: type, effect, numbers, cooldown, level 2 version, counter.

## Modes
- Solo free-for-all (default), duos/teams, private servers with friends.
- Chaos round every few rounds with a random modifier (everyone Mythic, low gravity, big heads, one-hit tiles).

## Progression
- Points feed three things: seasonal rank (Bronze up to Grief God, reset each season with rewards), leaderboards (per server and global: most griefs, longest win streak), battle pass XP (free and paid track).
- Coins are separate and pay for the shop, seeds and spins. Sources: coin tiles in the arena (risky to grab), ghost griefs, daily bounties, the base, streak bonuses. Propose 2 more sources.

## Daily retention
- Grief Garden: a personal base. Seeds grow offline into coins, spin tickets, item shards and skins.
- Friends can visit, water plants and send gifts.
- Raids: other players may grief your base and steal part of the unharvested crop. Raiding is always free, never bought with Robux. Cap the loss at 20% per day, let the owner place defensive traps, and add a revenge button.
- Daily spin, login streak with growing rewards, daily bounties, a shop that restocks every few hours.
- For every feature answer: what changes while the player is away?

## Monetization
- Gacha capsules: skins, trails, grief effects, fall animations, emotes. Duplicates become shards.
- Show real odds on everything random. Use PolicyService and hide paid random items where they are restricted.
- Game passes: Legendary Pass, Mythic Pass, VIP, 2x Luck, extra reroll of the 3 choices. Propose what each pass does exactly.
- Legendary and Mythic items can be bought directly and also earned for free.
- Divine items: paid only.
- Confirm step before any Robux purchase. No fake scarcity or pressure.

## UI
- Before building any UI, show me 3 mockup directions for the HUD and the spin screen. I choose one.
- HUD: lives, grief count, item button with cooldown bottom-right, pickup slot, players left. Keep the thumbstick area and screen centre clear.
- Rarity colours stay the same everywhere and always come with an icon or shape.
- Screens needed: spin and pick-1-of-3, collection, shop, capsules with odds, battle pass, rank, garden, bounties.

## Effects and sound
- Every item effect has all layers: core, body, edge, particles, dust, light, screen, sound.
- The spin uses the juicy opening sequence: wobble, squash, stretch, slam, light, shockwave, big then small particles, in the rarity colour.
- Every grief gets a moment: hit-stop, a funny fall animation, a meme sound and a kill-feed line.
- Sounds are layered (anticipation, transient, body, tail) with 3-5 variations each. Must read on phone speakers.
- Reduced-effects setting. Keep particle counts low enough for 25 players on a phone.

## First 30 seconds and clips
- A new player is in a round within 10 seconds, gets a spin right away and scores a first grief on a bot quickly.
- Design clip moments on purpose: Mythic spin reveals, multi-griefs, last-second reversals, funny fails.
- Propose icon and thumbnail ideas and 10 TikTok hooks using real gameplay.

## Build order
0. Phase files and core numbers.
1. Greybox arena, tile breaking, lives, ghost, round loop, bots.
2. Grief credit, scoring, kill feed, leaderboard.
3. Item framework, 3 items per rarity, pickups.
4. Spin, pity, pick-1-of-3, unlocks, upgrades.
5. Data saving, rank, seasons, battle pass.
6. Grief Garden, visits, raids, daily systems.
7. UI mockups, then the final UI.
8. Shop, capsules, passes, Divine items.
9. Remaining items, modes, chaos rounds.
10. Art pass, VFX, sound, performance, launch plan.

Stop after each phase and show me a playtest.
