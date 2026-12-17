--!strict
-- FxScreen: the screen layer of effects, for the local player only. Gentle on purpose
-- (young players): everything here is off with reduced effects.
--
--   Screen.shake(kind, position?, involved?)   "Tap" | "Bump" | "Thump"; only if involved or within 40 studs
--   Screen.flash(color, alpha, seconds)        soft tint: one a second at most, 25% at most, 0.1 s at most
--   Screen.border(color, alpha, seconds)       a coloured screen border (you fell, goo is close)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Ui)
local Budget = require(script.Parent.FxBudget)

local Screen = {}
local player = Players.LocalPlayer
local rng = Random.new()
local SHAKE_RANGE = 40
-- Screen shake scale from the effects spec: camera offset in studs, length in seconds.
local SHAKES: { [string]: { number } } = { Tap = { 0.05, 0.10 }, Bump = { 0.12, 0.18 }, Thump = { 0.25, 0.30 } }

local shakeToken = 0
function Screen.shake(kind: string, position: Vector3?, involved: boolean?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = Budget.myRoot()
	local spec = SHAKES[kind]
	if Budget.quality() == 0 or not humanoid or not root or not spec then
		return
	end
	local power = spec[1]
	if not involved then
		local distance = if position then (root.Position - position).Magnitude else 0
		if distance > SHAKE_RANGE then
			return
		end
		power *= 1 - 0.7 * distance / SHAKE_RANGE
	end
	local seconds = spec[2]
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

local tintFrame: Frame? = nil
local borderFrame: Frame? = nil
local borderStroke: UIStroke? = nil
local lastTint = 0
local function screen(): Instance
	local root = Ui.screenGui("GW_FxFlash", Ui.Layers.FxFlash, true)
	local tint = Instance.new("Frame")
	tint.Size = UDim2.fromScale(1, 1)
	tint.BorderSizePixel = 0
	tint.BackgroundTransparency = 1
	tint.Parent = root
	tintFrame = tint
	local border = Instance.new("Frame")
	border.AnchorPoint = Vector2.new(0.5, 0.5)
	border.Position = UDim2.fromScale(0.5, 0.5)
	border.Size = UDim2.new(1, -16, 1, -16)
	border.BackgroundTransparency = 1
	border.Parent = root
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 10
	stroke.Transparency = 1
	stroke.Parent = border
	borderFrame, borderStroke = border, stroke
	return root
end

-- At most one tint a second, never above 25%, gone within 0.1 s (flash limit for young players).
function Screen.flash(color: Color3, alpha: number, seconds: number)
	if Budget.quality() == 0 or os.clock() - lastTint < 1 then
		return
	end
	lastTint = os.clock()
	if not tintFrame or not tintFrame.Parent then
		screen()
	end
	local frame = tintFrame :: Frame
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 1 - math.min(alpha, 0.25)
	Ui.tween(frame, math.min(seconds, 0.1), { BackgroundTransparency = 1 })
end

function Screen.border(color: Color3, alpha: number, seconds: number)
	if Budget.quality() == 0 then
		return
	end
	if not borderFrame or not borderFrame.Parent then
		screen()
	end
	local stroke = borderStroke :: UIStroke
	stroke.Color = color
	stroke.Transparency = 1 - math.min(alpha, 0.4)
	Ui.tween(stroke, seconds, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end

return Screen
