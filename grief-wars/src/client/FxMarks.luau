--!strict
-- FxMarks: the flat, camera-facing sticker pieces of effects. Built from plain frames on a
-- BillboardGui sized in studs, with the UI's ink outline, so the world effects and the HUD
-- look like one sticker set. Shapes carry the meaning; colour is never the only signal.
--
--   Marks.emblem(target, rarity, studs, seconds, offset?)    the rarity's own shape, popping like a sticker slap
--   Marks.debuff(kind, target, studs, seconds, offset?) -> BillboardGui?   stun | slow | blind | invert | freeze | walk
--   Marks.card(target, text, color, studs, seconds, rise?)   a short word or number ("+1", "!", "bye, Sam!")
--   Marks.poof(position, color, studs)                       a cartoon puff where someone left the arena
-- `target` is a Vector3 or an Instance to stick to; `offset` lifts the mark above it.

local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent.Ui)
local Shapes = require(script.Parent.UiShapes)
local Kit = require(script.Parent.FxKit)

local Marks = {}

local INK = Ui.Theme.Ink
local PAPER = Ui.Theme.Paper
local rarityShapes: { [string]: string } = Ui.Config.RarityShapes or {}

-- A piece: width, height, centre x, centre y (0..1 of the box), rotation, round?, dark?
type Piece = { any }
local function ringOfDots(): { Piece }
	local dots = {}
	for i = 0, 5 do
		local angle = i / 6 * math.pi * 2
		table.insert(dots, { 0.22 - i * 0.015, 0.22 - i * 0.015, 0.5 + math.sin(angle) * 0.34, 0.5 - math.cos(angle) * 0.34, 0, true })
	end
	return dots
end
local MARKS: { [string]: { Piece } } = {
	-- three stars circling
	stun = { { 0.3, 0.3, 0.5, 0.2, 45 }, { 0.3, 0.3, 0.2, 0.72, 45 }, { 0.3, 0.3, 0.8, 0.72, 45 } },
	-- a snail: shell, spiral dot, foot, head
	slow = { { 0.62, 0.62, 0.42, 0.44, 0, true }, { 0.9, 0.2, 0.5, 0.84, 0, true }, { 0.2, 0.38, 0.88, 0.62, 0, true }, { 0.24, 0.24, 0.42, 0.44, 0, true, true } },
	-- googly glasses
	blind = { { 0.46, 0.46, 0.27, 0.5, 0, true }, { 0.46, 0.46, 0.73, 0.5, 0, true }, { 0.2, 0.1, 0.5, 0.5, 0 }, { 0.17, 0.17, 0.31, 0.56, 0, true, true }, { 0.17, 0.17, 0.69, 0.44, 0, true, true } },
	-- two arrows swapping places
	invert = { { 0.66, 0.16, 0.46, 0.3, 0 }, { 0.28, 0.28, 0.84, 0.3, 45 }, { 0.66, 0.16, 0.54, 0.7, 0 }, { 0.28, 0.28, 0.16, 0.7, 45 } },
	-- a "buffering" wheel of dots
	freeze = ringOfDots(),
	-- an antenna with a zigzag signal
	walk = { { 0.12, 0.6, 0.4, 0.62, 0 }, { 0.28, 0.28, 0.4, 0.24, 0, true }, { 0.3, 0.1, 0.74, 0.3, 30 }, { 0.3, 0.1, 0.74, 0.46, -30 } },
}
local SPINS: { [string]: number } = { stun = 1.2, freeze = 1.6 } -- seconds per turn

local function piece(parent: Instance, color: Color3, spec: Piece, grow: number)
	local frame = Instance.new("Frame")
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
end

-- A box that fills the board and pops in: 0.5 -> 1.3 -> 1, then shrinks away at the end.
local function popBox(board: BillboardGui, seconds: number): Frame
	local box = Instance.new("Frame")
	box.BackgroundTransparency = 1
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromScale(0.8, 0.8)
	local scale = Instance.new("UIScale")
	scale.Parent = box
	box.Parent = board
	if Kit.quality() == 0 then
		scale.Scale = 1 -- reduced effects: the mark is kept, the bounce is not
	else
		scale.Scale = 0.5
		Ui.tween(scale, 0.12, { Scale = 1.3 }).Completed:Once(function()
			Ui.tween(scale, 0.08, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		end)
	end
	task.delay(math.max(seconds - 0.12, 0.05), function()
		if scale.Parent then
			Ui.tween(scale, 0.1, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end)
	return box
end

local function lift(board: BillboardGui, offset: number?)
	if offset then
		board.StudsOffsetWorldSpace = Vector3.new(0, offset, 0)
	end
end

function Marks.emblem(target: Vector3 | Instance, rarity: string, studs: number, seconds: number, offset: number?)
	local position = if typeof(target) == "Vector3" then target else nil
	if position and Kit.lod(position) == 0 then
		return
	end
	local board = Kit.board(target, studs, seconds)
	if not board then
		return
	end
	lift(board, offset)
	local box = popBox(board, seconds)
	box.Rotation = math.random(-12, 12)
	local shape = Shapes.rarity(rarityShapes[rarity] or "circle", Ui.rarityColor(rarity), INK, 48)
	shape.Size = UDim2.fromScale(1, 1)
	shape.Parent = box
end

function Marks.debuff(kind: string, target: Vector3 | Instance, studs: number, seconds: number, offset: number?): BillboardGui?
	local spec = MARKS[kind]
	local board = if spec then Kit.board(target, studs, seconds) else nil
	if not board then
		return nil
	end
	lift(board, offset)
	local box = popBox(board, seconds)
	for _, item in spec do
		piece(box, INK, item, 5)
	end
	for _, item in spec do
		piece(box, if item[7] then INK else PAPER, item, 0)
	end
	local turn = SPINS[kind]
	if turn and Kit.quality() > 0 then
		TweenService:Create(box, TweenInfo.new(turn, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()
	end
	return board
end

function Marks.card(target: Vector3 | Instance, text: string, color: Color3, studs: number, seconds: number, rise: number?)
	local board = Kit.board(target, studs, seconds)
	if not board then
		return
	end
	board.Size = UDim2.fromScale(studs * 4, studs)
	local box = popBox(board, seconds)
	box.Size = UDim2.fromScale(1, 1)
	box.Rotation = math.random(-5, 5)
	local label = Ui.label({ Parent = box, Text = text, Color = color, TextSize = 24 })
	label.TextScaled = true
	if rise and Kit.quality() > 0 then
		Ui.tween(board, seconds, { StudsOffsetWorldSpace = board.StudsOffsetWorldSpace + Vector3.new(0, rise, 0) })
	end
end

function Marks.poof(position: Vector3, color: Color3, studs: number)
	if Kit.lod(position) == 0 then
		return
	end
	local board = Kit.board(position, studs, 0.45)
	if not board then
		return
	end
	local box = popBox(board, 0.45)
	local puffs: { Piece } = { { 0.6, 0.6, 0.5, 0.42, 0, true }, { 0.44, 0.44, 0.24, 0.62, 0, true }, { 0.44, 0.44, 0.76, 0.62, 0, true }, { 0.4, 0.3, 0.5, 0.68, 0, true } }
	for _, item in puffs do
		piece(box, INK, item, 5)
	end
	for _, item in puffs do
		piece(box, color, item, 0)
	end
end

return Marks
