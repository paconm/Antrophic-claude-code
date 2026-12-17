--!strict
-- Server entry: lobby, saved data, the round loop, starter rounds for new players,
-- spins, modes, chaos rounds and the requests clients may send.

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Actions = require(script.Parent.Actions)
local Data = require(script.Parent.Data)
local Match = require(script.Parent.Match)
local Progress = require(script.Parent.Progress)
local Spin = require(script.Parent.Spin)

local ARENA_ORIGIN = Vector3.new(0, 200, 0)
local LOBBY_POSITION = Vector3.new(140, 215, 0)
-- Starter arenas stay close to the lobby so they are quick to load on a phone.
local STARTER_ORIGIN = Vector3.new(140, 200, 160)
local STARTER_SPACING = 90

local IS_PRIVATE = game.PrivateServerId ~= "" and game.PrivateServerOwnerId ~= 0

local currentMatch: Match.Match? = nil
local matchOf: { [Player]: Match.Match } = {}
local inStarter: { [Player]: boolean } = {}
local starterSlots: { [number]: boolean } = {}
local lastRequest: { [Player]: number } = {}
local roundNumber = 0
local serverMode = Config.Modes.Default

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
local normalGravity = workspace.Gravity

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
-- Services. Optional modules (garden, daily systems, store) start if they are present.
----------------------------------------------------------------------

Actions.start()
Data.start()
Spin.start()
Progress.start()
for _, name in { "Store", "Daily", "Garden" } do
	local module = script.Parent:FindFirstChild(name)
	if module and module:IsA("ModuleScript") then
		local ok, problem = pcall(function()
			local service = (require :: any)(module)
			service.start()
		end)
		if not ok then
			warn("GRIEF WARS: could not start " .. name .. ":", problem)
		end
	end
end

----------------------------------------------------------------------
-- Players
----------------------------------------------------------------------

local function setLobbyHud(player: Player, phase: string, ends: number)
	player:SetAttribute("GW_Phase", phase)
	player:SetAttribute("GW_PhaseEnds", ends)
	player:SetAttribute("GW_State", "lobby")
	player:SetAttribute("GW_Banner", "")
end

local function context(starter: boolean, chaos: string?): Progress.Context
	return { private = IS_PRIVATE, chaos = chaos ~= nil, starter = starter }
end

local function tryJoinRunning(player: Player): boolean
	local match = currentMatch
	if match and match:canJoin() and player.Parent and player:GetAttribute("GW_SitOut") ~= true then
		matchOf[player] = match
		match:addHuman(player)
		return true
	end
	return false
end

-- A player's very first join: a quick spin, then a short round against bots.
local function runStarter(player: Player)
	inStarter[player] = true
	local slot = 1
	while starterSlots[slot] do
		slot += 1
	end
	starterSlots[slot] = true

	local fine, trouble = pcall(function()
	Spin.offer(player, Config.Spin.StarterPickTime, false)
	local deadline = now() + Config.Spin.StarterPickTime
	while now() < deadline and not Spin.hasPicked(player) and player.Parent do
		task.wait(0.1)
	end
	local loadout = Spin.resolve(player)

	local built, match = pcall(Match.new, {
		origin = STARTER_ORIGIN + Vector3.new(0, 0, (slot - 1) * STARTER_SPACING),
		rings = Config.Starter.Rings,
		layers = Config.Starter.Layers,
		humans = { player },
		botCount = Config.Starter.Bots,
		isStarter = true,
		hazardStartAfter = Config.Starter.HazardStartAfter,
		loadouts = if loadout then { [player] = loadout } else nil,
		botMaxRarity = "Common",
		onResult = function(who: Player, result: Match.Result)
			-- The starter round pays coins but does not count for unlocks or rank.
			-- Private servers pay nothing, like every other round there.
			local profile = Data.get(who)
			if profile and not IS_PRIVATE then
				profile.coins += result.coins
				Data.changed(who)
			end
			return 0
		end,
	})
	if built then
		matchOf[player] = match
		local ok, problem = pcall(function()
			match:run()
		end)
		if not ok then
			warn("GRIEF WARS: starter round failed:", problem)
			match:finish()
		end
		if matchOf[player] == match then
			matchOf[player] = nil
		end
	else
		warn("GRIEF WARS: could not build the starter arena:", match)
	end
	end)
	if not fine then
		warn("GRIEF WARS: starter round setup failed:", trouble)
	end
	starterSlots[slot] = nil
	inStarter[player] = nil
	if player.Parent then
		local profile = Data.get(player)
		if profile then
			profile.tutorialDone = true
			Data.changed(player)
		end
		setLobbyHud(player, "waiting", 0)
		task.wait(1.5) -- the fresh lobby character loads first, so the player is moved only once
		if tryJoinRunning(player) then
			Remotes.get("Toast"):FireClient(player, "Joining the round in progress!")
		end
	end
end

local function onPlayerAdded(player: Player)
	-- Templates often ship with their own spawn; always use the lobby's.
	player.RespawnLocation = lobbySpawn
	setLobbyHud(player, "waiting", 0)
	inStarter[player] = true -- held back from the main round until the profile is known
	local profile = Data.load(player)
	if not player.Parent then
		return
	end
	if not profile.tutorialDone then
		runStarter(player)
	else
		inStarter[player] = nil
		tryJoinRunning(player)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

-- Leaving a round that is being played counts as losing it: the kept item and the win
-- streaks end, so quitting never protects them. Runs from both leave paths, whichever is first.
local forfeited: { [Player]: boolean } = {}
local function forfeit(player: Player)
	local match = matchOf[player]
	local profile = Data.get(player)
	if forfeited[player] or not match or not profile then
		return
	end
	forfeited[player] = true
	task.delay(30, function()
		forfeited[player] = nil
	end)
	local participant = match:find(player)
	if participant and match.phase == "play" and not match.finished and participant.state ~= "out" then
		Progress.forfeit(profile, participant.itemId, context(match.options.isStarter, match.options.chaos))
	end
end
Data.onLeaving(function(player, _profile)
	forfeit(player)
end)

Players.PlayerRemoving:Connect(function(player)
	forfeit(player)
	local match = matchOf[player]
	if match then
		match:removePlayer(player)
	end
	matchOf[player] = nil
	inStarter[player] = nil
	lastRequest[player] = nil
end)

-- In-round requests. Each is rate-limited; the match checks everything else.
local function allowed(player: Player, gap: number): boolean
	local t = os.clock()
	if t - (lastRequest[player] or 0) < gap then
		return false
	end
	lastRequest[player] = t
	return true
end

Remotes.get("GhostAction").OnServerEvent:Connect(function(player, action)
	if (action ~= "Push" and action ~= "Shake") or not allowed(player, 0.2) then
		return
	end
	local match = matchOf[player]
	if match then
		match:ghostAction(player, action :: string)
	end
end)

Remotes.get("UseItem").OnServerEvent:Connect(function(player, slot, aim)
	if (slot ~= "main" and slot ~= "pickup") or typeof(aim) ~= "Vector3" or not allowed(player, 0.15) then
		return
	end
	-- Only finite, sane directions (NaN fails every comparison, so it is refused too).
	if not (math.abs(aim.X) < 1e4 and math.abs(aim.Y) < 1e4 and math.abs(aim.Z) < 1e4) then
		return
	end
	local match = matchOf[player]
	if match then
		match:useItemFromPlayer(player, slot :: string, aim)
	end
end)

-- Private server owners choose the mode (solo, duos, squads).
Actions.register("mode.set", function(player, args)
	if not IS_PRIVATE or player.UserId ~= game.PrivateServerOwnerId then
		return false, "Only the private server owner can change the mode"
	end
	if typeof(args.mode) ~= "string" or not Config.Modes.TeamSizes[args.mode] then
		return false, "Unknown mode"
	end
	serverMode = args.mode
	return true, serverMode
end)

local spinDropped: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any

-- SIT OUT: stay in the lobby (menus, garden, shop) while the others play. Not saved: off on rejoin.
Actions.register("lobby.sitOut", function(player, args)
	if typeof(args.on) ~= "boolean" then
		return false, "bad request"
	end
	if args.on then
		if inStarter[player] then
			return false, "Finish your first round first!"
		elseif matchOf[player] then
			return false, "Finish this round first!"
		end
		player:SetAttribute("GW_SitOut", true)
		spinDropped[player] = roundNumber -- no fresh spin this intermission: sitting out is not a free reroll
		Spin.resolve(player) -- drops a spin that was already offered for the coming round
		setLobbyHud(player, "waiting", 0)
	else
		player:SetAttribute("GW_SitOut", false)
		tryJoinRunning(player)
	end
	return true, args.on
end)

Actions.register("server.info", function(_player, _args)
	return true, { private = IS_PRIVATE, mode = serverMode, round = roundNumber, chaosEvery = Config.Chaos.EveryRounds }
end)

----------------------------------------------------------------------
-- Main round loop
----------------------------------------------------------------------

local function waitingPlayers(): { Player }
	local list = {}
	for _, player in Players:GetPlayers() do
		if not inStarter[player] and Data.get(player) and player:GetAttribute("GW_SitOut") ~= true then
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

local rng = Random.new()

local function runRound()
	while #waitingPlayers() == 0 do
		task.wait(1)
	end

	roundNumber += 1
	local chaos: string? = nil
	if roundNumber % Config.Chaos.EveryRounds == 0 then
		chaos = Config.Chaos.Modifiers[rng:NextInteger(1, #Config.Chaos.Modifiers)]
		-- Gravity is one setting for the whole server: not while a new player's starter round runs.
		if chaos == "LowGravity" and next(starterSlots) ~= nil then
			chaos = "OneHitTiles"
		end
	end
	local counts = not IS_PRIVATE and chaos == nil

	-- Intermission. Everyone present gets a spin; latecomers get one as they arrive.
	local ends = now() + Config.Round.Intermission
	while now() < ends do
		for _, player in waitingPlayers() do
			setLobbyHud(player, "intermission", ends)
			player:SetAttribute("GW_Chaos", chaos or "")
			player:SetAttribute("GW_Mode", serverMode)
			-- No spin in an "everyone gets a Mythic" round: the item is handed out, not picked.
			if chaos ~= "EveryoneMythic" and not Spin.hasOffer(player) and ends - now() > 3 and spinDropped[player] ~= roundNumber then
				Spin.offer(player, math.min(Config.Spin.PickTime, ends - now()), counts)
			end
		end
		task.wait(0.5)
	end

	local humans = waitingPlayers()
	if #humans == 0 then
		return
	end
	local loadouts: { [Player]: Match.Loadout } = {}
	for _, player in humans do
		local loadout = Spin.resolve(player)
		if loadout then
			loadouts[player] = loadout
		end
	end

	local teamSize = Config.Modes.TeamSizes[serverMode] or 1
	local participants = math.min(Config.Bots.FillTo(#humans), Config.Round.MaxPlayers)
	if teamSize > 1 then
		participants = math.ceil(participants / teamSize) * teamSize
	end
	local rings, layers = sizeFor(participants)
	local roundChaos = chaos
	local built, match = pcall(Match.new, {
		origin = ARENA_ORIGIN,
		rings = rings,
		layers = layers,
		humans = humans,
		botCount = math.max(participants - #humans, 0),
		isStarter = false,
		hazardStartAfter = Config.Hazard.StartAfter,
		teamSize = teamSize,
		chaos = roundChaos,
		loadouts = loadouts,
		onResult = function(who: Player, result: Match.Result)
			return Progress.applyResult(who, result :: any, context(false, roundChaos))
		end,
	})
	if not built then
		warn("GRIEF WARS: could not build the arena:", match)
		task.wait(5)
		return
	end
	if roundChaos == "LowGravity" then
		workspace.Gravity = Config.Chaos.LowGravity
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
	workspace.Gravity = normalGravity
	currentMatch = nil
	for player, playerMatch in matchOf do
		if playerMatch == match then
			matchOf[player] = nil
		end
	end
end

-- One error must never stop the rounds for the rest of the server's life.
while true do
	local ok, problem = pcall(runRound)
	if not ok then
		warn("GRIEF WARS: the round loop hit an error and starts again:", problem)
		workspace.Gravity = normalGravity
		local broken = currentMatch
		currentMatch = nil
		if broken then
			pcall(function()
				broken:finish()
			end)
			for player, playerMatch in matchOf do
				if playerMatch == broken then
					matchOf[player] = nil
				end
			end
		end
		task.wait(3)
	end
end
