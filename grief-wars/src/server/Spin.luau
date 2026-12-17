--!strict
-- The round-start spin: roll a rarity (with pity), offer 3 items, let the player pick.
-- Everything is decided here on the server; the client only shows it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Odds = require(ReplicatedStorage.Shared.Odds)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Data = require(script.Parent.Data)

local Spin = {}

-- Filled in by the Store module (passes). Defaults: no luck, no extras.
Spin.hooks = {
	luck = function(_player: Player): number
		return 1
	end,
	ownsRarity = function(_player: Player, _rarity: string): boolean
		return false
	end,
	canReroll = function(_player: Player): boolean
		return false
	end,
}

type Pending = {
	rarity: string,
	cards: { string },
	kept: { id: string, level: number }?,
	choice: { id: string, level: number }?,
	rerolled: boolean,
	odds: { [string]: number },
	pickTime: number,
	counts: boolean,
}

local pending: { [Player]: Pending } = {}
local rng = Random.new()

function Spin.owns(player: Player, id: string): boolean
	local profile = Data.get(player)
	local def = Items.get(id)
	if not profile or not def then
		return false
	end
	if profile.purchasedItems[id] then
		return true
	end
	if def.rarity == "Divine" then
		return false -- Divine items are bought, never unlocked
	end
	return profile.unlocked[id] == true or Spin.hooks.ownsRarity(player, def.rarity)
end

local function levelOf(player: Player, id: string): number
	local profile = Data.get(player)
	return if profile then profile.levels[id] or 1 else 1
end

local function card(id: string, level: number): { [string]: any }
	local def = Items.get(id) :: Items.Def
	return { id = id, name = def.name, rarity = def.rarity, type = def.type, desc = def.desc, counter = def.counter, level = level }
end

local function send(player: Player, offer: Pending)
	local cards = {}
	for _, id in offer.cards do
		table.insert(cards, card(id, levelOf(player, id)))
	end
	local owned = {}
	for id in Items.byId do
		if Spin.owns(player, id) then
			table.insert(owned, card(id, levelOf(player, id)))
		end
	end
	local profile = Data.get(player)
	Remotes.get("Spin"):FireClient(player, {
		rarity = offer.rarity,
		odds = offer.odds, -- the real chances this spin used, in percent
		cards = cards,
		kept = if offer.kept then card(offer.kept.id, offer.kept.level) else nil,
		owned = owned,
		pickTime = offer.pickTime,
		canReroll = not offer.rerolled and Spin.hooks.canReroll(player),
		pity = if profile then profile.pity else nil,
		cardChance = 100 / math.max(#Items.byRarity[offer.rarity], 1), -- each item of the rarity is equally likely
	})
end

-- Rolls and shows a spin. `counts` is false in private servers and chaos rounds:
-- pity is then neither used nor reset.
function Spin.offer(player: Player, pickTime: number, counts: boolean)
	local profile = Data.get(player)
	if not profile then
		return
	end
	local pity = if counts then profile.pity else { Epic = 0, Legendary = 0, Mythic = 0 }
	local odds = Odds.table(pity, Spin.hooks.luck(player))
	local rarity = Odds.pick(odds, rng:NextNumber(0, 100))
	if #Items.byRarity[rarity] == 0 then
		rarity = "Common"
	end
	if counts and profile.pity[rarity] ~= nil then
		profile.pity[rarity] = 0 -- that rarity dropped: its counter starts again
		Data.changed(player)
	end
	local cards = {}
	for _, def in Items.draw(rarity, Config.Spin.Cards, rng) do
		table.insert(cards, def.id)
	end
	local kept = profile.kept
	if kept and not Items.get(kept.id) then
		kept = nil
	end
	local offer: Pending = {
		rarity = rarity,
		cards = cards,
		kept = kept,
		choice = nil,
		rerolled = false,
		odds = odds,
		pickTime = pickTime,
		counts = counts,
	}
	pending[player] = offer
	send(player, offer)
end

function Spin.hasOffer(player: Player): boolean
	return pending[player] ~= nil
end

function Spin.hasPicked(player: Player): boolean
	local offer = pending[player]
	return offer ~= nil and offer.choice ~= nil
end

-- The item the player goes into the round with. Auto-picks the middle card.
function Spin.resolve(player: Player): { id: string, level: number }?
	local offer = pending[player]
	pending[player] = nil
	if not offer then
		return nil
	end
	if offer.choice then
		return offer.choice
	end
	local id = offer.cards[math.min(2, #offer.cards)]
	return if id then { id = id, level = levelOf(player, id) } else nil
end

function Spin.start()
	Remotes.get("PickItem").OnServerEvent:Connect(function(player, choice)
		local offer = pending[player]
		if not offer or typeof(choice) ~= "table" then
			return
		end
		local kind = choice.kind
		if kind == "card" and typeof(choice.index) == "number" then
			local id = offer.cards[choice.index]
			if id then
				offer.choice = { id = id, level = levelOf(player, id) }
			end
		elseif kind == "kept" and offer.kept then
			offer.choice = { id = offer.kept.id, level = offer.kept.level }
		elseif kind == "owned" and typeof(choice.id) == "string" and Spin.owns(player, choice.id) then
			offer.choice = { id = choice.id, level = levelOf(player, choice.id) }
		elseif kind == "reroll" and not offer.rerolled and not offer.choice and Spin.hooks.canReroll(player) then
			offer.rerolled = true
			offer.cards = {}
			for _, def in Items.draw(offer.rarity, Config.Spin.Cards, rng) do
				table.insert(offer.cards, def.id)
			end
			send(player, offer)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		pending[player] = nil
	end)
end

return Spin
