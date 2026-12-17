--!strict
--[[
MenuBuy: the one road to a Robux purchase (docs/STORE.md, section 3). Used by the shop, the
capsule screen and the battle pass.

	Buy.confirm(layer, {
		Name = "Legendary Pass",          what is bought
		Grants = { "exactly what it gives", "How to beat it: ..." },
		Intent = { kind = "gamepass", id = "LegendaryPass" },     the store.intent arguments
		Kind = "gamepass" | "product", Id = robloxId from store.get,
		Build = optional rows under the text (the capsule odds table),
	})

Steps, always in this order:
  1. our own confirm sticker: "Buy X for R$ N?" with exactly what is granted   [BUY] [CANCEL]
  2. store.intent: the server checks everything and answers with the Roblox id
  3. only then Roblox's own prompt (PromptGamePassPurchase / PromptProductPurchase)
The server grants the purchase from its receipt handler; nothing here gives anything.

The price is read from Roblox (GetProductInfo) for display only. When Roblox has not answered,
the sticker says that Roblox shows the price before paying. No timers, no "limited", no stock
counts and no discount words are ever drawn here.

	Buy.price(kind, id, done)     done(price or nil), cached
	Buy.onClosed(fn)              fn() after a Roblox purchase prompt closes (this screen only)
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local Ui = require(script.Parent.Ui)
local Kit = require(script.Parent.MenuKit)

local player = Players.LocalPlayer
local Buy = {}

local prices: { [string]: number | boolean } = {}
local waiting: { [string]: { (number?) -> () } } = {}

function Buy.cached(kind: string, id: any): number?
	local price = prices[kind .. Kit.num(id)]
	return if typeof(price) == "number" then price else nil
end

function Buy.price(kind: string, id: any, done: (number?) -> ())
	local robloxId = Kit.num(id)
	local key = kind .. robloxId
	if robloxId <= 0 or prices[key] ~= nil then
		done(Buy.cached(kind, id))
		return
	end
	if waiting[key] then
		table.insert(waiting[key], done)
		return
	end
	waiting[key] = { done }
	task.spawn(function()
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(robloxId, if kind == "gamepass" then Enum.InfoType.GamePass else Enum.InfoType.Product)
		end)
		local price = if ok and typeof(info) == "table" and typeof(info.PriceInRobux) == "number" then info.PriceInRobux else nil
		prices[key] = if price then price else false
		local list = waiting[key] or {}
		waiting[key] = nil
		for _, fn in list do
			task.spawn(fn, price)
		end
	end)
end

-- Writes "R$ 399" on a buy button once Roblox has told us the price.
function Buy.label(label: TextLabel, kind: string, id: any, prefix: string?)
	Buy.price(kind, id, function(price)
		if price and label.Parent then
			label.Text = (prefix or "") .. "R$ " .. Kit.fmt(price)
		end
	end)
end

local closedFn: (() -> ())? = nil
local closedSession = 0

function Buy.onClosed(fn: () -> ())
	closedFn, closedSession = fn, Kit.session()
end

local function promptClosed()
	local fn = closedFn
	if fn and Kit.alive(closedSession) then
		task.spawn(fn)
	end
end
pcall(function()
	MarketplaceService.PromptProductPurchaseFinished:Connect(promptClosed)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(promptClosed)
end)

function Buy.confirm(layer: Instance, o: { [string]: any })
	local name = Kit.str(o.Name, "this")
	local kind = Kit.str(o.Kind, "product")
	local price = Buy.cached(kind, o.Id)
	local lines = table.clone(Kit.tbl(o.Grants))
	if not price then
		table.insert(lines, "Roblox shows the price before you pay.")
	end
	table.insert(lines, "Robux is real money. Ask a grown-up first.")
	Kit.confirm(layer, {
		Title = if price then "Buy " .. name .. " for R$ " .. Kit.fmt(price) .. "?" else "Buy " .. name .. "?",
		Lines = lines, Build = o.Build, Width = o.Width or 400, Yes = "BUY", No = "CANCEL",
		OnYes = function()
			Kit.call(nil, "store.intent", o.Intent, function(ok, data)
				if not ok or typeof(data) ~= "table" then
					return
				end
				local robloxId = Kit.num(data.robloxId, Kit.num(o.Id))
				if robloxId <= 0 then
					Ui.toast("Coming soon!")
					return
				end
				local opened = pcall(function()
					if data.prompt == "gamepass" then
						MarketplaceService:PromptGamePassPurchase(player, robloxId)
					else
						MarketplaceService:PromptProductPurchase(player, robloxId)
					end
				end)
				if not opened then
					Ui.toast("Roblox could not open the purchase window. Nothing was charged.")
				end
			end)
		end,
	})
end

return Buy
