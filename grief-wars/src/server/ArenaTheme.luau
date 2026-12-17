--!strict
-- Arena theme 1, "Snack Stack": how tiles, coins, the goo and the world around the arena look.
-- Arena.luau decides what exists and where; this module only builds the parts.
-- Everything is made of plain Parts (no meshes, no images). Nothing here has run in Studio yet.
--
-- Names the client relies on (docs/ARCHITECTURE.md) are kept: "Tile", "PermanentTile", "Coin",
-- "Goo". A tile is one collidable disc (the part Arena keeps in tile.part) plus visual slabs
-- that are its children and carry the same name, so the client's wobble still finds them.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Theme = Config.Theme
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- a Cylinder's axis is X; this stands it up

local ArenaTheme = {}

-- A piece of dressing: never collides, never casts a shadow, never answers a raycast.
local function prop(shape: Enum.PartType?, size: Vector3, cframe: CFrame, color: Color3, parent: Instance?, name: string?): Part
	local part = Instance.new("Part")
	part.Name = name or "Prop"
	if shape then
		part.Shape = shape
	end
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end
ArenaTheme.prop = prop

-- A flat disc lying on the ground: `at` is the centre of its top face.
local function disc(diameter: number, height: number, at: Vector3, color: Color3, parent: Instance?, name: string?): Part
	return prop(Enum.PartType.Cylinder, Vector3.new(height, diameter, diameter), CFrame.new(at - Vector3.new(0, height / 2, 0)) * UPRIGHT, color, parent, name)
end

function ArenaTheme.layerColor(layer: number): Color3
	local colors = Theme.LayerColors
	return colors[(layer - 1) % #colors + 1]
end

----------------------------------------------------------------------
-- Tiles
----------------------------------------------------------------------

-- Parts per tile: 1 collidable disc + Theme.VisualSlabs boxes (2 by default).
-- The disc is the hexagon's inscribed circle, so collision never reaches past the visible
-- tile; it is up to 0.6 studs short at the six corners, which a character cannot fall into.
-- The disc plus two slabs turned 60 degrees apart draws the hexagon (two of the six edges
-- bulge by less than 0.3 studs).
function ArenaTheme.tile(top: Vector3, permanent: boolean, layer: number): BasePart
	local tileConfig = Config.Tile
	local width = tileConfig.Width
	local thickness = if permanent then tileConfig.Thickness * 2 else tileConfig.Thickness
	local name = if permanent then "PermanentTile" else "Tile"
	local color = if permanent then Theme.Permanent else ArenaTheme.layerColor(layer)
	local centre = CFrame.new(top - Vector3.new(0, thickness / 2, 0))

	local main = Instance.new("Part")
	main.Name = name
	main.Shape = Enum.PartType.Cylinder
	main.Size = Vector3.new(thickness, width, width)
	main.CFrame = centre * UPRIGHT
	main.Color = color
	main.Material = Enum.Material.SmoothPlastic
	main.TopSurface = Enum.SurfaceType.Smooth
	main.BottomSurface = Enum.SurfaceType.Smooth
	main.Anchored = true
	main.CanTouch = false -- nothing listens for touches; the server works from positions
	main.CastShadow = false

	local side = width / math.sqrt(3)
	for turn = 0, math.clamp(Theme.VisualSlabs, 0, 3) - 1 do
		prop(nil, Vector3.new(width, thickness, side), centre * CFrame.Angles(0, math.rad(60 * turn), 0), color, main, name)
	end

	if permanent then
		-- Safe by shape as well as colour: twice as thick, with a raised cream ring on top.
		disc(5.4, 0.16, top + Vector3.new(0, 0.12, 0), Theme.PermanentMark, main, "Mark")
		disc(3.4, 0.2, top + Vector3.new(0, 0.18, 0), Theme.Permanent, main, "Mark")
	end
	return main
end

-- The colour change that shows a break. Only the tile's own slabs: marks keep their colour.
function ArenaTheme.paint(part: BasePart, color: Color3)
	part.Color = color
	for _, child in part:GetChildren() do
		if child.Name == "Tile" and child:IsA("BasePart") then
			child.Color = color
		end
	end
end

-- The floating coin (the client spins it) with a gold plate on the tile under it.
-- The plate is the coin's child, so it goes when the coin is collected.
function ArenaTheme.coin(top: Vector3, parent: Instance): BasePart
	local coin = prop(Enum.PartType.Cylinder, Vector3.new(0.4, 3, 3), CFrame.new(top + Vector3.new(0, 2.2, 0)) * CFrame.Angles(0, math.rad(90), 0), Theme.CoinMark, nil, "Coin")
	disc(5, 0.14, top + Vector3.new(0, 0.1, 0), Theme.CoinMark, coin, "CoinMark")
	coin.Parent = parent
	return coin
end

----------------------------------------------------------------------
-- The goo: a round block of lime jelly standing on the counter. Not see-through.
----------------------------------------------------------------------

-- Returns the body (named "Goo") and its bright top skin. Move both with placeGoo.
function ArenaTheme.goo(rings: number, parent: Instance): (BasePart, BasePart)
	local diameter = (2 * rings + 3) * Config.Tile.Width
	-- Deep enough that its foot stays under the counter even when it has risen over the top layer.
	local depth = Theme.CounterDrop + 40
	local shade = Theme.GooBodyShade
	local bright = Config.Colors.Hazard
	local body = prop(Enum.PartType.Cylinder, Vector3.new(depth, diameter, diameter), CFrame.new(), Color3.new(bright.R * shade, bright.G * shade, bright.B * shade), nil, "Goo")
	-- The level must read from anywhere: a bright lip, a little wider than the darker side.
	local skin = prop(Enum.PartType.Cylinder, Vector3.new(1.2, diameter + 4, diameter + 4), CFrame.new(), bright, body, "GooTop")
	body.Parent = parent
	return body, skin
end

function ArenaTheme.placeGoo(body: BasePart, skin: BasePart, x: number, topY: number, z: number)
	body.CFrame = CFrame.new(x, topY - body.Size.X / 2, z) * UPRIGHT
	skin.CFrame = CFrame.new(x, topY - skin.Size.X / 2 + 0.05, z) * UPRIGHT
end

----------------------------------------------------------------------
-- The world around the main arena: built once, stays for the whole server.
-- A giant kitchen counter with one landmark per side, so players can tell which way they face:
--   west  (-X) the leaning pancake tower with a pat of butter (the signature landmark)
--   north (-Z) a tall glass of milk with a pink straw
--   south (+Z) a wedge of cheese with a flag on a stick
--   east  (+X) the lobby on its cake stand (built by Lobby.luau)
-- Everything stands well outside the largest arena, so it can never hide a player or a hole.
----------------------------------------------------------------------
function ArenaTheme.backdrop(origin: Vector3, maxRings: number): Model
	local model = Instance.new("Model")
	model.Name = "Backdrop"
	pcall(function()
		-- With streaming on, far landmarks must not pop in and out.
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end)

	local width = Config.Tile.Width
	local floorY = origin.Y - Theme.CounterDrop
	local ground = Vector3.new(origin.X, floorY, origin.Z)
	local far = (maxRings + 1) * width + 150 -- landmark centres: 150 studs past the largest rim

	-- The counter also lies under the lobby and the starter arenas (which run off toward +Z).
	prop(nil, Vector3.new(2000, 6, 2000), CFrame.new(ground + Vector3.new(60, -3, 300)), Theme.Counter, model, "Counter")
	-- A plate under the arena: a pale ring around the goo that frames the tower from above.
	local plate = (2 * maxRings + 12) * width
	disc(plate + 16, 1.5, ground + Vector3.new(0, 1.5, 0), Theme.PlateRim, model, "PlateRim")
	disc(plate, 3, ground + Vector3.new(0, 3, 0), Theme.Plate, model, "Plate")

	-- WEST: pancake tower, taller than the arena, leaning a little.
	do
		local base = ground + Vector3.new(-far, 0, 0)
		local tones = { Color3.fromHex("E9B872"), Color3.fromHex("D9A25C") }
		local height = 23
		local top = base
		for i = 1, 7 do
			local lean = Vector3.new((i - 1) * 2.2, 0, if i % 2 == 0 then 3 else -3)
			top = base + lean + Vector3.new(0, i * height, 0)
			disc(78 - (i % 3) * 3, height, top, tones[i % 2 + 1], model, "Pancake")
		end
		disc(58, 3, top + Vector3.new(0, 3, 0), Color3.fromHex("8A4B2A"), model, "Syrup")
		prop(nil, Vector3.new(26, 10, 26), CFrame.new(top + Vector3.new(2, 7.5, -1)) * CFrame.Angles(math.rad(4), math.rad(25), math.rad(-5)), Color3.fromHex("FFF3A6"), model, "Butter")
	end

	-- NORTH: a glass of milk with a bent straw.
	do
		local base = ground + Vector3.new(0, 0, -far)
		disc(64, 150, base + Vector3.new(0, 150, 0), Color3.fromHex("F4FBFF"), model, "Glass")
		disc(67, 14, base + Vector3.new(0, 108, 0), Theme.PlateRim, model, "GlassBand")
		local pink = Color3.fromHex("FF9DB0")
		local straw = CFrame.new(base + Vector3.new(10, 150, 0)) * CFrame.Angles(0, 0, math.rad(78))
		prop(Enum.PartType.Cylinder, Vector3.new(130, 8, 8), straw, pink, model, "Straw")
		local tip = straw * CFrame.new(65, 0, 0)
		prop(Enum.PartType.Cylinder, Vector3.new(34, 8, 8), CFrame.new(tip.Position + Vector3.new(15, 2, 0)) * CFrame.Angles(0, 0, math.rad(8)), pink, model, "StrawTip")
	end

	-- SOUTH: a wedge of cheese, its triangle turned toward the arena.
	do
		local base = CFrame.new(ground + Vector3.new(0, 75, far)) * CFrame.Angles(0, math.rad(90), 0)
		local cheese = Color3.fromHex("F2C14E")
		local hole = Color3.fromHex("D99A2B")
		local wedge = Instance.new("WedgePart")
		wedge.Name = "Cheese"
		wedge.Size = Vector3.new(64, 150, 150)
		wedge.CFrame = base
		wedge.Color = cheese
		wedge.Material = Enum.Material.SmoothPlastic
		wedge.Anchored = true
		wedge.CanCollide = false
		wedge.CanQuery = false
		wedge.CanTouch = false
		wedge.CastShadow = false
		wedge.Parent = model
		-- Holes as darker discs on both flat sides, kept low so they sit inside the triangle.
		for _, spot in { Vector3.new(0, -50, -4), Vector3.new(0, -58, 34), Vector3.new(0, -56, -38) } do
			for _, face in { 32.2, -32.2 } do
				prop(Enum.PartType.Cylinder, Vector3.new(1, 13, 13), base * CFrame.new(spot + Vector3.new(face, 0, 0)), hole, model, "CheeseHole")
			end
		end
		prop(Enum.PartType.Cylinder, Vector3.new(120, 3, 3), base * CFrame.new(0, 50, 0) * UPRIGHT, Theme.Paper, model, "Stick")
		prop(nil, Vector3.new(2, 18, 30), base * CFrame.new(0, 100, 16), Color3.fromHex("FF9DB0"), model, "Flag")
	end

	model.Parent = workspace
	return model
end

----------------------------------------------------------------------
-- Light and mood, set once: a bright kitchen at midday. Cheap on purpose: tiles and dressing
-- cast no shadows, so only characters do, and their shadow shows where they will land.
-- Lighting.Technology cannot be set from a script; set it in Studio (see the docs).
----------------------------------------------------------------------
local function effect(className: string, name: string, parent: Instance): Instance
	local old = parent:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local made = Instance.new(className)
	made.Name = name
	return made
end

function ArenaTheme.lighting()
	Lighting.ClockTime = 12.5
	Lighting.GeographicLatitude = 30
	Lighting.Brightness = 2.6
	Lighting.Ambient = Color3.fromRGB(150, 146, 140)
	Lighting.OutdoorAmbient = Color3.fromRGB(176, 170, 160)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 246, 224)
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.4
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.15
	Lighting.ExposureCompensation = 0.1
	Lighting.FogEnd = 100000

	-- Effects someone left in the place file that would hurt readability on a phone.
	for _, child in Lighting:GetChildren() do
		if child:IsA("DepthOfFieldEffect") or child:IsA("BlurEffect") or child:IsA("SunRaysEffect") then
			child.Enabled = false
		end
	end

	-- A light haze: far landmarks go soft and pale, the arena stays crisp.
	local air = effect("Atmosphere", "GW_Atmosphere", Lighting) :: Atmosphere
	air.Density = 0.22
	air.Offset = 0.35
	air.Color = Color3.fromHex("FFF1D6")
	air.Decay = Color3.fromHex("E9B872")
	air.Glare = 0
	air.Haze = 1
	air.Parent = Lighting

	local grade = effect("ColorCorrectionEffect", "GW_Grade", Lighting) :: ColorCorrectionEffect
	grade.Brightness = 0.03
	grade.Contrast = 0.06
	grade.Saturation = 0.12
	grade.TintColor = Color3.fromRGB(255, 251, 242)
	grade.Parent = Lighting
	-- No Sky object: the built-in daytime sky needs no asset id. No bloom: it costs frames.
end

return ArenaTheme
