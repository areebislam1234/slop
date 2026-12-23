--!strict
-- Looks up cards and reviews by id. Stops the server with a clear message if the content has a mistake.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Tiers = require(Shared.Tiers)
local Cards = require(Shared.Cards)
local Daily = require(Shared.Daily)
local Ideas = require(Shared.Ideas)
local Reviews = require(Shared.Reviews)

local Catalog = {}
-- Tier: only for real cards. The Prompt of the Day is built with the player's best tier.
local cardsById: { [string]: Cards.Card } = {}
local dailyIds: { [string]: boolean } = {}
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

for _, daily in Daily.Prompts do
	cardsById[daily.Id] = { Id = daily.Id, Name = daily.Name, Icon = daily.Icon, Prompt = daily.Prompt, Description = "", Tier = "Common", UnlockCost = 0 }
	dailyIds[daily.Id] = true
	reviewsByCard[daily.Id] = {}
	for _, review in daily.Reviews do
		table.insert(reviewsByCard[daily.Id], { Id = review.Id, CardId = daily.Id, Author = review.Author, Stars = review.Stars, Text = review.Text })
	end
end

for appId in Ideas.For do
	assert(cardsById[appId], `Ideas: unknown app "{appId}"`)
end
for _, idea in Ideas.List do
	reviewsByCard[idea.Id] = {}
	for _, review in idea.Reviews do
		table.insert(reviewsByCard[idea.Id], { Id = review.Id, CardId = idea.Of, Author = review.Author, Stars = review.Stars, Text = review.Text })
	end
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

function Catalog.IsDaily(cardId: string): boolean
	return dailyIds[cardId] == true
end

-- Takes the Id of a card or of an idea.
function Catalog.PickReview(cardId: string, rng: Random): Reviews.Review
	local reviews = reviewsByCard[cardId]
	return reviews[rng:NextInteger(1, #reviews)]
end

return Catalog
