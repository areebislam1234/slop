--!strict
-- Starts the server: sets up players and answers the client's remotes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Services = script.Parent.Services
local Builds = require(Services.Builds)
local Desks = require(Services.Desks)
local PlayerData = require(Services.PlayerData)
local RateLimiter = require(Services.RateLimiter)
local Unlocks = require(Services.Unlocks)

local Remotes = ReplicatedStorage.Remotes

local function addPlayer(player: Player)
	if PlayerData.Get(player) then
		return -- already added by the loop below
	end
	RateLimiter.AddPlayer(player)
	PlayerData.Load(player)
	Builds.AddPlayer(player)
	Desks.Assign(player)
end

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(function(player: Player)
	Builds.RemovePlayer(player)
	Desks.Release(player)
	PlayerData.Unload(player)
	RateLimiter.RemovePlayer(player)
end)
for _, player in Players:GetPlayers() do
	addPlayer(player)
end

Remotes.RequestBuild.OnServerInvoke = function(player: Player, cardId: unknown)
	if not RateLimiter.Allow(player, "RequestBuild") then
		return { Ok = false, Reason = "TooFast" }
	end
	return Builds.Request(player, cardId)
end

Remotes.UnlockCard.OnServerInvoke = function(player: Player, cardId: unknown)
	if not RateLimiter.Allow(player, "UnlockCard") then
		return { Ok = false, Reason = "TooFast" }
	end
	return Unlocks.Request(player, cardId)
end

-- Returns nil if the player isn't ready yet or is calling too fast.
Remotes.GetState.OnServerInvoke = function(player: Player)
	local data = PlayerData.Get(player)
	if not data or not RateLimiter.Allow(player, "GetState") then
		return nil
	end
	return { Data = data, ActiveBuilds = Builds.GetActive(player) }
end
