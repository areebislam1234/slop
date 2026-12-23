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

-- The cheapest locked card this player can pay for right now, if any.
local function affordableUnlock(data: PlayerData.Data): Cards.Card?
	local best: Cards.Card? = nil
	for _, card in Cards do
		if not Unlocks.IsUnlocked(data, card) and card.UnlockCost <= data.VibeCoin then
			if not best or card.UnlockCost < best.UnlockCost then
				best = card
			end
		end
	end
	return best
end

function Offers.Deal(player: Player)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	local deck = table.clone(Cards)
	rng:Shuffle(deck)

	-- Slot 1: a card the player can build right now, so nobody gets stuck.
	for i, card in deck do
		if Unlocks.IsUnlocked(data, card) then
			deck[1], deck[i] = deck[i], deck[1]
			break
		end
	end
	-- Slot 2: a card the player can afford to unlock, so reaching the price always pays off.
	local goal = affordableUnlock(data)
	if goal then
		local i = table.find(deck, goal) :: number
		deck[2], deck[i] = deck[i], deck[2]
	end

	local offer = {}
	for i = 1, math.min(GameConfig.OfferSize, #deck) do
		offer[i] = deck[i].Id
	end
	rng:Shuffle(offer) -- so the guaranteed cards aren't always first
	offerByPlayer[player] = offer
	OfferChanged:FireClient(player, offer)
end

-- The offer is dealt when a build starts, before its payout. Deal again if the payout just made an unlock affordable.
function Offers.ShowAffordableUnlock(player: Player)
	local data = PlayerData.Get(player)
	local goal = data and affordableUnlock(data)
	if goal and not table.find(Offers.Get(player), goal.Id) then
		Offers.Deal(player)
	end
end

function Offers.Get(player: Player): { string }
	return offerByPlayer[player] or {}
end

function Offers.RemovePlayer(player: Player)
	offerByPlayer[player] = nil
end

return Offers
