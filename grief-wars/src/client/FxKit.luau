--!strict
-- FxKit: cheap world-space effect primitives for Fx.client. Parts, default-texture
-- ParticleEmitters, PointLights and tweens only (no image or mesh assets).
--
-- Kept cheap for 25 players on a phone:
--   parts are pooled and capped (MAX_PARTS live at once; over the cap an effect layer is skipped)
--   particles have a budget per second (PARTICLES_PER_SECOND); bursts shrink when it runs low
--   lights are capped (MAX_LIGHTS)
--   with "reduced effects" on: no particles, lights, shake or flash; shapes only where the caller asks
--
--   Kit.part(shape, size, cframe, color, transparency?, material?) -> Part?     Kit.release(part, after?)
--   Kit.pulse(position, color, fromSize, toSize, seconds, material?)   a ball that swells and fades (core, body)
--   Kit.disc(position, color, fromRadius, toRadius, seconds, transparency?)  a flat ring on the ground (edge)
--   Kit.burst(position, color, count, speed, life, size, direction?, gravity?)   particles, dust
--   Kit.light(position, color, brightness, range, seconds)
--   Kit.chunks(position, color, count)        blocky debris that hops out and shrinks
--   Kit.shake(position, strength, seconds)    camera shake for the local player when close
--   Kit.flash(color, alpha, seconds)          soft full-screen flash (alpha is capped low)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Ui)

local Kit = {}

local MAX_PARTS = 70
local MAX_LIGHTS = 6
local PARTICLES_PER_SECOND = 160
local FAR = CFrame.new(0, -5000, 0)

local player = Players.LocalPlayer
local rng = Random.new()
local pool: { Part } = {}
local liveParts = 0
local liveLights = 0
local particleBudget = PARTICLES_PER_SECOND
local folder: Folder? = nil

RunService.Heartbeat:Connect(function(dt)
	particleBudget = math.min(PARTICLES_PER_SECOND, particleBudget + PARTICLES_PER_SECOND * dt)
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

function Kit.part(shape: Enum.PartType, size: Vector3, cframe: CFrame, color: Color3, transparency: number?, material: Enum.Material?): Part?
	if liveParts >= MAX_PARTS then
		return nil
	end
	local part = table.remove(pool)
	if not part or not part.Parent then
		part = Instance.new("Part")
		part.Name = "Fx"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = home()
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

function Kit.pulse(position: Vector3, color: Color3, fromSize: number, toSize: number, seconds: number, material: Enum.Material?)
	local ball = Kit.part(Enum.PartType.Ball, Vector3.one * fromSize, CFrame.new(position), color, 0.1, material)
	if ball then
		Ui.tween(ball, seconds, { Size = Vector3.one * toSize, Transparency = 1 })
		Kit.release(ball, seconds + 0.05)
	end
end

-- A cylinder lying flat. Shrinks instead of growing when toRadius < fromRadius (wind-ups).
function Kit.disc(position: Vector3, color: Color3, fromRadius: number, toRadius: number, seconds: number, transparency: number?): Part?
	local flat = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	local disc = Kit.part(Enum.PartType.Cylinder, Vector3.new(0.25, fromRadius * 2, fromRadius * 2), flat, color, transparency or 0.35)
	if disc then
		Ui.tween(disc, seconds, { Size = Vector3.new(0.25, toRadius * 2, toRadius * 2), Transparency = 1 }, Enum.EasingStyle.Quart)
		Kit.release(disc, seconds + 0.05)
	end
	return disc
end

function Kit.burst(position: Vector3, color: Color3, count: number, speed: number, life: number, size: number, direction: Vector3?, gravity: number?)
	if Ui.reduced() then
		return
	end
	local amount = math.floor(math.min(count, particleBudget))
	if amount < 2 then
		return
	end
	local cframe = if direction and direction.Magnitude > 0.01 then CFrame.lookAt(position, position + direction) else CFrame.new(position)
	local host = Kit.part(Enum.PartType.Block, Vector3.one * 0.2, cframe, color, 1)
	if not host then
		return
	end
	particleBudget -= amount
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
	emitter.Lifetime = NumberRange.new(life * 0.6, life)
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.SpreadAngle = if direction then Vector2.new(28, 28) else Vector2.new(180, 180)
	emitter.EmissionDirection = Enum.NormalId.Front
	emitter.Acceleration = Vector3.new(0, gravity or -20, 0)
	emitter.Drag = 2
	emitter.RotSpeed = NumberRange.new(-180, 180)
	emitter.LightEmission = 0.3
	emitter.Parent = host
	emitter:Emit(amount)
	Kit.release(host, life + 0.2)
end

function Kit.light(position: Vector3, color: Color3, brightness: number, range: number, seconds: number)
	-- When the pool is over half used (several griefs at once) the extra layers are thinned,
	-- so the main layer of the newest effect is never the one that gets dropped.
	if Ui.reduced() or liveLights >= MAX_LIGHTS or liveParts > MAX_PARTS / 2 then
		return
	end
	local host = Kit.part(Enum.PartType.Block, Vector3.one * 0.2, CFrame.new(position), color, 1)
	if not host then
		return
	end
	liveLights += 1
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Shadows = false
	light.Parent = host
	Ui.tween(light, seconds, { Brightness = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(seconds, function()
		liveLights -= 1
	end)
	Kit.release(host, seconds + 0.05)
end

function Kit.chunks(position: Vector3, color: Color3, count: number)
	if Ui.reduced() then
		return
	end
	if liveParts > MAX_PARTS / 2 then
		count = math.ceil(count / 3)
	end
	for _ = 1, count do
		local size = rng:NextNumber(0.7, 1.4)
		local chunk = Kit.part(Enum.PartType.Block, Vector3.one * size, CFrame.new(position), color)
		if not chunk then
			return
		end
		local angle = rng:NextNumber(0, math.pi * 2)
		local reach = rng:NextNumber(3, 7)
		local goal = CFrame.new(position + Vector3.new(math.cos(angle) * reach, rng:NextNumber(2, 6), math.sin(angle) * reach))
			* CFrame.Angles(rng:NextNumber(-3, 3), rng:NextNumber(-3, 3), 0)
		Ui.tween(chunk, 0.45, { CFrame = goal, Size = Vector3.one * 0.1 }, Enum.EasingStyle.Quad)
		Kit.release(chunk, 0.5)
	end
end

local shakeToken = 0
function Kit.shake(position: Vector3, strength: number, seconds: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if Ui.reduced() or not humanoid or not root or not root:IsA("BasePart") then
		return
	end
	local distance = (root.Position - position).Magnitude
	if distance > 60 then
		return
	end
	local power = strength * (1 - distance / 60)
	shakeToken += 1
	local token = shakeToken
	local started = os.clock()
	task.spawn(function()
		while os.clock() - started < seconds and token == shakeToken and humanoid.Parent do
			local fade = 1 - (os.clock() - started) / seconds
			humanoid.CameraOffset = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), 0) * power * fade
			RunService.Heartbeat:Wait()
		end
		if token == shakeToken and humanoid.Parent then
			humanoid.CameraOffset = Vector3.zero
		end
	end)
end

local flashFrame: Frame? = nil
function Kit.flash(color: Color3, alpha: number, seconds: number)
	if Ui.reduced() then
		return
	end
	local frame = flashFrame
	if not frame or not frame.Parent then
		local gui = Ui.screenGui("GW_FxFlash", 4, true)
		frame = Instance.new("Frame")
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromScale(0.5, 0.5)
		frame.Size = UDim2.fromScale(3, 3)
		frame.BorderSizePixel = 0
		frame.BackgroundTransparency = 1
		frame.Parent = gui
		flashFrame = frame
	end
	local made = frame :: Frame
	made.BackgroundColor3 = color
	made.BackgroundTransparency = 1 - math.min(alpha, 0.25) -- soft on purpose: young players
	Ui.tween(made, seconds, { BackgroundTransparency = 1 })
end

return Kit
