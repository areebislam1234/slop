--!strict
-- Admin abuse on the server: who may start a prank, telling the other servers, and the show every other Friday.
-- In Studio it stays on the test server.
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AdminAbuse = require(ReplicatedStorage.Shared.AdminAbuse)
local Events = require(ReplicatedStorage.Shared.Events)
local Extras = require(script.Parent.Extras)
local Party = require(script.Parent.Party)
local PlayerData = require(script.Parent.PlayerData)

local PrankStarted = ReplicatedStorage.Remotes.PrankStarted

export type Result = { Ok: boolean, Reason: string?, AllServers: boolean? }

local TOPIC = "AdminPrank"
local Pranks = {}
local rng = Random.new()
local ready: { [string]: number } = {} -- when each prank can start again on this server
local lastSlot: number? = nil -- the last prank of the show that this server did

-- Does it for everyone on this server. False if the same one is still going. by: the owner's display name, or "" for the show.
function Pranks.Run(id: unknown, by: string, now: number): boolean
	local prank = AdminAbuse.Find(id)
	if not prank or now < (ready[prank.Id] or 0) then
		return false
	end
	ready[prank.Id] = now + prank.Wait
	for _, player in Players:GetPlayers() do
		local reward = prank.Reward
		local given = if reward
			then PlayerData.Change(player, function(data)
				return Extras.Give(data, reward, rng)
			end)
			else nil
		PrankStarted:FireClient(player, prank.Id, by, given)
	end
	return true
end

function Pranks.Start(player: Player, id: unknown): Result
	if not Party.IsHost(player) then
		return { Ok = false, Reason = "NotHost" }
	end
	local prank = AdminAbuse.Find(id)
	if not prank then
		return { Ok = false, Reason = "UnknownPrank" }
	end
	if not Pranks.Run(prank.Id, player.DisplayName, workspace:GetServerTimeNow()) then
		return { Ok = false, Reason = "AlreadyOn" }
	end
	if RunService:IsStudio() then
		return { Ok = true, AllServers = false }
	end
	local sent = pcall(MessagingService.PublishAsync, MessagingService, TOPIC, { Id = prank.Id, By = player.DisplayName, From = game.JobId })
	return { Ok = true, AllServers = sent }
end

-- The show: all rush bonuses until it ends, and the next prank every few seconds. Every server has the same clock, so nothing is sent.
function Pranks.Tick(now: number)
	local on, left, slot = AdminAbuse.Show(now)
	if on then
		if Events.PartyEnd() < now + left - 1 then
			ReplicatedStorage:SetAttribute("PartyEndsAt", now + left)
		end
		if slot ~= lastSlot then
			Pranks.Run(AdminAbuse.Pranks[(slot - 1) % #AdminAbuse.Pranks + 1].Id, "", now)
		end
	end
	lastSlot = slot
end

function Pranks.Listen()
	task.spawn(function()
		while true do
			Pranks.Tick(workspace:GetServerTimeNow())
			task.wait(1)
		end
	end)
	while not RunService:IsStudio() do
		local subscribed = pcall(function()
			MessagingService:SubscribeAsync(TOPIC, function(message)
				local data = message.Data
				if typeof(data) == "table" and data.From ~= game.JobId and typeof(data.By) == "string" then
					Pranks.Run(data.Id, data.By, workspace:GetServerTimeNow())
				end
			end)
		end)
		if subscribed then
			return
		end
		task.wait(10)
	end
end

return Pranks
