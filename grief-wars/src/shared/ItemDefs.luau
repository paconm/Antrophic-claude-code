--!strict
-- Every item in the game, as data. See Items.luau for the format.
-- Full sheets (numbers, level 2, counter) are in docs/ITEMS.md.

local K = 48 -- Common knockback, studs per second

return {
	-- Common ------------------------------------------------------------
	{
		id = "flying_slipper", name = "Flying Slipper", rarity = "Common", type = "knockback",
		desc = "Throw a slipper. Whoever it hits gets shoved.",
		counter = "It flies straight: step sideways.",
		effect = { kind = "projectile", range = 40, radius = 2.5, speed = 80, payload = { knock = { power = K, up = 18, dir = "aim" } } },
	},
	{
		id = "bonk_hammer", name = "Bonk Hammer", rarity = "Common", type = "tiles",
		desc = "Bonk the tile in front of you. It breaks.",
		counter = "Keep moving; it only hits one tile right in front.",
		effect = { kind = "breaker", at = 7, pattern = { shape = "single", size = 0, layers = 1 } },
	},
	{
		id = "banana_peel", name = "Banana Peel", rarity = "Common", type = "trap",
		desc = "Drop a peel. The first one to step on it slides away.",
		counter = "It is bright yellow: walk around it.",
		effect = { kind = "trap", radius = 3, life = 20, arm = 0.8, at = 0, payload = { knock = { power = K * 0.8, up = 10, dir = "aim" }, debuff = { kind = "stun", dur = 0.6 } } },
	},
	-- Rare --------------------------------------------------------------
	{
		id = "yoink_hook", name = "Yoink Hook", rarity = "Rare", type = "knockback",
		desc = "Hook someone and yank them toward you.",
		counter = "Stand so there is floor between you and the hooker.",
		effect = { kind = "projectile", range = 45, radius = 2.5, speed = 110, payload = { knock = { power = K * 1.3, up = 22, dir = "toward" } } },
	},
	{
		id = "skill_issue_drill", name = "Skill Issue Drill", rarity = "Rare", type = "tiles",
		desc = "Drill a line of 3 tiles in front of you.",
		counter = "Do not stand in a straight line with the driller.",
		effect = { kind = "breaker", at = 7, pattern = { shape = "line", size = 3, layers = 1 } },
	},
	{
		id = "lag_spike_dart", name = "Lag Spike Dart", rarity = "Rare", type = "debuff",
		desc = "Hit someone with a dart: their controls are flipped.",
		counter = "Stop moving until it wears off.",
		effect = { kind = "projectile", range = 45, radius = 2.5, speed = 120, payload = { debuff = { kind = "invert", dur = 3.5 } } },
	},
	-- Epic --------------------------------------------------------------
	{
		id = "boxing_glove_cannon", name = "Boxing Glove Cannon", rarity = "Epic", type = "knockback",
		desc = "A giant glove punches everyone in front of you.",
		counter = "Get behind the cannon or jump as it fires.",
		effect = { kind = "cone", range = 22, angle = 50, payload = { knock = { power = K * 1.7, up = 26, dir = "aim" } } },
	},
	{
		id = "mega_stomp", name = "Fat Stomp", rarity = "Epic", type = "tiles",
		desc = "Stomp: the ring of tiles around you breaks.",
		counter = "Stay two tiles away, or jump toward the stomper's tile.",
		effect = { kind = "breaker", at = 0, pattern = { shape = "ring", size = 1, layers = 1 } },
	},
	{
		id = "buffering_ray", name = "Buffering Ray", rarity = "Epic", type = "debuff",
		desc = "Freeze someone in place while their tile breaks.",
		counter = "Stand on a dark permanent tile when you see the ray charge.",
		effect = { kind = "projectile", range = 40, radius = 2.5, speed = 140, payload = { debuff = { kind = "freeze", dur = 1.6 } } },
	},
	-- Legendary ---------------------------------------------------------
	{
		id = "orbital_slipper", name = "Orbital Slipper", rarity = "Legendary", type = "tiles",
		desc = "A slipper from space punches a hole through 2 layers.",
		counter = "A shadow shows where it lands for 1 second: run.",
		effect = { kind = "breaker", at = 14, delay = 1, pattern = { shape = "disc", size = 1, layers = 2 } },
	},
	{
		id = "giant_goose", name = "Giant Goose", rarity = "Legendary", type = "knockback",
		desc = "A huge goose chases the nearest player and honks them away.",
		counter = "It is slower than you: keep running, or lead it to someone else.",
		effect = { kind = "roamer", speed = 14, life = 8, radius = 5, seek = true, payload = { knock = { power = K * 1.8, up = 30, dir = "away" } } },
	},
	{
		id = "mind_control_remote", name = "Mind Control Remote", rarity = "Legendary", type = "debuff",
		desc = "Make someone walk where you point for 2 seconds.",
		counter = "Jump: you still control your jump button.",
		effect = { kind = "projectile", range = 40, radius = 3, speed = 200, payload = { debuff = { kind = "walk", dur = 2 } } },
	},
	-- Mythic ------------------------------------------------------------
	{
		id = "delete_key", name = "Delete Key", rarity = "Mythic", type = "tiles",
		desc = "Erase a whole section of the layer in front of you.",
		counter = "Permanent tiles survive it. Stand on one.",
		effect = { kind = "breaker", at = 20, delay = 1.2, pattern = { shape = "disc", size = 3, layers = 1 } },
	},
	{
		id = "the_hand", name = "The Hand", rarity = "Mythic", type = "knockback",
		desc = "A giant finger flicks everyone near you off the map.",
		counter = "It winds up for a moment: get more than 4 tiles away.",
		effect = { kind = "blast", at = 0, radius = 30, delay = 0.8, payload = { knock = { power = K * 2.4, up = 40, dir = "away" } } },
	},
	{
		id = "screen_off", name = "Screen Off", rarity = "Mythic", type = "debuff",
		desc = "Everyone else's screen goes silly for a few seconds.",
		counter = "You can still see your feet: stop on a safe tile and wait.",
		effect = { kind = "global", payload = { debuff = { kind = "blind", dur = 3.5 } } },
	},
}
