--!strict
-- FxKit: cheap world-space effect primitives for the Fx* scripts. Parts, default-texture
-- ParticleEmitters, PointLights, Beams, Trails and tweens only (no image, mesh or sound assets).
--
-- Budgets (docs/EFFECTS_AND_SOUND.md section D), held here so no caller can break them:
--   parts     pooled, MAX_PARTS live at once; over the cap a layer is skipped, never queued
--   emitters  pooled, MAX_EMITTERS (15 with reduced effects); particles are paid from a bucket
--   lights    MAX_LIGHTS pooled hosts, no shadows, 0.3 s at most, none with reduced effects
--   beams     MAX_BEAMS beams and trails together (4 with reduced effects)
--   distance  Kit.lod(position): 2 = full, 1 = core and ring only (over 80 studs), 0 = nothing (over 120)
--   quality   Kit.quality(): 0 reduced effects, 1 low (Roblox quality 1-3 or a slow frame rate), 2 normal
-- Reduced effects: no shake, tint, light, dust or small particles; big particles halved.
-- Telegraphs, cores, bodies, edges and rarity shapes are never thinned: callers draw those with
-- Kit.part / Kit.disc / Kit.ring, which only fail when the part pool is full.
--
--   Kit.part(shape, size, cframe, color, transparency?, material?) -> Part?      Kit.release(part, after?)
--   Kit.pulse(position, color, fromSize, toSize, seconds, material?)   a ball that swells and fades (core, body)
--   Kit.disc(position, color, fromRadius, toRadius, seconds, transparency?, keep?) -> Part?   flat disc
--   Kit.ring(position, color, fromRadius, toRadius, seconds)   disc with a dark rim under it (edge layer)
--   Kit.pillar(position, color, width, height, seconds)        a light column: reads from across the arena
--   Kit.sparks(position, color, count, speed, life, size, direction?, gravity?)   big particles
--   Kit.motes(...)   small particles (same arguments)          Kit.dust(position, count, spread?)
--   Kit.chunks(position, color, count, shape?, reach?, stretch?)   debris parts in the rarity's part shape
--   Kit.light(position, color, brightness, range, seconds)
--   Kit.beam(from, to, color, width, seconds)                  Kit.trail(part, color, lifetime, half)
--   Kit.board(target, studs, seconds, onTop?) -> BillboardGui? a camera-facing card (target: Vector3 or Instance)
--   Kit.follow(part, target, offset, seconds)                  keeps a part on a moving thing
--   Kit.shake / Kit.flash / Kit.border      the screen layer (FxScreen)
--   Kit.quality / Kit.amount / Kit.lod / Kit.myRoot / Kit.character / Kit.isMe   (FxBudget)

local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Ui)

local Budget = require(script.Parent.FxBudget)
local Screen = require(script.Parent.FxScreen)

local Kit = {}
Kit.quality, Kit.amount, Kit.lod = Budget.quality, Budget.amount, Budget.lod
Kit.myRoot, Kit.character, Kit.isMe = Budget.myRoot, Budget.character, Budget.isMe

local MAX_PARTS = 110
local MAX_EMITTERS = 40
local MAX_LIGHTS = 6
local MAX_BEAMS = 12
local MAX_BOARDS = 40 -- 25 debuff marks at once (Screen Off) must still leave room
local MAX_FOLLOW = 14
local PARTICLE_BUCKET = 600 -- about the live particle cap; refilled once a second
local FAR = CFrame.new(0, -5000, 0)
local INK = Ui.Theme.Ink
local DUST = Color3.fromRGB(235, 228, 210)

Kit.INK = INK
Kit.WHITE = Color3.new(1, 1, 1)
Kit.NEON = Enum.Material.Neon -- cores only; bodies stay matte so they read as stickers

local rng = Random.new()
local pool: { Part } = {}
local liveParts = 0
local liveLights, liveBeams, liveBoards = 0, 0, 0
local emitters: { { part: Part, emitter: ParticleEmitter } } = {}
local emitterCount = 0
local lights: { { part: Part, light: PointLight } } = {}
local lightCount = 0
local particleBudget = PARTICLE_BUCKET
local folder: Folder? = nil
local following: { { part: BasePart, target: BasePart, offset: CFrame, untilTime: number } } = {}

RunService.Heartbeat:Connect(function(dt)
	local limit = if Kit.quality() == 0 then 200 else PARTICLE_BUCKET
	particleBudget = math.min(limit, particleBudget + limit * dt)
	if #following > 0 then
		local t = os.clock()
		for index = #following, 1, -1 do
			local item = following[index]
			if t > item.untilTime or not item.part.Parent or not item.target.Parent then
				table.remove(following, index)
			else
				item.part.CFrame = CFrame.new(item.target.Position) * item.offset
			end
		end
	end
end)

local function home(): Folder
	local current = folder
	if current and current.Parent then
		return current
	end
	local made = Instance.new("Folder")
	made.Name = "GW_Fx"
	made.Parent = workspace
	folder = made
	return made
end
Kit.home = home

local function rawPart(): Part
	local part = Instance.new("Part")
	part.Name = "Fx"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = home()
	return part
end

function Kit.part(shape: Enum.PartType, size: Vector3, cframe: CFrame, color: Color3, transparency: number?, material: Enum.Material?): Part?
	if liveParts >= MAX_PARTS then
		return nil
	end
	local part = table.remove(pool)
	if not part or not part.Parent then
		part = rawPart()
	end
	local made = part :: Part
	made.Shape = shape
	made.Size = size
	made.CFrame = cframe
	made.Color = color
	made.Transparency = transparency or 0
	made.Material = material or Enum.Material.SmoothPlastic
	liveParts += 1
	return made
end

function Kit.release(part: Part, after: number?)
	task.delay(after or 0, function()
		liveParts -= 1
		if not part.Parent then
			return -- the folder was removed; drop it
		end
		part:ClearAllChildren()
		part.Transparency = 1
		part.CFrame = FAR
		if #pool < MAX_PARTS then
			table.insert(pool, part)
		else
			part:Destroy()
		end
	end)
end

-- True while the pool is more than half used: callers drop their extra layers first.
function Kit.busy(): boolean
	return liveParts > MAX_PARTS / 2
end

-- Decoration stops 30 parts before the cap, so a telegraph always finds a part.
local function spare(): boolean
	return liveParts < MAX_PARTS - 30
end

function Kit.pulse(position: Vector3, color: Color3, fromSize: number, toSize: number, seconds: number, material: Enum.Material?)
	if not spare() then
		return
	end
	local ball = Kit.part(Enum.PartType.Ball, Vector3.one * fromSize, CFrame.new(position), color, 0.1, material)
	if ball then
		Ui.tween(ball, seconds, { Size = Vector3.one * toSize, Transparency = 1 })
		Kit.release(ball, seconds + 0.05)
	end
end

-- A cylinder lying flat. Shrinks when toRadius < fromRadius. With `keep` it holds its
-- transparency (telegraphs) instead of fading out.
function Kit.disc(position: Vector3, color: Color3, fromRadius: number, toRadius: number, seconds: number, transparency: number?, keep: boolean?): Part?
	local flat = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	local disc = Kit.part(Enum.PartType.Cylinder, Vector3.new(0.12, fromRadius * 2, fromRadius * 2), flat, color, transparency or 0.35)
	if disc then
		local goal: { [string]: any } = { Size = Vector3.new(0.12, toRadius * 2, toRadius * 2) }
		if not keep then
			goal.Transparency = 1
		end
		Ui.tween(disc, seconds, goal, if keep then Enum.EasingStyle.Linear else Enum.EasingStyle.Quart)
		Kit.release(disc, seconds + 0.05)
	end
	return disc
end

-- The edge layer: a coloured shock ring with a dark rim so it reads on light and on dark tiles.
function Kit.ring(position: Vector3, color: Color3, fromRadius: number, toRadius: number, seconds: number)
	Kit.disc(position - Vector3.new(0, 0.05, 0), INK, fromRadius + 0.5, toRadius + 0.7, seconds, 0.45)
	Kit.disc(position, color, fromRadius, toRadius, seconds, 0.3)
end

function Kit.pillar(position: Vector3, color: Color3, width: number, height: number, seconds: number)
	if not spare() then
		return
	end
	local pillar = Kit.part(Enum.PartType.Block, Vector3.new(width, 2, width), CFrame.new(position), color, 0.25, Kit.NEON)
	if pillar then
		Ui.tween(pillar, seconds, { Size = Vector3.new(0.2, height, 0.2), CFrame = CFrame.new(position + Vector3.new(0, height / 2, 0)), Transparency = 1 }, Enum.EasingStyle.Quart)
		Kit.release(pillar, seconds + 0.05)
	end
end

local function emit(position: Vector3, color: Color3, count: number, speed: number, life: number, size: number, direction: Vector3?, gravity: number?, small: boolean)
	local wanted = Kit.amount(count, small)
	if Kit.lod(position) < 2 or wanted < 1 then
		return
	end
	local amount = math.floor(math.min(wanted, particleBudget))
	if amount < 2 then
		return
	end
	local slot = table.remove(emitters)
	if not slot then
		if emitterCount >= (if Kit.quality() == 0 then 15 else MAX_EMITTERS) then
			return
		end
		emitterCount += 1
		local part = rawPart()
		part.Size = Vector3.one * 0.2
		part.Transparency = 1
		local emitter = Instance.new("ParticleEmitter")
		emitter.Rate = 0
		emitter.Drag = 2
		emitter.RotSpeed = NumberRange.new(-180, 180)
		emitter.LightEmission = 0.3
		emitter.EmissionDirection = Enum.NormalId.Front
		emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
		emitter.Parent = part
		slot = { part = part, emitter = emitter }
	end
	local used = slot :: { part: Part, emitter: ParticleEmitter }
	if not used.part.Parent then
		emitterCount -= 1
		return -- the folder was removed with this host in it
	end
	particleBudget -= amount
	local emitter = used.emitter
	used.part.CFrame = if direction and direction.Magnitude > 0.01 then CFrame.lookAt(position, position + direction) else CFrame.new(position)
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	emitter.Lifetime = NumberRange.new(life * 0.6, life)
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.SpreadAngle = if direction then Vector2.new(28, 28) else Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, gravity or -20, 0)
	emitter:Emit(amount)
	task.delay(life + 0.1, table.insert, emitters, used)
end

function Kit.sparks(position: Vector3, color: Color3, count: number, speed: number, life: number, size: number, direction: Vector3?, gravity: number?)
	emit(position, color, count, speed, life, size, direction, gravity, false)
end

function Kit.motes(position: Vector3, color: Color3, count: number, speed: number, life: number, size: number, direction: Vector3?, gravity: number?)
	emit(position, color, count, speed, life, size, direction, gravity, true)
end

-- Dust is the first layer to go: off with reduced effects and when the pool is busy.
function Kit.dust(position: Vector3, count: number, spread: number?)
	if not Kit.busy() then
		emit(position, DUST, count, spread or 7, 0.7, 1.6, nil, 3, true)
	end
end

function Kit.light(position: Vector3, color: Color3, brightness: number, range: number, seconds: number)
	if Kit.quality() == 0 or liveLights >= MAX_LIGHTS or Kit.lod(position) < 2 then
		return
	end
	local slot = table.remove(lights)
	if not slot then
		if lightCount >= MAX_LIGHTS then
			return
		end
		lightCount += 1
		local part = rawPart()
		part.Size = Vector3.one * 0.2
		part.Transparency = 1
		local light = Instance.new("PointLight")
		light.Shadows = false
		light.Parent = part
		slot = { part = part, light = light }
	end
	local used = slot :: { part: Part, light: PointLight }
	if not used.part.Parent then
		lightCount -= 1
		return
	end
	liveLights += 1
	local life = math.min(seconds, 0.3)
	used.part.CFrame = CFrame.new(position)
	used.light.Color, used.light.Brightness, used.light.Range = color, brightness, range
	Ui.tween(used.light, life, { Brightness = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(life + 0.03, function()
		liveLights -= 1
		table.insert(lights, used)
	end)
end

-- Debris: tweened parts, never physics. `shape` is the rarity's part shape (see FxStyle).
function Kit.chunks(position: Vector3, color: Color3, count: number, shape: Enum.PartType?, reach: number?, stretch: Vector3?)
	if Kit.lod(position) < 2 or not spare() then
		return
	end
	local amount = Kit.amount(count)
	if Kit.busy() then
		amount = math.ceil(amount / 3)
	end
	local far = reach or 6
	for _ = 1, amount do
		local size = rng:NextNumber(0.8, 1.5)
		local chunk = Kit.part(shape or Enum.PartType.Block, (stretch or Vector3.one) * size, CFrame.new(position) * CFrame.Angles(0, rng:NextNumber(0, 6), math.rad(45)), color)
		if not chunk then
			return
		end
		local angle = rng:NextNumber(0, math.pi * 2)
		local out = rng:NextNumber(far * 0.5, far)
		local goal = CFrame.new(position + Vector3.new(math.cos(angle) * out, rng:NextNumber(2, far), math.sin(angle) * out))
			* CFrame.Angles(rng:NextNumber(-3, 3), rng:NextNumber(-3, 3), 0)
		Ui.tween(chunk, 0.45, { CFrame = goal, Size = Vector3.one * 0.1 }, Enum.EasingStyle.Quad)
		Kit.release(chunk, 0.5)
	end
end

local function beamSlot(seconds: number): boolean
	if liveBeams >= (if Kit.quality() == 0 then 4 else MAX_BEAMS) then
		return false
	end
	liveBeams += 1
	task.delay(seconds, function()
		liveBeams -= 1
	end)
	return true
end

function Kit.beam(from: Vector3, to: Vector3, color: Color3, width: number, seconds: number)
	if not spare() or not beamSlot(seconds) then
		return
	end
	local first = Kit.part(Enum.PartType.Block, Vector3.one * 0.2, CFrame.new(from), color, 1)
	local second = Kit.part(Enum.PartType.Block, Vector3.one * 0.2, CFrame.new(to), color, 1)
	if first and second then
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Parent, b.Parent = first, second
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a, b
		beam.Color = ColorSequence.new(Kit.WHITE, color)
		beam.Width0, beam.Width1 = width, width
		beam.FaceCamera = true
		beam.LightEmission = 0.5
		beam.Parent = first
		Ui.tween(beam, seconds, { Width0 = 0, Width1 = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	if first then
		Kit.release(first, seconds + 0.05)
	end
	if second then
		Kit.release(second, seconds + 0.05)
	end
end

-- A trail on a pooled part (Kit.release clears it). Off with reduced effects.
function Kit.trail(part: BasePart, color: Color3, lifetime: number, half: number)
	if Kit.quality() == 0 or not beamSlot(lifetime + 1) then
		return
	end
	local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
	top.Position, bottom.Position = Vector3.new(0, half, 0), Vector3.new(0, -half, 0)
	top.Parent, bottom.Parent = part, part
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = top, bottom
	trail.Lifetime = lifetime
	trail.Color = ColorSequence.new(Kit.WHITE, color)
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.WidthScale = NumberSequence.new(1, 0.1)
	trail.LightEmission = 0.4
	trail.Parent = part
end

-- A camera-facing card sized in studs, so it shrinks with distance like the world does.
function Kit.board(target: Vector3 | Instance, studs: number, seconds: number, onTop: boolean?): BillboardGui?
	if liveBoards >= MAX_BOARDS then
		return nil
	end
	local board = Instance.new("BillboardGui")
	board.Name = "FxBoard"
	board.Size = UDim2.fromScale(studs, studs)
	board.MaxDistance = 140
	board.AlwaysOnTop = onTop == true
	board.LightInfluence = 0
	if typeof(target) == "Vector3" then
		local host = Kit.part(Enum.PartType.Block, Vector3.one * 0.2, CFrame.new(target), Kit.WHITE, 1)
		if not host then
			board:Destroy()
			return nil
		end
		board.Adornee = host
		board.Parent = host
		Kit.release(host, seconds)
	else
		board.Adornee = target
		board.Parent = home()
		task.delay(seconds, board.Destroy, board)
	end
	liveBoards += 1
	task.delay(seconds, function()
		liveBoards -= 1
	end)
	return board
end

function Kit.follow(part: BasePart, target: BasePart, offset: CFrame, seconds: number)
	if #following < MAX_FOLLOW then
		table.insert(following, { part = part, target = target, offset = offset, untilTime = os.clock() + seconds })
	end
end

Kit.shake, Kit.flash, Kit.border = Screen.shake, Screen.flash, Screen.border

return Kit
