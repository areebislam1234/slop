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
local BugGame = require(ReplicatedStorage.Shared.BugGame)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Rebirths = require(ReplicatedStorage.Shared.Rebirths)
local Tiers = require(ReplicatedStorage.Shared.Tiers)

local BuildCompleted = ReplicatedStorage.Remotes.BuildCompleted

export type Build = {
	BuildId: number,
	CardId: string,
	PetId: string, -- pet equipped at the start; it gives every bonus for this build
	StartTime: number, -- workspace:GetServerTimeNow()
	EndTime: number,
	Bugs: { number }, -- when each bug reaches the ring, in seconds after StartTime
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
local gameByBuild: { [Build]: BugGame.Game } = {}
local MAX_TAP_LAG = 1 -- seconds a tap may take to arrive

local function finish(player: Player, build: Build)
	local active = activeByPlayer[player]
	local index = active and table.find(active, build)
	if not index then
		return -- the player left before the build ended
	end
	table.remove(active, index)
	local skill = BugGame.Score(gameByBuild[build])
	gameByBuild[build] = nil

	local card = Catalog.GetCard(build.CardId) :: any
	local luck = GameConfig.WelcomeLuck[PlayerData.CountBuild(player, card.Id)]
	local skillBonus = skill * GameConfig.SkillBonusMax
	local data = PlayerData.Get(player) :: PlayerData.Data
	local bonus = (1 + Pets.Get(build.PetId).CoinBonus) * (1 + skillBonus) * Rebirths.CoinMult(data.Rebirths)
	local payout = math.floor(Payout.Roll(Tiers[card.Tier], rng, luck, skill) * bonus)
	PlayerData.AddVibeCoin(player, payout)
	Offers.ShowAffordableUnlock(player)
	BuildCompleted:FireClient(player, {
		BuildId = build.BuildId,
		CardId = build.CardId,
		Payout = payout,
		SkillBonus = skillBonus,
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

	local seconds = Tiers[card.Tier].BuildSeconds * (1 - Pets.Get(data.EquippedPet).TimeCut) * (1 - Rebirths.TimeCut(data.TokenPerks))
	local now = workspace:GetServerTimeNow()
	nextBuildId += 1
	local build: Build = {
		BuildId = nextBuildId,
		CardId = card.Id,
		PetId = data.EquippedPet,
		StartTime = now,
		EndTime = now + seconds,
		Bugs = BugGame.Plan(Tiers[card.Tier].Order, seconds, rng),
	}
	gameByBuild[build] = BugGame.New(Tiers[card.Tier].Order, build.Bugs)
	table.insert(active, build)
	task.delay(seconds, finish, player, build)
	Offers.Deal(player)
	return { Ok = true, Build = build }
end

-- One tap in the bug-squash game. Both values come from the client, so they can be anything.
-- The client says when it tapped, so slow internet doesn't cost hits; the server does the judging.
function Builds.Tap(player: Player, buildId: unknown, tapTime: unknown)
	if typeof(buildId) ~= "number" or typeof(tapTime) ~= "number" then
		return
	end
	local lag = workspace:GetServerTimeNow() - tapTime
	if not (lag > -0.1 and lag < MAX_TAP_LAG) then
		return -- too old, from the future, or not a real number
	end
	for _, build in activeByPlayer[player] or {} do
		if build.BuildId == buildId then
			BugGame.Tap(gameByBuild[build], tapTime - build.StartTime)
		end
	end
end

function Builds.GetActive(player: Player): { Build }
	return activeByPlayer[player] or {}
end

function Builds.AddPlayer(player: Player)
	activeByPlayer[player] = {}
end

function Builds.RemovePlayer(player: Player)
	for _, build in activeByPlayer[player] or {} do
		gameByBuild[build] = nil
	end
	activeByPlayer[player] = nil
end

return Builds
