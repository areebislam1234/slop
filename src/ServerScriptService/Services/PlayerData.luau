--!strict
-- Owns every player's data. In memory only during Phase 1; Phase 2 adds saving here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Pets = require(ReplicatedStorage.Shared.Pets)
local DataChanged = ReplicatedStorage.Remotes.DataChanged

-- Key names match design/p2.md so Phase 2 can save this table as it is.
export type Data = {
	VibeCoin: number,
	Rebirths: number,
	Upgrades: {
		BuildSpeedLevel: number,
		CoinMultLevel: number,
		DeskTier: number,
	},
	UnlockedCards: { [string]: boolean }, -- cards the player bought; free cards are not listed
	AppSlots: number,
	RebirthTokens: number,
	TokenPerks: { [string]: number }, -- level of each perk in Shared.Rebirths
	BuildsDone: number, -- finished builds ever; never reset by a rebirth
	AppsShipped: { [string]: boolean }, -- cards finished at least once; each one earns App Income
	OwnedPets: { [string]: boolean },
	EquippedPet: string, -- one pet at a time
}

local PlayerData = {}
local dataByPlayer: { [Player]: Data } = {}

function PlayerData.Load(player: Player)
	dataByPlayer[player] = {
		VibeCoin = GameConfig.StartingVibeCoin,
		Rebirths = 0,
		Upgrades = {
			BuildSpeedLevel = 0,
			CoinMultLevel = 0,
			DeskTier = 1,
		},
		UnlockedCards = {},
		AppSlots = GameConfig.StartingAppSlots,
		RebirthTokens = 0,
		TokenPerks = { StartingCoin = 0, StartingSpeed = 0, ExtraSlot = 0 },
		BuildsDone = 0,
		AppsShipped = {},
		OwnedPets = { [Pets.Starter] = true },
		EquippedPet = Pets.Starter,
	}
end

function PlayerData.Unload(player: Player)
	dataByPlayer[player] = nil
end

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
	data.VibeCoin += amount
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

-- Takes the cost and starts the player over with a bigger coin multiplier. False if they can't afford it.
-- Pets, shipped apps and BuildsDone stay.
function PlayerData.Rebirth(player: Player, cost: number, startingVibeCoin: number, keptCards: { [string]: boolean }): boolean
	local data = dataByPlayer[player]
	if not data or data.VibeCoin < cost then
		return false
	end
	data.VibeCoin = startingVibeCoin
	for cardId in data.UnlockedCards do
		if not keptCards[cardId] then
			data.UnlockedCards[cardId] = nil
		end
	end
	data.Upgrades = { BuildSpeedLevel = 0, CoinMultLevel = 0, DeskTier = 1 }
	data.Rebirths += 1
	data.RebirthTokens += 1
	DataChanged:FireClient(player, data)
	return true
end

-- Takes the tokens and raises the perk by one level. False if the player can't afford it.
function PlayerData.BuyTokenPerk(player: Player, perkId: string, cost: number): boolean
	local data = dataByPlayer[player]
	if not data or data.RebirthTokens < cost then
		return false
	end
	data.RebirthTokens -= cost
	data.TokenPerks[perkId] += 1
	data.AppSlots = GameConfig.StartingAppSlots + data.TokenPerks.ExtraSlot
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

function PlayerData.EquipPet(player: Player, petId: string)
	local data = dataByPlayer[player]
	if data and data.OwnedPets[petId] then
		data.EquippedPet = petId
		DataChanged:FireClient(player, data)
	end
end

return PlayerData
