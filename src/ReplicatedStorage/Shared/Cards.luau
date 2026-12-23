--!strict
-- PLACEHOLDER CONTENT: Name and Description get replaced by the starter content brief.
-- Never rename an Id: Phase 2 saves it in UnlockedCards.
export type Card = {
	Id: string,
	Name: string,
	Description: string,
	Tier: string, -- a key in Shared.Tiers
	UnlockCost: number, -- VibeCoin to unlock once (draft); 0 = free from the start
}

-- Listed in the order the card picker should show them.
local Cards: { Card } = {
	{ Id = "Starter01", Name = "Placeholder App 1", Description = "Placeholder description 1.", Tier = "Common", UnlockCost = 0 },
	{ Id = "Starter02", Name = "Placeholder App 2", Description = "Placeholder description 2.", Tier = "Common", UnlockCost = 0 },
	{ Id = "Starter03", Name = "Placeholder App 3", Description = "Placeholder description 3.", Tier = "Common", UnlockCost = 0 },
	{ Id = "Starter04", Name = "Placeholder App 4", Description = "Placeholder description 4.", Tier = "Common", UnlockCost = 0 },
	{ Id = "Starter05", Name = "Placeholder App 5", Description = "Placeholder description 5.", Tier = "Rare", UnlockCost = 1_000 },
	{ Id = "Starter06", Name = "Placeholder App 6", Description = "Placeholder description 6.", Tier = "Rare", UnlockCost = 2_500 },
}

return Cards
