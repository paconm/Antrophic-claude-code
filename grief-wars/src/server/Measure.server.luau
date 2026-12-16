--!strict
-- Developer tool for the Phase 1 done-check. Off unless the Workspace has the attribute
-- GW_Measure = true. It runs a server-owned test rig along a strip and prints the real
-- walk speed, jump height and jump distance, to replace the calculated values in
-- docs/CORE_NUMBERS.md. It also leaves a rig standing in the lobby as a ruler.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.Config)

if workspace:GetAttribute("GW_Measure") ~= true then
	return
end

local ok, rig = pcall(function()
	return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
end)
if not ok or not rig then
	warn("GRIEF WARS measure: no avatar rig available:", rig)
	return
end

local ruler = rig:Clone()
ruler.Name = "Ruler"
ruler:PivotTo(CFrame.new(150, 219, 10))
for _, item in ruler:GetDescendants() do
	if item:IsA("BasePart") then
		item.Anchored = true
	end
end
ruler.Parent = workspace

local strip = Instance.new("Part")
strip.Name = "MeasureStrip"
strip.Anchored = true
strip.Size = Vector3.new(12, 1, 200)
strip.Position = Vector3.new(-200, 300, 0)
strip.Parent = workspace

rig.Name = "MeasureRig"
rig.Parent = workspace
rig:PivotTo(CFrame.new(-200, 304, -90))
local root = rig:WaitForChild("HumanoidRootPart") :: BasePart
local humanoid = rig:WaitForChild("Humanoid") :: Humanoid
root:SetNetworkOwner(nil)
humanoid.WalkSpeed = Config.Movement.WalkSpeed
humanoid.UseJumpPower = false
humanoid.JumpHeight = Config.Movement.JumpHeight
task.wait(2)

local groundY = root.Position.Y
humanoid:MoveTo(Vector3.new(-200, 301, 95))
task.wait(2) -- reach full speed
local startZ, startTime = root.Position.Z, os.clock()
task.wait(2)
local speed = (root.Position.Z - startZ) / (os.clock() - startTime)

humanoid.Jump = true
local takeOffZ = root.Position.Z
local peak = groundY
local airborne = false
local landedZ = takeOffZ
local done = false
local connection
connection = RunService.Heartbeat:Connect(function()
	peak = math.max(peak, root.Position.Y)
	if root.Position.Y > groundY + 0.3 then
		airborne = true
	elseif airborne then
		landedZ = root.Position.Z
		done = true
		connection:Disconnect()
	end
end)
local waited = 0
while not done and waited < 5 do
	waited += task.wait(0.1)
end
connection:Disconnect()

print(string.format(
	"GRIEF WARS measure: walk speed %.2f studs/s, jump height %.2f studs, jump distance %.2f studs (centre to centre)",
	speed, peak - groundY, landedZ - takeOffZ
))
print("Compare with docs/CORE_NUMBERS.md: 16, 7.2 and 8.7. Trench limits: one row 9.2 at its widest, two rows 12.2 at their narrowest.")
