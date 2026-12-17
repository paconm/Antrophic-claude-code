--!strict
-- One arena: stacked layers of hex tiles, permanent islands and the rising hazard.
-- Only the server changes tiles.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Hex = require(ReplicatedStorage.Shared.Hex)
local ArenaTheme = require(script.Parent.ArenaTheme) -- how tiles, coins and the goo look

export type Tile = {
	part: BasePart,
	q: number,
	r: number,
	layer: number,
	permanent: boolean,
	state: "solid" | "breaking" | "gone",
	top: Vector3, -- centre of the top face
	breaker: any?, -- whoever started the break; used for grief credit
	coin: boolean,
}

local Arena = {}
Arena.__index = Arena

export type Arena = typeof(setmetatable(
	{} :: {
		origin: Vector3,
		rings: number,
		layers: number,
		tiles: { { [number]: Tile } },
		folder: Folder,
		hazard: BasePart,
		hazardSkin: BasePart, -- the goo's bright top, moved together with the body
		hazardTop: number,
		destroyed: boolean,
		stepBreakTime: number?, -- chaos rounds can shorten the step break
	},
	Arena
))

-- Islands of 3 tiles. `avoid` holds the layer above, so islands never sit under each other.
local function pickPermanent(rings: number, share: number, rng: Random, avoid: { [number]: boolean }): { [number]: boolean }
	local chosen: { [number]: boolean } = {}
	local target = math.floor(Hex.count(rings) * share)
	local have = 0
	local attempts = 0
	while have + 3 <= target + 1 and attempts < 500 do
		attempts += 1
		local q = rng:NextInteger(-rings, rings)
		local r = rng:NextInteger(-rings, rings)
		if Hex.distance(q, r) <= rings - 1 then
			-- An island: this tile and two neighbours that touch each other.
			local d = rng:NextInteger(1, 6)
			local a, b = Hex.DIRS[d], Hex.DIRS[d % 6 + 1]
			local cells = { { q, r }, { q + a[1], r + a[2] }, { q + b[1], r + b[2] } }
			local free = true
			for _, cell in cells do
				-- Keep clear of the layer above and of other islands (no clumps).
				local key = Hex.key(cell[1], cell[2])
				if avoid[key] or chosen[key] then
					free = false
				end
				for _, dir in Hex.DIRS do
					if chosen[Hex.key(cell[1] + dir[1], cell[2] + dir[2])] then
						free = false
					end
				end
			end
			if free then
				for _, cell in cells do
					chosen[Hex.key(cell[1], cell[2])] = true
					have += 1
				end
			end
		end
	end
	return chosen
end

function Arena.new(origin: Vector3, rings: number, layers: number, seed: number): Arena
	local self = setmetatable({}, Arena) :: Arena
	self.origin = origin
	self.rings = rings
	self.layers = layers
	self.tiles = {}
	self.destroyed = false

	local folder = Instance.new("Folder")
	folder.Name = "Arena"
	self.folder = folder

	local width = Config.Tile.Width
	local above: { [number]: boolean } = {}
	for layer = 1, layers do
		local rng = Random.new(seed + layer * 7919)
		local share = if layer == layers then Config.Tile.PermanentShareBottom else Config.Tile.PermanentShare
		local permanent = pickPermanent(rings, share, rng, above)
		-- Remember every layer so far: islands never sit under each other at any depth.
		above = table.clone(above)
		for cell in permanent do
			above[cell] = true
		end
		local layerTiles: { [number]: Tile } = {}
		local y = self:layerTopY(layer)
		for q = -rings, rings do
			for r = -rings, rings do
				if Hex.distance(q, r) <= rings then
					local x, z = Hex.toWorld(q, r, width)
					local top = Vector3.new(origin.X + x, y, origin.Z + z)
					local key = Hex.key(q, r)
					local isPermanent = permanent[key] == true
					local part = ArenaTheme.tile(top, isPermanent, layer)
					local isCoin = not isPermanent and rng:NextNumber() < Config.CoinTiles.Share
					if isCoin then
						ArenaTheme.coin(top, part)
					end
					part.Parent = folder
					layerTiles[key] = {
						part = part,
						q = q,
						r = r,
						layer = layer,
						permanent = isPermanent,
						state = "solid",
						top = top,
						breaker = nil,
						coin = isCoin,
					}
				end
			end
		end
		self.tiles[layer] = layerTiles
	end

	-- The hazard: goo below the arena that can rise.
	self.hazardTop = self:layerTopY(layers) - Config.Tile.FallOutDepth
	self.hazard, self.hazardSkin = ArenaTheme.goo(rings, folder)
	self:setHazardTop(self.hazardTop)

	folder.Parent = workspace
	return self
end

function Arena.layerTopY(self: Arena, layer: number): number
	return self.origin.Y - (layer - 1) * Config.Tile.LayerGap
end

function Arena.setHazardTop(self: Arena, y: number)
	self.hazardTop = y
	ArenaTheme.placeGoo(self.hazard, self.hazardSkin, self.origin.X, y, self.origin.Z)
end

function Arena.tileAt(self: Arena, layer: number, q: number, r: number): Tile?
	local layerTiles = self.tiles[layer]
	if not layerTiles then
		return nil
	end
	return layerTiles[Hex.key(q, r)]
end

-- The tile under a point at foot height, if the point is standing on one.
function Arena.locate(self: Arena, feet: Vector3, tolerance: number?): Tile?
	for layer = 1, self.layers do
		if math.abs(feet.Y - self:layerTopY(layer)) <= (tolerance or 2) then
			local q, r = Hex.fromWorld(feet.X - self.origin.X, feet.Z - self.origin.Z, Config.Tile.Width)
			return self:tileAt(layer, q, r)
		end
	end
	return nil
end

function Arena.solidNeighbours(self: Arena, tile: Tile, reach: number): { Tile }
	local found = {}
	for dq = -reach, reach do
		for dr = -reach, reach do
			if Hex.distance(dq, dr) == reach then
				local other = self:tileAt(tile.layer, tile.q + dq, tile.r + dr)
				if other and other.state == "solid" then
					table.insert(found, other)
				end
			end
		end
	end
	return found
end

-- Starts breaking a tile. Permanent tiles never break, whatever asks.
function Arena.startBreak(self: Arena, tile: Tile, mode: "step" | "item" | "shake", by: any?, timeOverride: number?): boolean
	if tile.permanent or tile.state ~= "solid" or self.destroyed then
		return false
	end
	tile.state = "breaking"
	tile.breaker = by
	local tileConfig = Config.Tile
	local total: number
	if timeOverride then
		total = timeOverride
		ArenaTheme.paint(tile.part, Config.Colors.TileWobble)
	elseif mode == "step" and (self.stepBreakTime or tile.coin) then
		total = self.stepBreakTime or Config.CoinTiles.BreakTime
		ArenaTheme.paint(tile.part, Config.Colors.TileWobble)
	elseif mode == "step" then
		total = tileConfig.StepCrackTime + tileConfig.StepWobbleTime
		ArenaTheme.paint(tile.part, Config.Colors.TileCrack)
		task.delay(tileConfig.StepCrackTime, function()
			if tile.state == "breaking" and not self.destroyed then
				ArenaTheme.paint(tile.part, Config.Colors.TileWobble)
			end
		end)
	elseif mode == "shake" then
		total = Config.Ghost.ShakeWarning
		ArenaTheme.paint(tile.part, Config.Colors.TileWobble)
	else
		total = tileConfig.ItemBreakTime
		ArenaTheme.paint(tile.part, Config.Colors.TileWobble)
	end
	task.delay(total, function()
		if self.destroyed then
			return
		end
		tile.state = "gone"
		tile.part:Destroy()
	end)
	return true
end

-- A random solid tile on the highest layer that still has one above the hazard.
function Arena.randomSpawnTile(self: Arena, rng: Random): Tile?
	for layer = 1, self.layers do
		if self:layerTopY(layer) > self.hazardTop + 3 then
			local options = {}
			for _, tile in self.tiles[layer] do
				if tile.state == "solid" then
					table.insert(options, tile)
				end
			end
			if #options > 0 then
				return options[rng:NextInteger(1, #options)]
			end
		end
	end
	return nil
end

-- The tiles an item pattern covers, starting from a centre tile.
-- pattern = { shape = "single" | "line" | "ring" | "disc", size, layers }
function Arena.patternTiles(self: Arena, centre: Tile, pattern: { [string]: any }, aim: Vector3): { Tile }
	local cells: { { number } } = {}
	local shape = pattern.shape
	local size = math.floor(pattern.size or 0)
	if shape == "line" then
		local width = Config.Tile.Width
		local seen: { [number]: boolean } = {}
		for index = 0, math.max(size, 1) - 1 do
			local point = centre.top + aim * (index * width)
			local q, r = Hex.fromWorld(point.X - self.origin.X, point.Z - self.origin.Z, width)
			if not seen[Hex.key(q, r)] then
				seen[Hex.key(q, r)] = true
				table.insert(cells, { q, r })
			end
		end
	elseif shape == "ring" or shape == "disc" then
		for dq = -size, size do
			for dr = -size, size do
				local distance = Hex.distance(dq, dr)
				if (shape == "ring" and distance == size) or (shape == "disc" and distance <= size) then
					table.insert(cells, { centre.q + dq, centre.r + dr })
				end
			end
		end
	else
		table.insert(cells, { centre.q, centre.r })
	end
	local found = {}
	for depth = 0, math.max(pattern.layers or 1, 1) - 1 do
		for _, cell in cells do
			local tile = self:tileAt(centre.layer + depth, cell[1], cell[2])
			if tile then
				table.insert(found, tile)
			end
		end
	end
	return found
end

function Arena.destroy(self: Arena)
	self.destroyed = true
	self.folder:Destroy()
end

return Arena
