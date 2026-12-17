--!strict
-- Sfx: every sound the client plays, by cue name.
--
-- ALL ids are 0 on purpose: no audio is uploaded yet. Drop a Roblox sound asset id next to a
-- name and that cue starts playing; nothing else has to change. A cue with id 0 is silent.
--
-- Each event has 3-5 variations ("grief_hit_1".."grief_hit_4"). Call Sfx.vary("grief_hit") to
-- play a random one (never the same twice in a row) with a small random pitch.
-- Layers per event follow the sound brief: anticipation (windup_*), transient (*_hit_*, *_snap_*),
-- body (use_*, *_voice_*), tail (*_tail_*). The sub layer is left out: phone speakers drop it.
--
--   Sfx.play(name, position?, volume?)   one exact cue; 3D when a position is given
--   Sfx.vary(base, position?, volume?)   a random variation of base_1..base_n
--   Sfx.setEnabled(on)                   driven by the profile setting "sfx" (Ui does this)

local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local Sfx = {}

Sfx.Ids = {
	-- UI (one soft family: sticker peel and paper tap)
	ui_tap_1 = 0, ui_tap_2 = 0, ui_tap_3 = 0,
	ui_deny_1 = 0, ui_deny_2 = 0, ui_deny_3 = 0,
	ui_pop_1 = 0, ui_pop_2 = 0, ui_pop_3 = 0,
	toast_1 = 0, toast_2 = 0, toast_3 = 0,
	item_ready_1 = 0, item_ready_2 = 0, item_ready_3 = 0,
	-- Spin: one cue per beat of the opening sequence
	spin_wobble_1 = 0, spin_wobble_2 = 0, spin_wobble_3 = 0, -- anticipation, rising
	spin_squash_1 = 0, spin_squash_2 = 0, spin_squash_3 = 0,
	spin_stretch_1 = 0, spin_stretch_2 = 0, spin_stretch_3 = 0,
	spin_slam_1 = 0, spin_slam_2 = 0, spin_slam_3 = 0, spin_slam_4 = 0, -- transient
	spin_ring_1 = 0, spin_ring_2 = 0, spin_ring_3 = 0,
	spin_sparkle_1 = 0, spin_sparkle_2 = 0, spin_sparkle_3 = 0, -- tail
	-- one stinger per rarity so a Mythic is recognised with eyes closed
	spin_sting_Common = 0, spin_sting_Rare = 0, spin_sting_Epic = 0,
	spin_sting_Legendary = 0, spin_sting_Mythic = 0, spin_sting_Divine = 0,
	card_pick_1 = 0, card_pick_2 = 0, card_pick_3 = 0,
	reroll_1 = 0, reroll_2 = 0, reroll_3 = 0,
	-- Items
	windup_1 = 0, windup_2 = 0, windup_3 = 0, -- anticipation for delayed items
	use_knockback_1 = 0, use_knockback_2 = 0, use_knockback_3 = 0, use_knockback_4 = 0,
	use_tiles_1 = 0, use_tiles_2 = 0, use_tiles_3 = 0, use_tiles_4 = 0,
	use_trap_1 = 0, use_trap_2 = 0, use_trap_3 = 0, use_trap_4 = 0,
	use_debuff_1 = 0, use_debuff_2 = 0, use_debuff_3 = 0, use_debuff_4 = 0,
	proj_fly_1 = 0, proj_fly_2 = 0, proj_fly_3 = 0,
	proj_hit_1 = 0, proj_hit_2 = 0, proj_hit_3 = 0, proj_hit_4 = 0,
	warn_tick_1 = 0, warn_tick_2 = 0, warn_tick_3 = 0, -- telegraph: loudest cue in the mix
	warn_boom_1 = 0, warn_boom_2 = 0, warn_boom_3 = 0, warn_boom_4 = 0,
	trap_snap_1 = 0, trap_snap_2 = 0, trap_snap_3 = 0, trap_snap_4 = 0,
	swap_1 = 0, swap_2 = 0, swap_3 = 0,
	coin_1 = 0, coin_2 = 0, coin_3 = 0, coin_4 = 0, coin_5 = 0,
	tile_wobble_1 = 0, tile_wobble_2 = 0, tile_wobble_3 = 0,
	-- Griefs
	grief_hit_1 = 0, grief_hit_2 = 0, grief_hit_3 = 0, grief_hit_4 = 0, -- transient
	grief_voice_1 = 0, grief_voice_2 = 0, grief_voice_3 = 0, grief_voice_4 = 0, grief_voice_5 = 0, -- the meme sound
	grief_tail_1 = 0, grief_tail_2 = 0, grief_tail_3 = 0,
	you_griefed_1 = 0, you_griefed_2 = 0, you_griefed_3 = 0, you_griefed_4 = 0,
	multi_1 = 0, multi_2 = 0, multi_3 = 0,
	you_fell_1 = 0, you_fell_2 = 0, you_fell_3 = 0, you_fell_4 = 0,
	-- Ghost, debuffs, round
	ghost_push_1 = 0, ghost_push_2 = 0, ghost_push_3 = 0,
	ghost_shake_1 = 0, ghost_shake_2 = 0, ghost_shake_3 = 0,
	debuff_on_1 = 0, debuff_on_2 = 0, debuff_on_3 = 0,
	blind_1 = 0, blind_2 = 0, blind_3 = 0,
	round_win_1 = 0, round_win_2 = 0, round_win_3 = 0,
	round_end_1 = 0, round_end_2 = 0, round_end_3 = 0,
} :: { [string]: number }

local MAX_VOICES = 10 -- 25 players using items at once must not turn into noise
local enabled = true
local voices = 0
local variantCount: { [string]: number } = {}
local lastVariant: { [string]: number } = {}
local rng = Random.new()

function Sfx.setEnabled(on: boolean)
	enabled = on
end

function Sfx.play(name: string, position: Vector3?, volume: number?)
	local id = Sfx.Ids[name]
	if not enabled or not id or id == 0 or voices >= MAX_VOICES then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. tostring(id)
	sound.Volume = volume or 0.6
	sound.PlaybackSpeed = rng:NextNumber(0.95, 1.05)
	local holder: Instance = sound
	if position then
		local attachment = Instance.new("Attachment")
		attachment.WorldPosition = position
		attachment.Parent = workspace.Terrain
		sound.RollOffMaxDistance = 120
		sound.RollOffMinDistance = 12
		sound.Parent = attachment
		holder = attachment
	else
		sound.Parent = SoundService
	end
	voices += 1
	local finished = false
	local function done()
		if not finished then
			finished = true
			voices -= 1
			holder:Destroy()
		end
	end
	sound.Ended:Connect(done)
	task.delay(8, done) -- also covers sounds that never load
	Debris:AddItem(holder, 10)
	sound:Play()
end

function Sfx.vary(base: string, position: Vector3?, volume: number?)
	local count = variantCount[base]
	if not count then
		count = 0
		while Sfx.Ids[base .. "_" .. tostring(count + 1)] ~= nil do
			count += 1
		end
		variantCount[base] = count
	end
	if count == 0 then
		Sfx.play(base, position, volume)
		return
	end
	local pick = rng:NextInteger(1, count)
	if count > 1 and pick == lastVariant[base] then
		pick = pick % count + 1
	end
	lastVariant[base] = pick
	Sfx.play(base .. "_" .. tostring(pick), position, volume)
end

return Sfx
