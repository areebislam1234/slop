--!strict
-- "Squash the bugs!": the mini-game played while an app builds. Bugs crawl into a ring; tap as each one gets there.
-- Every tier plays differently (see TWISTS) and the bugs keep coming until the build is done.
-- The server scores it. The client runs the same rules to show hits right away.
export type Bug = {
	At: number, -- when it reaches the ring, in seconds after the build starts
	Lane: number, -- 1 is the top lane
	Friend: boolean, -- a helper bot: tapping it costs points
	Crawl: number, -- seconds from appearing to reaching the ring
}
export type Level = {
	Name: string,
	Hint: string,
	Window: number, -- a tap counts if it is within this many seconds of the bug reaching the ring
	Gap: number, -- average seconds between bugs
	Crawl: number,
	Lanes: number,
	Hops: boolean, -- moves in jumps instead of crawling
	Ghosts: boolean, -- fades on the way, and pops back at the ring
	Friends: boolean, -- some of them are helper bots
	Racers: boolean, -- some run much faster than others
	Twins: boolean, -- some come in quick pairs
}
export type Game = {
	Level: Level,
	Bugs: { Bug },
	Done: { [number]: boolean }, -- tapped already
	Next: number, -- first bug that can still be tapped
	Total: number, -- bugs to squash; friends don't count
	Points: number,
	Combo: number,
	LastTap: number,
}
export type Hit = "Perfect" | "Good" | "Miss" | "Friend"

local FIRST_BUG = 0.9 -- seconds, so the player can get ready
local LAST_BUG = 0.35 -- seconds before the build ends, so the last tap still reaches the server in time
local PERFECT_SHARE = 0.4 -- the middle of the window
local GOOD_POINTS = 0.6
local MISTAP_POINTS = -0.3 -- so tapping wildly doesn't work
local FRIEND_POINTS = -0.5
local FRIEND_CHANCE = 0.25
local TWIN_CHANCE = 0.35
local TWIN_GAP = 0.3
local MIN_TAP_GAP = 0.05
-- Expert mode: the same games, but tighter timing, more bugs, and faster ones (draft).
local EXPERT_WINDOW, EXPERT_GAP, EXPERT_CRAWL = 0.75, 0.8, 0.8

type Twist = { Name: string, Hint: string, Lanes: number, Hops: boolean?, Ghosts: boolean?, Friends: boolean?, Racers: boolean?, Twins: boolean? }
-- In tier order. Nearly every tier adds one new idea; the top ones mix them.
local TWISTS: { Twist } = {
	{ Name = "SQUASH THE BUGS", Hint = "HIT THEM IN THE RING!", Lanes = 1 },
	{ Name = "BUG HOP", Hint = "THEY JUMP!", Lanes = 1, Hops = true },
	{ Name = "DOUBLE TROUBLE", Hint = "TWO LANES!", Lanes = 2 },
	{ Name = "GHOST BUGS", Hint = "HIT WHEN THEY POP BACK!", Lanes = 2, Ghosts = true },
	{ Name = "SAVE THE BOTS", Hint = "DON'T HIT ROBOTS!", Lanes = 2, Friends = true },
	{ Name = "TRIPLE HOP", Hint = "THREE LANES!", Lanes = 3, Hops = true },
	{ Name = "BUG RACERS", Hint = "SOME ARE FAST!", Lanes = 3, Racers = true },
	{ Name = "TWIN GLITCH", Hint = "THEY COME IN PAIRS!", Lanes = 3, Twins = true },
	{ Name = "GHOST BOTS", Hint = "DON'T HIT GHOST ROBOTS!", Lanes = 3, Ghosts = true, Friends = true },
	{ Name = "HYPER RACE", Hint = "PAIRS, BOTS AND RACERS!", Lanes = 3, Friends = true, Racers = true, Twins = true },
	{ Name = "TOTAL CHAOS", Hint = "EVERYTHING AT ONCE!", Lanes = 3, Hops = true, Ghosts = true, Friends = true, Racers = true, Twins = true },
}

local BugGame = {
	GreatScore = 0.7, -- counts as a great score
	ExpertBonusMult = 2, -- expert mode doubles the bonus for playing well
}

-- Rarer tiers also have less time between bugs, faster crawling and tighter timing (draft).
function BugGame.Level(tierOrder: number, expert: boolean?): Level
	local step = tierOrder - 1 -- 0 for Common, 10 for Transcendental
	local twist = TWISTS[tierOrder]
	return {
		Name = twist.Name,
		Hint = twist.Hint,
		Window = (0.2 - step * 0.006) * (if expert then EXPERT_WINDOW else 1),
		Gap = (0.9 - step * 0.02) * (if expert then EXPERT_GAP else 1),
		Crawl = (1.5 - step * 0.04) * (if expert then EXPERT_CRAWL else 1),
		Lanes = twist.Lanes,
		Hops = twist.Hops == true,
		Ghosts = twist.Ghosts == true,
		Friends = twist.Friends == true,
		Racers = twist.Racers == true,
		Twins = twist.Twins == true,
	}
end

-- Bugs from the start of the build to its end, however long it takes.
function BugGame.Plan(tierOrder: number, buildSeconds: number, rng: Random, expert: boolean?): { Bug }
	local level = BugGame.Level(tierOrder, expert)
	-- Upgraded Common builds get very short, so the quiet time at both ends shrinks with them.
	local first = math.min(FIRST_BUG, buildSeconds / 3)
	local last = buildSeconds - math.min(LAST_BUG, buildSeconds / 6)
	local slots = math.max(1, math.round((last - first) / level.Gap))
	local gap = (last - first) / slots
	local bugs: { Bug } = {}
	local rest = false -- the slot after a pair stays empty
	for i = 0, slots do
		if rest and i < slots then
			rest = false
			continue
		end
		-- Off the beat a little, so the rhythm can't be guessed. The first and last stay put.
		local at = first + i * gap
		if i > 0 and i < slots then
			at += rng:NextNumber(-0.2, 0.2) * gap
		end
		local bug: Bug = {
			At = at,
			Lane = rng:NextInteger(1, level.Lanes),
			Friend = level.Friends and i > 0 and i < slots and rng:NextNumber() < FRIEND_CHANCE,
			Crawl = level.Crawl * (if level.Racers then rng:NextNumber(0.6, 1.2) else 1),
		}
		table.insert(bugs, bug)
		if level.Twins and not bug.Friend and i < slots - 1 and gap > TWIN_GAP * 1.8 and rng:NextNumber() < TWIN_CHANCE then
			local twin = table.clone(bug)
			twin.At += TWIN_GAP
			table.insert(bugs, twin)
			rest = true
		end
	end
	return bugs
end

function BugGame.New(tierOrder: number, bugs: { Bug }, expert: boolean?): Game
	local total = 0
	for _, bug in bugs do
		if not bug.Friend then
			total += 1
		end
	end
	return { Level = BugGame.Level(tierOrder, expert), Bugs = bugs, Done = {}, Next = 1, Total = total, Points = 0, Combo = 0, LastTap = -1 }
end

-- Forgets the bugs that got away before `at`. A missed bug ends the combo.
function BugGame.Pass(game: Game, at: number)
	while game.Bugs[game.Next] and at > game.Bugs[game.Next].At + game.Level.Window do
		if not game.Done[game.Next] and not game.Bugs[game.Next].Friend then
			game.Combo = 0
		end
		game.Next += 1
	end
end

-- `at` is seconds since the build started. Returns the hit and which bug it hit, or nil for a double tap.
function BugGame.Tap(game: Game, at: number, lane: number): (Hit?, number?)
	if at < game.LastTap + MIN_TAP_GAP then
		return nil
	end
	game.LastTap = at
	BugGame.Pass(game, at)
	if not game.Bugs[game.Next] then
		return "Miss" -- nothing left to squash, so it costs nothing
	end
	local index, window = game.Next, game.Level.Window
	while game.Bugs[index] and game.Bugs[index].At <= at + window do
		local bug = game.Bugs[index]
		if bug.Lane == lane and not game.Done[index] then
			game.Done[index] = true
			if bug.Friend then
				game.Points += FRIEND_POINTS
				game.Combo = 0
				return "Friend", index
			end
			local perfect = math.abs(at - bug.At) <= window * PERFECT_SHARE
			game.Points += if perfect then 1 else GOOD_POINTS
			game.Combo += 1
			return if perfect then "Perfect" else "Good", index
		end
		index += 1
	end
	game.Points += MISTAP_POINTS
	game.Combo = 0
	return "Miss"
end

-- False for a build the player only waited for.
function BugGame.WasPlayed(game: Game): boolean
	return game.LastTap >= 0
end

-- 0 (no hits) to 1 (every bug hit perfectly).
function BugGame.Score(game: Game): number
	return math.clamp(game.Points / game.Total, 0, 1)
end

return BugGame
