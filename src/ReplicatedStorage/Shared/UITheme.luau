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

return UITheme
