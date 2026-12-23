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

local BEST_CARDS = 5 -- offers come from the player's best cards, so old Commons make room for better apps

local cheapestFirst = table.clone(Cards)
table.sort(cheapestFirst, function(a, b)
	return a.UnlockCost < b.UnlockCost
end)

-- The next card to unlock, if any are left.
local function nextUnlock(data: PlayerData.Data): Cards.Card?
	for _, card in cheapestFirst do
		if not Unlocks.IsUnlocked(data, card) then
			return card
		end
	end
	return nil
end

local function addRandom(offer: { string }, from: { string })
	local choices = {}
	for _, cardId in from do
		if not table.find(offer, cardId) then
			table.insert(choices, cardId)
		end
	end
	if #choices > 0 then
		table.insert(offer, choices[rng:NextInteger(1, #choices)])
	end
end

function Offers.Deal(player: Player)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	local unlocked = {}
	for _, card in cheapestFirst do
		if Unlocks.IsUnlocked(data, card) then
			table.insert(unlocked, card.Id)
		end
	end
	local pool = {}
	for i, cardId in unlocked do
		-- Unlocked cards that were never built stay in, or their App Income could be missed for good.
		if i > #unlocked - BEST_CARDS or not data.AppsShipped[cardId] then
			table.insert(pool, cardId)
		end
	end

	local offer = {}
	addRandom(offer, { unlocked[#unlocked], unlocked[#unlocked - 1] }) -- one of the two best, so luck never holds anyone back
	local goal = nextUnlock(data)
	if goal then
		table.insert(offer, goal.Id) -- the next goal is always in sight
	end
	while #offer < math.min(GameConfig.OfferSize, #pool) do
		addRandom(offer, pool)
	end
	rng:Shuffle(offer) -- so the guaranteed cards aren't always first
	offerByPlayer[player] = offer
	OfferChanged:FireClient(player, offer)
end

-- After an unlock, the offer on screen has no goal in it. Deal again if a payout already made the next one affordable.
function Offers.ShowAffordableUnlock(player: Player)
	local data = PlayerData.Get(player)
	local goal = data and nextUnlock(data)
	if data and goal and goal.UnlockCost <= data.VibeCoin and not table.find(Offers.Get(player), goal.Id) then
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
