--!strict
-- FxWarn: telegraphs (the wind-up a victim can read and dodge) and the landing that follows.
-- Telegraphs are gameplay: they are drawn with plain parts, are never thinned by quality or
-- by reduced effects, and are flat and see-through so feet and holes stay visible under them.
--
-- A telegraph always has: a dark rim (reads on light and dark tiles), the area in the rarity
-- colour, a white fill that grows until it meets the rim exactly on the landing beat, and
-- countdown markers in the rarity's shape that light up one by one.
--
--   Warn.area(look, at, radius, delay, aim?)       circle, ring (safe middle shown) or line of tiles
--   Warn.cone(look, floor, aim, range, angle, delay, mine)   the fan in front of the user
--   Warn.global(look, from, delay, mine)           hits everyone: a countdown on your own head and feet
--   Warn.aura(look, root, radius, seconds)         a ring that follows a giant
--   Warn.zone(at, radius, look, layers?)  /  Warn.zoneAt(position) -> Look?   whose break is this tile part of

local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local Kit = require(script.Parent.FxKit)
local Style = require(script.Parent.FxStyle)
local Marks = require(script.Parent.FxMarks)

local Warn = {}

local WHITE, INK, NEON = Kit.WHITE, Kit.INK, Kit.NEON
local ALERT = Ui.Theme.Alert
local PAPER = Ui.Theme.Paper
local TILE: number = (Ui.Config.Tile or {}).Width or 8
local LAYER_GAP: number = (Ui.Config.Tile or {}).LayerGap or 20
local UP = Vector3.yAxis
local LINEAR = Enum.EasingStyle.Linear

local function lifted(at: Vector3, by: number): Vector3
	return at + Vector3.new(0, by, 0)
end

local function flatBlock(centre: Vector3, aim: Vector3, width: number, length: number, color: Color3, transparency: number, seconds: number): Part?
	local part = Kit.part(Enum.PartType.Block, Vector3.new(width, 0.12, length), CFrame.lookAt(centre, centre + aim), color, transparency)
	if part then
		Kit.release(part, seconds)
	end
	return part
end

----------------------------------------------------------------------
-- Break zones: the tile dressing asks "was this tile broken by an item, and whose?"
----------------------------------------------------------------------
local zones: { { at: Vector3, radius: number, depth: number, look: Style.Look, untilTime: number } } = {}

function Warn.zone(at: Vector3, radius: number, look: Style.Look, layers: number?)
	if #zones >= 24 then
		table.remove(zones, 1)
	end
	table.insert(zones, { at = at, radius = radius, depth = (layers or 1) * LAYER_GAP, look = look, untilTime = os.clock() + 1.2 })
end

function Warn.zoneAt(position: Vector3): Style.Look?
	local t = os.clock()
	for index = #zones, 1, -1 do
		local zone = zones[index]
		if t > zone.untilTime then
			table.remove(zones, index)
		else
			local offset = position - zone.at
			if Vector3.new(offset.X, 0, offset.Z).Magnitude <= zone.radius and offset.Y < 4 and offset.Y > -zone.depth then
				return zone.look
			end
		end
	end
	return nil
end

-- "This one is aimed at YOU": a mark on your own head, kept in every setting.
local function personal(delay: number)
	local root = Kit.myRoot()
	if root then
		Marks.card(root, "!", ALERT, 2.6, math.clamp(delay, 0.35, 1.2))
		Kit.border(ALERT, 0.3, 0.3)
	end
end

local function mine(inside: (Vector3) -> boolean): boolean
	local root = Kit.myRoot()
	return root ~= nil and inside(root.Position)
end

-- Countdown markers: dark shapes on the rim that turn bright in order. The last one is the hit.
local function countdown(look: Style.Look, spots: { Vector3 }, delay: number)
	for index, spot in spots do
		local marker = Kit.part(look.shape, look.stretch * 1.3, CFrame.new(spot) * CFrame.Angles(0, index, math.rad(45)), INK)
		if marker then
			task.delay(math.max(delay * index / #spots - 0.14, 0), function()
				marker.Color = look.accent
				marker.Material = NEON
				Ui.tween(marker, 0.12, { Size = look.stretch * 2 }, Enum.EasingStyle.Back)
			end)
			Kit.release(marker, delay)
		end
	end
end

----------------------------------------------------------------------
-- Landing: core, the thing itself (by verb), edge, particles, dust, light, screen, after
----------------------------------------------------------------------
local verbs: { [string]: (look: Style.Look, at: Vector3, radius: number) -> () } = {}

function verbs.blow(look, at, radius)
	task.delay(0.08, Kit.ring, at, look.accent, 1, radius, 0.3)
	Kit.sparks(lifted(at, 1.5), look.tint, 14, radius * 2.2, 0.4, 0.9, nil, 0)
end

function verbs.pull(look, at, radius)
	Kit.disc(lifted(at, 0.1), look.color, radius, 1, 0.3, 0.4)
	for turn = 0, 3 do
		local rim = at + Vector3.new(math.cos(turn * math.pi / 2), 0.2, math.sin(turn * math.pi / 2)) * radius
		Kit.sparks(rim, look.tint, 5, radius * 2, 0.35, 0.8, at - rim, 0)
	end
end

function verbs.spin(look, at, radius)
	for index, color in { look.color, look.accent, look.tint } do
		task.delay((index - 1) * 0.09, Kit.disc, lifted(at, 0.1 + index * 0.02), color, radius * 0.3, radius, 0.25, 0.5)
	end
end

function verbs.erase(look, at, radius)
	for blink = 0, 1 do
		task.delay(blink * 0.1, Kit.disc, lifted(at, 0.25), WHITE, radius, radius, 0.05, 0.2)
	end
	Kit.chunks(lifted(at, 1), WHITE, 6, Enum.PartType.Block, radius * 0.6)
end

function verbs.snap(look, at, radius)
	Kit.pillar(at, WHITE, 3, 30, 0.25)
	local root = Kit.myRoot()
	if root and (root.Position - at).Magnitude <= radius then
		Kit.flash(WHITE, 0.2, 0.1)
	end
end

function verbs.lift(look, at, radius)
	Kit.motes(lifted(at, 1), look.color, 16, 16, 0.9, 0.6, UP, 14)
end

function Warn.land(look: Style.Look, at: Vector3, radius: number, prop: Style.Prop?)
	Sfx.vary("warn_boom", at)
	local lod = Kit.lod(at)
	if lod > 0 then
		local size = math.min(radius, 14)
		Kit.disc(lifted(at, 0.25), WHITE, radius * 0.9, radius, 0.07, 0.15) -- core: white on the ground shape, 2 frames
		Kit.pulse(lifted(at, 1), look.accent, 2, size * 0.9, 0.12, NEON)
		Kit.ring(lifted(at, 0.15), look.color, radius * 0.5, radius * 1.5, 0.4) -- edge
		if look.rarity == "Divine" then
			Kit.pulse(lifted(at, 1), INK, 1, size * 0.6, 0.22) -- a dark heart inside the gold
		end
	end
	if prop then -- body: the thing arrives squashed, springs, bounces once and pops away
		local rest = CFrame.new(lifted(at, 1.2))
		Style.move(prop, 0.06, rest, Vector3.new(1.4, 0.5, 1.4))
		task.delay(0.06, Style.move, prop, 0.12, rest + Vector3.new(0, 1.5, 0), Vector3.new(0.9, 1.25, 0.9), Enum.EasingStyle.Back)
		task.delay(0.24, Style.fade, prop, 0.14)
		Style.drop(prop, 0.4)
	end
	if lod == 2 then
		local verb = verbs[look.verb]
		if verb then
			verb(look, at, radius)
		end
		Kit.sparks(lifted(at, 1), look.color, 10 + look.rank * 2, 30, 0.5, 0.9, UP, -30) -- particles
		Style.shards(look, lifted(at, 1), 3 + look.rank, math.max(radius * 0.6, 5))
		Kit.dust(at, 10, 12) -- dust: one big ring rushing outward
		Kit.light(lifted(at, 3), look.color, 4, radius * 2.5, 0.25) -- light
		Kit.shake("Thump", at) -- screen
		if look.rank >= 5 and Kit.myRoot() and ((Kit.myRoot() :: BasePart).Position - at).Magnitude < 60 then
			Kit.flash(look.color, 0.25, 0.1)
		end
		task.delay(0.25, Kit.motes, lifted(at, 2), look.accent, 8, 6, 1, 0.4, UP, 5) -- after
		if look.debuff then
			Marks.debuff(look.debuff, lifted(at, 5), 4, 0.7)
		end
	end
	if look.breaks then
		Warn.zone(at, radius + 2, look, look.breaks.layers)
	end
end

----------------------------------------------------------------------
-- Area telegraphs
----------------------------------------------------------------------
local function lineWarn(look: Style.Look, at: Vector3, aim: Vector3, tiles: number, delay: number)
	local length = tiles * TILE
	local centre = lifted(at, 0.15) + aim * (length / 2 - TILE / 2)
	flatBlock(centre - Vector3.new(0, 0.06, 0), aim, TILE + 1, length + 1, INK, 0.4, delay)
	flatBlock(centre, aim, TILE, length, look.color, 0.72, delay)
	local start = lifted(at, 0.2) - aim * (TILE / 2)
	local fill = flatBlock(start, aim, TILE * 0.8, 0.5, WHITE, 0.45, delay)
	if fill then
		Ui.tween(fill, delay, { Size = Vector3.new(TILE * 0.8, 0.12, length), CFrame = CFrame.lookAt(centre, centre + aim) + Vector3.new(0, 0.05, 0), Color = look.color }, LINEAR)
	end
	local spots = {}
	for index = 0, tiles - 1 do
		table.insert(spots, lifted(at, 1) + aim * (index * TILE))
	end
	countdown(look, spots, delay)
	for depth = 1, math.max(look.breaks and look.breaks.layers or 1, 1) - 1 do
		flatBlock(centre - Vector3.new(0, depth * LAYER_GAP, 0), aim, TILE, length, look.color, 0.6, delay)
	end
	local side = Vector3.new(-aim.Z, 0, aim.X)
	if mine(function(position)
		local offset = position - at
		local along = offset:Dot(aim)
		return along > -TILE / 2 and along < length and math.abs(offset:Dot(side)) < TILE * 0.7 and math.abs(offset.Y) < 8
	end) then
		personal(delay)
	end
	task.delay(delay, function()
		Sfx.vary("warn_boom", at)
		for index = 0, tiles - 1 do -- tiles go 0.04 s apart, so the break ripples down the line
			task.delay(index * 0.04, function()
				local spot = at + aim * (index * TILE)
				Kit.pulse(lifted(spot, 0.5), look.accent, 1.5, 6, 0.12, NEON)
				Kit.ring(lifted(spot, 0.15), look.color, 1, TILE * 0.7, 0.3)
				if index % 2 == 0 then
					Kit.sparks(lifted(spot, 1), look.color, 6, 22, 0.45, 0.8, UP, -30)
					Style.shards(look, lifted(spot, 1), 2, 5)
				end
				Warn.zone(spot, TILE * 0.8, look, look.breaks and look.breaks.layers)
			end)
		end
		Kit.dust(at + aim * (length / 2), 10, 14)
		Kit.light(lifted(at, 3) + aim * (length / 2), look.color, 4, length, 0.25)
		Kit.shake("Thump", at + aim * (length / 2))
	end)
end

function Warn.area(look: Style.Look, at: Vector3, radius: number, delay: number, aim: Vector3?)
	local pattern = look.breaks
	local shape = if look.kind == "breaker" and pattern then pattern.shape else nil
	Sfx.vary("warn_tick", at, 0.9)
	if shape == "line" and aim then
		lineWarn(look, at, aim, math.max(math.floor(pattern.size or 1), 1), math.max(delay, 0.2))
		return
	end
	if shape == "single" then
		radius = TILE * 0.55
	end
	local inner = if shape == "ring" then math.max((pattern.size or 1) - 0.5, 0) * TILE else 0
	local prop: Style.Prop? = nil
	if delay >= 0.15 then
		local floor = lifted(at, 0.15)
		Kit.disc(floor - Vector3.new(0, 0.06, 0), INK, radius + 0.5, radius + 0.5, delay, 0.4, true) -- edge: dark rim
		Kit.disc(floor, look.color, radius, radius, delay, 0.72, true) -- body: the area
		local fill = Kit.disc(lifted(at, 0.2), WHITE, math.max(inner, 0.4), radius, delay, 0.45, true) -- fills to the rim
		if fill then
			Ui.tween(fill, delay, { Color = look.color }, LINEAR)
		end
		if inner > 0 then
			Kit.disc(lifted(at, 0.26), PAPER, inner, inner, delay, 0.35, true) -- the safe middle of a ring
		end
		local dot = Kit.part(Enum.PartType.Ball, Vector3.one * 1.2, CFrame.new(lifted(at, 0.8)), WHITE, 0, NEON) -- core
		if dot then
			Kit.release(dot, delay)
		end
		if delay >= 0.45 then
			local spots = {}
			local count = math.clamp(3 + look.rank, 4, 8)
			for index = 1, count do
				local angle = index / count * math.pi * 2
				table.insert(spots, lifted(at, 1) + Vector3.new(math.sin(angle), 0, math.cos(angle)) * radius)
			end
			countdown(look, spots, delay)
		end
		for depth = 1, math.max(pattern and pattern.layers or 1, 1) - 1 do -- the layers below get the outline too
			Kit.disc(floor - Vector3.new(0, depth * LAYER_GAP, 0), look.color, radius, radius, delay, 0.6, true)
		end
		if look.verb == "slam" or look.verb == "erase" then -- the thing falls so that it arrives exactly on the beat
			task.delay(math.max(delay - 0.22, 0), function()
				local scale = math.clamp(radius / 5, 1.2, 3.5)
				local falling = Style.prop(look, CFrame.new(lifted(at, 34)), scale)
				if falling then
					Style.move(falling, 0.2, CFrame.new(lifted(at, 1.6)), Vector3.new(0.85, 1.3, 0.85), Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					prop = falling
				end
			end)
		end
		if mine(function(position)
			local offset = position - at
			local flat = Vector3.new(offset.X, 0, offset.Z).Magnitude
			return flat <= radius + 1 and flat >= inner and offset.Y > -2 and offset.Y < 8
		end) then
			personal(delay)
		end
	end
	task.delay(math.max(delay, 0), function()
		Warn.land(look, at, radius, prop)
	end)
end

----------------------------------------------------------------------
-- Cone: two dark-rimmed edges, arc markers, and a bar that sweeps out to full reach
----------------------------------------------------------------------
function Warn.cone(look: Style.Look, floor: Vector3, aim: Vector3, range: number, angle: number, delay: number, isMine: boolean)
	local half = math.rad(angle / 2)
	local show = math.max(delay, 0.25)
	local base = lifted(floor, 0.15)
	local spots = {}
	for side = -1, 1 do
		local dir = (CFrame.Angles(0, side * half, 0) * aim) :: Vector3
		if side ~= 0 then
			flatBlock(base + dir * (range / 2) - Vector3.new(0, 0.05, 0), dir, 1.4, range, INK, 0.35, show)
			flatBlock(base + dir * (range / 2), dir, 0.7, range, look.color, 0.2, show)
		end
		table.insert(spots, lifted(floor, 1) + dir * range)
	end
	local reach = range * math.cos(half)
	local width = 2 * range * math.sin(half)
	local sweep = if delay > 0 then delay else 0.15
	local bar = flatBlock(base + aim * 1.5, aim, 1.5, 1.2, WHITE, 0.4, sweep + 0.1)
	if bar then
		local goal = base + aim * reach
		Ui.tween(bar, sweep, { Size = Vector3.new(width, 0.12, 1.6), CFrame = CFrame.lookAt(goal, goal + aim), Color = look.color }, LINEAR)
	end
	local function hit()
		local middle = lifted(floor, 2) + aim * (range * 0.5)
		local prop = Style.prop(look, CFrame.lookAt(lifted(floor, 2.5) + aim * 2, middle), 1 + look.rank * 0.25)
		if prop then -- body: the thing punches forward and pops
			Style.move(prop, 0.14, CFrame.lookAt(lifted(floor, 2.5) + aim * math.min(range * 0.6, 12), middle + aim * range), Vector3.new(1.2, 1.2, 1.5), Enum.EasingStyle.Back)
			task.delay(0.16, Style.fade, prop, 0.12)
			Style.drop(prop, 0.3)
		end
		Kit.pulse(lifted(floor, 2.5) + aim * 2, look.accent, 1, 4, 0.1, NEON) -- core
		Kit.sparks(lifted(floor, 2.5) + aim * 2, look.color, 10 + look.rank * 2, range * 2.2, 0.4, 0.9, aim, -4) -- particles
		Style.shards(look, middle, 2 + look.rank, range * 0.4)
		Kit.dust(floor + aim * (range * 0.5), 8, range * 0.6)
		Kit.light(middle, look.color, 3, range, 0.2)
		Kit.shake(if look.rank >= 3 then "Thump" else "Tap", middle)
		if look.debuff then
			Marks.debuff(look.debuff, lifted(middle, 4), 4, 0.7)
		end
	end
	if delay > 0 then
		countdown(look, spots, delay)
		local root = Kit.myRoot()
		if root and not isMine then
			local offset = (root.Position - floor) * Vector3.new(1, 0, 1)
			if offset.Magnitude <= range + 2 and offset.Magnitude > 0.1 and offset.Unit:Dot(aim) >= math.cos(half) and math.abs(root.Position.Y - floor.Y) < 10 then
				personal(delay)
			end
		end
		task.delay(delay, hit)
	else
		hit()
	end
end

----------------------------------------------------------------------
-- Global items: nowhere to run, so the countdown rides on the player it will hit
----------------------------------------------------------------------
function Warn.global(look: Style.Look, from: Vector3, delay: number, isMine: boolean)
	local floor = from - Vector3.new(0, 2.6, 0)
	Kit.pillar(floor, look.color, 4, 70, math.max(delay, 0.4)) -- seen from every layer
	Kit.disc(lifted(floor, 0.2), look.color, 2, 70, math.max(delay, 0.3), 0.88, true) -- "the arena hums"
	local root = Kit.myRoot()
	if root and not isMine and delay > 0 then
		if look.debuff then
			Marks.debuff(look.debuff, root, 3.2, delay, 5.5)
		else
			Marks.card(root, "!", ALERT, 2.6, delay)
		end
		local closing = Kit.disc(root.Position - Vector3.new(0, 2.8, 0), look.color, 7, 1.5, delay, 0.5, true)
		if closing then
			Kit.follow(closing, root, CFrame.new(0, -2.8, 0) * CFrame.Angles(0, 0, math.rad(90)), delay)
		end
	end
	task.delay(delay, function()
		Sfx.vary("warn_boom", from)
		Kit.ring(lifted(floor, 0.2), look.color, 2, 40, 0.5)
		Kit.pulse(from, look.accent, 2, 10, 0.15, NEON)
		Style.shards(look, from, 4 + look.rank, 10)
		local mineNow = Kit.myRoot()
		if mineNow and not isMine then
			Kit.ring(mineNow.Position - Vector3.new(0, 2.7, 0), look.color, 1.5, 6, 0.3)
			local verb = verbs[look.verb]
			if verb then
				verb(look, mineNow.Position - Vector3.new(0, 2.6, 0), 6)
			end
			Kit.border(look.color, 0.3, 0.3)
			Kit.shake("Bump", nil, true)
		end
	end)
end

function Warn.aura(look: Style.Look, root: BasePart, radius: number, seconds: number)
	local flat = CFrame.new(0, -2.5 * 2, 0) * CFrame.Angles(0, 0, math.rad(90)) -- a giant's feet are twice as far down
	local rim = Kit.disc(root.Position, INK, radius + 0.4, radius + 0.4, seconds, 0.55, true)
	local area = Kit.disc(root.Position, look.color, radius, radius, seconds, 0.8, true)
	if rim then
		Kit.follow(rim, root, flat * CFrame.new(-0.06, 0, 0), seconds)
	end
	if area then
		Kit.follow(area, root, flat, seconds)
	end
	task.delay(seconds, function()
		if root.Parent then
			Kit.ring(root.Position - Vector3.new(0, 2.6, 0), look.color, radius, 1, 0.3)
		end
	end)
end

return Warn
