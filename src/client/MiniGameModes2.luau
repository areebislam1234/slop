--!strict
-- The screens of 12 more mini-games: PopUp, Shadow, Drop, Spell, Count, Tune, Slice, Jump, Boss, Cups, Maze, Match.
-- Show only, like MiniGameModes: every move goes through ctx.Send, and the server keeps the real score.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Kit = require(Shared:WaitForChild("UIKit"))
local MiniGames = require(Shared:WaitForChild("MiniGames"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local Parts = require(script.Parent:WaitForChild("MiniGameParts"))

local Key = Enum.KeyCode
local label, box, pop, bump = Parts.Label, Parts.Box, Parts.Pop, Parts.Bump
local LEFT_KEYS, RIGHT_KEYS, UP_KEYS, DOWN_KEYS, GO_KEYS, PAD_KEYS = Parts.LEFT_KEYS, Parts.RIGHT_KEYS, Parts.UP_KEYS, Parts.DOWN_KEYS, Parts.GO_KEYS, Parts.PAD_KEYS

local WHITE = Color3.new(1, 1, 1)
local BLUE, RED = Color3.fromHex("35c6ff"), Color3.fromHex("ff3b5c")
local ADS = {
	{ "🦆", "1000 FREE DUCKS!" }, { "🧦", "YOU WON A SOCK!" }, { "🍕", "PIZZA.EXE" }, { "🦄", "ADOPT A UNICORN!" },
	{ "🧠", "DOWNLOAD MORE BRAIN" }, { "👑", "YOU ARE A PRINCE!" }, { "🥔", "MEET A POTATO" }, { "🐸", "FROG SALE! 99% OFF" },
	{ "🎁", "MYSTERY BOX!!!" }, { "🚀", "MAKE YOUR PC FLY" }, { "🍌", "BANANA CLUB" }, { "👻", "BOO! CLICK ME" },
	{ "🌮", "TACO ALERT!" }, { "🐹", "HAMSTER TV" }, { "💎", "FREE SHINY ROCK" }, { "🤖", "ARE YOU A ROBOT?" },
}
local FAKES = { "OK", "YES!", "WIN", "MORE" }
local ANIMALS = { "🐙", "🦒", "🐘", "🦀", "🐢", "🦆", "🐍", "🦋", "🐇", "🐊", "🐳", "🦔", "🐿️", "🦂", "🐓", "🐪" }
local CROWD = { "🐥", "🤖", "👾", "🐸", "🍕", "🐙", "🎈", "🍩", "🐱", "👻", "🚗", "🦆", "🍄", "🐝", "🏀", "🌵" }
local CARDS = { "🚀", "🍕", "🐸", "👑", "🎮", "🌈", "💎", "🤖", "🍩", "🐙", "🎸", "🌵", "👻", "🦄", "🏀", "🔑" }
local SPAM = { "📧", "📨", "🎣", "🥫" }

type Choice = { Frame: GuiObject, Edge: UIStroke }

-- Tapping, the arrow keys with Space, the number keys and a controller, for anything where you choose one of a few things.
local function chooser(choices: { Choice }, columns: number, choose: (number) -> ()): { [string]: any }
	local cursor, useCursor = 1, false
	return {
		Down = function(spot: Vector2)
			for i, choice in choices do
				local middle, size = choice.Frame.Position, choice.Frame.Size
				if choice.Frame.Visible and math.abs(spot.X - middle.X.Scale) <= size.X.Scale / 2 and math.abs(spot.Y - middle.Y.Scale) <= size.Y.Scale / 2 then
					choose(i)
					return
				end
			end
		end,
		Key = function(key: Enum.KeyCode, down: boolean)
			if not down then
				return
			end
			local step = if LEFT_KEYS[key] then -1 elseif RIGHT_KEYS[key] then 1 elseif UP_KEYS[key] then -columns elseif DOWN_KEYS[key] then columns else 0
			if step ~= 0 then
				useCursor = true
				cursor = (cursor - 1 + step) % #choices + 1
			elseif PAD_KEYS[key] and PAD_KEYS[key] <= #choices then
				choose(PAD_KEYS[key])
			elseif GO_KEYS[key] and (useCursor or Kit.OnController()) then
				choose(cursor)
			end
		end,
		-- The color of an edge while nothing special happens to it.
		Edge = function(i: number, color: Color3): Color3
			return if i == cursor and (useCursor or Kit.OnController()) then UITheme.Gold else color
		end,
	}
end

-- Shows the next round when the last one had its moment. `build` gets the round; the result says if there is one now.
local function rounds(ctx: Parts.Context, build: (MiniGames.Round) -> ()): { [string]: any }
	local state = ctx.State
	local list = state.Plan.Rounds :: { MiniGames.Round }
	local shown, showAt, now = 0, 0, 0
	return {
		Wait = function(seconds: number)
			showAt = now + seconds
		end,
		Open = function(): boolean -- the round on screen is still the one to play
			return shown == state.Next and list[shown] ~= nil
		end,
		Update = function(at: number): MiniGames.Round?
			now = at
			if shown ~= state.Next and at >= showAt then
				shown = state.Next
				if list[shown] then
					build(list[shown])
				else
					Parts.AllDone(ctx)
				end
			end
			return list[shown]
		end,
	}
end

local function flash(edge: UIStroke, color: Color3, back: Color3)
	edge.Color = color
	TweenService:Create(edge, TweenInfo.new(0.4), { Color = back }):Play()
end

local Games: { [string]: (ctx: Parts.Context, at: number) -> Parts.Handle } = {}

-- CLOSE: ads pop up, and the X is in another corner every time.
function Games.PopUp(ctx)
	local stage, level = ctx.Stage, ctx.State.Level
	local wide, high = 0.6 * level.Size, 0.92 * level.Size
	local window = box(stage, UDim2.fromScale(wide, high), UDim2.fromScale(0.5, 0.5), ctx.Color, 0.06, UITheme.Text)
	local picture = label(window, "", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.5, 0.38), nil, 3)
	local words = label(window, "", UDim2.fromScale(0.48, 0.26), UDim2.fromScale(0.5, 0.76), UITheme.Text, 3)
	words.TextWrapped = true
	local buttons: { Choice & { Name: TextLabel } } = {}
	for i = 1, 4 do
		local button, edge = box(stage, UDim2.fromScale(0.13 * level.Size, 0.27 * level.Size), UDim2.new(), RED, 0.2, UITheme.Text)
		button.ZIndex = 5
		buttons[i] = { Frame = button, Edge = edge, Name = label(button, "", UDim2.fromScale(0.8, 0.7), UDim2.fromScale(0.5, 0.5), WHITE, 6) }
	end
	local shift = Random.new()
	local show = rounds(ctx, function(round)
		local ad = ADS[round.Look :: number]
		picture.Text, words.Text = ad[1], ad[2]
		local x = 0.5 + shift:NextNumber(-1, 1) * (0.49 - wide / 2)
		local y = 0.5 + shift:NextNumber(-1, 1) * (0.49 - high / 2)
		window.Position = UDim2.fromScale(x, y)
		window.Visible = true
		bump(ctx, window, 0.6)
		for i, button in buttons do
			local real = i == round.Answer
			button.Frame.Visible = real or level.Fakes > 0
			button.Frame.Position = UDim2.fromScale(x + (if i % 2 == 1 then -1 else 1) * (wide / 2 - 0.08 * level.Size), y + (if i <= 2 then -1 else 1) * (high / 2 - 0.17 * level.Size))
			button.Frame.BackgroundColor3 = if real or level.Fakes == 2 then RED else BLUE
			button.Name.Text = if real then "X" else FAKES[(i + (round.Look :: number)) % #FAKES + 1]
		end
	end)
	local picks
	picks = chooser(buttons :: any, 2, function(i)
		if not show.Open() then
			return
		end
		local hit = ctx.Send(i)
		if hit then
			local at = buttons[i].Frame.Position
			pop(ctx, if hit == "Perfect" then "💥" else "🤡", at.X.Scale, at.Y.Scale)
			window.Visible = hit ~= "Perfect"
			for _, button in buttons do
				button.Frame.Visible = false
			end
			show.Wait(if hit == "Perfect" then Parts.NEXT_WAIT else 0.35)
		end
	end)
	return {
		Down = picks.Down,
		Key = picks.Key,
		Update = function(at)
			show.Update(at)
			for i, button in buttons do
				button.Edge.Color = picks.Edge(i, UITheme.Text)
			end
		end,
	}
end

-- RECOGNIZE: a black shape, and a few who could be it.
function Games.Shadow(ctx)
	local stage, level = ctx.Stage, ctx.State.Level
	local wall = box(stage, UDim2.fromScale(0.34, 0.6), UDim2.fromScale(0.5, 0.31), Color3.fromHex("d9f6ff"), 0.12)
	local dark = Instance.new("CanvasGroup") -- the only way to paint an emoji black
	dark.BackgroundTransparency = 1
	dark.Size = UDim2.fromScale(1, 1)
	dark.ZIndex = 3
	dark.Parent = wall
	local shadow = label(dark, "", UDim2.fromScale(0.6, 0.6), UDim2.fromScale(0.5, 0.5))
	local cards: { Choice & { Picture: TextLabel } } = {}
	local cells: number = level.Cells
	local wide = math.min(0.2, 0.96 / cells)
	for i = 1, cells do
		local card, edge = box(stage, UDim2.fromScale(wide * 0.92, 0.33), UDim2.fromScale(0.5 + (i - (cells + 1) / 2) * wide, 0.82), UITheme.Button("Off"), 0.16)
		cards[i] = { Frame = card, Edge = edge, Picture = label(card, "", UDim2.fromScale(0.82, 0.82), UDim2.fromScale(0.5, 0.5)) }
	end
	local answer = 0
	local show = rounds(ctx, function(round)
		answer = round.Answer :: number
		shadow.Text, dark.GroupColor3 = ANIMALS[round.Look :: number], Color3.new()
		bump(ctx, wall, 0.8)
		for i, look in round.Options :: { number } do
			cards[i].Picture.Text = ANIMALS[look]
		end
	end)
	local picks
	picks = chooser(cards :: any, 1, function(i)
		if not show.Open() then
			return
		end
		local hit = ctx.Send(i)
		if hit then
			dark.GroupColor3 = WHITE -- the light goes on
			bump(ctx, wall, 1.15)
			cards[i].Edge.Color = if hit == "Perfect" then UITheme.Good else UITheme.Bad
			cards[answer].Edge.Color = UITheme.Good
			show.Wait(if hit == "Perfect" then 0.22 else 0.45)
		end
	end)
	return {
		Down = picks.Down,
		Key = picks.Key,
		Update = function(at)
			show.Update(at)
			if show.Open() then
				for i, card in cards do
					card.Edge.Color = picks.Edge(i, UITheme.Edge)
				end
			end
		end,
	}
end

-- COUNT: a crowd, and how many there are.
function Games.Count(ctx)
	local stage = ctx.Stage
	local COLUMNS, ROWS = 9, 2
	local crowd = Instance.new("Frame")
	crowd.BackgroundTransparency = 1
	crowd.Size = UDim2.fromScale(0.96, 0.58)
	crowd.Position = UDim2.fromScale(0.02, 0.02)
	crowd.Parent = stage
	local ask = label(stage, "", UDim2.fromScale(0.3, 0.2), UDim2.fromScale(0.16, 0.82), UITheme.Gold)
	local cards: { Choice & { Number: TextLabel } } = {}
	for i = 1, 3 do
		local card, edge = box(stage, UDim2.fromScale(0.19, 0.34), UDim2.fromScale(0.43 + (i - 1) * 0.215, 0.81), UITheme.Button("Off"), 0.2)
		cards[i] = { Frame = card, Edge = edge, Number = label(card, "", UDim2.fromScale(0.8, 0.8), UDim2.fromScale(0.5, 0.5)) }
	end
	local rng = Random.new()
	local answer = 0
	local show = rounds(ctx, function(round)
		answer = round.Answer :: number
		local options = round.Options :: { number }
		local look = round.Look :: number
		local many, others = options[answer], round.Others :: number
		crowd:ClearAllChildren()
		local places = {}
		for i = 1, COLUMNS * ROWS do
			places[i] = i - 1
		end
		rng:Shuffle(places)
		for i = 1, many + others do
			local column, row = places[i] % COLUMNS, places[i] // COLUMNS
			local thing = label(crowd, if i <= many then CROWD[look] else CROWD[look % #CROWD + 1], UDim2.fromScale(0.1, 0.42),
				UDim2.fromScale((column + rng:NextNumber(0.38, 0.62)) / COLUMNS, (row + rng:NextNumber(0.4, 0.6)) / ROWS))
			bump(ctx, thing, rng:NextNumber(0.2, 0.6))
		end
		ask.Text = "HOW MANY " .. CROWD[look]
		for i, number in options do
			cards[i].Number.Text = tostring(number)
		end
	end)
	local picks
	picks = chooser(cards :: any, 1, function(i)
		if not show.Open() then
			return
		end
		local hit = ctx.Send(i)
		if hit then
			cards[i].Edge.Color = if hit == "Perfect" then UITheme.Good else UITheme.Bad
			cards[answer].Edge.Color = UITheme.Good
			bump(ctx, cards[answer].Frame, 1.2)
			show.Wait(if hit == "Perfect" then 0.15 else 0.45)
		end
	end)
	return {
		Down = picks.Down,
		Key = picks.Key,
		Update = function(at)
			show.Update(at)
			if show.Open() then
				for i, card in cards do
					card.Edge.Color = picks.Edge(i, UITheme.Edge)
				end
			end
		end,
	}
end

-- FOLLOW: the file goes into a folder, and the folders change places.
function Games.Cups(ctx)
	local stage, level = ctx.Stage, ctx.State.Level
	local cells: number = level.Cells
	local HIDE = 0.6 -- seconds to see where the file goes in
	local FLOOR = 0.62
	local function placeX(place: number): number
		return 0.5 + (place - (cells + 1) / 2) * math.min(0.24, 0.94 / cells)
	end
	local spots: { Choice } = {} -- the places; they never move
	local folders: { TextLabel } = {}
	for i = 1, cells do
		local spot, edge = box(stage, UDim2.fromScale(math.min(0.24, 0.94 / cells) * 0.9, 0.62), UDim2.fromScale(placeX(i), FLOOR), UITheme.Glass, 0.14)
		spots[i] = { Frame = spot, Edge = edge }
		folders[i] = label(stage, "📁", UDim2.fromScale(0.12, 0.3), UDim2.new(), nil, 4)
	end
	local file = label(stage, "💾", UDim2.fromScale(0.1, 0.26), UDim2.new(), nil, 3)
	local tip = label(stage, "", UDim2.fromScale(0.6, 0.15), UDim2.fromScale(0.5, 0.1), UITheme.Gold)
	local order: { number } = {} -- which folder is on each place
	local swapped, startAt, now, found = 0, 0, 0, nil :: number?
	local show
	show = rounds(ctx, function()
		for i = 1, cells do
			order[i] = i
		end
		swapped, startAt, found = 0, now + HIDE, nil
	end)
	local function watching(round: MiniGames.Round): boolean
		return now < startAt + #(round.Swaps :: any) * level.Move
	end
	local current: MiniGames.Round? = nil
	local picks
	picks = chooser(spots, 1, function(i)
		if not current or not show.Open() or watching(current) then
			return
		end
		local hit = ctx.Send(i)
		if hit then
			found = current.Answer
			spots[i].Edge.Color = if hit == "Perfect" then UITheme.Good else UITheme.Bad
			show.Wait(if hit == "Perfect" then 0.35 else 0.6)
		end
	end)
	return {
		Down = picks.Down,
		Key = picks.Key,
		Update = function(at)
			now = at
			current = show.Update(at)
			local round = current
			if not round then
				return
			end
			local swaps = round.Swaps :: { { number } }
			local done = math.clamp((at - startAt) / level.Move, 0, #swaps)
			while swapped < math.floor(done) do
				swapped += 1
				local two = swaps[swapped]
				order[two[1]], order[two[2]] = order[two[2]], order[two[1]]
				ctx.Blip(0.9 + swapped % 2 * 0.15)
			end
			for place, folder in order do
				folders[folder].Position = UDim2.fromScale(placeX(place), FLOOR)
			end
			local moving = swaps[swapped + 1]
			if moving and at > startAt then
				local share = TweenService:GetValue(done - swapped, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				local lift = math.sin(share * math.pi) * 0.16
				local from, to = placeX(moving[1]), placeX(moving[2])
				folders[order[moving[1]]].Position = UDim2.fromScale(from + (to - from) * share, FLOOR - lift)
				folders[order[moving[2]]].Position = UDim2.fromScale(to + (from - to) * share, FLOOR + lift)
			end
			-- The file jumps in at the start, and out at the end.
			local entering = math.clamp((startAt - at) / HIDE, 0, 1)
			file.Visible = entering > 0 or found ~= nil
			file.ZIndex = if found then 6 else 3
			file.Position = UDim2.fromScale(placeX(found or round.Look :: number), if found then FLOOR - 0.3 else FLOOR - math.min(1, entering * 1.6) * 0.36)
			tip.Text = if watching(round) then "👀 FOLLOW IT..." elseif found then "" else "👉 WHERE IS IT?"
			if show.Open() then
				for i, spot in spots do
					spot.Edge.Color = picks.Edge(i, if watching(round) then UITheme.Edge else UITheme.Neon)
				end
			end
		end,
	}
end

-- REMEMBER WHERE: look at the cards, then find the pairs.
function Games.Match(ctx)
	local stage, state, level = ctx.Stage, ctx.State, ctx.State.Level
	local columns: number = level.Pairs
	local wide = math.min(0.2, 0.96 / columns)
	local cards: { Choice & { Frame: Frame, Picture: TextLabel } } = {}
	for i = 1, columns * 2 do
		local column, row = (i - 1) % columns, (i - 1) // columns
		local card, edge = box(stage, UDim2.fromScale(wide * 0.9, 0.46), UDim2.fromScale(0.5 + (column - (columns - 1) / 2) * wide, 0.25 + row * 0.5), WHITE, 0.14)
		cards[i] = { Frame = card, Edge = edge, Picture = label(card, "", UDim2.fromScale(0.8, 0.8), UDim2.fromScale(0.5, 0.5)) } :: any
	end
	local now, peekUntil, closeAt = 0, 0, 0
	local first: number?, wrong = nil, {} :: { number }
	local solved: { [number]: boolean } = {}
	local pictures: { number } = {}
	local show = rounds(ctx, function(round)
		pictures = round.Cards :: { number }
		peekUntil = now + level.Peek
		first = nil
		table.clear(solved)
		table.clear(wrong)
		for _, card in cards do
			bump(ctx, card.Frame, 0.7)
		end
	end)
	local picks
	picks = chooser(cards :: any, columns, function(i)
		if not show.Open() or now < peekUntil or solved[i] or first == i then
			return
		end
		if closeAt > 0 then
			table.clear(wrong) -- the next try can start right away
			closeAt = 0
		end
		bump(ctx, cards[i].Frame, 0.8)
		if not first then
			first = i
			ctx.Blip(1.2)
			return
		end
		local one = first
		first = nil
		local hit = ctx.Send(one * 100 + i)
		if hit == "Good" or hit == "Perfect" then
			solved[one], solved[i] = true, true
			pop(ctx, "✨", cards[i].Frame.Position.X.Scale, cards[i].Frame.Position.Y.Scale)
			if hit == "Perfect" then
				show.Wait(0.35)
			end
		else
			wrong, closeAt = { one, i }, now + 0.6
		end
	end)
	return {
		Down = picks.Down,
		Key = picks.Key,
		Update = function(at)
			now = at
			if not show.Update(at) then
				return
			end
			if closeAt > 0 and at >= closeAt then
				table.clear(wrong)
				closeAt = 0
			end
			for i, card in cards do
				local bad = table.find(wrong, i) ~= nil
				local up = at < peekUntil or solved[i] or first == i or bad
				card.Picture.Text = if up then CARDS[pictures[i]] else "?"
				card.Picture.TextColor3 = if up then WHITE else UITheme.Neon
				card.Frame.BackgroundColor3 = if up then Color3.fromHex("eaf7ff") else UITheme.Ink
				card.Edge.Color = if solved[i] then UITheme.Good elseif bad then UITheme.Bad elseif first == i then UITheme.Gold else picks.Edge(i, UITheme.Edge)
			end
		end,
	}
end

-- SPELL: a picture and mixed-up letters. A keyboard can type them.
function Games.Spell(ctx)
	local stage, state = ctx.Stage, ctx.State
	local length: number = state.Level.Length
	local wide = math.min(0.15, 0.96 / length)
	local picture = label(stage, "", UDim2.fromScale(0.2, 0.5), UDim2.fromScale(0.13, 0.27))
	local blanks: { TextLabel } = {}
	local tiles: { Choice & { Frame: Frame, Letter: TextLabel } } = {}
	local blankWide = math.min(0.13, 0.7 / length)
	for i = 1, length do
		local blank = box(stage, UDim2.fromScale(blankWide * 0.88, 0.34), UDim2.fromScale(0.63 + (i - (length + 1) / 2) * blankWide, 0.27), UITheme.Ink, 0.14)
		blanks[i] = label(blank, "", UDim2.fromScale(0.8, 0.8), UDim2.fromScale(0.5, 0.5), UITheme.Gold)
		local tile, edge = box(stage, UDim2.fromScale(wide * 0.9, 0.4), UDim2.fromScale(0.5 + (i - (length + 1) / 2) * wide, 0.76), ctx.Color, 0.18, UITheme.Text)
		tiles[i] = { Frame = tile, Edge = edge, Letter = label(tile, "", UDim2.fromScale(0.8, 0.8), UDim2.fromScale(0.5, 0.5), WHITE) } :: any
	end
	local word = ""
	local show = rounds(ctx, function(round)
		local entry = MiniGames.Words[length][round.Look :: number]
		word, picture.Text = entry[1], entry[2]
		bump(ctx, picture, 0.6)
		for i, tile in round.Pads :: { number } do
			blanks[i].Text = ""
			tiles[tile].Letter.Text = word:sub(i, i)
			tiles[tile].Frame.Visible = true
			bump(ctx, tiles[tile].Frame, 0.7)
		end
	end)
	local function press(i: number)
		if not show.Open() or not tiles[i].Frame.Visible then
			return
		end
		local step = state.Step
		local hit = ctx.Send(i)
		if hit == "Good" or hit == "Perfect" then
			blanks[step].Text = word:sub(step, step)
			bump(ctx, blanks[step], 1.5)
			tiles[i].Frame.Visible = false
			if hit == "Perfect" then
				bump(ctx, picture, 1.4)
				show.Wait(0.3)
			end
		elseif hit == "Miss" then
			pop(ctx, "❌", tiles[i].Frame.Position.X.Scale, 0.7)
			bump(ctx, tiles[i].Frame, 0.8)
		end
	end
	local picks = chooser(tiles :: any, 1, press)
	return {
		Down = picks.Down,
		Key = function(key, down)
			if #key.Name == 1 then -- a letter
				for i, tile in tiles do
					if down and tile.Letter.Text == key.Name and tile.Frame.Visible then
						press(i)
						return
					end
				end
			else
				picks.Key(key, down)
			end
		end,
		Update = function(at)
			show.Update(at)
			for i, tile in tiles do
				tile.Edge.Color = picks.Edge(i, UITheme.Text)
			end
		end,
	}
end

-- AIM: the UFO flies back and forth. Drop the package on the truck.
function Games.Drop(ctx)
	local stage, level = ctx.Stage, ctx.State.Level
	local SKY, ROAD = 0.17, 0.8
	box(stage, UDim2.fromScale(1, 0.1), UDim2.fromScale(0.5, 0.95), UITheme.Edge, 0).BackgroundTransparency = 0.5
	local zone, zoneEdge = box(stage, UDim2.fromScale(level.Zone * 2, 0.09), UDim2.fromScale(0.5, ROAD - 0.17), UITheme.Gold, 0.4, UITheme.Text)
	zone.BackgroundTransparency = 0.25
	local truck = label(stage, "🚚", UDim2.fromScale(0.16, 0.38), UDim2.fromScale(0.5, ROAD), nil, 4)
	local ufo = label(stage, "🛸", UDim2.fromScale(0.13, 0.32), UDim2.fromScale(0.1, SKY), nil, 5)
	local package = label(stage, "📦", UDim2.fromScale(0.07, 0.17), UDim2.new(), nil, 4)
	local x, travel, dropped = 0.06, 0, false
	local show = rounds(ctx, function(round)
		dropped = false
		local to = round.Goal :: number
		local quick = TweenInfo.new(if ctx.Calm() then 0 else 0.2, Enum.EasingStyle.Quad)
		TweenService:Create(truck, quick, { Position = UDim2.fromScale(to, ROAD) }):Play()
		TweenService:Create(zone, quick, { Position = UDim2.fromScale(to, ROAD - 0.17) }):Play()
	end)
	local function drop()
		if dropped or not show.Open() then
			return
		end
		local hit = ctx.Send(x)
		if not hit then
			return
		end
		dropped = true
		local good = hit ~= "Miss"
		local falling = package:Clone()
		falling.Parent = stage
		TweenService:Create(falling, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(x, if good then ROAD - 0.17 else ROAD + 0.1) }):Play()
		local landed = x
		task.delay(0.2, function()
			falling:Destroy()
			if truck.Parent then
				pop(ctx, if good then "✨" else "💥", landed, if good then ROAD - 0.2 else ROAD + 0.05)
				flash(zoneEdge, if good then UITheme.Good else UITheme.Bad, UITheme.Text)
				if good then
					bump(ctx, truck, 1.25)
				end
			end
		end)
		show.Wait(0.4)
	end
	return {
		Down = drop,
		Key = function(key, down)
			if down and (GO_KEYS[key] or DOWN_KEYS[key]) then
				drop()
			end
		end,
		Update = function(at, dt)
			if not show.Update(at) then
				return
			end
			travel += dt / level.Cross
			local share = travel % 2
			x = 0.05 + 0.9 * (if share > 1 then 2 - share else share)
			ufo.Position = UDim2.fromScale(x, SKY)
			ufo.Rotation = if ctx.Calm() then 0 elseif share > 1 then -10 else 10
			package.Position = UDim2.fromScale(x, SKY + 0.21)
			package.Visible = not dropped
		end,
	}
end

-- TUNE: drag until both waves are the same, then let go.
function Games.Tune(ctx)
	local stage, level = ctx.Stage, ctx.State.Level
	local DOTS, TOP, TALL, BAR, FROM, WIDE = 48, 0.35, 0.24, 0.85, 0.07, 0.86
	local gold, mine = {}, {}
	for i = 1, DOTS do
		for kind, list in { gold, mine } do
			local dot, edge = box(stage, UDim2.fromScale(if kind == 1 then 0.02 else 0.012, if kind == 1 then 0.055 else 0.033), UDim2.new(), if kind == 1 then UITheme.Gold else UITheme.Neon, 0.5)
			edge:Destroy()
			dot.BackgroundTransparency = if kind == 1 then 0.35 else 0
			dot.ZIndex = if kind == 1 then 2 else 3
			list[i] = dot
		end
	end
	box(stage, UDim2.fromScale(WIDE, 0.07), UDim2.fromScale(0.5, BAR), UITheme.Ink, 0.5)
	local knob, knobEdge = box(stage, UDim2.fromScale(0.08, 0.22), UDim2.fromScale(0.5, BAR), ctx.Color, 0.35, UITheme.Text)
	knob.ZIndex = 5
	local value, goal, dragging, push = 0.5, 0.5, false, 0
	local function wave(list: { Frame }, at: number)
		for i, dot in list do
			local x = (i - 0.5) / DOTS
			dot.Position = UDim2.fromScale(x, TOP - math.sin((x - 0.5) * (6 + at * 34)) * TALL)
		end
	end
	local show = rounds(ctx, function(round)
		goal = round.Goal :: number
		wave(gold, goal)
	end)
	local function lock()
		dragging = false
		if not show.Open() then
			return
		end
		local hit = ctx.Send(value)
		if hit then
			pop(ctx, if hit == "Miss" then "📵" else "📶", FROM + value * WIDE, BAR - 0.2)
			bump(ctx, knob, if hit == "Miss" then 0.8 else 1.4)
			show.Wait(0.25)
		end
	end
	local function drag(spot: Vector2)
		if dragging then
			value = math.clamp((spot.X - FROM) / WIDE, 0, 1)
		end
	end
	return {
		Down = function(spot)
			dragging = true
			drag(spot)
		end,
		Move = drag,
		Up = function()
			if dragging then
				lock()
			end
		end,
		Key = function(key, down)
			if LEFT_KEYS[key] or RIGHT_KEYS[key] then
				push = if not down then 0 elseif LEFT_KEYS[key] then -1 else 1
			elseif down and GO_KEYS[key] then
				lock()
			end
		end,
		Update = function(at, dt)
			if not show.Update(at) then
				return
			end
			value = math.clamp(value + math.clamp(push + ctx.Stick().X, -1, 1) * 0.42 * dt, 0, 1)
			wave(mine, value)
			local on = math.abs(value - goal) <= level.Zone
			for _, dot in mine do
				dot.BackgroundColor3 = if on then UITheme.Good else UITheme.Neon
			end
			knob.Position = UDim2.fromScale(FROM + value * WIDE, BAR)
			knobEdge.Color = if on then UITheme.Good else UITheme.Text
		end,
	}
end

-- SWIPE THROUGH: junk mail flies up. Cut it, but not the bombs.
function Games.Slice(ctx)
	local stage, level = ctx.Stage, ctx.State.Level
	local targets = ctx.State.Plan.Targets :: { MiniGames.Target }
	local REACH, SPEED = 0.075, 1.5 -- parts of the stage's width
	local shown: { [number]: any } = {}
	local cut: { [number]: boolean } = {}
	local last: Vector2? = nil -- where the blade was, while it cuts
	local blade = label(stage, "🗡️", UDim2.fromScale(0.08, 0.2), UDim2.fromScale(0.5, 0.5), nil, 7) -- for keys and controllers
	blade.Visible = false
	local spot = Vector2.new(0.5, 0.5)
	local pushing: { [Enum.KeyCode]: boolean } = {}

	local function split(thing: TextLabel)
		for side = -1, 1, 2 do
			local half = thing:Clone()
			half.Size = UDim2.fromScale(0.06, 0.15)
			half.Parent = stage
			TweenService:Create(half, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = thing.Position + UDim2.fromScale(side * 0.08, 0.3),
				Rotation = if ctx.Calm() then 0 else side * 120,
				TextTransparency = 1,
			}):Play()
			Debris:AddItem(half, 0.4)
		end
	end
	local function slash(to: Vector2)
		local from = last or to
		last = to
		local size = stage.AbsoluteSize
		local way = (to - from) * size
		if way.Magnitude > 6 and way.Magnitude < size.X then
			local trail, edge = box(stage, UDim2.fromOffset(way.Magnitude + 6, 9), UDim2.fromScale((from.X + to.X) / 2, (from.Y + to.Y) / 2), WHITE, 0.5)
			edge:Destroy()
			trail.ZIndex = 6
			trail.Rotation = math.deg(math.atan2(way.Y, way.X))
			TweenService:Create(trail, TweenInfo.new(0.18), { BackgroundTransparency = 1 }):Play()
			Debris:AddItem(trail, 0.2)
		end
		for i, thing in shown do
			local middle = Vector2.new(thing.Position.X.Scale, thing.Position.Y.Scale) * size
			local along = if way.Magnitude > 0 then math.clamp((middle - from * size):Dot(way) / way:Dot(way), 0, 1) else 0
			if cut[i] or (from * size + way * along - middle).Magnitude > REACH * size.X then
				continue
			end
			local hit = ctx.Send(i)
			if hit then
				cut[i] = true
				if hit == "Friend" then
					pop(ctx, "💥", thing.Position.X.Scale, thing.Position.Y.Scale)
					bump(ctx, stage, 1.03)
				else
					split(thing)
				end
				thing:Destroy()
				shown[i] = nil
			end
		end
	end
	return {
		Down = function(at)
			last = nil
			blade.Visible = false
			slash(at)
		end,
		Move = function(at)
			if last and not blade.Visible then
				slash(at)
			end
		end,
		Up = function()
			last = nil
		end,
		Key = function(key, down)
			if LEFT_KEYS[key] or RIGHT_KEYS[key] or UP_KEYS[key] or DOWN_KEYS[key] then
				pushing[key] = if down then true else nil
			end
		end,
		Update = function(at, dt)
			local way = ctx.Stick() * Vector2.new(1, -1)
			for key in pushing do
				way += if LEFT_KEYS[key] then Vector2.new(-1, 0) elseif RIGHT_KEYS[key] then Vector2.new(1, 0) elseif UP_KEYS[key] then Vector2.new(0, -1) else Vector2.new(0, 1)
			end
			for i, target in targets do
				local time = (at - target.At) / level.Air + 0.5 -- 0 at the start, 1 when it is gone
				local thing = shown[i]
				if time < 0 or time > 1 or cut[i] then
					if thing then
						thing:Destroy()
						shown[i] = nil
					end
					continue
				end
				if not thing then
					local size = UDim2.fromScale(0.12, 0.3)
					if target.Bad then -- on a red plate, because a bomb is as dark as the screen
						thing = box(stage, size, UDim2.new(), RED, 0.5, UITheme.Text)
						thing.ZIndex = 4
						local round = Instance.new("UIAspectRatioConstraint")
						round.Parent = thing
						label(thing, "💣", UDim2.fromScale(0.8, 0.8), UDim2.fromScale(0.5, 0.5), nil, 5)
					else
						thing = label(stage, SPAM[i % #SPAM + 1], size, UDim2.new(), nil, 4)
					end
					shown[i] = thing
				end
				local drift = (if target.X < 0.5 then 1 else -1) * (time - 0.5) * 0.16
				thing.Position = UDim2.fromScale(target.X + drift, 1.15 - 4 * time * (1 - time) * (0.75 + i % 3 * 0.09))
				thing.Rotation = if ctx.Calm() then 0 else (time - 0.5) * (if i % 2 == 0 then 160 else -160)
			end
			if way.Magnitude > 0 then
				if not blade.Visible then
					blade.Visible, last = true, nil
				end
				spot += way.Unit * math.min(1, way.Magnitude) * SPEED * dt * Vector2.new(1, stage.AbsoluteSize.X / stage.AbsoluteSize.Y)
				spot = Vector2.new(math.clamp(spot.X, 0.03, 0.97), math.clamp(spot.Y, 0.05, 0.95))
				blade.Position = UDim2.fromScale(spot.X, spot.Y)
				slash(spot)
			end
		end,
	}
end

-- JUMP: over the bugs, under the birds.
function Games.Jump(ctx, start)
	local stage, level = ctx.Stage, ctx.State.Level
	local targets = ctx.State.Plan.Targets :: { MiniGames.Target }
	local FLOOR, RUNNER_X, AIR, HIGH, EARLY = 0.76, 0.17, 0.6, 0.48, 0.13
	box(stage, UDim2.fromScale(1, 0.14), UDim2.fromScale(0.5, 0.95), ctx.Color, 0)
	local lines: { Frame } = {}
	for i = 1, 6 do
		local line, edge = box(stage, UDim2.fromScale(0.05, 0.025), UDim2.new(), WHITE, 0.5)
		edge:Destroy()
		line.BackgroundTransparency = 0.5
		line.ZIndex = 3
		lines[i] = line
	end
	local runner = label(stage, "🤖", UDim2.fromScale(0.12, 0.29), UDim2.fromScale(RUNNER_X, FLOOR), nil, 5)
	local tip = label(stage, "⬆ TAP", UDim2.fromScale(0.16, 0.14), UDim2.fromScale(RUNNER_X, 0.2), UITheme.Gold, 6)
	local jumpAt, wantAt, now, started = -10, -10, start, false
	local shown: { [number]: TextLabel } = {}
	local function heightAt(at: number): number
		local share = (at - jumpAt) / AIR
		return if share > 0 and share < 1 then 4 * share * (1 - share) else 0
	end
	local check = Parts.Judge(targets, start, function(target)
		if not started then
			return -- not playing never costs anything
		end
		local hit = ctx.Send(heightAt(target.At), target.At)
		if hit == "Good" then
			pop(ctx, "✨", RUNNER_X, FLOOR - 0.35)
		elseif hit then
			pop(ctx, "💥", RUNNER_X + 0.04, FLOOR - (if hit == "Friend" then 0.35 else 0.05))
			bump(ctx, runner, 0.7)
		end
	end)
	local function jump()
		started = true
		tip.Visible = false
		wantAt = now
	end
	return {
		Down = jump,
		Key = function(key, down)
			if down and (GO_KEYS[key] or UP_KEYS[key]) then
				jump()
			end
		end,
		Update = function(at)
			now = at
			check(at)
			if at - wantAt < EARLY and at >= jumpAt + AIR then -- a tap just before landing still counts
				jumpAt, wantAt = at, -10
				ctx.Blip(1)
			end
			local height = heightAt(at)
			runner.Position = UDim2.fromScale(RUNNER_X, FLOOR - height * HIGH - (if height > 0 or ctx.Calm() then 0 else math.abs(math.sin(at * 14)) * 0.02))
			runner.Rotation = if ctx.Calm() then 0 elseif height > 0 then -12 else math.sin(at * 14) * 5
			local speed = (1.08 - RUNNER_X) / level.Wide
			for i, line in lines do
				line.Position = UDim2.fromScale(1.1 - (at * speed + i * 0.2) % 1.2, 0.95)
			end
			for i, target in targets do
				local x = RUNNER_X + (target.At - at) * speed
				local thing = shown[i]
				if x > 1.08 or x < -0.08 then
					if thing then
						thing:Destroy()
						shown[i] = nil
					end
					continue
				end
				if not thing then
					thing = label(stage, if target.Bad then "🦅" else (if i % 2 == 0 then "🐛" else "🕷️"), UDim2.fromScale(0.1, if target.Bad then 0.26 else 0.2), UDim2.new(), nil, 4)
					shown[i] = thing
				end
				local bob = if ctx.Calm() then 0 else math.sin(at * 9 + i) * 0.02
				thing.Position = UDim2.fromScale(x, if target.Bad then FLOOR - 0.42 + bob else FLOOR + 0.04)
			end
		end,
	}
end

-- SNEAK: snack while the boss naps, stop before the boss looks.
function Games.Boss(ctx, start)
	local stage, level = ctx.Stage, ctx.State.Level
	local looks = ctx.State.Plan.Looks :: { { number } }
	local office, officeEdge = box(stage, UDim2.fromScale(0.44, 0.92), UDim2.fromScale(0.75, 0.5), UITheme.Glass, 0.08)
	local boss = label(office, "😴", UDim2.fromScale(0.4, 0.34), UDim2.fromScale(0.5, 0.56), nil, 4)
	local bubble = label(office, "", UDim2.fromScale(0.4, 0.26), UDim2.fromScale(0.78, 0.17), UITheme.Gold, 5)
	local me = label(stage, "🙂", UDim2.fromScale(0.16, 0.31), UDim2.fromScale(0.22, 0.42), nil, 4)
	local snack = label(stage, "🍕", UDim2.fromScale(0.13, 0.33), UDim2.fromScale(0.4, 0.6), nil, 5)
	local tip = label(stage, "HOLD TO SNACK", UDim2.fromScale(0.42, 0.14), UDim2.fromScale(0.25, 0.88), UITheme.Gold)
	local holding, started, caughtUntil = false, false, 0
	local check = Parts.Judge(ctx.State.Plan.Targets :: { MiniGames.Target }, start, function(target)
		if not started then
			return
		end
		local hit = ctx.Send(if holding then 1 else 0, target.At)
		if hit == "Friend" then
			caughtUntil = target.At + 0.5
		elseif hit then
			pop(ctx, "✨", 0.36, 0.42)
		end
	end)
	local function hold(on: boolean)
		holding = on
		started = started or on
		if on then
			tip.Text = "STOP WHEN THE BOSS LOOKS!"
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
			if GO_KEYS[key] then
				hold(down)
			end
		end,
		Update = function(at)
			check(at)
			local awake, waking = false, false
			for _, look in looks do
				awake = awake or (at >= look[1] and at < look[2])
				waking = waking or (at < look[1] and at >= look[1] - level.Warn)
			end
			local caught = at < caughtUntil
			boss.Text = if caught then "😡" elseif awake then "🧐" elseif waking then "😑" else "😴"
			bubble.Text = if awake then "👀" elseif waking then "❗" else string.rep("z", 1 + math.floor(at * 2) % 3)
			officeEdge.Color = if awake then UITheme.Bad elseif waking then UITheme.Gold else UITheme.Good
			officeEdge.Thickness = if awake or waking then 7 else 4
			boss.Rotation = if ctx.Calm() or awake then 0 elseif waking then math.sin(at * 40) * 5 else math.sin(at * 2.5) * 6
			me.Text = if caught then "😱" elseif holding then "😋" elseif awake then "😇" else "🙂"
			local bite = if holding and not ctx.Calm() then math.abs(math.sin(at * 11)) * 0.06 else 0
			snack.Position = if holding then UDim2.fromScale(0.31 - bite, 0.56) else UDim2.fromScale(0.42, 0.66)
		end,
	}
end

-- FIND THE WAY: pull the robot through the maze.
function Games.Maze(ctx)
	local stage, level = ctx.Stage, ctx.State.Level
	local ROWS, STEP_TIME = 3, 0.15
	local columns: number = level.Columns
	local wide, high = math.min(0.98 / columns, 0.18), 0.98 / ROWS
	local left = 0.5 - columns * wide / 2
	local function middle(cell: number): (number, number)
		return left + ((cell - 1) % columns + 0.5) * wide, 0.01 + ((cell - 1) // columns + 0.5) * high
	end
	local board: Frame? = nil
	local tiles: { Frame } = {}
	local robot = label(stage, "🤖", UDim2.fromScale(0.09, 0.22), UDim2.new(), nil, 6)
	local goal = label(stage, "📶", UDim2.fromScale(0.09, 0.22), UDim2.new(), nil, 5)
	local maze: MiniGames.Maze? = nil
	local path: { number } = {} -- every cell on the way, without loops
	local dragging, now, stepAt = false, 0, 0
	local held: { [Enum.KeyCode]: boolean } = {}

	local show = rounds(ctx, function(round)
		local new = round.Maze :: MiniGames.Maze
		maze, path = new, { new.Start }
		if board then
			board:Destroy()
		end
		local host = Instance.new("Frame")
		host.BackgroundTransparency = 1
		host.Size = UDim2.fromScale(1, 1)
		host.Parent = stage
		board = host
		for cell = 1, #new.Open do
			local x, y = middle(cell)
			local tile, edge = box(host, UDim2.fromScale(wide, high), UDim2.fromScale(x, y), UITheme.Ink, 0)
			edge:Destroy()
			tiles[cell] = tile
			for way = 0, 3 do
				if not MiniGames.MazeStep(new, cell, way) then
					local wall, wallEdge = box(host, if way < 2 then UDim2.new(0, 8, high, 8) else UDim2.new(wide, 8, 0, 8),
						UDim2.fromScale(x + (if way == 0 then -wide / 2 elseif way == 1 then wide / 2 else 0), y + (if way == 2 then -high / 2 elseif way == 3 then high / 2 else 0)), UITheme.Neon, 0.5)
					wallEdge:Destroy()
					wall.ZIndex = 4
				end
			end
		end
		goal.Position = UDim2.fromScale(middle(new.Goal))
		bump(ctx, goal, 1.5)
	end)
	local function step(way: number): boolean
		if not maze or not show.Open() then
			return false
		end
		local to = MiniGames.MazeStep(maze, path[#path], way)
		if not to then
			return false
		end
		if path[#path - 1] == to then
			table.remove(path) -- back the same way
		else
			table.insert(path, to)
		end
		ctx.Blip(0.9 + #path * 0.04)
		if to == maze.Goal then
			local code = 1
			for i = 2, #path do
				local by = path[i] - path[i - 1]
				code = code * 4 + (if by == -1 then 0 elseif by == 1 then 1 elseif by < 0 then 2 else 3)
			end
			if ctx.Send(code) == "Perfect" then
				local x, y = middle(to)
				pop(ctx, "🎉", x, y)
			end
			show.Wait(0.3)
		end
		return true
	end
	-- Walks toward the finger, as far as the walls allow.
	local function follow(spot: Vector2)
		for _ = 1, columns + ROWS do
			if not dragging or not maze then
				return
			end
			local x, y = middle(path[#path])
			local dx, dy = (spot.X - x) / wide, (spot.Y - y) / high
			local across, down = if dx < 0 then 0 else 1, if dy < 0 then 2 else 3
			local wantAcross, wantDown = math.abs(dx) > 0.55, math.abs(dy) > 0.55
			local moved = if math.abs(dx) >= math.abs(dy)
				then wantAcross and step(across) or wantDown and step(down)
				else wantDown and step(down) or wantAcross and step(across)
			if not moved then
				return
			end
		end
	end
	return {
		Down = function(spot)
			dragging = true
			follow(spot)
		end,
		Move = follow,
		Up = function()
			dragging = false
		end,
		Key = function(key, down)
			if LEFT_KEYS[key] or RIGHT_KEYS[key] or UP_KEYS[key] or DOWN_KEYS[key] then
				held[key] = if down then true else nil
				if down then
					step(if LEFT_KEYS[key] then 0 elseif RIGHT_KEYS[key] then 1 elseif UP_KEYS[key] then 2 else 3)
					stepAt = now + STEP_TIME * 1.6
				end
			end
		end,
		Update = function(at)
			now = at
			if not show.Update(at) then
				return
			end
			local push = ctx.Stick()
			if at >= stepAt then
				local way = if push.Magnitude < 0.5 then nil
					elseif math.abs(push.X) > math.abs(push.Y) then (if push.X < 0 then 0 else 1)
					else (if push.Y > 0 then 2 else 3)
				local key = next(held)
				if key then
					way = if LEFT_KEYS[key] then 0 elseif RIGHT_KEYS[key] then 1 elseif UP_KEYS[key] then 2 else 3
				end
				if way then
					step(way)
					stepAt = at + STEP_TIME
				end
			end
			local x, y = middle(path[#path])
			robot.Position = robot.Position:Lerp(UDim2.fromScale(x, y), if ctx.Calm() then 1 else 0.45)
			for cell, tile in tiles do
				tile.BackgroundColor3 = if table.find(path, cell) then UITheme.Good:Lerp(UITheme.Ink, 0.45) else UITheme.Ink
			end
		end,
	}
end

return Games
