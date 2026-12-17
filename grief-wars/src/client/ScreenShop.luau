--!strict
--[[
ScreenShop: two tabs.

COIN SHOP  the restocking shelf (shop.get): six offers, each with its coin price and how many
  the player has bought of their limit, and one plain line "Fresh stock in 3h 12m". Buy with
  shop.buy. The server knows the prices; the numbers here are only what it sent.

ROBUX  from store.get, in one scroller:
  - tokens waiting (a purchase whose Roblox prompt took too long arrives as a token)
  - the game passes, each with the server's exact description of what it does
  - the paid battle pass track
  - Divine, Mythic and Legendary items one by one, each with its counter
  Every Robux button goes through MenuBuy: our confirm sticker, then store.intent, then Roblox's
  prompt. An entry whose Roblox id is still 0 shows COMING SOON and has no button. Anything the
  policy check hides (hidden flag or view.store.hidden) is not drawn at all. Nothing here has a
  timer, a stock count or a discount. Mega Capsules are sold on the capsule screen, next to their odds.

Actions: shop.get, shop.buy, store.get, store.intent (through MenuBuy), store.redeem, shards.exchange.
]]

local Ui = require(script.Parent.Ui)
local Kit = require(script.Parent.MenuKit)
local Buy = require(script.Parent.MenuBuy)

local T = Ui.Theme
local Screen = {}

local TYPE_WORDS: { [string]: string } = { knockback = "KNOCKBACK", tiles = "TILE BREAKER", trap = "TRAP", debuff = "DEBUFF" }
local FREE_ROAD: { [string]: string } = {
	Legendary = "Free way: win 3 rounds with it.",
	Mythic = "Free way: win 10 rounds in a row with it.",
	Divine = "Divine items can only be bought.",
}
local TEXT_W = 404 -- text column of a Robux row

local root: Frame? = nil
local tabId = 0

local function stillOn(mine: number, body: Instance): boolean
	return mine == tabId and body.Parent ~= nil
end

----------------------------------------------------------------------
-- Coin shop
----------------------------------------------------------------------
local function coinTab(body: Frame)
	local mine = tabId
	local status = Kit.status(body, "Opening the shop...")
	Kit.fetch("shop.get", nil, function(ok, data)
		if not stillOn(mine, body) then
			return
		end
		status:Destroy()
		if not ok then
			Kit.status(body, data, function()
				coinTab(body)
			end)
			return
		end
		local fetchedAt = os.clock()
		local restock = Kit.num(data.secondsToRestock)
		local timer = Kit.text({ Parent = body, Name = "Restock", Wrap = false, Color = T.Desk, Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, 18) })
		local scroll = Kit.scroller({ Parent = body, Name = "Offers", Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 1, -20), Cell = UDim2.fromOffset(266, 66), Gap = 8 })
		for index, offer in Kit.tbl(data.offers) do
			if typeof(offer) == "table" and typeof(offer.id) == "string" then
				local _, face = Ui.sticker({ Parent = scroll, Name = offer.id, LayoutOrder = index, Stroke = T.Stroke.Mid, Shadow = T.Shadow.Small })
				local name = Kit.str(offer.name, "?")
				Kit.head({ Parent = face, Text = name, TextSize = T.Text.Small, Wrap = true, Position = UDim2.fromOffset(8, 5), Size = UDim2.new(1, -124, 0, 34) })
				local bought, limit = Kit.num(offer.bought), Kit.num(offer.limit, 1)
				Kit.text({ Parent = face, Text = string.format("You bought %d of %d", bought, limit), Wrap = false, Color = T.Desk,
					Position = UDim2.fromOffset(8, 42), Size = UDim2.new(1, -124, 0, 18) })
				if bought >= limit then
					Kit.tag({ Parent = face, Text = "GOT THEM ALL", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0) })
				else
					Kit.button({ Parent = face, Text = Kit.fmt(offer.price) .. " COINS", TextSize = T.Text.Small, AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(104, T.Tap),
						OnClick = function(button: Instance)
							Kit.call(button, "shop.buy", { id = offer.id }, function(done, result)
								if done and typeof(result) == "table" then
									Ui.toast("You got " .. Kit.str(result.text, name) .. "!")
								end
								if stillOn(mine, body) then
									Kit.clear(body)
									coinTab(body)
								end
							end)
						end })
				end
			end
		end
		task.spawn(function()
			while stillOn(mine, body) and timer.Parent do
				local left = restock - (os.clock() - fetchedAt)
				if left <= 0 then
					task.wait(2)
					if stillOn(mine, body) and timer.Parent then
						Kit.clear(body)
						coinTab(body)
					end
					return
				end
				timer.Text = "Fresh stock in " .. Kit.timeLeft(left) .. ". Your limits start again then."
				task.wait(10)
			end
		end)
	end)
end

----------------------------------------------------------------------
-- Robux
----------------------------------------------------------------------
local robuxTab: (body: Frame, keepY: number?) -> ()

-- One row: title, text lines on the left; on the right `side(face)` adds the tag or buttons.
local function entryRow(scroll: Instance, order: number, rarity: string?, title: string, lines: { { text: string, quiet: boolean? } }, sideHeight: number,
	side: (face: Frame) -> ())
	local y = 30
	local heights = {}
	for i, line in lines do
		heights[i] = Kit.textHeight(line.text, TEXT_W)
		y += heights[i] + 3
	end
	local face = Kit.row(scroll, math.max(y + 6, sideHeight + 16), order)
	local x = 8
	if rarity then
		Ui.rarityBadge(rarity, { Parent = face, Px = 18, Position = UDim2.fromOffset(8, 7) })
		x = 32
	end
	Kit.head({ Parent = face, Text = title, Position = UDim2.fromOffset(x, 5), Size = UDim2.fromOffset(TEXT_W - x + 8, 22) })
	y = 30
	for i, line in lines do
		Kit.text({ Parent = face, Text = line.text, Color = if line.quiet then T.Desk else T.Ink, YAlign = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(8, y), Size = UDim2.fromOffset(TEXT_W, heights[i]) })
		y += heights[i] + 3
	end
	side(face)
end

local function sideTag(face: Frame, text: string, good: boolean?)
	Kit.tag({ Parent = face, Text = text, Color = if good then T.Slime else T.Paper, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8) })
end

local function sideButton(face: Frame, text: string, y: number, color: Color3?, click: (button: Instance) -> ()): TextLabel
	local _, label = Kit.button({ Parent = face, Text = text, TextSize = T.Text.Small, Color = color, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, y),
		Size = UDim2.fromOffset(112, T.Tap), OnClick = click })
	return label
end

local function section(scroll: Instance, order: number, text: string, rarity: string?)
	local box = Kit.frame({ Parent = scroll, Name = "Section", Size = UDim2.new(1, -4, 0, 24), LayoutOrder = order })
	if rarity then
		Ui.rarityBadge(rarity, { Parent = box, Px = 20, Position = UDim2.fromOffset(2, 2) })
	end
	Kit.head({ Parent = box, Text = text, TextSize = T.Text.Head, Position = UDim2.fromOffset(if rarity then 28 else 2, 0), Size = UDim2.new(1, -30, 1, 0) })
end

local function buildRobux(body: Frame, data: { [string]: any }, keepY: number?)
	local layer: Instance = root or body
	local view = Ui.profile()
	local hiddenKeys = Kit.tbl(Kit.tbl(view.store).hidden)
	local tokens = Kit.tbl(data.tokens)
	local scroll = Kit.scroller({ Parent = body, Name = "Robux", Gap = 7 })
	local mine = tabId
	local function reload()
		if stillOn(mine, body) then
			local y = scroll.CanvasPosition.Y
			Kit.clear(body)
			robuxTab(body, y)
		end
	end
	Buy.onClosed(function()
		task.wait(2.5) -- the server grants from its receipt; give it a moment
		reload()
	end)
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end
	local products: { [string]: any } = {}
	for _, product in Kit.tbl(data.products) do
		if typeof(product) == "table" and typeof(product.key) == "string" then
			products[product.key] = product
		end
	end
	local function shown(entry: any): boolean
		return typeof(entry) == "table" and entry.hidden ~= true and hiddenKeys[entry.key] ~= true
	end
	if data.saved == false then
		local note = Kit.row(scroll, 40, nextOrder())
		Kit.text({ Parent = note, Text = "Saving is paused, so buying is closed. You can still look.", Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0) })
	end

	-- Game passes.
	section(scroll, nextOrder(), "GAME PASSES")
	for _, pass in Kit.tbl(data.passes) do
		if shown(pass) then
			local name = Kit.str(pass.name, "Pass")
			entryRow(scroll, nextOrder(), nil, name, { { text = Kit.str(pass.desc) } }, 48, function(face)
				if pass.owned == true then
					sideTag(face, "OWNED", true)
				elseif pass.forSale ~= true then
					sideTag(face, "COMING SOON")
				else
					local label = sideButton(face, "BUY", 8, nil, function()
						Buy.confirm(layer, { Name = name, Kind = "gamepass", Id = pass.passId, Intent = { kind = "gamepass", id = pass.key },
							Grants = { Kit.str(pass.desc), "A game pass: you buy it once and keep it." } })
					end)
					Buy.label(label, "gamepass", pass.passId)
				end
			end)
		end
	end

	-- Paid battle pass track.
	local paidPass = products.PaidPass
	if shown(paidPass) then
		section(scroll, nextOrder(), "BATTLE PASS")
		local owned = Kit.tbl(view.pass).paid == true
		local ends = Kit.num(Kit.tbl(view.season).ends)
		local lasts = if ends > 0 then "It lasts for this season, which ends on " .. Kit.date(ends) .. "." else "It lasts for this season."
		entryRow(scroll, nextOrder(), nil, Kit.str(paidPass.name, "Battle pass: paid track"), { { text = Kit.str(paidPass.desc) }, { text = lasts, quiet = true } }, 48, function(face)
			if owned then
				sideTag(face, "OWNED", true)
			elseif Kit.num(tokens.PaidPass) > 0 then
				sideButton(face, "USE TOKEN", 8, nil, function()
					Kit.confirm(layer, { Title = "Use your battle pass token?", Lines = { "It opens the paid reward track for this season.", lasts }, Yes = "USE IT", No = "CANCEL",
						OnYes = function()
							Kit.call(nil, "store.redeem", { kind = "pass" }, function(done)
								if done then
									Ui.toast("The paid track is open!")
								end
								reload()
							end)
						end })
				end)
			elseif paidPass.forSale ~= true then
				sideTag(face, "COMING SOON")
			else
				local label = sideButton(face, "BUY", 8, nil, function()
					Buy.confirm(layer, { Name = "the paid pass track", Kind = "product", Id = paidPass.productId, Intent = { kind = "pass" },
						Grants = { Kit.str(paidPass.desc), lasts .. " Unclaimed rewards are added for you when the season ends." } })
				end)
				Buy.label(label, "product", paidPass.productId)
			end
		end)
	end

	-- Single items: Divine first (Robux only), then Mythic and Legendary (also free to earn).
	local byRarity: { [string]: { any } } = { Divine = {}, Mythic = {}, Legendary = {} }
	for _, item in Kit.tbl(data.items) do
		if typeof(item) == "table" and byRarity[item.rarity] and shown(products[item.product]) then
			table.insert(byRarity[item.rarity], item)
		end
	end
	for _, rarity in { "Divine", "Mythic", "Legendary" } do
		local list = byRarity[rarity]
		table.sort(list, function(a, b)
			return Kit.str(a.name) < Kit.str(b.name)
		end)
		if #list > 0 then
			local product = products[list[1].product]
			local waiting = Kit.num(tokens[product.key])
			section(scroll, nextOrder(), string.upper(rarity) .. " ITEMS" .. (if rarity == "Divine" then ": ROBUX ONLY" else ""), rarity)
			if waiting > 0 then
				local note = Kit.row(scroll, 40, nextOrder(), { Color = T.Slime })
				Kit.text({ Parent = note, Text = string.format("You have %d %s item token%s. Pick the item you want below!", waiting, rarity, if waiting == 1 then "" else "s"),
					Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0) })
			end
			for _, item in list do
				local name = Kit.str(item.name, "?")
				local counter = "Beat it: " .. Kit.str(item.counter, "?")
				local lines = { { text = (TYPE_WORDS[item.type] or "ITEM") .. ". " .. Kit.str(item.desc) }, { text = counter, quiet = true }, { text = FREE_ROAD[rarity] or "", quiet = true } }
				local canBuy = item.owned ~= true and item.canBuy == true
				local shardPrice = Kit.num(item.shardPrice)
				local twoButtons = canBuy and shardPrice > 0
				if not canBuy and item.owned ~= true and typeof(item.reason) == "string" then
					table.insert(lines, { text = item.reason })
				end
				entryRow(scroll, nextOrder(), rarity, name, lines, if twoButtons then 104 else 48, function(face)
					if item.owned == true then
						sideTag(face, "OWNED", true)
						return
					elseif not canBuy then
						return
					end
					local grants = { "You own " .. name .. " forever and can pick it at the start of any round.", counter }
					if waiting > 0 then
						sideButton(face, "USE TOKEN", 8, nil, function()
							Kit.confirm(layer, { Title = "Use your token on " .. name .. "?", Lines = grants, Yes = "USE IT", No = "CANCEL",
								OnYes = function()
									Kit.call(nil, "store.redeem", { kind = "item", id = item.id }, function(done)
										if done then
											Ui.toast(name .. " is yours!")
										end
										reload()
									end)
								end })
						end)
					elseif item.forSale ~= true then
						sideTag(face, "COMING SOON")
					else
						local label = sideButton(face, "BUY", 8, nil, function()
							Buy.confirm(layer, { Name = name, Kind = "product", Id = product.productId, Intent = { kind = "item", id = item.id }, Grants = grants })
						end)
						Buy.label(label, "product", product.productId)
					end
					if shardPrice > 0 then
						sideButton(face, Kit.fmt(shardPrice) .. " SHARDS", if waiting > 0 or item.forSale == true then 62 else 40, T.Paper, function()
							Kit.confirm(layer, { Title = "Unlock " .. name .. " for " .. Kit.fmt(shardPrice) .. " shards?",
								Lines = { "You have " .. Kit.fmt(data.shards) .. " shards. No Robux needed.", counter }, Yes = "UNLOCK", No = "CANCEL",
								OnYes = function()
									Kit.call(nil, "shards.exchange", { kind = "item", id = item.id }, function(done)
										if done then
											Ui.toast(name .. " is yours!")
										end
										reload()
									end)
								end })
						end)
					end
				end)
			end
		end
	end
	if keepY and keepY > 0 then
		task.defer(function()
			if scroll.Parent then
				scroll.CanvasPosition = Vector2.new(0, keepY)
			end
		end)
	end
end

robuxTab = function(body: Frame, keepY: number?)
	local mine = tabId
	local status = Kit.status(body, "Fetching the price list...")
	Kit.fetch("store.get", nil, function(ok, data)
		if not stillOn(mine, body) then
			return
		end
		status:Destroy()
		if not ok then
			Kit.status(body, data, function()
				robuxTab(body, keepY)
			end)
			return
		end
		buildRobux(body, data, keepY)
	end)
end

function Screen.open(frame: Frame)
	root = frame
	local body = Kit.frame({ Parent = frame, Name = "Body", Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -54) })
	local pick = Kit.tabs({ Parent = frame, Names = { "COIN SHOP", "ROBUX" }, Width = 150, OnPick = function(index: number)
		tabId += 1
		Kit.clear(body)
		if index == 1 then
			coinTab(body)
		else
			robuxTab(body)
		end
	end })
	pick(1)
end

function Screen.close()
	tabId += 1
	root = nil
end

return Screen
