--!strict
-- Admin abuse: the game's owners set off chaos for everyone, on every server. They can do it any time.
-- Every other Friday the servers also do it by themselves for twenty minutes, so the countdown is always true, even if no owner can be there.
-- Free for all, nobody loses anything, and nothing here is for sale.
local Rewards = require(script.Parent.Rewards)

export type Prank = {
	Id: string,
	Icon: string,
	Name: string,
	Text: string, -- for the admin panel
	Seconds: number, -- how long it runs
	Wait: number, -- seconds before the same one can start again
	Reward: Rewards.Reward?, -- the same for everyone
}

local AdminAbuse = {
	FirstShow = DateTime.fromUniversalTime(2027, 1, 8, 22, 30).UnixTimestamp, -- a Friday, 5:30 PM in New York
	ShowEvery = 14 * 86400,
	ShowSeconds = 20 * 60,
	PrankEvery = 40, -- during the show
}

-- The show goes through them in this order.
AdminAbuse.Pranks = {
	{ Id = "Takeover", Icon = "🤖", Name = "AI TAKEOVER", Text = "The AI wakes up. Briefly.", Seconds = 15, Wait = 20 },
	{ Id = "CoinRain", Icon = "💰", Name = "COIN RAIN", Text = "Everyone gets coins.", Seconds = 5, Wait = 60, Reward = { Builds = 2 } },
	{ Id = "Ducks", Icon = "🦆", Name = "DUCK STORM", Text = "Heavy ducks. Bring an umbrella.", Seconds = 8, Wait = 8 },
	{ Id = "Disco", Icon = "🕺", Name = "SILENT DISCO", Text = "Lights only. Music was over budget.", Seconds = 15, Wait = 15 },
	{ Id = "Bugs", Icon = "🐞", Name = "BUG OUTBREAK", Text = "Real bugs on every screen.", Seconds = 18, Wait = 20 },
	{ Id = "GiantPets", Icon = "🐾", Name = "GIANT PETS", Text = "Every pet had a big lunch.", Seconds = 15, Wait = 15 },
} :: { Prank }

function AdminAbuse.Find(id: unknown): Prank?
	for _, prank in AdminAbuse.Pranks do
		if prank.Id == id then
			return prank
		end
	end
	return nil
end

-- Is the show on, the seconds until it ends or starts, and which prank of the show it is (1, 2, 3...; 0 when it is off).
-- The first day of a month that is a Sunday or later, at an hour (UTC).
local function firstSunday(year: number, month: number, day: number, hour: number): number
	local from = DateTime.fromUniversalTime(year, month, day, hour).UnixTimestamp
	local weekday = (from // 86400 + 4) % 7 -- 0 is Sunday
	return from + (7 - weekday) % 7 * 86400
end

-- When a show starts (0 is the first one). Always 5:30 PM in New York, so an hour earlier in UTC during their summer time.
local function start(index: number): number
	local at = AdminAbuse.FirstShow + index * AdminAbuse.ShowEvery
	local year = DateTime.fromUnixTimestamp(at):ToUniversalTime().Year
	local summer = at >= firstSunday(year, 3, 8, 7) and at < firstSunday(year, 11, 1, 6)
	return if summer then at - 3600 else at
end

-- Is the show on, the seconds until it ends or starts, and which prank of the show it is (1, 2, 3...; 0 when it is off).
function AdminAbuse.Show(now: number): (boolean, number, number)
	local index = math.max(0, (now + 3600 - AdminAbuse.FirstShow) // AdminAbuse.ShowEvery)
	local into = now - start(index)
	if into < 0 then
		return false, -into, 0
	elseif into < AdminAbuse.ShowSeconds then
		return true, AdminAbuse.ShowSeconds - into, into // AdminAbuse.PrankEvery + 1
	end
	return false, start(index + 1) - now, 0
end

return table.freeze(AdminAbuse)
