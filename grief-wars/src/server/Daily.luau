--!strict
-- Daily systems: login streak, daily spin, bounties and the restocking coin shop.
-- Every clock here is the server's os.time() (UTC). Nothing is read from the player's device.
-- Nothing in this file touches Robux.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GardenDefs = require(ReplicatedStorage.Shared.GardenDefs)
local Actions = require(script.Parent.Actions)
local Data = require(script.Parent.Data)
local Progress = require(script.Parent.Progress)

local Daily = {}

local rng = Random.new()

local function today(): number
	return GardenDefs.dayOf(os.time())
end

local function secondsToReset(): number
	return (today() + 1) * GardenDefs.DAY - os.time()
end

local function secondsToRestock(): number
	return (GardenDefs.blockOf(os.time()) + 1) * GardenDefs.ShopPeriod - os.time()
end

local function num(value: any): number
	return if typeof(value) == "number" and value == value then value else 0
end

----------------------------------------------------------------------
-- Bounties and shop stock: picked with a seeded Random, so they can be rebuilt any time
----------------------------------------------------------------------

local bountyById: { [string]: any } = {}
for _, bounty in GardenDefs.Bounties do
	bountyById[bounty.id] = bounty
end

local function shuffled(list: { any }, seed: number): { any }
	local picker = Random.new(seed % 2147483647)
	local copy = table.clone(list)
	for i = #copy, 2, -1 do
		local j = picker:NextInteger(1, i)
		copy[i], copy[j] = copy[j], copy[i]
	end
	return copy
end

-- Three bounties for this player and day, each from a different event.
local function pickBounties(day: number, userId: number): { any }
	local picked = {}
	local usedEvents: { [string]: boolean } = {}
	for _, bounty in shuffled(GardenDefs.Bounties, day * 7919 + math.abs(userId)) do
		if not usedEvents[bounty.event] then
			usedEvents[bounty.event] = true
			table.insert(picked, { id = bounty.id, progress = 0, claimed = false })
			if #picked >= GardenDefs.BountiesPerDay then
				break
			end
		end
	end
	return picked
end

local stockCache = { block = -1, offers = {} :: { any } }

-- The shop stock of a block: the same for everyone, in every server.
local function stock(block: number): { any }
	if stockCache.block ~= block then
		local offers = {}
		for i, offer in shuffled(GardenDefs.ShopPool, block) do
			if i > GardenDefs.ShopSlots then
				break
			end
			table.insert(offers, offer)
		end
		stockCache = { block = block, offers = offers }
	end
	return stockCache.offers
end

----------------------------------------------------------------------
-- Bringing a profile up to the current day and shop block
----------------------------------------------------------------------

-- Returns true when something changed.
local function refresh(player: Player, profile: Data.Profile): boolean
	local daily = profile.daily
	local day = today()
	local changed = false

	-- Login streak. One missed day is forgiven (the streak pauses); two or more start again.
	local last = num(daily.lastLogin)
	if last > day then
		last = 0 -- an old or broken value; never trust it
	end
	if last ~= day then
		local gap = day - last
		if last > 0 and (gap == 1 or gap == 2) then
			daily.streak = math.max(0, math.floor(num(daily.streak))) + 1
		else
			daily.streak = 1
		end
		daily.lastLogin = day
		changed = true
	end

	if daily.bountyDay ~= day or typeof(daily.bounties) ~= "table" then
		daily.bountyDay = day
		daily.bounties = pickBounties(day, player.UserId)
		changed = true
	end

	local block = GardenDefs.blockOf(os.time())
	if daily.shopBlock ~= block or typeof(daily.shopBought) ~= "table" then
		daily.shopBlock = block
		daily.shopBought = {}
		changed = true
	end

	if typeof(daily.extraSpins) ~= "table" or daily.extraSpins.day ~= day then
		daily.extraSpins = { day = day, count = 0 }
		changed = true
	end
	return changed
end

-- The profile, refreshed. Every action starts here.
local function current(player: Player): Data.Profile?
	local profile = Data.get(player)
	if profile and refresh(player, profile) then
		Data.changed(player)
	end
	return profile
end

local function loginRewards(streak: number): { GardenDefs.Reward }
	return GardenDefs.Login[math.clamp(streak, 1, #GardenDefs.Login)]
end

local function describeAll(rewards: { GardenDefs.Reward }): { string }
	local texts = {}
	for _, reward in rewards do
		table.insert(texts, GardenDefs.describe(reward))
	end
	return texts
end

local function bountyRows(profile: Data.Profile): { any }
	local rows = {}
	for _, entry in profile.daily.bounties do
		local def = typeof(entry) == "table" and bountyById[entry.id]
		if def then
			local progress = math.clamp(num(entry.progress), 0, def.target)
			table.insert(rows, {
				id = def.id,
				text = def.text,
				event = def.event,
				target = def.target,
				progress = progress,
				coins = def.coins,
				claimed = entry.claimed == true,
				ready = entry.claimed ~= true and progress >= def.target,
			})
		end
	end
	return rows
end

local function spinOdds(): { any }
	local odds = {}
	for _, entry in GardenDefs.Spin.Table do
		table.insert(odds, { id = entry.id, name = entry.name, percent = entry.percent })
	end
	return odds
end

local function shopRows(profile: Data.Profile): { any }
	local rows = {}
	for _, offer in stock(profile.daily.shopBlock) do
		table.insert(rows, {
			id = offer.id,
			name = offer.name,
			price = offer.price,
			limit = offer.limit,
			bought = math.max(0, num(profile.daily.shopBought[offer.id])),
			reward = offer.reward,
		})
	end
	return rows
end

----------------------------------------------------------------------
-- Start
----------------------------------------------------------------------

function Daily.start()
	Data.onLoaded(function(player, profile)
		if refresh(player, profile) then
			Data.changed(player)
		end
	end)

	-- A small summary for the HUD badge. Read-only: it never changes the profile.
	Data.addView(function(_player, profile, view)
		local daily = profile.daily
		local day = today()
		local bountiesReady = 0
		if daily.bountyDay == day and typeof(daily.bounties) == "table" then
			for _, row in bountyRows(profile) do
				if row.ready then
					bountiesReady += 1
				end
			end
		end
		local loginReady = daily.loginClaimed ~= day
		local spinReady = daily.lastSpin ~= day
		view.dailyView = {
			loginReady = loginReady,
			spinReady = spinReady,
			bountiesReady = bountiesReady,
			ready = bountiesReady + (if loginReady then 1 else 0) + (if spinReady then 1 else 0),
			resetAt = (day + 1) * GardenDefs.DAY,
			restockAt = (GardenDefs.blockOf(os.time()) + 1) * GardenDefs.ShopPeriod,
		}
	end)

	Progress.listen(function(player, event, amount)
		if typeof(amount) ~= "number" or amount ~= amount or amount <= 0 then
			return
		end
		local profile = current(player)
		if not profile then
			return
		end
		local changed = false
		for _, entry in profile.daily.bounties do
			local def = typeof(entry) == "table" and bountyById[entry.id]
			if def and def.event == event and entry.claimed ~= true and num(entry.progress) < def.target then
				entry.progress = math.min(def.target, num(entry.progress) + math.floor(amount))
				changed = true
			end
		end
		if changed then
			Data.changed(player)
		end
	end)

	Actions.register("daily.get", function(player, _args)
		local profile = current(player)
		if not profile then
			return false, "Still loading, try again in a moment"
		end
		local daily = profile.daily
		local day = today()
		local ladder = {}
		for index, rewards in GardenDefs.Login do
			table.insert(ladder, { day = index, rewards = rewards, text = describeAll(rewards) })
		end
		return true, {
			now = os.time(),
			secondsToReset = secondsToReset(),
			secondsToRestock = secondsToRestock(),
			login = {
				streak = daily.streak,
				ladderDay = math.clamp(daily.streak, 1, #GardenDefs.Login),
				ready = daily.loginClaimed ~= day,
				ladder = ladder,
			},
			spin = {
				freeReady = daily.lastSpin ~= day,
				coinPrice = GardenDefs.Spin.CoinPrice,
				ticketPrice = GardenDefs.Spin.TicketPrice,
				extraLeft = math.max(0, GardenDefs.Spin.ExtraPerDay - num(daily.extraSpins.count)),
				odds = spinOdds(),
			},
			bounties = bountyRows(profile),
		}
	end)

	Actions.register("daily.claimLogin", function(player, _args)
		local profile = current(player)
		if not profile then
			return false, "Still loading, try again in a moment"
		end
		local daily = profile.daily
		local day = today()
		if daily.loginClaimed == day then
			return false, "Already claimed today. Come back tomorrow for a bigger one!"
		end
		daily.loginClaimed = day
		local got = {}
		for _, reward in loginRewards(daily.streak) do
			table.insert(got, GardenDefs.give(profile, reward))
		end
		Data.changed(player)
		return true, { streak = daily.streak, rewards = got, text = describeAll(got) }
	end)

	Actions.register("daily.spin", function(player, args)
		local profile = current(player)
		if not profile then
			return false, "Still loading, try again in a moment"
		end
		local daily = profile.daily
		local day = today()
		local paid = "free"
		-- VIP gives one more free spin a day (the Store refuses this where paid random items are restricted).
		local vipSpins = 0
		local storeModule = script.Parent:FindFirstChild("Store")
		if storeModule and storeModule:IsA("ModuleScript") then
			local ok, extra = pcall(function()
				return (require :: any)(storeModule).extraDailySpins(player)
			end)
			vipSpins = if ok and typeof(extra) == "number" then extra else 0
		end
		if daily.lastSpin == day and vipSpins > 0 and daily.vipSpin ~= day then
			daily.vipSpin = day
			paid = "vip"
		elseif daily.lastSpin == day then
			-- The free spin is used: an extra one costs a spin ticket or coins. Never Robux.
			local pay = args.pay
			if pay ~= "ticket" and pay ~= "coins" then
				return false, "Free spin used. Spin again with a ticket or coins?"
			end
			if num(daily.extraSpins.count) >= GardenDefs.Spin.ExtraPerDay then
				return false, "The wheel is dizzy. More spins tomorrow!"
			end
			if pay == "ticket" then
				-- Spin tickets can come from the paid pass track, so a ticket spin is a paid random
				-- reward: refused where the platform says those are restricted.
				local restricted = false
				if storeModule and storeModule:IsA("ModuleScript") then
					local ok, answer = pcall(function()
						return (require :: any)(storeModule).isRestricted(player)
					end)
					restricted = ok and answer == true
				end
				if restricted then
					return false, "Ticket spins are not available for your account. Your free daily spin still is."
				end
				if num(profile.spinTickets) < GardenDefs.Spin.TicketPrice then
					return false, "No spin tickets left"
				end
				profile.spinTickets -= GardenDefs.Spin.TicketPrice
			else
				if num(profile.coins) < GardenDefs.Spin.CoinPrice then
					return false, "Not enough coins"
				end
				profile.coins -= GardenDefs.Spin.CoinPrice
			end
			daily.extraSpins.count = num(daily.extraSpins.count) + 1
			paid = pay
		else
			daily.lastSpin = day
		end
		-- The roll uses the same table the screen shows.
		local entry = GardenDefs.pick(GardenDefs.Spin.Table, rng:NextNumber() * 100)
		local got = GardenDefs.give(profile, entry.reward)
		Data.changed(player)
		return true, {
			id = entry.id,
			name = entry.name,
			percent = entry.percent,
			reward = got,
			text = GardenDefs.describe(got),
			duplicate = got ~= entry.reward,
			paid = paid,
			extraLeft = math.max(0, GardenDefs.Spin.ExtraPerDay - num(daily.extraSpins.count)),
			odds = spinOdds(),
		}
	end)

	Actions.register("daily.claimBounty", function(player, args)
		local profile = current(player)
		if not profile or typeof(args.id) ~= "string" then
			return false, "bad request"
		end
		for _, entry in profile.daily.bounties do
			if typeof(entry) == "table" and entry.id == args.id then
				local def = bountyById[entry.id]
				if not def then
					break
				end
				if entry.claimed == true then
					return false, "Already claimed"
				end
				if num(entry.progress) < def.target then
					return false, "Not finished yet"
				end
				entry.claimed = true
				profile.coins = math.floor(num(profile.coins) + def.coins)
				Data.changed(player)
				return true, { id = def.id, coins = def.coins }
			end
		end
		return false, "That bounty is not on today's list"
	end)

	Actions.register("shop.get", function(player, _args)
		local profile = current(player)
		if not profile then
			return false, "Still loading, try again in a moment"
		end
		return true, { block = profile.daily.shopBlock, secondsToRestock = secondsToRestock(), offers = shopRows(profile) }
	end)

	Actions.register("shop.buy", function(player, args)
		local profile = current(player)
		if not profile or typeof(args.id) ~= "string" then
			return false, "bad request"
		end
		local daily = profile.daily
		local offer: any = nil
		for _, candidate in stock(daily.shopBlock) do
			if candidate.id == args.id then
				offer = candidate
				break
			end
		end
		if not offer then
			return false, "The shop just restocked. Have a look at the new shelf!"
		end
		local bought = math.max(0, num(daily.shopBought[offer.id]))
		if bought >= offer.limit then
			return false, "Sold out for you until the next restock"
		end
		if num(profile.coins) < offer.price then
			return false, "Not enough coins"
		end
		profile.coins = math.floor(profile.coins - offer.price)
		daily.shopBought[offer.id] = bought + 1
		local got = GardenDefs.give(profile, offer.reward)
		Data.changed(player)
		return true, { id = offer.id, reward = got, text = GardenDefs.describe(got), bought = bought + 1, limit = offer.limit }
	end)
end

return Daily
