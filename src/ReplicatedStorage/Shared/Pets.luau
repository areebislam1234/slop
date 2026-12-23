--!strict
-- AI pets. Models are in ReplicatedStorage.Pets, named by Id. One pet is equipped at a time.
-- Pets cost VibeCoin only: fixed prices, never random. Numbers are drafts.
export type Pet = {
	Id: string,
	Name: string,
	Perk: string, -- shown to the player; keep it true to the numbers below
	Cost: number,
	CoinBonus: number, -- 0.1 = builds pay 10% more
	TimeCut: number, -- 0.2 = builds take 20% less time
	IncomeMult: number, -- 2 = App Income is doubled
}

local List: { Pet } = {
	table.freeze({ Id = "Byte", Name = "Byte", Perk = "Builds pay +10%", Cost = 0, CoinBonus = 0.1, TimeCut = 0, IncomeMult = 1 }),
	table.freeze({ Id = "Zippy", Name = "Zippy", Perk = "Builds 20% faster", Cost = 4_000, CoinBonus = 0, TimeCut = 0.2, IncomeMult = 1 }),
	table.freeze({ Id = "Dozer", Name = "Dozer", Perk = "2x My Apps income", Cost = 8_000, CoinBonus = 0, TimeCut = 0, IncomeMult = 2 }),
	table.freeze({ Id = "Nova", Name = "Nova", Perk = "Builds pay +25%", Cost = 25_000, CoinBonus = 0.25, TimeCut = 0, IncomeMult = 1 }),
}

local byId: { [string]: Pet } = {}
for _, pet in List do
	byId[pet.Id] = pet
end

local Pets = { List = table.freeze(List), Starter = "Byte" }

function Pets.Find(petId: string): Pet?
	return byId[petId]
end

-- For ids that are already known to be real, such as EquippedPet.
function Pets.Get(petId: string): Pet
	return byId[petId] or byId[Pets.Starter]
end

return table.freeze(Pets)
