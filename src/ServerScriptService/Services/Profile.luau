--!strict
-- The shape of a player's data, and the rules that touch many keys at once. No players or remotes here, so Tests can run it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Pets = require(ReplicatedStorage.Shared.Pets)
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
	AppsShipped: { [string]: boolean }, -- cards finished at least once; each one earns App Income
	OwnedPets: { [string]: boolean },
	EquippedPet: string, -- one pet at a time
	SwarmPending: number, -- paid for agent swarms that are still building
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
		OwnedPets = { [Pets.Starter] = true },
		EquippedPet = Pets.Starter,
		SwarmPending = 0,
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

-- Takes the cost and starts the player over with a bigger coin multiplier. False if they can't afford it.
-- Pets, shipped apps, tokens, perks and BuildsDone stay.
function Profile.Rebirth(data: Data, cost: number, startingVibeCoin: number, keptCards: { [string]: boolean }): boolean
	if data.VibeCoin < cost then
		return false
	end
	data.VibeCoin = startingVibeCoin
	for cardId in data.UnlockedCards do
		if not keptCards[cardId] then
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
