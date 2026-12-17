--!strict
-- Every item in the game, as data. See Items.luau for the format.
-- Full sheets (numbers, level 2, counter) are in docs/ITEMS.md.
--
-- Balance guide: knock Common K, Rare 1.3K, Epic 1.7K, Legendary 1.8-2K, Mythic 2.4K.
-- Things that hit again and again (zones, auras, roamers that stay) sit below the guide on purpose.
-- No item sets a cooldown below Config.Items.Cooldown. Only Divine items set a longer one.

local K = 48 -- Common knockback, studs per second
local DIVINE_COOLDOWN = 15

return {
	-- Common ------------------------------------------------------------
	{
		id = "flying_slipper", name = "Flying Slipper", rarity = "Common", type = "knockback",
		desc = "Throw a slipper. Whoever it hits gets shoved.",
		counter = "It only flies straight and 5 tiles far: stay out of line or far away.",
		effect = { kind = "projectile", range = 40, radius = 2.5, speed = 80, payload = { knock = { power = K, up = 18, dir = "aim" } } },
	},
	{
		id = "air_horn", name = "Air Horn", rarity = "Common", type = "knockback",
		desc = "HONK! Everyone right in front of you gets pushed back.",
		counter = "Short reach (under 2 tiles): keep your distance or get behind the honker.",
		effect = { kind = "cone", range = 14, angle = 70, payload = { knock = { power = K * 0.9, up = 14, dir = "away" } } },
	},
	{
		id = "pool_noodle_spin", name = "Pool Noodle Spin", rarity = "Common", type = "knockback",
		desc = "Spin with a pool noodle. Players next to you get bopped away.",
		counter = "It only reaches one tile around the spinner: do not hug them.",
		effect = { kind = "blast", at = 0, radius = 9, payload = { knock = { power = K * 0.8, up = 14, dir = "away" } } },
	},
	{
		id = "bonk_hammer", name = "Bonk Hammer", rarity = "Common", type = "tiles",
		desc = "Bonk the tile in front of you. It breaks.",
		counter = "Keep moving; it only hits one tile right in front.",
		effect = { kind = "breaker", at = 7, pattern = { shape = "single", size = 0, layers = 1 } },
	},
	{
		id = "squeaky_chicken_drop", name = "Squeaky Chicken Drop", rarity = "Common", type = "tiles",
		desc = "A rubber chicken drops from the sky and breaks one tile two steps away.",
		counter = "A shadow shows the tile for almost a second: step off it.",
		effect = { kind = "breaker", at = 16, delay = 0.8, pattern = { shape = "single", size = 0, layers = 1 } },
	},
	{
		id = "nibble_hamster", name = "Nibble Hamster", rarity = "Common", type = "tiles",
		desc = "Throw a hungry hamster. It nibbles away the tile under whoever it hits.",
		counter = "Short throw (under 4 tiles). Hop to the next tile as soon as yours wobbles.",
		effect = { kind = "projectile", range = 28, radius = 2.5, speed = 70, payload = { breakUnder = { shape = "single", size = 0, layers = 1 } } },
	},
	{
		id = "banana_peel", name = "Banana Peel", rarity = "Common", type = "trap",
		desc = "Drop a peel. The first one to step on it slides away.",
		counter = "It is bright yellow: walk around it.",
		effect = { kind = "trap", radius = 3, life = 20, arm = 0.8, at = 0, payload = { knock = { power = K * 0.8, up = 10, dir = "aim" }, debuff = { kind = "stun", dur = 0.6 } } },
	},
	{
		id = "whoopee_spring", name = "Whoopee Spring", rarity = "Common", type = "trap",
		desc = "Hide a squeaky spring. Step on it and BOING, you bounce forward.",
		counter = "You can see it on the floor: jump over it or walk around.",
		effect = { kind = "trap", radius = 3, life = 20, arm = 0.8, at = 0, payload = { knock = { power = K * 0.6, up = 46, dir = "aim" } } },
	},
	{
		id = "bubblegum_puddle", name = "Bubblegum Puddle", rarity = "Common", type = "trap",
		desc = "Drop pink gum. Whoever steps in it walks slowly for a bit.",
		counter = "Bright pink puddle: go around. If stuck, jump from tile to tile.",
		effect = { kind = "trap", radius = 3.5, life = 20, arm = 0.8, at = 0, payload = { debuff = { kind = "slow", dur = 3 } } },
	},
	{
		id = "stink_cloud", name = "Stink Cloud", rarity = "Common", type = "debuff",
		desc = "Leave a green cloud. Anyone inside gets stink squiggles all over their screen.",
		counter = "The cloud stays in one place: walk around it or straight out of it.",
		effect = { kind = "roamer", speed = 0, life = 6, radius = 6, seek = false, payload = { debuff = { kind = "blind", dur = 2 } } },
	},
	{
		id = "tickle_feather", name = "Tickle Feather", rarity = "Common", type = "debuff",
		desc = "Throw a feather. Whoever it hits giggles and cannot move for a second.",
		counter = "It flies straight: stay out of line, and do not stop on a wobbling tile.",
		effect = { kind = "projectile", range = 36, radius = 2.5, speed = 90, payload = { debuff = { kind = "stun", dur = 1 } } },
	},
	{
		id = "confetti_popper", name = "Confetti Popper", rarity = "Common", type = "debuff",
		desc = "POP! Players in front of you get confetti all over their screen.",
		counter = "Very short reach: stay back. If hit, stand still on a safe tile for 2 seconds.",
		effect = { kind = "cone", range = 12, angle = 60, payload = { debuff = { kind = "blind", dur = 2 } } },
	},

	-- Rare --------------------------------------------------------------
	{
		id = "yoink_hook", name = "Yoink Hook", rarity = "Rare", type = "knockback",
		desc = "Hook someone and yank them toward you.",
		counter = "Stand so there is floor between you and the hooker.",
		effect = { kind = "projectile", range = 45, radius = 2.5, speed = 110, payload = { knock = { power = K * 1.3, up = 22, dir = "toward" } } },
	},
	{
		id = "fridge_magnet", name = "Fridge Magnet", rarity = "Rare", type = "knockback",
		desc = "Hold up a giant magnet. Everyone nearby gets pulled toward you.",
		counter = "It hums for half a second first: step out of reach (2 tiles) or keep floor between you.",
		effect = { kind = "blast", at = 0, radius = 18, delay = 0.5, payload = { knock = { power = K * 1.2, up = 16, dir = "toward" } } },
	},
	{
		id = "swap_orb", name = "Uno Reverse Orb", rarity = "Rare", type = "knockback",
		desc = "Hit someone with the orb and you two swap places.",
		counter = "Stay away from players standing on wobbling tiles or near holes.",
		effect = { kind = "swap", range = 40, radius = 3 },
	},
	{
		id = "skill_issue_drill", name = "Skill Issue Drill", rarity = "Rare", type = "tiles",
		desc = "Drill a line of 3 tiles in front of you.",
		counter = "Do not stand in a straight line with the driller.",
		effect = { kind = "breaker", at = 7, pattern = { shape = "line", size = 3, layers = 1 } },
	},
	{
		id = "bottomless_pothole", name = "Bottomless Pothole", rarity = "Rare", type = "tiles",
		desc = "Break the tile in front of you AND the one right below it.",
		counter = "Only one tile wide: keep moving and do not let them stand next to you.",
		effect = { kind = "breaker", at = 7, pattern = { shape = "single", size = 0, layers = 2 } },
	},
	{
		id = "sneaky_mole", name = "Sneaky Mole", rarity = "Rare", type = "tiles",
		desc = "Send a mole. It digs out the tile under whoever it reaches, and the next one too.",
		counter = "Jump sideways when your tile wobbles; the mole only digs in a straight line.",
		effect = { kind = "projectile", range = 40, radius = 2.5, speed = 80, payload = { breakUnder = { shape = "line", size = 2, layers = 1 } } },
	},
	{
		id = "ice_cream_floor", name = "Ice Cream Floor", rarity = "Rare", type = "trap",
		desc = "Splat! A slippery ice cream patch. Everyone on it slides the way you aimed.",
		counter = "The patch stays put and melts after 8 seconds: walk around it.",
		effect = { kind = "roamer", speed = 0, life = 8, radius = 7, seek = false, payload = { knock = { power = K, up = 6, dir = "aim" } } },
	},
	{
		id = "fake_tile", name = "Fake Tile", rarity = "Rare", type = "trap",
		desc = "Place a fake tile marker. The first player to step there drops straight through.",
		counter = "It has a marker you can spot: look before you step, or jump over it.",
		effect = { kind = "trap", radius = 3, life = 30, arm = 1, at = 0, payload = { breakUnder = { shape = "single", size = 0, layers = 1 } } },
	},
	{
		id = "squeaky_duck", name = "Squeaky Duck", rarity = "Rare", type = "trap",
		desc = "Leave a rubber duck. Step on it and SQUEAK, you get launched away.",
		counter = "A yellow duck on a grey floor is easy to see: do not step on it.",
		effect = { kind = "trap", radius = 3, life = 25, arm = 0.8, at = 0, payload = { knock = { power = K * 1.3, up = 26, dir = "away" } } },
	},
	{
		id = "lag_spike_dart", name = "Lag Spike Dart", rarity = "Rare", type = "debuff",
		desc = "Hit someone with a dart: their controls are flipped.",
		counter = "Stop moving until it wears off.",
		effect = { kind = "projectile", range = 45, radius = 2.5, speed = 120, payload = { debuff = { kind = "invert", dur = 3.5 } } },
	},
	{
		id = "syrup_sprinkler", name = "Syrup Sprinkler", rarity = "Rare", type = "debuff",
		desc = "Spray sticky syrup. Players in front of you walk slowly.",
		counter = "Reaches 2 tiles: stay back. If sticky, jump between tiles instead of walking.",
		effect = { kind = "cone", range = 18, angle = 60, payload = { debuff = { kind = "slow", dur = 4 } } },
	},
	{
		id = "cream_pie_launcher", name = "Cream Pie Launcher", rarity = "Rare", type = "debuff",
		desc = "Launch a pie. Whoever it hits gets whipped cream all over their screen.",
		counter = "It flies straight: stay out of line. If hit, stand still on a safe tile.",
		effect = { kind = "projectile", range = 40, radius = 2.5, speed = 90, payload = { debuff = { kind = "blind", dur = 2.5 } } },
	},

	-- Epic --------------------------------------------------------------
	{
		id = "boxing_glove_cannon", name = "Boxing Glove Cannon", rarity = "Epic", type = "knockback",
		desc = "A giant glove punches everyone in front of you.",
		counter = "Get behind the cannon or stay more than 3 tiles away.",
		effect = { kind = "cone", range = 22, angle = 50, payload = { knock = { power = K * 1.7, up = 26, dir = "aim" } } },
	},
	{
		id = "leaf_blower_tornado", name = "Leaf Blower Tornado", rarity = "Epic", type = "knockback",
		desc = "Blow a small tornado forward. It sucks players in and spits them out.",
		counter = "It moves in a straight line, slower than you walk: step out of its path.",
		effect = { kind = "roamer", speed = 10, life = 5, radius = 5, seek = false, pull = 12, payload = { knock = { power = K * 1.5, up = 28, dir = "away" } } },
	},
	{
		id = "mega_tuba", name = "Mega Tuba", rarity = "Epic", type = "knockback",
		desc = "Play one huge note. Everyone around you gets blown away.",
		counter = "The tuba puffs up for half a second: get 2 tiles away from the player.",
		effect = { kind = "blast", at = 0, radius = 14, delay = 0.5, payload = { knock = { power = K * 1.7, up = 28, dir = "away" } } },
	},
	{
		id = "mega_stomp", name = "Fat Stomp", rarity = "Epic", type = "tiles",
		desc = "Stomp: the ring of tiles around you breaks.",
		counter = "Stay two tiles away, or jump toward the stomper's tile.",
		effect = { kind = "breaker", at = 0, pattern = { shape = "ring", size = 1, layers = 1 } },
	},
	{
		id = "hole_punch", name = "Hole Punch", rarity = "Epic", type = "tiles",
		desc = "A giant office hole punch stamps out 7 tiles two steps ahead of you.",
		counter = "A round shadow shows the spot for almost a second: run out of it.",
		effect = { kind = "breaker", at = 16, delay = 0.8, pattern = { shape = "disc", size = 1, layers = 1 } },
	},
	{
		id = "unzipper", name = "The Unzipper", rarity = "Epic", type = "tiles",
		desc = "Unzip the floor: a line of 5 tiles in front of you opens up.",
		counter = "The zip rattles for half a second: step sideways out of the line.",
		effect = { kind = "breaker", at = 7, delay = 0.5, pattern = { shape = "line", size = 5, layers = 1 } },
	},
	{
		id = "toilet_vortex", name = "Toilet Vortex", rarity = "Epic", type = "trap",
		desc = "A swirling whirlpool pulls players in. Reach the middle and you get flushed down a tile.",
		counter = "It stays in one spot for 6 seconds: walk away from it, the pull is gentle.",
		effect = { kind = "roamer", speed = 0, life = 6, radius = 3.5, seek = false, pull = 16, payload = { debuff = { kind = "stun", dur = 1 }, breakUnder = { shape = "single", size = 0, layers = 1 } } },
	},
	{
		id = "decoy_npc", name = "Decoy NPC", rarity = "Epic", type = "trap",
		desc = "A fake player walks forward. Bump into it and it bonks you away.",
		counter = "It walks in a straight line and never turns or jumps: stay out of its way.",
		effect = { kind = "roamer", speed = 8, life = 10, radius = 4, seek = false, payload = { knock = { power = K * 1.6, up = 26, dir = "away" }, debuff = { kind = "stun", dur = 0.8 } } },
	},
	{
		id = "trapdoor_rug", name = "Trapdoor Rug", rarity = "Epic", type = "trap",
		desc = "Roll out a fancy rug. Step on it and 7 tiles drop away.",
		counter = "A rug in the middle of the arena is suspicious: walk around it.",
		effect = { kind = "trap", radius = 4, life = 25, arm = 1, at = 0, payload = { breakUnder = { shape = "disc", size = 1, layers = 1 } } },
	},
	{
		id = "buffering_ray", name = "Buffering Ray", rarity = "Epic", type = "debuff",
		desc = "Freeze someone in place while their tile breaks.",
		counter = "Stay out of line with the ray, and rest on dark permanent tiles.",
		effect = { kind = "projectile", range = 40, radius = 2.5, speed = 140, payload = { debuff = { kind = "freeze", dur = 1.6 } } },
	},
	{
		id = "dance_floor_disco_ball", name = "Dance Floor Disco Ball", rarity = "Epic", type = "debuff",
		desc = "Disco time! Everyone near you dances and their controls are flipped.",
		counter = "The ball spins up for a moment: get 2 tiles away, or stand still until it ends.",
		effect = { kind = "blast", at = 0, radius = 16, delay = 0.6, payload = { debuff = { kind = "invert", dur = 4 } } },
	},
	{
		id = "sticker_bomb", name = "Sticker Bomb", rarity = "Epic", type = "debuff",
		desc = "Toss a sticker bomb. Everyone near it gets stickers all over their screen.",
		counter = "A circle shows where it pops for almost a second: leave the circle.",
		effect = { kind = "blast", at = 14, radius = 10, delay = 0.8, payload = { debuff = { kind = "blind", dur = 3 } } },
	},

	-- Legendary ---------------------------------------------------------
	{
		id = "giant_goose", name = "Giant Goose", rarity = "Legendary", type = "knockback",
		desc = "A huge goose chases the nearest player and honks them away.",
		counter = "It is slower than you: keep running, or lead it to someone else.",
		effect = { kind = "roamer", speed = 14, life = 8, radius = 5, seek = true, payload = { knock = { power = K * 1.8, up = 30, dir = "away" } } },
	},
	{
		id = "sigma_mode", name = "Sigma Mode", rarity = "Legendary", type = "knockback",
		desc = "Become a giant for 6 seconds. Nobody can push you, and you bump everyone near you.",
		counter = "Giants still fall: break the tile under them, and stay more than a tile away.",
		effect = { kind = "buff", buff = { kind = "giant", dur = 6, auraRadius = 8, aura = { knock = { power = K * 1.2, up = 16, dir = "away" } } } },
	},
	{
		id = "sofa_from_above", name = "Sofa From Above", rarity = "Legendary", type = "knockback",
		desc = "A comfy sofa lands two steps ahead and shoves everyone near it away.",
		counter = "A sofa-shaped shadow shows for 1 second: get out of it.",
		effect = { kind = "blast", at = 14, radius = 14, delay = 1, payload = { knock = { power = K * 1.9, up = 34, dir = "away" } } },
	},
	{
		id = "orbital_slipper", name = "Orbital Slipper", rarity = "Legendary", type = "tiles",
		desc = "A slipper from space punches a hole through 2 layers.",
		counter = "A shadow shows where it lands for 1 second: run.",
		effect = { kind = "breaker", at = 14, delay = 1, pattern = { shape = "disc", size = 1, layers = 2 } },
	},
	{
		id = "double_decker_drill", name = "Double Decker Drill", rarity = "Legendary", type = "tiles",
		desc = "Drill a line of 6 tiles in front of you, through 2 layers.",
		counter = "It revs for almost a second: step sideways out of the line.",
		effect = { kind = "breaker", at = 7, delay = 0.8, pattern = { shape = "line", size = 6, layers = 2 } },
	},
	{
		id = "donut_hole", name = "Donut Hole", rarity = "Legendary", type = "tiles",
		desc = "Break a big ring of 12 tiles around you, like a donut.",
		counter = "The ring glows for almost a second: step closer to the player or further out.",
		effect = { kind = "breaker", at = 0, delay = 0.8, pattern = { shape = "ring", size = 2, layers = 1 } },
	},
	{
		id = "prank_present", name = "Prank Present", rarity = "Legendary", type = "trap",
		desc = "Leave a gift box. Open it by stepping close and a spring glove launches you.",
		counter = "Free presents on the arena floor are never free: walk around it.",
		effect = { kind = "trap", radius = 4, life = 30, arm = 1, at = 0, payload = { knock = { power = K * 1.9, up = 36, dir = "away" }, debuff = { kind = "stun", dur = 1 } } },
	},
	{
		id = "wobbly_jelly_pool", name = "Wobbly Jelly Pool", rarity = "Legendary", type = "trap",
		desc = "Pour a big pool of jelly. Everyone in it wobbles along slowly.",
		counter = "It stays in one place for 9 seconds: go around, or jump tile to tile to cross.",
		effect = { kind = "roamer", speed = 0, life = 9, radius = 9, seek = false, payload = { debuff = { kind = "slow", dur = 4 } } },
	},
	{
		id = "runaway_treadmill", name = "Runaway Treadmill", rarity = "Legendary", type = "trap",
		desc = "Place a treadmill. Step on it and you keep running the same way for 2 seconds.",
		counter = "You can still jump, and it is easy to see: walk around it.",
		effect = { kind = "trap", radius = 4, life = 30, arm = 1, at = 0, payload = { debuff = { kind = "walk", dur = 2 } } },
	},
	{
		id = "mind_control_remote", name = "Mind Control Remote", rarity = "Legendary", type = "debuff",
		desc = "Make someone walk where you point for 2 seconds.",
		counter = "Jump: you still control your jump button.",
		effect = { kind = "projectile", range = 40, radius = 3, speed = 200, payload = { debuff = { kind = "walk", dur = 2 } } },
	},
	{
		id = "gravity_flip", name = "Gravity Flip", rarity = "Legendary", type = "debuff",
		desc = "Everyone else floats up for a moment and comes down with flipped controls.",
		counter = "The arena hums for 1 second first: stop on a solid tile and do not move until it ends.",
		effect = { kind = "global", delay = 1, payload = { knock = { power = 0, up = 70, dir = "up" }, debuff = { kind = "invert", dur = 3 } } },
	},
	{
		id = "snow_globe", name = "Snow Globe", rarity = "Legendary", type = "debuff",
		desc = "Drop a giant snow globe two steps ahead. Everyone inside is frozen like a snowman.",
		counter = "A circle shows for 1 second: leave it, or be on a dark permanent tile.",
		effect = { kind = "blast", at = 14, radius = 12, delay = 1, payload = { debuff = { kind = "freeze", dur = 2 } } },
	},

	-- Mythic ------------------------------------------------------------
	{
		id = "the_hand", name = "The Hand", rarity = "Mythic", type = "knockback",
		desc = "A giant finger flicks everyone near you off the map.",
		counter = "It winds up for a moment: get more than 4 tiles away.",
		effect = { kind = "blast", at = 0, radius = 30, delay = 0.8, payload = { knock = { power = K * 2.4, up = 40, dir = "away" } } },
	},
	{
		id = "big_hammer", name = "Ban Hammer", rarity = "Mythic", type = "knockback",
		desc = "A huge hammer slams down ahead of you and sends everyone near it flying.",
		counter = "A hammer shadow shows for 1 second: get out from under it.",
		effect = { kind = "blast", at = 12, radius = 12, delay = 1, payload = { knock = { power = K * 2.4, up = 44, dir = "away" }, breakUnder = { shape = "single", size = 0, layers = 1 } } },
	},
	{
		id = "hurricane_hair_dryer", name = "Hurricane Hair Dryer", rarity = "Mythic", type = "knockback",
		desc = "A giant hair dryer blows everyone in front of you a very long way.",
		counter = "It whirrs for almost a second and only blows forward: get behind it or to the side.",
		effect = { kind = "cone", range = 40, angle = 50, delay = 0.8, payload = { knock = { power = K * 2.2, up = 30, dir = "aim" } } },
	},
	{
		id = "delete_key", name = "Delete Key", rarity = "Mythic", type = "tiles",
		desc = "Erase a whole section of the layer in front of you.",
		counter = "Permanent tiles survive it. Stand on one.",
		effect = { kind = "breaker", at = 20, delay = 1.2, pattern = { shape = "disc", size = 3, layers = 1 } },
	},
	{
		id = "elevator_shaft", name = "Elevator Shaft", rarity = "Mythic", type = "tiles",
		desc = "DING! Punch a 7-tile hole two steps ahead, straight down through 4 layers.",
		counter = "The shaft is only one tile wide around its middle and shows for 1.2 seconds: step out.",
		effect = { kind = "breaker", at = 14, delay = 1.2, pattern = { shape = "disc", size = 1, layers = 4 } },
	},
	{
		id = "mega_zipper", name = "Mega Zipper", rarity = "Mythic", type = "tiles",
		desc = "Unzip a line of 8 tiles in front of you, through 2 layers.",
		counter = "The zip rattles for 1 second: step sideways out of the line.",
		effect = { kind = "breaker", at = 7, delay = 1, pattern = { shape = "line", size = 8, layers = 2 } },
	},
	{
		id = "mega_trapdoor", name = "Mega Trapdoor", rarity = "Mythic", type = "trap",
		desc = "Hide a huge trapdoor. Step on it and 19 tiles drop away, two layers deep.",
		counter = "It takes 1.5 seconds to set and has a visible handle: go around. Permanent tiles stay.",
		effect = { kind = "trap", radius = 5, life = 40, arm = 1.5, at = 0, payload = { breakUnder = { shape = "disc", size = 2, layers = 2 } } },
	},
	{
		id = "bouncy_castle", name = "Bouncy Castle", rarity = "Mythic", type = "trap",
		desc = "Inflate a bouncy castle. Everyone who touches it gets bounced far away.",
		counter = "It cannot move and deflates after 10 seconds: keep more than a tile away from it.",
		effect = { kind = "roamer", speed = 0, life = 10, radius = 10, seek = false, payload = { knock = { power = K * 2, up = 40, dir = "away" } } },
	},
	{
		id = "nap_mat", name = "Nap Mat", rarity = "Mythic", type = "trap",
		desc = "Lay down a cosy mat. Step on it and you take a tiny nap. Zzz.",
		counter = "A big blue mat is easy to see: walk around it, or cross where the floor is permanent.",
		effect = { kind = "trap", radius = 6, life = 40, arm = 1.5, at = 0, payload = { debuff = { kind = "stun", dur = 2.5 } } },
	},
	{
		id = "screen_off", name = "Screen Off", rarity = "Mythic", type = "debuff",
		desc = "Everyone else's screen goes silly for a few seconds.",
		counter = "You can still see your feet: stop on a safe tile and wait.",
		effect = { kind = "global", delay = 0.8, payload = { debuff = { kind = "blind", dur = 3.5 } } },
	},
	{
		id = "wrong_way_wednesday", name = "Wrong Way Wednesday", rarity = "Mythic", type = "debuff",
		desc = "Everyone else's controls are flipped for a few seconds.",
		counter = "A sign pops up 1 second before: stop on a solid tile and stay still until it ends.",
		effect = { kind = "global", delay = 1, payload = { debuff = { kind = "invert", dur = 4 } } },
	},
	{
		id = "group_photo", name = "Group Photo", rarity = "Mythic", type = "debuff",
		desc = "Say cheese! Everyone near you holds still for the photo.",
		counter = "The camera counts down 1 second: get 3 tiles away, or pose on a dark permanent tile.",
		effect = { kind = "blast", at = 0, radius = 22, delay = 1, payload = { debuff = { kind = "freeze", dur = 2.5 } } },
	},

	-- Divine (Robux only) -------------------------------------------------
	-- Every Divine item has a wind-up of at least 1 second and a longer cooldown.
	{
		id = "golden_mega_horn", name = "Golden Mega Horn", rarity = "Divine", type = "knockback", cooldown = DIVINE_COOLDOWN,
		desc = "The loudest honk ever. Everyone within 5 tiles of you is blown away.",
		counter = "The horn glows for 1.5 seconds first: run more than 5 tiles away, or stand with lots of floor behind you.",
		effect = { kind = "blast", at = 0, radius = 40, delay = 1.5, payload = { knock = { power = K * 3, up = 50, dir = "away" } } },
	},
	{
		id = "factory_reset", name = "Factory Reset", rarity = "Divine", type = "tiles", cooldown = DIVINE_COOLDOWN,
		desc = "Erase a giant circle of floor ahead of you, two layers deep.",
		counter = "The circle flashes for 1.5 seconds: run out of it or stand on a dark permanent tile, which never breaks.",
		effect = { kind = "breaker", at = 24, delay = 1.5, pattern = { shape = "disc", size = 3, layers = 2 } },
	},
	{
		id = "cosmic_whoopee_cushion", name = "Cosmic Whoopee Cushion", rarity = "Divine", type = "trap", cooldown = DIVINE_COOLDOWN,
		desc = "A huge glowing cushion. Step on it and you rocket away while 7 tiles drop.",
		counter = "It is the biggest, brightest thing on the floor and needs 1.5 seconds to inflate: never step on it.",
		effect = { kind = "trap", radius = 7, life = 45, arm = 1.5, at = 0, payload = { knock = { power = K * 3, up = 60, dir = "away" }, breakUnder = { shape = "disc", size = 1, layers = 1 } } },
	},
	{
		id = "pause_button", name = "Pause Button", rarity = "Divine", type = "debuff", cooldown = DIVINE_COOLDOWN,
		desc = "Press pause. Everyone else is frozen for 2 seconds.",
		counter = "A pause sign counts down 1.5 seconds: stop on a solid or permanent tile. You are only in danger on a wobbling tile.",
		effect = { kind = "global", delay = 1.5, payload = { debuff = { kind = "freeze", dur = 2 } } },
	},
	{
		id = "puppet_show", name = "Puppet Show", rarity = "Divine", type = "debuff", cooldown = DIVINE_COOLDOWN,
		desc = "Everyone in front of you walks where you point for 2 seconds.",
		counter = "Strings appear for 1.2 seconds and only reach forward: get behind the player or 6 tiles away. You can still jump.",
		effect = { kind = "cone", range = 45, angle = 90, delay = 1.2, payload = { debuff = { kind = "walk", dur = 2 } } },
	},
}
