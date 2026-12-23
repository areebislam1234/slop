--!strict
-- Starting values for a new player.
return table.freeze({
	StartingVibeCoin = 0,
	StartingAppSlots = 1, -- how many builds can run at once
	OfferSize = 4, -- how many random prompts to choose from
	-- A new player's first builds always pay well: at least this share of the tier's MaxPayout.
	-- The very first one pays for the first Uncommon card (draft).
	WelcomeLuck = table.freeze({ 1, 0.5, 0.5 }),
	-- Every app the player has shipped earns this share of its tier's MaxPayout per second (draft):
	-- Common 1/s, Rare 4/s. Paid while in the game, always far less than building by hand.
	AppIncomeShare = 1 / 500,
	AppIncomeEverySeconds = 5,
	-- While the player is away, their apps earn this share of App Income, for a limited time (draft).
	-- At the full rate, one night away would pay for a whole rebirth.
	OfflineShare = 0.25,
	OfflineCapSeconds = 4 * 60 * 60,
	OfflineCapPremiumSeconds = 8 * 60 * 60, -- for players with Roblox Premium
	OfflineMinSeconds = 5 * 60, -- shorter breaks don't count
	BoostMult = 2, -- what a boosted build pays (from the daily streak)
	SkillBonusMax = 0.5, -- a perfect bug-squash game makes that build pay 50% more (draft)
})
