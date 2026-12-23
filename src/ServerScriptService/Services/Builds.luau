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
local Extras = require(Services.Extras)
local BugGame = require(ReplicatedStorage.Shared.BugGame)
local BuildStats = require(ReplicatedStorage.Shared.BuildStats)
local Daily = require(ReplicatedStorage.Shared.Daily)
local Swarm = require(ReplicatedStorage.Shared.Swarm)
local Tiers = require(ReplicatedStorage.Shared.Tiers)

local BuildCompleted = ReplicatedStorage.Remotes.BuildCompleted

export type Build = {
	BuildId: number,
	CardId: string,
	IdeaId: string?, -- the prompt from Shared.Ideas; nil for the app's own one
	PetId: string, -- pet equipped at the start; it gives every bonus for this build
	StartTime: number, -- workspace:GetServerTimeNow()
	EndTime: number,
	SwarmCost: number, -- paid for an agent swarm; 0 without one
	Tier: string, -- the card's tier; the Prompt of the Day uses the player's best one
	Boosted: boolean, -- pays GameConfig.BoostMult times as much
	UsesBoostBuild: boolean, -- the boost comes from BoostBuilds, not from boost time
	Golden: boolean, -- pays GameConfig.GoldenMult times as much
	Bugs: { BugGame.Bug }, -- the mini-game, from the start of the build to its end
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
	local tier = Tiers[build.Tier]
	local bonus = BuildStats.CoinMult(data, build.PetId) * (1 + skillBonus)
	if build.Boosted then
		bonus *= GameConfig.BoostMult
	end
	if build.UsesBoostBuild then
		data.BoostBuilds -= 1
	end
	if build.Golden then
		bonus *= GameConfig.GoldenMult
	end
	local payout = math.floor(Payout.Roll(tier, rng, luck, skill) * bonus) + Swarm.PaysBack(build.SwarmCost)
	local review = Extras.NextChapter(data) or Catalog.PickReview(build.IdeaId or build.CardId, rng)
	local extra = Extras.AfterBuild(data, {
		CardId = card.Id,
		IdeaId = build.IdeaId,
		Daily = Catalog.IsDaily(card.Id),
		Golden = build.Golden,
		Skill = skill,
		Review = review,
	}, os.time(), rng)
	PlayerData.FinishSwarm(player, build.SwarmCost)
	PlayerData.AddVibeCoin(player, payout)
	if extra.Drop and extra.Drop.CardId then
		Offers.Deal(player) -- the new app can show up right away
	else
		Offers.ShowAffordableUnlock(player)
	end
	BuildCompleted:FireClient(player, {
		BuildId = build.BuildId,
		CardId = build.CardId,
		IdeaId = build.IdeaId,
		Tier = build.Tier,
		Payout = payout,
		SkillBonus = skillBonus,
		Review = review,
		Extra = extra,
	})
end

-- cardId and swarm come from the client, so they can be anything.
function Builds.Request(player: Player, cardId: unknown, swarm: unknown): RequestResult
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
	if #active >= Extras.Slots(data) then
		return { Ok = false, Reason = "NoFreeSlot" }
	end

	local isDaily = Catalog.IsDaily(card.Id)
	local tierName = if isDaily then BuildStats.BestTier(data) else card.Tier
	local seconds = BuildStats.Seconds(data, tierName)
	local swarmCost = 0
	if swarm == true then
		if not Swarm.IsUnlocked(data.Rebirths) then
			return { Ok = false, Reason = "SwarmLocked" }
		end
		seconds *= Swarm.TimeMult
		swarmCost = Swarm.Cost(data, tierName)
		if not PlayerData.PaySwarm(player, swarmCost) then
			return { Ok = false, Reason = "NotEnoughVibeCoin" }
		end
	end
	local boosts = data.BoostBuilds
	for _, other in active do
		if other.UsesBoostBuild then
			boosts -= 1 -- used up when that build is done
		end
	end

	if data.SlowBuilds > 0 then
		data.SlowBuilds -= 1
	end
	if isDaily then
		data.DailyPromptDay = Daily.Today(os.time()) -- once a day, even if the player leaves
	end

	local now = workspace:GetServerTimeNow()
	nextBuildId += 1
	local build: Build = {
		BuildId = nextBuildId,
		CardId = card.Id,
		IdeaId = Offers.GetIdeas(player)[card.Id],
		PetId = data.EquippedPet,
		StartTime = now,
		EndTime = now + seconds,
		SwarmCost = swarmCost,
		Tier = tierName,
		Boosted = data.BoostSeconds > 0 or boosts > 0,
		UsesBoostBuild = data.BoostSeconds <= 0 and boosts > 0,
		Golden = Offers.GetGolden(player) == card.Id,
		Bugs = BugGame.Plan(Tiers[tierName].Order, seconds, rng),
	}
	gameByBuild[build] = BugGame.New(Tiers[tierName].Order, build.Bugs)
	table.insert(active, build)
	task.delay(seconds, finish, player, build)
	Offers.Deal(player)
	return { Ok = true, Build = build }
end

-- One tap in the bug-squash game. All values come from the client, so they can be anything.
-- The client says when it tapped, so slow internet doesn't cost hits; the server does the judging.
function Builds.Tap(player: Player, buildId: unknown, tapTime: unknown, lane: unknown)
	if typeof(buildId) ~= "number" or typeof(tapTime) ~= "number" or typeof(lane) ~= "number" then
		return
	end
	local lag = workspace:GetServerTimeNow() - tapTime
	if not (lag > -0.1 and lag < MAX_TAP_LAG) then
		return -- too old, from the future, or not a real number
	end
	for _, build in activeByPlayer[player] or {} do
		if build.BuildId == buildId then
			BugGame.Tap(gameByBuild[build], tapTime - build.StartTime, lane)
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
