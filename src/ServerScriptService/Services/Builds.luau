--!strict
-- Runs builds: check the request, hold an app slot, wait, then roll the payout and pick a review.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)

local Services = script.Parent
local Catalog = require(Services.Catalog)
local Offers = require(Services.Offers)
local Payout = require(Services.Payout)
local PlayerData = require(Services.PlayerData)
local Unlocks = require(Services.Unlocks)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Tiers = require(ReplicatedStorage.Shared.Tiers)

local BuildCompleted = ReplicatedStorage.Remotes.BuildCompleted

export type Build = {
	BuildId: number,
	CardId: string,
	PetId: string, -- pet equipped at the start; it gives every bonus for this build
	StartTime: number, -- workspace:GetServerTimeNow()
	EndTime: number,
}
export type RequestResult = {
	Ok: boolean,
	Reason: string?, -- set when Ok is false
	Build: Build?, -- set when Ok is true
}

local Builds = {}
local rng = Random.new()
local activeByPlayer: { [Player]: { Build } } = {}
local nextBuildId = 0

local function finish(player: Player, build: Build)
	local active = activeByPlayer[player]
	local index = active and table.find(active, build)
	if not index then
		return -- the player left before the build ended
	end
	table.remove(active, index)

	local card = Catalog.GetCard(build.CardId) :: any
	local luck = GameConfig.WelcomeLuck[PlayerData.CountBuild(player, card.Id)]
	local pet = Pets.Get(build.PetId)
	local payout = math.floor(Payout.Roll(Tiers[card.Tier], rng, luck) * (1 + pet.CoinBonus))
	PlayerData.AddVibeCoin(player, payout)
	Offers.ShowAffordableUnlock(player)
	BuildCompleted:FireClient(player, {
		BuildId = build.BuildId,
		CardId = build.CardId,
		Payout = payout,
		Review = Catalog.PickReview(build.CardId, rng),
	})
end

-- cardId comes from the client, so it can be anything.
function Builds.Request(player: Player, cardId: unknown): RequestResult
	local data = PlayerData.Get(player)
	local active = activeByPlayer[player]
	if not data or not active then
		return { Ok = false, Reason = "NotReady" }
	end
	local card = if typeof(cardId) == "string" then Catalog.GetCard(cardId) else nil
	if not card then
		return { Ok = false, Reason = "UnknownCard" }
	end
	if not Unlocks.IsUnlocked(data, card) then
		return { Ok = false, Reason = "CardLocked" }
	end
	if not table.find(Offers.Get(player), card.Id) then
		return { Ok = false, Reason = "NotOffered" }
	end
	if #active >= data.AppSlots then
		return { Ok = false, Reason = "NoFreeSlot" }
	end

	local seconds = Tiers[card.Tier].BuildSeconds * (1 - Pets.Get(data.EquippedPet).TimeCut)
	local now = workspace:GetServerTimeNow()
	nextBuildId += 1
	local build: Build = {
		BuildId = nextBuildId,
		CardId = card.Id,
		PetId = data.EquippedPet,
		StartTime = now,
		EndTime = now + seconds,
	}
	table.insert(active, build)
	task.delay(seconds, finish, player, build)
	Offers.Deal(player)
	return { Ok = true, Build = build }
end

function Builds.GetActive(player: Player): { Build }
	return activeByPlayer[player] or {}
end

function Builds.AddPlayer(player: Player)
	activeByPlayer[player] = {}
end

function Builds.RemovePlayer(player: Player)
	activeByPlayer[player] = nil
end

return Builds
