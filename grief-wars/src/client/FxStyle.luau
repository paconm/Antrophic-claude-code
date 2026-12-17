--!strict
-- FxStyle: what every item's effect looks like, as data.
--
-- An effect is chosen from four things, so all 65 items read differently without 65 scripts:
--   1. effect.kind (ItemDefs)   which choreography: projectile, cone, blast, breaker, trap, swap, buff, global, roamer
--   2. rarity                   colour (Config.RarityColors), debris shape, size and how big the moment is
--   3. the item's row below     its own colour, prop (the thing you see) and verb (how it lands)
--   4. fx hints from ItemDefs   delay (wind-up), radius, range, angle, tile pattern, debuff kind, knock direction
-- An item that is missing from ITEMS still gets a full effect from its kind and type (and one warning).
--
--   Style.of(itemId) -> Look                  everything the choreography needs
--   Style.prop(look, cframe, scale) -> Prop?  the thing itself, from 1-3 pooled parts
--   Style.move(prop, seconds, cframe, stretch?, style?, direction?)     Style.drop(prop, after?)
--   Style.shards(look, position, count, reach?)   debris in the rarity's own part shape

local Ui = require(script.Parent.Ui)
local Kit = require(script.Parent.FxKit)

local Style = {}

export type Look = {
	id: string,
	rarity: string,
	rank: number, -- 1 Common .. 6 Divine
	color: Color3, -- the rarity colour: rings, debris, emblem
	tint: Color3, -- the item's own colour: the prop
	accent: Color3, -- white, or gold for Divine (black and gold on top of its rarity colour)
	shape: Enum.PartType,
	stretch: Vector3,
	prop: string,
	verb: string,
	kind: string,
	type: string,
	effect: { [string]: any },
	debuff: string?,
	breaks: { [string]: any }?, -- the tile pattern it breaks, if any
}
export type Prop = { parts: { Part }, offsets: { CFrame }, sizes: { Vector3 } }

local GOLD = Color3.fromRGB(255, 205, 60)
Style.GOLD = GOLD

-- Rarity -> rank, and the part that stands in for its shape as debris:
-- circle = ball, diamond = flat turned square, triangle = flat wedge, star = spinning ray,
-- crown = pointed spike, sunburst = long thin ray. The exact shape is on the emblem (FxMarks).
local RARITY: { [string]: { any } } = {
	Common = { 1, Enum.PartType.Ball, Vector3.new(1, 1, 1) },
	Rare = { 2, Enum.PartType.Block, Vector3.new(1, 1, 0.3) },
	Epic = { 3, Enum.PartType.Wedge, Vector3.new(0.3, 1.1, 1.1) },
	Legendary = { 4, Enum.PartType.Block, Vector3.new(1.8, 0.35, 0.35) },
	Mythic = { 5, Enum.PartType.CornerWedge, Vector3.new(0.9, 1.5, 0.9) },
	Divine = { 6, Enum.PartType.Block, Vector3.new(2.6, 0.25, 0.25) },
}

-- Props: pieces are { shape, size, offset, dark? }. Chunky and simple: they are on screen for
-- under a second at 6-10 tiles' distance. Art-pass meshes replace these by name.
local B, S, C, W = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Wedge
local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end
local PROPS: { [string]: { { any } } } = {
	ball = { { S, v(2.2, 2.2, 2.2), v(0, 0, 0) } },
	shoe = { { B, v(1.4, 0.7, 3), v(0, 0, 0) }, { S, v(1.5, 1.5, 1.5), v(0, 0.5, 0.8) } },
	hammer = { { C, v(2.6, 2, 2), v(0, 1.6, 0) }, { B, v(0.5, 3, 0.5), v(0, 0, 0), true } },
	horn = { { W, v(1.6, 1.6, 2.6), v(0, 0, -0.6) }, { S, v(1.1, 1.1, 1.1), v(0, 0, 1), true } },
	post = { { B, v(0.8, 3.2, 0.8), v(0, 0, 0) }, { S, v(1.2, 1.2, 1.2), v(0, 1.9, 0) } },
	box = { { B, v(2.4, 2.2, 2.4), v(0, 0, 0) }, { B, v(2.7, 0.5, 2.7), v(0, 1.2, 0), true } },
	disc = { { C, v(0.5, 3, 3), v(0, 0, 0) } },
	slab = { { B, v(3.4, 0.5, 2.4), v(0, 0, 0) }, { B, v(0.9, 0.35, 0.5), v(0, 0.4, 0), true } },
	bird = { { S, v(2.4, 2.4, 2.4), v(0, 0, 0) }, { S, v(1.4, 1.4, 1.4), v(0, 1.5, -0.9) }, { W, v(0.5, 0.5, 1), v(0, 1.4, -1.9), true } },
	cloud = { { S, v(2.4, 2.4, 2.4), v(0, 0, 0) }, { S, v(1.8, 1.8, 1.8), v(1.3, -0.2, 0.3) }, { S, v(1.6, 1.6, 1.6), v(-1.2, -0.3, -0.2) } },
	glove = { { S, v(2.6, 2.6, 2.6), v(0, 0, -0.6) }, { B, v(1.6, 1.6, 1.4), v(0, 0, 1), true } },
	drill = { { W, v(1.4, 1.4, 2.4), v(0, 0, -1) }, { C, v(1.6, 1.8, 1.8), v(0, 0, 0.8), true } },
	key = { { B, v(2.8, 1, 2.8), v(0, 0, 0) }, { B, v(3.2, 0.4, 3.2), v(0, -0.6, 0), true } },
	sofa = { { B, v(4.2, 1.2, 2), v(0, 0, 0) }, { B, v(4.2, 1.6, 0.7), v(0, 1.2, 0.7) } },
	globe = { { S, v(3, 3, 3), v(0, 0.6, 0) }, { C, v(0.6, 2.6, 2.6), v(0, -1, 0), true } },
	hand = { { B, v(2.2, 2.4, 0.9), v(0, 0, 0) }, { B, v(0.7, 2.2, 0.8), v(0.6, 2.2, 0) } },
}

-- item id = { own colour, prop, verb }. Verbs: throw, blow, pull, spin, slam, zip, erase, snap, lift,
-- plop (traps and patches), walk (things that move on their own), aura.
local ITEMS: { [string]: { string } } = {
	-- Common
	flying_slipper = { "F26D6D", "shoe", "throw" }, air_horn = { "FF5A4D", "horn", "blow" },
	pool_noodle_spin = { "4DD9C0", "post", "spin" }, bonk_hammer = { "FF8A3D", "hammer", "slam" },
	squeaky_chicken_drop = { "FFD84A", "bird", "slam" }, nibble_hamster = { "D9A066", "ball", "throw" },
	banana_peel = { "FFE14A", "disc", "plop" }, whoopee_spring = { "FF7AB8", "post", "plop" },
	bubblegum_puddle = { "FF8AD1", "disc", "plop" }, stink_cloud = { "9BD44A", "cloud", "plop" },
	tickle_feather = { "F4FBFF", "horn", "throw" }, confetti_popper = { "FF7AB8", "horn", "blow" },
	-- Rare
	yoink_hook = { "C9CED6", "horn", "throw" }, fridge_magnet = { "E0433B", "box", "pull" },
	swap_orb = { "8FD0FF", "ball", "throw" }, skill_issue_drill = { "FFB03B", "drill", "zip" },
	bottomless_pothole = { "4A3228", "disc", "slam" }, sneaky_mole = { "8A5A3C", "ball", "throw" },
	ice_cream_floor = { "FFE3F1", "disc", "plop" }, fake_tile = { "A3A2A5", "key", "plop" },
	squeaky_duck = { "FFD21F", "bird", "plop" }, lag_spike_dart = { "7CE04A", "drill", "throw" },
	syrup_sprinkler = { "C97B2A", "horn", "blow" }, cream_pie_launcher = { "FFF8E7", "disc", "throw" },
	-- Epic
	boxing_glove_cannon = { "E0433B", "glove", "blow" }, leaf_blower_tornado = { "BFE3C0", "cloud", "walk" },
	mega_tuba = { "E8B33A", "horn", "blow" }, mega_stomp = { "6B4A2F", "shoe", "slam" },
	hole_punch = { "5A6170", "hammer", "slam" }, unzipper = { "C9CED6", "post", "zip" },
	toilet_vortex = { "8FD6F0", "disc", "plop" }, decoy_npc = { "C8C8CD", "post", "walk" },
	trapdoor_rug = { "B4403A", "slab", "plop" }, buffering_ray = { "9FB4FF", "ball", "throw" },
	dance_floor_disco_ball = { "E6E6F0", "globe", "spin" }, sticker_bomb = { "FF9E3D", "ball", "slam" },
	-- Legendary
	giant_goose = { "FFFFFF", "bird", "walk" }, sigma_mode = { "FFE08A", "post", "aura" },
	sofa_from_above = { "7A5FB0", "sofa", "slam" }, orbital_slipper = { "F26D6D", "shoe", "slam" },
	double_decker_drill = { "FFB03B", "drill", "zip" }, donut_hole = { "F2A7C8", "disc", "slam" },
	prank_present = { "E0433B", "box", "plop" }, wobbly_jelly_pool = { "FF6B8A", "disc", "plop" },
	runaway_treadmill = { "3B3F4A", "slab", "plop" }, mind_control_remote = { "3B3F4A", "post", "throw" },
	gravity_flip = { "9FB4FF", "globe", "lift" }, snow_globe = { "DDF3FF", "globe", "slam" },
	-- Mythic
	the_hand = { "F2C29B", "hand", "blow" }, big_hammer = { "8A8F9C", "hammer", "slam" },
	hurricane_hair_dryer = { "FF7AB8", "horn", "blow" }, delete_key = { "E6E6F0", "key", "erase" },
	elevator_shaft = { "8A8F9C", "box", "slam" }, mega_zipper = { "C9CED6", "post", "zip" },
	mega_trapdoor = { "8A5A3C", "slab", "plop" }, bouncy_castle = { "FF6B6B", "box", "walk" },
	nap_mat = { "5AA0FF", "slab", "plop" }, screen_off = { "FFF8E7", "key", "snap" },
	wrong_way_wednesday = { "FF9E3D", "post", "spin" }, group_photo = { "E6E6F0", "box", "snap" },
	-- Divine
	golden_mega_horn = { "FFD21F", "horn", "blow" }, factory_reset = { "E6E6F0", "key", "erase" },
	cosmic_whoopee_cushion = { "7A5FB0", "disc", "plop" }, pause_button = { "FFF8E7", "key", "snap" },
	puppet_show = { "E0433B", "hand", "pull" },
}

-- Fallbacks by effect kind, for items added to ItemDefs before they get a row above.
local BY_KIND: { [string]: { string } } = {
	projectile = { "ball", "throw" }, cone = { "horn", "blow" }, blast = { "ball", "slam" }, breaker = { "hammer", "slam" },
	trap = { "disc", "plop" }, swap = { "ball", "throw" }, buff = { "post", "aura" }, global = { "globe", "snap" }, roamer = { "ball", "walk" },
}

local cache: { [string]: Look } = {}
local warned: { [string]: boolean } = {}

function Style.of(itemId: any): Look
	local id = if typeof(itemId) == "string" then itemId else "?"
	local found = cache[id]
	if found then
		return found
	end
	local def: any = Ui.item(id)
	local effect: { [string]: any } = if def and typeof(def.effect) == "table" then def.effect else {}
	local rarity: string = if def then tostring(def.rarity) else "Common"
	local row = RARITY[rarity] or RARITY.Common
	local kind = tostring(effect.kind or "blast")
	local own = ITEMS[id]
	if not own and not warned[id] then
		warned[id] = true
		warn("GRIEF WARS: no effect row for item", id, "- using the", kind, "default (add it to FxStyle.ITEMS)")
	end
	local fallback = BY_KIND[kind] or BY_KIND.blast
	local color: Color3 = if def then Ui.rarityColor(rarity) else Ui.Theme.Paper
	local payload: { [string]: any } = if typeof(effect.payload) == "table" then effect.payload else {}
	local buff: any = effect.buff
	if typeof(buff) == "table" and typeof(buff.aura) == "table" then
		payload = buff.aura
	end
	local look: Look = {
		id = id,
		rarity = rarity,
		rank = row[1],
		color = color,
		tint = if own then Color3.fromHex(own[1]) else color,
		accent = if rarity == "Divine" then GOLD else Kit.WHITE,
		shape = row[2],
		stretch = row[3],
		prop = if own then own[2] else fallback[1],
		verb = if own then own[3] else fallback[2],
		kind = kind,
		type = if def then tostring(def.type) else "knockback",
		effect = effect,
		debuff = if typeof(payload.debuff) == "table" then tostring(payload.debuff.kind) else nil,
		breaks = if kind == "breaker" then (effect.pattern or { shape = "single" }) else payload.breakUnder,
	}
	if def then
		cache[id] = look
	end
	return look
end

-- The thing itself. Dark pieces use the ink colour so the silhouette has an edge.
function Style.prop(look: Look, cframe: CFrame, scale: number): Prop?
	local pieces = PROPS[look.prop] or PROPS.ball
	local prop: Prop = { parts = {}, offsets = {}, sizes = {} }
	for _, piece in pieces do
		local offset = CFrame.new(piece[3] * scale)
		if piece[1] == C then
			offset *= CFrame.Angles(0, 0, math.rad(90)) -- cylinders lie flat (coins, puddles, hammer heads)
		end
		local part = Kit.part(piece[1], piece[2] * scale, cframe * offset, if piece[4] then Kit.INK else look.tint)
		if part then
			table.insert(prop.parts, part)
			table.insert(prop.offsets, offset)
			table.insert(prop.sizes, piece[2] * scale)
		end
	end
	return if #prop.parts > 0 then prop else nil
end

-- Moves the whole prop; `stretch` squashes or stretches it (1 = as built) for the juicy beats.
function Style.move(prop: Prop, seconds: number, cframe: CFrame, stretch: Vector3?, style: Enum.EasingStyle?, direction: Enum.EasingDirection?)
	local by = stretch or Vector3.one
	for index, part in prop.parts do
		local offset = prop.offsets[index]
		local goal = cframe * (offset.Rotation + offset.Position * by)
		Ui.tween(part, seconds, { CFrame = goal, Size = prop.sizes[index] * by }, style or Enum.EasingStyle.Quad, direction)
	end
end

function Style.fade(prop: Prop, seconds: number)
	for _, part in prop.parts do
		Ui.tween(part, seconds, { Transparency = 1, Size = part.Size * 0.3 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
end

function Style.drop(prop: Prop, after: number?)
	for _, part in prop.parts do
		Kit.release(part, after)
	end
end

function Style.shards(look: Look, position: Vector3, count: number, reach: number?)
	Kit.chunks(position, look.color, count, look.shape, reach, look.stretch)
end

-- Every item id in ItemDefs has a row (checked once, so a new item never shows nothing unnoticed).
task.defer(function()
	local ok, defs = pcall(function()
		return require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ItemDefs")) :: any
	end)
	if ok and typeof(defs) == "table" then
		for _, def in defs do
			if typeof(def) == "table" and not ITEMS[def.id] then
				Style.of(def.id)
			end
		end
	end
end)

return Style
