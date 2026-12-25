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
local ServerGoal = require(Services.ServerGoal)
local Startups = require(Services.Startups)
local AppDesign = require(ReplicatedStorage.Shared.AppDesign)
local BugGame = require(ReplicatedStorage.Shared.BugGame)
local MiniGames = require(ReplicatedStorage.Shared.MiniGames)
local BuildStats = require(ReplicatedStorage.Shared.BuildStats)
local Daily = require(ReplicatedStorage.Shared.Daily)
local Events = require(ReplicatedStorage.Shared.Events)
local Goals = require(ReplicatedStorage.Shared.Goals)
local Startup = require(ReplicatedStorage.Shared.Startup)
local Swarm = require(ReplicatedStorage.Shared.Swarm)
local Tiers = require(ReplicatedStorage.Shared.Tiers)

local BuildCompleted = ReplicatedStorage.Remotes.BuildCompleted
local StartupChanged = ReplicatedStorage.Remotes.StartupChanged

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
	Teammates: number, -- in the player's startup when the build started; each one adds a bonus
	Combo: boolean, -- pays Startup.ComboMult times as much
	Rush: string?, -- the rush that was running when the build started
	ServerParty: boolean, -- a server party was on when the build started
	Expert: boolean, -- plays the harder mini-game, for a bigger bonus
	Paid: number?, -- set once it has paid
	Design: AppDesign.Design?, -- what the player made in the maker
	Game: MiniGames.Plan, -- the mini-game, from the start of the build to its end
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
local gameByBuild: { [Build]: MiniGames.State } = {}
local lastGames: { [Player]: { string } } = {} -- so the same game doesn't come back too soon
local MAX_TAP_LAG = 1 -- seconds a tap may take to arrive

-- The mini-games that today's open quests ask for.
local function questGames(data: any): { string }
	local games = {}
	for _, item in Goals.DailyToday(os.time()) do
		local game = item.Event:match("^Great(%u%a+)$")
		if game and Goals.Progress(data, item) < item.Count then
			table.insert(games, game)
		end
	end
	return games
end

local function finish(player: Player, build: Build)
	local active = activeByPlayer[player]
	local index = active and table.find(active, build)
	if not index then
		return -- the player left before the build ended
	end
	table.remove(active, index)
	local skill = MiniGames.Score(gameByBuild[build])
	local playedExpert = build.Expert and MiniGames.WasPlayed(gameByBuild[build])
	gameByBuild[build] = nil

	local card = Catalog.GetCard(build.CardId) :: any
	local luck = GameConfig.WelcomeLuck[PlayerData.CountBuild(player, card.Id)]
	local skillBonus = skill * GameConfig.SkillBonusMax * (if build.Expert then BugGame.ExpertBonusMult else 1)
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
	if Events.Gives(build.Rush, "Viral") then
		bonus *= Events.ViralMult
	end
	if build.ServerParty then
		bonus *= Events.ServerPartyMult
	end
	local designBonus = AppDesign.Bonus(build.Design, build.IdeaId or build.CardId)
	bonus *= (1 + designBonus) * Startup.CoinMult(build.Teammates)
	if build.Combo then
		bonus *= Startup.ComboMult
	end
	local payout = math.floor(Payout.Roll(tier, rng, luck, skill) * bonus)
	build.Paid = payout
	data.BestPayout = math.max(data.BestPayout, payout)
	payout += Swarm.PaysBack(build.SwarmCost)
	local review = Extras.NextChapter(data) or Catalog.PickReview(build.IdeaId or build.CardId, rng)
	local extra = Extras.AfterBuild(data, {
		CardId = card.Id,
		IdeaId = build.IdeaId,
		Daily = Catalog.IsDaily(card.Id),
		Golden = build.Golden,
		Skill = skill,
		Review = review,
		SpecialLuck = if Events.Gives(build.Rush, "Sparkle") then Events.SparkleMult else 1,
		Expert = if playedExpert then tier.Order else nil,
		GameId = build.Game.Id,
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
		DesignBonus = designBonus,
		Design = build.Design,
		Expert = build.Expert,
		Review = review,
		Extra = extra,
	})
	ServerGoal.Built(player)
end

-- cardId, swarm and design come from the client, so they can be anything.
function Builds.Request(player: Player, cardId: unknown, swarm: unknown, design: unknown): RequestResult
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
	local rush, running = Events.Rush(workspace:GetServerTimeNow(), Events.PartyEnd())
	if running and Events.Gives(rush.Id, "Turbo") then
		seconds *= Events.TurboMult
	end
	local serverParty = Events.ServerPartyLeft(workspace:GetServerTimeNow()) > 0
	if serverParty then
		seconds /= Events.ServerPartyMult
	end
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

	local tierOrder = Tiers[tierName].Order
	-- The very first build always gets the simplest game.
	local gameId = if data.BuildsDone == 0 then "Squash" else MiniGames.Pick(lastGames[player], seconds, rng, questGames(data))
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
		Teammates = Startups.Teammates(player),
		Combo = false,
		Rush = if running then rush.Id else nil,
		ServerParty = serverParty,
		Expert = data.Expert,
		Design = AppDesign.Clean(design),
		Game = MiniGames.Plan(gameId, tierOrder, seconds, rng, data.Expert),
	}
	if build.Design then
		data.AppDesigns[card.Id] = build.Design
	end
	gameByBuild[build] = MiniGames.New(build.Game, tierOrder, build.Expert)
	table.insert(active, build)
	task.delay(seconds, finish, player, build)
	local mate, theirs = Startups.StartBuild(player, build :: any)
	if mate and theirs then
		-- Their build may be done already. Then the rest of the double pay comes now.
		local late = if theirs.Paid then theirs.Paid * (Startup.ComboMult - 1) else 0
		if late > 0 then
			PlayerData.AddVibeCoin(mate, late)
		end
		StartupChanged:FireClient(player, nil, { With = mate.DisplayName, Coins = 0 })
		StartupChanged:FireClient(mate, nil, { With = player.DisplayName, Coins = late })
	end
	Startups.OnChange(Startups.Members(player)) -- teammates see what is being built
	Offers.Deal(player)
	return { Ok = true, Build = build }
end

-- One move in the mini-game. All values come from the client, so they can be anything.
-- The client says when it tapped, so slow internet doesn't cost hits; the server does the judging.
function Builds.Tap(player: Player, buildId: unknown, tapTime: unknown, value: unknown, round: unknown)
	if typeof(buildId) ~= "number" or typeof(tapTime) ~= "number" then
		return
	end
	local lag = workspace:GetServerTimeNow() - tapTime
	if not (lag > -0.1 and lag < MAX_TAP_LAG) then
		return -- too old, from the future, or not a real number
	end
	for _, build in activeByPlayer[player] or {} do
		if build.BuildId == buildId then
			MiniGames.Input(gameByBuild[build], tapTime - build.StartTime, value, round)
		end
	end
end

function Builds.GetActive(player: Player): { Build }
	return activeByPlayer[player] or {}
end

function Builds.AddPlayer(player: Player)
	activeByPlayer[player] = {}
	lastGames[player] = {}
end

function Builds.RemovePlayer(player: Player)
	for _, build in activeByPlayer[player] or {} do
		gameByBuild[build] = nil
	end
	activeByPlayer[player] = nil
	lastGames[player] = nil
end

return Builds
