--!strict
-- Quests, first steps, review milestones and the season: do something a number of times, then claim a fixed reward.
-- The server counts; the windows show. All numbers are drafts. Never rename an Id: claimed ones are saved.
local Daily = require(script.Parent.Daily)
local Rewards = require(script.Parent.Rewards)

export type Kind = "Daily" | "Weekly" | "Start" | "Reviews" | "Season"
export type Goal = {
	Id: string,
	Kind: Kind,
	Event: string, -- what is counted
	Count: number,
	Text: string,
	Reward: Rewards.Reward,
	Paid: boolean?, -- needs the Season Pass
}
type Counter = {
	DayCounts: { [string]: number },
	WeekCounts: { [string]: number },
	TotalCounts: { [string]: number },
	DayClaimed: { [string]: boolean },
	WeekClaimed: { [string]: boolean },
	GoalsClaimed: { [string]: boolean },
	SeasonClaimed: { [string]: boolean },
	SeasonApps: number,
	ReviewsSeen: { [string]: boolean },
}

local DAILY_SHOWN = 3
local SEASON_STEPS = 10
local APPS_PER_STEP = 10

local function goal(kind: Kind, id: string, event: string, count: number, text: string, reward: Rewards.Reward): Goal
	return { Id = id, Kind = kind, Event = event, Count = count, Text = text, Reward = reward }
end

local daily = {
	goal("Daily", "DQ01", "Build", 5, "Ship 5 apps", { Builds = 3 }),
	goal("Daily", "DQ02", "GoodReview", 3, "Get 3 reviews with 4 or 5 stars", { Builds = 3 }),
	goal("Daily", "DQ03", "Reply", 2, "Reply to 2 reviews", { BoostBuilds = 2 }),
	goal("Daily", "DQ04", "DailyPrompt", 1, "Build the Prompt of the Day", { Builds = 3 }),
	goal("Daily", "DQ05", "PerfectBugs", 1, "Squash the bugs with a great score", { Builds = 3 }),
	goal("Daily", "DQ06", "Golden", 1, "Build a golden prompt", { Builds = 4 }),
}
local weekly = {
	goal("Weekly", "WQ01", "Build", 50, "Ship 50 apps", { Builds = 15 }),
	goal("Weekly", "WQ02", "NewReview", 8, "Find 8 new reviews", { Builds = 10 }),
	goal("Weekly", "WQ03", "FiveStar", 10, "Get 10 five-star reviews", { Builds = 12 }),
	goal("Weekly", "WQ04", "Fix", 3, "Finish 3 fix-its", { BoostBuilds = 10 }),
	goal("Weekly", "WQ05", "DailyPrompt", 4, "Build 4 Prompts of the Day", { Builds = 12 }),
}
local start = {
	goal("Start", "ST01", "Build", 1, "Ship your first app", { Builds = 1 }),
	goal("Start", "ST02", "Unlock", 1, "Unlock a new app", { Builds = 1 }),
	goal("Start", "ST03", "Upgrade", 1, "Buy an upgrade", { Builds = 2 }),
	goal("Start", "ST04", "Reply", 1, "Reply to a review", { BoostBuilds = 2 }),
	goal("Start", "ST05", "Pet", 1, "Get a second pet", { Builds = 3 }),
	goal("Start", "ST06", "Spin", 1, "Spin the free wheel", { BoostBuilds = 2 }),
	goal("Start", "ST07", "Streak", 3, "Claim 3 daily rewards", { LookId = "Morning" }),
}
local reviews = {
	goal("Reviews", "RV10", "Reviews", 10, "Collect 10 different reviews", { Builds = 5 }),
	goal("Reviews", "RV30", "Reviews", 30, "Collect 30 different reviews", { LookId = "Grape" }),
	goal("Reviews", "RV60", "Reviews", 60, "Collect 60 different reviews", { Builds = 40 }),
}

local season = {}
for step = 1, SEASON_STEPS do
	local free: Rewards.Reward = if step == SEASON_STEPS then { LookId = "Bubblegum" } elseif step % 2 == 0 then { BoostBuilds = 2 } else { Builds = 2 }
	local paid: Rewards.Reward = if step == SEASON_STEPS then { LookId = "Aurora" } elseif step % 2 == 0 then { Builds = 5 } else { BoostBuilds = 4 }
	local text = string.format("Ship %d apps this season", step * APPS_PER_STEP)
	table.insert(season, goal("Season", "SF" .. step, "Season", step * APPS_PER_STEP, text, free))
	local extra = goal("Season", "SP" .. step, "Season", step * APPS_PER_STEP, text, paid)
	extra.Paid = true
	table.insert(season, extra)
end

local Goals = {
	Season = 1, -- raise it to start a new season; progress and claims start over
	SeasonName = "SEASON 1: CITY LIGHTS",
	Lists = { Daily = daily, Weekly = weekly, Start = start, Reviews = reviews, Season = season } :: { [string]: { Goal } },
}

-- Everyone gets the same three daily quests on the same day.
function Goals.DailyToday(now: number): { Goal }
	local list = table.clone(daily)
	Random.new(Daily.Today(now)):Shuffle(list)
	return table.move(list, 1, DAILY_SHOWN, 1, {})
end

function Goals.Progress(data: Counter, item: Goal): number
	if item.Kind == "Daily" then
		return data.DayCounts[item.Event] or 0
	elseif item.Kind == "Weekly" then
		return data.WeekCounts[item.Event] or 0
	elseif item.Kind == "Season" then
		return data.SeasonApps
	elseif item.Kind == "Reviews" then
		local seen = 0
		for _ in data.ReviewsSeen do
			seen += 1
		end
		return seen
	end
	return data.TotalCounts[item.Event] or 0
end

function Goals.Claimed(data: Counter, item: Goal): { [string]: boolean }
	return if item.Kind == "Daily"
		then data.DayClaimed
		elseif item.Kind == "Weekly" then data.WeekClaimed
		elseif item.Kind == "Season" then data.SeasonClaimed
		else data.GoalsClaimed
end

function Goals.IsReady(data: Counter & { Passes: { [string]: boolean } }, item: Goal): boolean
	return not Goals.Claimed(data, item)[item.Id]
		and Goals.Progress(data, item) >= item.Count
		and (not item.Paid or data.Passes.Season == true)
end

-- Nil for ids that don't exist or aren't one of today's quests.
function Goals.Find(id: string, now: number): Goal?
	for kind, list in Goals.Lists do
		for _, item in if kind == "Daily" then Goals.DailyToday(now) else list do
			if item.Id == id then
				return item
			end
		end
	end
	return nil
end

return table.freeze(Goals)
