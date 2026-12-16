# Phase 3: item framework, first 15 items, pickups

## Goal
Players grief each other with items. Three items per rarity work end to end, and pickups spawn on the map.

## In scope
- One item framework: definition data (type, numbers per level, cooldown, counter), server-side use check, effect, credit hook.
- The four types as reusable building blocks: knockback, tile breaking, placed trap, debuff (stun, slow, blind, inverted controls).
- A full sheet for each built item: type, effect, numbers, cooldown, level 2 version, counter.
- First 15 items (proposed pick, covering all four types):
  - Common: Flying Slipper (knockback), Bonk Hammer (1 tile), Banana Peel (trap)
  - Rare: Yoink Hook (knockback), Skill Issue Drill (line of 3 tiles), Lag Spike Dart (inverted controls)
  - Epic: Boxing Glove Cannon (knockback), Fat Stomp (ring of tiles), Buffering Ray (freeze)
  - Legendary: Orbital Slipper (hole through 2 layers), Giant Goose (knockback), Mind Control Remote (2 s)
  - Mythic: Delete Key (erase a layer section), The Hand (flicks players), Screen Off (others blinded)
- Permanent tiles ignore every tile-breaking item.
- Pickups: single use, Common or Rare, in a separate slot, removed at round end.
- Item button and pickup button as grey stand-ins, bottom-right.
- Until the spin exists, a test menu hands out any item.

## Out of scope
- The spin, pity, unlocks, levels beyond the level 2 numbers on paper. Final effects and sounds: grey stand-in effects only, but each must already be readable.

## Done-check
- [ ] Each of the 15 items has a complete sheet and behaves as its sheet says.
- [ ] Every item has a counter that a player with a Common item can use.
- [ ] Cooldown is the same for all rarities; stronger rarity only means stronger effect.
- [ ] A changed client cannot skip the cooldown, aim out of range or use an item it does not hold.
- [ ] Blind and Screen Off are silly, not scary, and never a full black screen.
- [ ] Mind Control never moves a player's camera in a way that could cause discomfort, and lasts 2 s at most.
- [ ] 25 participants using items at once keeps frame rate on the phone profile.
- [ ] Reviewer pass, then the roast test.

## Open questions
- Is the proposed first-15 pick right, or do you want other seed items first?
- Uno Reverse Orb, Fridge Magnet and Whoopee Spring: the names are yours. "Uno" is a trademarked card game name; I suggest renaming that one item (for example "No U Orb") to stay inside your own rule about other brands. Your call.
- Can players hold one pickup or stack several?
