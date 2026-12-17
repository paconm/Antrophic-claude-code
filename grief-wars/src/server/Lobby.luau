--!strict
-- The lobby: a small "sticker" hub on a cake stand east of the arena, plus the one-time
-- world set-up (backdrop and lighting). Built from plain Parts. Not yet run in Studio.
--
-- Read in one look: players spawn on the cracked-hex mark facing west, where a floor arrow
-- and a gate frame the arena below and the pancake tower behind it.
-- Kept from the greybox because other code or tools rely on it: the folder "Lobby", the
-- 48 x 48 "LobbyFloor" centred on the given position, and the spawn 1.5 studs above it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local ArenaTheme = require(script.Parent.ArenaTheme)

local Theme = Config.Theme
local prop = ArenaTheme.prop
local HALF = 24 -- half the floor width
local WALL_HEIGHT = 16 -- more than twice the 7.2-stud jump

local Lobby = {}

local function solid(size: Vector3, cframe: CFrame, color: Color3, parent: Instance, name: string): Part
	local part = prop(nil, size, cframe, color, parent, name)
	part.CanCollide = true
	part.CanQuery = true
	return part
end

-- A hexagon from three slabs. `face` has its Y axis pointing out of the surface.
local function hexagon(face: CFrame, width: number, thickness: number, color: Color3, parent: Instance)
	for turn = 0, 2 do
		prop(nil, Vector3.new(width, thickness, width / math.sqrt(3)), face * CFrame.Angles(0, math.rad(60 * turn), 0), color, parent, "Mark")
	end
end

-- The game's mark: a slime hexagon with an ink outline and one corner broken off.
-- `face` is the centre on the surface (Y pointing out); `lift` is the gap between the stacked
-- layers (small on the floor, larger on a far sign so the layers never flicker).
local function crackedHex(face: CFrame, width: number, lift: number, parent: Instance)
	local thickness = 0.12
	local radius = width / math.sqrt(3) -- centre to corner
	local function layer(n: number): CFrame
		return face * CFrame.new(0, thickness / 2 + n * lift, 0)
	end
	hexagon(layer(0), width * 1.13, thickness, Theme.Ink, parent)
	hexagon(layer(1), width, thickness, Theme.Slime, parent)
	-- The broken corner: a paper-coloured chip hides it (the mark always sits on paper),
	-- a zigzag ink crack runs along the break and the broken-off piece lies next to it.
	local cut = radius * 0.38
	local corner = CFrame.Angles(0, math.rad(30), 0)
	local deep = cut + radius * 0.06
	prop(nil, Vector3.new(deep, thickness, radius * 1.5), layer(2) * corner * CFrame.new(radius * 1.13 - cut + deep / 2, 0, 0), Theme.Paper, parent, "Mark")
	for i = -1, 1 do
		prop(nil, Vector3.new(radius * 0.09, thickness, radius * 0.5), layer(3) * corner * CFrame.new(radius * 1.13 - cut, 0, i * radius * 0.42) * CFrame.Angles(0, math.rad(if i == 0 then -24 else 24), 0), Theme.Ink, parent, "Mark")
	end
	local shard = corner * CFrame.new(radius * 1.02, 0, radius * 0.2) * CFrame.Angles(0, math.rad(25), 0)
	prop(nil, Vector3.new(radius * 0.36, thickness, radius * 0.36), layer(3) * shard, Theme.Ink, parent, "Mark")
	prop(nil, Vector3.new(radius * 0.24, thickness, radius * 0.24), layer(4) * shard, Theme.Slime, parent, "Mark")
end

local function sign(part: BasePart, face: Enum.NormalId, text: string)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = text
	label.TextScaled = true
	label.TextColor3 = Theme.Paper
	label.Parent = gui
	gui.Parent = part
end

-- Builds the lobby around `position` (the centre of the floor slab) and returns its spawn.
function Lobby.build(position: Vector3, arenaOrigin: Vector3): SpawnLocation
	local folder = Instance.new("Folder")
	folder.Name = "Lobby"
	local top = position + Vector3.new(0, 1, 0) -- centre of the floor's top face
	local toArena = Vector3.new(arenaOrigin.X - position.X, 0, arenaOrigin.Z - position.Z).Unit
	-- Everything below is laid out in this frame: -Z of `frame` points at the arena.
	local frame = CFrame.lookAt(top, top + toArena)

	-- Floor: a paper sticker with an ink outline.
	local floor = solid(Vector3.new(HALF * 2, 2, HALF * 2), frame * CFrame.new(0, -1, 0), Theme.Paper, folder, "LobbyFloor")
	floor.CastShadow = false
	prop(nil, Vector3.new(HALF * 2 + 4, 1.6, HALF * 2 + 4), frame * CFrame.new(0, -1.4, 0), Theme.Ink, folder, "Outline")

	-- Safe on all four sides: invisible walls taller than any jump. Low ink kerbs with a slime
	-- stripe show where they are; the arena side only has a low kerb, so the view stays open.
	for index, offset in { Vector3.new(HALF + 0.5, 0, 0), Vector3.new(-HALF - 0.5, 0, 0), Vector3.new(0, 0, HALF + 0.5), Vector3.new(0, 0, -HALF - 0.5) } do
		local along = if offset.X ~= 0 then Vector3.new(1, 0, HALF * 2 + 2) else Vector3.new(HALF * 2 + 2, 0, 1)
		local wall = solid(along + Vector3.new(0, WALL_HEIGHT, 0), frame * CFrame.new(offset + Vector3.new(0, WALL_HEIGHT / 2, 0)), Theme.Ink, folder, "Rail")
		wall.Transparency = 1
		local front = index == 4
		local height = if front then 0.6 else 3
		local inward = offset.Unit * -1
		solid(along + Vector3.new(0, height, 0), frame * CFrame.new(offset + inward + Vector3.new(0, height / 2, 0)), Theme.Ink, folder, "Kerb")
		if not front then
			prop(nil, along + Vector3.new(0, 0.5, 0), frame * CFrame.new(offset + inward + Vector3.new(0, height + 0.25, 0)), Theme.Slime, folder, "KerbStripe")
		end
	end

	-- The spawn: in the middle, unseen, turned so new characters face the arena.
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(16, 1, 16)
	spawn.CFrame = frame * CFrame.new(0, 0.5, 0)
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.CastShadow = false
	spawn.Parent = folder

	-- The cracked-hex mark under the spawn, and an arrow of three bars pointing at the gate.
	crackedHex(frame * CFrame.new(0, 0.01, 0), 20, 0.04, folder)
	for index, depth in { -14.5, -18, -21 } do
		prop(nil, Vector3.new(12 - index * 3, 0.12, 2.2), frame * CFrame.new(0, 0.07, depth), Theme.Slime, folder, "Arrow")
	end

	-- The gate on the arena side: two posts and a beam high enough to look under.
	for _, side in { -13, 13 } do
		prop(nil, Vector3.new(2, 13, 2), frame * CFrame.new(side, 6.5, -HALF + 1.5), Theme.Ink, folder, "GatePost")
	end
	local beam = prop(nil, Vector3.new(30, 4, 2.4), frame * CFrame.new(0, 15, -HALF + 1.5), Theme.Ink, folder, "GateBeam")
	sign(beam, Enum.NormalId.Back, "NEXT ROUND THIS WAY")
	prop(nil, Vector3.new(30, 0.6, 2.8), frame * CFrame.new(0, 17.3, -HALF + 1.5), Theme.Slime, folder, "GateStripe")

	-- Behind the spawn, outside the wall: a tall board with the mark, turned toward the arena.
	-- From the arena this is the east landmark.
	local board = frame * CFrame.new(0, 26, HALF + 1.6)
	prop(nil, Vector3.new(48, 48, 1), board * CFrame.new(0, 0, 0.6), Theme.Ink, folder, "BoardOutline")
	prop(nil, Vector3.new(44, 44, 1), board, Theme.Paper, folder, "Board")
	for _, side in { -16, 16 } do
		prop(nil, Vector3.new(2.5, 6, 1), board * CFrame.new(side, -25, 0.3), Theme.Ink, folder, "BoardLeg")
	end
	-- Y out of the board's front (toward the arena), X up.
	crackedHex(board * CFrame.new(0, 0, -0.5) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.Angles(0, math.rad(-90), 0), 26, 0.15, folder)

	-- The cake stand that holds the lobby up from the counter.
	local drop = Theme.CounterDrop + (position.Y - arenaOrigin.Y) - 1
	local foot = top + Vector3.new(0, -2, 0)
	local upright = CFrame.Angles(0, 0, math.rad(90))
	prop(Enum.PartType.Cylinder, Vector3.new(drop, 14, 14), CFrame.new(foot - Vector3.new(0, drop / 2, 0)) * upright, Theme.Permanent, folder, "Stand")
	prop(Enum.PartType.Cylinder, Vector3.new(4, 44, 44), CFrame.new(foot - Vector3.new(0, drop - 2, 0)) * upright, Theme.Plate, folder, "StandFoot")

	folder.Parent = workspace
	return spawn
end

-- The world around the arena and the light: once per server.
function Lobby.world(arenaOrigin: Vector3)
	local maxRings = 0
	for _, size in Config.ArenaSizes do
		maxRings = math.max(maxRings, size.rings)
	end
	ArenaTheme.backdrop(arenaOrigin, maxRings)
	ArenaTheme.lighting()
end

return Lobby
