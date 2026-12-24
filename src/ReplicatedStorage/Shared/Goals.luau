--!strict
-- Quests, first steps, review milestones and the season: do something a number of times, then claim a fixed reward.
-- The server counts; the windows show. All numbers are drafts. Never rename an Id: claimed ones are saved.
local Cards = require(script.Parent.Cards)
local Daily = require(script.Parent.Daily)
local Events = require(script.Parent.Events)
local Pets = require(script.Parent.Pets)
local Rewards = require(script.Parent.Rewards)
local Versions = require(script.Parent.Versions)

export type Kind = "Daily" | "Weekly" | "Start" | "Reviews" | "Season" | "Event" | "Holiday" | "Album" | "Collection" | "Title"
export type Goal = {
	Id: string,
	Kind: Kind,
	Event: string, -- what is counted
	Count: number,
	Text: string,
	Reward: Rewards.Reward,
	Paid: boolean?, -- needs the Season Pass
	Cards: { string }?, -- Album and Collection: the apps on this page
	Special: boolean?, -- Album: only Shiny and Rainbow ones count
	Title: string?, -- Title: the words the player can wear
	Icon: string?,
}
type Counter = {
	DayCounts: { [string]: number },
	WeekCounts: { [string]: number },
	TotalCounts: { [string]: number },
	DayClaimed: { [string]: boolean },
	WeekClaimed: { [string]: boolean },
	HolidayCounts: { [string]: number },
	HolidayClaimed: { [string]: boolean },
	GoalsClaimed: { [string]: boolean },
	SeasonClaimed: { [string]: boolean },
	SeasonApps: number,
	ReviewsSeen: { [string]: boolean },
	AppsShipped: { [string]: boolean },
	ShinyApps: { [string]: number },
	RainbowApps: { [string]: number },
	OwnedPets: { [string]: boolean },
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

-- Every rarity is a page of the album: ship all its apps, then find them all as Shiny or Rainbow.
local album = {}
for i, page in Versions.Pages() do
	local normal = goal("Album", "AL_" .. page.Tier, "Album", #page.Cards, "Ship every " .. page.Tier .. " app", { Builds = 5 + 2 * i })
	local special = goal("Album", "AS_" .. page.Tier, "Album", #page.Cards, "Every " .. page.Tier .. " app as Shiny or Rainbow", { Builds = 20 + 5 * i, BoostBuilds = 10 })
	normal.Cards, special.Cards, special.Special = page.Cards, page.Cards, true
	table.insert(album, normal)
	table.insert(album, special)
end

-- Rare collections: a few apps that belong together, all as Rainbow. For the long run; each has a mug nobody can buy.
local collections = {}
for _, set in {
	{ Id = "Breakfast", Name = "Breakfast Club", Cards = { "Starter01", "Uncommon01", "Mythical04", "Legendary01" } },
	{ Id = "Critter", Name = "Animal House", Cards = { "Starter04", "Starter05", "Epic01", "Mythical01" } },
	{ Id = "Hardhat", Name = "Master Builders", Cards = { "Starter06", "Epic02", "Mythical06", "Celestial02" } },
	{ Id = "Encore", Name = "Music Night", Cards = { "Epic01", "Mythical03", "Exotic02", "Celestial01" } },
	{ Id = "Blackhole", Name = "Space Race", Cards = { "Mythical05", "Legendary01", "Astronomical02", "Transcendental01" } },
} do
	local icons = ""
	for _, cardId in set.Cards do
		for _, card in Cards do
			icons ..= if card.Id == cardId then card.Icon else ""
		end
	end
	local item = goal("Collection", "CO_" .. set.Id, "Collection", #set.Cards, set.Name .. ": " .. icons .. " as Rainbow", { LookId = set.Id, Builds = 100 })
	item.Cards = set.Cards
	table.insert(collections, item)
end

-- Titles are earned once and worn for good. What they count is a number in the save, a TotalCounts event, "Pets" or "Rainbows".
local function title(id: string, icon: string, name: string, event: string, count: number, text: string, builds: number): Goal
	local item = goal("Title", id, event, count, text, { Builds = builds })
	item.Icon, item.Title = icon, name
	return item
end
local titles = {
	title("TI_Rookie", "🐣", "App Rookie", "BuildsDone", 10, "Ship 10 apps", 3),
	title("TI_Machine", "⚙️", "App Machine", "BuildsDone", 250, "Ship 250 apps", 20),
	title("TI_Legend", "🏆", "App Legend", "BuildsDone", 1_000, "Ship 1,000 apps", 50),
	title("TI_Bugs", "🐞", "Bug Buster", "PerfectBugs", 25, "Get 25 great scores in the mini-games", 15),
	title("TI_Star", "⭐", "Five-Star Chef", "FiveStar", 50, "Get 50 five-star reviews", 20),
	title("TI_Kind", "💬", "Kind Replier", "Reply", 30, "Reply to 30 reviews", 10),
	title("TI_Fix", "🔧", "Fix-It Hero", "Fix", 15, "Finish 15 fix-its", 15),
	title("TI_Golden", "✨", "Golden Touch", "Golden", 20, "Build 20 golden prompts", 15),
	title("TI_Fan", "📅", "Prompt Fan", "DailyPrompt", 10, "Build 10 Prompts of the Day", 15),
	title("TI_Week", "🔥", "Week Winner", "StreakDay", 7, "Claim 7 daily rewards", 10),
	title("TI_Month", "🌟", "Superstar Regular", "StreakDay", 30, "Claim 30 daily rewards", 40),
	title("TI_Pets", "🐾", "Pet Parent", "Pets", #Pets.List, "Get every pet", 40),
	title("TI_Million", "💰", "VibeCoin Millionaire", "CoinsEarned", 1_000_000, "Earn 1M VibeCoin in total", 10),
	title("TI_Billion", "👑", "VibeCoin Billionaire", "CoinsEarned", 1_000_000_000, "Earn 1B VibeCoin in total", 50),
	title("TI_Friend", "💖", "Great Friend", "InvitesPaid", 3, "Bring 3 new friends", 20),
	title("TI_Stars", "🌠", "Office Star", "OfficeStars", 10, "Get 10 stars from office visitors", 20),
	title("TI_Fresh", "🌱", "Fresh Starter", "Rebirths", 1, "Rebirth for the first time", 10),
	title("TI_Sky", "🏙️", "Sky Boss", "Rebirths", 5, "Reach Rebirth 5", 30),
	title("TI_Moon", "🚀", "Moon Coder", "Rebirths", 10, "Reach Rebirth 10", 60),
	-- For the long run
	title("TI_Fast", "🏎️", "Speed Founder", "PathFast", 500, "Ship 500 apps on the Move Fast path", 60),
	title("TI_Craft", "💎", "Master Crafter", "PathCraft", 500, "Ship 500 apps on the Polish Everything path", 60),
	title("TI_Viral", "📣", "Trend Setter", "PathViral", 500, "Ship 500 apps on the Go Viral path", 60),
	title("TI_Expert", "🎯", "Expert Debugger", "ExpertGreat", 50, "Get 50 great scores in expert mode", 60),
	title("TI_Untouchable", "🧊", "Untouchable", "ExpertBest", 100, "Reach an expert streak of 100 points", 100),
	title("TI_Hundred", "💯", "100-Day Hero", "StreakDay", 100, "Claim 100 daily rewards", 100),
	title("TI_Titan", "🏛️", "App Titan", "BuildsDone", 10_000, "Ship 10,000 apps", 150),
	title("TI_Galaxy", "🌌", "Galaxy Founder", "Rebirths", 15, "Reach Rebirth 15", 150),
	title("TI_Trillion", "🐳", "VibeCoin Trillionaire", "CoinsEarned", 1_000_000_000_000, "Earn 1T VibeCoin in total", 150),
	title("TI_Rainbow", "🌈", "Rainbow Royalty", "Rainbows", #Cards, "Own every app as Rainbow", 300),
}

local eventGoals: { [string]: { Goal } } = {}
for _, theme in Events.Themes do
	local list = {}
	for i, item in theme.Goals do
		table.insert(list, goal("Event", "EV_" .. theme.Id .. i, item.Event, item.Count, item.Text, item.Reward))
	end
	eventGoals[theme.Id] = list
end

local holidayGoals: { [string]: { Goal } } = {}
for _, item in Events.Holidays do
	local list = {}
	for i, info in item.Goals do
		table.insert(list, goal("Holiday", "HO_" .. item.Id .. i, info.Event, info.Count, info.Text, info.Reward))
	end
	holidayGoals[item.Id] = list
end

local Goals = {
	Season = 1, -- raise it to start a new season; progress and claims start over
	SeasonName = "SEASON 1: CITY LIGHTS",
	Lists = { Daily = daily, Weekly = weekly, Start = start, Reviews = reviews, Season = season, Album = album, Collection = collections, Title = titles } :: { [string]: { Goal } },
}

-- Everyone gets the same three daily quests on the same day.
function Goals.DailyToday(now: number): { Goal }
	local list = table.clone(daily)
	Random.new(Daily.Today(now)):Shuffle(list)
	return table.move(list, 1, DAILY_SHOWN, 1, {})
end

-- This week's event. Its counts and claims start over with the week.
function Goals.EventNow(now: number): { Goal }
	return eventGoals[Events.Theme(now).Id]
end

-- The goals of the holiday that is on, or none. Counts and claims start over when the next one begins.
function Goals.HolidayNow(now: number): { Goal }
	local item = Events.HolidayNow(now)
	return if item then holidayGoals[item.Id] else {}
end

function Goals.Progress(data: Counter, item: Goal): number
	if item.Kind == "Daily" then
		return data.DayCounts[item.Event] or 0
	elseif item.Kind == "Weekly" or item.Kind == "Event" then
		return data.WeekCounts[item.Event] or 0
	elseif item.Kind == "Holiday" then
		return data.HolidayCounts[item.Event] or 0
	elseif item.Kind == "Album" then
		local have = 0
		for _, cardId in item.Cards :: { string } do
			if (if item.Special then Versions.IncomeMult(data, cardId) > 1 else data.AppsShipped[cardId]) then
				have += 1
			end
		end
		return have
	elseif item.Kind == "Collection" then
		local have = 0
		for _, cardId in item.Cards :: { string } do
			have += if (data.RainbowApps[cardId] or 0) > 0 then 1 else 0
		end
		return have
	elseif item.Kind == "Title" then
		if item.Event == "Rainbows" then
			local have = 0
			for _, copies in data.RainbowApps do
				have += if copies > 0 then 1 else 0
			end
			return have
		elseif item.Event == "Pets" then
			local pets = 0
			for _ in data.OwnedPets do
				pets += 1
			end
			return pets
		end
		return (data :: any)[item.Event] or data.TotalCounts[item.Event] or 0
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
		elseif item.Kind == "Weekly" or item.Kind == "Event" then data.WeekClaimed
		elseif item.Kind == "Holiday" then data.HolidayClaimed
		elseif item.Kind == "Season" then data.SeasonClaimed
		else data.GoalsClaimed
end

function Goals.IsReady(data: Counter & { Passes: { [string]: boolean } }, item: Goal): boolean
	return not Goals.Claimed(data, item)[item.Id]
		and Goals.Progress(data, item) >= item.Count
		and (not item.Paid or data.Passes.Season == true)
end

-- Nil for ids that don't exist or aren't one of today's quests, this week's event or the holiday that is on.
function Goals.Find(id: string, now: number): Goal?
	for _, item in Goals.EventNow(now) do
		if item.Id == id then
			return item
		end
	end
	for _, item in Goals.HolidayNow(now) do
		if item.Id == id then
			return item
		end
	end
	for kind, list in Goals.Lists do
		for _, item in if kind == "Daily" then Goals.DailyToday(now) else list do
			if item.Id == id then
				return item
			end
		end
	end
	return nil
end

-- The words of a title, or "" for none.
function Goals.TitleName(id: string?): string
	for _, item in titles do
		if item.Id == id then
			return item.Title :: string
		end
	end
	return ""
end

return table.freeze(Goals)
