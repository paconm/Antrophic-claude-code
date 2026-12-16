--!strict
-- Server entry: lobby, the round loop, starter rounds for new players, ghost requests.

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Match = require(script.Parent.Match)

local ARENA_ORIGIN = Vector3.new(0, 200, 0)
local LOBBY_POSITION = Vector3.new(140, 215, 0)
-- Starter arenas stay close to the lobby so they are quick to load on a phone.
local STARTER_ORIGIN = Vector3.new(140, 200, 160)
local STARTER_SPACING = 90

local currentMatch: Match.Match? = nil
local matchOf: { [Player]: Match.Match } = {}
local inStarter: { [Player]: boolean } = {}
local starterDone: { [Player]: boolean } = {}
local starterSlots: { [number]: boolean } = {}
local lastRequest: { [Player]: number } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

----------------------------------------------------------------------
-- World setup
----------------------------------------------------------------------

PhysicsService:RegisterCollisionGroup("GW_Alive")
PhysicsService:RegisterCollisionGroup("GW_Ghost")
PhysicsService:CollisionGroupSetCollidable("GW_Alive", "GW_Ghost", false)
PhysicsService:CollisionGroupSetCollidable("GW_Ghost", "GW_Ghost", false)

Players.RespawnTime = 1

local lobbySpawn: SpawnLocation

local function buildLobby()
	local folder = Instance.new("Folder")
	folder.Name = "Lobby"
	local floor = Instance.new("Part")
	floor.Name = "LobbyFloor"
	floor.Anchored = true
	floor.Size = Vector3.new(48, 2, 48)
	floor.Position = LOBBY_POSITION
	floor.Color = Config.Colors.Lobby
	floor.Material = Enum.Material.SmoothPlastic
	floor.Parent = folder
	for _, offset in { Vector3.new(24.5, 7, 0), Vector3.new(-24.5, 7, 0), Vector3.new(0, 7, 24.5), Vector3.new(0, 7, -24.5) } do
		local rail = Instance.new("Part")
		rail.Name = "Rail"
		rail.Anchored = true
		rail.Transparency = 0.6
		rail.Size = if offset.X ~= 0 then Vector3.new(1, 12, 50) else Vector3.new(50, 12, 1)
		rail.Position = LOBBY_POSITION + offset
		rail.Color = Config.Colors.Lobby
		rail.Parent = folder
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = LOBBY_POSITION + Vector3.new(0, 1.5, 0)
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Parent = folder
	lobbySpawn = spawn
	folder.Parent = workspace
end
buildLobby()

----------------------------------------------------------------------
-- Players
----------------------------------------------------------------------

-- Until saved data exists (Phase 5) every player counts as new once per server.
local function isNewPlayer(player: Player): boolean
	return not starterDone[player]
end

local function setLobbyHud(player: Player, phase: string, ends: number)
	player:SetAttribute("GW_Phase", phase)
	player:SetAttribute("GW_PhaseEnds", ends)
	player:SetAttribute("GW_State", "lobby")
	player:SetAttribute("GW_Banner", "")
end

local function tryJoinRunning(player: Player)
	local match = currentMatch
	if match and match:canJoin() and player.Parent then
		matchOf[player] = match
		match:addHuman(player)
	end
end

local function runStarter(player: Player)
	inStarter[player] = true
	local slot = 1
	while starterSlots[slot] do
		slot += 1
	end
	starterSlots[slot] = true
	local match = Match.new({
		origin = STARTER_ORIGIN + Vector3.new(0, 0, (slot - 1) * STARTER_SPACING),
		rings = Config.Starter.Rings,
		layers = Config.Starter.Layers,
		humans = { player },
		botCount = Config.Starter.Bots,
		isStarter = true,
		hazardStartAfter = Config.Starter.HazardStartAfter,
	})
	matchOf[player] = match
	local ok, problem = pcall(function()
		match:run()
	end)
	if not ok then
		warn("GRIEF WARS: starter round failed:", problem)
		match:finish()
	end
	starterSlots[slot] = nil
	if matchOf[player] == match then
		matchOf[player] = nil
	end
	inStarter[player] = nil
	if player.Parent then
		starterDone[player] = true
		setLobbyHud(player, "waiting", 0)
		task.wait(1.5) -- the fresh lobby character loads first, so the player is moved only once
		tryJoinRunning(player)
	end
end

local function onPlayerAdded(player: Player)
	-- Templates often ship with their own spawn; always use the lobby's.
	player.RespawnLocation = lobbySpawn
	setLobbyHud(player, "waiting", 0)
	if isNewPlayer(player) then
		task.spawn(runStarter, player)
	else
		tryJoinRunning(player)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	local match = matchOf[player]
	if match then
		match:removePlayer(player)
	end
	matchOf[player] = nil
	inStarter[player] = nil
	starterDone[player] = nil
	lastRequest[player] = nil
end)

-- Ghost requests: the only thing a client may ask for in this phase.
Remotes.get("GhostAction").OnServerEvent:Connect(function(player, action)
	if action ~= "Push" and action ~= "Shake" then
		return
	end
	local t = os.clock()
	if t - (lastRequest[player] or 0) < 0.2 then
		return
	end
	lastRequest[player] = t
	local match = matchOf[player]
	if match then
		match:ghostAction(player, action :: string)
	end
end)

----------------------------------------------------------------------
-- Main round loop
----------------------------------------------------------------------

local function waitingPlayers(): { Player }
	local list = {}
	for _, player in Players:GetPlayers() do
		if not inStarter[player] then
			table.insert(list, player)
		end
	end
	return list
end

local function sizeFor(participants: number): (number, number)
	for _, row in Config.ArenaSizes do
		if participants <= row.maxParticipants then
			return row.rings, row.layers
		end
	end
	local last = Config.ArenaSizes[#Config.ArenaSizes]
	return last.rings, last.layers
end

while true do
	while #waitingPlayers() == 0 do
		task.wait(1)
	end

	local ends = now() + Config.Round.Intermission
	while now() < ends do
		for _, player in waitingPlayers() do
			setLobbyHud(player, "intermission", ends)
		end
		task.wait(0.5)
	end

	local humans = waitingPlayers()
	if #humans > 0 then
		local participants = math.min(Config.Bots.FillTo(#humans), Config.Round.MaxPlayers)
		local rings, layers = sizeFor(participants)
		local built, match = pcall(Match.new, {
			origin = ARENA_ORIGIN,
			rings = rings,
			layers = layers,
			humans = humans,
			botCount = participants - #humans,
			isStarter = false,
			hazardStartAfter = Config.Hazard.StartAfter,
		})
		if not built then
			warn("GRIEF WARS: could not build the arena:", match)
			task.wait(5)
			continue
		end
		currentMatch = match
		for _, player in humans do
			matchOf[player] = match
		end
		local ok, problem = pcall(function()
			match:run()
		end)
		if not ok then
			warn("GRIEF WARS: round failed:", problem)
			match:finish()
		end
		currentMatch = nil
		for player, playerMatch in matchOf do
			if playerMatch == match then
				matchOf[player] = nil
			end
		end
	end
end
