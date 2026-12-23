--!strict
-- Co-Op Startups: a team of players in one server. Everybody keeps their own coins, apps and app slots.
-- The numbers and names here are used by the server and shown by the HUD. All numbers are drafts.
local Startup = {
	MaxMembers = 4,
	TeammateBonus = 0.15, -- each teammate makes builds pay this much more
	ComboSeconds = 10, -- two teammates who start builds this close together get a Combo Build
	ComboMult = 2, -- what both of those builds pay
	InviteSeconds = 60,
}

-- A startup's name is one word from each list. Never free text.
Startup.FirstWords = {
	"Turbo", "Cozy", "Pixel", "Neon", "Bouncy", "Rocket", "Sunny", "Waffle", "Cosmic", "Mighty",
	"Sparkly", "Snack", "Cloud", "Sleepy", "Super", "Fizzy", "Lunar", "Mega", "Tiny", "Zippy",
}
Startup.LastWords = {
	"Studio", "Builders", "Toast", "Coders", "Sprockets", "Hamsters", "Lab", "Crew", "Arcade", "Comets",
	"Widgets", "Cloud", "Pandas", "Pixels", "Rockets", "Makers", "Guild", "Forge", "Bots", "Stars",
}

function Startup.IsWord(words: { string }, index: unknown): boolean
	return typeof(index) == "number" and words[index] ~= nil
end

function Startup.CoinMult(teammates: number): number
	return 1 + teammates * Startup.TeammateBonus
end

return table.freeze(Startup)
