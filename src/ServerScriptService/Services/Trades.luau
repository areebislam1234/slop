--!strict
-- Swapping spare Shiny and Rainbow apps with players on this server. Open offers are not saved.
-- Any spares for any spares, or for nothing: a gift. Nobody can ask for something without giving. An offer can't be changed after it is sent, and everything is checked again when it is accepted.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Versions = require(ReplicatedStorage.Shared.Versions)

export type Offer = { Id: number, From: Player, To: Player, Give: { string }, Want: { string }, EndsAt: number }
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

-- want can be empty: then it is a gift. It can be anything, like in CanGive.
local function canGet(from: Versions.Owner, want: unknown): boolean
	return (typeof(want) == "table" and next(want) == nil) or Versions.CanGive(from, want)
end

-- Everything after player comes from the client, so it can be anything.
function Trades.Offer(player: Player, userId: unknown, give: unknown, want: unknown, now: number): (Result, Offer?)
	local to: Player? = nil
	for other in here do
		if other.UserId == userId and other ~= player then
			to = other
		end
	end
	if not here[player] or not to then
		return no("NotHere")
	elseif offers[player] and offers[player].EndsAt > now then
		return no("OfferOpen")
	elseif not Versions.CanGive(here[player], give) or not canGet(here[to], want) then
		return no("NoSpare")
	end
	nextId += 1
	local offer: Offer = {
		Id = nextId,
		From = player,
		To = to,
		Give = table.move(give :: any, 1, #(give :: any), 1, {}), -- only the checked part
		Want = table.move(want :: any, 1, #(want :: any), 1, {}),
		EndsAt = now + Versions.TradeSeconds,
	}
	offers[player] = offer
	return { Ok = true }, offer
end

local function move(items: { string }, from: any, to: any)
	for _, item in items do
		local version, cardId = Versions.Read(item)
		local key = (version :: Versions.Version).Key
		from[key][cardId] -= 1
		to[key][cardId] = (to[key][cardId] or 0) + 1
	end
end

function Trades.Accept(player: Player, offerId: unknown, now: number): (Result, Offer?)
	for from, offer in offers do
		if offer.Id == offerId and offer.To == player and offer.EndsAt > now then
			offers[from] = nil
			if not Versions.CanGive(here[from], offer.Give) or not canGet(here[player], offer.Want) then
				return no("NoSpare") -- one of them has no spare anymore
			end
			move(offer.Give, here[from], here[player])
			move(offer.Want, here[player], here[from])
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
			table.insert(incoming, { Id = offer.Id, Name = from.DisplayName, Give = offer.Give, Want = offer.Want, EndsAt = offer.EndsAt })
		end
	end
	local mine = offers[player]
	return { People = people, Incoming = incoming, OpenUntil = if mine and mine.EndsAt > now then mine.EndsAt else 0 }
end

return Trades
