--!strict
-- The in-round HUD ("Sticker Bomb", docs/UI_STYLE.md). Reads the GW_* player attributes.
--
-- Zones (design pixels inside the top-bar-safe area; every sticker is anchored to its own corner):
--   top-left      lives pips, players LEFT, GRIEFS; team and chaos tags one row lower
--   top-centre    the timer (the one primary thing in the lobby); winner banner under it
--   top-right     the kill feed (Feed.client)
--   bottom-right  the action cluster, placed around the REAL jump button (read from Roblox's
--                 TouchGui, so it is right on phones and tablets): the item button (88 px cracked
--                 hex, the largest control; a ring of 12 pips sweeps the cooldown and the number
--                 counts down) up-left of jump, the pickup slot (60 px) above jump.
--                 Keyboard or gamepad in use: no jump button, the cluster moves into the corner
--                 and shows Q / E or X / Y. A ghost has no items: the same two buttons are PUSH and SHAKE.
--   bottom-left and the screen centre stay empty.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local Shapes = require(script.Parent.UiShapes)
local HudKit = require(script.Parent.HudKit)

local T = Ui.Theme
local Text = T.Text
local Config = Ui.Config
local Input = Ui.Input
local player = Players.LocalPlayer
local gui, screen = Ui.screenGui("GW_Hud", Ui.Layers.Hud)

local ITEM_PX, PICKUP_PX = 88, T.TapSmallScreen
local STAT_H = 36
local CHAOS_NAMES: { [string]: string } = {
	EveryoneMythic = "EVERYONE MYTHIC", LowGravity = "LOW GRAVITY", BigHeads = "BIG HEADS", OneHitTiles = "ONE-HIT TILES",
}

local function attr(name: string): any
	return player:GetAttribute(name)
end

local function row(position: UDim2, width: number, height: number, anchor: Vector2?, align: Enum.HorizontalAlignment?): Frame
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = anchor or Vector2.zero
	frame.Position = position
	frame.Size = UDim2.fromOffset(width, height)
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = align or Enum.HorizontalAlignment.Left
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, T.Gap)
	list.Parent = frame
	frame.Parent = gui
	return frame
end

----------------------------------------------------------------------
-- Top-left: lives, players left, griefs
----------------------------------------------------------------------
local topRow = row(UDim2.fromOffset(T.Edge, T.Edge), 248, STAT_H)
local maxLives = math.clamp((Config.Round and Config.Round.Lives) or 2, 1, 4)

local livesHolder, livesFace = Ui.sticker({ Parent = topRow, Name = "Lives", Size = UDim2.fromOffset(12 + maxLives * 24, STAT_H), Tilt = -2, LayoutOrder = 1,
	Stroke = T.Stroke.Mid, Shadow = T.Shadow.Mid })
local lifePips: { Frame } = {}
for i = 1, maxLives do
	lifePips[i] = Ui.hex({ Parent = livesFace, Px = 20, Cracked = false, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8 + (i - 1) * 24, 0.5, 0) })
end
local ghostWord = Ui.label({ Parent = livesFace, Text = "GHOST", TextSize = Text.Small, Color = T.Ink, Stroke = 0, Visible = false })
local setLivesWobble = Ui.wobble(livesHolder, 4, 0.9)
setLivesWobble(false)

local function stat(caption: string, width: number, tilt: number, order: number): (Frame, TextLabel)
	local holder, face = Ui.sticker({ Parent = topRow, Name = caption, Size = UDim2.fromOffset(width, STAT_H), Tilt = tilt, LayoutOrder = order,
		Stroke = T.Stroke.Mid, Shadow = T.Shadow.Mid })
	Ui.label({ Parent = face, Text = caption, TextSize = Text.Small, Color = T.Ink, Stroke = 0, XAlign = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -40, 1, 0) })
	local value = Ui.label({ Parent = face, Text = "0", TextSize = Text.Title, Color = T.Ink, Stroke = 0,
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0), Size = UDim2.new(0, 30, 1, 0) })
	return holder, value
end
local leftHolder, leftValue = stat("LEFT", 72, 1.5, 2)
local griefHolder, griefValue = stat("GRIEFS", 88, -1.5, 3)

-- Team and chaos tags, one row lower (still above the thumbstick area).
local tagRow = row(UDim2.fromOffset(T.Edge, T.Edge + STAT_H + T.Gap), 320, 28)
local function tag(order: number, tilt: number): (Frame, TextLabel)
	local holder, face = Ui.sticker({ Parent = tagRow, Size = UDim2.fromOffset(80, 28), Tilt = tilt, LayoutOrder = order, Stroke = T.Stroke.Mid, Shadow = T.Shadow.Small, Visible = false })
	return holder, Ui.label({ Parent = face, TextSize = Text.Small, Color = T.Ink, Stroke = 0 })
end
local teamHolder, teamLabel = tag(1, 1.5)
local chaosHolder, chaosLabel = tag(2, -1.5)

----------------------------------------------------------------------
-- Top-centre: timer and winner banner
----------------------------------------------------------------------
local timerHolder, timerFace = Ui.sticker({ Parent = gui, Name = "Timer", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, T.Edge),
	Size = UDim2.fromOffset(160, 32), Tilt = 1, Stroke = T.Stroke.Mid, Shadow = T.Shadow.Mid })
local timerLabel = Ui.label({ Parent = timerFace, TextSize = Text.Button, Color = T.Ink, Stroke = 0 })

local bannerHolder, bannerFace = Ui.sticker({ Parent = gui, Name = "WinnerBanner", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 48),
	Size = UDim2.fromOffset(248, 44), Tilt = -2, Color = T.Slime, Mark = true, Visible = false }) -- ends left of the kill feed
local bannerLabel = Ui.label({ Parent = bannerFace, TextSize = Text.Head, Color = T.Ink, Stroke = 0, Size = UDim2.new(1, -40, 1, 0), Position = UDim2.fromOffset(8, 0) })
bannerLabel.TextTruncate = Enum.TextTruncate.AtEnd

----------------------------------------------------------------------
-- Bottom-right: item button, pickup slot (or ghost PUSH and SHAKE)
----------------------------------------------------------------------
local function touchButton(name: string, size: number): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.BackgroundTransparency = 1
	button.AutoButtonColor = false
	button.Selectable = false -- reached with Q / E or X / Y, never by menu selection
	button.AnchorPoint = Vector2.new(1, 1)
	button.Size = UDim2.fromOffset(size, size)
	button.Visible = false
	button.Parent = gui
	return button
end

-- The prompt for the input in use: a key or a gamepad button; nothing on touch.
local function keyHint(parent: Instance, key: string, pad: string)
	local holder, face = Ui.sticker({ Parent = parent, Name = "Key", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, -4, 1, 4),
		Size = UDim2.fromOffset(24, 24), Stroke = T.Stroke.Thin, Shadow = 0, Corner = T.Pill, ZIndex = 6, Tilt = -6 })
	local label = Ui.label({ Parent = face, Text = key, TextSize = Text.Small, Color = T.Ink, Stroke = 0 })
	Input.onChange(function()
		local text = Input.hint(key, pad)
		holder.Visible = text ~= ""
		label.Text = text
	end)
end

local mainButton = touchButton("ItemButton", ITEM_PX)
local pips = Shapes.pips(mainButton, 12, 50, 8, T.Ink)
local mainHex = Ui.hex({ Parent = mainButton, Px = ITEM_PX - 4, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
local setMainWobble = Ui.wobble(mainHex, 3, 2.4)
local mainText = Ui.label({ Parent = mainButton, Text = "USE", TextSize = Text.Title, Color = T.Ink, Stroke = 0, ZIndex = 4 })
keyHint(mainButton, "Q", "X")

-- Item name: rarity shape + name, right-aligned over the item button, growing to the left.
local nameRow = row(UDim2.fromScale(1, 1), 240, 20, Vector2.new(1, 1), Enum.HorizontalAlignment.Right)
nameRow.Name = "ItemName"
nameRow.Visible = false
local nameLabel = Ui.label({ Parent = nameRow, TextSize = Text.Small, Size = UDim2.new(0, 0, 1, 0), Auto = "X", LayoutOrder = 2 })
local nameBadge: Instance? = nil

local secondButton = touchButton("PickupSlot", PICKUP_PX)
local _, secondFace = Ui.sticker({ Parent = secondButton, Size = UDim2.fromScale(1, 1), Corner = T.Pill, Stroke = T.Stroke.Mid, Shadow = T.Shadow.Mid, Tilt = 3 })
local secondText = Ui.label({ Parent = secondFace, Text = "", TextSize = Text.Small, Color = T.Ink, Stroke = 0 })
local secondBadge: Instance? = nil
keyHint(secondButton, "E", "Y")
local pickupName = Ui.label({ Parent = gui, Name = "PickupName", TextSize = Text.Small, XAlign = Enum.TextXAlignment.Right, Visible = false,
	AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(160, 18) })
pickupName.TextTruncate = Enum.TextTruncate.AtEnd

local clusterKey = ""
local function placeCluster()
	local left, top = HudKit.jumpBox(screen)
	local key = if left and top then string.format("%d:%d", math.floor(left + 0.5), math.floor(top + 0.5)) else "corner"
	if key == clusterKey then
		return
	end
	clusterKey = key
	local itemRight, itemBottom, slotRight, slotBottom: number
	if left and top then
		-- Thumb arc: the item button up-left of jump, the pickup slot straight above jump.
		itemRight, itemBottom = left + 16, math.clamp(top - 66, 24, 120)
		slotRight, slotBottom = math.clamp(left - 80, 12, 80), top + 16
	else
		-- No jump button on screen: the corner itself, the slot to the left of the item button.
		itemRight, itemBottom = 24, 24
		slotRight, slotBottom = itemRight + ITEM_PX + 24, 24 + (ITEM_PX - PICKUP_PX) / 2
	end
	mainButton.Position = UDim2.new(1, -itemRight, 1, -itemBottom)
	secondButton.Position = UDim2.new(1, -slotRight, 1, -slotBottom)
	nameRow.Position = UDim2.new(1, -(if left then slotRight + PICKUP_PX + T.Gap else itemRight), 1, -(itemBottom + ITEM_PX + 12))
	pickupName.Position = UDim2.new(1, -(if left then T.Edge else slotRight), 1, -(slotBottom + PICKUP_PX + T.Gap))
end
placeCluster()
Input.onChange(placeCluster)

----------------------------------------------------------------------
-- Using items and ghost actions
----------------------------------------------------------------------
local mode = "none" -- "none" | "item" | "ghost"

local function deny(button: TextButton)
	Sfx.vary("ui_deny")
	if not Ui.reduced() then
		button.Rotation = 9
		Ui.tween(button, 0.3, { Rotation = 0 }, Enum.EasingStyle.Elastic)
	end
end

local function press(main: boolean, useMouse: boolean)
	local button = if main then mainButton else secondButton
	if mode == "ghost" then
		if Ui.secondsLeft(if main then "GW_PushReady" else "GW_ShakeReady") > 0.25 then
			deny(button)
			return
		end
		Sfx.vary(if main then "ghost_push" else "ghost_shake")
		Ui.pop(button)
		Ui.fire("GhostAction", if main then "Push" else "Shake")
	elseif mode == "item" then
		local blocked = if main then attr("GW_Phase") ~= "play" or Ui.secondsLeft("GW_ItemReady") > 0.25 else (attr("GW_Pickup") or "") == ""
		if blocked then
			deny(button)
			return
		end
		Sfx.vary("ui_tap")
		Ui.pop(button)
		-- The server flattens and checks the aim; this is only a wish.
		Ui.fire("UseItem", if main then "main" else "pickup", if useMouse then HudKit.mouseAim() else HudKit.facing())
	end
end

mainButton.Activated:Connect(function()
	press(true, false)
end)
secondButton.Activated:Connect(function()
	press(false, false)
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.Q then
		press(true, true)
	elseif input.KeyCode == Enum.KeyCode.E then
		press(false, true)
	elseif input.KeyCode == Enum.KeyCode.ButtonX then
		press(true, false)
	elseif input.KeyCode == Enum.KeyCode.ButtonY then
		press(false, false)
	end
end)

----------------------------------------------------------------------
-- Keeping it up to date (10 times a second is plenty for text and pips)
----------------------------------------------------------------------
local litPips = -1
local shownName, shownSecond, shownBanner = "", "", ""
local shownGriefs, shownLives = 0, -1
local wasReady = false
local shownPhase: any, playSince = nil, 0
local shownTick, shownMusic = -1, ""

local function setCooldown(left: number, total: number, readyText: string): boolean
	local ready = left <= 0
	local lit = if ready then #pips else math.floor(math.clamp(1 - left / math.max(total, 0.1), 0, 1) * #pips)
	if lit ~= litPips then
		litPips = lit
		for i, pip in pips do
			pip.BackgroundColor3 = if i <= lit then T.Slime else T.Desk
		end
	end
	-- Not ready is visibly different: dark hex, paper number, no wobble.
	Ui.setShapeColor(mainHex, if ready then T.Slime else T.Desk)
	mainText.Text = if ready then readyText else tostring(math.ceil(left))
	mainText.TextColor3 = if ready then T.Ink else T.Paper
	mainText.TextSize = if ready then Text.Title else Text.Hero
	setMainWobble(ready)
	if ready and not wasReady and mainButton.Visible then
		Ui.pop(mainButton)
		Sfx.vary("item_ready")
	end
	wasReady = ready
	return ready
end

local function setName(key: string, text: string, rarity: string?)
	if key == shownName then
		return
	end
	shownName = key
	nameLabel.Text = text
	if nameBadge then
		nameBadge:Destroy()
		nameBadge = nil
	end
	if rarity then
		nameBadge = Ui.rarityBadge(rarity, { Parent = nameRow, Px = 18, LayoutOrder = 1 })
	end
end

local function setSecond(key: string, text: string, color: Color3, rarity: string?, faded: boolean)
	secondText.Text = text
	if key == shownSecond then
		return
	end
	shownSecond = key
	secondFace.BackgroundColor3 = color
	secondFace.BackgroundTransparency = if faded then 0.5 else 0
	if secondBadge then
		secondBadge:Destroy()
		secondBadge = nil
	end
	if rarity then
		secondBadge = Ui.rarityBadge(rarity, { Parent = secondFace, Px = 28, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		Ui.pop(secondButton)
	end
end

local function update()
	local phase, state = attr("GW_Phase"), attr("GW_State")
	local banner = attr("GW_Banner")
	local left = math.ceil(Ui.secondsLeft("GW_PhaseEnds"))
	local inRound = state == "alive" or state == "ghost"
	placeCluster()

	-- Timer
	local text, urgent = "", false
	if state == "lobby" and attr("GW_SitOut") == true then
		text = "SITTING OUT"
	elseif state == "lobby" and phase == "intermission" then
		text = "NEXT ROUND " .. left
	elseif state == "lobby" then
		text = "NEXT ROUND SOON"
	elseif phase == "countdown" then
		text = "GET READY " .. left
	elseif phase == "play" then
		text = if left > 0 then "GOO IN " .. left else "GOO IS RISING!"
		urgent = left <= 5
	end
	timerHolder.Visible = text ~= ""
	timerLabel.Text = text
	timerFace.BackgroundColor3 = if urgent then T.Alert else T.Paper -- Alert: timer ending
	timerLabel.TextColor3 = if urgent then T.Paper else T.Ink

	local bannerText = if typeof(banner) == "string" then banner else ""
	if bannerText ~= shownBanner then
		shownBanner = bannerText
		bannerHolder.Visible = bannerText ~= ""
		bannerLabel.Text = string.upper(bannerText)
		if bannerText ~= "" then
			Ui.pop(bannerHolder)
		end
	end

	-- Lives, players left, griefs
	livesHolder.Visible, leftHolder.Visible, griefHolder.Visible = inRound, inRound, inRound
	if inRound then
		local lives = if typeof(attr("GW_Lives")) == "number" then attr("GW_Lives") else 0
		local ghost = state == "ghost"
		local lastLife = lives == 1 and not ghost
		ghostWord.Visible = ghost
		for i, pip in lifePips do
			pip.Visible = not ghost
			Ui.setShapeColor(pip, if i > lives then T.Desk elseif lastLife then T.Alert else T.Slime) -- Alert: last life
		end
		setLivesWobble(lastLife)
		if lives ~= shownLives then
			if shownLives >= 0 then
				Ui.pop(livesHolder) -- a life changed: the sticker answers
			end
			shownLives = lives
		end
		leftValue.Text = tostring(attr("GW_Alive") or 0)
		local griefs = if typeof(attr("GW_Griefs")) == "number" then attr("GW_Griefs") else 0
		if griefs ~= shownGriefs then
			Ui.count(griefValue, shownGriefs, griefs)
			if griefs > shownGriefs then
				Ui.pop(griefHolder)
			end
			shownGriefs = griefs
		end
	else
		shownLives = -1
	end

	local team, chaos = attr("GW_Team"), attr("GW_Chaos")
	teamHolder.Visible = inRound and typeof(team) == "number" and team > 0
	teamLabel.Text = "TEAM " .. tostring(team)
	local chaosOn = typeof(chaos) == "string" and chaos ~= ""
	-- Not vital during play: the chaos tag shows in the countdown and the first seconds, then tucks
	-- away (the strip is shared with the debuff tags; in the lobby it belongs to the menu buttons).
	if phase ~= shownPhase then
		if shownPhase == "countdown" and phase == "play" and inRound then
			-- GO: the timer sticker jumps as the round opens (tick, tick, tick, GO).
			Sfx.play("countdown_go")
			Sfx.play("round_start")
			Ui.pop(timerHolder)
		end
		shownPhase = phase
		playSince = os.clock()
	end
	-- 3, 2, 1: one tick per number, for the players who are about to drop in.
	if phase == "countdown" and inRound and left ~= shownTick and left >= 1 and left <= 3 then
		Sfx.play("countdown_tick")
		Ui.pop(timerHolder)
	end
	shownTick = left
	-- Music follows where you are (all three loops are optional; see docs/SOUNDS.md).
	local music = if not inRound then "music_lobby" elseif phase == "play" and left <= 0 then "music_goo" else "music_round"
	if music ~= shownMusic then
		shownMusic = music
		Sfx.music(music)
	end
	chaosHolder.Visible = chaosOn and inRound and (phase == "countdown" or os.clock() - playSince < 8)
	if chaosOn then
		chaosLabel.Text = "CHAOS: " .. (CHAOS_NAMES[chaos] or string.upper(chaos))
		chaosHolder.Size = UDim2.fromOffset(Ui.textSize(chaosLabel.Text, Text.Small, T.Display, 300).X + 20, 28)
	end

	-- Item button and pickup slot
	local itemId = if typeof(attr("GW_Item")) == "string" then attr("GW_Item") else ""
	local pickupId = if typeof(attr("GW_Pickup")) == "string" then attr("GW_Pickup") else ""
	mode = if state == "ghost" and phase == "play" then "ghost"
		elseif state == "alive" and (phase == "play" or phase == "countdown") and itemId ~= "" then "item"
		else "none"
	mainButton.Visible, secondButton.Visible, nameRow.Visible = mode ~= "none", mode ~= "none", mode ~= "none"
	pickupName.Visible = mode == "item" and pickupId ~= ""
	if mode == "ghost" then
		local ghostConfig = Config.Ghost or {}
		setCooldown(Ui.secondsLeft("GW_PushReady"), ghostConfig.PushCooldown or 20, "PUSH")
		setName("ghost", "HAUNT THEM!", nil)
		local shakeLeft = Ui.secondsLeft("GW_ShakeReady")
		setSecond(if shakeLeft > 0 then "shakeWait" else "shake", if shakeLeft > 0 then tostring(math.ceil(shakeLeft)) else "SHAKE",
			if shakeLeft > 0 then T.Paper else T.Slime, nil, shakeLeft > 0)
	elseif mode == "item" then
		local def = Ui.item(itemId)
		local level = attr("GW_ItemLevel")
		local total = (def and def.cooldown) or (Config.Items and Config.Items.Cooldown) or 12
		setCooldown(if phase == "play" then Ui.secondsLeft("GW_ItemReady") else math.max(left, 1), total, "USE")
		local levelText = if typeof(level) == "number" and level > 1 then "  LV " .. level else ""
		setName(itemId .. levelText, (if def then def.name else itemId) .. levelText, def and def.rarity)
		local pickup = Ui.item(pickupId)
		if pickupId ~= "" then
			pickupName.Text = if pickup then pickup.name else pickupId
			setSecond("pickup:" .. pickupId, "", T.Paper, if pickup then pickup.rarity else "Common", false)
		else
			setSecond("empty", "", T.Desk, nil, true)
		end
	else
		wasReady = false
	end
end

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed >= 0.1 then
		elapsed = 0
		update()
	end
end)
update()
