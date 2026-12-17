--!strict
-- UiShapes: every icon shape in the game, built from plain frames (no image assets, no emoji).
-- Screens normally reach these through Ui.rarityBadge and Ui.hex; use this module directly
-- only for special cases (shockwave rings, cooldown pips).
--
-- Each shape is drawn twice: an ink layer with every piece grown by the outline width, and
-- the colour layer on top. That gives one clean outline around overlapping pieces.
--
--   Shapes.rarity(shape, color, ink, px) -> Frame   circle | diamond | triangle | star | crown | sunburst
--   Shapes.hex(px, color, ink, cracked) -> Frame    the signature cracked hex tile
--   Shapes.setColor(frame, color)                   recolour a shape made here
--   Shapes.ring(color, px, thickness) -> Frame      a hollow circle (shockwaves)
--   Shapes.pips(parent, count, radius, px, ink) -> { Frame }   dots on a circle (radial cooldown)

local Shapes = {}

-- A piece: width, height, centre x, centre y (all 0..1 of the box), rotation, round?
type Piece = { any }

local SPECS: { [string]: { Piece } } = {
	circle = { { 0.88, 0.88, 0.5, 0.5, 0, true } },
	diamond = { { 0.64, 0.64, 0.5, 0.5, 45 } },
	-- A stack of bars; chunky on purpose, it reads as a triangle from 14 px up.
	triangle = {
		{ 0.16, 0.16, 0.5, 0.16, 0 }, { 0.32, 0.16, 0.5, 0.30, 0 }, { 0.48, 0.16, 0.5, 0.44, 0 },
		{ 0.64, 0.16, 0.5, 0.58, 0 }, { 0.80, 0.16, 0.5, 0.72, 0 }, { 0.94, 0.16, 0.5, 0.86, 0 },
	},
	-- Six chunky points.
	star = { { 0.96, 0.30, 0.5, 0.5, 0 }, { 0.96, 0.30, 0.5, 0.5, 60 }, { 0.96, 0.30, 0.5, 0.5, 120 } },
	crown = {
		{ 0.86, 0.30, 0.5, 0.78, 0 }, { 0.86, 0.22, 0.5, 0.60, 0 },
		{ 0.30, 0.30, 0.20, 0.44, 45 }, { 0.34, 0.34, 0.5, 0.38, 45 }, { 0.30, 0.30, 0.80, 0.44, 45 },
	},
	-- A disc with eight thin rays.
	sunburst = {
		{ 1.0, 0.13, 0.5, 0.5, 0 }, { 1.0, 0.13, 0.5, 0.5, 45 }, { 1.0, 0.13, 0.5, 0.5, 90 }, { 1.0, 0.13, 0.5, 0.5, 135 },
		{ 0.58, 0.58, 0.5, 0.5, 0, true },
	},
	-- A regular hexagon is exactly three rectangles (side x flat-to-flat) turned 0, 60, 120.
	hex = { { 0.5, 0.866, 0.5, 0.5, 0 }, { 0.5, 0.866, 0.5, 0.5, 60 }, { 0.5, 0.866, 0.5, 0.5, 120 } },
}

local function piece(parent: Instance, color: Color3, spec: Piece, grow: number, name: string): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.new(spec[1], grow, spec[2], grow)
	frame.Position = UDim2.fromScale(spec[3], spec[4])
	frame.Rotation = spec[5]
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	if spec[6] then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = frame
	end
	frame.Parent = parent
	return frame
end

local function build(shape: string, color: Color3, ink: Color3, px: number): Frame
	local box = Instance.new("Frame")
	box.Name = "Shape_" .. shape
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromOffset(px, px)
	local spec = SPECS[shape] or SPECS.circle
	local outline = math.clamp(math.floor(px * 0.09 + 0.5), 2, 4)
	for _, item in spec do
		piece(box, ink, item, outline * 2, "Ink")
	end
	for _, item in spec do
		piece(box, color, item, 0, "Fill")
	end
	return box
end

function Shapes.rarity(shape: string, color: Color3, ink: Color3, px: number): Frame
	return build(shape, color, ink, px)
end

-- The signature mark. Frames cannot be masked, so the "broken corner" is drawn as a zigzag
-- crack across the top-right corner plus the chip that came off, floating just outside it.
function Shapes.hex(px: number, color: Color3, ink: Color3, cracked: boolean): Frame
	local box = build("hex", color, ink, px)
	box.Name = "CrackedHex"
	if cracked then
		piece(box, ink, { 0.26, 0.05, 0.70, 0.24, 62 }, 0, "Crack")
		piece(box, ink, { 0.18, 0.05, 0.60, 0.33, -18 }, 0, "Crack")
		piece(box, ink, { 0.16, 0.05, 0.53, 0.42, 58 }, 0, "Crack")
		piece(box, ink, { 0.17, 0.17, 0.90, 0.10, 24 }, 4, "Ink")
		piece(box, color, { 0.17, 0.17, 0.90, 0.10, 24 }, 0, "Fill")
	end
	return box
end

function Shapes.setColor(shape: Instance, color: Color3)
	for _, child in shape:GetChildren() do
		if child.Name == "Fill" and child:IsA("Frame") then
			child.BackgroundColor3 = color
		end
	end
end

function Shapes.ring(color: Color3, px: number, thickness: number): Frame
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Size = UDim2.fromOffset(px, px)
	ring.BackgroundTransparency = 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = ring
	return ring
end

-- Dots on a circle around the centre of `parent`, starting at 12 o'clock, clockwise.
function Shapes.pips(parent: Instance, count: number, radius: number, px: number, ink: Color3): { Frame }
	local pips = {}
	for i = 1, count do
		local angle = (i - 1) / count * math.pi * 2
		local pip = Instance.new("Frame")
		pip.Name = "Pip"
		pip.AnchorPoint = Vector2.new(0.5, 0.5)
		pip.Position = UDim2.new(0.5, math.sin(angle) * radius, 0.5, -math.cos(angle) * radius)
		pip.Size = UDim2.fromOffset(px, px)
		pip.BackgroundColor3 = ink
		pip.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = pip
		local stroke = Instance.new("UIStroke")
		stroke.Color = ink
		stroke.Thickness = 2
		stroke.Parent = pip
		pip.Parent = parent
		table.insert(pips, pip)
	end
	return pips
end

return Shapes
