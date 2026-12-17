--!strict
-- Draws the server's "Fx" events and the moments around them. The one effects script; the work
-- is in the Fx* modules next to it:
--   FxStyle   what each of the 65 items looks like (kind + rarity + its own row + ItemDefs hints)
--   FxWarn    telegraphs and landings          FxMarks    sticker emblems, debuff marks, word cards
--   FxWorld   pickups, coins, traps, roamers   FxArena    tiles and the goo
--   FxPlayers debuffs, ghosts, respawn, win    FxKit      pooled primitives, budgets, quality steps
--
-- Every moment is built in the same order: anticipation (a telegraph the victim can read),
-- impact (core / body / edge / particles / dust / light / screen / sound), follow-through.
-- Colour identity: the item's rarity colour plus white, and the rarity's own shape somewhere in
-- the effect. Griefs use the goo colour. Legendary and up get a bigger moment; Divine adds
-- black and gold. No assets exist yet: everything is parts, default particles, beams and tweens.

local Players = game:GetService("Players")

local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local Kit = require(script.Parent.FxKit)
local Style = require(script.Parent.FxStyle)
local Marks = require(script.Parent.FxMarks)
local Warn = require(script.Parent.FxWarn)
local World = require(script.Parent.FxWorld)
local People = require(script.Parent.FxPlayers)

local rng = Random.new()
local WHITE, INK, NEON = Kit.WHITE, Kit.INK, Kit.NEON
local T = Ui.Theme
local GOLD = Style.GOLD
local config = Ui.Config
local GOO: Color3 = (config.Colors or {}).Hazard or Color3.fromRGB(120, 220, 90)
local TILE: number = (config.Tile or {}).Width or 8
local BREAK_TIME: number = (config.Tile or {}).ItemBreakTime or 0.25
local DOWN = Vector3.new(0, 2.6, 0) -- from a character's middle to the floor
local UP = Vector3.yAxis

local lastUse: { [string]: { aim: Vector3, user: any, at: number } } = {}
local falls: { [string]: Vector3 } = {}

local function vec(value: any): Vector3?
	return if typeof(value) == "Vector3" then value else nil
end

local function lifted(at: Vector3, by: number): Vector3
	return at + Vector3.new(0, by, 0)
end

local function rootOf(name: any): BasePart?
	local character = Kit.character(name)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Item levels stretch ranges (Config.Items.LevelBonus). A telegraph must never be drawn too small.
local function levelMult(user: any): number
	local items = config.Items or {}
	for _, other in Players:GetPlayers() do
		if other.DisplayName == user or other.Name == user then
			local level = other:GetAttribute("GW_ItemLevel")
			if typeof(level) == "number" then
				return 1 + (items.LevelBonus or 0.1) * (math.clamp(level, 1, items.MaxLevel or 5) - 1)
			end
		end
	end
	return 1
end

local function isBot(root: BasePart?): boolean
	return root ~= nil and root.Parent ~= nil and Players:GetPlayerFromCharacter(root.Parent) == nil
end

local handlers: { [string]: (data: { [string]: any }) -> () } = {}

-- Legendary, Mythic and Divine: the use itself is an event the whole arena sees.
local function bigMoment(look: Style.Look, from: Vector3, floor: Vector3, delay: number, mine: boolean)
	Kit.pillar(floor, look.color, 3 + look.rank, 20 + look.rank * 10, 0.5 + delay) -- a column: reads in a tall crop
	Kit.ring(floor, look.color, 1, 8 + look.rank * 2, 0.45)
	task.delay(0.12, Kit.ring, floor, look.accent, 1, 5 + look.rank * 2, 0.4)
	Style.shards(look, lifted(from, 2), 4 + look.rank, 9)
	Kit.motes(from, look.accent, 12, 10, 1, 0.5, UP, 6)
	if look.rarity == "Divine" then -- black and gold over the rarity colour: a dark heart, gold rays, dark shards
		Kit.pulse(from, INK, 1, 8, 0.3)
		Kit.pillar(floor, GOLD, 2, 70, 0.9)
		Kit.chunks(lifted(from, 2), GOLD, 8, Enum.PartType.Block, 13, Vector3.new(3, 0.25, 0.25))
		Kit.chunks(lifted(from, 2), INK, 5, Enum.PartType.CornerWedge, 9)
	end
	local root = Kit.myRoot()
	if delay <= 0 and look.rank >= 5 and root and (root.Position - from).Magnitude < 60 then
		Kit.flash(look.color, 0.25, 0.1) -- with a wind-up, the one tint is saved for the landing
	end
	Kit.shake("Bump", from, mine)
end

-- An item was used. Kinds without their own event (cone, global, buff) are drawn from here.
function handlers.use(data)
	local from, aim = vec(data.from), vec(data.aim) or Vector3.new(0, 0, -1)
	if not from then
		return
	end
	local look = Style.of(data.item)
	local effect = look.effect
	local floor = from - DOWN
	local mine = Kit.isMe(data.user)
	local delay: number = if typeof(data.delay) == "number" then math.clamp(data.delay, 0, 5) else 0
	local mult = levelMult(data.user)
	local hand = from + aim * 1.5
	lastUse[look.id] = { aim = aim, user = data.user, at = os.clock() }
	Sfx.vary("use_" .. look.type, from)
	Sfx.tier(look.rarity, from)

	-- Gameplay first: these telegraphs are drawn even when the rest is culled.
	if look.kind == "cone" then
		Warn.cone(look, floor, aim, (effect.range or 20) * mult, effect.angle or 60, delay, mine)
	elseif look.kind == "global" then
		Warn.global(look, from, delay, mine)
	elseif look.kind == "buff" and typeof(effect.buff) == "table" then
		local root = rootOf(data.user)
		if root then
			Warn.aura(look, root, effect.buff.auraRadius or 7, (effect.buff.dur or 5) * mult)
		end
	end
	if delay > 0 then
		Sfx.vary("windup", from, nil, 1 / math.max(delay, 0.3)) -- the 1 s riser tops out on the landing
		Kit.disc(floor, look.color, 9, 0.5, delay, 0.5) -- anticipation: a ring closing in on the user
	end
	if Kit.lod(from) == 0 then
		return
	end
	Kit.pulse(hand, look.accent, 1, 3 + look.rank * 0.4, 0.12, NEON) -- core
	-- edge: the rarity's own shape above the user, so colour is never the only signal
	local userRoot = rootOf(data.user)
	Marks.emblem(userRoot or lifted(from, 5), look.rarity, 2.2 + look.rank * 0.5, 0.5 + look.rank * 0.08, if userRoot then 5 else nil)
	local held = look.kind == "blast" or look.kind == "global" or look.kind == "buff" or look.verb == "zip"
	if held and look.verb ~= "slam" then -- body: the thing itself, puffing up through the wind-up
		local prop = Style.prop(look, CFrame.lookAt(lifted(from, 4), lifted(from, 4) + aim), 0.9 + look.rank * 0.15)
		if prop then
			local show = math.max(delay, 0.3)
			Style.move(prop, show, CFrame.lookAt(lifted(from, 4.6), lifted(from, 4.6) + aim), Vector3.one * 1.35, Enum.EasingStyle.Back)
			task.delay(show, Style.fade, prop, 0.12)
			Style.drop(prop, show + 0.14)
		end
	end
	Kit.pulse(from + aim * 2.5, look.color, 2, 5 + look.rank * 0.5, 0.22) -- body colour
	Kit.ring(floor, look.color, 1.5, 6 + look.rank, 0.35) -- edge on the floor
	Kit.sparks(from + aim * 2, look.color, 10 + look.rank * 2, 26, 0.45, 0.7, aim, -6) -- particles along the aim
	Style.shards(look, hand, 1 + look.rank, 5)
	Kit.dust(floor, 6, 7) -- dust
	Kit.light(from, look.color, 3, 14, 0.25) -- light
	if look.rank >= 4 then
		bigMoment(look, from, floor, delay, mine)
	elseif mine then
		Kit.shake("Tap", from, true) -- screen: only the user feels the kick
	end
end

local function hit(look: Style.Look, to: Vector3, dir: Vector3, thrower: any)
	local victim = World.nearestBody(to, 6)
	if not victim then -- a miss: a small puff and a soft plip, nothing more
		Sfx.vary("proj_miss", to, 0.4)
		Kit.pulse(to, WHITE, 0.6, 2, 0.1)
		Kit.dust(to, 4, 4)
		return
	end
	local feet = victim.Position - DOWN
	Sfx.vary("proj_hit", to)
	Kit.pulse(to, look.accent, 1, 3.5, 0.08, NEON) -- core: white star-pop, 2 frames
	Marks.emblem(lifted(to, 1.5), look.rarity, 3 + look.rank * 0.4, 0.28) -- body and edge: an outlined burst card
	Kit.ring(feet, look.color, 1, 5 + look.rank, 0.3) -- edge
	Kit.sparks(to, look.color, 10, 22, 0.4, 0.7, dir, -10) -- particles: a cone away from the thrower
	Style.shards(look, to, 2 + look.rank, 6)
	Kit.dust(feet, 5, 5) -- dust at the victim's feet
	Kit.light(to, look.color, 3, 12, 0.15) -- light
	local me = Kit.myRoot()
	if me == victim then
		Kit.shake("Bump", to, true)
	elseif Kit.isMe(thrower) then
		Kit.shake("Tap", to, true)
	end
	if look.debuff and isBot(victim) then -- players get the lasting mark from FxPlayers
		Marks.debuff(look.debuff, victim, 3, 0.8, 4.3)
	end
	if look.breaks then
		Warn.zone(feet, ((look.breaks.size or 0) + 0.7) * TILE, look, look.breaks.layers)
	end
end

-- The thing itself flies, spinning, with a white core and a trail; then the hit (or the miss).
function handlers.projectile(data)
	local from, to = vec(data.from), vec(data.to)
	if not from or not to or (to - from).Magnitude < 0.1 then
		return
	end
	local look = Style.of(data.item)
	local speed = if typeof(data.speed) == "number" and data.speed > 1 then data.speed else 100
	local seconds = math.clamp((to - from).Magnitude / speed, 0.05, 3)
	local dir = (to - from).Unit
	local used = lastUse[look.id]
	Sfx.vary("throw", from)
	Sfx.vary(if look.id == "yoink_hook" then "hook_pull" else "proj_fly", from)
	if Kit.lod(from) > 0 or Kit.lod(to) > 0 then
		local prop = Style.prop(look, CFrame.lookAt(from, to), 0.8 + look.rank * 0.1)
		if prop then
			Style.move(prop, seconds, CFrame.lookAt(to, to + dir) * CFrame.Angles(0, 0, math.pi), nil, Enum.EasingStyle.Linear)
			Style.drop(prop, seconds + 0.02)
		end
		local core = Kit.part(Enum.PartType.Ball, Vector3.one * 0.9, CFrame.new(from), look.accent, 0, NEON)
		if core then
			Kit.trail(core, look.color, 0.25, 0.7)
			Ui.tween(core, seconds, { CFrame = CFrame.new(to) }, Enum.EasingStyle.Linear)
			Kit.release(core, seconds + 0.02)
		end
		if look.id == "yoink_hook" or speed >= 140 then -- a rope that snaps tight, or a ray
			Kit.beam(from, to, look.color, if speed >= 140 then 1.2 else 0.5, seconds + 0.2)
		end
	end
	task.delay(seconds, hit, look, to, dir, used and used.user)
end

-- The server's warning for a blast or a tile breaker. FxWarn draws the wind-up and the landing.
function handlers.warn(data)
	local at = vec(data.at)
	if not at then
		return
	end
	local look = Style.of(data.item)
	local radius = if typeof(data.radius) == "number" then math.clamp(data.radius, 2, 80) else 6
	-- No delay from the server: a breaker still takes the item break time, a blast lands now.
	local delay = if typeof(data.delay) == "number" then math.clamp(data.delay, 0, 5) elseif look.kind == "breaker" then BREAK_TIME else 0
	local used = lastUse[look.id]
	Warn.area(look, at, radius, delay, if used and os.clock() - used.at < 0.5 then used.aim else nil)
end

-- A trap went off: it stretches, snaps into the air spinning, and is gone.
function handlers.trap(data)
	local at = vec(data.at)
	if not at then
		return
	end
	local look = Style.of(data.item)
	local radius: number = if typeof(look.effect.radius) == "number" then look.effect.radius else 3
	Sfx.vary("trap_snap", at)
	if look.breaks then
		Warn.zone(at, ((look.breaks.size or 0) + 0.7) * TILE, look, look.breaks.layers)
	end
	if Kit.lod(at) == 0 then
		return
	end
	Kit.pulse(lifted(at, 1), look.accent, 1, 3.5, 0.1, NEON) -- core
	local prop = Style.prop(look, CFrame.new(lifted(at, 1)), 1 + look.rank * 0.15)
	if prop then -- body
		Style.move(prop, 0.1, CFrame.new(lifted(at, 2)), Vector3.new(0.8, 1.5, 0.8), Enum.EasingStyle.Back)
		task.delay(0.1, Style.move, prop, 0.3, CFrame.new(lifted(at, 8)) * CFrame.Angles(math.pi, 0, math.pi), Vector3.one * 0.6)
		task.delay(0.28, Style.fade, prop, 0.12)
		Style.drop(prop, 0.42)
	end
	Kit.ring(lifted(at, 0.15), look.color, 1, radius * 1.6, 0.35) -- edge
	Kit.sparks(at, look.color, 8, 22, 0.5, 0.7, UP, -40) -- particles: rarity shapes plus the trap's own bits
	Style.shards(look, lifted(at, 1), 2 + look.rank, 6)
	Kit.chunks(lifted(at, 1), look.tint, 3, Enum.PartType.Block, 5)
	Kit.dust(at, 6, 6) -- dust
	Kit.light(lifted(at, 2), look.color, 3, 12, 0.15) -- light
	if look.rank >= 4 then
		Kit.pillar(at, look.color, 2 + look.rank, 30, 0.5)
		Marks.emblem(lifted(at, 6), look.rarity, 3 + look.rank * 0.5, 0.6)
	end
	local victim = World.nearestBody(at, radius + 5)
	if victim and victim == Kit.myRoot() then
		Kit.shake("Bump", at, true) -- screen: the victim
	end
	if look.debuff and isBot(victim) then
		Marks.debuff(look.debuff, victim :: BasePart, 3, 0.8, 4.3)
	end
end

-- Two players swapped places: both spots collapse, a beam joins them, the emblem pops at each end.
function handlers.swap(data)
	local a, b = vec(data.a), vec(data.b)
	if not a or not b then
		return
	end
	local used = lastUse.swap_orb
	local look = Style.of("swap_orb")
	for id, entry in lastUse do -- any later swap item: the one used most recently
		if Style.of(id).kind == "swap" and (not used or entry.at > used.at) then
			used, look = entry, Style.of(id)
		end
	end
	for _, spot in { a, b } do
		Sfx.vary("swap", spot)
		Kit.pulse(spot, WHITE, 1.5, 5, 0.15, NEON) -- core
		Kit.pulse(spot, look.color, 6, 1, 0.3) -- body collapses inward
		Kit.ring(spot - DOWN, look.color, 5, 0.8, 0.3) -- edge
		Marks.emblem(lifted(spot, 4.5), look.rarity, 3, 0.4)
		Kit.sparks(spot, look.color, 10, 14, 0.5, 0.6, UP, 10)
		Kit.dust(spot - DOWN, 4, 5)
		Kit.light(spot, look.color, 3, 12, 0.3)
	end
	Kit.beam(a, b, look.color, 1.6, 0.35)
	local me = Kit.myRoot()
	if me and math.min((me.Position - a).Magnitude, (me.Position - b).Magnitude) < 5 then
		Kit.shake("Bump", me.Position, true)
	end
end

-- A coin tile was taken: the coin flips up and small coins arc away. No shake.
function handlers.coin(data)
	local at = vec(data.at)
	if not at then
		return
	end
	Sfx.vary("coin", at)
	if Kit.lod(at) == 0 then
		return
	end
	local start = CFrame.new(lifted(at, 2)) * CFrame.Angles(0, math.rad(90), 0)
	Kit.pulse(lifted(at, 2), WHITE, 0.8, 2.4, 0.08, NEON) -- core sparkle
	local coin = Kit.part(Enum.PartType.Cylinder, Vector3.new(0.4, 2.6, 2.6), start, GOLD) -- body
	if coin then
		Ui.tween(coin, 0.4, { CFrame = start * CFrame.Angles(0, math.pi * 2, 0) + Vector3.new(0, 3, 0), Size = Vector3.new(0.2, 0.6, 0.6) })
		Kit.release(coin, 0.45)
	end
	Kit.ring(lifted(at, 0.15), GOLD, 0.5, 4, 0.3) -- edge
	Kit.chunks(lifted(at, 2), GOLD, 5, Enum.PartType.Cylinder, 4, Vector3.new(0.25, 0.9, 0.9)) -- 5 small coins
	Kit.light(lifted(at, 2), GOLD, 2, 9, 0.1)
	if Kit.isMe(data.who) then
		Marks.card(lifted(at, 4), "+" .. tostring((config.Coins or {}).CoinTile or 5), GOLD, 1.8, 0.7, 3)
	end
end

-- Someone fell out: the pop at the fall-out line, seen by everyone. The victim's and the
-- griefer's own extras come from the Feed entry below.
local BYE = { "bye, %s!", "see ya, %s!", "%s has left the floor", "mind the gap, %s" }
function handlers.grief(data)
	local at = vec(data.at)
	if not at then
		return
	end
	local victim = if typeof(data.victim) == "string" then data.victim else nil
	if victim then
		falls[victim] = at
	end
	Sfx.vary("grief_hit", at, 0.8)
	task.delay(0.08, Sfx.vary, "grief_voice", at, 0.9)
	task.delay(0.3, Sfx.vary, "grief_tail", at, 0.5)
	local lod = Kit.lod(at)
	if lod == 0 then
		return
	end
	local gooTop = World.gooTop(at) -- the goo of the arena they fell in
	local splash = gooTop ~= nil and at.Y - gooTop < 8 -- went into the goo: a goo-coloured poof
	local own = GOO
	local body = victim and Kit.character(victim)
	local torso = body and (body:FindFirstChild("UpperTorso") or body:FindFirstChild("Torso") or body:FindFirstChild("Body"))
	if torso and torso:IsA("BasePart") and not splash then
		own = torso.Color -- confetti in the faller's own colour
	end
	Sfx.vary(if splash then "goo_bloop" else "fall_poof", at, 0.6)
	Kit.pulse(at, WHITE, 2, 7, 0.12, NEON) -- core: white pop
	Marks.poof(at, if splash then GOO else T.Paper, 7) -- body and edge: the outlined poof card
	Kit.ring(at, GOO, 2, 12, 0.4)
	Kit.pillar(at, WHITE, 3, 46, 0.5) -- seen from across the arena, and a vertical line for tall crops
	if lod == 2 then
		Kit.sparks(at, own, 10, 26, 0.6, 1.4, UP, -40) -- big confetti first
		task.delay(0.15, Kit.motes, at, WHITE, 10, 10, 1.1, 0.4, UP, 6) -- then small bits that drift up
		Kit.chunks(at, own, 4, Enum.PartType.Block, 7)
		Kit.dust(at, 8, 8)
	end
	if victim then
		Marks.card(lifted(at, 5), string.format(BYE[rng:NextInteger(1, #BYE)], victim), T.Paper, 2, 1.1, 6)
	end
end

Ui.onRemote("Fx", function(name, data)
	local handler = if typeof(name) == "string" then handlers[name] else nil
	if not handler then
		warn("GRIEF WARS: no effect handler for Fx event", name)
	elseif typeof(data) == "table" then
		local ok, problem = pcall(handler, data)
		if not ok then
			warn("GRIEF WARS: effect failed:", name, problem)
		end
	end
end)

-- You were pushed (the server asks this device to move you): the hit as the victim feels it.
Ui.onRemote("Knock", function(velocity)
	local root = Kit.myRoot()
	if typeof(velocity) ~= "Vector3" or velocity.Magnitude < 14 or not root then
		return -- the steady tug of a vortex is not a hit
	end
	local dir = velocity.Unit
	local at = root.Position - dir * 1.5
	Sfx.vary("knock_hit")
	Kit.pulse(at, WHITE, 1, 3.5, 0.08, NEON) -- core
	Kit.ring(root.Position - DOWN, T.Alert, 1, 4.5, 0.25) -- edge: alert means "this happened to you"
	Kit.sparks(at, WHITE, 8, 26, 0.35, 0.7, dir, -6) -- streaks along the push
	Kit.dust(root.Position - DOWN, 5, 5) -- a skid puff where you left the tile
	Kit.shake(if velocity.Magnitude > 90 then "Thump" else "Bump", nil, true)
end)

-- The kill feed tells who griefed whom: the griefer's own extras and the shared multi-grief tower.
Ui.onRemote("Feed", function(entry)
	if typeof(entry) ~= "table" then
		return
	end
	local multi = entry.multi
	if typeof(multi) == "string" and entry.killer then
		local word = string.upper(multi)
		People.multi(entry.killer, if word:find("GOBLIN") then 5 elseif word:find("MEGA") then 4 elseif word:find("TRIPLE") then 3 else 2)
	end
	if entry.youGriefed == true then
		Kit.shake("Bump", nil, true)
		local at = if typeof(entry.victim) == "string" then falls[entry.victim] else nil
		if at then -- the "+1" (coins for a ghost grief) rises from where they fell
			local ghost = entry.cause == "ghost"
			Marks.card(lifted(at, 3), if ghost then "+" .. tostring((config.Coins or {}).GhostGrief or 15) else "+1", if ghost then GOLD else T.Slime, 2.6, 0.9, 6)
		end
	end
end)

Ui.onRemote("RoundEnd", function(summary)
	if typeof(summary) == "table" and typeof(summary.winner) == "string" then
		People.win(summary.winner)
	end
	table.clear(falls)
	table.clear(lastUse)
end)

World.forceField = People.shimmer
World.start()
People.start()
