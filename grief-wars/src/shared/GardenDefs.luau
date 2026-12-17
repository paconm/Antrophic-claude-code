--!strict
-- Data for the Grief Garden and the daily systems. Both the server and the screens read this,
-- so every chance a player sees is the same number the server rolls with.
-- All numbers here are proposals for the owner to tune.
--
-- A "reward" is one of:
--   { kind = "coins", amount }      { kind = "tickets", amount }     { kind = "shards", amount }
--   { kind = "seed", id, amount }   { kind = "trap", id, amount }    { kind = "nothing" }
--   { kind = "cosmetic", id, dupeCoins }   (dupeCoins is paid instead when it is already owned)

local GardenDefs = {}

export type Reward = { kind: string, amount: number?, id: string?, dupeCoins: number?, name: string? }
export type Outcome = { percent: number, reward: Reward }
export type Seed = { id: string, name: string, price: number, growSeconds: number, shopOnly: boolean, yields: { Outcome } }
export type Trap = { id: string, name: string, price: number, catch: number, line: string }

GardenDefs.DAY = 86400

----------------------------------------------------------------------
-- Seeds. `yields` always sums to 100 percent. One 100% coin line = a coin crop (the only kind
-- raiders can nibble). shopOnly seeds appear only in the coin shop; the rest can be bought
-- straight from the planting menu at `price`.
----------------------------------------------------------------------

local MIN, HOUR = 60, 3600

GardenDefs.Seeds = {
	{ id = "giggle_bean", name = "Giggle Bean", price = 15, growSeconds = 10 * MIN, shopOnly = false, yields = {
		{ percent = 100, reward = { kind = "coins", amount = 21 } },
	} },
	{ id = "burp_berry", name = "Burp Berry", price = 30, growSeconds = 30 * MIN, shopOnly = false, yields = {
		{ percent = 100, reward = { kind = "coins", amount = 48 } },
	} },
	{ id = "sock_sprout", name = "Lost Sock Sprout", price = 60, growSeconds = 2 * HOUR, shopOnly = false, yields = {
		{ percent = 100, reward = { kind = "coins", amount = 105 } },
	} },
	{ id = "noodle_tree", name = "Wiggly Noodle Tree", price = 120, growSeconds = 8 * HOUR, shopOnly = false, yields = {
		{ percent = 100, reward = { kind = "coins", amount = 230 } },
	} },
	{ id = "honk_gourd", name = "Honking Gourd", price = 200, growSeconds = 24 * HOUR, shopOnly = false, yields = {
		{ percent = 100, reward = { kind = "coins", amount = 420 } },
	} },
	{ id = "ticket_tulip", name = "Ticket Tulip", price = 120, growSeconds = 6 * HOUR, shopOnly = false, yields = {
		{ percent = 100, reward = { kind = "tickets", amount = 1 } },
	} },
	{ id = "shard_shroom", name = "Shard Shroom", price = 90, growSeconds = 4 * HOUR, shopOnly = false, yields = {
		{ percent = 60, reward = { kind = "shards", amount = 3 } },
		{ percent = 30, reward = { kind = "shards", amount = 6 } },
		{ percent = 10, reward = { kind = "shards", amount = 12 } },
	} },
	{ id = "mystery_melon", name = "Mystery Melon", price = 220, growSeconds = 12 * HOUR, shopOnly = true, yields = {
		{ percent = 50, reward = { kind = "coins", amount = 300 } },
		{ percent = 25, reward = { kind = "tickets", amount = 2 } },
		{ percent = 15, reward = { kind = "shards", amount = 15 } },
		{ percent = 9, reward = { kind = "coins", amount = 700 } },
		{ percent = 1, reward = { kind = "cosmetic", id = "trail_melon_sparkle", name = "Melon Sparkle Trail", dupeCoins = 700 } },
	} },
	{ id = "hat_cactus", name = "Fancy Hat Cactus", price = 350, growSeconds = 24 * HOUR, shopOnly = true, yields = {
		{ percent = 70, reward = { kind = "coins", amount = 500 } },
		{ percent = 25, reward = { kind = "shards", amount = 20 } },
		{ percent = 5, reward = { kind = "cosmetic", id = "skin_cactus_tophat", name = "Cactus Top Hat", dupeCoins = 900 } },
	} },
} :: { Seed }

----------------------------------------------------------------------
-- Garden traps. `catch` is the chance in percent that this trap stops one raid. Traps are
-- never used up. A garden holds each trap at most once.
----------------------------------------------------------------------

GardenDefs.Traps = {
	{ id = "chicken_alarm", name = "Rubber Chicken Alarm", price = 150, catch = 15, line = "stepped on the Rubber Chicken Alarm and ran away giggling" },
	{ id = "banana_moat", name = "Banana Peel Moat", price = 400, catch = 25, line = "slid all the way around the Banana Peel Moat and back out the gate" },
	{ id = "surprise_sprinkler", name = "Surprise Sprinkler", price = 800, catch = 35, line = "got a free shower from the Surprise Sprinkler" },
	{ id = "guard_goose", name = "Grumpy Guard Goose", price = 1500, catch = 45, line = "was politely honked off the lawn by the Grumpy Guard Goose" },
} :: { Trap }

GardenDefs.TrapSlots = 3

----------------------------------------------------------------------
-- Plots
----------------------------------------------------------------------

GardenDefs.StartPlots = 4
GardenDefs.MaxPlots = 12
-- Coin price of plot 5, 6, ... 12.
GardenDefs.PlotPrices = { 200, 400, 700, 1100, 1600, 2200, 3000, 4000 }

----------------------------------------------------------------------
-- Visits
----------------------------------------------------------------------

GardenDefs.Water = {
	PerVisitorPerDay = 5, -- waters one player may give per UTC day, over all gardens
	PerGardenPerDay = 30, -- waters one garden may receive per UTC day
	Seconds = 10 * MIN, -- growth time cut by one water
	ThanksCoins = 5, -- the visitor's thank-you per water
}

-- Gifts are picked from this list. No typed text anywhere. Free for the sender.
GardenDefs.Gifts = {
	{ id = "coin_sack", name = "Tiny Coin Sack", reward = { kind = "coins", amount = 20 } },
	{ id = "bean_snack", name = "Bag of Giggle Beans", reward = { kind = "seed", id = "giggle_bean", amount = 2 } },
	{ id = "shiny_pebble", name = "Very Shiny Pebble", reward = { kind = "shards", amount = 2 } },
	{ id = "high_five", name = "Giant High Five", reward = { kind = "coins", amount = 10 } },
} :: { { id: string, name: string, reward: Reward } }

GardenDefs.GiftsPerGardenPerDay = 10 -- gifts one garden may receive per UTC day

----------------------------------------------------------------------
-- Raids. Always free. Nothing here can be bought, sped up or improved.
----------------------------------------------------------------------

GardenDefs.Raid = {
	DayCap = 0.20, -- most of a day's unharvested coin crop an owner can lose per UTC day
	PerRaid = 0.05, -- one raid's share
	PerRaiderPerDay = 10, -- raids one player may start per UTC day (keeps things calm; not purchasable)
	LogSize = 10,
	OnWaitSeconds = 86400, -- after switching raids back on, a player waits this long before raiding
	PreviewSeconds = 120, -- how long the odds shown by garden.raidPreview stay valid
}

----------------------------------------------------------------------
-- Daily spin. Percent sums to 100. One free spin per UTC day.
----------------------------------------------------------------------

GardenDefs.Spin = {
	CoinPrice = 200, -- an extra spin for coins
	TicketPrice = 1, -- or for spin tickets
	ExtraPerDay = 10, -- extra spins per UTC day
	Table = {
		{ id = "coins_s", name = "40 coins", percent = 30, reward = { kind = "coins", amount = 40 } },
		{ id = "coins_m", name = "75 coins", percent = 25, reward = { kind = "coins", amount = 75 } },
		{ id = "coins_l", name = "150 coins", percent = 15, reward = { kind = "coins", amount = 150 } },
		{ id = "shards_s", name = "5 shards", percent = 12, reward = { kind = "shards", amount = 5 } },
		{ id = "coins_xl", name = "300 coins", percent = 6, reward = { kind = "coins", amount = 300 } },
		{ id = "shards_l", name = "15 shards", percent = 5, reward = { kind = "shards", amount = 15 } },
		{ id = "ticket", name = "1 spin ticket", percent = 4, reward = { kind = "tickets", amount = 1 } },
		{ id = "melon", name = "Mystery Melon seed", percent = 2, reward = { kind = "seed", id = "mystery_melon", amount = 1 } },
		{ id = "jackpot", name = "1000 coins", percent = 0.5, reward = { kind = "coins", amount = 1000 } },
		{ id = "crown", name = "Wobbly Crown", percent = 0.5, reward = { kind = "cosmetic", id = "hat_wobbly_crown", name = "Wobbly Crown", dupeCoins = 500 } },
	} :: { { id: string, name: string, percent: number, reward: Reward } },
}

----------------------------------------------------------------------
-- Login streak. Day 7 repeats for every day after it.
----------------------------------------------------------------------

GardenDefs.Login = {
	{ { kind = "coins", amount = 50 } },
	{ { kind = "coins", amount = 75 } },
	{ { kind = "coins", amount = 100 }, { kind = "seed", id = "sock_sprout", amount = 1 } },
	{ { kind = "coins", amount = 150 } },
	{ { kind = "coins", amount = 150 }, { kind = "tickets", amount = 1 } },
	{ { kind = "coins", amount = 250 }, { kind = "shards", amount = 5 } },
	{ { kind = "coins", amount = 300 }, { kind = "tickets", amount = 2 }, { kind = "shards", amount = 10 } },
} :: { { Reward } }

----------------------------------------------------------------------
-- Bounties. Three per UTC day, each from a different event.
----------------------------------------------------------------------

GardenDefs.BountiesPerDay = 3

GardenDefs.Bounties = {
	{ id = "round_3", event = "round", target = 3, coins = 60, text = "Play 3 rounds" },
	{ id = "round_6", event = "round", target = 6, coins = 120, text = "Play 6 rounds" },
	{ id = "round_10", event = "round", target = 10, coins = 200, text = "Play 10 rounds" },
	{ id = "grief_3", event = "grief", target = 3, coins = 80, text = "Grief 3 players" },
	{ id = "grief_8", event = "grief", target = 8, coins = 180, text = "Grief 8 players" },
	{ id = "grief_15", event = "grief", target = 15, coins = 320, text = "Grief 15 players" },
	{ id = "ghost_1", event = "ghostGrief", target = 1, coins = 70, text = "Grief someone as a ghost" },
	{ id = "ghost_3", event = "ghostGrief", target = 3, coins = 160, text = "Grief 3 players as a ghost" },
	{ id = "win_1", event = "win", target = 1, coins = 120, text = "Win a round" },
	{ id = "win_2", event = "win", target = 2, coins = 220, text = "Win 2 rounds" },
	{ id = "win_3", event = "win", target = 3, coins = 350, text = "Win 3 rounds" },
	{ id = "coins_100", event = "coins", target = 100, coins = 60, text = "Earn 100 coins in rounds" },
	{ id = "coins_300", event = "coins", target = 300, coins = 150, text = "Earn 300 coins in rounds" },
	{ id = "coins_600", event = "coins", target = 600, coins = 260, text = "Earn 600 coins in rounds" },
} :: { { id: string, event: string, target: number, coins: number, text: string } }

----------------------------------------------------------------------
-- Coin shop. Coins only. The stock is ShopSlots offers picked from the pool, the same for
-- every player, and changes every ShopPeriod seconds. `limit` is per player per restock.
----------------------------------------------------------------------

GardenDefs.ShopPeriod = 4 * HOUR
GardenDefs.ShopSlots = 6

GardenDefs.ShopPool = {
	{ id = "s_bean_5", name = "5 Giggle Beans", price = 60, limit = 2, reward = { kind = "seed", id = "giggle_bean", amount = 5 } },
	{ id = "s_berry_3", name = "3 Burp Berries", price = 70, limit = 2, reward = { kind = "seed", id = "burp_berry", amount = 3 } },
	{ id = "s_sock_2", name = "2 Lost Sock Sprouts", price = 95, limit = 2, reward = { kind = "seed", id = "sock_sprout", amount = 2 } },
	{ id = "s_noodle_1", name = "Wiggly Noodle Tree", price = 95, limit = 3, reward = { kind = "seed", id = "noodle_tree", amount = 1 } },
	{ id = "s_gourd_1", name = "Honking Gourd", price = 160, limit = 3, reward = { kind = "seed", id = "honk_gourd", amount = 1 } },
	{ id = "s_tulip_1", name = "Ticket Tulip", price = 100, limit = 2, reward = { kind = "seed", id = "ticket_tulip", amount = 1 } },
	{ id = "s_shroom_2", name = "2 Shard Shrooms", price = 150, limit = 2, reward = { kind = "seed", id = "shard_shroom", amount = 2 } },
	{ id = "s_melon_1", name = "Mystery Melon", price = 220, limit = 2, reward = { kind = "seed", id = "mystery_melon", amount = 1 } },
	{ id = "s_cactus_1", name = "Fancy Hat Cactus", price = 350, limit = 1, reward = { kind = "seed", id = "hat_cactus", amount = 1 } },
	{ id = "t_chicken", name = "Rubber Chicken Alarm", price = 120, limit = 1, reward = { kind = "trap", id = "chicken_alarm", amount = 1 } },
	{ id = "t_banana", name = "Banana Peel Moat", price = 320, limit = 1, reward = { kind = "trap", id = "banana_moat", amount = 1 } },
	{ id = "t_sprinkler", name = "Surprise Sprinkler", price = 650, limit = 1, reward = { kind = "trap", id = "surprise_sprinkler", amount = 1 } },
	{ id = "t_goose", name = "Grumpy Guard Goose", price = 1200, limit = 1, reward = { kind = "trap", id = "guard_goose", amount = 1 } },
	{ id = "k_ticket", name = "Spin Ticket", price = 180, limit = 2, reward = { kind = "tickets", amount = 1 } },
	{ id = "h_shards_5", name = "5 Shards", price = 100, limit = 3, reward = { kind = "shards", amount = 5 } },
	{ id = "h_shards_20", name = "20 Shards", price = 360, limit = 1, reward = { kind = "shards", amount = 20 } },
} :: { { id: string, name: string, price: number, limit: number, reward: Reward } }

----------------------------------------------------------------------
-- Helpers (pure Luau, no Roblox calls except Random in callers)
----------------------------------------------------------------------

local seedById: { [string]: Seed } = {}
for _, seed in GardenDefs.Seeds do
	seedById[seed.id] = seed
end
local trapById: { [string]: Trap } = {}
for _, trap in GardenDefs.Traps do
	trapById[trap.id] = trap
end

function GardenDefs.seed(id: any): Seed?
	return if typeof(id) == "string" then seedById[id] else nil
end

function GardenDefs.trap(id: any): Trap?
	return if typeof(id) == "string" then trapById[id] else nil
end

-- UTC day number and shop block number for a server time.
function GardenDefs.dayOf(now: number): number
	return math.floor(now / GardenDefs.DAY)
end

function GardenDefs.blockOf(now: number): number
	return math.floor(now / GardenDefs.ShopPeriod)
end

-- The coins a raider could nibble from this seed: only plain coin crops count.
function GardenDefs.coinValue(seed: Seed): number
	if #seed.yields == 1 and seed.yields[1].reward.kind == "coins" then
		return seed.yields[1].reward.amount or 0
	end
	return 0
end

-- Picks one entry from a list whose `percent` fields sum to 100. roll is in [0, 100).
function GardenDefs.pick(list: { any }, roll: number): any
	local sum = 0
	for _, entry in list do
		sum += entry.percent
		if roll < sum then
			return entry
		end
	end
	return list[#list]
end

-- The chance in percent that a raider gets past every trap in the list of trap ids.
function GardenDefs.passChance(trapIds: { any }): number
	local pass = 1
	for _, id in trapIds do
		local trap = GardenDefs.trap(id)
		if trap then
			pass *= 1 - trap.catch / 100
		end
	end
	return math.floor(pass * 1000 + 0.5) / 10
end

function GardenDefs.describe(reward: Reward): string
	local amount = reward.amount or 1
	if reward.kind == "coins" then
		return amount .. " coins"
	elseif reward.kind == "tickets" then
		return amount .. (if amount == 1 then " spin ticket" else " spin tickets")
	elseif reward.kind == "shards" then
		return amount .. " shards"
	elseif reward.kind == "seed" then
		local seed = GardenDefs.seed(reward.id)
		return amount .. " x " .. (if seed then seed.name else "seed")
	elseif reward.kind == "trap" then
		local trap = GardenDefs.trap(reward.id)
		return if trap then trap.name else "garden trap"
	elseif reward.kind == "cosmetic" then
		return reward.name or "a new look"
	end
	return "nothing this time"
end

-- Puts a reward into a profile table (server side). Returns what the player actually got,
-- which differs from `reward` only when a cosmetic was already owned.
function GardenDefs.give(profile: { [string]: any }, reward: Reward): Reward
	local amount = math.max(0, math.floor(reward.amount or 1))
	if reward.kind == "coins" then
		profile.coins = math.floor((profile.coins or 0) + amount)
	elseif reward.kind == "tickets" then
		profile.spinTickets = (profile.spinTickets or 0) + amount
	elseif reward.kind == "shards" then
		profile.shards.any = (profile.shards.any or 0) + amount
	elseif reward.kind == "seed" and reward.id and seedById[reward.id] then
		local bag = profile.garden.seeds
		bag[reward.id] = (bag[reward.id] or 0) + amount
	elseif reward.kind == "trap" and reward.id and trapById[reward.id] then
		local bag = profile.garden.trapBag
		bag[reward.id] = (bag[reward.id] or 0) + amount
	elseif reward.kind == "cosmetic" and reward.id then
		if profile.cosmetics.owned[reward.id] then
			local coins = reward.dupeCoins or 0
			profile.coins = math.floor((profile.coins or 0) + coins)
			return { kind = "coins", amount = coins }
		end
		profile.cosmetics.owned[reward.id] = true
	end
	return reward
end

return GardenDefs
