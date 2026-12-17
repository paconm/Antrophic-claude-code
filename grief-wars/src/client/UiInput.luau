--!strict
-- UiInput: which input the player used LAST (never guessed from the screen size), so prompts
-- and focus follow the hands. Re-exported by Ui as Ui.Input.
--
--   Input.kind() -> "touch" | "keys" | "pad"
--   Input.onChange(fn) -> disconnect       fn(kind) now and on every change
--   Input.hint(keysText, padText) -> string   "" on touch: a touch button needs no prompt
--   Input.focus(button?)                   gamepad only: move the selection there (nil clears it)
--   Input.selected() -> GuiObject?

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Input = {}

local kind = "touch"
local listeners: { (kind: string) -> () } = {}

local function classify(inputType: Enum.UserInputType): string?
	if inputType == Enum.UserInputType.Touch then
		return "touch"
	elseif string.sub(inputType.Name, 1, 7) == "Gamepad" then
		return "pad"
	elseif inputType == Enum.UserInputType.Keyboard or string.sub(inputType.Name, 1, 5) == "Mouse" then
		return "keys"
	end
	return nil -- gyro, focus, text input: keep what we had
end

local function set(inputType: Enum.UserInputType)
	local now = classify(inputType)
	if not now or now == kind then
		return
	end
	kind = now
	if now ~= "pad" then
		-- A finger or a mouse took over: drop the gamepad selection box.
		pcall(function()
			GuiService.SelectedObject = nil
		end)
	end
	for _, fn in table.clone(listeners) do
		task.spawn(fn, now)
	end
end

function Input.kind(): string
	return kind
end

function Input.onChange(fn: (kind: string) -> ()): () -> ()
	table.insert(listeners, fn)
	task.spawn(fn, kind)
	return function()
		local index = table.find(listeners, fn)
		if index then
			table.remove(listeners, index)
		end
	end
end

function Input.hint(keysText: string, padText: string): string
	return if kind == "keys" then keysText elseif kind == "pad" then padText else ""
end

function Input.focus(target: GuiObject?)
	if kind ~= "pad" and target ~= nil then
		return
	end
	pcall(function()
		GuiService.SelectedObject = target
	end)
end

function Input.selected(): GuiObject?
	local ok, object = pcall(function()
		return GuiService.SelectedObject
	end)
	return if ok then object else nil
end

-- Before the first input there is nothing to go on but what is plugged in.
do
	local ok, last = pcall(function()
		return UserInputService:GetLastInputType()
	end)
	local first = if ok then classify(last) else nil
	kind = first or (if UserInputService.TouchEnabled then "touch" elseif UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then "pad" else "keys")
	pcall(function()
		UserInputService.LastInputTypeChanged:Connect(set)
	end)
end

return Input
