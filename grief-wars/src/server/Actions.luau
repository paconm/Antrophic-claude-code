--!strict
-- One doorway for menu requests. Clients call Request:InvokeServer(action, args) and get
-- (ok, data) back. Every handler checks everything itself; nothing from a client is trusted.
--
--   Actions.register("garden.plant", function(player, args) return true, { ... } end)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Actions = {}

type Handler = (player: Player, args: { [string]: any }) -> (boolean, any)

local handlers: { [string]: Handler } = {}
local budget: { [Player]: { count: number, windowStart: number } } = {}
local MAX_PER_10S = 40

function Actions.register(name: string, handler: Handler)
	assert(handlers[name] == nil, "action registered twice: " .. name)
	handlers[name] = handler
end

function Actions.start()
	Remotes.request().OnServerInvoke = function(player: Player, name: any, args: any): (boolean, any)
		if typeof(name) ~= "string" then
			return false, "bad request"
		end
		local t = os.clock()
		local usage = budget[player]
		if not usage or t - usage.windowStart > 10 then
			usage = { count = 0, windowStart = t }
			budget[player] = usage
		end
		usage.count += 1
		if usage.count > MAX_PER_10S then
			return false, "slow down"
		end
		local handler = handlers[name]
		if not handler then
			return false, "unknown action"
		end
		local ok, success, data = pcall(handler, player, if typeof(args) == "table" then args else {})
		if not ok then
			warn("GRIEF WARS: action", name, "failed:", success)
			return false, "something went wrong"
		end
		return success == true, data
	end
	Players.PlayerRemoving:Connect(function(player)
		budget[player] = nil
	end)
end

return Actions
