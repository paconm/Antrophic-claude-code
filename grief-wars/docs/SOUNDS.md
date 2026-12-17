# GRIEF WARS: sounds

The game is silent today. Every id in `src/client/Sfx.luau` is 0 because Roblox only gives an asset id to audio that the owner uploads. This file is the cue map (what plays when, and how loud) and the owner's shopping list (what each sound should be and where to get it).

Plain facts first:

- **Nothing was downloaded, uploaded, generated or bought** for this pass. No audio file is in the repository.
- **Only original or CC0 sounds.** No meme songs, no sounds from videos, TV or other games, even popular ones.
- **AI-made sounds must be disclosed where a store asks for it.** The candidate links below are from SFXMint, whose library is AI-generated and released as CC0. If any of them ships, say so in the log at the bottom of this file and in any store form that asks about AI-generated content (Steam and itch.io do; check the current Roblox and app-store questionnaires when publishing). Sounds recorded at home need no disclosure.
- The candidates were chosen from titles, descriptions and measurements. **Nobody has listened to them yet.** The owner's ear decides.
- Tone: things pop, squeak, boing and puff. Nothing harsh, nothing scary, nothing that sounds like pain.

## 1. How the mix works

Four buses (SoundGroups), created by `Sfx.luau`:

| Bus | Volume | What is on it | Setting |
| --- | --- | --- | --- |
| UI | 0.70 | taps, menus, spin, capsules, garden screens | SOUND EFFECTS switch |
| Game | 1.00 | tiles, coins, griefs, debuffs, ghost, round | SOUND EFFECTS switch |
| Items | 0.85 | item use, projectiles, traps, telegraphs, goose | SOUND EFFECTS switch |
| Music | 0.40 | music loops (none needed for launch) | MUSIC switch |

- **Voices:** 12 sounds at once, whole game. Each cue also has its own limit (the "V" column); when a cue is at its limit the oldest copy is cut.
- **Priority (P):** 5 = done to you, and telegraphs. 4 = what you did. 3 = UI and stings. 2 = other players' hits. 1 = tiles and ambience. When all 12 voices are busy, a new sound takes the oldest voice of the lowest priority, and only if that is lower than its own (equal is allowed for 4 and 5).
- **Distance:** world sounds use tapered roll-off. Beyond 40 studs a sound loses one priority step. Beyond its "far" distance (tiles 80, most items 120, telegraphs 140 to 160) it is not started at all.
- **Pitch:** each play gets a small random pitch (the "Pitch" column, either way). Coins, the spin wobble and multi-griefs climb in pitch on fast repeats.
- **Ducking:** a cue can dip another bus while it plays (listed per cue). The dip takes 0.04 s and comes back over 0.2 s.
- **Repeats:** a second trigger of the same cue within 0.03 s is dropped (0.04 s for tiles), so a 37-tile break ripples instead of stacking.
- **Preload:** cues with an id are loaded in the background, most important first, six at a time.
- **Ids of 0** are skipped before any of this runs, so the silent game pays nothing.

## 2. Cue map

Columns: **Vol** before the bus volume. **P/V** priority and most copies at once. **Sync** is the offset from the visual beat in milliseconds; 0 means the first 30 ms of the file must be the hit, with no silence in front.

Layers follow the sound skill: **T** transient (the click that makes it hit), **B** body (the character), **S** sweetener or tail. Each cue is one pre-mixed file unless the table says a layer is its own cue; that keeps the voice count low on phones. The sub layer is left out because phone speakers do not play it.

### UI

| Cue | Moment | Layers | Length | Pitch | Vol | P/V | Ducks | Sync |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `ui_tap` | any button | T soft pop, B sticker "thup" | 0.08 s | 6% | 0.45 | 3/2 | none | 0, on press down |
| `ui_deny` | button that cannot be used, item on cooldown | T dull tap, B two low notes down | 0.2 s | 4% | 0.50 | 3/1 | none | 0 |
| `ui_pop` | a card, badge or prize pops in | T pop, S tiny ring | 0.15 s | 6% | 0.50 | 3/2 | none | 0, at the top of the scale-up |
| `toast` | a message slides in | T paper flick, B one soft note | 0.3 s | 4% | 0.50 | 3/1 | none | 0, as the slide starts |
| `item_ready` | cooldown over | T click, B two notes up | 0.25 s | 0 | 0.50 | 4/1 | none | 0, as the button lights |
| `menu_open` | a screen opens | B short paper whoosh up, S pop at the end | 0.25 s | 4% | 0.50 | 3/1 | none | 0; the pop lands as the panel settles (about 180) |
| `menu_close` | a screen closes | B the same whoosh, downward | 0.2 s | 4% | 0.45 | 3/1 | none | 0 |
| `tab_switch` | change tab | T paper tick | 0.08 s | 5% | 0.40 | 3/1 | none | 0 |
| `toggle_on`, `toggle_off` | a settings switch | T click, B one note up (on) or down (off) | 0.12 s | 0 | 0.45 | 3/1 | none | 0 |
| `error` | a request failed | T dull knock, B kazoo "uh-oh", two notes | 0.35 s | 0 | 0.55 | 4/1 | none | 0 |
| `purchase_ok` | a purchase went through | T glass ting, B two-note ka-ching, S sparkle | 1.2 s | 0 | 0.80 | 5/1 | Music to 40% for 1.2 s | 0, when the server confirms, never on the button press |
| `claim` | claim a reward, a bounty, a pass tier | T pop, B bright two notes up | 0.4 s | 4% | 0.65 | 4/2 | none | 0 |
| `rank_up` | rank or level up | B short toy-piano run up, S kazoo "ta-da" | 1.5 s | 0 | 0.80 | 4/1 | Music to 35% for 1.5 s | 0, with the badge pop |

### Spin and capsules

Beat times for the spin, in ms from the start (from `docs/EFFECTS_AND_SOUND.md`, part B):

| Beat | Cue | Common | Rare | Epic | Legendary | Mythic |
| --- | --- | --- | --- | --- | --- | --- |
| Wobble shakes | `spin_wobble` on each shake | 0 to 350 | 0 to 600 | 0 to 1000 | 0 to 1600 | 0 to 1800 |
| Colour steps | `spin_step_1..4` | none | 400 | 400, 800 | 400, 800, 1300 | 400, 800, 1300, 2200 |
| Silence | nothing plays; `mythic_inhale` at the end | none | none | none | none | 1800 to 2200, inhale at 2000 |
| Squash | `spin_squash` | 350 | 600 | 1000 | 1600 | 2200 |
| Stretch | `spin_stretch` | 450 | 720 | 1150 | 1800 | 2500 |
| Slam | `spin_slam` + `spin_sting_<Rarity>` | 570 | 870 | 1350 | 2050 | 2800 |
| Rings | `spin_ring` | 650 | 970 | 1470, 1600 | 2200 | 3000, 3150, 3300 |
| Sparkle | `spin_sparkle` | 650 | 970 | 1470 | 2200 | 3000 |
| Cards land | `card_land` per card | 1200 | 1800 | 2600, +80 each | 3800, +120 each | 5500, +150 each |

| Cue | Moment | Layers | Length | Pitch | Vol | P/V | Ducks | Sync |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `spin_wobble` | each capsule shake | T rattle tick, B plastic rattle | 0.15 s | 3%, and one semitone up per shake | 0.50 | 4/2 | none | 0 on each shake |
| `spin_step_1..4` | the light steps up a colour | T bell tick, B one note; four files, each a note higher | 0.3 s | 0 | 0.55 | 4/2 | none | 0 on the colour change |
| `spin_squash` | capsule squashes | B rubber creak, pitch down | 0.12 s | 4% | 0.55 | 4/1 | none | 0 |
| `spin_stretch` | capsule stretches | B rubber creak, pitch up, ends in 0.1 s of silence | 0.2 s | 4% | 0.55 | 4/1 | none | 0; the silence is the gap before the slam |
| `spin_slam` | the lid pops | T lid crack, B hollow "thock" and pop | 0.3 s | 3% | 0.90 | 5/2 | Music to 25% for 0.5 s; Game and Items to 60% for 0.3 s | 0 on the slam frame |
| `spin_sting_Common` | result shown | S small soft shimmer | 0.3 s | 0 | 0.60 | 5/1 | none | 0 with the slam |
| `spin_sting_Rare` | result shown | S brighter shimmer, one note | 0.5 s | 0 | 0.65 | 5/1 | none | 0 |
| `spin_sting_Epic` | result shown | S shimmer with a three-note rise | 0.9 s | 0 | 0.75 | 5/1 | Music to 35% for 0.8 s | 0 |
| `spin_sting_Legendary` | result shown | S long shimmer, toy-piano flourish | 1.3 s | 0 | 0.90 | 5/1 | Music to 20% for 1.2 s | 0 |
| `spin_sting_Mythic` | result shown | B silly choir "aaah", S long shimmer and kazoo flourish | 2.0 s | 0 | 1.00 | 5/1 | Music to 15%, Game and Items to 50%, for 2 s | 0 |
| `spin_sting_Divine` | result shown | as Mythic, with a second, higher choir note | 2.2 s | 0 | 1.00 | 5/1 | as Mythic | 0 |
| `mythic_inhale` | the still moment before a Mythic | B one comic breath in | 0.2 s | 0 | 0.60 | 5/1 | Music to 10% for 0.5 s | 200 before the squash |
| `spin_ring` | each shockwave ring | B soft airy "fwip" | 0.25 s | 4% | 0.50 | 3/3 | none | 0 on each ring |
| `spin_sparkle` | particles after the slam | S glittery tail | 0.6 s | 6% | 0.45 | 3/2 | none | 80 after the slam |
| `card_land` | each of the three cards lands | T card slap, B paper thud | 0.12 s | 5% | 0.55 | 3/3 | none | 0 per card |
| `card_pick` | you pick a card | T pop, B bright note up | 0.3 s | 4% | 0.60 | 4/1 | none | 0 |
| `reroll` | reroll the cards | B quick card riffle | 0.35 s | 4% | 0.55 | 4/1 | none | 0 |
| `capsule_reveal` | a shop capsule opens on its prize | T pop, B spring lid, S sparkle | 0.8 s | 3% | 0.80 | 5/2 | Music to 30% for 0.8 s | 0 on the open; capsules reuse `spin_wobble`, `spin_squash`, `spin_slam` before it |

### Items

`use_<type>` plays for every item of that type. The rarity tier is added on top, not as different files: `Sfx.tier(rarity, position)` plays `tier_Epic`, `tier_Legendary`, `tier_Mythic` or `tier_Divine` (Common and Rare have none).

| Cue | Moment | Layers | Length | Pitch | Vol | P/V | Ducks | Sync |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `use_knockback` | a knockback item is used | T cloth flick, B rubbery "fwomp" | 0.3 s | 6% | 0.70 | 3/3 | none | 0 on the use event |
| `use_tiles` | a tile-breaking item is used | T squeaky-hammer hit, B hollow bonk | 0.3 s | 6% | 0.70 | 3/3 | none | 0; the tile sounds follow |
| `use_trap` | a trap is placed | T pen click, B soft plop | 0.25 s | 6% | 0.60 | 3/3 | none | 0 |
| `use_debuff` | a debuff item is used | T blip, B kazoo "bwa-wa" down | 0.35 s | 6% | 0.65 | 3/3 | none | 0 |
| `tier_Epic` | sweetener | S three quick glass notes | 0.4 s | 0 | 0.60 | 3/2 | none | 0, same frame as `use_` |
| `tier_Legendary` | sweetener | S bright toy-piano flourish | 0.6 s | 0 | 0.60 | 3/2 | none | 0 |
| `tier_Mythic`, `tier_Divine` | sweetener | S tiny choir "ooh" with shimmer | 0.9 s | 0 | 0.60 | 3/2 | none | 0 |
| `windup` | an item with a delay starts | B rising slide whistle that tops out at exactly 1.0 s | 1.0 s | 2% | 0.70 | 4/3 | none | 0 at the start; see the note under the table |
| `throw` | a projectile leaves the hand | T cloth flick, B short whoosh | 0.3 s | 8% | 0.50 | 2/3 | none | 0 |
| `proj_fly` | in flight | B whoosh body | 0.5 s | 8% | 0.45 | 2/3 | none | 0 at launch |
| `proj_hit` | a projectile lands on a player | T wet slap, B rubber bonk, S small boing | 0.35 s | 6% | 0.80 | 3/3 | none | 0 on contact |
| `proj_miss` | a projectile lands on nothing | B soft "plip" | 0.15 s | 8% | 0.35 | 1/2 | none | 0 |
| `knock_hit` | a cone or blast knocks a player | T slap, B cushion thump, S short boing | 0.3 s | 6% | 0.80 | 3/3 | none | 0 on the knock |
| `hook_pull` | Yoink Hook pulls | T rubber-band snap, B zip "vwip", S toy squeak | 0.5 s | 4% | 0.70 | 3/2 | none | 0 as the rope goes tight |
| `warn_tick` | a ground ring appears (the dodge cue) | T woodblock tick, B short rising blip | 0.2 s | 2% | 0.90 | 5/3 | none | 0 when the ring appears |
| `warn_boom` | the big attack lands | T hard clap, B cartoon "whomp" with a 250 Hz knock | 0.5 s | 5% | 1.00 | 5/2 | Music to 40% for 0.4 s | 0 on the land frame |
| `boom_tail` | after the landing | S debris patter and a late boing | 0.6 s | 8% | 0.50 | 1/2 | none | fired by `warn_boom`, 140 later |
| `trap_arm` | a trap finishes arming | T tiny "ding" | 0.15 s | 5% | 0.50 | 2/2 | none | 800 after `use_trap` |
| `trap_snap` | a trap is triggered | T squeak, B slippery slide | 0.3 s | 5% | 0.80 | 4/2 | none | 0 on the trigger |
| `trap_slide` | the victim travels | S slide whistle down | 0.7 s | 6% | 0.55 | 2/2 | none | fired by `trap_snap`, 60 later |
| `swap` | two players swap places | T pop, B quick "zwip" up | 0.3 s | 4% | 0.65 | 3/2 | none | 0, one at each end |
| `goose_step` | goose footstep | T wet flipper slap | 0.12 s | 10% | 0.40 | 1/2 | none | 0 per foot |
| `goose_inhale` | goose about to honk (telegraph) | B comic breath in | 0.3 s | 0 | 0.80 | 5/1 | none | 300 before the honk |
| `goose_honk` | the honk | T honk start, B big daft honk, S wobble down | 0.8 s | 4% | 0.95 | 5/2 | none | 0 on the push |

Note on `windup`: item delays are 0.8, 1.0 and 1.2 s. The file is a 1.0 s riser. To make it reach its top exactly on the landing, the caller passes the pitch: `Sfx.vary("windup", from, nil, 1 / delay)`. Until that is wired, it is 0.2 s early or late on two items.

### Tiles, coins, pickups

| Cue | Moment | Layers | Length | Pitch | Vol | P/V | Ducks | Sync |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `tile_crack` | a tile is stepped on | T dry cracker snap | 0.08 s | 10% | 0.30 | 1/3 | none | 0 with the crack flash |
| `tile_wobble` | the tile wobbles | B creak rising in pitch | 0.7 s | 6% | 0.35 | 1/2 | none | 150 after the crack; ends as the tile drops |
| `tile_drop` | the tile falls | T "pok", B hollow pop | 0.15 s | 10% | 0.35 | 1/3 | none | 850 after the crack |
| `tile_break` | a tile is broken by an item | T crunch, B chunky crumble, S a few crumbs | 0.3 s | 10% | 0.55 | 2/3 | none | 0 per tile; tiles break 40 apart so it ripples |
| `coin` | coin tile taken | T glass ting, B two-note "ka-ching", S short sparkle | 0.3 s | 2%, and one semitone up per coin within 1.5 s (up to 7) | 0.55 | 3/2 | none | 0 as the coin flips up |
| `pickup` | an item pickup is grabbed | T pop, B upward "bloop" | 0.25 s | 5% | 0.60 | 3/2 | none | 0 on touch |

### Griefs, lives, falling

A fall is funny, never painful: a slide whistle and a puff, no voice in distress, no thud.

| Cue | Moment | Layers | Length | Pitch | Vol | P/V | Ducks | Sync |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `grief_hit` | any grief, at the victim | T pop | 0.1 s | 5% | 0.80 | 4/2 | none | 0, the first frame of the hit-stop |
| `grief_voice` | the comedy sound, pool of five | B kazoo "wah-wah", dog-toy squeak, mouth "bwomp", tiny choir "ooooh", boing with a hiccup | 0.6 s | 4% | 0.90 | 4/2 | none | 80, as the hit-stop releases |
| `grief_tail` | after it | S short boing or giggle-like squeak | 0.4 s | 6% | 0.50 | 2/2 | none | 300 |
| `you_griefed` | you took a life | T clap, B bright "ta-ching" | 0.5 s | 3% | 0.85 | 5/1 | Items to 40% for 0.1 s (the hit-stop); Music to 30% for 0.6 s | 0 with the grief word |
| `multi` | double, triple, mega grief | T clap, B the sting with a three-voice cheer | 0.8 s | 0, and two semitones up per step within 6 s (up to 4) | 0.90 | 5/1 | Items to 40% for 0.12 s; Music to 30% for 0.9 s | 0 with the banner |
| `you_fell` | you lost a life | B slide whistle falling, S soft "poof" | 1.0 s | 3% | 0.85 | 5/1 | Items to 50% for 0.8 s; Music to 30% for 1 s | 0 as the camera looks down; the poof sits at 600 |
| `fall_whistle` | someone else falls near you | B short falling whistle | 0.6 s | 5% | 0.60 | 4/1 | none | 0 as they leave the tile |
| `fall_poof` | the confetti puff at the fall-out line | S puff | 0.2 s | 8% | 0.50 | 2/2 | none | 0 on the puff |
| `life_lost` | a heart pops on your HUD | T soft pop, B one note down | 0.25 s | 0 | 0.70 | 5/1 | none | 350 after `you_fell`, when the heart goes |
| `last_life` | you are on your last life | B two soft notes, down then up | 0.5 s | 0 | 0.70 | 5/1 | none | 0 with the heart pulse |
| `respawn` | you are back | S rising whoosh, T pop, B boing | 0.4 s | 5% | 0.65 | 4/2 | none | the pop at 150, as the character appears |

### Ghost and debuffs

| Cue | Moment | Layers | Length | Pitch | Vol | P/V | Ducks | Sync |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `ghost_push` | a ghost pushes | B breathy "fwoo" | 0.3 s | 6% | 0.50 | 3/2 | none | 0 |
| `ghost_shake` | a ghost shakes a tile (telegraph) | B wobbling "ooOOoo" rising over 1.5 s | 1.5 s | 4% | 0.60 | 4/2 | none | 0; ends exactly as the tile drops |
| `debuff_on` | any debuff lands on you | T blip, B two notes down "bwa-wa" | 0.3 s | 4% | 0.65 | 4/2 | none | 0 with the white ring |
| `debuff_stun` | stun | T bonk, B circling twinkle | 0.8 s | 0 | 0.60 | 4/1 | none | 120 after `debuff_on` |
| `debuff_slow` | slow | T squelch, B sticky stretch | 0.6 s | 0 | 0.60 | 4/1 | none | 120 |
| `blind` | blind | T splat, B muffled wobble | 0.5 s | 4% | 0.65 | 4/1 | none | 0 as the overlay lands |
| `debuff_invert` | invert | T zip flip, B warbly wobble | 0.5 s | 0 | 0.60 | 4/1 | none | 120 |
| `debuff_freeze` | freeze | T click, B three soft "waiting" ticks | 0.6 s | 0 | 0.60 | 4/1 | none | 120 |
| `debuff_walk` | mind control | T antenna "boing", B wobbly radio warble | 0.6 s | 0 | 0.60 | 4/1 | none | 120 |
| `debuff_off` | a debuff ends | T small pop, B one note up | 0.2 s | 4% | 0.45 | 3/2 | none | 0 as the mark pops away |

### Round

| Cue | Moment | Layers | Length | Pitch | Vol | P/V | Ducks | Sync |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `countdown_tick` | 3, 2, 1 | T woodblock tick | 0.1 s | 0 | 0.70 | 5/1 | none | 0 on each number |
| `countdown_go` | GO | T tick, B the same note, higher and longer | 0.4 s | 0 | 0.85 | 5/1 | none | 0 |
| `round_start` | the round begins | B short kazoo "ta-daa" | 0.8 s | 0 | 0.80 | 5/1 | none | 0 with the banner; may share the frame with `countdown_go` |
| `round_win` | you won | S knee drum roll 0.4 s, T key-jangle crash, B kazoo, toy piano and claps, ends on a boing | 2.4 s | 0 | 0.90 | 5/1 | Music to 15% for 2.5 s | the crash at 400, when the card lands |
| `round_end` | the round is over and you did not win | B the same tune, shorter and gentler, ends on a friendly note up (never a sad trombone) | 1.2 s | 0 | 0.70 | 5/1 | Music to 30% for 1.5 s | 0 |
| `goo_start` | the goo starts rising | B one silly horn "bwaaap" | 0.6 s | 0 | 0.80 | 4/1 | none | 0 with the banner |
| `goo_loop` | goo nearby (loop, `Sfx.loop`) | B "glorp" bubbling | 3 s loop | 0 | 0.35 | 2/1 | none | fades with distance, silent beyond 60 studs |
| `goo_bloop` | the goo swallows something | T plop, B "bloop" | 0.2 s | 10% | 0.40 | 1/2 | none | 0 |

### Garden

| Cue | Moment | Layers | Length | Pitch | Vol | P/V | Ducks | Sync |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `garden_plant` | plant a seed | T soft soil pat, B small "pop" | 0.25 s | 6% | 0.55 | 3/2 | none | 0 |
| `garden_water` | water a plot | B short sprinkle | 0.4 s | 6% | 0.50 | 3/2 | none | 0 |
| `garden_grow` | a plant is ready | B squishy boing up | 0.5 s | 4% | 0.55 | 3/2 | none | 0 with the grow pop |
| `garden_harvest` | harvest | T leafy pluck, B pop, S two bright notes | 0.4 s | 4% | 0.70 | 4/2 | none | 0 |
| `garden_visit` | arrive in a friend's garden | B soft door-bell "ding-dong" on glasses | 0.5 s | 0 | 0.50 | 3/1 | none | 0 |
| `garden_raid_start` | a raid starts | B sneaky tiptoe run on a toy xylophone, 4 notes | 0.7 s | 0 | 0.70 | 4/1 | none | 0 |
| `garden_raid_steal` | you grab something in a raid | T pluck, B cheeky "yoink" slide up | 0.35 s | 5% | 0.65 | 4/2 | none | 0 |
| `garden_raid_caught` | the raid fails | B kazoo "wah-wah" down, friendly | 0.6 s | 0 | 0.60 | 4/1 | none | 0 |

### Music

`music_lobby`, `music_round`, `music_goo`: loops of 30 to 60 s, played with `Sfx.music(name)`. Not needed for launch. Must be original or CC0. Music sits at 40% and is dipped by the cues above.

## 3. Shopping list

For each sound: record it at home with a phone and the named object (free, original, no disclosure), or pick a CC0 file. Keep every file short, cut the silence off the front, and remove everything below about 200 Hz. Export mono, 44.1 kHz, OGG or MP3.

The "Vars" column is how many variations the code has slots for. One is enough to hear the cue; more stops it sounding like a machine.

| Cue | What to find or record | Length | Vars | Candidates (SFXMint, CC0-1.0, AI-generated, not yet listened to) |
| --- | --- | --- | --- | --- |
| `ui_tap` | Finger pop on the cheek; peel a sticker off a sheet | 0.08 s | 3 | https://sfxmint.com/sounds/ui-pop-76 , https://sfxmint.com/sounds/ui-click-69 , https://sfxmint.com/sounds/ui-unlock-14 |
| `ui_pop` | Mouth pop; cork from a small bottle | 0.15 s | 3 | https://sfxmint.com/sounds/cartoon-pop-13 , https://sfxmint.com/sounds/match-pop-03 , https://sfxmint.com/sounds/cartoon-pop-09 (2 s file, trim) |
| `ui_deny`, `error` | Knock on a cardboard box, then two low kazoo notes going down. Soft, not a buzzer | 0.2 to 0.35 s | 3, 2 | https://sfxmint.com/sounds/feedback-error-76 , https://sfxmint.com/sounds/short-ui-error-03 , https://sfxmint.com/sounds/barcode-scanner-05 (all three are electronic; a home kazoo recording may fit the tone better) |
| `toast` | Flick a sheet of paper, one glass note | 0.3 s | 3 | none looked up |
| `item_ready` | Toy xylophone, two notes up | 0.25 s | 3 | none looked up |
| `menu_open`, `menu_close` | Wave a sheet of card past the phone, up for open and down for close | 0.25 s | 2 each | https://sfxmint.com/sounds/transition-whoosh-41 (open), https://sfxmint.com/sounds/ui-swipe-64 (close), https://sfxmint.com/sounds/ui-send-08 |
| `tab_switch`, `toggle_on`, `toggle_off` | Pen click; light switch, close to the mic | 0.1 s | 2, 1, 1 | https://sfxmint.com/sounds/ui-tick-25 , https://sfxmint.com/sounds/game-save-01 , https://sfxmint.com/sounds/ui-click-69 |
| `purchase_ok` | Spoon on a glass, shake a small tin of coins, two notes up | 1.2 s | 1 | https://sfxmint.com/sounds/feedback-success-76 , https://sfxmint.com/sounds/feedback-success-01 , https://sfxmint.com/sounds/checkmark-03 |
| `claim` | Two glasses filled to different levels, tapped low then high | 0.4 s | 2 | https://sfxmint.com/sounds/feedback-success-46 , https://sfxmint.com/sounds/feedback-success-01 |
| `rank_up` | Toy piano run up, kazoo "ta-da" | 1.5 s | 1 | https://sfxmint.com/sounds/feedback-level-up-71 , https://sfxmint.com/sounds/feedback-achievement-89 , https://sfxmint.com/sounds/tada-05 |
| `spin_wobble` | Shake a plastic tub with a few buttons in it, one shake per file | 0.15 s | 3 | none looked up; record this one |
| `spin_step_1..4` | Four glasses filled to different levels, one tap each, lowest to highest | 0.3 s | 4 notes | none looked up; record this one |
| `spin_squash`, `spin_stretch` | Rub a balloon: push for squash (pitch down), pull for stretch (pitch up) | 0.12 s, 0.2 s | 3 each | https://sfxmint.com/sounds/cartoon-squeak-04 , https://sfxmint.com/sounds/cartoon-squeak-64 |
| `spin_slam` | Slam a plastic lunch-box lid, layered with a mouth pop | 0.3 s | 4 | https://sfxmint.com/sounds/cartoon-bonk-02 (woodblock; the file has two hits, use the first), https://sfxmint.com/sounds/domino-09 |
| `spin_sting_<Rarity>` | Shake a bunch of keys or a small bell: longer and brighter per rarity. Mythic and Divine add our own voices singing a silly "aaah", pitched up, and a kazoo flourish | 0.3 s to 2.2 s | 1 per rarity (6) | https://sfxmint.com/sounds/ui-chime-79 , https://sfxmint.com/sounds/feedback-achievement-89 , https://sfxmint.com/sounds/magic-sparkle-12 (2.8 s, for the high rarities) |
| `mythic_inhale` | One quick comic breath in, through a cardboard tube | 0.2 s | 1 | none looked up; record this one |
| `spin_ring`, `spin_sparkle` | Ring: blow a short puff past the mic. Sparkle: run a finger along keys or a small bell tree | 0.25 s, 0.6 s | 3 each | https://sfxmint.com/sounds/feedback-success-03 , https://sfxmint.com/sounds/ui-chime-79 |
| `card_land`, `card_pick`, `reroll` | Slap a playing card on a table; flick one card; riffle a deck | 0.12 to 0.35 s | 3 each | https://sfxmint.com/sounds/card-deal-slide-03 , https://sfxmint.com/sounds/domino-09 |
| `capsule_reveal` | Pop a plastic egg or tub open, then a short key shimmer | 0.8 s | 2 | https://sfxmint.com/sounds/door-chest-open-10 , https://sfxmint.com/sounds/cartoon-boing-19 |
| `use_knockback` | Swing a rolled towel past the mic, then hit a cushion | 0.3 s | 4 | https://sfxmint.com/sounds/throw-whoosh-04 , https://sfxmint.com/sounds/throw-whoosh-03 (1.1 s, trim) |
| `use_tiles` | A squeaky toy hammer on a plastic bucket | 0.3 s | 4 | https://sfxmint.com/sounds/hammer-06 (squeaky toy hammer, 2.5 s, trim), https://sfxmint.com/sounds/cartoon-bonk-02 , https://sfxmint.com/sounds/cartoon-squeak-04 |
| `use_trap`, `trap_arm` | Drop a wet sponge and click a pen; for arm, one tap on a glass | 0.25 s, 0.15 s | 4, 2 | none looked up |
| `use_debuff`, `debuff_on` | Kazoo or mouth trumpet, two notes going down | 0.3 s | 4, 3 | none looked up; record this one |
| `tier_Epic`, `tier_Legendary`, `tier_Mythic`, `tier_Divine` | Glass notes (Epic), toy piano flourish (Legendary), our voices "ooh" with keys (Mythic, Divine) | 0.4 to 0.9 s | 1 each | https://sfxmint.com/sounds/feedback-success-46 , https://sfxmint.com/sounds/ui-chime-79 |
| `windup` | A slide whistle going up for exactly 1.0 s, or a balloon being blown up | 1.0 s | 3 | https://sfxmint.com/sounds/cartoon-slide-whistle-03 (goes up then down; use the rising half) |
| `throw`, `proj_fly` | Swing a slipper past the mic: a short flick for throw, a longer pass for fly | 0.3 s, 0.5 s | 3 each | https://sfxmint.com/sounds/throw-whoosh-04 , https://sfxmint.com/sounds/throw-whoosh-03 |
| `proj_hit`, `knock_hit` | Slap a slipper on a cushion; knock an empty plastic bottle; twang a ruler on a desk for the boing | 0.3 s | 4 each | https://sfxmint.com/sounds/slap-04 (cartoon slap, 0.9 s), https://sfxmint.com/sounds/cartoon-bonk-02 , https://sfxmint.com/sounds/domino-09 . Not `slap-01`: it is a realistic face slap |
| `proj_miss` | Drop a pea into a cup | 0.15 s | 2 | https://sfxmint.com/sounds/cartoon-pop-13 |
| `hook_pull` | Pull a zip fast, twang a rubber band | 0.5 s | 2 | none looked up |
| `warn_tick` | Two wooden spoons tapped together, then a tiny rising whistle | 0.2 s | 3 | https://sfxmint.com/sounds/cartoon-bonk-02 , https://sfxmint.com/sounds/ui-tick-25 |
| `warn_boom`, `boom_tail` | Boom: clap two books together and stomp on a cardboard box. Tail: drop a handful of wooden blocks, then a ruler twang | 0.5 s, 0.6 s | 4, 2 | https://sfxmint.com/sounds/cartoon-boing-19 (tail), https://sfxmint.com/sounds/cartoon-fall-01 (bouncy landing, 2 s, trim) |
| `trap_snap`, `trap_slide` | Snap: wet finger on glass. Slide: a real slide whistle going down | 0.3 s, 0.7 s | 4, 2 | https://sfxmint.com/sounds/cartoon-slip-04 (slide whistle slip, 1.7 s), https://sfxmint.com/sounds/cartoon-squeak-75 |
| `swap` | Mouth pop, then a quick zip pull | 0.3 s | 3 | https://sfxmint.com/sounds/ui-send-08 |
| `goose_step`, `goose_inhale`, `goose_honk` | Step: slap a rubber glove or flip-flop on the floor. Inhale: a breath through a cardboard tube. Honk: our own voice through the tube, or a duck call | 0.12 s, 0.3 s, 0.8 s | 3, 1, 3 | https://sfxmint.com/sounds/growth-3c8ce32cdfb7f951c482ba1a-part-1-v2 , https://sfxmint.com/sounds/goose-honk-02 , https://sfxmint.com/sounds/flamingo-08 |
| `tile_crack` | Snap a cracker or a piece of dry pasta | 0.08 s | 3 | https://sfxmint.com/sounds/food-crunch-03 (2 s, cut one snap out) |
| `tile_wobble` | Bend a plastic ruler slowly; a creaky chair | 0.7 s | 3 | none looked up; record this one |
| `tile_drop` | Finger pop from a bottle neck | 0.15 s | 3 | https://sfxmint.com/sounds/match-pop-03 , https://sfxmint.com/sounds/cartoon-pop-13 |
| `tile_break` | Crush a cereal box and a biscuit together | 0.3 s | 4 | https://sfxmint.com/sounds/cartoon-chomp-01 , https://sfxmint.com/sounds/potato-chip-crunch-02 (3 s, trim), https://sfxmint.com/sounds/food-crunch-03 |
| `coin` | Spoon on a glass, two notes; a small tin of coins | 0.3 s | 5 | https://sfxmint.com/sounds/ready-coin-04 , https://sfxmint.com/sounds/retro-game-coin-52 , https://sfxmint.com/sounds/impact-coins-10 . `retro-game-coin-08` is 8-bit and does not match the toy sound of the rest |
| `pickup` | Blow one bubble through a straw in water; mouth pop going up | 0.25 s | 3 | https://sfxmint.com/sounds/match-pop-03 , https://sfxmint.com/sounds/plant-growth-07 |
| `grief_hit` | A sharp mouth pop or a party popper, close | 0.1 s | 4 | https://sfxmint.com/sounds/cartoon-pop-13 |
| `grief_voice` | Five different ones: kazoo "wah-wah", a dog squeaky toy, a mouth "bwomp", three of us singing a tiny "ooooh", a ruler boing with a hiccup. This is the sound players will remember, so record it yourselves | 0.6 s | 5 | https://sfxmint.com/sounds/cartoon-squeak-75 , https://sfxmint.com/sounds/cartoon-squeak-64 , https://sfxmint.com/sounds/cartoon-boing-19 |
| `grief_tail` | Ruler twang dying away | 0.4 s | 3 | https://sfxmint.com/sounds/cartoon-boing-19 |
| `you_griefed`, `multi` | Hand clap with a bright glass "ta-ching"; for multi add three voices cheering "yaay" for half a second | 0.5 s, 0.8 s | 4, 3 | https://sfxmint.com/sounds/feedback-success-46 |
| `you_fell`, `fall_whistle`, `fall_poof` | Slide whistle going down; for the poof, puff into the mic through a cloth. No scream, no thud | 1.0 s, 0.6 s, 0.2 s | 4, 2, 2 | https://sfxmint.com/sounds/cartoon-slip-04 , https://sfxmint.com/sounds/cartoon-fall-01 , https://sfxmint.com/sounds/cartoon-slide-whistle-03 . Not `falling-bomb-whistle-06`: a bomb whistle is the wrong feeling for this game |
| `life_lost`, `last_life` | Toy xylophone: one note down; two notes, down then up | 0.25 s, 0.5 s | 1 each | none looked up |
| `respawn` | Cork pop and a ruler twang | 0.4 s | 3 | https://sfxmint.com/sounds/plant-growth-07 , https://sfxmint.com/sounds/cartoon-boing-19 |
| `ghost_push` | Blow across the top of a bottle | 0.3 s | 3 | none looked up. The library's ghost whoosh is filed under horror: do not use it |
| `ghost_shake` | Our voice going "ooOOoo" through a tube, rising for 1.5 s, friendly | 1.5 s | 3 | none looked up; record this one |
| `debuff_stun` | A bonk, then a toy glockenspiel run going round | 0.8 s | 1 | https://sfxmint.com/sounds/cartoon-dizzy-07 (1.9 s, trim) |
| `debuff_slow` | Pull sticky tape off slowly | 0.6 s | 1 | none looked up |
| `blind` | Throw a wet cloth on a table | 0.5 s | 3 | https://sfxmint.com/sounds/cartoon-splat-13 (2.2 s, use the first splat) |
| `debuff_invert` | Pull a zip back and forth | 0.5 s | 1 | none looked up |
| `debuff_freeze` | Three taps of a spoon on a mug, even, like something waiting | 0.6 s | 1 | https://sfxmint.com/sounds/ui-tick-25 |
| `debuff_walk` | Twang a ruler, wobble a thin sheet of card | 0.6 s | 1 | none looked up |
| `debuff_off` | Small mouth pop, one glass note up | 0.2 s | 2 | https://sfxmint.com/sounds/cartoon-pop-13 |
| `countdown_tick`, `countdown_go` | Two wooden spoons: three ticks as one file each; GO is the same hit on a smaller, higher object | 0.1 s, 0.4 s | 1 each | https://sfxmint.com/sounds/cartoon-bonk-02 , https://sfxmint.com/sounds/ui-tick-25 |
| `round_start` | Kazoo "ta-daa" | 0.8 s | 1 | https://sfxmint.com/sounds/tada-05 |
| `round_win` | Drum roll on knees, jangle keys for the crash, kazoo and toy piano tune, hand claps, a ruler boing to finish | 2.4 s | 3 | https://sfxmint.com/sounds/trumpet-fanfare-04 , https://sfxmint.com/sounds/tada-05 , https://sfxmint.com/sounds/feedback-level-up-71 . A real trumpet is grander than the game; the kazoo version is the target |
| `round_end` | The same tune on toy piano only, shorter, ending on a note up | 1.2 s | 3 | https://sfxmint.com/sounds/feedback-level-up-71 |
| `goo_start` | Blow a raspberry through a cardboard tube; a party horn | 0.6 s | 1 | none looked up |
| `goo_loop`, `goo_bloop` | Blow bubbles through a straw in thick liquid (loop, 3 s); drop things in a bowl of water (bloop) | 3 s, 0.2 s | 1, 3 | https://sfxmint.com/sounds/several-soap-bubbles-pop-01 , https://sfxmint.com/sounds/match-pop-03 |
| `garden_plant`, `garden_water`, `garden_grow`, `garden_harvest` | Pat a bag of flour; sprinkle water from fingers into a bowl; squishy boing; pull a leaf off a lettuce | 0.25 to 0.5 s | 2, 2, 1, 2 | https://sfxmint.com/sounds/plant-growth-07 (grow), https://sfxmint.com/sounds/match-pop-03 (plant), https://sfxmint.com/sounds/feedback-success-01 (harvest) |
| `garden_visit`, `garden_raid_start`, `garden_raid_steal`, `garden_raid_caught` | Two glasses "ding-dong"; four tiptoe notes on a toy xylophone; a rising zip "yoink"; kazoo "wah-wah" down | 0.35 to 0.7 s | 1, 1, 2, 1 | none looked up |
| `music_*` | Optional. Original or CC0 only | 30 to 60 s loops | 1 each | none looked up |

Lookup notes: 15 keyless searches were made in the SFXMint library on 2026-12-17. Searching is free. Downloading a file needs a free SFXMint account (3 sounds a day, 10 a month without paying), which only the owner can make. No account was made, nothing was downloaded and no credits were spent. Several cues have no candidate because the search budget was kept small; they are the ones marked "none looked up", and most are the easy home recordings.

## 4. How to get the sounds into the game

1. Record or download the file. Trim it so the sound starts at once. Keep the original and write it in the log below.
2. Go to the Roblox Creator Hub, open **Development Items**, then **Audio**, and upload the file. Use the account or group that owns the game, or the audio will not play in it. Roblox checks each upload before it can be used, and free uploads are limited per month (the upload page shows how many are left), so upload one variation of each cue first.
3. Open the uploaded sound. The long number in its web address is the asset id.
4. In `src/client/Sfx.luau`, find the table marked **OWNER: PASTE ROBLOX AUDIO ASSET IDS HERE** and replace the `0` next to the cue name with that number. Example: `ui_tap_1 = 1234567890,`
5. Publish and test on a real phone at half volume, in a round with bots. Check each cue three ways: picture only, sound only, both together.

Suggested order (the first ten make the biggest difference): `ui_tap_1`, `spin_slam_1`, `spin_sting_Mythic`, `grief_voice_1`, `you_fell_1`, `warn_tick_1`, `warn_boom_1`, `coin_1`, `tile_break_1`, `round_win_1`.

## 5. Cues that exist but are not triggered yet

These have a slot and mix settings in `Sfx.luau`, but no client script calls them yet. Pasting an id will not make them play until one line is added where the moment happens:

`menu_open`, `menu_close`, `tab_switch`, `toggle_on`, `toggle_off`, `error`, `purchase_ok`, `claim`, `rank_up`, `spin_step`, `mythic_inhale`, `card_land`, `capsule_reveal`, `tier_*` (through `Sfx.tier`), `throw`, `proj_miss`, `knock_hit`, `hook_pull`, `trap_arm`, `goose_*`, `pickup`, `tile_crack`, `tile_drop`, `tile_break`, `fall_whistle`, `fall_poof`, `life_lost`, `last_life`, `respawn`, `debuff_stun`, `debuff_slow`, `debuff_invert`, `debuff_freeze`, `debuff_walk`, `debuff_off`, `countdown_tick`, `countdown_go`, `round_start`, `goo_*`, `garden_*`, `music_*`.

Also not wired: the MUSIC switch. `UiData.luau` only passes the SOUND EFFECTS switch to `Sfx.setEnabled`. Replacing that line with `Sfx.applySettings(settings)` passes both.

## 6. Log of sounds actually used

Fill one row per file when a sound goes in. This is the record a store or a rights question will be answered from.

| Cue | File | Source (recorded by whom, or page URL) | Licence | AI-generated? | Edits made | Roblox asset id |
| --- | --- | --- | --- | --- | --- | --- |
| (none yet) | | | | | | |
