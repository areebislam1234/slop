--!strict
-- What a build takes and pays with every bonus the player has. The server builds with it; the cards show it.
local Cards = require(script.Parent.Cards)
local Paths = require(script.Parent.Paths)
local Pets = require(script.Parent.Pets)
local Rebirths = require(script.Parent.Rebirths)
local Tiers = require(script.Parent.Tiers)
local Upgrades = require(script.Parent.Upgrades)

export type Bonuses = {
	EquippedPet: string,
	Rebirths: number,
	TokenPerks: { [string]: number },
	Upgrades: Upgrades.Levels,
	UnlockedCards: { [string]: boolean },
	Passes: { [string]: boolean },
	Premium: boolean,
	StarStack: number, -- from five-star reviews
	StarBuilds: number,
	SlowBuilds: number, -- from fix-it choices; always temporary
	LowPayBuilds: number,
	Path: string, -- an Id in Shared.Paths, or ""
}

local BuildStats = {
	PassSpeedCut = 0.5,
	PremiumBonus = 0.15, -- faster and better paid
	StarBonus = 0.1, -- per five-star review in the stack
	SlowMult = 1.5,
	LowPayMult = 0.8,
}

function BuildStats.Seconds(data: Bonuses, tierName: string): number
	return Tiers[tierName].BuildSeconds
		* (1 - Pets.Get(data.EquippedPet).TimeCut)
		* (1 - Rebirths.TimeCut(data.TokenPerks))
		* (1 - Upgrades.TimeCut(data.Upgrades))
		* (if data.Passes.Speed then 1 - BuildStats.PassSpeedCut else 1)
		* (if data.Premium then 1 - BuildStats.PremiumBonus else 1)
		* (if data.SlowBuilds > 0 then BuildStats.SlowMult else 1)
		* Paths.Get(data.Path).TimeMult
end

-- What five-star reviews add right now: 0.5 is +50%.
function BuildStats.StarBoost(data: Bonuses): number
	return if data.StarBuilds > 0 then data.StarStack * BuildStats.StarBonus * Paths.Get(data.Path).StarMult else 0
end

-- Bonuses that last. Rewards are counted with this, so a short boost or penalty never changes a prize.
local function lastingMult(data: Bonuses, petId: string): number
	return (1 + Pets.Get(petId).CoinBonus)
		* (1 + Upgrades.CoinBonus(data.Upgrades))
		* Rebirths.CoinMult(data.Rebirths)
		* (if data.Premium then 1 + BuildStats.PremiumBonus else 1)
end

-- petId: the pet that was equipped when the build started.
function BuildStats.CoinMult(data: Bonuses, petId: string): number
	return lastingMult(data, petId)
		* (1 + BuildStats.StarBoost(data))
		* (if data.LowPayBuilds > 0 then BuildStats.LowPayMult else 1)
		* Paths.Get(data.Path).PayMult
end

function BuildStats.BestTier(data: Bonuses): string
	local best = "Common"
	for _, card in Cards do
		if data.UnlockedCards[card.Id] and Tiers[card.Tier].Order > Tiers[best].Order then
			best = card.Tier
		end
	end
	return best
end

-- An average build of the player's best app. Most rewards are counted in these, so they grow with the player.
function BuildStats.AverageBuild(data: Bonuses): number
	local tier = Tiers[BuildStats.BestTier(data)]
	return (tier.MinPayout + tier.MaxPayout) / 2 * lastingMult(data, data.EquippedPet)
end

return BuildStats
