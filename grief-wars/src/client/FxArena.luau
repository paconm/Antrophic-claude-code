--!strict
-- FxArena: the floor itself. Tiles cracking, wobbling and dropping, and the rising goo.
--
--   Tile  crack: a white flash on the face and a few crumbs. Wobble: side to side, faster toward the
--         end, sinking 0.2 studs. Drop: the server removes the tile; a pooled stand-in falls 8 studs
--         and fades in 0.3 s with shards in the tile's colour and a puff ring, so the hole is clear at once.
--         An item break jumps up first and its ring wears the item's rarity colour (FxWarn zones).
--   Goo   solid, a bright top line with a dark band under it, fat bubbles, a screen border when
--         it is within one layer of you. It is the round's clock: readable from every layer.
-- Tiles cost one colour watcher each (about 1,300) and one shared removal listener; nothing per frame.
--
--   Arena.watchTile(tile)   Arena.tileGone(tile)   Arena.dressGoo(part)   Arena.stepGoo(t)   Arena.gooTop()
--   Arena.fixed(shape, size, cframe, color, transparency) -> Part?   a long-lived dressing part (capped)
--   Arena.gone(instance, fn)   run fn once when a server-owned thing leaves

local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local Kit = require(script.Parent.FxKit)
local Style = require(script.Parent.FxStyle)
local Warn = require(script.Parent.FxWarn)

local Arena = {}

local rng = Random.new()
local WHITE, INK = Kit.WHITE, Kit.INK
local colors = Ui.Config.Colors or {}
local GOO: Color3 = colors.Hazard or Color3.fromRGB(120, 220, 90)
local crackColor: Color3? = colors.TileCrack
local wobbleColor: Color3? = colors.TileWobble
local LAYER_GAP: number = (Ui.Config.Tile or {}).LayerGap or 20
local FLAT = CFrame.Angles(0, 0, math.rad(90))
local MAX_FIXED = 60
local MAX_FALLING = 30

local wobbling: { [BasePart]: boolean } = {}
local wobbleCount, fixedCount, fallingCount = 0, 0, 0
local burstWindow, burstsInWindow = 0, 0
local goo: { part: BasePart, line: Part?, band: Part?, lastY: number, rising: boolean, nextBorder: number }? = nil

local function near(a: Color3, b: Color3?): boolean
	return b ~= nil and math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.03
end

local function myDistance(position: Vector3): number
	local root = Kit.myRoot()
	return if root then (root.Position - position).Magnitude else 1000
end

-- Runs `fn` once when a server-owned thing leaves, however the removal reaches this device.
function Arena.gone(item: Instance, fn: () -> ())
	local done = false
	local function run()
		if not done then
			done = true
			fn()
		end
	end
	item.Destroying:Once(run)
	item.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			run()
		end
	end)
end

-- A long-lived dressing part (zones, rims, the goo line). Not pooled, capped, cleaned up by its owner.
function Arena.fixed(shape: Enum.PartType, size: Vector3, cframe: CFrame, color: Color3, transparency: number): Part?
	if fixedCount >= MAX_FIXED then
		return nil
	end
	fixedCount += 1
	local part = Instance.new("Part")
	part.Name = "FxFixed"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Shape, part.Size, part.CFrame, part.Color, part.Transparency = shape, size, cframe, color, transparency
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Parent = Kit.home()
	part.Destroying:Once(function()
		fixedCount -= 1
	end)
	return part
end

----------------------------------------------------------------------
-- Tiles
----------------------------------------------------------------------
-- A tile is three slabs that share one centre: tilt each around that centre and put it back.
-- Local only, and always restored, so it never disagrees with the server for long.
local function wobbleTile(tile: BasePart)
	if Kit.quality() == 0 or wobbling[tile] or wobbleCount >= 12 or Kit.lod(tile.Position) == 0 then
		return
	end
	wobbling[tile] = true
	wobbleCount += 1
	if myDistance(tile.Position) < 24 then
		Sfx.vary("tile_wobble", tile.Position, 0.4)
	end
	local slabs: { [BasePart]: CFrame } = { [tile] = tile.CFrame }
	for _, child in tile:GetChildren() do
		if child:IsA("BasePart") and child.Name == "Tile" then
			slabs[child] = child.CFrame
		end
	end
	task.spawn(function()
		-- Side to side, faster toward the end, sinking 0.2 studs, until the server takes the tile.
		for i = 1, 24 do
			if not tile.Parent then
				break
			end
			local beat = math.max(0.09 - i * 0.004, 0.045)
			local tilt = CFrame.Angles(math.rad(if i % 2 == 0 then 4 else -4), 0, math.rad(if i % 4 < 2 then 2 else -2))
			local sink = Vector3.new(0, math.min(0.02 * i, 0.2), 0)
			for slab, base in slabs do
				if slab.Parent then
					Ui.tween(slab, beat, { CFrame = CFrame.new(base.Position - sink) * tilt * base.Rotation }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				end
			end
			task.wait(beat)
		end
		wobbling[tile] = nil
		wobbleCount -= 1
	end)
end

local function tileCracked(tile: BasePart)
	local top = tile.Position + Vector3.new(0, 0.6, 0)
	if Kit.lod(top) < 2 or Kit.busy() then
		return
	end
	Sfx.vary("tile_crack", top, 0.4)
	Kit.disc(top, WHITE, 3.2, 3.6, 0.15, 0.45) -- core: the crack flashes white
	Kit.motes(top, tile.Color, 4, 8, 0.4, 0.5, Vector3.yAxis, -30) -- crumbs
end

-- The server removed a broken tile: a stand-in drops and fades so the hole is clear within 0.3 s.
function Arena.tileGone(tile: BasePart)
	local centre = tile.Position
	local top = centre + Vector3.new(0, 0.6, 0)
	local lod = Kit.lod(centre)
	if lod == 0 or not (near(tile.Color, wobbleColor) or near(tile.Color, crackColor)) then
		return
	end
	local look = Warn.zoneAt(centre)
	local color = if look then look.color else INK
	Kit.disc(top, color, 2.5, 5, 0.3, 0.5) -- edge: a puff ring, in the item's rarity colour for an item break
	local limit = if Kit.quality() == 0 then 12 else MAX_FALLING
	if fallingCount < limit then
		fallingCount += 1
		local body = Kit.part(Enum.PartType.Cylinder, Vector3.new(1, 7.4, 7.4), CFrame.new(centre) * FLAT, tile.Color)
		if body then
			local down = CFrame.new(centre - Vector3.new(0, 8, 0)) * CFrame.Angles(rng:NextNumber(-0.5, 0.5), 0, rng:NextNumber(-0.5, 0.5)) * FLAT
			if look and Kit.quality() > 0 then -- an item break jumps before it falls
				Ui.tween(body, 0.06, { CFrame = CFrame.new(centre + Vector3.new(0, 0.5, 0)) * FLAT })
				task.delay(0.06, Ui.tween, body, 0.26, { CFrame = down, Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			else
				Ui.tween(body, 0.3, { CFrame = down, Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
			Kit.release(body, 0.36)
		end
		task.delay(0.36, function()
			fallingCount -= 1
		end)
	end
	local mine = myDistance(centre)
	if lod == 2 then
		-- At most 8 particle bursts per quarter second: a 37-tile erase stays inside the budget.
		local t = os.clock()
		if t - burstWindow > 0.25 then
			burstWindow, burstsInWindow = t, 0
		end
		if burstsInWindow < 8 then
			burstsInWindow += 1
			Kit.sparks(centre, tile.Color, 6, 12, 0.5, 0.7, nil, -40) -- shards in the tile's own colour
			if look then
				Style.shards(look, top, 1, 4)
			end
			Kit.dust(top, 3, 5)
		end
		if mine < 30 then
			Sfx.vary(if look then "tile_break" else "tile_drop", centre, 0.5)
		end
	end
	if look then
		local root = Kit.myRoot()
		local under = root ~= nil and mine < 7 and root.Position.Y > centre.Y
		Kit.shake(if under then "Bump" else "Tap", centre, under)
	end
end

function Arena.dressGoo(part: BasePart)
	part.Transparency = 0 -- solid: big see-through surfaces are too heavy for phones and hide nothing useful
	local span = part.Size.X
	local top = part.Position.Y + part.Size.Y / 2
	local centre = Vector3.new(part.Position.X, top, part.Position.Z)
	local line = Arena.fixed(Enum.PartType.Block, Vector3.new(span, 0.3, span), CFrame.new(centre + Vector3.new(0, 0.15, 0)), GOO:Lerp(WHITE, 0.55), 0)
	local band = Arena.fixed(Enum.PartType.Block, Vector3.new(span + 0.4, 1, span + 0.4), CFrame.new(centre - Vector3.new(0, 0.6, 0)), GOO:Lerp(INK, 0.45), 0)
	if line then
		local bubbles = Instance.new("ParticleEmitter") -- fat bubbles that swell and pop, 30 alive at most
		bubbles.Name = "FxBubbles"
		bubbles.Rate = if Kit.quality() == 0 then 3 else 12
		bubbles.Color = ColorSequence.new(GOO:Lerp(WHITE, 0.35))
		bubbles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.85, 2.2), NumberSequenceKeypoint.new(1, 0) })
		bubbles.Lifetime = NumberRange.new(1.6, 2.4)
		bubbles.Speed = NumberRange.new(0.5, 1.5)
		bubbles.EmissionDirection = Enum.NormalId.Top
		bubbles.Parent = line
	end
	goo = { part = part, line = line, band = band, lastY = top, rising = false, nextBorder = 0 }
	Arena.gone(part, function()
		goo = nil
		if line then
			line:Destroy()
		end
		if band then
			band:Destroy()
		end
	end)
end

function Arena.stepGoo(t: number)
	local state = goo
	if not state then
		return
	end
	local part = state.part
	local top = part.Position.Y + part.Size.Y / 2
	if top ~= state.lastY then
		state.lastY = top
		local centre = Vector3.new(part.Position.X, top, part.Position.Z)
		if state.line then
			state.line.CFrame = CFrame.new(centre + Vector3.new(0, 0.15, 0))
		end
		if state.band then
			state.band.CFrame = CFrame.new(centre - Vector3.new(0, 0.6, 0))
		end
		if not state.rising then -- the goo starts: one clear beat, no alarm
			state.rising = true
			Kit.border(GOO, 0.4, 1)
			if state.line and Kit.quality() > 0 then
				state.line.Color = WHITE
				Ui.tween(state.line, 0.8, { Color = GOO:Lerp(WHITE, 0.55) })
			end
		end
	end
	local root = Kit.myRoot()
	if state.rising and root and t > state.nextBorder and root.Position.Y - top < LAYER_GAP then
		state.nextBorder = t + 1.2 -- within one layer of you: the border pulses
		Kit.border(GOO, 0.35, 0.9)
	end
end

Arena.gooTop = function(): number?
	return if goo then goo.lastY else nil
end


function Arena.watchTile(tile: BasePart)
	tile:GetPropertyChangedSignal("Color"):Connect(function()
		if near(tile.Color, crackColor) then
			tileCracked(tile)
			wobbleTile(tile)
		elseif near(tile.Color, wobbleColor) then
			wobbleTile(tile)
		end
	end)
end

return Arena
