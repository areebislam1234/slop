--!strict
-- Starts the server: sets up players and answers the client's remotes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Services = script.Parent.Services
local Builds = require(Services.Builds)
local Desks = require(Services.Desks)
local Offers = require(Services.Offers)
local PetShop = require(Services.PetShop)
local PlayerData = require(Services.PlayerData)
local RateLimiter = require(Services.RateLimiter)
local RebirthShop = require(Services.RebirthShop)
local Unlocks = require(Services.Unlocks)
local UpgradeShop = require(Services.UpgradeShop)
local AppIncome = require(ReplicatedStorage.Shared.AppIncome)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)

local Remotes = ReplicatedStorage.Remotes

local joined: { [Player]: boolean } = {}

local function addPlayer(player: Player)
	if joined[player] then
		return -- already added by the loop below
	end
	joined[player] = true
	RateLimiter.AddPlayer(player)
	Desks.Assign(player)

	-- Roblox only copies StarterGui when a character spawns, and Players.CharacterAutoLoads is off.
	local playerGui = player:WaitForChild("PlayerGui")
	for _, gui in StarterGui:GetChildren() do
		if not playerGui:FindFirstChild(gui.Name) then
			gui:Clone().Parent = playerGui
		end
	end

	-- Last, because it can take a while. Until then GetState returns nil and every request is refused.
	if PlayerData.Load(player) then
		local data = PlayerData.Get(player) :: PlayerData.Data
		Builds.AddPlayer(player)
		Desks.ShowRebirths(player, data.Rebirths)
		Desks.ShowTier(player, data.Upgrades.DeskTier)
		Offers.Deal(player)
	end
end

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(function(player: Player)
	Builds.RemovePlayer(player)
	Desks.Release(player)
	Offers.RemovePlayer(player)
	RateLimiter.RemovePlayer(player)
	joined[player] = nil
	PlayerData.Unload(player) -- waits for the last save
end)
for _, player in Players:GetPlayers() do
	task.spawn(addPlayer, player)
end

-- App Income: shipped apps keep earning while the player is in the game, even if they are AFK.
task.spawn(function()
	while true do
		task.wait(GameConfig.AppIncomeEverySeconds)
		for _, player in Players:GetPlayers() do
			local data = PlayerData.Get(player)
			local earned = if data
				then math.floor(AppIncome.PerSecond(data) * GameConfig.AppIncomeEverySeconds)
				else 0
			if earned > 0 then
				PlayerData.AddVibeCoin(player, earned)
			end
		end
	end
end)

Remotes.RequestBuild.OnServerInvoke = function(player: Player, cardId: unknown, swarm: unknown)
	if not RateLimiter.Allow(player, "RequestBuild") then
		return { Ok = false, Reason = "TooFast" }
	end
	return Builds.Request(player, cardId, swarm)
end

Remotes.BuildTap.OnServerEvent:Connect(function(player: Player, buildId: unknown, tapTime: unknown)
	if RateLimiter.Allow(player, "BuildTap") then
		Builds.Tap(player, buildId, tapTime)
	end
end)

Remotes.UnlockCard.OnServerInvoke = function(player: Player, cardId: unknown)
	if not RateLimiter.Allow(player, "UnlockCard") then
		return { Ok = false, Reason = "TooFast" }
	end
	return Unlocks.Request(player, cardId)
end

Remotes.BuyPet.OnServerInvoke = function(player: Player, petId: unknown)
	if not RateLimiter.Allow(player, "BuyPet") then
		return { Ok = false, Reason = "TooFast" }
	end
	return PetShop.Buy(player, petId)
end

Remotes.EquipPet.OnServerInvoke = function(player: Player, petId: unknown)
	if not RateLimiter.Allow(player, "EquipPet") then
		return { Ok = false, Reason = "TooFast" }
	end
	return PetShop.Equip(player, petId)
end

Remotes.RequestRebirth.OnServerInvoke = function(player: Player)
	if not RateLimiter.Allow(player, "RequestRebirth") then
		return { Ok = false, Reason = "TooFast" }
	end
	return RebirthShop.Rebirth(player)
end

Remotes.SpendRebirthToken.OnServerInvoke = function(player: Player, perkId: unknown)
	if not RateLimiter.Allow(player, "SpendRebirthToken") then
		return { Ok = false, Reason = "TooFast" }
	end
	return RebirthShop.BuyPerk(player, perkId)
end

Remotes.BuyUpgrade.OnServerInvoke = function(player: Player, upgradeId: unknown)
	if not RateLimiter.Allow(player, "BuyUpgrade") then
		return { Ok = false, Reason = "TooFast" }
	end
	return UpgradeShop.Buy(player, upgradeId)
end

Remotes.ClaimOffline.OnServerInvoke = function(player: Player)
	if not RateLimiter.Allow(player, "ClaimOffline") then
		return { Ok = false, Reason = "TooFast" }
	end
	local coins = PlayerData.ClaimOffline(player)
	if coins == 0 then
		return { Ok = false, Reason = "NothingToClaim" }
	end
	return { Ok = true, Amount = coins }
end

Remotes.ClaimDailyStreak.OnServerInvoke = function(player: Player)
	if not RateLimiter.Allow(player, "ClaimDailyStreak") then
		return { Ok = false, Reason = "TooFast" }
	end
	if not PlayerData.Get(player) then
		return { Ok = false, Reason = "NotReady" }
	end
	local reward = PlayerData.ClaimStreak(player)
	if not reward then
		return { Ok = false, Reason = "AlreadyClaimed" }
	end
	if reward.CardId then
		Offers.Deal(player) -- the new card can show up right away
	end
	return { Ok = true, Reward = reward }
end

-- Returns nil if the player isn't ready yet or is calling too fast.
Remotes.GetState.OnServerInvoke = function(player: Player)
	local data = PlayerData.Get(player)
	if not data or not RateLimiter.Allow(player, "GetState") then
		return nil
	end
	return { Data = data, ActiveBuilds = Builds.GetActive(player), Offer = Offers.Get(player) }
end
