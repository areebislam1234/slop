--!strict
-- Looks up cards and reviews by id. Stops the server with a clear message if the content has a mistake.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Tiers = require(Shared.Tiers)
local Cards = require(Shared.Cards)
local Reviews = require(Shared.Reviews)

local Catalog = {}
local cardsById: { [string]: Cards.Card } = {}
local reviewsByCard: { [string]: { Reviews.Review } } = {}

for _, card in Cards do
	assert(not cardsById[card.Id], `Cards: duplicate Id "{card.Id}"`)
	assert(Tiers[card.Tier], `Cards: "{card.Id}" has unknown Tier "{card.Tier}"`)
	assert(
		card.UnlockCost and card.UnlockCost >= 0 and card.UnlockCost % 1 == 0,
		`Cards: "{card.Id}" needs a whole UnlockCost, 0 or more`
	)
	cardsById[card.Id] = card
	reviewsByCard[card.Id] = {}
end

local seenReviewIds: { [string]: boolean } = {}
for _, review in Reviews do
	assert(not seenReviewIds[review.Id], `Reviews: duplicate Id "{review.Id}"`)
	assert(cardsById[review.CardId], `Reviews: "{review.Id}" has unknown CardId "{review.CardId}"`)
	assert(
		review.Stars >= 1 and review.Stars <= 5 and review.Stars % 1 == 0,
		`Reviews: "{review.Id}" needs whole Stars from 1 to 5`
	)
	seenReviewIds[review.Id] = true
	table.insert(reviewsByCard[review.CardId], review)
end

for cardId, reviews in reviewsByCard do
	assert(#reviews > 0, `Reviews: card "{cardId}" has no reviews`)
end

function Catalog.GetCard(cardId: string): Cards.Card?
	return cardsById[cardId]
end

function Catalog.PickReview(cardId: string, rng: Random): Reviews.Review
	local reviews = reviewsByCard[cardId]
	return reviews[rng:NextInteger(1, #reviews)]
end

return Catalog
