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

return Config
