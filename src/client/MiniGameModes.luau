--!strict
-- The screens of the mini-games in Shared.MiniGames, except Squash (BugSquash draws that one itself).
-- Each game is played differently: steer, hold and let go, ride, copy, drag, search, swipe.
-- Show only. Every move goes through ctx.Send, and the server keeps the real score.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Kit = require(Shared:WaitForChild("UIKit"))
local MiniGames = require(Shared:WaitForChild("MiniGames"))
local UITheme = require(Shared:WaitForChild("UITheme"))

local Key = Enum.KeyCode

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

-- Shapes and colors go together, so nobody has to tell colors apart.
local SHAPES = {
	{ Glyph = "▲", Big = 1.45, Color = Color3.fromHex("ff5ad1") },
	{ Glyph = "■", Big = 1.45, Color = Color3.fromHex("35c6ff") },
	{ Glyph = "●", Big = 1.45, Color = Color3.fromHex("ff9a1f") },
	{ Glyph = "★", Big = 1, Color = Color3.fromHex("a56bff") },
	{ Glyph = "◆", Big = 1.25, Color = Color3.fromHex("1fd6b4") },
}
local GOOD_THINGS = { "⭐", "💾", "💎", "🍕", "🎁" }
local FALLING_BUGS = { "🐛", "🐞", "🕷️" }
local PAIRS = { -- almost the same
	{ "🙂", "🙃" }, { "😺", "😸" }, { "🌕", "🌝" }, { "🔒", "🔓" }, { "⭐", "🌟" }, { "📁", "📂" }, { "🐻", "🧸" }, { "🍎", "🍅" },
	{ "🚗", "🚙" }, { "🐶", "🐺" }, { "🔋", "🪫" }, { "📱", "📲" }, { "😀", "😃" }, { "🐸", "🐢" }, { "🤖", "👾" }, { "🕐", "🕑" },
}
local COLUMNS = { [6] = 3, [8] = 4, [12] = 6, [15] = 5, [18] = 6, [24] = 8 }
local BUGS = { "🐛", "🐞", "🕷️", "🦟", "🪳", "🐜", "🪲", "🦗" }
local FEATURES = { "🚀", "🎨", "🎁", "💡", "🔔", "🌈", "🎮", "📷" }

local LEFT_KEYS = { [Key.A] = true, [Key.Left] = true, [Key.DPadLeft] = true }
local RIGHT_KEYS = { [Key.D] = true, [Key.Right] = true, [Key.DPadRight] = true }
local UP_KEYS = { [Key.W] = true, [Key.Up] = true, [Key.DPadUp] = true }
local DOWN_KEYS = { [Key.S] = true, [Key.Down] = true, [Key.DPadDown] = true }
local GO_KEYS = { [Key.Space] = true, [Key.Return] = true, [Key.ButtonA] = true }
local PAD_KEYS = {
	[Key.One] = 1, [Key.Two] = 2, [Key.Three] = 3, [Key.Four] = 4, [Key.Five] = 5,
	[Key.KeypadOne] = 1, [Key.KeypadTwo] = 2, [Key.KeypadThree] = 3, [Key.KeypadFour] = 4, [Key.KeypadFive] = 5,
}
local PAD_BUTTONS = { Key.ButtonX, Key.ButtonY, Key.ButtonB, Key.ButtonA }

local NEXT_WAIT = 0.12 -- seconds between two rounds, so the eye can follow

local function label(parent: Instance, text: string, size: UDim2, pos: UDim2, color: Color3?, zIndex: number?): TextLabel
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

local function box(parent: Instance, size: UDim2, pos: UDim2, fill: ColorSequence | Color3, round: number, edge: Color3?): (Frame, UIStroke)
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
local function pop(ctx: Context, text: string, x: number, y: number)
	local l = label(ctx.Stage, text, UDim2.fromScale(0.12, 0.24), UDim2.fromScale(x, y), nil, 8)
	TweenService:Create(l, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		TextTransparency = 1,
		Position = UDim2.fromScale(x, y - (if ctx.Calm() then 0 else 0.16)),
	}):Play()
	Debris:AddItem(l, 0.4)
end

local function bump(ctx: Context, gui: GuiObject, by: number)
	if ctx.Calm() then
		return
	end
	local scale = gui:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = gui
	scale.Scale = by
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

local function allDone(ctx: Context)
	ctx.Stage:ClearAllChildren()
	label(ctx.Stage, "ALL DONE! 🎉", UDim2.fromScale(0.7, 0.3), UDim2.fromScale(0.5, 0.5), UITheme.Gold)
end

-- Calls back with each target as its time comes.
local function judge(targets: { MiniGames.Target }, at: number, callback: (MiniGames.Target) -> ()): (number) -> ()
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

local Games: { [string]: (ctx: Context, at: number) -> Handle } = {}

-- STEER: move the laptop under the good things, away from the bugs.
function Games.Catch(ctx, start)
	local stage, level = ctx.Stage, ctx.State.Level
	local targets = ctx.State.Plan.Targets :: { MiniGames.Target }
	local FLOOR, SPEED = 0.86, 1.35
	box(stage, UDim2.fromScale(1, 0.012), UDim2.fromScale(0.5, 0.975), UITheme.Edge, 0.5).BackgroundTransparency = 0.4
	local laptop, laptopEdge = box(stage, UDim2.fromScale(level.Width * 2, 0.17), UDim2.fromScale(0.5, FLOOR), ctx.Color, 0.25, UITheme.Neon)
	laptop.ZIndex = 4
	label(laptop, "💻", UDim2.fromScale(0.9, 1.25), UDim2.fromScale(0.5, 0.4), nil, 5)
	local arrows = label(stage, "◀  MOVE  ▶", UDim2.fromScale(0.3, 0.13), UDim2.fromScale(0.5, 0.62), UITheme.Gold)

	local x, moved, left, right = 0.5, false, false, false
	local shown: { [number]: TextLabel } = {}
	local check = judge(targets, start, function(target)
		if not moved then
			return -- not playing never costs anything
		end
		local hit = ctx.Send(x, target.At)
		if hit == "Friend" then
			pop(ctx, "💥", target.X, FLOOR - 0.08)
			laptopEdge.Color = UITheme.Bad
		elseif hit == "Perfect" or hit == "Good" then
			pop(ctx, "✨", target.X, FLOOR - 0.08)
			laptopEdge.Color = UITheme.Good
			bump(ctx, laptop, 1.15)
		end
		TweenService:Create(laptopEdge, TweenInfo.new(0.4), { Color = UITheme.Neon }):Play()
	end)
	local function steer(to: number)
		x = math.clamp(to, 0.05, 0.95)
		moved = true
		arrows.Visible = false
	end
	return {
		Down = function(spot)
			steer(spot.X)
		end,
		Move = function(spot)
			steer(spot.X)
		end,
		Key = function(key, down)
			if LEFT_KEYS[key] then
				left = down
			elseif RIGHT_KEYS[key] then
				right = down
			end
		end,
		Update = function(at, dt)
			local push = (if right then 1 else 0) - (if left then 1 else 0) + ctx.Stick().X
			if push ~= 0 then
				steer(x + math.clamp(push, -1, 1) * SPEED * dt)
			end
			laptop.Position = UDim2.fromScale(x, FLOOR)
			check(at)
			for i, target in targets do
				local done = 1 - (target.At - at) / level.Fall
				local thing = shown[i]
				if done < 0 or done > 1 then
					if thing then
						thing:Destroy()
						shown[i] = nil
					end
					continue
				end
				if not thing then
					thing = label(stage, if target.Bad then FALLING_BUGS[i % #FALLING_BUGS + 1] else GOOD_THINGS[i % #GOOD_THINGS + 1], UDim2.fromScale(0.09, 0.2), UDim2.new(), nil, 3)
					shown[i] = thing
				end
				thing.Position = UDim2.fromScale(target.X, -0.08 + done * (FLOOR + 0.02))
				thing.Rotation = if ctx.Calm() then 0 else math.sin(at * 7 + i) * 14
			end
		end,
	}
end

-- HOLD AND LET GO: fill the tank, stop inside the gold zone.
function Games.Launch(ctx)
	local stage, state, level = ctx.Stage, ctx.State, ctx.State.Level
	local rounds = state.Plan.Rounds :: { MiniGames.Round }
	local bar, barEdge = box(stage, UDim2.fromScale(0.88, 0.26), UDim2.fromScale(0.5, 0.72), UITheme.Glass, 0.3)
	local fill = box(bar, UDim2.fromScale(0, 0.8), UDim2.fromScale(0, 0.5), UITheme.Header("Working"), 0.3, UITheme.Neon)
	fill.AnchorPoint = Vector2.new(0, 0.5)
	local zone = box(bar, UDim2.fromScale(level.Zone * 2, 1.15), UDim2.fromScale(0.7, 0.5), UITheme.Gold, 0.12, UITheme.Text)
	zone.BackgroundTransparency = 0.35
	zone.ZIndex = 3
	local rocket = label(stage, "🚀", UDim2.fromScale(0.14, 0.36), UDim2.fromScale(0.06, 0.3), nil, 5)
	rocket.Rotation = 45
	local tip = label(bar, "HOLD!", UDim2.fromScale(0.3, 0.6), UDim2.fromScale(0.18, 0.5), UITheme.Text, 4)
	if Kit.OnController() then
		Kit.ButtonIcon(bar, Key.ButtonA, 56).Position = UDim2.fromScale(0.05, 0.5)
	end

	local heldAt: number?, now = nil, 0
	local shown, showAt = 0, 0
	local function hold()
		if heldAt or shown ~= state.Next then
			return
		end
		heldAt = now
		tip.Visible = false
		ctx.Send(1, now)
	end
	local function letGo()
		if not heldAt then
			return
		end
		heldAt = nil
		local hit = ctx.Send(0, now)
		local good = hit == "Perfect" or hit == "Good"
		barEdge.Color = if good then UITheme.Good else UITheme.Bad
		TweenService:Create(barEdge, TweenInfo.new(0.4), { Color = UITheme.Edge }):Play()
		local x = rocket.Position.X.Scale
		if good then
			local flying = rocket:Clone()
			flying.Rotation = 0
			flying.Parent = stage
			TweenService:Create(flying, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(x, -0.4) }):Play()
			Debris:AddItem(flying, 0.5)
		else
			pop(ctx, "💨", x, 0.34)
		end
		showAt = now + NEXT_WAIT * 2
	end
	return {
		Down = hold,
		Up = letGo,
		Key = function(key, down)
			if GO_KEYS[key] then
				if down then
					hold()
				else
					letGo()
				end
			end
		end,
		Update = function(at)
			now = at
			if shown ~= state.Next and at >= showAt then
				shown = state.Next
				local round = rounds[shown]
				if not round then
					allDone(ctx)
					return
				end
				zone.Position = UDim2.fromScale(round.Goal :: number, 0.5)
			end
			if not rounds[shown] then
				return
			end
			local power = if heldAt then (at - heldAt) / level.Fill elseif at < showAt then fill.Size.X.Scale else 0
			fill.Size = UDim2.fromScale(math.clamp(power, 0, 1), 0.8)
			local shake = if heldAt and not ctx.Calm() then math.sin(at * 60) * 0.004 * (1 + power * 2) else 0
			rocket.Position = UDim2.fromScale(0.06 + math.clamp(power, 0, 1) * 0.88 + shake, 0.36)
			if power > 1.06 then
				letGo() -- too full
			end
		end,
	}
end

-- FLOAT: hold to climb, let go to sink, stay inside the wave.
function Games.Ride(ctx, start)
	local stage, level = ctx.Stage, ctx.State.Level
	local wave = ctx.State.Plan.Wave :: { number }
	local PIECES, SHIP_X, SECONDS_WIDE, PUSH, MAX_SPEED = 36, 0.22, 3, 2.6, 1.15
	local pieces: { Frame } = {}
	for i = 1, PIECES do
		local piece, edge = box(stage, UDim2.fromScale(1 / PIECES + 0.004, level.Width * 2), UDim2.fromScale((i - 0.5) / PIECES, 0.5), ctx.Color, 0.2)
		edge:Destroy()
		piece.BackgroundTransparency = 0.45
		pieces[i] = piece
	end
	local ship = label(stage, "🛸", UDim2.fromScale(0.1, 0.24), UDim2.fromScale(SHIP_X, 0.5), nil, 5)
	local tip = label(stage, "⬆ HOLD", UDim2.fromScale(0.16, 0.13), UDim2.fromScale(SHIP_X, 0.92), UITheme.Gold, 6)

	local height, speed, holding, started = 0.5, 0, false, false
	local check = judge(ctx.State.Plan.Targets :: { MiniGames.Target }, start, function(target)
		if started then
			ctx.Send(height, target.At)
		end
	end)
	local function hold(on: boolean)
		holding = on
		if on then
			started = true
			tip.Visible = false
		end
	end
	return {
		Down = function()
			hold(true)
		end,
		Up = function()
			hold(false)
		end,
		Key = function(key, down)
			if GO_KEYS[key] or UP_KEYS[key] then
				hold(down)
			end
		end,
		Update = function(at, dt)
			local middle = MiniGames.WaveAt(wave, at)
			if started then
				speed = math.clamp(speed + (if holding then PUSH else -PUSH) * dt, -MAX_SPEED, MAX_SPEED)
				height += speed * dt
				if height < 0.03 or height > 0.97 then
					height, speed = math.clamp(height, 0.03, 0.97), 0
				end
			else
				height = middle -- flies by itself until the player takes over
			end
			local on = math.abs(height - middle) <= level.Width
			for i, piece in pieces do
				local x = (i - 0.5) / PIECES
				piece.Position = UDim2.fromScale(x, 1 - MiniGames.WaveAt(wave, at + (x - SHIP_X) * SECONDS_WIDE))
				piece.BackgroundTransparency = if x < SHIP_X then 0.75 elseif on then 0.35 else 0.55
			end
			ship.Position = UDim2.fromScale(SHIP_X, 1 - height)
			ship.Rotation = if ctx.Calm() then 0 else -speed * 22
			ship.TextTransparency = if on then 0 else 0.35
			check(at)
		end,
	}
end

-- REMEMBER: watch the pads light up, then repeat them.
function Games.Copy(ctx)
	local stage, state, level = ctx.Stage, ctx.State, ctx.State.Level
	local rounds = state.Plan.Rounds :: { MiniGames.Round }
	local pads: { { Frame: Frame, Edge: UIStroke } } = {}
	for i = 1, 4 do
		local shape = SHAPES[i]
		local pad, edge = box(stage, UDim2.fromScale(0.21, 0.66), UDim2.fromScale(0.125 + (i - 1) * 0.25, 0.62), shape.Color, 0.14, UITheme.Text)
		label(pad, shape.Glyph, UDim2.fromScale(0.6 * shape.Big, 0.55 * shape.Big), UDim2.fromScale(0.5, 0.45))
		if Kit.OnController() then
			Kit.ButtonIcon(pad, PAD_BUTTONS[i], 48).Position = UDim2.fromScale(0.5, 0.84)
		end
		pads[i] = { Frame = pad, Edge = edge }
	end
	local tip = label(stage, "", UDim2.fromScale(0.5, 0.15), UDim2.fromScale(0.3, 0.12), UITheme.Gold)
	local dots = label(stage, "", UDim2.fromScale(0.4, 0.15), UDim2.fromScale(0.78, 0.12), UITheme.Neon)

	local now, shown, showAt, lastLit = 0, 0, 0, 0
	local flash: { [number]: number } = {} -- pads the player just pressed, until when they stay lit
	local function watching(): boolean
		local round = rounds[shown]
		return round == nil or now < showAt + #(round.Pads :: { number }) * level.Show
	end
	local function press(pad: number)
		if shown ~= state.Next or watching() then
			return
		end
		ctx.Blip(0.8 + pad * 0.2)
		flash[pad] = now + 0.15
		bump(ctx, pads[pad].Frame, 0.9)
		local hit = ctx.Send(pad)
		if hit == "Miss" then
			pop(ctx, "❌", pads[pad].Frame.Position.X.Scale, 0.55)
		end
	end
	return {
		Down = function(spot)
			if spot.Y > 0.24 then
				press(math.clamp(math.ceil(spot.X * 4), 1, 4))
			end
		end,
		Key = function(key, down)
			local pad = PAD_KEYS[key] or table.find(PAD_BUTTONS, key)
			if down and pad and pad <= 4 then
				press(pad)
			end
		end,
		Update = function(at)
			now = at
			if shown ~= state.Next then
				shown, showAt, lastLit = state.Next, at + 0.35, 0
				if not rounds[shown] then
					allDone(ctx)
				end
			end
			local round = rounds[shown]
			if not round then
				return
			end
			local code = round.Pads :: { number }
			local lit = 0
			if watching() then
				local step = (at - showAt) / level.Show
				if step >= 0 and step % 1 < 0.72 then
					lit = code[math.floor(step) + 1]
				end
				if step >= 0 and math.floor(step) + 1 ~= lastLit then
					lastLit = math.floor(step) + 1
					ctx.Blip(0.8 + code[lastLit] * 0.2)
				end
				tip.Text = "👀 WATCH..."
				dots.Text = string.rep("○", #code)
			else
				tip.Text = "👉 YOUR TURN!"
				dots.Text = string.rep("●", state.Step - 1) .. string.rep("○", #code - state.Step + 1)
			end
			for i, pad in pads do
				local bright = i == lit or (flash[i] or 0) > at
				pad.Frame.BackgroundColor3 = if bright then SHAPES[i].Color:Lerp(Color3.new(1, 1, 1), 0.45) else SHAPES[i].Color:Lerp(UITheme.Ink, 0.6)
				pad.Edge.Color = if bright then UITheme.Text else SHAPES[i].Color
				pad.Edge.Thickness = if bright then 6 else 3
			end
		end,
	}
end

-- DRAG: pull each cable to the socket with the same shape.
function Games.Plug(ctx)
	local stage, state = ctx.Stage, ctx.State
	local rounds = state.Plan.Rounds :: { MiniGames.Round }
	local count = state.Level.Cables
	local LEFT_X, RIGHT_X = 0.09, 0.91
	local tall = math.min(0.27, 0.86 / count)
	local board: Frame? = nil
	local loose: Frame? = nil -- the cable in the player's hand
	local grabbed: number? = nil
	local cursor, useCursor = 1, false
	local sockets: { UIStroke }, plugs: { UIStroke } = {}, {}
	local hand = Vector2.new(LEFT_X, 0.5)
	local now, shown, showAt = 0, 0, 0

	local function rowY(i: number): number
		return (i - 0.5) / count
	end
	local function nearest(spot: Vector2): number
		return math.clamp(math.ceil(spot.Y * count), 1, count)
	end
	local function cable(line: Frame, from: Vector2, to: Vector2)
		local size = stage.AbsoluteSize
		local way = (to - from) * size
		line.Size = UDim2.fromOffset(way.Magnitude, 16)
		line.Position = UDim2.fromScale((from.X + to.X) / 2, (from.Y + to.Y) / 2)
		line.Rotation = math.deg(math.atan2(way.Y, way.X))
	end
	local function newCable(color: Color3): Frame
		local line = box(board :: Frame, UDim2.new(), UDim2.new(), color, 0.5, UITheme.Ink)
		line.ZIndex = 4
		return line
	end
	local function shapeOf(plug: number): number
		return ((rounds[shown] :: any).Left :: { number })[plug]
	end
	local function drop()
		if loose then
			loose:Destroy()
		end
		loose, grabbed = nil, nil
	end
	local function grab(plug: number)
		if shown ~= state.Next or state.Linked[plug] then
			return
		end
		drop()
		grabbed = plug
		loose = newCable(SHAPES[shapeOf(plug)].Color)
		hand = Vector2.new(LEFT_X + 0.08, rowY(plug))
	end
	local function connect(socket: number)
		local plug = grabbed
		if not plug or shown ~= state.Next then
			return
		end
		drop()
		local color = SHAPES[shapeOf(plug)].Color
		local hit = ctx.Send(plug * 10 + socket)
		if hit == "Good" or hit == "Perfect" then
			cable(newCable(color), Vector2.new(LEFT_X, rowY(plug)), Vector2.new(RIGHT_X, rowY(socket)))
			pop(ctx, "⚡", RIGHT_X - 0.08, rowY(socket))
			plugs[plug].Color, sockets[socket].Color = UITheme.Good, UITheme.Good
			if hit == "Perfect" then
				showAt = now + 0.25
			end
		elseif hit == "Miss" then
			pop(ctx, "❌", RIGHT_X - 0.08, rowY(socket))
		end
	end
	local function firstLoose(): number?
		for i = 1, count do
			if not state.Linked[i] then
				return i
			end
		end
		return nil
	end
	local function build()
		if board then
			board:Destroy()
		end
		loose, grabbed = nil, nil
		local round = rounds[shown]
		if not round then
			allDone(ctx)
			return
		end
		local host = Instance.new("Frame")
		host.BackgroundTransparency = 1
		host.Size = UDim2.fromScale(1, 1)
		host.Parent = stage
		board = host
		for side, shapes in { round.Left :: { number }, round.Right :: { number } } do
			for i, id in shapes do
				local shape = SHAPES[id]
				local piece, edge = box(host, UDim2.fromScale(0.15, tall), UDim2.fromScale(if side == 1 then LEFT_X else RIGHT_X, rowY(i)), if side == 1 then shape.Color else UITheme.Ink, 0.3, shape.Color)
				piece.ZIndex = 5
				label(piece, shape.Glyph, UDim2.fromScale(0.7 * shape.Big, 0.75 * shape.Big), UDim2.fromScale(0.5, 0.5), if side == 1 then UITheme.Text else shape.Color, 6)
				if side == 1 then
					plugs[i] = edge
				else
					sockets[i] = edge
				end
			end
		end
	end
	return {
		Down = function(spot)
			if spot.X < 0.35 then
				grab(nearest(spot))
			elseif spot.X > 0.65 then
				connect(nearest(spot)) -- two taps work as well as a drag
			end
		end,
		Move = function(spot)
			if grabbed then
				hand = spot
			end
		end,
		Up = function(spot)
			if grabbed and spot.X > 0.65 then
				connect(nearest(spot))
			elseif grabbed and spot.X > 0.35 then
				drop() -- let go in the middle
			end
		end,
		Key = function(key, down)
			if not down then
				return
			end
			local direct = PAD_KEYS[key]
			if UP_KEYS[key] or DOWN_KEYS[key] then
				useCursor = true
				cursor = (cursor - 1 + (if DOWN_KEYS[key] then 1 else -1)) % count + 1
			elseif (direct and direct <= count) or GO_KEYS[key] then
				useCursor = true
				cursor = direct or cursor
				local plug = grabbed or firstLoose()
				if plug then
					if not grabbed then
						grab(plug)
					end
					connect(cursor)
				end
			end
		end,
		Update = function(at)
			now = at
			if shown ~= state.Next and at >= showAt then
				shown = state.Next
				build()
			end
			if not rounds[shown] or shown ~= state.Next then
				return
			end
			if (useCursor or Kit.OnController()) and not grabbed then
				local plug = firstLoose()
				if plug then
					grab(plug)
				end
			end
			if useCursor and grabbed then
				hand = Vector2.new(RIGHT_X - 0.1, rowY(cursor))
			end
			if loose and grabbed then
				cable(loose, Vector2.new(LEFT_X, rowY(grabbed)), hand)
			end
		end,
	}
end

-- SEARCH: one picture is different.
function Games.Find(ctx)
	local stage, state = ctx.Stage, ctx.State
	local rounds = state.Plan.Rounds :: { MiniGames.Round }
	local cells: number = state.Level.Cells
	local columns = COLUMNS[cells]
	local rows = cells / columns
	local tiles: { { Frame: Frame, Edge: UIStroke, Picture: TextLabel } } = {}
	local wide = math.min(0.94 / columns, 0.2)
	for i = 1, cells do
		local column, row = (i - 1) % columns, math.floor((i - 1) / columns)
		local tile, edge = box(stage, UDim2.fromScale(wide * 0.92, 0.92 / rows), UDim2.fromScale(0.5 + (column - (columns - 1) / 2) * wide, (row + 0.5) / rows), UITheme.Button("Off"), 0.16)
		tiles[i] = { Frame = tile, Edge = edge, Picture = label(tile, "", UDim2.fromScale(0.82, 0.82), UDim2.fromScale(0.5, 0.48)) }
	end
	local now, shown, showAt = 0, 0, 0
	local cursor, useCursor = 1, false
	local function choose(cell: number)
		if shown ~= state.Next then
			return
		end
		local answer = rounds[shown].Answer :: number
		local hit = ctx.Send(cell)
		if not hit then
			return
		end
		tiles[cell].Edge.Color = if hit == "Perfect" then UITheme.Good else UITheme.Bad
		tiles[answer].Edge.Color = UITheme.Good
		bump(ctx, tiles[answer].Frame, 1.25)
		showAt = now + (if hit == "Perfect" then NEXT_WAIT else 0.35) -- after a mistake, time to see where it was
	end
	return {
		Down = function(spot)
			local column = math.floor((spot.X - 0.5) / wide + columns / 2)
			local row = math.floor(spot.Y * rows)
			if column >= 0 and column < columns and row >= 0 and row < rows then
				choose(row * columns + column + 1)
			end
		end,
		Key = function(key, down)
			if not down then
				return
			end
			local step = if LEFT_KEYS[key] then -1 elseif RIGHT_KEYS[key] then 1 elseif UP_KEYS[key] then -columns elseif DOWN_KEYS[key] then columns else 0
			if step ~= 0 then
				useCursor = true
				cursor = (cursor - 1 + step) % cells + 1
			elseif GO_KEYS[key] and (useCursor or Kit.OnController()) then
				choose(cursor)
			end
		end,
		Update = function(at)
			now = at
			if shown ~= state.Next and at >= showAt then
				shown = state.Next
				local round = rounds[shown]
				if not round then
					allDone(ctx)
					return
				end
				local pair = PAIRS[round.Look :: number]
				for i, tile in tiles do
					tile.Picture.Text = if i == round.Answer then pair[2] else pair[1]
				end
			end
			if shown == state.Next and rounds[shown] then
				for i, tile in tiles do
					tile.Edge.Color = if i == cursor and (useCursor or Kit.OnController()) then UITheme.Gold else UITheme.Edge
				end
			end
		end,
	}
end

-- SWIPE: bugs to one side, features to the other. Watch out when the sides swap!
function Games.Sort(ctx)
	local stage, state = ctx.Stage, ctx.State
	local rounds = state.Plan.Rounds :: { MiniGames.Round }
	local CARD_Y, FAR = 0.5, 0.13
	local sides: { { Frame: Frame, Edge: UIStroke, Name: TextLabel, Arrow: TextLabel } } = {}
	for i = 1, 2 do
		local side, edge = box(stage, UDim2.fromScale(0.25, 0.9), UDim2.fromScale(if i == 1 then 0.135 else 0.865, 0.5), UITheme.Glass, 0.12)
		sides[i] = {
			Frame = side,
			Edge = edge,
			Name = label(side, "", UDim2.fromScale(0.9, 0.26), UDim2.fromScale(0.5, 0.4)),
			Arrow = label(side, if i == 1 then "◀" else "▶", UDim2.fromScale(0.4, 0.24), UDim2.fromScale(0.5, 0.7)),
		}
		if Kit.OnController() then
			Kit.ButtonIcon(side, if i == 1 then Key.ButtonX else Key.ButtonB, 48).Position = UDim2.fromScale(0.5, 0.16)
		end
	end
	local card = box(stage, UDim2.fromScale(0.24, 0.84), UDim2.fromScale(0.5, CARD_Y), ctx.Color, 0.12, UITheme.Text)
	card.ZIndex = 5
	local picture = label(card, "", UDim2.fromScale(0.78, 0.7), UDim2.fromScale(0.5, 0.5), nil, 6)

	local now, shown, showAt = 0, 0, 0
	local from: number?, pulled = nil, 0
	local function choose(side: number)
		if shown ~= state.Next then
			return
		end
		from = nil
		local hit = ctx.Send(side)
		if not hit then
			return
		end
		sides[side].Edge.Color = if hit == "Perfect" then UITheme.Good else UITheme.Bad
		sides[side].Edge.Thickness = 7
		local away = card:Clone()
		away.Parent = stage
		TweenService:Create(away, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(if side == 1 then 0.135 else 0.865, CARD_Y),
			Size = UDim2.fromScale(0.06, 0.2),
		}):Play()
		Debris:AddItem(away, 0.2)
		card.Visible = false
		pulled = 0
		showAt = now + (if hit == "Perfect" then NEXT_WAIT else 0.3)
	end
	return {
		Down = function(spot)
			if spot.X < 0.27 then
				choose(1)
			elseif spot.X > 0.73 then
				choose(2)
			else
				from = spot.X
			end
		end,
		Move = function(spot)
			if from then
				pulled = spot.X - from
				if math.abs(pulled) > FAR * 1.6 then
					choose(if pulled < 0 then 1 else 2) -- a quick flick doesn't have to end first
				end
			end
		end,
		Up = function(spot)
			if from and math.abs(spot.X - from) > FAR / 2 then
				choose(if spot.X < from then 1 else 2)
			end
			from, pulled = nil, 0
		end,
		Key = function(key, down)
			if down and (LEFT_KEYS[key] or key == Key.ButtonX) then
				choose(1)
			elseif down and (RIGHT_KEYS[key] or key == Key.ButtonB) then
				choose(2)
			end
		end,
		Update = function(at)
			now = at
			if shown ~= state.Next and at >= showAt then
				shown = state.Next
				local round = rounds[shown]
				if not round then
					allDone(ctx)
					return
				end
				local list = if round.Bug then BUGS else FEATURES
				picture.Text = list[((round.Look :: number) - 1) % #list + 1]
				card.Visible = true
				bump(ctx, card, 0.7)
				local bugSide = if round.Bug then round.Answer else 3 - (round.Answer :: number)
				for i, side in sides do
					local isBug = i == bugSide
					side.Name.Text = if isBug then "BUG" else "FEATURE"
					side.Name.TextColor3 = if isBug then UITheme.Bad else UITheme.Good
					side.Arrow.TextColor3 = side.Name.TextColor3
					side.Edge.Color, side.Edge.Thickness = side.Name.TextColor3, 3
				end
			end
			card.Position = UDim2.fromScale(0.5 + pulled, CARD_Y)
			card.Rotation = if ctx.Calm() then 0 else pulled * 60
		end,
	}
end

local MiniGameModes = {}

-- Draws the game on ctx.Stage. `at` is how many seconds the build has been running.
function MiniGameModes.Build(ctx: Context, at: number): Handle
	ctx.Stage:ClearAllChildren()
	return Games[ctx.State.Plan.Id](ctx, at)
end

return MiniGameModes
