--!strict
-- One round on one arena: lives, falling, respawn, ghosts, bots, the goo, grief credit,
-- scoring, items, pickups, traps, teams and the winner.
-- Several matches can run at once (the main round and starter rounds for new players).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Lines = require(ReplicatedStorage.Shared.Lines)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Arena = require(script.Parent.Arena)
local ItemEffects = require(script.Parent.ItemEffects)

local GROUP_ALIVE = "GW_Alive"
local GROUP_GHOST = "GW_Ghost"
local FLAT = Vector3.new(1, 0, 1)

type Affect = { by: Participant, cause: string, at: number, ghost: boolean }

export type Participant = {
	name: string,
	isBot: boolean,
	player: Player?,
	model: Model?, -- bots only
	team: number,
	lives: number,
	state: "alive" | "ghost" | "out",
	protectedUntil: number,
	fellAt: number,
	placedAt: number,
	awaySince: number?, -- since when an alive player has been outside the arena (or had no body)
	outAt: number,
	jumpFrom: Vector3?,
	diedConnection: RBXScriptConnection?,
	cooldowns: { [string]: number },
	nextThink: number,
	lingerUntil: number?,
	connections: { RBXScriptConnection },
	-- scoring
	griefs: number,
	griefsOnHumans: number,
	ghostGriefs: number,
	coins: number,
	falls: number,
	outlasted: number,
	lastAffect: Affect?,
	lastGriefAt: number,
	multi: number,
	-- items
	itemId: string?,
	itemLevel: number,
	itemReady: number,
	pickupId: string?,
	debuffs: { [string]: number },
	buffs: { [string]: number },
	walkDir: Vector3?,
	aura: { [string]: any }?,
	nextAura: number,
	speedNow: number,
}

export type Loadout = { id: string, level: number }

export type Result = {
	won: boolean,
	points: number,
	griefs: number,
	griefsOnHumans: number,
	ghostGriefs: number,
	coins: number,
	awards: { string },
	itemId: string?,
	itemLevel: number,
	placement: number,
	humans: number,
	participants: number,
	rankPoints: number?, -- what the round gave toward rank (0 when it did not count)
}

export type Options = {
	origin: Vector3,
	rings: number,
	layers: number,
	humans: { Player },
	botCount: number,
	isStarter: boolean,
	hazardStartAfter: number,
	teamSize: number?,
	chaos: string?,
	loadouts: { [Player]: Loadout }?,
	botMaxRarity: string?, -- bots never roll above this
	onResult: ((Player, Result) -> number?)?, -- may return the rank points the round gave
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
		humansAtStart: number,
		traps: { any },
		roamers: { any },
		pickups: { any },
		nextPickup: number,
		outCount: number,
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

-- A plain block rig, used when Roblox cannot build an avatar rig (for example offline).
local function makeBlockRig(): Model
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Transparency = 1
	root.CanCollide = false
	root.Parent = model
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(2, 5, 1)
	body.CFrame = root.CFrame * CFrame.new(0, -0.5, 0)
	body.Color = Color3.fromRGB(200, 200, 205)
	body.Parent = model
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = body
	weld.Parent = root
	local humanoid = Instance.new("Humanoid")
	humanoid.HipHeight = 2
	humanoid.Parent = model
	model.PrimaryPart = root
	return model
end

-- Built once; every bot is a copy. Building a rig per bot would stall the round start.
local botTemplate: Model? = nil
local function getBotTemplate(): Model
	if botTemplate then
		return botTemplate
	end
	local ok, result = pcall(function()
		return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	end)
	if ok and result then
		botTemplate = result
	else
		warn("GRIEF WARS: avatar rig unavailable, bots use block rigs:", result)
		botTemplate = makeBlockRig()
	end
	return botTemplate :: Model
end

local function makeBotModel(name: string): Model
	local model = getBotTemplate():Clone()
	model.Name = name
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayName = name .. " [BOT]"
	end
	return model
end

local function greyPart(name: string, size: Vector3, color: Color3, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	if shape then
		part.Shape = shape
	end
	return part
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
	self.humansAtStart = 0
	self.traps = {}
	self.roamers = {}
	self.pickups = {}
	self.nextPickup = 0
	self.outCount = 0
	self.arena = Arena.new(options.origin, options.rings, options.layers, self.rng:NextInteger(1, 1e6))
	if options.chaos == "OneHitTiles" then
		self.arena.stepBreakTime = Config.Chaos.OneHitBreakTime
	end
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
	-- R6 avatars report a hip height of 0 although the root sits 3 studs above the feet.
	local drop = if humanoid.RigType == Enum.HumanoidRigType.R6 then 3 else humanoid.HipHeight + root.Size.Y / 2
	return root.Position - Vector3.new(0, drop, 0)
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

function Match.aliveTeams(self: Match): number
	local seen: { [number]: boolean } = {}
	local count = 0
	for _, p in self.participants do
		if p.state == "alive" and not seen[p.team] then
			seen[p.team] = true
			count += 1
		end
	end
	return count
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

function Match.fx(self: Match, name: string, data: { [string]: any })
	local remote = Remotes.get("Fx")
	for _, p in self.participants do
		if p.player and p.state ~= "out" then
			remote:FireClient(p.player, name, data)
		end
	end
end

-- Runs something later, unless the round is over by then.
function Match.schedule(self: Match, delay: number, run: () -> ())
	task.delay(delay, function()
		if not self.finished and self.phase == "play" then
			run()
		end
	end)
end

function Match.place(self: Match, p: Participant, protect: boolean)
	local model = self:modelOf(p)
	if not model then
		return
	end
	local tile = self.arena:randomSpawnTile(self.rng)
	local spot = (if tile then tile.top else self.options.origin) + Vector3.new(0, 4, 0)
	p.placedAt = now()
	p.awaySince = nil
	p.jumpFrom = nil
	local player = p.player
	if player then
		-- Make sure the tiles exist on the player's device before the character arrives,
		-- and let that device stop the falling speed (it owns the character's physics).
		p.placedAt = now() + 4 -- not judged at all until the move below has happened
		task.spawn(function()
			pcall(function()
				player:RequestStreamAroundAsync(spot, 2)
			end)
			if model.Parent then
				model:PivotTo(CFrame.new(spot))
				Remotes.get("Settle"):FireClient(player)
			end
			p.placedAt = now() -- the one-second grace counts from the real move
		end)
	else
		model:PivotTo(CFrame.new(spot))
		local root = self:rootOf(p)
		if root then
			root.AssemblyLinearVelocity = Vector3.zero
		end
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
		p.speedNow = Config.Movement.WalkSpeed
		if self.options.chaos == "BigHeads" then
			local headScale = humanoid:FindFirstChild("HeadScale")
			if headScale and headScale:IsA("NumberValue") then
				headScale.Value = Config.Chaos.HeadScale
			end
		end
	end
end

local function newParticipant(name: string, isBot: boolean): Participant
	return {
		name = name,
		isBot = isBot,
		player = nil,
		model = nil,
		team = 0,
		lives = Config.Round.Lives,
		state = "alive",
		protectedUntil = 0,
		fellAt = 0,
		placedAt = 0,
		outAt = 0,
		cooldowns = {},
		nextThink = 0,
		lingerUntil = nil,
		connections = {},
		griefs = 0,
		griefsOnHumans = 0,
		ghostGriefs = 0,
		coins = 0,
		falls = 0,
		outlasted = 0,
		lastAffect = nil,
		lastGriefAt = 0,
		multi = 0,
		itemId = nil,
		itemLevel = 1,
		itemReady = 0,
		pickupId = nil,
		debuffs = {},
		buffs = {},
		walkDir = nil,
		aura = nil,
		nextAura = 0,
		speedNow = Config.Movement.WalkSpeed,
	}
end

function Match.assignTeam(self: Match, p: Participant)
	local size = self.options.teamSize or 1
	if size <= 1 then
		p.team = #self.participants + 1
		return
	end
	-- Fill teams in join order; humans are added before bots, so friends who join together pair up.
	p.team = math.ceil((#self.participants + 1) / size)
end

function Match.giveItem(self: Match, p: Participant, loadout: Loadout?)
	if self.options.chaos == "EveryoneMythic" then
		local mythics = Items.byRarity.Mythic
		if #mythics > 0 then
			p.itemId = mythics[self.rng:NextInteger(1, #mythics)].id
			p.itemLevel = 1
		end
	elseif loadout and Items.get(loadout.id) then
		p.itemId = loadout.id
		p.itemLevel = loadout.level
	else
		local pool = Items.byRarity.Common
		if #pool > 0 then
			p.itemId = pool[self.rng:NextInteger(1, #pool)].id
			p.itemLevel = 1
		end
	end
	-- A short lock at the start so nobody is griefed before they can move.
	p.itemReady = 0
end

function Match.addHuman(self: Match, player: Player)
	if self:find(player) or self.finished then
		return
	end
	local p = newParticipant(player.DisplayName, false)
	p.player = player
	self:assignTeam(p)
	table.insert(self.participants, p)
	self.humansAtStart += 1
	self:giveItem(p, self.options.loadouts and self.options.loadouts[player])
	for _, attribute in { "GW_PushReady", "GW_ShakeReady", "GW_ItemReady" } do
		player:SetAttribute(attribute, 0)
	end
	if self.phase == "play" then
		-- Dropping into a running round: the same short item lock as at the start.
		p.itemReady = now() + 3
		player:SetAttribute("GW_ItemReady", p.itemReady)
	end
	for _, kind in { "stun", "slow", "blind", "invert", "freeze", "walk" } do
		player:SetAttribute("GW_D_" .. kind, 0)
	end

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
		if p.diedConnection then
			p.diedConnection:Disconnect()
		end
		p.diedConnection = humanoid.Died:Connect(function()
			if p.state == "alive" and self.phase == "play" then
				self:loseLife(p, false)
			end
		end)
	end
	table.insert(p.connections, player.CharacterAdded:Connect(onCharacter))
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

local RARITY_RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5 }

function Match.addBot(self: Match, name: string)
	local p = newParticipant(name, true)
	local model = makeBotModel(name)
	p.model = model
	self:assignTeam(p)
	table.insert(self.participants, p)
	-- Bots roll a rarity with the base odds, capped so they stay beatable.
	local roll = self.rng:NextNumber(0, 100)
	local rarity = if roll < 0.5 then "Mythic" elseif roll < 2.5 then "Legendary" elseif roll < 12.5 then "Epic" elseif roll < 40 then "Rare" else "Common"
	local cap = self.options.botMaxRarity or "Epic"
	if RARITY_RANK[rarity] > RARITY_RANK[cap] then
		rarity = cap
	end
	local pool = Items.byRarity[rarity]
	self:giveItem(p, if #pool > 0 then { id = pool[self.rng:NextInteger(1, #pool)].id, level = 1 } else nil)
	model.Parent = self.arena.folder
	local root = self:rootOf(p)
	if root then
		root.Anchored = false
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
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
		if p.diedConnection then
			p.diedConnection:Disconnect()
			p.diedConnection = nil
		end
	end
end

-- Latecomers may drop in until the hazard starts to rise (proposed limit). Not in team rounds.
function Match.canJoin(self: Match): boolean
	return not self.finished
		and not self.options.isStarter
		and (self.options.teamSize or 1) <= 1
		and (self.phase == "countdown" or (self.phase == "play" and now() - self.playStarted < self.options.hazardStartAfter))
end

----------------------------------------------------------------------
-- Grief credit
----------------------------------------------------------------------

function Match.sameTeam(_self: Match, a: Participant, b: Participant): boolean
	return a.team == b.team
end

-- Can `user` affect `target` right now? Teammates, protected and shielded players cannot be hit.
function Match.canHit(self: Match, user: Participant, target: Participant): boolean
	local t = now()
	return target ~= user
		and target.state == "alive"
		and target.protectedUntil <= t
		and not self:sameTeam(user, target)
		and (target.buffs.shield or 0) <= t
end

-- Remembers who last affected a player. The grief goes to the last one inside the window.
function Match.affect(_self: Match, victim: Participant, by: Participant, cause: string)
	if victim == by or victim.state ~= "alive" then
		return
	end
	victim.lastAffect = { by = by, cause = cause, at = now(), ghost = by.state == "ghost" }
end

function Match.feed(self: Match, victim: Participant, killer: Participant?, cause: string, multi: number)
	local line = Lines.pick(cause, killer and killer.name, victim.name, self.rng)
	local remote = Remotes.get("Feed")
	for _, p in self.participants do
		if p.player and p.state ~= "out" then
			remote:FireClient(p.player, {
				line = line,
				killer = killer and killer.name,
				victim = victim.name,
				cause = cause,
				multi = if multi >= 2 then Lines.multi[math.min(multi, 5)] else nil,
				youGriefed = killer ~= nil and killer.player == p.player,
				youFell = victim.player == p.player,
			})
		end
	end
end

function Match.creditFall(self: Match, victim: Participant)
	local t = now()
	local affect = victim.lastAffect
	victim.lastAffect = nil
	if not affect or t - affect.at > Config.Credit.Window or affect.by.state == "out" then
		self:feed(victim, nil, "self", 0)
		return
	end
	local killer = affect.by
	if affect.ghost then
		-- Ghost griefs pay coins, never points.
		killer.ghostGriefs += 1
		killer.coins += Config.Coins.GhostGrief
		self:feed(victim, killer, "ghost", 0)
		return
	end
	killer.griefs += 1
	killer.coins += Config.Coins.PerGrief
	if not victim.isBot then
		killer.griefsOnHumans += 1
	end
	killer.multi = if t - killer.lastGriefAt <= Config.Credit.MultiWindow then killer.multi + 1 else 1
	killer.lastGriefAt = t
	self:feed(victim, killer, affect.cause, killer.multi)
end

----------------------------------------------------------------------
-- Lives
----------------------------------------------------------------------

function Match.loseLife(self: Match, p: Participant, moveNow: boolean)
	if p.state ~= "alive" then
		return
	end
	local root = self:rootOf(p)
	self:fx("grief", { at = if root then root.Position else self.options.origin, victim = p.name })
	p.lives -= 1
	p.falls += 1
	p.fellAt = now()
	self:creditFall(p)
	self:clearEffects(p)
	if p.lives > 0 then
		if moveNow then
			self:place(p, true)
		end
		return
	end
	self.outCount += 1
	p.outAt = now()
	for _, other in self.participants do
		if other ~= p and other.state == "alive" then
			other.outlasted += 1
			other.coins += Config.Coins.PerOutlasted
		end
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
-- Things items do to players
----------------------------------------------------------------------

function Match.knock(self: Match, target: Participant, velocity: Vector3)
	if (target.buffs.giant or 0) > now() then
		return -- giants do not budge
	end
	local root = self:rootOf(target)
	if not root then
		return
	end
	if target.isBot then
		local humanoid = self:humanoidOf(target)
		-- Lift the target off its feet first, or ground friction eats the push.
		if humanoid then
			humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		end
		root:ApplyImpulse(velocity * root.AssemblyMass)
	elseif target.player then
		-- A player's own device moves their character, so it has to apply the push.
		Remotes.get("Knock"):FireClient(target.player, velocity)
	end
end

function Match.debuff(self: Match, target: Participant, kind: string, duration: number, aim: Vector3?)
	local untilTime = math.max(target.debuffs[kind] or 0, now() + duration)
	target.debuffs[kind] = untilTime
	if kind == "walk" then
		target.walkDir = aim
	end
	if kind == "freeze" then
		local root = self:rootOf(target)
		if root then
			root.Anchored = true
		end
	end
	if target.player then
		if kind == "walk" and aim then
			target.player:SetAttribute("GW_WalkDir", aim)
		end
		target.player:SetAttribute("GW_D_" .. kind, untilTime)
	end
end

function Match.buff(self: Match, user: Participant, buff: { [string]: any }, mult: number, _cause: string)
	local kind = buff.kind or "shield"
	user.buffs[kind] = now() + (buff.dur or 5) * mult
	if kind == "giant" then
		local model = self:modelOf(user)
		if model then
			model:ScaleTo(Config.Debuffs.GiantScale)
		end
		user.aura = if buff.aura then { payload = buff.aura, radius = buff.auraRadius or 7, mult = mult } else nil
	end
end

function Match.clearEffects(self: Match, p: Participant)
	local t = now()
	for kind in p.debuffs do
		p.debuffs[kind] = 0
		if p.player then
			p.player:SetAttribute("GW_D_" .. kind, 0)
		end
	end
	local root = self:rootOf(p)
	if root and root.Anchored then
		root.Anchored = false
	end
	if (p.buffs.giant or 0) > t then
		local model = self:modelOf(p)
		if model then
			model:ScaleTo(1)
		end
	end
	table.clear(p.buffs)
	p.aura = nil
end

function Match.breakTiles(self: Match, user: Participant, tiles: { Arena.Tile }, timeOverride: number?)
	for _, tile in tiles do
		self.arena:startBreak(tile, "item", user, timeOverride)
	end
end

function Match.swap(self: Match, a: Participant, b: Participant)
	local modelA, modelB = self:modelOf(a), self:modelOf(b)
	if not modelA or not modelB then
		return
	end
	local pivotA, pivotB = modelA:GetPivot(), modelB:GetPivot()
	modelA:PivotTo(pivotB)
	modelB:PivotTo(pivotA)
	self:fx("swap", { a = pivotA.Position, b = pivotB.Position })
end

function Match.addTrap(self: Match, owner: Participant, def: Items.Def, position: Vector3, mult: number, aim: Vector3, cause: string)
	local effect = def.effect
	local part = greyPart("Trap", Vector3.new(0.4, (effect.radius or 3) * 1.4, (effect.radius or 3) * 1.4), Color3.fromRGB(255, 225, 80), Enum.PartType.Cylinder)
	part.CFrame = CFrame.new(position + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	part:SetAttribute("Item", def.id)
	part.Parent = self.arena.folder
	table.insert(self.traps, {
		owner = owner,
		def = def,
		position = position,
		radius = effect.radius or 3,
		armAt = now() + (effect.arm or 0.5),
		dieAt = now() + (effect.life or 20),
		payload = effect.payload or {},
		mult = mult,
		aim = aim,
		cause = cause,
		part = part,
	})
end

function Match.addRoamer(self: Match, owner: Participant, def: Items.Def, position: Vector3, aim: Vector3, mult: number, cause: string)
	local effect = def.effect
	local radius = effect.radius or 4
	local part = greyPart("Roamer", Vector3.new(radius * 1.5, radius * 1.5, radius * 1.5), Color3.fromRGB(240, 240, 240), Enum.PartType.Ball)
	part.Position = position + Vector3.new(0, radius * 0.75, 0)
	part:SetAttribute("Item", def.id)
	part.Parent = self.arena.folder
	table.insert(self.roamers, {
		owner = owner,
		def = def,
		position = position,
		dir = aim,
		speed = effect.speed or 12,
		dieAt = now() + (effect.life or 6) * mult,
		radius = radius,
		seek = effect.seek == true,
		pull = effect.pull,
		payload = effect.payload or {},
		mult = mult,
		cause = cause,
		part = part,
		hitAt = {},
	})
end

function Match.stepTrapsAndRoamers(self: Match, dt: number, t: number)
	for index = #self.traps, 1, -1 do
		local trap = self.traps[index]
		local done = t >= trap.dieAt
		if not done and t >= trap.armAt then
			for _, p in self.participants do
				local feet = if self:canHit(trap.owner, p) then self:feetOf(p) else nil
				if feet and (feet - trap.position).Magnitude <= trap.radius then
					local walking = self:rootOf(p)
					local heading = if walking then walking.AssemblyLinearVelocity * FLAT else Vector3.zero
					local aim = if heading.Magnitude > 1 then heading.Unit else trap.aim
					ItemEffects.applyPayload(self, trap.owner, p, trap.payload, trap.position, aim, trap.mult, trap.cause)
					self:fx("trap", { item = trap.def.id, at = trap.position })
					done = true
					break
				end
			end
		end
		if done then
			trap.part:Destroy()
			table.remove(self.traps, index)
		end
	end

	for index = #self.roamers, 1, -1 do
		local roamer = self.roamers[index]
		if t >= roamer.dieAt then
			roamer.part:Destroy()
			table.remove(self.roamers, index)
			continue
		end
		if roamer.seek then
			local nearest: Vector3? = nil
			local nearestDistance = math.huge
			for _, p in self.participants do
				local root = if self:canHit(roamer.owner, p) then self:rootOf(p) else nil
				if root then
					local distance = (root.Position - roamer.position).Magnitude
					if distance < nearestDistance then
						nearest, nearestDistance = root.Position, distance
					end
				end
			end
			if nearest then
				local toward = (nearest - roamer.position) * FLAT
				if toward.Magnitude > 0.1 then
					roamer.dir = toward.Unit
				end
				roamer.position = Vector3.new(roamer.position.X, nearest.Y - 3, roamer.position.Z)
			end
		end
		roamer.position += roamer.dir * roamer.speed * dt
		roamer.part.Position = roamer.position + Vector3.new(0, roamer.radius * 0.75, 0)
		for _, p in self.participants do
			local root = if self:canHit(roamer.owner, p) then self:rootOf(p) else nil
			if root then
				local offset = root.Position - roamer.part.Position
				if roamer.pull and offset.Magnitude <= roamer.pull then
					-- A gentle steady pull toward the middle (vortex, tornado).
					self:affect(p, roamer.owner, roamer.cause)
					self:knock(p, -offset.Unit * 6 * FLAT)
				end
				if offset.Magnitude <= roamer.radius and t - (roamer.hitAt[p] or 0) > 1.5 then
					roamer.hitAt[p] = t
					ItemEffects.applyPayload(self, roamer.owner, p, roamer.payload, roamer.part.Position, roamer.dir, roamer.mult, roamer.cause)
				end
			end
		end
	end
end

----------------------------------------------------------------------
-- Using items. The client only sends a slot and an aim direction.
----------------------------------------------------------------------

function Match.useItem(self: Match, p: Participant, slot: string, aim: Vector3): boolean
	if p.state ~= "alive" or self.phase ~= "play" then
		return false
	end
	local t = now()
	if (p.debuffs.stun or 0) > t or (p.debuffs.freeze or 0) > t then
		return false
	end
	local flat = aim * FLAT
	if flat.Magnitude < 0.01 or flat ~= flat then
		local root = self:rootOf(p)
		if not root then
			return false
		end
		flat = root.CFrame.LookVector * FLAT
	end
	flat = flat.Unit

	local id: string? = nil
	local level = 1
	if slot == "main" then
		if t < p.itemReady then
			return false
		end
		id, level = p.itemId, p.itemLevel
	elseif slot == "pickup" then
		id = p.pickupId
	end
	local def = id and Items.get(id)
	if not def then
		return false
	end
	if slot == "main" then
		p.itemReady = t + Items.cooldown(def)
		if p.player then
			p.player:SetAttribute("GW_ItemReady", p.itemReady)
		end
	else
		p.pickupId = nil
		if p.player then
			p.player:SetAttribute("GW_Pickup", "")
		end
	end
	ItemEffects.use(self, p, def, level, flat)
	return true
end

function Match.useItemFromPlayer(self: Match, player: Player, slot: string, aim: Vector3)
	local p = self:find(player)
	if p then
		self:useItem(p, slot, aim)
	end
end

function Match.stepPickups(self: Match, t: number)
	local config = Config.Pickups
	if t >= self.nextPickup then
		local alive = self:aliveCount()
		self.nextPickup = t + config.Every * 12 / math.max(alive, 4)
		if #self.pickups < config.MaxAtOnce then
			local tile = self.arena:randomSpawnTile(self.rng)
			local rarity = if self.rng:NextNumber() < config.RareChance then "Rare" else "Common"
			local pool = Items.byRarity[rarity]
			if tile and #pool > 0 then
				local def = pool[self.rng:NextInteger(1, #pool)]
				local part = greyPart("Pickup", Vector3.new(2, 2, 2), Config.RarityColors[rarity])
				part.CFrame = CFrame.new(tile.top + Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, math.rad(45), math.rad(45))
				part:SetAttribute("Item", def.id)
				part:SetAttribute("Rarity", rarity)
				part.Parent = self.arena.folder
				table.insert(self.pickups, { tile = tile, part = part, id = def.id })
			end
		end
	end
	for index = #self.pickups, 1, -1 do
		local pickup = self.pickups[index]
		local taken = pickup.tile.state == "gone"
		if not taken then
			for _, p in self.participants do
				if p.state == "alive" and not p.pickupId then
					local root = self:rootOf(p)
					if root and (root.Position - pickup.part.Position).Magnitude <= config.GrabRange then
						p.pickupId = pickup.id
						if p.player then
							p.player:SetAttribute("GW_Pickup", pickup.id)
						end
						taken = true
						break
					end
				end
			end
		end
		if taken then
			pickup.part:Destroy()
			table.remove(self.pickups, index)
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
	local look = root.CFrame.LookVector * FLAT
	if look.Magnitude < 0.01 then
		return
	end
	look = look.Unit

	if action == "Push" then
		local best: Participant? = nil
		local bestDistance = Config.Ghost.PushRange
		for _, other in self.participants do
			if other.state == "alive" and other.protectedUntil <= t and not self:sameTeam(p, other) then
				local otherRoot = self:rootOf(other)
				if otherRoot then
					local offset = (otherRoot.Position - root.Position) * FLAT
					local distance = offset.Magnitude
					if distance <= bestDistance and math.abs(otherRoot.Position.Y - root.Position.Y) < 6 and offset:Dot(look) > 0 then
						best, bestDistance = other, distance
					end
				end
			end
		end
		-- A miss only costs a moment; the long cooldown is for a push that lands.
		p.cooldowns.Push = t + (if best then Config.Ghost.PushCooldown else Config.Ghost.MissCooldown)
		player:SetAttribute("GW_PushReady", p.cooldowns.Push)
		if best then
			self:affect(best, p, "ghost")
			self:knock(best, look * Config.Ghost.PushSpeed + Vector3.new(0, Config.Ghost.PushSpeed, 0))
		end
	elseif action == "Shake" then
		local feet = self:feetOf(p)
		if not feet then
			return
		end
		local tile = self.arena:locate(feet + look * Config.Ghost.ShakeReach)
		local shaken = tile ~= nil and self.arena:startBreak(tile, "shake", p)
		p.cooldowns.Shake = t + (if shaken then Config.Ghost.ShakeCooldown else Config.Ghost.MissCooldown)
		player:SetAttribute("GW_ShakeReady", p.cooldowns.Shake)
	end
end

----------------------------------------------------------------------
-- Bots: wander over solid tiles, hop a gap when cornered, use their item. Simple on purpose.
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
	if (p.debuffs.walk or 0) > t and p.walkDir then
		humanoid:Move(p.walkDir)
		return
	end
	local confused = (p.debuffs.invert or 0) > t
	local blind = (p.debuffs.blind or 0) > t

	-- Nearest enemy, for aiming the item and for drifting toward people.
	local nearest: Participant? = nil
	local nearestPosition: Vector3? = nil
	local nearestDistance = math.huge
	for _, other in self.participants do
		if self:canHit(p, other) then
			local root = self:rootOf(other)
			if root and math.abs(root.Position.Y - feet.Y) < 10 then
				local distance = (root.Position - feet).Magnitude
				if distance < nearestDistance then
					nearest, nearestPosition, nearestDistance = other, root.Position, distance
				end
			end
		end
	end

	if nearest and nearestPosition and not blind and nearestDistance < 30 and self.phase == "play" and t - self.playStarted > 4 then
		local aim = (nearestPosition - feet) * FLAT
		if aim.Magnitude > 0.1 and self.rng:NextNumber() < Config.Items.BotUseChance then
			if not self:useItem(p, "main", aim.Unit) and p.pickupId then
				self:useItem(p, "pickup", aim.Unit)
			end
		end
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
		-- Cornered: hop a gap. Prefer the nearer tiles two steps away (13.9 studs, not 16).
		local far = self.arena:solidNeighbours(tile, 2)
		for _, other in far do
			if (other.top - tile.top).Magnitude < 15 then
				table.insert(options, other)
			end
		end
		if #options == 0 then
			options = far
		end
		jump = true
	end
	if #options == 0 then
		return
	end
	-- Pick two at random and take the one nearer to an enemy, so bots drift toward people.
	local target = options[self.rng:NextInteger(1, #options)]
	local second = options[self.rng:NextInteger(1, #options)]
	if nearestPosition and not confused and (second.top - nearestPosition).Magnitude < (target.top - nearestPosition).Magnitude then
		target = second
	end
	humanoid:MoveTo(target.top)
	-- The jump itself happens in step(), once the bot has run to the edge of its tile.
	p.jumpFrom = if jump then tile.top else nil
end

----------------------------------------------------------------------
-- The round
----------------------------------------------------------------------

function Match.points(_self: Match, p: Participant, won: boolean): number
	return p.griefs * Config.Score.PointsPerGrief + (if won then Config.Score.PointsPerWin else 0)
end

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
			player:SetAttribute("GW_Griefs", p.griefs)
			player:SetAttribute("GW_Item", p.itemId or "")
			player:SetAttribute("GW_ItemLevel", p.itemLevel)
			player:SetAttribute("GW_Pickup", p.pickupId or "")
			player:SetAttribute("GW_Team", if (self.options.teamSize or 1) > 1 then p.team else 0)
			player:SetAttribute("GW_Chaos", self.options.chaos or "")
		end
	end
end

function Match.stepEffects(self: Match, p: Participant, humanoid: Humanoid, t: number)
	local stunned = (p.debuffs.stun or 0) > t or (p.debuffs.freeze or 0) > t
	local speed = Config.Movement.WalkSpeed
	if stunned then
		speed = 0
	elseif (p.debuffs.slow or 0) > t then
		speed *= Config.Debuffs.SlowFactor
	elseif (p.buffs.speed or 0) > t then
		speed *= 1.5
	end
	if speed ~= p.speedNow then
		p.speedNow = speed
		humanoid.WalkSpeed = speed
		humanoid.JumpHeight = if stunned then 0 else Config.Movement.JumpHeight
	end
	local root = self:rootOf(p)
	if root and root.Anchored and (p.debuffs.freeze or 0) <= t then
		root.Anchored = false
	end
	local giantUntil = p.buffs.giant
	if giantUntil and giantUntil <= t then
		p.buffs.giant = nil
		p.aura = nil
		local model = self:modelOf(p)
		if model then
			model:ScaleTo(1)
		end
	end
	local aura = p.aura
	if aura and root and t >= p.nextAura then
		p.nextAura = t + 0.5
		for _, other in self.participants do
			local otherRoot = if self:canHit(p, other) then self:rootOf(other) else nil
			if otherRoot and (otherRoot.Position - root.Position).Magnitude <= aura.radius then
				ItemEffects.applyPayload(self, p, other, aura.payload, root.Position, root.CFrame.LookVector, aura.mult, "knockback")
			end
		end
	end
end

function Match.step(self: Match, dt: number)
	local t = now()
	local arena = self.arena
	local playing = self.phase == "play"

	if playing then
		local _, aliveHumans = self:aliveCount()
		local startAfter = if aliveHumans == 0 then Config.Hazard.StartAfterNoHumans else self.options.hazardStartAfter
		if t - self.playStarted > startAfter then
			local speed = if aliveHumans == 0 then Config.Hazard.SpeedNoHumansLeft else Config.Hazard.Speed
			arena:setHazardTop(arena.hazardTop + speed * dt)
		end
		self:stepTrapsAndRoamers(dt, t)
		self:stepPickups(t)
		-- Hard stop: the goo is far above the top layer, so nobody can honestly be standing.
		if arena.hazardTop > arena.origin.Y + 25 then
			for _, p in self.participants do
				if p.state == "alive" then
					p.lives = 1
					self:loseLife(p, false)
				end
			end
		end
	end

	for _, p in self.participants do
		if p.state == "out" then
			continue
		end
		local feet = self:feetOf(p)
		local humanoid = self:humanoidOf(p)
		-- Just moved: the old falling position can still arrive for a moment. Ignore it,
		-- or one fall would cost both lives.
		if t - p.placedAt < 1 then
			continue
		end
		if not feet or not humanoid or humanoid.Health <= 0 then
			-- An alive player with no body for a long time would keep the round open forever.
			if p.state == "alive" and playing and not p.isBot then
				p.awaySince = p.awaySince or t
				if t - p.awaySince > 8 then
					p.awaySince = nil
					p.placedAt = t
					self:loseLife(p, false)
				end
			end
			continue
		end
		if p.state == "alive" and playing then
			-- The server cannot stop a modified phone from flying, but it can refuse to let
			-- that win: staying outside or far above the arena costs a life.
			local stretch = math.max(1, 196.2 / math.max(workspace.Gravity, 1))
			local flatOff = ((feet - arena.origin) * FLAT).Magnitude
			local outside = flatOff > (arena.rings + 2) * Config.Tile.Width or feet.Y > arena.origin.Y + 14 * stretch
			if outside then
				p.awaySince = p.awaySince or t
				if t - p.awaySince > 2 * stretch then
					self:loseLife(p, true)
					continue
				end
			else
				p.awaySince = nil
			end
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
			self:stepEffects(p, humanoid, t)
			-- Standing is judged by foot height, which the server can trust more than the
			-- floor state of a character simulated on a phone.
			local tile = arena:locate(feet, 1.2)
			if tile and tile.state == "solid" then
				if tile.coin and not p.isBot then
					p.coins += Config.Coins.CoinTile
					tile.coin = false
					local coin = tile.part:FindFirstChild("Coin")
					if coin then
						coin:Destroy()
					end
					self:fx("coin", { at = tile.top, who = p.name })
					arena:startBreak(tile, "step", p, Config.CoinTiles.BreakTime)
				else
					arena:startBreak(tile, "step", p)
				end
			elseif tile and tile.state == "breaking" then
				-- Standing on a tile someone else is breaking: that someone affected you.
				local breaker = tile.breaker
				if breaker and breaker ~= p and not self:sameTeam(breaker, p) and p.protectedUntil <= t then
					self:affect(p, breaker, if breaker.state == "ghost" then "ghost" else "tiles")
				end
			else
				-- Balancing on a rim: the body's centre is over a hole, so break what the feet touch.
				for _, dir in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
					local rim = arena:locate(feet + dir * 1.2, 1.2)
					if rim then
						arena:startBreak(rim, "step", p)
					end
				end
			end
			if p.isBot then
				local from = p.jumpFrom
				if from and ((feet - from) * FLAT).Magnitude > 3 then
					humanoid.Jump = true
					p.jumpFrom = nil
				end
				self:thinkBot(p, t)
			end
		end
	end
end

function Match.board(self: Match, winners: { [Participant]: boolean }): { { [string]: any } }
	local rows = {}
	for _, p in self.participants do
		table.insert(rows, {
			name = p.name,
			isBot = p.isBot,
			griefs = p.griefs,
			points = self:points(p, winners[p] == true),
			won = winners[p] == true,
		})
	end
	table.sort(rows, function(a, b)
		return a.points > b.points
	end)
	return rows
end

-- Runs the whole round and returns the winner's name (or nil). Yields until it is over.
function Match.run(self: Match): string?
	local options = self.options
	self.phase = "countdown"
	self.phaseEnds = now() + Config.Round.Countdown
	for _, player in options.humans do
		if player.Parent then
			self:addHuman(player)
		end
	end
	self:publish()
	local names = table.clone(Config.Bots.Names)
	for _ = 1, options.botCount do
		local index = self.rng:NextInteger(1, #names)
		self:addBot(table.remove(names, index) :: string)
		if #names == 0 then
			names = table.clone(Config.Bots.Names)
		end
	end

	if #self.participants < 2 then
		warn("GRIEF WARS: not enough participants for a round")
		self:finish()
		return nil
	end
	self.phaseEnds = now() + Config.Round.Countdown
	local last = now()
	while now() < self.phaseEnds do
		local t = now()
		self:step(t - last)
		last = t
		self:publish()
		task.wait(0.1)
	end

	-- Counted after the countdown, so players who arrived a second late still make the round count.
	local startHumans = self.humansAtStart
	local startParticipants = #self.participants
	self.phase = "play"
	self.playStarted = now()
	self.nextPickup = self.playStarted + Config.Pickups.Every
	-- The hazard is the round's clock: show when it starts to rise.
	self.phaseEnds = self.playStarted + options.hazardStartAfter
	for _, p in self.participants do
		p.itemReady = self.playStarted + 3
		if p.player then
			p.player:SetAttribute("GW_ItemReady", p.itemReady)
		end
	end
	while true do
		local t = now()
		self:step(t - last)
		last = t
		self:publish()
		if self:aliveTeams() <= 1 or self:humansPresent() == 0 then
			break
		end
		task.wait(0.1)
	end

	-- Winner: the last one (or team) alive. If everyone fell, whoever fell last.
	local best: Participant? = nil
	for _, p in self.participants do
		if p.state == "alive" then
			best = p
		end
	end
	if not best then
		for _, p in self.participants do
			if not best or p.fellAt > best.fellAt then
				best = p
			end
		end
	end
	local winners: { [Participant]: boolean } = {}
	if best then
		for _, p in self.participants do
			if p.team == best.team and (p.state ~= "out" or p.isBot) then
				winners[p] = true
			end
		end
	end

	-- Round awards (humans only): coins for funny titles.
	local awards: { [Participant]: { string } } = {}
	local function award(p: Participant?, title: string)
		if p and not p.isBot and p.state ~= "out" then
			awards[p] = awards[p] or {}
			table.insert(awards[p], title)
			p.coins += Config.Coins.Award
		end
	end
	local mostGriefs: Participant? = nil
	local firstOut: Participant? = nil
	local lastOut: Participant? = nil
	for _, p in self.participants do
		if p.griefs > 0 and (not mostGriefs or p.griefs > mostGriefs.griefs) then
			mostGriefs = p
		end
		if p.outAt > 0 then
			if not firstOut or p.outAt < firstOut.outAt then
				firstOut = p
			end
			if not winners[p] and (not lastOut or p.outAt > lastOut.outAt) then
				lastOut = p
			end
		end
	end
	award(mostGriefs, "Most Griefs")
	award(lastOut, "So Close")
	if firstOut and firstOut.griefs == 0 then
		award(firstOut, "Biggest Fail")
	end

	self.phase = "ended"
	self.phaseEnds = now() + Config.Round.EndBanner
	-- Nobody stays frozen, stunned or giant through the end banner.
	for _, p in self.participants do
		if p.state ~= "out" then
			self:clearEffects(p)
			p.buffs = {}
			p.aura = nil
		end
	end
	local winnerName = best and best.name
	if best and (options.teamSize or 1) > 1 then
		local teamNames = {}
		for p in winners do
			table.insert(teamNames, p.name)
		end
		winnerName = table.concat(teamNames, " + ")
	end
	self.banner = if winnerName then winnerName .. " wins!" else "Nobody wins!"

	local board = self:board(winners)
	local roundEnd = Remotes.get("RoundEnd")
	for _, p in self.participants do
		local player = p.player
		if player and player.Parent and p.state ~= "out" then
			local won = winners[p] == true
			if won then
				p.coins += Config.Coins.Win
			end
			local result: Result = {
				won = won,
				points = self:points(p, won),
				griefs = p.griefs,
				griefsOnHumans = p.griefsOnHumans,
				ghostGriefs = p.ghostGriefs,
				coins = p.coins,
				awards = awards[p] or {},
				itemId = p.itemId,
				itemLevel = p.itemLevel,
				placement = if won then 1 else math.max(2, startParticipants - p.outlasted),
				humans = startHumans,
				participants = startParticipants,
				rankPoints = 0,
			}
			if options.onResult then
				local ok, answer = pcall(options.onResult, player, result)
				if not ok then
					warn("GRIEF WARS: saving a round result failed:", answer)
				elseif typeof(answer) == "number" then
					result.rankPoints = answer
				end
			end
			roundEnd:FireClient(player, { winner = winnerName, you = result, board = board, chaos = options.chaos })
		end
	end

	self:publish()
	while now() < self.phaseEnds do
		local t = now()
		self:step(t - last) -- keeps catching anyone who falls during the banner
		last = t
		self:publish()
		task.wait(0.1)
	end
	self:finish()
	return winnerName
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
		if p.diedConnection then
			p.diedConnection:Disconnect()
			p.diedConnection = nil
		end
		local player = p.player
		if player and player.Parent and p.state ~= "out" then
			for _, attribute in { "GW_PushReady", "GW_ShakeReady", "GW_ItemReady" } do
				player:SetAttribute(attribute, 0)
			end
			for kind in p.debuffs do
				player:SetAttribute("GW_D_" .. kind, 0)
			end
			player:SetAttribute("GW_State", "lobby")
			player:SetAttribute("GW_Banner", "")
			player:SetAttribute("GW_Item", "")
			player:SetAttribute("GW_Pickup", "")
			-- A fresh character at the lobby spawn clears ghost looks, sizes and collision groups.
			task.spawn(function()
				player:LoadCharacter()
			end)
		end
	end
	self.arena:destroy()
end

return Match
