--!strict
-- What a build takes and pays with every bonus the player has. The server builds with it; the cards show it.
local Pets = require(script.Parent.Pets)
local Rebirths = require(script.Parent.Rebirths)
local Tiers = require(script.Parent.Tiers)
local Upgrades = require(script.Parent.Upgrades)

export type Bonuses = {
	EquippedPet: string,
	Rebirths: number,
	TokenPerks: { [string]: number },
	Upgrades: Upgrades.Levels,
}

local BuildStats = {}

function BuildStats.Seconds(data: Bonuses, tierName: string): number
	return Tiers[tierName].BuildSeconds
		* (1 - Pets.Get(data.EquippedPet).TimeCut)
		* (1 - Rebirths.TimeCut(data.TokenPerks))
		* (1 - Upgrades.TimeCut(data.Upgrades))
end

-- petId: the pet that was equipped when the build started.
function BuildStats.CoinMult(data: Bonuses, petId: string): number
	return (1 + Pets.Get(petId).CoinBonus) * (1 + Upgrades.CoinBonus(data.Upgrades)) * Rebirths.CoinMult(data.Rebirths)
end

return table.freeze(BuildStats)
