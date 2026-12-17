--!strict
-- FxBudget: how much effect this device gets. Three inputs: the player's "reduced effects"
-- setting, Roblox's saved graphics level (when readable) and the measured frame rate.
--
--   Budget.quality() -> 0 reduced effects | 1 low (graphics level 1-3, or under 40 fps for 3 s) | 2 normal
--   Budget.amount(count, small?) -> how many particles or debris bits to draw at this quality
--   Budget.lod(position) -> 2 full | 1 core and ring only (over 80 studs) | 0 nothing (over 120 studs)
--   Budget.myRoot(), Budget.character(name), Budget.isMe(name)   who and where

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Ui)

local Budget = {}
local player = Players.LocalPlayer
----------------------------------------------------------------------
-- Quality: the player's setting, Roblox's saved graphics level, and the measured frame rate
----------------------------------------------------------------------
local savedLevel = 0 -- 0 = automatic
pcall(function()
	local settings = (UserSettings :: any)():GetService("UserGameSettings")
	savedLevel = settings.SavedQualityLevel.Value
	settings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(function()
		savedLevel = settings.SavedQualityLevel.Value
	end)
end)
local slowFrames = false
local smoothed = 1 / 60
local slowFor, fastFor = 0, 0

function Budget.quality(): number
	if Ui.reduced() then
		return 0
	end
	return if slowFrames or (savedLevel >= 1 and savedLevel <= 3) then 1 else 2
end

-- How many of `count` particles or debris bits to draw. Small bits vanish with reduced effects.
function Budget.amount(count: number, small: boolean?): number
	local quality = Budget.quality()
	if quality == 0 then
		return if small then 0 else math.ceil(count / 2)
	end
	return if quality == 1 then math.ceil(count * 0.6) else count
end

local function eye(): Vector3
	local camera = workspace.CurrentCamera
	return if camera then camera.CFrame.Position else Vector3.zero
end

function Budget.lod(position: Vector3): number
	local distance = (position - eye()).Magnitude
	return if distance > 120 then 0 elseif distance > 80 then 1 else 2
end

function Budget.myRoot(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- The character of a participant by the name the server uses (display name, or a bot's name).
function Budget.character(name: any): Model?
	if typeof(name) ~= "string" then
		return nil
	end
	for _, other in Players:GetPlayers() do
		if other.DisplayName == name or other.Name == name then
			return other.Character
		end
	end
	-- Bots live in their arena's folder, and more than one arena can exist (a starter round next
	-- to the main round), so look in every folder named "Arena".
	for _, arena in workspace:GetChildren() do
		if arena.Name == "Arena" then
			local bot = arena:FindFirstChild(name)
			if bot and bot:IsA("Model") then
				return bot
			end
		end
	end
	return nil
end

function Budget.isMe(name: any): boolean
	return name == player.DisplayName or name == player.Name
end

RunService.Heartbeat:Connect(function(dt)
	-- One step down when the phone cannot keep up, back up when it clearly can.
	smoothed += (dt - smoothed) * 0.05
	if smoothed > 1 / 40 then
		slowFor, fastFor = slowFor + dt, 0
	elseif smoothed < 1 / 55 then
		slowFor, fastFor = 0, fastFor + dt
	end
	if slowFor > 3 then
		slowFrames = true
	elseif fastFor > 10 then
		slowFrames = false
	end
end)

return Budget
