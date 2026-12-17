--!strict
--[[
ScreenGardenFriends: the FRIENDS tab of the garden screen (ScreenGarden owns the tab bar).

Layout in the 564 x 238 tab body:
  y   0.. 48  the raids sign (RAIDS: ON / OFF, each way through a confirm sticker that says what
              it means) and today's waters and raids left
  y  54..238  left  (x   0..330): the visit list: everyone here plus online friends, with
                                   WATER, GIFT (a fixed list, no typed text) and RAID
              right (x 338..564): the raid log, newest first, with REVENGE where one is waiting
  A raid always shows garden.raidPreview first, as a confirm sticker with the REAL odds: the
  chance to get past, every trap and its catch chance, and the most that can be taken. Raids
  are free and can never be bought, sped up or improved.

Actions: garden.visitList, garden.water, garden.gift, garden.raidPreview, garden.raid,
garden.revenge, garden.setRaids. The six visit actions wait on DataStores and the server wants
1.5 s between them, so they go one at a time with a small pause (visitCall).

	Friends.build(body, layer, gardenData?, refreshGarden)   Friends.update(gardenData)   Friends.close()
]]

local Ui = require(script.Parent.Ui)
local Kit = require(script.Parent.MenuKit)

local T = Ui.Theme
local Friends = {}

local VISIT_GAP = 1.7
local buildId = 0
local lastVisit = 0
local layer: Instance? = nil
local garden: { [string]: any } = {}
local refreshGarden: (() -> ())? = nil
local topBox: Frame? = nil
local logScroll: ScrollingFrame? = nil
local listScroll: ScrollingFrame? = nil
local players: { any }? = nil
local friendIds: { number }? = nil -- online friends as this phone knows them; the server checks each one

-- The server may not be able to read a player's online friends, so the phone sends the ids.
local function fetchFriendIds()
	local ids: { number } = {}
	local ok, list = pcall(function()
		return game:GetService("Players").LocalPlayer:GetFriendsOnline(50)
	end)
	if ok and typeof(list) == "table" then
		for _, friend in list do
			local id = typeof(friend) == "table" and friend.VisitorId
			if typeof(id) == "number" and #ids < 50 then
				table.insert(ids, id)
			end
		end
	end
	friendIds = ids
end
local drawTop: () -> ()
local drawLog: () -> ()
local drawList: () -> ()

local function visitCall(button: Instance?, action: string, args: { [string]: any }?, done: (ok: boolean, data: any) -> ()): boolean
	local wait = math.max(0, VISIT_GAP - (os.clock() - lastVisit))
	return Kit.call(button, action, args, function(ok, data)
		lastVisit = os.clock()
		done(ok, data)
	end, wait)
end

local function again()
	if refreshGarden then
		refreshGarden()
	end
end

local function ago(seconds: number): string
	return if seconds < 90 then "just now" else Kit.timeLeft(seconds) .. " ago"
end

----------------------------------------------------------------------
-- Raids: preview with the real odds, then the raid
----------------------------------------------------------------------
local function raidFlow(button: Instance, userId: number, revengeIndex: number?)
	local where: Instance? = layer
	if not where then
		return
	end
	visitCall(button, "garden.raidPreview", { userId = userId }, function(ok, preview)
		if not ok or typeof(preview) ~= "table" then
			return
		end
		local name = Kit.str(preview.name, "this player")
		local traps: { any } = Kit.tbl(preview.traps)
		local lines = { "Chance to tiptoe past everything: " .. Kit.percent(preview.passChance) .. "." }
		if #traps == 0 then
			table.insert(lines, "No traps on guard.")
		end
		local blocked = preview.alreadyToday == true and not revengeIndex
		local function addTraps(face: Frame, y: number, inner: number): number
			if #traps == 0 then
				return y
			end
			local rows = {}
			for _, trap in traps do
				table.insert(rows, { cells = { Kit.str(Kit.tbl(trap).name, "Trap"), "catches " .. Kit.percent(Kit.tbl(trap).catch) } })
			end
			local odds = Kit.table({ Parent = face, Position = UDim2.fromOffset(16, y), Width = inner, Widths = { inner - 120, 120 }, Rows = rows })
			local note = "The most you can nibble: " .. Kit.fmt(preview.maxLoot) .. " coins. Raids are free. If a trap gets you, you take nothing."
			local height = Kit.textHeight(note, inner)
			Kit.text({ Parent = face, Text = note, YAlign = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(16, y + odds.Size.Y.Offset + 4), Size = UDim2.fromOffset(inner, height) })
			return y + odds.Size.Y.Offset + 4 + height
		end
		if #traps == 0 then
			table.insert(lines, "The most you can nibble: " .. Kit.fmt(preview.maxLoot) .. " coins. Raids are free.")
		end
		if blocked then
			table.insert(lines, "You already visited this garden today. Come back tomorrow!")
			Kit.confirm(where, { Title = name .. "'s garden", Lines = lines, Build = addTraps, Width = 400 })
			return
		end
		Kit.confirm(where, {
			Title = if revengeIndex then "Revenge visit to " .. name .. "'s garden?" else "Tiptoe into " .. name .. "'s garden?",
			Lines = lines, Build = addTraps, Width = 400, Yes = "SNEAK IN", No = "STAY HOME",
			OnYes = function()
				local action = if revengeIndex then "garden.revenge" else "garden.raid"
				local args = if revengeIndex then { index = revengeIndex } else { userId = userId }
				visitCall(nil, action, args, function(done, result)
					if done and typeof(result) == "table" and layer then
						Kit.confirm(layer, { Title = if result.caught == true then "BUSTED!" else "YOINK!", Lines = { Kit.str(result.text, "Done!") }, Width = 360 })
					end
					again()
				end)
			end,
		})
	end)
end

local function giftFlow(userId: number, name: string)
	local where: Instance? = layer
	local defs = Kit.shared("GardenDefs")
	if not where or not defs then
		return
	end
	Kit.confirm(where, { Title = "Send " .. name .. " a gift", Lines = { "Gifts are free. One per friend each day." }, Yes = "CANCEL", YesColor = T.Paper, Width = 420,
		Build = function(face: Frame, y: number, inner: number, close: () -> ()): number
			local half = (inner - 8) / 2
			local count = 0
			for _, gift in Kit.tbl(defs.Gifts) do
				local giftName = Kit.str(Kit.tbl(gift).name, "Gift")
				local column, line = count % 2, count // 2
				count += 1
				Kit.button({ Parent = face, Text = giftName, TextSize = T.Text.Small, Position = UDim2.fromOffset(16 + column * (half + 8), y + line * 54), Size = UDim2.fromOffset(half, 48),
					OnClick = function()
						close()
						visitCall(nil, "garden.gift", { userId = userId, gift = gift.id }, function(ok)
							if ok then
								Ui.toast(giftName .. " is on its way to " .. name .. "!")
							end
						end)
					end })
			end
			return y + math.ceil(count / 2) * 54
		end })
end

----------------------------------------------------------------------
-- The three parts
----------------------------------------------------------------------
drawTop = function()
	local box = topBox
	if not box then
		return
	end
	Kit.clear(box)
	local on = garden.raidsOn ~= false
	Kit.button({ Parent = box, Text = if on then "RAIDS: ON" else "RAIDS: OFF", TextSize = T.Text.Button, Color = if on then T.Slime else T.Paper, Size = UDim2.fromOffset(140, T.Tap), Tilt = -1,
		OnClick = function()
			local where: Instance = layer or box
			local lines = if on
				then { "A No Raids sign goes up: nobody can raid your garden, and you cannot raid either.", "Taking the sign down later means waiting 24 hours before you can raid again." }
				else { "Others can nibble your coin crops again, but never more than 20% in a day, and your traps still work.", "You can raid again after 24 hours." }
			Kit.confirm(where, { Title = if on then "Switch raids off?" else "Switch raids back on?", Lines = lines, Yes = if on then "PUT SIGN UP" else "TAKE SIGN DOWN", No = "CANCEL",
				OnYes = function()
					Kit.call(nil, "garden.setRaids", { on = not on }, function(ok)
						if ok then
							Ui.toast(if on then "The No Raids sign is up. Peace and quiet!" else "The sign is down. You can raid again in 24 hours.")
						end
						again()
					end)
				end })
		end })
	local text = if garden.visitsOpen == false then "The garden gate is stuck right now. Visits come back when saving does."
		else string.format("Today you can still water %d times and raid %d times.", Kit.num(garden.watersLeft), Kit.num(garden.raidsLeft))
	Kit.text({ Parent = box, Text = text, Position = UDim2.fromOffset(152, 0), Size = UDim2.new(1, -156, 1, 0) })
end

drawLog = function()
	local scroll = logScroll
	if not scroll then
		return
	end
	Kit.clear(scroll)
	local now = Kit.num(garden.now)
	local shown = 0
	for order, entry in Kit.tbl(garden.raidLog) do
		if typeof(entry) == "table" then
			shown += 1
			local name = Kit.str(entry.name, "Someone")
			local text = if entry.caught == true then name .. " got caught by your traps. Nothing taken!" else name .. " nibbled " .. Kit.fmt(entry.loot) .. " coins."
			text ..= " (" .. ago(now - Kit.num(entry.at)) .. ")"
			local height = Kit.textHeight(text, 190)
			local revenge = entry.canRevenge == true and typeof(entry.userId) == "number" and typeof(entry.index) == "number"
			local face = Kit.row(scroll, height + 10 + (if revenge then 52 else 0), order, { Stroke = T.Stroke.Thin, Shadow = 2 })
			Kit.text({ Parent = face, Text = text, YAlign = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(190, height) })
			if revenge then
				Kit.button({ Parent = face, Text = "REVENGE", TextSize = T.Text.Button, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.fromOffset(130, T.Tap),
					OnClick = function(button: Instance)
						raidFlow(button, entry.userId, entry.index)
					end })
			end
		end
	end
	if shown == 0 then
		Kit.text({ Parent = scroll, Text = "Nobody has raided you. Your garden is a peaceful place.", Color = T.Desk, Size = UDim2.new(1, -4, 0, 52) })
	end
end

drawList = function()
	local scroll = listScroll
	if not scroll then
		return
	end
	Kit.clear(scroll)
	local list = players
	if not list then
		return
	end
	local canRaid = garden.raidsOn ~= false and Kit.num(garden.raidsLeft) > 0
	local shown = 0
	for order, other in list do
		if typeof(other) == "table" and typeof(other.userId) == "number" then
			shown += 1
			local name = Kit.str(other.name, "Player")
			local has = other.hasGarden == true
			local info = if not has then "no garden yet"
				else string.format("%d plants, %d ripe%s", Kit.num(other.plants), Kit.num(other.ripe), if other.raidsOn == true then "" else ", No Raids sign")
			local friend = other.friend == true
			local raidable = has and other.raidsOn == true and canRaid
			local face = Kit.row(scroll, if (has and friend) or raidable then 80 else 30, order)
			local title = Kit.head({ Parent = face, Text = name .. (if other.friend == true then "  (friend)" else ""), TextSize = T.Text.Button, Position = UDim2.fromOffset(8, 3), Size = UDim2.new(0.5, 0, 0, 22) })
			title.TextTruncate = Enum.TextTruncate.AtEnd
			Kit.text({ Parent = face, Text = info, Wrap = false, Color = T.Desk, XAlign = Enum.TextXAlignment.Right, Position = UDim2.new(0.5, 8, 0, 4), Size = UDim2.new(0.5, -16, 0, 20) })
			local row = Kit.frame({ Parent = face, Position = UDim2.fromOffset(6, 28), Size = UDim2.new(1, -12, 0, 48) })
			Kit.list(row, true, 6)
			if has and friend then
				Kit.button({ Parent = row, Text = "WATER", TextSize = T.Text.Small, Color = T.Paper, Size = UDim2.fromOffset(94, T.Tap), LayoutOrder = 1, Enabled = Kit.num(garden.watersLeft) > 0,
					OnClick = function(button: Instance)
						visitCall(button, "garden.water", { userId = other.userId }, function(ok, result)
							if ok and typeof(result) == "table" then
								garden.watersLeft = Kit.num(result.watersLeft)
								Ui.toast(string.format("Splash! A plant there is ripe %d minutes sooner. +%d coins for you.", Kit.num(result.minutes), Kit.num(result.coins)))
								drawTop()
							end
						end)
					end })
				Kit.button({ Parent = row, Text = "GIFT", TextSize = T.Text.Small, Color = T.Paper, Size = UDim2.fromOffset(94, T.Tap), LayoutOrder = 2,
					OnClick = function()
						giftFlow(other.userId, name)
					end })
			end
			if raidable then
				Kit.button({ Parent = row, Text = "RAID", TextSize = T.Text.Small, Size = UDim2.fromOffset(94, T.Tap), LayoutOrder = 3,
					OnClick = function(button: Instance)
						raidFlow(button, other.userId, nil)
					end })
			end
		end
	end
	if shown == 0 then
		Kit.text({ Parent = scroll, Text = "Nobody to visit right now. Friends who are online show up here.", Color = T.Desk, Size = UDim2.new(1, -4, 0, 52) })
	end
end

local function loadList()
	local scroll = listScroll
	if not scroll then
		return
	end
	local mine = buildId
	Kit.clear(scroll)
	if garden.visitsOpen == false then
		Kit.text({ Parent = scroll, Text = "Visits are closed while saving is paused. Your own garden still works.", Color = T.Desk, Size = UDim2.new(1, -4, 0, 52) })
		return
	end
	local status = Kit.text({ Parent = scroll, Text = "Peeking over the fences...", Color = T.Desk, Size = UDim2.new(1, -4, 0, 40) })
	local started = not Kit.isBusy() and visitCall(nil, "garden.visitList", { friends = friendIds or {} }, function(ok, data)
		if mine ~= buildId or not scroll.Parent then
			return
		end
		if ok and typeof(data) == "table" then
			players = Kit.tbl(data.players)
			drawList()
		else
			Kit.clear(scroll)
			Kit.button({ Parent = scroll, Text = "LOOK AGAIN", Free = true, Size = UDim2.fromOffset(150, T.Tap), OnClick = loadList })
		end
	end)
	if not started then
		status.Text = "Busy for a second..."
		task.delay(2, function()
			if mine == buildId and scroll.Parent and not players then
				loadList()
			end
		end)
	end
end

function Friends.build(body: Frame, overLayer: Instance, data: { [string]: any }?, refresh: () -> ())
	buildId += 1
	layer, refreshGarden, players = overLayer, refresh, nil
	garden = data or {}
	topBox = Kit.frame({ Parent = body, Name = "Top", Size = UDim2.new(1, 0, 0, 48) })
	listScroll = Kit.scroller({ Parent = body, Name = "Visits", Position = UDim2.fromOffset(0, 54), Size = UDim2.new(0, 330, 1, -54), Gap = 6 })
	Kit.head({ Parent = body, Text = "RAID LOG", TextSize = T.Text.Small, Color = T.Desk, Position = UDim2.fromOffset(342, 54), Size = UDim2.fromOffset(200, 18) })
	logScroll = Kit.scroller({ Parent = body, Name = "Log", Position = UDim2.fromOffset(338, 72), Size = UDim2.new(1, -338, 1, -72), Gap = 5 })
	drawTop()
	drawLog()
	local mine = buildId
	task.spawn(function()
		fetchFriendIds() -- may wait a moment; the list loads right after
		if mine == buildId then
			loadList()
		end
	end)
end

-- Fresh garden.get numbers: redraw the sign, the counters and the log; keep the visit list.
function Friends.update(data: { [string]: any })
	local function flags(from: { [string]: any }): string
		return tostring(from.raidsOn ~= false) .. tostring(Kit.num(from.raidsLeft) > 0) .. tostring(Kit.num(from.watersLeft) > 0)
	end
	local changed = flags(garden) ~= flags(data)
	garden = data
	if topBox and topBox.Parent then
		drawTop()
		drawLog()
		if changed then
			drawList() -- only when a button would appear or disappear, so the list keeps its scroll position
		end
	end
end

function Friends.close()
	buildId += 1
	layer, refreshGarden, players = nil, nil, nil
	topBox, logScroll, listScroll = nil, nil, nil
end

return Friends
