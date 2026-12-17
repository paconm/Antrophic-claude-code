--!strict
-- UiTheme: every colour, font, size and layer number the UI may use ("Sticker Bomb",
-- docs/UI_STYLE.md). Screens reach it as Ui.Theme and Ui.Layers; nothing else holds a literal.

local Theme = {
	-- Tones and accents (the only colours; rarity colours come from Config.RarityColors).
	Ink = Color3.fromHex("1B1B2F"),
	Paper = Color3.fromHex("FFF8E7"),
	Desk = Color3.fromHex("2B2D52"),
	Slime = Color3.fromHex("7CE04A"),
	Alert = Color3.fromHex("FF5A1F"),
	White = Color3.fromHex("FFFFFF"), -- googly eyes only
	RarityFallback = Color3.fromHex("B8BDC7"), -- when Config has no colour for a rarity
	-- Fonts: one display, one body.
	Display = Enum.Font.FredokaOne,
	Body = Enum.Font.GothamMedium,
	-- Text sizes in design pixels. Small is the floor: nothing is ever drawn below it.
	Text = { Small = 14, Button = 16, Head = 18, Title = 22, Hero = 28, Shout = 38 },
	-- Outline and hard-shadow weights.
	Stroke = { Thin = 2, Mid = 3, Panel = 4 },
	Shadow = { Small = 3, Mid = 4, Panel = 5 },
	Corner = UDim.new(0, 4),
	Pill = UDim.new(1, 0),
	-- Spacing: everything sits on a 4 / 8 grid.
	Gap = 8,
	HalfGap = 4,
	Edge = 8, -- distance of HUD stickers from the safe-area edge
	Tap = 48, -- smallest touch target (design pixels)
	TapSmallScreen = 60, -- round HUD buttons: stays over 48 real pixels at the 0.85 scale floor
	Dim = 0.3, -- transparency of the Desk dimmer (70% opacity)
	-- Timings (seconds).
	Open = 0.25,
	Close = 0.15,
}

-- DisplayOrder of every ScreenGui, in one place. Higher draws on top.
--   FxFlash is created by FxKit with the literal 4; keep the two in step.
local Layers = {
	FxFlash = 4, -- full-bleed colour flash (effects)
	Blind = 5, -- the "screen off" sticker wall: under the HUD so the buttons stay visible
	Hud = 10, -- lives, timer, item button
	Feed = 11, -- kill feed, top-right
	DebuffTags = 12, -- what hit you, top-centre
	Lobby = 20, -- the lobby menu buttons
	Moments = 30, -- GRIEFED! banners, upper third
	RoundEnd = 35, -- the result card
	Spin = 40, -- round-start spin and pick
	MenuScreen = 45, -- the menu panel (an open screen survives the spin)
	Toasts = 80, -- short messages: over everything
}

return { Theme = Theme, Layers = Layers }
