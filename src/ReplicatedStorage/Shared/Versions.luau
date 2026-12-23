--!strict
-- Special versions of apps: any finished build can come out Shiny or Rainbow, for free. They earn more forever.
-- Spares can be swapped with other players. Never sold, and nothing for sale changes these chances. All numbers are drafts.
local Tiers = require(script.Parent.Tiers)
local Cards = require(script.Parent.Cards)

export type Version = { Id: string, Key: string, Icon: string, Chance: number, IncomeMult: number }
export type Owner = { ShinyApps: { [string]: number }, RainbowApps: { [string]: number } }

local tierOf: { [string]: string } = {}
for _, card in Cards do
	tierOf[card.Id] = card.Tier
end

local Versions = {
	TradeSeconds = 60, -- how long an offer stays open
	TradeItems = 4, -- the most apps on each side
	FuseCount = 3, -- spare Shiny copies of one app that make its Rainbow
	UnfairAt = 1.5, -- warn when a player gives this many times more than they get
}

-- Best first. Key: where the data keeps how many copies the player has of each app.
Versions.List = {
	{ Id = "Rainbow", Key = "RainbowApps", Icon = "🌈", Chance = 1 / 500, IncomeMult = 10 },
	{ Id = "Shiny", Key = "ShinyApps", Icon = "✨", Chance = 1 / 50, IncomeMult = 3 },
} :: { Version }

function Versions.Get(id: unknown): Version?
	for _, version in Versions.List do
		if version.Id == id then
			return version
		end
	end
	return nil
end

function Versions.Copies(data: Owner, version: Version, cardId: string): number
	return (data :: any)[version.Key][cardId] or 0
end

-- How many copies the player could miss: the last one always stays.
function Versions.Spares(data: Owner, version: Version, cardId: string): number
	return math.max(0, Versions.Copies(data, version, cardId) - 1)
end

-- Enough spare Shiny copies for a Rainbow? cardId can be anything.
function Versions.CanFuse(data: Owner, cardId: unknown): boolean
	return typeof(cardId) == "string" and tierOf[cardId] ~= nil and Versions.Spares(data, Versions.Get("Shiny") :: Version, cardId) >= Versions.FuseCount
end

-- What the best version of this app multiplies its App Income by.
function Versions.IncomeMult(data: Owner, cardId: string): number
	for _, version in Versions.List do
		if Versions.Copies(data, version, cardId) > 0 then
			return version.IncomeMult
		end
	end
	return 1
end

-- In trades an app is written as one text, for example "Shiny/Starter01".
function Versions.Item(version: Version, cardId: string): string
	return version.Id .. "/" .. cardId
end

-- Nil for anything that isn't a real app. item can be anything.
function Versions.Read(item: unknown): (Version?, string?)
	if typeof(item) ~= "string" or #item > 60 then
		return nil, nil
	end
	local parts = item:split("/")
	local version = Versions.Get(parts[1])
	if #parts ~= 2 or not version or not tierOf[parts[2] ] then
		return nil, nil
	end
	return version, parts[2]
end

-- One side of a trade: 1 to 4 different apps, all of them spares, so a copy always stays. list can be anything.
function Versions.CanGive(data: Owner, list: unknown): boolean
	if typeof(list) ~= "table" or #list < 1 or #list > Versions.TradeItems then
		return false
	end
	local seen = {}
	for i = 1, #list do
		local version, cardId = Versions.Read(list[i])
		if not version or not cardId or seen[list[i] ] or Versions.Copies(data, version, cardId) < 2 then
			return false
		end
		seen[list[i] ] = true
	end
	return true
end

-- How much these apps are worth, by what they earn. Only for the warning about unfair trades.
function Versions.Worth(list: { string }): number
	local worth = 0
	for _, item in list do
		local version, cardId = Versions.Read(item)
		if version and cardId then
			worth += Tiers[tierOf[cardId] ].MaxPayout * version.IncomeMult
		end
	end
	return worth
end

function Versions.IsUnfair(give: { string }, get: { string }): boolean
	return Versions.Worth(give) > Versions.Worth(get) * Versions.UnfairAt
end

-- Every rarity that has apps, from Common up, with how many.
function Versions.Pages(): { { Tier: string, Cards: { string } } }
	local pages, byTier = {}, {}
	for _, card in Cards do
		if not byTier[card.Tier] then
			byTier[card.Tier] = { Tier = card.Tier, Cards = {} }
			table.insert(pages, byTier[card.Tier])
		end
		table.insert(byTier[card.Tier].Cards, card.Id)
	end
	table.sort(pages, function(a, b)
		return Tiers[a.Tier].Order < Tiers[b.Tier].Order
	end)
	return pages
end

return table.freeze(Versions)
