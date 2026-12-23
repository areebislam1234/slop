--!strict
-- Passive income: how much VibeCoin a player's shipped apps earn per second.
-- The server pays it; the HUD uses the same function to show the rate.
local Cards = require(script.Parent.Cards)
local GameConfig = require(script.Parent.GameConfig)
local Pets = require(script.Parent.Pets)
local Rebirths = require(script.Parent.Rebirths)
local Tiers = require(script.Parent.Tiers)
local Upgrades = require(script.Parent.Upgrades)
local Versions = require(script.Parent.Versions)

export type Earner = {
	AppsShipped: { [string]: boolean },
	EquippedPet: string,
	Rebirths: number,
	Upgrades: Upgrades.Levels,
	ShinyApps: { [string]: number },
	RainbowApps: { [string]: number },
}

local AppIncome = {}

function AppIncome.PerSecond(data: Earner): number
	local total = 0
	for _, card in Cards do
		local special = Versions.IncomeMult(data, card.Id)
		if data.AppsShipped[card.Id] or special > 1 then
			total += math.floor(Tiers[card.Tier].MaxPayout * GameConfig.AppIncomeShare + 0.5) * special
		end
	end
	return total * Pets.Get(data.EquippedPet).IncomeMult * Rebirths.CoinMult(data.Rebirths) * Upgrades.IncomeMult(data.Upgrades)
end

return AppIncome
