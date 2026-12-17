--!strict
-- HudKit: the two things the HUD has to ask the world: where Roblox's jump button really is
-- (so the action buttons sit around it on any phone or tablet), and where an item is aimed.
--
--   HudKit.jumpBox(screenGui) -> left?, top?   design pixels from the gui's bottom-right corner
--   HudKit.facing() -> Vector3                 touch and gamepad aim: where the character looks
--   HudKit.mouseAim() -> Vector3               keyboard aim: what the mouse points at

local Players = game:GetService("Players")

local Ui = require(script.Parent.Ui)

local Input = Ui.Input
local player = Players.LocalPlayer
local HudKit = {}

-- Where Roblox's jump button really is, in design pixels from our bottom-right corner
-- (left edge, top edge). nil when it is not on screen (keyboard, gamepad).
local JUMP_PHONE = { left = 112, top = 106 } -- used until the TouchGui exists
function HudKit.jumpBox(screen: ScreenGui): (number?, number?)
	if Input.kind() ~= "touch" then
		return nil, nil
	end
	local found: GuiObject? = nil
	pcall(function()
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		local touchGui = playerGui and playerGui:FindFirstChild("TouchGui")
		local frame = touchGui and touchGui:FindFirstChild("TouchControlFrame")
		local jump = frame and frame:FindFirstChild("JumpButton")
		if jump and jump:IsA("GuiObject") and jump.AbsoluteSize.X > 0 then
			found = jump
		end
	end)
	if found then
		local corner = screen.AbsolutePosition + screen.AbsoluteSize
		local scale = math.max(Ui.scale(), 0.1)
		local left, top = (corner.X - found.AbsolutePosition.X) / scale, (corner.Y - found.AbsolutePosition.Y) / scale
		if left > 40 and left < 300 and top > 40 and top < 320 then
			return left, top
		end
	end
	return JUMP_PHONE.left, JUMP_PHONE.top
end

local function rootPart(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Phones and gamepads: aim where the character faces. Simple, and it never fights the camera thumb.
function HudKit.facing(): Vector3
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
function HudKit.mouseAim(): Vector3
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
	return HudKit.facing()
end

return HudKit
