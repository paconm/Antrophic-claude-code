--!strict
-- FxWorld: dresses what the server puts in workspace.Arena. Nothing here changes the game:
-- the server owns every tile, trap, pickup and the goo; this only adds the layers around them.
--
--   Pickup     pops in with a ring and a light column, spins and bobs on a glow, bursts when taken
--   Coin       spins and bobs
--   Trap       blinks and grows its trigger ring while arming (the telegraph), "ding", then bobs
--   Roamer     a rimmed zone that follows it, its own colour, a rarity badge, a few particles
-- Tiles and the goo are in FxArena.
-- Per-frame work is one loop over pickups, coins, traps, roamers and the goo (under 100 things),
-- never over tiles. Tiles cost one colour watcher each and one shared removal listener.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local Kit = require(script.Parent.FxKit)
local Style = require(script.Parent.FxStyle)
local Marks = require(script.Parent.FxMarks)
local Arena = require(script.Parent.FxArena)

local World = {}
World.gooTop = Arena.gooTop
World.forceField = nil :: ((model: Model, field: Instance) -> ())? -- set by Fx.client (respawn shimmer)

local rng = Random.new()
local WHITE, INK = Kit.WHITE, Kit.INK
local fixed, gone = Arena.fixed, Arena.gone
local FLAT = CFrame.Angles(0, 0, math.rad(90))

local spinners: { [BasePart]: { base: CFrame, phase: number, spin: boolean } } = {}
local spinnerCount = 0
local roamers: { [BasePart]: { rim: Part?, area: Part?, drop: number } } = {}
local bots: { [Model]: boolean } = {}
-- When each arena folder now in the workspace appeared (more than one can exist: a starter round
-- next to the main round). An arena that has left is not in here, and its parts get no effects.
local born: { [Instance]: number } = {}

local function badge(item: BasePart, rarity: string, lift: number)
	local board = Instance.new("BillboardGui")
	board.Name = "RarityShape"
	board.Size = UDim2.fromOffset(30, 30)
	board.StudsOffsetWorldSpace = Vector3.new(0, lift, 0)
	board.MaxDistance = 90
	board.Adornee = item
	Ui.rarityBadge(rarity, { Parent = board, Px = 26, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	board.Parent = item
end

-- The closest character (player or bot) to a point, for "did this hit someone?"
function World.nearestBody(position: Vector3, range: number): BasePart?
	local best: BasePart? = nil
	local bestDistance = range
	local function try(model: Model?)
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and (root.Position - position).Magnitude <= bestDistance then
			best, bestDistance = root, (root.Position - position).Magnitude
		end
	end
	for _, other in Players:GetPlayers() do
		try(other.Character)
	end
	for bot in bots do
		try(bot)
	end
	return best
end

----------------------------------------------------------------------
-- Pickups, coins, traps, roamers
----------------------------------------------------------------------
local function spin(item: BasePart, turning: boolean, base: CFrame?)
	if spinnerCount >= 90 or spinners[item] then
		return
	end
	spinners[item] = { base = base or item.CFrame, phase = rng:NextNumber(0, 6), spin = turning }
	spinnerCount += 1
	gone(item, function()
		spinners[item] = nil
		spinnerCount -= 1
	end)
end

local function dressPickup(item: BasePart, fresh: boolean, arena: Instance)
	local rarity = item:GetAttribute("Rarity")
	if typeof(rarity) ~= "string" then
		return
	end
	local color = Ui.rarityColor(rarity)
	local floor = item.Position - Vector3.new(0, 2.3, 0)
	badge(item, rarity, 2.4) -- the rarity colour always comes with its shape, in the world too
	local glow = fixed(Enum.PartType.Cylinder, Vector3.new(0.1, 4.4, 4.4), CFrame.new(floor) * FLAT, color, 0.6)
	if fresh then -- spawn: pop in, ring, and a light column so it is noticed from across the layer
		local full = item.Size
		item.Size = full * 0.2
		Ui.tween(item, 0.3, { Size = full }, Enum.EasingStyle.Back)
		Kit.ring(floor, color, 0.5, 5, 0.4)
		Kit.pillar(floor, color, 2, 16, 0.5)
		Kit.motes(item.Position, WHITE, 8, 8, 0.7, 0.4, Vector3.yAxis, 4)
	end
	gone(item, function()
		if glow then
			glow:Destroy()
		end
		if born[arena] == nil or Kit.lod(item.Position) == 0 then
			return
		end
		-- taken (or its tile fell): core, edge, particles in the rarity colour
		Kit.pulse(item.Position, WHITE, 1, 3.5, 0.12, Kit.NEON)
		Kit.ring(floor, color, 1, 4, 0.3)
		Kit.sparks(item.Position, color, 8, 16, 0.45, 0.6, Vector3.yAxis, -20)
		local root = Kit.myRoot()
		if root and (root.Position - item.Position).Magnitude < 6 then
			Sfx.vary("pickup")
			Marks.emblem(root, rarity, 3, 0.6, 5)
		end
	end)
end

local function dressTrap(item: BasePart, fresh: boolean)
	local look = Style.of(item:GetAttribute("Item"))
	local radius: number = if typeof(look.effect.radius) == "number" then look.effect.radius else 3
	local arm: number = if fresh and typeof(look.effect.arm) == "number" then look.effect.arm else 0
	local floor = item.Position - Vector3.new(0, 0.2, 0)
	item.Color = look.tint
	badge(item, look.rarity, 2.2)
	-- The trigger ring: dark rim plus the rarity colour, flat and see-through. It grows while the trap arms.
	local rim = fixed(Enum.PartType.Cylinder, Vector3.new(0.08, 1, 1), CFrame.new(floor) * FLAT, INK, 0.5)
	local ring = fixed(Enum.PartType.Cylinder, Vector3.new(0.1, 1, 1), CFrame.new(floor + Vector3.new(0, 0.05, 0)) * FLAT, look.color, 0.75)
	local wide = radius * 2
	local hop = item.CFrame
	if rim then
		Ui.tween(rim, math.max(arm, 0.05), { Size = Vector3.new(0.08, wide + 0.8, wide + 0.8) }, Enum.EasingStyle.Linear)
	end
	if ring then
		Ui.tween(ring, math.max(arm, 0.05), { Size = Vector3.new(0.1, wide, wide) }, Enum.EasingStyle.Linear)
	end
	if arm > 0 then
		item.Transparency = 0.6 -- see-through and hopping while it cannot hurt yet
		Kit.dust(floor, 4, 4)
		Ui.tween(item, arm * 0.5, { CFrame = hop + Vector3.new(0, 1.2, 0) }).Completed:Once(function()
			if item.Parent then
				Ui.tween(item, arm * 0.5, { CFrame = hop }, Enum.EasingStyle.Bounce)
			end
		end)
	end
	task.delay(arm, function()
		if not item.Parent then
			return
		end
		item.Transparency = 0
		if arm > 0 then -- armed: one bright "ding"
			Sfx.vary("trap_arm", item.Position, 0.6)
			Kit.pulse(item.Position + Vector3.new(0, 1, 0), WHITE, 0.8, 3, 0.12, Kit.NEON)
			Kit.ring(floor + Vector3.new(0, 0.1, 0), look.color, radius * 0.6, radius * 1.2, 0.25)
			if look.rank >= 4 then
				Marks.emblem(item.Position, look.rarity, 3 + look.rank * 0.4, 0.6, 3)
			end
		end
		spin(item, false, hop)
	end)
	gone(item, function()
		if rim then
			rim:Destroy()
		end
		if ring then
			ring:Destroy()
		end
	end)
end

local function dressRoamer(item: BasePart, fresh: boolean, arena: Instance)
	local look = Style.of(item:GetAttribute("Item"))
	local radius: number = if typeof(look.effect.radius) == "number" then look.effect.radius else 4
	local drop = radius * 0.75 - 0.15 -- the server keeps the ball this far above the floor
	local floor = item.Position - Vector3.new(0, drop, 0)
	local patch = look.prop == "disc" -- puddles and patches are the floor zone itself, not a ball
	item.Color = look.tint
	item.Transparency = if patch then 1 elseif look.prop == "cloud" or look.prop == "box" then 0.5 else 0
	badge(item, look.rarity, radius * 0.75 + 2)
	local rim = fixed(Enum.PartType.Cylinder, Vector3.new(0.08, radius * 2 + 0.8, radius * 2 + 0.8), CFrame.new(floor) * FLAT, INK, 0.5)
	local area = fixed(Enum.PartType.Cylinder, Vector3.new(0.1, radius * 2, radius * 2), CFrame.new(floor + Vector3.new(0, 0.05, 0)) * FLAT,
		if patch then look.tint else look.color, if patch then 0.45 else 0.78)
	roamers[item] = { rim = rim, area = area, drop = drop }
	local emitter = Instance.new("ParticleEmitter") -- rides on the server's part, so it follows for free
	emitter.Name = "FxAmbient"
	emitter.Rate = if Kit.quality() == 0 then 0 else 2
	emitter.Color = ColorSequence.new(look.tint)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
	emitter.Lifetime = NumberRange.new(0.8, 1.2)
	emitter.Speed = NumberRange.new(3, 6)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, if look.effect.pull then -6 else 4, 0)
	emitter.Parent = item
	if fresh then -- arrival: a squash-in, a ring, dust and the rarity's shape
		local full = item.Size
		item.Size = Vector3.new(full.X * 1.3, full.Y * 0.4, full.Z * 1.3)
		Ui.tween(item, 0.4, { Size = full }, Enum.EasingStyle.Back)
		Kit.ring(floor + Vector3.new(0, 0.1, 0), look.color, 1, radius * 1.3, 0.4)
		Kit.dust(floor, 8, radius)
		Marks.emblem(item.Position, look.rarity, 3 + look.rank * 0.5, 0.7, radius)
	end
	gone(item, function()
		roamers[item] = nil
		if rim then
			rim:Destroy()
		end
		if area then
			area:Destroy()
		end
		if born[arena] ~= nil and Kit.lod(item.Position) == 2 then -- leaving: it pops, nothing is left behind
			Marks.poof(item.Position, look.tint, math.clamp(radius, 3, 7))
			Kit.sparks(item.Position, look.tint, 10, 14, 0.6, 0.7, nil, -12)
		end
	end)
end

----------------------------------------------------------------------
-- Watching the arena
----------------------------------------------------------------------
local function dress(item: Instance, arena: Instance)
	if item:IsA("Model") and item.Parent == arena then
		bots[item] = true
		gone(item, function()
			bots[item] = nil
		end)
		item.ChildAdded:Connect(function(child)
			if child:IsA("ForceField") and World.forceField then
				World.forceField(item, child)
			end
		end)
		return
	end
	if not item:IsA("BasePart") then
		return
	end
	local fresh = os.clock() - (born[arena] or 0) > 1 -- not part of the arena as it was built
	if item.Name == "Tile" and item.Parent == arena then
		Arena.watchTile(item)
	elseif item.Name == "Coin" and item.Anchored then
		spin(item, true)
	elseif item.Name == "Goo" then
		Arena.dressGoo(item)
	elseif item.Name == "Pickup" or item.Name == "Trap" or item.Name == "Roamer" then
		task.defer(function() -- attributes are set before the part is parented; one frame makes sure
			if not item.Parent then
				return
			elseif item.Name == "Pickup" then
				spin(item, true)
				dressPickup(item, fresh, arena)
			elseif item.Name == "Trap" then
				dressTrap(item, fresh)
			else
				dressRoamer(item, fresh, arena)
			end
		end)
	end
end

local function watchArena(arena: Instance)
	born[arena] = os.clock()
	for _, item in arena:GetDescendants() do
		dress(item, arena)
	end
	arena.DescendantAdded:Connect(function(item)
		dress(item, arena)
	end)
	arena.ChildRemoved:Connect(function(child)
		if born[arena] ~= nil and child.Name == "Tile" and child:IsA("BasePart") then
			Arena.tileGone(child)
		end
	end)
	gone(arena, function()
		born[arena] = nil -- the round is over: 1,300 tiles leaving at once is not 1,300 effects
	end)
end

function World.start()
	RunService.Heartbeat:Connect(function()
		local t = os.clock()
		for item, zone in roamers do -- zones are telegraphs: they follow in every setting
			local floor = item.Position - Vector3.new(0, zone.drop, 0)
			if zone.rim then
				zone.rim.CFrame = CFrame.new(floor) * FLAT
			end
			if zone.area then
				zone.area.CFrame = CFrame.new(floor + Vector3.new(0, 0.05, 0)) * FLAT
			end
		end
		Arena.stepGoo(t)
		if spinnerCount == 0 or Kit.quality() == 0 then
			return -- reduced effects: no idle bobbing
		end
		local camera = workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero
		for item, spinner in spinners do
			-- Far away nobody sees the spin: skip the write.
			if item.Parent and (spinner.base.Position - eye).Magnitude < 120 then
				local bob = CFrame.new(spinner.base.Position + Vector3.new(0, math.sin(t * 2 + spinner.phase) * 0.3 + 0.3, 0))
				item.CFrame = if spinner.spin then bob * CFrame.Angles(0, t * 1.8 + spinner.phase, 0) * spinner.base.Rotation else bob * spinner.base.Rotation
			end
		end
	end)
	workspace.ChildAdded:Connect(function(child)
		if child.Name == "Arena" then
			watchArena(child)
		end
	end)
	for _, child in workspace:GetChildren() do
		if child.Name == "Arena" then
			watchArena(child)
		end
	end
end

return World
