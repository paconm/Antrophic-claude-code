--!strict
-- The shop catalogue: passes, Robux products, cosmetics, capsules and shard prices.
-- Data only (plus two tiny lookups), no Roblox calls, so it can be checked outside Studio.
-- The server (Store.luau) decides everything; the client reads this only to draw the shop.
-- Explained for the owner in docs/STORE.md.
--
-- Rules this file must keep:
--   * Cosmetics never change gameplay.
--   * Every odds table is in percent and sums to exactly 100.
--   * Nothing here has a time limit, a stock count or a countdown. Do not add any.
--   * Coins cannot be bought with Robux (decision). There is no coin product on purpose.

local StoreDefs = {}

export type Pass = { key: string, id: number, name: string, desc: string, random: boolean }
export type Product = { key: string, id: number, name: string, desc: string, random: boolean, rarity: string?, capsules: number? }
export type Cosmetic = { id: string, name: string, category: string, rarity: string, source: string? }
export type Capsule = {
	kind: string,
	name: string,
	coinPrice: number?, -- coins per opening (coin capsule only)
	odds: { [string]: number }, -- percent per rarity, sums to 100
	maxPerOpen: number,
}

----------------------------------------------------------------------
-- Game passes. id 0 = not created in the Creator Dashboard yet: nobody owns it, nobody can buy it.
-- random = true: the pass changes something random, so it is switched off and hidden where
-- PolicyService says paid random items are restricted.
----------------------------------------------------------------------
StoreDefs.Passes = {
	{ key = "LegendaryPass", id = 0, random = false, name = "Legendary Pass", desc = "Pick any Legendary item at the start of a round, without the 3 wins first. Every Legendary still has a counter." },
	{ key = "MythicPass", id = 0, random = false, name = "Mythic Pass", desc = "Pick any Mythic item at the start of a round, without the 10-win streak first. Every Mythic still has a counter." },
	{ key = "VIP", id = 0, random = false, name = "VIP", desc = "A VIP tag, the Fancy Pants trail, 1 extra free daily spin and 20% more coins from rounds. No extra power in a round." },
	{ key = "Luck2x", id = 0, random = true, name = "2x Luck", desc = "Doubles your Epic, Legendary and Mythic chances on the round spin. The spin screen always shows your real chances." },
	{ key = "ExtraReroll", id = 0, random = true, name = "Extra Reroll", desc = "Once per round, swap your 3 item choices for 3 new ones of the same rarity." },
} :: { Pass }

-- What VIP gives, as numbers.
StoreDefs.VIP = {
	CoinBonus = 0.20, -- share of round coins added on top
	ExtraDailySpins = 1, -- switched off where paid random items are restricted
	Trail = "trail_vip",
}

----------------------------------------------------------------------
-- Developer products (can be bought more than once). id 0 = not created yet.
-- The three Direct* products are price tiers: one product per rarity pays for ONE item of
-- that rarity, chosen in our own confirm step before Roblox's prompt opens.
----------------------------------------------------------------------
StoreDefs.Products = {
	{ key = "DirectLegendary", id = 0, random = false, rarity = "Legendary", name = "Legendary item", desc = "Own one Legendary item of your choice forever." },
	{ key = "DirectMythic", id = 0, random = false, rarity = "Mythic", name = "Mythic item", desc = "Own one Mythic item of your choice forever." },
	{ key = "DirectDivine", id = 0, random = false, rarity = "Divine", name = "Divine item", desc = "Own one Divine item of your choice forever. Divine items can only be bought." },
	{ key = "PaidPass", id = 0, random = false, name = "Battle pass: paid track", desc = "Opens the paid reward track for this season." },
	{ key = "CapsuleRobux1", id = 0, random = true, capsules = 1, name = "1 Mega Capsule", desc = "One Mega Capsule with a random cosmetic. The chances are shown before you buy." },
	{ key = "CapsuleRobux10", id = 0, random = true, capsules = 10, name = "10 Mega Capsules", desc = "Ten Mega Capsules, each with a random cosmetic. The chances are shown before you buy." },
} :: { Product }

-- How long our own confirm step stays valid before the Roblox prompt must be finished.
StoreDefs.IntentSeconds = 60
StoreDefs.ReceiptsKept = 50

----------------------------------------------------------------------
-- Cosmetics. No gameplay effect, ever. `source` marks ones that are not in capsules or the
-- shard/coin shop ("vip" = comes with the VIP pass, "garden" = grown in the Grief Garden,
-- "daily" = daily spin prize, "pass" = battle pass reward; pass rewards are made on demand,
-- see the CosmeticById lookup below).
----------------------------------------------------------------------
StoreDefs.Categories = { "skin", "trail", "grief", "fall", "emote", "hat" }
StoreDefs.CategoryNames = { skin = "Skins", trail = "Trails", grief = "Grief effects", fall = "Fall animations", emote = "Emotes", hat = "Hats" }
StoreDefs.CosmeticRarities = { "Common", "Rare", "Epic", "Legendary" }

-- Which categories can be SEEN on a character today. Everything else is "coming soon":
--   * it cannot be bought or swapped for shards directly (the server refuses, the shop says so);
--   * a random prize (capsule, garden, daily spin, battle pass) is still handed out and kept,
--     marked "Wearable in a later update", so no odds table had to change.
-- Add a category here when its look is built (see Store.luau, applyLook).
StoreDefs.LiveCategories = { trail = true } :: { [string]: boolean }
StoreDefs.LaterText = "Wearable in a later update"

-- Trail colours as hex (start, end). A trail without an entry gets a colour made from its id.
StoreDefs.TrailColors = {
	trail_crumbs = { "C68A4A", "F2D7A6" },
	trail_bubbles = { "9FE3FF", "FFFFFF" },
	trail_muddy_boots = { "6B4A2B", "A07A4F" },
	trail_rubber_ducks = { "FFD83A", "FF9E1F" },
	trail_spaghetti = { "F2C46B", "D9452B" },
	trail_confetti = { "FF5AA5", "5AC8FF" },
	trail_rainbow_snail = { "7CE04A", "B06CFF" },
	trail_tiny_tornado = { "C9D3E0", "6F86A6" },
	trail_comet_cheese = { "FFE14A", "FF7A1F" },
	trail_vip = { "FFD23A", "FFFFFF" },
	trail_melon_sparkle = { "FF6F91", "7CE04A" },
} :: { [string]: { string } }

function StoreDefs.wearable(cosmetic: Cosmetic?): boolean
	return cosmetic ~= nil and StoreDefs.LiveCategories[cosmetic.category] == true
end

StoreDefs.Cosmetics = {
	-- Skins ---------------------------------------------------------------
	{ id = "skin_cardboard_knight", name = "Cardboard Knight", category = "skin", rarity = "Common" },
	{ id = "skin_sock_puppet", name = "Sock Puppet", category = "skin", rarity = "Common" },
	{ id = "skin_pyjama_hero", name = "Pyjama Hero", category = "skin", rarity = "Common" },
	{ id = "skin_traffic_cone", name = "Traffic Cone Tim", category = "skin", rarity = "Rare" },
	{ id = "skin_grumpy_toast", name = "Grumpy Toast", category = "skin", rarity = "Rare" },
	{ id = "skin_disco_potato", name = "Disco Potato", category = "skin", rarity = "Rare" },
	{ id = "skin_wizard_duck", name = "Wizard Duck", category = "skin", rarity = "Epic" },
	{ id = "skin_robo_grandma", name = "Robo Grandma", category = "skin", rarity = "Epic" },
	{ id = "skin_golden_goose_king", name = "Golden Goose King", category = "skin", rarity = "Legendary" },
	-- Trails --------------------------------------------------------------
	{ id = "trail_crumbs", name = "Cookie Crumbs", category = "trail", rarity = "Common" },
	{ id = "trail_bubbles", name = "Bath Bubbles", category = "trail", rarity = "Common" },
	{ id = "trail_muddy_boots", name = "Muddy Boots", category = "trail", rarity = "Common" },
	{ id = "trail_rubber_ducks", name = "Rubber Duck Parade", category = "trail", rarity = "Rare" },
	{ id = "trail_spaghetti", name = "Spaghetti Trail", category = "trail", rarity = "Rare" },
	{ id = "trail_confetti", name = "Confetti Cannon", category = "trail", rarity = "Rare" },
	{ id = "trail_rainbow_snail", name = "Rainbow Snail Slime", category = "trail", rarity = "Epic" },
	{ id = "trail_tiny_tornado", name = "Tiny Tornado", category = "trail", rarity = "Epic" },
	{ id = "trail_comet_cheese", name = "Comet of Cheese", category = "trail", rarity = "Legendary" },
	{ id = "trail_vip", name = "Fancy Pants Trail", category = "trail", rarity = "Epic", source = "vip" },
	-- Grief effects (what shows when you grief someone) ------------------------
	{ id = "grief_boing", name = "Big Boing", category = "grief", rarity = "Common" },
	{ id = "grief_sad_trombone", name = "Sad Trombone", category = "grief", rarity = "Common" },
	{ id = "grief_dust_poof", name = "Dust Poof", category = "grief", rarity = "Common" },
	{ id = "grief_pie_splat", name = "Pie Splat", category = "grief", rarity = "Rare" },
	{ id = "grief_rubber_chicken", name = "Rubber Chicken Honk", category = "grief", rarity = "Rare" },
	{ id = "grief_bye_bye_balloons", name = "Bye-Bye Balloons", category = "grief", rarity = "Rare" },
	{ id = "grief_firework_oops", name = "Firework Oops", category = "grief", rarity = "Epic" },
	{ id = "grief_giant_thumbs_down", name = "Giant Thumbs Down", category = "grief", rarity = "Epic" },
	{ id = "grief_marching_band", name = "Marching Band Send-Off", category = "grief", rarity = "Legendary" },
	-- Fall animations (how you look when you fall) -------------------------------
	{ id = "fall_flailing_arms", name = "Flailing Arms", category = "fall", rarity = "Common" },
	{ id = "fall_starfish", name = "Starfish", category = "fall", rarity = "Common" },
	{ id = "fall_sitting_down", name = "Sitting Down Politely", category = "fall", rarity = "Common" },
	{ id = "fall_belly_flop", name = "Belly Flop", category = "fall", rarity = "Rare" },
	{ id = "fall_swimming", name = "Swimming in Air", category = "fall", rarity = "Rare" },
	{ id = "fall_spinning_top", name = "Spinning Top", category = "fall", rarity = "Rare" },
	{ id = "fall_tea_time", name = "Tea Time on the Way Down", category = "fall", rarity = "Epic" },
	{ id = "fall_superhero_almost", name = "Almost a Superhero", category = "fall", rarity = "Epic" },
	{ id = "fall_nap", name = "Mid-Air Nap", category = "fall", rarity = "Legendary" },
	-- Emotes --------------------------------------------------------------
	{ id = "emote_wiggle", name = "The Wiggle", category = "emote", rarity = "Common" },
	{ id = "emote_tiny_clap", name = "Tiny Clap", category = "emote", rarity = "Common" },
	{ id = "emote_shrug", name = "Big Shrug", category = "emote", rarity = "Common" },
	{ id = "emote_chicken_walk", name = "Chicken Walk", category = "emote", rarity = "Rare" },
	{ id = "emote_floor_inspector", name = "Floor Inspector", category = "emote", rarity = "Rare" },
	{ id = "emote_noodle_arms", name = "Noodle Arms", category = "emote", rarity = "Rare" },
	{ id = "emote_victory_nap", name = "Victory Nap", category = "emote", rarity = "Epic" },
	{ id = "emote_robot_reboot", name = "Robot Reboot", category = "emote", rarity = "Epic" },
	{ id = "emote_one_duck_band", name = "One-Duck Band", category = "emote", rarity = "Legendary" },
	-- Prizes from the garden and the daily spin (ids must match GardenDefs) ----------
	{ id = "trail_melon_sparkle", name = "Melon Sparkle Trail", category = "trail", rarity = "Epic", source = "garden" },
	{ id = "skin_cactus_tophat", name = "Cactus Top Hat", category = "skin", rarity = "Epic", source = "garden" },
	{ id = "hat_wobbly_crown", name = "Wobbly Crown", category = "hat", rarity = "Legendary", source = "daily" },
} :: { Cosmetic }

----------------------------------------------------------------------
-- Capsules. Both draw from the same pool: every cosmetic without a `source`.
-- First the rarity is rolled with the table below, then every cosmetic of that rarity is
-- equally likely. A cosmetic you already own turns into shards (DuplicateShards).
----------------------------------------------------------------------
StoreDefs.Capsules = {
	coin = {
		kind = "coin",
		name = "Goofy Capsule",
		coinPrice = 250,
		odds = { Common = 60, Rare = 30, Epic = 8.5, Legendary = 1.5 },
		maxPerOpen = 10,
	},
	robux = {
		kind = "robux",
		name = "Mega Capsule",
		odds = { Common = 40, Rare = 38, Epic = 17, Legendary = 5 },
		maxPerOpen = 10,
	},
} :: { [string]: Capsule }

-- "any" shards given for a duplicate, by the rarity of the duplicate.
StoreDefs.DuplicateShards = { Common = 2, Rare = 5, Epic = 15, Legendary = 40 }

-- Fixed prices: pick the exact cosmetic you want, no luck involved. Open to everyone.
StoreDefs.CosmeticShardPrice = { Common = 10, Rare = 25, Epic = 60, Legendary = 150 }
StoreDefs.CosmeticCoinPrice = { Common = 400, Rare = 1000, Epic = 3000, Legendary = 9000 }

-- The slow free road to items: "any" shards unlock one Legendary or Mythic item for good.
-- Divine items are never sold for shards or coins.
StoreDefs.ItemShardPrice = { Legendary = 400, Mythic = 1200 }

-- Where paid random items are restricted, a Mega Capsule that still reaches the player
-- (bought before the rule applied to them) is swapped for this many "any" shards.
StoreDefs.CapsuleShardValue = 30

-- Owner question (docs/STORE.md): VIP's coin bonus and the paid pass track are a Robux road to
-- coins, and coins open Goofy Capsules. Set this to true to close the Goofy Capsule too for
-- players under the paid-random-items rule (they keep the fixed prices).
StoreDefs.RestrictedBlocksCoinCapsule = false

----------------------------------------------------------------------
-- Lookups
----------------------------------------------------------------------
StoreDefs.CosmeticById = {} :: { [string]: Cosmetic }
StoreDefs.Pool = {} :: { [string]: { Cosmetic } } -- [rarity] = cosmetics a capsule can give

for _, rarity in StoreDefs.CosmeticRarities do
	StoreDefs.Pool[rarity] = {}
end
for _, cosmetic in StoreDefs.Cosmetics do
	assert(StoreDefs.CosmeticById[cosmetic.id] == nil, "duplicate cosmetic id " .. cosmetic.id)
	assert(StoreDefs.Pool[cosmetic.rarity] ~= nil, "unknown cosmetic rarity on " .. cosmetic.id)
	StoreDefs.CosmeticById[cosmetic.id] = cosmetic
	if cosmetic.source == nil then
		table.insert(StoreDefs.Pool[cosmetic.rarity], cosmetic)
	end
end

-- Battle pass cosmetics are named "pass_s<season>_<level>" (levels 10, 20 and 30 of the paid
-- track). They exist for every season without a list: the lookup builds them when asked.
local PASS_COSMETICS = {
	[10] = { category = "trail", name = "Pass Trail" },
	[20] = { category = "grief", name = "Pass Grief Effect" },
	[30] = { category = "skin", name = "Pass Champion Skin" },
}
setmetatable(StoreDefs.CosmeticById :: any, {
	__index = function(_, id: any): Cosmetic?
		if typeof(id) ~= "string" then
			return nil
		end
		local season, level = string.match(id, "^pass_s(%d+)_(%d+)$")
		local kind = level and PASS_COSMETICS[tonumber(level) :: number]
		if not season or not kind then
			return nil
		end
		return { id = id, name = "Season " .. season .. " " .. kind.name, category = kind.category, rarity = "Epic", source = "pass" }
	end,
})

function StoreDefs.pass(key: string): Pass?
	for _, pass in StoreDefs.Passes do
		if pass.key == key then
			return pass
		end
	end
	return nil
end

function StoreDefs.product(key: string): Product?
	for _, product in StoreDefs.Products do
		if product.key == key then
			return product
		end
	end
	return nil
end

-- Picks a rarity from an odds table. roll is a number in [0, 100).
function StoreDefs.pickRarity(odds: { [string]: number }, roll: number): string
	local sum = 0
	for i = #StoreDefs.CosmeticRarities, 1, -1 do
		local rarity = StoreDefs.CosmeticRarities[i]
		sum += odds[rarity] or 0
		if roll < sum then
			return rarity
		end
	end
	return "Common"
end

return StoreDefs
