--!strict
--[[
Ui: the shared "Sticker Bomb" UI kit (docs/UI_STYLE.md). Every screen builds on this, so a
change of visual direction happens here and nowhere else.

	local Ui = require(script.Parent.Ui)

THEME      Ui.Theme (UiTheme.luau): Ink, Paper, Desk, Slime, Alert, Display, Body, plus the sizes
             Text.{Small,Button,Head,Title,Hero,Shout}, Stroke, Shadow, Corner, Pill, Gap, Edge, Tap.
           Ui.Layers: the DisplayOrder of every ScreenGui (the one table; see UiTheme.luau)
           Ui.rarityColor(rarity) -> Color3      Ui.Config (shared Config)      Ui.item(id) -> item def?
SCREEN     Ui.screenGui(name, displayOrder, fullscreen?) -> root Frame, ScreenGui
             Parent everything to `root`: a frame that fills the SAFE area in design space (667 x 375
             on the test phone), scaled to the real screen. Build in design pixels (Offset) and
             anchor to the right edge or corner with Scale + AnchorPoint. Show or hide with root.Visible.
             Safe areas, on purpose (ScreenInsets):
               default     CoreUISafeInsets: clear of the Roblox top bar AND notches. HUD, toasts.
               fullscreen  DeviceSafeInsets: clear of notches only, and not clipped, so a dimmer or
                           flash inside it bleeds to the screen edges. Modal screens and backdrops;
                           keep your own content out of the top-left corner (Roblox's buttons).
             One scale for every screen, from the notch-safe size: 667 x 375 always fits there, and
             on the test phone a design pixel is a real pixel (floor 0.85 on smaller phones).
           Ui.dimmer(root) -> Frame              the Desk dimmer behind a menu (70% opacity)
           Ui.scale() -> number
BUILDERS   props are a table; shared keys: Parent, Name, Size, Position, AnchorPoint, LayoutOrder,
           ZIndex, Visible, Tilt (degrees; neighbours should tilt in opposite directions).
           Ui.sticker(props) -> holder, face     Color, Stroke (4), Shadow (5), Corner (UDim), Padding, Mark
             Put content in `face`; move, tilt and pop the `holder`. Mark = cracked hex in the corner.
           Ui.button(props) -> button, label, face   Text, Color, TextColor, TextSize, OnClick, Style
             A fat pill; pressed moves onto its shadow. Never smaller than 48 x 48. Three styles:
             "primary" (Slime: the one action of a screen, the default), "secondary" (Paper),
             "quiet" (Paper, thin outline, no shadow: back, info, sit out). Color overrides the fill.
             Answers touch, mouse, keyboard and gamepad (selection ring); the attribute Off = true
             makes it refuse with the deny sound.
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
           Ui.shrink(instance, done)             leaving: 0.15 s, then done() (reduced: at once)
           Ui.count(label, from, to, format?)    a number counts to its new value (reduced: jumps)
           Ui.reduced() -> boolean               the player's "reduced effects" setting
DATA       Ui.profile() -> table                 last "Profile" payload ({} until it arrives)
           Ui.onProfile(fn) -> disconnect        fn(view) now if known, and on every update
           Ui.onRemote(name, fn)                 connect a server -> client remote without blocking
           Ui.fire(name, ...)                    fire a client -> server remote
           Ui.request(action, args?) -> ok, data the "Request" RemoteFunction, wrapped in pcall
           Ui.serverNow(), Ui.secondsLeft(attribute) -> seconds until a GW_* server time
TEXT       Ui.textSize(text, size, font, maxWidth) -> Vector2        Ui.toast(text)
INPUT      Ui.Input (UiInput.luau): kind() "touch" | "keys" | "pad" from the LAST input used,
             onChange(fn), hint(keysText, padText), focus(button) for gamepad selection

Limits, on purpose: corners are a 4 px UICorner, not a true 14 px cut (that needs a 9-slice
image, and we have no image assets yet); the cracked hex Mark carries the "cut" look instead.
]]

local Sfx = require(script.Parent.Sfx)
local Shapes = require(script.Parent.UiShapes)
local ThemeModule = require(script.Parent.UiTheme)

type Props = { [string]: any }

local Ui = {}

Ui.Theme = ThemeModule.Theme
Ui.Layers = ThemeModule.Layers
local Theme = Ui.Theme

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
Ui.shrink = Motion.shrink
Ui.count = Motion.count
Ui.textSize = Motion.textSize
Ui.Input = require(script.Parent.UiInput)

local rarityShapes: { [string]: string } = Ui.Config.RarityShapes or {}

-- Scale, safe areas and outlines live in UiScreen; this is the one public surface.
local Screen = require(script.Parent.UiScreen)
Ui.scale = Screen.scale
Ui.stroke = Screen.stroke
Ui.screenGui = Screen.screenGui
Ui.dimmer = Screen.dimmer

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
	local corner = p.Corner or Theme.Corner
	local shadowPx = p.Shadow or Theme.Shadow.Panel
	if shadowPx > 0 then
		local shadow = block("Shadow", Theme.Ink, corner, holder)
		shadow.Position = UDim2.fromOffset(shadowPx, shadowPx)
	end
	local face = block("Face", p.Color or Theme.Paper, corner, holder)
	if (p.Stroke or Theme.Stroke.Panel) > 0 then
		Ui.stroke(face, p.Stroke or Theme.Stroke.Panel)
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
	label.TextSize = math.max(Theme.Text.Small, p.TextSize or (if p.Body then Theme.Text.Small else Theme.Text.Head))
	label.TextColor3 = p.Color or (if p.Body then Theme.Ink else Theme.Paper)
	label.Text = p.Text or ""
	label.TextWrapped = p.Wrap == true
	label.TextXAlignment = p.XAlign or Enum.TextXAlignment.Center
	label.TextYAlignment = p.YAlign or Enum.TextYAlignment.Center
	if p.Auto then
		label.AutomaticSize = (Enum.AutomaticSize :: any)[p.Auto]
	end
	place(label, p)
	local strokePx = p.Stroke or (if p.Body then 0 else Theme.Stroke.Mid)
	if strokePx > 0 then
		Ui.stroke(label, strokePx)
	end
	label.Parent = p.Parent
	return label
end

-- One selection ring for every button (gamepad and keyboard focus): a Paper pill outline.
local selectionRing = Instance.new("Frame")
selectionRing.Name = "SelectionRing"
selectionRing.BackgroundTransparency = 1
selectionRing.Size = UDim2.new(1, 12, 1, 12)
selectionRing.Position = UDim2.fromOffset(-6, -6)
do
	local round = Instance.new("UICorner")
	round.CornerRadius = Theme.Pill
	round.Parent = selectionRing
	local ring = Instance.new("UIStroke")
	ring.Color = Theme.Paper
	ring.Thickness = 4
	ring.Parent = selectionRing
	local inner = Instance.new("Frame")
	inner.BackgroundTransparency = 1
	inner.Size = UDim2.new(1, -6, 1, -6)
	inner.Position = UDim2.fromOffset(3, 3)
	local innerRound = Instance.new("UICorner")
	innerRound.CornerRadius = Theme.Pill
	innerRound.Parent = inner
	local innerRing = Instance.new("UIStroke")
	innerRing.Color = Theme.Ink
	innerRing.Thickness = 3
	innerRing.Parent = inner
	inner.Parent = selectionRing
end
Ui.selectionRing = selectionRing

local PRESSED = UDim2.fromOffset(3, 4)

function Ui.button(p: Props): (TextButton, TextLabel, Frame)
	local quiet = p.Style == "quiet"
	local fill = p.Color or (if p.Style == "secondary" or quiet then Theme.Paper else Theme.Slime)
	local button = Instance.new("TextButton")
	button.Name = "Button"
	button.Text = ""
	button.BackgroundTransparency = 1
	button.AutoButtonColor = false
	button.Selectable = true
	button.SelectionImageObject = selectionRing
	button.Size = UDim2.fromOffset(140, Theme.Tap)
	place(button, p)
	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(Theme.Tap, Theme.Tap)
	limit.Parent = button
	local shadow = block("Shadow", Theme.Ink, Theme.Pill, button)
	shadow.Position = PRESSED
	shadow.Visible = not quiet
	local face = block("Face", fill, Theme.Pill, button)
	Ui.stroke(face, if quiet then Theme.Stroke.Thin else Theme.Stroke.Mid)
	local label = Ui.label({ Parent = face, Text = p.Text, TextSize = p.TextSize or Theme.Text.Head, Color = p.TextColor or Theme.Ink, Stroke = 0 })
	-- Pressed: the face drops onto its shadow, in the same frame as the press.
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			face.Position = PRESSED
		end
	end)
	button.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			face.Position = UDim2.fromOffset(0, 0)
		end
	end)
	button.Activated:Connect(function()
		-- Keyboard and gamepad presses have no InputBegan on the button: show the press here.
		face.Position = PRESSED
		task.delay(0.08, function()
			face.Position = UDim2.fromOffset(0, 0)
		end)
		if button:GetAttribute("Off") == true then
			Sfx.vary("ui_deny")
			if not Ui.reduced() then
				label.Rotation = 6
				Ui.tween(label, 0.25, { Rotation = 0 }, Enum.EasingStyle.Back)
			end
			return
		end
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
	list.Padding = UDim.new(0, Theme.HalfGap)
	list.Parent = row
	shape.Parent = row
	Ui.label({ Parent = row, Text = string.upper(rarity), TextSize = props.TextSize or Theme.Text.Small, Color = props.TextColor or Theme.Ink,
		Stroke = 0, Size = UDim2.new(0, 0, 1, 0), Auto = "X", LayoutOrder = 2 })
	row.Parent = props.Parent
	return row
end

----------------------------------------------------------------------
-- Toasts (UiToast.luau)
----------------------------------------------------------------------
Ui.toastHold = false
Ui.toast = require(script.Parent.UiToast).setup(Ui)

Ui.onRemote("Toast", function(text)
	if typeof(text) == "string" and text ~= "" then
		Ui.toast(string.sub(text, 1, 200))
	end
end)

return Ui