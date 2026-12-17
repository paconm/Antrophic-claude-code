--!strict
-- Mirror of docs/CORE_NUMBERS.md. Change a number there first, then here.

local Config = {}

Config.Movement = {
	WalkSpeed = 16,
	JumpHeight = 7.2,
}

Config.Tile = {
	Width = 8, -- flat side to flat side, also the distance between centres
	Thickness = 1,
	StepCrackTime = 0.15,
	StepWobbleTime = 0.7,
	ItemBreakTime = 0.25,
	LayerGap = 20,
	FallOutDepth = 30, -- below the bottom layer
	PermanentShare = 0.08,
	PermanentShareBottom = 0.04,
}

-- Participants (players plus bots) -> arena size.
Config.ArenaSizes = {
	{ maxParticipants = 12, rings = 6, layers = 3 },
	{ maxParticipants = 16, rings = 7, layers = 3 },
	{ maxParticipants = 19, rings = 8, layers = 4 },
	{ maxParticipants = 22, rings = 9, layers = 4 },
	{ maxParticipants = 25, rings = 10, layers = 4 },
}

Config.Round = {
	Lives = 2,
	RespawnProtection = 2,
	Intermission = 15,
	Countdown = 3,
	EndBanner = 5,
	MaxPlayers = 25,
}

-- Owner decision: a rising hazard stops rounds that never end.
Config.Hazard = {
	StartAfterNoHumans = 0, -- once only bots are alive the goo rises at once
	StartAfter = 75, -- seconds of play before it starts to rise (proposed)
	Speed = 1, -- studs per second (proposed)
	SpeedNoHumansLeft = 4, -- when only bots are still alive (proposed)
}

Config.Bots = {
	-- Owner decision: bots also fill rounds for 1 to 5 real players.
	FillTo = function(humans: number): number
		if humans < 12 then
			return 12
		elseif humans < 16 then
			return 16
		end
		return humans
	end,
	ThinkEvery = 0.35,
	LingerOnPermanent = { 1, 3 },
	Names = {
		"Sir Trips-a-Lot", "Oopsie Daisy", "Floor Enjoyer", "Captain Whoops",
		"Wobble Wendy", "Tile Muncher", "Professor Plop", "Slippy Steve",
		"Dizzy Noodle", "Bonk Magnet", "Lord Stumble", "Soggy Waffle",
		"Clumsy Pickle", "Count Fallula", "Gravity Fan", "Mister Whoosh",
	},
}

-- Owner decision: a first-time player gets a short round against bots at once.
Config.Starter = {
	Bots = 5,
	Rings = 3,
	Layers = 2,
	HazardStartAfter = 30,
}

Config.Ghost = {
	PushSpeed = 12, -- a quarter of the planned Common knockback (48)
	PushRange = 8,
	PushCooldown = 20,
	MissCooldown = 1, -- a push or shake that hits nothing only costs this
	ShakeReach = 8, -- the tile one step in front of the ghost
	ShakeWarning = 1.5,
	ShakeCooldown = 25,
}

Config.Colors = {
	Tile = Color3.fromRGB(163, 162, 165),
	TileCrack = Color3.fromRGB(255, 236, 140),
	TileWobble = Color3.fromRGB(255, 140, 90),
	Permanent = Color3.fromRGB(70, 74, 84),
	Hazard = Color3.fromRGB(120, 220, 90),
	Lobby = Color3.fromRGB(110, 110, 120),
}

----------------------------------------------------------------------
-- Phase 2: credit and scoring
----------------------------------------------------------------------
Config.Credit = {
	Window = 6, -- seconds before the fall (spec)
	MultiWindow = 4, -- griefs this close together count as a double, triple, ...
}

Config.Score = {
	PointsPerGrief = 1, -- spec
	PointsPerWin = 3, -- spec
}

Config.Coins = {
	PerGrief = 5, -- griefs on players and on bots both pay (owner decision)
	GhostGrief = 15,
	Win = 50,
	PerOutlasted = 2, -- "outlast pay"
	Award = 20, -- round awards: Most Griefs, Longest Survivor, Biggest Oops
	CoinTile = 5,
	WinStreakBonus = 10, -- times the streak length, capped at 5 wins
	WinStreakCap = 5,
}

Config.CoinTiles = {
	Share = 0.05,
	BreakTime = 0.4, -- they break faster, which is what makes them risky
}

-- Provisional owner questions: which rounds count for what.
Config.Counts = {
	RankMinHumans = 6, -- rank, leaderboards, battle pass XP from wins
	UnlockMinHumans = 3, -- item unlock progress
}

----------------------------------------------------------------------
-- Phase 3: items
----------------------------------------------------------------------
Config.Items = {
	Cooldown = 12, -- the same for every rarity (spec: rarity never shortens it)
	LevelBonus = 0.10, -- +10% of the main number per level
	MaxLevel = 5, -- provisional
	CommonKnock = 48,
	BotUseChance = 0.6, -- chance per think that a bot with a ready item and a target uses it
}

Config.Pickups = {
	Every = 8, -- seconds, per 12 participants
	MaxAtOnce = 6,
	RareChance = 0.25,
	GrabRange = 3.5,
}

Config.Debuffs = {
	SlowFactor = 0.5,
	GiantScale = 2,
}

----------------------------------------------------------------------
-- Phase 4: spin and unlocks
----------------------------------------------------------------------
Config.Rarities = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Divine" }

Config.Spin = {
	Base = { Common = 60, Rare = 27.5, Epic = 10, Legendary = 2, Mythic = 0.5 }, -- spec
	PityPerGrief = 0.1, -- spec
	PityPerRound = 0.1, -- spec
	PityPerWin = 0.3, -- spec
	PickTime = 8,
	StarterPickTime = 9,
	RevealGrace = 3, -- the client's pick timer starts when the cards land; the opening takes up to 3 s
	Cards = 3,
}

Config.Unlocks = {
	LegendaryWins = 3, -- spec
	MythicStreak = 10, -- spec
}

----------------------------------------------------------------------
-- Phase 5: rank, season, battle pass
----------------------------------------------------------------------
Config.Season = {
	LengthDays = 28, -- provisional
	Epoch = 1796083200, -- 1 December 2026 UTC; season 1 starts here. SET THIS TO THE LAUNCH DATE before publishing.
}

Config.Ranks = {
	{ name = "Bronze", points = 0 },
	{ name = "Silver", points = 30 },
	{ name = "Gold", points = 80 },
	{ name = "Platinum", points = 160 },
	{ name = "Diamond", points = 280 },
	{ name = "Menace", points = 450 },
	{ name = "Chaos Lord", points = 700 },
	{ name = "Grief God", points = 1000 },
}

Config.Pass = {
	XpPerPoint = 10,
	XpPerLevel = 100,
	Levels = 30,
}

----------------------------------------------------------------------
-- Phase 9: modes and chaos
----------------------------------------------------------------------
Config.Chaos = {
	EveryRounds = 5, -- provisional
	Modifiers = { "EveryoneMythic", "LowGravity", "BigHeads", "OneHitTiles" },
	LowGravity = 70,
	OneHitBreakTime = 0.2,
	HeadScale = 2.5,
}

Config.Modes = {
	Default = "Solo",
	TeamSizes = { Solo = 1, Duos = 2, Squads = 4 },
}

Config.RarityColors = {
	Common = Color3.fromHex("B8BDC7"),
	Rare = Color3.fromHex("3D9BFF"),
	Epic = Color3.fromHex("B45CFF"),
	Legendary = Color3.fromHex("FFC93C"),
	Mythic = Color3.fromHex("FF3D7F"),
	Divine = Color3.fromHex("39E6E0"),
}

-- Shape that always goes with the colour.
Config.RarityShapes = {
	Common = "circle",
	Rare = "diamond",
	Epic = "triangle",
	Legendary = "star",
	Mythic = "crown",
	Divine = "sunburst",
}

----------------------------------------------------------------------
-- Map pass: arena theme 1, "Snack Stack" (docs/EFFECTS_AND_SOUND.md, section E).
-- World colours only. Break states stay Config.Colors.TileCrack / TileWobble and the goo
-- stays Config.Colors.Hazard, because the client effects read those.
----------------------------------------------------------------------
Config.Theme = {
	Name = "Snack Stack",
	-- One light colour per layer, top first. Cool or pale on purpose, so the orange wobble
	-- warning and the green goo never look like a tile.
	LayerColors = {
		Color3.fromHex("FFF1D6"), -- cream cracker
		Color3.fromHex("9EE0C5"), -- mint wafer
		Color3.fromHex("C4B5F0"), -- blueberry wafer
		Color3.fromHex("F7A8B8"), -- strawberry wafer
	},
	Permanent = Color3.fromHex("4A3228"), -- dark chocolate biscuit
	PermanentMark = Color3.fromHex("FFF1D6"), -- the cream ring on top of it
	CoinMark = Color3.fromRGB(255, 205, 60), -- same gold as the coin itself
	GooBodyShade = 0.72, -- the goo's side is the hazard colour times this
	Counter = Color3.fromHex("E9B872"),
	Plate = Color3.fromHex("FFF1D6"),
	PlateRim = Color3.fromHex("9EE0C5"),
	CounterDrop = 130, -- the kitchen counter lies this far below the top layer
	-- Extra box slabs per tile on top of the one collidable disc. 2 gives a hexagon (3 parts
	-- per tile); 0 gives round crackers (1 part per tile) if a phone needs it.
	VisualSlabs = 2,
	-- Lobby (UI_STYLE palette)
	Ink = Color3.fromHex("1B1B2F"),
	Paper = Color3.fromHex("FFF8E7"),
	Slime = Color3.fromHex("7CE04A"),
}

return Config
