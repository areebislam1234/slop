--!strict
-- Agent swarm: pay extra VibeCoin and a crowd of little agents builds the app in half the time.
-- It always gives back double what it cost, on top of the normal payout, so it can never lose coins.
-- The catch: the same number of bugs in half the time. All numbers are drafts.
local BuildStats = require(script.Parent.BuildStats)
local Tiers = require(script.Parent.Tiers)

local COST_SHARE = 0.25 -- of what the build pays on average

local Swarm = {}

Swarm.RebirthsNeeded = 2
Swarm.TimeMult = 0.5

function Swarm.IsUnlocked(rebirths: number): boolean
	return rebirths >= Swarm.RebirthsNeeded
end

function Swarm.Cost(data: BuildStats.Bonuses, tierName: string): number
	local tier = Tiers[tierName]
	return math.floor((tier.MinPayout + tier.MaxPayout) / 2 * COST_SHARE * BuildStats.CoinMult(data, data.EquippedPet))
end

function Swarm.PaysBack(cost: number): number
	return cost * 2
end

return table.freeze(Swarm)
