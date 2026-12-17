--!strict
--[[
ScreenSettings: three switches, the private-server mode picker, and how to play.

Layout in the 564 x 292 content box:
  left  (x   0..300)  REDUCED EFFECTS, MUSIC, SOUND EFFECTS: one row each with an ON / OFF button
                      (settings.set { key, value }); under them, only for the owner of a private
                      server, the mode buttons Solo / Duos / Squads (server.info, mode.set { mode })
  right (x 312..564)  the HOW TO PLAY sticker with the promise line and four short rules

Actions: settings.set, server.info, mode.set. The switches show the Profile view's settings; the
server sends a fresh view after every change.
]]

local Players = game:GetService("Players")

local Ui = require(script.Parent.Ui)
local Kit = require(script.Parent.MenuKit)
local Sfx = require(script.Parent.Sfx)

local T = Ui.Theme
local Screen = {}

local SWITCHES = {
	{ key = "reducedEffects", name = "REDUCED EFFECTS", hint = "Less wobble, shake and flash." },
	-- MUSIC comes back here when the game has music (the saved setting "music" already exists).
	{ key = "sfx", name = "SOUND EFFECTS", hint = "Honks, bonks and boings." },
}
local MODE_ORDER = { "Solo", "Duos", "Squads" }
local RULES = {
	"2 lives. Fall off the bottom and you lose one.",
	"Use your item to grief. Every item can be beaten.",
	"Dark tiles never break. Coin tiles break fast!",
	"No lives left? Haunt them as a ghost.",
}

local openId = 0
local disconnect: (() -> ())? = nil

local function isOwner(): boolean
	local ok, owner = pcall(function()
		return game.PrivateServerOwnerId
	end)
	return ok and owner ~= 0 and owner == Players.LocalPlayer.UserId
end

function Screen.open(root: Frame)
	openId += 1
	local mine = openId
	local left = Kit.frame({ Parent = root, Name = "Switches", Size = UDim2.new(0, 300, 1, 0) })
	local setters: { [string]: (on: boolean) -> () } = {}

	for index, switch in SWITCHES do
		local _, face = Ui.sticker({ Parent = left, Name = switch.key, Position = UDim2.fromOffset(2, 2 + (index - 1) * 64), Size = UDim2.fromOffset(292, 56), Stroke = T.Stroke.Mid, Shadow = T.Shadow.Small,
			Tilt = if index % 2 == 0 then 0.8 else -0.8 })
		Kit.head({ Parent = face, Text = switch.name, Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -110, 0, 22) })
		Kit.text({ Parent = face, Text = switch.hint, Wrap = false, Color = T.Desk, Position = UDim2.fromOffset(10, 30), Size = UDim2.new(1, -110, 0, 18) })
		local value = false
		local button: TextButton
		local label: TextLabel
		local buttonFace: Frame
		button, label, buttonFace = Kit.button({ Parent = face, Text = "OFF", TextSize = T.Text.Head, Color = T.Paper, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0),
			Size = UDim2.fromOffset(84, T.Tap), OnClick = function()
				local want = not value
				Kit.call(button, "settings.set", { key = switch.key, value = want }, function(ok)
					if ok and setters[switch.key] then
						-- (The SOUND EFFECTS switch itself can be silent when switched on: the profile
						-- that un-mutes the mix arrives a moment after this answer.)
						Sfx.play(if want then "toggle_on" else "toggle_off")
						setters[switch.key](want)
					end
				end)
			end })
		setters[switch.key] = function(on: boolean)
			value = on
			label.Text = if on then "ON" else "OFF"
			buttonFace.BackgroundColor3 = if on then T.Slime else T.Paper
		end
	end
	disconnect = Ui.onProfile(function(view)
		local settings = Kit.tbl(view.settings)
		for _, switch in SWITCHES do
			if left.Parent and setters[switch.key] then
				setters[switch.key](settings[switch.key] == true)
			end
		end
	end)

	-- How to play.
	local _, how = Ui.sticker({ Parent = root, Name = "HowToPlay", Position = UDim2.fromOffset(314, 4), Size = UDim2.new(1, -320, 1, -12), Tilt = 1.5, Mark = true })
	Kit.head({ Parent = how, Text = "HOW TO PLAY", TextSize = T.Text.Small, Color = T.Desk, Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -50, 0, 18) })
	Kit.head({ Parent = how, Text = "Win by making everyone else fall.", TextSize = T.Text.Head, Wrap = true, YAlign = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(12, 28), Size = UDim2.new(1, -24, 0, 50) })
	local y = 82
	for _, rule in RULES do
		local height = Kit.textHeight(rule, 200)
		Ui.hex({ Parent = how, Px = 12, Cracked = false, Position = UDim2.fromOffset(12, y + 3) })
		Kit.text({ Parent = how, Text = rule, YAlign = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(30, y), Size = UDim2.fromOffset(204, height) })
		y += height + 6
	end

	-- Private server owner: the mode picker. Everyone else never sees it.
	Kit.fetch("server.info", nil, function(ok, info)
		if mine ~= openId or not left.Parent or not ok or info.private ~= true or not isOwner() then
			return
		end
		Kit.head({ Parent = left, Text = "YOUR SERVER'S MODE", TextSize = T.Text.Small, Color = T.Desk, Position = UDim2.fromOffset(4, 198), Size = UDim2.fromOffset(292, 18) })
		local row = Kit.frame({ Parent = left, Name = "Modes", Position = UDim2.fromOffset(2, 218), Size = UDim2.fromOffset(296, T.Tap) })
		Kit.list(row, true, 6)
		local sizes = Kit.tbl(Kit.tbl(Ui.Config.Modes).TeamSizes)
		local faces: { [string]: Frame } = {}
		local function mark(mode: any)
			for name, face in faces do
				face.BackgroundColor3 = if name == mode then T.Slime else T.Paper
			end
		end
		for order, mode in MODE_ORDER do
			if sizes[mode] ~= nil then
				local _, _, face = Kit.button({ Parent = row, Text = string.upper(mode), TextSize = T.Text.Button, Color = T.Paper, Size = UDim2.fromOffset(94, T.Tap), LayoutOrder = order,
					OnClick = function(button: Instance)
						Kit.call(button, "mode.set", { mode = mode }, function(done, now)
							if done then
								mark(if typeof(now) == "string" then now else mode)
								Ui.toast("Next round is " .. mode .. ".")
							end
						end)
					end })
				faces[mode] = face
			end
		end
		mark(info.mode)
		Kit.text({ Parent = left, Text = "Private servers give no rank or unlocks.", Wrap = false, Color = T.Desk, Position = UDim2.fromOffset(4, 270), Size = UDim2.fromOffset(292, 18) })
	end)
end

function Screen.close()
	openId += 1
	if disconnect then
		disconnect()
		disconnect = nil
	end
end

return Screen
