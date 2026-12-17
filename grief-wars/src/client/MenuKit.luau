--!strict
--[[
MenuKit: the shared parts of the lobby menu screens. Built only from Ui.luau's builders, so a
change of visual direction still happens in Ui.luau and nowhere else.

	local Kit = require(script.Parent.MenuKit)

DATA     Kit.shared(name) -> module?         a ReplicatedStorage.Shared module, required in pcall
         Kit.num(v, default?) Kit.str(v, default?) Kit.tbl(v)   safe reads of server data
TEXT     Kit.fmt(1234) -> "1,234"            Kit.percent(8.5) -> "8.5%"
         Kit.timeLeft(seconds) -> "3h 12m"   plain text, never a ticking clock
         Kit.date(unixTime) -> "14 January 2027"                Kit.reward(reward) -> "40 coins"
         Kit.textHeight(text, width, size?, display?) -> pixels
LAYOUT   Kit.frame(props) -> Frame           an invisible layout box (never a visible raw frame)
         Kit.list(parent, sideways, gap, hAlign?, vAlign?) -> UIListLayout
         Kit.scroller(props) -> ScrollingFrame, clip     Sideways, Gap, Cell (UDim2 = grid cells)
         Kit.clear(parent)                   destroys the GuiObjects in it, keeps the layout objects
         Kit.row(parent, height, order, props?) -> face, holder    a list-row sticker
         Kit.text(props) / Kit.head(props) -> TextLabel            body line / ink display line
         Kit.tag(props) -> holder, label     a small sticker word (OWNED, COMING SOON)
         Kit.bar(props) -> setFill(0..1)     a progress bar (Slime fill)
         Kit.table(props) -> Frame           aligned columns: Width, Widths, Header?, Rows = { { rarity?, cells, strong? } }
         Kit.tabs(props) -> pick(index)      Names, Width, OnPick(index)
         Kit.status(parent, text, retry?) -> Frame      "Loading..." or a problem with TRY AGAIN
BUTTONS  Kit.button(props) -> button, label, face       Ui.button that ignores taps while it is switched
           off or while a request is pending. Free = true: always tappable (tabs, cancel).
         Kit.setEnabled(button, on)
CONFIRM  Kit.confirm(layer, { Title, Lines, Yes, No?, OnYes?, Build?, Width?, YesColor? }) -> close()
           Our own confirm sticker over its own dimmer. No = nil gives a single OK button.
           A gamepad lands on the SAFE button (No when there is one), never on the one that spends.
         Kit.back() -> boolean               closes the top confirm, if any (Esc / B come here first)
         Kit.onBack(close) -> remove()       other pop-ups (seed picker, capsule reveal) join the same stack
         Kit.focusFirst(root)                gamepad: select the first button inside root
           Build(face, y, innerWidth, close) -> newY may add rows (an odds table) under the lines.
SERVER   Kit.call(button?, action, args?, done?, delay?) -> started
           One request at a time for the whole menu: while it is pending every Kit.button is dead,
           so nothing can be bought twice. Failure shows a friendly toast. done(ok, data).
         Kit.fetch(action, args?, done)      a read that does not block buttons. done(ok, dataOrProblem)
         Kit.problem(data) -> string         the friendly error line
SESSION  Kit.newSession() (Menu calls it on open and close), Kit.session(), Kit.alive(session)
           Callbacks of Kit.call and Kit.fetch are dropped when the screen has changed meanwhile.

Scrollers sit in a CanvasGroup: Roblox does not clip rotated children (rarity diamonds, tilted
stickers) with ClipsDescendants, a CanvasGroup does. Set CLIP_WITH_CANVASGROUP to false if
Studio shows blurry or missing lists; then nothing inside a scroller may be rotated.
]]

local Ui = require(script.Parent.Ui)

local T = Ui.Theme
type Props = { [string]: any }

local Text = require(script.Parent.MenuText)

-- Data and text live in MenuText; this is the one public surface.
local Kit = {}
Kit.shared, Kit.num, Kit.str, Kit.tbl = Text.shared, Text.num, Text.str, Text.tbl
Kit.fmt, Kit.percent, Kit.timeLeft, Kit.date = Text.fmt, Text.percent, Text.timeLeft, Text.date
Kit.reward, Kit.textHeight, Kit.problem = Text.reward, Text.textHeight, Text.problem

local Sfx = require(script.Parent.Sfx)

-- Sounds that belong to a server answer, never to the button press (docs/SOUNDS.md): a purchase
-- only rings once the server has confirmed it. Keyed by action; a function picks from the reply.
local SOUND_ON_START: { [string]: string } = {
	["garden.raid"] = "garden_raid_start", ["garden.revenge"] = "garden_raid_start",
}
local function raidSound(data: any): string
	return if typeof(data) == "table" and data.caught == true then "garden_raid_caught" else "garden_raid_steal"
end
local SOUND_ON_OK: { [string]: any } = {
	["shop.buy"] = "purchase_ok", ["cosmetic.buy"] = "purchase_ok", ["shards.exchange"] = "purchase_ok",
	["store.redeem"] = "purchase_ok", ["garden.buyPlot"] = "purchase_ok",
	["daily.claimLogin"] = "claim", ["daily.claimBounty"] = "claim", ["pass.claim"] = "claim", ["garden.gift"] = "claim",
	["garden.plant"] = "garden_plant", ["garden.placeTrap"] = "garden_plant",
	["garden.harvest"] = "garden_harvest", ["garden.harvestAll"] = "garden_harvest",
	["garden.water"] = "garden_water", ["garden.raidPreview"] = "garden_visit",
	["garden.raid"] = raidSound, ["garden.revenge"] = raidSound,
}

local CLIP_WITH_CANVASGROUP = true
local BUSY_TIMEOUT = 20 -- a request that never answers must not lock the menu for good

----------------------------------------------------------------------
-- Session and server calls
----------------------------------------------------------------------
local session = 0
local busyId = 0
local busySince = 0
local nextCall = 0

function Kit.newSession(): number
	session += 1
	return session
end

function Kit.session(): number
	return session
end

function Kit.alive(id: number): boolean
	return id == session
end

function Kit.isBusy(): boolean
	return busyId ~= 0 and os.clock() - busySince < BUSY_TIMEOUT
end

-- Disabled is visibly different: faded face and text, no shadow; a tap gets the deny sound (Ui.button).
function Kit.setEnabled(button: Instance, on: boolean)
	button:SetAttribute("Off", not on)
	local shadow = button:FindFirstChild("Shadow")
	if shadow and shadow:IsA("Frame") then
		shadow.BackgroundTransparency = if on then 0 else 0.7
	end
	local face = button:FindFirstChild("Face")
	if face and face:IsA("Frame") then
		face.BackgroundTransparency = if on then 0 else 0.6
		local label = face:FindFirstChild("Label")
		if label and label:IsA("TextLabel") then
			label.TextTransparency = if on then 0 else 0.5
		end
	end
end

function Kit.call(button: Instance?, action: string, args: Props?, done: ((ok: boolean, data: any) -> ())?, delay: number?): boolean
	if Kit.isBusy() then
		Ui.toast("One second, still busy with the last thing!")
		return false
	end
	nextCall += 1
	local id, mine = nextCall, session
	busyId, busySince = id, os.clock()
	if button then
		Kit.setEnabled(button, false)
	end
	if SOUND_ON_START[action] then
		Sfx.vary(SOUND_ON_START[action])
	end
	task.spawn(function()
		if delay and delay > 0 then
			task.wait(delay)
		end
		local called, ok, data = pcall(Ui.request, action, args)
		if busyId == id then
			busyId = 0
		end
		if button and button.Parent then
			Kit.setEnabled(button, true)
		end
		local good = called and ok == true
		if not good then
			Sfx.vary("error")
			Ui.toast(Kit.problem(if called then data else nil))
		else
			local cue = SOUND_ON_OK[action]
			if typeof(cue) == "function" then
				cue = cue(data)
			end
			if typeof(cue) == "string" then
				Sfx.vary(cue)
			end
		end
		if done and mine == session then
			local fine, problem = pcall(done, good, data)
			if not fine then
				warn("GRIEF WARS menu:", action, problem)
			end
		end
	end)
	return true
end

function Kit.fetch(action: string, args: Props?, done: (ok: boolean, data: any) -> ())
	local mine = session
	task.spawn(function()
		local called, ok, data = pcall(Ui.request, action, args)
		if mine ~= session then
			return
		end
		local good = called and ok == true and typeof(data) == "table"
		local fine, problem = pcall(done, good, if good then data else Kit.problem(if called then data else nil))
		if not fine then
			warn("GRIEF WARS menu:", action, problem)
		end
	end)
end

----------------------------------------------------------------------
-- Layout
----------------------------------------------------------------------
local function with(defaults: Props, p: Props?): Props
	local out = table.clone(defaults)
	if p then
		for key, value in p do
			out[key] = value
		end
	end
	return out
end

local function place(item: GuiObject, p: Props)
	if p.Position then item.Position = p.Position end
	if p.AnchorPoint then item.AnchorPoint = p.AnchorPoint end
	if p.LayoutOrder then item.LayoutOrder = p.LayoutOrder end
	if p.ZIndex then item.ZIndex = p.ZIndex end
	if p.Visible ~= nil then item.Visible = p.Visible end
end

function Kit.frame(p: Props): Frame
	local frame = Instance.new("Frame")
	frame.Name = p.Name or "Box"
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Size = p.Size or UDim2.fromScale(1, 1)
	place(frame, p)
	frame.Parent = p.Parent
	return frame
end

function Kit.list(parent: Instance, sideways: boolean, gap: number, hAlign: Enum.HorizontalAlignment?, vAlign: Enum.VerticalAlignment?): UIListLayout
	local list = Instance.new("UIListLayout")
	list.FillDirection = if sideways then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, gap)
	if hAlign then list.HorizontalAlignment = hAlign end
	if vAlign then list.VerticalAlignment = vAlign end
	list.Parent = parent
	return list
end

function Kit.scroller(p: Props): (ScrollingFrame, GuiObject)
	local clip: any = Instance.new(if CLIP_WITH_CANVASGROUP then "CanvasGroup" else "Frame")
	clip.Name = p.Name or "Scroller"
	clip.BackgroundTransparency = 1
	clip.BorderSizePixel = 0
	clip.ClipsDescendants = true
	clip.Size = p.Size or UDim2.fromScale(1, 1)
	place(clip, p)
	local sideways = p.Sideways == true
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.AutomaticCanvasSize = if sideways then Enum.AutomaticSize.X else Enum.AutomaticSize.Y
	scroll.ScrollingDirection = if sideways then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = 5
	scroll.ScrollBarImageColor3 = T.Ink
	local gap = p.Gap or T.Gap
	if p.Cell then
		local grid = Instance.new("UIGridLayout")
		grid.CellSize = p.Cell
		grid.CellPadding = UDim2.fromOffset(gap, gap)
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.Parent = scroll
	else
		Kit.list(scroll, sideways, gap)
	end
	-- Room for outlines and hard shadows, so the clip does not shave them off.
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingTop = UDim.new(0, 4), UDim.new(0, 4)
	pad.PaddingRight = UDim.new(0, if sideways then 8 else 12)
	pad.PaddingBottom = UDim.new(0, if sideways then 12 else 8)
	pad.Parent = scroll
	scroll.Parent = clip
	clip.Parent = p.Parent
	return scroll, clip
end

function Kit.clear(parent: Instance)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

function Kit.row(parent: Instance, height: number, order: number, p: Props?): (Frame, Frame)
	local holder, face = Ui.sticker(with({ Parent = parent, Name = "Row", Size = UDim2.new(1, -4, 0, height), LayoutOrder = order, Stroke = T.Stroke.Mid, Shadow = T.Shadow.Small }, p))
	return face, holder
end

function Kit.text(p: Props): TextLabel
	return Ui.label(with({ Body = true, Wrap = true, XAlign = Enum.TextXAlignment.Left }, p))
end

function Kit.head(p: Props): TextLabel
	return Ui.label(with({ Color = T.Ink, Stroke = 0, TextSize = T.Text.Button, XAlign = Enum.TextXAlignment.Left }, p))
end

function Kit.tag(p: Props): (Frame, TextLabel)
	local text: string = p.Text or ""
	local width = p.Width or (Ui.textSize(text, T.Text.Small, T.Display, 300).X + 18)
	local holder, face = Ui.sticker(with({ Name = "Tag", Size = UDim2.fromOffset(width, 24), Stroke = T.Stroke.Thin, Shadow = 2 }, p))
	local label = Ui.label({ Parent = face, Text = text, TextSize = T.Text.Small, Color = T.Ink, Stroke = 0 })
	return holder, label
end

function Kit.bar(p: Props): (fraction: number) -> ()
	local _, face = Ui.sticker(with({ Name = "Bar", Size = UDim2.new(1, 0, 0, 14), Stroke = T.Stroke.Thin, Shadow = 0, Corner = T.Pill }, p))
	local fill = Ui.sticker({ Parent = face, Name = "Fill", Size = UDim2.fromScale(0, 1), Color = T.Slime, Stroke = 0, Shadow = 0, Corner = T.Pill })
	local function set(fraction: number)
		local value = math.clamp(Kit.num(fraction), 0, 1)
		fill.Visible = value > 0
		fill.Size = UDim2.fromScale(math.max(value, 0.08), 1)
	end
	set(p.Fill or 0)
	return set
end

-- Aligned columns. The first column is left-aligned (after the rarity badge, if the row has
-- one); the others are right-aligned so numbers line up.
-- Shrink a one-line text a little to fit its box (14 down to 12, never lower), then "...".
function Kit.fit(label: TextLabel)
	label.TextScaled = true
	label.TextTruncate = Enum.TextTruncate.AtEnd
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = math.max(12, label.TextSize)
	limit.MinTextSize = 12
	limit.Parent = label
end

function Kit.table(p: Props): Frame
	local widths: { number } = p.Widths
	local rowHeight: number = p.RowHeight or 20
	local rows: { any } = p.Rows or {}
	local all: { any } = {}
	if p.Header then
		table.insert(all, { cells = p.Header, header = true })
	end
	for _, row in rows do
		table.insert(all, row)
	end
	local frame = Kit.frame({ Parent = p.Parent, Name = p.Name or "Table", Position = p.Position, LayoutOrder = p.LayoutOrder,
		Size = UDim2.fromOffset(p.Width, #all * rowHeight) })
	for index, row in all do
		local y = (index - 1) * rowHeight
		local line: Instance = Kit.frame({ Parent = frame, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, rowHeight) })
		if row.strong then
			local _, face = Ui.sticker({ Parent = line, Size = UDim2.fromScale(1, 1), Color = T.Slime, Stroke = T.Stroke.Thin, Shadow = 0 })
			line = face
		end
		local x = 4
		for column, width in widths do
			local text = tostring(Kit.tbl(row.cells)[column] or "")
			local inset = 0
			if column == 1 and typeof(row.rarity) == "string" then
				Ui.rarityBadge(row.rarity, { Parent = line, Px = rowHeight - 4, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, x, 0.5, 0) })
				inset = rowHeight
			end
			local cellLabel = Ui.label({ Parent = line, Text = text, Body = not row.header, TextSize = T.Text.Small, Color = if row.header then T.Desk else T.Ink, Stroke = 0,
				XAlign = if column == 1 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right,
				Position = UDim2.fromOffset(x + inset, 0), Size = UDim2.new(0, width - inset - 4, 1, 0) })
			if column == 1 then
				Kit.fit(cellLabel) -- a long name shrinks a little instead of running into the next column
			end
			x += width
		end
	end
	return frame
end

function Kit.button(p: Props): (TextButton, TextLabel, Frame)
	local click = p.OnClick
	local free = p.Free == true
	local button: TextButton
	local q = table.clone(p)
	q.OnClick = function()
		if button:GetAttribute("Off") == true or (not free and Kit.isBusy()) then
			return
		end
		if click then
			click(button)
		end
	end
	if q.Style == nil and q.Color == T.Paper then
		q.Style = "secondary"
	end
	local made, label, face = Ui.button(q)
	button = made
	if p.Enabled == false then
		Kit.setEnabled(button, false)
	end
	return button, label, face
end

function Kit.tabs(p: Props): (index: number) -> ()
	local row = Kit.frame({ Parent = p.Parent, Name = "Tabs", Position = p.Position, Size = UDim2.new(1, 0, 0, 48) })
	Kit.list(row, true, T.Gap)
	local faces: { Frame } = {}
	local current = 0
	local function pick(index: number)
		current = index
		for i, face in faces do
			face.BackgroundColor3 = if i == index then T.Slime else T.Paper
		end
		if p.OnPick then
			p.OnPick(index)
		end
	end
	for i, name in p.Names :: { string } do
		local _, _, face = Kit.button({ Parent = row, Name = "Tab" .. i, Text = name, TextSize = p.TextSize or T.Text.Button, Color = T.Paper, Free = true,
			Size = UDim2.fromOffset(p.Width or 130, 48), LayoutOrder = i, Tilt = if i % 2 == 0 then 1 else -1,
			OnClick = function()
				if current ~= i then
					Sfx.vary("tab_switch")
					pick(i)
				end
			end })
		faces[i] = face
	end
	return pick
end

function Kit.status(parent: Instance, text: string, retry: (() -> ())?): Frame
	local box = Kit.frame({ Parent = parent, Name = "Status", ZIndex = 20 })
	Kit.text({ Parent = box, Text = text, XAlign = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.5, -6),
		Size = UDim2.new(0.8, 0, 0, 40) })
	if retry then
		Kit.button({ Parent = box, Text = "TRY AGAIN", Free = true, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 2), Size = UDim2.fromOffset(152, T.Tap),
			OnClick = function()
				box:Destroy()
				retry()
			end })
	end
	return box
end

-- The confirm sticker, the back stack and gamepad focus live in MenuConfirm.
require(script.Parent.MenuConfirm).setup(Kit)

return Kit
