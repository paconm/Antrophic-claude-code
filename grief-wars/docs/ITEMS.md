# GRIEF WARS: item sheets

Types: every item is one of four types: knockback (pushes players), tiles (breaks floor), trap (placed, waits for someone) or debuff (stun, slow, flipped controls, freeze, forced walk, or a silly screen overlay).
Cooldown: 12 seconds for every rarity. A higher rarity is stronger, never faster. Only Divine items differ, and theirs is longer (15 seconds).
Levels: winning with a Common or Rare item gives it +1 level, and each level adds 10% to its main numbers (knock power, debuff time, range, radius, or how long it stays). The "Level 2" column shows the exact level-2 numbers.
Epic and above have no levels. A win only lets you keep the item for the next round.
Units: 1 tile is 8 studs wide, players walk 16 studs per second, and a Common knock is 48 studs per second. Dark permanent tiles survive every item. The data behind this file is `src/shared/ItemDefs.luau`; change both together.

## Common

Spin chance 60%. Also appears as a single-use pickup.

| Item | Type | What it does | Numbers | Cooldown | Level 2 | Counter |
| --- | --- | --- | --- | --- | --- | --- |
| Flying Slipper (`flying_slipper`) | knockback | Throw a slipper. Whoever it hits gets shoved. | range 40 studs; knock 48 along the aim, lift 18 | 12 s | range 44 studs; knock 52.8 | It only flies straight and 5 tiles far: stay out of line or far away. |
| Air Horn (`air_horn`) | knockback | HONK! Everyone right in front of you gets pushed back. | cone 14 studs long, 70 degrees wide; knock 43.2 away, lift 14 | 12 s | range 15.4 studs; knock 47.5 | Short reach (under 2 tiles): keep your distance or get behind the honker. |
| Pool Noodle Spin (`pool_noodle_spin`) | knockback | Spin with a pool noodle. Players next to you get bopped away. | radius 9 studs around the user; knock 38.4 away, lift 14 | 12 s | radius 9.9 studs; knock 42.2 | It only reaches one tile around the spinner: do not hug them. |
| Bonk Hammer (`bonk_hammer`) | tiles | Bonk the tile in front of you. It breaks. | 1 tile, 7 studs ahead | 12 s | no change yet: tile patterns do not grow with level (see open points) | Keep moving; it only hits one tile right in front. |
| Squeaky Chicken Drop (`squeaky_chicken_drop`) | tiles | A rubber chicken drops from the sky and breaks one tile two steps away. | 1 tile, 16 studs ahead; wind-up 0.8 s | 12 s | no change yet: tile patterns do not grow with level (see open points) | A shadow shows the tile for almost a second: step off it. |
| Nibble Hamster (`nibble_hamster`) | tiles | Throw a hungry hamster. It nibbles away the tile under whoever it hits. | range 28 studs; breaks 1 tile under the victim | 12 s | range 30.8 studs | Short throw (under 4 tiles). Hop to the next tile as soon as yours wobbles. |
| Banana Peel (`banana_peel`) | trap | Drop a peel. The first one to step on it slides away. | trigger radius 3 studs, stays 20 s, arms after 0.8 s, one use; knock 38.4 the way the victim was moving, lift 10; stun 0.6 s | 12 s | knock 42.2; stun 0.7 s | It is bright yellow: walk around it. |
| Whoopee Spring (`whoopee_spring`) | trap | Hide a squeaky spring. Step on it and BOING, you bounce forward. | trigger radius 3 studs, stays 20 s, arms after 0.8 s, one use; knock 28.8 the way the victim was moving, lift 46 | 12 s | knock 31.7 | You can see it on the floor: jump over it or walk around. |
| Bubblegum Puddle (`bubblegum_puddle`) | trap | Drop pink gum. Whoever steps in it walks slowly for a bit. | trigger radius 3.5 studs, stays 20 s, arms after 0.8 s, one use; slow 3 s | 12 s | slow 3.3 s | Bright pink puddle: go around. If stuck, jump from tile to tile. |
| Stink Cloud (`stink_cloud`) | debuff | Leave a green cloud. Anyone inside gets stink squiggles all over their screen. | stays where it is placed (5 studs ahead), lasts 6 s, touch radius 6 studs; on touch (again every 1.5 s): silly screen overlay 2 s | 12 s | lasts 6.6 s; silly screen overlay 2.2 s | The cloud stays in one place: walk around it or straight out of it. |
| Tickle Feather (`tickle_feather`) | debuff | Throw a feather. Whoever it hits giggles and cannot move for a second. | range 36 studs; stun 1 s | 12 s | range 39.6 studs; stun 1.1 s | It flies straight: stay out of line, and do not stop on a wobbling tile. |
| Confetti Popper (`confetti_popper`) | debuff | POP! Players in front of you get confetti all over their screen. | cone 12 studs long, 60 degrees wide; silly screen overlay 2 s | 12 s | range 13.2 studs; silly screen overlay 2.2 s | Very short reach: stay back. If hit, stand still on a safe tile for 2 seconds. |

## Rare

Spin chance 27.5%. Also appears as a single-use pickup.

| Item | Type | What it does | Numbers | Cooldown | Level 2 | Counter |
| --- | --- | --- | --- | --- | --- | --- |
| Yoink Hook (`yoink_hook`) | knockback | Hook someone and yank them toward you. | range 45 studs; knock 62.4 toward the user, lift 22 | 12 s | range 49.5 studs; knock 68.6 | Stand so there is floor between you and the hooker. |
| Fridge Magnet (`fridge_magnet`) | knockback | Hold up a giant magnet. Everyone nearby gets pulled toward you. | radius 18 studs around the user; knock 57.6 toward the user, lift 16; wind-up 0.5 s | 12 s | radius 19.8 studs; knock 63.4 | It hums for half a second first: step out of reach (2 tiles) or keep floor between you. |
| Uno Reverse Orb (`swap_orb`) | knockback | Hit someone with the orb and you two swap places. | range 40 studs, swaps with the first enemy on the aim line | 12 s | range 44 studs | Stay away from players standing on wobbling tiles or near holes. |
| Skill Issue Drill (`skill_issue_drill`) | tiles | Drill a line of 3 tiles in front of you. | line of 3 tiles, 7 studs ahead | 12 s | no change yet: tile patterns do not grow with level (see open points) | Do not stand in a straight line with the driller. |
| Bottomless Pothole (`bottomless_pothole`) | tiles | Break the tile in front of you AND the one right below it. | 1 tile, 2 layers deep, 7 studs ahead | 12 s | no change yet: tile patterns do not grow with level (see open points) | Only one tile wide: keep moving and do not let them stand next to you. |
| Sneaky Mole (`sneaky_mole`) | tiles | Send a mole. It digs out the tile under whoever it reaches, and the next one too. | range 40 studs; breaks line of 2 tiles under the victim | 12 s | range 44 studs | Jump sideways when your tile wobbles; the mole only digs in a straight line. |
| Ice Cream Floor (`ice_cream_floor`) | trap | Splat! A slippery ice cream patch. Everyone on it slides the way you aimed. | stays where it is placed (5 studs ahead), lasts 8 s, touch radius 7 studs; on touch (again every 1.5 s): knock 48 along the aim, lift 6 | 12 s | lasts 8.8 s; knock 52.8 | The patch stays put and melts after 8 seconds: walk around it. |
| Fake Tile (`fake_tile`) | trap | Place a fake tile marker. The first player to step there drops straight through. | trigger radius 3 studs, stays 30 s, arms after 1 s, one use; breaks 1 tile under the victim | 12 s | no change yet: tile patterns do not grow with level (see open points) | It has a marker you can spot: look before you step, or jump over it. |
| Squeaky Duck (`squeaky_duck`) | trap | Leave a rubber duck. Step on it and SQUEAK, you get launched away. | trigger radius 3 studs, stays 25 s, arms after 0.8 s, one use; knock 62.4 away, lift 26 | 12 s | knock 68.6 | A yellow duck on a grey floor is easy to see: do not step on it. |
| Lag Spike Dart (`lag_spike_dart`) | debuff | Hit someone with a dart: their controls are flipped. | range 45 studs; flipped controls 3.5 s | 12 s | range 49.5 studs; flipped controls 3.9 s | Stop moving until it wears off. |
| Syrup Sprinkler (`syrup_sprinkler`) | debuff | Spray sticky syrup. Players in front of you walk slowly. | cone 18 studs long, 60 degrees wide; slow 4 s | 12 s | range 19.8 studs; slow 4.4 s | Reaches 2 tiles: stay back. If sticky, jump between tiles instead of walking. |
| Cream Pie Launcher (`cream_pie_launcher`) | debuff | Launch a pie. Whoever it hits gets whipped cream all over their screen. | range 40 studs; silly screen overlay 2.5 s | 12 s | range 44 studs; silly screen overlay 2.8 s | It flies straight: stay out of line. If hit, stand still on a safe tile. |

## Epic

Spin chance 10%.

| Item | Type | What it does | Numbers | Cooldown | Level 2 | Counter |
| --- | --- | --- | --- | --- | --- | --- |
| Boxing Glove Cannon (`boxing_glove_cannon`) | knockback | A giant glove punches everyone in front of you. | cone 22 studs long, 50 degrees wide; knock 81.6 along the aim, lift 26 | 12 s | no levels (kept only while winning) | Get behind the cannon or stay more than 3 tiles away. |
| Leaf Blower Tornado (`leaf_blower_tornado`) | knockback | Blow a small tornado forward. It sucks players in and spits them out. | moves straight at 10 studs/s, lasts 5 s, touch radius 5 studs; gentle pull within 12 studs; on touch (again every 1.5 s): knock 72 away, lift 28 | 12 s | no levels (kept only while winning) | It moves in a straight line, slower than you walk: step out of its path. |
| Mega Tuba (`mega_tuba`) | knockback | Play one huge note. Everyone around you gets blown away. | radius 14 studs around the user; knock 81.6 away, lift 28; wind-up 0.5 s | 12 s | no levels (kept only while winning) | The tuba puffs up for half a second: get 2 tiles away from the player. |
| Fat Stomp (`mega_stomp`) | tiles | Stomp: the ring of tiles around you breaks. | ring of 6 tiles, around the user | 12 s | no levels (kept only while winning) | Stay two tiles away, or jump toward the stomper's tile. |
| Hole Punch (`hole_punch`) | tiles | A giant office hole punch stamps out 7 tiles two steps ahead of you. | disc of 7 tiles, 16 studs ahead; wind-up 0.8 s | 12 s | no levels (kept only while winning) | A round shadow shows the spot for almost a second: run out of it. |
| The Unzipper (`unzipper`) | tiles | Unzip the floor: a line of 5 tiles in front of you opens up. | line of 5 tiles, 7 studs ahead; wind-up 0.5 s | 12 s | no levels (kept only while winning) | The zip rattles for half a second: step sideways out of the line. |
| Toilet Vortex (`toilet_vortex`) | trap | A swirling whirlpool pulls players in. Reach the middle and you get flushed down a tile. | stays where it is placed (5 studs ahead), lasts 6 s, touch radius 3.5 studs; gentle pull within 16 studs; on touch (again every 1.5 s): stun 1 s, breaks 1 tile under the victim | 12 s | no levels (kept only while winning) | It stays in one spot for 6 seconds: walk away from it, the pull is gentle. |
| Decoy NPC (`decoy_npc`) | trap | A fake player walks forward. Bump into it and it bonks you away. | moves straight at 8 studs/s, lasts 10 s, touch radius 4 studs; on touch (again every 1.5 s): knock 76.8 away, lift 26, stun 0.8 s | 12 s | no levels (kept only while winning) | It walks in a straight line and never turns or jumps: stay out of its way. |
| Trapdoor Rug (`trapdoor_rug`) | trap | Roll out a fancy rug. Step on it and 7 tiles drop away. | trigger radius 4 studs, stays 25 s, arms after 1 s, one use; breaks disc of 7 tiles under the victim | 12 s | no levels (kept only while winning) | A rug in the middle of the arena is suspicious: walk around it. |
| Buffering Ray (`buffering_ray`) | debuff | Freeze someone in place while their tile breaks. | range 40 studs; freeze 1.6 s | 12 s | no levels (kept only while winning) | Stay out of line with the ray, and rest on dark permanent tiles. |
| Dance Floor Disco Ball (`dance_floor_disco_ball`) | debuff | Disco time! Everyone near you dances and their controls are flipped. | radius 16 studs around the user; flipped controls 4 s; wind-up 0.6 s | 12 s | no levels (kept only while winning) | The ball spins up for a moment: get 2 tiles away, or stand still until it ends. |
| Sticker Bomb (`sticker_bomb`) | debuff | Toss a sticker bomb. Everyone near it gets stickers all over their screen. | radius 10 studs centred 14 studs ahead; silly screen overlay 3 s; wind-up 0.8 s | 12 s | no levels (kept only while winning) | A circle shows where it pops for almost a second: leave the circle. |

## Legendary

Spin chance 2%. Can also be bought directly.

| Item | Type | What it does | Numbers | Cooldown | Level 2 | Counter |
| --- | --- | --- | --- | --- | --- | --- |
| Giant Goose (`giant_goose`) | knockback | A huge goose chases the nearest player and honks them away. | chases the nearest enemy at 14 studs/s, lasts 8 s, touch radius 5 studs; on touch (again every 1.5 s): knock 86.4 away, lift 30 | 12 s | no levels (kept only while winning) | It is slower than you: keep running, or lead it to someone else. |
| Sigma Mode (`sigma_mode`) | knockback | Become a giant for 6 seconds. Nobody can push you, and you bump everyone near you. | giant for 6 s (double size, cannot be knocked); every 0.5 s within 8 studs: knock 57.6 away, lift 16 | 12 s | no levels (kept only while winning) | Giants still fall: break the tile under them, and stay more than a tile away. |
| Sofa From Above (`sofa_from_above`) | knockback | A comfy sofa lands two steps ahead and shoves everyone near it away. | radius 14 studs centred 14 studs ahead; knock 91.2 away, lift 34; wind-up 1 s | 12 s | no levels (kept only while winning) | A sofa-shaped shadow shows for 1 second: get out of it. |
| Orbital Slipper (`orbital_slipper`) | tiles | A slipper from space punches a hole through 2 layers. | disc of 7 tiles, 2 layers deep, 14 studs ahead; wind-up 1 s | 12 s | no levels (kept only while winning) | A shadow shows where it lands for 1 second: run. |
| Double Decker Drill (`double_decker_drill`) | tiles | Drill a line of 6 tiles in front of you, through 2 layers. | line of 6 tiles, 2 layers deep, 7 studs ahead; wind-up 0.8 s | 12 s | no levels (kept only while winning) | It revs for almost a second: step sideways out of the line. |
| Donut Hole (`donut_hole`) | tiles | Break a big ring of 12 tiles around you, like a donut. | ring of 12 tiles, around the user; wind-up 0.8 s | 12 s | no levels (kept only while winning) | The ring glows for almost a second: step closer to the player or further out. |
| Prank Present (`prank_present`) | trap | Leave a gift box. Open it by stepping close and a spring glove launches you. | trigger radius 4 studs, stays 30 s, arms after 1 s, one use; knock 91.2 away, lift 36; stun 1 s | 12 s | no levels (kept only while winning) | Free presents on the arena floor are never free: walk around it. |
| Wobbly Jelly Pool (`wobbly_jelly_pool`) | trap | Pour a big pool of jelly. Everyone in it wobbles along slowly. | stays where it is placed (5 studs ahead), lasts 9 s, touch radius 9 studs; on touch (again every 1.5 s): slow 4 s | 12 s | no levels (kept only while winning) | It stays in one place for 9 seconds: go around, or jump tile to tile to cross. |
| Runaway Treadmill (`runaway_treadmill`) | trap | Place a treadmill. Step on it and you keep running the same way for 2 seconds. | trigger radius 4 studs, stays 30 s, arms after 1 s, one use; forced walk 2 s | 12 s | no levels (kept only while winning) | You can still jump, and it is easy to see: walk around it. |
| Mind Control Remote (`mind_control_remote`) | debuff | Make someone walk where you point for 2 seconds. | range 40 studs; forced walk 2 s | 12 s | no levels (kept only while winning) | Jump: you still control your jump button. |
| Gravity Flip (`gravity_flip`) | debuff | Everyone else floats up for a moment and comes down with flipped controls. | hits every enemy in the round; lift 70 straight up; flipped controls 3 s; wind-up 1 s | 12 s | no levels (kept only while winning) | The arena hums for 1 second first: stop on a solid tile and do not move until it ends. |
| Snow Globe (`snow_globe`) | debuff | Drop a giant snow globe two steps ahead. Everyone inside is frozen like a snowman. | radius 12 studs centred 14 studs ahead; freeze 2 s; wind-up 1 s | 12 s | no levels (kept only while winning) | A circle shows for 1 second: leave it, or be on a dark permanent tile. |

## Mythic

Spin chance 0.5%. Can also be bought directly.

| Item | Type | What it does | Numbers | Cooldown | Level 2 | Counter |
| --- | --- | --- | --- | --- | --- | --- |
| The Hand (`the_hand`) | knockback | A giant finger flicks everyone near you off the map. | radius 30 studs around the user; knock 115.2 away, lift 40; wind-up 0.8 s | 12 s | no levels (kept only while winning) | It winds up for a moment: get more than 4 tiles away. |
| Ban Hammer (`big_hammer`) | knockback | A huge hammer slams down ahead of you and sends everyone near it flying. | radius 12 studs centred 12 studs ahead; knock 115.2 away, lift 44; breaks 1 tile under the victim; wind-up 1 s | 12 s | no levels (kept only while winning) | A hammer shadow shows for 1 second: get out from under it. |
| Hurricane Hair Dryer (`hurricane_hair_dryer`) | knockback | A giant hair dryer blows everyone in front of you a very long way. | cone 40 studs long, 50 degrees wide; knock 105.6 along the aim, lift 30; wind-up 0.8 s | 12 s | no levels (kept only while winning) | It whirrs for almost a second and only blows forward: get behind it or to the side. |
| Delete Key (`delete_key`) | tiles | Erase a whole section of the layer in front of you. | disc of 37 tiles, 20 studs ahead; wind-up 1.2 s | 12 s | no levels (kept only while winning) | Permanent tiles survive it. Stand on one. |
| Elevator Shaft (`elevator_shaft`) | tiles | DING! Punch a 7-tile hole two steps ahead, straight down through 4 layers. | disc of 7 tiles, 4 layers deep, 14 studs ahead; wind-up 1.2 s | 12 s | no levels (kept only while winning) | The shaft is only one tile wide around its middle and shows for 1.2 seconds: step out. |
| Mega Zipper (`mega_zipper`) | tiles | Unzip a line of 8 tiles in front of you, through 2 layers. | line of 8 tiles, 2 layers deep, 7 studs ahead; wind-up 1 s | 12 s | no levels (kept only while winning) | The zip rattles for 1 second: step sideways out of the line. |
| Mega Trapdoor (`mega_trapdoor`) | trap | Hide a huge trapdoor. Step on it and 19 tiles drop away, two layers deep. | trigger radius 5 studs, stays 40 s, arms after 1.5 s, one use; breaks disc of 19 tiles, 2 layers deep under the victim | 12 s | no levels (kept only while winning) | It takes 1.5 seconds to set and has a visible handle: go around. Permanent tiles stay. |
| Bouncy Castle (`bouncy_castle`) | trap | Inflate a bouncy castle. Everyone who touches it gets bounced far away. | stays where it is placed (5 studs ahead), lasts 10 s, touch radius 10 studs; on touch (again every 1.5 s): knock 96 away, lift 40 | 12 s | no levels (kept only while winning) | It cannot move and deflates after 10 seconds: keep more than a tile away from it. |
| Nap Mat (`nap_mat`) | trap | Lay down a cosy mat. Step on it and you take a tiny nap. Zzz. | trigger radius 6 studs, stays 40 s, arms after 1.5 s, one use; stun 2.5 s | 12 s | no levels (kept only while winning) | A big blue mat is easy to see: walk around it, or cross where the floor is permanent. |
| Screen Off (`screen_off`) | debuff | Everyone else's screen goes silly for a few seconds. | hits every enemy in the round; silly screen overlay 3.5 s; wind-up 0.8 s | 12 s | no levels (kept only while winning) | You can still see your feet: stop on a safe tile and wait. |
| Wrong Way Wednesday (`wrong_way_wednesday`) | debuff | Everyone else's controls are flipped for a few seconds. | hits every enemy in the round; flipped controls 4 s; wind-up 1 s | 12 s | no levels (kept only while winning) | A sign pops up 1 second before: stop on a solid tile and stay still until it ends. |
| Group Photo (`group_photo`) | debuff | Say cheese! Everyone near you holds still for the photo. | radius 22 studs around the user; freeze 2.5 s; wind-up 1 s | 12 s | no levels (kept only while winning) | The camera counts down 1 second: get 3 tiles away, or pose on a dark permanent tile. |

## Divine

Robux only, never in the spin. Strongest tier: every item has a wind-up of at least 1 second, a 15 second cooldown instead of 12, and a counter that needs no item.

| Item | Type | What it does | Numbers | Cooldown | Level 2 | Counter |
| --- | --- | --- | --- | --- | --- | --- |
| Golden Mega Horn (`golden_mega_horn`) | knockback | The loudest honk ever. Everyone within 5 tiles of you is blown away. | radius 40 studs around the user; knock 144 away, lift 50; wind-up 1.5 s | 15 s | no levels (kept only while winning) | The horn glows for 1.5 seconds first: run more than 5 tiles away, or stand with lots of floor behind you. |
| Factory Reset (`factory_reset`) | tiles | Erase a giant circle of floor ahead of you, two layers deep. | disc of 37 tiles, 2 layers deep, 24 studs ahead; wind-up 1.5 s | 15 s | no levels (kept only while winning) | The circle flashes for 1.5 seconds: run out of it or stand on a dark permanent tile, which never breaks. |
| Cosmic Whoopee Cushion (`cosmic_whoopee_cushion`) | trap | A huge glowing cushion. Step on it and you rocket away while 7 tiles drop. | trigger radius 7 studs, stays 45 s, arms after 1.5 s, one use; knock 144 away, lift 60; breaks disc of 7 tiles under the victim | 15 s | no levels (kept only while winning) | It is the biggest, brightest thing on the floor and needs 1.5 seconds to inflate: never step on it. |
| Pause Button (`pause_button`) | debuff | Press pause. Everyone else is frozen for 2 seconds. | hits every enemy in the round; freeze 2 s; wind-up 1.5 s | 15 s | no levels (kept only while winning) | A pause sign counts down 1.5 seconds: stop on a solid or permanent tile. You are only in danger on a wobbling tile. |
| Puppet Show (`puppet_show`) | debuff | Everyone in front of you walks where you point for 2 seconds. | cone 45 studs long, 90 degrees wide; forced walk 2 s; wind-up 1.2 s | 15 s | no levels (kept only while winning) | Strings appear for 1.2 seconds and only reach forward: get behind the player or 6 tiles away. You can still jump. |

## Open points for the owner

- Level 2 for pure tile breakers: the game scales knock power, debuff time, range, radius and duration with level, but not tile patterns. Bonk Hammer, Squeaky Chicken Drop, Skill Issue Drill, Bottomless Pothole and Fake Tile therefore do not change at level 2 yet. Options: accept it, or add a small level bonus for breakers (for example a shorter wind-up or a longer reach) in the server code.
- Divine cooldown: set to 15 seconds so a paid item is used less often than a free one. Say so if it should be 12 like the rest.
- Thrown items pick their target the moment they are used. The counter is to stay out of the aim line or out of range, not to dodge in flight.
- Things that hit again and again (Ice Cream Floor, Bouncy Castle, Sigma Mode, the zones) sit below the knock guide for their rarity on purpose.

## Names to decide

- Uno Reverse Orb (`swap_orb`): contains the name of a trademarked card game. Suggested: "No U Orb".
- Ban Hammer (`big_hammer`): can read as a real Roblox ban, and it matches the name of a known Roblox gear item. In the game it is only a huge hammer, and its description says nothing about banning. Suggested: "Giga Hammer" or "Mega Mallet".
- Fat Stomp (`mega_stomp`): a body-size joke. Suggested: "Mega Stomp".
- Sigma Mode (`sigma_mode`) and Skill Issue Drill (`skill_issue_drill`): both use existing meme phrases. Phrases are not owned by anyone, but they date quickly. Possible: "Giga Mode", "Oopsie Drill".
- Design note, Toilet Vortex: draw it as a plain swirling whirlpool or drain. No toilet with a face or head, so it does not resemble any well-known character.
- Design note, Giant Goose: make it our own goose (own colours, own hat or prop). It must not look like the goose from any existing game.
- Design note, The Hand: a simple cartoon glove with a pointing finger. It must not resemble the floating hand characters from existing games.
