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
}

Events.Rushes = {
	{ Id = "Viral", Icon = "🔥", Name = "VIRAL RUSH", Text = "2x COINS" },
	{ Id = "Turbo", Icon = "🚀", Name = "TURBO RUSH", Text = "2x SPEED" },
	{ Id = "Sparkle", Icon = "✨", Name = "SPARKLE RUSH", Text = "5x SHINY LUCK" },
} :: { Rush }

-- All three at once, on every server. Only the game's owners can start it (Services.Party).
Events.Party = { Id = "Party", Icon = "🎉", Name = "LIVE PARTY", Text = "2x COINS, 2x SPEED, 5x SHINY LUCK" } :: Rush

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

-- Weeks end on Sunday at midnight UTC.
function Events.WeekLeft(now: number): number
	return WEEK - (now + 3 * DAY) % WEEK
end

return table.freeze(Events)
