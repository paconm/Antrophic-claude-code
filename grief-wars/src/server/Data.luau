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

function Data.load(player: Player): Profile
	local profile: Profile? = nil
	local persisted = false
	if store then
		local dataStore = store
		for attempt = 1, 4 do
			local locked = false
			local ok, problem = pcall(function()
				dataStore:UpdateAsync(key(player.UserId), function(old: any)
					local data = if typeof(old) == "table" then old else template()
					local lock = data.lock
					if lock and lock.job ~= game.JobId and os.time() - (lock.at or 0) < LOCK_TIMEOUT then
						locked = true
						return nil -- another server has this player; do not touch
					end
					locked = false
					data.lock = { job = game.JobId, at = os.time() }
					profile = data
					return data
				end)
			end)
			if ok and profile and not locked then
				persisted = true
				break
			end
			if not ok then
				warn("GRIEF WARS: loading data failed (try " .. attempt .. "):", problem)
			end
			profile = nil
			task.wait(2 * attempt)
			if not player.Parent then
				break
			end
		end
	end
	local final = profile or template()
	fill(final, template())
	profiles[player] = final
	saved[player] = persisted
	if not persisted and player.Parent then
		Remotes.get("Toast"):FireClient(player, "Saving is paused right now. You can play, but progress from this visit may not be kept.")
	end
	for _, callback in loadedCallbacks do
		task.spawn(callback, player, final)
	end
	Data.push(player)
	return final
end

-- Returns true only when the profile was really written.
function Data.save(player: Player, release: boolean?): boolean
	local profile = profiles[player]
	if not profile or not store or not saved[player] then
		return false
	end
	local dataStore = store
	dirty[player] = nil
	local written = false
	local ok, problem = pcall(function()
		dataStore:UpdateAsync(key(player.UserId), function(old: any)
			local lock = typeof(old) == "table" and old.lock
			if lock and lock.job ~= game.JobId and os.time() - (lock.at or 0) < LOCK_TIMEOUT then
				written = false
				return nil -- we lost the lock; never overwrite another server's data
			end
			written = true
			profile.lock = if release then nil else { job = game.JobId, at = os.time() }
			return profile
		end)
	end)
	if not ok then
		dirty[player] = true
		warn("GRIEF WARS: saving data failed:", problem)
	end
	return ok and written
end

-- Marks the profile as changed and sends the new view to the player soon.
function Data.changed(player: Player)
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
	if not profile then
		return false
	end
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
		profile.shards[id] = (profile.shards[id] or 0) + amount
		Data.changed(player)
	end
end

function Data.start()
	Players.PlayerRemoving:Connect(function(player)
		Data.save(player, true)
		profiles[player] = nil
		saved[player] = nil
		dirty[player] = nil
		pushQueued[player] = nil
	end)
	game:BindToClose(function()
		if RunService:IsStudio() then
			return
		end
		for _, player in Players:GetPlayers() do
			task.spawn(Data.save, player, true)
		end
		task.wait(3)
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
