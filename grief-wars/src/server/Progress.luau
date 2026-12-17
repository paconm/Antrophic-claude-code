--!strict
-- What a finished round does to saved progress: coins, pity, unlocks, item levels,
-- seasonal rank, battle pass XP and leaderboards.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Actions = require(script.Parent.Actions)
local Data = require(script.Parent.Data)

local Progress = {}

export type Context = { private: boolean, chaos: boolean, starter: boolean }

local listeners: { (Player, string, number) -> () } = {}

-- Other systems (bounties) listen for "grief", "win", "round", "coins", "ghostGrief".
function Progress.listen(callback: (Player, string, number) -> ())
	table.insert(listeners, callback)
end

function Progress.emit(player: Player, event: string, amount: number)
	for _, callback in listeners do
		task.spawn(callback, player, event, amount)
	end
end

----------------------------------------------------------------------
-- Season and rank
----------------------------------------------------------------------

function Progress.seasonNow(): number
	return math.floor((os.time() - Config.Season.Epoch) / (Config.Season.LengthDays * 86400)) + 1
end

function Progress.seasonEnds(): number
	return Config.Season.Epoch + Progress.seasonNow() * Config.Season.LengthDays * 86400
end

function Progress.rankOf(points: number): (number, string)
	local index = 1
	for i, rank in Config.Ranks do
		if points >= rank.points then
			index = i
		end
	end
	return index, Config.Ranks[index].name
end

-- What a pass level gives. Free track: coins and tickets. Paid track: more of both plus shards.
function Progress.passReward(track: string, level: number, season: number?): { [string]: any }
	if track == "free" then
		if level % 5 == 0 then
			return { kind = "tickets", amount = 1 }
		end
		return { kind = "coins", amount = 40 + level * 10 }
	end
	if level % 10 == 0 then
		return { kind = "cosmetic", id = "pass_s" .. (season or Progress.seasonNow()) .. "_" .. level }
	elseif level % 5 == 0 then
		return { kind = "tickets", amount = 2 }
	elseif level % 2 == 0 then
		return { kind = "shards", amount = 5 }
	end
	return { kind = "coins", amount = 80 + level * 20 }
end

local function passLevel(xp: number): number
	return math.min(Config.Pass.Levels, math.floor(xp / Config.Pass.XpPerLevel))
end

local function grant(profile: Data.Profile, reward: { [string]: any })
	if reward.kind == "coins" then
		profile.coins += reward.amount
	elseif reward.kind == "tickets" then
		profile.spinTickets += reward.amount
	elseif reward.kind == "shards" then
		profile.shards.any = (profile.shards.any or 0) + reward.amount
	elseif reward.kind == "cosmetic" then
		profile.cosmetics.owned[reward.id] = true
	end
end

local function rollSeason(player: Player, profile: Data.Profile)
	local season = Progress.seasonNow()
	if profile.season == season then
		return
	end
	-- Pass rewards that were reached but not claimed are handed out before the reset.
	if profile.season > 0 and typeof(profile.pass) == "table" then
		local claimedCount = 0
		for level = 1, passLevel(profile.pass.xp or 0) do
			local slot = tostring(level)
			if not profile.pass.claimedFree[slot] then
				profile.pass.claimedFree[slot] = true
				grant(profile, Progress.passReward("free", level, profile.season))
				claimedCount += 1
			end
			if profile.pass.paid and not profile.pass.claimedPaid[slot] then
				profile.pass.claimedPaid[slot] = true
				grant(profile, Progress.passReward("paid", level, profile.season))
				claimedCount += 1
			end
		end
		if claimedCount > 0 then
			table.insert(profile.pendingRewards, string.format("%d pass rewards you had not claimed were added for you.", claimedCount))
		end
	end
	if profile.season > 0 and profile.seasonPoints > 0 then
		local index, name = Progress.rankOf(profile.seasonPoints)
		local coins = index * 150
		profile.coins += coins
		profile.spinTickets += math.floor(index / 2)
		profile.bestRank = math.max(profile.bestRank, index)
		table.insert(profile.pendingRewards, string.format("Season %d is over. You finished as %s: +%d coins, +%d spin tickets.", profile.season, name, coins, math.floor(index / 2)))
	end
	profile.season = season
	profile.seasonPoints = 0
	profile.seasonGriefs = 0
	profile.pass = { xp = 0, claimedFree = {}, claimedPaid = {}, paid = false, season = season }
	Data.changed(player)
end

----------------------------------------------------------------------
-- Leaderboards
----------------------------------------------------------------------

local sessionBoard: { [Player]: { griefs: number, streak: number } } = {}
local globalCache = { at = 0, griefs = {} :: { any }, streak = {} :: { any } }

local function orderedStore(name: string): OrderedDataStore?
	local ok, result = pcall(function()
		return DataStoreService:GetOrderedDataStore(name)
	end)
	return if ok then result else nil
end

local function writeGlobal(player: Player, profile: Data.Profile)
	if not Data.isSaved(player) then
		return
	end
	task.spawn(function()
		local griefs = orderedStore("GW_Griefs_S" .. profile.season)
		local streak = orderedStore("GW_BestStreak")
		pcall(function()
			if griefs then
				griefs:SetAsync(tostring(player.UserId), profile.seasonGriefs or 0)
			end
			if streak then
				streak:SetAsync(tostring(player.UserId), profile.lifetime.bestStreak)
			end
		end)
	end)
end

-- Runs in the background only; board.get just returns the cache.
local function readGlobal()
	local function top(name: string): { any }?
		local store = orderedStore(name)
		if not store then
			return nil
		end
		local ok, pages = pcall(function()
			return store:GetSortedAsync(false, 20)
		end)
		if not ok or not pages then
			return nil -- keep the old rows
		end
		local rows = {}
		for rank, entry in pages:GetCurrentPage() do
			local userId = tonumber(entry.key) or 0
			local nameOk, userName = pcall(function()
				return Players:GetNameFromUserIdAsync(userId)
			end)
			table.insert(rows, { rank = rank, name = if nameOk then userName else "Player", value = entry.value })
		end
		return rows
	end
	globalCache.griefs = top("GW_Griefs_S" .. Progress.seasonNow()) or globalCache.griefs
	globalCache.streak = top("GW_BestStreak") or globalCache.streak
	globalCache.at = os.time()
end

----------------------------------------------------------------------
-- Applying a round
----------------------------------------------------------------------

-- Returns the rank points this round gave (0 when the round did not count for rank).
function Progress.applyResult(player: Player, result: { [string]: any }, context: Context): number
	local profile = Data.get(player)
	if not profile then
		return 0
	end
	rollSeason(player, profile) -- a player online across the season change starts the new season here
	local messages: { string } = {}

	-- Coins: every public round pays, bots included (owner decision). Private servers pay nothing (provisional).
	if not context.private then
		local coins = result.coins
		if result.won then
			profile.winStreak += 1
			coins += Config.Coins.WinStreakBonus * math.min(profile.winStreak, Config.Coins.WinStreakCap)
		else
			profile.winStreak = 0
		end
		profile.coins += coins
		Progress.emit(player, "coins", coins)
	end

	local session = sessionBoard[player] or { griefs = 0, streak = 0 }
	sessionBoard[player] = session
	session.griefs += result.griefs
	session.streak = if result.won then session.streak + 1 else 0

	local def = result.itemId and Items.get(result.itemId)

	-- No unlock or rank progress in private servers or chaos rounds (spec). Such a round
	-- also never hands out a kept item.
	if context.private or context.chaos then
		Data.changed(player)
		return 0
	end

	-- The kept item: a win keeps it for the next round, any loss gives it up.
	if result.won and def and def.rarity ~= "Divine" then
		profile.kept = { id = def.id, level = result.itemLevel }
	elseif not result.won then
		profile.kept = nil
	end

	profile.lifetime.rounds += 1
	Progress.emit(player, "round", 1)
	if result.griefs > 0 then
		Progress.emit(player, "grief", result.griefs)
	end
	if result.ghostGriefs > 0 then
		Progress.emit(player, "ghostGrief", result.ghostGriefs)
	end
	if result.won then
		Progress.emit(player, "win", 1)
	end

	-- Pity: griefs on real players, the round itself, and a win. Bots do not feed pity (owner decision).
	local gain = result.griefsOnHumans * Config.Spin.PityPerGrief + Config.Spin.PityPerRound + (if result.won then Config.Spin.PityPerWin else 0)
	for _, rarity in { "Epic", "Legendary", "Mythic" } do
		profile.pity[rarity] += gain
	end

	-- Unlocks and levels.
	if def and def.rarity ~= "Divine" and result.humans >= Config.Counts.UnlockMinHumans then
		local id = def.id
		if result.won then
			profile.wins[id] = (profile.wins[id] or 0) + 1
			profile.streaks[id] = (profile.streaks[id] or 0) + 1
			local unlock = false
			if def.rarity == "Common" or def.rarity == "Rare" or def.rarity == "Epic" then
				unlock = true
			elseif def.rarity == "Legendary" then
				unlock = profile.wins[id] >= Config.Unlocks.LegendaryWins
			elseif def.rarity == "Mythic" then
				unlock = profile.streaks[id] >= Config.Unlocks.MythicStreak
			end
			if unlock and not profile.unlocked[id] then
				profile.unlocked[id] = true
				table.insert(messages, def.name .. " is now yours forever!")
			end
			if def.rarity == "Common" or def.rarity == "Rare" then
				local level = math.min((profile.levels[id] or 1) + 1, Config.Items.MaxLevel)
				profile.levels[id] = level
				if profile.kept then
					profile.kept.level = level
				end
			end
		else
			profile.streaks[id] = 0
		end
	end

	-- Rank, leaderboards and pass XP need enough real players in the round.
	local ranked = result.humans >= Config.Counts.RankMinHumans
	local points = result.griefsOnHumans * Config.Score.PointsPerGrief + (if result.won and ranked then Config.Score.PointsPerWin else 0)
	-- The streak on the global board only counts rounds with enough real players.
	if ranked then
		profile.rankedStreak = if result.won then (profile.rankedStreak or 0) + 1 else 0
	end
	if ranked and points > 0 then
		local before = Progress.rankOf(profile.seasonPoints)
		profile.seasonPoints += points
		local after, name = Progress.rankOf(profile.seasonPoints)
		if after > before then
			table.insert(messages, "Rank up: " .. name .. "!")
		end
		profile.seasonGriefs = (profile.seasonGriefs or 0) + result.griefsOnHumans
		profile.lifetime.griefs += result.griefsOnHumans
		if result.won then
			profile.lifetime.wins += 1
			profile.lifetime.bestStreak = math.max(profile.lifetime.bestStreak, profile.rankedStreak or 0)
		end
		writeGlobal(player, profile)
	end
	-- Pass XP: points from real players, plus a little for showing up (provisional).
	profile.pass.xp += points * Config.Pass.XpPerPoint + 5

	for _, message in messages do
		Remotes.get("Toast"):FireClient(player, message)
	end
	Data.changed(player)
	return if ranked then points else 0
end

-- A player who leaves a running round loses it: no dodging a broken streak by quitting.
function Progress.forfeit(profile: Data.Profile, itemId: string?, context: Context)
	if context.private or context.chaos or context.starter then
		return
	end
	profile.winStreak = 0
	profile.rankedStreak = 0
	profile.kept = nil
	if itemId then
		profile.streaks[itemId] = 0
	end
end

function Progress.start()
	task.spawn(function()
		while true do
			pcall(readGlobal)
			task.wait(120)
		end
	end)
	Data.onLoaded(function(player, profile)
		rollSeason(player, profile)
		for _, message in profile.pendingRewards do
			Remotes.get("Toast"):FireClient(player, message)
		end
		if #profile.pendingRewards > 0 then
			table.clear(profile.pendingRewards)
			Data.changed(player)
		end
	end)
	Data.addView(function(_player, profile, view)
		local index, name = Progress.rankOf(profile.seasonPoints)
		view.rank = { index = index, name = name, points = profile.seasonPoints, next = Config.Ranks[index + 1] }
		view.season = { number = Progress.seasonNow(), ends = Progress.seasonEnds() }
		view.passLevel = passLevel(profile.pass.xp)
	end)
	Players.PlayerRemoving:Connect(function(player)
		sessionBoard[player] = nil
	end)

	Actions.register("board.get", function(_player, _args)
		local server = {}
		for player, row in sessionBoard do
			table.insert(server, { name = player.DisplayName, griefs = row.griefs, streak = row.streak })
		end
		table.sort(server, function(a, b)
			return a.griefs > b.griefs
		end)
		return true, { server = server, griefs = globalCache.griefs, streak = globalCache.streak }
	end)

	Actions.register("pass.info", function(_player, _args)
		local rows = {}
		for level = 1, Config.Pass.Levels do
			table.insert(rows, { level = level, free = Progress.passReward("free", level), paid = Progress.passReward("paid", level) })
		end
		return true, { rows = rows, xpPerLevel = Config.Pass.XpPerLevel, ends = Progress.seasonEnds() }
	end)

	Actions.register("pass.claim", function(player, args)
		local profile = Data.get(player)
		local level = args.level
		local track = args.track
		if not profile or typeof(level) ~= "number" or level ~= level or (track ~= "free" and track ~= "paid") then
			return false, "bad request"
		end
		level = math.floor(level)
		if not (level >= 1 and level <= passLevel(profile.pass.xp)) then
			return false, "Not reached yet"
		end
		if track == "paid" and not profile.pass.paid then
			return false, "Paid track not owned"
		end
		local claimed = if track == "free" then profile.pass.claimedFree else profile.pass.claimedPaid
		local slot = tostring(level)
		if claimed[slot] then
			return false, "Already claimed"
		end
		claimed[slot] = true
		local reward = Progress.passReward(track, level)
		grant(profile, reward)
		Data.changed(player)
		return true, reward
	end)

	Actions.register("settings.set", function(player, args)
		local profile = Data.get(player)
		if not profile or typeof(args.key) ~= "string" or typeof(args.value) ~= "boolean" then
			return false, "bad request"
		end
		if profile.settings[args.key] == nil then
			return false, "unknown setting"
		end
		profile.settings[args.key] = args.value
		Data.changed(player)
		return true, nil
	end)
end

return Progress
