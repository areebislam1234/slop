--!strict
-- Rebirthing, and spending Rebirth Tokens on perks. VibeCoin and tokens only, never Robux.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Services = script.Parent
local Cards = require(ReplicatedStorage.Shared.Cards)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Rebirths = require(ReplicatedStorage.Shared.Rebirths)
local Desks = require(Services.Desks)
local Offers = require(Services.Offers)
local PlayerData = require(Services.PlayerData)

export type Result = {
	Ok: boolean,
	Reason: string?, -- set when Ok is false
}

local RebirthShop = {}

local keptCards: { [string]: boolean } = {}
do
	local paid = {}
	for _, card in Cards do
		if card.UnlockCost > 0 then
			table.insert(paid, card)
		end
	end
	table.sort(paid, function(a, b)
		return a.UnlockCost < b.UnlockCost
	end)
	for i = 1, math.min(Rebirths.KeptUnlocks, #paid) do
		keptCards[paid[i].Id] = true
	end
end

function RebirthShop.Rebirth(player: Player): Result
	local data = PlayerData.Get(player)
	if not data then
		return { Ok = false, Reason = "NotReady" }
	end
	local startingVibeCoin = GameConfig.StartingVibeCoin + Rebirths.StartingVibeCoin(data.TokenPerks)
	if not PlayerData.Rebirth(player, Rebirths.Cost(data.Rebirths), startingVibeCoin, keptCards) then
		return { Ok = false, Reason = "NotEnoughVibeCoin" }
	end
	Desks.ShowRebirths(player, data.Rebirths)
	Desks.ShowTier(player, data.Upgrades.DeskTier)
	Offers.Deal(player)
	return { Ok = true }
end

-- perkId comes from the client, so it can be anything.
function RebirthShop.BuyPerk(player: Player, perkId: unknown): Result
	local data = PlayerData.Get(player)
	if not data then
		return { Ok = false, Reason = "NotReady" }
	end
	for _, perk in Rebirths.Perks do
		if perk.Id == perkId then
			if data.TokenPerks[perk.Id] >= perk.MaxLevel then
				return { Ok = false, Reason = "MaxLevel" }
			end
			if not PlayerData.BuyTokenPerk(player, perk.Id, perk.Cost) then
				return { Ok = false, Reason = "NotEnoughTokens" }
			end
			return { Ok = true }
		end
	end
	return { Ok = false, Reason = "UnknownPerk" }
end

return RebirthShop
