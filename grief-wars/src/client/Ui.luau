--!strict
--[[
Ui: the shared "Sticker Bomb" UI kit (docs/UI_STYLE.md). Every screen builds on this, so a
change of visual direction happens here and nowhere else.

	local Ui = require(script.Parent.Ui)

THEME      Ui.Theme = { Ink, Paper, Desk, Slime, Alert, Display, Body }  (the only colours and fonts)
           Ui.rarityColor(rarity) -> Color3      Ui.Config (shared Config)      Ui.item(id) -> item def?
SCREEN     Ui.screenGui(name, displayOrder, fullscreen?) -> root Frame, ScreenGui
             Parent everything to `root`: a screen-filling frame in design space (667 x 375 on the
             test phone), scaled to the real viewport. Build in design pixels (Offset) and anchor
             to edges with Scale. Show or hide a screen with root.Visible.
             fullscreen = ignore the top-bar inset (keep clear of the top-left corner yourself).
           Ui.dimmer(root) -> Frame              the Desk dimmer behind a menu (70% opacity)
           Ui.scale() -> number
BUILDERS   props are a table; shared keys: Parent, Name, Size, Position, AnchorPoint, LayoutOrder,
           ZIndex, Visible, Tilt (degrees; neighbours should tilt in opposite directions).
           Ui.sticker(props) -> holder, face     Color, Stroke (4), Shadow (5), Corner (UDim), Padding, Mark
             Put content in `face`; move, tilt and pop the `holder`. Mark = cracked hex in the corner.
           Ui.button(props) -> button, label, face   Text, Color (Slime), TextColor, TextSize, OnClick
             A fat pill; pressed moves onto its shadow. Never smaller than 48 x 48.
           Ui.label(props) -> TextLabel          Text, TextSize, Color, Stroke (3; 0 = none), Wrap,
             XAlign, YAlign, Auto ("X" | "Y" | "XY"), Body = true for GothamMedium body text
           Ui.rarityBadge(rarity, props?) -> Frame   Px (20), Label = true adds the rarity name.
             ALWAYS draws the rarity's shape in the rarity's colour. Never show the colour alone.
           Ui.hex(props) -> Frame                Px, Color, Cracked (true). Ui.setShapeColor(frame, color)
           Ui.stroke(instance, px, color?) -> UIStroke
MOTION     Ui.pop(instance, delay?)              arrival: 0.8 -> 1.05 -> 1 in 0.25 s (reduced: quick settle)
           Ui.wobble(instance, degrees?, period?) -> setActive(boolean)   idle wobble (off when reduced)
           Ui.tween(instance, seconds, goals, style?, direction?) -> Tween
           Ui.fadeOut(instance, seconds, destroy?)
           Ui.reduced() -> boolean               the player's "reduced effects" setting
DATA       Ui.profile() -> table                 last "Profile" payload ({} until it arrives)
           Ui.onProfile(fn) -> disconnect        fn(view) now if known, and on every update
           Ui.onRemote(name, fn)                 connect a server -> client remote without blocking
           Ui.fire(name, ...)                    fire a client -> server remote
           Ui.request(action, args?) -> ok, data the "Request" RemoteFunction, wrapped in pcall
           Ui.serverNow(), Ui.secondsLeft(attribute) -> seconds until a GW_* server time
TEXT       Ui.textSize(text, size, font, maxWidth) -> Vector2        Ui.toast(text)

Limits, on purpose: corners are a 4 px UICorner, not a true 14 px cut (that needs a 9-slice
image, and we have no image assets yet); the cracked hex Mark carries the "cut" look instead.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Sfx = require(script.Parent.Sfx)
local Shapes = require(script.Parent.UiShapes)

type Props = { [string]: any }

local player = Players.LocalPlayer
local Ui = {}

Ui.Theme = {
	Ink = Color3.fromHex("1B1B2F"),
	Paper = Color3.fromHex("FFF8E7"),
	Desk = Color3.fromHex("2B2D52"),
	Slime = Color3.fromHex("7CE04A"),
	Alert = Color3.fromHex("FF5A1F"),
	Display = Enum.Font.FredokaOne,
	Body = Enum.Font.GothamMedium,
}
local Theme = Ui.Theme

-- Set to true if Studio shows that UIStroke thickness already follows UIScale (see report).
local STROKE_FOLLOWS_UISCALE = false

local Data = require(script.Parent.UiData)
local Motion = require(script.Parent.UiMotion)

-- Data and motion live in UiData and UiMotion; this is the one public surface.
Ui.Config = Data.Config
Ui.rarityColor = Data.rarityColor
Ui.item = Data.item
Ui.onRemote = Data.onRemote
Ui.fire = Data.fire
Ui.request = Data.request
Ui.profile = Data.profile
Ui.onProfile = Data.onProfile
Ui.reduced = Data.reduced
Ui.serverNow = Data.serverNow
Ui.secondsLeft = Data.secondsLeft
Ui.tween = Motion.tween
Ui.pop = Motion.pop
Ui.wobble = Motion.wobble
Ui.fadeOut = Motion.fadeOut
Ui.textSize = Motion.textSize

local rarityShapes: { [string]: string } = Ui.Config.RarityShapes or {}

----------------------------------------------------------------------
-- Scale: design at 667 x 375, one UIScale per ScreenGui
----------------------------------------------------------------------
local scaleValue = 1
local roots: { { frame: Frame, scale: UIScale } } = {}
local strokes: { [UIStroke]: number } = {}

local function computeScale(): number
	local camera = workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(667, 375)
	if view.Y < 50 or view.X < 50 then
		return 1
	end
	-- A desktop window has far more pixels than thumbs need: stop growing earlier there.
	local cap = if UserInputService.TouchEnabled then 2.2 else 1.6
	-- Screens that are not fullscreen lose the Roblox top bar: lay out in the height that is left.
	local inset = 0
	pcall(function()
		inset = game:GetService("GuiService"):GetGuiInset().Y
	end)
	-- Never below 0.8, so the smallest text (14) stays readable on small phones.
	return math.clamp(math.min((view.Y - inset) / 375, view.X / 667), 0.8, cap)
end

local function applyScale()
	scaleValue = computeScale()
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

function Ui.scale(): number
	return scaleValue
end

function Ui.stroke(instance: Instance, px: number, color: Color3?): UIStroke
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

function Ui.screenGui(name: string, displayOrder: number, fullscreen: boolean?): (Frame, ScreenGui)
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
	gui.IgnoreGuiInset = fullscreen == true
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

function Ui.dimmer(gui: Instance): Frame
	local dim = Instance.new("Frame")
	dim.Name = "Dimmer"
	dim.AnchorPoint = Vector2.new(0.5, 0.5)
	dim.Position = UDim2.fromScale(0.5, 0.5)
	dim.Size = UDim2.fromScale(3, 3) -- oversized: covers insets and notches too
	dim.BackgroundColor3 = Theme.Desk
	dim.BackgroundTransparency = 0.3
	dim.BorderSizePixel = 0
	dim.Active = true -- swallow taps so the world behind a menu is not clicked
	dim.Parent = gui
	return dim
end

----------------------------------------------------------------------
-- Builders
----------------------------------------------------------------------
local function place(item: GuiObject, p: Props)
	if p.Name then item.Name = p.Name end
	if p.Size then item.Size = p.Size end
	if p.Position then item.Position = p.Position end
	if p.AnchorPoint then item.AnchorPoint = p.AnchorPoint end
	if p.LayoutOrder then item.LayoutOrder = p.LayoutOrder end
	if p.ZIndex then item.ZIndex = p.ZIndex end
	if p.Tilt then item.Rotation = p.Tilt end
	if p.Visible ~= nil then item.Visible = p.Visible end
end

local function block(name: string, color: Color3, corner: UDim, parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	local round = Instance.new("UICorner")
	round.CornerRadius = corner
	round.Parent = frame
	frame.Parent = parent
	return frame
end

function Ui.hex(p: Props): Frame
	local hex = Shapes.hex(p.Px or 24, p.Color or Theme.Slime, Theme.Ink, p.Cracked ~= false)
	place(hex, p)
	hex.Parent = p.Parent
	return hex
end

function Ui.setShapeColor(shape: Instance, color: Color3)
	Shapes.setColor(shape, color)
end

function Ui.sticker(p: Props): (Frame, Frame)
	local holder = Instance.new("Frame")
	holder.Name = "Sticker"
	holder.BackgroundTransparency = 1
	place(holder, p)
	local corner = p.Corner or UDim.new(0, 4)
	local shadowPx = p.Shadow or 5
	if shadowPx > 0 then
		local shadow = block("Shadow", Theme.Ink, corner, holder)
		shadow.Position = UDim2.fromOffset(shadowPx, shadowPx)
	end
	local face = block("Face", p.Color or Theme.Paper, corner, holder)
	if (p.Stroke or 4) > 0 then
		Ui.stroke(face, p.Stroke or 4)
	end
	if p.Padding then
		local pad = Instance.new("UIPadding")
		local inset = UDim.new(0, p.Padding)
		pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = inset, inset, inset, inset
		pad.Parent = face
	end
	if p.Mark then
		local mark = Ui.hex({ Parent = face, Px = 22, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), ZIndex = 5 })
		Ui.wobble(mark, 5, 3.2)
	end
	holder.Parent = p.Parent
	return holder, face
end

function Ui.label(p: Props): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = if p.Body then Theme.Body else Theme.Display
	label.TextSize = p.TextSize or (if p.Body then 14 else 18)
	label.TextColor3 = p.Color or (if p.Body then Theme.Ink else Theme.Paper)
	label.Text = p.Text or ""
	label.TextWrapped = p.Wrap == true
	label.TextXAlignment = p.XAlign or Enum.TextXAlignment.Center
	label.TextYAlignment = p.YAlign or Enum.TextYAlignment.Center
	if p.Auto then
		label.AutomaticSize = (Enum.AutomaticSize :: any)[p.Auto]
	end
	place(label, p)
	local strokePx = p.Stroke or (if p.Body then 0 else 3)
	if strokePx > 0 then
		Ui.stroke(label, strokePx)
	end
	label.Parent = p.Parent
	return label
end

function Ui.button(p: Props): (TextButton, TextLabel, Frame)
	local button = Instance.new("TextButton")
	button.Name = "Button"
	button.Text = ""
	button.BackgroundTransparency = 1
	button.AutoButtonColor = false
	button.Size = UDim2.fromOffset(140, 48)
	place(button, p)
	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(48, 48)
	limit.Parent = button
	local pill = UDim.new(1, 0)
	local shadow = block("Shadow", Theme.Ink, pill, button)
	shadow.Position = UDim2.fromOffset(3, 4)
	local face = block("Face", p.Color or Theme.Slime, pill, button)
	Ui.stroke(face, 3)
	local label = Ui.label({ Parent = face, Text = p.Text, TextSize = p.TextSize or 18, Color = p.TextColor or Theme.Ink, Stroke = 0 })
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			face.Position = UDim2.fromOffset(3, 4) -- pressed: onto its shadow
		end
	end)
	button.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			face.Position = UDim2.fromOffset(0, 0)
		end
	end)
	button.Activated:Connect(function()
		Sfx.vary("ui_tap")
		if p.OnClick then
			p.OnClick()
		end
	end)
	button.Parent = p.Parent
	return button, label, face
end

function Ui.rarityBadge(rarity: string, p: Props?): Frame
	local props: Props = p or {}
	local px = props.Px or 20
	local shape = Shapes.rarity(rarityShapes[rarity] or "circle", Ui.rarityColor(rarity), Theme.Ink, px)
	if not props.Label then
		place(shape, props)
		shape.Parent = props.Parent
		return shape
	end
	local row = Instance.new("Frame")
	row.Name = "RarityBadge"
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromOffset(0, px)
	row.AutomaticSize = Enum.AutomaticSize.X
	place(row, props)
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 5)
	list.Parent = row
	shape.Parent = row
	Ui.label({ Parent = row, Text = string.upper(rarity), TextSize = props.TextSize or 14, Color = props.TextColor or Theme.Ink,
		Stroke = 0, Size = UDim2.new(0, 0, 1, 0), Auto = "X", LayoutOrder = 2 })
	row.Parent = props.Parent
	return row
end

----------------------------------------------------------------------
-- Toasts: one at a time, top-centre under the timer, queued
----------------------------------------------------------------------
Ui.toastHold = false
local toastGui: Frame? = nil
local toastQueue: { string } = {}
local toastBusy = false

local function nextToast()
	-- Toasts wait while something that needs the whole screen is up (the spin cards).
	if Ui.toastHold then
		toastBusy = true
		task.delay(0.5, nextToast)
		return
	end
	local text = table.remove(toastQueue, 1)
	if not text then
		toastBusy = false
		return
	end
	toastBusy = true
	local gui = toastGui or Ui.screenGui("GW_Toasts", 80)
	toastGui = gui
	local size = Ui.textSize(text, 14, Theme.Body, 300)
	local holder, face = Ui.sticker({
		Parent = gui, Name = "Toast", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 92),
		Size = UDim2.fromOffset(size.X + 28, size.Y + 18), Tilt = if #toastQueue % 2 == 0 then -1.5 else 1.5, Padding = 8,
	})
	Ui.label({ Parent = face, Text = text, Body = true, Wrap = true })
	Ui.pop(holder)
	Sfx.vary("toast")
	task.delay(if #toastQueue > 0 then 2 else math.clamp(#text * 0.06, 2.5, 6), function()
		Ui.fadeOut(holder, 0.25, true)
		task.delay(0.3, nextToast)
	end)
end

function Ui.toast(text: string)
	if #toastQueue < 5 then
		table.insert(toastQueue, text)
	end
	if not toastBusy then
		nextToast()
	end
end

----------------------------------------------------------------------
-- Start-up
----------------------------------------------------------------------
applyScale()
local function watchCamera()
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyScale)
	end
	applyScale()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
watchCamera()

Ui.onRemote("Toast", function(text)
	if typeof(text) == "string" and text ~= "" then
		Ui.toast(string.sub(text, 1, 200))
	end
end)

return Ui