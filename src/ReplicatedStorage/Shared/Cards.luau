--!strict
-- The cards players can build.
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
	{ Id = "Starter01", Name = "Toaster Ping", Description = "Sends a tiny triumphant chime and a cartoon toast bounce whenever your snack break starts. Definitely cannot actually cook bread, even if you tap harder.", Tier = "Common", UnlockCost = 0 },
	{ Id = "Starter02", Name = "Sock Matcher", Description = "Snaps a pretend photo of lonely socks and suggests heroic reasons why the missing twin vanished. Awards bonus points for glittery stripes.", Tier = "Common", UnlockCost = 0 },
	{ Id = "Starter03", Name = "Puddle Radar", Description = "Draws cheerful blue blobs on a silly neighborhood map to mark the splashiest puddles after rain. Comes with a dramatic tiny umbrella alert.", Tier = "Common", UnlockCost = 0 },
	{ Id = "Starter04", Name = "Homework Timer Buddy", Description = "Turns countdown minutes into a sleepy hamster running on a golden wheel. When time is up, it throws imaginary confetti and demands a stretch break.", Tier = "Common", UnlockCost = 0 },
	{ Id = "Starter05", Name = "Cloud Animal Spotter", Description = "Uses overly confident guesswork to turn puffy sky shapes into dragons, giant llamas, or flying potatoes. Saves your best sky creatures in a glossy sticker book.", Tier = "Rare", UnlockCost = 1_000 },
	{ Id = "Starter06", Name = "Fort Blueprint Studio", Description = "Calculates how many couch cushions, blankets, and hallway chairs you need for an unbeatable living-room castle. Even flags weak pillow towers before bedtime.", Tier = "Rare", UnlockCost = 2_500 },
}

return Cards
