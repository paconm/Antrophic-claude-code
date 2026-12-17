--!strict
--[[
ScreenRank: where the player stands this season.

Layout in the 564 x 292 content box:
  left  (x   0..250)  a scroller: the current rank (one title), points and points to the next rank
                      with a bar, the whole ladder Bronze .. Grief God, the season number and its
                      end as a plain date, and the lifetime numbers
  right (x 258..564)  the leaderboards from board.get behind three tabs:
                      THIS SERVER (griefs this visit), MOST GRIEFS (global, this season),
                      WIN STREAK (global, longest ever)

Actions: board.get. Everything else comes from the Profile view (rank, season, lifetime, winStreak).
No rarity colours here: a rank is not a rarity. The current rank is marked in Slime.
]]

local Ui = require(script.Parent.Ui)
local Kit = require(script.Parent.MenuKit)

local T = Ui.Theme
local Screen = {}

local LEFT_W = 250
local boardId = 0

local function statLine(parent: Instance, order: number, caption: string, value: string)
	local line = Kit.frame({ Parent = parent, Size = UDim2.new(1, -4, 0, 20), LayoutOrder = order })
	Kit.text({ Parent = line, Text = caption, Wrap = false })
	Kit.head({ Parent = line, Text = value, TextSize = T.Text.Button, XAlign = Enum.TextXAlignment.Right })
end

local function leftSide(root: Frame)
	local view = Ui.profile()
	local rank = Kit.tbl(view.rank)
	local season = Kit.tbl(view.season)
	local lifetime = Kit.tbl(view.lifetime)
	local ranks: { any } = Kit.tbl(Ui.Config.Ranks)
	local index = math.clamp(math.floor(Kit.num(rank.index, 1)), 1, math.max(#ranks, 1))
	local points = Kit.num(rank.points, Kit.num(view.seasonPoints))
	local name = Kit.str(rank.name, Kit.str(Kit.tbl(ranks[index]).name, "Bronze"))
	local nextRank = Kit.tbl(if typeof(rank.next) == "table" then rank.next else ranks[index + 1])
	local scroll = Kit.scroller({ Parent = root, Name = "Rank", Size = UDim2.new(0, LEFT_W, 1, 0), Gap = 5 })
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	-- The one title: the rank itself, on a Slime sticker.
	local _, titleFace = Ui.sticker({ Parent = scroll, Name = "Current", Size = UDim2.new(1, -4, 0, 44), Color = T.Slime, LayoutOrder = nextOrder() })
	Ui.hex({ Parent = titleFace, Px = 26, Color = T.Paper, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0) })
	Kit.head({ Parent = titleFace, Text = string.upper(name), TextSize = T.Text.Title, Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -48, 1, 0) })
	if typeof(nextRank.points) == "number" then
		local from = Kit.num(Kit.tbl(ranks[index]).points)
		local span = math.max(1, nextRank.points - from)
		Kit.text({ Parent = scroll, Wrap = false, Size = UDim2.new(1, -4, 0, 18), LayoutOrder = nextOrder(),
			Text = string.format("%s points. %s more for %s.", Kit.fmt(points), Kit.fmt(math.max(0, nextRank.points - points)), Kit.str(nextRank.name, "the next rank")) })
		Kit.bar({ Parent = scroll, Size = UDim2.new(1, -6, 0, 14), LayoutOrder = nextOrder(), Fill = (points - from) / span })
	else
		Kit.text({ Parent = scroll, Wrap = false, Size = UDim2.new(1, -4, 0, 18), LayoutOrder = nextOrder(), Text = Kit.fmt(points) .. " points. Top of the ladder!" })
	end

	-- The ladder, top rank first.
	Kit.head({ Parent = scroll, Text = "THE LADDER", TextSize = T.Text.Small, Color = T.Desk, Size = UDim2.new(1, -4, 0, 20), LayoutOrder = nextOrder() })
	for i = #ranks, 1, -1 do
		local entry = Kit.tbl(ranks[i])
		local line: Instance = Kit.frame({ Parent = scroll, Name = "Rank" .. i, Size = UDim2.new(1, -4, 0, 24), LayoutOrder = nextOrder() })
		if i == index then
			local _, face = Ui.sticker({ Parent = line, Size = UDim2.fromScale(1, 1), Color = T.Slime, Stroke = T.Stroke.Thin, Shadow = 0 })
			line = face
		end
		Kit.head({ Parent = line, Text = Kit.str(entry.name, "?"), TextSize = T.Text.Button, Color = if i <= index then T.Ink else T.Desk, Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -90, 1, 0) })
		Kit.text({ Parent = line, Text = if i == index then "you are here" else Kit.fmt(entry.points) .. " points", Wrap = false, XAlign = Enum.TextXAlignment.Right,
			Position = UDim2.new(1, -108, 0, 0), Size = UDim2.fromOffset(100, 24) })
	end

	-- Season: a date, not a countdown.
	Kit.head({ Parent = scroll, Text = "SEASON " .. Kit.fmt(season.number), TextSize = T.Text.Small, Color = T.Desk, Size = UDim2.new(1, -4, 0, 22), LayoutOrder = nextOrder() })
	local seasonText = "Ends on " .. Kit.date(season.ends) .. ". Ranks start again then. Your rank pays coins and spin tickets."
	Kit.text({ Parent = scroll, Text = seasonText, YAlign = Enum.TextYAlignment.Top, Size = UDim2.new(1, -4, 0, Kit.textHeight(seasonText, LEFT_W - 24)), LayoutOrder = nextOrder() })

	Kit.head({ Parent = scroll, Text = "ALL TIME", TextSize = T.Text.Small, Color = T.Desk, Size = UDim2.new(1, -4, 0, 22), LayoutOrder = nextOrder() })
	statLine(scroll, nextOrder(), "Griefs", Kit.fmt(lifetime.griefs))
	statLine(scroll, nextOrder(), "Wins", Kit.fmt(lifetime.wins))
	statLine(scroll, nextOrder(), "Rounds played", Kit.fmt(lifetime.rounds))
	statLine(scroll, nextOrder(), "Best win streak", Kit.fmt(lifetime.bestStreak))
	statLine(scroll, nextOrder(), "Win streak right now", Kit.fmt(view.winStreak))
end

local function boardRows(scroll: ScrollingFrame, rows: { any }, valueOf: (row: { [string]: any }) -> string, empty: string)
	Kit.clear(scroll)
	scroll.CanvasPosition = Vector2.zero
	local shown = 0
	for i, row in rows do
		if typeof(row) == "table" and shown < 25 then
			shown += 1
			local face = Kit.row(scroll, 30, i, { Stroke = T.Stroke.Thin, Shadow = 2 })
			Kit.head({ Parent = face, Text = tostring(i), TextSize = T.Text.Button, Color = T.Desk, XAlign = Enum.TextXAlignment.Center, Size = UDim2.new(0, 32, 1, 0) })
			local name = Kit.head({ Parent = face, Text = Kit.str(row.name, "Player"), TextSize = T.Text.Button, Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -110, 1, 0) })
			name.TextTruncate = Enum.TextTruncate.AtEnd
			Kit.head({ Parent = face, Text = valueOf(row), TextSize = T.Text.Button, XAlign = Enum.TextXAlignment.Right, Position = UDim2.new(1, -78, 0, 0), Size = UDim2.fromOffset(70, 30) })
		end
	end
	if shown == 0 then
		Kit.text({ Parent = scroll, Text = empty, XAlign = Enum.TextXAlignment.Center, Size = UDim2.new(1, -4, 0, 60) })
	end
end

local function rightSide(root: Frame)
	local side = Kit.frame({ Parent = root, Name = "Boards", Position = UDim2.fromOffset(LEFT_W + 8, 0), Size = UDim2.new(1, -LEFT_W - 8, 1, 0) })
	local scroll = Kit.scroller({ Parent = side, Name = "Board", Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -54), Gap = 5 })
	local data: { [string]: any }? = nil
	local failed: string? = nil
	local tab = 1
	local function show()
		local board = data
		if not board then
			Kit.clear(scroll)
			Kit.text({ Parent = scroll, Text = failed or "Loading...", XAlign = Enum.TextXAlignment.Center, Size = UDim2.new(1, -4, 0, 60) })
		elseif tab == 1 then
			boardRows(scroll, Kit.tbl(board.server), function(row)
				return Kit.fmt(row.griefs) .. " griefs"
			end, "Nobody has griefed anyone here yet. Be the first!")
		elseif tab == 2 then
			boardRows(scroll, Kit.tbl(board.griefs), function(row)
				return Kit.fmt(row.value) .. " griefs"
			end, "The season board is still empty.")
		else
			boardRows(scroll, Kit.tbl(board.streak), function(row)
				return Kit.fmt(row.value) .. " wins"
			end, "No win streaks on the board yet.")
		end
	end
	local pick = Kit.tabs({ Parent = side, Names = { "HERE", "GRIEFS", "WIN STREAK" }, Width = 94, TextSize = T.Text.Small, OnPick = function(index: number)
		tab = index
		show()
	end })
	pick(1)
	boardId += 1
	local mine = boardId
	Kit.fetch("board.get", nil, function(ok, result)
		if mine ~= boardId or not scroll.Parent then
			return
		end
		if ok then
			data = result
		else
			failed = result
		end
		show()
	end)
end

function Screen.open(root: Frame)
	leftSide(root)
	rightSide(root)
end

function Screen.close()
	boardId += 1
end

return Screen
