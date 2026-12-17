--!strict
--[[
ScreenBounties: the three daily things, side by side, all from daily.get.

Layout in the 564 x 292 content box (three columns, 8 px apart):
  x   0..180  LOGIN STREAK  the 7-day ladder (today marked in Slime) in a small scroller, and
                            today's CLAIM button under it
  x 188..366  DAILY SPIN    the full odds table, always visible, and the spin buttons under it:
                            FREE SPIN, or one spin for a ticket / for coins (never Robux)
  x 374..564  BOUNTIES      today's three bounties: text, progress bar, coins, CLAIM
  Every timer is one plain line ("New ones in 5h 12m"), refreshed now and then, never ticking.

Actions: daily.get, daily.claimLogin, daily.spin { pay = nil | "ticket" | "coins" }, daily.claimBounty { id }.
After every action, and when the UTC day turns, the screen asks daily.get again.
]]

local Ui = require(script.Parent.Ui)
local Kit = require(script.Parent.MenuKit)
local Sfx = require(script.Parent.Sfx)

local T = Ui.Theme
local Screen = {}

local openId = 0
local build: (root: Frame, wonId: string?) -> ()

local function column(root: Frame, x: number, width: number, title: string, tilt: number): Frame
	local box = Kit.frame({ Parent = root, Name = title, Position = UDim2.fromOffset(x, 0), Size = UDim2.new(0, width, 1, 0) })
	Kit.tag({ Parent = box, Text = title, Color = T.Paper, Tilt = tilt, Position = UDim2.fromOffset(2, 0) })
	return box
end

local function loginColumn(root: Frame, box: Frame, login: { [string]: any })
	local today = math.floor(Kit.num(login.ladderDay, 1))
	local streak = math.floor(Kit.num(login.streak))
	Kit.text({ Parent = box, Wrap = false, Color = T.Desk, Position = UDim2.fromOffset(2, 28), Size = UDim2.new(1, -4, 0, 18),
		Text = if streak == 1 then "Day 1 of your streak" else "Day " .. streak .. " of your streak" })
	local scroll = Kit.scroller({ Parent = box, Name = "Ladder", Position = UDim2.fromOffset(0, T.Tap), Size = UDim2.new(1, 0, 1, -104), Gap = 5 })
	local todayRow: Frame? = nil
	for index, step in Kit.tbl(login.ladder) do
		if typeof(step) == "table" then
			local day = math.floor(Kit.num(step.day, index))
			local parts = {}
			for _, text in Kit.tbl(step.text) do
				table.insert(parts, tostring(text))
			end
			local text = table.concat(parts, " + ")
			local height = Kit.textHeight(text, 110)
			local face, holder = Kit.row(scroll, math.max(30, height + 8), index, { Stroke = T.Stroke.Thin, Shadow = 2, Color = if day == today then T.Slime else T.Paper })
			Kit.head({ Parent = face, Text = if day >= 7 then "7+" else tostring(day), TextSize = T.Text.Button, XAlign = Enum.TextXAlignment.Center, Size = UDim2.new(0, 32, 1, 0) })
			Kit.text({ Parent = face, Text = text, Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -40, 1, 0) })
			if day == today then
				todayRow = holder
			end
		end
	end
	if todayRow then
		local target = todayRow
		task.defer(function()
			if scroll.Parent and target.Parent then
				scroll.CanvasPosition = Vector2.new(0, math.max(0, target.AbsolutePosition.Y - scroll.AbsolutePosition.Y - 20 * Ui.scale()) / Ui.scale())
			end
		end)
	end
	if login.ready == true then
		Kit.button({ Parent = box, Text = "CLAIM TODAY", TextSize = T.Text.Button, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.fromOffset(160, T.Tap), Tilt = -1,
			OnClick = function(button: Instance)
				Kit.call(button, "daily.claimLogin", nil, function(ok, result)
					if ok and typeof(result) == "table" then
						local parts = {}
						for _, text in Kit.tbl(result.text) do
							table.insert(parts, tostring(text))
						end
						Ui.toast("Streak reward: " .. table.concat(parts, " + ") .. "!")
					end
					build(root)
				end)
			end })
	else
		Kit.text({ Parent = box, Text = "Got it! A bigger one waits tomorrow. Miss a day? The streak waits.", Color = T.Desk, YAlign = Enum.TextYAlignment.Top,
			AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, 0), Size = UDim2.new(1, -4, 0, 52) })
	end
end

local function spinColumn(root: Frame, box: Frame, data: { [string]: any }, wonId: string?)
	local spin = Kit.tbl(data.spin)
	local width = 178
	local rows = {}
	for _, entry in Kit.tbl(spin.odds) do
		if typeof(entry) == "table" then
			table.insert(rows, { cells = { Kit.str(entry.name, "?"), Kit.percent(entry.percent) }, strong = wonId ~= nil and entry.id == wonId })
		end
	end
	local rowHeight = if #rows > 10 then 15 else 17
	Kit.table({ Parent = box, Name = "Odds", Position = UDim2.fromOffset(0, 28), Width = width, Widths = { width - 56, 56 }, RowHeight = rowHeight, Header = { "You can win", "Chance" }, Rows = rows })
	local view = Ui.profile()
	local function doSpin(button: Instance, pay: string?)
		Kit.call(button, "daily.spin", { pay = pay }, function(ok, result)
			if not ok or typeof(result) ~= "table" then
				build(root)
				return
			end
			Sfx.vary("spin_slam")
			build(root, Kit.str(result.id))
			local lines = { "The wheel landed on " .. Kit.str(result.name, "something") .. " (a " .. Kit.percent(result.percent) .. " chance)." }
			if result.duplicate == true then
				table.insert(lines, "You already had that one, so it turned into " .. Kit.str(result.text, "coins") .. ".")
			end
			Kit.confirm(root, { Title = "YOU WON " .. string.upper(Kit.str(result.text, "A PRIZE")) .. "!", Lines = lines, Width = 340 })
		end)
	end
	local buttons = Kit.frame({ Parent = box, Name = "Buttons", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -4), Size = UDim2.new(1, 0, 0, 48) })
	Kit.list(buttons, true, 6, Enum.HorizontalAlignment.Center)
	local day = math.floor(Kit.num(data.now) / 86400)
	local vipReady = Kit.num(Kit.tbl(view.store).extraDailySpins) > 0 and Kit.tbl(view.daily).vipSpin ~= day
	local note = ""
	if spin.freeReady == true or vipReady then
		Kit.button({ Parent = buttons, Text = if spin.freeReady == true then "FREE SPIN" else "VIP FREE SPIN", TextSize = T.Text.Button, Size = UDim2.fromOffset(160, T.Tap), Tilt = 1,
			OnClick = function(button: Instance)
				doSpin(button, nil)
			end })
		note = "One free spin every day."
	elseif Kit.num(spin.extraLeft) > 0 then
		local tickets = Kit.num(spin.ticketPrice, 1)
		-- Ticket spins are not offered where paid random items are restricted (the server refuses too),
		-- and a button only shows when the player can pay for it.
		local canTicket = Kit.tbl(view.store).restricted ~= true and Kit.num(view.spinTickets) >= tickets
		local canCoins = Kit.num(view.coins) >= Kit.num(spin.coinPrice)
		if canTicket then
			Kit.button({ Parent = buttons, Text = tickets .. (if tickets == 1 then " TICKET" else " TICKETS"), TextSize = T.Text.Small, Color = T.Paper, Size = UDim2.fromOffset(84, T.Tap), LayoutOrder = 1,
				OnClick = function(button: Instance)
					doSpin(button, "ticket")
				end })
		end
		if canCoins then
			Kit.button({ Parent = buttons, Text = Kit.fmt(spin.coinPrice) .. " COINS", TextSize = T.Text.Small, Color = T.Paper, Size = UDim2.fromOffset(88, T.Tap), LayoutOrder = 2,
				OnClick = function(button: Instance)
					doSpin(button, "coins")
				end })
		end
		note = if canTicket or canCoins then "Spin again with:" else "Another spin costs " .. Kit.fmt(spin.coinPrice) .. " coins."
	else
		note = "No spins left. More tomorrow!"
	end
	local tableBottom = 28 + (#rows + 1) * rowHeight
	Kit.text({ Parent = box, Text = note, Color = T.Desk, YAlign = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(2, tableBottom + 2), Size = UDim2.new(1, -4, 0, if note == "Spin again with:" or spin.freeReady == true or vipReady then 18 else 52) })
end

local function bountyColumn(root: Frame, box: Frame, data: { [string]: any }, resetText: TextLabel)
	local y = 30
	local any = false
	for index, bounty in Kit.tbl(data.bounties) do
		if typeof(bounty) == "table" and index <= 3 then
			any = true
			local _, face = Ui.sticker({ Parent = box, Name = Kit.str(bounty.id, "Bounty"), Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, -4, 0, 72), Stroke = T.Stroke.Mid, Shadow = T.Shadow.Small,
				Tilt = if index % 2 == 0 then 0.8 else -0.8 })
			local target = math.max(1, Kit.num(bounty.target, 1))
			local progress = math.clamp(Kit.num(bounty.progress), 0, target)
			Kit.fit(Kit.text({ Parent = face, Text = Kit.str(bounty.text, "?"), Wrap = false, Position = UDim2.fromOffset(6, 3), Size = UDim2.new(1, -10, 0, 18) }))
			Kit.bar({ Parent = face, Position = UDim2.fromOffset(6, 28), Size = UDim2.new(1, -96, 0, 12), Fill = progress / target })
			Kit.text({ Parent = face, Text = string.format("%s / %s   +%s coins", Kit.fmt(progress), Kit.fmt(target), Kit.fmt(bounty.coins)), Wrap = false,
				Position = UDim2.fromOffset(6, 46), Size = UDim2.new(1, -90, 0, 18) })
			if bounty.claimed == true then
				Kit.tag({ Parent = face, Text = "DONE", Color = T.Slime, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -10) })
			elseif bounty.ready == true then
				Kit.button({ Parent = face, Text = "CLAIM", TextSize = T.Text.Button, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -6, 1, -2), Size = UDim2.fromOffset(76, T.Tap),
					OnClick = function(button: Instance)
						Kit.call(button, "daily.claimBounty", { id = bounty.id }, function(ok, result)
							if ok and typeof(result) == "table" then
								Ui.toast("Bounty done: +" .. Kit.fmt(result.coins) .. " coins!")
							end
							build(root)
						end)
					end })
			end
			y += 80
		end
	end
	if not any then
		Kit.text({ Parent = box, Text = "No bounties right now. Play a round and look again!", Color = T.Desk, Position = UDim2.fromOffset(2, 40), Size = UDim2.new(1, -4, 0, 40) })
	end
	resetText.Parent = box
	resetText.AnchorPoint = Vector2.new(0, 1)
	resetText.Position = UDim2.new(0, 2, 1, 0)
	resetText.Size = UDim2.new(1, -4, 0, 18)
end

build = function(root: Frame, wonId: string?)
	openId += 1
	local mine = openId
	local first = #root:GetChildren() == 0
	for _, item in root:GetDescendants() do
		if item:IsA("TextButton") and not item:FindFirstAncestor("Confirm") then
			Kit.setEnabled(item, false) -- stale buttons stay dead until the fresh numbers arrive
		end
	end
	local status = if first then Kit.status(root, "Loading...") else nil
	Kit.fetch("daily.get", nil, function(ok, data)
		if mine ~= openId or not root.Parent then
			return
		end
		for _, child in root:GetChildren() do
			if child.Name ~= "Confirm" then -- the "you won" sticker stays up over the fresh numbers
				child:Destroy()
			end
		end
		if status then
			status:Destroy()
		end
		if not ok then
			Kit.status(root, data, function()
				build(root)
			end)
			return
		end
		loginColumn(root, column(root, 0, 180, "LOGIN STREAK", -2), Kit.tbl(data.login))
		spinColumn(root, column(root, 188, 178, "DAILY SPIN", 2), data, wonId)
		local resetText = Kit.text({ Wrap = false, Color = T.Desk })
		bountyColumn(root, column(root, 374, 190, "BOUNTIES", -2), data, resetText)
		-- "Resets in Xh Ym": plain text, refreshed every 20 seconds. When the day turns, ask again.
		local fetchedAt = os.clock()
		local toReset = Kit.num(data.secondsToReset)
		task.spawn(function()
			while mine == openId and resetText.Parent do
				local left = toReset - (os.clock() - fetchedAt)
				if left <= 0 then
					task.wait(2)
					if mine == openId and root.Parent then
						build(root)
					end
					return
				end
				resetText.Text = "New ones in " .. Kit.timeLeft(left)
				task.wait(20)
			end
		end)
	end)
end

function Screen.open(root: Frame)
	build(root)
end

function Screen.close()
	openId += 1
end

return Screen
