--!strict
-- Client side of debuffs, driven by the GW_D_* player attributes (server time each one ends).
-- The server already enforces stun, slow and freeze. This script applies:
--   invert  flips the move direction
--   walk    walks along GW_WalkDir (the jump button still belongs to the player: that is the counter)
--   blind   a silly bright overlay with a clear window over the player's own feet (never black)
-- and shows a small tag with the time left for every active debuff.
--
-- Movement: the default control script calls `controls.moveFunction(player, direction, false)`
-- once per frame. We wrap that function (in pcall; it is not a documented API). If that fails,
-- a RenderStep bound right after input calls Humanoid:Move itself.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)

local T = Ui.Theme
local player = Players.LocalPlayer

local function left(kind: string): number
	return Ui.secondsLeft("GW_D_" .. kind)
end

local function walkDirection(): Vector3?
	if left("walk") <= 0 then
		return nil
	end
	local dir = player:GetAttribute("GW_WalkDir")
	if typeof(dir) == "Vector3" then
		local flat = Vector3.new(dir.X, 0, dir.Z)
		if flat.Magnitude > 0.05 then
			return flat.Unit
		end
	end
	return nil
end

----------------------------------------------------------------------
-- Movement
----------------------------------------------------------------------
local controls: any = nil
local hooked = false

task.spawn(function()
	local ok, result = pcall(function()
		local scripts = player:WaitForChild("PlayerScripts", 10)
		local module = scripts and scripts:WaitForChild("PlayerModule", 10)
		return (require :: any)(module):GetControls()
	end)
	if not ok or typeof(result) ~= "table" then
		warn("GRIEF WARS: no PlayerModule controls; inverted controls use the fallback")
		return
	end
	controls = result
	local original = controls.moveFunction
	if typeof(original) == "function" then
		controls.moveFunction = function(who: any, direction: Vector3, relative: boolean?)
			local walk = walkDirection()
			if walk then
				return original(who, walk, false)
			end
			if left("invert") > 0 and typeof(direction) == "Vector3" then
				direction = -direction
			end
			return original(who, direction, relative)
		end
		hooked = true
	end
end)

local function humanoid(): Humanoid?
	local character = player.Character
	local found = character and character:FindFirstChildOfClass("Humanoid")
	return if found and found.Health > 0 then found else nil
end

-- Runs after the control script's own step, so our Move is the one that counts this frame.
local function fallbackStep()
	local walk = walkDirection()
	local inverted = not hooked and left("invert") > 0
	if not walk and not inverted then
		return
	end
	local hum = humanoid()
	if not hum then
		return
	end
	if walk then
		hum:Move(walk, false)
		return
	end
	local camera = workspace.CurrentCamera
	local move: Vector3? = nil
	if controls and camera then
		local ok, vector = pcall(function()
			return controls:GetMoveVector()
		end)
		if ok and typeof(vector) == "Vector3" then
			local look, right = camera.CFrame.LookVector, camera.CFrame.RightVector
			local forward = Vector3.new(look.X, 0, look.Z)
			local side = Vector3.new(right.X, 0, right.Z)
			if forward.Magnitude > 0.01 and side.Magnitude > 0.01 then
				move = side.Unit * vector.X + forward.Unit * -vector.Z
			end
		end
	end
	if move then
		hum:Move(-move, false)
	end
	-- Without the control module there is no clean way to read the wish; then invert does nothing.
end
pcall(function()
	RunService:BindToRenderStep("GW_Debuffs", Enum.RenderPriority.Input.Value + 1, fallbackStep)
end)

----------------------------------------------------------------------
-- Blind: the "Screen Off" sticker wall
----------------------------------------------------------------------
local blindGui = Ui.screenGui("GW_Blind", Ui.Layers.Blind, true) -- under the HUD, so the buttons stay visible
local wall = Instance.new("Frame")
wall.Name = "StickerWall"
wall.BackgroundTransparency = 1
wall.Size = UDim2.fromScale(1, 1)
wall.Visible = false
wall.Parent = blindGui

-- Four cream blocks around a window. The window sits over the character (the default camera
-- keeps it at the middle of the screen, feet a little below), so the player can see their own
-- feet and the tile under them.
local WINDOW = { x0 = 0.36, x1 = 0.64, y0 = 0.40, y1 = 0.86 }
local function cover(x: number, y: number, w: number, h: number)
	local block = Instance.new("Frame")
	block.BackgroundColor3 = T.Paper
	block.BorderSizePixel = 0
	block.Position = UDim2.fromScale(x, y)
	block.Size = UDim2.new(w, 2, h, 2) -- 2 px overlap hides seams
	block.Parent = wall
end
cover(-0.5, -0.5, 2, 0.5 + WINDOW.y0)
cover(-0.5, WINDOW.y0, 0.5 + WINDOW.x0, 1.5)
cover(WINDOW.x1, WINDOW.y0, 1, 1.5)
cover(WINDOW.x0, WINDOW.y1, WINDOW.x1 - WINDOW.x0, 1)

local windowFrame = Instance.new("Frame")
windowFrame.BackgroundTransparency = 1
windowFrame.Position = UDim2.fromScale(WINDOW.x0, WINDOW.y0)
windowFrame.Size = UDim2.fromScale(WINDOW.x1 - WINDOW.x0, WINDOW.y1 - WINDOW.y0)
windowFrame.Parent = wall
Ui.stroke(windowFrame, 5)

local blindTitle = Ui.label({ Parent = wall, Text = "WHO TURNED OFF THE SCREEN?", TextSize = T.Text.Hero, Color = T.Ink, Stroke = 0,
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44), Size = UDim2.fromOffset(460, 34), Tilt = -2 })
local feetHolder, feetFace = Ui.sticker({ Parent = wall, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, WINDOW.y0, -8),
	Size = UDim2.fromOffset(170, 30), Color = T.Slime, Tilt = 2, Stroke = T.Stroke.Mid, Shadow = T.Shadow.Mid })
local feetLabel = Ui.label({ Parent = feetFace, Text = "FEET CAM", TextSize = T.Text.Button, Color = T.Ink, Stroke = 0 })

-- Giant googly eyes that peek at the window.
local pupils: { Frame } = {}
local function googlyEye(x: number, y: number, size: number, tilt: number)
	local holder, face = Ui.sticker({ Parent = wall, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y),
		Size = UDim2.fromOffset(size, size), Color = T.White, Corner = T.Pill, Tilt = tilt })
	local pupil = Instance.new("Frame")
	pupil.AnchorPoint = Vector2.new(0.5, 0.5)
	pupil.Position = UDim2.fromScale(0.5, 0.6)
	pupil.Size = UDim2.fromScale(0.46, 0.46)
	pupil.BackgroundColor3 = T.Ink
	pupil.BorderSizePixel = 0
	local round = Instance.new("UICorner")
	round.CornerRadius = T.Pill
	round.Parent = pupil
	pupil.Parent = face
	table.insert(pupils, pupil)
	return holder
end
local wallStickers: { GuiObject } = {
	googlyEye(0.11, 0.56, 92, -4), googlyEye(0.25, 0.60, 76, 5),
	googlyEye(0.75, 0.60, 76, -5), googlyEye(0.89, 0.56, 92, 4),
	feetHolder,
}
for i, spot in { { 0.07, 0.86, 20 }, { 0.30, 0.90, -14 }, { 0.70, 0.90, 12 }, { 0.93, 0.86, -22 }, { 0.20, 0.30, 16 }, { 0.80, 0.30, -10 } } do
	local hex = Ui.hex({ Parent = wall, Px = 44, Color = if i % 2 == 0 then T.Slime else T.Alert, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(spot[1], spot[2]), Tilt = spot[3] })
	table.insert(wallStickers, hex)
end

local blindShown = false
local function setBlind(seconds: number)
	local on = seconds > 0
	if on then
		feetLabel.Text = "FEET CAM  " .. tostring(math.ceil(seconds))
	end
	if on == blindShown then
		return
	end
	blindShown = on
	wall.Visible = on
	if on then
		Sfx.vary("blind")
		for i, sticker in wallStickers do
			Ui.pop(sticker, (i - 1) * 0.03)
		end
	end
end

----------------------------------------------------------------------
-- Tags: what hit you and for how long (top-centre, under the timer)
----------------------------------------------------------------------
local tagGui = Ui.screenGui("GW_DebuffTags", Ui.Layers.DebuffTags)
local tagRow = Instance.new("Frame")
tagRow.BackgroundTransparency = 1
tagRow.AnchorPoint = Vector2.new(0.5, 0)
tagRow.Position = UDim2.new(0.5, 0, 0, 48)
tagRow.Size = UDim2.fromOffset(420, 30)
local tagList = Instance.new("UIListLayout")
tagList.FillDirection = Enum.FillDirection.Horizontal
tagList.HorizontalAlignment = Enum.HorizontalAlignment.Center
tagList.SortOrder = Enum.SortOrder.LayoutOrder
tagList.Padding = UDim.new(0, T.Gap)
tagList.Parent = tagRow
tagRow.Parent = tagGui

local KINDS = {
	{ kind = "freeze", text = "FROZEN" }, { kind = "stun", text = "STUNNED" }, { kind = "invert", text = "FLIPPED" },
	{ kind = "walk", text = "MIND CONTROL" }, { kind = "blind", text = "CAN'T SEE" }, { kind = "slow", text = "SLOWED" },
}
local tags: { [string]: { holder: Frame, label: TextLabel, shown: boolean } } = {}
for i, entry in KINDS do
	local width = Ui.textSize(entry.text .. " 0.0", T.Text.Small, T.Display, 300).X + 22
	-- Alert colour: this is "you were hit".
	local holder, face = Ui.sticker({ Parent = tagRow, Name = entry.kind, Size = UDim2.fromOffset(width, 28), Color = T.Alert,
		Tilt = if i % 2 == 0 then 2 else -2, LayoutOrder = i, Stroke = T.Stroke.Mid, Shadow = T.Shadow.Small, Visible = false })
	tags[entry.kind] = { holder = holder, label = Ui.label({ Parent = face, TextSize = T.Text.Small, Color = T.Paper, Stroke = 0 }), shown = false }
end

RunService.Heartbeat:Connect(function()
	local inRound = player:GetAttribute("GW_State") == "alive"
	for _, entry in KINDS do
		local seconds = if inRound then left(entry.kind) else 0
		local tagInfo = tags[entry.kind]
		local on = seconds > 0
		if on then
			tagInfo.label.Text = string.format("%s %.1f", entry.text, seconds)
		end
		if on ~= tagInfo.shown then
			tagInfo.shown = on
			tagInfo.holder.Visible = on
			if on then
				Ui.pop(tagInfo.holder)
				Sfx.vary("debuff_on")
				if entry.kind ~= "blind" then -- blind has its own cue, played as the wall lands
					task.delay(0.12, Sfx.play, "debuff_" .. entry.kind)
				end
			end
		end
	end
	setBlind(if inRound then left("blind") else 0)
	if blindShown and not Ui.reduced() then
		local t = os.clock()
		for i, pupil in pupils do
			-- Pupils roll around and keep drifting toward the window in the middle.
			local toward = if i <= 2 then 0.12 else -0.12
			pupil.Position = UDim2.fromScale(0.5 + toward + math.sin(t * 3 + i) * 0.12, 0.58 + math.cos(t * 2.3 + i * 2) * 0.12)
		end
		blindTitle.Rotation = -2 + math.sin(t * 2) * 1.5
	end
end)
