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
	SkillBonusMax = 0.5, -- a perfect bug-squash game makes that build pay 50% more (draft)
})
