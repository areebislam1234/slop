--!strict
-- The startups on this server: who is in which, invites, and Combo Builds. Only a player's startup name is saved, by Main.
-- It never touches coins or remotes: Builds pays, and Main tells the players (OnChange).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Startup = require(ReplicatedStorage.Shared.Startup)

export type Team = { Host: Player, Members: { Player }, Name: string }
export type Result = { Ok: boolean, Reason: string? }
-- The parts of a build that matter here.
export type TeamBuild = { StartTime: number, Combo: boolean, [string]: any }

local Startups = {}
-- Called with every player whose screen may have to change. Main sets it.
Startups.OnChange = function(_players: { Player }) end

local here: { Player } = {}
local teamOf: { [Player]: Team } = {}
local invites: { [Player]: { [Player]: number } } = {} -- [invited][host] = when it runs out
local lastBuild: { [Player]: TeamBuild } = {}
local ownName: { [Player]: string } = {} -- typed by the player and passed by the filter
local renameAt: { [Player]: number } = {} -- when they may pick another name

local function no(reason: string): Result
	return { Ok = false, Reason = reason }
end

-- Changes in one team also change what everyone else sees in the list of players.
local function changed()
	Startups.OnChange(table.clone(here))
end

local function find(userId: unknown): Player?
	for _, player in here do
		if player.UserId == userId then
			return player
		end
	end
	return nil
end

-- The name of a player's own office, also while they are in someone else's team.
function Startups.OwnName(player: Player): string
	return ownName[player] or player.DisplayName .. "'s Startup"
end

local function newTeam(host: Player): Team
	local team: Team = {
		Host = host,
		Members = { host },
		Name = Startups.OwnName(host),
	}
	teamOf[host] = team
	return team
end

-- The host leaving ends the startup: everyone else is back in their own office. Nobody loses anything.
-- Everyone here always has a startup, so whoever leaves gets a new one.
local function leave(player: Player)
	local team = teamOf[player]
	if team.Host == player then
		for _, member in team.Members do
			newTeam(member)
		end
		for _, list in invites do
			list[player] = nil
		end
	else
		table.remove(team.Members, table.find(team.Members, player))
		newTeam(player)
	end
end

function Startups.AddPlayer(player: Player)
	table.insert(here, player)
	invites[player] = {}
	newTeam(player)
	changed()
end

function Startups.IsHere(player: Player): boolean
	return table.find(here, player) ~= nil
end

function Startups.RemovePlayer(player: Player)
	local index = table.find(here, player)
	if not index then
		return
	end
	table.remove(here, index)
	leave(player)
	teamOf[player] = nil
	invites[player] = nil
	lastBuild[player] = nil
	ownName[player] = nil
	renameAt[player] = nil
	for _, list in invites do
		list[player] = nil
	end
	changed()
end

function Startups.Teammates(player: Player): number
	return #teamOf[player].Members - 1
end

-- userId comes from the client, so it can be anything.
function Startups.Invite(player: Player, userId: unknown, now: number): Result
	local target = find(userId)
	if not target or target == player then
		return no("NotHere")
	end
	local team = teamOf[player]
	if team.Host ~= player then
		return no("NotHost")
	elseif #team.Members >= Startup.MaxMembers then
		return no("Full")
	elseif #teamOf[target].Members > 1 then
		return no("InAStartup")
	elseif (invites[target][player] or 0) > now then
		return no("AlreadyInvited")
	end
	invites[target][player] = now + Startup.InviteSeconds
	changed()
	return { Ok = true }
end

function Startups.Join(player: Player, hostId: unknown, now: number): Result
	local host = find(hostId)
	local team = if host then teamOf[host] else nil
	if not host or not team or team.Host ~= host or (invites[player][host] or 0) <= now then
		return no("NoInvite")
	elseif #team.Members >= Startup.MaxMembers then
		return no("Full")
	elseif #teamOf[player].Members > 1 then
		return no("InAStartup")
	end
	leave(player) -- an empty startup of their own
	invites[player] = {}
	table.insert(team.Members, player)
	teamOf[player] = team
	changed()
	return { Ok = true }
end

function Startups.Leave(player: Player): Result
	if #teamOf[player].Members == 1 then
		return no("NoTeammates")
	end
	leave(player)
	changed()
	return { Ok = true }
end

-- text: what the player typed, so it can be anything.
-- filter: Roblox's text filter. It can yield, and returns nil when it is down: then the name isn't used.
function Startups.Rename(player: Player, text: unknown, now: number, filter: (string, number) -> string?): Result & { Name: string? }
	local name = Startup.CleanName(text)
	if teamOf[player].Host ~= player then
		return no("NotHost")
	elseif not name then
		return no("BadName")
	elseif (renameAt[player] or 0) > now then
		return no("TooSoon")
	end
	renameAt[player] = now + Startup.RetrySeconds
	local filtered = filter(name, player.UserId)
	if not filtered then
		return no("TryLater")
	elseif filtered ~= name then
		return no("NotAllowed") -- the filter put # over something
	elseif not teamOf[player] or teamOf[player].Host ~= player then
		return no("NotHost") -- left while the filter was thinking
	end
	renameAt[player] = now + Startup.RenameSeconds
	ownName[player] = name
	teamOf[player].Name = name
	changed()
	return { Ok = true, Name = name }
end

-- Remembers a new build. If a teammate started one in the last few seconds and it isn't in a combo yet, both
-- become one. Returns that teammate and their build, which may already be done: then Builds pays the rest.
function Startups.StartBuild(player: Player, build: TeamBuild): (Player?, TeamBuild?)
	lastBuild[player] = build
	for _, mate in teamOf[player].Members do
		local other = lastBuild[mate]
		if mate ~= player and other and not other.Combo and build.StartTime - other.StartTime <= Startup.ComboSeconds then
			build.Combo, other.Combo = true, true
			return mate, other
		end
	end
	return nil, nil
end

function Startups.Members(player: Player): { Player }
	return table.clone(teamOf[player].Members)
end

-- What the player's screen needs to know. describe adds the pet and the running build of a member.
function Startups.StateFor(player: Player, now: number, describe: (Player) -> { [string]: any }): any
	local team = teamOf[player]
	local members = {}
	for _, member in team.Members do
		local entry = describe(member)
		entry.UserId, entry.Name = member.UserId, member.DisplayName
		local last = lastBuild[member]
		entry.ComboUntil = if last and not last.Combo then last.StartTime + Startup.ComboSeconds else 0
		table.insert(members, entry)
	end
	local waiting = {}
	for host, endsAt in invites[player] or {} do
		local theirs = teamOf[host]
		if endsAt > now then
			table.insert(waiting, { HostId = host.UserId, Name = host.DisplayName, StartupName = theirs.Name, EndsAt = endsAt })
		end
	end
	local others = {}
	for _, other in here do
		if other ~= player and not table.find(team.Members, other) then
			table.insert(others, {
				UserId = other.UserId,
				Name = other.DisplayName,
				Busy = #teamOf[other].Members > 1,
				InvitedUntil = invites[other][player] or 0,
			})
		end
	end
	return {
		HostId = team.Host.UserId,
		StartupName = team.Name,
		Members = members,
		Invites = waiting,
		Others = others,
	}
end

return Startups
