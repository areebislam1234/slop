--!strict
-- Rebirth prices, rewards and Rebirth Token perks. The server charges with these; the HUD shows them. All drafts.
local Cards = require(script.Parent.Cards)

export type Perk = {
	Id: string,
	Name: string,
	Text: string, -- shown to the player; keep it true to the numbers below
	Cost: number, -- Rebirth Tokens per level
	MaxLevel: number,
}
export type Skin = { Name: string, Color: Color3 }

local FIRST_COST = 150_000
local COST_GROWTH = 2 -- 150K, 300K, 600K...
local FAST_REBIRTHS = 16 -- after this many, coins stop growing as fast as doubling prices, so the price
local LATE_GROWTH = 1.1 -- grows slower too. Without that, one rebirth took a whole week of play.
local START_COIN_PER_LEVEL = 50_000 -- about the first 6 minutes of a new run
local TIME_CUT_PER_LEVEL = 0.05

-- One gemstone monitor per rebirth, then they repeat. You can only get them by rebirthing.
local MONITOR_SKINS: { Skin } = {
	{ Name = "Topaz", Color = Color3.fromHex("ffb52e") },
	{ Name = "Ruby", Color = Color3.fromHex("e0344b") },
	{ Name = "Emerald", Color = Color3.fromHex("27b36a") },
	{ Name = "Sapphire", Color = Color3.fromHex("2f7bff") },
	{ Name = "Amethyst", Color = Color3.fromHex("9b4dff") },
	{ Name = "Diamond", Color = Color3.fromHex("a8e6ff") },
	{ Name = "Rose Quartz", Color = Color3.fromHex("ff8fc4") },
	{ Name = "Peridot", Color = Color3.fromHex("a8e02f") },
	{ Name = "Garnet", Color = Color3.fromHex("a3183a") },
	{ Name = "Turquoise", Color = Color3.fromHex("1fd6c4") },
	{ Name = "Fire Opal", Color = Color3.fromHex("ff6a2b") },
	{ Name = "Moonstone", Color = Color3.fromHex("dfe4ff") },
	{ Name = "Citrine", Color = Color3.fromHex("ffe14a") },
	{ Name = "Tanzanite", Color = Color3.fromHex("5a4dff") },
	{ Name = "Jade", Color = Color3.fromHex("0f9d6b") },
	{ Name = "Pink Diamond", Color = Color3.fromHex("ff4fa8") },
	{ Name = "Obsidian", Color = Color3.fromHex("4a4368") },
	{ Name = "Stardust", Color = Color3.fromHex("fff0a8") },
}

local Rebirths = {}

Rebirths.KeptUnlocks = 2 -- the cheapest unlocks stay after a rebirth
Rebirths.Kept = {} :: { [string]: boolean } -- and these are they
do
	local paid = {}
	for _, card in Cards do
		if card.UnlockCost > 0 then
			table.insert(paid, card)
		end
	end
	table.sort(paid, function(a, b)
		return a.UnlockCost < b.UnlockCost
	end)
	for i = 1, math.min(Rebirths.KeptUnlocks, #paid) do
		Rebirths.Kept[paid[i].Id] = true
	end
end
Rebirths.Perks = {
	{ Id = "StartingCoin", Name = "HEAD START", Text = "+50,000 coins per rebirth", Cost = 1, MaxLevel = 5 },
	{ Id = "StartingSpeed", Name = "FAST FINGERS", Text = "Builds 5% faster", Cost = 1, MaxLevel = 5 },
	{ Id = "ExtraSlot", Name = "EXTRA SLOT", Text = "+1 app at a time", Cost = 3, MaxLevel = 2 },
} :: { Perk }

-- Would a rebirth take this app away? Only then a Keep Ticket can be used on it. cardId can be anything.
function Rebirths.CanKeep(data: { UnlockedCards: { [string]: boolean }, KeptCards: { [string]: boolean } }, cardId: unknown): boolean
	return typeof(cardId) == "string" and data.UnlockedCards[cardId] == true and not data.KeptCards[cardId] and not Rebirths.Kept[cardId]
end

function Rebirths.Cost(rebirths: number): number
	local cost = FIRST_COST * COST_GROWTH ^ math.min(rebirths, FAST_REBIRTHS) * LATE_GROWTH ^ math.max(0, rebirths - FAST_REBIRTHS)
	local step = 10 ^ (math.floor(math.log10(cost)) - 2)
	return math.round(cost / step) * step -- three digits, so it is easy to read
end

-- Every rebirth adds +1: x1, x2, x3... Used for builds and App Income.
function Rebirths.CoinMult(rebirths: number): number
	return 1 + rebirths
end

function Rebirths.StartingVibeCoin(perks: { [string]: number }): number
	return perks.StartingCoin * START_COIN_PER_LEVEL
end

function Rebirths.TimeCut(perks: { [string]: number }): number
	return perks.StartingSpeed * TIME_CUT_PER_LEVEL
end

-- For 1 rebirth or more.
function Rebirths.MonitorSkin(rebirths: number): Skin
	return MONITOR_SKINS[(rebirths - 1) % #MONITOR_SKINS + 1]
end

return table.freeze(Rebirths)
