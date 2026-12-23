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

-- What the best version of this app multiplies its App Income by.
function Versions.IncomeMult(data: Owner, cardId: string): number
	for _, version in Versions.List do
		if Versions.Copies(data, version, cardId) > 0 then
			return version.IncomeMult
		end
	end
	return 1
end

-- A fair swap: two different apps of the same rarity and version, and both players keep a copy of what they give.
-- giveId and wantId can be anything.
function Versions.CanSwap(from: Owner, to: Owner, version: Version, giveId: unknown, wantId: unknown): boolean
	if typeof(giveId) ~= "string" or typeof(wantId) ~= "string" or giveId == wantId then
		return false
	end
	return tierOf[giveId] ~= nil
		and tierOf[giveId] == tierOf[wantId]
		and Versions.Copies(from, version, giveId) >= 2
		and Versions.Copies(to, version, wantId) >= 2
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
