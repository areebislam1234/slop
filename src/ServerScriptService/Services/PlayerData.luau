--!strict
-- Owns every player's data: loads it when they join, saves it every minute, when they leave, and when the server closes.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Streak = require(ReplicatedStorage.Shared.Streak)
local Extras = require(script.Parent.Extras)
local Leaders = require(script.Parent.Leaders)
local Passes = require(script.Parent.Passes)
local Profile = require(script.Parent.Profile)
local SaveStore = require(script.Parent.SaveStore)
local DataChanged = ReplicatedStorage.Remotes.DataChanged

export type Data = Profile.Data

local PlayerData = {}
local dataByPlayer: { [Player]: Data } = {}
local lockByPlayer: { [Player]: string } = {}
local closing = 0 -- last saves still being written

local SAVE_EVERY_SECONDS = 60
local RETRY_SECONDS = 1
local CLOSE_SECONDS = 25 -- Roblox gives a closing server 30
local KICK_TEXT = {
	Busy = "Your progress is still being saved from your last game. Please rejoin in a minute!",
	Failed = "We couldn't load your progress. It's safe! Please rejoin in a minute.",
	LockLost = "Your game was opened somewhere else, so this one closed. Your progress is safe!",
}

-- Studio gets its own saves, so testing never touches real players. Nil when Studio isn't allowed to save.
local function openStore(): any
	if not RunService:IsStudio() then
		return DataStoreService:GetDataStore("PlayerData")
	end
	local ok, store = pcall(function()
		local studioStore = DataStoreService:GetDataStore("PlayerData_Studio")
		studioStore:GetAsync("Probe")
		return studioStore
	end)
	if ok then
		return store
	end
	warn("Saving is off in this playtest. To test it: Game Settings > Security > Enable Studio Access to API Services.")
	return nil
end
local store = openStore()

-- Waits for the save. False if the player can't play now (they get kicked with the reason) or already left.
function PlayerData.Load(player: Player): boolean
	if not store then
		local data = Profile.New()
		Passes.Refresh(player, data)
		Extras.Start(data, os.time())
		dataByPlayer[player] = data
		return true
	end
	local lockId, saved, problem = SaveStore.Open(store, player.UserId, RETRY_SECONDS)
	if not lockId then
		player:Kick(KICK_TEXT[problem :: string])
		return false
	end
	local data = Profile.FromSave(saved)
	Passes.Refresh(player, data)
	local long = data.Premium or data.Passes.Offline
	Profile.AddOffline(data, os.time(), if long then GameConfig.OfflineCapPremiumSeconds else GameConfig.OfflineCapSeconds)
	Extras.Start(data, os.time())
	if not player.Parent then
		closing += 1
		SaveStore.Save(store, player.UserId, lockId, data, true, RETRY_SECONDS)
		closing -= 1
		return false
	end
	dataByPlayer[player] = data
	lockByPlayer[player] = lockId

	task.spawn(function()
		while true do
			task.wait(SAVE_EVERY_SECONDS)
			if dataByPlayer[player] ~= data then
				return -- they left
			end
			data.LastSeenTime = os.time()
			Leaders.Post(player.UserId, data)
			local result = SaveStore.Save(store, player.UserId, lockId, data, false, RETRY_SECONDS)
			if result == "LockLost" and dataByPlayer[player] == data then
				player:Kick(KICK_TEXT.LockLost)
				return
			end
		end
	end)
	return true
end

-- Saves right now. True once it is safely stored. Used before Roblox is told that a purchase was delivered.
function PlayerData.SaveNow(player: Player): boolean
	local data, lockId = dataByPlayer[player], lockByPlayer[player]
	if not data then
		return false
	end
	if not store then
		return true -- a Studio playtest without saving
	end
	return SaveStore.Save(store, player.UserId, lockId, data, false, RETRY_SECONDS) == "Saved"
end

-- Runs one rule on the player's data and tells the client. The rule returns nil if nothing changed.
function PlayerData.Change<T...>(player: Player, rule: (Data, T...) -> any, ...: T...): any
	local data = dataByPlayer[player]
	local result = if data then rule(data, ...) else nil
	if result ~= nil then
		DataChanged:FireClient(player, data)
	end
	return result
end

-- Saves for the last time. Safe to call twice.
function PlayerData.Unload(player: Player)
	local data, lockId = dataByPlayer[player], lockByPlayer[player]
	dataByPlayer[player] = nil
	lockByPlayer[player] = nil
	if data and lockId then
		data.LastSeenTime = os.time()
		closing += 1
		SaveStore.Save(store, player.UserId, lockId, data, true, RETRY_SECONDS)
		closing -= 1
	end
end

-- Saves everyone at once and waits for it.
game:BindToClose(function()
	for player in table.clone(dataByPlayer) do
		task.spawn(PlayerData.Unload, player)
	end
	local start = os.clock()
	while closing > 0 and os.clock() - start < CLOSE_SECONDS do
		task.wait()
	end
end)

-- Nil before the player has loaded and after they leave.
function PlayerData.Get(player: Player): Data?
	return dataByPlayer[player]
end

-- Counts one finished build and returns the new total. AddVibeCoin runs right after and tells the client.
function PlayerData.CountBuild(player: Player, cardId: string): number
	local data = dataByPlayer[player]
	if not data then
		return 0
	end
	data.BuildsDone += 1
	data.AppsShipped[cardId] = true
	return data.BuildsDone
end

function PlayerData.AddVibeCoin(player: Player, amount: number)
	assert(amount >= 0 and amount % 1 == 0, "VibeCoin amount must be a whole number, 0 or more")
	local data = dataByPlayer[player]
	if not data then
		return
	end
	Profile.Earn(data, amount)
	DataChanged:FireClient(player, data)
end

-- Takes the cost and unlocks the card in one step. False if the player can't afford it.
function PlayerData.BuyCard(player: Player, cardId: string, cost: number): boolean
	local data = dataByPlayer[player]
	if not data or data.VibeCoin < cost then
		return false
	end
	data.VibeCoin -= cost
	data.UnlockedCards[cardId] = true
	DataChanged:FireClient(player, data)
	return true
end

-- Takes the cost, then adds and equips the pet. False if the player can't afford it.
function PlayerData.BuyPet(player: Player, petId: string, cost: number): boolean
	local data = dataByPlayer[player]
	if not data or data.VibeCoin < cost then
		return false
	end
	data.VibeCoin -= cost
	data.OwnedPets[petId] = true
	data.EquippedPet = petId
	DataChanged:FireClient(player, data)
	return true
end

function PlayerData.Rebirth(player: Player, cost: number, startingVibeCoin: number, keptCards: { [string]: boolean }): boolean
	local data = dataByPlayer[player]
	if not data or not Profile.Rebirth(data, cost, startingVibeCoin, keptCards) then
		return false
	end
	DataChanged:FireClient(player, data)
	return true
end

function PlayerData.BuyTokenPerk(player: Player, perkId: string, cost: number): boolean
	local data = dataByPlayer[player]
	if not data or not Profile.BuyTokenPerk(data, perkId, cost) then
		return false
	end
	DataChanged:FireClient(player, data)
	return true
end

-- Takes the cost and raises the upgrade by one level. False if the player can't afford it.
function PlayerData.BuyUpgrade(player: Player, key: string, cost: number): boolean
	local data = dataByPlayer[player]
	if not data or data.VibeCoin < cost then
		return false
	end
	data.VibeCoin -= cost;
	(data.Upgrades :: any)[key] += 1
	DataChanged:FireClient(player, data)
	return true
end

function PlayerData.PaySwarm(player: Player, cost: number): boolean
	local data = dataByPlayer[player]
	if not data or not Profile.PaySwarm(data, cost) then
		return false
	end
	DataChanged:FireClient(player, data)
	return true
end

-- The swarm's build is done, so its cost won't be paid back anymore. AddVibeCoin runs right after and tells the client.
function PlayerData.FinishSwarm(player: Player, cost: number)
	local data = dataByPlayer[player]
	if data then
		data.SwarmPending -= cost
	end
end

-- Returns how many coins were claimed; 0 if none were waiting.
function PlayerData.ClaimOffline(player: Player): number
	local data = dataByPlayer[player]
	local coins = if data then Profile.ClaimOffline(data) else 0
	if coins > 0 then
		DataChanged:FireClient(player, data)
	end
	return coins
end

function PlayerData.ClaimStreak(player: Player): Streak.Reward?
	local data = dataByPlayer[player]
	local reward = if data then Profile.ClaimStreak(data, os.time()) else nil
	if reward then
		DataChanged:FireClient(player, data)
	end
	return reward
end

function PlayerData.EquipPet(player: Player, petId: string)
	local data = dataByPlayer[player]
	if data and data.OwnedPets[petId] then
		data.EquippedPet = petId
		DataChanged:FireClient(player, data)
	end
end

return PlayerData
