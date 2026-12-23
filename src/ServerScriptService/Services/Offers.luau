--!strict
-- Deals each player a random set of cards ("prompts") to choose from. A new set comes after every build starts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Services = script.Parent
local Cards = require(ReplicatedStorage.Shared.Cards)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local PlayerData = require(Services.PlayerData)
local Unlocks = require(Services.Unlocks)

local OfferChanged = ReplicatedStorage.Remotes.OfferChanged

local Offers = {}
local rng = Random.new()
local offerByPlayer: { [Player]: { string } } = {}

function Offers.Deal(player: Player)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	local deck = table.clone(Cards)
	rng:Shuffle(deck)

	-- Always include a card the player can build right now, so nobody gets stuck.
	for i, card in deck do
		if Unlocks.IsUnlocked(data, card) then
			if i > GameConfig.OfferSize then
				local slot = rng:NextInteger(1, GameConfig.OfferSize)
				deck[i], deck[slot] = deck[slot], deck[i]
			end
			break
		end
	end

	local offer = {}
	for i = 1, math.min(GameConfig.OfferSize, #deck) do
		offer[i] = deck[i].Id
	end
	offerByPlayer[player] = offer
	OfferChanged:FireClient(player, offer)
end

function Offers.Get(player: Player): { string }
	return offerByPlayer[player] or {}
end

function Offers.RemovePlayer(player: Player)
	offerByPlayer[player] = nil
end

return Offers
