--!strict
-- Spin odds. Pure maths, no Roblox calls, so it can be simulated outside Studio.

local Odds = {}

export type Pity = { Epic: number, Legendary: number, Mythic: number }

local BASE = { Common = 60, Rare = 27.5, Epic = 10, Legendary = 2, Mythic = 0.5 }
local ORDER = { "Mythic", "Legendary", "Epic", "Rare", "Common" }

-- The real chances, in percent, for a player with this pity and luck.
-- Extra chance for the top three comes out of Common first, then Rare.
function Odds.table(pity: Pity, luck: number?): { [string]: number }
	local mult = luck or 1
	local epic = (BASE.Epic + pity.Epic) * mult
	local legendary = (BASE.Legendary + pity.Legendary) * mult
	local mythic = (BASE.Mythic + pity.Mythic) * mult
	local top = epic + legendary + mythic
	if top > 100 then
		epic, legendary, mythic = epic * 100 / top, legendary * 100 / top, mythic * 100 / top
		top = 100
	end
	local rest = 100 - top
	local rare = math.min(BASE.Rare, rest)
	local common = rest - rare
	return { Common = common, Rare = rare, Epic = epic, Legendary = legendary, Mythic = mythic }
end

-- roll is a number in [0, 100).
function Odds.pick(odds: { [string]: number }, roll: number): string
	local sum = 0
	for _, rarity in ORDER do
		sum += odds[rarity]
		if roll < sum then
			return rarity
		end
	end
	return "Common"
end

return Odds
