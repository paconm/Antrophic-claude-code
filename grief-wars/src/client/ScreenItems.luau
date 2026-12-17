--!strict
--[[
ScreenItems: the collection. Every item in the game, grouped by rarity (shape + colour badge),
with its type, what it does, how to beat it, and where the player stands with it:
  BOUGHT / UNLOCKED / WITH PASS / WINS x/3 (Legendary) / STREAK x/10 (Mythic) / LOCKED,
  plus its level and a KEPT tag for the item carried over from a win.
Divine items come last in their own block, labelled "ROBUX ONLY".
A row of filter tabs narrows the list to one item type.

Layout in the 564 x 292 content box:
  y   0.. 48  filter tabs: ALL, KNOCKBACK, TILE BREAKER, TRAP, DEBUFF
  y  54..292  one vertical scroller: per rarity a header (badge, name, "x of y yours"), then rows
Reads only the Profile view and the shared item list; calls no server action. Ownership mirrors
Spin.owns on the server: bought, or unlocked, or a working Legendary / Mythic pass.
]]

local Ui = require(script.Parent.Ui)
local Kit = require(script.Parent.MenuKit)

local T = Ui.Theme
local Screen = {}

local TYPES = { "all", "knockback", "tiles", "trap", "debuff" }
local TYPE_WORDS: { [string]: string } = { all = "ALL", knockback = "KNOCKBACK", tiles = "TILE BREAKER", trap = "TRAP", debuff = "DEBUFF" }
local RARITY_PASS: { [string]: string } = { Legendary = "LegendaryPass", Mythic = "MythicPass" }
local MID_X, MID_W = 164, 262

local buildId = 0

type State = { tag: string, owned: boolean, progress: number?, goal: number?, progressText: string? }

local function stateOf(def: { [string]: any }, view: { [string]: any }): State
	local id: string, rarity: string = def.id, def.rarity
	local unlocks = Kit.tbl(Ui.Config.Unlocks)
	local state: State = { tag = "LOCKED", owned = false }
	if Kit.tbl(view.purchasedItems)[id] then
		state.tag, state.owned = "BOUGHT", true
		return state
	elseif rarity == "Divine" then
		state.tag = "ROBUX ONLY"
		return state
	elseif Kit.tbl(view.unlocked)[id] then
		state.tag, state.owned = "UNLOCKED", true
		return state
	end
	local passKey = RARITY_PASS[rarity]
	if passKey and Kit.tbl(Kit.tbl(view.store).passes)[passKey] == true then
		state.tag, state.owned = "WITH PASS", true
	end
	if rarity == "Legendary" then
		local goal = Kit.num(unlocks.LegendaryWins, 3)
		local wins = math.min(Kit.num(Kit.tbl(view.wins)[id]), goal)
		state.progress, state.goal, state.progressText = wins, goal, string.format("Wins %d/%d", wins, goal)
	elseif rarity == "Mythic" then
		local goal = Kit.num(unlocks.MythicStreak, 10)
		local streak = math.min(Kit.num(Kit.tbl(view.streaks)[id]), goal)
		state.progress, state.goal, state.progressText = streak, goal, string.format("Streak %d/%d", streak, goal)
	end
	return state
end

local function itemRow(parent: Instance, def: { [string]: any }, view: { [string]: any }, order: number)
	local state = stateOf(def, view)
	local desc = Kit.str(def.desc)
	local counter = "Beat it: " .. Kit.str(def.counter, "?")
	local descH, counterH = Kit.textHeight(desc, MID_W), Kit.textHeight(counter, MID_W)
	local height = math.max(84, 8 + descH + 4 + counterH + 8)
	local face = Kit.row(parent, height, order)
	-- Column 1: name, rarity (shape + colour + word), type.
	Kit.head({ Parent = face, Text = Kit.str(def.name, "?"), TextSize = 15, Wrap = true, YAlign = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(150, 34) })
	Ui.rarityBadge(Kit.str(def.rarity, "Common"), { Parent = face, Px = 16, Label = true, Position = UDim2.fromOffset(8, 42) })
	Kit.head({ Parent = face, Text = TYPE_WORDS[def.type] or string.upper(Kit.str(def.type)), TextSize = 14, Color = T.Desk,
		Position = UDim2.fromOffset(8, 62), Size = UDim2.fromOffset(150, 16) })
	-- Column 2: what it does, how to beat it.
	Kit.text({ Parent = face, Text = desc, YAlign = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(MID_X, 8), Size = UDim2.fromOffset(MID_W, descH) })
	Kit.text({ Parent = face, Text = counter, Color = T.Desk, YAlign = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(MID_X, 12 + descH), Size = UDim2.fromOffset(MID_W, counterH) })
	-- Column 3: where the player stands.
	local right = Kit.frame({ Parent = face, Name = "State", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.new(0, 104, 1, -12) })
	Kit.list(right, false, 4, Enum.HorizontalAlignment.Right)
	Kit.tag({ Parent = right, Text = state.tag, Color = if state.owned then T.Slime else T.Paper, LayoutOrder = 1,
		Width = math.min(104, Ui.textSize(state.tag, 14, T.Display, 200).X + 14) })
	local kept = Kit.tbl(view.kept)
	local level = Kit.num(Kit.tbl(view.levels)[def.id], 1)
	local words = {}
	if level > 1 or state.owned then
		table.insert(words, "LV " .. level)
	end
	if kept.id == def.id then
		table.insert(words, "KEPT")
	end
	if #words > 0 then
		Kit.head({ Parent = right, Text = table.concat(words, "  "), TextSize = 14, XAlign = Enum.TextXAlignment.Right, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 2 })
	end
	if state.goal and state.progressText and state.tag ~= "UNLOCKED" then
		Kit.text({ Parent = right, Text = state.progressText, Wrap = false, XAlign = Enum.TextXAlignment.Right, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 3 })
		Kit.bar({ Parent = right, Size = UDim2.new(1, -2, 0, 10), LayoutOrder = 4, Fill = (state.progress or 0) / math.max(state.goal, 1) })
	elseif not state.owned and def.rarity ~= "Divine" then
		Kit.text({ Parent = right, Text = "Win with it to keep it", Color = T.Desk, XAlign = Enum.TextXAlignment.Right, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 3 })
	end
end

local function header(parent: Instance, rarity: string, owned: number, total: number, order: number)
	local divine = rarity == "Divine"
	local box = Kit.frame({ Parent = parent, Name = rarity, Size = UDim2.new(1, -4, 0, if divine then 50 else 28), LayoutOrder = order })
	Ui.rarityBadge(rarity, { Parent = box, Px = 22, Label = true, TextSize = 18, Position = UDim2.fromOffset(2, 3) })
	Kit.text({ Parent = box, Text = string.format("%d of %d yours", owned, total), Color = T.Desk, Wrap = false, XAlign = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 5), Size = UDim2.fromOffset(140, 18) })
	if divine then
		Kit.tag({ Parent = box, Text = "ROBUX ONLY", Position = UDim2.fromOffset(112, 2) })
		Kit.text({ Parent = box, Text = "Divine items can only be bought in the Shop. Every one has a counter, so anyone can still win.", Color = T.Desk, Wrap = false,
			Position = UDim2.fromOffset(2, 30), Size = UDim2.new(1, -4, 0, 18) })
	end
end

local function build(scroll: ScrollingFrame, filter: string)
	buildId += 1
	local mine, session = buildId, Kit.session()
	Kit.clear(scroll)
	scroll.CanvasPosition = Vector2.zero
	local items = Kit.shared("Items")
	local byRarity = Kit.tbl(items and items.byRarity)
	local view = Ui.profile()
	local order = 0
	local shown = 0
	for _, rarity in Kit.tbl(Ui.Config.Rarities) :: { string } do
		local list = {}
		for _, def in Kit.tbl(byRarity[rarity]) do
			if typeof(def) == "table" and (filter == "all" or def.type == filter) then
				table.insert(list, def)
			end
		end
		if #list > 0 then
			table.sort(list, function(a, b)
				return Kit.str(a.name) < Kit.str(b.name)
			end)
			local owned = 0
			for _, def in list do
				owned += if stateOf(def, view).owned then 1 else 0
			end
			order += 1
			header(scroll, rarity, owned, #list, order)
			for _, def in list do
				order += 1
				shown += 1
				itemRow(scroll, def, view, order)
				if shown % 6 == 0 then
					task.wait() -- spread the building over a few frames; phones stay smooth
					if mine ~= buildId or not Kit.alive(session) or not scroll.Parent then
						return
					end
				end
			end
		end
	end
	if shown == 0 then
		Kit.text({ Parent = scroll, Text = "No items of that type yet.", XAlign = Enum.TextXAlignment.Center, Size = UDim2.new(1, -4, 0, 40) })
	end
end

function Screen.open(root: Frame)
	local scroll = Kit.scroller({ Parent = root, Name = "Items", Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -54), Gap = 7 })
	local names = {}
	for i, key in TYPES do
		names[i] = TYPE_WORDS[key]
	end
	local pick = Kit.tabs({ Parent = root, Names = names, Width = 104, TextSize = 14, OnPick = function(index: number)
		task.spawn(build, scroll, TYPES[index] or "all")
	end })
	pick(1)
end

function Screen.close()
	buildId += 1
end

return Screen
