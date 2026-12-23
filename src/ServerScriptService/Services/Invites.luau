--!strict
-- Friend invites: who invited a new player (Roblox tells the server), and the rewards for both.
-- The friend's server writes their id on the inviter's list, so an inviter who is away gets paid later.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Invite = require(ReplicatedStorage.Shared.Invite)
local Extras = require(script.Parent.Extras)
local PlayerData = require(script.Parent.PlayerData)
local InviteNews = ReplicatedStorage.Remotes.InviteNews

type Data = PlayerData.Data

local LOOK_EVERY_SECONDS = 120
local JOIN_DATA_SECONDS = 5 -- Roblox can be a little late with who sent the invite

local Invites = {}
local rng = Random.new()
local store: any = nil
pcall(function()
	store = DataStoreService:GetDataStore(if RunService:IsStudio() then "Invites_Studio" else "Invites")
end)
local busy: { [Player]: boolean } = {}
local nextLook: { [Player]: number } = {}

-- Rules, without players or stores

-- Only for someone who has never built anything. Nil if the invite doesn't count.
function Invites.Accept(data: Data, inviterId: unknown, ownId: number): Extras.Given?
	if typeof(inviterId) ~= "number" or inviterId <= 0 or inviterId == ownId or data.InvitedBy ~= 0 or data.BuildsDone > 0 then
		return nil
	end
	data.InvitedBy = inviterId
	return Extras.Give(data, Invite.Welcome, rng)
end

function Invites.IsDue(data: Data): boolean
	return data.InvitedBy ~= 0 and not data.InviteDone and data.BuildsDone >= Invite.BuildsNeeded
end

function Invites.PayFriend(data: Data): Extras.Given?
	if not Invites.IsDue(data) then
		return nil
	end
	data.InviteDone = true
	return Extras.Give(data, Invite.Reward, rng)
end

-- friends: how many are on the inviter's list. Pays for the ones that weren't paid yet.
function Invites.PayInviter(data: Data, friends: number): Extras.Given?
	local total = math.min(friends, Invite.MaxFriends)
	local before = data.InvitesPaid
	if total <= before then
		return nil
	end
	data.InvitesPaid = total
	return Extras.Give(data, {
		Builds = (Invite.Reward.Builds or 0) * (total - before),
		BoostBuilds = (Invite.Reward.BoostBuilds or 0) * (total - before),
		LookId = if before < Invite.LookFriends and total >= Invite.LookFriends then Invite.LookId else nil,
	}, rng)
end

-- Puts a friend on the inviter's list, once. False if Roblox can't save it now. from: so Tests can use a fake store.
function Invites.Record(from: any, inviterId: number, friendId: number): boolean
	return (pcall(from.UpdateAsync, from, "Friends_" .. inviterId, function(old: { number }?)
		local list = old or {}
		if table.find(list, friendId) or #list >= Invite.MaxFriends then
			return nil -- changes nothing
		end
		table.insert(list, friendId)
		return list, { inviterId }
	end))
end

-- Players

local function lookAtList(player: Player)
	local data = PlayerData.Get(player)
	if not store or not data or data.InvitesPaid >= Invite.MaxFriends then
		return
	end
	local ok, list = pcall(store.GetAsync, store, "Friends_" .. player.UserId)
	local given = if ok and list then PlayerData.Change(player, Invites.PayInviter, #list) else nil
	if given then
		InviteNews:FireClient(player, "Inviter", given)
	end
end

function Invites.AddPlayer(player: Player)
	for _ = 1, 2 do
		local ok, joinData = pcall(player.GetJoinData, player)
		local given = if ok
			then PlayerData.Change(player, Invites.Accept, joinData.ReferredByPlayerId, player.UserId)
			else nil
		if given then
			InviteNews:FireClient(player, "Welcome", given)
			return
		end
		task.wait(JOIN_DATA_SECONDS)
	end
end

-- Main calls this every few seconds.
function Invites.Check(player: Player)
	local data = PlayerData.Get(player)
	if not store or not data or busy[player] then
		return
	end
	busy[player] = true
	if os.clock() >= (nextLook[player] or 0) then
		nextLook[player] = os.clock() + LOOK_EVERY_SECONDS
		lookAtList(player)
	end
	-- First the inviter's list, then the friend's own reward. If saving fails, it tries again next time.
	if Invites.IsDue(data) and Invites.Record(store, data.InvitedBy, player.UserId) then
		local given = PlayerData.Change(player, Invites.PayFriend)
		if given then
			InviteNews:FireClient(player, "Friend", given)
		end
		local inviter = Players:GetPlayerByUserId(data.InvitedBy)
		if inviter then
			nextLook[inviter] = 0
		end
	end
	busy[player] = nil
	if not player.Parent then
		nextLook[player] = nil
	end
end

function Invites.RemovePlayer(player: Player)
	nextLook[player] = nil
end

return Invites
