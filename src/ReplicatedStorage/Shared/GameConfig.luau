--!strict
-- Starting values for a new player.
return table.freeze({
	StartingVibeCoin = 0,
	StartingAppSlots = 1, -- how many builds can run at once
	OfferSize = 4, -- how many random prompts to choose from
	-- A new player's first builds always pay well: at least this share of the tier's MaxPayout.
	-- 500 + 250 + 250 is enough for the first Rare card (draft).
	WelcomeLuck = table.freeze({ 1, 0.5, 0.5 }),
	-- Every app the player has shipped earns this share of its tier's MaxPayout per second (draft):
	-- Common 1/s, Rare 4/s. Paid while in the game, always far less than building by hand.
	AppIncomeShare = 1 / 500,
	AppIncomeEverySeconds = 5,
	SkillBonusMax = 0.5, -- a perfect bug-squash game makes that build pay 50% more (draft)
	FirstRebirthCost = 10_000_000, -- draft; shown on the HUD, rebirth itself is Step 2
})
