--!strict
-- The three VibeCoin upgrades: prices and effects. The server charges with these; the HUD shows them. All drafts.
-- A rebirth resets them.
export type Levels = { BuildSpeedLevel: number, CoinMultLevel: number, DeskTier: number }
export type Upgrade = {
	Id: string, -- what the client sends
	Key: string, -- the level's key in Data.Upgrades
	Name: string,
	MaxLevel: number,
}

local TIME_CUT_PER_LEVEL = 0.03
local COIN_BONUS_PER_LEVEL = 0.1
local DESK_INCOME = { 1, 1.5, 2 } -- My Apps multiplier per desk tier
local DESK_NAMES = { "WOOD DESK", "MARBLE DESK", "GALAXY DESK" }
local DESK_COSTS = { 25_000, 500_000 } -- to reach tier 2, then 3

local Upgrades = {}

Upgrades.List = {
	{ Id = "BuildSpeed", Key = "BuildSpeedLevel", Name = "BUILD SPEED", MaxLevel = 10 },
	{ Id = "CoinMult", Key = "CoinMultLevel", Name = "BUILD COINS", MaxLevel = 10 },
	{ Id = "DeskTier", Key = "DeskTier", Name = "DESK", MaxLevel = #DESK_INCOME },
} :: { Upgrade }

-- Price of the level after `level`.
function Upgrades.Cost(id: string, level: number): number
	if id == "DeskTier" then
		return DESK_COSTS[level]
	end
	return (if id == "BuildSpeed" then 1_000 else 1_500) * 2 ^ level
end

function Upgrades.TimeCut(levels: Levels): number
	return levels.BuildSpeedLevel * TIME_CUT_PER_LEVEL
end

function Upgrades.CoinBonus(levels: Levels): number
	return levels.CoinMultLevel * COIN_BONUS_PER_LEVEL
end

function Upgrades.IncomeMult(levels: Levels): number
	return DESK_INCOME[levels.DeskTier]
end

function Upgrades.DeskName(tier: number): string
	return DESK_NAMES[tier]
end

-- What a level does, short enough for "now > next".
function Upgrades.Effect(id: string, level: number): string
	if id == "BuildSpeed" then
		return string.format("-%d%%", level * TIME_CUT_PER_LEVEL * 100 + 0.5)
	elseif id == "CoinMult" then
		return string.format("+%d%%", level * COIN_BONUS_PER_LEVEL * 100 + 0.5)
	end
	return "x" .. DESK_INCOME[level]
end

return table.freeze(Upgrades)
