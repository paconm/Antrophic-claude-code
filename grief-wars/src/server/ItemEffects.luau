--!strict
-- Turns an item definition into what happens in the round. All of it runs on the server.
-- The format of an item's `effect` table is described in shared/Items.luau.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Items = require(ReplicatedStorage.Shared.Items)

local ItemEffects = {}

local FLAT = Vector3.new(1, 0, 1)

-- Applies one payload to one target. Returns true if it landed.
function ItemEffects.applyPayload(match: any, user: any, target: any, payload: { [string]: any }, from: Vector3, aim: Vector3, mult: number, cause: string): boolean
	if not match:canHit(user, target) then
		return false
	end
	local root = match:rootOf(target)
	if not root then
		return false
	end
	match:affect(target, user, cause)

	local knock = payload.knock
	if knock then
		local dir = aim
		if knock.dir == "toward" then
			dir = (from - root.Position) * FLAT
		elseif knock.dir == "away" then
			dir = (root.Position - from) * FLAT
		elseif knock.dir == "up" then
			dir = Vector3.zero
		end
		if dir.Magnitude > 0.01 then
			dir = dir.Unit
		elseif knock.dir ~= "up" then
			dir = aim
		end
		match:knock(target, dir * (knock.power or 0) * mult + Vector3.new(0, knock.up or 0, 0))
	end

	local debuff = payload.debuff
	if debuff then
		match:debuff(target, debuff.kind, (debuff.dur or 1) * mult, aim)
	end

	if payload.breakUnder then
		local feet = match:feetOf(target)
		local tile = feet and match.arena:locate(feet)
		if tile then
			match:breakTiles(user, match.arena:patternTiles(tile, payload.breakUnder, aim), 0.1)
		end
	end
	return true
end

-- The first enemy along the aim, inside a corridor of the given radius.
local function pickAlong(match: any, user: any, from: Vector3, aim: Vector3, range: number, radius: number): (any?, number)
	local best: any = nil
	local bestAlong = range
	for _, other in match.participants do
		if match:canHit(user, other) then
			local root = match:rootOf(other)
			if root then
				local offset = root.Position - from
				local along = (offset * FLAT):Dot(aim)
				if along > 0 and along <= bestAlong and math.abs(offset.Y) < 8 then
					local side = ((offset * FLAT) - aim * along).Magnitude
					if side <= radius + 1.5 then
						best, bestAlong = other, along
					end
				end
			end
		end
	end
	return best, bestAlong
end

function ItemEffects.use(match: any, user: any, def: Items.Def, level: number, aim: Vector3)
	local effect = def.effect
	local mult = Items.levelMult(level)
	local root = match:rootOf(user)
	local feet = match:feetOf(user)
	if not root or not feet then
		return
	end
	local from = root.Position
	local cause = if def.type == "knockback" then "knockback" elseif def.type == "tiles" then "tiles" elseif def.type == "trap" then "trap" else "debuff"
	local kind = effect.kind
	local payload = effect.payload or {}

	match:fx("use", { item = def.id, from = from, aim = aim, user = user.name, delay = effect.delay })

	local function later(run: () -> ())
		if effect.delay then
			match:schedule(effect.delay, run)
		else
			run()
		end
	end

	if kind == "projectile" then
		local range = (effect.range or 40) * mult
		local target, along = pickAlong(match, user, from, aim, range, effect.radius or 2.5)
		local targetRoot = target and match:rootOf(target)
		local to = if targetRoot then targetRoot.Position else from + aim * range
		match:fx("projectile", { item = def.id, from = from, to = to, speed = effect.speed or 100 })
		if target then
			match:schedule(along / (effect.speed or 100), function()
				ItemEffects.applyPayload(match, user, target, payload, from, aim, mult, cause)
			end)
		end
	elseif kind == "cone" then
		local range = (effect.range or 20) * mult
		local limit = math.cos(math.rad((effect.angle or 60) / 2))
		later(function()
			for _, other in match.participants do
				local otherRoot = match:rootOf(other)
				if otherRoot and other ~= user then
					local offset = (otherRoot.Position - from) * FLAT
					if offset.Magnitude <= range and math.abs(otherRoot.Position.Y - from.Y) < 8 and offset.Magnitude > 0.01 and offset.Unit:Dot(aim) >= limit then
						ItemEffects.applyPayload(match, user, other, payload, from, aim, mult, cause)
					end
				end
			end
		end)
	elseif kind == "blast" then
		local centre = from + aim * (effect.at or 0)
		local radius = (effect.radius or 10) * mult
		match:fx("warn", { item = def.id, at = centre, radius = radius, delay = effect.delay })
		later(function()
			for _, other in match.participants do
				local otherRoot = match:rootOf(other)
				if otherRoot and other ~= user and (otherRoot.Position - centre).Magnitude <= radius then
					ItemEffects.applyPayload(match, user, other, payload, centre, aim, mult, cause)
				end
			end
		end)
	elseif kind == "breaker" then
		-- Levels make a tile breaker reach a little farther (patterns themselves do not grow).
		local tile = match.arena:locate(feet + aim * (effect.at or 0) * mult, 3)
		if tile then
			local tiles = match.arena:patternTiles(tile, effect.pattern or { shape = "single" }, aim)
			match:fx("warn", { item = def.id, at = tile.top, radius = ((effect.pattern and effect.pattern.size or 0) + 0.5) * 8, delay = effect.delay })
			later(function()
				match:breakTiles(user, tiles, nil)
			end)
		end
	elseif kind == "trap" then
		match:addTrap(user, def, feet + aim * (effect.at or 0), mult, aim, cause)
	elseif kind == "swap" then
		local target = pickAlong(match, user, from, aim, (effect.range or 40) * mult, effect.radius or 3)
		if target then
			match:swap(user, target)
			match:affect(target, user, cause)
		end
	elseif kind == "buff" then
		match:buff(user, effect.buff or {}, mult, cause)
	elseif kind == "global" then
		later(function()
			for _, other in match.participants do
				if other ~= user then
					ItemEffects.applyPayload(match, user, other, payload, from, aim, mult, cause)
				end
			end
		end)
	elseif kind == "roamer" then
		match:addRoamer(user, def, feet + aim * 5, aim, mult, cause)
	else
		warn("GRIEF WARS: unknown effect kind on item", def.id)
	end
end

return ItemEffects
