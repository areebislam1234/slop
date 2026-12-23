--!strict
-- Phase 2 DRAFT creative content for partner review (no server edits, no Robux randomness).
-- Covers: DevReplies expansion, FixItQuests (Safe/Bold/Chaos), CustomerStories,
-- DailyPrompts, WeeklyThemes, Daily/Weekly Quests, and Day 1-7 OnboardingChecklist.
-- Kid-friendly only: no real names, real brands, insults, or adult content.

local DevReplies = {
	-- Keeps Reply01-Reply06 compatible with ReplicatedStorage.Modules.CardConfig.
	table.freeze({ Id = "Reply07", Label = "Extra Confetti", Text = "We heard you loud and clear and added twice as much imaginary confetti to the next build!" }),
	table.freeze({ Id = "Reply08", Label = "Hamster Update", Text = "Good news! Our pixel hamster stretched its tiny paws and promises to stay on the wheel this time." }),
	table.freeze({ Id = "Reply09", Label = "Detective Mode", Text = "Our finest sock detectives are already on the case with giant magnifying glasses." }),
	table.freeze({ Id = "Reply10", Label = "More Sparkles", Text = "Thanks for the awesome note! We are sprinkling extra sticker shine onto version two." }),
	table.freeze({ Id = "Reply11", Label = "Silly Oops", Text = "Haha, caught our app being extra goofy today! We gently tightened two cartoon bolts." }),
	table.freeze({ Id = "Reply12", Label = "High Five", Text = "Sending a giant virtual high-five straight through the monitor. Thanks for playing our app!" }),
}

-- Each harsh-review fix-it quest previews all 3 deterministic outcomes before picking.
-- Chaos penalties are temporary only (never remove VibeCoin, cards, or progress).
local FixItQuests = {
	table.freeze({
		Id = "FixIt01",
		TriggerCardId = "Starter01",
		Title = "Bagel Siren Emergency",
		Prompt = "Toaster Ping started cheering for imaginary bagels all afternoon!",
		Choices = table.freeze({
			Safe = table.freeze({ Label = "Add Mute Sticker", Preview = "Small steady bonus (+150 VC)", RewardCoins = 150, TimerPenalty = "None" }),
			Bold = table.freeze({ Label = "Rebuild Toast Engine", Preview = "Bigger bonus (+400 VC), next build +3s", RewardCoins = 400, TimerPenalty = "+3s next build" }),
			Chaos = table.freeze({ Label = "Press Giant Waffle Button", Preview = "+250 VC bonus, -20% payout for 10 builds", RewardCoins = 250, TimerPenalty = "-20% payout for 10 builds" }),
		}),
	}),
	table.freeze({
		Id = "FixIt02",
		TriggerCardId = "Starter02",
		Title = "Runaway Slipper Alert",
		Prompt = "Sock Matcher accused a fuzzy blue slipper of leading a parade!",
		Choices = table.freeze({
			Safe = table.freeze({ Label = "Polite Apology Patch", Preview = "Small steady bonus (+150 VC)", RewardCoins = 150, TimerPenalty = "None" }),
			Bold = table.freeze({ Label = "Full Closet Rescan", Preview = "Bigger bonus (+420 VC), next build +4s", RewardCoins = 420, TimerPenalty = "+4s next build" }),
			Chaos = table.freeze({ Label = "Declare Slipper Mayor", Preview = "+260 VC bonus, build timers +50% for 10m", RewardCoins = 260, TimerPenalty = "+50% timers for 10m" }),
		}),
	}),
	table.freeze({
		Id = "FixIt03",
		TriggerCardId = "Starter03",
		Title = "Duck Sandbox Flood",
		Prompt = "Puddle Radar spawned fifty fake ducks in a totally dry sandbox!",
		Choices = table.freeze({
			Safe = table.freeze({ Label = "Tidy Map Refresh", Preview = "Small steady bonus (+180 VC)", RewardCoins = 180, TimerPenalty = "None" }),
			Bold = table.freeze({ Label = "Upgrade Rain Sensors", Preview = "Bigger bonus (+450 VC), next build +4s", RewardCoins = 450, TimerPenalty = "+4s next build" }),
			Chaos = table.freeze({ Label = "Turn Ducks Into Parades", Preview = "+280 VC bonus, -20% payout for 10 builds", RewardCoins = 280, TimerPenalty = "-20% payout for 10 builds" }),
		}),
	}),
	table.freeze({
		Id = "FixIt04",
		TriggerCardId = "Starter04",
		Title = "Escaped Wheel Hamster",
		Prompt = "The homework timer hamster rolled straight behind the pause button!",
		Choices = table.freeze({
			Safe = table.freeze({ Label = "Add Tiny Guardrail", Preview = "Small steady bonus (+180 VC)", RewardCoins = 180, TimerPenalty = "None" }),
			Bold = table.freeze({ Label = "Install Turbo Wheel", Preview = "Bigger bonus (+460 VC), next build +5s", RewardCoins = 460, TimerPenalty = "+5s next build" }),
			Chaos = table.freeze({ Label = "Hand Out Sunglasses", Preview = "+300 VC bonus, build timers +50% for 10m", RewardCoins = 300, TimerPenalty = "+50% timers for 10m" }),
		}),
	}),
	table.freeze({
		Id = "FixIt05",
		TriggerCardId = "Starter05",
		Title = "Helicopter Moose Sighting",
		Prompt = "Cloud Animal Spotter insisted a ceiling fan is a legendary moose!",
		Choices = table.freeze({
			Safe = table.freeze({ Label = "Calibrate Sky Lens", Preview = "Small steady bonus (+350 VC)", RewardCoins = 350, TimerPenalty = "None" }),
			Bold = table.freeze({ Label = "Retrain Cloud Book", Preview = "Bigger bonus (+850 VC), next build +5s", RewardCoins = 850, TimerPenalty = "+5s next build" }),
			Chaos = table.freeze({ Label = "Add Moose Sticker Pack", Preview = "+500 VC bonus, -20% payout for 10 builds", RewardCoins = 500, TimerPenalty = "-20% payout for 10 builds" }),
		}),
	}),
	table.freeze({
		Id = "FixIt06",
		TriggerCardId = "Starter06",
		Title = "Upside-Down Couch Plan",
		Prompt = "Fort Blueprint Studio suggested stacking the couch on top of throw pillows!",
		Choices = table.freeze({
			Safe = table.freeze({ Label = "Flip Blueprint Right-Up", Preview = "Small steady bonus (+400 VC)", RewardCoins = 400, TimerPenalty = "None" }),
			Bold = table.freeze({ Label = "Reinforce Pillow Arch", Preview = "Bigger bonus (+950 VC), next build +6s", RewardCoins = 950, TimerPenalty = "+6s next build" }),
			Chaos = table.freeze({ Label = "Declare Gravity Optional", Preview = "+550 VC bonus, build timers +50% for 10m", RewardCoins = 550, TimerPenalty = "+50% timers for 10m" }),
		}),
	}),
}

-- Returning reviewer story arcs (5 chapters each; next chapter unlocks strictly by building).
local CustomerStories = {
	table.freeze({
		StoryId = "Story_ToastWizard",
		Author = "ToastWizard99",
		Title = "The Golden Waffle Quest",
		Chapters = table.freeze({
			table.freeze({ Chapter = 1, Text = "Day one with Toaster Ping! My morning waffle got a standing ovation from my cereal bowl. I am already planning a sequel snack." }),
			table.freeze({ Chapter = 2, Text = "Update: I taught my kitchen spoon to tap along with the toast chime. My family says I am turning breakfast into a musical." }),
			table.freeze({ Chapter = 3, Text = "Big news! I drew a tiny paper crown for the cartoon toast icon and taped it above my desk. Breakfast morale is at one thousand percent." }),
			table.freeze({ Chapter = 4, Text = "Plot twist: I switched to pancakes today and the app looked shocked for two seconds before tossing extra maple sparkles. Total champion." }),
			table.freeze({ Chapter = 5, Text = "Season finale! I officially graduated to Grand Toast Wizard and awarded your studio the Shiny Golden Butter Trophy!" }),
		}),
	}),
	table.freeze({
		StoryId = "Story_MooseInSocks",
		Author = "MooseInSocks",
		Title = "Mystery Behind the Dryer",
		Chapters = table.freeze({
			table.freeze({ Chapter = 1, Text = "One missing striped sock down, zero clues yet. Your app handed me a tiny cardboard detective badge and wished me luck." }),
			table.freeze({ Chapter = 2, Text = "Clue discovered! There is a suspiciously colorful marching trail of lint leading right behind the laundry basket." }),
			table.freeze({ Chapter = 3, Text = "We checked under the hallway rug and found three marbles, one shiny button, and a note signed Captain Left-Sock." }),
			table.freeze({ Chapter = 4, Text = "Breakthrough! The missing polka-dot sock was hiding inside my winter boot the entire time, looking very proud of itself." }),
			table.freeze({ Chapter = 5, Text = "Case closed! Both socks are reunited and now star in their very own tiny hallway sock parade. Ten stars for your studio!" }),
		}),
	}),
	table.freeze({
		StoryId = "Story_BlanketFortCEO",
		Author = "BlanketFortCEO",
		Title = "Kingdom of Couch Cushions",
		Chapters = table.freeze({
			table.freeze({ Chapter = 1, Text = "Breaking ground on our living-room castle today! We stacked four cushions and declared a strict no-tickle moat." }),
			table.freeze({ Chapter = 2, Text = "Our west pillow tower survived a giant dramatic sneeze from the dog. Upgrading immediately to fuzzy-throw armor." }),
			table.freeze({ Chapter = 3, Text = "Added a secret flashlight reading nook inside the royal hallway. Password of the week is marshmallow rocket." }),
			table.freeze({ Chapter = 4, Text = "A visiting cousin brought two spare sofa blankets and doubled the castle courtyard in under five minutes. Historic day!" }),
			table.freeze({ Chapter = 5, Text = "The grand opening ceremony ended with imaginary trumpet fanfares and a shiny cardboard flag. Long live the Blanket Kingdom!" }),
		}),
	}),
}

-- 7 special Prompt of the Day ideas (free daily variety, no FOMO loss).
local DailyPrompts = {
	table.freeze({ Id = "Daily01", Day = "Monday", Name = "Pancake Weather Radar", Prompt = "Predict when floating syrup clouds drift in" }),
	table.freeze({ Id = "Daily02", Day = "Tuesday", Name = "Rubber Duck Orchestra", Prompt = "Conduct squeaky rubber ducks in harmony" }),
	table.freeze({ Id = "Daily03", Day = "Wednesday", Name = "Sneaker Bounce Meter", Prompt = "Score how springy your jumping shoes feel" }),
	table.freeze({ Id = "Daily04", Day = "Thursday", Name = "Backyard Firefly Map", Prompt = "Sketch glowing paths for evening fireflies" }),
	table.freeze({ Id = "Daily05", Day = "Friday", Name = "Pillow Fort Intercom", Prompt = "Send silly walkie-talkie jokes across rooms" }),
	table.freeze({ Id = "Daily06", Day = "Saturday", Name = "Cartoon Comic Maker", Prompt = "Turn funny doodles into bouncy comic panels" }),
	table.freeze({ Id = "Daily07", Day = "Sunday", Name = "Cozy Rainy Day Radio", Prompt = "Queue funny gentle sound effects for board games" }),
}

-- Rotating weekly themes (clearly announced as returning later — zero fake scarcity).
local WeeklyThemes = {
	table.freeze({
		ThemeId = "SpaceWeek",
		Title = "Space Week",
		Note = "Returns regularly in the theme rotation!",
		Prompts = table.freeze({
			table.freeze({ Id = "Space01", Name = "Alien Bakery Menu", Prompt = "Invent moon-berry cupcakes for friendly aliens" }),
			table.freeze({ Id = "Space02", Name = "Comet Scooter Tuner", Prompt = "Paint racing stripes on a pretend space scooter" }),
			table.freeze({ Id = "Space03", Name = "Zero-G Bowling Alley", Prompt = "Knock over floating galaxy pins with a star" }),
			table.freeze({ Id = "Space04", Name = "Mars Sticker Postcard", Prompt = "Send sparkly crater postcards to your friends" }),
		}),
	}),
	table.freeze({
		ThemeId = "PetWeek",
		Title = "Pet Week",
		Note = "Returns regularly in the theme rotation!",
		Prompts = table.freeze({
			table.freeze({ Id = "Pet01", Name = "Puppy High-Five Counter", Prompt = "Celebrate every bouncy paw high-five" }),
			table.freeze({ Id = "Pet02", Name = "Kitty Box Architect", Prompt = "Design fancy cardboard castles for sleepy cats" }),
			table.freeze({ Id = "Pet03", Name = "Turtle Parade Pace", Prompt = "Cheer on the world's happiest slow parade" }),
			table.freeze({ Id = "Pet04", Name = "Hamster DJ Booth", Prompt = "Mix tiny squeaky beats for wheel workouts" }),
		}),
	}),
}

local Quests = {
	Daily = table.freeze({
		table.freeze({ Id = "DQ01", Label = "Ship 3 apps today", Goal = 3, RewardCoins = 250 }),
		table.freeze({ Id = "DQ02", Label = "Earn 2 reviews of 4+ stars", Goal = 2, RewardCoins = 300 }),
		table.freeze({ Id = "DQ03", Label = "Reply to 2 funny reviews", Goal = 2, RewardCoins = 200 }),
		table.freeze({ Id = "DQ04", Label = "Try 1 Prompt of the Day", Goal = 1, RewardCoins = 350 }),
		table.freeze({ Id = "DQ05", Label = "Ship 1 Rare or higher app", Goal = 1, RewardCoins = 450 }),
		table.freeze({ Id = "DQ06", Label = "Solve 1 fix-it quest", Goal = 1, RewardCoins = 400 }),
	}),
	Weekly = table.freeze({
		table.freeze({ Id = "WQ01", Label = "Ship 25 apps this week", Goal = 25, RewardCoins = 2_500 }),
		table.freeze({ Id = "WQ02", Label = "Discover 8 unique reviews", Goal = 8, RewardCoins = 1_800 }),
		table.freeze({ Id = "WQ03", Label = "Earn 10 five-star reviews", Goal = 10, RewardCoins = 2_200 }),
		table.freeze({ Id = "WQ04", Label = "Finish 5 fix-it quests", Goal = 5, RewardCoins = 2_000 }),
		table.freeze({ Id = "WQ05", Label = "Finish 1 customer story chapter", Goal = 1, RewardCoins = 1_500 }),
		table.freeze({ Id = "WQ06", Label = "Build 4 weekly theme apps", Goal = 4, RewardCoins = 2_400 }),
	}),
}

local OnboardingChecklist = {
	table.freeze({ Day = 1, Label = "Ship your very first app!" }),
	table.freeze({ Day = 2, Label = "Read a funny review on your Review Wall." }),
	table.freeze({ Day = 3, Label = "Unlock your first Rare app (Cloud Animal Spotter)." }),
	table.freeze({ Day = 4, Label = "Send your first preset developer reply." }),
	table.freeze({ Day = 5, Label = "Adopt or cheer with your desk pet." }),
	table.freeze({ Day = 6, Label = "Complete a Daily Prompt or Fix-It quest." }),
	table.freeze({ Day = 7, Label = "Claim your Day 7 guaranteed Rare preview reward!" }),
}

return table.freeze({
	DevReplies = table.freeze(DevReplies),
	FixItQuests = table.freeze(FixItQuests),
	CustomerStories = table.freeze(CustomerStories),
	DailyPrompts = table.freeze(DailyPrompts),
	WeeklyThemes = table.freeze(WeeklyThemes),
	Quests = table.freeze(Quests),
	OnboardingChecklist = table.freeze(OnboardingChecklist),
})
