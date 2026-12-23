--!strict
-- "Squash the bugs!": the mini-game played while an app builds. Bugs crawl into a ring; tap as each one gets there.
-- The server scores it. The client runs the same rules to show hits right away.
export type Level = {
	Bugs: number,
	Window: number, -- a tap counts if it is within this many seconds of the bug reaching the ring
	Gap: number, -- seconds between bugs
	CrawlSeconds: number, -- from appearing to reaching the ring
}
export type Game = {
	Level: Level,
	Bugs: { number },
	Next: number, -- first bug that has not been hit or missed yet
	Points: number,
	LastTap: number,
}
export type Hit = "Perfect" | "Good" | "Miss"

local FIRST_BUG = 1 -- seconds, so the player can get ready
local LAST_BUG = 0.5 -- seconds left after the last bug
local PERFECT_SHARE = 0.4 -- the middle of the window
local GOOD_POINTS = 0.6
local MISTAP_POINTS = -0.3 -- so tapping wildly doesn't work
local MIN_TAP_GAP = 0.05

local BugGame = {}

-- Rarer tiers have more bugs, less time between them, faster crawling and tighter timing (draft).
function BugGame.Level(tierOrder: number): Level
	local step = tierOrder - 1 -- 0 for Common, 10 for Transcendental
	return {
		Bugs = 2 + step,
		Window = 0.24 - step * 0.012,
		Gap = 1.3 - step * 0.05,
		CrawlSeconds = 1.6 - step * 0.07,
	}
end

function BugGame.Plan(tierOrder: number, buildSeconds: number, rng: Random): { number }
	local level = BugGame.Level(tierOrder)
	-- Upgraded Common builds get very short, so the quiet time at both ends shrinks with them.
	local first = math.min(FIRST_BUG, buildSeconds / 3)
	local room = buildSeconds - first - math.min(LAST_BUG, buildSeconds / 6)
	local gap = math.min(level.Gap, room / level.Bugs)
	local bugs = {}
	for i = 1, level.Bugs do
		-- Each bug lands somewhere in the first 40% of its own slot, so the rhythm can't be guessed.
		bugs[i] = first + (i - 1 + rng:NextNumber(0, 0.4)) * gap
	end
	return bugs
end

function BugGame.New(tierOrder: number, bugs: { number }): Game
	return { Level = BugGame.Level(tierOrder), Bugs = bugs, Next = 1, Points = 0, LastTap = -1 }
end

-- `at` is seconds since the build started. Returns the hit and which bug it hit, or nil for a double tap.
function BugGame.Tap(game: Game, at: number): (Hit?, number?)
	if at < game.LastTap + MIN_TAP_GAP then
		return nil
	end
	game.LastTap = at
	while game.Bugs[game.Next] and at > game.Bugs[game.Next] + game.Level.Window do
		game.Next += 1 -- that bug got away
	end
	local bug = game.Next
	local off = if game.Bugs[bug] then math.abs(at - game.Bugs[bug]) else math.huge
	if off > game.Level.Window then
		if game.Bugs[bug] then
			game.Points += MISTAP_POINTS
		end
		return "Miss"
	end
	game.Next += 1
	local perfect = off <= game.Level.Window * PERFECT_SHARE
	game.Points += if perfect then 1 else GOOD_POINTS
	return if perfect then "Perfect" else "Good", bug
end

-- 0 (no hits) to 1 (every bug hit perfectly).
function BugGame.Score(game: Game): number
	return math.clamp(game.Points / #game.Bugs, 0, 1)
end

return BugGame
