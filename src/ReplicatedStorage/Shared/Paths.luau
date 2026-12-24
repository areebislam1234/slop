--!strict
-- Startup paths: how a player likes to run their office. Free, optional, and about equally good; which one fits depends on how you play.
-- Never rename an Id: it is saved in Data.Path, and builds are counted as "Path" .. Id. All numbers are drafts.
export type Path = { Id: string, Name: string, Icon: string, Text: string, For: string, TimeMult: number, PayMult: number, StarMult: number }

local Paths = {
	BuildsNeeded = 15, -- shipped apps before paths and expert mode open, so the first minutes stay simple
}

-- Keep each Text true to its numbers.
Paths.List = {
	{ Id = "Fast", Name = "Move Fast", Icon = "🏎️", Text = "Builds take 25% less time and pay 10% less.", For = "Best if you play every mini-game", TimeMult = 0.75, PayMult = 0.9, StarMult = 1 },
	{ Id = "Craft", Name = "Polish Everything", Icon = "💎", Text = "Builds take 25% longer and pay 50% more.", For = "Best if you like to sit back", TimeMult = 1.25, PayMult = 1.5, StarMult = 1 },
	{ Id = "Viral", Name = "Go Viral", Icon = "📣", Text = "Five-star boosts are twice as strong. Builds pay 10% less.", For = "Best if you ship non-stop", TimeMult = 1, PayMult = 0.9, StarMult = 2 },
} :: { Path }

local NONE: Path = { Id = "", Name = "No path yet", Icon = "🧭", Text = "", For = "", TimeMult = 1, PayMult = 1, StarMult = 1 }

-- id can be anything. Nil if there is no such path.
function Paths.Find(id: unknown): Path?
	for _, path in Paths.List do
		if path.Id == id then
			return path
		end
	end
	return nil
end

-- The player's path, or one that changes nothing.
function Paths.Get(id: string): Path
	return Paths.Find(id) or NONE
end

return table.freeze(Paths)
