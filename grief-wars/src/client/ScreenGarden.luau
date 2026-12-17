--!strict
--[[
ScreenGarden: the Grief Garden. Three tabs over one garden.get answer, which is asked again
every 30 seconds while the screen is open and after every action.

MY GARDEN  y 54..102: how many plots are ripe, HARVEST ALL, NEW PLOT (with its coin price)
           y 108..292: the plots in a grid (4 per row). A growing plot shows a bar and a plain
           "Ripe in 1h 20m"; both are worked out from the server's own numbers (growSeconds and
           remaining at the moment of the answer), never from the device clock. PLANT opens the
           seed picker, which lists every seed with its grow time and its real yield chances.
TRAPS      the four garden traps: place, pick up, or buy and place; and the real chance that a
           raider gets through.
FRIENDS    visits, water, gifts, raids, the raid log and the raids on/off sign: see
           ScreenGardenFriends (kept in its own file for size).

Actions here: garden.get, garden.plant, garden.harvest, garden.harvestAll, garden.buyPlot,
garden.placeTrap, garden.removeTrap. Friendly words only; nothing in a garden is ever lost for good.
]]

local Ui = require(script.Parent.Ui)
local Kit = require(script.Parent.MenuKit)
local Sfx = require(script.Parent.Sfx)
local Friends = require(script.Parent.ScreenGardenFriends)

local T = Ui.Theme
local Screen = {}

local REFRESH_SECONDS = 30
local openId = 0
local root: Frame? = nil
local body: Frame? = nil
local tab = 1
local garden: { [string]: any }? = nil
local fetchedAt = 0
local live: { { remaining: number, grow: number, stolen: number, setFill: (number) -> (), label: TextLabel } } = {}
local refresh: () -> ()

local function growText(seconds: number): string
	return if seconds < 60 then "1m" else Kit.timeLeft(seconds)
end

local function yieldText(seed: { [string]: any }): string
	local yields: { any } = Kit.tbl(seed.yields)
	if #yields == 1 then
		return "Gives " .. Kit.reward(Kit.tbl(yields[1]).reward) .. "."
	end
	local parts = {}
	for _, outcome in yields do
		table.insert(parts, Kit.percent(Kit.tbl(outcome).percent) .. " " .. Kit.reward(Kit.tbl(outcome).reward))
	end
	return "Gives one of: " .. table.concat(parts, ", ") .. "."
end

local function act(button: Instance?, action: string, args: { [string]: any }?, message: ((result: { [string]: any }) -> string)?)
	Kit.call(button, action, args, function(ok, result)
		if ok and message and typeof(result) == "table" then
			Ui.toast(message(result))
		end
		refresh()
	end)
end

----------------------------------------------------------------------
-- Seed picker
----------------------------------------------------------------------
local function seedPicker(slot: number, data: { [string]: any })
	local layer = root
	local defs = Kit.shared("GardenDefs")
	if not layer or not defs then
		return
	end
	local overlay = Kit.frame({ Parent = layer, Name = "Picker", ZIndex = 40 })
	Ui.dimmer(overlay)
	local _, face = Ui.sticker({ Parent = overlay, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(520, 280) })
	-- Esc / gamepad B close the picker before the screen.
	overlay.Destroying:Connect(Kit.onBack(function()
		overlay:Destroy()
	end))
	Kit.head({ Parent = face, Text = "WHAT GOES IN PLOT " .. slot .. "?", TextSize = T.Text.Title, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -140, 0, 26) })
	Kit.button({ Parent = face, Text = "CANCEL", Color = T.Paper, Free = true, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4), Size = UDim2.fromOffset(110, T.Tap), Tilt = 2,
		OnClick = function()
			overlay:Destroy()
		end })
	local scroll = Kit.scroller({ Parent = face, Name = "Seeds", Position = UDim2.fromOffset(8, 56), Size = UDim2.new(1, -16, 1, -62), Gap = 6 })
	local bag = Kit.tbl(data.seeds)
	local order = 0
	for _, seed in Kit.tbl(defs.Seeds) do
		local have = math.floor(Kit.num(bag[seed.id]))
		if typeof(seed) == "table" and (have > 0 or seed.shopOnly ~= true) then
			order += 1
			local info = "Grows in " .. growText(Kit.num(seed.growSeconds)) .. ". " .. yieldText(seed)
			local height = Kit.textHeight(info, 330)
			local row = Kit.row(scroll, math.max(58, height + 32), order)
			Kit.head({ Parent = row, Text = Kit.str(seed.name, "Seed"), Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(330, 22) })
			Kit.text({ Parent = row, Text = info, Color = T.Desk, YAlign = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(8, 26), Size = UDim2.fromOffset(330, height) })
			Kit.button({ Parent = row, Text = if have > 0 then "PLANT (" .. have .. " in bag)" else "PLANT: " .. Kit.fmt(seed.price) .. " coins", TextSize = T.Text.Small,
				Color = if have > 0 then T.Slime else T.Paper, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(140, T.Tap),
				OnClick = function(button: Instance)
					Kit.call(button, "garden.plant", { plot = slot, seed = seed.id }, function(ok)
						if ok then
							Ui.toast(Kit.str(seed.name, "Seed") .. " is in the ground!")
							overlay:Destroy()
						end
						refresh()
					end)
				end })
		end
	end
end

----------------------------------------------------------------------
-- Tab 1: my garden
----------------------------------------------------------------------
local function plotsTab(frame: Frame, data: { [string]: any })
	table.clear(live)
	local ripe = math.floor(Kit.num(data.ripe))
	local count, most = math.floor(Kit.num(data.plotCount)), math.floor(Kit.num(data.maxPlots))
	Kit.text({ Parent = frame, Position = UDim2.fromOffset(4, 0), Size = UDim2.fromOffset(250, T.Tap),
		Text = string.format("%s  You have %d of %d plots.", if ripe == 0 then "Nothing ripe yet." elseif ripe == 1 then "1 plant is ripe!" else ripe .. " plants are ripe!", count, most) })
	if ripe > 0 then
		Kit.button({ Parent = frame, Text = "HARVEST ALL", TextSize = T.Text.Button, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0), Size = UDim2.fromOffset(130, T.Tap), Tilt = -1,
			OnClick = function(button: Instance)
				act(button, "garden.harvestAll", nil, function(result)
					local parts = {}
					for i, entry in Kit.tbl(result.harvested) do
						if i <= 3 then
							table.insert(parts, Kit.str(Kit.tbl(entry).text))
						end
					end
					return "Harvested: " .. table.concat(parts, ", ") .. (if #Kit.tbl(result.harvested) > 3 then " and more!" else "!")
				end)
			end })
	end
	local plotPrice = data.nextPlotPrice
	if typeof(plotPrice) == "number" then
		Kit.button({ Parent = frame, Text = "NEW PLOT: " .. Kit.fmt(plotPrice), TextSize = T.Text.Small, Color = T.Paper, AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, if ripe > 0 then -142 else -4, 0, 0), Size = UDim2.fromOffset(150, T.Tap), Tilt = 1,
			OnClick = function()
				Kit.confirm(root or frame, { Title = "Dig a new plot for " .. Kit.fmt(plotPrice) .. " coins?", Lines = { "One more place to grow things, forever." }, Yes = "DIG IT", No = "CANCEL",
					OnYes = function()
						act(nil, "garden.buyPlot", nil, function()
							return "New plot dug. Fresh dirt!"
						end)
					end })
			end })
	end
	local scroll = Kit.scroller({ Parent = frame, Name = "Plots", Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -54), Cell = UDim2.fromOffset(130, 86), Gap = 8 })
	for index, plot in Kit.tbl(data.plots) do
		if typeof(plot) == "table" then
			local slot = math.floor(Kit.num(plot.slot, index))
			local _, face = Ui.sticker({ Parent = scroll, Name = "Plot" .. slot, LayoutOrder = slot, Stroke = T.Stroke.Mid, Shadow = T.Shadow.Small })
			if plot.empty == true then
				Kit.head({ Parent = face, Text = "PLOT " .. slot, TextSize = T.Text.Small, Color = T.Desk, XAlign = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 18) })
				Kit.button({ Parent = face, Text = "PLANT", TextSize = T.Text.Button, Color = T.Paper, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.fromOffset(104, T.Tap),
					OnClick = function()
						seedPicker(slot, data)
					end })
			else
				Kit.head({ Parent = face, Text = Kit.str(plot.name, "Plant"), TextSize = T.Text.Small, Wrap = true, YAlign = Enum.TextYAlignment.Top, XAlign = Enum.TextXAlignment.Center,
					Position = UDim2.fromOffset(4, 3), Size = UDim2.new(1, -8, 0, 32) })
				local stolen = math.floor(Kit.num(plot.stolen) * 100 + 0.5)
				if plot.ready == true then
					Kit.button({ Parent = face, Text = "HARVEST", TextSize = T.Text.Button, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.fromOffset(110, T.Tap),
						OnClick = function(button: Instance)
							act(button, "garden.harvest", { plot = slot }, function(result)
								return "Harvested: " .. Kit.str(result.text, Kit.reward(result.reward)) .. "!"
							end)
						end })
				else
					local setFill = Kit.bar({ Parent = face, Position = UDim2.fromOffset(8, 40), Size = UDim2.new(1, -16, 0, 12) })
					local label = Kit.text({ Parent = face, Wrap = false, TextSize = T.Text.Small, XAlign = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 18) })
					table.insert(live, { remaining = Kit.num(plot.remaining), grow = math.max(1, Kit.num(plot.growSeconds, 1)), stolen = stolen, setFill = setFill, label = label })
				end
			end
		end
	end
end

-- Moves the bars and the "Ripe in ..." lines. Returns true when a plant has just become ripe.
local function tick(): boolean
	local passed = os.clock() - fetchedAt
	local ripened = false
	for _, entry in live do
		if entry.label.Parent then
			local left = entry.remaining - passed
			entry.setFill(1 - math.max(0, left) / entry.grow)
			if left <= 0 then
				entry.label.Text = "Ripe!"
				ripened = true
			else
				entry.label.Text = if entry.stolen > 0 then growText(left) .. ", " .. entry.stolen .. "% nibbled" else "Ripe in " .. growText(left)
			end
		end
	end
	return ripened
end

----------------------------------------------------------------------
-- Tab 2: traps
----------------------------------------------------------------------
local function trapsTab(frame: Frame, data: { [string]: any })
	local defs = Kit.shared("GardenDefs")
	local placed: { [string]: boolean } = {}
	local placedCount = 0
	for _, trap in Kit.tbl(data.traps) do
		placed[Kit.str(Kit.tbl(trap).id)] = true
		placedCount += 1
	end
	local slots = math.floor(Kit.num(data.trapSlots, 3))
	Kit.text({ Parent = frame, YAlign = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, 36),
		Text = string.format("A raider gets past your traps %s of the time. Traps never wear out. %d of %d spots used.", Kit.percent(data.passChance), placedCount, slots) })
	local scroll = Kit.scroller({ Parent = frame, Name = "Traps", Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -40), Gap = 6 })
	local bag = Kit.tbl(data.trapBag)
	for index, trap in Kit.tbl(defs and defs.Traps) do
		if typeof(trap) == "table" then
			local name = Kit.str(trap.name, "Trap")
			local row = Kit.row(scroll, 58, index)
			Kit.head({ Parent = row, Text = name, Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -260, 0, 22) })
			Kit.text({ Parent = row, Text = "Stops " .. Kit.percent(trap.catch) .. " of raids.", Wrap = false, Color = T.Desk, Position = UDim2.fromOffset(8, 30), Size = UDim2.new(1, -260, 0, 18) })
			local spot = { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(136, T.Tap) }
			if placed[trap.id] then
				Kit.tag({ Parent = row, Text = "ON GUARD", Color = T.Slime, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -150, 0.5, 0) })
				Kit.button({ Parent = row, Text = "PICK UP", TextSize = T.Text.Small, Color = T.Paper, AnchorPoint = spot.AnchorPoint, Position = spot.Position, Size = spot.Size,
					OnClick = function(button: Instance)
						act(button, "garden.removeTrap", { trap = trap.id }, function()
							return name .. " is back in your bag."
						end)
					end })
			elseif math.floor(Kit.num(bag[trap.id])) > 0 then
				Kit.button({ Parent = row, Text = "PUT ON GUARD", TextSize = T.Text.Small, AnchorPoint = spot.AnchorPoint, Position = spot.Position, Size = spot.Size,
					OnClick = function(button: Instance)
						act(button, "garden.placeTrap", { trap = trap.id }, function()
							return name .. " is on guard!"
						end)
					end })
			else
				Kit.button({ Parent = row, Text = "BUY: " .. Kit.fmt(trap.price) .. " coins", TextSize = T.Text.Small, Color = T.Paper, AnchorPoint = spot.AnchorPoint, Position = spot.Position, Size = spot.Size,
					OnClick = function()
						Kit.confirm(root or frame, { Title = "Buy " .. name .. " for " .. Kit.fmt(trap.price) .. " coins?", Yes = "BUY IT", No = "CANCEL",
							Lines = { "It stops " .. Kit.percent(trap.catch) .. " of raids and goes on guard right away. It never wears out." },
							OnYes = function()
								act(nil, "garden.placeTrap", { trap = trap.id }, function()
									return name .. " is on guard!"
								end)
							end })
					end })
			end
		end
	end
end

----------------------------------------------------------------------
-- Tabs, refresh, open and close
----------------------------------------------------------------------
local function draw()
	local frame, data = body, garden
	if not frame or not data then
		return
	end
	if tab == 3 then
		Friends.update(data) -- the friends tab keeps its lists; only the numbers change
		return
	end
	-- Keep the scroll position over a refresh.
	local old = frame:FindFirstChild("Plots")
	local list = old and old:FindFirstChild("List")
	local keepY = if tab == 1 and list and list:IsA("ScrollingFrame") then list.CanvasPosition.Y else 0
	Kit.clear(frame)
	if tab == 1 then
		plotsTab(frame, data)
		tick()
		local fresh = frame:FindFirstChild("Plots")
		local freshList = fresh and fresh:FindFirstChild("List")
		if keepY > 0 and freshList and freshList:IsA("ScrollingFrame") then
			task.defer(function()
				if freshList.Parent then
					freshList.CanvasPosition = Vector2.new(0, keepY)
				end
			end)
		end
	else
		trapsTab(frame, data)
	end
end

refresh = function()
	local mine = openId
	Kit.fetch("garden.get", nil, function(ok, data)
		local frame = body
		if mine ~= openId or not frame then
			return
		end
		if not ok then
			if not garden then
				Kit.clear(frame)
				Kit.status(frame, data, refresh)
			end
			return
		end
		garden, fetchedAt = data, os.clock()
		draw()
	end)
end

function Screen.open(frame: Frame)
	openId += 1
	local mine = openId
	root, garden, tab = frame, nil, 1
	local content = Kit.frame({ Parent = frame, Name = "Body", Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -54) })
	body = content
	local pick = Kit.tabs({ Parent = frame, Names = { "MY GARDEN", "TRAPS", "FRIENDS" }, Width = 140, OnPick = function(index: number)
		tab = index
		table.clear(live)
		Kit.clear(content)
		if index == 3 then
			Friends.build(content, frame, garden, refresh)
		elseif garden then
			draw()
		else
			Kit.status(content, "Opening the garden gate...")
		end
	end })
	pick(1)
	refresh()
	task.spawn(function()
		local sinceRefresh = 0
		while mine == openId and frame.Parent do
			task.wait(5)
			sinceRefresh += 5
			local ripened = mine == openId and tab == 1 and tick()
			if ripened then
				Sfx.vary("garden_grow") -- a plant just became ripe while you were looking
			end
			if mine == openId and (sinceRefresh >= REFRESH_SECONDS or ripened) and not Kit.isBusy() then
				sinceRefresh = 0
				refresh()
			end
		end
	end)
end

function Screen.close()
	openId += 1
	root, body, garden = nil, nil, nil
	table.clear(live)
	Friends.close()
end

return Screen
