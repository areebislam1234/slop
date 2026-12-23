--!strict
-- The one place HUD colors come from. Each color has a single meaning; see design/ui-style.md.
local hex = Color3.fromHex

local UITheme = {}

UITheme.Ink = hex("0f1016") -- every outline
UITheme.Text = hex("ffffff")
UITheme.Muted = hex("a9b0c3") -- small print
UITheme.Gold = hex("ffd23f") -- VibeCoin amounts only
UITheme.Good = hex("58f05c") -- success flash
UITheme.Bad = hex("ff4b55") -- "not yet" flash
UITheme.Font = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy)

-- top color, bottom color, and the darker lip that makes a button look 3D
local BUTTONS = {
	Go = { hex("7dff5a"), hex("2fc728"), hex("15761a") }, -- the next thing to do
	Reward = { hex("ffe75c"), hex("ffb01f"), hex("b06a00") }, -- earning or spending VibeCoin
	Stop = { hex("ff6b6b"), hex("e02436"), hex("8c0f1e") }, -- close only
	Off = { hex("5b6172"), hex("474c5b"), hex("2d303b") }, -- can't do this yet
}

-- Left to right title bar colors, one per moment of the core loop
local HEADERS = {
	Choose = { hex("22c1ff"), hex("7a4dff") },
	Working = { hex("ffb02e"), hex("ff5b2e") },
	Reward = { hex("ffe14a"), hex("ff9d1f") },
}

-- Card colors per tier (top, bottom), then the tier tag's. Green, gold and red stay free for go, coins and stop.
local TIERS: { [string]: { Color3 } } = {
	Common = { hex("4b5264"), hex("363b49"), hex("4fd0ff"), hex("2c7dff") },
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
		ColorSequenceKeypoint.new(0.82, c[2]),
		ColorSequenceKeypoint.new(0.825, c[3]),
		ColorSequenceKeypoint.new(1, c[3]),
	})
end

-- For a UIGradient with Rotation 0, also on a white background.
function UITheme.Header(kind: HeaderKind): ColorSequence
	local c = HEADERS[kind]
	return ColorSequence.new(c[1], c[2])
end

-- For UIGradients with Rotation 90: the card, then its tier tag.
function UITheme.Tier(tierName: string): (ColorSequence, ColorSequence)
	local c = TIERS[tierName]
	return ColorSequence.new(c[1], c[2]), ColorSequence.new(c[3], c[4])
end

return UITheme
