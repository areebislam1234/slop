--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tiers = require(ReplicatedStorage.Shared.Tiers)

local Payout = {}

function Payout.Roll(tier: Tiers.Tier, rng: Random): number
	if rng:NextNumber() < tier.ZeroChance then
		return 0
	end
	-- Start at 1 so a zero can only come from ZeroChance, keeping Common at exactly 10%.
	return rng:NextInteger(math.max(1, tier.MinPayout), tier.MaxPayout)
end

return Payout
