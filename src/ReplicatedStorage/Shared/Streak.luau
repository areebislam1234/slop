--!strict
-- The 7-day streak: one reward per day, then it starts over. Missing a day only pauses it.
-- The server gives the rewards; the window shows them. All numbers are drafts.
local BuildStats = require(script.Parent.BuildStats)
local Cards = require(script.Parent.Cards)
local Tiers = require(script.Parent.Tiers)

export type Reward = {
	Day: number, -- 1 to 7
	Coins: number,
	BoostBuilds: number, -- this many builds pay GameConfig.BoostMult times as much
	CardId: string?,
	Badge: string?,
}
type Claimer = BuildStats.Bonuses & {
	UnlockedCards: { [string]: boolean },
	StreakDay: number,
	StreakClaimDay: number,
}

local DAY_SECONDS = 24 * 60 * 60
-- Coins are counted in average builds of the player's best app, so the rewards grow with them.
local DAYS: { { CoinBuilds: number?, BoostBuilds: number?, RareCard: boolean?, Badge: string? } } = {
	{ CoinBuilds = 3 },
	{ BoostBuilds = 5 },
	{ CoinBuilds = 5, Badge = "Day3" },
	{ CoinBuilds = 6 },
	{ BoostBuilds = 10 },
	{ CoinBuilds = 12 },
	{ CoinBuilds = 20, RareCard = true, Badge = "Day7" }, -- the coins are only for players who have every Rare
}

local Streak = {}

-- A new day starts at midnight UTC, for everyone at once.
function Streak.Today(now: number): number
	return now // DAY_SECONDS
end

function Streak.SecondsToNextDay(now: number): number
	return DAY_SECONDS - now % DAY_SECONDS
end

function Streak.IsReady(data: Claimer, now: number): boolean
	return Streak.Today(now) > data.StreakClaimDay
end

-- 1 to 7: the day the player claims next.
function Streak.NextDay(data: Claimer): number
	return data.StreakDay % #DAYS + 1
end

function Streak.Reward(data: Claimer, day: number): Reward
	local plan = DAYS[day]
	local best = Tiers.Common
	local rare: Cards.Card? = nil
	for _, card in Cards do
		local tier = Tiers[card.Tier]
		if card.UnlockCost == 0 or data.UnlockedCards[card.Id] then
			if tier.Order > best.Order then
				best = tier
			end
		elseif card.Tier == "Rare" and (not rare or card.UnlockCost < rare.UnlockCost) then
			rare = card
		end
	end
	local cardId = if plan.RareCard and rare then rare.Id else nil
	local coins = 0
	if plan.CoinBuilds and not cardId then
		coins = math.floor((best.MinPayout + best.MaxPayout) / 2 * plan.CoinBuilds * BuildStats.CoinMult(data, data.EquippedPet))
	end
	return { Day = day, Coins = coins, BoostBuilds = plan.BoostBuilds or 0, CardId = cardId, Badge = plan.Badge }
end

return table.freeze(Streak)
