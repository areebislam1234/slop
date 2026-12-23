--!strict
-- Passive income: how much VibeCoin a player's shipped apps earn per second.
-- The server pays it; the HUD uses the same function to show the rate.
local Cards = require(script.Parent.Cards)
local GameConfig = require(script.Parent.GameConfig)
local Pets = require(script.Parent.Pets)
local Rebirths = require(script.Parent.Rebirths)
local Tiers = require(script.Parent.Tiers)

local AppIncome = {}

function AppIncome.PerSecond(appsShipped: { [string]: boolean }, petId: string, rebirths: number): number
	local total = 0
	for _, card in Cards do
		if appsShipped[card.Id] then
			total += math.floor(Tiers[card.Tier].MaxPayout * GameConfig.AppIncomeShare + 0.5)
		end
	end
	return total * Pets.Get(petId).IncomeMult * Rebirths.CoinMult(rebirths)
end

return AppIncome
