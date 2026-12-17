--!strict
--[[
The lobby menu ("Sticker Bomb", docs/UI_STYLE.md).

THE BUTTONS  Eight sticker buttons, shown only while GW_State == "lobby" and the spin screen is
  not up. Layout at 667 x 375: two rows of four in the top-left (x 8..378, y 42..146), which is
  empty in the lobby: the lives and grief stickers only show in a round, the timer keeps the
  top-centre, the kill feed the top-right, and the thumbstick quarter starts lower down.
  A small Slime hex on a button means "something is ready" (from the Profile view).

THE SCREENS  One at a time, over the Desk dimmer, in a fixed 584 x 352 panel (48 px side margins
  for notches; the title starts 100 px in so Roblox's own top-left buttons cover nothing).
  Close with the X (48 px), or with Esc / Backspace / gamepad B through ContextActionService.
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

local T = Ui.Theme
local player = Players.LocalPlayer

export type Screen = { open: (root: Frame) -> (), close: () -> () }
type Entry = { key: string, label: string, module: string, title: string, sub: string }

local ENTRIES: { Entry } = {
	{ key = "Items", label = "ITEMS", module = "ScreenItems", title = "MY ITEMS", sub = "Everything you can roll, and how to keep it." },
	{ key = "Shop", label = "SHOP", module = "ScreenShop", title = "SHOP", sub = "Spend coins here. Robux always asks you twice." },
	{ key = "Capsules", label = "CAPSULES", module = "ScreenCapsules", title = "CAPSULES", sub = "Random cosmetics. The real chances are always on show." },
	{ key = "Pass", label = "PASS", module = "ScreenPass", title = "BATTLE PASS", sub = "Play rounds, fill the bar, grab the goodies." },
	{ key = "Rank", label = "RANK", module = "ScreenRank", title = "RANK", sub = "Points from griefs and wins this season." },
	{ key = "Garden", label = "GARDEN", module = "ScreenGarden", title = "GRIEF GARDEN", sub = "Plant silly seeds. They grow while you are away." },
	{ key = "Bounties", label = "BOUNTIES", module = "ScreenBounties", title = "DAILY STUFF", sub = "Fresh goodies every day." },
	{ key = "Settings", label = "SETTINGS", module = "ScreenSettings", title = "SETTINGS", sub = "Make the game feel right for you." },
}

local BACK_ACTION = "GW_MenuBack"
local BUTTON_W, BUTTON_H, GAP = 88, 48, 6

----------------------------------------------------------------------
-- The lobby buttons
----------------------------------------------------------------------
local barRoot = Ui.screenGui("GW_Menu", 20)
barRoot.Visible = false
local bar = Kit.frame({ Parent = barRoot, Name = "Buttons", Position = UDim2.fromOffset(8, 42), Size = UDim2.fromOffset(4 * BUTTON_W + 3 * GAP, 3 * BUTTON_H + 16) })
local dots: { [string]: Frame } = {}

local openScreen: (entry: Entry) -> ()

for index, entry in ENTRIES do
	local column, line = (index - 1) % 4, (index - 1) // 4
	local button = Ui.button({
		Parent = bar, Name = entry.key, Text = entry.label, TextSize = 14, Color = if index == 1 then T.Slime else T.Paper,
		Position = UDim2.fromOffset(column * (BUTTON_W + GAP), line * (BUTTON_H + 8)), Size = UDim2.fromOffset(BUTTON_W, BUTTON_H),
		Tilt = if (column + line) % 2 == 0 then -2 else 2,
		OnClick = function()
			openScreen(entry)
		end,
	})
	dots[entry.key] = Ui.hex({ Parent = button, Name = "Ready", Px = 18, Cracked = false, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -8, 0, 4), ZIndex = 6, Visible = false })
end

-- SIT OUT: stay in the lobby (and in the menus) while the others play. Off again with one tap.
local function sittingOut(): boolean
	return player:GetAttribute("GW_SitOut") == true
end
local sitButton, sitLabel
sitButton, sitLabel = Ui.button({
	Parent = bar, Name = "SitOut", Text = "SIT OUT: OFF", TextSize = 14, Color = T.Paper,
	Position = UDim2.fromOffset(0, 2 * (BUTTON_H + 8)), Size = UDim2.fromOffset(2 * BUTTON_W + GAP, BUTTON_H), Tilt = -1,
	OnClick = function()
		local want = not sittingOut()
		Kit.call(sitButton, "lobby.sitOut", { on = want }, function(ok)
			if ok then
				Ui.toast(if want then "Sitting out. Take your time in the menus!" else "Back in! You join the next round.")
			end
		end)
	end,
})
local function refreshSit()
	sitLabel.Text = if sittingOut() then "SIT OUT: ON" else "SIT OUT: OFF"
end
player:GetAttributeChangedSignal("GW_SitOut"):Connect(refreshSit)
refreshSit()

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
end

----------------------------------------------------------------------
-- The panel every screen opens in
----------------------------------------------------------------------
local screenRoot = Ui.screenGui("GW_MenuScreen", 45, true)
screenRoot.Visible = false
Ui.dimmer(screenRoot)
-- 375 design pixels tall and centred: identical on the test phone, centred on taller screens.
local layer = Kit.frame({ Parent = screenRoot, Name = "Layer", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 375) })
local panel, panelFace = Ui.sticker({ Parent = layer, Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(584, 352) })
local titleLabel = Kit.head({ Parent = panelFace, Name = "Title", TextSize = 22, Position = UDim2.fromOffset(100, 5), Size = UDim2.fromOffset(200, 26) })
local subLabel = Kit.text({ Parent = panelFace, Name = "Subtitle", Color = T.Desk, Wrap = false, Position = UDim2.fromOffset(100, 31), Size = UDim2.new(1, -170, 0, 16) })
local walletLabel = Kit.text({ Parent = panelFace, Name = "Wallet", Wrap = false, XAlign = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -62, 0, 9), Size = UDim2.fromOffset(240, 18) })
local content = Kit.frame({ Parent = panelFace, Name = "Content", Position = UDim2.fromOffset(10, 52), Size = UDim2.new(1, -20, 1, -60) })
-- The signature mark sits on the panel's bottom-left corner (the X owns the top-right one).
local mark = Ui.hex({ Parent = panel, Name = "Mark", Px = 28, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 4, 1, -2), ZIndex = 6 })
Ui.wobble(mark, 5, 3.2)

local current: Screen? = nil
local modules: { [string]: Screen } = {}

local function closeScreen()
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
	content:ClearAllChildren()
	screenRoot.Visible = false
end

Ui.button({ Parent = panelFace, Name = "Close", Text = "X", TextSize = 22, Color = T.Paper, AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -5, 0, 2), Size = UDim2.fromOffset(48, 48), Tilt = 4, ZIndex = 8, OnClick = closeScreen })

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
		closeScreen()
	end
	local screen = load(entry)
	if not screen then
		Ui.toast("That screen is still being built. Try again later!")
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
		Ui.toast("That screen tripped over itself. Try again!")
		closeScreen()
		return
	end
	Ui.pop(panel)
	pcall(function()
		ContextActionService:BindActionAtPriority(BACK_ACTION, function(_name, state)
			if state == Enum.UserInputState.Begin then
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

local function refresh()
	-- Not over the winner banner either: it uses the same strip of the screen for a few seconds.
	local banner = player:GetAttribute("GW_Banner")
	local noBanner = typeof(banner) ~= "string" or banner == ""
	barRoot.Visible = inLobby() and not spinIsUp() and (noBanner or current ~= nil)
	if current then
		-- An open screen stays open through the spin. It only closes when the player is about to
		-- be placed in a round (1 s before), or is already out of the lobby.
		local ends = player:GetAttribute("GW_PhaseEnds")
		local soon = not sittingOut() and player:GetAttribute("GW_Phase") == "intermission"
			and typeof(ends) == "number" and ends > 0 and ends - Ui.serverNow() <= 1
		if soon then
			closeScreen()
			Ui.toast("Round starting!")
		elseif not inLobby() then
			closeScreen()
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
		subLabel.Text = "A round starts soon. Close this to pick your item, or SIT OUT."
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
		Ui.toast("Tap the big button to use your item.")
		Ui.toast("You have 2 lives. After that you haunt the others as a ghost!")
	end
end
player:GetAttributeChangedSignal("GW_State"):Connect(starterHints)

local greeted = false
Ui.onProfile(function(view)
	refreshDots(view)
	walletLabel.Text = string.format("Coins %s   Shards %s   Tickets %s", Kit.fmt(view.coins), Kit.fmt(Kit.tbl(view.shards).any), Kit.fmt(view.spinTickets))
	if not greeted then
		greeted = true
		-- Not for a brand-new player (the starter round comes first), and never over the spin cards.
		if Kit.num(Kit.tbl(view.dailyView).ready) > 0 and view.tutorialDone == true then
			task.delay(4, function()
				Ui.toast("Your daily goodies are ready. Tap BOUNTIES in the lobby whenever you like!")
			end)
		end
	end
end)
