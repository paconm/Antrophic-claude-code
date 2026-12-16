# Phase 3: item framework, first 15 items, pickups

## Goal
Players grief each other with items. Three items per rarity work end to end, and pickups spawn on the map.

## In scope
- One item framework: definition data (type, numbers per level, cooldown, counter), server-side use check, effect, credit hook.
- The four types as reusable building blocks: knockback, tile breaking, placed trap, debuff (stun, slow, blind, inverted controls).
- A full sheet for each built item: type, effect, numbers, cooldown, level 2 version, counter.
- First 15 items (proposed pick; all four types appear in the set, but traps only once, so the trap block is tested with Banana Peel alone until Phase 9):
  - Common: Flying Slipper (knockback), Bonk Hammer (1 tile), Banana Peel (trap)
  - Rare: Yoink Hook (knockback), Skill Issue Drill (line of 3 tiles), Lag Spike Dart (inverted controls)
  - Epic: Boxing Glove Cannon (knockback), Fat Stomp (ring of tiles), Buffering Ray (freeze)
  - Legendary: Orbital Slipper (hole through 2 layers), Giant Goose (knockback), Mind Control Remote (2 s)
  - Mythic: Delete Key (erase a layer section), The Hand (flicks players), Screen Off (others blinded)
- Permanent tiles ignore every tile-breaking item.
- Pickups: single use, Common or Rare, removed at round end. Held in their own slot next to the start item (proposed).
- Bots use items: each bot gets a start item and uses it with simple rules (aim at the nearest player, with a reaction delay). Whether bots spin for rarity or always get Common is an open question below.
- Item button and pickup button as grey stand-ins, bottom-right.
- Until the spin exists, a test menu hands out any item.

## Out of scope
- The spin, pity, unlocks, levels beyond the level 2 numbers on paper. Final effects and sounds: grey stand-in effects only, but each must already be readable.

## Done-check
- [ ] Each of the 15 items has a complete sheet and behaves as its sheet says.
- [ ] Every item has a counter a free player can use. Proposed stricter reading: the counter works with a Common item or with movement alone.
- [ ] Cooldown is the same for all rarities; stronger rarity only means stronger effect.
- [ ] A changed client cannot skip the cooldown, aim out of range or use an item it does not hold.
- [ ] Blind and Screen Off are silly, not scary, and never a full black screen.
- [ ] No effect flashes the full screen more than 3 times a second, and Gravity Flip, Screen Off and hit effects are comfortable with the reduced-effects setting on.
- [ ] Mind Control never moves a player's camera in a way that could cause discomfort, and lasts 2 s at most.
- [ ] 25 participants using items at once keeps frame rate on the phone profile.
- [ ] Reviewer pass, then the roast test (picky artist, bug tester, animator, bored ten-year-old).
- [ ] Stopped here and shown to the owner as a playtest. The next phase does not start before the owner says so.

## Open questions
- Is the proposed first-15 pick right, or do you want other seed items first?
- Item names from your seed list that I suggest you look at again. Your call on each:
  - **Uno Reverse Orb**: "Uno" is a trademarked card game name. Suggested: "No U Orb".
  - **Ban Hammer**: for a child, a "you are banned" joke can look like a real Roblox ban, and the name matches a well-known Roblox gear item. Suggested: keep the hammer, change the name and never show the word "banned".
  - **Fat Stomp**: reads as a joke about body size in a game for kids. Suggested: "Mega Stomp" or "Thicc Boots".
  - **Sigma Mode, Skill Issue Drill**: these use existing meme phrases. Your rule bans existing meme characters, songs and other games' assets; I read phrases as allowed. Confirm?
  - **Toilet Vortex, Giant Goose, The Hand**: fine as names. I will design them so they do not resemble the well-known toilet-head videos, the goose game or the fighting-game hand boss.
- Do bots spin for a rarity like players, or always carry Common items?
- Can players hold one pickup or stack several?
