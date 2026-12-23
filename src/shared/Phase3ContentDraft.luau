--!strict
-- Phase 3 creative content draft (kid-friendly, zero real names/brands, no free text).
-- Server decides all bonuses, drops, gifts, races, and clan rewards. All numbers are drafts.

local Phase3ContentDraft = {}

-- Startup & Clan names: strictly two preset dropdown words (Adjective + Noun). No free text.
Phase3ContentDraft.StartupAdjectives = {
	"Turbo", "Cozy", "Pixel", "Neon", "Bouncy",
	"Rocket", "Sunny", "Waffle", "Cosmic", "Mighty",
	"Sparkly", "Snack", "Cloud", "Sleepy", "Super",
	"Fizzy", "Lunar", "Mega", "Tiny", "Zippy",
}

Phase3ContentDraft.StartupNouns = {
	"Studio", "Builders", "Toast", "Coders", "Sprockets",
	"Hamsters", "Lab", "Crew", "Arcade", "Comets",
	"Widgets", "Cloud", "Pandas", "Pixels", "Rockets",
	"Makers", "Guild", "Forge", "Bots", "Stars",
}

-- Phase 3 Step 3: Two endgame offices (unlocked by rebirth/app milestones, never paid-only).
Phase3ContentDraft.EndgameOffices = {
	{
		Id = "SkyscraperPenthouse",
		Name = "Skyscraper Penthouse",
		Icon = "🏙️",
		RebirthRequirement = 5,
		Mood = "Floating glass tower above sparkling sunset clouds with glowing skybridges.",
	},
	{
		Id = "MoonBase",
		Name = "Moon Base Studio",
		Icon = "🌙",
		RebirthRequirement = 10,
		Mood = "Cozy domed coding lab overlooking starry craters and a glowing blue Earth.",
	},
}

-- Phase 3 Step 3: 4 extra pets (extends Phase 1's Byte, Zippy, Dozer, Nova) — VibeCoin / milestone drafts.
Phase3ContentDraft.NewPets = {
	{ Id = "Pebble", Name = "Pebble", Species = "Robo-Turtle", Price = 100_000, Perk = "App Income +25% in Co-Op" },
	{ Id = "Comet", Name = "Comet", Species = "Space Hamster", Price = 350_000, Perk = "Builds 10% faster during Vibe Off" },
	{ Id = "Mochi", Name = "Mochi", Species = "Cloud Axolotl", Price = 1_200_000, Perk = "+15% Combo Build payout bonus" },
	{ Id = "Astro", Name = "Astro", Species = "Mini Phoenix", Price = 4_000_000, Perk = "+20% Hackathon trophy points" },
}

-- Phase 3 Step 3: Buddy skins (cosmetic only — no gameplay advantage).
Phase3ContentDraft.BuddySkins = {
	{ Id = "Skin_Starlight", Name = "Starlight Cape", TargetPet = "Any", Source = "Hackathon Participation" },
	{ Id = "Skin_CardboardBox", Name = "Spaceship Box", TargetPet = "Byte", Source = "Co-Op Combo x5" },
	{ Id = "Skin_RainbowEars", Name = "Neon Ears", TargetPet = "Zippy", Source = "Vibe Off x3 Wins" },
	{ Id = "Skin_MoonHelmet", Name = "Bubble Helmet", TargetPet = "Nova", Source = "Moon Base Unlock" },
}

-- Phase 3 Step 3: Rotating weekly limited-card event themes (always return later; no fake scarcity).
Phase3ContentDraft.WeeklyEvents = {
	{
		Id = "Event_SpaceJam",
		Name = "Space Jam Week",
		Icon = "🪐",
		Blurb = "Build cosmic apps for bonus fireworks! Returns in the weekly rotation.",
	},
	{
		Id = "Event_SnackAttack",
		Name = "Snack Attack Week",
		Icon = "🧇",
		Blurb = "Silly breakfast and lunchbox prompts with extra sunny reviews!",
	},
	{
		Id = "Event_RetroArcade",
		Name = "Retro Arcade Week",
		Icon = "🕹️",
		Blurb = "Pixel-art mini-app prompts and bubbly neon confetti!",
	},
	{
		Id = "Event_PetParade",
		Name = "Pet Parade Week",
		Icon = "🐾",
		Blurb = "Extra pet cheer lines and goofy animal-helper app ideas!",
	},
}

-- Phase 3 Step 4: Mastery & Clan titles (earned through play).
Phase3ContentDraft.MasteryTitles = {
	{ Id = "Title_CoOpChamp", Text = "Team Builder", Requirement = "Finish 10 Co-Op Combo Builds" },
	{ Id = "Title_VibeSprinter", Text = "Vibe Sprinter", Requirement = "Complete 5 Vibe Off races" },
	{ Id = "Title_HackHero", Text = "Hackathon Hero", Requirement = "Finish 3 Server Hackathons" },
	{ Id = "Title_MoonCoder", Text = "Moon Coder", Requirement = "Unlock Moon Base Studio" },
}

-- Phase 3 Step 3: 4 bonus Mythic cards (matches Shared.Cards shape, draft UnlockCost).
Phase3ContentDraft.MythicCards = {
	{
		Id = "Mythical03",
		Name = "Aurora DJ Booth",
		Icon = "🌌",
		Prompt = "Mix glowing northern lights like bouncy beats",
		Description = "Turns starry night skies into colorful light waves you can tap.",
		Tier = "Mythical",
		UnlockCost = 18_000_000,
	},
	{
		Id = "Mythical04",
		Name = "Time-Capsule Lunchbox",
		Icon = "🥪",
		Prompt = "Pack a snack note for future you tomorrow",
		Description = "Saves cheerful doodles and lunch jokes to pop open next week.",
		Tier = "Mythical",
		UnlockCost = 22_000_000,
	},
	{
		Id = "Mythical05",
		Name = "Meteor Marble Run",
		Icon = "☄️",
		Prompt = "Build a roller coaster through sparkly rings",
		Description = "Sends tiny glowing marbles zooming around Saturn loops.",
		Tier = "Mythical",
		UnlockCost = 26_000_000,
	},
	{
		Id = "Mythical06",
		Name = "Dream Fort Architect",
		Icon = "🛸",
		Prompt = "Design a floating pillow fort in space",
		Description = "Lets your whole crew snap bouncy blanket rooms onto clouds.",
		Tier = "Mythical",
		UnlockCost = 30_000_000,
	},
}

-- 3 kid-friendly reviews per bonus Mythic card (matches Shared.Reviews shape).
Phase3ContentDraft.MythicReviews = {
	{ Id = "Mythical03_R1", CardId = "Mythical03", Author = "SkyPainter7", Stars = 5, Text = "My whole room lit up in teal and pink ribbons. Even my backpack started bouncing along!" },
	{ Id = "Mythical03_R2", CardId = "Mythical03", Author = "CloudNoodle", Stars = 5, Text = "I tapped the comet button six times and the sky turned into a giant glittery rainbow." },
	{ Id = "Mythical03_R3", CardId = "Mythical03", Author = "CometKid12", Stars = 4, Text = "So cool, though one aurora wave accidentally drew a goofy duck in the stars." },

	{ Id = "Mythical04_R1", CardId = "Mythical04", Author = "SandwichPro", Stars = 5, Text = "Past me left a joke about cheesy crackers and I laughed so hard I dropped my spoon." },
	{ Id = "Mythical04_R2", CardId = "Mythical04", Author = "BackpackWiz", Stars = 5, Text = "Best surprise at lunch! My note had a sparkly sticker and a reminder to hydrate." },
	{ Id = "Mythical04_R3", CardId = "Mythical04", Author = "MuffinPilot", Stars = 3, Text = "Great app, just wish it would also remind me where I hid my extra cookie." },

	{ Id = "Mythical05_R1", CardId = "Mythical05", Author = "OrbitHopper", Stars = 5, Text = "My marble zoomed around three rings and did a loop-de-loop right over the moon!" },
	{ Id = "Mythical05_R2", CardId = "Mythical05", Author = "StarBuilder9", Stars = 5, Text = "My friend and I built the tallest space ramp ever and nothing fell off once." },
	{ Id = "Mythical05_R3", CardId = "Mythical05", Author = "TurboPebble", Stars = 4, Text = "Super smooth physics! The sparkle trail made me want to keep playing forever." },

	{ Id = "Mythical06_R1", CardId = "Mythical06", Author = "BlanketBoss", Stars = 5, Text = "Zero-gravity pillow castles should be mandatory. Ten out of ten bouncy rooms!" },
	{ Id = "Mythical06_R2", CardId = "Mythical06", Author = "MoonCouch44", Stars = 5, Text = "Our co-op squad stacked twelve cushion towers and added a slide into marshmallow clouds." },
	{ Id = "Mythical06_R3", CardId = "Mythical06", Author = "CozyRocket", Stars = 4, Text = "Really fun! One couch cushion floated slightly away, so now it is our satellite." },
}

return Phase3ContentDraft
