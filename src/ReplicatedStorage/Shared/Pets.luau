--!strict
-- AI pets. Models are in ReplicatedStorage.Pets, named by Id. One pet is equipped at a time.
-- Three kinds, never random: bought with VibeCoin, earned for free by doing something (Earn), or a game pass (PassKey).
-- A pass pet is never stronger than a pet everyone can get by playing (Tests checks it). Numbers are drafts.
export type Pet = {
	Id: string,
	Name: string,
	Perk: string, -- shown to the player; keep it true to the numbers below
	Cost: number,
	CoinBonus: number, -- 0.1 = builds pay 10% more
	TimeCut: number, -- 0.2 = builds take 20% less time
	IncomeMult: number, -- 2 = App Income is doubled
	Earn: { Event: string, Count: number, Text: string }?, -- a number in the save or a TotalCounts event, as in Goals
	PassKey: string?, -- the pass in Shared.Products that brings this pet
}

local List: { Pet } = {
	table.freeze({ Id = "Byte", Name = "Byte", Perk = "Builds pay +10%", Cost = 0, CoinBonus = 0.1, TimeCut = 0, IncomeMult = 1 }),
	table.freeze({ Id = "Zippy", Name = "Zippy", Perk = "Builds 20% faster", Cost = 4_000, CoinBonus = 0, TimeCut = 0.2, IncomeMult = 1 }),
	table.freeze({ Id = "Dozer", Name = "Dozer", Perk = "2x My Apps income", Cost = 8_000, CoinBonus = 0, TimeCut = 0, IncomeMult = 2 }),
	table.freeze({ Id = "Nova", Name = "Nova", Perk = "Builds pay +25%", Cost = 25_000, CoinBonus = 0.25, TimeCut = 0, IncomeMult = 1 }),
	table.freeze({ Id = "Pebble", Name = "Pebble", Perk = "3x My Apps income", Cost = 250_000, CoinBonus = 0, TimeCut = 0, IncomeMult = 3 }),
	table.freeze({ Id = "Comet", Name = "Comet", Perk = "Builds 30% faster", Cost = 1_000_000, CoinBonus = 0, TimeCut = 0.3, IncomeMult = 1 }),
	table.freeze({ Id = "Mochi", Name = "Mochi", Perk = "Builds pay +50%", Cost = 4_000_000, CoinBonus = 0.5, TimeCut = 0, IncomeMult = 1 }),
	table.freeze({ Id = "Astro", Name = "Astro", Perk = "+60% pay, 25% faster", Cost = 25_000_000, CoinBonus = 0.6, TimeCut = 0.25, IncomeMult = 1 }),
	-- Earned
	table.freeze({ Id = "Buzz", Name = "Buzz", Perk = "Builds pay +20%", Cost = 0, CoinBonus = 0.2, TimeCut = 0, IncomeMult = 1, Earn = { Event = "BuildsDone", Count = 50, Text = "Ship apps" } }),
	table.freeze({ Id = "Bloop", Name = "Bloop", Perk = "Builds pay +35%", Cost = 0, CoinBonus = 0.35, TimeCut = 0, IncomeMult = 1, Earn = { Event = "StreakDay", Count = 7, Text = "Daily gifts" } }),
	table.freeze({ Id = "Boo", Name = "Boo", Perk = "Builds 25% faster", Cost = 0, CoinBonus = 0, TimeCut = 0.25, IncomeMult = 1, Earn = { Event = "PerfectBugs", Count = 50, Text = "Great games" } }),
	table.freeze({ Id = "Rosie", Name = "Rosie", Perk = "Builds pay +40%", Cost = 0, CoinBonus = 0.4, TimeCut = 0, IncomeMult = 1, Earn = { Event = "InvitesPaid", Count = 1, Text = "New friend" } }),
	table.freeze({ Id = "Frosty", Name = "Frosty", Perk = "4x My Apps income", Cost = 0, CoinBonus = 0, TimeCut = 0, IncomeMult = 4, Earn = { Event = "Rebirths", Count = 5, Text = "Rebirths" } }),
	-- Game passes
	table.freeze({ Id = "Flutter", Name = "Flutter", Perk = "Builds pay +50%", Cost = 0, CoinBonus = 0.5, TimeCut = 0, IncomeMult = 1, PassKey = "PetFlutter" }),
	table.freeze({ Id = "Rex", Name = "Rex", Perk = "Builds 30% faster", Cost = 0, CoinBonus = 0, TimeCut = 0.3, IncomeMult = 1, PassKey = "PetRex" }),
	table.freeze({ Id = "Starla", Name = "Starla", Perk = "+60% pay, 25% faster", Cost = 0, CoinBonus = 0.6, TimeCut = 0.25, IncomeMult = 1, PassKey = "PetStarla" }),
}

local byId: { [string]: Pet } = {}
local freeCount = 0
for _, pet in List do
	byId[pet.Id] = pet
	freeCount += if pet.PassKey then 0 else 1
end

local Pets = { List = table.freeze(List), Starter = "Byte", FreeCount = freeCount }

function Pets.Find(petId: string): Pet?
	return byId[petId]
end

-- How far the player is with a pet that is earned.
function Pets.Progress(data: any, pet: Pet): number
	local event = (pet.Earn :: any).Event
	return data[event] or data.TotalCounts[event] or 0
end

-- For ids that are already known to be real, such as EquippedPet.
function Pets.Get(petId: string): Pet
	return byId[petId] or byId[Pets.Starter]
end

return table.freeze(Pets)
