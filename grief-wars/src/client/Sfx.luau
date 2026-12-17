--!strict
-- Sfx: every sound the client plays, by cue name, and the mix that keeps 25 players from
-- turning into noise on a phone. The full cue map and the shopping list are in docs/SOUNDS.md.
--
-- ALL ids are 0 on purpose: no audio is uploaded yet. A cue with id 0 is silent and costs nothing.
-- Paste a Roblox audio asset id next to a name in Sfx.Ids below and that cue starts playing;
-- nothing else has to change. A cue with several variations plays whichever of them have an id,
-- so uploading one variation per cue is enough to start.
--
--   Sfx.play(name, position?, volume?, pitch?)   one exact cue; 3D when a position is given
--   Sfx.vary(base, position?, volume?, pitch?)   a random variation of base_1..base_n
--   Sfx.loop(name, position?, volume?)           a looping cue; returns a function that stops it
--   Sfx.tier(rarity, position?)                  the rarity sweetener for an item use (Epic and up)
--   Sfx.music(name?)                             switch the music loop ("music_lobby"...), nil stops it
--   Sfx.duck(group, to, seconds)                 dip a group ("UI", "Game", "Items", "Music") and release
--   Sfx.setEnabled(on)                           the profile setting "sfx" (UiData does this)
--   Sfx.setMusicEnabled(on)                      the profile setting "music"
--   Sfx.setVolume(group, 0..1)                   a volume slider for one group
--   Sfx.applySettings(settings)                  all of the above from the profile's settings table
--   Sfx.preload()                                runs by itself in the background; safe to call again

local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sfx = {}

--==============================================================================================
-- OWNER: PASTE ROBLOX AUDIO ASSET IDS HERE. 0 = silent. Numbers only, no "rbxassetid://".
-- What each sound should be, how long, and where to find it: docs/SOUNDS.md.
--==============================================================================================
Sfx.Ids = {
	-- UI (one soft family: sticker peel and paper tap)
	ui_tap_1 = 0, ui_tap_2 = 0, ui_tap_3 = 0,
	ui_deny_1 = 0, ui_deny_2 = 0, ui_deny_3 = 0,
	ui_pop_1 = 0, ui_pop_2 = 0, ui_pop_3 = 0,
	toast_1 = 0, toast_2 = 0, toast_3 = 0,
	item_ready_1 = 0, item_ready_2 = 0, item_ready_3 = 0,
	menu_open_1 = 0, menu_open_2 = 0,
	menu_close_1 = 0, menu_close_2 = 0,
	tab_switch_1 = 0, tab_switch_2 = 0,
	toggle_on = 0, toggle_off = 0,
	error_1 = 0, error_2 = 0,
	purchase_ok = 0,
	claim_1 = 0, claim_2 = 0,
	rank_up = 0,
	-- Spin: one cue per beat of the opening sequence
	spin_wobble_1 = 0, spin_wobble_2 = 0, spin_wobble_3 = 0, -- anticipation, rising
	spin_step_1 = 0, spin_step_2 = 0, spin_step_3 = 0, spin_step_4 = 0, -- colour climb: blue, purple, gold, pink
	spin_squash_1 = 0, spin_squash_2 = 0, spin_squash_3 = 0,
	spin_stretch_1 = 0, spin_stretch_2 = 0, spin_stretch_3 = 0,
	spin_slam_1 = 0, spin_slam_2 = 0, spin_slam_3 = 0, spin_slam_4 = 0, -- transient
	spin_ring_1 = 0, spin_ring_2 = 0, spin_ring_3 = 0,
	spin_sparkle_1 = 0, spin_sparkle_2 = 0, spin_sparkle_3 = 0, -- tail
	-- one stinger per rarity so a Mythic is recognised with eyes closed
	spin_sting_Common = 0, spin_sting_Rare = 0, spin_sting_Epic = 0,
	spin_sting_Legendary = 0, spin_sting_Mythic = 0, spin_sting_Divine = 0,
	mythic_inhale = 0,
	card_land_1 = 0, card_land_2 = 0, card_land_3 = 0,
	card_pick_1 = 0, card_pick_2 = 0, card_pick_3 = 0,
	reroll_1 = 0, reroll_2 = 0, reroll_3 = 0,
	capsule_reveal_1 = 0, capsule_reveal_2 = 0,
	-- Items
	windup_1 = 0, windup_2 = 0, windup_3 = 0, -- anticipation for delayed items
	use_knockback_1 = 0, use_knockback_2 = 0, use_knockback_3 = 0, use_knockback_4 = 0,
	use_tiles_1 = 0, use_tiles_2 = 0, use_tiles_3 = 0, use_tiles_4 = 0,
	use_trap_1 = 0, use_trap_2 = 0, use_trap_3 = 0, use_trap_4 = 0,
	use_debuff_1 = 0, use_debuff_2 = 0, use_debuff_3 = 0, use_debuff_4 = 0,
	tier_Epic = 0, tier_Legendary = 0, tier_Mythic = 0, tier_Divine = 0, -- rarity sweetener on an item use
	throw_1 = 0, throw_2 = 0, throw_3 = 0,
	proj_fly_1 = 0, proj_fly_2 = 0, proj_fly_3 = 0,
	proj_hit_1 = 0, proj_hit_2 = 0, proj_hit_3 = 0, proj_hit_4 = 0,
	proj_miss_1 = 0, proj_miss_2 = 0,
	knock_hit_1 = 0, knock_hit_2 = 0, knock_hit_3 = 0, knock_hit_4 = 0,
	hook_pull_1 = 0, hook_pull_2 = 0,
	warn_tick_1 = 0, warn_tick_2 = 0, warn_tick_3 = 0, -- telegraph: loudest cue in the mix
	warn_boom_1 = 0, warn_boom_2 = 0, warn_boom_3 = 0, warn_boom_4 = 0,
	boom_tail_1 = 0, boom_tail_2 = 0, -- debris patter and a late boing, fired by warn_boom
	trap_arm_1 = 0, trap_arm_2 = 0,
	trap_snap_1 = 0, trap_snap_2 = 0, trap_snap_3 = 0, trap_snap_4 = 0,
	trap_slide_1 = 0, trap_slide_2 = 0, -- slide whistle as the victim travels, fired by trap_snap
	swap_1 = 0, swap_2 = 0, swap_3 = 0,
	goose_step_1 = 0, goose_step_2 = 0, goose_step_3 = 0,
	goose_inhale = 0,
	goose_honk_1 = 0, goose_honk_2 = 0, goose_honk_3 = 0,
	-- Tiles, coins, pickups
	coin_1 = 0, coin_2 = 0, coin_3 = 0, coin_4 = 0, coin_5 = 0,
	pickup_1 = 0, pickup_2 = 0, pickup_3 = 0,
	tile_crack_1 = 0, tile_crack_2 = 0, tile_crack_3 = 0,
	tile_wobble_1 = 0, tile_wobble_2 = 0, tile_wobble_3 = 0,
	tile_drop_1 = 0, tile_drop_2 = 0, tile_drop_3 = 0,
	tile_break_1 = 0, tile_break_2 = 0, tile_break_3 = 0, tile_break_4 = 0,
	-- Griefs
	grief_hit_1 = 0, grief_hit_2 = 0, grief_hit_3 = 0, grief_hit_4 = 0, -- transient
	grief_voice_1 = 0, grief_voice_2 = 0, grief_voice_3 = 0, grief_voice_4 = 0, grief_voice_5 = 0, -- the meme sound
	grief_tail_1 = 0, grief_tail_2 = 0, grief_tail_3 = 0,
	you_griefed_1 = 0, you_griefed_2 = 0, you_griefed_3 = 0, you_griefed_4 = 0,
	multi_1 = 0, multi_2 = 0, multi_3 = 0,
	you_fell_1 = 0, you_fell_2 = 0, you_fell_3 = 0, you_fell_4 = 0,
	fall_whistle_1 = 0, fall_whistle_2 = 0,
	fall_poof_1 = 0, fall_poof_2 = 0,
	life_lost = 0,
	last_life = 0,
	respawn_1 = 0, respawn_2 = 0, respawn_3 = 0,
	-- Ghost, debuffs
	ghost_push_1 = 0, ghost_push_2 = 0, ghost_push_3 = 0,
	ghost_shake_1 = 0, ghost_shake_2 = 0, ghost_shake_3 = 0,
	debuff_on_1 = 0, debuff_on_2 = 0, debuff_on_3 = 0,
	debuff_off_1 = 0, debuff_off_2 = 0,
	debuff_stun = 0, debuff_slow = 0, debuff_invert = 0, debuff_freeze = 0, debuff_walk = 0,
	blind_1 = 0, blind_2 = 0, blind_3 = 0,
	-- Round
	countdown_tick = 0, countdown_go = 0,
	round_start = 0,
	round_win_1 = 0, round_win_2 = 0, round_win_3 = 0,
	round_end_1 = 0, round_end_2 = 0, round_end_3 = 0,
	goo_start = 0,
	goo_loop = 0,
	goo_bloop_1 = 0, goo_bloop_2 = 0, goo_bloop_3 = 0,
	-- Garden
	garden_plant_1 = 0, garden_plant_2 = 0,
	garden_water_1 = 0, garden_water_2 = 0,
	garden_grow = 0,
	garden_harvest_1 = 0, garden_harvest_2 = 0,
	garden_visit = 0,
	garden_raid_start = 0,
	garden_raid_steal_1 = 0, garden_raid_steal_2 = 0,
	garden_raid_caught = 0,
	-- Music (loops; none is needed for launch)
	music_lobby = 0, music_round = 0, music_goo = 0,
} :: { [string]: number }

--==============================================================================================
-- The mix. Everything below is tuning, not ids.
--==============================================================================================

-- Four buses. Music sits under everything; the "sfx" setting mutes the first three.
local GROUP_VOLUME: { [string]: number } = { UI = 0.7, Game = 1, Items = 0.85, Music = 0.4 }

local MAX_VOICES = 12 -- sounds at once on a phone (docs/EFFECTS_AND_SOUND.md, budgets)
local NEAR_FIELD = 40 -- studs; a world cue further away than this loses one priority step
local ONE_SHOT_LIFE = 6 -- seconds before a voice is freed even if its sound never loaded
local SEMITONE = 1.0595

-- Priority: 5 done to you and telegraphs, 4 what you did, 3 UI and stings, 2 other players' hits,
-- 1 tiles and ambience. When all voices are busy, a new cue takes the oldest voice of the lowest
-- priority, and only if that priority is lower than its own (or equal, for priority 4 and 5).
type Cue = {
	group: string,
	volume: number, -- 0..1 before the group volume
	priority: number,
	voices: number, -- most copies of this cue at once; the oldest copy is cut for a new one
	spread: number, -- random pitch, this fraction either way
	gap: number, -- seconds; a second trigger sooner than this is dropped (stops phasing doubles)
	near: number, -- studs at full volume (world cues)
	far: number, -- studs where it is silent and not even started (world cues)
	duck: { { any } }?, -- { group, volume fraction, seconds } dipped while this cue plays
	layers: { { any } }?, -- { cue base, delay seconds, volume } fired from the same trigger
	streak: { number }?, -- { window seconds, pitch step, most steps }: pitch climbs on fast repeats
}

local function cue(group: string, volume: number, priority: number, voices: number, spread: number, extra: { [string]: any }?): Cue
	local more: { [string]: any } = extra or {}
	return {
		group = group,
		volume = volume,
		priority = priority,
		voices = voices,
		spread = spread,
		gap = if typeof(more.gap) == "number" then more.gap else 0.03,
		near = if typeof(more.near) == "number" then more.near else 12,
		far = if typeof(more.far) == "number" then more.far else 120,
		duck = more.duck,
		layers = more.layers,
		streak = more.streak,
	}
end

local DEFAULT_CUE = cue("Game", 0.6, 2, 2, 0.05)

-- Keyed by cue base ("ui_tap" covers ui_tap_1..n). An exact name wins over its base, which is how
-- the Legendary and Mythic stingers get their own volume and ducking.
local CUES: { [string]: Cue } = {
	-- UI: short, soft, never ducks anything
	ui_tap = cue("UI", 0.45, 3, 2, 0.06),
	ui_deny = cue("UI", 0.5, 3, 1, 0.04, { gap = 0.15 }),
	ui_pop = cue("UI", 0.5, 3, 2, 0.06),
	toast = cue("UI", 0.5, 3, 1, 0.04, { gap = 0.2 }),
	item_ready = cue("UI", 0.5, 4, 1, 0),
	menu_open = cue("UI", 0.5, 3, 1, 0.04, { gap = 0.1 }),
	menu_close = cue("UI", 0.45, 3, 1, 0.04, { gap = 0.1 }),
	tab_switch = cue("UI", 0.4, 3, 1, 0.05, { gap = 0.06 }),
	toggle_on = cue("UI", 0.45, 3, 1, 0),
	toggle_off = cue("UI", 0.45, 3, 1, 0),
	error = cue("UI", 0.55, 4, 1, 0, { gap = 0.3 }),
	purchase_ok = cue("UI", 0.8, 5, 1, 0, { duck = { { "Music", 0.4, 1.2 } } }),
	claim = cue("UI", 0.65, 4, 2, 0.04),
	rank_up = cue("UI", 0.8, 4, 1, 0, { duck = { { "Music", 0.35, 1.5 } } }),
	-- Spin
	spin_wobble = cue("UI", 0.5, 4, 2, 0.03, { streak = { 0.6, SEMITONE, 8 } }),
	spin_step = cue("UI", 0.55, 4, 2, 0),
	spin_squash = cue("UI", 0.55, 4, 1, 0.04),
	spin_stretch = cue("UI", 0.55, 4, 1, 0.04),
	spin_slam = cue("UI", 0.9, 5, 2, 0.03, { duck = { { "Music", 0.25, 0.5 }, { "Game", 0.6, 0.3 }, { "Items", 0.6, 0.3 } } }),
	spin_ring = cue("UI", 0.5, 3, 3, 0.04),
	spin_sparkle = cue("UI", 0.45, 3, 2, 0.06),
	spin_sting = cue("UI", 0.7, 5, 1, 0),
	spin_sting_Common = cue("UI", 0.6, 5, 1, 0),
	spin_sting_Rare = cue("UI", 0.65, 5, 1, 0),
	spin_sting_Epic = cue("UI", 0.75, 5, 1, 0, { duck = { { "Music", 0.35, 0.8 } } }),
	spin_sting_Legendary = cue("UI", 0.9, 5, 1, 0, { duck = { { "Music", 0.2, 1.2 } } }),
	spin_sting_Mythic = cue("UI", 1, 5, 1, 0, { duck = { { "Music", 0.15, 2 }, { "Game", 0.5, 2 }, { "Items", 0.5, 2 } } }),
	spin_sting_Divine = cue("UI", 1, 5, 1, 0, { duck = { { "Music", 0.15, 2 }, { "Game", 0.5, 2 }, { "Items", 0.5, 2 } } }),
	mythic_inhale = cue("UI", 0.6, 5, 1, 0, { duck = { { "Music", 0.1, 0.5 } } }),
	card_land = cue("UI", 0.55, 3, 3, 0.05),
	card_pick = cue("UI", 0.6, 4, 1, 0.04),
	reroll = cue("UI", 0.55, 4, 1, 0.04),
	capsule_reveal = cue("UI", 0.8, 5, 2, 0.03, { duck = { { "Music", 0.3, 0.8 } } }),
	-- Items (world)
	windup = cue("Items", 0.7, 4, 3, 0.02, { far = 110 }),
	use_knockback = cue("Items", 0.7, 3, 3, 0.06),
	use_tiles = cue("Items", 0.7, 3, 3, 0.06),
	use_trap = cue("Items", 0.6, 3, 3, 0.06),
	use_debuff = cue("Items", 0.65, 3, 3, 0.06),
	tier = cue("Items", 0.6, 3, 2, 0, { far = 140 }),
	throw = cue("Items", 0.5, 2, 3, 0.08, { far = 90 }),
	proj_fly = cue("Items", 0.45, 2, 3, 0.08, { far = 90 }),
	proj_hit = cue("Items", 0.8, 3, 3, 0.06),
	proj_miss = cue("Items", 0.35, 1, 2, 0.08, { far = 70 }),
	knock_hit = cue("Items", 0.8, 3, 3, 0.06),
	hook_pull = cue("Items", 0.7, 3, 2, 0.04),
	warn_tick = cue("Items", 0.9, 5, 3, 0.02, { near = 20, far = 140 }),
	warn_boom = cue("Items", 1, 5, 2, 0.05, { near = 20, far = 160, layers = { { "boom_tail", 0.14, 0.5 } }, duck = { { "Music", 0.4, 0.4 } } }),
	boom_tail = cue("Items", 0.5, 1, 2, 0.08),
	trap_arm = cue("Items", 0.5, 2, 2, 0.05, { far = 80 }),
	trap_snap = cue("Items", 0.8, 4, 2, 0.05, { layers = { { "trap_slide", 0.06, 0.55 } } }),
	trap_slide = cue("Items", 0.55, 2, 2, 0.06),
	swap = cue("Items", 0.65, 3, 2, 0.04, { gap = 0 }), -- both ends fire in the same frame
	goose_step = cue("Items", 0.4, 1, 2, 0.1, { far = 90 }),
	goose_inhale = cue("Items", 0.8, 5, 1, 0, { near = 20, far = 140 }),
	goose_honk = cue("Items", 0.95, 5, 2, 0.04, { near = 20, far = 160 }),
	-- Tiles, coins, pickups (world)
	coin = cue("Game", 0.55, 3, 2, 0.02, { streak = { 1.5, SEMITONE, 7 } }),
	pickup = cue("Game", 0.6, 3, 2, 0.05),
	tile_crack = cue("Game", 0.3, 1, 3, 0.1, { gap = 0.04, far = 80 }),
	tile_wobble = cue("Game", 0.35, 1, 2, 0.06, { gap = 0.04, far = 80 }),
	tile_drop = cue("Game", 0.35, 1, 3, 0.1, { gap = 0.04, far = 80 }),
	tile_break = cue("Game", 0.55, 2, 3, 0.1, { gap = 0.04 }),
	-- Griefs
	grief_hit = cue("Game", 0.8, 4, 2, 0.05),
	grief_voice = cue("Game", 0.9, 4, 2, 0.04),
	grief_tail = cue("Game", 0.5, 2, 2, 0.06),
	-- the two personal stings also do the hit-stop duck: everything else dips for the hold
	you_griefed = cue("Game", 0.85, 5, 1, 0.03, { duck = { { "Items", 0.4, 0.1 }, { "Music", 0.3, 0.6 } } }),
	multi = cue("Game", 0.9, 5, 1, 0, { streak = { 6, SEMITONE * SEMITONE, 4 }, duck = { { "Items", 0.4, 0.12 }, { "Music", 0.3, 0.9 } } }),
	you_fell = cue("Game", 0.85, 5, 1, 0.03, { duck = { { "Items", 0.5, 0.8 }, { "Music", 0.3, 1 } } }),
	fall_whistle = cue("Game", 0.6, 4, 1, 0.05),
	fall_poof = cue("Game", 0.5, 2, 2, 0.08),
	life_lost = cue("Game", 0.7, 5, 1, 0),
	last_life = cue("Game", 0.7, 5, 1, 0),
	respawn = cue("Game", 0.65, 4, 2, 0.05),
	-- Ghost, debuffs
	ghost_push = cue("Game", 0.5, 3, 2, 0.06),
	ghost_shake = cue("Game", 0.6, 4, 2, 0.04),
	debuff_on = cue("Game", 0.65, 4, 2, 0.04),
	debuff_off = cue("Game", 0.45, 3, 2, 0.04),
	debuff_stun = cue("Game", 0.6, 4, 1, 0),
	debuff_slow = cue("Game", 0.6, 4, 1, 0),
	debuff_invert = cue("Game", 0.6, 4, 1, 0),
	debuff_freeze = cue("Game", 0.6, 4, 1, 0),
	debuff_walk = cue("Game", 0.6, 4, 1, 0),
	blind = cue("Game", 0.65, 4, 1, 0.04),
	-- Round
	countdown_tick = cue("Game", 0.7, 5, 1, 0),
	countdown_go = cue("Game", 0.85, 5, 1, 0),
	round_start = cue("Game", 0.8, 5, 1, 0),
	round_win = cue("Game", 0.9, 5, 1, 0, { duck = { { "Music", 0.15, 2.5 } } }),
	round_end = cue("Game", 0.7, 5, 1, 0, { duck = { { "Music", 0.3, 1.5 } } }),
	goo_start = cue("Game", 0.8, 4, 1, 0),
	goo_loop = cue("Game", 0.35, 2, 1, 0, { near = 10, far = 60 }),
	goo_bloop = cue("Game", 0.4, 1, 2, 0.1, { gap = 0.06, far = 90 }),
	-- Garden (menu screens, so they ride the UI bus)
	garden_plant = cue("UI", 0.55, 3, 2, 0.06),
	garden_water = cue("UI", 0.5, 3, 2, 0.06),
	garden_grow = cue("UI", 0.55, 3, 2, 0.04),
	garden_harvest = cue("UI", 0.7, 4, 2, 0.04),
	garden_visit = cue("UI", 0.5, 3, 1, 0),
	garden_raid_start = cue("UI", 0.7, 4, 1, 0),
	garden_raid_steal = cue("UI", 0.65, 4, 2, 0.05),
	garden_raid_caught = cue("UI", 0.6, 4, 1, 0),
	-- Music
	music_lobby = cue("Music", 1, 6, 1, 0),
	music_round = cue("Music", 1, 6, 1, 0),
	music_goo = cue("Music", 1, 6, 1, 0),
}

--==============================================================================================
-- Engine
--==============================================================================================

type Voice = { sound: Sound, holder: Instance, base: string, priority: number, released: boolean }

local enabled = true
local musicEnabled = true
local userVolume: { [string]: number } = { UI = 1, Game = 1, Items = 1, Music = 1 }
local groups: { [string]: SoundGroup } = {}
local duckToken: { [string]: number } = {}
local active: { Voice } = {} -- oldest first
local baseCache: { [string]: string } = {}
local variants: { [string]: { string } } = {}
local lastVariant: { [string]: string } = {}
local lastPlayed: { [string]: number } = {}
local streakStep: { [string]: number } = {}
local musicSound: Sound? = nil
local musicName: string? = nil
local preloadStarted = false
local rng = Random.new()

local function groupLevel(name: string): number
	if name == "Music" then
		return if musicEnabled then (GROUP_VOLUME.Music * userVolume.Music) else 0
	end
	return if enabled then ((GROUP_VOLUME[name] or 1) * (userVolume[name] or 1)) else 0
end

local function groupOf(name: string): SoundGroup
	local group = groups[name]
	if not group then
		local found = SoundService:FindFirstChild("GW_" .. name)
		if found and found:IsA("SoundGroup") then
			group = found
		else
			local made = Instance.new("SoundGroup")
			made.Name = "GW_" .. name
			made.Parent = SoundService
			group = made
		end
		group.Volume = groupLevel(name)
		groups[name] = group
	end
	return group
end

local function refreshGroups()
	for name in GROUP_VOLUME do
		duckToken[name] = (duckToken[name] or 0) + 1 -- cancels a release that is still waiting
		groupOf(name).Volume = groupLevel(name)
	end
end

-- "ui_tap_2" -> "ui_tap"; "spin_sting_Mythic" stays (it has its own entry); "tier_Epic" -> "tier".
local function baseOf(name: string): string
	local cached = baseCache[name]
	if cached then
		return cached
	end
	local base = name
	if not CUES[name] then
		local numbered = string.match(name, "^(.-)_%d+$")
		local worded = string.match(name, "^(.+)_%a+$")
		if numbered and CUES[numbered] then
			base = numbered
		elseif worded and CUES[worded] then
			base = worded
		end
	end
	baseCache[name] = base
	return base
end

-- The variations of a base that have an id. Uploading only some of them is fine.
local function variantsOf(base: string): { string }
	local list = variants[base]
	if not list then
		list = {}
		local index = 1
		while Sfx.Ids[base .. "_" .. tostring(index)] ~= nil do
			local name = base .. "_" .. tostring(index)
			if Sfx.Ids[name] ~= 0 then
				table.insert(list, name)
			end
			index += 1
		end
		variants[base] = list
	end
	return list
end

local function release(voice: Voice)
	if voice.released then
		return
	end
	voice.released = true
	local index = table.find(active, voice)
	if index then
		table.remove(active, index)
	end
	voice.holder:Destroy()
end

-- Makes room for one more voice. False when the new cue is the one that has to give way.
local function makeRoom(base: string, spec: Cue, priority: number): boolean
	local same = 0
	local oldestSame: Voice? = nil
	for _, voice in active do
		if voice.base == base then
			same += 1
			oldestSame = oldestSame or voice
		end
	end
	if same >= spec.voices and oldestSame then
		release(oldestSame)
	end
	if #active < MAX_VOICES then
		return true
	end
	local victim: Voice? = nil
	for _, voice in active do
		if not victim or voice.priority < victim.priority then
			victim = voice
		end
	end
	if victim and (victim.priority < priority or (victim.priority == priority and priority >= 4)) then
		release(victim)
		return true
	end
	return false
end

function Sfx.duck(groupName: string, to: number, seconds: number)
	if GROUP_VOLUME[groupName] == nil then
		return
	end
	local group = groupOf(groupName)
	local token = (duckToken[groupName] or 0) + 1
	duckToken[groupName] = token
	TweenService:Create(group, TweenInfo.new(0.04), { Volume = groupLevel(groupName) * math.clamp(to, 0, 1) }):Play()
	task.delay(math.max(seconds, 0.05), function()
		if duckToken[groupName] == token then
			TweenService:Create(group, TweenInfo.new(0.2), { Volume = groupLevel(groupName) }):Play()
		end
	end)
end

local function start(name: string, position: Vector3?, volume: number?, pitch: number?, looped: boolean): Voice?
	local id = Sfx.Ids[name]
	if not id or id == 0 then
		return nil
	end
	local base = baseOf(name)
	local spec = CUES[base] or DEFAULT_CUE
	if spec.group == "Music" or not enabled then
		return nil -- music goes through Sfx.music
	end
	local now = os.clock()
	local since = now - (lastPlayed[base] or -100)
	if since < spec.gap then
		return nil
	end
	local priority = spec.priority
	if position then
		local camera = workspace.CurrentCamera
		if camera then
			local distance = (camera.CFrame.Position - position).Magnitude
			if distance > spec.far then
				return nil
			elseif distance > NEAR_FIELD then
				priority -= 1
			end
		end
	end
	if not makeRoom(base, spec, priority) then
		return nil
	end
	lastPlayed[base] = now

	local speed = pitch or 1
	local streak = spec.streak
	if streak then
		local step = if since <= streak[1] then math.min((streakStep[base] or 0) + 1, streak[3]) else 0
		streakStep[base] = step
		speed *= streak[2] ^ step
	end
	if spec.spread > 0 then
		speed *= rng:NextNumber(1 - spec.spread, 1 + spec.spread)
	end

	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. tostring(id)
	sound.Volume = math.clamp(volume or spec.volume, 0, 1)
	sound.PlaybackSpeed = math.clamp(speed, 0.25, 4)
	sound.Looped = looped
	sound.SoundGroup = groupOf(spec.group)
	local holder: Instance = sound
	if position then
		local attachment = Instance.new("Attachment")
		attachment.WorldPosition = position
		attachment.Parent = workspace.Terrain
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = spec.near
		sound.RollOffMaxDistance = spec.far
		sound.Parent = attachment
		holder = attachment
	else
		sound.Parent = SoundService
	end
	local voice: Voice = { sound = sound, holder = holder, base = base, priority = priority, released = false }
	table.insert(active, voice)
	if not looped then
		sound.Ended:Connect(function()
			release(voice)
		end)
		task.delay(ONE_SHOT_LIFE, release, voice) -- also covers sounds that never load
	end
	sound:Play()

	if spec.duck then
		for _, rule in spec.duck do
			Sfx.duck(tostring(rule[1]), tonumber(rule[2]) or 1, tonumber(rule[3]) or 0.2)
		end
	end
	return voice
end

function Sfx.play(name: string, position: Vector3?, volume: number?, pitch: number?)
	if not enabled then
		return
	end
	start(name, position, volume, pitch, false)
	-- Layers fire from the trigger, not from the body, so a tail still plays when only it is uploaded.
	local spec = CUES[baseOf(name)]
	if spec and spec.layers then
		for _, layer in spec.layers do
			local layerBase = tostring(layer[1])
			if #variantsOf(layerBase) > 0 then
				task.delay(tonumber(layer[2]) or 0, Sfx.vary, layerBase, position, tonumber(layer[3]))
			end
		end
	end
end

function Sfx.vary(base: string, position: Vector3?, volume: number?, pitch: number?)
	if not enabled then
		return
	end
	local list = variantsOf(base)
	local count = #list
	if count == 0 then
		Sfx.play(base, position, volume, pitch) -- an exact name, or nothing uploaded yet
		return
	end
	local pick = list[rng:NextInteger(1, count)]
	if count > 1 and pick == lastVariant[base] then
		pick = list[(table.find(list, pick) or 1) % count + 1] -- never the same twice in a row
	end
	lastVariant[base] = pick
	Sfx.play(pick, position, volume, pitch)
end

-- A looping cue (goo_loop, a debuff loop). Call the returned function to stop it.
function Sfx.loop(name: string, position: Vector3?, volume: number?): () -> ()
	local voice = start(name, position, volume, nil, true)
	return function()
		if voice then
			release(voice)
		end
	end
end

-- The rarity sweetener that sits on top of use_<type>: nothing for Common and Rare.
function Sfx.tier(rarity: string, position: Vector3?)
	Sfx.play("tier_" .. rarity, position)
end

function Sfx.music(name: string?)
	if name == musicName and musicSound then
		return
	end
	musicName = name
	local old = musicSound
	musicSound = nil
	if old then
		local fade = TweenService:Create(old, TweenInfo.new(0.6), { Volume = 0 })
		fade:Play()
		task.delay(0.7, function()
			old:Destroy()
		end)
	end
	local id = if name then Sfx.Ids[name] else nil
	if not name or not id or id == 0 or not musicEnabled then
		return
	end
	local spec = CUES[name] or DEFAULT_CUE
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = "rbxassetid://" .. tostring(id)
	sound.Looped = true
	sound.Volume = 0
	sound.SoundGroup = groupOf("Music")
	sound.Parent = SoundService
	sound:Play()
	TweenService:Create(sound, TweenInfo.new(0.8), { Volume = spec.volume }):Play()
	musicSound = sound
end

function Sfx.setEnabled(on: boolean)
	if enabled == on then
		return
	end
	enabled = on
	if not on then
		for _, voice in table.clone(active) do
			release(voice)
		end
	end
	refreshGroups()
end

function Sfx.setMusicEnabled(on: boolean)
	if musicEnabled == on then
		return
	end
	musicEnabled = on
	refreshGroups()
	local wanted = musicName
	if on then
		musicName = nil
		Sfx.music(wanted)
	else
		Sfx.music(nil)
		musicName = wanted -- comes back when the switch is turned on again
	end
end

function Sfx.setVolume(groupName: string, volume: number)
	if GROUP_VOLUME[groupName] == nil then
		return
	end
	userVolume[groupName] = math.clamp(volume, 0, 1)
	refreshGroups()
end

-- The profile's settings table: sfx, music (booleans), sfxVolume, musicVolume (0..1), all optional.
function Sfx.applySettings(settings: any)
	if typeof(settings) ~= "table" then
		return
	end
	Sfx.setEnabled(settings.sfx ~= false)
	Sfx.setMusicEnabled(settings.music ~= false)
	if typeof(settings.sfxVolume) == "number" then
		for _, name in { "UI", "Game", "Items" } do
			Sfx.setVolume(name, settings.sfxVolume)
		end
	end
	if typeof(settings.musicVolume) == "number" then
		Sfx.setVolume("Music", settings.musicVolume)
	end
end

-- Loads every cue that has an id, most important first, a few at a time so a phone never stalls.
function Sfx.preload()
	if preloadStarted then
		return
	end
	preloadStarted = true
	task.spawn(function()
		local names: { string } = {}
		for name, id in Sfx.Ids do
			if id ~= 0 then
				table.insert(names, name)
			end
		end
		if #names == 0 then
			return
		end
		local function priorityOf(name: string): number
			return (CUES[baseOf(name)] or DEFAULT_CUE).priority
		end
		table.sort(names, function(a, b)
			local pa, pb = priorityOf(a), priorityOf(b)
			if pa ~= pb then
				return pa > pb
			end
			return a < b
		end)
		local BATCH = 6
		for first = 1, #names, BATCH do
			local batch: { Instance } = {}
			for index = first, math.min(first + BATCH - 1, #names) do
				local sound = Instance.new("Sound")
				sound.SoundId = "rbxassetid://" .. tostring(Sfx.Ids[names[index]])
				table.insert(batch, sound)
			end
			pcall(function()
				ContentProvider:PreloadAsync(batch)
			end)
			for _, sound in batch do
				sound:Destroy()
			end
			task.wait(0.1)
		end
	end)
end

for name in GROUP_VOLUME do
	groupOf(name)
end
task.defer(Sfx.preload)

return Sfx
