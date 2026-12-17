--!strict
-- FxPlayers: effects that belong to a person rather than to an item. The server sends no Fx
-- event for these; they are read from what already replicates (docs/ARCHITECTURE.md):
--   GW_D_* attributes      debuff start (ring snaps shut, the mark pops in and stays) and end ("all clear" pop)
--   GW_PushReady           a ghost pushed: gust, pale rim, wisps (a miss is only a small puff)
--   GW_ShakeReady          a ghost shook a tile: ghost outline on the tile for the 1.5 s warning, "!" if it is yours
--   GW_Lives               life lost: alert border for you; the last life gets its own two-ring warning
--   ForceField             respawn protection: outline shimmer and a ring that closes as the 2 s run out
-- plus the two big shared moments: People.win(name) and People.multi(name, step).
-- Bots have no attributes: their debuffs show as the pop at the hit (Fx.client), not as a lasting mark.

local Players = game:GetService("Players")

local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local Kit = require(script.Parent.FxKit)
local Style = require(script.Parent.FxStyle)
local Marks = require(script.Parent.FxMarks)

local People = {}

local WHITE, INK, NEON = Kit.WHITE, Kit.INK, Kit.NEON
local T = Ui.Theme
local GHOST = Color3.fromRGB(205, 232, 255) -- pale, friendly, never dark
local DOWN = Vector3.new(0, 2.6, 0)
local UP = Vector3.yAxis
local FLAT = CFrame.Angles(0, 0, math.rad(90))
local DEBUFFS = { "stun", "slow", "blind", "invert", "freeze", "walk" }
local ghostConfig: { [string]: number } = Ui.Config.Ghost or {}
local protectTime: number = (Ui.Config.Round or {}).RespawnProtection or 2
local me = Players.LocalPlayer
local highlights = 0

local function rootOf(model: Model?): BasePart?
	local root = model and model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- An outline on a character (Roblox draws at most 31; we never ask for more than 6).
local function outline(model: Model, color: Color3, seconds: number): Highlight?
	if highlights >= 6 then
		return nil
	end
	highlights += 1
	local glow = Instance.new("Highlight")
	glow.Adornee = model
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.OutlineColor = color
	glow.FillColor = color
	glow.FillTransparency = 0.8
	glow.Parent = Kit.home()
	task.delay(seconds, function()
		highlights -= 1
		glow:Destroy()
	end)
	return glow
end

----------------------------------------------------------------------
-- Respawn protection
----------------------------------------------------------------------
function People.shimmer(model: Model, field: Instance)
	local root = rootOf(model)
	if not root or Kit.lod(root.Position) == 0 then
		return
	end
	pcall(function()
		(field :: any).Visible = false -- our own shimmer replaces the default sparkle ball
	end)
	local feet = root.Position - DOWN
	Sfx.vary("respawn", root.Position, 0.5)
	Kit.pulse(root.Position, WHITE, 2, 7, 0.15, NEON) -- core: the pop of arriving
	Kit.ring(feet, WHITE, 1, 6, 0.35) -- edge
	Kit.motes(root.Position, WHITE, 10, 8, 0.8, 0.4, UP, 5)
	outline(model, WHITE, protectTime) -- body: "you cannot hit me yet", readable for attackers too
	-- A ring at the feet closes as the protection runs out, then pops: fair warning for both sides.
	local timer = Kit.disc(feet, WHITE, 4, 1.2, protectTime, 0.55, true)
	if timer then
		Kit.follow(timer, root, CFrame.new(0, -2.7, 0) * FLAT, protectTime)
	end
	task.delay(protectTime, function()
		if root.Parent then
			Kit.ring(root.Position - DOWN, WHITE, 1.2, 4, 0.25)
		end
	end)
end

----------------------------------------------------------------------
-- Debuff marks above heads
----------------------------------------------------------------------
local marks: { [Player]: { [string]: { board: BillboardGui?, token: number } } } = {}

local function clearMark(player: Player, kind: string, pop: boolean)
	local mine = marks[player]
	local mark = mine and mine[kind]
	if not mark then
		return
	end
	mine[kind] = nil
	if mark.board then
		mark.board:Destroy()
	end
	local root = rootOf(player.Character)
	if pop and root and Kit.lod(root.Position) == 2 then -- the small "all clear"
		Sfx.vary("debuff_off", root.Position, 0.4)
		Kit.ring(root.Position - DOWN, WHITE, 1, 3.5, 0.25)
		Kit.motes(root.Position + Vector3.new(0, 3, 0), WHITE, 5, 6, 0.5, 0.35, UP, 4)
	end
end

local function debuffChanged(player: Player, kind: string)
	local ends = player:GetAttribute("GW_D_" .. kind)
	local left = if typeof(ends) == "number" then ends - Ui.serverNow() else 0
	if left <= 0.05 then
		clearMark(player, kind, true)
		return
	end
	local root = rootOf(player.Character)
	if not root or Kit.lod(root.Position) == 0 then
		return
	end
	local mine = marks[player] or {}
	marks[player] = mine
	local old = mine[kind]
	local token = if old then old.token + 1 else 1
	if old and old.board then
		old.board:Destroy()
	end
	local stacked = 0
	for _ in mine do
		stacked += 1
	end
	if not old then
		Kit.pulse(root.Position + Vector3.new(0, 2.5, 0), WHITE, 6, 1.5, 0.12) -- core: a ring snapping shut round the head
		Kit.motes(root.Position + Vector3.new(0, 4, 0), T.Paper, 5, 4, 1, 0.4, UP, 3)
		if kind == "freeze" then
			Kit.dust(root.Position - DOWN, 5, 4) -- a small frost puff on the feet
		end
		stacked += 1
	end
	mine[kind] = { board = Marks.debuff(kind, root, 3, left, 4.3 + (stacked - 1) * 2.6), token = token }
	task.delay(left, function()
		local now = marks[player] and marks[player][kind]
		if now and now.token == token then
			clearMark(player, kind, true)
		end
	end)
end

----------------------------------------------------------------------
-- Ghost actions
----------------------------------------------------------------------
local function ghostPush(player: Player, landed: boolean)
	local root = rootOf(player.Character)
	if not root or Kit.lod(root.Position) < 2 then
		return
	end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis
	local hands = root.Position + look * 1.5
	Kit.pulse(hands, WHITE, 0.6, if landed then 2.4 else 1.4, 0.12) -- core: a small white puff at the hands
	if not landed then
		return
	end
	if player ~= me then -- the HUD already plays your own
		Sfx.vary("ghost_push", hands, 0.5)
	end
	local reach: number = ghostConfig.PushRange or 8
	local gust = Kit.part(Enum.PartType.Ball, Vector3.new(2, 2, 1), CFrame.lookAt(hands, hands + look), GHOST, 0.45) -- body
	if gust then
		Ui.tween(gust, 0.22, { CFrame = CFrame.lookAt(hands + look * reach, hands + look * (reach + 1)), Size = Vector3.new(3.4, 3.4, 1.4), Transparency = 1 })
		Kit.release(gust, 0.26)
	end
	Kit.ring(root.Position - DOWN + look * 2, GHOST, 0.8, 3, 0.25) -- edge: pale rim
	Kit.motes(hands, GHOST, 4, reach * 2.5, 0.4, 0.7, look, 0) -- 4 wisps
	local mine = Kit.myRoot()
	if mine and player ~= me and (mine.Position - hands).Magnitude < reach + 2 then
		Kit.shake("Tap", hands, true)
	end
end

local function ghostShake(player: Player)
	local root = rootOf(player.Character)
	if not root or Kit.lod(root.Position) == 0 then
		return
	end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis
	local warning: number = ghostConfig.ShakeWarning or 1.5
	local tile = root.Position - DOWN + look * (ghostConfig.ShakeReach or 8) + Vector3.new(0, 0.2, 0)
	if player ~= me then
		Sfx.vary("ghost_shake", tile, 0.5)
	end
	Kit.disc(tile - Vector3.new(0, 0.05, 0), INK, 4.6, 4.6, warning, 0.5, true) -- the telegraph: kept in every setting
	Kit.disc(tile, GHOST, 4.2, 4.2, warning, 0.6, true)
	Kit.disc(tile + Vector3.new(0, 0.05, 0), WHITE, 0.4, 4.2, warning, 0.5, true)
	for beat = 0, 2 do
		task.delay(beat * warning / 3, Kit.motes, tile, GHOST, 3, 5, 0.8, 0.6, UP, 6) -- wisps rising
	end
	local mine = Kit.myRoot()
	if mine and (mine.Position - tile).Magnitude < 6 then
		Marks.card(mine, "!", T.Alert, 2.6, math.min(warning, 1.2))
	end
end

----------------------------------------------------------------------
-- One player
----------------------------------------------------------------------
local function watchCharacter(character: Model)
	local function check(child: Instance)
		if child:IsA("ForceField") then
			People.shimmer(character, child)
		end
	end
	character.ChildAdded:Connect(check)
	for _, child in character:GetChildren() do
		check(child)
	end
end

local function watch(player: Player)
	for _, kind in DEBUFFS do
		player:GetAttributeChangedSignal("GW_D_" .. kind):Connect(function()
			debuffChanged(player, kind)
		end)
	end
	local lastPush, lastShake = 0, 0
	player:GetAttributeChangedSignal("GW_PushReady"):Connect(function()
		local ready = player:GetAttribute("GW_PushReady")
		if typeof(ready) == "number" and ready > lastPush and ready > Ui.serverNow() then
			lastPush = ready
			ghostPush(player, ready - Ui.serverNow() > (ghostConfig.MissCooldown or 1) + 2)
		end
	end)
	player:GetAttributeChangedSignal("GW_ShakeReady"):Connect(function()
		local ready = player:GetAttribute("GW_ShakeReady")
		if typeof(ready) == "number" and ready > lastShake and ready - Ui.serverNow() > (ghostConfig.MissCooldown or 1) + 2 then
			lastShake = ready
			ghostShake(player)
		end
	end)
	if player == me then
		local lives = player:GetAttribute("GW_Lives")
		player:GetAttributeChangedSignal("GW_Lives"):Connect(function()
			local now = player:GetAttribute("GW_Lives")
			if typeof(now) == "number" and typeof(lives) == "number" and now < lives and player:GetAttribute("GW_Phase") == "play" then
				Kit.border(T.Alert, 0.3, 0.3) -- life lost: your screen only, no tint
				task.delay(0.35, Sfx.play, "life_lost") -- 350 ms after you_fell, as the heart goes
				if now == 1 then -- last life: two soft rings once you are back on your feet
					task.delay(0.8, function()
						Sfx.play("last_life")
						local root = Kit.myRoot()
						if root then
							Kit.ring(root.Position - DOWN, T.Alert, 1, 5, 0.35)
							task.delay(0.2, Kit.ring, root.Position - DOWN, T.Alert, 1, 7, 0.4)
						end
					end)
				end
			end
			lives = now
		end)
	end
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		watchCharacter(player.Character)
	end
end

----------------------------------------------------------------------
-- Shared big moments. Both are built as a vertical stack on the player, so a 9:16 crop keeps all of it.
----------------------------------------------------------------------
local MULTI = { "x2", "x3", "x4", "x5" }
function People.multi(name: any, step: number)
	local root = rootOf(Kit.character(name))
	if not root or Kit.lod(root.Position) == 0 then
		return
	end
	local feet = root.Position - DOWN
	local level = math.clamp(step, 2, 5)
	Kit.pillar(feet, WHITE, 3 + level, 14 + level * 10, 0.6) -- seen across the arena, taller per step
	for index = 1, level do -- one ring per grief, climbing the player
		task.delay((index - 1) * 0.07, Kit.ring, feet + Vector3.new(0, (index - 1) * 2.2, 0), if index % 2 == 0 then T.Paper else T.Slime, 1, 4 + index, 0.35)
	end
	Kit.pulse(root.Position, WHITE, 2, 6 + level, 0.14, NEON)
	Kit.chunks(root.Position + Vector3.new(0, 3, 0), T.Slime, level * 2, Enum.PartType.Block, 5 + level)
	Kit.sparks(root.Position + Vector3.new(0, 4, 0), T.Paper, 8 + level * 4, 24, 0.7, 0.8, UP, -30)
	Marks.card(root, MULTI[level - 1] or "x5", T.Paper, 2.4 + level * 0.5, 0.9, 3)
	local board = root.Position + Vector3.new(0, 7, 0)
	task.delay(0.2, Kit.motes, board, WHITE, 10, 6, 1, 0.4, UP, 5)
	Kit.light(root.Position + Vector3.new(0, 4, 0), T.Slime, 3, 18, 0.25)
	Kit.shake("Bump", root.Position, Kit.isMe(name))
end

function People.win(name: any)
	local character = Kit.character(name)
	local root = rootOf(character)
	-- No sound here: Feed.client plays round_win (you) or round_end (everyone else) with the card.
	if not character or not root then
		return
	end
	local feet = root.Position - DOWN
	local full = Kit.quality() > 0
	-- core: white sparkle rings
	Kit.ring(feet, WHITE, 1, 9, 0.5)
	task.delay(0.15, Kit.ring, feet, WHITE, 1, 13, 0.6)
	Kit.pulse(root.Position, WHITE, 2, 9, 0.18, NEON)
	-- body and edge: the winner outlined, a light column and the word above their head
	outline(character, WHITE, 2.9)
	Kit.pillar(feet, WHITE, 6, 90, 1.2)
	Marks.card(root, "WINNER!", T.Paper, 3.2, 2.8, 2)
	Kit.chunks(root.Position + Vector3.new(0, 3, 0), Style.GOLD, 8, Enum.PartType.Ball, 9)
	-- light: one soft spotlight from above (the fight is over, so it may last)
	local lamp = if full then Kit.part(Enum.PartType.Block, Vector3.one * 0.2, CFrame.lookAt(root.Position + Vector3.new(0, 26, 0), root.Position), WHITE, 1) else nil
	if lamp then
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Front
		spot.Angle, spot.Range, spot.Brightness, spot.Shadows = 40, 40, 4, false
		spot.Parent = lamp
		Kit.follow(lamp, root, CFrame.new(0, 26, 0) * CFrame.Angles(-math.pi / 2, 0, 0), 2.9)
		Kit.release(lamp, 2.9)
	end
	-- particles: big pieces first, small ones after, all in one column above the winner (150 at most, 75 reduced)
	local palette = { T.Slime, T.Paper, Style.GOLD }
	for index, color in palette do
		task.delay((index - 1) * 0.12, Kit.sparks, root.Position + Vector3.new(0, 8 + index * 5, 0), color, 20, 20, 2, 1.3, nil, -16)
	end
	for wave = 1, 3 do
		task.delay(0.5 + wave * 0.45, function()
			if root.Parent then
				Kit.motes(root.Position + Vector3.new(0, 16, 0), palette[wave], 30, 14, 1.8, 0.5, nil, -12)
			end
		end)
	end
	-- screen: every camera looks at the winner for 2.5 s. Nobody is mid-fight any more.
	local camera = workspace.CurrentCamera
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if full and camera and humanoid and not Kit.isMe(name) and camera.CameraType == Enum.CameraType.Custom then
		local before = camera.CameraSubject
		camera.CameraSubject = humanoid
		task.delay(2.9, function()
			if camera.CameraSubject == humanoid then
				local own = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
				camera.CameraSubject = own or before
			end
		end)
	end
end

function People.start()
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player)
		marks[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return People
