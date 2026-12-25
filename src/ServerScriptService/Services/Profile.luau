--!strict
-- The shape of a player's data, and the rules that touch many keys at once. No players or remotes here, so Tests can run it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AppIncome = require(ReplicatedStorage.Shared.AppIncome)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local DeskItems = require(ReplicatedStorage.Shared.DeskItems)
local Looks = require(ReplicatedStorage.Shared.Looks)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Streak = require(ReplicatedStorage.Shared.Streak)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

-- This whole table is saved. Never rename a key: old saves would lose it. New keys are fine.
export type Data = {
	VibeCoin: number,
	Rebirths: number,
	Upgrades: Upgrades.Levels,
	UnlockedCards: { [string]: boolean }, -- cards the player bought; free cards are not listed
	AppSlots: number,
	RebirthTokens: number,
	TokenPerks: { [string]: number }, -- level of each perk in Shared.Rebirths
	BuildsDone: number, -- finished builds ever; never reset by a rebirth
	AppDesigns: { [string]: any }, -- the last AppDesign.Design the player made for each app
	AppsShipped: { [string]: boolean }, -- cards finished at least once; each one earns App Income
	OwnedPets: { [string]: boolean },
	EquippedPet: string, -- one pet at a time
	SwarmPending: number, -- paid for agent swarms that are still building
	LastSeenTime: number, -- os.time() of the last save; 0 for a new player
	OfflineCoins: number, -- earned while away, waiting to be claimed
	OfflineSeconds: number, -- how long the apps worked for OfflineCoins
	StreakDay: number, -- daily rewards claimed ever; day 8 is day 1 of the next week
	StreakClaimDay: number, -- Streak.Today() of the last claim
	StreakBadges: { [string]: boolean },
	BoostBuilds: number, -- how many more builds pay extra
	BoostSeconds: number, -- time left on a boost pack; only runs while playing
	CoinsEarned: number, -- ever; never goes down
	PartySeconds: number, -- bought server party time left; only runs while this player is in the game
	KeptCards: { [string]: boolean }, -- from lucky drops, passes and Keep Tickets; a rebirth never takes these
	KeepTickets: number, -- bought and not used yet
	PityEpic: number, -- drop rolls since the last Epic or better
	PityMythical: number,
	PityLegendary: number,
	CardBuilds: { [string]: number }, -- builds of each app, for mastery stars
	ReviewsSeen: { [string]: boolean },
	StoryProgress: number, -- customer story chapters read
	StarStack: number, -- five-star boost: how strong
	StarBuilds: number, -- and for how many more builds
	ReviewCombo: number, -- good reviews in a row
	CanReply: boolean, -- the last review hasn't been answered yet
	FixCard: string, -- the app or idea with an open fix-it, or ""
	SlowBuilds: number, -- temporary fix-it costs
	LowPayBuilds: number,
	GiftTimes: { [string]: number }, -- os.time() each gift's timer started
	WheelDay: number, -- Daily.Today() of the last spin
	OvernightStart: number, -- 0 when nothing is building
	DailyPromptDay: number, -- Daily.Today() of the last Prompt of the Day
	CountDay: number, -- the day and week the counts below are for
	CountWeek: number,
	DayCounts: { [string]: number },
	WeekCounts: { [string]: number },
	TotalCounts: { [string]: number },
	DayClaimed: { [string]: boolean },
	WeekClaimed: { [string]: boolean },
	HolidayKey: string, -- the last holiday that started, with its year; the two below are for it
	HolidayCounts: { [string]: number },
	HolidayClaimed: { [string]: boolean },
	GoalsClaimed: { [string]: boolean },
	Season: number,
	SeasonApps: number,
	SeasonClaimed: { [string]: boolean },
	Looks: { [string]: boolean },
	EquippedLooks: { [string]: string }, -- one per kind
	Discoveries: { [string]: boolean }, -- found outside the window; see Shared.Discoveries
	DeskOwned: { [string]: boolean }, -- bought in the desk shop; see Shared.DeskItems
	DeskPaint: { [string]: string }, -- the paint that is on, one per kind
	DeskSpots: { [string]: DeskItems.Spot }, -- where each thing stands
	Path: string, -- the Id of the startup path in Shared.Paths, or ""
	PathDay: number, -- Daily.Today() of the last switch
	Expert: boolean, -- wants the harder mini-games
	Focus: boolean, -- the darker, calmer look
	ExpertRun: number, -- points of great expert games in a row
	ExpertBest: number, -- the best run ever; on the leaderboard
	BestPayout: number, -- the most one build ever paid
	PlaySeconds: number, -- time in the game, ever
	OfficeStars: number, -- from visitors, ever
	StarsGiven: { [string]: boolean }, -- UserIds of the offices this player gave a star today
	Title: string, -- the Id of the title in Shared.Goals the player wears, or ""
	StartupName: string, -- typed by the player; it must go through the text filter again before anyone sees it
	CodesUsed: { [string]: boolean },
	ShinyApps: { [string]: number }, -- copies of each app; see Shared.Versions
	RainbowApps: { [string]: number },
	TutorialDone: boolean, -- finished or skipped
	InvitedBy: number, -- UserId of the friend who brought this player, or 0
	InviteDone: boolean, -- got the reward for being invited
	InvitesPaid: number, -- friends this player was already paid for
	Premium: boolean, -- checked with Roblox on every join
	Passes: { [string]: boolean }, -- the same
	PassGifts: { [string]: boolean }, -- one-time contents already given
	ProcessedReceipts: { string }, -- newest last
	FunnelSteps: { [string]: number }, -- the last step sent for each list in Services.Funnel
}

local Profile = {}

function Profile.New(): Data
	return {
		VibeCoin = GameConfig.StartingVibeCoin,
		Rebirths = 0,
		Upgrades = { BuildSpeedLevel = 0, CoinMultLevel = 0, DeskTier = 1 },
		UnlockedCards = {},
		AppSlots = GameConfig.StartingAppSlots,
		RebirthTokens = 0,
		TokenPerks = { StartingCoin = 0, StartingSpeed = 0, ExtraSlot = 0 },
		BuildsDone = 0,
		AppsShipped = {},
		AppDesigns = {},
		OwnedPets = { [Pets.Starter] = true },
		EquippedPet = Pets.Starter,
		SwarmPending = 0,
		LastSeenTime = 0,
		OfflineCoins = 0,
		OfflineSeconds = 0,
		StreakDay = 0,
		StreakClaimDay = 0,
		StreakBadges = {},
		BoostBuilds = 0,
		BoostSeconds = 0,
		CoinsEarned = 0,
		PartySeconds = 0,
		KeptCards = {},
		KeepTickets = 0,
		PityEpic = 0,
		PityMythical = 0,
		PityLegendary = 0,
		CardBuilds = {},
		ReviewsSeen = {},
		StoryProgress = 0,
		StarStack = 0,
		StarBuilds = 0,
		ReviewCombo = 0,
		CanReply = false,
		FixCard = "",
		SlowBuilds = 0,
		LowPayBuilds = 0,
		GiftTimes = {},
		WheelDay = 0,
		OvernightStart = 0,
		DailyPromptDay = 0,
		CountDay = 0,
		CountWeek = 0,
		DayCounts = {},
		WeekCounts = {},
		TotalCounts = {},
		DayClaimed = {},
		WeekClaimed = {},
		HolidayKey = "",
		HolidayCounts = {},
		HolidayClaimed = {},
		GoalsClaimed = {},
		ShinyApps = {},
		RainbowApps = {},
		Season = 0,
		SeasonApps = 0,
		SeasonClaimed = {},
		Looks = {},
		EquippedLooks = table.clone(Looks.Start) :: { [string]: string },
		Discoveries = {},
		DeskOwned = {},
		DeskPaint = table.clone(DeskItems.Start),
		DeskSpots = {},
		Path = "",
		PathDay = 0,
		Expert = false,
		Focus = false,
		ExpertRun = 0,
		ExpertBest = 0,
		BestPayout = 0,
		PlaySeconds = 0,
		OfficeStars = 0,
		StarsGiven = {},
		Title = "",
		StartupName = "",
		CodesUsed = {},
		TutorialDone = false,
		InvitedBy = 0,
		InviteDone = false,
		InvitesPaid = 0,
		Premium = false,
		Passes = {},
		PassGifts = {},
		ProcessedReceipts = {},
		FunnelSteps = {},
	}
end

local function fillMissing(saved: any, defaults: any)
	for key, default in defaults do
		if saved[key] == nil then
			saved[key] = default
		elseif typeof(default) == "table" then
			fillMissing(saved[key], default)
		end
	end
end

-- Saves from before a key existed get its starting value. Keys this server doesn't know are kept,
-- because a newer server may have written them.
function Profile.FromSave(saved: any?): Data
	local data = saved or {}
	fillMissing(data, Profile.New())
	-- Builds stop when the player leaves, so a swarm that didn't finish is paid back.
	data.VibeCoin += data.SwarmPending
	data.SwarmPending = 0
	return data
end

-- Works out what the player's apps earned since the last save. It waits in OfflineCoins until it's claimed.
function Profile.AddOffline(data: Data, now: number, capSeconds: number)
	local away = now - data.LastSeenTime
	if data.LastSeenTime > 0 and away >= GameConfig.OfflineMinSeconds then
		local seconds = math.min(away, capSeconds)
		local coins = math.floor(AppIncome.PerSecond(data) * GameConfig.OfflineShare * seconds)
		if coins > 0 then
			data.OfflineCoins += coins
			data.OfflineSeconds += seconds
		end
	end
	data.LastSeenTime = now
end

-- Every VibeCoin a player earns goes through here, so the lifetime total is right.
function Profile.Earn(data: Data, coins: number)
	data.VibeCoin += coins
	data.CoinsEarned += coins
end

-- Moves the waiting offline coins to the player's VibeCoin. Returns how many.
function Profile.ClaimOffline(data: Data): number
	local coins = data.OfflineCoins
	data.OfflineCoins = 0
	data.OfflineSeconds = 0
	Profile.Earn(data, coins)
	return coins
end

-- Gives today's streak reward. Nil if it was already claimed today. Missed days only pause the streak.
function Profile.ClaimStreak(data: Data, now: number): Streak.Reward?
	if not Streak.IsReady(data, now) then
		return nil
	end
	local reward = Streak.Reward(data, Streak.NextDay(data))
	Profile.Earn(data, reward.Coins)
	data.BoostBuilds += reward.BoostBuilds
	if reward.CardId then
		data.UnlockedCards[reward.CardId] = true
	end
	if reward.Badge then
		data.StreakBadges[reward.Badge] = true
	end
	data.StreakDay += 1
	data.StreakClaimDay = Streak.Today(now)
	return reward
end

-- Takes the cost and starts the player over with a bigger coin multiplier. False if they can't afford it.
-- Pets, shipped apps, tokens, perks, BuildsDone and everything from Phase 2 stay.
function Profile.Rebirth(data: Data, cost: number, startingVibeCoin: number, keptCards: { [string]: boolean }): boolean
	if data.VibeCoin < cost then
		return false
	end
	data.VibeCoin = startingVibeCoin
	for cardId in data.UnlockedCards do
		if not keptCards[cardId] and not data.KeptCards[cardId] then
			data.UnlockedCards[cardId] = nil
		end
	end
	data.Upgrades = Profile.New().Upgrades
	data.Rebirths += 1
	data.RebirthTokens += 1
	return true
end

-- Takes the cost of an agent swarm. False if the player can't afford it.
function Profile.PaySwarm(data: Data, cost: number): boolean
	if data.VibeCoin < cost then
		return false
	end
	data.VibeCoin -= cost
	data.SwarmPending += cost
	return true
end

-- Takes the tokens and raises the perk by one level. False if the player can't afford it.
function Profile.BuyTokenPerk(data: Data, perkId: string, cost: number): boolean
	if data.RebirthTokens < cost then
		return false
	end
	data.RebirthTokens -= cost
	data.TokenPerks[perkId] += 1
	if perkId == "ExtraSlot" then
		data.AppSlots += 1 -- adds to slots from anywhere else, such as a game pass
	end
	return true
end

return Profile
