--!strict
-- Checks the rules that could cost players their progress. Nothing runs by itself.
-- To run: start Play, switch to the server view, and enter in the command bar:
--   require(game.ServerScriptService.Tests)()
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Services = script.Parent.Services
local Profile = require(Services.Profile)
local SaveStore = require(Services.SaveStore)
local AppIncome = require(ReplicatedStorage.Shared.AppIncome)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)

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
