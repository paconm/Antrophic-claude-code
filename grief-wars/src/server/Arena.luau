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
	},
	Arena
))

local function makeTilePart(top: Vector3, permanent: boolean): BasePart
	local tileConfig = Config.Tile
	-- Greybox: a cylinder that fits inside the hexagon. The real hex mesh comes with the art pass.
	local thickness = if permanent then tileConfig.Thickness * 2 else tileConfig.Thickness
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(thickness, tileConfig.Width, tileConfig.Width)
	part.CFrame = CFrame.new(top - Vector3.new(0, thickness / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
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
	return part
end

local function pickPermanent(rings: number, share: number, rng: Random): { [number]: boolean }
	local chosen: { [number]: boolean } = {}
	local target = math.floor(Hex.count(rings) * share)
	local have = 0
	local attempts = 0
	while have < target and attempts < 500 do
		attempts += 1
		local q = rng:NextInteger(-rings, rings)
		local r = rng:NextInteger(-rings, rings)
		if Hex.distance(q, r) <= rings - 1 then
			-- An island: this tile and two neighbours that touch each other.
			local d = rng:NextInteger(1, 6)
			local a, b = Hex.DIRS[d], Hex.DIRS[d % 6 + 1]
			for _, cell in { { q, r }, { q + a[1], r + a[2] }, { q + b[1], r + b[2] } } do
				local key = Hex.key(cell[1], cell[2])
				if not chosen[key] then
					chosen[key] = true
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
	for layer = 1, layers do
		local rng = Random.new(seed + layer * 7919)
		local share = if layer == layers then Config.Tile.PermanentShareBottom else Config.Tile.PermanentShare
		local permanent = pickPermanent(rings, share, rng)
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
					part.Parent = folder
					layerTiles[key] = {
						part = part,
						q = q,
						r = r,
						layer = layer,
						permanent = isPermanent,
						state = "solid",
						top = top,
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
function Arena.locate(self: Arena, feet: Vector3): Tile?
	for layer = 1, self.layers do
		if math.abs(feet.Y - self:layerTopY(layer)) <= 2 then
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
function Arena.startBreak(self: Arena, tile: Tile, mode: "step" | "item" | "shake"): boolean
	if tile.permanent or tile.state ~= "solid" or self.destroyed then
		return false
	end
	tile.state = "breaking"
	local tileConfig = Config.Tile
	local total: number
	if mode == "step" then
		total = tileConfig.StepCrackTime + tileConfig.StepWobbleTime
		tile.part.Color = Config.Colors.TileCrack
		task.delay(tileConfig.StepCrackTime, function()
			if tile.state == "breaking" and not self.destroyed then
				tile.part.Color = Config.Colors.TileWobble
			end
		end)
	elseif mode == "shake" then
		total = Config.Ghost.ShakeWarning
		tile.part.Color = Config.Colors.TileWobble
	else
		total = tileConfig.ItemBreakTime
		tile.part.Color = Config.Colors.TileWobble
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

function Arena.destroy(self: Arena)
	self.destroyed = true
	self.folder:Destroy()
end

return Arena
