--!strict
-- What the mini-game screens in MiniGameModes and MiniGameModes2 share: types, keys and small drawing helpers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MiniGames = require(Shared:WaitForChild("MiniGames"))
local UITheme = require(Shared:WaitForChild("UITheme"))

local Key = Enum.KeyCode
local Parts = {}

-- Positions are parts of the stage: 0, 0 is the top left and 1, 1 the bottom right.
export type Context = {
	Stage: Frame,
	State: MiniGames.State,
	Color: ColorSequence, -- the app's rarity
	Calm: () -> boolean, -- the player asked for less motion
	Send: (value: number, at: number?) -> (MiniGames.Hit?, number?), -- `at` is only for games judged at set times
	Stick: () -> Vector2,
	Blip: (pitch: number) -> (),
}
export type Handle = {
	Update: (at: number, dt: number) -> (),
	Down: ((spot: Vector2) -> ())?,
	Move: ((spot: Vector2) -> ())?, -- also a mouse with no button held
	Up: ((spot: Vector2) -> ())?,
	Key: ((key: Enum.KeyCode, down: boolean) -> ())?,
}

Parts.LEFT_KEYS = { [Key.A] = true, [Key.Left] = true, [Key.DPadLeft] = true }
Parts.RIGHT_KEYS = { [Key.D] = true, [Key.Right] = true, [Key.DPadRight] = true }
Parts.UP_KEYS = { [Key.W] = true, [Key.Up] = true, [Key.DPadUp] = true }
Parts.DOWN_KEYS = { [Key.S] = true, [Key.Down] = true, [Key.DPadDown] = true }
Parts.GO_KEYS = { [Key.Space] = true, [Key.Return] = true, [Key.ButtonA] = true }
Parts.PAD_KEYS = {
	[Key.One] = 1, [Key.Two] = 2, [Key.Three] = 3, [Key.Four] = 4, [Key.Five] = 5,
	[Key.KeypadOne] = 1, [Key.KeypadTwo] = 2, [Key.KeypadThree] = 3, [Key.KeypadFour] = 4, [Key.KeypadFive] = 5,
}
Parts.NEXT_WAIT = 0.12 -- seconds between two rounds, so the eye can follow

function Parts.Label(parent: Instance, text: string, size: UDim2, pos: UDim2, color: Color3?, zIndex: number?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Size, l.Position = size, pos
	l.FontFace = UITheme.Font
	l.Text = text
	l.TextColor3 = color or UITheme.Text
	l.TextScaled = true
	l.ZIndex = zIndex or 2
	l.Parent = parent
	return l
end

function Parts.Box(parent: Instance, size: UDim2, pos: UDim2, fill: ColorSequence | Color3, round: number, edge: Color3?): (Frame, UIStroke)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size, f.Position = size, pos
	f.BorderSizePixel = 0
	f.Parent = parent
	if typeof(fill) == "ColorSequence" then
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 90
		gradient.Color = fill
		gradient.Parent = f
	else
		f.BackgroundColor3 = fill
	end
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(round, 0)
	corner.Parent = f
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = 3
	stroke.Color = edge or UITheme.Edge
	stroke.Parent = f
	return f, stroke
end

-- A picture that swells and fades where something just happened.
function Parts.Pop(ctx: Context, text: string, x: number, y: number)
	local l = Parts.Label(ctx.Stage, text, UDim2.fromScale(0.12, 0.24), UDim2.fromScale(x, y), nil, 8)
	TweenService:Create(l, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		TextTransparency = 1,
		Position = UDim2.fromScale(x, y - (if ctx.Calm() then 0 else 0.16)),
	}):Play()
	Debris:AddItem(l, 0.4)
end

function Parts.Bump(ctx: Context, gui: GuiObject, by: number)
	if ctx.Calm() then
		return
	end
	local scale = gui:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = gui
	scale.Scale = by
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

function Parts.AllDone(ctx: Context)
	ctx.Stage:ClearAllChildren()
	Parts.Label(ctx.Stage, "ALL DONE! 🎉", UDim2.fromScale(0.7, 0.3), UDim2.fromScale(0.5, 0.5), UITheme.Gold)
end

-- Calls back with each target as its time comes.
function Parts.Judge(targets: { MiniGames.Target }, at: number, callback: (MiniGames.Target) -> ()): (number) -> ()
	local index = 1
	while targets[index] and targets[index].At < at do
		index += 1 -- the player came back to a build that was already running
	end
	return function(now: number)
		while targets[index] and targets[index].At <= now do
			callback(targets[index])
			index += 1
		end
	end
end

return Parts
