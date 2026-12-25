--!strict
-- The 20 mini-games played while an app builds. Each one uses your hands or head in a different way.
-- The server picks the game, makes the plan and keeps the real score. The client runs the same rules to show hits right away.
-- Squash has its own rules in BugGame. In every other game, guessing at random scores about 0.
local BugGame = require(script.Parent.BugGame)

export type Info = {
	Id: string,
	Title: string,
	Hint: string, -- a few words at the top of the game
	Help: string, -- the tutorial's full sentence
	MinSeconds: number, -- shorter builds never get this game
}
export type Target = { At: number, X: number, Bad: boolean } -- X goes from 0 to 1; a Bad one has to be avoided
export type Round = {
	Goal: number?, -- Launch: how full, Drop and Tune: where, 0 to 1
	Pads: { number }?, -- Copy: the pads to repeat, 1 to 4; Spell: the tiles in the right order
	Left: { number }?, -- Plug: the color of each plug
	Right: { number }?, -- Plug: the color of each socket
	Cells: number?, -- how many things to choose from
	Answer: number?, -- the right choice. Sort: 1 is left, 2 is right
	Options: { number }?, -- Count: the numbers to choose from; Shadow: the pictures
	Others: number?, -- Count: how many other things are in the way
	Swaps: { { number } }?, -- Cups: which two places change, one after the other
	Cards: { number }?, -- Match: the picture on each card
	Maze: Maze?,
	Bug: boolean?, -- Sort: this card is a bug
	Look: number?, -- which picture to show
}
-- 3 rows of cells, counted row by row. Open[cell] adds up 1 for a way out to the left, 2 right, 4 up and 8 down.
export type Maze = { Columns: number, Open: { number }, Start: number, Goal: number }
export type Plan = {
	Id: string,
	Par: number, -- points for a full score
	Bugs: { BugGame.Bug }?, -- Squash
	Targets: { Target }?, -- Catch, Ride, Jump, Boss and Slice: judged at set times
	Rounds: { Round }?, -- the others: as fast as the player can go
	Wave: { number }?, -- Ride: speed, then two starting points
	Looks: { { number } }?, -- Boss: from when to when the boss is awake
}
export type Level = { [string]: number }
export type State = {
	Plan: Plan,
	Level: Level,
	Squash: BugGame.Game?,
	Next: number, -- the target or round it is about now
	Step: number, -- Copy: the next pad; Plug: the next cable
	Linked: { [number]: boolean }, -- Plug: cables; Match: cards; Slice: what was cut
	HeldAt: number?, -- Launch
	Points: number,
	Combo: number,
	LastInput: number,
}
export type Hit = BugGame.Hit

local QUIET = 0.9 -- seconds of a build that don't count: getting ready, and the end
local MIN_INPUT_GAP = 0.05
local JUDGE_SLACK = 0.15 -- how far from its time a target may be judged
local PADS = 4
local LOOKS = 16
local CELLS = { 6, 8, 8, 12, 12, 15, 15, 18, 18, 24, 24 } -- by tier
local GOOD_POINTS = 0.6
local BAD_POINTS = -0.5
local RIDE_SHARE = 0.85 -- staying on the wave this much of the time is a full score
local BOSS_EVERY = 0.4 -- seconds between two looks at whether the player is snacking
local NUMBERS = 3 -- Count: how many answers there are
local MAZE_ROWS = 3
local MAZE_STEPS = 21 -- no way through a maze is longer

local MiniGames = {}

MiniGames.List = {
	{ Id = "Squash", Title = "SQUASH THE BUGS", Hint = "HIT THEM IN THE RING!", Help = "Squash the bugs! Tap when one is inside the ring. Good hits earn extra coins.", MinSeconds = 0 },
	{ Id = "Sort", Title = "BUG OR FEATURE?", Hint = "SWIPE LEFT OR RIGHT!", Help = "Swipe each card to its side: bugs to BUG, cool things to FEATURE.", MinSeconds = 2 },
	{ Id = "Find", Title = "ODD ONE OUT", Hint = "ONE IS DIFFERENT!", Help = "One picture is different. Find it and tap it, fast!", MinSeconds = 2 },
	{ Id = "Catch", Title = "CATCH THE CODE", Hint = "MOVE TO CATCH, DODGE BUGS!", Help = "Move the laptop to catch the good stuff. Stay away from the bugs!", MinSeconds = 2.5 },
	{ Id = "Launch", Title = "LAUNCH DAY", Hint = "HOLD, LET GO IN GOLD!", Help = "Hold to fill the rocket, then let go inside the gold zone.", MinSeconds = 2.5 },
	{ Id = "Plug", Title = "PLUG IT IN", Hint = "DRAG TO THE SAME SHAPE!", Help = "Drag each cable to the socket with the same shape.", MinSeconds = 2.5 },
	{ Id = "Ride", Title = "RIDE THE SIGNAL", Hint = "HOLD TO FLY UP!", Help = "Hold to fly up, let go to drop. Stay on the wave!", MinSeconds = 4 },
	{ Id = "Copy", Title = "COPY THE CODE", Hint = "WATCH, THEN REPEAT!", Help = "Watch the pads light up, then tap them in the same order.", MinSeconds = 4.5 },
	{ Id = "PopUp", Title = "POP-UP PANIC", Hint = "HIT THE X!", Help = "Ads everywhere! Tap the X to close each one. Don't fall for the other buttons.", MinSeconds = 2 },
	{ Id = "Shadow", Title = "WHOSE SHADOW?", Hint = "PICK THE MATCH!", Help = "Look at the shadow, then tap who it belongs to.", MinSeconds = 2.2 },
	{ Id = "Drop", Title = "SPECIAL DELIVERY", Hint = "TAP TO DROP!", Help = "Tap when the UFO is over the truck to drop the package on it.", MinSeconds = 2.5 },
	{ Id = "Spell", Title = "SPELL IT", Hint = "TAP THE LETTERS IN ORDER!", Help = "Look at the picture and tap the letters in order. You can type them too.", MinSeconds = 2.8 },
	{ Id = "Count", Title = "HEAD COUNT", Hint = "HOW MANY?", Help = "Count them fast, then tap the right number.", MinSeconds = 2.8 },
	{ Id = "Tune", Title = "FIND THE SIGNAL", Hint = "DRAG, LET GO ON GREEN!", Help = "Drag until your wave looks like the gold one, then let go.", MinSeconds = 3 },
	{ Id = "Slice", Title = "SLICE THE SPAM", Hint = "SWIPE! NOT THE BOMBS!", Help = "Swipe through the junk mail while it flies. Don't touch the bombs!", MinSeconds = 3 },
	{ Id = "Jump", Title = "BUG JUMP", Hint = "TAP TO JUMP!", Help = "Jump over the bugs, but stay down when a bird flies by.", MinSeconds = 3.5 },
	{ Id = "Boss", Title = "SNEAKY SNACK", Hint = "HOLD TO SNACK!", Help = "Hold to snack while the boss sleeps. Let go before the boss looks!", MinSeconds = 4 },
	{ Id = "Cups", Title = "LOST FILE", Hint = "KEEP YOUR EYES ON IT!", Help = "Watch which folder gets the file, follow it, then tap that folder.", MinSeconds = 4 },
	{ Id = "Maze", Title = "FIND THE WIFI", Hint = "DRAG TO THE WIFI!", Help = "Drag the robot through the maze to the wifi.", MinSeconds = 4.5 },
	{ Id = "Match", Title = "MATCHING PAIRS", Hint = "REMEMBER THE PAIRS!", Help = "Look at the cards before they turn over, then find the pairs.", MinSeconds = 5 },
} :: { Info }

-- Spell, by length. No letter comes twice in a word, so every tile has one place.
MiniGames.Words = {
	[3] = { { "BUG", "🐛" }, { "CAT", "🐱" }, { "DOG", "🐶" }, { "BOX", "📦" }, { "KEY", "🔑" }, { "BUS", "🚌" }, { "PIG", "🐷" }, { "SUN", "🌞" } },
	[4] = { { "CODE", "💻" }, { "FISH", "🐟" }, { "CAKE", "🎂" }, { "DUCK", "🦆" }, { "FROG", "🐸" }, { "STAR", "⭐" }, { "GAME", "🎮" }, { "LION", "🦁" } },
	[5] = { { "TIGER", "🐯" }, { "MOUSE", "🐭" }, { "GHOST", "👻" }, { "TRAIN", "🚂" }, { "SNAKE", "🐍" }, { "CROWN", "👑" }, { "WHALE", "🐳" }, { "HEART", "💖" } },
	[6] = { { "ROCKET", "🚀" }, { "MONKEY", "🐵" }, { "DRAGON", "🐉" }, { "FLOWER", "🌼" }, { "PENCIL", "✏️" }, { "CASTLE", "🏰" }, { "SPIDER", "🕷️" }, { "GUITAR", "🎸" } },
	[7] = { { "DOLPHIN", "🐬" }, { "RAINBOW", "🌈" }, { "MONSTER", "👾" }, { "LOBSTER", "🦞" }, { "HAMSTER", "🐹" } },
} :: { { { string } } }

local byId: { [string]: Info } = {}
for _, info in MiniGames.List do
	byId[info.Id] = info
end

function MiniGames.Info(id: string): Info
	return byId[id]
end

-- A game that fits the build and wasn't played lately. `history` is the player's last games; the new one is added to it.
-- A game in `wanted` (today's quests ask for it) comes half of the time, so a quest never waits for luck.
function MiniGames.Pick(history: { string }, seconds: number, rng: Random, wanted: { string }?): string
	local fitting: { string } = {}
	for _, info in MiniGames.List do
		if seconds >= info.MinSeconds then
			table.insert(fitting, info.Id)
		end
	end
	local rest = math.floor(#fitting / 2) -- this many games have to wait
	for i = #history, 1, -1 do
		local at = if rest > 0 then table.find(fitting, history[i]) else nil
		if at then
			table.remove(fitting, at)
			rest -= 1
		end
	end
	local id = fitting[rng:NextInteger(1, #fitting)]
	for _, name in wanted or {} do
		if table.find(fitting, name) and rng:NextNumber() < 0.5 then
			id = name
			break
		end
	end
	table.insert(history, id)
	if #history > #MiniGames.List then
		table.remove(history, 1)
	end
	return id
end

local function lerp(from: number, to: number, share: number): number
	return from + (to - from) * share
end

-- Everything gets harder with the tier: smaller, faster, longer. Expert mode is harder again. All draft.
function MiniGames.Level(id: string, tierOrder: number, expert: boolean?): Level
	local hard = (tierOrder - 1) / 10 -- 0 for Common, 1 for Transcendental
	local small, fast = if expert then 0.78 else 1, if expert then 0.85 else 1
	if id == "Catch" then
		return {
			Gap = lerp(0.9, 0.5, hard) * fast, -- seconds between things
			Fall = lerp(1.5, 0.95, hard) * fast,
			Width = lerp(0.1, 0.065, hard) * small, -- half of the laptop
			BadChance = lerp(0.15, 0.4, hard),
		}
	elseif id == "Launch" then
		return { Fill = lerp(1.25, 0.65, hard) * fast, Zone = lerp(0.085, 0.045, hard) * small }
	elseif id == "Ride" then
		return { Speed = lerp(0.8, 1.5, hard) / fast, Width = lerp(0.16, 0.1, hard) * small, Gap = 0.4 }
	elseif id == "Copy" then
		return { Length = math.round(lerp(3, 7, hard)), Show = lerp(0.45, 0.26, hard) * fast }
	elseif id == "Plug" then
		return { Cables = math.round(lerp(3, 5, hard)), Seconds = lerp(1, 0.72, hard) * fast }
	elseif id == "Find" then
		return { Cells = CELLS[tierOrder], Seconds = lerp(1.2, 1.45, hard) * fast }
	elseif id == "Sort" then
		return { Swap = if tierOrder >= 4 then lerp(0.1, 0.4, hard) else 0, Seconds = lerp(0.9, 0.65, hard) * fast }
	elseif id == "PopUp" then
		-- Fakes: 0 for only an X, 1 for other buttons too, 2 when those look alike
		return { Cells = 4, Size = lerp(1, 0.72, hard) * small, Fakes = if tierOrder >= 7 then 2 elseif tierOrder >= 3 then 1 else 0, Seconds = lerp(0.95, 0.75, hard) * fast }
	elseif id == "Shadow" then
		return { Cells = math.round(lerp(3, 5, hard)), Seconds = lerp(1.25, 1, hard) * fast }
	elseif id == "Count" then
		return { Most = math.round(lerp(5, 12, hard)), Others = if tierOrder >= 4 then math.round(lerp(1, 5, hard)) else 0, Seconds = lerp(1.5, 2, hard) * fast }
	elseif id == "Drop" then
		return { Cross = lerp(1.5, 0.8, hard) * fast, Zone = lerp(0.095, 0.05, hard) * small }
	elseif id == "Tune" then
		return { Zone = lerp(0.06, 0.03, hard) * small, Seconds = lerp(1.8, 1.5, hard) * fast }
	elseif id == "Spell" then
		return { Length = math.round(lerp(3, 7, hard)), Seconds = lerp(0.75, 0.55, hard) * fast }
	elseif id == "Slice" then
		return { Gap = lerp(0.7, 0.45, hard) * fast, Air = lerp(1.5, 1.15, hard) * fast, BadChance = lerp(0.4, 0.5, hard) }
	elseif id == "Jump" then
		-- Clear: how high to be over a bug. Wide: how many seconds ahead the player can see.
		return { Gap = lerp(1.15, 0.75, hard) * fast, Clear = lerp(0.3, 0.5, hard) / small, Wide = lerp(1.8, 1.2, hard) * fast, BadChance = lerp(0.35, 0.5, hard) }
	elseif id == "Boss" then
		return { Nap = lerp(2.2, 1.6, hard), Warn = lerp(0.6, 0.38, hard) * fast }
	elseif id == "Cups" then
		return { Cells = math.round(lerp(3, 5, hard)), Swaps = math.round(lerp(2, 7, hard)), Move = lerp(0.5, 0.3, hard) * fast }
	elseif id == "Match" then
		return { Pairs = math.round(lerp(3, 6, hard)), Peek = lerp(1.3, 1.1, hard) * fast, Seconds = lerp(1.3, 1.15, hard) * fast }
	elseif id == "Maze" then
		return { Columns = math.round(lerp(4, 7, hard)), Seconds = lerp(2.8, 3.4, hard) * fast }
	end
	return {}
end

-- Ride: where the wave is, 0 (bottom) to 1 (top).
function MiniGames.WaveAt(wave: { number }, at: number): number
	return 0.5 + 0.25 * math.sin(wave[1] * at + wave[2]) + 0.13 * math.sin(1.7 * wave[1] * at + wave[3])
end

local function shuffled(count: number, rng: Random): { number }
	local list = {}
	for i = 1, count do
		list[i] = i
	end
	rng:Shuffle(list)
	return list
end

-- Where a step ends, or nil for a wall or no such step. 0 is left, 1 right, 2 up, 3 down.
function MiniGames.MazeStep(maze: Maze, cell: number, way: number): number?
	local by = if way == 0 then -1 elseif way == 1 then 1 elseif way == 2 then -maze.Columns elseif way == 3 then maze.Columns else nil
	if by and maze.Open[cell] and bit32.btest(maze.Open[cell], 2 ^ way) then
		return cell + by
	end
	return nil
end

-- One way between any two cells, no loops.
local function newMaze(columns: number, rng: Random): Maze
	local open = table.create(columns * MAZE_ROWS, 0)
	local seen: { [number]: boolean } = {}
	local function visit(cell: number)
		seen[cell] = true
		for _, turn in shuffled(4, rng) do
			local way = turn - 1
			local column, row = (cell - 1) % columns, math.floor((cell - 1) / columns)
			column += if way == 0 then -1 elseif way == 1 then 1 else 0
			row += if way == 2 then -1 elseif way == 3 then 1 else 0
			local other = row * columns + column + 1
			if column >= 0 and column < columns and row >= 0 and row < MAZE_ROWS and not seen[other] then
				open[cell] += 2 ^ way
				open[other] += 2 ^ bit32.bxor(way, 1) -- the opposite way
				visit(other)
			end
		end
	end
	visit(rng:NextInteger(1, #open))
	local start = rng:NextInteger(0, MAZE_ROWS - 1) * columns + 1
	local maze: Maze = { Columns = columns, Open = open, Start = start, Goal = start }
	local far = 0
	local function walk(cell: number, from: number?, steps: number) -- the wifi is as far away as it can be
		if steps > far then
			far, maze.Goal = steps, cell
		end
		for way = 0, 3 do
			local to = MiniGames.MazeStep(maze, cell, way)
			if to and to ~= from then
				walk(to, cell, steps + 1)
			end
		end
	end
	walk(start, nil, 0)
	return maze
end

-- The way through a maze comes as one number: 1, then every step as a digit in base 4. Checked from the end back to the start.
local function solvesMaze(maze: Maze, path: number): boolean
	local cell = maze.Goal
	for _ = 1, MAZE_STEPS do
		if not (path >= 4) then
			break
		end
		local back = MiniGames.MazeStep(maze, cell, if path % 4 == 0 then 1 elseif path % 4 == 1 then 0 elseif path % 4 == 2 then 3 elseif path % 4 == 3 then 2 else -1)
		if not back then
			return false
		end
		cell = back
		path = math.floor(path / 4)
	end
	return path == 1 and cell == maze.Start
end

-- Things that come one after the other: X is where, or 0.5 when it doesn't matter.
local function comingPlan(id: string, level: Level, seconds: number, rng: Random): Plan
	local targets: { Target } = {}
	local good = 0
	local function add(at: number, x: number, bad: boolean)
		good += if bad then 0 else 1
		table.insert(targets, { At = at, X = x, Bad = bad })
	end
	local last = seconds - 0.35
	if id == "Boss" then
		local looks = {}
		local at, awake, fromAt, toAt = 0.8, false, 0, 1.2 + rng:NextNumber(0.6, 1) * level.Nap
		while at <= last do
			while at >= toAt do
				awake = not awake
				fromAt, toAt = toAt, toAt + (if awake then rng:NextNumber(0.9, 1.5) else rng:NextNumber(0.6, 1.2) * level.Nap + 0.3)
				if awake then
					table.insert(looks, { fromAt, toAt })
				end
			end
			-- Only judged when it is clear what to do: not in the moment that things change.
			if awake and at >= fromAt + 0.15 or not awake and at >= fromAt + 0.45 and at <= toAt - level.Warn then
				add(at, 0.5, awake)
			end
			at += BOSS_EVERY
		end
		return { Id = id, Par = math.max(1, good * RIDE_SHARE), Targets = targets, Looks = looks }
	end
	local at = if id == "Jump" then 1.3 else level.Air / 2 + 0.3
	while at <= last do
		add(at, if id == "Slice" then rng:NextNumber(0.12, 0.88) else 0.5, #targets > 0 and rng:NextNumber() < level.BadChance)
		at += level.Gap * (if id == "Jump" then rng:NextNumber(1, 1.35) else rng:NextNumber(0.7, 1.3))
	end
	return { Id = id, Par = good, Targets = targets }
end

function MiniGames.Plan(id: string, tierOrder: number, seconds: number, rng: Random, expert: boolean?): Plan
	if id == "Squash" then
		return { Id = id, Par = 1, Bugs = BugGame.Plan(tierOrder, seconds, rng, expert) }
	end
	local level = MiniGames.Level(id, tierOrder, expert)
	local usable = math.max(0.6, seconds - QUIET)
	if id == "Slice" or id == "Jump" or id == "Boss" then
		return comingPlan(id, level, seconds, rng)
	end

	if id == "Catch" or id == "Ride" then
		local plan: Plan = { Id = id, Par = 0, Targets = {} }
		local targets = plan.Targets :: { Target }
		local first = if id == "Catch" then math.min(level.Fall, seconds / 2) else 1.2
		local slots = math.max(1, math.floor((seconds - 0.35 - first) / level.Gap))
		local x, good = 0.5, 0
		if id == "Ride" then
			plan.Wave = { level.Speed, rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28) }
		end
		for i = 0, slots do
			local at = first + i * level.Gap
			local bad = false
			if plan.Wave then
				x = MiniGames.WaveAt(plan.Wave, at)
			else
				-- Never further than a player can move in time, but never right where they already are.
				local move = rng:NextNumber(0.12, math.min(0.42, 0.95 * level.Gap)) * (if rng:NextNumber() < 0.5 then -1 else 1)
				x = if x + move < 0.08 or x + move > 0.92 then x - move else x + move
				bad = i > 0 and rng:NextNumber() < level.BadChance
			end
			if not bad then
				good += 1
			end
			table.insert(targets, { At = at, X = x, Bad = bad })
		end
		plan.Par = if id == "Ride" then good * RIDE_SHARE else good
		return plan
	end

	local perPoint: number, perRound: number = level.Seconds, 1 -- seconds for one point, points in one round
	if id == "Launch" then
		perPoint = level.Fill * 0.7 + 0.55
	elseif id == "Copy" then
		perRound = math.clamp(math.floor((usable - 0.5) / (level.Show + 0.45)), 2, level.Length)
		perPoint = level.Show + 0.45 + 0.5 / perRound
	elseif id == "Plug" then
		perRound = level.Cables
	elseif id == "Spell" then
		perRound = level.Length
	elseif id == "Drop" then
		perPoint = level.Cross * 0.7 + 0.6
	elseif id == "Match" then
		perRound = level.Pairs
		perPoint += level.Peek / perRound
	elseif id == "Cups" then
		level.Swaps = math.clamp(math.floor((usable - 1.5) / level.Move), 1, level.Swaps)
		perPoint = level.Swaps * level.Move + 1.5
	end
	local deck: { number } = {} -- pictures and words, so the same one doesn't come twice in a row
	local function deal(count: number): number
		if #deck == 0 then
			deck = shuffled(count, rng)
		end
		return table.remove(deck) :: number
	end
	local par = math.max(1, math.floor(usable / perPoint))
	local rounds: { Round } = {}
	for _ = 1, math.ceil(par * 2 / perRound) + 3 do -- more than anyone needs, so a mistake can be made up for
		local round: Round = {}
		if id == "Launch" then
			round.Goal = rng:NextNumber(0.5, 0.9)
		elseif id == "Copy" then
			local pads = {}
			for i = 1, perRound do
				pads[i] = rng:NextInteger(1, PADS)
			end
			round.Pads = pads
		elseif id == "Plug" then
			round.Left, round.Right = shuffled(level.Cables, rng), shuffled(level.Cables, rng)
		elseif id == "Find" then
			round.Cells, round.Answer, round.Look = level.Cells, rng:NextInteger(1, level.Cells), rng:NextInteger(1, LOOKS)
		elseif id == "PopUp" then
			round.Cells, round.Answer, round.Look = level.Cells, rng:NextInteger(1, level.Cells), deal(LOOKS)
		elseif id == "Shadow" then
			round.Cells, round.Answer, round.Look = level.Cells, rng:NextInteger(1, level.Cells), deal(LOOKS)
			local options = shuffled(LOOKS, rng)
			table.remove(options, table.find(options, round.Look))
			table.insert(options, round.Answer :: number, round.Look :: number)
			round.Options = table.move(options, 1, level.Cells, 1, {})
		elseif id == "Count" then
			local many = rng:NextInteger(2, level.Most)
			local lowest = math.max(1, many - rng:NextInteger(0, NUMBERS - 1))
			local options = {}
			for i, place in shuffled(NUMBERS, rng) do
				options[i] = lowest + place - 1
			end
			round.Cells, round.Options, round.Answer = NUMBERS, options, table.find(options, many)
			round.Look, round.Others = rng:NextInteger(1, LOOKS), level.Others
		elseif id == "Drop" then
			round.Goal = rng:NextNumber(0.15, 0.85)
		elseif id == "Tune" then
			round.Goal = rng:NextNumber(0.08, 0.92)
		elseif id == "Spell" then
			round.Look, round.Pads = deal(#MiniGames.Words[perRound]), shuffled(perRound, rng)
		elseif id == "Match" then
			local cards = {}
			for i, look in table.move(shuffled(LOOKS, rng), 1, perRound, 1, {}) do
				cards[i * 2 - 1], cards[i * 2] = look, look
			end
			rng:Shuffle(cards)
			round.Cards = cards
		elseif id == "Maze" then
			round.Maze = newMaze(level.Columns, rng)
		elseif id == "Cups" then
			local place, swaps = rng:NextInteger(1, level.Cells), {}
			round.Look = place -- where the file goes in
			for i = 1, level.Swaps do
				local two = shuffled(level.Cells, rng)
				if place ~= two[1] and place ~= two[2] and rng:NextNumber() < 0.6 then
					two[1] = place -- mostly the one that matters
				end
				swaps[i] = { two[1], two[2] }
				place = if place == two[1] then two[2] elseif place == two[2] then two[1] else place
			end
			round.Cells, round.Swaps, round.Answer = level.Cells, swaps, place
		else
			local bug, swapped = rng:NextNumber() < 0.5, rng:NextNumber() < level.Swap
			round.Bug, round.Look = bug, rng:NextInteger(1, LOOKS)
			round.Answer = if bug ~= swapped then 1 else 2 -- bugs go left, unless the sides are swapped
		end
		table.insert(rounds, round)
	end
	return { Id = id, Par = par, Rounds = rounds }
end

function MiniGames.New(plan: Plan, tierOrder: number, expert: boolean?): State
	return {
		Plan = plan,
		Level = MiniGames.Level(plan.Id, tierOrder, expert),
		Squash = if plan.Bugs then BugGame.New(tierOrder, plan.Bugs, expert) else nil,
		Next = 1,
		Step = 1,
		Linked = {},
		HeldAt = nil,
		Points = 0,
		Combo = 0,
		LastInput = -1,
	}
end

local function score(state: State, hit: Hit, points: number): Hit
	state.Points += points
	state.Combo = if points > 0 then state.Combo + 1 else 0
	return hit
end

local function nextRound(state: State)
	state.Next += 1
	state.Step = 1
	state.HeldAt = nil
	table.clear(state.Linked)
end

-- One move. `at` is seconds since the build started. What `value` means:
--   Squash: the lane. Catch and Ride: where the player is, 0 to 1. Launch: 1 to hold, 0 to let go.
--   Copy: the pad. Plug: plug * 10 + socket. Find: the picture. Sort: 1 is left, 2 is right.
--   Drop and Tune: where, 0 to 1. Jump: how high, 0 to 1. Boss: 1 while snacking. Slice: which target. Spell: the tile.
--   Match: card * 100 + card. Maze: the way (see solvesMaze). PopUp, Shadow, Count and Cups: the choice.
-- `round` keeps both sides together when a message gets lost. value and round come from the client, so they can be anything.
function MiniGames.Input(state: State, at: number, value: any, round: any?): (Hit?, number?)
	if typeof(value) ~= "number" then
		return nil
	end
	local plan, level = state.Plan, state.Level
	if state.Squash then
		return BugGame.Tap(state.Squash, at, value)
	end

	if plan.Targets then
		local targets = plan.Targets
		if plan.Id == "Slice" then -- several can be in the air, so the player says which one
			local thing = targets[value]
			if not thing or state.Linked[value] or not (math.abs(thing.At - at) <= level.Air / 2 + JUDGE_SLACK) then
				return nil
			end
			state.Linked[value] = true
			state.LastInput = at
			return score(state, if thing.Bad then "Friend" else "Perfect", if thing.Bad then -1 else 1), value
		end
		while targets[state.Next] and targets[state.Next].At < at - JUDGE_SLACK do
			state.Next += 1
		end
		local index = state.Next
		local target = targets[index]
		if not target or target.At > at + JUDGE_SLACK then
			return nil
		end
		state.Next += 1
		state.LastInput = at
		if plan.Id == "Boss" then
			if value ~= 1 then
				return nil, index
			end
			return score(state, if target.Bad then "Friend" else "Good", if target.Bad then -1 else 1), index
		elseif plan.Id == "Jump" then
			if target.Bad then
				return if value < level.Clear then nil else score(state, "Friend", -0.75), index
			end
			local over = value >= level.Clear
			return score(state, if over then "Good" else "Miss", if over then 1 else -0.5), index
		end
		local off = math.abs(value - target.X)
		local near = off <= level.Width
		if target.Bad then
			return if near then score(state, "Friend", BAD_POINTS) else nil, index
		elseif not near then
			return score(state, "Miss", 0), index
		end
		return score(state, if off <= level.Width / 2 then "Perfect" else "Good", 1), index
	end

	local rounds = plan.Rounds :: { Round }
	if at < state.LastInput + MIN_INPUT_GAP then
		return nil
	end
	if typeof(round) == "number" and round > state.Next and round <= #rounds and round % 1 == 0 then
		state.Next = round - 1
		nextRound(state)
	end
	local index = state.Next
	local now = rounds[index]
	if not now then
		return nil
	end

	if plan.Id == "Launch" then
		if value == 1 then
			state.HeldAt = at
		elseif value == 0 and state.HeldAt then
			local off = math.abs((at - state.HeldAt) / level.Fill - (now.Goal :: number))
			nextRound(state)
			state.LastInput = at
			if off > level.Zone then
				return score(state, "Miss", -0.3), index
			end
			local perfect = off <= level.Zone * 0.45
			return score(state, if perfect then "Perfect" else "Good", if perfect then 1 else GOOD_POINTS), index
		end
		return nil
	elseif plan.Id == "Plug" then
		local left, right = now.Left :: { number }, now.Right :: { number }
		for plug, color in left do
			for socket, other in right do
				if value ~= plug * 10 + socket or state.Linked[plug] then
					continue
				end
				state.LastInput = at
				if color ~= other then
					return score(state, "Miss", -1 / (#left - 1)), index
				end
				state.Linked[plug] = true
				state.Step += 1
				if state.Step > #left then
					nextRound(state)
					return score(state, "Perfect", 1), index
				end
				return score(state, "Good", 1), index
			end
		end
		return nil
	end

	if now.Cards then
		local first, second = math.floor(value / 100), value % 100
		local one, other = now.Cards[first], now.Cards[second]
		if not one or not other or first == second or state.Linked[first] or state.Linked[second] then
			return nil
		end
		state.LastInput = at
		if one ~= other then
			return score(state, "Miss", -0.3), index
		end
		state.Linked[first], state.Linked[second] = true, true
		state.Step += 1
		if state.Step > #now.Cards / 2 then
			nextRound(state)
			return score(state, "Perfect", 1), index
		end
		return score(state, "Good", 1), index
	end

	state.LastInput = at
	if now.Goal then -- Drop and Tune
		local off = math.abs(value - now.Goal)
		nextRound(state)
		if not (off <= level.Zone) then
			return score(state, "Miss", -0.3), index
		end
		local perfect = off <= level.Zone * 0.45
		return score(state, if perfect then "Perfect" else "Good", if perfect then 1 else GOOD_POINTS), index
	elseif now.Maze then
		local there = solvesMaze(now.Maze, value)
		nextRound(state)
		return score(state, if there then "Perfect" else "Miss", if there then 1 else -0.3), index
	elseif now.Pads then
		if plan.Id == "Spell" and value ~= now.Pads[state.Step] then
			local used = table.find(now.Pads, value)
			if used and used < state.Step then
				return nil
			end
			return score(state, "Miss", -0.75), index -- the same word goes on
		end
		if value ~= now.Pads[state.Step] then
			nextRound(state)
			return score(state, "Miss", -1 / (PADS - 1)), index
		end
		state.Step += 1
		if state.Step > #now.Pads then
			nextRound(state)
			return score(state, "Perfect", 1), index
		end
		return score(state, "Good", 1), index
	end
	local choices = now.Cells or 2
	nextRound(state)
	if value == now.Answer then
		return score(state, "Perfect", 1), index
	end
	return score(state, "Miss", math.min(-0.25, -1 / (choices - 1))), index
end

-- False for a build the player only waited for.
function MiniGames.WasPlayed(state: State): boolean
	return if state.Squash then BugGame.WasPlayed(state.Squash) else state.LastInput >= 0
end

-- 0 to 1.
function MiniGames.Score(state: State): number
	return if state.Squash then BugGame.Score(state.Squash) else math.clamp(state.Points / state.Plan.Par, 0, 1)
end

return MiniGames
