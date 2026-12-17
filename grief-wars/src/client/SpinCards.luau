--!strict
-- SpinCards: the item card of the spin screen and its detail sticker.
--
--   Cards.card(parent, info, { Width, Tilt, Order, Tag?, Compact?, OnPick, OnInfo }) -> TextButton
--     The whole card is the pick target. It shows only what fits at full text size (Small = 14):
--     name, rarity (shape + colour + word), type and level, what the item does. Nothing shrinks.
--     The "?" in the corner (a 48 px target) calls OnInfo. A child named KeyHint holds the
--     keyboard number; the screen shows it while a keyboard is in use.
--   Cards.detail(parent, info, onPick, onBack) -> Frame
--     One item at reading size over its own dimmer: the full "how to beat it" text lives here.
--     PICK THIS (primary) and BACK (quiet); a gamepad lands on PICK THIS.
--
-- A card is { id, name, rarity, type, desc, counter, level } from the "Spin" remote.

local Ui = require(script.Parent.Ui)

local T = Ui.Theme
local Text = T.Text
local Cards = {}

local TYPE_WORDS: { [string]: string } = { knockback = "KNOCKBACK", tiles = "TILE BREAKER", trap = "TRAP", debuff = "DEBUFF" }

local function typeWord(info: { [string]: any }): string
	return TYPE_WORDS[info.type] or string.upper(tostring(info.type or ""))
end

local function rarityOf(info: { [string]: any }): string
	return if typeof(info.rarity) == "string" then info.rarity else "Common"
end

function Cards.card(parent: Instance, info: { [string]: any }, o: { [string]: any }): TextButton
	local button = Instance.new("TextButton")
	button.Name = "Card" .. tostring(o.Order)
	button.Text = ""
	button.BackgroundTransparency = 1
	button.AutoButtonColor = false
	button.Selectable = true
	button.Size = UDim2.new(0, o.Width, 1, 0)
	button.LayoutOrder = o.Order
	local holder, face = Ui.sticker({ Parent = button, Size = UDim2.fromScale(1, 1), Tilt = o.Tilt, Padding = T.Gap })
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, T.HalfGap)
	list.Parent = face
	-- Name: two lines at most, clear of the "?" in the corner.
	local name = Ui.label({ Parent = face, Text = tostring(info.name or "?"), TextSize = Text.Button, Color = T.Ink, Stroke = 0, Wrap = true,
		XAlign = Enum.TextXAlignment.Left, Size = UDim2.new(1, -32, 0, 36), LayoutOrder = 1 })
	name.TextTruncate = Enum.TextTruncate.AtEnd
	Ui.rarityBadge(rarityOf(info), { Parent = face, Px = 18, Label = true, LayoutOrder = 2 })
	local used = 36 + 18 + T.HalfGap * 2
	if not o.Compact then -- four narrow cards: the type moves to the detail sticker, the text keeps its room
		local typeRow = Instance.new("Frame")
		typeRow.BackgroundTransparency = 1
		typeRow.Size = UDim2.new(1, 0, 0, 18)
		typeRow.LayoutOrder = 3
		typeRow.Parent = face
		Ui.label({ Parent = typeRow, Text = typeWord(info), TextSize = Text.Small, Color = T.Desk, Stroke = 0, XAlign = Enum.TextXAlignment.Left })
		Ui.label({ Parent = typeRow, Text = "LV " .. tostring(info.level or 1), TextSize = Text.Small, Color = T.Ink, Stroke = 0, XAlign = Enum.TextXAlignment.Right })
		used += 18 + T.HalfGap
	end
	-- What it does, at full size, in all the height that is left ("..." only as a last resort).
	local desc = Ui.label({ Parent = face, Text = tostring(info.desc or ""), Body = true, Wrap = true, XAlign = Enum.TextXAlignment.Left,
		YAlign = Enum.TextYAlignment.Top, Size = UDim2.new(1, 0, 1, -used), LayoutOrder = 4 })
	desc.TextTruncate = Enum.TextTruncate.AtEnd

	-- "?": a 48 px target in the top-right corner, drawn as a small round sticker.
	local info48 = Instance.new("TextButton")
	info48.Name = "Info"
	info48.Text = ""
	info48.BackgroundTransparency = 1
	info48.AutoButtonColor = false
	info48.AnchorPoint = Vector2.new(1, 0)
	info48.Position = UDim2.new(1, 6, 0, -6)
	info48.Size = UDim2.fromOffset(T.Tap, T.Tap)
	info48.ZIndex = 7
	info48.SelectionImageObject = Ui.selectionRing
	local _, dotFace = Ui.sticker({ Parent = info48, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(28, 28),
		Corner = T.Pill, Stroke = T.Stroke.Thin, Shadow = 0 })
	Ui.label({ Parent = dotFace, Text = "?", TextSize = Text.Head, Color = T.Ink, Stroke = 0 })
	info48.Activated:Connect(function()
		dotFace.BackgroundColor3 = T.Slime -- the press answers at once
		task.delay(0.12, function()
			dotFace.BackgroundColor3 = T.Paper
		end)
		o.OnInfo()
	end)
	info48.Parent = button

	-- Keyboard number, top-left; the screen shows it only while a keyboard is in use.
	local keyHolder, keyFace = Ui.sticker({ Parent = button, Name = "KeyHint", AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(-6, -8),
		Size = UDim2.fromOffset(24, 24), Corner = T.Pill, Stroke = T.Stroke.Thin, Shadow = 0, Color = T.Slime, ZIndex = 8, Tilt = -6, Visible = false })
	Ui.label({ Parent = keyFace, Text = tostring(o.Order), TextSize = Text.Small, Color = T.Ink, Stroke = 0 })
	keyHolder.Name = "KeyHint"

	if o.Tag then
		local tagHolder, tagFace = Ui.sticker({ Parent = button, Name = "Tag", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 10),
			Size = UDim2.fromOffset(60, 24), Color = T.Slime, Tilt = 4, Stroke = T.Stroke.Mid, Shadow = T.Shadow.Small, ZIndex = 8 })
		Ui.label({ Parent = tagFace, Text = o.Tag, TextSize = Text.Small, Color = T.Ink, Stroke = 0 })
		tagHolder.Name = "Tag"
	end
	-- Pressed: the card dips, in the same frame.
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			holder.Position = UDim2.fromOffset(2, 3)
		end
	end)
	button.InputEnded:Connect(function()
		holder.Position = UDim2.fromOffset(0, 0)
	end)
	button.Activated:Connect(o.OnPick)
	button.Parent = parent
	return button
end

function Cards.detail(parent: Instance, info: { [string]: any }, onPick: () -> (), onBack: () -> ()): Frame
	local WIDTH, PAD = 420, 16
	local inner = WIDTH - PAD * 2
	local overlay = Instance.new("Frame")
	overlay.Name = "Detail"
	overlay.BackgroundTransparency = 1
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.ZIndex = 30
	overlay.Parent = parent
	Ui.dimmer(overlay)
	local desc = tostring(info.desc or "")
	local counter = tostring(info.counter or "?")
	local descH = Ui.textSize(desc, Text.Button, T.Body, inner).Y + 2
	local counterH = Ui.textSize(counter, Text.Button, T.Body, inner).Y + 2
	local y = PAD
	local holder, face = Ui.sticker({ Parent = overlay, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WIDTH, 100), Tilt = -1, Mark = true })
	local function line(props: { [string]: any }, height: number, gap: number)
		props.Parent, props.Position, props.Size = face, UDim2.fromOffset(PAD, y), UDim2.fromOffset(inner, height)
		props.XAlign, props.YAlign = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
		Ui.label(props)
		y += height + gap
	end
	line({ Text = tostring(info.name or "?"), TextSize = Text.Title, Color = T.Ink, Stroke = 0 }, 26, T.HalfGap)
	Ui.rarityBadge(rarityOf(info), { Parent = face, Px = 18, Label = true, Position = UDim2.fromOffset(PAD, y) })
	Ui.label({ Parent = face, Text = typeWord(info) .. "   LV " .. tostring(info.level or 1), TextSize = Text.Small, Color = T.Desk, Stroke = 0,
		XAlign = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(PAD, y), Size = UDim2.fromOffset(inner, 18) })
	y += 18 + T.Gap
	line({ Text = desc, Body = true, TextSize = Text.Button, Wrap = true }, descH, T.Gap)
	line({ Text = "HOW TO BEAT IT", TextSize = Text.Small, Color = T.Desk, Stroke = 0 }, 18, 0)
	line({ Text = counter, Body = true, TextSize = Text.Button, Wrap = true }, counterH, 12)
	local pick = Ui.button({ Parent = face, Name = "Pick", Text = "PICK THIS", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -84, 0, y),
		Size = UDim2.fromOffset(160, T.Tap), Tilt = -1, OnClick = onPick })
	Ui.button({ Parent = face, Name = "Back", Text = "BACK", Style = "quiet", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 84, 0, y),
		Size = UDim2.fromOffset(160, T.Tap), Tilt = 1, OnClick = onBack })
	holder.Size = UDim2.fromOffset(WIDTH, y + T.Tap + PAD)
	Ui.pop(holder)
	Ui.Input.focus(pick)
	return overlay
end

return Cards
