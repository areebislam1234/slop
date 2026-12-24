--!strict
-- The 8 mini-games played while an app builds. Each one uses your hands or head in a different way.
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
	Goal: number?, -- Launch: how full, 0 to 1
	Pads: { number }?, -- Copy: the pads to repeat, 1 to 4
	Left: { number }?, -- Plug: the color of each plug
	Right: { number }?, -- Plug: the color of each socket
	Cells: number?, -- Find: how many pictures
	Answer: number?, -- Find: the odd one out; Sort: 1 is left, 2 is right
	Bug: boolean?, -- Sort: this card is a bug
	Look: number?, -- which picture to show
}
export type Plan = {
	Id: string,
	Par: number, -- points for a full score
	Bugs: { BugGame.Bug }?, -- Squash
	Targets: { Target }?, -- Catch and Ride: judged at set times
	Rounds: { Round }?, -- the others: as fast as the player can go
	Wave: { number }?, -- Ride: speed, then two starting points
}
export type Level = { [string]: number }
export type State = {
	Plan: Plan,
	Level: Level,
	Squash: BugGame.Game?,
	Next: number, -- the target or round it is about now
	Step: number, -- Copy: the next pad; Plug: the next cable
	Linked: { [number]: boolean }, -- Plug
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
} :: { Info }

local byId: { [string]: Info } = {}
for _, info in MiniGames.List do
	byId[info.Id] = info
end

function MiniGames.Info(id: string): Info
	return byId[id]
end

-- A game that fits the build and wasn't played lately. `history` is the player's last games; the new one is added to it.
function MiniGames.Pick(history: { string }, seconds: number, rng: Random): string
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

function MiniGames.Plan(id: string, tierOrder: number, seconds: number, rng: Random, expert: boolean?): Plan
	if id == "Squash" then
		return { Id = id, Par = 1, Bugs = BugGame.Plan(tierOrder, seconds, rng, expert) }
	end
	local level = MiniGames.Level(id, tierOrder, expert)
	local usable = math.max(0.6, seconds - QUIET)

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

	state.LastInput = at
	if now.Pads then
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
