--!strict
-- Sells upgrades for VibeCoin, one level at a time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Upgrades = require(ReplicatedStorage.Shared.Upgrades)
local Desks = require(script.Parent.Desks)
local PlayerData = require(script.Parent.PlayerData)

export type Result = {
	Ok: boolean,
	Reason: string?, -- set when Ok is false
}

local UpgradeShop = {}

-- upgradeId comes from the client, so it can be anything.
function UpgradeShop.Buy(player: Player, upgradeId: unknown): Result
	local data = PlayerData.Get(player)
	if not data then
		return { Ok = false, Reason = "NotReady" }
	end
	for _, upgrade in Upgrades.List do
		if upgrade.Id == upgradeId then
			local level = (data.Upgrades :: any)[upgrade.Key]
			if level >= upgrade.MaxLevel then
				return { Ok = false, Reason = "MaxLevel" }
			end
			if not PlayerData.BuyUpgrade(player, upgrade.Key, Upgrades.Cost(upgrade.Id, level)) then
				return { Ok = false, Reason = "NotEnoughVibeCoin" }
			end
			Desks.ShowTier(player, data.Upgrades.DeskTier, data.DeskPaint.Desk)
			return { Ok = true }
		end
	end
	return { Ok = false, Reason = "UnknownUpgrade" }
end

return UpgradeShop
