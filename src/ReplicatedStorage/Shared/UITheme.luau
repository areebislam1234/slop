--!strict
-- The one place HUD colors come from. Each color has a single meaning; see design/ui-style.md.
local hex = Color3.fromHex

local UITheme = {}

UITheme.Ink = hex("060a1c") -- text outlines and the darkest boxes
UITheme.Edge = hex("4f7dff") -- the thin lit edge around buttons, cards and boxes
UITheme.Neon = hex("35e6ff") -- glows and small tech details
UITheme.Text = hex("ffffff")
UITheme.Muted = hex("a9bde8") -- small print
UITheme.Gold = hex("ffd23f") -- VibeCoin amounts only
UITheme.Good = hex("58f05c") -- success flash
UITheme.Bad = hex("ff4b55") -- "not yet" flash
UITheme.Font = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy) -- anything to read
UITheme.TitleFont = Font.new("rbxasset://fonts/families/Sarpanch.json", Enum.FontWeight.Heavy) -- big titles and numbers; blotchy when small

-- top color, bottom color, and the light strip along the bottom that makes a button look switched on
local BUTTONS = {
	Go = { hex("3df07a"), hex("0b9a4c"), hex("b6ffd0") }, -- the next thing to do
	Reward = { hex("ffd84a"), hex("f08a12"), hex("fff3b0") }, -- earning or spending VibeCoin
	Stop = { hex("ff5a7a"), hex("c4123f"), hex("ffb3c4") }, -- close only
	Off = { hex("2b3a78"), hex("161f4c"), hex("4a78e0") }, -- can't do this yet
}

-- Left to right title bar colors, one per moment of the core loop
local HEADERS = {
	Choose = { hex("00b8f5"), hex("7a2dff") },
	Working = { hex("ff9a1f"), hex("ff2e7e") },
	Reward = { hex("ffe14a"), hex("ff9d1f") },
}

-- Card colors per tier (top, bottom), then the tier tag's. Green, gold and red stay free for go, coins and stop.
local TIERS: { [string]: { Color3 } } = {
	Common = { hex("27356f"), hex("131b44"), hex("4fd0ff"), hex("2c7dff") },
	Uncommon = { hex("1fa8a0"), hex("0f6470"), hex("5cf0dc"), hex("16a9a0") },
	Rare = { hex("a35bff"), hex("5a25c9"), hex("ff7be5"), hex("d92fc0") },
	Epic = { hex("f0479f"), hex("9b1b74"), hex("ff9bd0"), hex("e8418f") },
	Mythical = { hex("4f74ff"), hex("2636b0"), hex("9ab4ff"), hex("4a63f0") },
	Legendary = { hex("ff8a3d"), hex("b8420f"), hex("ffb87a"), hex("f0702a") },
	Exotic = { hex("35b8ff"), hex("7a3df0"), hex("7fe0ff"), hex("8a5bff") },
	Astronomical = { hex("3a3f9e"), hex("15163f"), hex("8f8bff"), hex("4b3fd0") },
	Celestial = { hex("8fc7ff"), hex("4a6fd0"), hex("dff1ff"), hex("7fb2ff") },
	Improbable = { hex("ff5ad1"), hex("4a22b8"), hex("ff9de6"), hex("a03df0") },
	Transcendental = { hex("ff6ad5"), hex("22a7ff"), hex("ffb0ec"), hex("5a8bff") },
}

export type ButtonKind = "Go" | "Reward" | "Stop" | "Off"
export type HeaderKind = "Choose" | "Working" | "Reward"

-- For a UIGradient with Rotation 90. The frame's BackgroundColor3 must be white, or the colors turn dark.
function UITheme.Button(kind: ButtonKind): ColorSequence
	local c = BUTTONS[kind]
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, c[1]),
		ColorSequenceKeypoint.new(0.9, c[2]),
		ColorSequenceKeypoint.new(0.905, c[3]),
		ColorSequenceKeypoint.new(1, c[3]),
	})
end

-- For a UIGradient with Rotation 0, also on a white background.
function UITheme.Header(kind: HeaderKind): ColorSequence
	local c = HEADERS[kind]
	return ColorSequence.new(c[1], c[2])
end

-- Dark glass, for the back of windows and panels. For a UIGradient with Rotation 90 on a white background.
UITheme.Glass = ColorSequence.new(hex("1b2660"), hex("0a0f2c"))

-- The light that runs around a window. For a UIGradient inside a white UIStroke; HudJuice turns the ones named "Neon".
UITheme.NeonEdge = ColorSequence.new({
	ColorSequenceKeypoint.new(0, hex("35e6ff")),
	ColorSequenceKeypoint.new(0.5, hex("8a4dff")),
	ColorSequenceKeypoint.new(1, hex("ff4fd8")),
})

-- For UIGradients with Rotation 90: the card, then its tier tag.
function UITheme.Tier(tierName: string): (ColorSequence, ColorSequence)
	local c = TIERS[tierName]
	return ColorSequence.new(c[1], c[2]), ColorSequence.new(c[3], c[4])
end

return UITheme
