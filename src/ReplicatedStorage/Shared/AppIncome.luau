--!strict
-- Passive income: how much VibeCoin a player's shipped apps earn per second.
-- The server pays it; the HUD uses the same function to show the rate.
local Cards = require(script.Parent.Cards)
local GameConfig = require(script.Parent.GameConfig)
local Pets = require(script.Parent.Pets)
local Rebirths = require(script.Parent.Rebirths)
local Tiers = require(script.Parent.Tiers)
local Upgrades = require(script.Parent.Upgrades)

export type Earner = {
	AppsShipped: { [string]: boolean },
	EquippedPet: string,
	Rebirths: number,
	Upgrades: Upgrades.Levels,
}

local AppIncome = {}

function AppIncome.PerSecond(data: Earner): number
	local total = 0
	for _, card in Cards do
		if data.AppsShipped[card.Id] then
			total += math.floor(Tiers[card.Tier].MaxPayout * GameConfig.AppIncomeShare + 0.5)
		end
	end
	return total * Pets.Get(data.EquippedPet).IncomeMult * Rebirths.CoinMult(data.Rebirths) * Upgrades.IncomeMult(data.Upgrades)
end

return AppIncome
