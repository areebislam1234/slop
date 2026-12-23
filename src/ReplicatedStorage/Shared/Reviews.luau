--!strict
-- PLACEHOLDER CONTENT: Author, Stars and Text get replaced by the starter content brief.
-- Never rename or reuse an Id: Phase 2 saves it in ReviewsSeen.
export type Review = {
	Id: string,
	CardId: string, -- an Id in Shared.Cards; every card needs at least one review
	Author: string,
	Stars: number, -- whole number, 1 to 5
	Text: string,
}

local Reviews: { Review } = {
	{ Id = "Starter01_R1", CardId = "Starter01", Author = "Placeholder Reviewer", Stars = 5, Text = "Placeholder review. It has two sentences." },
	{ Id = "Starter01_R2", CardId = "Starter01", Author = "Placeholder Reviewer", Stars = 2, Text = "Another placeholder review. Still two sentences." },
	{ Id = "Starter02_R1", CardId = "Starter02", Author = "Placeholder Reviewer", Stars = 5, Text = "Placeholder review. It has two sentences." },
	{ Id = "Starter02_R2", CardId = "Starter02", Author = "Placeholder Reviewer", Stars = 2, Text = "Another placeholder review. Still two sentences." },
	{ Id = "Starter03_R1", CardId = "Starter03", Author = "Placeholder Reviewer", Stars = 5, Text = "Placeholder review. It has two sentences." },
	{ Id = "Starter03_R2", CardId = "Starter03", Author = "Placeholder Reviewer", Stars = 2, Text = "Another placeholder review. Still two sentences." },
	{ Id = "Starter04_R1", CardId = "Starter04", Author = "Placeholder Reviewer", Stars = 5, Text = "Placeholder review. It has two sentences." },
	{ Id = "Starter04_R2", CardId = "Starter04", Author = "Placeholder Reviewer", Stars = 2, Text = "Another placeholder review. Still two sentences." },
	{ Id = "Starter05_R1", CardId = "Starter05", Author = "Placeholder Reviewer", Stars = 5, Text = "Placeholder review. It has two sentences." },
	{ Id = "Starter05_R2", CardId = "Starter05", Author = "Placeholder Reviewer", Stars = 2, Text = "Another placeholder review. Still two sentences." },
	{ Id = "Starter06_R1", CardId = "Starter06", Author = "Placeholder Reviewer", Stars = 5, Text = "Placeholder review. It has two sentences." },
	{ Id = "Starter06_R2", CardId = "Starter06", Author = "Placeholder Reviewer", Stars = 2, Text = "Another placeholder review. Still two sentences." },
}

return Reviews
