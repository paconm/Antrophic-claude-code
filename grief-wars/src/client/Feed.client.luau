--!strict
-- Kill feed, grief moments and the round-end card.
--
--   "Feed" remote      top-right feed, 3 lines at most, stickers that pop in and fade after 5 s
--     youGriefed       the grief moment: a short hit-stop feel (camera FOV punch, held for a few
--                      frames) and a big sticker word; with `multi` the banner ("DOUBLE GRIEF") instead
--     youFell          a gentler sticker that says what happened and what comes next
--   "RoundEnd" remote  the result card: winner, your points / griefs / coins / awards, top 5 (bots marked)
--
-- Moments appear in the upper third, never on the screen centre, and leave within 1.5 s.

local Players = game:GetService("Players")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)

local T = Ui.Theme
local player = Players.LocalPlayer
local rng = Random.new()

----------------------------------------------------------------------
-- Kill feed
----------------------------------------------------------------------
local feedGui = Ui.screenGui("GW_Feed", Ui.Layers.Feed)
local FEED_WIDTH = 200 -- ends left of the winner banner and the debuff tags
local feedBox = Instance.new("Frame")
feedBox.Name = "Feed"
feedBox.BackgroundTransparency = 1
feedBox.AnchorPoint = Vector2.new(1, 0)
feedBox.Position = UDim2.new(1, -T.Edge, 0, T.Edge)
feedBox.Size = UDim2.fromOffset(FEED_WIDTH, 140)
local feedList = Instance.new("UIListLayout")
feedList.HorizontalAlignment = Enum.HorizontalAlignment.Right
feedList.SortOrder = Enum.SortOrder.LayoutOrder
feedList.Padding = UDim.new(0, T.Gap)
feedList.Parent = feedBox
feedBox.Parent = feedGui

local feedLines: { Frame } = {}
local feedCount = 0

local function addFeedLine(entry: { [string]: any })
	local text = tostring(entry.line or "")
	if text == "" then
		return
	end
	if typeof(entry.multi) == "string" then
		text = entry.multi .. "! " .. text
	end
	text = string.sub(text, 1, 120)
	feedCount += 1
	-- One line per entry, cut with "..." when long, so three entries never reach the item names below.
	local size = Ui.textSize(text, T.Text.Small, T.Body, 4000)
	local mine, fell = entry.youGriefed == true, entry.youFell == true
	local holder, face = Ui.sticker({
		Parent = feedBox, Name = "Line", LayoutOrder = feedCount, Stroke = T.Stroke.Mid, Shadow = T.Shadow.Small,
		Size = UDim2.fromOffset(math.min(FEED_WIDTH, size.X + 22), size.Y + 12),
		Color = if mine then T.Slime elseif fell then T.Alert else T.Paper, -- Alert: you were hit
		Tilt = if feedCount % 2 == 0 then 1 else -1,
	})
	local feedLabel = Ui.label({ Parent = face, Text = text, Body = true, Color = if fell and not mine then T.Paper else T.Ink })
	feedLabel.TextTruncate = Enum.TextTruncate.AtEnd
	Ui.pop(holder)
	table.insert(feedLines, holder)
	while #feedLines > 3 do
		local oldest = table.remove(feedLines, 1)
		if oldest then
			oldest:Destroy()
		end
	end
	task.delay(5, function()
		local index = table.find(feedLines, holder)
		if index then
			table.remove(feedLines, index)
			Ui.fadeOut(holder, 0.4, true)
		end
	end)
end

----------------------------------------------------------------------
-- Moments
----------------------------------------------------------------------
local momentGui = Ui.screenGui("GW_Moments", Ui.Layers.Moments)
local GRIEF_WORDS = { "GRIEFED!", "YOINK!", "BYE BYE!", "GOT 'EM!", "SEE YA!", "DOWN YOU GO!" }
local FELL_WORDS = { "OOPS!", "WHOOPSIE!", "THE FLOOR LEFT!", "GRAVITY WINS!" }
local currentMoment: Frame? = nil
local restFov: number? = nil
local fovToken = 0

-- The hit-stop feel: the view snaps in, holds still for a few frames, then springs back.
local function fovPunch(amount: number)
	local camera = workspace.CurrentCamera
	if Ui.reduced() or not camera then
		return
	end
	fovToken += 1
	local token = fovToken
	local base = restFov or camera.FieldOfView
	restFov = base
	camera.FieldOfView = base - amount
	task.delay(0.07, function()
		if token ~= fovToken then
			return
		end
		local tween = Ui.tween(camera, 0.3, { FieldOfView = base }, Enum.EasingStyle.Back)
		tween.Completed:Once(function()
			if token == fovToken then
				restFov = nil
			end
		end)
	end)
end

local function moment(word: string, sub: string, color: Color3, textSize: number, hold: number, marks: boolean)
	if currentMoment then
		currentMoment:Destroy()
	end
	local box = Instance.new("Frame")
	box.Name = "Moment"
	box.BackgroundTransparency = 1
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position = UDim2.new(0.5, 0, 0, 84) -- upper third: the centre stays clear
	box.Size = UDim2.fromOffset(420, 90)
	box.Parent = momentGui
	currentMoment = box
	-- Toasts use the same strip: they wait until the moment has left.
	local heldToasts = not Ui.toastHold
	if heldToasts then
		Ui.toastHold = true
	end
	local size = Ui.textSize(word, textSize, T.Display, 400)
	local holder, face = Ui.sticker({ Parent = box, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(size.X + 44, size.Y + 14), Color = color, Tilt = rng:NextNumber(-4, 4), Shadow = 6 })
	Ui.label({ Parent = face, Text = word, TextSize = textSize, Color = T.Ink, Stroke = 0 })
	if marks then
		for _, side in { 0, 1 } do
			local hex = Ui.hex({ Parent = holder, Px = 34, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(side, 0, 0.5, 0), Tilt = if side == 0 then -14 else 14, ZIndex = 4 })
			Ui.wobble(hex, 10, 0.6)
		end
	end
	if sub ~= "" then
		Ui.label({ Parent = box, Text = sub, TextSize = T.Text.Button, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, size.Y + 24),
			Size = UDim2.fromOffset(420, 20) })
	end
	Ui.pop(holder)
	task.delay(hold, function()
		if heldToasts and player:GetAttribute("GW_State") ~= "lobby" then
			Ui.toastHold = false -- (in the lobby the spin screen owns the hold)
		end
		if currentMoment == box then
			currentMoment = nil
			Ui.fadeOut(box, 0.2, true)
		end
	end)
end

local function onFeed(entry: any)
	if typeof(entry) ~= "table" then
		return
	end
	addFeedLine(entry)
	local victim = tostring(entry.victim or "someone")
	if entry.youGriefed == true then
		if typeof(entry.multi) == "string" then
			Sfx.vary("multi")
			fovPunch(12)
			moment(string.upper(entry.multi) .. "!", "You got " .. victim .. "!", T.Paper, T.Text.Shout + 6, 1.4, true)
		else
			Sfx.vary("you_griefed")
			fovPunch(8)
			moment(GRIEF_WORDS[rng:NextInteger(1, #GRIEF_WORDS)], "You got " .. victim .. "!", T.Slime, T.Text.Shout, 1.0, false)
		end
	elseif entry.youFell == true then
		Sfx.vary("you_fell")
		local killer = entry.killer
		local by = if typeof(killer) == "string" and killer ~= "" then killer .. " got you. " else "You fell. "
		task.delay(0.35, function() -- let the lives attribute catch up
			local after = if player:GetAttribute("GW_State") == "ghost" then "You are a ghost now. Go haunt!" else "Back up you go."
			moment(FELL_WORDS[rng:NextInteger(1, #FELL_WORDS)], by .. after, T.Paper, T.Text.Hero, 1.5, false)
		end)
	end
end
Ui.onRemote("Feed", onFeed)

----------------------------------------------------------------------
-- Round-end card
----------------------------------------------------------------------
local endGui = Ui.screenGui("GW_RoundEnd", Ui.Layers.RoundEnd)
local endCard: Frame? = nil
local endOpened = 0
local sawEnded = false

local END_ACTION = "GW_RoundEndOk"
local endInputOff: (() -> ())? = nil

local function closeEnd()
	local card = endCard
	if card then
		endCard = nil
		if endInputOff then
			endInputOff()
			endInputOff = nil
		end
		pcall(function()
			ContextActionService:UnbindAction(END_ACTION)
		end)
		Ui.shrink(card, function()
			card:Destroy()
		end)
	end
end

local function statRow(parent: Instance, y: number, caption: string, value: number)
	Ui.label({ Parent = parent, Text = caption, TextSize = T.Text.Small, Color = T.Desk, Stroke = 0, XAlign = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(130, 22) })
	local number = Ui.label({ Parent = parent, Text = "0", TextSize = T.Text.Title, Color = T.Ink, Stroke = 0, XAlign = Enum.TextXAlignment.Right,
		Position = UDim2.fromOffset(120, y), Size = UDim2.fromOffset(60, 22) })
	Ui.count(number, 0, value)
end

local function cell(parent: Instance, text: string, x: number, width: number, align: Enum.TextXAlignment, color: Color3): TextLabel
	local label = Ui.label({ Parent = parent, Text = text, TextSize = T.Text.Small, Color = color, Stroke = 0, XAlign = align,
		Position = UDim2.fromOffset(x, 0), Size = UDim2.new(0, width, 1, 0) })
	label.TextTruncate = Enum.TextTruncate.AtEnd
	return label
end

local function showRoundEnd(summary: any)
	if typeof(summary) ~= "table" then
		return
	end
	if endCard then
		endCard:Destroy()
		endCard = nil
	end
	local you: { [string]: any } = if typeof(summary.you) == "table" then summary.you else {}
	local board: { any } = if typeof(summary.board) == "table" then summary.board else {}
	local won = you.won == true
	local num = function(value: any): number
		return if typeof(value) == "number" then value else 0
	end
	Sfx.vary(if won then "round_win" else "round_end")

	local holder, face = Ui.sticker({ Parent = endGui, Name = "RoundEnd", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 6),
		Size = UDim2.fromOffset(480, 272), Tilt = -1, Padding = 12, Mark = true, Color = T.Paper })
	local limit = Instance.new("UISizeConstraint") -- never wider than a narrow screen
	limit.MaxSize = Vector2.new(480, 272)
	limit.Parent = holder
	endCard = holder
	endOpened = os.clock()
	sawEnded = false

	-- One title, one quiet subtitle.
	local winner = if typeof(summary.winner) == "string" then summary.winner else nil
	local title = if won then "YOU WIN!" elseif winner then string.upper(winner) .. " WINS!" else "NOBODY WINS!"
	local titleLabel = Ui.label({ Parent = face, Text = title, TextSize = T.Text.Hero, Color = T.Ink, Stroke = 0, XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -36, 0, 30) })
	titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
	local subtitle = if won then "Last one standing." else string.format("You placed #%d of %d.", num(you.placement), num(you.participants))
	if typeof(summary.chaos) == "string" and summary.chaos ~= "" then
		subtitle ..= " Chaos round: no rank."
	elseif num(you.rankPoints) > 0 then
		subtitle ..= string.format(" Rank +%d.", num(you.rankPoints))
	else
		subtitle ..= " No rank this round."
	end
	Ui.label({ Parent = face, Text = subtitle, Body = true, Color = T.Desk, XAlign = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 18) })

	-- Left column: your numbers.
	local mine = Instance.new("Frame")
	mine.BackgroundTransparency = 1
	mine.Position = UDim2.fromOffset(0, 58)
	mine.Size = UDim2.fromOffset(186, 190)
	mine.Parent = face
	statRow(mine, 0, "POINTS", num(you.points))
	statRow(mine, 24, "GRIEFS", num(you.griefs))
	statRow(mine, 48, "COINS", num(you.coins))
	local y = 72
	if num(you.ghostGriefs) > 0 then
		statRow(mine, y, "GHOST GRIEFS", num(you.ghostGriefs))
		y += 24
	end
	local awards: { any } = if typeof(you.awards) == "table" then you.awards else {}
	if #awards > 0 then
		local names = {}
		for i, award in awards do
			if i <= 3 then
				table.insert(names, tostring(award))
			end
		end
		local _, awardFace = Ui.sticker({ Parent = mine, Position = UDim2.fromOffset(0, y + 2), Size = UDim2.fromOffset(184, 138 - y - 4 - 2),
			Color = T.Slime, Tilt = 1.5, Stroke = T.Stroke.Mid, Shadow = T.Shadow.Small, Padding = 4 })
		Ui.label({ Parent = awardFace, Text = "AWARD: " .. table.concat(names, ", "), TextSize = T.Text.Small, Color = T.Ink, Stroke = 0, Wrap = true })
	end
	local okButton, okLabel = Ui.button({ Parent = mine, Name = "Ok", Text = "OK", Position = UDim2.fromOffset(0, 142), Size = UDim2.fromOffset(136, T.Tap), Tilt = -2, OnClick = closeEnd })
	-- Enter or gamepad A / B closes it too; the prompt follows the input in use.
	if endInputOff then
		endInputOff()
	end
	endInputOff = Ui.Input.onChange(function()
		if okLabel.Parent then
			local hint = Ui.Input.hint("ENTER", "A")
			okLabel.Text = if hint ~= "" then "OK  (" .. hint .. ")" else "OK"
			Ui.Input.focus(okButton)
		end
	end)
	pcall(function()
		ContextActionService:BindActionAtPriority(END_ACTION, function(_name, state)
			if state == Enum.UserInputState.Begin then
				closeEnd()
			end
			return Enum.ContextActionResult.Sink
		end, false, 2500, Enum.KeyCode.Return, Enum.KeyCode.ButtonB)
	end)

	-- Right column: the top 5 in aligned columns.
	local top = Instance.new("Frame")
	top.BackgroundTransparency = 1
	top.Position = UDim2.fromOffset(204, 56)
	top.Size = UDim2.fromOffset(252, 190)
	top.Parent = face
	local header = Instance.new("Frame")
	header.BackgroundTransparency = 1
	header.Size = UDim2.new(1, 0, 0, 18)
	header.Parent = top
	cell(header, "TOP 5", 6, 120, Enum.TextXAlignment.Left, T.Ink)
	cell(header, "GRIEFS", 162, 48, Enum.TextXAlignment.Right, T.Desk)
	cell(header, "PTS", 214, 32, Enum.TextXAlignment.Right, T.Desk)
	for i = 1, math.min(5, #board) do
		local entry = board[i]
		if typeof(entry) == "table" then
			local line = Instance.new("Frame")
			line.Position = UDim2.fromOffset(0, 20 + (i - 1) * 27)
			line.Size = UDim2.new(1, 0, 0, 24)
			line.BorderSizePixel = 0
			line.BackgroundColor3 = T.Slime
			line.BackgroundTransparency = if entry.won == true then 0 else 1 -- the winner's row is highlighted
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0, 4)
			round.Parent = line
			line.Parent = top
			local isBot = entry.isBot == true
			cell(line, "#" .. i, 6, 22, Enum.TextXAlignment.Left, T.Ink)
			cell(line, tostring(entry.name or "?"), 30, if isBot then 92 else 130, Enum.TextXAlignment.Left, T.Ink)
			if isBot then
				local _, botFace = Ui.sticker({ Parent = line, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 126, 0.5, 0),
					Size = UDim2.fromOffset(34, 18), Color = T.Desk, Stroke = 0, Shadow = 0 })
				Ui.label({ Parent = botFace, Text = "BOT", TextSize = T.Text.Small, Color = T.Paper, Stroke = 0 })
			end
			cell(line, tostring(num(entry.griefs)), 162, 48, Enum.TextXAlignment.Right, T.Ink)
			cell(line, tostring(num(entry.points)), 214, 32, Enum.TextXAlignment.Right, T.Ink)
			Ui.pop(line, 0.1 + (i - 1) * 0.03)
		end
	end
	Ui.pop(holder)
end
Ui.onRemote("RoundEnd", showRoundEnd)

RunService.Heartbeat:Connect(function()
	if not endCard then
		return
	end
	local phase = player:GetAttribute("GW_Phase")
	if phase == "ended" then
		sawEnded = true
	end
	-- Gone when the next phase starts, or after 12 s at the latest.
	local age = os.clock() - endOpened
	-- Never shorter than 3 s, so the card can be read even when the next thing starts at once.
	if age > 3 and ((sawEnded and phase ~= "ended") or phase == "intermission" or phase == "countdown") or age > 12 then
		closeEnd()
	end
end)
