--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tiers = require(ReplicatedStorage.Shared.Tiers)

local Payout = {}

-- minShare guarantees at least that share (0-1) of MaxPayout. Used for a new player's first builds.
-- skill (0-1) is the bug-squash score: the better the game, the smaller the chance of a 0.
function Payout.Roll(tier: Tiers.Tier, rng: Random, minShare: number?, skill: number): number
	if minShare then
		return rng:NextInteger(math.max(tier.MinPayout, math.ceil(tier.MaxPayout * minShare)), tier.MaxPayout)
	end
	if rng:NextNumber() < tier.ZeroChance * (1 - skill) then
		return 0
	end
	-- Start at 1 so a zero can only come from ZeroChance, keeping Common at exactly 10% (without skill).
	return rng:NextInteger(math.max(1, tier.MinPayout), tier.MaxPayout)
end

return Payout
