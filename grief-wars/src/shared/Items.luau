--!strict
-- Item lookup. The item list itself lives in ItemDefs (data only).
--
-- An item definition:
--   id, name, rarity ("Common".."Divine"), type ("knockback" | "tiles" | "trap" | "debuff"),
--   desc (one line shown to players), counter (how to beat it), effect (see below),
--   cooldown (optional; defaults to Config.Items.Cooldown for every rarity).
--
-- effect.kind is one of:
--   "projectile"  flies along the aim and hits the first enemy: range, radius, speed, payload
--   "cone"        hits every enemy in front: range, angle (degrees), payload
--   "blast"       hits every enemy around a point: radius, at (studs in front, 0 = on you), payload
--   "breaker"     breaks tiles: pattern, at (studs in front)
--   "trap"        placed on the floor, triggers on the first enemy: radius, life, arm, at, payload
--   "swap"        swap places with the first enemy along the aim: range, radius
--   "buff"        changes you: buff = { kind = "giant" | "shield" | "speed", dur, aura?, auraRadius? }
--   "global"      hits every enemy in the round: payload
--   "roamer"      a thing that moves on its own and hits on touch: speed, life, radius, seek, payload
--
-- payload = {
--   knock = { power, up, dir = "away" | "toward" | "aim" | "up" },
--   debuff = { kind = "stun" | "slow" | "blind" | "invert" | "freeze" | "walk", dur },
--   breakUnder = pattern,   -- breaks tiles under the victim
-- }
-- pattern = { shape = "single" | "line" | "ring" | "disc", size, layers }
--
-- Level scaling: knock power, debuff duration and ranges grow by Config.Items.LevelBonus per level.

local Config = require(script.Parent.Config)
local ItemDefs = require(script.Parent.ItemDefs)

local Items = {}

export type Def = {
	id: string,
	name: string,
	rarity: string,
	type: string,
	desc: string,
	counter: string,
	cooldown: number?,
	effect: { [string]: any },
}

Items.byId = {} :: { [string]: Def }
Items.byRarity = {} :: { [string]: { Def } }

for _, rarity in Config.Rarities do
	Items.byRarity[rarity] = {}
end
for _, def in ItemDefs :: { Def } do
	assert(Items.byId[def.id] == nil, "duplicate item id " .. def.id)
	assert(Items.byRarity[def.rarity], "unknown rarity on " .. def.id)
	Items.byId[def.id] = def
	table.insert(Items.byRarity[def.rarity], def)
end

function Items.get(id: string): Def?
	return Items.byId[id]
end

function Items.cooldown(def: Def): number
	-- Never below the shared floor, whatever an item definition says.
	return math.max(def.cooldown or Config.Items.Cooldown, Config.Items.Cooldown)
end

function Items.levelMult(level: number): number
	return 1 + Config.Items.LevelBonus * (math.clamp(level, 1, Config.Items.MaxLevel) - 1)
end

-- Random distinct items of one rarity.
function Items.draw(rarity: string, count: number, rng: Random): { Def }
	local pool = table.clone(Items.byRarity[rarity])
	local picked = {}
	while #picked < count and #pool > 0 do
		table.insert(picked, table.remove(pool, rng:NextInteger(1, #pool)) :: Def)
	end
	return picked
end

return Items
