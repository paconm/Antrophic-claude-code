--!strict
-- Hex grid maths in axial coordinates (q, r). Width w is flat side to flat side.

local Hex = {}

local HALF_SQRT3 = math.sqrt(3) / 2

Hex.DIRS = { { 1, 0 }, { 1, -1 }, { 0, -1 }, { -1, 0 }, { -1, 1 }, { 0, 1 } }

function Hex.toWorld(q: number, r: number, w: number): (number, number)
	return (q + r / 2) * w, r * w * HALF_SQRT3
end

function Hex.round(qf: number, rf: number): (number, number)
	local sf = -qf - rf
	local q, r, s = math.round(qf), math.round(rf), math.round(sf)
	local dq, dr, ds = math.abs(q - qf), math.abs(r - rf), math.abs(s - sf)
	if dq > dr and dq > ds then
		q = -r - s
	elseif dr > ds then
		r = -q - s
	end
	return q, r
end

function Hex.fromWorld(x: number, z: number, w: number): (number, number)
	local rf = z / (w * HALF_SQRT3)
	local qf = x / w - rf / 2
	return Hex.round(qf, rf)
end

function Hex.distance(q: number, r: number): number
	return math.max(math.abs(q), math.abs(r), math.abs(q + r))
end

function Hex.count(rings: number): number
	return 3 * rings * (rings + 1) + 1
end

function Hex.key(q: number, r: number): number
	return (q + 64) * 128 + (r + 64)
end

return Hex
