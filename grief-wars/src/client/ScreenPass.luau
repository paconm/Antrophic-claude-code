--!strict
--[[
ScreenPass: the battle pass.

Layout in the 564 x 292 content box:
  y   0.. 52  left: LEVEL n, the XP bar, "40 / 100 XP to level 8"
              right: the paid track (OPEN tag, USE TOKEN, a buy button through MenuBuy, or COMING SOON)
  y  56..270  FREE and PAID row labels, then all 30 levels in one sideways native scroller:
              per level the reward of each track and CLAIM / GOT IT / the level it opens at
  y 274..292  the season end as a plain date (not a countdown)

Actions: pass.info, pass.claim { level, track }, store.get (only to learn whether the paid track
can be bought), store.intent { kind = "pass" } through MenuBuy, store.redeem { kind = "pass" }.
The level and the claimed lists come from the Profile view (passLevel, pass).
]]

local Ui = require(script.Parent.Ui)
local Kit = require(script.Parent.MenuKit)
local Buy = require(script.Parent.MenuBuy)

local T = Ui.Theme
local Screen = {}

local COLUMN = 88
local root: Frame? = nil
local openId = 0
local disconnect: (() -> ())? = nil
local claimedHere: { [string]: boolean } = {} -- claims this visit, until the Profile view catches up

local function rewardText(reward: any): string
	if typeof(reward) == "table" and reward.kind == "cosmetic" then
		return "Season cosmetic"
	end
	return Kit.reward(reward)
end

local function isClaimed(pass: { [string]: any }, track: string, level: number): boolean
	local list = Kit.tbl(if track == "free" then pass.claimedFree else pass.claimedPaid)
	return list[tostring(level)] == true or list[level] == true or claimedHere[track .. level] == true
end

local build: (frame: Frame) -> ()

local function draw(frame: Frame, info: { [string]: any }, store: { [string]: any }?)
	local view = Ui.profile()
	local pass = Kit.tbl(view.pass)
	local level = math.floor(Kit.num(view.passLevel))
	local perLevel = math.max(1, Kit.num(info.xpPerLevel, 100))
	local rows: { any } = Kit.tbl(info.rows)
	local paid = pass.paid == true
	local ends = Kit.num(info.ends, Kit.num(Kit.tbl(view.season).ends))
	local seasonLine = "Season " .. Kit.fmt(Kit.tbl(view.season).number) .. " ends on " .. Kit.date(ends) .. ". The pass starts again then."

	-- Top left: level and XP.
	Kit.head({ Parent = frame, Text = "LEVEL " .. level, TextSize = T.Text.Title, Position = UDim2.fromOffset(4, 0), Size = UDim2.fromOffset(120, 28) })
	local into = Kit.num(pass.xp) - level * perLevel
	local finished = level >= #rows and #rows > 0
	Kit.bar({ Parent = frame, Position = UDim2.fromOffset(128, 6), Size = UDim2.fromOffset(200, 16), Fill = if finished then 1 else into / perLevel })
	Kit.text({ Parent = frame, Wrap = false, Color = T.Desk, Position = UDim2.fromOffset(4, 30), Size = UDim2.fromOffset(330, 18),
		Text = if finished then "Pass finished. Nice one!" else string.format("%d / %d XP to level %d", math.max(0, into), perLevel, level + 1) })

	-- Top right: the paid track.
	local product: any = nil
	local tokens = 0
	if store then
		for _, entry in Kit.tbl(store.products) do
			if typeof(entry) == "table" and entry.key == "PaidPass" and entry.hidden ~= true and Kit.tbl(Kit.tbl(view.store).hidden).PaidPass ~= true then
				product = entry
			end
		end
		tokens = Kit.num(Kit.tbl(store.tokens).PaidPass)
	end
	local corner = { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0) }
	local layer: Instance = root or frame
	if paid then
		Kit.tag({ Parent = frame, Text = "PAID TRACK: OPEN", Color = T.Slime, AnchorPoint = corner.AnchorPoint, Position = UDim2.new(1, -6, 0, 10), Tilt = 2 })
	elseif tokens > 0 then
		Kit.button({ Parent = frame, Text = "USE PASS TOKEN", TextSize = T.Text.Small, AnchorPoint = corner.AnchorPoint, Position = corner.Position, Size = UDim2.fromOffset(170, T.Tap), Tilt = 1,
			OnClick = function()
				Kit.confirm(layer, { Title = "Use your battle pass token?", Lines = { "It opens the paid reward track for this season.", seasonLine }, Yes = "USE IT", No = "CANCEL",
					OnYes = function()
						Kit.call(nil, "store.redeem", { kind = "pass" }, function(ok)
							if ok then
								Ui.toast("The paid track is open!")
							end
						end)
					end })
			end })
	elseif product and product.forSale == true then
		local _, label = Kit.button({ Parent = frame, Text = "GET PAID TRACK", TextSize = T.Text.Small, Color = T.Paper, AnchorPoint = corner.AnchorPoint, Position = corner.Position,
			Size = UDim2.fromOffset(170, T.Tap), Tilt = 1,
			OnClick = function()
				Buy.confirm(layer, { Name = "the paid pass track", Kind = "product", Id = product.productId, Intent = { kind = "pass" },
					Grants = { Kit.str(product.desc, "Opens the paid reward track for this season."), seasonLine .. " Unclaimed rewards are added for you when the season ends." } })
			end })
		Buy.price("product", product.productId, function(price)
			if price and label.Parent then
				label.Text = "PAID TRACK  R$ " .. Kit.fmt(price)
			end
		end)
	elseif product then
		Kit.tag({ Parent = frame, Text = "PAID TRACK: COMING SOON", AnchorPoint = corner.AnchorPoint, Position = UDim2.new(1, -6, 0, 10), Tilt = 2 })
	end

	-- The two row labels and the level scroller.
	Kit.head({ Parent = frame, Text = "FREE", TextSize = T.Text.Small, Color = T.Desk, Position = UDim2.fromOffset(0, 84), Size = UDim2.fromOffset(44, 86) })
	Kit.head({ Parent = frame, Text = "PAID", TextSize = T.Text.Small, Color = T.Desk, Position = UDim2.fromOffset(0, 174), Size = UDim2.fromOffset(44, 86) })
	local scroll = Kit.scroller({ Parent = frame, Name = "Levels", Sideways = true, Gap = 6, Position = UDim2.fromOffset(46, 56), Size = UDim2.new(1, -46, 0, 216) })

	local function cell(column: Instance, track: string, row: { [string]: any }, y: number)
		local rowLevel: number = row.level
		local _, face = Ui.sticker({ Parent = column, Name = track, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, -3, 0, 84), Stroke = T.Stroke.Mid, Shadow = T.Shadow.Small })
		local function fill()
			Kit.clear(face)
			Kit.text({ Parent = face, Text = rewardText(if track == "free" then row.free else row.paid), TextSize = T.Text.Small, XAlign = Enum.TextXAlignment.Center,
				Position = UDim2.fromOffset(3, 2), Size = UDim2.new(1, -6, 0, 34) })
			local spot = { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8) }
			if isClaimed(pass, track, rowLevel) then
				Kit.tag({ Parent = face, Text = "GOT IT", Color = T.Slime, AnchorPoint = spot.AnchorPoint, Position = spot.Position })
			elseif rowLevel > level then
				Kit.text({ Parent = face, Text = "At level " .. rowLevel, Wrap = false, Color = T.Desk, XAlign = Enum.TextXAlignment.Center,
					AnchorPoint = spot.AnchorPoint, Position = spot.Position, Size = UDim2.new(1, 0, 0, 18) })
			elseif track == "paid" and not paid then
				Kit.text({ Parent = face, Text = "Paid track", Wrap = false, Color = T.Desk, XAlign = Enum.TextXAlignment.Center,
					AnchorPoint = spot.AnchorPoint, Position = spot.Position, Size = UDim2.new(1, 0, 0, 18) })
			else
				Kit.button({ Parent = face, Text = "CLAIM", TextSize = T.Text.Button, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -1), Size = UDim2.fromOffset(74, T.Tap),
					OnClick = function(button: Instance)
						Kit.call(button, "pass.claim", { level = rowLevel, track = track }, function(ok, reward)
							if ok then
								claimedHere[track .. rowLevel] = true
								Ui.toast("You got " .. rewardText(reward) .. "!")
								if face.Parent then
									fill()
								end
							end
						end)
					end })
			end
		end
		fill()
	end

	for index, row in rows do
		if typeof(row) == "table" and typeof(row.level) == "number" then
			local column = Kit.frame({ Parent = scroll, Name = "Level" .. row.level, Size = UDim2.new(0, COLUMN, 1, 0), LayoutOrder = index })
			if row.level <= level then
				Kit.tag({ Parent = column, Text = "LV " .. row.level, Color = T.Slime, Width = 54, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -2, 0, 0) })
			else
				Kit.head({ Parent = column, Text = "LV " .. row.level, TextSize = T.Text.Small, Color = T.Desk, XAlign = Enum.TextXAlignment.Center, Size = UDim2.new(1, -3, 0, 24) })
			end
			cell(column, "free", row, 28)
			cell(column, "paid", row, 116)
		end
	end
	task.defer(function()
		if scroll.Parent then
			scroll.CanvasPosition = Vector2.new(math.max(0, (level - 2) * (COLUMN + 6)), 0) -- start near the player's level
		end
	end)

	Kit.text({ Parent = frame, Text = seasonLine, Wrap = false, Color = T.Desk, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, 0), Size = UDim2.new(1, -8, 0, 18) })
end

build = function(frame: Frame)
	openId += 1
	local mine = openId
	Kit.clear(frame)
	local status = Kit.status(frame, "Loading...")
	Kit.fetch("pass.info", nil, function(ok, info)
		if mine ~= openId or not frame.Parent then
			return
		end
		if not ok then
			status:Destroy()
			Kit.status(frame, info, function()
				build(frame)
			end)
			return
		end
		-- The store may be missing (it is optional on the server): the pass still works without it.
		Kit.fetch("store.get", nil, function(storeOk, store)
			if mine ~= openId or not frame.Parent then
				return
			end
			status:Destroy()
			draw(frame, info, if storeOk then store else nil)
		end)
	end)
end

function Screen.open(frame: Frame)
	root = frame
	table.clear(claimedHere)
	local body = Kit.frame({ Parent = frame, Name = "Body" })
	local wasPaid = Kit.tbl(Ui.profile().pass).paid == true
	local lastLevel = Kit.num(Ui.profile().passLevel)
	build(body)
	Buy.onClosed(function() end)
	-- Redraw when the paid track opens or a level is reached while the screen is up.
	disconnect = Ui.onProfile(function(view)
		local nowPaid, nowLevel = Kit.tbl(view.pass).paid == true, Kit.num(view.passLevel)
		if (nowPaid ~= wasPaid or nowLevel ~= lastLevel) and body.Parent then
			wasPaid, lastLevel = nowPaid, nowLevel
			build(body)
		end
	end)
end

function Screen.close()
	openId += 1
	root = nil
	if disconnect then
		disconnect()
		disconnect = nil
	end
end

return Screen
