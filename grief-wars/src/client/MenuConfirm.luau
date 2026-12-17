--!strict
-- MenuConfirm: the confirm sticker, the stack of pop-ups that Esc / gamepad B close first, and
-- gamepad focus. Screens do not require this directly: MenuKit re-exports it as Kit.confirm,
-- Kit.back, Kit.onBack and Kit.focusFirst (see MenuKit.luau for the descriptions).

local Ui = require(script.Parent.Ui)

local T = Ui.Theme
type Props = { [string]: any }

local MAX_CONFIRM = 330 -- tallest confirm sticker that still fits a 375 px high phone screen

local Confirm = {}

function Confirm.setup(Kit: any)
	-- Pop-ups that Esc / gamepad B close before the screen itself, newest last.
	local backStack: { () -> () } = {}

	function Kit.onBack(close: () -> ()): () -> ()
		table.insert(backStack, close)
		return function()
			local index = table.find(backStack, close)
			if index then
				table.remove(backStack, index)
			end
		end
	end

	function Kit.back(): boolean
		local close = table.remove(backStack)
		if close then
			pcall(close)
			return true
		end
		return false
	end

	-- Gamepad: put the selection on the first button in reading order (top row first, then left).
	function Kit.focusFirst(root: Instance)
		if Ui.Input.kind() ~= "pad" then
			return
		end
		local best: GuiObject? = nil
		for _, item in root:GetDescendants() do
			if item:IsA("TextButton") and item.Selectable and item:GetAttribute("Off") ~= true and item.AbsoluteSize.X > 0 then
				local p = item.AbsolutePosition
				if not best or p.Y < best.AbsolutePosition.Y - 8 or (math.abs(p.Y - best.AbsolutePosition.Y) <= 8 and p.X < best.AbsolutePosition.X) then
					best = item
				end
			end
		end
		Ui.Input.focus(best)
	end

	----------------------------------------------------------------------
	-- Confirm sticker
	----------------------------------------------------------------------
	function Kit.confirm(layer: Instance, o: Props): () -> ()
		local width: number = o.Width or 380
		local inner = width - 32
		local overlay = Kit.frame({ Parent = layer, Name = "Confirm", ZIndex = 50 })
		Ui.dimmer(overlay)
		-- 20 px up: the content box sits below the panel's title bar, the sticker centres on the screen.
		local holder, face = Ui.sticker({ Parent = overlay, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -20),
			Size = UDim2.fromOffset(width, 120), Tilt = -1.5, Mark = true })
		local before = Ui.Input.selected()
		local leave: (() -> ())? = nil
		local function close()
			if leave then
				leave()
				leave = nil
			end
			overlay:Destroy()
			if before and before:IsDescendantOf(game) then
				Ui.Input.focus(before)
			end
		end
		leave = Kit.onBack(close)
		overlay.Destroying:Connect(function()
			if leave then -- the screen was emptied under us: leave the back stack too
				leave()
				leave = nil
			end
		end)
		local title = Kit.str(o.Title)
		local y = 12
		local height = Kit.textHeight(title, inner - 26, T.Text.Title, true)
		Kit.head({ Parent = face, Text = title, TextSize = T.Text.Title, Wrap = true, YAlign = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(16, y), Size = UDim2.fromOffset(inner - 26, height) })
		y += height + 6
		for _, line in Kit.tbl(o.Lines) do
			local text = tostring(line)
			height = Kit.textHeight(text, inner)
			Kit.text({ Parent = face, Text = text, YAlign = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(16, y), Size = UDim2.fromOffset(inner, height) })
			y += height + 4
		end
		if o.Build then
			y = o.Build(face, y, inner, close) + 4
		end
		y += 6
		local both = o.No ~= nil
		local yesButton = Kit.button({ Parent = face, Name = "Yes", Text = o.Yes or "OK", Color = o.YesColor, Free = true, Size = UDim2.fromOffset(152, T.Tap), Tilt = -1,
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, if both then -82 else 0, 0, y),
			OnClick = function()
				close()
				if o.OnYes then
					o.OnYes()
				end
			end })
		local safeButton: GuiObject = yesButton
		if both then
			safeButton = Kit.button({ Parent = face, Name = "No", Text = o.No, Style = "quiet", Free = true, Size = UDim2.fromOffset(152, T.Tap), Tilt = 1,
				AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 82, 0, y), OnClick = close })
		end
		local total = y + 48 + 16
		holder.Size = UDim2.fromOffset(width, total)
		if total > MAX_CONFIRM then -- a very long sticker is shrunk rather than pushed off a phone screen
			local fit = Instance.new("UIScale")
			fit.Scale = MAX_CONFIRM / total
			fit.Parent = overlay
		end
		Ui.pop(holder)
		Ui.Input.focus(safeButton)
		return close
	end

end

return Confirm
