--!strict
-- Deals each player a random set of cards ("prompts") to choose from. A new set comes after every build starts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Services = script.Parent
local Cards = require(ReplicatedStorage.Shared.Cards)
local Daily = require(ReplicatedStorage.Shared.Daily)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Ideas = require(ReplicatedStorage.Shared.Ideas)
local PlayerData = require(Services.PlayerData)
local Unlocks = require(Services.Unlocks)

local OfferChanged = ReplicatedStorage.Remotes.OfferChanged

local Offers = {}
local rng = Random.new()
local offerByPlayer: { [Player]: { string } } = {}
local goldenByPlayer: { [Player]: string } = {} -- the one golden prompt in the offer, if any
local ideasByPlayer: { [Player]: { [string]: string } } = {} -- by app: which of its prompts is on screen; none = its first one

local BEST_CARDS = 5 -- most seats come from the player's best cards, so old Commons make room for better apps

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
	while #offer < math.min(GameConfig.OfferSize - 1, #pool) do
		addRandom(offer, pool)
	end
	addRandom(offer, unlocked) -- the last seat can be any app, so no prompt is ever gone for good
	local golden = ""
	for _, cardId in offer do
		if table.find(unlocked, cardId) and rng:NextNumber() < GameConfig.GoldenChance then
			golden = cardId
		end
	end
	if golden == "" and data.BuildsDone == GameConfig.WelcomeGoldenAt then
		golden = offer[1] -- the best app, so a new player meets a golden prompt in the first minute
	end
	local now = os.time()
	if data.BuildsDone >= Daily.PromptAfterBuilds and data.DailyPromptDay < Daily.Today(now) then
		-- The Prompt of the Day takes the last seat, never the best app's or the goal's.
		offer[math.min(#offer + 1, GameConfig.OfferSize)] = Daily.PromptToday(now).Id
		golden = Daily.PromptToday(now).Id
	end
	local ideas: { [string]: string } = {}
	local lastIdeas = Offers.GetIdeas(player)
	for _, cardId in offer do
		if data.AppsShipped[cardId] and Ideas.For[cardId] then -- the first build is always the app's own prompt
			ideas[cardId] = Ideas.Pick(cardId, lastIdeas[cardId], rng) :: any
		end
	end
	rng:Shuffle(offer) -- so the guaranteed cards aren't always first
	offerByPlayer[player] = offer
	goldenByPlayer[player] = golden
	ideasByPlayer[player] = ideas
	OfferChanged:FireClient(player, offer, golden, ideas)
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

-- The id of the golden prompt in the offer, or "".
function Offers.GetGolden(player: Player): string
	return goldenByPlayer[player] or ""
end

-- { [cardId]: ideaId } for the offer on screen.
function Offers.GetIdeas(player: Player): { [string]: string }
	return ideasByPlayer[player] or {}
end

function Offers.RemovePlayer(player: Player)
	ideasByPlayer[player] = nil
	goldenByPlayer[player] = nil
	offerByPlayer[player] = nil
end

return Offers
