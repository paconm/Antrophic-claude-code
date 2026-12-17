--!strict
-- UiMotion: the motion half of the UI kit (tween, pop, idle wobble, fade) plus text measuring.
-- Screens do not require this directly: everything here is re-exported by Ui (see Ui.luau).
-- Every motion checks the player's "reduced effects" setting.

local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local Data = require(script.Parent.UiData)

local Motion = {}

function Motion.tween(instance: Instance, seconds: number, goals: { [string]: any }, style: Enum.EasingStyle?, direction: Enum.EasingDirection?): Tween
	local tween = TweenService:Create(instance, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goals)
	tween:Play()
	return tween
end

function Motion.pop(instance: GuiObject, delay: number?)
	local found = instance:FindFirstChild("PopScale")
	local scale: UIScale = if found and found:IsA("UIScale") then found else Instance.new("UIScale")
	scale.Name = "PopScale"
	scale.Parent = instance
	local function run()
		if Data.reduced() then
			scale.Scale = 0.96
			Motion.tween(scale, 0.1, { Scale = 1 })
			return
		end
		scale.Scale = 0.8
		local up = Motion.tween(scale, 0.15, { Scale = 1.05 })
		up.Completed:Once(function()
			Motion.tween(scale, 0.1, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		end)
	end
	if delay and delay > 0 then
		scale.Scale = 0
		task.delay(delay, run)
	else
		run()
	end
end

local wobblers: { [GuiObject]: { base: number, degrees: number, period: number, phase: number, on: boolean } } = {}
local wasStill = false
RunService.Heartbeat:Connect(function()
	if next(wobblers) == nil then
		return
	end
	local t = os.clock()
	local still = Data.reduced()
	-- Reduced effects: put everything straight once, then do no per-frame work at all.
	if still and wasStill then
		return
	end
	wasStill = still
	for item, w in wobblers do
		item.Rotation = if w.on and not still then w.base + math.sin(t * 2 * math.pi / w.period + w.phase) * w.degrees else w.base
	end
end)

function Motion.wobble(instance: GuiObject, degrees: number?, period: number?): (boolean) -> ()
	local entry = { base = instance.Rotation, degrees = degrees or 3, period = period or 2.6, phase = math.random() * 6, on = true }
	wobblers[instance] = entry
	instance.Destroying:Connect(function()
		wobblers[instance] = nil
	end)
	return function(on: boolean)
		entry.on = on
	end
end

function Motion.fadeOut(instance: GuiObject, seconds: number, destroy: boolean?)
	local function fade(item: Instance)
		if item:IsA("GuiObject") and item.BackgroundTransparency < 1 then
			Motion.tween(item, seconds, { BackgroundTransparency = 1 })
		end
		if item:IsA("TextLabel") or item:IsA("TextButton") then
			Motion.tween(item, seconds, { TextTransparency = 1 })
		elseif item:IsA("UIStroke") then
			Motion.tween(item, seconds, { Transparency = 1 })
		end
	end
	fade(instance)
	for _, item in instance:GetDescendants() do
		fade(item)
	end
	if destroy then
		task.delay(seconds + 0.05, function()
			instance:Destroy()
		end)
	end
end

function Motion.textSize(text: string, size: number, font: Enum.Font, maxWidth: number): Vector2
	local ok, result = pcall(function()
		return TextService:GetTextSize(text, size, font, Vector2.new(maxWidth, 1000))
	end)
	return if ok then result else Vector2.new(math.min(maxWidth, #text * size * 0.55), size * 1.2)
end

return Motion
