--!strict
-- One round on one arena: lives, falling, respawn, ghosts, bots, the hazard and the winner.
-- Several matches can run at once (the main round and starter rounds for new players).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Arena = require(script.Parent.Arena)

local GROUP_ALIVE = "GW_Alive"
local GROUP_GHOST = "GW_Ghost"

type Participant = {
	name: string,
	isBot: boolean,
	player: Player?,
	model: Model?, -- bots only
	lives: number,
	state: "alive" | "ghost" | "out",
	protectedUntil: number,
	fellAt: number,
	cooldowns: { [string]: number },
	nextThink: number,
	lingerUntil: number?,
	connections: { RBXScriptConnection },
}

export type Options = {
	origin: Vector3,
	rings: number,
	layers: number,
	humans: { Player },
	botCount: number,
	isStarter: boolean,
	hazardStartAfter: number,
}

local Match = {}
Match.__index = Match

export type Match = typeof(setmetatable(
	{} :: {
		options: Options,
		arena: Arena.Arena,
		participants: { Participant },
		phase: "countdown" | "play" | "ended",
		phaseEnds: number,
		playStarted: number,
		rng: Random,
		banner: string,
		finished: boolean,
	},
	Match
))

local function now(): number
	return workspace:GetServerTimeNow()
end

local function setCollisionGroup(model: Model, group: string)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.CollisionGroup = group
		end
	end
end

local function setGhostLook(model: Model, ghost: boolean)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item.Name ~= "HumanoidRootPart" then
			item.Transparency = if ghost then 0.7 else 0
		elseif item:IsA("Decal") then
			item.Transparency = if ghost then 0.7 else 0
		end
	end
end

local function makeBotModel(name: string): Model?
	local ok, result = pcall(function()
		return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	end)
	if not ok or not result then
		warn("GRIEF WARS: could not create a bot rig:", result)
		return nil
	end
	local model = result :: Model
	model.Name = name
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayName = name .. " [BOT]"
		humanoid.WalkSpeed = Config.Movement.WalkSpeed
		humanoid.UseJumpPower = false
		humanoid.JumpHeight = Config.Movement.JumpHeight
	end
	return model
end

function Match.new(options: Options): Match
	local self = setmetatable({}, Match) :: Match
	self.options = options
	self.rng = Random.new()
	self.participants = {}
	self.phase = "countdown"
	self.phaseEnds = 0
	self.playStarted = 0
	self.banner = ""
	self.finished = false
	self.arena = Arena.new(options.origin, options.rings, options.layers, self.rng:NextInteger(1, 1e6))
	return self
end

----------------------------------------------------------------------
-- Participants
----------------------------------------------------------------------

function Match.modelOf(_self: Match, p: Participant): Model?
	if p.isBot then
		return p.model
	end
	return if p.player then p.player.Character else nil
end

function Match.rootOf(self: Match, p: Participant): BasePart?
	local model = self:modelOf(p)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

function Match.humanoidOf(self: Match, p: Participant): Humanoid?
	local model = self:modelOf(p)
	return model and model:FindFirstChildOfClass("Humanoid")
end

function Match.feetOf(self: Match, p: Participant): Vector3?
	local root = self:rootOf(p)
	local humanoid = self:humanoidOf(p)
	if not root or not humanoid then
		return nil
	end
	return root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
end

function Match.find(self: Match, player: Player): Participant?
	for _, p in self.participants do
		if p.player == player then
			return p
		end
	end
	return nil
end

function Match.aliveCount(self: Match): (number, number)
	local alive, aliveHumans = 0, 0
	for _, p in self.participants do
		if p.state == "alive" then
			alive += 1
			if not p.isBot then
				aliveHumans += 1
			end
		end
	end
	return alive, aliveHumans
end

function Match.humansPresent(self: Match): number
	local count = 0
	for _, p in self.participants do
		if not p.isBot and p.state ~= "out" then
			count += 1
		end
	end
	return count
end

function Match.place(self: Match, p: Participant, protect: boolean)
	local model = self:modelOf(p)
	if not model then
		return
	end
	local tile = self.arena:randomSpawnTile(self.rng)
	local spot = if tile then tile.top else Vector3.new(self.options.origin.X, self.options.origin.Y, self.options.origin.Z)
	model:PivotTo(CFrame.new(spot + Vector3.new(0, 4, 0)))
	local root = self:rootOf(p)
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
	end
	if protect then
		p.protectedUntil = now() + Config.Round.RespawnProtection
		local shield = Instance.new("ForceField")
		shield.Parent = model
		task.delay(Config.Round.RespawnProtection, function()
			shield:Destroy()
		end)
	end
end

function Match.applyState(self: Match, p: Participant)
	local model = self:modelOf(p)
	if not model then
		return
	end
	local ghost = p.state == "ghost"
	setCollisionGroup(model, if ghost then GROUP_GHOST else GROUP_ALIVE)
	setGhostLook(model, ghost)
	local humanoid = self:humanoidOf(p)
	if humanoid then
		humanoid.WalkSpeed = Config.Movement.WalkSpeed
		humanoid.UseJumpPower = false
		humanoid.JumpHeight = Config.Movement.JumpHeight
	end
end

function Match.addHuman(self: Match, player: Player)
	if self:find(player) or self.finished then
		return
	end
	local p: Participant = {
		name = player.DisplayName,
		isBot = false,
		player = player,
		model = nil,
		lives = Config.Round.Lives,
		state = "alive",
		protectedUntil = 0,
		fellAt = 0,
		cooldowns = {},
		nextThink = 0,
		lingerUntil = nil,
		connections = {},
	}
	table.insert(self.participants, p)

	local function onCharacter(character: Model)
		-- A character that dies or resets during a round costs a life, like a fall.
		local humanoid = character:WaitForChild("Humanoid", 5)
		if not humanoid or not humanoid:IsA("Humanoid") or self.finished then
			return
		end
		task.wait() -- let the character finish loading before it is moved
		if p.state == "out" or self.finished then
			return
		end
		self:applyState(p)
		self:place(p, p.state == "alive")
		table.insert(
			p.connections,
			humanoid.Died:Connect(function()
				if p.state == "alive" and self.phase == "play" then
					self:loseLife(p, false)
				end
			end)
		)
	end
	table.insert(p.connections, player.CharacterAdded:Connect(onCharacter))
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

function Match.addBot(self: Match, name: string)
	local model = makeBotModel(name)
	if not model then
		return
	end
	local p: Participant = {
		name = name,
		isBot = true,
		player = nil,
		model = model,
		lives = Config.Round.Lives,
		state = "alive",
		protectedUntil = 0,
		fellAt = 0,
		cooldowns = {},
		nextThink = 0,
		lingerUntil = nil,
		connections = {},
	}
	table.insert(self.participants, p)
	model.Parent = self.arena.folder
	local root = self:rootOf(p)
	if root then
		root:SetNetworkOwner(nil)
	end
	self:applyState(p)
	self:place(p, false)
end

function Match.removePlayer(self: Match, player: Player)
	local p = self:find(player)
	if p then
		p.state = "out"
		for _, connection in p.connections do
			connection:Disconnect()
		end
		table.clear(p.connections)
	end
end

-- Latecomers may drop in until the hazard starts to rise (proposed limit).
function Match.canJoin(self: Match): boolean
	return not self.finished
		and not self.options.isStarter
		and (self.phase == "countdown" or (self.phase == "play" and now() - self.playStarted < self.options.hazardStartAfter))
end

----------------------------------------------------------------------
-- Lives
----------------------------------------------------------------------

function Match.loseLife(self: Match, p: Participant, moveNow: boolean)
	if p.state ~= "alive" then
		return
	end
	p.lives -= 1
	p.fellAt = now()
	if p.lives > 0 then
		if moveNow then
			self:place(p, true)
		end
		return
	end
	if p.isBot then
		-- Bots do not become ghosts (proposed).
		p.state = "out"
		if p.model then
			p.model:Destroy()
			p.model = nil
		end
	else
		p.state = "ghost"
		p.cooldowns = {}
		if moveNow then
			self:applyState(p)
			self:place(p, false)
		end
	end
end

----------------------------------------------------------------------
-- Ghost actions. The client only says which action; the server works out the rest.
----------------------------------------------------------------------

function Match.ghostAction(self: Match, player: Player, action: string)
	local p = self:find(player)
	if not p or p.state ~= "ghost" or self.phase ~= "play" then
		return
	end
	local root = self:rootOf(p)
	if not root then
		return
	end
	local t = now()
	if (p.cooldowns[action] or 0) > t then
		return
	end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.01 then
		return
	end
	look = look.Unit

	if action == "Push" then
		local best: Participant? = nil
		local bestDistance = Config.Ghost.PushRange
		for _, other in self.participants do
			if other.state == "alive" and other.protectedUntil <= t then
				local otherRoot = self:rootOf(other)
				if otherRoot then
					local offset = (otherRoot.Position - root.Position) * Vector3.new(1, 0, 1)
					local distance = offset.Magnitude
					if distance <= bestDistance and math.abs(otherRoot.Position.Y - root.Position.Y) < 6 and offset:Dot(look) > 0 then
						best, bestDistance = other, distance
					end
				end
			end
		end
		p.cooldowns.Push = t + Config.Ghost.PushCooldown
		player:SetAttribute("GW_PushReady", p.cooldowns.Push)
		if best then
			local velocity = look * Config.Ghost.PushSpeed + Vector3.new(0, Config.Ghost.PushSpeed / 3, 0)
			local otherRoot = self:rootOf(best)
			if best.isBot and otherRoot then
				otherRoot:ApplyImpulse(velocity * otherRoot.AssemblyMass)
			elseif best.player then
				-- A player's own device moves their character, so it has to apply the push.
				Remotes.get("Knock"):FireClient(best.player, velocity)
			end
		end
	elseif action == "Shake" then
		local feet = self:feetOf(p)
		if not feet then
			return
		end
		local tile = self.arena:locate(feet + look * Config.Ghost.ShakeReach)
		p.cooldowns.Shake = t + Config.Ghost.ShakeCooldown
		player:SetAttribute("GW_ShakeReady", p.cooldowns.Shake)
		if tile then
			self.arena:startBreak(tile, "shake")
		end
	end
end

----------------------------------------------------------------------
-- Bots: wander over solid tiles, hop a gap when cornered. Simple on purpose.
----------------------------------------------------------------------

function Match.thinkBot(self: Match, p: Participant, t: number)
	if t < p.nextThink then
		return
	end
	p.nextThink = t + Config.Bots.ThinkEvery * self.rng:NextNumber(0.8, 1.2)
	local humanoid = self:humanoidOf(p)
	local feet = self:feetOf(p)
	if not humanoid or not feet or humanoid.FloorMaterial == Enum.Material.Air then
		return
	end
	local tile = self.arena:locate(feet)
	if not tile then
		return
	end
	if tile.permanent and tile.state == "solid" then
		if not p.lingerUntil then
			local range = Config.Bots.LingerOnPermanent
			p.lingerUntil = t + self.rng:NextNumber(range[1], range[2])
		end
		if t < (p.lingerUntil :: number) then
			return
		end
	else
		p.lingerUntil = nil
	end
	local options = self.arena:solidNeighbours(tile, 1)
	local jump = false
	if #options == 0 then
		options = self.arena:solidNeighbours(tile, 2)
		jump = true
	end
	if #options == 0 then
		return
	end
	local target = options[self.rng:NextInteger(1, #options)]
	humanoid:MoveTo(target.top)
	if jump then
		humanoid.Jump = true
	end
end

----------------------------------------------------------------------
-- The round
----------------------------------------------------------------------

function Match.publish(self: Match)
	local alive = self:aliveCount()
	for _, p in self.participants do
		local player = p.player
		if player and p.state ~= "out" then
			player:SetAttribute("GW_Phase", self.phase)
			player:SetAttribute("GW_PhaseEnds", self.phaseEnds)
			player:SetAttribute("GW_State", p.state)
			player:SetAttribute("GW_Lives", p.lives)
			player:SetAttribute("GW_Alive", alive)
			player:SetAttribute("GW_Banner", self.banner)
		end
	end
end

function Match.step(self: Match, dt: number)
	local t = now()
	local arena = self.arena
	local playing = self.phase == "play"

	if playing and t - self.playStarted > self.options.hazardStartAfter then
		local _, aliveHumans = self:aliveCount()
		local speed = if aliveHumans == 0 then Config.Hazard.SpeedNoHumansLeft else Config.Hazard.Speed
		arena:setHazardTop(arena.hazardTop + speed * dt)
	end

	for _, p in self.participants do
		if p.state == "out" then
			continue
		end
		local feet = self:feetOf(p)
		local humanoid = self:humanoidOf(p)
		if not feet or not humanoid or humanoid.Health <= 0 then
			continue
		end
		if feet.Y < arena.hazardTop then
			if p.state == "alive" and playing then
				self:loseLife(p, true)
			else
				self:place(p, false)
			end
			continue
		end
		if p.state == "alive" and playing then
			if humanoid.FloorMaterial ~= Enum.Material.Air then
				local tile = arena:locate(feet)
				if tile then
					arena:startBreak(tile, "step")
				end
			end
			if p.isBot then
				self:thinkBot(p, t)
			end
		end
	end
end

-- Runs the whole round and returns the winner's name (or nil). Yields until it is over.
function Match.run(self: Match): string?
	local options = self.options
	for _, player in options.humans do
		if player.Parent then
			self:addHuman(player)
		end
	end
	local names = table.clone(Config.Bots.Names)
	for _ = 1, options.botCount do
		local index = self.rng:NextInteger(1, #names)
		self:addBot(table.remove(names, index) :: string)
		if #names == 0 then
			names = table.clone(Config.Bots.Names)
		end
	end

	self.phase = "countdown"
	self.phaseEnds = now() + Config.Round.Countdown
	self:publish()
	local last = now()
	while now() < self.phaseEnds do
		local t = now()
		self:step(t - last)
		last = t
		task.wait(0.1)
	end

	self.phase = "play"
	self.playStarted = now()
	-- The hazard is the round's clock: show when it starts to rise.
	self.phaseEnds = self.playStarted + options.hazardStartAfter
	local winner: Participant? = nil
	while true do
		local t = now()
		self:step(t - last)
		last = t
		self:publish()
		local alive = self:aliveCount()
		if alive <= 1 or self:humansPresent() == 0 then
			break
		end
		task.wait(0.1)
	end

	for _, p in self.participants do
		if p.state == "alive" then
			winner = p
		end
	end
	if not winner then
		-- Everyone fell: whoever fell last wins.
		for _, p in self.participants do
			if p.state ~= "out" or p.isBot then
				if not winner or p.fellAt > winner.fellAt then
					winner = p
				end
			end
		end
	end

	self.phase = "ended"
	self.phaseEnds = now() + Config.Round.EndBanner
	self.banner = if winner then winner.name .. " wins!" else "Nobody wins!"
	self:publish()
	task.wait(Config.Round.EndBanner)
	self:finish()
	return if winner then winner.name else nil
end

function Match.finish(self: Match)
	if self.finished then
		return
	end
	self.finished = true
	for _, p in self.participants do
		for _, connection in p.connections do
			connection:Disconnect()
		end
		table.clear(p.connections)
		local player = p.player
		if player and player.Parent and p.state ~= "out" then
			player:SetAttribute("GW_State", "lobby")
			player:SetAttribute("GW_Banner", "")
			-- A fresh character at the lobby spawn clears ghost looks and collision groups.
			task.spawn(function()
				player:LoadCharacter()
			end)
		end
	end
	self.arena:destroy()
end

return Match
