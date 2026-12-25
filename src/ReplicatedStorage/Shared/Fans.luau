--!strict
-- What happens after a review: preset replies, fix-its for unhappy customers, and customers who come back with a story.
-- Replies are always presets, never typed. Never rename an Id.
export type Choice = { Id: "Safe" | "Bold" | "Chaos", Label: string, Builds: number, Cost: string }

local Fans = {
	ReplyReward = { Builds = 0.2 },
	RepliesPerDay = 10,
	FixesPerDay = 5,
	StoryEvery = 8, -- builds between story chapters
	LaterStoryEvery = 120, -- after the first story, so there is a next chapter for weeks
	StarBuilds = 10, -- a five-star review boosts this many builds
	StarStackMax = 5,
	MasteryBuilds = { 10, 50, 100, 250, 500 }, -- builds of one app for each star
	MasteryReward = { 3, 8, 20, 40, 80 }, -- in average builds
}

Fans.Replies = {
	{ Id = "Reply01", Label = "Thanks!", Text = "Thank you! We showed this to the pixel hamster and it did an extra lap." },
	{ Id = "Reply02", Label = "Bug Squished", Text = "Good catch! We bonked that bug with a giant foam mallet." },
	{ Id = "Reply07", Label = "Noted", Text = "We wrote it on the whiteboard, underlined it twice, and then fixed it." },
	{ Id = "Reply08", Label = "Hamster Update", Text = "Our pixel hamster stretched its tiny paws and promises to stay on the wheel." },
	{ Id = "Reply09", Label = "Detective Mode", Text = "Our finest sock detectives are on the case with giant magnifying glasses." },
	{ Id = "Reply10", Label = "Version Two", Text = "Version two is on the way. It is version one with better lighting." },
	{ Id = "Reply11", Label = "Fair Point", Text = "You caught us. We tightened two bolts and pretended it was planned." },
	{ Id = "Reply12", Label = "High Five", Text = "Sending a giant high-five straight through the monitor!" },
}

-- What each kind of choice gives and costs. The costs always run out on their own.
Fans.Choices = {
	Safe = { Builds = 1, SlowBuilds = 0, LowPayBuilds = 0, Cost = "No catch" },
	Bold = { Builds = 2, SlowBuilds = 2, LowPayBuilds = 0, Cost = "Next 2 builds take 50% longer" },
	Chaos = { Builds = 4, SlowBuilds = 0, LowPayBuilds = 10, Cost = "Next 10 builds pay 20% less" },
}
Fans.ChoiceOrder = { "Safe", "Bold", "Chaos" }

export type Fix = { Title: string, Prompt: string, Safe: string, Bold: string, Chaos: string }
local fixes: { [string]: Fix } = {
	Starter01 = { Title = "Bagel Siren Emergency", Prompt = "Toaster Ping cheered for imaginary bagels all afternoon!", Safe = "Add a mute sticker", Bold = "Rebuild the toast engine", Chaos = "Press the giant waffle button" },
	Starter02 = { Title = "Runaway Slipper Alert", Prompt = "Sock Matcher says a fuzzy slipper is leading a parade!", Safe = "Say sorry to the slipper", Bold = "Rescan the whole closet", Chaos = "Make the slipper mayor" },
	Starter03 = { Title = "Duck Sandbox Flood", Prompt = "Puddle Radar put fifty fake ducks in a dry sandbox!", Safe = "Tidy up the map", Bold = "Upgrade the rain sensors", Chaos = "Start a duck parade" },
	Starter04 = { Title = "Escaped Wheel Hamster", Prompt = "The timer hamster rolled behind the pause button!", Safe = "Add a tiny guardrail", Bold = "Install a turbo wheel", Chaos = "Hand out sunglasses" },
	Starter05 = { Title = "Helicopter Moose Sighting", Prompt = "Cloud Spotter thinks a ceiling fan is a moose!", Safe = "Clean the sky lens", Bold = "Teach it the cloud book", Chaos = "Sell moose stickers" },
	Starter06 = { Title = "Upside-Down Couch Plan", Prompt = "Fort Blueprint put the couch on top of the pillows!", Safe = "Flip the blueprint", Bold = "Build a stronger pillow arch", Chaos = "Declare gravity optional" },
}
local otherFixes: { Fix } = {
	{ Title = "Giggling Button Trouble", Prompt = "One button giggles every time somebody taps it!", Safe = "Tell it a calm story", Bold = "Rewire the giggle box", Chaos = "Make every button giggle" },
	{ Title = "The Upside-Down Menu", Prompt = "The menu flipped over and customers are doing handstands!", Safe = "Flip it back gently", Bold = "Build a brand new menu", Chaos = "Flip everything else too" },
	{ Title = "Confetti Overflow", Prompt = "The app won't stop throwing confetti at everyone!", Safe = "Find a tiny broom", Bold = "Build a confetti recycler", Chaos = "Order more confetti" },
}

function Fans.FixFor(cardId: string): Fix
	return fixes[cardId] or otherFixes[cardId:byte(-1) % #otherFixes + 1]
end

-- The same customers come back with the next chapter. Building unlocks it, never paying.
Fans.Stories = {
	{ Author = "ToastWizard99", Title = "The Golden Waffle Quest", Chapters = {
		"Day one! My morning waffle got a standing ovation from my cereal bowl. I am already planning a sequel snack.",
		"Update: I taught my kitchen spoon to tap along. My family says I am turning breakfast into a musical.",
		"Big news! I drew a tiny paper crown for the toast and taped it above my desk. Breakfast morale is at one thousand percent.",
		"Plot twist: I switched to pancakes and your app looked shocked for two seconds, then threw extra maple sparkles. Total champion.",
		"Season finale! I am now Grand Toast Wizard, and I award your studio the Shiny Golden Butter Trophy!",
	} },
	{ Author = "MooseInSocks", Title = "Mystery Behind the Dryer", Chapters = {
		"One striped sock is missing, zero clues so far. Your app gave me a cardboard detective badge and wished me luck.",
		"Clue found! A very colorful trail of lint leads right behind the laundry basket.",
		"Under the hallway rug we found three marbles, one shiny button, and a note signed Captain Left-Sock.",
		"Breakthrough! The missing sock was hiding in my winter boot the whole time, looking very proud of itself.",
		"Case closed! Both socks are together again and star in their own tiny hallway parade. Ten stars for your studio!",
	} },
	{ Author = "BlanketFortCEO", Title = "Kingdom of Couch Cushions", Chapters = {
		"Breaking ground on our living-room castle today! We stacked four cushions and declared a strict no-tickle moat.",
		"Our west pillow tower survived a giant sneeze from the dog. Upgrading to fuzzy armor right away.",
		"We added a secret reading nook with a flashlight. The password of the week is marshmallow rocket.",
		"A visiting cousin brought two spare blankets and doubled the courtyard in five minutes. Historic day!",
		"The grand opening ended with imaginary trumpets and a shiny cardboard flag. Long live the Blanket Kingdom!",
	} },
	{ Author = "GarageGenius", Title = "The Two-Person Startup", Chapters = {
		"We started a company in my garage! There are two of us. We already have three logos and no product.",
		"First big meeting. We agreed on everything except what we make, so we ordered a very nice whiteboard.",
		"An investor came by and loved it. She thought the lawnmower was the product. We sell lawnmower apps now.",
		"Our first customer found a bug. We thanked her, named the bug Gerald, and gave Gerald a desk.",
		"We made it! Forty happy customers, one working app, and Gerald is employee of the month. Thanks for the inspiration!",
	} },
	{ Author = "CaptainNoodle", Title = "The Soup Submarine", Chapters = {
		"I am building a submarine for my soup. The first test sank, but in a very tasty way.",
		"Your app picked the paint: noodle yellow. The spoon is now officially the captain's chair.",
		"We met a carrot at the bottom of the bowl. It says it has lived there since Tuesday.",
		"Storm warning! My brother blew on the soup. The crew held on to a dumpling and sang.",
		"We reached the far side of the bowl! The crew voted to go back for seconds. Best trip ever.",
	} },
	{ Author = "ProfessorPigeon", Title = "The Pigeon Post Office", Chapters = {
		"I opened a post office run by pigeons. Letters arrive fast, but they arrive on the roof.",
		"Good news: we hired a pigeon who can read. Bad news: it only delivers letters it finds interesting.",
		"A grandma got forty birthday cards at once. She has adopted our whole night shift.",
		"Your app made the pigeons a tiny map. They folded it into a tiny hat. Work continues.",
		"We delivered our thousandth letter! It said thank you, and it was addressed to your studio.",
	} },
}

-- The review for chapter 1, 2, 3... across all stories. Nil when every story is finished.
function Fans.Chapter(number: number): any
	local perStory = #Fans.Stories[1].Chapters
	local story = Fans.Stories[(number - 1) // perStory + 1]
	if not story then
		return nil
	end
	local chapter = (number - 1) % perStory + 1
	return {
		Id = "Story_" .. number,
		Author = story.Author,
		Stars = 5,
		Text = string.format("Chapter %d of %d: %s", chapter, perStory, story.Chapters[chapter]),
	}
end
Fans.ChapterCount = #Fans.Stories * #Fans.Stories[1].Chapters

-- How many builds lie between the chapters for a player who has read this many.
function Fans.ChapterEvery(read: number): number
	return if read < #Fans.Stories[1].Chapters then Fans.StoryEvery else Fans.LaterStoryEvery
end

return table.freeze(Fans)
