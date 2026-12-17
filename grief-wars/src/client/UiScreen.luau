--!strict
-- UiScreen: the screen half of the UI kit: the design scale, safe areas (ScreenInsets), the
-- ScreenGui builder, the dimmer and scaled outlines. Screens do not require this directly:
-- everything here is re-exported by Ui (see Ui.luau for the full description).

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.UiTheme).Theme

local player = Players.LocalPlayer
local Screen = {}

-- Set to true if Studio shows that UIStroke thickness already follows UIScale (see report).
local STROKE_FOLLOWS_UISCALE = false


----------------------------------------------------------------------
-- Scale: design at 667 x 375, one UIScale per ScreenGui
----------------------------------------------------------------------
local scaleValue = 1
local applied = false
local roots: { { frame: Frame, scale: UIScale } } = {}
local strokes: { [UIStroke]: number } = {}

local DESIGN = Vector2.new(667, 375)
local MIN_SCALE = 0.85 -- the smallest phone (568 x 320): Small text stays near 12 real pixels
-- An empty notch-safe ScreenGui: its size IS the area the modal screens (spin, menus) get. The
-- scale makes 667 x 375 fit there, so on the test phone one design pixel is one real pixel and
-- a 48 px button is 48 real pixels. The HUD lives in the smaller top-bar-safe area at the same
-- scale; it is anchored to edges, so it needs no fixed height.
local measure: ScreenGui? = nil

local function safeSize(): Vector2
	local gui = measure
	if gui and gui.AbsoluteSize.X > 50 and gui.AbsoluteSize.Y > 50 then
		return gui.AbsoluteSize
	end
	-- Before the measuring gui has a size: the whole viewport.
	local camera = workspace.CurrentCamera
	return if camera then camera.ViewportSize else DESIGN
end

local function computeScale(): number
	local safe = safeSize()
	if safe.Y < 50 or safe.X < 50 then
		return 1
	end
	-- A desktop window has far more pixels than thumbs need: stop growing earlier there.
	local cap = if UserInputService.TouchEnabled then 2.2 else 1.6
	return math.clamp(math.min(safe.Y / DESIGN.Y, safe.X / DESIGN.X), MIN_SCALE, cap)
end

local function applyScale()
	local now = computeScale()
	if now == scaleValue and applied then
		return
	end
	applied = true
	scaleValue = now
	for _, root in roots do
		-- The root is 1 / scale of the screen and then scaled back up: it fills the screen
		-- exactly, and its children are laid out in design pixels.
		root.frame.Size = UDim2.fromScale(1 / scaleValue, 1 / scaleValue)
		root.scale.Scale = scaleValue
	end
	if not STROKE_FOLLOWS_UISCALE then
		for stroke, px in strokes do
			stroke.Thickness = px * scaleValue
		end
	end
end

function Screen.scale(): number
	return scaleValue
end

function Screen.stroke(instance: Instance, px: number, color: Color3?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or Theme.Ink
	stroke.Thickness = if STROKE_FOLLOWS_UISCALE then px else px * scaleValue
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.ApplyStrokeMode = if instance:IsA("TextLabel") or instance:IsA("TextButton")
		then Enum.ApplyStrokeMode.Contextual
		else Enum.ApplyStrokeMode.Border
	stroke.Parent = instance
	strokes[stroke] = px
	stroke.Destroying:Connect(function()
		strokes[stroke] = nil
	end)
	return stroke
end

function Screen.screenGui(name: string, displayOrder: number, fullscreen: boolean?): (Frame, ScreenGui)
	local playerGui = player:WaitForChild("PlayerGui", 30)
	local old = playerGui and playerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.DisplayOrder = displayOrder
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.IgnoreGuiInset = fullscreen == true -- older clients; ScreenInsets below is the real switch
	pcall(function()
		local insets: any = Enum.ScreenInsets
		if fullscreen then
			gui.ScreenInsets = insets.DeviceSafeInsets
			gui.ClipToDeviceSafeArea = false -- dimmers and flashes reach the screen edges
		else
			gui.ScreenInsets = insets.CoreUISafeInsets
		end
	end)
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1 / scaleValue, 1 / scaleValue)
	local scale = Instance.new("UIScale")
	scale.Name = "DesignScale"
	scale.Scale = scaleValue
	scale.Parent = root
	root.Parent = gui
	table.insert(roots, { frame = root, scale = scale })
	gui.Parent = playerGui
	return root, gui
end

function Screen.dimmer(gui: Instance): Frame
	local dim = Instance.new("Frame")
	dim.Name = "Dimmer"
	dim.AnchorPoint = Vector2.new(0.5, 0.5)
	dim.Position = UDim2.fromScale(0.5, 0.5)
	dim.Size = UDim2.fromScale(3, 3) -- oversized: covers insets and notches too
	dim.BackgroundColor3 = Theme.Desk
	dim.BackgroundTransparency = Theme.Dim
	dim.BorderSizePixel = 0
	dim.Active = true -- swallow taps so the world behind a menu is not clicked
	dim.Selectable = false
	dim.Parent = gui
	return dim
end

----------------------------------------------------------------------
-- Start-up
----------------------------------------------------------------------
applyScale()
task.spawn(function()
	local playerGui = player:WaitForChild("PlayerGui", 30)
	if not playerGui then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "GW_SafeArea"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 0
	pcall(function()
		gui.ScreenInsets = (Enum.ScreenInsets :: any).DeviceSafeInsets
	end)
	gui.Parent = playerGui
	measure = gui
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyScale)
	applyScale()
end)
local function watchCamera()
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyScale)
	end
	applyScale()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
watchCamera()


return Screen
