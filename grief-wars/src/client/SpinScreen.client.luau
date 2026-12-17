--!strict
-- Round-start spin and pick-1-of-3, from the "Spin" remote.
--
-- Layout at 667 x 375 (a notch-safe full screen; 16 px side margins; the top-left corner is
-- left to Roblox's own buttons):
--   y   6.. 52  a quiet line (what to do, for the input in use), then the rarity (shape + name)
--               as the one title; the pick timer top-right
--   y  56..232  three cards (plus the kept item as a fourth). A card shows only what fits at
--               full text size: name, rarity badge, type, level, what it does. The "?" in its
--               corner opens the detail sticker with the long "how to beat it" text.
--   y 238..308  "OR USE ONE OF MINE": a sideways-scrolling row of owned items; NEW CARDS at its
--               right end (only if a reroll is allowed)
--   y 314..366  the odds strip, always visible: the real chance of every rarity this spin used,
--               the chance per item, and pity
-- One tap on a card (or an owned item) fires PickItem, stamps LOCKED IN and closes. Keyboard:
-- 1 2 3 (4 = kept), R = new cards. Gamepad: the middle card starts selected, A picks.
-- If the timer runs out the server takes the middle card. The screen also closes when the round starts.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local Reveal = require(script.Parent.SpinReveal)
local Cards = require(script.Parent.SpinCards)

local T = Ui.Theme
local Text = T.Text
local Input = Ui.Input
local player = Players.LocalPlayer
local gui = Ui.screenGui("GW_Spin", Ui.Layers.Spin, true)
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

local MARGIN = 16
local CARD_H = 176
local DETAIL_ACTION = "GW_SpinDetailBack"

local isOpen = false
local picked = false
local deadline = 0
local pickSeconds = 8
local openPhase: any = nil
local shownRarity = ""
local timerLabel: TextLabel? = nil
local timerFace: Frame? = nil
local cardButtons: { TextButton } = {}
local keyChoices: { [number]: { choice: { [string]: any }, button: TextButton } } = {}
local rerollNow: (() -> ())? = nil
local inputOff: (() -> ())? = nil
local function percent(value: any): string
	return if typeof(value) == "number" then string.format("%.4g%%", value) else "?"
end

local awaitingReroll = false
local closeDetail: (() -> ())? = nil

local function close()
	isOpen = false
	Ui.toastHold = false
	gui.Visible = false
	if closeDetail then
		closeDetail()
	end
	if inputOff then
		inputOff()
		inputOff = nil
	end
	Input.focus(nil)
	content:ClearAllChildren()
	fxLayer:ClearAllChildren()
	fxLayer.Position = UDim2.fromScale(0.5, 0.5)
	timerLabel, timerFace = nil, nil
	rerollNow = nil
	table.clear(cardButtons)
	table.clear(keyChoices)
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
	if closeDetail then
		closeDetail()
	end
	local stamp = Ui.sticker({ Parent = button, Name = "Stamp", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.fromOffset(120, 32), Color = T.Slime, Tilt = -7, Stroke = T.Stroke.Mid, Shadow = T.Shadow.Mid, ZIndex = 10 })
	Ui.label({ Parent = stamp:FindFirstChild("Face"), Text = "LOCKED IN!", TextSize = Text.Button, Color = T.Ink, Stroke = 0 })
	Ui.pop(stamp)
	Ui.pop(button)
	task.delay(0.9, function()
		if picked then
			close()
		end
	end)
end

-- The detail sticker: everything about one item at full text size, with the pick button.
local function showDetail(info: { [string]: any }, choice: { [string]: any }, button: TextButton)
	if closeDetail then
		closeDetail()
	end
	local overlay = Cards.detail(content, info, function()
		lockIn(choice, button)
	end, function()
		if closeDetail then
			closeDetail()
		end
	end)
	closeDetail = function()
		closeDetail = nil
		pcall(function()
			ContextActionService:UnbindAction(DETAIL_ACTION)
		end)
		overlay:Destroy()
		Input.focus(button)
	end
	pcall(function()
		ContextActionService:BindActionAtPriority(DETAIL_ACTION, function(_name, state)
			if state == Enum.UserInputState.Begin and closeDetail then
				closeDetail()
			end
			return Enum.ContextActionResult.Sink
		end, false, 3100, Enum.KeyCode.Escape, Enum.KeyCode.Backspace, Enum.KeyCode.ButtonB)
	end)
end

local function build(offer: { [string]: any })
	awaitingReroll = false
	if closeDetail then
		closeDetail()
	end
	content:ClearAllChildren()
	table.clear(cardButtons)
	table.clear(keyChoices)
	rerollNow = nil
	local rarity: string = offer.rarity
	local color = Ui.rarityColor(rarity)

	-- Title: one quiet subtitle, one title.
	local prompt = Ui.label({ Parent = content, Text = "YOU ROLLED", Body = true, Color = T.Paper, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(320, 16) })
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
	titleList.Padding = UDim.new(0, T.Gap)
	titleList.Parent = titleRow
	Ui.rarityBadge(rarity, { Parent = titleRow, Px = 28, LayoutOrder = 1 })
	Ui.label({ Parent = titleRow, Text = string.upper(rarity) .. "!", TextSize = Text.Hero, Color = color, Size = UDim2.new(0, 0, 1, 0), Auto = "X", LayoutOrder = 2 })
	titleRow.Parent = content
	Ui.pop(titleRow)

	-- Pick timer, top-right.
	local timerHolder, face = Ui.sticker({ Parent = content, Name = "PickTimer", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -MARGIN, 0, 10),
		Size = UDim2.fromOffset(96, 36), Tilt = 2, Stroke = T.Stroke.Mid, Shadow = T.Shadow.Mid })
	timerFace = face
	timerLabel = Ui.label({ Parent = face, Text = "PICK", TextSize = Text.Head, Color = T.Ink, Stroke = 0 })
	timerHolder.ZIndex = 5

	-- Cards.
	local cards: { any } = if typeof(offer.cards) == "table" then offer.cards else {}
	local kept = if typeof(offer.kept) == "table" then offer.kept else nil
	local count = #cards + (if kept then 1 else 0)
	local width = if count >= 4 then 148 else 200 -- wide enough for every description at full size
	local cardRow = Instance.new("Frame")
	cardRow.Name = "Cards"
	cardRow.BackgroundTransparency = 1
	cardRow.AnchorPoint = Vector2.new(0.5, 0)
	cardRow.Position = UDim2.new(0.5, 0, 0, 56)
	cardRow.Size = UDim2.new(1, -MARGIN * 2, 0, CARD_H)
	local cardList = Instance.new("UIListLayout")
	cardList.FillDirection = Enum.FillDirection.Horizontal
	cardList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	cardList.SortOrder = Enum.SortOrder.LayoutOrder
	cardList.Padding = UDim.new(0, 12)
	cardList.Parent = cardRow
	cardRow.Parent = content
	local function addCard(info: { [string]: any }, order: number, tilt: number, tagText: string?, choice: { [string]: any })
		local button: TextButton
		button = Cards.card(cardRow, info, { Width = width, Tilt = tilt, Order = order, Tag = tagText, Compact = count >= 4,
			OnPick = function()
				lockIn(choice, button)
			end,
			OnInfo = function()
				if not picked and isOpen then
					showDetail(info, choice, button)
				end
			end })
		table.insert(cardButtons, button)
		keyChoices[order] = { choice = choice, button = button }
		-- Cards land one after the other (0.08 s apart: readable, and each slap is its own sound).
		local landing = (order - 1) * 0.08 + 0.02
		Ui.pop(button, landing)
		task.delay(landing, Sfx.vary, "card_land")
	end
	for i, info in cards do
		if typeof(info) == "table" and i <= 3 then
			addCard(info, i, if i % 2 == 0 then 1.5 else -1.5, nil, { kind = "card", index = i })
		end
	end
	if kept then
		addCard(kept, 4, 1.5, "KEPT", { kind = "kept" })
	end

	-- Owned items.
	local owned: { any } = if typeof(offer.owned) == "table" then offer.owned else {}
	local canReroll = offer.canReroll == true
	Ui.label({ Parent = content, Text = if #owned > 0 then "OR USE ONE OF MINE" else "WIN WITH AN ITEM TO KEEP IT", TextSize = Text.Small,
		XAlign = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(MARGIN, 238), Size = UDim2.fromOffset(400, 16) })
	local scroller = Instance.new("ScrollingFrame")
	scroller.Name = "Owned"
	scroller.BackgroundTransparency = 1
	scroller.BorderSizePixel = 0
	scroller.Position = UDim2.fromOffset(MARGIN, 256)
	scroller.Size = UDim2.new(1, -MARGIN * 2 - (if canReroll then 160 else 0), 0, 54)
	scroller.CanvasSize = UDim2.fromOffset(0, 0)
	scroller.AutomaticCanvasSize = Enum.AutomaticSize.X
	scroller.ScrollingDirection = Enum.ScrollingDirection.X
	scroller.ScrollBarThickness = 4
	scroller.ScrollBarImageColor3 = T.Paper
	local ownedList = Instance.new("UIListLayout")
	ownedList.FillDirection = Enum.FillDirection.Horizontal
	ownedList.SortOrder = Enum.SortOrder.LayoutOrder
	ownedList.Padding = UDim.new(0, T.Gap)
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
			button, label, face2 = Ui.button({ Parent = scroller, Name = info.id, Text = text, TextSize = Text.Small, Style = "secondary", LayoutOrder = i,
				Size = UDim2.fromOffset(Ui.textSize(text, Text.Small, T.Display, 260).X + 56, T.Tap),
				OnClick = function()
					lockIn({ kind = "owned", id = info.id }, button)
				end })
			label.Position = UDim2.fromOffset(36, 0)
			label.Size = UDim2.new(1, -44, 1, 0)
			Ui.rarityBadge(if typeof(info.rarity) == "string" then info.rarity else "Common",
				{ Parent = face2, Px = 20, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0) })
			table.insert(cardButtons, button)
		end
	end
	if canReroll then
		local reroll: TextButton
		local function doReroll()
			if not picked and isOpen and not awaitingReroll and reroll.Visible then
				Sfx.vary("reroll")
				reroll.Visible = false -- one reroll per spin; the server sends the new cards
				awaitingReroll = true
				task.spawn(Ui.fire, "PickItem", { kind = "reroll" })
			end
		end
		reroll = Ui.button({ Parent = content, Name = "Reroll", Text = "NEW CARDS", TextSize = Text.Button, Style = "secondary", AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -MARGIN, 0, 256), Size = UDim2.fromOffset(144, T.Tap), Tilt = -2, OnClick = doReroll })
		rerollNow = doReroll
	end

	-- The prompt follows the input in use; a gamepad starts on the middle card.
	if inputOff then
		inputOff()
	end
	inputOff = Input.onChange(function(kind)
		if not prompt.Parent then
			return
		end
		prompt.Text = if kind == "keys" then "YOU ROLLED. PRESS 1, 2 OR 3!" elseif kind == "pad" then "YOU ROLLED. PICK WITH A!" else "YOU ROLLED. TAP A CARD!"
		for _, entry in keyChoices do
			local key = entry.button:FindFirstChild("KeyHint")
			if key and key:IsA("GuiObject") then
				key.Visible = kind == "keys"
			end
		end
		local middle = keyChoices[2] or keyChoices[1]
		if kind == "pad" and middle and not closeDetail then
			Input.focus(middle.button)
		end
	end)

	-- Odds strip: the real numbers, always on screen.
	local _, oddsFace = Ui.sticker({ Parent = content, Name = "Odds", Position = UDim2.fromOffset(MARGIN, 314), Size = UDim2.new(1, -MARGIN * 2, 0, 52),
		Tilt = -0.6, Stroke = T.Stroke.Mid, Shadow = T.Shadow.Mid })
	local oddsRow = Instance.new("Frame")
	oddsRow.BackgroundTransparency = 1
	oddsRow.Position = UDim2.fromOffset(12, 4)
	oddsRow.Size = UDim2.new(1, -24, 0, 22)
	local oddsList = Instance.new("UIListLayout")
	oddsList.FillDirection = Enum.FillDirection.Horizontal
	oddsList.VerticalAlignment = Enum.VerticalAlignment.Center
	oddsList.SortOrder = Enum.SortOrder.LayoutOrder
	oddsList.Padding = UDim.new(0, T.Gap)
	oddsList.Parent = oddsRow
	oddsRow.Parent = oddsFace
	Ui.label({ Parent = oddsRow, Text = "ODDS", TextSize = Text.Small, Color = T.Ink, Stroke = 0, Size = UDim2.new(0, 0, 1, 0), Auto = "X", LayoutOrder = 0 })
	local odds: { [string]: any } = if typeof(offer.odds) == "table" then offer.odds else {}
	local order = 0
	for _, name in (Ui.Config.Rarities or {}) :: { string } do
		if odds[name] ~= nil then
			order += 2
			Ui.rarityBadge(name, { Parent = oddsRow, Px = 16, LayoutOrder = order })
			local chance = Ui.label({ Parent = oddsRow, Text = percent(odds[name]) .. " ", TextSize = Text.Small, Color = T.Ink, Stroke = 0,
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
		XAlign = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(12, 28), Size = UDim2.new(1, -24, 0, 18) })
end

-- Keyboard: 1 2 3 pick a card (4 = the kept item), R asks for new cards.
local KEY_ORDER: { [Enum.KeyCode]: number } = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4 }
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not isOpen or picked or not content.Visible or closeDetail then
		return
	end
	local entry = keyChoices[KEY_ORDER[input.KeyCode] or 0]
	if entry then
		lockIn(entry.choice, entry.button)
	elseif input.KeyCode == Enum.KeyCode.R and rerollNow then
		rerollNow()
	end
end)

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
	pickSeconds = if typeof(offer.pickTime) == "number" then offer.pickTime else 8
	deadline = os.clock() + pickSeconds + 4 -- placeholder while the opening plays
	gui.Visible = true
	content.Visible = false
	Reveal.play(fxLayer, offer.rarity, function()
		if isOpen and shownRarity == offer.rarity then
			-- The pick time starts when the cards land, not while the capsule is still wobbling
			-- (the server allows for the opening: Config.Spin.RevealGrace).
			deadline = os.clock() + pickSeconds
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
