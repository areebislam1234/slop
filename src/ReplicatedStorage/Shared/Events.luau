--!strict
-- Events with a real clock: a short rush for everyone every few minutes, and a new theme every week.
-- Server and client work them out from the same clock, so nothing has to be sent. Only the live party is started by hand. Every timer is true, and everything comes back.
-- All free: nothing for sale ever gets a timer from here. All numbers are drafts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Daily = require(script.Parent.Daily)
local Rewards = require(script.Parent.Rewards)

export type Rush = { Id: "Viral" | "Turbo" | "Sparkle" | "Party", Icon: string, Name: string, Text: string }
export type Theme = {
	Id: string,
	Name: string,
	Icon: string,
	Goals: { { Event: string, Count: number, Text: string, Reward: Rewards.Reward } },
}

local DAY = 86400
local WEEK = 7 * DAY

local Events = {
	RushEvery = 12 * 60,
	RushSeconds = 90,
	ViralMult = 2, -- coins
	TurboMult = 0.5, -- build time
	SparkleMult = 5, -- the chance of a Shiny or Rainbow app
	LastDaySeconds = DAY,
	PartySeconds = 180,
	ServerGoalEach = 40, -- builds for every player who is here
}

-- Everyone who shipped at least one app for the server goal gets this when the bar is full.
Events.ServerGoalReward = { Builds = 3, BoostBuilds = 3 } :: Rewards.Reward

Events.Rushes = {
	{ Id = "Viral", Icon = "🔥", Name = "VIRAL RUSH", Text = "2x COINS" },
	{ Id = "Turbo", Icon = "🚀", Name = "TURBO RUSH", Text = "2x SPEED" },
	{ Id = "Sparkle", Icon = "✨", Name = "SPARKLE RUSH", Text = "5x MORE SHINY APPS" },
} :: { Rush }

-- All three at once, on every server. Only the game's owners can start it (Services.Party).
Events.Party = { Id = "Party", Icon = "🎉", Name = "LIVE PARTY", Text = "2x COINS, 2x SPEED, 5x MORE SHINY APPS" } :: Rush

-- Does this rush give that bonus? A party gives them all.
function Events.Gives(rushId: string?, bonus: "Viral" | "Turbo" | "Sparkle"): boolean
	return rushId == bonus or rushId == "Party"
end

-- A server party (bought in the shop) is for one server. It comes on top of a rush, so no paid minute is wasted. Never luck.
Events.ServerPartyMult = 2 -- coins, and speed

-- Seconds left of the server party, or 0. The server puts the end on ReplicatedStorage.
function Events.ServerPartyLeft(now: number): number
	return math.max(0, (ReplicatedStorage:GetAttribute("ServerPartyEndsAt") or 0) - now)
end

-- When the live party ends, or 0. Every server puts it on ReplicatedStorage, so its players see it too.
function Events.PartyEnd(): number
	return ReplicatedStorage:GetAttribute("PartyEndsAt") or 0
end

-- The rush that is running or comes next, if it is running, and the seconds until it ends or starts.
-- partyEnd: from PartyEnd. A party takes the place of a normal rush.
function Events.Rush(now: number, partyEnd: number?): (Rush, boolean, number)
	if partyEnd and partyEnd > now then
		return Events.Party, true, partyEnd - now
	end
	local round, into = now // Events.RushEvery, now % Events.RushEvery
	if into < Events.RushSeconds then
		return Events.Rushes[round % #Events.Rushes + 1], true, Events.RushSeconds - into
	end
	return Events.Rushes[(round + 1) % #Events.Rushes + 1], false, Events.RushEvery - into
end

local function theme(id: string, name: string, icon: string, event: string, count: number, text: string): Theme
	return {
		Id = id,
		Name = name,
		Icon = icon,
		Goals = {
			{ Event = "Build", Count = 25, Text = "Ship 25 apps this week", Reward = { Builds = 8 } },
			{ Event = event, Count = count, Text = text, Reward = { BoostBuilds = 10 } },
			{ Event = "Build", Count = 100, Text = "Ship 100 apps this week", Reward = { Builds = 20, LookId = id } }, -- a look with the same Id
		},
	}
end

-- One a week, round and round.
Events.Themes = {
	theme("SpaceJam", "SPACE JAM WEEK", "🪐", "NewReview", 6, "Find 6 new reviews"),
	theme("SnackAttack", "SNACK ATTACK WEEK", "🧇", "DailyPrompt", 3, "Build 3 Prompts of the Day"),
	theme("RetroArcade", "RETRO ARCADE WEEK", "🕹️", "PerfectBugs", 5, "Squash bugs with 5 great scores"),
	theme("PetParade", "PET PARADE WEEK", "🐾", "GoodReview", 20, "Get 20 reviews with 4 or 5 stars"),
} :: { Theme }

function Events.Theme(now: number): Theme
	return Events.Themes[Daily.Week(now) % #Events.Themes + 1]
end

-- Holidays: a few weeks each, by date (UTC), back every year. { month, day }; To is the first day after it.
export type Holiday = {
	Id: string, -- also the Id of the look
	Name: string,
	Icon: string,
	From: { number },
	To: { number },
	Weather: { Color3 }, -- what falls past the window
	Goals: { { Event: string, Count: number, Text: string, Reward: Rewards.Reward } },
}
local function holiday(id: string, name: string, icon: string, from: { number }, to: { number }, weather: { string }, event: string, count: number, text: string): Holiday
	local colors = {}
	for _, hex in weather do
		table.insert(colors, Color3.fromHex(hex))
	end
	return {
		Id = id,
		Name = name,
		Icon = icon,
		From = from,
		To = to,
		Weather = colors,
		Goals = {
			{ Event = "Build", Count = 20, Text = "Ship 20 apps for the holiday", Reward = { BoostBuilds = 10 } },
			{ Event = event, Count = count, Text = text, Reward = { Builds = 10 } },
			{ Event = "Build", Count = 150, Text = "Ship 150 apps for the holiday", Reward = { Builds = 20, LookId = id } },
		},
	}
end
Events.Holidays = {
	holiday("Winter", "WINTER LIGHTS", "⛄", { 12, 15 }, { 1, 6 }, { "ffffff", "bfe8ff" }, "GoodReview", 25, "Get 25 reviews with 4 or 5 stars"),
	holiday("Hearts", "KINDNESS FEST", "💌", { 2, 7 }, { 2, 22 }, { "ff6fb0", "ffc0dc" }, "Reply", 10, "Reply to 10 reviews"),
	holiday("Bloom", "BLOOM FEST", "🌷", { 3, 20 }, { 4, 11 }, { "ffb0e0", "fff0a0" }, "FiveStar", 12, "Get 12 five-star reviews"),
	holiday("Splash", "SPLASH FEST", "🏖️", { 7, 1 }, { 7, 22 }, { "7fe8ff", "ffffff" }, "PerfectBugs", 10, "Get 10 great scores in the mini-games"),
	holiday("Spooky", "SPOOKY FEST", "🎃", { 10, 17 }, { 11, 2 }, { "ff9a3d", "b06bff" }, "Golden", 5, "Build 5 golden prompts"),
} :: { Holiday }

-- The holiday that is on, a key that is new every year, and the seconds left. Nil most of the year.
function Events.HolidayNow(now: number): (Holiday?, string, number)
	local thisYear = DateTime.fromUnixTimestamp(now):ToUniversalTime().Year
	for _, item in Events.Holidays do
		for year = thisYear - 1, thisYear do -- winter starts in one year and ends in the next
			local endYear = if item.To[1] < item.From[1] then year + 1 else year
			local starts = DateTime.fromUniversalTime(year, item.From[1], item.From[2]).UnixTimestamp
			local ends = DateTime.fromUniversalTime(endYear, item.To[1], item.To[2]).UnixTimestamp
			if now >= starts and now < ends then
				return item, item.Id .. year, ends - now
			end
		end
	end
	return nil, "", 0
end

-- Weeks end on Sunday at midnight UTC.
function Events.WeekLeft(now: number): number
	return WEEK - (now + 3 * DAY) % WEEK
end

return table.freeze(Events)
