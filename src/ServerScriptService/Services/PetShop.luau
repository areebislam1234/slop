--!strict
-- Buying, earning and equipping pets. A new pet is also equipped. Pass pets arrive through Services.Passes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pets = require(ReplicatedStorage.Shared.Pets)
local PlayerData = require(script.Parent.PlayerData)

export type Result = {
	Ok: boolean,
	Reason: string?, -- set when Ok is false
}

local PetShop = {}

-- petId comes from the client, so it can be anything.
function PetShop.Buy(player: Player, petId: unknown): Result
	local data = PlayerData.Get(player)
	if not data then
		return { Ok = false, Reason = "NotReady" }
	end
	local pet = if typeof(petId) == "string" then Pets.Find(petId) else nil
	if not pet then
		return { Ok = false, Reason = "UnknownPet" }
	end
	if data.OwnedPets[pet.Id] then
		return { Ok = false, Reason = "AlreadyOwned" }
	end
	if pet.PassKey then
		return { Ok = false, Reason = "NotForSale" }
	end
	if pet.Earn and Pets.Progress(data, pet) < pet.Earn.Count then
		return { Ok = false, Reason = "KeepGoing" }
	end
	if not PlayerData.BuyPet(player, pet.Id, pet.Cost) then
		return { Ok = false, Reason = "NotEnoughVibeCoin" }
	end
	return { Ok = true }
end

function PetShop.Equip(player: Player, petId: unknown): Result
	local data = PlayerData.Get(player)
	if not data then
		return { Ok = false, Reason = "NotReady" }
	end
	if typeof(petId) ~= "string" or not data.OwnedPets[petId] then
		return { Ok = false, Reason = "NotOwned" }
	end
	PlayerData.EquipPet(player, petId)
	return { Ok = true }
end

return PetShop
