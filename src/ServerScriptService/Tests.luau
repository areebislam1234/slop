--!strict
-- Checks the rules that could cost players their progress. Nothing runs by itself.
-- To run: start Play, switch to the server view, and enter in the command bar:
--   require(game.ServerScriptService.Tests)()
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Services = script.Parent.Services
local Catalog = require(Services.Catalog)
local Extras = require(Services.Extras)
local Funnel = require(Services.Funnel)
local Passes = require(Services.Passes)
local Profile = require(Services.Profile)
local Purchases = require(Services.Purchases)
local SaveStore = require(Services.SaveStore)
local Startups = require(Services.Startups)
local Invites = require(Services.Invites)
local Trades = require(Services.Trades)
local Party = require(Services.Party)
local Pranks = require(Services.Pranks)
local ServerGoal = require(Services.ServerGoal)
local AppDesign = require(ReplicatedStorage.Shared.AppDesign)
local DeskItems = require(ReplicatedStorage.Shared.DeskItems)
local Discoveries = require(ReplicatedStorage.Shared.Discoveries)
local AppIncome = require(ReplicatedStorage.Shared.AppIncome)
local BugGame = require(ReplicatedStorage.Shared.BugGame)
local MiniGames = require(ReplicatedStorage.Shared.MiniGames)
local Cards = require(ReplicatedStorage.Shared.Cards)
local BuildStats = require(ReplicatedStorage.Shared.BuildStats)
local Daily = require(ReplicatedStorage.Shared.Daily)
local Drops = require(ReplicatedStorage.Shared.Drops)
local Fans = require(ReplicatedStorage.Shared.Fans)
local Desk = require(ReplicatedStorage.Shared.Desk)
local Paths = require(ReplicatedStorage.Shared.Paths)
local Products = require(ReplicatedStorage.Shared.Products)
local Rebirths = require(ReplicatedStorage.Shared.Rebirths)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Goals = require(ReplicatedStorage.Shared.Goals)
local Ideas = require(ReplicatedStorage.Shared.Ideas)
local Events = require(ReplicatedStorage.Shared.Events)
local Looks = require(ReplicatedStorage.Shared.Looks)
local PetLines = require(ReplicatedStorage.Shared.PetLines)
local Ranks = require(ReplicatedStorage.Shared.Ranks)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Startup = require(ReplicatedStorage.Shared.Startup)
local Versions = require(ReplicatedStorage.Shared.Versions)
local Invite = require(ReplicatedStorage.Shared.Invite)
local Tiers = require(ReplicatedStorage.Shared.Tiers)
local Updates = require(ReplicatedStorage.Shared.Updates)

local tests: { [string]: () -> () } = {}

local function rich(): Profile.Data
	local data = Profile.New()
	data.VibeCoin = 100
	data.UnlockedCards = { Kept = true, Lost = true }
	data.AppsShipped = { Kept = true, Lost = true }
	data.OwnedPets.Nova = true
	data.EquippedPet = "Nova"
	data.Upgrades = { BuildSpeedLevel = 3, CoinMultLevel = 2, DeskTier = 3 }
	data.TokenPerks.StartingCoin = 2
	data.RebirthTokens = 4
	data.BuildsDone = 50
	return data
end

local function same(a: any, b: any): boolean
	if typeof(a) ~= "table" or typeof(b) ~= "table" then
		return a == b
	end
	for key, value in a do
		if not same(value, b[key]) then
			return false
		end
	end
	for key in b do
		if a[key] == nil then
			return false
		end
	end
	return true
end

-- Acts like a Roblox data store: keeps JSON, and can fail on purpose.
local function fakeStore(): any
	local store = { Json = {} :: { [string]: string }, FailNext = 0 }
	function store:UpdateAsync(key: string, transform: (any) -> any)
		if self.FailNext > 0 then
			self.FailNext -= 1
			error("fake outage")
		end
		local old = self.Json[key]
		local new = transform(if old then HttpService:JSONDecode(old) else nil)
		if new ~= nil then
			self.Json[key] = HttpService:JSONEncode(new)
		end
		return new
	end
	return store
end

tests["A save comes back the same"] = function()
	local store = fakeStore()
	local lock, saved, problem = SaveStore.Open(store, 1, 0)
	assert(lock and saved == nil and problem == nil)
	assert(SaveStore.Save(store, 1, lock, rich(), true, 0) == "Saved")
	local _, again = SaveStore.Open(store, 1, 0)
	assert(same(Profile.FromSave(again), rich()))
end

tests["Two servers can't use one save"] = function()
	local store = fakeStore()
	local first = SaveStore.Open(store, 1, 0) :: string
	local second, _, problem = SaveStore.Open(store, 1, 0)
	assert(second == nil and problem == "Busy")
	assert(SaveStore.Save(store, 1, first, rich(), true, 0) == "Saved")
	assert(SaveStore.Open(store, 1, 0) ~= nil)
end

tests["A crashed server's lock runs out, and it can't overwrite newer progress"] = function()
	local store = fakeStore()
	local crashed = SaveStore.Open(store, 1, 0) :: string
	local record = HttpService:JSONDecode(store.Json.Player_1)
	record.Lock.Time -= 1000
	store.Json.Player_1 = HttpService:JSONEncode(record)
	local new = SaveStore.Open(store, 1, 0) :: string
	assert(new)
	assert(SaveStore.Save(store, 1, new, rich(), false, 0) == "Saved")
	local before = store.Json.Player_1
	assert(SaveStore.Save(store, 1, crashed, Profile.New(), true, 0) == "LockLost")
	assert(store.Json.Player_1 == before)
end

tests["Short outages are retried; long ones never look like a new player"] = function()
	local store = fakeStore()
	store.FailNext = 2
	local lock = SaveStore.Open(store, 1, 0) :: string
	assert(lock)
	store.FailNext = 1
	assert(SaveStore.Save(store, 1, lock, rich(), true, 0) == "Saved")
	store.FailNext = 100
	local none, _, problem = SaveStore.Open(store, 1, 0)
	assert(none == nil and problem == "Failed")
end

tests["An unfinished agent swarm is paid back"] = function()
	local data = rich()
	assert(not Profile.PaySwarm(data, 101) and data.VibeCoin == 100)
	assert(Profile.PaySwarm(data, 40) and data.VibeCoin == 60)
	local again = Profile.FromSave(data)
	assert(again.VibeCoin == 100 and again.SwarmPending == 0)
end

tests["Old saves get new keys and keep unknown ones"] = function()
	local data: any = Profile.FromSave({ VibeCoin = 5, TokenPerks = { StartingCoin = 1 }, FromTheFuture = 9 })
	assert(data.VibeCoin == 5 and data.TokenPerks.StartingCoin == 1 and data.TokenPerks.ExtraSlot == 0)
	assert(data.Upgrades.DeskTier == 1 and data.EquippedPet ~= nil and data.FromTheFuture == 9)
end

tests["Apps earn while away, up to the cap, and it is paid once"] = function()
	local HOUR = 3600
	local data = Profile.New()
	Profile.AddOffline(data, 1_000_000, 4 * HOUR)
	assert(data.OfflineCoins == 0) -- a new player was never away

	data.AppsShipped = { Starter01 = true, Starter02 = true, Transcendental01 = true }
	local perSecond = AppIncome.PerSecond(data) * GameConfig.OfflineShare
	Profile.AddOffline(data, 1_000_000 + GameConfig.OfflineMinSeconds - 1, 4 * HOUR)
	assert(data.OfflineCoins == 0) -- too short
	Profile.AddOffline(data, data.LastSeenTime - HOUR, 4 * HOUR)
	assert(data.OfflineCoins == 0) -- another server's clock was ahead
	Profile.AddOffline(data, data.LastSeenTime + HOUR, 4 * HOUR)
	assert(data.OfflineCoins == math.floor(perSecond * HOUR) and data.OfflineSeconds == HOUR)
	Profile.AddOffline(data, data.LastSeenTime + 100 * HOUR, 4 * HOUR) -- unclaimed coins stay
	local total = math.floor(perSecond * HOUR) + math.floor(perSecond * 4 * HOUR)
	assert(data.OfflineCoins == total and data.OfflineSeconds == 5 * HOUR)
	assert(Profile.ClaimOffline(data) == total and data.VibeCoin == GameConfig.StartingVibeCoin + total)
	assert(Profile.ClaimOffline(data) == 0 and data.VibeCoin == GameConfig.StartingVibeCoin + total)
end

tests["Daily streak: once a day, missed days only pause it, and it starts over after day 7"] = function()
	local DAY = 86400
	local data = Profile.New()
	local now = 20_000 * DAY + 100
	local first = Profile.ClaimStreak(data, now)
	assert(first and first.Coins > 0 and data.VibeCoin == GameConfig.StartingVibeCoin + first.Coins)
	assert(Profile.ClaimStreak(data, now + DAY - 101) == nil) -- one second before midnight
	assert(Profile.ClaimStreak(data, now - DAY) == nil) -- another server's clock is behind
	assert(Profile.ClaimStreak(data, now + DAY - 100)) -- midnight
	assert(data.StreakDay == 2 and data.BoostBuilds == 5)
	assert(Profile.ClaimStreak(data, now + 30 * DAY)) -- four weeks away
	assert(data.StreakDay == 3 and data.StreakBadges.Day3)
	for day = 31, 33 do
		assert(Profile.ClaimStreak(data, now + day * DAY))
	end
	assert(data.BoostBuilds == 15 and next(data.UnlockedCards) == nil)
	local last = Profile.ClaimStreak(data, now + 34 * DAY)
	assert(last and last.CardId and data.UnlockedCards[last.CardId] and data.StreakBadges.Day7)
	local again = Profile.ClaimStreak(data, now + 35 * DAY)
	assert(again and again.Day == 1 and data.StreakDay == 8)
end

tests["Day 7 pays coins when every Rare is unlocked"] = function()
	local data = Profile.New()
	data.StreakDay = 6
	data.UnlockedCards = { Starter05 = true, Starter06 = true }
	local reward = Profile.ClaimStreak(data, 20_000 * 86400)
	assert(reward and reward.CardId == nil and reward.Coins > 0 and reward.Badge == "Day7")
end

tests["Head Start coins never pay for a whole rebirth"] = function()
	local headStart = Rebirths.Perks[1]
	assert(headStart.Id == "StartingCoin")
	assert(Rebirths.StartingVibeCoin({ StartingCoin = headStart.MaxLevel }) < Rebirths.Cost(1)) -- the coins only come after a rebirth
end

tests["Rebirth needs the full price"] = function()
	local data = rich()
	assert(not Profile.Rebirth(data, 101, 0, {}))
	assert(data.VibeCoin == 100 and data.Rebirths == 0 and data.UnlockedCards.Lost and data.Upgrades.DeskTier == 3)
end

tests["Rebirth resets and keeps the right things"] = function()
	local data = rich()
	assert(Profile.Rebirth(data, 100, 7, { Kept = true }))
	assert(data.VibeCoin == 7 and data.Rebirths == 1 and data.RebirthTokens == 5)
	assert(data.UnlockedCards.Kept and not data.UnlockedCards.Lost)
	assert(data.Upgrades.BuildSpeedLevel == 0 and data.Upgrades.CoinMultLevel == 0 and data.Upgrades.DeskTier == 1)
	assert(data.AppsShipped.Lost and data.OwnedPets.Nova and data.EquippedPet == "Nova")
	assert(data.TokenPerks.StartingCoin == 2 and data.BuildsDone == 50)
end

tests["Perks cost tokens and never erase a bought slot"] = function()
	local data = rich()
	data.AppSlots = 2 -- one more than the start, as if bought in the shop
	assert(Profile.BuyTokenPerk(data, "StartingSpeed", 1))
	assert(data.AppSlots == 2 and data.RebirthTokens == 3)
	assert(Profile.BuyTokenPerk(data, "ExtraSlot", 3))
	assert(data.AppSlots == 3 and data.RebirthTokens == 0)
	assert(not Profile.BuyTokenPerk(data, "StartingSpeed", 1))
	assert(data.TokenPerks.StartingSpeed == 1)
end

local NOW = 20_000 * 86400 + 100 -- a Thursday
local rng = Random.new(1)
local function started(): Profile.Data
	local data = Profile.New()
	Extras.Start(data, NOW)
	return data
end
local function ship(data: Profile.Data, stars: number, cardId: string?, now: number?): Extras.Extra
	data.BuildsDone += 1
	return Extras.AfterBuild(data, { CardId = cardId or "Starter01", Daily = false, Golden = false, Skill = 0, Review = { Id = "R" .. data.BuildsDone, Stars = stars } }, now or NOW, rng)
end

tests["Drop chances match what the game shows, and pity always arrives"] = function()
	local data = started()
	local counts: { [string]: number } = {}
	local rolls = 20_000
	for _ = 1, rolls do
		local drop = Extras.RollDrop(data, rng)
		if drop then
			counts[drop.Tier] = (counts[drop.Tier] or 0) + 1
		end
		assert(data.PityEpic < 150 and data.PityMythical < 1_500 and data.PityLegendary < 15_000)
	end
	assert(math.abs(counts.Uncommon / rolls - 0.2) < 0.015 and math.abs(counts.Rare / rolls - 0.09) < 0.01)
	assert(counts.Legendary >= 1)
	data.PityEpic = 149
	local epic = Extras.RollDrop(data, Random.new(3))
	assert(epic and epic.Tier ~= "Uncommon" and epic.Tier ~= "Rare" and data.PityEpic == 0)
	local total = 0
	for _, chance in Drops.Chances do
		total += chance.Chance
	end
	assert(total < 1)
end

tests["Dropped apps survive a rebirth; spares pay coins"] = function()
	local data = started()
	local first = Extras.RollDrop(data, rng, "Rare") :: any
	local second = Extras.RollDrop(data, rng, "Rare") :: any
	local third = Extras.RollDrop(data, rng, "Rare") :: any
	assert(first.CardId and second.CardId and first.CardId ~= second.CardId)
	if third.Tier == "Rare" then
		assert(third.CardId == nil and third.Coins > 0 and data.VibeCoin == third.Coins)
	end
	data.VibeCoin = 100
	assert(Profile.Rebirth(data, 100, 0, {}) and data.UnlockedCards[first.CardId])
end

tests["Gifts wait their full time and pay once"] = function()
	local data = started()
	assert(not Extras.ClaimGift(data, "Tier15m", NOW + 899, rng).Ok)
	assert(Extras.ClaimGift(data, "Tier15m", NOW + 900, rng).Ok and data.VibeCoin > 0)
	assert(not Extras.ClaimGift(data, "Tier15m", NOW + 900, rng).Ok)
	assert(Extras.ClaimGift(data, "Nope", NOW, rng).Reason == "UnknownGift")
	assert(Extras.ClaimGift(data, 0 / 0, NOW, rng).Reason == "UnknownGift")
end

tests["One spin a day, and every slice wins"] = function()
	local weights = 0
	for _, slice in Daily.Slices do
		weights += slice.Weight
	end
	assert(weights == 100)
	for i = 1, 300 do
		local data = started()
		local result = Extras.SpinWheel(data, NOW, rng)
		assert(result.Ok and (data.VibeCoin > 0 or data.BoostBuilds > 0 or next(data.KeptCards)))
		assert(not Extras.SpinWheel(data, NOW, rng).Ok and not Extras.SpinWheel(data, NOW - 86400, rng).Ok)
		assert(Extras.SpinWheel(data, NOW + 86400, rng).Ok)
	end
end

tests["The overnight build takes 8 hours and waits for the player"] = function()
	local data = started()
	assert(Extras.Overnight(data, NOW, rng).Ok and data.VibeCoin == 0)
	assert(not Extras.Overnight(data, NOW + Daily.OvernightSeconds - 1, rng).Ok)
	local done = Extras.Overnight(data, NOW + 90 * 86400, rng)
	assert(done.Ok and done.Reward and done.Reward.Coins > 0 and data.OvernightStart == 0)
end

tests["Five stars boost pay for 10 builds and stop at the cap"] = function()
	local data = started()
	local normal = BuildStats.CoinMult(data, "Byte")
	for _ = 1, 8 do
		ship(data, 5)
	end
	assert(data.StarStack == Fans.StarStackMax and data.ReviewCombo == 8)
	assert(math.abs(BuildStats.CoinMult(data, "Byte") / normal - 1.5) < 0.001)
	for _ = 1, 10 do
		ship(data, 3)
	end
	assert(data.StarStack == 0 and data.ReviewCombo == 0 and BuildStats.CoinMult(data, "Byte") == normal)
end

tests["Fix-its cost only for a while, never coins, and one answer per review"] = function()
	local data = started()
	assert(not Extras.Fix(data, "Chaos", NOW, rng).Ok) -- nothing broke yet
	assert(ship(data, 1).CanFix)
	assert(Extras.Fix(data, "Free money", NOW, rng).Reason == "UnknownChoice")
	local before = data.VibeCoin
	assert(Extras.Fix(data, "Chaos", NOW, rng).Ok and data.VibeCoin > before)
	assert(not Extras.Fix(data, "Chaos", NOW, rng).Ok and not Extras.Reply(data, "Reply01", NOW, rng).Ok)
	assert(BuildStats.CoinMult(data, "Byte") < 1.1)
	for _ = 1, 10 do
		ship(data, 3)
	end
	assert(data.LowPayBuilds == 0)
	assert(Extras.Reply(data, "Reply01", NOW, rng).Ok and not Extras.Reply(data, "Reply01", NOW, rng).Ok)
end

tests["Quests pay once, and start over with the day and the week"] = function()
	local data = started()
	local quest = Goals.DailyToday(NOW)[1]
	assert(Extras.ClaimGoal(data, quest.Id, NOW, rng).Reason == "NotReady")
	data.DayCounts[quest.Event] = quest.Count
	data.WeekCounts.Build = 50
	assert(Extras.ClaimGoal(data, quest.Id, NOW, rng).Ok)
	assert(Extras.ClaimGoal(data, quest.Id, NOW, rng).Reason == "AlreadyClaimed")
	assert(Extras.ClaimGoal(data, "WQ01", NOW, rng).Ok)
	Extras.Roll(data, NOW + 86400)
	assert(next(data.DayCounts) == nil and data.WeekClaimed.WQ01 and data.WeekCounts.Build == 50)
	Extras.Roll(data, NOW) -- another server's clock is behind: nothing starts over twice
	assert(data.CountDay == 20_001)
	Extras.Roll(data, NOW + 7 * 86400)
	assert(next(data.WeekClaimed) == nil)
	local shown = {}
	for _, item in Goals.DailyToday(NOW) do
		shown[item.Id] = true
	end
	for _, item in Goals.Lists.Daily do
		assert(shown[item.Id] or Goals.Find(item.Id, NOW) == nil)
	end
end

tests["The paid season row needs the pass"] = function()
	local data = started()
	for i, goal in Goals.Lists.Season do -- free and paid take turns, and every step is further than the last
		assert(i <= 2 or goal.Count > Goals.Lists.Season[i - 2].Count, goal.Id)
	end
	data.SeasonApps = Goals.Lists.Season[19].Count -- step 10
	assert(Extras.ClaimGoal(data, "SF10", NOW, rng).Ok and data.Looks.Bubblegum)
	assert(Extras.ClaimGoal(data, "SP10", NOW, rng).Reason == "NotReady" and not data.Looks.Aurora)
	data.Passes.Season = true
	assert(Extras.ClaimGoal(data, "SP10", NOW, rng).Ok and data.Looks.Aurora)
end

tests["Weekly quests change, but the first one stays"] = function()
	local weeks: { [string]: boolean } = {}
	for week = 0, 9 do
		local at = NOW + week * 7 * 86400
		local ids = {}
		for _, item in Goals.WeeklyNow(at) do
			assert(not ids[item.Id] and Goals.Find(item.Id, at) == item)
			ids[item.Id] = true
			weeks[item.Id] = true
		end
		assert(ids.WQ01)
	end
	for _, item in Goals.Lists.Weekly do
		assert(weeks[item.Id], item.Id)
	end
end

tests["Rebirth prices always go up, and stay reachable late in the game"] = function()
	assert(Rebirths.Cost(0) == 150_000 and Rebirths.Cost(1) == 300_000)
	for count = 1, 100 do
		local share = Rebirths.Cost(count) / Rebirths.Cost(count - 1)
		assert(share > 1 and share < 2.05, count)
	end
end

tests["The first Shiny comes early, and only once for free"] = function()
	local data = started()
	local early = GameConfig.WelcomeShinyBuild
	for i = 1, early do
		data.BuildsDone = i
		local extra = Extras.AfterBuild(data, { CardId = "Starter01", Daily = false, Golden = false, Skill = 1, GameId = "Sort", Review = { Id = "R" .. i, Stars = 3 } }, NOW, rng)
		assert(i < early or extra.Version or next(data.ShinyApps) or next(data.RainbowApps))
	end
	assert(data.TotalCounts.GreatSort == early) -- the quests for one mini-game
end

tests["Nothing random is ever tied to Robux"] = function()
	for _, goal in Goals.Lists.Season do
		assert(not (goal.Paid and goal.Reward.Drop), goal.Id)
	end
	for _, gift in Daily.Gifts do
		assert(not gift.Reward.Drop, gift.Id) -- the Auto-Collect pass opens these
	end
end

tests["Titles: only earned ones can be worn, and each pays once"] = function()
	local data = started()
	for _, bad in { "TI_Rookie", "ST01", "Nope", 5, {}, 0 / 0 } :: { any } do
		assert(not Extras.UseTitle(data, bad).Ok and data.Title == "")
	end
	assert(Extras.ClaimGoal(data, "TI_Rookie", 1_700_000_000, rng).Reason == "NotReady")
	data.BuildsDone = 10
	assert(Extras.ClaimGoal(data, "TI_Rookie", 1_700_000_000, rng).Ok and not Extras.ClaimGoal(data, "TI_Rookie", 1_700_000_000, rng).Ok)
	assert(Extras.UseTitle(data, "TI_Rookie").Ok and data.Title == "TI_Rookie")
	assert(Extras.UseTitle(data, "").Ok and data.Title == "")
	for _, item in Goals.Lists.Title do
		-- What it counts must be a real number in the save, or something the server counts.
		local counted = item.Event == "Pets" or item.Event == "Rainbows" or typeof((data :: any)[item.Event]) == "number"
			or table.find({ "PerfectBugs", "FiveStar", "Reply", "Fix", "Golden", "DailyPrompt", "Discover", "ExpertGreat", "PathFast", "PathCraft", "PathViral" }, item.Event) ~= nil
		assert(counted and not Goals.IsReady(Profile.New(), item), item.Id)
	end
	for _, pet in Pets.List do
		data.OwnedPets[pet.Id] = true
	end
	assert(Extras.ClaimGoal(data, "TI_Pets", 1_700_000_000, rng).Ok)
end

tests["Rebirth offices open at 5 and 10, and can't be bought"] = function()
	local data = started()
	data.VibeCoin = 1e12
	data.Rebirths = 4
	assert(Extras.UseLook(data, "Penthouse").Reason == "NotForSale")
	data.Rebirths = 5
	assert(Extras.UseLook(data, "Penthouse").Ok and data.EquippedLooks.City == "Penthouse" and data.VibeCoin == 1e12)
	assert(not Extras.UseLook(data, "MoonBase").Ok)
	data.Rebirths = 10
	assert(Extras.UseLook(data, "MoonBase").Ok)
	Extras.Start(data, 1_700_000_000) -- joining again keeps it
	assert(data.EquippedLooks.City == "MoonBase")
end

tests["Pets: every one has a model and lines, and a dearer one is never a worse deal of its kind"] = function()
	for i, pet in Pets.List do
		assert(ReplicatedStorage.Pets:FindFirstChild(pet.Id) and PetLines[pet.Id], pet.Id)
		for j = 1, i - 1 do
			local cheaper = Pets.List[j]
			assert(pet.Earn or pet.PassKey or pet.Cost > cheaper.Cost and (pet.CoinBonus > cheaper.CoinBonus or pet.TimeCut > cheaper.TimeCut or pet.IncomeMult > cheaper.IncomeMult), pet.Id)
		end
	end
end

tests["Pass pets are never stronger than free ones, and come only with their pass"] = function()
	local data = started()
	for _, pet in Pets.List do
		if not pet.PassKey then
			assert(not pet.Earn or Pets.Progress(data, pet) < pet.Earn.Count, pet.Id .. " is free at the start")
			continue
		end
		local matched = false
		for _, free in Pets.List do
			matched = matched or (not free.PassKey and free.CoinBonus >= pet.CoinBonus and free.TimeCut >= pet.TimeCut and free.IncomeMult >= pet.IncomeMult)
		end
		assert(matched, pet.Id .. " is stronger than every free pet")
		local pass: any = nil
		for _, item in Products.Passes do
			pass = if item.Key == pet.PassKey then item else pass
		end
		assert(pass and pass.PetId == pet.Id and not data.OwnedPets[pet.Id], pet.Id)
		Passes.Give(data, pass)
		assert(data.OwnedPets[pet.Id])
	end
	assert(Profile.Rebirth(data, 0, 0, {}) and data.OwnedPets.Flutter)
end

tests["Looks, codes and secrets can't be cheated"]  = function()
	local data = started()
	assert(Extras.UseLook(data, "Midnight").Reason == "NotEnoughVibeCoin")
	assert(Extras.UseLook(data, "Aurora").Reason == "NotForSale" and Extras.UseLook(data, "Golden").Reason == "NotForSale")
	data.VibeCoin = 25_000
	assert(Extras.UseLook(data, "Midnight").Ok and data.VibeCoin == 5_000 and data.EquippedLooks.City == "Midnight")
	assert(Extras.UseLook(data, "Midnight").Ok and data.VibeCoin == 5_000)
	assert(Extras.UseCode(data, " beep boop ", rng).Ok and data.BoostBuilds == 5)
	assert(Extras.UseCode(data, "BEEPBOOP", rng).Reason == "AlreadyUsed" and Extras.UseCode(data, {}, rng).Reason == "UnknownCode")
	-- the things on the desk pay once every few minutes
	local mine = data.VibeCoin
	assert(Extras.UseDesk(data, "Duck", NOW, rng).Ok and data.VibeCoin > mine and data.DayCounts.Desk == 1)
	mine = data.VibeCoin
	assert(Extras.UseDesk(data, "Duck", NOW + Desk.WaitSeconds - 1, rng).Reason == "NotReady" and data.VibeCoin == mine)
	assert(Extras.UseDesk(data, "Duck", NOW + Desk.WaitSeconds, rng).Ok)
	for _, bad in { "Vault", "", 5, {} } :: { any } do
		assert(Extras.UseDesk(data, bad, NOW, rng).Reason == "UnknownItem")
	end
	local letters: { [string]: boolean } = {}
	for _, item in Desk.List do
		assert(not letters[item.Key] and not ("WASD"):find(item.Key), item.Id)
		letters[item.Key] = true
	end
end

tests["A Robux purchase is delivered exactly once, and pass contents survive a rebirth"] = function()
	local data = started()
	local product: any = { Key = "Boost", BoostSeconds = 1800 }
	assert(Purchases.Deliver(data, product, "A") and data.BoostSeconds == 1800)
	assert(Purchases.Deliver(data, product, "A") == nil and data.BoostSeconds == 1800)
	assert(Purchases.Deliver(data, product, "B") and data.BoostSeconds == 3600)
	local pass: any = { Key = "Starter", Cards = { "Starter05" }, LookId = "Sunshine", BoostSeconds = 900 }
	Passes.Give(data, pass)
	Passes.Give(data, pass) -- again on the next join
	assert(data.BoostSeconds == 4500 and data.Looks.Sunshine)
	assert(Profile.Rebirth(data, 0, 0, {}) and data.UnlockedCards.Starter05)
end

tests["VibeCoin packs pay once, stay off the leaderboard, and get better value as they grow"] = function()
	local data = started()
	local coins, earned = data.VibeCoin, data.CoinsEarned
	local pack: any = { Key = "Coins", Coins = 2_500 }
	assert(Purchases.Deliver(data, pack, "A") and data.VibeCoin == coins + 2_500 and data.CoinsEarned == earned)
	assert(Purchases.Deliver(data, pack, "A") == nil and data.VibeCoin == coins + 2_500)
	local best = 0
	for _, product in Products.Products do
		assert(product.Coins or product.BoostSeconds or product.PartySeconds or product.KeepTickets, product.Key .. " gives nothing")
		if product.Coins then
			assert(product.Coins / product.Price > best, product.Key .. " is worse value than a smaller pack")
			best = product.Coins / product.Price
		end
	end
end

tests["A slow retry never writes older progress over a newer save"] = function()
	local record: any = nil
	local failOnce = false
	local fake = { UpdateAsync = function(_self, _key, transform)
		if failOnce then
			failOnce = false
			error("fake outage")
		end
		record = transform(record) or record
	end }
	local lockId = SaveStore.Open(fake, 1, 0) :: string
	local data = { Coins = 1 }
	failOnce = true
	local late: string? = nil
	task.spawn(function()
		late = SaveStore.Save(fake, 1, lockId, data, false, 0.1)
	end)
	data.Coins = 2
	assert(SaveStore.Save(fake, 1, lockId, data, false, 0) == "Saved" and record.Data.Coins == 2)
	task.wait(0.3)
	assert(late == "Saved" and record.Data.Coins == 2)
end

tests["Customer stories come back in order and end"] = function()
	local data = started()
	local seen = 0
	for _ = 1, 5_000 do
		data.BuildsDone += 1
		local review = Extras.NextChapter(data)
		if review then
			seen += 1
			assert(review.Id == "Story_" .. seen and data.BuildsDone % Fans.StoryEvery == 0)
		end
	end
	assert(seen == Fans.ChapterCount)
end

tests["The bug game fills the whole build and can be won"] = function()
	local rng = Random.new(1)
	for _, tier in Tiers do
		for _, share in { 1, 0.5, 0.1 } do -- upgrades and swarms make builds much shorter
			for round = 1, 30 do
				local expert = round % 2 == 0
				local seconds = tier.BuildSeconds * share
				local bugs = BugGame.Plan(tier.Order, seconds, rng, expert)
				assert(bugs[1].At <= 0.91 and bugs[#bugs].At < seconds and bugs[#bugs].At > seconds - 0.36)
				local perfect, wild, wrongLane = BugGame.New(tier.Order, bugs, expert), BugGame.New(tier.Order, bugs, expert), BugGame.New(tier.Order, bugs, expert)
				for i, bug in bugs do
					assert(i == 1 or bug.At >= bugs[i - 1].At)
					if not bug.Friend then
						local hit, index = BugGame.Tap(perfect, bug.At, bug.Lane)
						assert(hit == "Perfect" and index == i)
					end
					BugGame.Tap(wrongLane, bug.At, 9)
				end
				assert(BugGame.Score(perfect) == 1 and BugGame.Score(wrongLane) == 0)
				for at = 0, seconds, 0.06 do
					BugGame.Tap(wild, at, 1)
				end
				assert(share < 1 or BugGame.Score(wild) < 0.35)
			end
		end
	end
end

-- Plays one move that is right for the game's current round, or at random.
local function play(state: MiniGames.State, at: number, right: boolean, rng: Random)
	local plan = state.Plan
	local round = (plan.Rounds :: { MiniGames.Round })[state.Next]
	if not round then
		return
	elseif round.Goal and plan.Id ~= "Launch" then
		MiniGames.Input(state, at, if right then round.Goal else rng:NextNumber(0, 1))
	elseif round.Goal then
		MiniGames.Input(state, at, 1)
		MiniGames.Input(state, at + state.Level.Fill * (if right then round.Goal else rng:NextNumber(0, 1)), 0)
	elseif round.Pads then
		MiniGames.Input(state, at, if right then round.Pads[state.Step] else rng:NextInteger(1, if plan.Id == "Spell" then #round.Pads else 4))
	elseif round.Maze then
		local maze = round.Maze
		local function search(cell: number, from: number?, path: number): number?
			if cell == maze.Goal then
				return path
			end
			for way = 0, 3 do
				local to = MiniGames.MazeStep(maze, cell, way)
				local found = if to and to ~= from then search(to, cell, path * 4 + way) else nil
				if found then
					return found
				end
			end
			return nil
		end
		local path = assert(search(maze.Start, nil, 1), "a maze with no way out")
		MiniGames.Input(state, at, if right then path else path + rng:NextInteger(1, 3))
	elseif round.Cards then
		local free = {}
		for i in round.Cards do
			if not state.Linked[i] then
				table.insert(free, i)
			end
		end
		rng:Shuffle(free)
		local second = free[2]
		for i = 2, #free do
			if right and round.Cards[free[i]] == round.Cards[free[1]] then
				second = free[i]
			end
		end
		MiniGames.Input(state, at, free[1] * 100 + second)
	elseif round.Left and round.Right then
		local plug = rng:NextInteger(1, #round.Left)
		while state.Linked[plug] do
			plug = plug % #round.Left + 1
		end
		MiniGames.Input(state, at, plug * 10 + (if right then table.find(round.Right, round.Left[plug]) :: number else rng:NextInteger(1, #round.Right)))
	else
		MiniGames.Input(state, at, if right then round.Answer else rng:NextInteger(1, round.Cells or 2))
	end
end

tests["Every mini-game can be won, fills the build, and guessing doesn't pay"] = function()
	local rng = Random.new(5)
	for _, info in MiniGames.List do
		if info.Id == "Squash" then
			continue -- has its own test
		end
		local guessed, runs = 0, 0
		for _, tier in Tiers do
			for round = 1, 40 do
				local expert = round % 2 == 0
				local seconds = math.max(info.MinSeconds, tier.BuildSeconds * (if round % 4 < 2 then 1 else 0.4))
				local plan = MiniGames.Plan(info.Id, tier.Order, seconds, rng, expert)
				local good, guess = MiniGames.New(plan, tier.Order, expert), MiniGames.New(plan, tier.Order, expert)
				assert(not MiniGames.WasPlayed(good) and MiniGames.Score(good) == 0 and plan.Par > 0)
				if plan.Targets then
					assert(plan.Targets[#plan.Targets].At < seconds, info.Id)
					for i, target in plan.Targets do
						assert(target.X >= 0 and target.X <= 1)
						if info.Id == "Slice" then
							if not target.Bad then
								MiniGames.Input(good, target.At, i)
							end
							MiniGames.Input(guess, target.At, i) -- cuts everything
						elseif info.Id == "Boss" or info.Id == "Jump" then
							MiniGames.Input(good, target.At, if target.Bad then 0 else 1)
							MiniGames.Input(guess, target.At, if info.Id == "Boss" then 1 else rng:NextNumber(0, 1)) -- never lets go
						else
							MiniGames.Input(good, target.At, if target.Bad then (target.X + 0.5) % 1 else target.X)
							MiniGames.Input(guess, target.At, rng:NextNumber(0, 1))
						end
					end
				else
					for i = 1, math.ceil(plan.Par) do
						play(good, i * 2, true, rng)
						play(guess, i * 2, false, rng)
					end
				end
				assert(MiniGames.Score(good) == 1 and MiniGames.WasPlayed(good), info.Id)
				guessed += MiniGames.Score(guess)
				runs += 1
			end
		end
		assert(guessed / runs < 0.4, `{info.Id}: guessing pays {guessed / runs}`)
	end
end

tests["Rarer tiers and expert mode are harder in every mini-game"] = function()
	local harderWhenLower = { "Gap", "Fall", "Width", "Fill", "Zone", "Show", "Seconds", "Size", "Cross", "Air", "Wide", "Nap", "Warn", "Move", "Peek" }
	local longerRounds = { Find = true, Count = true, Maze = true } -- there is more to look at instead
	for _, info in MiniGames.List do
		local easy, rare, expert = MiniGames.Level(info.Id, 1), MiniGames.Level(info.Id, 11), MiniGames.Level(info.Id, 11, true)
		for _, key in harderWhenLower do
			if easy[key] and not (longerRounds[info.Id] and key == "Seconds") then
				assert(rare[key] <= easy[key] and expert[key] <= rare[key], info.Id .. key)
			end
		end
	end
	for id, key in { Find = "Cells", Shadow = "Cells", Cups = "Cells", Copy = "Length", Spell = "Length", Count = "Most", Maze = "Columns", Match = "Pairs", PopUp = "Fakes" } do
		assert(MiniGames.Level(id, 11)[key] > MiniGames.Level(id, 1)[key], id)
	end
	for length, words in MiniGames.Words do
		for _, word in words do
			local seen = {}
			for letter in word[1]:gmatch("%u") do
				assert(not seen[letter], word[1])
				seen[letter] = true
			end
			assert(#word[1] == length, word[1])
		end
	end
end

tests["Mini-games fit the build, don't repeat, and shrug off junk"] = function()
	local rng = Random.new(9)
	local history: { string } = {}
	local last, seen = "", {}
	for _ = 1, 300 do
		local id = MiniGames.Pick(history, 60, rng)
		assert(id ~= last)
		last, seen[id] = id, true
	end
	for _, info in MiniGames.List do
		assert(seen[info.Id])
	end
	local jumps = 0
	for _ = 1, 200 do
		jumps += if MiniGames.Pick({}, 60, rng, { "Jump" }) == "Jump" then 1 else 0
	end
	assert(jumps > 70 and MiniGames.Pick({}, 0.3, rng, { "Jump" }) == "Squash") -- quests help, but only when the game fits
	assert(MiniGames.Pick({}, 0.3, rng) == "Squash" and MiniGames.Info(MiniGames.Pick({}, 2.2, rng)).MinSeconds <= 2.2)
	for _, info in MiniGames.List do
		local state = MiniGames.New(MiniGames.Plan(info.Id, 6, 20, rng), 6)
		for i, junk in { 0 / 0, math.huge, -math.huge, -1, 1.5, "1", {}, true } :: { any } do
			MiniGames.Input(state, i, junk, junk)
		end
		assert(MiniGames.Score(state) < 0.2, info.Id)
	end
	-- A lost message: the round number brings the server back in step, but never past the end or backwards.
	local state = MiniGames.New(MiniGames.Plan("Sort", 1, 10, rng), 1)
	local rounds = state.Plan.Rounds :: { MiniGames.Round }
	assert(MiniGames.Input(state, 1, rounds[3].Answer, 3) == "Perfect" and state.Next == 4)
	assert(MiniGames.Input(state, 2, rounds[4].Answer, 1) == "Perfect" and state.Next == 5)
	MiniGames.Input(state, 3, 1, #rounds + 5)
	assert(state.Next == 6)
end

tests["Tapping a friend or a junk lane never helps"] = function()
	local bugs = { { At = 1, Lane = 1, Friend = false, Crawl = 1 }, { At = 2, Lane = 1, Friend = true, Crawl = 1 }, { At = 3, Lane = 1, Friend = false, Crawl = 1 } }
	local game = BugGame.New(Tiers.Mythical.Order, bugs)
	BugGame.Tap(game, 1, 1)
	assert(BugGame.Score(game) == 0.5)
	assert(BugGame.Tap(game, 2, 1) == "Friend" and BugGame.Score(game) == 0.25)
	for i, lane in { 0 / 0, math.huge, -1, 1.5 } do
		assert(BugGame.Tap(game, 2.5 + i * 0.1, lane) == "Miss")
	end
	assert(BugGame.Score(game) == 0)
end

tests["Every idea has an app, a short prompt and its own reviews"] = function()
	local seen: { [string]: boolean } = {}
	for _, card in Cards do
		assert(Ideas.For[card.Id] and #Ideas.For[card.Id] >= 8, card.Id)
		seen[card.Prompt] = true
	end
	for _, idea in Ideas.List do
		assert(not seen[idea.Prompt] and #idea.Prompt <= 44, idea.Id)
		seen[idea.Prompt] = true
		assert(Ideas.Get(idea.Id) == idea and Catalog.PickReview(idea.Id, Random.new()).CardId == idea.Of)
		assert(not Catalog.GetCard(idea.Id)) -- an idea can't be asked for or unlocked as if it were an app
	end
end

tests["An app never shows the same prompt twice in a row"] = function()
	local rng = Random.new(1)
	local last: string? = nil
	local seen: { [string]: boolean } = {}
	for _ = 1, 300 do
		local pick = Ideas.Pick("Starter01", last, rng)
		assert(pick ~= last)
		seen[pick or "own"] = true
		last = pick
	end
	local count = 0
	for _ in seen do
		count += 1
	end
	assert(count == #Ideas.For.Starter01 + 1)
end

tests["Invites: only new players count, and each friend pays both sides once"] = function()
	local friend = started()
	for _, bad in { 0, -5, 7, "9", {} } :: { any } do
		assert(not Invites.Accept(friend, bad, 7))
	end
	assert(not Invites.Accept(friend, nil, 7))
	assert(Invites.Accept(friend, 9, 7) and friend.BoostBuilds == Invite.Welcome.BoostBuilds)
	assert(not Invites.Accept(friend, 10, 7) and friend.InvitedBy == 9)
	friend.BuildsDone = Invite.BuildsNeeded - 1
	assert(not Invites.PayFriend(friend))
	friend.BuildsDone += 1
	assert(Invites.PayFriend(friend) and not Invites.PayFriend(friend))
	local old = started()
	old.BuildsDone = 1
	assert(not Invites.Accept(old, 9, 7))

	local inviter = started()
	local one = (Invites.PayInviter(inviter, 1) :: any).Coins
	assert(one > 0 and not Invites.PayInviter(inviter, 1) and not inviter.Looks[Invite.LookId])
	assert(Invites.PayInviter(inviter, Invite.LookFriends) and inviter.Looks[Invite.LookId])
	Invites.PayInviter(inviter, 500)
	assert(inviter.InvitesPaid == Invite.MaxFriends and not Invites.PayInviter(inviter, 501))
	assert(inviter.BoostBuilds == Invite.MaxFriends * (Invite.Reward.BoostBuilds :: number))
end

tests["Invites: the list keeps each friend once, stops at the maximum, and survives an outage"] = function()
	local saved: any, down = nil, true
	local fake = { UpdateAsync = function(_self, _key, transform)
		if down then
			error("fake outage")
		end
		saved = transform(saved) or saved
	end }
	assert(not Invites.Record(fake, 1, 2) and saved == nil)
	down = false
	assert(Invites.Record(fake, 1, 2) and Invites.Record(fake, 1, 2) and #saved == 1)
	for id = 3, 40 do
		Invites.Record(fake, 1, id)
	end
	assert(#saved == Invite.MaxFriends)
end

-- Fake players, added to the real service and removed again.
local function withPlayers(amount: number, test: (...any) -> ())
	local onChange = Startups.OnChange
	Startups.OnChange = function() end
	local fakes = {}
	for i = 1, amount do
		fakes[i] = { UserId = -1000 - i, DisplayName = "Fake" .. i } :: any
		Startups.AddPlayer(fakes[i])
	end
	local ok, problem = pcall(test, table.unpack(fakes))
	for _, fake in fakes do
		Startups.RemovePlayer(fake)
	end
	Startups.OnChange = onChange
	assert(ok, problem)
end

tests["Startups: only an invite gets you in, and four is the most"] = function()
	withPlayers(6, function(a, b, c, d, e, f)
		assert(not Startups.Join(b, a.UserId, 0).Ok) -- no invite
		for _, bad in { a.UserId, 5, 0 / 0, "x", {} } :: { any } do
			assert(not Startups.Invite(a, bad, 0).Ok)
		end
		for _, other in { b, c, d, e } do
			assert(Startups.Invite(a, other.UserId, 0).Ok)
		end
		assert(Startups.Invite(a, b.UserId, 1).Reason == "AlreadyInvited")
		assert(not Startups.Join(b, a.UserId, Startup.InviteSeconds).Ok) -- too late
		assert(Startups.Join(b, a.UserId, 1).Ok and Startups.Join(c, a.UserId, 1).Ok and Startups.Join(d, a.UserId, 1).Ok)
		assert(Startups.Join(e, a.UserId, 1).Reason == "Full" and Startups.Teammates(a) == 3 and Startups.Teammates(e) == 0)
		assert(Startups.Invite(b, f.UserId, 1).Reason == "NotHost" and Startups.Invite(f, b.UserId, 1).Reason == "InAStartup")
	end)
end

tests["Startups: typed names are checked, filtered, and only the host's counts"] = function()
	withPlayers(2, function(a, b)
		local asked = 0
		local function filter(text: string): string?
			asked += 1
			return if text == "outage" then nil else (text:gsub("rude", "####"))
		end
		local function nameOf(player: any): string
			return Startups.StateFor(player, 0, function()
				return {}
			end).StartupName
		end
		local first = nameOf(a)
		for _, bad in { "", " ", "x", " x ", string.rep("a", Startup.MaxNameLength + 1), string.rep("a", 100_000), "ab\255", 5, 0 / 0, {}, false } :: { any } do
			assert(Startups.Rename(a, bad, 0, filter).Reason == "BadName")
		end
		assert(asked == 0 and nameOf(a) == first)
		assert(Startups.Rename(a, "a rude name", 0, filter).Reason == "NotAllowed" and nameOf(a) == first)
		assert(Startups.Rename(a, "Too Quick", 1, filter).Reason == "TooSoon")
		assert(Startups.Rename(a, "outage", 100, filter).Reason == "TryLater" and nameOf(a) == first)
		assert(Startups.Rename(a, "  Waffle \n  Rocket 🚀 ", 200, filter).Ok and nameOf(a) == "Waffle Rocket 🚀")
		assert(Startups.Rename(a, "Chatty", 200 + Startup.RenameSeconds - 1, filter).Reason == "TooSoon")
		assert(Startups.Rename(b, "Bee Team", 0, filter).Ok)
		Startups.Invite(a, b.UserId, 0)
		assert(Startups.Join(b, a.UserId, 1).Ok and nameOf(b) == "Waffle Rocket 🚀")
		assert(Startups.Rename(b, "Mine Now", 300, filter).Reason == "NotHost")
		assert(Startups.Leave(b).Ok and nameOf(b) == "Bee Team") -- their own name is back
	end)
end

tests["Startups: a host who leaves sends everyone home"] = function()
	withPlayers(3, function(a, b, c)
		Startups.Invite(a, b.UserId, 0)
		Startups.Invite(a, c.UserId, 0)
		Startups.Join(b, a.UserId, 1)
		Startups.RemovePlayer(a)
		assert(Startups.Teammates(b) == 0 and not Startups.Leave(b).Ok)
		assert(not Startups.Join(c, a.UserId, 1).Ok) -- the old invite is gone too
		assert(Startups.Invite(b, c.UserId, 1).Ok and Startups.Join(c, b.UserId, 2).Ok)
		assert(Startups.Leave(c).Ok and Startups.Teammates(b) == 0)
	end)
end

tests["Startups: a combo needs a teammate, 10 seconds, and works once per build"] = function()
	withPlayers(3, function(a, b, c)
		local function start(who: any, at: number): any
			local build = { StartTime = at, Combo = false }
			Startups.StartBuild(who, build)
			return build
		end
		start(a, 0)
		assert(not start(c, 1).Combo) -- not teammates
		Startups.Invite(a, b.UserId, 0)
		Startups.Join(b, a.UserId, 1)
		assert(not start(b, 10.1).Combo) -- too late for the build at 0
		local first = start(a, 20)
		assert(first.Combo)
		assert(not start(b, 21).Combo) -- a's build already had its combo
		local late = start(a, 31)
		assert(late.Combo and not start(a, 32).Combo) -- never with yourself
	end)
end

tests["Events: rushes and weeks start and end on time"] = function()
	local start = Events.RushEvery * 1000
	local first, running, left = Events.Rush(start)
	assert(running and left == Events.RushSeconds)
	local upcoming, stillRunning, wait = Events.Rush(start + Events.RushSeconds)
	assert(not stillRunning and wait == Events.RushEvery - Events.RushSeconds and upcoming ~= first)
	assert(Events.Rush(start + Events.RushEvery) == upcoming)
	local now = 1_700_000_000
	local ends = now + Events.WeekLeft(now)
	assert(Daily.Week(ends - 1) == Daily.Week(now) and Daily.Week(ends) == Daily.Week(now) + 1)
	assert(Events.Theme(ends) ~= Events.Theme(now))
	for _, theme in Events.Themes do
		assert(Looks.Find(theme.Id), theme.Id)
	end
end

tests["Events: a party beats the rush, gives every bonus, and ends"] = function()
	local now = Events.RushEvery * 1000 -- a normal rush starts here
	local rush, running, left = Events.Rush(now, now + 50)
	assert(rush.Id == "Party" and running and left == 50)
	assert(Events.Rush(now, now).Id ~= "Party" and Events.Rush(now, 0) == Events.Rush(now))
	for _, bonus in { "Viral", "Turbo", "Sparkle" } :: { any } do
		assert(Events.Gives("Party", bonus) and Events.Gives(bonus, bonus) and not Events.Gives("", bonus) and not Events.Gives(nil, bonus))
	end
	assert(not Events.Gives("Viral", "Turbo"))
end

tests["Party: only owners, and other servers can't make it longer"] = function()
	assert(Party.IsHost({ UserId = game.CreatorId } :: any))
	assert(not Party.IsHost({ UserId = 1 } :: any) and Party.Start({ UserId = 1 } :: any).Reason == "NotHost")
	for _, bad in { "soon", 0 / 0, {}, false, -5, 100 } :: { any } do
		assert(Party.EndFrom(bad, 100) == 0, tostring(bad))
	end
	assert(Party.EndFrom(150, 100) == 150 and Party.EndFrom(math.huge, 100) == 100 + Events.PartySeconds)
end

tests["Admin abuse: a show every other Friday, and only owners start pranks"] = function()
	local AdminAbuse = require(ReplicatedStorage.Shared.AdminAbuse)
	local first = AdminAbuse.FirstShow
	assert(DateTime.fromUnixTimestamp(first):FormatUniversalTime("dddd", "en-us") == "Friday")
	local on, left, slot = AdminAbuse.Show(first - 60)
	assert(not on and left == 60 and slot == 0)
	on, left, slot = AdminAbuse.Show(first)
	assert(on and left == AdminAbuse.ShowSeconds and slot == 1)
	on, left, slot = AdminAbuse.Show(first + AdminAbuse.PrankEvery)
	assert(on and slot == 2)
	on, left, slot = AdminAbuse.Show(first + AdminAbuse.ShowSeconds)
	assert(not on and left == 14 * 86400 - AdminAbuse.ShowSeconds and slot == 0)
	-- 5:30 PM in New York all year: 22:30 UTC in winter, 21:30 in summer. The clocks change on March 14 and November 7.
	for _, day in { { 2027, 3, 5, 22 }, { 2027, 3, 19, 21 }, { 2027, 10, 29, 21 }, { 2027, 11, 12, 22 }, { 2028, 1, 7, 22 } } do
		local at = DateTime.fromUniversalTime(day[1], day[2], day[3], day[4], 30).UnixTimestamp
		on, left = AdminAbuse.Show(at)
		assert(on and left == AdminAbuse.ShowSeconds, day[2] .. "/" .. day[3])
		on, left = AdminAbuse.Show(at - 1)
		assert(not on and left == 1, day[2] .. "/" .. day[3])
	end
	for _, prank in AdminAbuse.Pranks do
		assert(AdminAbuse.Find(prank.Id) == prank and prank.Wait > 0, prank.Id)
		assert(not prank.Reward or not (prank.Reward :: any).Drop, prank.Id)
	end
	assert(Pranks.Start({ UserId = 1 } :: any, "Ducks").Reason == "NotHost")
	for _, bad in { "ducks", 5, {}, false } :: { any } do
		assert(Pranks.Start({ UserId = game.CreatorId } :: any, bad).Reason == "UnknownPrank")
	end
end

tests["Server party: the buyer's time runs only while they are here, and parties take turns"] = function()
	local a, b = { DisplayName = "A" } :: any, { DisplayName = "B" } :: any
	local datas = { [a] = Profile.New(), [b] = Profile.New() } :: any
	local function get(player: any): any
		return datas[player]
	end
	local function by(): string
		return ReplicatedStorage:GetAttribute("ServerPartyBy") :: string
	end
	Party.Update({}, get, 1000)
	assert(by() == "" and Events.ServerPartyLeft(1000) == 0)
	assert(Purchases.Deliver(datas[a], { Key = "P", PartySeconds = 100 } :: any, "R1") and datas[a].PartySeconds == 100)
	assert(Purchases.Deliver(datas[a], { Key = "P", PartySeconds = 100 } :: any, "R1") == nil and datas[a].PartySeconds == 100)
	datas[b].PartySeconds = 50
	Party.Update({ b, a }, get, 1010)
	assert(by() == "B" and Events.ServerPartyLeft(1010) == 50 and datas[b].PartySeconds == 50)
	Party.Update({ b, a }, get, 1030)
	assert(datas[b].PartySeconds == 30 and datas[a].PartySeconds == 100)
	Party.Update({ a }, get, 1040) -- b left and keeps the rest
	assert(by() == "A" and datas[b].PartySeconds == 30 and Events.ServerPartyLeft(1040) == 100)
	Party.Update({ a, b }, get, 1140)
	assert(datas[a].PartySeconds == 0 and by() == "B" and Events.ServerPartyLeft(1140) == 30)
	Party.Update({}, get, 1150)
	assert(by() == "" and Events.ServerPartyLeft(1150) == 0)
end

tests["Keep Ticket: one app per ticket, only apps a rebirth would take, and it survives rebirths"] = function()
	local data = Profile.New()
	data.UnlockedCards = { Epic01 = true, Epic02 = true, Uncommon01 = true }
	assert(Extras.Keep(data, "Epic01").Reason == "NoTicket")
	assert(Purchases.Deliver(data, { Key = "K", KeepTickets = 1 } :: any, "R1") and data.KeepTickets == 1)
	for _, bad in { "Uncommon01", "Mythical01", "Starter01", "Nope", 1, {}, false } :: { any } do
		assert(Extras.Keep(data, bad).Reason == "CantKeep" and data.KeepTickets == 1)
	end
	assert(Extras.Keep(data, "Epic01").Ok and data.KeepTickets == 0)
	data.KeepTickets = 1
	assert(Extras.Keep(data, "Epic01").Reason == "CantKeep" and data.KeepTickets == 1)
	for _ = 1, 2 do
		assert(Profile.Rebirth(data, 0, 0, Rebirths.Kept))
		assert(data.UnlockedCards.Epic01 and not data.UnlockedCards.Epic02 and data.UnlockedCards.Uncommon01 and data.KeepTickets == 1)
	end
end

tests["Fuse: 3 spare Shinies make a Rainbow, and one always stays"] = function()
	local id, data = Cards[1].Id, Profile.New()
	for _, copies in { 0, 1, Versions.FuseCount } do
		data.ShinyApps[id] = copies
		assert(not Extras.Fuse(data, id).Ok and data.ShinyApps[id] == copies and not data.RainbowApps[id])
	end
	data.ShinyApps[id] = 2 * Versions.FuseCount + 1
	assert(Extras.Fuse(data, id).Ok and Extras.Fuse(data, id).Ok and not Extras.Fuse(data, id).Ok)
	assert(data.ShinyApps[id] == 1 and data.RainbowApps[id] == 2)
	data.ShinyApps.Fake = 99
	for _, bad in { "Fake", "", 1, {}, false, 0 / 0 } :: { any } do
		assert(not Extras.Fuse(data, bad).Ok)
	end
end

tests["Events: goals pay once, only in their own week, and start over"] = function()
	local rng, data, now = Random.new(5), Profile.New(), 1_700_000_000
	Extras.Start(data, now)
	local goal = Goals.EventNow(now)[1]
	assert(not Extras.ClaimGoal(data, goal.Id, now, rng).Ok)
	data.WeekCounts.Build = goal.Count
	assert(Extras.ClaimGoal(data, goal.Id, now, rng).Ok and not Extras.ClaimGoal(data, goal.Id, now, rng).Ok)
	local nextWeek = now + Events.WeekLeft(now)
	assert(Extras.ClaimGoal(data, goal.Id, nextWeek, rng).Reason == "UnknownGoal" and data.WeekCounts.Build == nil)
end

tests["Holidays: right dates, also over New Year, never two at once, and each has a look"] = function()
	local function at(year: number, month: number, day: number): number
		return DateTime.fromUniversalTime(year, month, day).UnixTimestamp
	end
	local function check(now: number, id: string?, key: string)
		local holiday, found, left = Events.HolidayNow(now)
		assert((if holiday then holiday.Id else nil) == id and found == key and (left > 0) == (id ~= nil), key)
	end
	check(at(2026, 12, 15) - 1, nil, "")
	check(at(2026, 12, 15), "Winter", "Winter2026")
	check(at(2027, 1, 1), "Winter", "Winter2026") -- the same one after midnight
	check(at(2027, 1, 6) - 1, "Winter", "Winter2026")
	check(at(2027, 1, 6), nil, "")
	check(at(2027, 12, 20), "Winter", "Winter2027")
	check(at(2027, 2, 14), "Hearts", "Hearts2027")
	check(at(2027, 10, 31), "Spooky", "Spooky2027")
	for day = 0, 730 do
		local on = 0
		local now = at(2027, 1, 1) + day * 86400
		for _, item in Events.Holidays do
			for year = 2026, 2028 do
				local ends = at(if item.To[1] < item.From[1] then year + 1 else year, item.To[1], item.To[2])
				on += if now >= at(year, item.From[1], item.From[2]) and now < ends then 1 else 0
			end
		end
		assert(on <= 1, "two holidays at once")
	end
	for _, item in Events.Holidays do
		assert((Looks.Find(item.Id) :: any).From, item.Id)
	end
end

tests["Holidays: goals pay once, only while it is on, and start over next year"] = function()
	local rng, data = Random.new(5), Profile.New()
	local now = DateTime.fromUniversalTime(2026, 12, 23).UnixTimestamp
	Extras.Start(data, now)
	local goal = Goals.HolidayNow(now)[3]
	assert(Extras.ClaimGoal(data, goal.Id, now, rng).Reason == "NotReady")
	for _ = 1, goal.Count do
		Extras.Count(data, "Build")
	end
	Extras.Roll(data, now + 9 * 86400) -- New Year's Day: nothing is lost
	assert(Extras.ClaimGoal(data, goal.Id, now + 9 * 86400, rng).Ok and data.Looks.Winter)
	assert(Extras.ClaimGoal(data, goal.Id, now, rng).Reason == "AlreadyClaimed")
	assert(Extras.ClaimGoal(data, goal.Id, now + 30 * 86400, rng).Reason == "UnknownGoal" and #Goals.HolidayNow(now + 30 * 86400) == 0)
	assert(Extras.ClaimGoal(data, goal.Id, now + 365 * 86400, rng).Reason == "NotReady" and data.Looks.Winter)
end

tests["Server goal: grows with the players, only helpers are paid, and it starts again"] = function()
	local each = Events.ServerGoalEach
	local state = ServerGoal.New()
	for _ = 1, each - 1 do
		assert(not ServerGoal.Add(state, "A", 1))
	end
	assert(state.Need == each)
	local alone = ServerGoal.Add(state, "A", 3) -- two more joined: the bar doesn't run away
	assert(alone and #alone == 1 and state.Have == 0 and state.Need == 3 * each and next(state.Helpers) == nil)
	for i = 1, 2 * each - 1 do
		assert(not ServerGoal.Add(state, if i % 2 == 0 then "A" else "B", 3))
	end
	local two = ServerGoal.Add(state, "A", 2) -- one left: the goal is closer
	assert(two and #two == 2)
end

tests["What's new: every update has its own code, and it works once"] = function()
	local seen = {}
	for _, update in Updates do
		assert(update.Code == update.Code:upper():gsub("[^A-Z0-9]", "") and not seen[update.Code] and #update.Lines > 0)
		seen[update.Code] = true
		local data = Profile.New()
		assert(Extras.UseCode(data, update.Code:lower(), Random.new(1)).Ok and not Extras.UseCode(data, update.Code, Random.new(1)).Ok)
	end
end

tests["Paths: open after 15 builds, change once a day, and are about equally good"] = function()
	local data = started()
	assert(Extras.ChoosePath(data, "Fast", NOW).Reason == "TooEarly" and Extras.SetExpert(data, true).Reason == "TooEarly")
	data.BuildsDone = Paths.BuildsNeeded
	for _, bad in { "", "Nope", 5, {}, 0 / 0 } :: { any } do
		assert(Extras.ChoosePath(data, bad, NOW).Reason == "UnknownPath")
	end
	data.StarStack, data.StarBuilds = Fans.StarStackMax, 10 -- as it is for someone who ships non-stop
	local seconds, pay, prize = BuildStats.Seconds(data, "Rare"), BuildStats.CoinMult(data, "Byte"), BuildStats.AverageBuild(data)
	for _, path in Paths.List do
		data.Path = path.Id
		local rate = (BuildStats.CoinMult(data, "Byte") / pay) / (BuildStats.Seconds(data, "Rare") / seconds)
		assert(math.abs(rate - 1.2) < 0.01, path.Id)
		assert(BuildStats.AverageBuild(data) == prize) -- gifts and quests stay the same on every path
	end
	data.Path = ""
	assert(Extras.ChoosePath(data, "Fast", NOW).Ok and Extras.ChoosePath(data, "Fast", NOW).Reason == "AlreadyChosen")
	assert(Extras.ChoosePath(data, "Viral", NOW).Ok and Extras.ChoosePath(data, "Craft", NOW).Reason == "TooSoon" and data.Path == "Viral")
	assert(Extras.ChoosePath(data, "Craft", NOW + 86400).Ok)
	ship(data, 3)
	assert(data.TotalCounts.PathCraft == 1)
end

tests["Discoveries pay once, only from your own window, and a full view brings its mug"] = function()
	local rng = Random.new(2)
	local data = Profile.New()
	for _, bad in { "Vault", "", 5, {} } :: { any } do
		assert(Extras.Discover(data, bad, NOW, rng).Reason == "UnknownItem")
	end
	assert(Extras.Discover(data, "Rocket", NOW, rng).Reason == "NotReady" and Extras.Discover(data, "Whale", NOW, rng).Reason == "NotReady")
	data.Rebirths = 10
	local total = 0
	for _, view in Discoveries.Views do
		assert(Looks.Find(view.Mug), view.Id)
		for i, item in view.Items do
			local mine = data.VibeCoin
			local result = Extras.Discover(data, item.Id, NOW, rng)
			assert(result.Ok and data.VibeCoin > mine and (result.Mug ~= nil) == (i == #view.Items), item.Id)
			assert(Extras.Discover(data, item.Id, NOW, rng).Reason == "AlreadyClaimed")
			total += 1
		end
		assert(data.Looks[view.Mug])
	end
	assert(total == Discoveries.Total and data.TotalCounts.Discover == total)
	assert(Discoveries.ViewFor("Ocean").Id == "City" and Discoveries.ViewFor("MoonBase").Id == "MoonBase")
end

tests["Desk shop: buying, placing and putting away"] = function()
	local data = Profile.New()
	data.VibeCoin = 9_000
	assert(Extras.UseDeskItem(data, "PadGone").Reason == "UnknownItem" and Extras.UseDeskItem(data, {}).Reason == "UnknownItem")
	assert(Extras.UseDeskItem(data, "PadLava").Reason == "NotEnoughVibeCoin" and data.VibeCoin == 9_000)
	assert(Extras.UseDeskItem(data, "PadBlossom").Ok and data.VibeCoin == 6_000 and data.DeskPaint.Pad == "PadBlossom")
	assert(Extras.UseDeskItem(data, "PadClassic").Ok and data.DeskPaint.Pad == "PadClassic")
	assert(Extras.UseDeskItem(data, "PadBlossom").Ok and data.VibeCoin == 6_000)
	assert(Extras.UseDeskItem(data, "PcMidnight").Ok and data.VibeCoin == 1_000 and data.DeskSpots.PcMidnight)
	local function move(id: any, x: any, z: any, turn: any, away: any): any
		return Extras.MoveDeskItem(data, { Id = id, X = x, Z = z, Turn = turn, Away = away })
	end
	assert(move("PcMidnight", 0, 50, 11).Ok)
	local spot = data.DeskSpots.PcMidnight
	assert(math.abs(spot.X) >= 2.9 and spot.Z <= 1.25 and spot.Turn == 3)
	assert(move("PcGold", 3, 0, 0).Reason == "UnknownItem" and move("PadBlossom", 3, 0, 0).Reason == "UnknownItem")
	for _, bad in { 0 / 0, math.huge, "3", {} } :: { any } do
		assert(move("PcMidnight", bad, 0, 0).Reason == "BadSpot" and move("PcMidnight", 3, 0, bad).Reason == "BadSpot")
	end
	assert(move("PcMidnight", 3.4, 0.2, 1, true).Ok and not DeskItems.SpotOf(data.DeskSpots, DeskItems.Find("PcMidnight") :: any))
	assert(Extras.UseDeskItem(data, "PcMidnight").Ok and data.VibeCoin == 1_000 and data.DeskSpots.PcMidnight.X == 3.4)
	assert(move("Duck", 3, 0, 0, true).Ok and data.DeskSpots.Duck.Away)
	assert(Profile.Rebirth(data, 0, 0, {}) and data.DeskOwned.PcMidnight and data.DeskPaint.Pad == "PadBlossom")
	local seen = {}
	for _, item in DeskItems.List do
		assert(not seen[item.Id], item.Id)
		seen[item.Id] = true
		if item.Home then
			local x, z = DeskItems.Clamp(item, item.Home.X, item.Home.Z)
			assert(math.abs(x - item.Home.X) < 0.4 and math.abs(z - item.Home.Z) < 0.1, item.Id)
		end
	end
end

tests["App maker: only real choices, and the right features pay more"] = function()
	local rng = Random.new(5)
	for _ = 1, 50 do
		local design = AppDesign.Random(rng)
		design.Features = { "Music", "Map" }
		local clean = AppDesign.Clean(design)
		assert(clean and clean ~= design and same(clean, design))
	end
	local good = AppDesign.Random(rng)
	for key, bad in { Symbol = "Rude", Badge = 5, Shape = {}, Color = "", Theme = false, Features = { "Music", "Music" } } :: { [string]: any } do
		local broken = table.clone(good) :: any
		broken[key] = bad
		assert(not AppDesign.Clean(broken), key)
	end
	assert(not AppDesign.Clean(nil) and not AppDesign.Clean("x") and not AppDesign.Clean({}))
	for _, idea in Ideas.List do
		local wants = AppDesign.Wants(idea.Id)
		assert(wants[1] ~= wants[2] and wants[1] and wants[2])
		assert(AppDesign.Bonus(good, idea.Id) == 0 and AppDesign.Bonus(nil, idea.Id) == 0)
		good.Features = { wants[2].Id, wants[1].Id }
		assert(math.abs(AppDesign.Bonus(good, idea.Id) - 0.2) < 1e-6)
		good.Features = {}
	end
end

tests["Focus Mode is off at first and only takes on or off"] = function()
	local data = Profile.New()
	assert(not data.Focus and Extras.SetFocus(data, 1).Reason == "BadValue" and not data.Focus)
	assert(Extras.SetFocus(data, true).Ok and data.Focus and Extras.SetFocus(data, false).Ok and not data.Focus)
end

tests["Expert mode: a run grows with great games, ends with a bad one, and waiting never hurts it"] = function()
	local data = started()
	data.BuildsDone = Paths.BuildsNeeded
	assert(Extras.SetExpert(data, "yes").Reason == "BadValue" and not data.Expert and Extras.SetExpert(data, true).Ok and data.Expert)
	local function play(skill: number, expert: number?)
		Extras.AfterBuild(data, { CardId = "Starter01", Daily = false, Golden = false, Skill = skill, Expert = expert, Review = { Id = "R1", Stars = 3 } }, NOW, rng)
	end
	play(1, 3)
	play(0.7, 5)
	assert(data.ExpertRun == 8 and data.ExpertBest == 8 and data.TotalCounts.ExpertGreat == 2)
	play(0, nil) -- a build the player only waited for, or a normal game
	assert(data.ExpertRun == 8)
	play(0.5, 5)
	assert(data.ExpertRun == 0 and data.ExpertBest == 8 and data.TotalCounts.ExpertPoints == 8)
	assert(Ranks.At(8) == 1 and Ranks.At(5) == 0 and Ranks.Name(1) == "Intern I" and Ranks.Name(Ranks.Count) == "Legend III")
	for rank = 1, Ranks.Count do
		assert(Ranks.Needs(rank) > Ranks.Needs(rank - 1) and Ranks.At(Ranks.Needs(rank)) == rank and Ranks.At(Ranks.Needs(rank) - 1) == rank - 1, rank)
	end
	data.TotalCounts.ExpertPoints, data.ExpertRun = Ranks.Needs(4) - 1, 50
	local earned = data.CoinsEarned
	local up = Extras.AfterBuild(data, { CardId = "Starter01", Daily = false, Golden = false, Skill = 1, Expert = 5, Review = { Id = "R1", Stars = 3 } }, NOW, rng)
	assert(up.Rank == 4 and up.Coins > 0 and data.CoinsEarned >= earned + up.Coins and data.TotalCounts.ExpertPoints == Ranks.Needs(4) + 14)
	local level, hard = BugGame.Level(5), BugGame.Level(5, true)
	assert(hard.Window < level.Window and hard.Gap < level.Gap and hard.Crawl < level.Crawl)
	local game = BugGame.New(1, { { At = 1, Lane = 1, Friend = false, Crawl = 1 } }, true)
	assert(not BugGame.WasPlayed(game))
	BugGame.Tap(game, 1, 1)
	assert(BugGame.WasPlayed(game))
end

tests["Rare collections: only Rainbows count, and each pays its own mug once"] = function()
	local data = started()
	for _, item in Goals.Lists.Collection do
		for _, cardId in item.Cards :: { string } do
			assert(Catalog.GetCard(cardId), cardId)
			data.ShinyApps[cardId] = 5
			assert(Extras.ClaimGoal(data, item.Id, NOW, rng).Reason == "NotReady")
			data.RainbowApps[cardId] = 1
		end
		assert(Extras.ClaimGoal(data, item.Id, NOW, rng).Ok and data.Looks[item.Reward.LookId :: string])
		assert(Extras.ClaimGoal(data, item.Id, NOW, rng).Reason == "AlreadyClaimed")
		table.clear(data.RainbowApps)
	end
	for _, card in Cards do
		assert(not Extras.ClaimGoal(data, "TI_Rainbow", NOW, rng).Ok)
		data.RainbowApps[card.Id] = 1
	end
	assert(Extras.ClaimGoal(data, "TI_Rainbow", NOW, rng).Ok)
end

tests["Office stars: once a day per office, never your own, and the pay has a limit"] = function()
	local rng, now = Random.new(3), 1_700_000_000
	local me, owner = Profile.New(), Profile.New()
	Extras.Start(me, now)
	assert(Extras.GiveStar(me, me, 1, now, rng).Reason == "OwnOffice" and me.OfficeStars == 0)
	local result, theirs = Extras.GiveStar(me, owner, 1, now, rng)
	assert(result.Ok and result.Reward and theirs and owner.OfficeStars == 1 and me.OfficeStars == 0)
	assert(me.VibeCoin > Profile.New().VibeCoin and owner.VibeCoin > Profile.New().VibeCoin)
	assert(Extras.GiveStar(me, owner, 1, now, rng).Reason == "AlreadyStarred" and owner.OfficeStars == 1)
	assert(Extras.GiveStar(me, owner, 1, now + 86400, rng).Ok and owner.OfficeStars == 2) -- a new day
	local paidMe, paidOwner = 0, 0
	local busy, popular = Profile.New(), Profile.New()
	for i = 1, 20 do
		local given = Extras.GiveStar(busy, Profile.New(), i, now, rng)
		paidMe += if given.Reward then 1 else 0
		local _, got = Extras.GiveStar(Profile.New(), popular, 99, now, rng)
		paidOwner += if got then 1 else 0
	end
	assert(paidMe == 5 and paidOwner == 10 and popular.OfficeStars == 20)
	local office = Extras.Office(popular)
	assert(office.Stars == 20 and office.VibeCoin == nil and office.Passes == nil and Looks.Find(office.City))
end

tests["Versions: the chances are right, and a special app earns more"] = function()
	local rng, data = Random.new(6), Profile.New()
	local found = { Shiny = 0, Rainbow = 0 }
	for _ = 1, 100_000 do
		local version = Extras.RollVersion(data, Cards[1].Id, 1, rng)
		if version then
			found[version] += 1
		end
	end
	assert(math.abs(found.Shiny / 2000 - 1) < 0.15 and math.abs(found.Rainbow / 200 - 1) < 0.35)
	assert(data.ShinyApps[Cards[1].Id] == found.Shiny and data.RainbowApps[Cards[1].Id] == found.Rainbow)
	local plain, shiny = Profile.New(), Profile.New()
	plain.AppsShipped[Cards[1].Id] = true
	shiny.AppsShipped[Cards[1].Id] = true
	shiny.ShinyApps[Cards[1].Id] = 2
	assert(AppIncome.PerSecond(shiny) == 3 * AppIncome.PerSecond(plain))
end

tests["Album: a page pays when every app on it is there"] = function()
	local rng, data = Random.new(7), Profile.New()
	Extras.Start(data, 1_700_000_000)
	for _, card in Cards do
		if card.Tier == "Common" then
			assert(not Extras.ClaimGoal(data, "AL_Common", 1_700_000_000, rng).Ok)
			data.AppsShipped[card.Id] = true
			data.ShinyApps[card.Id] = 1
		end
	end
	for _, id in { "AL_Common", "AS_Common" } do
		assert(Extras.ClaimGoal(data, id, 1_700_000_000, rng).Ok and not Extras.ClaimGoal(data, id, 1_700_000_000, rng).Ok)
	end
end

tests["Trades: any spares for any spares, and nothing is made or lost"] = function()
	local common, best = Cards[1], Cards[1]
	for _, card in Cards do
		if Tiers[card.Tier].Order > Tiers[best.Tier].Order then
			best = card
		end
	end
	local x, y, z = "Shiny/" .. common.Id, "Shiny/" .. best.Id, "Rainbow/" .. common.Id
	local a, b, c = { UserId = -1, DisplayName = "A" } :: any, { UserId = -2, DisplayName = "B" } :: any, { UserId = -3, DisplayName = "C" } :: any
	local da, db, dc = Profile.New(), Profile.New(), Profile.New()
	da.ShinyApps = { [common.Id] = 2 }
	db.ShinyApps, db.RainbowApps = { [best.Id] = 2 }, { [common.Id] = 2 }
	Trades.AddPlayer(a, da)
	Trades.AddPlayer(b, db)
	Trades.AddPlayer(c, dc)
	local ok, problem = pcall(function()
		for _, bad in { {}, { y }, { x, x }, { x, x, x, x, x }, { "Gold/" .. common.Id }, { "Shiny/Nope" }, { "Shiny" }, { 5 }, { Shiny = 1 }, "x", 0 / 0 } :: { any } do
			assert(not Trades.Offer(a, -2, bad, { y }, 0).Ok)
			local badWant = if typeof(bad) == "table" and (next(bad) == nil or bad[1] == y) then { x } else bad -- wanting nothing is a gift
			assert(not Trades.Offer(a, -2, { x }, badWant, 0).Ok)
		end
		assert(not Trades.Offer(a, -1, { x }, { x }, 0).Ok and not Trades.Offer(a, {}, { x }, { y }, 0).Ok)
		local _, offer = Trades.Offer(a, -2, { x }, { y, z }, 0)
		assert(offer and Trades.Offer(a, -2, { x }, { y }, 1).Reason == "OfferOpen")
		assert(not Trades.Accept(c, offer.Id, 1).Ok and not Trades.Accept(a, offer.Id, 1).Ok) -- it isn't theirs
		assert(not Trades.Accept(b, offer.Id, Versions.TradeSeconds).Ok) -- too late
		db.RainbowApps[common.Id] = 1
		assert(not Trades.Accept(b, offer.Id, 1).Ok and da.ShinyApps[common.Id] == 2) -- no spare anymore, so nothing moves
		db.RainbowApps[common.Id] = 2
		local _, again = Trades.Offer(a, -2, { x }, { y, z }, 2)
		assert(again and Trades.Accept(b, again.Id, 3).Ok and not Trades.Accept(b, again.Id, 3).Ok)
		assert(same(da.ShinyApps, { [common.Id] = 1, [best.Id] = 1 }) and same(da.RainbowApps, { [common.Id] = 1 }))
		assert(same(db.ShinyApps, { [common.Id] = 1, [best.Id] = 1 }) and same(db.RainbowApps, { [common.Id] = 1 }))
		assert(not Trades.Offer(a, -2, { x }, { y }, 4).Ok) -- the last copy always stays
		assert(not Trades.Offer(a, -2, { x }, {}, 4).Ok) -- also for a gift
		da.ShinyApps[common.Id] = 3
		local _, gift = Trades.Offer(a, -2, { x }, {}, 5)
		assert(gift and Trades.Accept(b, gift.Id, 6).Ok and da.ShinyApps[common.Id] == 2 and db.ShinyApps[common.Id] == 2)
		assert(not Trades.Offer(a, -2, {}, { x }, 7).Ok) -- nobody can ask for something for nothing
	end)
	for _, player in { a, b, c } do
		Trades.RemovePlayer(player)
	end
	assert(ok, problem)
	assert(Versions.IsUnfair({ y }, { x }) and not Versions.IsUnfair({ x }, { y }) and not Versions.IsUnfair({ x }, { x }))
end

tests["Funnels: steps go in order, once, and never for old players"] = function()
	local function sent(data: any, seen: any): { [string]: string }
		local names: { [string]: string } = {}
		for _, step in Funnel.Advance(data, seen) do
			assert(Funnel.List[step.Funnel][step.Step].Name == step.Name)
			names[step.Funnel] = (names[step.Funnel] or "") .. step.Step
		end
		return names
	end
	local data = Profile.New()
	assert(same(sent(data, {}), { Onboarding = "1", Apps = "1", Minutes = "1" }) and same(sent(data, {}), {}))
	assert(same(sent(data, { Picked = true }), {})) -- not before "loaded"
	assert(same(sent(data, { Loaded = true, Picked = true }), { Onboarding = "23" }))
	data.TotalCounts.Upgrade = 1 -- before the first unlock, so it has to wait
	data.BuildsDone, data.PlaySeconds = 3, 130
	assert(same(sent(data, {}), { Onboarding = "4", Apps = "234", Minutes = "23" }))
	data.TotalCounts.Unlock = 1
	assert(same(sent(data, {}), { Onboarding = "56" }))
	assert(same(sent(Profile.FromSave(HttpService:JSONDecode(HttpService:JSONEncode(data))), {}), {})) -- remembered in the save
	local old = Profile.New()
	old.BuildsDone = 40
	assert(same(sent(old, { Loaded = true }), {}))
	local lists = 1 -- the shop
	for _, steps in Funnel.List do
		lists += 1
		assert(#steps <= 100)
	end
	assert(lists <= 10) -- Roblox's limit
end

tests["Funnels: where a player quit"] = function()
	local data = Profile.New()
	local keys = Enum.AnalyticsCustomFieldKeys
	local function fields(...: any): { string }
		local all = Funnel.QuitFields(...)
		return { all[keys.CustomField01.Name], all[keys.CustomField02.Name], all[keys.CustomField03.Name] }
	end
	assert(same(fields(nil, "", nil, 5), { "Loading", "Apps 0", "Minutes 0" }))
	data.BuildsDone = 4
	assert(same(fields(data, "", "Squash", 179), { "Game Squash", "Apps 2 to 4", "Minutes 1 to 2" }))
	assert(same(fields(data, "Shop", "Squash", 60 * 30), { "Window Shop", "Apps 2 to 4", "Minutes 30+" }))
	data.BuildsDone = 100
	assert(same(fields(data, "", nil, 0), { "Choosing", "Apps 100+", "Minutes 0" }))
end

return function()
	local passed, failed = 0, 0
	for name, test in tests do
		local ok, problem = pcall(test)
		if ok then
			passed += 1
		else
			failed += 1
			warn(`FAILED: {name}: {problem}`)
		end
	end
	print(`Tests: {passed} passed, {failed} failed`)
	return failed == 0
end
