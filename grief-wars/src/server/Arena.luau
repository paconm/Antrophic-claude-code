--!strict
-- One arena: stacked layers of hex tiles, permanent islands and the rising hazard.
-- Only the server changes tiles.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Hex = require(ReplicatedStorage.Shared.Hex)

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
		hazardTop: number,
		destroyed: boolean,
		stepBreakTime: number?, -- chaos rounds can shorten the step break
	},
	Arena
))

local function makeTilePart(top: Vector3, permanent: boolean): BasePart
	local tileConfig = Config.Tile
	-- Greybox: a true hexagon made of three slabs turned 60 degrees apart, so gaps measure
	-- the same as the final tiles will. One hex mesh replaces this in the art pass.
	local thickness = if permanent then tileConfig.Thickness * 2 else tileConfig.Thickness
	local side = tileConfig.Width / math.sqrt(3)
	local centre = CFrame.new(top - Vector3.new(0, thickness / 2, 0))
	local main: BasePart? = nil
	for turn = 0, 2 do
		local part = Instance.new("Part")
		part.Size = Vector3.new(tileConfig.Width, thickness, side)
		part.CFrame = centre * CFrame.Angles(0, math.rad(60 * turn), 0)
		part.Anchored = true
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CastShadow = false
		if permanent then
			-- Recognisable without colour: thicker and a different surface pattern.
			part.Color = Config.Colors.Permanent
			part.Material = Enum.Material.DiamondPlate
			part.Name = "PermanentTile"
		else
			part.Color = Config.Colors.Tile
			part.Material = Enum.Material.SmoothPlastic
			part.Name = "Tile"
		end
		if main then
			part.Parent = main -- destroyed together with the main slab
		else
			main = part
		end
	end
	return main :: BasePart
end

local function paint(tile: Tile, color: Color3)
	tile.part.Color = color
	for _, child in tile.part:GetChildren() do
		if child:IsA("BasePart") and child.Name ~= "Coin" then
			child.Color = color
		end
	end
end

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
					local part = makeTilePart(top, isPermanent)
					local isCoin = not isPermanent and rng:NextNumber() < Config.CoinTiles.Share
					if isCoin then
						local coin = Instance.new("Part")
						coin.Name = "Coin"
						coin.Shape = Enum.PartType.Cylinder
						coin.Size = Vector3.new(0.4, 3, 3)
						coin.CFrame = CFrame.new(top + Vector3.new(0, 2.2, 0)) * CFrame.Angles(0, math.rad(90), 0)
						coin.Anchored = true
						coin.CanCollide = false
						coin.CanQuery = false
						coin.CastShadow = false
						coin.Color = Color3.fromRGB(255, 205, 60)
						coin.Material = Enum.Material.SmoothPlastic
						coin.Parent = part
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

	-- The hazard: a pool of goo below the arena that can rise.
	local span = (2 * rings + 3) * width
	self.hazardTop = self:layerTopY(layers) - Config.Tile.FallOutDepth
	local hazard = Instance.new("Part")
	hazard.Name = "Goo"
	hazard.Anchored = true
	hazard.CanCollide = false
	hazard.CanQuery = false
	hazard.CanTouch = false
	hazard.CastShadow = false
	hazard.Material = Enum.Material.SmoothPlastic
	hazard.Color = Config.Colors.Hazard
	hazard.Transparency = 0.25
	hazard.Size = Vector3.new(span, 4, span)
	hazard.Parent = folder
	self.hazard = hazard
	self:setHazardTop(self.hazardTop)

	folder.Parent = workspace
	return self
end

function Arena.layerTopY(self: Arena, layer: number): number
	return self.origin.Y - (layer - 1) * Config.Tile.LayerGap
end

function Arena.setHazardTop(self: Arena, y: number)
	self.hazardTop = y
	self.hazard.CFrame = CFrame.new(self.origin.X, y - self.hazard.Size.Y / 2, self.origin.Z)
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
		paint(tile, Config.Colors.TileWobble)
	elseif mode == "step" and (self.stepBreakTime or tile.coin) then
		total = self.stepBreakTime or Config.CoinTiles.BreakTime
		paint(tile, Config.Colors.TileWobble)
	elseif mode == "step" then
		total = tileConfig.StepCrackTime + tileConfig.StepWobbleTime
		paint(tile, Config.Colors.TileCrack)
		task.delay(tileConfig.StepCrackTime, function()
			if tile.state == "breaking" and not self.destroyed then
				paint(tile, Config.Colors.TileWobble)
			end
		end)
	elseif mode == "shake" then
		total = Config.Ghost.ShakeWarning
		paint(tile, Config.Colors.TileWobble)
	else
		total = tileConfig.ItemBreakTime
		paint(tile, Config.Colors.TileWobble)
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
