--!strict
-- Grey test HUD for Phases 1 to 6. Plain text only; the designed HUD comes in Phase 7.
-- Keeps the screen centre, the thumbstick (bottom-left) and the jump button (bottom-right corner) clear.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "GriefWarsTestHud"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function label(anchor: Vector2, position: UDim2, size: UDim2, textSize: number): TextLabel
	local item = Instance.new("TextLabel")
	item.AnchorPoint = anchor
	item.Position = position
	item.Size = size
	item.BackgroundColor3 = Color3.fromRGB(30, 30, 34)
	item.BackgroundTransparency = 0.35
	item.BorderSizePixel = 0
	item.TextColor3 = Color3.new(1, 1, 1)
	item.Font = Enum.Font.SourceSansBold
	item.TextSize = textSize
	item.Text = ""
	item.Parent = gui
	return item
end

local phaseLabel = label(Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 4), UDim2.fromOffset(250, 26), 18)
-- Top-left: the top-right corner is taken by Roblox's player list on desktop.
local livesLabel = label(Vector2.new(0, 0), UDim2.new(0, 8, 0, 4), UDim2.fromOffset(110, 26), 18)
local aliveLabel = label(Vector2.new(0, 0), UDim2.new(0, 8, 0, 34), UDim2.fromOffset(110, 26), 18)

local function ghostButton(text: string, offsetX: number): TextButton
	local button = Instance.new("TextButton")
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = UDim2.new(1, offsetX, 1, -150)
	button.Size = UDim2.fromOffset(68, 68)
	button.BackgroundColor3 = Color3.fromRGB(60, 60, 68)
	button.BorderSizePixel = 0
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.SourceSansBold
	button.TextSize = 16
	button.TextWrapped = true
	button.Text = text
	button.Visible = false
	button.Parent = gui
	return button
end

local pushButton = ghostButton("PUSH", -16)
local shakeButton = ghostButton("SHAKE", -92)
local ghostAction = Remotes.get("GhostAction")
pushButton.Activated:Connect(function()
	ghostAction:FireServer("Push")
end)
shakeButton.Activated:Connect(function()
	ghostAction:FireServer("Shake")
end)

local function secondsUntil(attribute: string): number
	local value = player:GetAttribute(attribute)
	if typeof(value) ~= "number" then
		return 0
	end
	return math.max(0, math.ceil(value - workspace:GetServerTimeNow()))
end

RunService.Heartbeat:Connect(function()
	local phase = player:GetAttribute("GW_Phase")
	local state = player:GetAttribute("GW_State")
	local banner = player:GetAttribute("GW_Banner")
	local left = secondsUntil("GW_PhaseEnds")
	local inRound = state == "alive" or state == "ghost"

	if typeof(banner) == "string" and banner ~= "" then
		phaseLabel.Text = banner
	elseif state == "lobby" and phase == "intermission" then
		phaseLabel.Text = "Next round in " .. left
	elseif state == "lobby" then
		phaseLabel.Text = "Waiting for the next round"
	elseif phase == "countdown" then
		phaseLabel.Text = "Get ready: " .. left
	elseif phase == "play" then
		phaseLabel.Text = if left > 0 then "Goo rises in " .. left else "The goo is rising!"
	else
		phaseLabel.Text = ""
	end

	livesLabel.Visible = inRound
	aliveLabel.Visible = inRound
	if inRound then
		livesLabel.Text = if state == "ghost" then "GHOST" else "Lives: " .. tostring(player:GetAttribute("GW_Lives") or 0)
		aliveLabel.Text = "Left: " .. tostring(player:GetAttribute("GW_Alive") or 0)
	end

	local ghost = state == "ghost" and phase == "play"
	pushButton.Visible = ghost
	shakeButton.Visible = ghost
	if ghost then
		local pushLeft = secondsUntil("GW_PushReady")
		local shakeLeft = secondsUntil("GW_ShakeReady")
		pushButton.Text = if pushLeft > 0 then tostring(pushLeft) else "PUSH"
		shakeButton.Text = if shakeLeft > 0 then tostring(shakeLeft) else "SHAKE"
	end
end)

-- Pushes from the server are applied to our own character here.
Remotes.get("Knock").OnClientEvent:Connect(function(velocity)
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
Remotes.get("Settle").OnClientEvent:Connect(function()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.AssemblyLinearVelocity = Vector3.zero
	end
end)

-- Resetting would be a free way to dodge; switch the menu's reset button off.
task.spawn(function()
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
