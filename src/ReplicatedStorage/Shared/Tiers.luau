--!strict
-- Payout and build time per tier (all numbers are draft, from design/p1.md).
export type Tier = {
	Order: number, -- 1 = lowest tier, use for sorting
	MinPayout: number,
	MaxPayout: number,
	ZeroChance: number, -- chance (0-1) of paying nothing; only Common may be above 0
	BuildSeconds: number,
}

local function tier(order: number, minPayout: number, maxPayout: number, buildSeconds: number, zeroChance: number?): Tier
	return table.freeze({
		Order = order,
		MinPayout = minPayout,
		MaxPayout = maxPayout,
		ZeroChance = zeroChance or 0,
		BuildSeconds = buildSeconds,
	})
end

local Tiers: { [string]: Tier } = {
	Common = tier(1, 0, 500, 3, 0.1),
	Uncommon = tier(2, 500, 1_000, 5),
	Rare = tier(3, 1_000, 2_000, 8),
	Epic = tier(4, 2_000, 4_000, 12),
	Mythical = tier(5, 4_000, 8_000, 15),
	Legendary = tier(6, 8_000, 16_000, 20),
	Exotic = tier(7, 16_000, 32_000, 25),
	Astronomical = tier(8, 32_000, 64_000, 30),
	Celestial = tier(9, 64_000, 128_000, 40),
	Improbable = tier(10, 128_000, 256_000, 50),
	Transcendental = tier(11, 256_000, 512_000, 60),
}

return table.freeze(Tiers)
