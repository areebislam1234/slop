--!strict
-- Decides which cards a player can build, and sells locked cards for VibeCoin.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Services = script.Parent
local Cards = require(ReplicatedStorage.Shared.Cards)
local Catalog = require(Services.Catalog)
local PlayerData = require(Services.PlayerData)

export type UnlockResult = {
	Ok: boolean,
	Reason: string?, -- set when Ok is false
}

local Unlocks = {}

function Unlocks.IsUnlocked(data: PlayerData.Data, card: Cards.Card): boolean
	return card.UnlockCost == 0 or data.UnlockedCards[card.Id] == true
end

-- cardId comes from the client, so it can be anything.
function Unlocks.Request(player: Player, cardId: unknown): UnlockResult
	local data = PlayerData.Get(player)
	if not data then
		return { Ok = false, Reason = "NotReady" }
	end
	local card = if typeof(cardId) == "string" then Catalog.GetCard(cardId) else nil
	if not card then
		return { Ok = false, Reason = "UnknownCard" }
	end
	if Unlocks.IsUnlocked(data, card) then
		return { Ok = false, Reason = "AlreadyUnlocked" }
	end
	if not PlayerData.BuyCard(player, card.Id, card.UnlockCost) then
		return { Ok = false, Reason = "NotEnoughVibeCoin" }
	end
	return { Ok = true }
end

return Unlocks
