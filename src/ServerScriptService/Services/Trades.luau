--!strict
-- Swapping spare Shiny and Rainbow apps with players on this server. Open offers are not saved.
-- An offer can't be changed after it is sent, and everything is checked again when it is accepted.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Versions = require(ReplicatedStorage.Shared.Versions)

export type Offer = { Id: number, From: Player, To: Player, Version: string, Give: string, Want: string, EndsAt: number }
export type Result = { Ok: boolean, Reason: string? }

local Trades = {}
local here: { [Player]: Versions.Owner } = {} -- the players' real data tables
local offers: { [Player]: Offer } = {} -- one open offer per sender
local nextId = 0

local function no(reason: string): Result
	return { Ok = false, Reason = reason }
end

function Trades.AddPlayer(player: Player, data: Versions.Owner)
	here[player] = data
end

function Trades.RemovePlayer(player: Player)
	here[player] = nil
	offers[player] = nil
	for from, offer in offers do
		if offer.To == player then
			offers[from] = nil
		end
	end
end

-- Everything after player comes from the client, so it can be anything.
function Trades.Offer(player: Player, userId: unknown, versionId: unknown, giveId: unknown, wantId: unknown, now: number): (Result, Offer?)
	local to: Player? = nil
	for other in here do
		if other.UserId == userId and other ~= player then
			to = other
		end
	end
	local version = Versions.Get(versionId)
	if not here[player] or not to then
		return no("NotHere")
	elseif offers[player] and offers[player].EndsAt > now then
		return no("OfferOpen")
	elseif not version or not Versions.CanSwap(here[player], here[to], version, giveId, wantId) then
		return no("NotFair")
	end
	nextId += 1
	local offer: Offer = {
		Id = nextId,
		From = player,
		To = to,
		Version = version.Id,
		Give = giveId :: string,
		Want = wantId :: string,
		EndsAt = now + Versions.TradeSeconds,
	}
	offers[player] = offer
	return { Ok = true }, offer
end

function Trades.Accept(player: Player, offerId: unknown, now: number): (Result, Offer?)
	for from, offer in offers do
		if offer.Id == offerId and offer.To == player and offer.EndsAt > now then
			offers[from] = nil
			local version = Versions.Get(offer.Version) :: Versions.Version
			if not Versions.CanSwap(here[from], here[player], version, offer.Give, offer.Want) then
				return no("NotFair") -- one of them has no spare anymore
			end
			local theirs, mine = (here[from] :: any)[version.Key], (here[player] :: any)[version.Key]
			theirs[offer.Give] -= 1
			mine[offer.Give] = (mine[offer.Give] or 0) + 1
			mine[offer.Want] -= 1
			theirs[offer.Want] = (theirs[offer.Want] or 0) + 1
			return { Ok = true }, offer
		end
	end
	return no("OfferGone")
end

function Trades.StateFor(player: Player, now: number): any
	local people, incoming = {}, {}
	for other, data in here do
		if other ~= player then
			table.insert(people, { UserId = other.UserId, Name = other.DisplayName, ShinyApps = data.ShinyApps, RainbowApps = data.RainbowApps })
		end
	end
	for from, offer in offers do
		if offer.To == player and offer.EndsAt > now then
			table.insert(incoming, { Id = offer.Id, Name = from.DisplayName, Version = offer.Version, Give = offer.Give, Want = offer.Want, EndsAt = offer.EndsAt })
		end
	end
	local mine = offers[player]
	return { People = people, Incoming = incoming, OpenUntil = if mine and mine.EndsAt > now then mine.EndsAt else 0 }
end

return Trades
