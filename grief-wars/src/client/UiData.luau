--!strict
-- UiData: the data half of the UI kit (shared Config and Items, remotes, the profile cache).
-- Screens do not require this directly: everything here is re-exported by Ui (see Ui.luau).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sfx = require(script.Parent.Sfx)
local Theme = require(script.Parent.UiTheme).Theme

local player = Players.LocalPlayer
local Data = {}

local sharedFolder = ReplicatedStorage:WaitForChild("Shared", 30)
local function load(name: string): any
	local module = sharedFolder and sharedFolder:WaitForChild(name, 10)
	if module and module:IsA("ModuleScript") then
		local ok, result = pcall(require :: any, module)
		if ok then
			return result
		end
		warn("GRIEF WARS UI: could not load", name, result)
	end
	return nil
end

Data.Config = (load("Config") or {}) :: { [string]: any }
local Items = load("Items")
local rarityColors: { [string]: Color3 } = Data.Config.RarityColors or {}

function Data.rarityColor(rarity: string): Color3
	return rarityColors[rarity] or rarityColors.Common or Theme.RarityFallback
end

function Data.item(id: any): { [string]: any }?
	if Items and typeof(id) == "string" and id ~= "" then
		return Items.byId[id]
	end
	return nil
end

local function remote(name: string): Instance?
	local folder = ReplicatedStorage:WaitForChild("Remotes", 30)
	local found = folder and folder:WaitForChild(name, 15)
	if not found then
		warn("GRIEF WARS UI: remote not found:", name)
	end
	return found
end

function Data.onRemote(name: string, fn: (...any) -> ())
	task.spawn(function()
		local event = remote(name)
		if event and event:IsA("RemoteEvent") then
			event.OnClientEvent:Connect(fn)
		end
	end)
end

function Data.fire(name: string, ...: any)
	local event = remote(name)
	if event and event:IsA("RemoteEvent") then
		event:FireServer(...)
	end
end

function Data.request(action: string, args: { [string]: any }?): (boolean, any)
	local fn = remote("Request")
	if not fn or not fn:IsA("RemoteFunction") then
		return false, "Not connected yet"
	end
	local called, ok, data = pcall(fn.InvokeServer, fn, action, args or {})
	if not called then
		return false, "Something went wrong. Try again."
	end
	return ok == true, data
end

local profile: { [string]: any } = {}
local profileListeners: { (view: { [string]: any }) -> () } = {}

function Data.profile(): { [string]: any }
	return profile
end

function Data.onProfile(fn: (view: { [string]: any }) -> ()): () -> ()
	table.insert(profileListeners, fn)
	if next(profile) ~= nil then
		task.spawn(fn, profile)
	end
	return function()
		local index = table.find(profileListeners, fn)
		if index then
			table.remove(profileListeners, index)
		end
	end
end

function Data.reduced(): boolean
	local settings = profile.settings
	return typeof(settings) == "table" and settings.reducedEffects == true
end

function Data.serverNow(): number
	return workspace:GetServerTimeNow()
end

function Data.secondsLeft(attribute: string): number
	local value = player:GetAttribute(attribute)
	if typeof(value) ~= "number" then
		return 0
	end
	return math.max(0, value - workspace:GetServerTimeNow())
end

Data.onRemote("Profile", function(view)
	if typeof(view) ~= "table" then
		return
	end
	profile = view
	local settings = view.settings
	-- SOUND EFFECTS and MUSIC switches (and the volumes, if the profile ever carries them).
	Sfx.applySettings(if typeof(settings) == "table" then settings else {})
	for _, fn in table.clone(profileListeners) do
		task.spawn(fn, view)
	end
end)

return Data
