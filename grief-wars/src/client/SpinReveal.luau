--!strict
-- SpinReveal: the juicy opening sequence of the round-start spin, in the rolled rarity's colour.
-- No image assets: everything is frames, UIStroke rings and tweens.
--
-- Beats (one sound cue each, see Sfx):
--   1 wobble   the mystery hex shakes faster and faster            spin_wobble   (anticipation)
--   2 squash   flattens                                            spin_squash
--   3 stretch  springs up tall                                     spin_stretch
--   4 slam     snaps to the rarity colour, 2-frame freeze, shake   spin_slam + spin_sting_<Rarity>
--   5 light    flash, then slow turning rays behind it
--   6 ring     a shockwave ring rushes out                         spin_ring
--   7 big      a few big rarity shapes shoot out and pop like bubbles
--   8 small    tiny dots keep floating up while the cards show     spin_sparkle  (tail)
-- Higher rarities wobble longer and throw more. With reduced effects: no sequence, just the sting.
--
--   Reveal.play(layer, rarity, done)   done() runs when the cards should appear

local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local Shapes = require(script.Parent.UiShapes)

local T = Ui.Theme
local Reveal = {}
local rng = Random.new()

local function tierOf(rarity: string): number
	local list = Ui.Config.Rarities
	return (typeof(list) == "table" and table.find(list, rarity)) or 1
end

local function dot(parent: Instance, color: Color3, px: number, position: UDim2): Frame
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = position
	frame.Size = UDim2.fromOffset(px, px)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	local round = Instance.new("UICorner")
	round.CornerRadius = T.Pill
	round.Parent = frame
	frame.Parent = parent
	return frame
end

local function ring(layer: Instance, centre: UDim2, color: Color3, toPx: number, seconds: number)
	local shock = Shapes.ring(color, 60, 12)
	shock.Position = centre
	shock.Parent = layer
	local stroke = shock:FindFirstChildOfClass("UIStroke")
	Ui.tween(shock, seconds, { Size = UDim2.fromOffset(toPx, toPx) }, Enum.EasingStyle.Quart)
	if stroke then
		Ui.tween(stroke, seconds, { Transparency = 1, Thickness = 2 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	task.delay(seconds + 0.05, function()
		shock:Destroy()
	end)
end

local function rays(layer: Instance, centre: UDim2, color: Color3): Frame
	local sun = Instance.new("Frame")
	sun.Name = "Rays"
	sun.AnchorPoint = Vector2.new(0.5, 0.5)
	sun.Position = centre
	sun.Size = UDim2.fromOffset(40, 40)
	sun.BackgroundTransparency = 1
	sun.ZIndex = 0
	for i = 0, 3 do
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.Size = UDim2.fromScale(1, 0.09)
		bar.Rotation = i * 45
		bar.BackgroundColor3 = color
		bar.BackgroundTransparency = 0.35
		bar.BorderSizePixel = 0
		bar.Parent = sun
	end
	sun.Parent = layer
	Ui.tween(sun, 0.3, { Size = UDim2.fromOffset(520, 520) }, Enum.EasingStyle.Back)
	Ui.tween(sun, 2.4, { Rotation = 80 }, Enum.EasingStyle.Linear)
	task.delay(1.1, function()
		for _, bar in sun:GetChildren() do
			if bar:IsA("Frame") then
				Ui.tween(bar, 0.6, { BackgroundTransparency = 1 })
			end
		end
		task.delay(0.7, function()
			sun:Destroy()
		end)
	end)
	return sun
end

local function bigParticles(layer: Instance, centre: UDim2, rarity: string, count: number)
	for i = 1, count do
		local angle = (i / count) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local reach = rng:NextNumber(130, 210)
		local shape = Ui.rarityBadge(rarity, { Parent = layer, Px = rng:NextInteger(24, 36), AnchorPoint = Vector2.new(0.5, 0.5), Position = centre })
		local grow = Instance.new("UIScale")
		grow.Parent = shape
		Ui.tween(shape, 0.38, { Position = centre + UDim2.fromOffset(math.cos(angle) * reach, math.sin(angle) * reach * 0.7),
			Rotation = rng:NextNumber(-120, 120) }, Enum.EasingStyle.Quart)
		task.delay(0.36 + i * 0.02, function() -- pop like a bubble
			Ui.tween(grow, 0.09, { Scale = 1.5 })
			task.delay(0.1, function()
				shape:Destroy()
			end)
		end)
	end
end

local function smallParticles(layer: Instance, centre: UDim2, color: Color3, count: number)
	for i = 1, count do
		local start = centre + UDim2.fromOffset(rng:NextNumber(-150, 150), rng:NextNumber(-20, 60))
		local spark = dot(layer, if i % 3 == 0 then T.Paper else color, rng:NextInteger(4, 8), start)
		local life = rng:NextNumber(0.9, 1.6)
		task.delay(i * 0.03, function()
			Ui.tween(spark, life, { Position = start + UDim2.fromOffset(rng:NextNumber(-20, 20), -rng:NextNumber(70, 150)), BackgroundTransparency = 1 },
				Enum.EasingStyle.Sine)
			task.delay(life + 0.05, function()
				spark:Destroy()
			end)
		end)
	end
end

function Reveal.play(layer: Frame, rarity: string, done: () -> ())
	local color = Ui.rarityColor(rarity)
	if Ui.reduced() then
		Sfx.play("spin_sting_" .. rarity)
		done()
		return
	end
	local tier = tierOf(rarity)
	local centre = UDim2.fromScale(0.5, 0.46)
	local base = 110
	local capsule = Ui.hex({ Parent = layer, Px = base, Color = T.Paper, AnchorPoint = Vector2.new(0.5, 0.5), Position = centre, ZIndex = 3 })
	local question = Ui.label({ Parent = capsule, Text = "?", TextSize = T.Text.Shout + 16, Color = T.Ink, Stroke = 0, ZIndex = 4 })
	Ui.pop(capsule)

	task.spawn(function()
		-- 1 wobble: faster and wider each swing, and longer for a better roll (0.65 s for a Common,
		-- about 1.3 s for a Mythic). One rattle per shake; the cue climbs a semitone each time.
		-- The colour climb: a pale light steps up one rarity colour at a time and stops at the real
		-- result. It never shows a colour above it (no near-miss teasing, EFFECTS_AND_SOUND.md part B).
		local rarities: { string } = if typeof(Ui.Config.Rarities) == "table" then Ui.Config.Rarities else {}
		local swings = 3 + tier * 2
		local climbed = 0
		for i = 1, swings do
			local t = math.max(0.07, 0.16 - i * 0.01)
			Sfx.vary("spin_wobble")
			Ui.tween(capsule, t, { Rotation = (if i % 2 == 0 then 1 else -1) * math.min(5 + i * 2, 24) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			local due = math.floor(i * (tier - 1) / swings)
			if due > climbed then
				climbed = due
				local step = rarities[climbed + 1]
				if step then
					Ui.setShapeColor(capsule, Ui.rarityColor(step):Lerp(T.Paper, 0.45))
				end
				Sfx.play("spin_step_" .. tostring(math.min(climbed, 4))) -- four notes, each one higher
			end
			task.wait(t)
			if not capsule.Parent then
				return -- the screen was closed mid-sequence
			end
		end
		if tier >= 5 then
			-- Mythic and Divine: it goes completely still, one breath in, then it goes off.
			Ui.tween(capsule, 0.08, { Rotation = 0 })
			task.wait(0.2)
			Sfx.play("mythic_inhale") -- 200 ms before the squash
			task.wait(0.2)
			if not capsule.Parent then
				return
			end
		end
		-- 2 squash, 3 stretch
		Sfx.vary("spin_squash")
		Ui.tween(capsule, 0.09, { Size = UDim2.fromOffset(base * 1.35, base * 0.62), Rotation = 0 })
		task.wait(0.09)
		Sfx.vary("spin_stretch")
		Ui.tween(capsule, 0.11, { Size = UDim2.fromOffset(base * 0.72, base * 1.45) }, Enum.EasingStyle.Back)
		task.wait(0.11)
		if not capsule.Parent then
			return
		end
		-- 4 slam: the colour is the reveal
		Sfx.vary("spin_slam")
		Sfx.play("spin_sting_" .. rarity)
		Ui.setShapeColor(capsule, color)
		question.Visible = false
		capsule.Size = UDim2.fromOffset(base * 1.3, base * 1.3)
		local badge = Ui.rarityBadge(rarity, { Parent = capsule, Px = 60, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 4 })
		Ui.setShapeColor(badge, T.Paper) -- the shape, punched out of the coloured hex
		-- 5 light: a short flash (kept soft and brief), then rays
		local flash = Instance.new("Frame")
		flash.AnchorPoint = Vector2.new(0.5, 0.5)
		flash.Position = UDim2.fromScale(0.5, 0.5)
		flash.Size = UDim2.fromScale(3, 3)
		flash.BackgroundColor3 = color
		flash.BackgroundTransparency = 0.45
		flash.BorderSizePixel = 0
		flash.ZIndex = 2
		flash.Parent = layer
		Ui.tween(flash, 0.28, { BackgroundTransparency = 1 })
		task.delay(0.3, function()
			flash:Destroy()
		end)
		task.wait(0.05) -- the freeze: nothing moves for a couple of frames
		rays(layer, centre, color)
		-- shake the whole layer
		local rest = layer.Position
		for i = 1, 5 do
			layer.Position = rest + UDim2.fromOffset(rng:NextInteger(-7, 7) * (6 - i) / 5, rng:NextInteger(-7, 7) * (6 - i) / 5)
			task.wait(0.025)
		end
		layer.Position = rest
		-- 6 ring, 7 big particles, 8 small particles
		Sfx.vary("spin_ring")
		ring(layer, centre, color, 760, 0.45)
		if tier >= 3 then
			task.delay(0.08, ring, layer, centre, T.Paper, 620, 0.5)
		end
		bigParticles(layer, centre, rarity, math.min(4 + tier, 10))
		Ui.tween(capsule, 0.2, { Size = UDim2.fromOffset(base, base) }, Enum.EasingStyle.Back)
		task.wait(0.3)
		Sfx.vary("spin_sparkle")
		smallParticles(layer, centre, color, math.min(10 + tier * 2, 22))
		if capsule.Parent then
			local shrink = Instance.new("UIScale")
			shrink.Name = "PopScale"
			local old = capsule:FindFirstChild("PopScale")
			if old then
				old:Destroy()
			end
			shrink.Parent = capsule
			Ui.tween(shrink, 0.15, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			task.delay(0.16, function()
				capsule:Destroy()
			end)
			done()
		end
	end)
end

return Reveal
