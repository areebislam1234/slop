--!strict
-- The live party: an owner of the game presses a button, and every server gets all the rush bonuses for a few minutes.
-- In Studio it stays on the test server.
local MemoryStoreService = game:GetService("MemoryStoreService")
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Events = require(ReplicatedStorage.Shared.Events)

export type Result = { Ok: boolean, Reason: string?, AllServers: boolean? }

local TOPIC = "LiveParty"
-- Roblox user ids that may start a party. The game's creator always may.
local HOSTS: { number } = {
	2442447630, -- Areeb
}

local Party = {}

function Party.IsHost(player: Player): boolean
	return (game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId) or table.find(HOSTS, player.UserId) ~= nil
end

-- The end another server sent, made safe: never longer than one party from now. 0 if there is no party.
function Party.EndFrom(endsAt: unknown, now: number): number
	if typeof(endsAt) ~= "number" or not (endsAt > now) then
		return 0
	end
	return math.min(endsAt, now + Events.PartySeconds)
end

local function join(endsAt: unknown)
	local safe = Party.EndFrom(endsAt, workspace:GetServerTimeNow())
	if safe > Events.PartyEnd() then
		ReplicatedStorage:SetAttribute("PartyEndsAt", safe)
	end
end

function Party.Start(player: Player): Result
	if not Party.IsHost(player) then
		return { Ok = false, Reason = "NotHost" }
	end
	local now = workspace:GetServerTimeNow()
	if Events.PartyEnd() > now then
		return { Ok = false, Reason = "AlreadyOn" }
	end
	local endsAt = now + Events.PartySeconds
	join(endsAt)
	if RunService:IsStudio() then
		return { Ok = true, AllServers = false }
	end
	-- The message is for servers that run now; the memory is for servers that start during the party.
	task.spawn(pcall, function()
		MemoryStoreService:GetHashMap(TOPIC):SetAsync("EndsAt", endsAt, Events.PartySeconds)
	end)
	local sent = pcall(MessagingService.PublishAsync, MessagingService, TOPIC, endsAt)
	return { Ok = true, AllServers = sent }
end

-- The server party: bought by a player, for everyone on their server. The time is in the buyer's save, so it is never lost.
-- One runs at a time; the next buyer's starts when it is over.
local buyer: Player? = nil
local lastUpdate = 0

-- Uses up the buyer's time and starts the next party. Called every few seconds, and right after a purchase.
function Party.Update(players: { Player }, getData: (Player) -> { PartySeconds: number }?, now: number)
	local data = if buyer and table.find(players, buyer) then getData(buyer) else nil
	if data then
		data.PartySeconds = math.max(0, data.PartySeconds - (now - lastUpdate))
	end
	lastUpdate = now
	if not data or data.PartySeconds <= 0 then
		buyer, data = nil, nil
		for _, player in players do
			local theirs = getData(player)
			if theirs and theirs.PartySeconds > 0 then
				buyer, data = player, theirs
				break
			end
		end
	end
	ReplicatedStorage:SetAttribute("ServerPartyBy", if buyer then buyer.DisplayName else "")
	ReplicatedStorage:SetAttribute("ServerPartyEndsAt", if data then now + data.PartySeconds else 0)
end

function Party.Listen()
	if RunService:IsStudio() then
		return
	end
	local subscribed = false
	repeat
		subscribed = pcall(function()
			MessagingService:SubscribeAsync(TOPIC, function(message)
				join(message.Data)
			end)
		end)
		if not subscribed then
			task.wait(10)
		end
	until subscribed
	pcall(function()
		join(MemoryStoreService:GetHashMap(TOPIC):GetAsync("EndsAt"))
	end)
end

return Party
