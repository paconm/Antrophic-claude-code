--!strict
-- Draws the server's "Fx" events in the world and dresses up workspace.Arena objects.
-- Built from parts, default-texture particles, a Beam, Trails, PointLights, tweens and sounds
-- (see FxKit for the caps and Sfx for the cue names; every sound id is still 0).
--
-- Every effect has the eight layers of the brief, in this order in the code:
--   core (white-hot ball) / body (item colour) / edge (ground disc) / particles / dust / light / screen / sound
-- Colour identity: an item's effects use its rarity colour plus white. Griefs use the goo colour.
-- With "reduced effects" on, only the core, gameplay warnings and sounds remain.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local Kit = require(script.Parent.FxKit)

local player = Players.LocalPlayer
local rng = Random.new()
local WHITE = Color3.new(1, 1, 1)
local DUST = Color3.fromRGB(235, 228, 210)
local GOLD = Color3.fromRGB(255, 205, 60) -- the coin's own colour (Arena.luau)
local colors = Ui.Config.Colors or {}
local GOO: Color3 = colors.Hazard or Color3.fromRGB(120, 220, 90)
local DOWN = Vector3.new(0, 2.6, 0) -- from a character's middle to the floor
local NEON = Enum.Material.Neon -- cores only; bodies stay matte so they read as stickers, not glow

local function identity(itemId: any): (Color3, string)
	local def = Ui.item(itemId)
	if def then
		return Ui.rarityColor(def.rarity), tostring(def.type)
	end
	return Ui.Theme.Paper, "knockback"
end

local function vec(value: any): Vector3?
	return if typeof(value) == "Vector3" then value else nil
end

local handlers: { [string]: (data: { [string]: any }) -> () } = {}

-- An item was used. With `delay` the item winds up first (the warn event draws the target).
function handlers.use(data)
	local from, aim = vec(data.from), vec(data.aim) or Vector3.new(0, 0, -1)
	if not from then
		return
	end
	local color, kind = identity(data.item)
	local floor = from - DOWN
	Sfx.vary("use_" .. kind, from)
	Kit.pulse(from + aim * 1.5, WHITE, 1, 3.4, 0.12, NEON) -- core
	if typeof(data.delay) == "number" and data.delay > 0 then
		Sfx.vary("windup", from)
		Kit.disc(floor, color, 9, 0.5, data.delay, 0.5) -- anticipation: a ring closing in on the user
	end
	if Ui.reduced() then
		return
	end
	Kit.pulse(from + aim * 2.5, color, 2, 6.5, 0.3) -- body
	Kit.disc(floor, color, 1.5, 8, 0.35) -- edge
	Kit.burst(from + aim * 2, color, 14, 26, 0.45, 0.7, aim, -6) -- particles, thrown along the aim
	Kit.burst(floor, DUST, 8, 7, 0.7, 1.5, nil, 3) -- dust
	Kit.light(from, color, 3, 14, 0.3) -- light
	if data.user == player.Name or data.user == player.DisplayName then
		Kit.shake(from, 0.3, 0.15) -- screen: only the user feels the kick
	end
end

local function impact(at: Vector3, color: Color3, cue: string)
	Sfx.vary(cue, at)
	Kit.pulse(at, WHITE, 1, 3.5, 0.1, NEON)
	if Ui.reduced() then
		return
	end
	Kit.pulse(at, color, 2, 6, 0.28)
	Kit.disc(at - DOWN, color, 1, 6, 0.3)
	Kit.burst(at, color, 12, 20, 0.45, 0.6)
	Kit.burst(at - DOWN, DUST, 6, 6, 0.6, 1.3, nil, 3)
	Kit.light(at, color, 3, 12, 0.25)
	Kit.shake(at, 0.25, 0.15)
end

-- A travelling ball with a trail, then an impact where it ends.
function handlers.projectile(data)
	local from, to = vec(data.from), vec(data.to)
	if not from or not to then
		return
	end
	local color = identity(data.item)
	local speed = if typeof(data.speed) == "number" and data.speed > 1 then data.speed else 100
	local seconds = math.clamp((to - from).Magnitude / speed, 0.05, 3)
	Sfx.vary("proj_fly", from)
	local aimed = if (to - from).Magnitude > 0.1 then CFrame.lookAt(from, to) else CFrame.new(from)
	local ball = Kit.part(Enum.PartType.Ball, Vector3.one * 1.7, aimed, color)
	local core = Kit.part(Enum.PartType.Ball, Vector3.one * 0.9, aimed, WHITE, 0, NEON)
	local goal = { CFrame = aimed - from + to }
	if core then
		Ui.tween(core, seconds, goal, Enum.EasingStyle.Linear)
		Kit.release(core, seconds)
	end
	if ball then
		if not Ui.reduced() then
			local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
			top.Position, bottom.Position = Vector3.new(0, 0.7, 0), Vector3.new(0, -0.7, 0)
			top.Parent, bottom.Parent = ball, ball
			local trail = Instance.new("Trail")
			trail.Attachment0, trail.Attachment1 = top, bottom
			trail.Lifetime = 0.25
			trail.Color = ColorSequence.new(WHITE, color)
			trail.Transparency = NumberSequence.new(0.15, 1)
			trail.WidthScale = NumberSequence.new(1, 0.1)
			trail.LightEmission = 0.4
			trail.Parent = ball
			local light = Instance.new("PointLight")
			light.Color, light.Brightness, light.Range, light.Shadows = color, 2, 10, false
			light.Parent = ball
		end
		Ui.tween(ball, seconds, goal, Enum.EasingStyle.Linear)
		Kit.release(ball, seconds + 0.02)
	end
	task.delay(seconds, impact, to, color, "proj_hit")
end

-- A warning on the floor: the outline shows the area, the fill grows during `delay`, then it lands.
-- This is gameplay information, so the shapes stay even with reduced effects.
function handlers.warn(data)
	local at = vec(data.at)
	if not at then
		return
	end
	local color = identity(data.item)
	local radius = if typeof(data.radius) == "number" then math.clamp(data.radius, 2, 60) else 6
	local delay = if typeof(data.delay) == "number" then math.clamp(data.delay, 0.2, 5) else 0.6
	local flat = CFrame.new(at + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
	Sfx.vary("warn_tick", at, 0.9)
	local outline = Kit.part(Enum.PartType.Cylinder, Vector3.new(0.1, radius * 2, radius * 2), flat, color, 0.75)
	if outline then
		Kit.release(outline, delay)
	end
	local fill = Kit.part(Enum.PartType.Cylinder, Vector3.new(0.2, 0.5, 0.5), flat, WHITE, 0.35)
	if fill then
		Ui.tween(fill, delay, { Size = Vector3.new(0.2, radius * 2, radius * 2), Color = color }, Enum.EasingStyle.Linear)
		Kit.release(fill, delay)
	end
	task.delay(delay, function()
		Sfx.vary("warn_boom", at)
		Kit.pulse(at, WHITE, 2, radius * 0.9, 0.12, NEON) -- core
		if Ui.reduced() then
			return
		end
		Kit.pulse(at, color, 3, radius * 1.7, 0.3) -- body
		Kit.disc(at, color, radius, radius * 1.8, 0.4) -- edge
		Kit.burst(at, color, 18, 30, 0.5, 0.8, Vector3.yAxis, -30) -- particles
		Kit.chunks(at, color, 4)
		Kit.burst(at, DUST, 10, 10, 0.8, 2, nil, 2) -- dust
		Kit.light(at + Vector3.new(0, 3, 0), color, 4, radius * 2.5, 0.35) -- light
		Kit.shake(at, 0.6, 0.25) -- screen
	end)
end

-- A trap went off: it springs up.
function handlers.trap(data)
	local at = vec(data.at)
	if not at then
		return
	end
	local color = identity(data.item)
	Sfx.vary("trap_snap", at)
	Kit.pulse(at, WHITE, 1, 3, 0.1, NEON)
	if Ui.reduced() then
		return
	end
	local spring = Kit.part(Enum.PartType.Block, Vector3.new(1.6, 0.3, 1.6), CFrame.new(at), color)
	if spring then
		Ui.tween(spring, 0.18, { Size = Vector3.new(1, 5, 1), CFrame = CFrame.new(at + Vector3.new(0, 2.5, 0)) }, Enum.EasingStyle.Back)
		task.delay(0.2, function()
			Ui.tween(spring, 0.2, { Size = Vector3.new(1.6, 0.2, 1.6), CFrame = CFrame.new(at), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		Kit.release(spring, 0.45)
	end
	Kit.disc(at, color, 1, 7, 0.35)
	Kit.burst(at, color, 14, 24, 0.6, 0.7, Vector3.yAxis, -45)
	Kit.burst(at, DUST, 6, 6, 0.6, 1.2, nil, 3)
	Kit.light(at + Vector3.new(0, 2, 0), color, 3, 12, 0.3)
	Kit.shake(at, 0.3, 0.15)
end

-- Two players swapped places: a beam between the two spots, a swirl at each end.
function handlers.swap(data)
	local a, b = vec(data.a), vec(data.b)
	if not a or not b then
		return
	end
	local color = Ui.rarityColor("Rare")
	Sfx.vary("swap", a)
	Sfx.vary("swap", b)
	for _, spot in { a, b } do
		Kit.pulse(spot, WHITE, 1.5, 5, 0.15, NEON)
		if not Ui.reduced() then
			Kit.pulse(spot, color, 6, 1, 0.3) -- body collapses inward
			Kit.disc(spot - DOWN, color, 5, 0.5, 0.3)
			Kit.burst(spot, color, 10, 14, 0.5, 0.6, Vector3.yAxis, 10)
			Kit.light(spot, color, 3, 12, 0.3)
		end
	end
	if Ui.reduced() then
		return
	end
	local first = Kit.part(Enum.PartType.Block, Vector3.one * 0.2, CFrame.new(a), color, 1)
	local second = Kit.part(Enum.PartType.Block, Vector3.one * 0.2, CFrame.new(b), color, 1)
	if first and second then
		local from, to = Instance.new("Attachment"), Instance.new("Attachment")
		from.Parent, to.Parent = first, second
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = from, to
		beam.Color = ColorSequence.new(WHITE, color)
		beam.Width0, beam.Width1 = 1.6, 1.6
		beam.FaceCamera = true
		beam.LightEmission = 0.5
		beam.Parent = first
		Ui.tween(beam, 0.35, { Width0 = 0, Width1 = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	if first then
		Kit.release(first, 0.4)
	end
	if second then
		Kit.release(second, 0.4)
	end
end

function handlers.coin(data)
	local at = vec(data.at)
	if not at then
		return
	end
	Sfx.vary("coin", at)
	if Ui.reduced() then
		return -- reduced effects: the sound and the HUD number are enough
	end
	local start = CFrame.new(at + Vector3.new(0, 2, 0)) * CFrame.Angles(0, math.rad(90), 0)
	local coin = Kit.part(Enum.PartType.Cylinder, Vector3.new(0.4, 2.4, 2.4), start, GOLD)
	if coin then
		Ui.tween(coin, 0.5, { CFrame = start * CFrame.Angles(0, math.pi, 0) + Vector3.new(0, 5, 0), Transparency = 1, Size = Vector3.new(0.4, 3.4, 3.4) })
		Kit.release(coin, 0.55)
	end
	Kit.pulse(at + Vector3.new(0, 2, 0), WHITE, 0.8, 2.4, 0.1, NEON)
	Kit.disc(at, GOLD, 0.5, 4, 0.3)
	Kit.burst(at + Vector3.new(0, 2, 0), GOLD, 8, 14, 0.5, 0.45, Vector3.yAxis, -12)
	Kit.light(at + Vector3.new(0, 2, 0), GOLD, 2, 9, 0.25)
end

-- Someone fell: the moment at the fall point. Sound is layered: transient, the meme voice, a tail.
local BYE = { "bye, %s!", "see ya, %s!", "%s has left the floor", "mind the gap, %s" }
function handlers.grief(data)
	local at = vec(data.at)
	if not at then
		return
	end
	Sfx.vary("grief_hit", at, 0.8)
	task.delay(0.08, Sfx.vary, "grief_voice", at, 0.9)
	task.delay(0.3, Sfx.vary, "grief_tail", at, 0.5)
	Kit.pulse(at, WHITE, 2, 7, 0.12, NEON) -- core
	if Ui.reduced() then
		return
	end
	Kit.pulse(at, GOO, 3, 11, 0.35) -- body: a goo splash
	Kit.disc(at, GOO, 2, 15, 0.45) -- edge
	local pillar = Kit.part(Enum.PartType.Block, Vector3.new(3, 4, 3), CFrame.new(at), WHITE, 0.2, NEON)
	if pillar then -- a pillar shoots up so the fall is seen from across the arena
		Ui.tween(pillar, 0.5, { Size = Vector3.new(0.2, 46, 0.2), CFrame = CFrame.new(at + Vector3.new(0, 23, 0)), Transparency = 1 }, Enum.EasingStyle.Quart)
		Kit.release(pillar, 0.55)
	end
	Kit.burst(at, GOO, 10, 26, 0.6, 1.6, Vector3.yAxis, -40) -- big particles first
	Kit.chunks(at, GOO, 4)
	task.delay(0.15, Kit.burst, at, WHITE, 16, 10, 1.1, 0.4, Vector3.yAxis, 6) -- then small ones that drift up
	Kit.burst(at, DUST, 8, 8, 0.8, 2, nil, 2) -- dust
	Kit.light(at + Vector3.new(0, 4, 0), GOO, 4, 22, 0.4) -- light
	Kit.shake(at, 0.5, 0.25) -- screen
	if typeof(data.victim) == "string" then
		local host = Kit.part(Enum.PartType.Block, Vector3.one * 0.2, CFrame.new(at + Vector3.new(0, 5, 0)), WHITE, 1)
		if host then
			local board = Instance.new("BillboardGui")
			board.Size = UDim2.fromOffset(260, 40)
			board.AlwaysOnTop = true
			board.MaxDistance = 160
			board.Adornee = host
			Ui.label({ Parent = board, Text = string.format(BYE[rng:NextInteger(1, #BYE)], data.victim), TextSize = 22, Tilt = rng:NextNumber(-5, 5) })
			board.Parent = host
			Ui.tween(host, 1.1, { CFrame = CFrame.new(at + Vector3.new(0, 11, 0)) })
			Kit.release(host, 1.15)
		end
	end
end

Ui.onRemote("Fx", function(name, data)
	local handler = if typeof(name) == "string" then handlers[name] else nil
	if handler and typeof(data) == "table" then
		local ok, problem = pcall(handler, data)
		if not ok then
			warn("GRIEF WARS: effect failed:", name, problem)
		end
	end
end)

----------------------------------------------------------------------
-- Dressing the arena: warning tiles wobble, pickups and coins spin and bob
----------------------------------------------------------------------
local spinners: { [BasePart]: { base: CFrame, phase: number } } = {}
local spinnerCount = 0
local wobbling: { [BasePart]: boolean } = {}
local wobbleCount = 0
local crackColor: Color3? = colors.TileCrack
local wobbleColor: Color3? = colors.TileWobble

local function near(a: Color3, b: Color3?): boolean
	return b ~= nil and math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.03
end

local function myDistance(position: Vector3): number
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then (root.Position - position).Magnitude else 1000
end

-- A tile is three slabs that share one centre: tilt each around that centre and put it back.
-- Local only, and always restored, so it never disagrees with the server for long.
local function wobbleTile(tile: BasePart)
	if Ui.reduced() or wobbling[tile] or wobbleCount >= 12 or myDistance(tile.Position) > 120 then
		return
	end
	wobbling[tile] = true
	wobbleCount += 1
	if near(tile.Color, wobbleColor) and myDistance(tile.Position) < 24 then
		Sfx.vary("tile_wobble", tile.Position, 0.4)
	end
	local slabs: { [BasePart]: CFrame } = { [tile] = tile.CFrame }
	for _, child in tile:GetChildren() do
		if child:IsA("BasePart") and child.Name == "Tile" then
			slabs[child] = child.CFrame
		end
	end
	task.spawn(function()
		for i = 1, 4 do
			local tilt = CFrame.Angles(math.rad(if i % 2 == 0 then 2.5 else -2.5), 0, math.rad(if i > 2 then 2 else -2))
			for slab, base in slabs do
				if slab.Parent then
					Ui.tween(slab, 0.07, { CFrame = CFrame.new(base.Position) * tilt * base.Rotation }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				end
			end
			task.wait(0.07)
		end
		for slab, base in slabs do
			if slab.Parent then
				Ui.tween(slab, 0.06, { CFrame = base })
			end
		end
		wobbling[tile] = nil
		wobbleCount -= 1
	end)
end

local function dress(item: Instance, arena: Instance)
	if not item:IsA("BasePart") then
		return
	end
	if item.Name == "Tile" and item.Parent == arena then
		item:GetPropertyChangedSignal("Color"):Connect(function()
			if near(item.Color, crackColor) or near(item.Color, wobbleColor) then
				wobbleTile(item)
			end
		end)
	elseif (item.Name == "Pickup" or item.Name == "Coin") and item.Anchored and spinnerCount < 90 then
		spinners[item] = { base = item.CFrame, phase = rng:NextNumber(0, 6) }
		spinnerCount += 1
		item.Destroying:Connect(function()
			if spinners[item] then
				spinners[item] = nil
				spinnerCount -= 1
			end
		end)
		if item.Name == "Pickup" then
			task.defer(function() -- the rarity colour always comes with its shape, in the world too
				local rarity = item:GetAttribute("Rarity")
				if typeof(rarity) == "string" and item.Parent then
					local board = Instance.new("BillboardGui")
					board.Name = "RarityShape"
					board.Size = UDim2.fromOffset(30, 30)
					board.StudsOffset = Vector3.new(0, 2.4, 0)
					board.MaxDistance = 90
					board.Adornee = item
					Ui.rarityBadge(rarity, { Parent = board, Px = 26, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
					board.Parent = item
				end
			end)
		end
	end
end

RunService.Heartbeat:Connect(function()
	if spinnerCount == 0 or Ui.reduced() then
		return
	end
	local t = os.clock()
	local camera = workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	for item, spin in spinners do
		-- Far away nobody sees the spin: skip the write.
		if item.Parent and (spin.base.Position - eye).Magnitude < 120 then
			item.CFrame = CFrame.new(spin.base.Position + Vector3.new(0, math.sin(t * 2 + spin.phase) * 0.3, 0))
				* CFrame.Angles(0, t * 1.8 + spin.phase, 0) * spin.base.Rotation
		end
	end
end)

local function watchArena(arena: Instance)
	for _, item in arena:GetDescendants() do
		dress(item, arena)
	end
	arena.DescendantAdded:Connect(function(item)
		dress(item, arena)
	end)
end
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
