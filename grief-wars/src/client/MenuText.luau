--!strict
-- MenuText: the data and text half of MenuKit (safe reads of server data, number, time and
-- date formatting, reward and error wording). Screens do not require this directly:
-- everything here is re-exported by MenuKit (see MenuKit.luau), the way Ui re-exports UiData.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ui = require(script.Parent.Ui)

local T = Ui.Theme
local Kit = {}

----------------------------------------------------------------------
-- Data and text
----------------------------------------------------------------------
local sharedCache: { [string]: any } = {}

function Kit.shared(name: string): any
	if sharedCache[name] ~= nil then
		return sharedCache[name]
	end
	local folder = ReplicatedStorage:WaitForChild("Shared", 10)
	local module = folder and folder:WaitForChild(name, 5)
	if module and module:IsA("ModuleScript") then
		local ok, result = pcall(require :: any, module)
		if ok and result ~= nil then
			sharedCache[name] = result
			return result
		end
		warn("GRIEF WARS menu: could not load", name, result)
	end
	return nil
end

function Kit.num(value: any, default: number?): number
	return if typeof(value) == "number" and value == value then value else (default or 0)
end

function Kit.str(value: any, default: string?): string
	return if typeof(value) == "string" then value else (default or "")
end

function Kit.tbl(value: any): { [any]: any }
	return if typeof(value) == "table" then value else {}
end

function Kit.fmt(value: any): string
	local n = math.floor(Kit.num(value) + 0.5)
	local text = tostring(math.abs(n))
	local out = ""
	while #text > 3 do
		out = "," .. string.sub(text, -3) .. out
		text = string.sub(text, 1, -4)
	end
	return (if n < 0 then "-" else "") .. text .. out
end

function Kit.percent(value: any): string
	return if typeof(value) == "number" then string.format("%.4g%%", value) else "?"
end

function Kit.timeLeft(seconds: any): string
	local s = math.max(0, math.floor(Kit.num(seconds)))
	if s < 60 then
		return "less than a minute"
	end
	local d, h, m = s // 86400, (s % 86400) // 3600, (s % 3600) // 60
	if d > 0 then
		return d .. "d " .. h .. "h"
	elseif h > 0 then
		return h .. "h " .. m .. "m"
	end
	return m .. "m"
end

local MONTHS = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }

function Kit.date(unix: any): string
	local ok, t: any = pcall(os.date, "!*t", math.floor(Kit.num(unix)))
	if ok and typeof(t) == "table" and t.day and t.month and t.year then
		return t.day .. " " .. (MONTHS[t.month] or "") .. " " .. t.year
	end
	return "soon"
end

function Kit.reward(reward: any): string
	if typeof(reward) ~= "table" then
		return "a surprise"
	end
	local defs = Kit.shared("GardenDefs")
	if defs and typeof(defs.describe) == "function" then
		local ok, text = pcall(defs.describe, reward)
		if ok and typeof(text) == "string" then
			return text
		end
	end
	return Kit.fmt(reward.amount or 1) .. " " .. Kit.str(reward.kind, "things")
end

function Kit.textHeight(text: string, width: number, size: number?, display: boolean?): number
	return Ui.textSize(text, size or 14, if display then T.Display else T.Body, width).Y + 2
end

function Kit.problem(data: any): string
	if typeof(data) == "string" and #data > 3 and data ~= "bad request" and data ~= "something went wrong" and not string.find(data, "nknown") then
		return string.sub(data, 1, 160)
	end
	return "That did not work. Try again in a moment."
end

return Kit
