--!strict
-- Shop, passes, Robux receipts, capsules and cosmetics. The catalogue is shared/StoreDefs;
-- the rules are explained in docs/STORE.md. Nothing here has run in Studio yet.
--
-- Ground rules:
--   * The server decides everything. A client only sends a wish.
--   * A Robux purchase is granted exactly once (receipts kept in profile.store.receipts) and
--     only while the profile can be saved.
--   * Where PolicyService restricts paid random items (or the check fails), everything random
--     that Robux can reach is refused here, not just hidden.
--   * No timers, stock counts or "x left" on anything paid. Nothing here touches the garden or raids.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Items = require(ReplicatedStorage.Shared.Items)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StoreDefs = require(ReplicatedStorage.Shared.StoreDefs)
local Actions = require(script.Parent.Actions)
local Data = require(script.Parent.Data)
local Progress = require(script.Parent.Progress)
local Spin = require(script.Parent.Spin)

local Store = {}

type Intent = { kind: string, id: string, product: string, expires: number }

local RARITY_PASS: { [string]: string } = { Legendary = "LegendaryPass", Mythic = "MythicPass" }
local owned: { [Player]: { [string]: boolean } } = {} -- game passes, straight from Roblox
local policy: { [Player]: boolean } = {} -- false = paid random items allowed; nil or true = restricted
local intents: { [Player]: Intent } = {}
local rng = Random.new()

local productByRarity: { [string]: StoreDefs.Product } = {}
for _, product in StoreDefs.Products do
	if product.rarity then
		productByRarity[product.rarity] = product
	end
end

local function toast(player: Player, text: string)
	task.spawn(function()
		if player.Parent then
			Remotes.get("Toast"):FireClient(player, text)
		end
	end)
end

-- profile.store, repaired if a field is missing (old or damaged profiles).
local function storeOf(profile: Data.Profile): { [string]: any }
	local st = if typeof(profile.store) == "table" then profile.store else {}
	profile.store = st
	for _, field in { "receipts", "tokens", "opened" } do
		st[field] = if typeof(st[field]) == "table" then st[field] else {}
	end
	st.capsules = if typeof(st.capsules) == "number" then st.capsules else 0
	return st
end

----------------------------------------------------------------------
-- Passes and policy
----------------------------------------------------------------------

-- True until Roblox has told us this player may be offered paid random items.
function Store.isRestricted(player: Player): boolean
	return policy[player] ~= false
end

-- Owns the pass on Roblox (id 0 = not configured = nobody owns it).
function Store.owns(player: Player, key: string): boolean
	local passes = owned[player]
	return passes ~= nil and passes[key] == true
end

-- Owns it AND may use it: random passes are switched off for restricted players.
function Store.active(player: Player, key: string): boolean
	if not Store.owns(player, key) then return false end
	local pass = StoreDefs.pass(key)
	return pass ~= nil and not (pass.random and Store.isRestricted(player))
end

-- For the Daily module: extra free daily spins from VIP (0 where random paid perks are restricted).
function Store.extraDailySpins(player: Player): number
	if Store.owns(player, "VIP") and not Store.isRestricted(player) then return StoreDefs.VIP.ExtraDailySpins end
	return 0
end

-- What others can see today: the equipped trail and the VIP tag. Built on the server so
-- everyone sees it; rebuilt on every new character and on every equip. No gameplay effect.
local function applyLook(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local head = character and character:FindFirstChild("Head")
	if not character or not root or not root:IsA("BasePart") then return end
	for _, name in { "GW_Trail", "GW_TrailTop", "GW_TrailBottom" } do
		local old = root:FindFirstChild(name)
		if old then old:Destroy() end
	end
	local oldTag = head and head:FindFirstChild("GW_VipTag")
	if oldTag then oldTag:Destroy() end

	local trailId = player:GetAttribute("GW_Cos_trail")
	if typeof(trailId) == "string" and trailId ~= "" then
		local hex = StoreDefs.TrailColors[trailId]
		local first, last: Color3, Color3
		if hex then
			first, last = Color3.fromHex(hex[1]), Color3.fromHex(hex[2])
		else
			local sum = 0
			for i = 1, #trailId do sum += string.byte(trailId, i) * i end
			first = Color3.fromHSV((sum % 360) / 360, 0.7, 1)
			last = Color3.new(1, 1, 1)
		end
		local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
		top.Name, bottom.Name = "GW_TrailTop", "GW_TrailBottom"
		top.Position, bottom.Position = Vector3.new(0, 0.9, 0), Vector3.new(0, -0.9, 0)
		top.Parent, bottom.Parent = root, root
		local trail = Instance.new("Trail")
		trail.Name = "GW_Trail"
		trail.Attachment0, trail.Attachment1 = top, bottom
		trail.Color = ColorSequence.new(first, last)
		trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		trail.Lifetime = 0.6
		trail.MinLength = 0.2
		trail.LightEmission = 0.3
		trail.FaceCamera = true
		trail.Parent = root
	end

	if player:GetAttribute("GW_VIP") == true and head and head:IsA("BasePart") then
		local board = Instance.new("BillboardGui")
		board.Name = "GW_VipTag"
		board.Size = UDim2.fromOffset(44, 20)
		board.StudsOffset = Vector3.new(0, 2.6, 0)
		board.MaxDistance = 60
		board.Adornee = head
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundColor3 = Color3.fromHex("FFD23A")
		label.TextColor3 = Color3.fromHex("1B1B2F")
		label.Font = Enum.Font.FredokaOne
		label.TextSize = 14
		label.Text = "VIP"
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = label
		label.Parent = board
		board.Parent = head
	end
end

local function showCosmetics(player: Player)
	local profile = Data.get(player)
	player:SetAttribute("GW_VIP", Store.owns(player, "VIP"))
	for _, category in StoreDefs.Categories do
		local id = profile and profile.cosmetics.equipped[category]
		player:SetAttribute("GW_Cos_" .. category, if typeof(id) == "string" then id else "")
	end
	pcall(applyLook, player)
end

-- Asks Roblox once for one pass. Returns nil when the call failed (keep what we knew).
local function askPass(player: Player, pass: StoreDefs.Pass): boolean?
	if pass.id == 0 then return false end
	local ok, result = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
	end)
	if ok then return result == true end
	warn("GRIEF WARS: pass check failed for " .. pass.key .. ":", result)
	return nil
end

local function loadPasses(player: Player)
	local passes: { [string]: boolean } = {}
	owned[player] = passes
	for _, pass in StoreDefs.Passes do
		local answer = askPass(player, pass)
		if answer == nil then
			task.wait(3) -- Roblox did not answer: one more try
			answer = askPass(player, pass)
		end
		passes[pass.key] = answer == true
	end
	if player.Parent and owned[player] == passes then
		showCosmetics(player)
		Data.push(player)
	end
end

-- The purchase-finished signal is not proof (never trust it): we ask Roblox again.
-- Roblox may answer "no" for a short while after a purchase, so try a few times.
local function recheckPass(player: Player, pass: StoreDefs.Pass)
	for _ = 1, 6 do
		if not player.Parent or not owned[player] then return end
		if askPass(player, pass) == true then
			owned[player][pass.key] = true
			showCosmetics(player)
			Data.push(player)
			toast(player, pass.name .. " is now active. Thank you!")
			return
		end
		task.wait(5)
	end
end

local function loadPolicy(player: Player)
	for attempt = 1, 3 do
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if not player.Parent then return end
		if ok and typeof(info) == "table" and typeof(info.ArePaidRandomItemsRestricted) == "boolean" then
			policy[player] = info.ArePaidRandomItemsRestricted
			Data.push(player)
			return
		end
		warn("GRIEF WARS: policy check failed (try " .. attempt .. "), treating as restricted:", info)
		task.wait(5 * attempt)
	end
end

----------------------------------------------------------------------
-- Owning things
----------------------------------------------------------------------

local function ownsCosmetic(player: Player, profile: Data.Profile, id: string): boolean
	local def = StoreDefs.CosmeticById[id]
	if def and def.source == "vip" then return Store.owns(player, "VIP") end -- comes with the pass, never saved
	return profile.cosmetics.owned[id] == true
end

-- Can this player still buy this item? Returns the item and its price tier, or a reason.
local function itemOffer(player: Player, profile: Data.Profile, id: any): (Items.Def?, StoreDefs.Product?, string?)
	local def = if typeof(id) == "string" then Items.get(id) else nil
	if not def then return nil, nil, "That item does not exist" end
	local product = productByRarity[def.rarity]
	if not product then return nil, nil, "That item cannot be bought" end
	if profile.purchasedItems[def.id] or (def.rarity ~= "Divine" and profile.unlocked[def.id]) then return nil, nil, "You already own this" end
	local passKey = RARITY_PASS[def.rarity]
	if passKey and Store.owns(player, passKey) then return nil, nil, "Your pass already lets you use this item" end
	return def, product, nil
end

local function takeIntent(player: Player, productKey: string): Intent?
	local intent = intents[player]
	if intent and intent.product == productKey then
		intents[player] = nil
		if os.clock() <= intent.expires then return intent end
	end
	return nil
end

----------------------------------------------------------------------
-- Robux receipts
----------------------------------------------------------------------

-- Gives what a product pays for. Must not yield and must not fail half-way: it only
-- changes plain fields. Returns the message for the player.
local function grant(player: Player, profile: Data.Profile, product: StoreDefs.Product): string
	local st = storeOf(profile)
	if product.rarity then
		local intent = takeIntent(player, product.key)
		local def = if intent then itemOffer(player, profile, intent.id) else nil
		if def and def.rarity == product.rarity then
			profile.purchasedItems[def.id] = true
			return def.name .. " is yours forever!"
		end
		st.tokens[product.key] = (st.tokens[product.key] or 0) + 1
		return "Purchase saved as 1 " .. product.name .. " token. Pick your item in the shop."
	elseif product.key == "PaidPass" then
		takeIntent(player, product.key)
		if not profile.pass.paid and profile.pass.season == Progress.seasonNow() then
			profile.pass.paid = true
			return "The paid battle pass track is open!"
		end
		st.tokens.PaidPass = (st.tokens.PaidPass or 0) + 1
		return "Purchase saved as 1 battle pass token. Use it in the shop."
	elseif product.capsules then
		-- Always kept as capsules: a restricted player swaps them for shards with store.redeem.
		takeIntent(player, product.key)
		st.capsules += product.capsules
		return "+" .. product.capsules .. " Mega Capsule" .. (if product.capsules > 1 then "s" else "") .. "!"
	end
	error("product without a grant: " .. product.key)
end

local function processReceipt(info: any): Enum.ProductPurchaseDecision
	local notYet = Enum.ProductPurchaseDecision.NotProcessedYet
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local waited = 0
	while player and player.Parent and not Data.get(player) and waited < 20 do
		waited += task.wait(0.5) -- a receipt replayed right after joining: give the profile time to load
	end
	local profile = if player then Data.get(player) else nil
	-- No profile, or a profile that cannot be saved: Roblox asks again later (next join at the latest).
	if not player or not profile or not Data.isSaved(player) then return notYet end
	local st = storeOf(profile)
	local purchaseId = tostring(info.PurchaseId)
	if not table.find(st.receipts, purchaseId) then
		local product: StoreDefs.Product? = nil
		for _, candidate in StoreDefs.Products do
			product = if candidate.id ~= 0 and candidate.id == info.ProductId then candidate else product
		end
		if not product then
			warn("GRIEF WARS: receipt for an unknown product id", info.ProductId)
			return notYet -- never mark as granted what we did not give
		end
		local ok, message = pcall(grant, player, profile, product)
		if not ok then
			warn("GRIEF WARS: could not grant " .. product.key .. ":", message)
			return notYet
		end
		-- Remember the receipt in the same step as the grant (nothing yields in between).
		table.insert(st.receipts, purchaseId)
		while #st.receipts > StoreDefs.ReceiptsKept do
			table.remove(st.receipts, 1)
		end
		Data.changed(player) -- queues the save
		toast(player, message)
	end
	-- Only tell Roblox "granted" once the profile is really written. If the save fails, the
	-- receipt id is already in the profile, so the retry grants nothing twice and just saves again.
	local ok, written = pcall(Data.save, player, false)
	if not ok or not written then
		return notYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

----------------------------------------------------------------------
-- Capsules and fixed prices
----------------------------------------------------------------------

-- Each cosmetic's own chance in percent: the rarity chance shared equally inside the rarity.
local function capsuleChances(capsule: StoreDefs.Capsule): { [string]: number }
	local each: { [string]: number } = {}
	for rarity, percent in capsule.odds do
		each[rarity] = percent / math.max(#StoreDefs.Pool[rarity], 1)
	end
	return each
end

local function capsuleAllowed(player: Player, kind: string): boolean
	if kind == "robux" then return not Store.isRestricted(player) end
	return not (StoreDefs.RestrictedBlocksCoinCapsule and Store.isRestricted(player))
end

local function openCapsule(player: Player, args: { [string]: any }): (boolean, any)
	local profile = Data.get(player)
	local capsule = if typeof(args.kind) == "string" then StoreDefs.Capsules[args.kind] else nil
	if not profile or not capsule then return false, "bad request" end
	local count = if typeof(args.count) == "number" then math.floor(args.count) else 1
	if count ~= count or count < 1 or count > capsule.maxPerOpen then return false, "bad request" end
	if not capsuleAllowed(player, capsule.kind) then
		return false, "Capsules are not available for your account. Pick cosmetics at fixed prices instead."
	end
	local st = storeOf(profile)
	if capsule.kind == "robux" then
		if st.capsules < count then return false, "You do not have that many Mega Capsules" end
		st.capsules -= count
	else
		local cost = (capsule.coinPrice or 0) * count
		if not (profile.coins >= cost) then return false, "Not enough coins" end
		profile.coins -= cost
	end
	local results = {}
	local shardsTotal = 0
	for _ = 1, count do
		local rarity = StoreDefs.pickRarity(capsule.odds, rng:NextNumber(0, 100))
		local pool = StoreDefs.Pool[rarity]
		if not pool or #pool == 0 then
			rarity, pool = "Common", StoreDefs.Pool.Common
		end
		local cosmetic = pool[rng:NextInteger(1, #pool)]
		local duplicate = profile.cosmetics.owned[cosmetic.id] == true
		local shards = 0
		if duplicate then
			shards = StoreDefs.DuplicateShards[rarity] or 0
			shardsTotal += shards
		else
			profile.cosmetics.owned[cosmetic.id] = true
		end
		table.insert(results, { id = cosmetic.id, name = cosmetic.name, category = cosmetic.category, rarity = rarity, duplicate = duplicate, shards = shards })
	end
	profile.shards.any = (profile.shards.any or 0) + shardsTotal
	st.opened[capsule.kind] = (st.opened[capsule.kind] or 0) + count
	Data.changed(player)
	return true, {
		kind = capsule.kind, results = results, shardsTotal = shardsTotal,
		odds = capsule.odds, chanceEach = capsuleChances(capsule),
		coins = profile.coins, capsules = st.capsules, shards = profile.shards.any,
	}
end

-- A chosen cosmetic at its fixed price. currency is "coins" or "shards".
local function buyCosmetic(player: Player, id: any, currency: any): (boolean, any)
	local profile = Data.get(player)
	local def = if typeof(id) == "string" then StoreDefs.CosmeticById[id] else nil
	if not profile or not def or (currency ~= "coins" and currency ~= "shards") then return false, "bad request" end
	if def.source ~= nil then return false, "That one cannot be bought here" end
	if not StoreDefs.wearable(def) then return false, "Coming soon! That one cannot be worn yet." end
	if profile.cosmetics.owned[def.id] then return false, "You already own this" end
	local price = if currency == "coins" then StoreDefs.CosmeticCoinPrice[def.rarity] else StoreDefs.CosmeticShardPrice[def.rarity]
	if typeof(price) ~= "number" then return false, "That one cannot be bought here" end
	if currency == "coins" then
		if not (profile.coins >= price) then return false, "Not enough coins" end
		profile.coins -= price
	else
		if not ((profile.shards.any or 0) >= price) then return false, "Not enough shards" end
		profile.shards.any -= price
	end
	profile.cosmetics.owned[def.id] = true
	Data.changed(player)
	return true, { id = def.id, name = def.name, category = def.category, rarity = def.rarity, currency = currency, price = price, coins = profile.coins, shards = profile.shards.any or 0 }
end

----------------------------------------------------------------------
-- Actions
----------------------------------------------------------------------

local function hiddenFor(player: Player, random: boolean): boolean
	return random and Store.isRestricted(player)
end

local function catalogue(player: Player): (boolean, any)
	local profile = Data.get(player)
	if not profile then return false, "Still loading" end
	local st = storeOf(profile)
	local passes, products, items, capsules = {}, {}, {}, {}
	for _, pass in StoreDefs.Passes do
		table.insert(passes, {
			key = pass.key, name = pass.name, desc = pass.desc, passId = pass.id,
			owned = Store.owns(player, pass.key), active = Store.active(player, pass.key),
			forSale = pass.id ~= 0, hidden = hiddenFor(player, pass.random),
		})
	end
	for _, product in StoreDefs.Products do
		table.insert(products, {
			key = product.key, name = product.name, desc = product.desc, productId = product.id,
			rarity = product.rarity, capsules = product.capsules,
			forSale = product.id ~= 0, hidden = hiddenFor(player, product.random),
		})
	end
	for rarity, product in productByRarity do
		for _, def in Items.byRarity[rarity] or {} do
			local _, _, reason = itemOffer(player, profile, def.id)
			table.insert(items, {
				id = def.id, name = def.name, rarity = def.rarity, type = def.type, desc = def.desc, counter = def.counter,
				owned = Spin.owns(player, def.id), product = product.key, forSale = product.id ~= 0,
				canBuy = reason == nil, reason = reason, shardPrice = StoreDefs.ItemShardPrice[def.rarity],
			})
		end
	end
	for kind, capsule in StoreDefs.Capsules do
		capsules[kind] = {
			kind = kind, name = capsule.name, coinPrice = capsule.coinPrice, maxPerOpen = capsule.maxPerOpen,
			odds = capsule.odds, chanceEach = capsuleChances(capsule),
			hidden = not capsuleAllowed(player, kind), owned = if kind == "robux" then st.capsules else nil,
		}
	end
	return true, {
		restricted = Store.isRestricted(player), saved = Data.isSaved(player),
		passes = passes, products = products, items = items, capsules = capsules,
		duplicateShards = StoreDefs.DuplicateShards, capsuleShardValue = StoreDefs.CapsuleShardValue,
		cosmeticShardPrice = StoreDefs.CosmeticShardPrice, cosmeticCoinPrice = StoreDefs.CosmeticCoinPrice,
		itemShardPrice = StoreDefs.ItemShardPrice,
		tokens = st.tokens, coins = profile.coins, shards = profile.shards.any or 0,
		cosmetics = { owned = profile.cosmetics.owned, equipped = profile.cosmetics.equipped, vipTrail = Store.owns(player, "VIP") },
	}
end

-- Our own confirm step. The client may open Roblox's prompt only after this says yes.
local function intent(player: Player, args: { [string]: any }): (boolean, any)
	local profile = Data.get(player)
	local kind, id = args.kind, args.id
	if not profile or typeof(kind) ~= "string" then return false, "bad request" end
	if kind == "gamepass" then
		local pass = if typeof(id) == "string" then StoreDefs.pass(id) else nil
		if not pass then return false, "bad request" end
		if pass.id == 0 then return false, "Not for sale yet" end
		if hiddenFor(player, pass.random) then return false, "Not available for your account" end
		if Store.owns(player, pass.key) then return false, "You already own this" end
		return true, { kind = kind, id = pass.key, prompt = "gamepass", robloxId = pass.id, name = pass.name, desc = pass.desc }
	end
	if not Data.isSaved(player) then return false, "Saving is paused right now, so the shop is closed. Nothing was charged." end
	local product: StoreDefs.Product? = nil
	local target = ""
	local name, desc = "", ""
	if kind == "item" then
		local def, tier, reason = itemOffer(player, profile, id)
		if not def or not tier then return false, reason or "bad request" end
		product, target, name, desc = tier, def.id, def.name, def.desc
	elseif kind == "pass" then
		product = StoreDefs.product("PaidPass")
		if profile.pass.paid and profile.pass.season == Progress.seasonNow() then return false, "You already own this season's paid track" end
	elseif kind == "capsule" then
		product = if id == "CapsuleRobux1" or id == "CapsuleRobux10" then StoreDefs.product(id) else nil
	end
	if not product then return false, "bad request" end
	if product.id == 0 then return false, "Not for sale yet" end
	if hiddenFor(player, product.random) then return false, "Not available for your account" end
	intents[player] = { kind = kind, id = target, product = product.key, expires = os.clock() + StoreDefs.IntentSeconds }
	local capsule = StoreDefs.Capsules.robux
	return true, {
		kind = kind, id = target, prompt = "product", robloxId = product.id, product = product.key,
		name = if name ~= "" then name else product.name, desc = if desc ~= "" then desc else product.desc,
		expiresIn = StoreDefs.IntentSeconds,
		odds = if product.capsules then capsule.odds else nil,
		chanceEach = if product.capsules then capsuleChances(capsule) else nil,
	}
end

-- Spend something a receipt left behind: an item token, a pass token, or capsules that
-- a restricted player can no longer open.
local function redeem(player: Player, args: { [string]: any }): (boolean, any)
	local profile = Data.get(player)
	if not profile then return false, "bad request" end
	local st = storeOf(profile)
	if args.kind == "item" then
		local def, product, reason = itemOffer(player, profile, args.id)
		if not def or not product then return false, reason or "bad request" end
		if (st.tokens[product.key] or 0) < 1 then return false, "You have no token for a " .. def.rarity .. " item" end
		st.tokens[product.key] -= 1
		profile.purchasedItems[def.id] = true
		Data.changed(player)
		return true, { kind = "item", id = def.id, name = def.name, rarity = def.rarity, tokens = st.tokens }
	elseif args.kind == "pass" then
		if (st.tokens.PaidPass or 0) < 1 then return false, "You have no battle pass token" end
		if profile.pass.season ~= Progress.seasonNow() then return false, "A new season has started. Rejoin, then use your token." end
		if profile.pass.paid then return false, "You already own this season's paid track" end
		st.tokens.PaidPass -= 1
		profile.pass.paid = true
		Data.changed(player)
		return true, { kind = "pass", tokens = st.tokens }
	elseif args.kind == "capsules" then
		if not Store.isRestricted(player) then return false, "You can open your capsules" end
		if st.capsules < 1 then return false, "You have no Mega Capsules" end
		local shards = st.capsules * StoreDefs.CapsuleShardValue
		st.capsules = 0
		profile.shards.any = (profile.shards.any or 0) + shards
		Data.changed(player)
		return true, { kind = "capsules", shardsGiven = shards, shards = profile.shards.any }
	end
	return false, "bad request"
end

local function equip(player: Player, args: { [string]: any }): (boolean, any)
	local profile = Data.get(player)
	if not profile or typeof(args.id) ~= "string" then return false, "bad request" end
	local category = args.category
	if args.id ~= "" then
		local def = StoreDefs.CosmeticById[args.id]
		if not def then return false, "That cosmetic does not exist" end
		if not ownsCosmetic(player, profile, def.id) then return false, "You do not own this yet" end
		if not StoreDefs.wearable(def) then return false, StoreDefs.LaterText end
		category = def.category
	elseif typeof(category) ~= "string" or not table.find(StoreDefs.Categories, category) then
		return false, "bad request"
	end
	profile.cosmetics.equipped[category] = if args.id ~= "" then args.id else nil
	Data.changed(player)
	showCosmetics(player)
	return true, { category = category, id = args.id, equipped = profile.cosmetics.equipped }
end

local function exchange(player: Player, args: { [string]: any }): (boolean, any)
	if args.kind == "cosmetic" then return buyCosmetic(player, args.id, "shards") end
	local profile = Data.get(player)
	local def = if args.kind == "item" and typeof(args.id) == "string" then Items.get(args.id) else nil
	if not profile or not def then return false, "bad request" end
	local price = StoreDefs.ItemShardPrice[def.rarity]
	if typeof(price) ~= "number" then return false, "That item cannot be unlocked with shards" end
	if profile.unlocked[def.id] or profile.purchasedItems[def.id] then return false, "You already own this" end
	if not ((profile.shards.any or 0) >= price) then return false, "Not enough shards" end
	profile.shards.any -= price
	profile.unlocked[def.id] = true -- the same flag as earning it with wins
	Data.changed(player)
	return true, { id = def.id, name = def.name, rarity = def.rarity, price = price, shards = profile.shards.any }
end

----------------------------------------------------------------------
-- Start
----------------------------------------------------------------------

function Store.start()
	Spin.hooks.luck = function(player: Player): number
		return if Store.active(player, "Luck2x") then 2 else 1
	end
	Spin.hooks.ownsRarity = function(player: Player, rarity: string): boolean
		local key = RARITY_PASS[rarity]
		return key ~= nil and Store.active(player, key)
	end
	Spin.hooks.canReroll = function(player: Player): boolean
		return Store.active(player, "ExtraReroll")
	end

	-- VIP: +20% of the coins a round paid. Progress fires "coins" with the round's coins
	-- (after it added them); we add the bonus on top. Data.addCoins does not fire "coins"
	-- again, so this cannot loop. The round-end screen shows the coins without the bonus.
	Progress.listen(function(player, event, amount)
		if event == "coins" and amount > 0 and Store.owns(player, "VIP") then
			local bonus = math.floor(amount * StoreDefs.VIP.CoinBonus + 0.5)
			if bonus > 0 and Data.addCoins(player, bonus, "vip") then
				toast(player, "VIP bonus: +" .. bonus .. " coins")
			end
		end
	end)

	Data.addView(function(player, profile, view)
		local st = storeOf(profile)
		local passes: { [string]: boolean } = {}
		local hidden: { [string]: boolean } = {}
		for _, pass in StoreDefs.Passes do
			passes[pass.key] = Store.active(player, pass.key)
			hidden[pass.key] = hiddenFor(player, pass.random) or nil
		end
		for _, product in StoreDefs.Products do
			hidden[product.key] = hiddenFor(player, product.random) or nil
		end
		view.store = {
			passes = passes, -- true = owned and working for this player
			hidden = hidden, -- pass and product keys the UI must not show at all
			restricted = Store.isRestricted(player), hideCoinCapsule = not capsuleAllowed(player, "coin"),
			capsules = st.capsules, tokens = st.tokens, opened = st.opened,
			vip = Store.owns(player, "VIP"), extraDailySpins = Store.extraDailySpins(player),
		}
	end)
	Data.onLoaded(function(player, _profile)
		showCosmetics(player)
	end)

	local function joined(player: Player)
		player.CharacterAdded:Connect(function()
			task.wait(0.5) -- the root part and head exist a moment after the character
			pcall(applyLook, player)
		end)
		task.spawn(loadPolicy, player)
		task.spawn(loadPasses, player)
	end
	Players.PlayerAdded:Connect(joined)
	for _, player in Players:GetPlayers() do
		joined(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		owned[player] = nil
		policy[player] = nil
		intents[player] = nil
	end)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, wasPurchased: boolean)
		if not wasPurchased then return end
		for _, pass in StoreDefs.Passes do
			if pass.id ~= 0 and pass.id == passId then
				task.spawn(recheckPass, player, pass)
			end
		end
	end)
	MarketplaceService.ProcessReceipt = processReceipt

	Actions.register("store.get", function(player, _args)
		return catalogue(player)
	end)
	Actions.register("store.intent", intent)
	Actions.register("store.redeem", redeem)
	Actions.register("capsule.open", openCapsule)
	Actions.register("cosmetic.equip", equip)
	Actions.register("cosmetic.buy", function(player, args)
		return buyCosmetic(player, args.id, args.currency)
	end)
	Actions.register("shards.exchange", exchange)
end

return Store
