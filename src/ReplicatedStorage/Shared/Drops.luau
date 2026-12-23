--!strict
-- Lucky drops: every finished build rolls once, for free. A drop is a new app, or VibeCoin if the player has them all.
-- Free play only: nothing bought with Robux ever adds a roll or changes these chances. All numbers are drafts.
export type Chance = { Tier: string, Chance: number }

local Drops = {}

-- The rest is "no drop this time".
Drops.Chances = {
	{ Tier = "Transcendental", Chance = 0.000000001 },
	{ Tier = "Improbable", Chance = 0.00000001 },
	{ Tier = "Celestial", Chance = 0.0000001 },
	{ Tier = "Astronomical", Chance = 0.000001 },
	{ Tier = "Exotic", Chance = 0.00001 },
	{ Tier = "Legendary", Chance = 0.0001 },
	{ Tier = "Mythical", Chance = 0.001 },
	{ Tier = "Epic", Chance = 0.01 },
	{ Tier = "Rare", Chance = 0.09 },
	{ Tier = "Uncommon", Chance = 0.2 },
} :: { Chance }

-- After this many rolls without that tier or better, the next roll is one. Best tier first.
Drops.Pity = {
	{ Tier = "Legendary", Key = "PityLegendary", Rolls = 15_000 },
	{ Tier = "Mythical", Key = "PityMythical", Rolls = 1_500 },
	{ Tier = "Epic", Key = "PityEpic", Rolls = 150 },
}

Drops.SpareShare = 0.25 -- of the tier's MinPayout, when every app of that tier is already unlocked

return table.freeze(Drops)
