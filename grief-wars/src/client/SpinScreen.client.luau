--!strict
-- Round-start spin and pick-1-of-3, from the "Spin" remote.
--
-- Layout at 667 x 375 (full screen, 48 px side margins for notches, top-left corner left to Roblox):
--   y   6.. 50  subtitle "YOU ROLLED", then the rarity (shape + name) as the one title; pick timer top-right
--   y  54..234  three cards (plus the kept item as a fourth): name, rarity badge, type, level, what it does, how to beat it
--   y 238..304  "EQUIP ONE OF MINE": a sideways-scrolling row of owned items; the reroll button at its right end (only if allowed)
--   y 312..366  the odds strip, always visible: the real chance of every rarity this spin used, the chance per item, and pity
-- A tap on a card (or an owned item) fires PickItem, stamps LOCKED IN and closes. If the timer
-- runs out the server takes the middle card. The screen also closes when the round starts.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local Reveal = require(script.Parent.SpinReveal)

local T = Ui.Theme
local player = Players.LocalPlayer
local gui = Ui.screenGui("GW_Spin", 40, true)
gui.Visible = false
Ui.dimmer(gui)

local function layer(name: string): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	-- 375 design pixels tall and centred: identical on the test phone, centred on taller screens.
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.new(1, 0, 0, 375)
	frame.Parent = gui
	return frame
end
local fxLayer = layer("Reveal")
local content = layer("Content")

local TYPE_WORDS: { [string]: string } = { knockback = "KNOCKBACK", tiles = "TILE BREAKER", trap = "TRAP", debuff = "DEBUFF" }
local MARGIN = 48

local isOpen = false
local picked = false
local deadline = 0
local openPhase: any = nil
local shownRarity = ""
local timerLabel: TextLabel? = nil
local timerFace: Frame? = nil
local cardButtons: { TextButton } = {}

local function percent(value: any): string
	return if typeof(value) == "number" then string.format("%.4g%%", value) else "?"
end

local awaitingReroll = false

local function close()
	isOpen = false
	Ui.toastHold = false
	gui.Visible = false
	content:ClearAllChildren()
	fxLayer:ClearAllChildren()
	fxLayer.Position = UDim2.fromScale(0.5, 0.5)
	timerLabel, timerFace = nil, nil
	table.clear(cardButtons)
end

local function lockIn(choice: { [string]: any }, button: GuiObject)
	if picked or not isOpen then
		return
	end
	-- After REROLL the old cards are stale: the server would apply the tap to the new ones.
	if awaitingReroll and choice.kind == "card" then
		return
	end
	picked = true
	Sfx.vary("card_pick")
	task.spawn(Ui.fire, "PickItem", choice)
	for _, other in cardButtons do
		if other ~= button then
			-- Reuse the pop scale when the card has one: two UIScales on one object fight.
			local shrink = other:FindFirstChild("PopScale") or other:FindFirstChildOfClass("UIScale")
			if not shrink then
				shrink = Instance.new("UIScale")
				shrink.Parent = other
			end
			Ui.tween(shrink, 0.15, { Scale = 0.9 })
		end
	end
	local stamp = Ui.sticker({ Parent = button, Name = "Stamp", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.fromOffset(112, 30), Color = T.Slime, Tilt = -7, Stroke = 3, Shadow = 4, ZIndex = 10 })
	Ui.label({ Parent = stamp:FindFirstChild("Face"), Text = "LOCKED IN!", TextSize = 16, Color = T.Ink, Stroke = 0 })
	Ui.pop(stamp)
	Ui.pop(button)
	task.delay(0.9, function()
		if picked then
			close()
		end
	end)
end

-- Long texts shrink (never below 11) so the whole line can be read; "..." only as a last resort.
local function shrinkToFit(label: TextLabel)
	label.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 14
	limit.MinTextSize = 11
	limit.Parent = label
	label.TextTruncate = Enum.TextTruncate.AtEnd
end

-- One item card. The whole card is the touch target.
local function card(parent: Instance, info: { [string]: any }, width: number, tilt: number, order: number, tagText: string?, choice: { [string]: any })
	local button = Instance.new("TextButton")
	button.Name = "Card" .. order
	button.Text = ""
	button.BackgroundTransparency = 1
	button.AutoButtonColor = false
	button.Size = UDim2.new(0, width, 1, 0)
	button.LayoutOrder = order
	local _, face = Ui.sticker({ Parent = button, Size = UDim2.fromScale(1, 1), Tilt = tilt, Padding = 8 })
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 2)
	list.Parent = face
	local rarity = if typeof(info.rarity) == "string" then info.rarity else "Common"
	Ui.label({ Parent = face, Text = tostring(info.name or "?"), TextSize = 16, Color = T.Ink, Stroke = 0, Wrap = true,
		XAlign = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 1 })
	Ui.rarityBadge(rarity, { Parent = face, Px = 18, Label = true, LayoutOrder = 2 })
	local typeRow = Instance.new("Frame")
	typeRow.BackgroundTransparency = 1
	typeRow.Size = UDim2.new(1, 0, 0, 18)
	typeRow.LayoutOrder = 3
	typeRow.Parent = face
	Ui.label({ Parent = typeRow, Text = TYPE_WORDS[info.type] or string.upper(tostring(info.type or "")), TextSize = 14, Color = T.Desk,
		Stroke = 0, XAlign = Enum.TextXAlignment.Left })
	Ui.label({ Parent = typeRow, Text = "LV " .. tostring(info.level or 1), TextSize = 14, Color = T.Ink, Stroke = 0, XAlign = Enum.TextXAlignment.Right })
	local desc = Ui.label({ Parent = face, Text = tostring(info.desc or ""), Body = true, Wrap = true, XAlign = Enum.TextXAlignment.Left,
		YAlign = Enum.TextYAlignment.Top, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 4 })
	shrinkToFit(desc)
	local counter = Ui.label({ Parent = face, Text = "Beat it: " .. tostring(info.counter or "?"), Body = true, Wrap = true, Color = T.Desk,
		XAlign = Enum.TextXAlignment.Left, YAlign = Enum.TextYAlignment.Top, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 5 })
	shrinkToFit(counter)
	if tagText then
		local tagHolder, tagFace = Ui.sticker({ Parent = button, Name = "Tag", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 6, 0, -9),
			Size = UDim2.fromOffset(58, 22), Color = T.Slime, Tilt = 6, Stroke = 3, Shadow = 3, ZIndex = 8 })
		Ui.label({ Parent = tagFace, Text = tagText, TextSize = 14, Color = T.Ink, Stroke = 0 })
		tagHolder.Name = "Tag"
	end
	button.Activated:Connect(function()
		lockIn(choice, button)
	end)
	button.Parent = parent
	table.insert(cardButtons, button)
	Ui.pop(button, (order - 1) * 0.03 + 0.02)
end

local function build(offer: { [string]: any })
	awaitingReroll = false
	content:ClearAllChildren()
	table.clear(cardButtons)
	local rarity: string = offer.rarity
	local color = Ui.rarityColor(rarity)

	-- Title: one quiet subtitle, one title.
	Ui.label({ Parent = content, Text = "YOU ROLLED", Body = true, Color = T.Paper, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(200, 16) })
	local titleRow = Instance.new("Frame")
	titleRow.BackgroundTransparency = 1
	titleRow.AnchorPoint = Vector2.new(0.5, 0)
	titleRow.Position = UDim2.new(0.5, 0, 0, 22)
	titleRow.Size = UDim2.fromOffset(300, 30)
	local titleList = Instance.new("UIListLayout")
	titleList.FillDirection = Enum.FillDirection.Horizontal
	titleList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	titleList.VerticalAlignment = Enum.VerticalAlignment.Center
	titleList.SortOrder = Enum.SortOrder.LayoutOrder
	titleList.Padding = UDim.new(0, 8)
	titleList.Parent = titleRow
	Ui.rarityBadge(rarity, { Parent = titleRow, Px = 28, LayoutOrder = 1 })
	Ui.label({ Parent = titleRow, Text = string.upper(rarity) .. "!", TextSize = 28, Color = color, Size = UDim2.new(0, 0, 1, 0), Auto = "X", LayoutOrder = 2 })
	titleRow.Parent = content
	Ui.pop(titleRow)

	-- Pick timer, top-right.
	local timerHolder, face = Ui.sticker({ Parent = content, Name = "PickTimer", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -MARGIN, 0, 10),
		Size = UDim2.fromOffset(96, 34), Tilt = 2, Stroke = 3, Shadow = 4 })
	timerFace = face
	timerLabel = Ui.label({ Parent = face, Text = "PICK", TextSize = 18, Color = T.Ink, Stroke = 0 })
	timerHolder.ZIndex = 5

	-- Cards.
	local cards: { any } = if typeof(offer.cards) == "table" then offer.cards else {}
	local kept = if typeof(offer.kept) == "table" then offer.kept else nil
	local count = #cards + (if kept then 1 else 0)
	local width = if count >= 4 then 136 else 184 -- three cards use the full row, so the texts fit
	local cardRow = Instance.new("Frame")
	cardRow.Name = "Cards"
	cardRow.BackgroundTransparency = 1
	cardRow.AnchorPoint = Vector2.new(0.5, 0)
	cardRow.Position = UDim2.new(0.5, 0, 0, 54)
	cardRow.Size = UDim2.fromOffset(580, 180)
	local cardList = Instance.new("UIListLayout")
	cardList.FillDirection = Enum.FillDirection.Horizontal
	cardList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	cardList.SortOrder = Enum.SortOrder.LayoutOrder
	cardList.Padding = UDim.new(0, 9)
	cardList.Parent = cardRow
	cardRow.Parent = content
	for i, info in cards do
		if typeof(info) == "table" and i <= 3 then
			card(cardRow, info, width, if i % 2 == 0 then 1.5 else -1.5, i, nil, { kind = "card", index = i })
		end
	end
	if kept then
		card(cardRow, kept, width, 1.5, 4, "KEPT", { kind = "kept" })
	end

	-- Owned items.
	local owned: { any } = if typeof(offer.owned) == "table" then offer.owned else {}
	local canReroll = offer.canReroll == true
	Ui.label({ Parent = content, Text = if #owned > 0 then "EQUIP ONE OF MINE" else "WIN WITH AN ITEM TO KEEP IT FOREVER", TextSize = 14,
		XAlign = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(MARGIN, 237), Size = UDim2.fromOffset(400, 16) })
	local scroller = Instance.new("ScrollingFrame")
	scroller.Name = "Owned"
	scroller.BackgroundTransparency = 1
	scroller.BorderSizePixel = 0
	scroller.Position = UDim2.fromOffset(MARGIN, 254)
	scroller.Size = UDim2.new(1, -MARGIN * 2 - (if canReroll then 150 else 0), 0, 56)
	scroller.CanvasSize = UDim2.fromOffset(0, 0)
	scroller.AutomaticCanvasSize = Enum.AutomaticSize.X
	scroller.ScrollingDirection = Enum.ScrollingDirection.X
	scroller.ScrollBarThickness = 3
	scroller.ScrollBarImageColor3 = T.Paper
	local ownedList = Instance.new("UIListLayout")
	ownedList.FillDirection = Enum.FillDirection.Horizontal
	ownedList.SortOrder = Enum.SortOrder.LayoutOrder
	ownedList.Padding = UDim.new(0, 10)
	ownedList.Parent = scroller
	local ownedPad = Instance.new("UIPadding")
	ownedPad.PaddingLeft = UDim.new(0, 4)
	ownedPad.PaddingRight = UDim.new(0, 8)
	ownedPad.Parent = scroller
	scroller.Parent = content
	for i, info in owned do
		if typeof(info) == "table" and typeof(info.id) == "string" and i <= 40 then
			local level = if typeof(info.level) == "number" and info.level > 1 then "  LV " .. info.level else ""
			local text = tostring(info.name or info.id) .. level
			local button: TextButton
			local label, face2
			button, label, face2 = Ui.button({ Parent = scroller, Name = info.id, Text = text, TextSize = 14, Color = T.Paper, LayoutOrder = i,
				Size = UDim2.fromOffset(Ui.textSize(text, 14, T.Display, 260).X + 54, 48),
				OnClick = function()
					lockIn({ kind = "owned", id = info.id }, button)
				end })
			label.Position = UDim2.fromOffset(34, 0)
			label.Size = UDim2.new(1, -44, 1, 0)
			Ui.rarityBadge(if typeof(info.rarity) == "string" then info.rarity else "Common",
				{ Parent = face2, Px = 20, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0) })
			table.insert(cardButtons, button)
		end
	end
	if canReroll then
		local reroll: TextButton
		reroll = Ui.button({ Parent = content, Name = "Reroll", Text = "REROLL 3", AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -MARGIN, 0, 254), Size = UDim2.fromOffset(136, 48), Tilt = -2,
			OnClick = function()
				if not picked and isOpen then
					Sfx.vary("reroll")
					reroll.Visible = false -- one reroll per spin; the server sends the new cards
					awaitingReroll = true
					task.spawn(Ui.fire, "PickItem", { kind = "reroll" })
				end
			end })
	end

	-- Odds strip: the real numbers, always on screen.
	local _, oddsFace = Ui.sticker({ Parent = content, Name = "Odds", Position = UDim2.fromOffset(MARGIN, 312), Size = UDim2.new(1, -MARGIN * 2, 0, 54),
		Tilt = -0.6, Stroke = 3, Shadow = 4 })
	local oddsRow = Instance.new("Frame")
	oddsRow.BackgroundTransparency = 1
	oddsRow.Position = UDim2.fromOffset(10, 5)
	oddsRow.Size = UDim2.new(1, -20, 0, 22)
	local oddsList = Instance.new("UIListLayout")
	oddsList.FillDirection = Enum.FillDirection.Horizontal
	oddsList.VerticalAlignment = Enum.VerticalAlignment.Center
	oddsList.SortOrder = Enum.SortOrder.LayoutOrder
	oddsList.Padding = UDim.new(0, 7)
	oddsList.Parent = oddsRow
	oddsRow.Parent = oddsFace
	Ui.label({ Parent = oddsRow, Text = "ODDS", TextSize = 14, Color = T.Ink, Stroke = 0, Size = UDim2.new(0, 0, 1, 0), Auto = "X", LayoutOrder = 0 })
	local odds: { [string]: any } = if typeof(offer.odds) == "table" then offer.odds else {}
	local order = 0
	for _, name in (Ui.Config.Rarities or {}) :: { string } do
		if odds[name] ~= nil then
			order += 2
			Ui.rarityBadge(name, { Parent = oddsRow, Px = 16, LayoutOrder = order })
			local chance = Ui.label({ Parent = oddsRow, Text = percent(odds[name]) .. "  ", TextSize = 14, Color = T.Ink, Stroke = 0,
				Size = UDim2.new(0, 0, 1, 0), Auto = "X", LayoutOrder = order + 1 })
			chance.Name = name
		end
	end
	local pity = offer.pity
	local pityText = ""
	if typeof(pity) == "table" then
		pityText = string.format("   Pity: Epic +%.3g, Legendary +%.3g, Mythic +%.3g", tonumber(pity.Epic) or 0, tonumber(pity.Legendary) or 0, tonumber(pity.Mythic) or 0)
	end
	Ui.label({ Parent = oddsFace, Text = "Each item here: " .. percent(offer.cardChance) .. pityText, Body = true, Color = T.Desk,
		XAlign = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(10, 29), Size = UDim2.new(1, -20, 0, 18) })
end

Ui.onRemote("Spin", function(offer)
	if typeof(offer) ~= "table" or typeof(offer.rarity) ~= "string" then
		return
	end
	if isOpen and not picked and offer.rarity == shownRarity then
		build(offer) -- a reroll: new cards, same spin, same deadline
		return
	end
	close()
	isOpen, picked = true, false
	Ui.toastHold = true
	shownRarity = offer.rarity
	openPhase = player:GetAttribute("GW_Phase")
	deadline = os.clock() + (if typeof(offer.pickTime) == "number" then offer.pickTime else 8)
	gui.Visible = true
	content.Visible = false
	Reveal.play(fxLayer, offer.rarity, function()
		if isOpen and shownRarity == offer.rarity then
			build(offer)
			content.Visible = true
		end
	end)
end)

RunService.Heartbeat:Connect(function()
	if not isOpen then
		return
	end
	local left = deadline - os.clock()
	local label, face = timerLabel, timerFace
	if label and face then
		label.Text = "PICK " .. tostring(math.max(0, math.ceil(left)))
		local urgent = left <= 3
		face.BackgroundColor3 = if urgent then T.Alert else T.Paper -- Alert: timer ending
		label.TextColor3 = if urgent then T.Paper else T.Ink
	end
	local phase, state = player:GetAttribute("GW_Phase"), player:GetAttribute("GW_State")
	local phaseMoved = (openPhase == "intermission" or openPhase == "countdown") and phase ~= "intermission" and phase ~= "countdown"
	if left <= -0.2 or state == "alive" or state == "ghost" or phaseMoved then
		close()
	end
end)
