--!strict
-- Expert ranks: a ladder for players who are good at the mini-games. Points come only from great expert games and never go down.
-- They are TotalCounts.ExpertPoints in the save. Numbers are drafts.
local JOBS = {
	{ Name = "Intern", Icon = "☕" },
	{ Name = "Junior Dev", Icon = "🔧" },
	{ Name = "Developer", Icon = "💻" },
	{ Name = "Senior Dev", Icon = "🧠" },
	{ Name = "Tech Lead", Icon = "🎧" },
	{ Name = "Architect", Icon = "📐" },
	{ Name = "CTO", Icon = "🛰️" },
	{ Name = "Founder", Icon = "🚀" },
	{ Name = "Icon", Icon = "🌟" },
	{ Name = "Legend", Icon = "👑" },
}
local LEVELS = { "I", "II", "III" }
local STREAK_STEP, STREAK_MAX = 25, 5 -- every 25 streak points raise what a great game is worth, up to 5x

local Ranks = { Count = #JOBS * #LEVELS }

-- Points for a rank: 6 for the first, about 3,000 for the tenth, about 58,000 for the last.
function Ranks.Needs(rank: number): number
	if rank <= 0 then
		return 0
	end
	local raw = 6 * rank ^ 2.7
	local step = 10 ^ math.max(0, math.floor(math.log10(raw)) - 1)
	return math.floor(raw / step) * step
end

-- 0 before the first rank.
function Ranks.At(points: number): number
	local rank = 0
	while rank < Ranks.Count and points >= Ranks.Needs(rank + 1) do
		rank += 1
	end
	return rank
end

function Ranks.Name(rank: number): string
	if rank <= 0 then
		return "No rank yet"
	end
	return JOBS[(rank - 1) // #LEVELS + 1].Name .. " " .. LEVELS[(rank - 1) % #LEVELS + 1]
end

function Ranks.Icon(rank: number): string
	return JOBS[math.max(0, rank - 1) // #LEVELS + 1].Icon
end

-- What a great game counts for, from the streak before it.
function Ranks.StreakMult(run: number): number
	return math.min(STREAK_MAX, 1 + run // STREAK_STEP)
end

-- In average builds.
function Ranks.Reward(rank: number): number
	return 3 + 2 * rank
end

return table.freeze(Ranks)
