--!strict
--[[
ScreenCapsules: random cosmetics, with the real odds always on the same view as the buttons.

Tab CAPSULES (content box 564 x 292):
  y  54..238  one card per capsule (Goofy for coins; Mega for Robux, not drawn at all where the
              policy check hides it): name, price, the FULL odds table (chance per rarity and
              chance of one named cosmetic) and the open buttons
  y 240..292  plain lines: no pity, no bonus, ten opens are ten separate tries, and how many
              shards a duplicate of each rarity turns into
  Opening plays a short reveal (wobble, squash, pop; a quick fade with reduced effects) and then
  shows every result: NEW, or DUPLICATE with the shards it turned into.
Tab PICK ONE: the shard exchange. Every cosmetic at its fixed shard and coin price (no luck),
  with WEAR / TAKE OFF for owned ones.

Actions: store.get, capsule.open, store.intent (through MenuBuy), store.redeem { kind = "capsules" },
shards.exchange { kind = "cosmetic" }, cosmetic.buy, cosmetic.equip.
]]

local Ui = require(script.Parent.Ui)
local Kit = require(script.Parent.MenuKit)
local Buy = require(script.Parent.MenuBuy)
local Sfx = require(script.Parent.Sfx)

local T = Ui.Theme
local Screen = {}

local RARITIES = { "Common", "Rare", "Epic", "Legendary" }
local root: Frame? = nil
local tabId = 0
local showTab: (body: Frame, index: number, keepY: number?) -> ()

local function rarities(): { string }
	local defs = Kit.shared("StoreDefs")
	return if defs and typeof(defs.CosmeticRarities) == "table" then defs.CosmeticRarities else RARITIES
end

local function oddsTable(parent: Instance, capsule: { [string]: any }, width: number, position: UDim2): Frame
	local rows = {}
	local odds, each = Kit.tbl(capsule.odds), Kit.tbl(capsule.chanceEach)
	for _, rarity in rarities() do
		table.insert(rows, { rarity = rarity, cells = { rarity, Kit.percent(odds[rarity]), Kit.percent(each[rarity]) } })
	end
	return Kit.table({ Parent = parent, Name = "Odds", Position = position, Width = width, Widths = { width - 120, 56, 64 }, RowHeight = 18,
		Header = { "", "Chance", "Each one" }, Rows = rows })
end

local function dupeLine(dupes: { [string]: any }): string
	local parts = {}
	for _, rarity in rarities() do
		table.insert(parts, rarity .. " " .. Kit.fmt(dupes[rarity]))
	end
	return "Already own what you rolled? You get shards instead: " .. table.concat(parts, ", ") .. "."
end

----------------------------------------------------------------------
-- Reveal
----------------------------------------------------------------------
local function showResults(overlay: Frame, result: { [string]: any }, done: () -> ())
	local results: { any } = Kit.tbl(result.results)
	local count = math.clamp(#results, 1, 10)
	local perRow = math.min(count, 5)
	local lines = math.ceil(count / 5)
	local width = math.max(300, perRow * 106 + 24)
	local holder, face = Ui.sticker({ Parent = overlay, Name = "Results", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(width, 44 + lines * 84 + 24 + 62), Tilt = 1, Mark = true })
	Kit.head({ Parent = face, Text = "YOU GOT", TextSize = T.Text.Title, XAlign = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 24) })
	local startX = (width - (perRow * 106 - 6)) / 2
	for i = 1, count do
		local entry = Kit.tbl(results[i])
		local rarity = Kit.str(entry.rarity, "Common")
		local duplicate = entry.duplicate == true
		local tile, tileFace = Ui.sticker({ Parent = face, Name = "Result" .. i, Stroke = T.Stroke.Mid, Shadow = T.Shadow.Small, Tilt = if i % 2 == 0 then 1.5 else -1.5,
			Position = UDim2.fromOffset(startX + ((i - 1) % 5) * 106, 42 + ((i - 1) // 5) * 84), Size = UDim2.fromOffset(100, 76) })
		Ui.rarityBadge(rarity, { Parent = tileFace, Px = 18, Position = UDim2.fromOffset(4, 4) })
		Kit.head({ Parent = tileFace, Text = Kit.str(entry.name, "?"), TextSize = T.Text.Small, Wrap = true, YAlign = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(26, 4), Size = UDim2.new(1, -30, 0, 34) })
		if duplicate then
			Kit.text({ Parent = tileFace, Text = "Duplicate\n+" .. Kit.fmt(entry.shards) .. " shards", Color = T.Desk, XAlign = Enum.TextXAlignment.Center,
				Position = UDim2.new(0, 0, 1, -36), Size = UDim2.new(1, 0, 0, 34) })
		else
			Kit.tag({ Parent = tileFace, Text = "NEW!", Color = T.Slime, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3) })
		end
		Ui.pop(tile, 0.05 + (i - 1) * 0.05)
	end
	local total = Kit.num(result.shardsTotal)
	Kit.text({ Parent = face, Text = if total > 0 then "Duplicates turned into " .. Kit.fmt(total) .. " shards." else "No duplicates this time.", Wrap = false,
		XAlign = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 42 + lines * 84), Size = UDim2.new(1, 0, 0, 18) })
	Kit.button({ Parent = face, Text = "OK", Free = true, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(140, T.Tap), OnClick = function()
		overlay:Destroy()
		done()
	end })
	Ui.pop(holder)
	Sfx.vary("ui_pop")
end

-- A lighter cousin of the round spin: the capsule wobbles, squashes, and pops open as the best
-- rarity's own shape in its own colour. Reduced effects: straight to the results.
local function reveal(layer: Instance, result: { [string]: any }, done: () -> ())
	local overlay = Kit.frame({ Parent = layer, Name = "Reveal", ZIndex = 60 })
	Ui.dimmer(overlay)
	if Ui.reduced() then
		showResults(overlay, result, done)
		return
	end
	local order = Kit.tbl(Ui.Config.Rarities)
	local best, bestTier = "Common", 0
	for _, entry in Kit.tbl(result.results) do
		local tier = table.find(order, Kit.tbl(entry).rarity) or 0
		if tier > bestTier then
			best, bestTier = entry.rarity, tier
		end
	end
	local centre = UDim2.fromScale(0.5, 0.5)
	local capsule = Ui.hex({ Parent = overlay, Px = 96, Color = T.Paper, AnchorPoint = Vector2.new(0.5, 0.5), Position = centre })
	local squash = Instance.new("UIScale")
	squash.Parent = capsule
	task.spawn(function()
		Sfx.vary("spin_wobble")
		for i = 1, 6 do
			Ui.tween(capsule, 0.07, { Rotation = (if i % 2 == 0 then 1 else -1) * (5 + i * 2) }, Enum.EasingStyle.Sine)
			task.wait(0.07)
		end
		if not overlay.Parent then
			return
		end
		Sfx.vary("spin_squash")
		Ui.tween(capsule, 0.08, { Rotation = 0 })
		Ui.tween(squash, 0.1, { Scale = 0.6 })
		task.wait(0.11)
		if not overlay.Parent then
			return
		end
		capsule:Destroy()
		Sfx.vary("spin_slam")
		Sfx.vary("capsule_reveal") -- on the open, same frame as the lid pop
		local burst = Ui.rarityBadge(best, { Parent = overlay, Px = 110, AnchorPoint = Vector2.new(0.5, 0.5), Position = centre })
		Ui.pop(burst)
		task.wait(0.45)
		if not overlay.Parent then
			return
		end
		burst:Destroy()
		showResults(overlay, result, done)
	end)
end

----------------------------------------------------------------------
-- Tab 1: the capsules
----------------------------------------------------------------------
local function capsuleTab(body: Frame, data: { [string]: any })
	local layer: Instance = root or body
	local mine = tabId
	local function reload()
		if mine == tabId and body.Parent then
			showTab(body, 1)
		end
	end
	Buy.onClosed(function()
		task.wait(2.5)
		reload()
	end)
	local view = Ui.profile()
	local storeView = Kit.tbl(view.store)
	local hiddenKeys = Kit.tbl(storeView.hidden)
	local capsules = Kit.tbl(data.capsules)
	local dupes = Kit.tbl(data.duplicateShards)
	local coin, robux = Kit.tbl(capsules.coin), Kit.tbl(capsules.robux)
	local showCoin = capsules.coin ~= nil and coin.hidden ~= true and storeView.hideCoinCapsule ~= true
	local showRobux = capsules.robux ~= nil and robux.hidden ~= true and data.restricted ~= true
	local products: { [string]: any } = {}
	for _, product in Kit.tbl(data.products) do
		if typeof(product) == "table" and product.hidden ~= true and hiddenKeys[product.key] ~= true then
			products[product.key] = product
		end
	end

	local function open(button: Instance, kind: string, count: number)
		Kit.call(button, "capsule.open", { kind = kind, count = count }, function(ok, result)
			if ok and typeof(result) == "table" then
				reveal(layer, result, reload)
			end
		end)
	end

	local function card(capsule: { [string]: any }, x: number, width: number, tilt: number, priceLine: string): Frame
		local _, face = Ui.sticker({ Parent = body, Name = Kit.str(capsule.kind, "Capsule"), Position = UDim2.fromOffset(x, 4), Size = UDim2.fromOffset(width, 174), Tilt = tilt })
		Kit.head({ Parent = face, Text = string.upper(Kit.str(capsule.name, "Capsule")), TextSize = T.Text.Button, Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(width - 20, 22) })
		Kit.text({ Parent = face, Text = priceLine, Wrap = false, Color = T.Desk, XAlign = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(10, 6), Size = UDim2.fromOffset(width - 20, 18) })
		oddsTable(face, capsule, width - 16, UDim2.fromOffset(8, 28))
		local buttons = Kit.frame({ Parent = face, Name = "Buttons", Position = UDim2.fromOffset(8, 122), Size = UDim2.new(1, -16, 0, 48) })
		Kit.list(buttons, true, 6, Enum.HorizontalAlignment.Center)
		return buttons
	end

	local coinWidth = if showRobux then 236 else 320
	if showCoin then
		local price = Kit.num(coin.coinPrice)
		local buttons = card(coin, if showRobux then 2 else 122, coinWidth, -1, Kit.fmt(price) .. " coins")
		local most = math.max(1, math.floor(Kit.num(coin.maxPerOpen, 1)))
		for order, count in { 1, 10 } do
			if count <= most then
				Kit.button({ Parent = buttons, Text = "OPEN " .. count, TextSize = T.Text.Button, LayoutOrder = order,
					Size = UDim2.fromOffset(104, T.Tap), OnClick = function(button: Instance)
						if count == 1 then
							open(button, "coin", count)
							return
						end
						-- A bigger spend asks first.
						Kit.confirm(layer, { Title = "Open " .. count .. " capsules?", Yes = "OPEN " .. count, No = "CANCEL",
							Lines = { string.format("That costs %s coins. You get %d random cosmetics. The chances are on the card.", Kit.fmt(price * count), count) },
							OnYes = function()
								open(button, "coin", count)
							end })
					end })
			end
		end
	end
	if showRobux then
		local owned = math.floor(Kit.num(robux.owned))
		local buttons = card(robux, if showCoin then 246 else 124, 316, 1, "You have " .. Kit.fmt(owned))
		local most = math.max(1, math.floor(Kit.num(robux.maxPerOpen, 1)))
		local order = 0
		if owned >= 1 then
			order += 1
			Kit.button({ Parent = buttons, Text = "OPEN 1", TextSize = T.Text.Small, LayoutOrder = order, Size = UDim2.fromOffset(64, T.Tap), OnClick = function(button: Instance)
				open(button, "robux", 1)
			end })
		end
		local many = math.min(owned, most)
		if many >= 2 then
			order += 1
			Kit.button({ Parent = buttons, Text = "OPEN " .. many, TextSize = T.Text.Small, LayoutOrder = order, Size = UDim2.fromOffset(66, T.Tap), OnClick = function(button: Instance)
				open(button, "robux", many)
			end })
		end
		for _, key in { "CapsuleRobux1", "CapsuleRobux10" } do
			local product = products[key]
			if product then
				order += 1
				local amount = math.max(1, math.floor(Kit.num(product.capsules, 1)))
				if product.forSale ~= true then
					Kit.tag({ Parent = buttons, Text = if amount == 1 then "COMING SOON" else "x" .. amount .. " SOON", LayoutOrder = order })
				else
					local _, label = Kit.button({ Parent = buttons, Text = "BUY " .. amount, TextSize = T.Text.Small, Color = T.Paper, LayoutOrder = order, Size = UDim2.fromOffset(96, T.Tap),
						OnClick = function()
							Buy.confirm(layer, { Name = Kit.str(product.name, "Mega Capsule"), Kind = "product", Id = product.productId, Width = 420,
								Intent = { kind = "capsule", id = key },
								Grants = { string.format("You get %d Mega Capsule%s to open whenever you like. Each one gives one random cosmetic with these chances:", amount, if amount == 1 then "" else "s"), dupeLine(dupes) },
								Build = function(face: Frame, y: number, inner: number): number
									local odds = oddsTable(face, robux, inner, UDim2.fromOffset(16, y))
									return y + odds.Size.Y.Offset
								end })
						end })
					Buy.label(label, "product", product.productId, amount .. " for ") -- the amount stays on the button
				end
			end
		end
	elseif Kit.num(storeView.capsules) > 0 and data.restricted == true then
		-- Mega Capsules that reached an account that may not open paid random items: swap them.
		local value = Kit.num(data.capsuleShardValue)
		local _, face = Ui.sticker({ Parent = body, Name = "Swap", Position = UDim2.fromOffset(246, 4), Size = UDim2.fromOffset(316, 174), Tilt = 1, Padding = 10 })
		Kit.text({ Parent = face, Text = string.format("You have %d Mega Capsule%s that cannot be opened on this account. Swap each one for %d shards and pick the cosmetics you like instead.",
			Kit.num(storeView.capsules), if Kit.num(storeView.capsules) == 1 then "" else "s", value), YAlign = Enum.TextYAlignment.Top, Size = UDim2.new(1, 0, 0, 100) })
		Kit.button({ Parent = face, Text = "SWAP FOR SHARDS", TextSize = T.Text.Button, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(190, T.Tap),
			OnClick = function(button: Instance)
				Kit.call(button, "store.redeem", { kind = "capsules" }, function(ok, result)
					if ok and typeof(result) == "table" then
						Ui.toast("Swapped for " .. Kit.fmt(result.shardsGiven) .. " shards!")
					end
					reload()
				end)
			end })
	end
	if not showCoin and not showRobux then
		Kit.text({ Parent = body, Text = "Capsules are not available on this account. Tap PICK ONE to choose cosmetics at fixed prices instead.",
			XAlign = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(40, 60), Size = UDim2.new(1, -80, 0, 60) })
	end
	-- The whole explanation must be readable: it shrinks a little (never below 11) rather than cut off.
	Kit.fit(Kit.text({ Parent = body, Color = T.Desk, YAlign = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(6, 181), Size = UDim2.new(1, -12, 0, 56),
		Text = "Today only trails can be worn; other prizes are kept and become wearable in a later update. Rarity is rolled first; every cosmetic of that rarity is equally likely. No pity: ten opens are ten separate tries. " .. dupeLine(dupes) }))
end

----------------------------------------------------------------------
-- Tab 2: pick one at a fixed price
----------------------------------------------------------------------
local function pickTab(body: Frame, data: { [string]: any }, keepY: number?)
	local layer: Instance = root or body
	local mine = tabId
	local defs = Kit.shared("StoreDefs")
	local scroll = Kit.scroller({ Parent = body, Name = "Cosmetics", Gap = 6 })
	local cosmetics = Kit.tbl(data.cosmetics)
	local owned, equipped = Kit.tbl(cosmetics.owned), Kit.tbl(cosmetics.equipped)
	local shardPrices, coinPrices = Kit.tbl(data.cosmeticShardPrice), Kit.tbl(data.cosmeticCoinPrice)
	local function reload()
		if mine == tabId and body.Parent then
			showTab(body, 2, scroll.CanvasPosition.Y)
		end
	end
	local function act(button: Instance?, action: string, args: { [string]: any }, message: string)
		Kit.call(button, action, args, function(ok)
			if ok then
				Ui.toast(message)
			end
			reload()
		end)
	end
	local order = 0
	Kit.text({ Parent = scroll, Text = "Fixed prices, no luck. You have " .. Kit.fmt(data.shards) .. " shards and " .. Kit.fmt(data.coins) .. " coins.", Wrap = false, Color = T.Desk,
		Size = UDim2.new(1, -4, 0, 18), LayoutOrder = 0 })
	task.spawn(function()
		for _, category in Kit.tbl(defs and defs.Categories) :: { string } do
			order += 1
			Kit.head({ Parent = scroll, Text = string.upper(Kit.str(Kit.tbl(defs.CategoryNames)[category], category)), TextSize = T.Text.Head, Size = UDim2.new(1, -4, 0, 24), LayoutOrder = order })
			for _, cosmetic in Kit.tbl(defs.Cosmetics) do
				local has = owned[cosmetic.id] == true or (cosmetic.source == "vip" and cosmetics.vipTrail == true)
				if cosmetic.category == category and (has or cosmetic.source == nil) then
					order += 1
					local name, rarity = Kit.str(cosmetic.name, "?"), Kit.str(cosmetic.rarity, "Common")
					local face = Kit.row(scroll, 56, order)
					Ui.rarityBadge(rarity, { Parent = face, Px = 20, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0) })
					Kit.head({ Parent = face, Text = name, TextSize = T.Text.Small, Wrap = true, Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -290, 1, 0) })
					local side = Kit.frame({ Parent = face, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(240, T.Tap) })
					Kit.list(side, true, 6, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
					local live = Kit.tbl(defs.LiveCategories)[category] == true
					if not live then
						-- Not wearable yet: nothing to buy and nothing to equip, said plainly.
						if has then
							Kit.tag({ Parent = side, Text = "OWNED", Color = T.Slime, LayoutOrder = 1 })
						end
						Kit.tag({ Parent = side, Text = if has then "WEAR IT IN A LATER UPDATE" else "COMING SOON", LayoutOrder = 2 })
					elseif has then
						local wearing = equipped[category] == cosmetic.id
						Kit.tag({ Parent = side, Text = if wearing then "WEARING" else "OWNED", Color = T.Slime, LayoutOrder = 1 })
						Kit.button({ Parent = side, Text = if wearing then "TAKE OFF" else "WEAR", TextSize = T.Text.Small, Color = T.Paper, Size = UDim2.fromOffset(104, T.Tap), LayoutOrder = 2,
							OnClick = function(button: Instance)
								if wearing then
									act(button, "cosmetic.equip", { id = "", category = category }, name .. " is off.")
								else
									act(button, "cosmetic.equip", { id = cosmetic.id }, "You are wearing " .. name .. "!")
								end
							end })
					else
						local shards, coins = Kit.num(shardPrices[rarity]), Kit.num(coinPrices[rarity])
						local function offer(price: number, word: string, action: string, args: { [string]: any }, slot: number)
							if price > 0 then
								Kit.button({ Parent = side, Text = Kit.fmt(price) .. " " .. string.upper(word), TextSize = T.Text.Small, Color = T.Paper, Size = UDim2.fromOffset(116, T.Tap), LayoutOrder = slot,
									OnClick = function()
										Kit.confirm(layer, { Title = string.format("Get %s for %s %s?", name, Kit.fmt(price), word), Yes = "GET IT", No = "CANCEL",
											Lines = { "A cosmetic: it changes how things look, never how a round plays." },
											OnYes = function()
												act(nil, action, args, name .. " is yours!")
											end })
									end })
							end
						end
						offer(shards, "shards", "shards.exchange", { kind = "cosmetic", id = cosmetic.id }, 1)
						offer(coins, "coins", "cosmetic.buy", { id = cosmetic.id, currency = "coins" }, 2)
					end
				end
			end
			task.wait()
			if mine ~= tabId or not scroll.Parent then
				return
			end
		end
		if keepY and keepY > 0 and scroll.Parent then
			task.wait()
			scroll.CanvasPosition = Vector2.new(0, keepY)
		end
	end)
end

showTab = function(body: Frame, index: number, keepY: number?)
	tabId += 1
	local mine = tabId
	Kit.clear(body)
	local status = Kit.status(body, "Shaking the capsule machine...")
	Kit.fetch("store.get", nil, function(ok, data)
		if mine ~= tabId or not body.Parent then
			return
		end
		status:Destroy()
		if not ok then
			Kit.status(body, data, function()
				showTab(body, index, keepY)
			end)
		elseif index == 1 then
			capsuleTab(body, data)
		else
			pickTab(body, data, keepY)
		end
	end)
end

function Screen.open(frame: Frame)
	root = frame
	local body = Kit.frame({ Parent = frame, Name = "Body", Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -54) })
	local pick = Kit.tabs({ Parent = frame, Names = { "CAPSULES", "PICK ONE" }, Width = 150, OnPick = function(index: number)
		showTab(body, index)
	end })
	pick(1)
end

function Screen.close()
	tabId += 1
	root = nil
end

return Screen
