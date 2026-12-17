--!strict
-- Saved player data. One profile per player in a DataStore, locked to one server at a time.
-- If DataStores are unavailable (for example in Studio without API access) the profile
-- lives in memory only and the player is told that progress is paused.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local STORE_NAME = "GriefWars_Profiles_v1"
local LOCK_TIMEOUT = 120 -- a lock older than this belongs to a crashed server
local AUTOSAVE = 90
local VERSION = 1

local Data = {}

export type Profile = { [string]: any }

-- Every field a profile has. New fields added here appear in old profiles automatically.
local function template(): Profile
	return {
		version = VERSION,
		firstJoin = os.time(),
		tutorialDone = false,
		coins = 0,
		shards = {}, -- [itemId or "any"] = count
		spinTickets = 0,
		-- items
		unlocked = {}, -- [itemId] = true
		wins = {}, -- [itemId] = wins with it (Legendary unlock)
		streaks = {}, -- [itemId] = wins in a row with it (Mythic unlock)
		levels = {}, -- [itemId] = level
		kept = nil, -- { id, level } kept after a win
		pity = { Epic = 0, Legendary = 0, Mythic = 0 },
		purchasedItems = {}, -- [itemId] = true (bought with Robux)
		-- progression
		season = 0,
		seasonPoints = 0,
		seasonGriefs = 0,
		bestRank = 1,
		lifetime = { griefs = 0, wins = 0, rounds = 0, bestStreak = 0 },
		winStreak = 0,
		rankedStreak = 0, -- wins in a row in rounds with enough real players (global board)
		pass = { xp = 0, claimedFree = {}, claimedPaid = {}, paid = false, season = 0 },
		pendingRewards = {}, -- messages shown on the next join (season rewards, raids)
		-- daily
		daily = { lastLogin = 0, streak = 0, loginClaimed = 0, lastSpin = 0, extraSpins = { day = 0, count = 0 }, bountyDay = 0, bounties = {}, shopBlock = 0, shopBought = {} },
		-- garden
		-- plots: ["1".."12"] = { seed, plantedAt, wateredBoost, stolen }; seeds/trapBag: [id] = count; raidLog: newest first
		garden = { plots = {}, plotCount = 4, seeds = {}, trapBag = {}, traps = {}, lastInbox = 0, watered = { day = 0, count = 0 }, gifted = { day = 0, to = {} }, raided = { day = 0, count = 0, targets = {} }, raidLog = {}, raidsOff = false, raidsOnAt = 0 },
		-- cosmetics
		cosmetics = { owned = {}, equipped = {} },
		-- store (Store.luau): handled Robux receipts (newest last), unspent item tokens,
		-- Mega Capsules waiting to be opened, and how many capsules were opened so far
		store = {
			receipts = {},
			tokens = { DirectLegendary = 0, DirectMythic = 0, DirectDivine = 0, PaidPass = 0 },
			capsules = 0,
			opened = { coin = 0, robux = 0 },
		},
		settings = { reducedEffects = false, music = true, sfx = true },
	}
end

local function fill(target: Profile, source: Profile)
	for key, value in source do
		if target[key] == nil then
			target[key] = value
		elseif typeof(value) == "table" and typeof(target[key]) == "table" then
			fill(target[key], value)
		end
	end
end

local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("GRIEF WARS: DataStores unavailable, progress will not be saved:", result)
	end
end

local profiles: { [Player]: Profile } = {}
local saved: { [Player]: boolean } = {} -- false while the profile is memory-only
local dirty: { [Player]: boolean } = {}
local pushQueued: { [Player]: boolean } = {}
local loadedCallbacks: { (Player, Profile) -> () } = {}
local viewBuilders: { (Player, Profile, { [string]: any }) -> () } = {}

local function key(userId: number): string
	return "p_" .. userId
end

function Data.onLoaded(callback: (Player, Profile) -> ())
	table.insert(loadedCallbacks, callback)
end

-- Other modules may add fields to what the client sees.
function Data.addView(builder: (Player, Profile, { [string]: any }) -> ())
	table.insert(viewBuilders, builder)
end

function Data.get(player: Player): Profile?
	return profiles[player]
end

function Data.isSaved(player: Player): boolean
	return saved[player] == true
end

-- Waits until the profile is there (or the player has left).
function Data.wait(player: Player): Profile?
	while player.Parent and not profiles[player] do
		task.wait(0.1)
	end
	return profiles[player]
end

local leavingCallbacks: { (Player, Profile) -> () } = {}
local left: { [Player]: boolean } = {}
local pendingSaves = 0

-- Called just before a leaving player's profile is saved for the last time.
function Data.onLeaving(callback: (Player, Profile) -> ())
	table.insert(leavingCallbacks, callback)
end

local function finite(value: any, fallback: number): number
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return fallback
	end
	return value
end

-- Keeps every currency a whole, finite, non-negative number whatever the callers did.
local function sanitise(profile: Profile)
	profile.coins = math.clamp(math.floor(finite(profile.coins, 0)), 0, 1e12)
	profile.spinTickets = math.clamp(math.floor(finite(profile.spinTickets, 0)), 0, 1e9)
	if typeof(profile.shards) ~= "table" then
		profile.shards = {}
	end
	for id, count in profile.shards do
		profile.shards[id] = math.clamp(math.floor(finite(count, 0)), 0, 1e9)
	end
end

-- One try at taking the lock and reading the profile: "ok", "locked" or "error".
local function tryLoad(userId: number): (string, Profile?)
	local dataStore = store
	if not dataStore then
		return "error", nil
	end
	local profile: Profile? = nil
	local locked = false
	local ok, problem = pcall(function()
		dataStore:UpdateAsync(key(userId), function(old: any)
			local data = if typeof(old) == "table" then old else template()
			local lock = data.lock
			if lock and lock.job ~= game.JobId and os.time() - (lock.at or 0) < LOCK_TIMEOUT then
				locked = true
				profile = nil
				return nil -- another server has this player; do not touch
			end
			locked = false
			data.lock = { job = game.JobId, at = os.time() }
			profile = data
			return data
		end)
	end)
	if not ok then
		warn("GRIEF WARS: loading data failed:", problem)
		return "error", nil
	end
	if locked or not profile then
		return "locked", nil
	end
	return "ok", profile
end

local function releaseLock(userId: number)
	local dataStore = store
	if not dataStore then
		return
	end
	pcall(function()
		dataStore:UpdateAsync(key(userId), function(old: any)
			if typeof(old) == "table" and old.lock and old.lock.job == game.JobId then
				old.lock = nil
				return old
			end
			return nil
		end)
	end)
end

local function adopt(player: Player, profile: Profile, persisted: boolean)
	fill(profile, template())
	sanitise(profile)
	profiles[player] = profile
	saved[player] = persisted
	for _, callback in loadedCallbacks do
		task.spawn(callback, player, profile)
	end
	Data.push(player)
end

-- The save is still held by another server (the player hopped, or that server crashed).
-- Keep trying until the lock times out, then swap the real profile in.
local function retryLocked(player: Player)
	local deadline = os.clock() + LOCK_TIMEOUT + 15
	while player.Parent and os.clock() < deadline do
		task.wait(6)
		if not player.Parent or saved[player] then
			return
		end
		local status, profile = tryLoad(player.UserId)
		if status == "ok" and profile then
			if not player.Parent or left[player] then
				releaseLock(player.UserId)
				return
			end
			adopt(player, profile, true)
			Remotes.get("Toast"):FireClient(player, "Your save is loaded. Everything from now on is kept.")
			return
		end
	end
end

function Data.load(player: Player): Profile
	local profile: Profile? = nil
	local persisted = false
	local wasLocked = false
	if store then
		-- A locked save gets three quick tries; a DataStore error gets two. No long waits:
		-- a new player must be in a round within seconds.
		local errors = 0
		for attempt = 1, 3 do
			local status, loaded = tryLoad(player.UserId)
			if status == "ok" then
				profile = loaded
				persisted = true
				break
			end
			wasLocked = status == "locked"
			if status == "error" then
				errors += 1
				if errors >= 2 then
					break
				end
			end
			if attempt < 3 then
				task.wait(1.5)
				if not player.Parent then
					break
				end
			end
		end
	end
	if not player.Parent or left[player] then
		-- Left while loading: give the lock back and keep nothing in memory.
		if persisted then
			releaseLock(player.UserId)
		end
		local blank = template()
		return blank
	end
	local final = profile or template()
	adopt(player, final, persisted)
	if not persisted then
		if wasLocked and store then
			Remotes.get("Toast"):FireClient(player, "Your save is still closing on another server. It will load in a moment. Progress made before that is not kept.")
			task.spawn(retryLocked, player)
		else
			Remotes.get("Toast"):FireClient(player, "Saving is paused right now. You can play, but progress from this visit may not be kept.")
		end
	end
	return final
end

-- One write: "ok", "lost" (another server owns the profile now) or "error".
local function write(player: Player, release: boolean?): string
	local profile = profiles[player]
	local dataStore = store
	if not profile or not dataStore or not saved[player] then
		return "lost"
	end
	sanitise(profile)
	dirty[player] = nil
	local written = false
	local ok, problem = pcall(function()
		dataStore:UpdateAsync(key(player.UserId), function(old: any)
			local lock = typeof(old) == "table" and old.lock
			-- Only the server that holds the lock may write. The timeout is for loading only.
			if not lock or lock.job ~= game.JobId then
				written = false
				return nil
			end
			written = true
			profile.lock = if release then nil else { job = game.JobId, at = os.time() }
			return profile
		end)
	end)
	if not ok then
		dirty[player] = true
		warn("GRIEF WARS: saving data failed:", problem)
		return "error"
	end
	if not written then
		saved[player] = false
		if player.Parent then
			Remotes.get("Toast"):FireClient(player, "Saving is paused: this account is open on another server. Progress from this visit may not be kept.")
			Data.push(player)
		end
		return "lost"
	end
	return "ok"
end

-- Returns true only when the profile was really written.
function Data.save(player: Player, release: boolean?): boolean
	return write(player, release) == "ok"
end

-- The last save of a visit: a few tries, then the profile is dropped from memory.
local function leaveSave(player: Player)
	if left[player] then
		return
	end
	left[player] = true
	pendingSaves += 1
	local profile = profiles[player]
	if profile then
		for _, callback in leavingCallbacks do
			local ok, problem = pcall(callback, player, profile)
			if not ok then
				warn("GRIEF WARS: leave hook failed:", problem)
			end
		end
		for attempt = 1, 3 do
			if write(player, true) ~= "error" then
				break
			end
			if attempt < 3 then
				task.wait(attempt)
			end
		end
	end
	profiles[player] = nil
	saved[player] = nil
	dirty[player] = nil
	pushQueued[player] = nil
	pendingSaves -= 1
	task.delay(30, function()
		left[player] = nil
	end)
end

-- Marks the profile as changed and sends the new view to the player soon.
function Data.changed(player: Player)
	local profile = profiles[player]
	if profile then
		sanitise(profile)
	end
	dirty[player] = true
	Data.push(player)
end

function Data.view(player: Player): { [string]: any }
	local profile = profiles[player]
	if not profile then
		return {}
	end
	local view: { [string]: any } = {
		coins = profile.coins,
		shards = profile.shards,
		spinTickets = profile.spinTickets,
		unlocked = profile.unlocked,
		wins = profile.wins,
		streaks = profile.streaks,
		levels = profile.levels,
		kept = profile.kept,
		pity = profile.pity,
		purchasedItems = profile.purchasedItems,
		seasonPoints = profile.seasonPoints,
		lifetime = profile.lifetime,
		winStreak = profile.winStreak,
		pass = profile.pass,
		daily = profile.daily,
		garden = profile.garden,
		cosmetics = profile.cosmetics,
		settings = profile.settings,
		saved = saved[player] == true,
		tutorialDone = profile.tutorialDone == true,
	}
	for _, builder in viewBuilders do
		builder(player, profile, view)
	end
	return view
end

function Data.push(player: Player)
	if pushQueued[player] then
		return
	end
	pushQueued[player] = true
	task.defer(function()
		pushQueued[player] = nil
		if player.Parent and profiles[player] then
			Remotes.get("Profile"):FireClient(player, Data.view(player))
		end
	end)
end

function Data.addCoins(player: Player, amount: number, _reason: string?): boolean
	local profile = profiles[player]
	if not profile or typeof(amount) ~= "number" or amount ~= amount or math.abs(amount) == math.huge then
		return false
	end
	sanitise(profile)
	if amount < 0 and profile.coins + amount < 0 then
		return false
	end
	profile.coins = math.floor(profile.coins + amount)
	Data.changed(player)
	return true
end

function Data.addShards(player: Player, id: string, amount: number)
	local profile = profiles[player]
	if profile then
		profile.shards[id] = finite(profile.shards[id], 0) + finite(amount, 0)
		Data.changed(player)
	end
end

function Data.start()
	Players.PlayerRemoving:Connect(leaveSave)
	game:BindToClose(function()
		if RunService:IsStudio() then
			return
		end
		for _, player in Players:GetPlayers() do
			task.spawn(leaveSave, player)
		end
		task.wait(0.5)
		local deadline = os.clock() + 25
		while pendingSaves > 0 and os.clock() < deadline do
			task.wait(0.2)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for _, player in Players:GetPlayers() do
				if dirty[player] or saved[player] then
					Data.save(player, false) -- also refreshes the lock
					task.wait(0.2)
				end
			end
		end
	end)
end

return Data
