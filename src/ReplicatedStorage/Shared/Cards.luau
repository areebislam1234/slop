--!strict
-- The cards players can build.
-- Never rename an Id: Phase 2 saves it in UnlockedCards.
export type Card = {
	Id: string,
	Name: string,
	Prompt: string, -- what the player picks on the computer screen
	Description: string,
	Tier: string, -- a key in Shared.Tiers
	UnlockCost: number, -- VibeCoin to unlock once (draft); 0 = free from the start
}

-- Listed in the order the card picker should show them.
local Cards: { Card } = {
	{ Id = "Starter01", Name = "Toaster Ping", Prompt = "Make an app that cheers for my toast", Description = "Sends a tiny triumphant chime and a cartoon toast bounce whenever your snack break starts. Definitely cannot actually cook bread, even if you tap harder.", Tier = "Common", UnlockCost = 0 },
	{ Id = "Starter02", Name = "Sock Matcher", Prompt = "Make an app that finds my missing sock", Description = "Snaps a pretend photo of lonely socks and suggests heroic reasons why the missing twin vanished. Awards bonus points for glittery stripes.", Tier = "Common", UnlockCost = 0 },
	{ Id = "Starter03", Name = "Puddle Radar", Prompt = "Make a map of the best puddles to jump in", Description = "Draws cheerful blue blobs on a silly neighborhood map to mark the splashiest puddles after rain. Comes with a dramatic tiny umbrella alert.", Tier = "Common", UnlockCost = 0 },
	{ Id = "Starter04", Name = "Homework Timer Buddy", Prompt = "Make a homework timer with a sleepy hamster", Description = "Turns countdown minutes into a sleepy hamster running on a golden wheel. When time is up, it throws imaginary confetti and demands a stretch break.", Tier = "Common", UnlockCost = 0 },
	{ Id = "Starter05", Name = "Cloud Animal Spotter", Prompt = "Make an app that spots dragons in the clouds", Description = "Uses overly confident guesswork to turn puffy sky shapes into dragons, giant llamas, or flying potatoes. Saves your best sky creatures in a glossy sticker book.", Tier = "Rare", UnlockCost = 1_000 },
	{ Id = "Starter06", Name = "Fort Blueprint Studio", Prompt = "Design me the ultimate couch-cushion fort", Description = "Calculates how many couch cushions, blankets, and hallway chairs you need for an unbeatable living-room castle. Even flags weak pillow towers before bedtime.", Tier = "Rare", UnlockCost = 2_500 },
}

return Cards
