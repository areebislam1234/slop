--!strict
-- One shape for every free reward: gifts, wheel, quests, season, codes. The server gives them; windows describe them.
local BuildStats = require(script.Parent.BuildStats)
local GameConfig = require(script.Parent.GameConfig)
local Looks = require(script.Parent.Looks)

export type Reward = {
	Builds: number?, -- VibeCoin, counted in average builds of the player's best app
	BoostBuilds: number?, -- this many builds pay GameConfig.BoostMult times as much
	BoostSeconds: number?,
	LookId: string?,
	Drop: string?, -- a lucky drop of this tier or better
}

local Rewards = {}

function Rewards.Coins(data: BuildStats.Bonuses, reward: Reward): number
	return math.floor(BuildStats.AverageBuild(data) * (reward.Builds or 0))
end

function Rewards.Short(amount: number): string
	for _, unit in { { 1e12, 1e12, "T" }, { 1e9, 1e9, "B" }, { 1e6, 1e6, "M" }, { 1e4, 1e3, "K" } } :: { { any } } do
		if amount >= unit[1] then
			return string.format("%g%s", math.floor(amount / unit[2] * 10) / 10, unit[3])
		end
	end
	return (string.format("%d", amount):gsub("^(%d)(%d%d%d)$", "%1,%2"))
end

function Rewards.Text(data: BuildStats.Bonuses, reward: Reward): string
	local parts = {}
	if reward.Builds then
		table.insert(parts, "+" .. Rewards.Short(Rewards.Coins(data, reward)))
	end
	if reward.BoostBuilds then
		table.insert(parts, string.format("%dx for %d builds", GameConfig.BoostMult, reward.BoostBuilds))
	end
	if reward.BoostSeconds then
		table.insert(parts, string.format("%dx for %d min", GameConfig.BoostMult, reward.BoostSeconds // 60))
	end
	if reward.LookId then
		table.insert(parts, Looks.Get(reward.LookId).Name)
	end
	if reward.Drop then
		table.insert(parts, "Lucky drop (" .. reward.Drop .. "+)")
	end
	return table.concat(parts, " & ")
end

return table.freeze(Rewards)
