--!strict
--[[
The lobby menu ("Sticker Bomb", docs/UI_STYLE.md).

THE BUTTONS  Eight sticker buttons in a UIGridLayout, shown only while GW_State == "lobby" and
  the spin screen is not up. Anchored top-left under the timer row (x 8..376, y 44..144 at
  667 x 375): two rows of four, 86 x 48 with 8 / 4 px gaps, so the block ends above the
  thumbstick area even on the smallest phone. That corner is empty in the lobby: the lives and
  grief stickers only show in a round. The primary (Slime) button is the one with something
  ready (a Slime hex marks it), else ITEMS. SIT OUT is a quiet button at the bottom-centre,
  between the thumbstick and jump. Keyboard M or gamepad D-pad up puts the selection on the
  buttons; the prompt under them follows the input in use.

THE SCREENS  One at a time, over the Desk dimmer, in a centred panel of at most 584 x 352
  (it scales down on a smaller safe area; the title starts 100 px in so Roblox's own top-left
  buttons cover nothing). Close with the X (48 px, always top-right), or with Esc / Backspace /
  gamepad B through ContextActionService: that closes the top pop-up first, then the screen.
  Opens with a pop (0.25 s), closes with a shrink (0.15 s). A gamepad lands on the first button.
  The panel itself is not tilted (it holds scrolling lists and long text); its title, tabs,
  buttons and pop-up stickers are.

SCREEN INTERFACE  Every screen is a ModuleScript next to this file that returns:

	export type Screen = {
		open: (root: Frame) -> (),   -- build everything inside root (564 x 292 design pixels)
		close: () -> (),             -- stop loops and connections; Menu then empties root
	}

  Menu calls Kit.newSession() before open and after close, so a screen can drop late server
  answers with Kit.alive(session). A screen never creates its own ScreenGui.

Nothing pops up by itself: when daily things are ready on the first Profile of a session the
player gets one toast, nothing more.
]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")

local Ui = require(script.Parent.Ui)
local Kit = require(script.Parent.MenuKit)
local Sfx = require(script.Parent.Sfx)

local T = Ui.Theme
local player = Players.LocalPlayer

export type Screen = { open: (root: Frame) -> (), close: () -> () }
type Entry = { key: string, label: string, module: string, title: string, sub: string }

local ENTRIES: { Entry } = {
	{ key = "Items", label = "ITEMS", module = "ScreenItems", title = "MY ITEMS", sub = "Every item, and how to keep it." },
	{ key = "Shop", label = "SHOP", module = "ScreenShop", title = "SHOP", sub = "Spend coins here. Robux always asks twice." },
	{ key = "Capsules", label = "CAPSULES", module = "ScreenCapsules", title = "CAPSULES", sub = "Random looks. The real chances are shown." },
	{ key = "Pass", label = "PASS", module = "ScreenPass", title = "BATTLE PASS", sub = "Play rounds. Fill the bar. Grab prizes." },
	{ key = "Rank", label = "RANK", module = "ScreenRank", title = "RANK", sub = "Points from griefs and wins this season." },
	{ key = "Garden", label = "GARDEN", module = "ScreenGarden", title = "GRIEF GARDEN", sub = "Plant seeds. They grow while you are away." },
	{ key = "Bounties", label = "DAILY", module = "ScreenBounties", title = "DAILY STUFF", sub = "New prizes every day." },
	{ key = "Settings", label = "SETTINGS", module = "ScreenSettings", title = "SETTINGS", sub = "Make the game feel right for you." },
}

local BACK_ACTION, FOCUS_ACTION = "GW_MenuBack", "GW_MenuFocus"
local BUTTON_W, BUTTON_H = 86, T.Tap
local BAR_Y = 44 -- right under the timer row; two rows end at y 144, above the thumbstick area
-- Which button turns primary when its dot is on, most wanted first.
local READY_ORDER = { "Bounties", "Garden", "Pass", "Capsules", "Shop" }

----------------------------------------------------------------------
-- The lobby buttons
----------------------------------------------------------------------
local barRoot = Ui.screenGui("GW_Menu", Ui.Layers.Lobby)
barRoot.Visible = false
local bar = Kit.frame({ Parent = barRoot, Name = "Buttons", Position = UDim2.fromOffset(T.Edge, BAR_Y), Size = UDim2.fromOffset(4 * BUTTON_W + 3 * T.Gap, 2 * BUTTON_H + T.HalfGap) })
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.fromOffset(BUTTON_W, BUTTON_H)
grid.CellPadding = UDim2.fromOffset(T.Gap, T.HalfGap)
grid.FillDirectionMaxCells = 4
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = bar
local dots: { [string]: Frame } = {}
local faces: { [string]: Frame } = {}
local firstButton: TextButton? = nil

local openScreen: (entry: Entry) -> ()

for index, entry in ENTRIES do
	local column, line = (index - 1) % 4, (index - 1) // 4
	local button, _, face = Ui.button({
		Parent = bar, Name = entry.key, Text = entry.label, TextSize = T.Text.Small, Style = "secondary", LayoutOrder = index,
		Tilt = if (column + line) % 2 == 0 then -1.5 else 1.5,
		OnClick = function()
			openScreen(entry)
		end,
	})
	faces[entry.key] = face
	firstButton = firstButton or button
	dots[entry.key] = Ui.hex({ Parent = button, Name = "Ready", Px = 18, Cracked = false, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -8, 0, 4), ZIndex = 6, Visible = false })
end

-- The prompt for keyboard and gamepad: how to reach the buttons without a pointer.
local focusHint = Ui.label({ Parent = barRoot, Name = "FocusHint", TextSize = T.Text.Small, XAlign = Enum.TextXAlignment.Left,
	Position = UDim2.fromOffset(T.Edge, BAR_Y + 2 * BUTTON_H + T.HalfGap + T.Gap), Size = UDim2.fromOffset(300, 18), Visible = false })
Ui.Input.onChange(function()
	local hint = Ui.Input.hint("M: MENU", "D-PAD UP: MENU")
	focusHint.Text = hint
	focusHint.Visible = hint ~= ""
end)

-- SIT OUT: stay in the lobby (and in the menus) while the others play. Off again with one tap.
-- Quiet, bottom-centre: between the thumbstick and the jump button, out of the way.
local function sittingOut(): boolean
	return player:GetAttribute("GW_SitOut") == true
end
local sitButton, sitLabel, sitFace
sitButton, sitLabel, sitFace = Ui.button({
	Parent = barRoot, Name = "SitOut", Text = "SIT OUT", TextSize = T.Text.Small, Style = "quiet",
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -T.Edge), Size = UDim2.fromOffset(176, BUTTON_H),
	OnClick = function()
		local want = not sittingOut()
		Kit.call(sitButton, "lobby.sitOut", { on = want }, function(ok)
			if ok then
				Ui.toast(if want then "Sitting out. Take your time!" else "You are back in!")
			end
		end)
	end,
})
local function refreshSit()
	local on = sittingOut()
	sitLabel.Text = if on then "JOIN NEXT ROUND" else "SIT OUT NEXT ROUND"
	sitFace.BackgroundColor3 = if on then T.Slime else T.Paper
end
player:GetAttributeChangedSignal("GW_SitOut"):Connect(refreshSit)
refreshSit()

-- One primary button: the first one with something ready, else ITEMS.
local function refreshPrimary()
	local primary = "Items"
	for _, key in READY_ORDER do
		if dots[key] and dots[key].Visible then
			primary = key
			break
		end
	end
	for key, face in faces do
		face.BackgroundColor3 = if key == primary then T.Slime else T.Paper
	end
end

local function setDot(key: string, on: boolean)
	local dot = dots[key]
	if dot then
		dot.Visible = on
	end
end

local function refreshDots(view: { [string]: any })
	local daily, garden, store = Kit.tbl(view.dailyView), Kit.tbl(view.gardenView), Kit.tbl(view.store)
	setDot("Bounties", Kit.num(daily.ready) > 0)
	setDot("Garden", Kit.num(garden.ripe) + Kit.num(garden.revenge) > 0)
	-- Battle pass: a reached level whose reward was not taken yet.
	local pass = Kit.tbl(view.pass)
	local free, paid = Kit.tbl(pass.claimedFree), Kit.tbl(pass.claimedPaid)
	local waiting = false
	for level = 1, math.min(Kit.num(view.passLevel), 100) do
		local slot = tostring(level)
		if not (free[slot] or free[level]) or (pass.paid == true and not (paid[slot] or paid[level])) then
			waiting = true
			break
		end
	end
	setDot("Pass", waiting)
	-- A purchase that arrived as a token ("pick your item") and Mega Capsules waiting to be opened.
	local tokens = 0
	for _, count in Kit.tbl(store.tokens) do
		tokens += Kit.num(count)
	end
	setDot("Shop", tokens > 0)
	setDot("Capsules", Kit.num(store.capsules) > 0 and Kit.tbl(store.hidden).CapsuleRobux1 ~= true)
	refreshPrimary()
end

----------------------------------------------------------------------
-- The panel every screen opens in
----------------------------------------------------------------------
local screenRoot = Ui.screenGui("GW_MenuScreen", Ui.Layers.MenuScreen, true)
screenRoot.Visible = false
Ui.dimmer(screenRoot)
-- 375 design pixels tall and centred: identical on the test phone, centred on taller screens.
local layer = Kit.frame({ Parent = screenRoot, Name = "Layer", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 375) })
local PANEL = Vector2.new(584, 352)
local panel, panelFace = Ui.sticker({ Parent = layer, Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(PANEL.X, PANEL.Y) })
-- Centred with a maximum size: on a safe area smaller than the panel (a very small or very
-- narrow screen) the whole panel scales down instead of running off the edge.
local panelFit = Instance.new("UIScale")
panelFit.Name = "FitScale"
panelFit.Parent = layer
local function fitPanel()
	local room = screenRoot.AbsoluteSize / math.max(Ui.scale(), 0.1)
	if room.X > 50 and room.Y > 50 then
		panelFit.Scale = math.clamp(math.min((room.X - 16) / PANEL.X, (room.Y - 12) / PANEL.Y), 0.7, 1)
	end
end
screenRoot:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPanel)
fitPanel()
local titleLabel = Kit.head({ Parent = panelFace, Name = "Title", TextSize = T.Text.Title, Position = UDim2.fromOffset(100, 5), Size = UDim2.fromOffset(200, 26) })
local subLabel = Kit.text({ Parent = panelFace, Name = "Subtitle", Color = T.Desk, Wrap = false, Position = UDim2.fromOffset(100, 31), Size = UDim2.new(1, -170, 0, 16) })
local walletLabel = Kit.text({ Parent = panelFace, Name = "Wallet", Wrap = false, XAlign = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -62, 0, 9), Size = UDim2.fromOffset(240, 18) })
local content = Kit.frame({ Parent = panelFace, Name = "Content", Position = UDim2.fromOffset(10, 52), Size = UDim2.new(1, -20, 1, -60) })
-- The signature mark sits on the panel's bottom-left corner (the X owns the top-right one).
local mark = Ui.hex({ Parent = panel, Name = "Mark", Px = 28, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 4, 1, -2), ZIndex = 6 })
Ui.wobble(mark, 5, 3.2)

local current: Screen? = nil
local modules: { [string]: Screen } = {}

local closing = 0

local function closeScreen(instant: boolean?)
	local screen = current
	current = nil
	pcall(function()
		ContextActionService:UnbindAction(BACK_ACTION)
	end)
	if screen then
		local ok, problem = pcall(screen.close)
		if not ok then
			warn("GRIEF WARS menu: close failed:", problem)
		end
	end
	Kit.newSession()
	Ui.Input.focus(nil)
	closing += 1
	local mine = closing
	local function finish()
		if mine == closing and current == nil then
			content:ClearAllChildren()
			screenRoot.Visible = false
			Ui.Input.focus(firstButton) -- gamepad: back on the lobby buttons
		end
	end
	if instant or not screen then
		finish()
	else
		Sfx.vary("menu_close")
		Ui.shrink(panel, finish)
	end
end

local closeButton, closeLabel = Ui.button({ Parent = panelFace, Name = "Close", Text = "X", TextSize = T.Text.Title, Style = "secondary", AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(T.Tap, T.Tap), Tilt = 4, ZIndex = 8, OnClick = function()
		closeScreen()
	end })
Ui.Input.onChange(function()
	-- The close prompt for the input in use (the button itself always works by tap or click).
	-- Roblox keeps Esc for its own menu, so the key shown is Backspace (Esc stays bound in case it arrives).
	local hint = Ui.Input.hint("BKSP", "B")
	closeLabel.Text = if hint ~= "" then hint else "X"
	closeLabel.TextSize = if hint == "BKSP" then T.Text.Small else T.Text.Title
end)

local function load(entry: Entry): Screen?
	if modules[entry.module] then
		return modules[entry.module]
	end
	local module = script.Parent:FindFirstChild(entry.module)
	if module and module:IsA("ModuleScript") then
		local ok, result = pcall(require :: any, module)
		if ok and typeof(result) == "table" and typeof(result.open) == "function" and typeof(result.close) == "function" then
			modules[entry.module] = result
			return result
		end
		warn("GRIEF WARS menu: could not load", entry.module, result)
	end
	return nil
end

local function inLobby(): boolean
	return player:GetAttribute("GW_State") == "lobby"
end

openScreen = function(entry: Entry)
	if not inLobby() then
		return
	end
	if current then
		closeScreen(true)
	end
	closing += 1 -- a shrink still running must not hide the new screen
	local screen = load(entry)
	if not screen then
		Ui.toast("Not ready yet. Try again later!")
		return
	end
	Kit.newSession()
	titleLabel.Text = entry.title
	subLabel.Text = entry.sub
	content:ClearAllChildren()
	screenRoot.Visible = true
	current = screen
	local ok, problem = pcall(screen.open, content)
	if not ok then
		warn("GRIEF WARS menu: open failed:", entry.module, problem)
		Ui.toast("Oops, that broke. Try again!")
		closeScreen(true)
		return
	end
	fitPanel()
	Sfx.vary("menu_open") -- the whoosh; its pop lands as the panel settles
	Ui.pop(panel)
	-- Gamepad: land on the screen's first button (the X when it has none yet).
	Ui.Input.focus(closeButton)
	task.delay(0.3, function()
		if current == screen and Ui.Input.selected() == closeButton then
			Kit.focusFirst(content)
		end
	end)
	pcall(function()
		ContextActionService:BindActionAtPriority(BACK_ACTION, function(_name, state)
			if state == Enum.UserInputState.Begin and not Kit.back() then
				closeScreen()
			end
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.KeyCode.Escape, Enum.KeyCode.Backspace, Enum.KeyCode.ButtonB)
	end)
end

----------------------------------------------------------------------
-- When the buttons show
----------------------------------------------------------------------
local function spinIsUp(): boolean
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	local spin = playerGui and playerGui:FindFirstChild("GW_Spin")
	local root = spin and spin:FindFirstChild("Root")
	return root ~= nil and root:IsA("GuiObject") and root.Visible
end

local dailyAsked = 0
local focusBound = false

-- Keyboard M / gamepad D-pad up: jump onto the lobby buttons (or off them again).
local function bindFocus(on: boolean)
	if on == focusBound then
		return
	end
	focusBound = on
	pcall(function()
		if not on then
			ContextActionService:UnbindAction(FOCUS_ACTION)
			return
		end
		ContextActionService:BindAction(FOCUS_ACTION, function(_name, state)
			if state == Enum.UserInputState.Begin then
				local selected = Ui.Input.selected()
				local onBar = selected ~= nil and selected:IsDescendantOf(barRoot)
				pcall(function()
					game:GetService("GuiService").SelectedObject = if onBar then nil else firstButton
				end)
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.KeyCode.M, Enum.KeyCode.DPadUp)
	end)
end

local function refresh()
	-- Not over the winner banner either: it uses the same strip of the screen for a few seconds.
	local banner = player:GetAttribute("GW_Banner")
	local noBanner = typeof(banner) ~= "string" or banner == ""
	barRoot.Visible = inLobby() and not spinIsUp() and (noBanner or current ~= nil)
	bindFocus(barRoot.Visible and current == nil)
	if current then
		-- An open screen stays open through the spin. It only closes when the player is about to
		-- be placed in a round (1 s before), or is already out of the lobby.
		local ends = player:GetAttribute("GW_PhaseEnds")
		local soon = not sittingOut() and player:GetAttribute("GW_Phase") == "intermission"
			and typeof(ends) == "number" and ends > 0 and ends - Ui.serverNow() <= 1
		if soon then
			closeScreen(true)
			Ui.toast("Round starting!")
		elseif not inLobby() then
			closeScreen(true)
		end
	end
	-- The daily summary is only re-sent with a profile change: ask once when the UTC day turns.
	local resetAt = Kit.num(Kit.tbl(Ui.profile().dailyView).resetAt)
	if resetAt > 0 and resetAt ~= dailyAsked and Ui.serverNow() > resetAt + 2 then
		dailyAsked = resetAt
		task.spawn(pcall, Ui.request, "daily.get")
	end
end

player:GetAttributeChangedSignal("GW_State"):Connect(refresh)
Ui.onRemote("Spin", function()
	-- The spin never closes an open screen (a confirm or a Roblox prompt may be up): say so instead.
	if current then
		subLabel.Text = "Round starts soon! Close this to pick your item."
	else
		barRoot.Visible = false
	end
end)
task.spawn(function()
	while true do
		refresh()
		task.wait(0.25)
	end
end)

-- First round ever: three short hints, once, as toasts (they wait while the spin cards are up).
local hinted = false
local function starterHints()
	if hinted or Ui.profile().tutorialDone ~= false then
		return
	end
	if player:GetAttribute("GW_State") == "alive" then
		hinted = true
		Ui.toast("Win by making everyone else fall!")
		Ui.toast(if Ui.Input.kind() == "keys" then "Press Q to use your item." elseif Ui.Input.kind() == "pad" then "Press X to use your item." else "Tap the big button to use your item.")
		Ui.toast("You have 2 lives. Then you are a ghost!")
	end
end
player:GetAttributeChangedSignal("GW_State"):Connect(starterHints)

local greeted = false
local knownRank, knownPassLevel = 0, 0
Ui.onProfile(function(view)
	refreshDots(view)
	-- Rank or pass level went up since the last profile: the fanfare and one line (never a pop-up).
	local rank = Kit.tbl(view.rank)
	local rankIndex, passLevel = Kit.num(rank.index), Kit.num(view.passLevel)
	if greeted and rankIndex > knownRank and knownRank > 0 then
		Sfx.play("rank_up")
		Ui.toast("Rank up! You are " .. Kit.str(rank.name, "a new rank") .. " now.")
	elseif greeted and passLevel > knownPassLevel then
		Sfx.play("rank_up")
		Ui.toast("Pass level " .. tostring(passLevel) .. "! A prize is waiting in PASS.")
	end
	knownRank, knownPassLevel = rankIndex, passLevel
	walletLabel.Text = string.format("Coins %s   Shards %s   Tickets %s", Kit.fmt(view.coins), Kit.fmt(Kit.tbl(view.shards).any), Kit.fmt(view.spinTickets))
	if not greeted then
		greeted = true
		-- Not for a brand-new player (the starter round comes first), and never over the spin cards.
		if Kit.num(Kit.tbl(view.dailyView).ready) > 0 and view.tutorialDone == true then
			task.delay(4, function()
				Ui.toast("Daily prizes are ready! Open DAILY.")
			end)
		end
	end
end)
