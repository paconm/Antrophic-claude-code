--!strict
-- The server creates the remotes; clients wait for them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	-- client -> server
	"GhostAction", -- "Push" or "Shake"
	"UseItem", -- slot ("main" | "pickup"), aim (Vector3). The server checks everything.
	"PickItem", -- spin choice: { kind = "card", index } or { kind = "owned", id }
	-- server -> client
	"Knock", -- a velocity to add to that player's own character
	"Settle", -- you were just moved, stop your falling speed
	"Feed", -- kill feed: { line, killer, victim, cause, multi }
	"Fx", -- an effect to draw: name, data
	"Spin", -- spin result: { rarity, odds, cards, kept, pickTime, owned }
	"RoundEnd", -- { winner, you = { points, griefs, coins, awards }, board }
	"Profile", -- the player's saved data, trimmed for the screen
	"Toast", -- a short message
}

local Remotes = {}

local folder: Instance
if RunService:IsServer() then
	folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in NAMES do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	-- One request channel for menus: Request:InvokeServer(action, args) -> ok, data
	local request = Instance.new("RemoteFunction")
	request.Name = "Request"
	request.Parent = folder
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Remotes")
end

function Remotes.get(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

function Remotes.request(): RemoteFunction
	return folder:WaitForChild("Request") :: RemoteFunction
end

return Remotes
