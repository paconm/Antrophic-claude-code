--!strict
-- The parts of the old test HUD that are not drawing: pushes and settles from the server are
-- applied to our own character, and two Roblox defaults are switched off (player list, reset).

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer

----------------------------------------------------------------------
-- Movement messages from the server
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
