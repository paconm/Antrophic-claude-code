--!strict
-- UiToast: short messages, one at a time, top-centre in the third HUD row (under the timer and
-- the debuff tags), queued. Re-exported by Ui as Ui.toast; hold them with Ui.toastHold = true
-- while something needs the whole screen (the spin cards) or the same strip (a grief moment).

local Sfx = require(script.Parent.Sfx)

local Toast = {}

function Toast.setup(Ui: any): (text: string) -> ()
	local Theme = Ui.Theme
	local gui: Frame? = nil
	local queue: { string } = {}
	local busy = false

	local function nextToast()
		if Ui.toastHold then
			busy = true
			task.delay(0.5, nextToast)
			return
		end
		local text = table.remove(queue, 1)
		if not text then
			busy = false
			return
		end
		busy = true
		local root = gui or Ui.screenGui("GW_Toasts", Ui.Layers.Toasts)
		gui = root
		local size = Ui.textSize(text, Theme.Text.Small, Theme.Body, 300)
		local holder, face = Ui.sticker({
			Parent = root, Name = "Toast", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 84),
			Size = UDim2.fromOffset(size.X + 32, size.Y + 16), Tilt = if #queue % 2 == 0 then -1.5 else 1.5, Padding = Theme.Gap,
		})
		Ui.label({ Parent = face, Text = text, Body = true, Wrap = true })
		Ui.pop(holder)
		Sfx.vary("toast")
		task.delay(if #queue > 0 then 2 else math.clamp(#text * 0.06, 2.5, 6), function()
			Ui.fadeOut(holder, Theme.Close, true)
			task.delay(Theme.Close + 0.05, nextToast)
		end)
	end

	return function(text: string)
		if #queue < 5 then
			table.insert(queue, text)
		end
		if not busy then
			nextToast()
		end
	end
end

return Toast
