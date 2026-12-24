--!strict
-- Game passes and Roblox Plus: asks Roblox what the player owns and gives the contents. Never random.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Shared.Products)
local Profile = require(script.Parent.Profile)

local Passes = {}

-- Contents of a pass the player owns. Cards, looks and pets are kept forever; boost time is given once.
function Passes.Give(data: Profile.Data, pass: Products.Pass)
	data.Passes[pass.Key] = true
	for _, cardId in pass.Cards or {} do
		data.UnlockedCards[cardId] = true
		data.KeptCards[cardId] = true
	end
	if pass.LookId then
		data.Looks[pass.LookId] = true
	end
	if pass.PetId then
		data.OwnedPets[pass.PetId] = true
	end
	if not data.PassGifts[pass.Key] then
		data.PassGifts[pass.Key] = true
		data.BoostSeconds += pass.BoostSeconds or 0
	end
end

-- Roblox Plus, or the older Roblox Premium: both get the same perks.
function Passes.IsMember(player: Player): boolean
	return player.HasRobloxSubscription or player.MembershipType == Enum.MembershipType.Premium
end

-- Waits for Roblox. If Roblox can't answer, the last known answer stays.
function Passes.Refresh(player: Player, data: Profile.Data)
	data.Premium = Passes.IsMember(player)
	for _, pass in Products.Passes do
		if pass.Id == 0 then
			data.Passes[pass.Key] = nil
			continue
		end
		local ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.Id)
		if ok and owned then
			Passes.Give(data, pass)
		elseif ok then
			data.Passes[pass.Key] = nil
		end
	end
end

return Passes
