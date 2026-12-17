# GRIEF WARS: effects and sound (Phase 10 spec)

This is what the builders follow in Studio. Timings that come from `docs/CORE_NUMBERS.md` are marked **(core)** and are not changed here. Every other number is a starting value, to be tuned on a real mid-range phone.

## 0. Rules for every effect

1. **All eight layers, every time:** core, body, edge, particles, dust, light, screen, sound. An effect with only a body and particles looks thin.
2. **One colour per effect.** An item's effect uses its rarity colour plus white. The rarity shape appears somewhere in the effect (the hit ring of a Common is a circle, a Rare bursts in diamonds, and so on), so colour is never the only signal.
3. **Readable silhouette first.** The edge layer is a dark or white rim so the effect reads over light tiles and dark tiles.
4. **Nothing harsh or scary.** No blood, no pain, no screams, no black screens. Things pop, squeak, boing and puff. A player who falls is surprised, not hurt.
5. **Flash limit.** No full-screen flash faster than 3 per second, anywhere. This spec goes further: at most one full-screen tint per second, never above 40% opacity, never longer than 0.1 s.
6. **No slow motion.** It is a live multiplayer round. "Hit-stop" here means a short pose hold on the two characters involved and a camera hold for those two players only. The server never pauses.
7. **Telegraphs are gameplay.** Any wind-up a player must dodge (ring on the ground, shadow, charging ray) is the brightest and loudest thing near it, and it is never removed by the reduced-effects setting.
8. **Each beat has one sound cue, and each sound cue has a beat.**

Screen shake scale used below (camera offset, local player only):

| Name | Size | Length | Used for |
| --- | --- | --- | --- |
| Tap | 0.05 studs | 0.10 s | a hit on someone else near you |
| Bump | 0.12 studs | 0.18 s | you are hit, you grief someone |
| Thump | 0.25 studs | 0.30 s | big wind-up attacks landing within 40 studs |

Shake only happens if the event involves you or is within 40 studs.

---

## A. Layer tables

### A1. Thrown projectile hit
Flying Slipper, Yoink Hook, Lag Spike Dart, Buffering Ray, Mind Control Remote. In flight: the item model spinning, a short trail, a looped whoosh. On hit (total 0.35 s):

| Layer | What |
| --- | --- |
| Core | White star-pop on the contact point, 2 frames, about 3 studs wide. |
| Body | A flat "BONK"-style burst card in the rarity colour (a spiky cartoon blob, no word on it), scales 0.5 to 1.3 to 0 in 0.2 s. |
| Edge | 3 px dark outline on the burst card. One expanding ring in the rarity shape. |
| Particles | 8 to 12 small rarity shapes thrown out in a cone away from the thrower. |
| Dust | One small puff at the victim's feet as they leave the tile. |
| Light | One point light in the rarity colour, 0.15 s. |
| Screen | Victim: Bump. Thrower: Tap. No tint. |
| Sound | Throw whoosh ends on the hit. Hit = slap transient + item body (see C). |

The victim squashes 20% along the hit direction for 3 frames, then springs back while flying. Yoink Hook adds a stretched rope line that snaps tight. A miss gets a small puff and a soft "plip" where it lands, nothing more.

### A2. Tile break: stepped on
0.15 s crack flash, 0.7 s wobble, then it drops **(core)**.

| Layer | What |
| --- | --- |
| Core | Crack lines flash white for 0.15 s, then stay as dark lines. |
| Body | The tile itself: wobbles 4 degrees side to side, faster toward the end, sinks 0.2 studs. |
| Edge | The tile's rim darkens as it wobbles so "about to go" reads from far away. |
| Particles | 3 or 4 crumbs when it cracks. 6 flat shards when it drops. |
| Dust | One thin puff ring where the tile was. |
| Light | None. (Too many of these happen at once.) |
| Screen | None. |
| Sound | Crack tick, wobble creak rising in pitch, drop "pok". |

The falling tile is the same anchored part, tweened down 8 studs and faded on the client. No physics parts.

### A3. Tile break: by an item
0.25 s **(core)**. Bonk Hammer, Skill Issue Drill, Fat Stomp, Orbital Slipper, Delete Key.

| Layer | What |
| --- | --- |
| Core | White flash on the tile face, 2 frames. |
| Body | The tile jumps up 0.5 studs, splits into 3 or 4 chunky pieces, pieces fall and fade. |
| Edge | A rarity-coloured outline runs round the hex for the 0.25 s, so players can see whose break it was and how strong. |
| Particles | Up to 10 shards per tile in the tile's own colour, plus 3 rarity shapes. Capped per item use (see D). |
| Dust | One puff per tile. For more than 6 tiles at once: one big shared dust ring instead. |
| Light | One point light for the whole break (not per tile), 0.2 s. |
| Screen | Tap if within 40 studs. Bump if a tile under you broke. |
| Sound | Item transient (bonk, drill, stomp) plus a tile crunch. Tiles in a line or ring break 0.04 s apart so the sound ripples. |

### A4. Trap trigger
Banana Peel and later traps. Placed traps arm for 0.8 s (a small bounce and a blink), then sit with a slow idle bob so they can be seen.

| Layer | What |
| --- | --- |
| Core | White pop on the trap, 2 frames. |
| Body | The trap stretches upward 150% and snaps (the peel flips into the air spinning). |
| Edge | Dark outline on the trap always. A rarity-coloured ring on the ground while it is armed. |
| Particles | 6 to 8 rarity shapes, plus 2 or 3 theme bits (for the peel: small yellow strips). |
| Dust | Skid lines behind the victim's feet, 3 short streaks. |
| Light | Small point light, 0.15 s. |
| Screen | Victim: Bump. |
| Sound | Arming click when placed. Trigger: squeak-slip, then a slide whistle as the victim travels. |

### A5. Debuff applied
One shared "applied" pop, then a status mark above the head for as long as it lasts. The mark is a shape, not a colour, so each debuff can be told apart with the sound off.

| Layer | What (all debuffs) |
| --- | --- |
| Core | White ring snapping shut around the victim's head, 0.12 s. |
| Body | The status mark (below), popping in at 130% and settling. |
| Edge | Dark outline on the mark. It always faces the camera. |
| Particles | 4 to 6 small copies of the mark drifting up, slowly, while it lasts (2 per second at most). |
| Dust | None, except freeze (a small frost puff on the feet). |
| Light | None. |
| Screen | Victim only, see below. |
| Sound | "Applied" blip, then the debuff's own loop or sting. A small "all clear" pop when it ends. |

| Debuff | Mark above the head | On the victim | Victim's screen |
| --- | --- | --- | --- |
| Stun | Three stars circling | Body wobbles on the spot | Soft white vignette, 20%, no blur |
| Slow | A snail shell | Feet leave sticky stretch lines | Thin drip border at the bottom edge |
| Blind | Big googly glasses | Glasses sit on the character | Silly overlay (stickers or splats) with a clear window around your own feet. Never black. |
| Invert | Two arrows swapping places | Character spins once | Left and right arrows flash once at the thumbstick. The border wobbles. |
| Freeze | A "buffering" wheel of dots | Body goes pale, held in pose, wheel turns | Wheel in the top-centre with the time left |

The Mind Control Remote's "walk" debuff uses an antenna mark with a zigzag line to the caster. Screen Off is the blind overlay on everyone else, with the same clear window at the feet.

### A6. Big wind-up attacks (ring on the ground)
Fat Stomp (instant ring around the user), Boxing Glove Cannon (cone), Orbital Slipper (1 s shadow), Delete Key (1.2 s), The Hand (0.8 s). Delays are **(core)**.

Three beats: **warn**, **land**, **after**.

| Layer | Warn (the wind-up) | Land | After (0.5 s) |
| --- | --- | --- | --- |
| Core | A small bright dot at the centre of the area. | White flash on the ground shape, 2 frames. | Fades. |
| Body | The ground mark: a ring (or cone, or the exact tiles) in the rarity colour that fills from the edge to the centre over the delay. When it is full, it lands. | The thing itself: boot, glove, slipper, giant finger, a big cursor for Delete Key. It arrives squashed, then springs. | The thing bounces once and pops away. |
| Edge | A thick dark outline on the ground mark, plus small rarity shapes marching round it. | Dark outline on the thing. | None. |
| Particles | A few motes pulled toward the centre. | 12 to 20 rarity shapes outward, plus tile shards (A3). | 6 to 10 small motes drifting up. |
| Dust | None. | One big dust ring rushing outward along the tiles. | Thin haze, 0.4 s. |
| Light | The mark glows a little brighter as it fills. | One strong point light, 0.25 s. | None. |
| Screen | None. | Thump within 40 studs. One 0.1 s tint at 25% for Mythic only. | None. |
| Sound | Rising tone that reaches its top exactly on the land beat. | Big impact (C). | Debris patter, then a short comic tail. |

The fill-to-full ring is the dodge cue. It must be readable on light and dark tiles and stays on in reduced effects.

### A7. Roaming creature
The Giant Goose: 8 s life, seeks the nearest player, slower than a player. An original goose design: round, white, huge feet, small confused eyes.

| Layer | What |
| --- | --- |
| Core | Bright eyes and a bright beak tip. They flash white just before a honk. |
| Body | The goose, about 3 times a player's height, waddling with strong squash and stretch. |
| Edge | Thick dark outline. A gold star (Legendary) floating above its head. |
| Particles | 2 feathers per second while walking. A burst of 10 on the honk. |
| Dust | A small puff under each footstep. |
| Light | A soft gold glow on the tiles under it, about twice its width. |
| Screen | Bump for the player who is honked away. Nothing for others. |
| Sound | Flappy footsteps (loop), a short inhale before the honk, the honk, a happy little honk when it griefs someone. |

Arrival: it drops in from above with a squash (0.4 s). Leaving: it looks around, shrugs, and pops into feathers. The honk has a 0.3 s inhale as its telegraph.

### A8. The grief moment
Runs every time a life is taken. The victim and the griefer get the full version. Everyone else sees the fall animation, the pop and the kill-feed line.

**Hit-stop** (pose hold on the two characters, camera hold for those two players, never a server pause):

| Case | Length |
| --- | --- |
| Normal grief | 0.08 s (5 frames at 60) |
| Double grief | 0.10 s |
| Triple or more | 0.12 s |
| The grief that ends the round | 0.20 s, with a small push-in |
| Reduced effects | 0 |

Sound ducks during the hold and comes back on the release.

**Six fall animations** (one picked at random per fall; all harmless, the character is surprised or silly, never hurt):

1. **Pancake:** goes flat like a pancake and spins down like a thrown disc.
2. **Swimmer:** tries to swim back up through the air, very seriously, and sinks anyway.
3. **The pause:** hangs in the air for 0.3 s, looks down, waves once, then drops.
4. **Balloon:** shrinks while zipping about in a squiggle, like a balloon let go.
5. **Statue:** freezes in a proud hero pose and tips over stiffly, turning slowly as it falls.
6. **Flapper:** flaps both arms as fast as it can, rises one stud, runs out of puff, drops.

At the fall-out line the character pops into a puff of confetti in their own avatar colour and a small "poof" card. No body is left anywhere.

| Layer | What |
| --- | --- |
| Core | White pop at the fall-out line. |
| Body | The fall animation, then the poof card. |
| Edge | Dark outline on the poof card. |
| Particles | 16 to 20 confetti bits. For the griefer: a "+1" that flies to the grief counter. |
| Dust | A small ring where the victim left the tile. |
| Light | None. |
| Screen | Griefer: Bump and a 4 degree push-in toward the victim for 0.15 s. Victim: camera holds above them and looks down for 0.6 s, then cuts to the respawn. A 0.1 s Alert-coloured border at 30% on the victim's screen only. |
| Sound | The grief sting (C): an original comedy sound from a pool of five, plus a falling whistle for the victim. |

**Camera:** the griefer never loses control of their camera or character. They are still in a fight.

**Kill feed:** the line slides in with the item's rarity shape in front. Your own lines use the highlight style. Lines come from `src/shared/Lines.luau`. Self-falls print a self-fall joke.

**Multi-grief:** two or more griefs by one player within a short window show a banner (DOUBLE GRIEF, TRIPLE GRIEF, MEGA GRIEF, GRIEF GOBLIN) just under the round timer, not in the screen centre, for 0.9 s. Each step up plays the sting one note higher.

**Last life:** when a player drops to one life, their hearts pulse once and a short two-note warning plays for them only.

### A9. Coin tile pickup
Coin tiles are marked by a coin shape on the tile, not by colour alone. They break faster than normal tiles.

| Layer | What |
| --- | --- |
| Core | White sparkle on the coin, 2 frames. |
| Body | The coin flips up 3 studs, spins, shrinks into the player. |
| Edge | Dark outline on the coin. |
| Particles | 5 small coins in an arc that fly to the coin counter. |
| Dust | None of its own. The tile's break (A2, faster) follows at once. |
| Light | Tiny warm point light, 0.1 s. |
| Screen | "+coins" number by the counter. No shake. |
| Sound | Bright two-note "ka-ching" made from a spoon on a glass, pitch up a little for each coin tile taken in a row. |

### A10. Ghost actions
Ghosts are pale, see-through, round and friendly, with a small sheet-like wobble. Never skulls, never dark.

| Layer | Ghost push | Ghost tile shake |
| --- | --- | --- |
| Core | Small white puff at the hands. | White crack flash on the tile. |
| Body | A see-through hand-shaped gust, 2 studs. | The tile shakes hard for the 1.5 s warning **(core)**, then breaks as A2. |
| Edge | Pale blue rim on the gust. | Pale ghost outline round the tile for the whole warning. |
| Particles | 4 wisps. | 3 wisps rising per second during the warning. |
| Dust | None. | The A2 puff on the break. |
| Light | None. | None. |
| Screen | Target: Tap. | Player on the tile: a small "!" above their head. |
| Sound | A soft breathy "fwoo". | A wobbling "ooOOoo" that rises over the 1.5 s, then the tile drop. |

A ghost grief gets the grief moment (A8) with a coin burst instead of "+1".

### A11. The rising goo
Starts 75 s into the round, rises 1 stud per second **(core)**. It is the round's clock, so it must be visible from anywhere.

| Layer | What |
| --- | --- |
| Core | A bright line along the top edge of the goo. |
| Body | One big flat surface in the arena theme's goo colour, with slow, fat waves. One mesh, scrolling texture. Not see-through. |
| Edge | A darker band just under the bright line, so the level reads against any tile. |
| Particles | Fat bubbles that swell and pop, 40 at most over the whole surface. |
| Dust | A small splash ring where a tile or player goes in. |
| Light | The underside of the layer above the goo is tinted a little by the goo colour. Done with colour, not with real lights. |
| Screen | When the goo starts: a 1.0 s banner under the timer ("GOO!") and the timer changes to the Alert style. When the goo is within one layer of you: a thin goo border along the bottom of the screen. |
| Sound | A low-mid "glorp" loop that gets a little louder as it gets close. A horn-like "bwaaap" when it starts. A "bloop" for each thing it swallows. |

A player who touches it falls as normal (A8) with a goo-coloured poof.

### A12. Round win
| Layer | What |
| --- | --- |
| Core | A white sparkle ring round the winner. |
| Body | A big sticker-style "WINNER" card with the winner's avatar (their name is shown in game; hidden in recordings). The winner plays a random silly dance. |
| Edge | Thick dark outline on the card. |
| Particles | Up to 150 confetti bits on your own screen only, in the arena palette, falling for 2 s. Big pieces first, small ones after. |
| Dust | None. |
| Light | A soft spotlight cone on the winner (one light). |
| Screen | The camera of every player swings to the winner over 0.4 s and holds for 2.5 s. The remaining tiles under other players do not matter any more, so nobody loses control mid-fight. Points fly to the counters. |
| Sound | A short 2 s fanfare played on silly instruments (kazoo, toy piano, hand claps), ending on a boing. |

Losers see the same thing. No "you lost" screen.

---

## B. The spin opening sequence

The server has already decided the rarity. The client only plays it. The capsule always starts plain grey.

**The colour climb.** During the wobble, light leaks out of the capsule and steps up through the rarity colours until it reaches the real result: grey, then blue, then purple, then gold, then pink. Each step has a note one step higher. The viewer watches to see where it stops. That is the clip moment.

**Rule against teasing:** the light never shows a colour above the real result. A Common never flickers gold. Near-miss tricks are not used on children.

Times are seconds from the start. "Hold" is the freeze on the slam.

| Beat | Common | Rare | Epic | Legendary | Mythic |
| --- | --- | --- | --- | --- | --- |
| **Total length** | **1.2** | **1.8** | **2.6** | **3.8** | **5.5** |
| 1. Wobble | 0.00 to 0.35. 2 shakes, 6 degrees. | 0.00 to 0.60. 3 shakes, getting faster. Blue at 0.40. | 0.00 to 1.00. 5 shakes. Blue 0.40, purple 0.80. | 0.00 to 1.60. Shakes, then small hops. Blue 0.40, purple 0.80, gold 1.30. | 0.00 to 2.20. As Legendary to 1.80, then it goes completely still and silent for 0.40 with the screen 30% darker. |
| 2. Squash | 0.35 to 0.45. To 70% height. | 0.60 to 0.72. To 65%. | 1.00 to 1.15. To 60%. | 1.60 to 1.80. To 55%. | 2.20 to 2.50. To 45%. Pink light through the cracks. |
| 3. Stretch | 0.45 to 0.57. To 130%. | 0.72 to 0.87. To 140%. | 1.15 to 1.35. To 150%, a small hop. | 1.80 to 2.05. To 170%, leaves the ground. | 2.50 to 2.80. To 200%, lifts off and spins once. |
| 4. Slam | 0.57 to 0.65. Lid pops. Hold 2 frames. No shake. | 0.87 to 0.97. Hold 3 frames. Tap shake. | 1.35 to 1.47. Hold 4 frames. Bump. | 2.05 to 2.20. Hold 5 frames. Thump. The UI panels bounce. | 2.80 to 3.00. Hold 6 frames. Thump. One tint, pink-white, 40%, 0.1 s. |
| 5. Light | 0.65 to 0.95. Soft glow, no rays. | 0.97 to 1.50. 4 slow rays. | 1.47 to 2.30. 6 rays. | 2.20 to 3.40. 8 rays and a light pillar. Background 30% darker. | 3.00 to 4.80. 12 rays, pillar, the crown shape forms out of light. Screen tinted pink 15%. |
| 6. Shockwave | 1 ring at 0.65, 1.5 capsule widths. | 1 ring at 0.97, 2.5 widths. | 2 rings at 1.47 and 1.60. | 2 rings and a ground ring at 2.20. | 3 rings at 3.00, 3.15, 3.30. The last crosses the whole screen and the UI wobbles as it passes. |
| 7. Big particles | 3 circles, pop at 1.0. | 5 diamonds. | 7 triangles. | 9 stars, each with a short trail. | 12 crowns that shoot out, hang, and pop like bubbles. |
| 8. Small particles | 8 motes, gone by 1.4. | 14 motes, gone by 2.2. | 20 motes, gone by 3.2. | 28 motes, gone by 4.5. | 40 motes rising until the pick is made. |
| Title card | None. The rarity badge appears. | Badge with a small bounce. | "EPIC" card, 0.6 s. | "LEGENDARY" card with the star, 2.4 to 3.4. | "MYTHIC" card with the crown, 3.3 to 4.8. |
| 9. Cards land | 1.2, all three together. | 1.8, together. | 2.6, 0.08 apart. | 3.8, 0.12 apart, each with a small slam. | 5.5, 0.15 apart, each with a slam and a ring. |

Notes:
- All particles are in the rarity colour and are the rarity's own shape.
- The Mythic sequence has one full-screen tint in 5.5 s and never more than 2 light pulses per second. It passes the flash limit with room to spare.
- When someone rolls a Mythic, the other players in the server get a small banner in the kill feed. No sound for them.
- **Skip:** a tap jumps straight to the slam. The result colour and shape are always shown.
- **Reduced effects:** no shake, no tint, no darkening, no hold. The colour climb is kept as a simple fade through the colours, and every rarity finishes within 1.5 s.
- The spin screen is local, so its particles are outside the in-round budget in D.
- **Pick timer:** see open decisions. The pick timer should start when the cards land, not when the spin starts. Otherwise a Mythic leaves 2.5 s to choose.

---

## C. Sound list

### Rules
- **All sounds are original:** recorded by us, synthesized, or generated and then edited. Nothing lifted from videos, memes, TV, songs or other games, even if "everyone uses it". Every file is listed in `ASSETS.md` with its source, and generated sounds are marked as such.
- **Four layers each:** anticipation (the lead-in), transient (the first 30 ms that makes it hit), body (the character), tail (how it dies away).
- **3 to 5 variations** of anything that repeats, plus a small random pitch shift (about 5% either way) in the engine.
- **Phone speakers:** a phone plays almost nothing below about 200 Hz. So every sound must work with the low end cut off. The punch comes from the transient and from a "knock" around 200 to 400 Hz, never from sub-bass. Most of the energy sits between 500 Hz and 4 kHz. Tame anything piercing above 6 kHz: these are children's ears. Final check is on a real phone at half volume with a round's worth of other sounds playing.
- **Timing:** the transient sits exactly on the visual impact frame. The anticipation ends there. During hit-stop the sound ducks, then releases.
- **Voices:** 12 sounds at once on a phone, at most. Priority: things done to you, things you did, telegraphs near you, everything else. Tile steps by other players are capped at 4 at once and fade with distance.

### Events

| Event | Anticipation | Transient | Body | Tail | Variations | Record or synthesize | Why it survives a phone |
| --- | --- | --- | --- | --- | --- | --- | --- |
| UI tap | none | soft pop | short sticker "thup" | none | 3 | Peel a sticker off a sheet; finger pop on the cheek | Very short, all mid-range |
| Spin: wobble | none | rattle tick | plastic capsule rattling, faster each shake | none | 3 | Shake a plastic tub with a few buttons or beads in it | Rattle is mid and high-mid |
| Spin: colour step | none | bell tick | one rising note per step, toy piano or glass | short ring | 1 set of 4 notes | Tap glasses filled to different levels | Pitched and clear |
| Spin: squash and stretch | none | rubber creak | balloon rub, pitch down then up | none | 3 | Rub a balloon; stretch a rubber glove | Squeaks sit around 1 to 3 kHz |
| Spin: slam | 0.1 s gap of silence | lid crack | hollow "thock" plus a pop | bright shimmer, longer with rarity (0.3 s to 2 s) | 1 per rarity | Slam a plastic lid; party popper; shimmer from a small bell tree or keys | The crack and shimmer carry it; no boom needed |
| Mythic reveal extra | 0.4 s silence, then an inhale | as slam | a silly choir "aaah" sung by us, pitched up | long shimmer and a kazoo flourish | 1 | Our own voices; kazoo | Voices and kazoo are pure mid-range |
| Cards land | tiny whoosh | card slap | paper thud | none | 3 | Slap a playing card on a table | Short and dry |
| Item ready (cooldown over) | none | click | two-note up "bip-bip" | none | 1 | Synth or toy xylophone | Pitched, quiet |
| Throw | none | cloth flick | whoosh | fades with distance | 4 | Swing a slipper or a rolled towel past the mic | Whoosh filtered to the mids |
| Projectile hit | the throw whoosh ends | wet slap | rubber "bonk" | small boing | 5 | Slap a slipper on a cushion; knock a plastic bottle; ruler twang on a desk for the boing | Slap and bonk are 400 Hz to 3 kHz |
| Hook pull (Yoink Hook) | rope creak | snap | zip-line "vwip" | victim's surprised "whoa" squeak (toy, not voice) | 3 | Pull a zip fast; twang a rubber band | High-mid zip |
| Tile crack (step) | none | tick | dry cracker snap | none | 5 | Snap crackers or dry pasta | Tiny and crisp |
| Tile wobble | none | none | creak rising in pitch over 0.7 s | none | 3 | Bend a plastic ruler; creaky chair | Mid creak |
| Tile drop | none | "pok" | hollow pop | short falling whistle, very quiet | 5 | Finger pop from a bottle neck; pull a cork | Pops are mid-range |
| Tile break (item) | item's own lead-in | crunch | chunky crumble | debris patter | 5 | Crush a cereal box and biscuits; drop wooden blocks | Crunch is broadband, loses nothing important |
| Bonk Hammer | swing whoosh | squeaky toy hit | hollow bonk | squeak release | 4 | A squeaky toy hammer; knock on a plastic bucket | Squeak carries it |
| Drill | wind-up whirr | bite | buzzing drill, cartoon pitch | spin-down | 3 | An electric toothbrush against a cup, pitched | Buzz in the mids |
| Trap placed and armed | none | click | soft plop | tiny blink "ding" at 0.8 s | 3 | Drop a wet sponge; click a pen | Short |
| Trap trigger (peel) | none | squeak | slippery slide | slide whistle down as they travel | 4 | Wet finger on glass; a real slide whistle | Slide whistle is the most phone-proof sound there is |
| Debuff applied (shared) | none | blip | downward two-note "bwa-wa" | none | 3 | Kazoo or mouth trumpet | Mid-range, pitched |
| Stun | none | bonk | circling twinkle loop | fades | 2 loops | Toy glockenspiel run, looped | Bright but soft |
| Slow | none | squelch | low-mid sticky stretch loop | none | 2 loops | Pull tape off slowly; stir thick paste | Squelch has enough mids |
| Blind | none | splat | muffled wobble loop (other sounds stay clear) | pop when it ends | 2 | Throw a wet cloth on a table | Splat is broadband |
| Invert | none | record-scratch-like flip made with a zip | warbly wobble | none | 3 | Zip pulled back and forth; wobble a saw or ruler | Mid warble |
| Freeze | none | click | soft looping tick, like something waiting | "ding" when it ends | 2 | Clock tick, pitched; spoon on glass | Ticks cut through |
| Wind-up charge | rising tone over the delay, lands on the impact | none | none | none | 1 per delay length | Slide whistle up, or a balloon being blown up | Rising pitch reads on any speaker |
| Big impact (stomp, glove, slipper, hand) | the charge | hard clap | big cartoon "whomp" with a 250 Hz knock | rattle and a late boing | 4 | Clap two books together; hit a mattress; stomp on a cardboard box | The knock replaces sub-bass |
| Delete Key | key press click-down | loud key "clack" | tiles "zip" away in a ripple | a small "ta-da" | 2 | A real keyboard key, close to the mic | Clicks are all transient |
| Goose footsteps | none | flap | wet flipper slap, alternating | none | 6 | Slap rubber gloves or flip-flops on a floor | Slaps are mid |
| Goose honk | 0.3 s inhale | honk start | a big daft honk | wobble down | 4 | Our own voice through a cardboard tube, or a duck call, pitched | Honks are strongest around 500 Hz to 2 kHz |
| Grief sting (the meme sound) | hit-stop silence | pop | one of five original comedy sounds: a kazoo "wah-wah", a rubber chicken-style squeak from a dog toy, a mouth "bwomp", a tiny choir "ooooh", a boing with a hiccup | short | 5 | Kazoo; dog toy; our mouths and voices; ruler twang | All voice-range sounds |
| Fall (victim hears) | none | none | slide whistle falling | soft "poof" at the bottom | 4 | Slide whistle; puff into the mic through cloth | Mid-range |
| Multi-grief stinger | none | clap | the grief sting, one note higher per step | short cheer made of 3 of our voices | 4 steps | Voices; hand claps | Voices |
| Last-life warning | none | none | two soft notes, down then up | none | 1 | Toy xylophone | Pitched, quiet |
| Respawn | short rising whoosh | pop | boing | none | 3 | Cork pop; ruler twang | Mid |
| Coin tile | none | glass ting | two-note "ka-ching" | short sparkle | 3, pitch rises on a streak | Spoon on a glass; shake a small tin of coins | Bright but short |
| Pickup grabbed | none | pop | upward "bloop" | none | 3 | Straw in water; mouth pop | Mid |
| Ghost push | none | none | breathy "fwoo" | none | 3 | Blow across a bottle top | Airy mids |
| Ghost tile shake | none | none | wobbling "ooOOoo" rising over 1.5 s | hands over to the tile drop | 3 | Our voice through a tube; a swanee whistle | Voice-range |
| Goo starts | none | none | one silly horn "bwaaap" | none | 1 | Blow a raspberry through a tube; a party horn | Raspy mids. Not an alarm. |
| Goo loop | none | none | "glorp" bubbling loop, louder when near | none | 2 loops | Blow bubbles in thick liquid through a straw | Keep the bubbles' pop (mids), drop the rumble |
| Goo swallows something | none | plop | "bloop" | none | 4 | Drop things in a bowl of water | Short |
| Round countdown | none | tick | 3 woodblock ticks, then a higher "GO" note | none | 1 | Woodblock or two spoons | Dry and clear |
| Round win | drum roll on knees, 0.4 s | cymbal-like crash made from keys | 2 s fanfare: kazoo, toy piano, claps | ends on a boing | 3 fanfares | Kazoo; toy piano; our hands | Kazoo and claps play well on anything |

Loudness order in the mix, loudest first: telegraphs near you and things done to you; your own griefs; the grief sting; other players' hits; tiles; ambience. Music, if any, sits under all of it and ducks during the grief moment and the spin slam.

---

## D. Budgets for 25 players on a phone

All proposed. They are met when the game holds 60 fps on a real mid-range phone with 25 players and effects on. If it does not, cut in this order: dust, small particles, lights, big particles. Never cut telegraphs.

### Caps for the whole screen

| Thing | Normal | Reduced effects |
| --- | --- | --- |
| Live particles on screen | 600, short peaks to 900 | 200 |
| Active particle emitters | 40 | 15 |
| Dynamic lights at once | 6, no shadows, each alive 0.3 s or less | 0 |
| Trails and beams | 12 | 4 |
| Tiles animating their fall at once | 30. Beyond that, tiles vanish with a ring only. | 12 |
| Sounds at once | 12 | 12 |
| Full-screen tints | 1 per second at most | 0 |

### Caps per effect

| Effect | Particles (normal) | Light | Notes |
| --- | --- | --- | --- |
| Projectile in flight | trail only, 15 per second | 0 | |
| Projectile hit | 12 | 1 | |
| Tile break, step | 4 crumbs + 6 shards | 0 | Others' step breaks beyond 80 studs: no particles. |
| Tile break, item | 10 per tile, **40 per item use** | 1 per use | Delete Key breaks up to 37 tiles: particles come from 8 of them plus one shared ring. |
| Trap trigger | 10 | 1 | |
| Debuff mark | 2 per second while it lasts | 0 | |
| Big wind-up | 20 on landing + 10 after | 1 | |
| Goose | 2 per second + 10 per honk | 0 (ground glow is a flat decal) | |
| Grief moment | 20 | 0 | |
| Coin tile | 5 | 1 small | |
| Ghost actions | 4 | 0 | |
| Goo | 40 over the whole surface | 0 | One mesh, one scrolling texture. |
| Round win | 150, local only | 1 | Runs when the fight is over, so it has the budget to itself. |

### Other rules
- Every effect runs on the client. The server sends "this happened here", in batches for tiles.
- Distance: beyond 80 studs an effect is core and ring only. Beyond 120 studs, nothing but the tile disappearing. The largest arena is 168 studs wide, so this matters.
- No physics debris. Shards are particles or tweened parts with collisions off.
- Emitters and effect parts are pooled and reused, not created and destroyed.
- Textures for particles: one small shared sheet (the six rarity shapes, a puff, a shard, a star-pop).
- Goo and ghosts are the only large see-through or soft things. Do not stack other transparent layers over them.
- Measure with 25 clients' worth of activity (bots count), on a real phone. The Studio emulator shows layout, not frame rate.

### What the reduced-effects setting switches off

Off:
- All screen shake, and the hit-stop hold.
- All full-screen tints, vignettes and background darkening.
- All dynamic lights.
- Dust layers on everything.
- Small particles (motes, crumbs, wisps, feathers while walking, confetti after the first burst).
- Trails on projectiles (the projectile itself is still visible).
- The tile wobble animation: the tile shows its cracks and a darker rim, then drops.
- UI wobble, idle bobbing and screen pops (they become quick fades).
- The camera push-in on a grief and the UI bounce on the spin slam.
- The long spin sequences: every rarity finishes within 1.5 s.
- Goo bubbles above 10.

Halved:
- Big particles on every effect.
- Round-win confetti (to 60).

Always kept, in both settings:
- Every telegraph: ground rings, the Orbital Slipper's shadow, the goose's inhale, the ghost tile warning, crack lines.
- Core, body and edge layers of every effect.
- Debuff marks above heads, and the blind overlay's clear window at your feet.
- The goo's bright top line.
- Rarity colour with its shape.
- All sounds. (Sound has its own volume sliders.)

---

## E. Three arena themes for the same hex arena

All three use the same generator and the same rules, so players never have to relearn the floor: **breakable tiles are light, permanent tiles are dark with a raised rim, coin tiles carry a coin shape.** Only the dressing changes. None of them uses anything from another game or show.

| | 1. Snack Stack | 2. Bath Time | 3. Blanket Fort |
| --- | --- | --- | --- |
| The idea | A giant kitchen counter. The arena is a tower of snacks. | A giant bathtub. The arena floats in the bubbles. | A bedroom floor at night. The arena is a fort built from toys. |
| Mood in three words | Sunny, crunchy, cheeky | Squeaky, splashy, fresh | Cosy, crafty, glowing |
| Palette | Toast `#E9B872`, Cream `#FFF1D6`, Mint `#9EE0C5`, Cocoa `#4A3228` | Tub white `#F4FBFF`, Aqua `#6FD3E8`, Sunny `#FFD84A`, Deep tile `#24406B` | Night `#2A2F5B`, Cardboard `#C89B6A`, Mat teal `#3FB8A9`, Ink `#1D1F3A` |
| Accent | Cheese orange `#FFA51F` | Coral `#FF7A66` | Fairy-light yellow `#FFE9A8` |
| Signature landmark | A leaning tower of stacked pancakes taller than the arena, with a wobbling pat of butter on top. Visible from every layer. | An enormous rubber duck with a sleepy face, bobbing at the end of the tub, under a tap that drips now and then. | A cardboard rocket as tall as the arena, covered in crayon drawings, wrapped in a string of fairy lights. |
| Breakable tiles | Cream crackers: pale, with dotted holes. They snap and crumble. | Bars of pale soap. They slip out with a squeak and a few bubbles. | Foam play-mat pieces in pale mixed colours. They pop out with a soft "fwip". |
| Permanent tiles | Dark chocolate biscuits with a thick raised edge. | Dark blue ceramic tiles with a shiny metal rim, like a drain cover. | Thick hardback books lying flat: dark covers, pale page edges as the rim. |
| The goo | Melted cheese, rising slowly with fat bubbles. | Bubble bath foam: a solid white layer with a pale pink shine. | Spilled glitter glue, deep teal with slow sparkles. |
| Light | Bright midday from a window. Strong, simple shadows. | Soft white bathroom light, a little haze. | Night, lit by the fairy lights and a warm bedside lamp. |
| Cost and risk | Lowest. Solid colours, strong contrast. | Medium. Water and foam must be faked as solid surfaces; real transparency is too heavy for phones. | Highest. A night scene on a phone screen in daylight is hard to read; effects and lights do more work. |

**Recommendation: build Snack Stack first.**
- It is the easiest to read. Light crackers against dark chocolate biscuits is the strongest "safe tile" contrast of the three, and it matches what the item cards already say ("stand on a dark permanent tile").
- It is the cheapest to run: daylight, flat colours, no transparent surfaces.
- It fits the items players meet first (Banana Peel, and later Ice Cream Floor) and gives the brightest thumbnails.
- Cheese goo in orange is easy to see from every layer and is not used for anything in the UI.

Then Bath Time (the rubber duck is a strong second landmark and the squeaky sounds are funny). Blanket Fort last, once the effects are known to hold frame rate, because it leans on them most.

One thing to check when the art starts: the arena palette must not sit too close to a rarity colour where they meet. Snack Stack's toast and cheese are near Legendary gold. Keep the arena tones less saturated than the rarity colours, and rely on the rarity shapes, which is why they exist.


## Arena and lobby as built (map pass)

Built by script from plain parts: `src/server/ArenaTheme.luau` (tiles, coins, goo, backdrop, lighting), `src/server/Lobby.luau` (lobby), colours in `Config.Theme`. Nothing has run in Studio yet; the checks are listed at the end.

**Brief.** A sunny kitchen counter. Mood: sunny, crunchy, cheeky. Purpose: read the floor in one look, always know which layer and which way you face.

**What the floor says**

| Thing | Look | Why |
| --- | --- | --- |
| Layer 1 to 4 | cream `#FFF1D6`, mint `#9EE0C5`, blueberry `#C4B5F0`, strawberry `#F7A8B8`, lightest on top | a hole always shows a different colour than the floor you stand on; all are pale and cool so the yellow crack, the orange wobble and the green goo never look like a tile |
| Permanent tile | dark chocolate `#4A3228`, twice as thick, a raised cream ring on top | colour, thickness and a mark: never colour alone |
| Coin tile | a gold plate on the tile under the floating coin; plate and coin go together when collected | readable from above, where the coin itself is seen edge-on |
| Break states | unchanged: `Config.Colors.TileCrack`, then `TileWobble` | the client effects watch these colours |
| Goo | a round, solid block of lime jelly that stands on the counter: darker side, bright lip a little wider than the body | the level reads from every layer; not see-through (cheaper, and holes stay readable) |

**Orientation: one landmark per side**, all 150 studs past the largest rim, none collides, none casts a shadow.

| Side | Landmark |
| --- | --- |
| West | leaning pancake tower with syrup and a pat of butter (the signature, about 45 studs higher than the top layer) |
| North | a glass of milk with a bent pink straw |
| South | a wedge of cheese with a flag on a stick |
| East | the lobby on its cake stand, with a tall board showing the cracked-hex mark |

Under everything lies the counter (toast), with a cream plate and mint rim under the arena.

**Lobby.** Paper floor with an ink outline, 48 × 48 studs (room for 25). Players spawn in the middle on the cracked-hex mark, facing west: a slime arrow on the floor, then a gate ("NEXT ROUND THIS WAY") high enough to look under, then the arena, then the pancake tower straight behind it. Invisible walls 16 studs high on all four sides (the jump is 7.2); ink kerbs with a slime stripe show them, and the arena side only has a low kerb so the view stays open.

**Light.** Midday, bright ambient, light cream haze, a small colour grade. No bloom, no sun rays, no depth of field. Tiles and dressing cast no shadows; characters do, which shows where a jump lands.

**Part counts** (tiles of the main arena; before = greybox)

| Participants | Tiles | Parts before | Parts now | Collidable before | Collidable now | With round tiles |
| --- | --- | --- | --- | --- | --- | --- |
| Starter round | 74 | 227 | 238 | 222 | 74 | 90 |
| 12 | 381 | 1,162 | 1,229 | 1,143 | 381 | 467 |
| 13 to 16 | 507 | 1,546 | 1,631 | 1,521 | 507 | 617 |
| 17 to 19 | 868 | 2,645 | 2,812 | 2,604 | 868 | 1,076 |
| 20 to 22 | 1,084 | 3,304 | 3,500 | 3,252 | 1,084 | 1,332 |
| 23 to 25 | 1,324 | 4,035 | 4,284 | 3,972 | 1,324 | 1,636 |

- A hexagon cannot be made from fewer than three plain parts, so a tile is still three: one collidable disc (the hexagon's inner circle) and two visual slabs with collision, touch and raycast switched off. Collidable parts fall by two thirds. The part total rises about 6% because permanent tiles get a ring (2 parts) and coin tiles a plate (1 part).
- `Config.Theme.VisualSlabs = 0` makes every tile one round disc (last column). Same collision, same rules, but the floor is round crackers with small gaps instead of hexagons. Use it only if a phone test fails.
- Backdrop: 25 parts, built once per server. Lobby: about 50 parts. Goo: 2 parts.
- The arena is still built in one go when a round starts; spreading it over frames would change `Match` and was left alone.

**Player flow check (on paper, from the numbers)**

| Question | Result |
| --- | --- |
| Sight lines from spawn tiles | Top layer is cream; the default camera sits 12 to 15 studs behind and above the player and nothing but tiles is within 30 studs of the rim, so no dressing can cover a player or a hole. The lobby is the closest object: 30 studs past the largest rim and 15 above the top layer. |
| Landmark visibility | West, north and south landmarks stand on the counter and reach above the top layer, so they are visible from every layer including the bottom one. The east board sits above the lobby. |
| Where players pile up | Arena: the permanent islands (by design) and the centre. Lobby: the front kerb under the gate, because that is where the view is. The floor is wide enough for all 25 to stand along it. |
| Fall readability | Each layer has its own colour, 20 studs apart; the goo is solid green with a bright lip; a character's shadow lands on the tile below it. |
| From the lobby spawn | Weak point: the lobby floor edge hides the near half of the arena from the spawn point. The far half, the gate and the pancake tower are visible; the whole arena shows from the kerb. |

**Known compromises**
- The goo is lime jelly, not melted cheese: cheese orange sits too close to the orange wobble warning and to the Alert colour, and the client's grief effects already use `Config.Colors.Hazard`.
- Collision is up to 0.6 studs short of the visible tile at its six corners, and two of the six edges bulge by under 0.3 studs.
- Layers are told apart by colour and lightness only. A player who cannot tell mint from strawberry still has the lightness order, but there is no shape cue per layer yet.

**To check in Studio**
1. Walk off a corner of a tile next to a hole: does the 0.6-stud short collision feel fair? Does standing where three tiles meet hold?
2. Measure jumps again with `GW_Measure` (flat-to-flat distances are unchanged).
3. Do new characters face west at the lobby spawn? If not, turn the spawn in `Lobby.build`.
4. Lighting technology cannot be set by script: choose ShadowMap, or Voxel if phones struggle. Check that haze does not wash out the landmarks (`Atmosphere.Density` in `ArenaTheme.lighting`).
5. Flicker where the disc and slabs of a tile share a top face (same colour, should be invisible), and on the lobby mark's stacked layers.
6. Which end of the cheese wedge is the tall one, straw and butter angles, text on the gate beam.
7. Frame rate and memory with the 25-player arena on a low-end phone profile; if it fails, try `VisualSlabs = 0`.
8. Zoom the phone camera all the way out on the east rim: does the lobby get in the way?

---

## Open decisions for the owner

1. **Pick timer and the spin.** The pick timer is 8 s. A Mythic opening is 5.5 s. Proposal: the 8 s start when the cards land. The longest case is then 13.5 s, inside the 15 s intermission. Approve, or shorten the Mythic sequence?
2. **Server banner for a Mythic.** Other players see a small line when someone rolls a Mythic. Nice for excitement, but it shows a username. Keep it?
3. **Fall animations.** Random for now. Later they could be something players collect and choose. That would be a new system and is not in this phase.
4. **Who records the sounds.** Most of the list can be recorded at home with a phone and the objects named. Generated sounds are possible for the gaps and would be labelled in `ASSETS.md`. This is still the open question from the phase file.
5. **Music.** Not specified anywhere yet. The mix above leaves room for it but does not need it.
6. **Arena 1 theme.** Snack Stack is recommended. Confirm before the art pass starts.

---

## Effects as built

What the client code draws today, from parts, default particles, beams, lights and tweens (no assets yet). Nothing here has run in Studio. Code: `src/client/Fx.client.luau` and the `Fx*.luau` modules next to it. Budget numbers are per effect; the whole-screen caps of section D are enforced in `FxKit.luau`.

| Moment | Anticipation | Impact | Follow-through | Budget (normal) |
| --- | --- | --- | --- | --- |
| Item use, any item | Closing ring on the user for the wind-up; the prop puffs up over the user's head | White core at the hands, rarity emblem above the user, colour pulse, floor ring, sparks along the aim, shape debris, light, Tap for the user | Dust | 12 to 22 sparks, 6 dust, 2 to 7 debris parts, 1 light |
| Legendary, Mythic, Divine use | Same, plus the telegraph of its kind | Light column (40 to 80 studs), double ring, more debris; Mythic and Divine one 25% tint for 0.1 s within 60 studs; Divine adds a dark heart, a gold column, gold rays and dark shards; Bump | Motes drifting up | + 12 motes, + up to 13 parts, 1 tint |
| Thrown item (A1) | The prop flies, spinning, with a white core and a trail; rope for the hook, ray for fast items | White pop, rarity emblem card, ring at the victim's feet, sparks away from the thrower, debris, light; Bump victim, Tap thrower. A miss: small puff only | Dust at the feet; debuff mark pop | 10 sparks, 5 dust, 3 to 8 debris, 1 light, 1 trail |
| Blast or breaker with a wind-up (A6) | Dark rim, area in the rarity colour, white fill that meets the rim on the beat, centre dot, 4 to 8 countdown markers in the rarity shape, outline on lower layers, "!" on your own head if you are inside; slam items fall in on the beat | White ground flash (2 frames), the prop squashes and springs, ring, sparks, debris, dust, light, Thump within 40 studs, one tint for Mythic and Divine | Motes, debuff mark pop, prop bounces away | 12 to 22 sparks, 10 dust, 8 motes, 4 to 9 debris, 1 light |
| Line breaker (drills, zips) | A strip exactly over the tiles, filling from the user outward, one marker per tile | Tiles pop 0.04 s apart down the line, each with core and ring; sparks on every second tile | Dust | 6 sparks per second tile, 1 light |
| Ring breaker (Fat Stomp, Donut Hole) | As a blast, with a paper-coloured safe middle | As a blast | As a blast | As a blast |
| Cone items | Two dark-rimmed edges and a bar that sweeps to full reach over the wind-up; markers at the far corners; "!" if you are in it | The prop punches forward, core, sparks along the aim, debris, light, Tap or Thump | Dust, debuff mark pop | 12 to 22 sparks, 8 dust, 1 light |
| Global items | Column on the user, a faint disc over the layer; on every other player: the debuff's mark over their own head and a ring closing on their own feet | Ring from the user; on you: ring, border, Bump | Mark stays (below) | 0 particles before the hit |
| Sigma Mode | — | Use moment | A rimmed ring follows the giant for 6 s and pops when it ends | 2 parts |
| Trap placed and armed (A4) | 0.8 to 1.5 s: the trap is see-through and hops, its trigger ring grows to full size | "Ding": white pop and ring when armed | Bobs; rarity badge above it; ring stays | 3 fixed parts per trap |
| Trap trigger (A4) | The armed ring | White pop, the prop stretches and flips into the air, ring, sparks, rarity debris plus 3 bits in the trap's own colour, light, Bump for the victim | Dust | 8 sparks, 6 dust, 1 light |
| Roaming things (A7) | Arrive squashed with a ring and emblem; a rimmed zone follows them for their whole life | (the hit is the knock or debuff on the victim) | Pop into a puff when they leave | 2 fixed parts, 2 particles a second |
| Tile crack and step break (A2) | Server colour, white face flash, 4 crumbs, wobble that speeds up and sinks 0.2 studs | A stand-in tile drops 8 studs and fades in 0.3 s, 6 shards, puff ring | — | 4 crumbs + 6 shards; 30 falling at once; 12 wobbling |
| Tile break by an item (A3) | The item's telegraph | The stand-in jumps, then drops; ring and one debris piece in the item's rarity colour; Tap within 40 studs, Bump if it was under you | Dust | Particles from 8 tiles per 0.25 s at most |
| Knockback hit, your view | The attacker's telegraph | White core on the hit side, alert ring at your feet, streaks along the push, Bump (Thump for the biggest) | Skid dust | 8 sparks, 5 dust |
| Debuff start and end (A5) | — | A ring snaps shut round the head; the mark pops in and stays: three stars, snail, googly glasses, swapping arrows, wheel of dots, antenna | "All clear" ring and motes | 5 motes at each end, 1 board per debuff |
| Pickup spawn and collect | — | Spawn: pops in, ring, 16-stud light column. Collect: white pop, ring, sparks; the emblem over your head if it was you | Spins and bobs on a glow disc with its rarity badge | 8 motes, 8 sparks, 1 fixed part |
| Coin collect (A9) | Coins spin and bob | White sparkle, the coin flips up and shrinks, gold ring, 5 small coins, tiny light, "+5" for you | — | 6 parts, 1 light, no shake |
| Ghost push (A10) | — | White puff at the hands, see-through gust, pale ring, 4 wisps, Tap for the target | — | 4 motes |
| Ghost tile shake (A10) | Ghost outline on the tile for the 1.5 s, fill growing, wisps, "!" if you stand on it | The tile break | — | 9 motes |
| Fall and grief (A8) | — | White pop, outlined poof card, goo ring, 46-stud column, confetti in the faller's own colour, "bye" line | Small bits drift up. Griefer: Bump and "+1" rising from the spot. Victim: alert border | 10 sparks + 10 motes + 4 parts |
| Multi-grief | — | On the griefer, for everyone: column (taller per step), one ring per grief climbing the body, debris fountain, "x2" to "x5" card | Motes | 16 to 28 sparks, 4 to 10 parts, 1 light |
| Life lost, last life | — | Alert border on your screen | Last life: two alert rings at your feet after the respawn | 0 particles |
| Respawn protection | — | White pop, ring, outline on the character | A ring at the feet closes over the 2 s and pops when it ends | 10 motes, 1 highlight |
| Round win (A12) | — | Sparkle rings, white column, outline, "WINNER!" card, spotlight, every camera on the winner for 2.9 s | Confetti: 60 big, then 90 small, in one column above the winner | 150 particles (30 reduced), 1 light |
| Rising goo (A11) | — | Start: the top line flashes white, goo border | Solid goo, bright top line, dark band, bubbles; border pulses when it is within one layer of you | 12 bubbles a second (3 reduced) |

Rules that hold for all of them:
- **Reduced effects** switches off shake, tints, borders, lights, dust, small particles, trails, idle bobbing and the tile wobble, and halves big particles. Telegraphs, cores, rings, props, marks and emblems stay.
- **Quality steps:** reduced (the setting), low (Roblox graphics level 1 to 3, or under 40 fps for 3 s: particles and debris at 60%), normal. It steps back up after 10 s above 55 fps.
- **Distance:** beyond 80 studs core and ring only; beyond 120 studs nothing except telegraphs that can reach you.
- **Caps:** 110 pooled parts (decoration stops at 80 so telegraphs always get one), 40 pooled emitters (15 reduced), 600-particle bucket (200 reduced), 6 lights, 12 beams and trails, 40 boards, 60 fixed dressing parts, 6 character outlines.
- **Rarity shape as debris:** circle = ball, diamond = flat turned square, triangle = flat wedge, star = spinning bar, crown = pointed spike, sunburst = long thin ray. The exact shape is always on the emblem.

Not built, and why:
- The six fall animations, the winner's dance, the victim squash and the pose hold of hit-stop: they need animation assets or control of other players' characters.
- The victim's look-down camera on a fall, and the 4 degree push-in for the griefer (the kill feed's field-of-view punch stands in).
- Goose honk telegraph, goose footsteps, skid lines: the server sends no event for them.
- Lasting debuff marks on bots: bots have no replicated attributes, so a bot only shows the mark for 0.8 s at the hit.
- Hand-drawn particle shapes and the hex outline round a breaking tile: need the shared particle sheet and the hex mesh.
