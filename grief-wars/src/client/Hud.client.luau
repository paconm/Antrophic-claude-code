--!strict
-- The in-round HUD ("Sticker Bomb", docs/UI_STYLE.md). Reads the GW_* player attributes.
--
-- Layout at 667 x 375 (kept clear: bottom-left quarter, bottom-right 110 x 110, screen centre):
--   top-left    lives pips, players left, griefs; team and chaos tags under them
--   top-centre  small round timer; winner banner under it when the round ends
--   bottom-right, above-left of the jump button: the item button (cracked hex, 84 px, a ring
--                of 12 pips is the radial cooldown) with the item name and rarity badge over it
--   right edge, above the jump button: the pickup slot (56 px)
-- A ghost has no items, so the same two buttons become PUSH and SHAKE.
-- Top-right belongs to the kill feed (Feed.client).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local Shapes = require(script.Parent.UiShapes)

local T = Ui.Theme
local Config = Ui.Config
local player = Players.LocalPlayer
local gui = Ui.screenGui("GW_Hud", 10)
local showKeys = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled

local CHAOS_NAMES: { [string]: string } = {
	EveryoneMythic = "EVERYONE MYTHIC", LowGravity = "LOW GRAVITY", BigHeads = "BIG HEADS", OneHitTiles = "ONE-HIT TILES",
}

local function attr(name: string): any
	return player:GetAttribute(name)
end

local function row(position: UDim2, width: number, height: number): Frame
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.Position = position
	frame.Size = UDim2.fromOffset(width, height)
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 6)
	list.Parent = frame
	frame.Parent = gui
	return frame
end

----------------------------------------------------------------------
-- Top-left: lives, players left, griefs
----------------------------------------------------------------------
local topRow = row(UDim2.fromOffset(8, 6), 240, 38)
local maxLives = math.clamp((Config.Round and Config.Round.Lives) or 2, 1, 4)

local livesHolder, livesFace = Ui.sticker({ Parent = topRow, Name = "Lives", Size = UDim2.fromOffset(12 + maxLives * 24, 36), Tilt = -2, LayoutOrder = 1, Stroke = 3, Shadow = 4 })
local lifePips: { Frame } = {}
for i = 1, maxLives do
	lifePips[i] = Ui.hex({ Parent = livesFace, Px = 20, Cracked = false, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8 + (i - 1) * 24, 0.5, 0) })
end
local ghostWord = Ui.label({ Parent = livesFace, Text = "GHOST", TextSize = 14, Color = T.Ink, Stroke = 0, Visible = false })
local setLivesWobble = Ui.wobble(livesHolder, 4, 0.9)
setLivesWobble(false)

local function stat(caption: string, width: number, tilt: number, order: number): (Frame, TextLabel)
	local holder, face = Ui.sticker({ Parent = topRow, Name = caption, Size = UDim2.fromOffset(width, 36), Tilt = tilt, LayoutOrder = order, Stroke = 3, Shadow = 4 })
	Ui.label({ Parent = face, Text = caption, TextSize = 14, Color = T.Ink, Stroke = 0, XAlign = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(7, 0), Size = UDim2.new(1, -38, 1, 0) })
	local value = Ui.label({ Parent = face, Text = "0", TextSize = 22, Color = T.Ink, Stroke = 0,
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0), Size = UDim2.new(0, 30, 1, 0) })
	return holder, value
end
local leftHolder, leftValue = stat("LEFT", 72, 1.5, 2)
local griefHolder, griefValue = stat("GRIEFS", 88, -1.5, 3)

-- Team and chaos tags, one row lower (still above the thumbstick quarter).
local tagRow = row(UDim2.fromOffset(8, 50), 320, 28)
local function tag(order: number, tilt: number): (Frame, TextLabel)
	local holder, face = Ui.sticker({ Parent = tagRow, Size = UDim2.fromOffset(80, 26), Tilt = tilt, LayoutOrder = order, Stroke = 3, Shadow = 3, Visible = false })
	return holder, Ui.label({ Parent = face, TextSize = 14, Color = T.Ink, Stroke = 0 })
end
local teamHolder, teamLabel = tag(1, 1.5)
local chaosHolder, chaosLabel = tag(2, -1.5)

----------------------------------------------------------------------
-- Top-centre: timer and winner banner
----------------------------------------------------------------------
local timerHolder, timerFace = Ui.sticker({ Parent = gui, Name = "Timer", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6),
	Size = UDim2.fromOffset(160, 30), Tilt = 1, Stroke = 3, Shadow = 4 })
local timerLabel = Ui.label({ Parent = timerFace, TextSize = 15, Color = T.Ink, Stroke = 0 })

local bannerHolder, bannerFace = Ui.sticker({ Parent = gui, Name = "WinnerBanner", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 46),
	Size = UDim2.fromOffset(320, 44), Tilt = -2, Color = T.Slime, Mark = true, Visible = false })
local bannerLabel = Ui.label({ Parent = bannerFace, TextSize = 22, Color = T.Ink, Stroke = 0, Size = UDim2.new(1, -40, 1, 0), Position = UDim2.fromOffset(10, 0) })

----------------------------------------------------------------------
-- Bottom-right: item button, pickup slot (or ghost PUSH and SHAKE)
----------------------------------------------------------------------
local function touchButton(name: string, size: number, position: UDim2): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.BackgroundTransparency = 1
	button.AutoButtonColor = false
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = position
	button.Size = UDim2.fromOffset(size, size)
	button.Visible = false
	button.Parent = gui
	return button
end

local function keyHint(parent: Instance, key: string)
	if showKeys then
		local holder, face = Ui.sticker({ Parent = parent, Name = "Key", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, -4, 1, 4),
			Size = UDim2.fromOffset(22, 22), Stroke = 2, Shadow = 0, Corner = UDim.new(1, 0), ZIndex = 6 })
		Ui.label({ Parent = face, Text = key, TextSize = 14, Color = T.Ink, Stroke = 0 })
		holder.Rotation = -6
	end
end

local mainButton = touchButton("ItemButton", 88, UDim2.new(1, -124, 1, -64))
local pips = Shapes.pips(mainButton, 12, 50, 8, T.Ink)
local mainHex = Ui.hex({ Parent = mainButton, Px = 84, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
local setMainWobble = Ui.wobble(mainHex, 3, 2.4)
local mainText = Ui.label({ Parent = mainButton, Text = "USE", TextSize = 20, Color = T.Ink, Stroke = 0, ZIndex = 4 })
keyHint(mainButton, "Q")

local nameRow = row(UDim2.new(1, -168, 1, -168), 200, 20)
nameRow.AnchorPoint = Vector2.new(0.5, 1)
nameRow.Visible = false
(nameRow:FindFirstChildOfClass("UIListLayout") :: UIListLayout).HorizontalAlignment = Enum.HorizontalAlignment.Center
local nameLabel = Ui.label({ Parent = nameRow, TextSize = 14, Size = UDim2.new(0, 0, 1, 0), Auto = "X", LayoutOrder = 2 })
local nameBadge: Instance? = nil

local secondButton = touchButton("PickupSlot", 56, UDim2.new(1, -14, 1, -122))
local _, secondFace = Ui.sticker({ Parent = secondButton, Size = UDim2.fromScale(1, 1), Corner = UDim.new(1, 0), Stroke = 3, Shadow = 4, Tilt = 3 })
local secondText = Ui.label({ Parent = secondFace, Text = "", TextSize = 14, Color = T.Ink, Stroke = 0 })
local secondBadge: Instance? = nil
keyHint(secondButton, "E")
local pickupName = Ui.label({ Parent = gui, Name = "PickupName", TextSize = 14, XAlign = Enum.TextXAlignment.Right, Visible = false,
	AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -192), Size = UDim2.fromOffset(150, 18) })

----------------------------------------------------------------------
-- Using items and ghost actions
----------------------------------------------------------------------
local mode = "none" -- "none" | "item" | "ghost"

local function rootPart(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Phones: aim where the character faces. Simple, and it never fights the camera thumb.
local function facing(): Vector3
	local root = rootPart()
	if root then
		local look = root.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 0.05 then
			return flat.Unit
		end
	end
	return Vector3.new(0, 0, -1)
end

-- Desktop keys: aim at what the mouse points at.
local function mouseAim(): Vector3
	local root = rootPart()
	local ok, hit = pcall(function()
		return player:GetMouse().Hit.Position
	end)
	if root and ok and typeof(hit) == "Vector3" then
		local flat = Vector3.new(hit.X - root.Position.X, 0, hit.Z - root.Position.Z)
		if flat.Magnitude > 1 then
			return flat.Unit
		end
	end
	return facing()
end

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
		Ui.pop(button)
		-- The server flattens and checks the aim; this is only a wish.
		Ui.fire("UseItem", if main then "main" else "pickup", if useMouse then mouseAim() else facing())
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
local wasReady = false

local function setCooldown(left: number, total: number, readyText: string): boolean
	local ready = left <= 0
	local lit = if ready then #pips else math.floor(math.clamp(1 - left / math.max(total, 0.1), 0, 1) * #pips)
	if lit ~= litPips then
		litPips = lit
		for i, pip in pips do
			pip.BackgroundColor3 = if i <= lit then T.Slime else T.Desk
		end
	end
	Ui.setShapeColor(mainHex, if ready then T.Slime else T.Desk)
	mainText.Text = if ready then readyText else tostring(math.ceil(left))
	mainText.TextColor3 = if ready then T.Ink else T.Paper
	mainText.TextSize = if ready then 20 else 30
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

	-- Timer
	local text, urgent = "", false
	if state == "lobby" and phase == "intermission" then
		text = "NEXT ROUND " .. left
	elseif state == "lobby" then
		text = "NEXT ROUND SOON"
	elseif phase == "countdown" then
		text = "GET READY " .. left
	elseif phase == "play" then
		text = if left > 0 then "GOO RISES IN " .. left else "THE GOO IS RISING!"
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
		leftValue.Text = tostring(attr("GW_Alive") or 0)
		griefValue.Text = tostring(attr("GW_Griefs") or 0)
	end

	local team, chaos = attr("GW_Team"), attr("GW_Chaos")
	teamHolder.Visible = inRound and typeof(team) == "number" and team > 0
	teamLabel.Text = "TEAM " .. tostring(team)
	local chaosOn = typeof(chaos) == "string" and chaos ~= ""
	chaosHolder.Visible = chaosOn and inRound -- in the lobby this strip belongs to the menu buttons
	if chaosOn then
		chaosLabel.Text = "CHAOS: " .. (CHAOS_NAMES[chaos] or string.upper(chaos))
		chaosHolder.Size = UDim2.fromOffset(Ui.textSize(chaosLabel.Text, 14, T.Display, 300).X + 18, 26)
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
		setName("ghost", "GHOST PUSH", nil)
		local shakeLeft = Ui.secondsLeft("GW_ShakeReady")
		setSecond(if shakeLeft > 0 then "shakeWait" else "shake", if shakeLeft > 0 then tostring(math.ceil(shakeLeft)) else "SHAKE",
			if shakeLeft > 0 then T.Paper else T.Slime, nil, false)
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

----------------------------------------------------------------------
-- Movement messages from the server (unchanged from the test HUD)
----------------------------------------------------------------------
-- Pushes from the server are applied to our own character here.
Ui.onRemote("Knock", function(velocity)
	if typeof(velocity) ~= "Vector3" or velocity.Magnitude > 200 then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") then
		-- Leave the ground first, or ground friction eats the push.
		if humanoid then
			humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		end
		root.AssemblyLinearVelocity += velocity
	end
end)

-- After the server moves us (respawn, round start), stop any falling speed.
Ui.onRemote("Settle", function()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.AssemblyLinearVelocity = Vector3.zero
	end
end)

task.spawn(function()
	-- The kill feed owns the top-right corner; Roblox's player list would sit on top of it
	-- on desktop. The round-end card shows the board instead. (Owner can veto: see report.)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	end)
	-- Resetting would be a free way to dodge; switch the menu's reset button off.
	for _ = 1, 20 do
		local ok = pcall(function()
			StarterGui:SetCore("ResetButtonCallback", false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)
