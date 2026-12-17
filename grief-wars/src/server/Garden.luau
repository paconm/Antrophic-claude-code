--!strict
-- The Grief Garden: plots, offline growth, traps, visits, gifts and raids.
-- Growth uses the server's os.time() only. Another player's saved profile is never touched:
-- visitors read a public SNAPSHOT of the garden and append to its INBOX; the owner's own server
-- merges the inbox. Raids are always free and nothing here touches Robux or anything paid.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GardenDefs = require(ReplicatedStorage.Shared.GardenDefs)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Actions = require(script.Parent.Actions)
local Data = require(script.Parent.Data)

local Garden = {}

local MERGE_EVERY = 60 -- seconds between inbox checks while the owner is online
local SNAP_EVERY = 20 -- shortest time between two snapshot writes for one player
local INBOX_MAX = 40 -- events waiting in one inbox
local SNAP_CACHE = 30 -- seconds a friend's snapshot is reused for the visit list
local VISIT_GAP = 1.5 -- seconds between two visit actions of one player (protects the DataStore budget)
local PREVIEW_CACHE = 10 -- seconds a snapshot is reused for raid previews (protects the read budget)
local RAID_EVENTS_MAX = 20 -- raids are refused once this many events wait in one inbox
local RAIDERS_MAX = 60 -- different raiders remembered per garden per day
local CLOSED = "The garden gate is stuck right now. Try again later!"

local function getStore(name: string): DataStore?
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(name)
	end)
	return if ok then result else nil
end
local snapStore = getStore("GriefWars_GardenSnap_v1")
local inboxStore = getStore("GriefWars_GardenInbox_v1")

local rng = Random.new()
local busy: { [Player]: boolean } = {}
local lastVisit: { [Player]: number } = {} -- last action that talks to the visit DataStores
local merging: { [Player]: boolean } = {}
local pendingSnap: { [Player]: any } = {} -- snapshot waiting to be written
local snapWrittenAt: { [Player]: number } = {}
local previews: { [Player]: { target: number, at: number, snap: any } } = {}
local visitSet: { [Player]: { [number]: boolean } } = {}
local snapCache: { [number]: { at: number, snap: any } } = {}

local function key(userId: number): string
	return "g_" .. userId
end

local function num(value: any): number
	return if typeof(value) == "number" and value == value then value else 0
end

local function today(): number
	return GardenDefs.dayOf(os.time())
end

local function toast(player: Player, text: string)
	if player.Parent then
		Remotes.get("Toast"):FireClient(player, text)
	end
end

local function cleanName(value: any): string
	return if typeof(value) == "string" and #value > 0 then string.sub(value, 1, 30) else "A visitor"
end

-- A user id sent by a client: a whole positive number that is not the sender.
local function targetId(player: Player, value: any): number?
	if typeof(value) ~= "number" or value ~= value or value < 1 or value > 2 ^ 53 or value % 1 ~= 0 or value == player.UserId then
		return nil
	end
	return value
end

local function isFriend(player: Player, userId: number): boolean
	local ok, result = pcall(function()
		return player:IsFriendsWith(userId)
	end)
	return ok and result == true
end

-- Runs a handler that yields, one at a time per player.
local function exclusive(player: Player, handler: () -> (boolean, any)): (boolean, any)
	if busy[player] then
		return false, "One thing at a time!"
	elseif os.clock() - (lastVisit[player] or 0) < VISIT_GAP then
		return false, "Slow down a little!"
	end
	busy[player] = true
	lastVisit[player] = os.clock()
	local ok, success, data = pcall(handler)
	busy[player] = nil
	if not ok then
		warn("GRIEF WARS: garden action failed:", success)
		return false, "something went wrong"
	end
	return success, data
end

-- Resets a { day = ..., ... } counter table when the UTC day has changed.
local function dayTable(garden: any, field: string, fresh: () -> any): any
	if typeof(garden[field]) ~= "table" or garden[field].day ~= today() then
		garden[field] = fresh()
	end
	return garden[field]
end

----------------------------------------------------------------------
-- Plots
----------------------------------------------------------------------

local function plotCount(garden: any): number
	return math.clamp(math.floor(num(garden.plotCount)), GardenDefs.StartPlots, GardenDefs.MaxPlots)
end

local function remaining(plot: any, seed: GardenDefs.Seed, now: number): number
	local boost = math.clamp(num(plot.wateredBoost), 0, seed.growSeconds)
	return math.max(0, num(plot.plantedAt) + seed.growSeconds - boost - now)
end

local function stolenOf(plot: any): number
	return math.clamp(num(plot.stolen), 0, GardenDefs.Raid.DayCap)
end

-- Coins raiders can still take in total: each plot only up to the cap, minus what is gone.
local function raidableValue(garden: any): number
	local value = 0
	for _, plot in garden.plots do
		local seed = typeof(plot) == "table" and GardenDefs.seed(plot.seed)
		if seed then
			value += GardenDefs.coinValue(seed) * (GardenDefs.Raid.DayCap - stolenOf(plot))
		end
	end
	return math.max(0, math.floor(value))
end

-- Coins still waiting in the garden's plain coin crops (what a raid is measured against).
local function cropValue(garden: any): number
	local value = 0
	for _, plot in garden.plots do
		local seed = typeof(plot) == "table" and GardenDefs.seed(plot.seed)
		if seed then
			value += GardenDefs.coinValue(seed) * (1 - stolenOf(plot))
		end
	end
	return math.floor(value)
end

local function plotRows(garden: any, now: number): ({ any }, number)
	local rows, ripe = {}, 0
	for slot = 1, plotCount(garden) do
		local plot = garden.plots[tostring(slot)]
		local seed = typeof(plot) == "table" and GardenDefs.seed(plot.seed)
		if seed then
			local left = remaining(plot, seed, now)
			ripe += if left <= 0 then 1 else 0
			table.insert(rows, { slot = slot, seed = seed.id, name = seed.name, growSeconds = seed.growSeconds, remaining = left, ready = left <= 0, stolen = stolenOf(plot), coins = math.floor(GardenDefs.coinValue(seed) * (1 - stolenOf(plot)) + 0.5) })
		else
			table.insert(rows, { slot = slot, empty = true })
		end
	end
	return rows, ripe
end

-- Harvests one slot if it is ripe. Returns what the player got.
local function harvest(profile: Data.Profile, slot: number, now: number): any?
	local garden = profile.garden
	local plot = garden.plots[tostring(slot)]
	local seed = typeof(plot) == "table" and GardenDefs.seed(plot.seed)
	if not seed then
		garden.plots[tostring(slot)] = nil -- empty, or a seed that no longer exists
		return nil
	end
	if remaining(plot, seed, now) > 0 then
		return nil
	end
	local outcome = GardenDefs.pick(seed.yields, rng:NextNumber() * 100)
	local reward = outcome.reward
	if GardenDefs.coinValue(seed) > 0 then
		reward = { kind = "coins", amount = math.floor(GardenDefs.coinValue(seed) * (1 - stolenOf(plot)) + 0.5) }
	end
	garden.plots[tostring(slot)] = nil
	local got = GardenDefs.give(profile, reward)
	return { slot = slot, seed = seed.id, reward = got, text = GardenDefs.describe(got) }
end

----------------------------------------------------------------------
-- Snapshot (public summary other servers may read)
----------------------------------------------------------------------

local function buildSnap(player: Player, profile: Data.Profile): any
	local garden = profile.garden
	local now = os.time()
	local plots = {}
	for _, plot in garden.plots do
		local seed = typeof(plot) == "table" and GardenDefs.seed(plot.seed)
		if seed then
			table.insert(plots, { seed = seed.id, readyAt = now + remaining(plot, seed, now) })
		end
	end
	return { name = player.DisplayName, at = now, plotCount = plotCount(garden), plots = plots, traps = table.clone(garden.traps), value = cropValue(garden), raidable = raidableValue(garden), raidsOff = garden.raidsOff == true }
end

local function writeSnap(player: Player, userId: number)
	local snap = pendingSnap[player]
	if not snap or not snapStore then
		return
	end
	pendingSnap[player] = nil
	snapWrittenAt[player] = os.clock()
	local store = snapStore
	local ok, problem = pcall(function()
		store:SetAsync(key(userId), snap)
	end)
	if not ok then
		warn("GRIEF WARS: garden snapshot not written:", problem)
	end
end

-- Call after any change to a garden. The write itself is spaced out by the loop in start().
local function touched(player: Player, now: boolean?)
	local profile = Data.get(player)
	if not profile or not Data.isSaved(player) then
		return
	end
	pendingSnap[player] = buildSnap(player, profile)
	if now then
		task.spawn(writeSnap, player, player.UserId)
	end
end

local function readSnap(userId: number, fresh: boolean): any?
	local cached = snapCache[userId]
	if cached and os.clock() - cached.at < (if fresh then PREVIEW_CACHE else SNAP_CACHE) then
		return cached.snap
	end
	if not snapStore then
		return nil
	end
	local store = snapStore
	local ok, snap = pcall(function()
		return store:GetAsync(key(userId))
	end)
	if not ok or typeof(snap) ~= "table" or typeof(snap.plots) ~= "table" or typeof(snap.traps) ~= "table" then
		return nil
	end
	snapCache[userId] = { at = os.clock(), snap = snap }
	return snap
end

----------------------------------------------------------------------
-- Inbox (visitors append, the owner's server merges and clears)
----------------------------------------------------------------------

-- Runs change(record) inside UpdateAsync. change may run more than once; it returns false to
-- leave the inbox untouched. The daily counters in the record reset with the UTC day.
local function inboxUpdate(userId: number, change: (record: any) -> boolean): boolean
	if not inboxStore then
		return false
	end
	local store = inboxStore
	local ok, problem = pcall(function()
		store:UpdateAsync(key(userId), function(old: any)
			local record = if typeof(old) == "table" then old else {}
			if typeof(record.events) ~= "table" then
				record.events = {}
			end
			if record.day ~= today() or typeof(record.raid) ~= "table" or typeof(record.raid.by) ~= "table" then
				record.day = today()
				record.water = 0
				record.gifts = 0
				record.raid = { base = 0, taken = 0, by = {} }
			end
			if change(record) then
				return record
			end
			return nil
		end)
	end)
	if not ok then
		warn("GRIEF WARS: garden inbox update failed:", problem)
	end
	return ok
end

-- Spreads a raid's loot over the plain coin crops. A plot never loses more than the day cap.
local function applyLoss(garden: any, loot: number)
	local total = 0
	for _, plot in garden.plots do
		local seed = typeof(plot) == "table" and GardenDefs.seed(plot.seed)
		total += if seed then GardenDefs.coinValue(seed) else 0
	end
	if total <= 0 then
		return
	end
	for _, plot in garden.plots do
		local seed = typeof(plot) == "table" and GardenDefs.seed(plot.seed)
		if seed and GardenDefs.coinValue(seed) > 0 then
			plot.stolen = math.min(GardenDefs.Raid.DayCap, stolenOf(plot) + loot / total)
		end
	end
end

local function applyEvent(profile: Data.Profile, event: any, now: number): string?
	if typeof(event) ~= "table" then
		return nil
	end
	local garden = profile.garden
	local name = cleanName(event.name)
	if event.t == "water" then
		local thirsty: any, most = nil, 0
		for _, plot in garden.plots do
			local seed = typeof(plot) == "table" and GardenDefs.seed(plot.seed)
			local left = if seed then remaining(plot, seed, now) else 0
			if seed and left > most then
				thirsty, most = plot, left
			end
		end
		if not thirsty then
			return name .. " watered your garden. Everything was already ripe, but it was a lovely splash!"
		end
		thirsty.wateredBoost = num(thirsty.wateredBoost) + GardenDefs.Water.Seconds
		local seed = GardenDefs.seed(thirsty.seed) :: GardenDefs.Seed
		return string.format("%s watered your %s. It will be ripe %d minutes sooner!", name, seed.name, GardenDefs.Water.Seconds / 60)
	elseif event.t == "gift" then
		for _, gift in GardenDefs.Gifts do
			if gift.id == event.gift then
				local got = GardenDefs.give(profile, gift.reward)
				return string.format("%s sent you a %s: %s!", name, gift.name, GardenDefs.describe(got))
			end
		end
	elseif event.t == "raid" and typeof(event.from) == "number" then
		local caught = event.caught == true
		local loot = if caught then 0 else math.max(0, math.floor(num(event.loot)))
		table.insert(garden.raidLog, 1, { from = event.from, name = name, at = num(event.at), loot = loot, caught = caught, revenged = false })
		while #garden.raidLog > GardenDefs.Raid.LogSize do
			table.remove(garden.raidLog)
		end
		if caught then
			local trap = GardenDefs.trap(event.trap)
			return string.format("%s tried to sneak into your garden and %s. Nothing was taken!", name, if trap then trap.line else "tripped over a flower pot")
		end
		if garden.raidsOff ~= true then
			applyLoss(garden, loot)
		end
		return string.format("%s nibbled %d coins' worth of your crops. You can pay a visit back from your garden!", name, loot)
	end
	return nil
end

-- Takes everything out of the owner's inbox and applies it. Safe to call often.
local function mergeNow(player: Player)
	local userId = player.UserId
	local store = inboxStore :: DataStore
	local ok, peek = pcall(function()
		return store:GetAsync(key(userId))
	end)
	local events: { any } = {}
	if ok and typeof(peek) == "table" and typeof(peek.events) == "table" and #peek.events > 0 then
		local done = inboxUpdate(userId, function(record)
			events = record.events
			record.events = {}
			return #events > 0
		end)
		if not done then
			events = {}
		end
	end
	local profile = Data.get(player)
	if #events > 0 and (not profile or not player.Parent) then
		-- The owner left while we were reading: put the events back for their next visit.
		inboxUpdate(userId, function(record)
			for index, event in events do
				table.insert(record.events, index, event)
			end
			return true
		end)
	elseif #events > 0 and profile then
		local now = os.time()
		local shown = 0
		for _, event in events do
			local message = applyEvent(profile, event, now)
			if message then
				shown += 1
				if shown <= 4 then
					toast(player, message)
				end
			end
		end
		if shown > 4 then
			toast(player, string.format("...and %d more things happened in your garden while you were away!", shown - 4))
		end
		profile.garden.lastInbox = now
		Data.changed(player)
		touched(player, true) -- other servers see the new crop values at once
		-- The inbox is already empty: write the profile now so a crash cannot lose these events.
		task.spawn(Data.save, player, false)
	end
end

local mergedOnce: { [Player]: boolean } = {}

local function merge(player: Player)
	if merging[player] or not inboxStore or not Data.isSaved(player) or not Data.get(player) then
		return
	end
	merging[player] = true
	local ok, problem = pcall(mergeNow, player)
	merging[player] = nil
	if not ok then
		warn("GRIEF WARS: garden inbox merge failed:", problem)
	end
end

----------------------------------------------------------------------
-- Raids
----------------------------------------------------------------------

-- Why this player may not raid right now, or nil.
local function raidBlock(profile: Data.Profile): string?
	local garden = profile.garden
	if garden.raidsOff == true then
		return "Your garden has a No Raids sign up, so you can't raid either."
	elseif os.time() - num(garden.raidsOnAt) < GardenDefs.Raid.OnWaitSeconds then
		return "You just took your No Raids sign down. Raiding opens a day after that."
	elseif dayTable(garden, "raided", function()
		return { day = today(), count = 0, targets = {} }
	end).count >= GardenDefs.Raid.PerRaiderPerDay then
		return "That's enough mischief for one day. More raids tomorrow!"
	end
	return nil
end

local function revengeEntry(garden: any, target: number): any?
	for _, entry in garden.raidLog do
		if typeof(entry) == "table" and entry.from == target and entry.revenged ~= true and entry.caught ~= true and num(entry.loot) > 0 then
			return entry
		end
	end
	return nil
end

-- The raid itself. `entry` is the raid-log line being revenged, or nil for a normal raid.
local function raid(player: Player, target: number, entry: any?): (boolean, any)
	local profile = Data.get(player)
	if not profile or not Data.isSaved(player) or not inboxStore then
		return false, CLOSED
	end
	local block = raidBlock(profile)
	if block then
		return false, block
	end
	local preview = previews[player]
	if not preview or preview.target ~= target or os.clock() - preview.at > GardenDefs.Raid.PreviewSeconds then
		return false, "Have a look at the garden first"
	end
	local targetKey = tostring(target)
	if not entry and profile.garden.raided.targets[targetKey] then
		return false, "You already visited that garden today. Try again tomorrow!"
	end
	previews[player] = nil
	-- Traps first, with the same chances the preview showed.
	local snap = preview.snap
	local caughtBy: GardenDefs.Trap? = nil
	for _, id in snap.traps do
		local trap = GardenDefs.trap(id)
		if trap and rng:NextNumber() * 100 < trap.catch then
			caughtBy = trap
			break
		end
	end
	local value = math.max(0, math.floor(num(snap.value)))
	-- What the owner can still really lose. Older snapshots do not carry it.
	local raidable = if typeof(snap.raidable) == "number" then math.max(0, math.floor(num(snap.raidable))) else math.floor(value * GardenDefs.Raid.DayCap)
	local raiderKey = tostring(player.UserId)
	local loot, refused = 0, ""
	local ok = inboxUpdate(target, function(record)
		loot, refused = 0, ""
		local state = record.raid
		-- Loot of raids the owner's garden has not taken in yet (the owner may be away for days).
		local unmerged, raiders = 0, 0
		for _, event in record.events do
			if typeof(event) == "table" and event.t == "raid" then
				unmerged += num(event.loot)
			end
		end
		for _ in state.by do
			raiders += 1
		end
		if #record.events >= RAID_EVENTS_MAX or (not entry and raiders >= RAIDERS_MAX) then
			refused = "That garden is very busy right now. Try again later!"
		elseif not entry and state.by[raiderKey] then
			refused = "You already visited that garden today. Try again tomorrow!"
		elseif not caughtBy then
			-- The day's cap is fixed by the first raid of the UTC day and never grows.
			local base = if num(state.base) > 0 then num(state.base) else value
			local cap = math.floor(base * GardenDefs.Raid.DayCap)
			loot = math.min(math.floor(math.min(base, value) * GardenDefs.Raid.PerRaid), cap - num(state.taken), raidable - unmerged)
			if loot <= 0 then
				loot = 0
				refused = "That garden has been nibbled enough for today. Leave the rest!"
			else
				state.base = base
				state.taken = num(state.taken) + loot
			end
		end
		if refused ~= "" then
			return false
		end
		if not entry then
			state.by[raiderKey] = true
		end
		table.insert(record.events, { t = "raid", from = player.UserId, name = player.DisplayName, at = os.time(), loot = loot, caught = caughtBy ~= nil, trap = if caughtBy then caughtBy.id else nil })
		return true
	end)
	profile = Data.get(player)
	if not ok or not profile then
		return false, CLOSED
	elseif refused ~= "" then
		return false, refused
	end
	local raided = dayTable(profile.garden, "raided", function()
		return { day = today(), count = 0, targets = {} }
	end)
	raided.count += 1
	if entry then
		entry.revenged = true
	else
		raided.targets[targetKey] = true
	end
	if loot > 0 then
		profile.coins = math.floor(num(profile.coins) + loot)
	end
	Data.changed(player)
	local owner = Players:GetPlayerByUserId(target)
	if owner then
		task.spawn(merge, owner)
	end
	local ownerName = cleanName(snap.name)
	return true, {
		caught = caughtBy ~= nil,
		trap = if caughtBy then caughtBy.name else nil,
		loot = loot,
		passChance = GardenDefs.passChance(snap.traps),
		text = if caughtBy then "Oops! You " .. caughtBy.line .. ". No loot this time!" else string.format("You tiptoed past everything and nibbled %d coins from %s's garden!", loot, ownerName),
	}
end

----------------------------------------------------------------------
-- Start
----------------------------------------------------------------------

function Garden.start()
	Data.onLoaded(function(player, _profile)
		merge(player)
		mergedOnce[player] = true -- garden actions wait for this, so a raid cannot be dodged at join
		touched(player)
	end)

	Data.addView(function(_player, profile, view)
		local _, ripe = plotRows(profile.garden, os.time())
		local revenge = 0
		for _, entry in profile.garden.raidLog do
			if typeof(entry) == "table" and entry.revenged ~= true and entry.caught ~= true and num(entry.loot) > 0 then
				revenge += 1
			end
		end
		view.gardenView = { ripe = ripe, revenge = revenge }
	end)

	Players.PlayerRemoving:Connect(function(player)
		touched(player) -- works while the profile is still loaded; otherwise the last pending one is used
		writeSnap(player, player.UserId)
		busy[player], merging[player], pendingSnap[player], snapWrittenAt[player] = nil, nil, nil, nil
		mergedOnce[player] = nil
		previews[player], visitSet[player], lastVisit[player] = nil, nil, nil
	end)

	task.spawn(function()
		local sinceMerge = 0
		while true do
			task.wait(5)
			sinceMerge += 5
			for _, player in Players:GetPlayers() do
				if pendingSnap[player] and os.clock() - (snapWrittenAt[player] or 0) >= SNAP_EVERY then
					task.spawn(writeSnap, player, player.UserId)
				end
			end
			if sinceMerge >= MERGE_EVERY then
				sinceMerge = 0
				for _, player in Players:GetPlayers() do
					merge(player)
				end
				for userId, cached in snapCache do
					if os.clock() - cached.at > SNAP_CACHE then
						snapCache[userId] = nil
					end
				end
			end
		end
	end)

	local function loaded(player: Player): Data.Profile?
		return if mergedOnce[player] then Data.get(player) else nil
	end
	local LOADING = "Still loading, try again in a moment"

	Actions.register("garden.get", function(player, _args)
		local profile = loaded(player)
		if not profile then
			return false, LOADING
		end
		local garden = profile.garden
		local count = plotCount(garden)
		local rows, ripe = plotRows(garden, os.time())
		local traps = {}
		for _, id in garden.traps do
			local trap = GardenDefs.trap(id)
			if trap then
				table.insert(traps, { id = trap.id, name = trap.name, catch = trap.catch })
			end
		end
		local log = {}
		for index, entry in garden.raidLog do
			if typeof(entry) == "table" then
				table.insert(log, { index = index, userId = entry.from, name = cleanName(entry.name), at = num(entry.at), loot = num(entry.loot), caught = entry.caught == true, canRevenge = entry.revenged ~= true and entry.caught ~= true and num(entry.loot) > 0 })
			end
		end
		local watered = dayTable(garden, "watered", function()
			return { day = today(), count = 0 }
		end)
		local raided = dayTable(garden, "raided", function()
			return { day = today(), count = 0, targets = {} }
		end)
		return true, {
			now = os.time(),
			plots = rows,
			ripe = ripe,
			plotCount = count,
			maxPlots = GardenDefs.MaxPlots,
			nextPlotPrice = GardenDefs.PlotPrices[count - GardenDefs.StartPlots + 1], -- nil when the garden is full
			seeds = garden.seeds,
			trapBag = garden.trapBag,
			traps = traps,
			trapSlots = GardenDefs.TrapSlots,
			passChance = GardenDefs.passChance(garden.traps),
			value = cropValue(garden),
			raidLog = log,
			raidsOn = garden.raidsOff ~= true,
			watersLeft = math.max(0, GardenDefs.Water.PerVisitorPerDay - num(watered.count)),
			raidsLeft = math.max(0, GardenDefs.Raid.PerRaiderPerDay - num(raided.count)),
			visitsOpen = Data.isSaved(player) and inboxStore ~= nil and snapStore ~= nil,
		}
	end)

	Actions.register("garden.plant", function(player, args)
		local profile = loaded(player)
		local seed = GardenDefs.seed(args.seed)
		local slot = args.plot
		if not profile or not seed or typeof(slot) ~= "number" or slot % 1 ~= 0 then
			return false, "bad request"
		end
		local garden = profile.garden
		if slot < 1 or slot > plotCount(garden) then
			return false, "You don't have that plot yet"
		end
		if garden.plots[tostring(slot)] ~= nil then
			return false, "Something is already growing there"
		end
		local paid = 0
		if num(garden.seeds[seed.id]) >= 1 then
			garden.seeds[seed.id] = if garden.seeds[seed.id] > 1 then garden.seeds[seed.id] - 1 else nil
		elseif seed.shopOnly then
			return false, "That seed only turns up in the coin shop"
		elseif num(profile.coins) < seed.price then
			return false, "Not enough coins"
		else
			profile.coins = math.floor(profile.coins - seed.price)
			paid = seed.price
		end
		local now = os.time()
		garden.plots[tostring(slot)] = { seed = seed.id, plantedAt = now, wateredBoost = 0, stolen = 0 }
		Data.changed(player)
		touched(player)
		return true, { slot = slot, seed = seed.id, paid = paid, readyAt = now + seed.growSeconds }
	end)

	Actions.register("garden.harvest", function(player, args)
		local profile = loaded(player)
		local slot = args.plot
		if not profile or typeof(slot) ~= "number" or slot % 1 ~= 0 or slot < 1 or slot > GardenDefs.MaxPlots then
			return false, "bad request"
		end
		local result = harvest(profile, slot, os.time())
		if not result then
			return false, "Not ripe yet"
		end
		Data.changed(player)
		touched(player)
		return true, result
	end)

	Actions.register("garden.harvestAll", function(player, _args)
		local profile = loaded(player)
		if not profile then
			return false, LOADING
		end
		local now = os.time()
		local results = {}
		for slot = 1, GardenDefs.MaxPlots do
			local result = harvest(profile, slot, now)
			if result then
				table.insert(results, result)
			end
		end
		if #results == 0 then
			return false, "Nothing is ripe yet"
		end
		Data.changed(player)
		touched(player)
		return true, { harvested = results }
	end)

	Actions.register("garden.buyPlot", function(player, _args)
		local profile = loaded(player)
		if not profile then
			return false, LOADING
		end
		local count = plotCount(profile.garden)
		local price = GardenDefs.PlotPrices[count - GardenDefs.StartPlots + 1]
		if count >= GardenDefs.MaxPlots or not price then
			return false, "Your garden is as big as it gets"
		end
		if num(profile.coins) < price then
			return false, "Not enough coins"
		end
		profile.coins = math.floor(profile.coins - price)
		profile.garden.plotCount = count + 1
		Data.changed(player)
		touched(player)
		return true, { plotCount = count + 1, paid = price, nextPlotPrice = GardenDefs.PlotPrices[count - GardenDefs.StartPlots + 2] }
	end)

	Actions.register("garden.placeTrap", function(player, args)
		local profile = loaded(player)
		local trap = GardenDefs.trap(args.trap)
		if not profile or not trap then
			return false, "bad request"
		end
		local garden = profile.garden
		if table.find(garden.traps, trap.id) then
			return false, "That one is already guarding your garden"
		end
		if #garden.traps >= GardenDefs.TrapSlots then
			return false, "All trap spots are taken. Pick one up first"
		end
		local paid = 0
		if num(garden.trapBag[trap.id]) >= 1 then
			garden.trapBag[trap.id] = if garden.trapBag[trap.id] > 1 then garden.trapBag[trap.id] - 1 else nil
		elseif num(profile.coins) < trap.price then
			return false, "Not enough coins"
		else
			profile.coins = math.floor(profile.coins - trap.price)
			paid = trap.price
		end
		table.insert(garden.traps, trap.id)
		Data.changed(player)
		touched(player)
		return true, { trap = trap.id, paid = paid, traps = garden.traps, passChance = GardenDefs.passChance(garden.traps) }
	end)

	Actions.register("garden.removeTrap", function(player, args)
		local profile = loaded(player)
		local trap = GardenDefs.trap(args.trap)
		local index = if profile and trap then table.find(profile.garden.traps, trap.id) else nil
		if not profile or not trap or not index then
			return false, "That trap is not in your garden"
		end
		local garden = profile.garden
		table.remove(garden.traps, index)
		garden.trapBag[trap.id] = num(garden.trapBag[trap.id]) + 1 -- back in the bag, never lost
		Data.changed(player)
		touched(player)
		return true, { trap = trap.id, traps = garden.traps, passChance = GardenDefs.passChance(garden.traps) }
	end)

	Actions.register("garden.setRaids", function(player, args)
		local profile = loaded(player)
		if not profile or typeof(args.on) ~= "boolean" then
			return false, "bad request"
		end
		local garden = profile.garden
		if args.on and garden.raidsOff == true then
			garden.raidsOnAt = os.time()
		end
		garden.raidsOff = not args.on
		Data.changed(player)
		touched(player, true) -- written at once so other servers see the sign quickly
		return true, { raidsOn = args.on, canRaidAt = if args.on then num(garden.raidsOnAt) + GardenDefs.Raid.OnWaitSeconds else nil }
	end)

	Actions.register("garden.visitList", function(player, args)
		return exclusive(player, function()
			local rows = {}
			local seen: { [number]: boolean } = {}
			local now = os.time()
			local function add(userId: number, name: string, here: boolean, friend: boolean, snap: any?)
				seen[userId] = true
				local ripe, traps = 0, 0
				if snap then
					for _, plot in snap.plots do
						ripe += if typeof(plot) == "table" and num(plot.readyAt) <= now then 1 else 0
					end
					traps = #snap.traps
				end
				table.insert(rows, { userId = userId, name = name, here = here, friend = friend, hasGarden = snap ~= nil, plants = if snap then #snap.plots else 0, ripe = ripe, traps = traps, raidsOn = snap ~= nil and snap.raidsOff ~= true })
			end
			for _, other in Players:GetPlayers() do
				if other ~= player then
					local theirs = Data.get(other)
					add(other.UserId, other.DisplayName, true, isFriend(player, other.UserId), if theirs then buildSnap(other, theirs) else nil)
				end
			end
			local ok, friends = pcall(function()
				return player:GetFriendsOnline(20)
			end)
			if ok and typeof(friends) == "table" then
				for _, friend in friends do
					local userId = typeof(friend) == "table" and friend.VisitorId
					if typeof(userId) == "number" and userId ~= player.UserId and not seen[userId] then
						add(userId, cleanName(friend.DisplayName or friend.UserName), false, true, readSnap(userId, false))
					end
				end
			end
			-- FALLBACK (review finding 7): it is not certain that the server can read a player's
			-- online friends. The client may send friend user ids it knows; each one is checked
			-- with IsFriendsWith here, so a made-up id gets nowhere.
			if typeof(args.friends) == "table" then
				local checked = 0
				for _, value in args.friends do
					checked += 1
					if checked > 50 then
						break
					end
					local userId = targetId(player, value)
					if userId and not seen[userId] and isFriend(player, userId) then
						local snap = readSnap(userId, false)
						add(userId, cleanName(snap and snap.name), false, true, snap)
					end
				end
			end
			visitSet[player] = seen
			return true, { players = rows }
		end)
	end)

	-- Shared checks for water and gift: a real friend with a garden, and saving is working.
	local function friendVisit(player: Player, args: { [string]: any }): (number?, any)
		local target = targetId(player, args.userId)
		if not target then
			return nil, "bad request"
		elseif not Data.isSaved(player) or not inboxStore then
			return nil, CLOSED
		elseif not isFriend(player, target) then
			return nil, "Only friends can do that"
		end
		local snap = readSnap(target, false)
		if not snap then
			return nil, "They haven't started a garden yet"
		end
		return target, snap
	end

	Actions.register("garden.water", function(player, args)
		return exclusive(player, function()
			local target, snap = friendVisit(player, args)
			local profile = loaded(player)
			if not target or not profile then
				return false, if target then LOADING else snap
			end
			local fresh = function()
				return { day = today(), count = 0 }
			end
			if dayTable(profile.garden, "watered", fresh).count >= GardenDefs.Water.PerVisitorPerDay then
				return false, "Your watering can is empty until tomorrow"
			end
			local growing = false
			for _, plot in snap.plots do
				growing = growing or (typeof(plot) == "table" and num(plot.readyAt) > os.time())
			end
			if not growing then
				return false, "Nothing there needs water right now"
			end
			local refused = ""
			local ok = inboxUpdate(target, function(record)
				refused = ""
				if #record.events >= INBOX_MAX then
					refused = "That garden is very busy right now. Try again in a minute!"
				elseif num(record.water) >= GardenDefs.Water.PerGardenPerDay then
					refused = "That garden is soaked for today!"
				else
					record.water = num(record.water) + 1
					table.insert(record.events, { t = "water", from = player.UserId, name = player.DisplayName, at = os.time() })
				end
				return refused == ""
			end)
			profile = loaded(player)
			if not ok or not profile then
				return false, CLOSED
			elseif refused ~= "" then
				return false, refused
			end
			local watered = dayTable(profile.garden, "watered", fresh)
			watered.count += 1
			profile.coins = math.floor(num(profile.coins) + GardenDefs.Water.ThanksCoins)
			Data.changed(player)
			local owner = Players:GetPlayerByUserId(target)
			if owner then
				task.spawn(merge, owner)
			end
			return true, { watersLeft = GardenDefs.Water.PerVisitorPerDay - watered.count, coins = GardenDefs.Water.ThanksCoins, minutes = GardenDefs.Water.Seconds / 60 }
		end)
	end)

	Actions.register("garden.gift", function(player, args)
		return exclusive(player, function()
			local chosen: any = nil
			for _, gift in GardenDefs.Gifts do
				if gift.id == args.gift then
					chosen = gift
				end
			end
			if not chosen then
				return false, "bad request"
			end
			local target, snap = friendVisit(player, args)
			local profile = loaded(player)
			if not target or not profile then
				return false, if target then LOADING else snap
			end
			local fresh = function()
				return { day = today(), to = {} }
			end
			local targetKey = tostring(target)
			if dayTable(profile.garden, "gifted", fresh).to[targetKey] then
				return false, "You already sent them a gift today"
			end
			local refused = ""
			local ok = inboxUpdate(target, function(record)
				refused = ""
				if #record.events >= INBOX_MAX then
					refused = "That garden is very busy right now. Try again in a minute!"
				elseif num(record.gifts) >= GardenDefs.GiftsPerGardenPerDay then
					refused = "Their gift pile is full for today!"
				else
					record.gifts = num(record.gifts) + 1
					table.insert(record.events, { t = "gift", from = player.UserId, name = player.DisplayName, at = os.time(), gift = chosen.id })
				end
				return refused == ""
			end)
			profile = loaded(player)
			if not ok or not profile then
				return false, CLOSED
			elseif refused ~= "" then
				return false, refused
			end
			dayTable(profile.garden, "gifted", fresh).to[targetKey] = true
			Data.changed(player)
			local owner = Players:GetPlayerByUserId(target)
			if owner then
				task.spawn(merge, owner)
			end
			return true, { gift = chosen.id, name = chosen.name }
		end)
	end)

	Actions.register("garden.raidPreview", function(player, args)
		return exclusive(player, function()
			local target = targetId(player, args.userId)
			local profile = loaded(player)
			if not target or not profile then
				return false, "bad request"
			elseif not Data.isSaved(player) or not inboxStore then
				return false, CLOSED
			end
			local block = raidBlock(profile)
			if block then
				return false, block
			end
			local revenge = revengeEntry(profile.garden, target) ~= nil
			local visits = visitSet[player]
			if not revenge and not (visits and visits[target]) then
				return false, "You can only raid players from your visit list"
			end
			local snap = readSnap(target, true)
			if not snap then
				return false, "They haven't started a garden yet"
			elseif snap.raidsOff == true then
				return false, "That garden has a No Raids sign up. Maybe water it instead?"
			elseif num(snap.value) < 1 / GardenDefs.Raid.PerRaid then
				return false, "Nothing worth nibbling there right now"
			end
			previews[player] = { target = target, at = os.clock(), snap = snap }
			local traps = {}
			for _, id in snap.traps do
				local trap = GardenDefs.trap(id)
				if trap then
					table.insert(traps, { id = trap.id, name = trap.name, catch = trap.catch })
				end
			end
			local raided = loaded(player)
			return true, {
				userId = target,
				name = cleanName(snap.name),
				traps = traps,
				passChance = GardenDefs.passChance(snap.traps), -- percent; the raid rolls each trap's own catch chance
				maxLoot = math.floor(num(snap.value) * GardenDefs.Raid.PerRaid),
				revenge = revenge,
				alreadyToday = raided ~= nil and raided.garden.raided.targets[tostring(target)] == true,
				validSeconds = GardenDefs.Raid.PreviewSeconds,
			}
		end)
	end)

	Actions.register("garden.raid", function(player, args)
		return exclusive(player, function()
			local target = targetId(player, args.userId)
			if not target then
				return false, "bad request"
			end
			return raid(player, target, nil)
		end)
	end)

	Actions.register("garden.revenge", function(player, args)
		return exclusive(player, function()
			local profile = loaded(player)
			local index = args.index
			if not profile or typeof(index) ~= "number" or index % 1 ~= 0 then
				return false, "bad request"
			end
			local entry = profile.garden.raidLog[index]
			if typeof(entry) ~= "table" or typeof(entry.from) ~= "number" or entry.from == player.UserId then
				return false, "bad request"
			elseif entry.revenged == true or entry.caught == true or num(entry.loot) <= 0 then
				return false, "No revenge waiting for that one"
			end
			return raid(player, entry.from, entry)
		end)
	end)
end

return Garden
