--!strict
-- Starter app card definitions, fake user reviews, and preset developer replies.
-- IDs match ReplicatedStorage.Shared.Cards (Starter01-Starter06).

export type Card = {
	id: string,
	name: string,
	description: string,
	buildTimeSeconds: number,
	rarity: string,
}

export type Review = {
	id: string,
	cardId: string,
	author: string,
	stars: number,
	mood: string,
	text: string,
}

export type DevReply = {
	id: string,
	label: string,
	text: string,
}

local Cards: { Card } = {
	table.freeze({
		id = "Starter01",
		name = "Toaster Ping",
		description = "Sends a tiny triumphant chime and a cartoon toast bounce whenever your snack break starts. Definitely cannot actually cook bread, even if you tap harder.",
		buildTimeSeconds = 3,
		rarity = "Common",
	}),
	table.freeze({
		id = "Starter02",
		name = "Sock Matcher",
		description = "Snaps a pretend photo of lonely socks and suggests heroic reasons why the missing twin vanished. Awards bonus points for glittery stripes.",
		buildTimeSeconds = 3,
		rarity = "Common",
	}),
	table.freeze({
		id = "Starter03",
		name = "Puddle Radar",
		description = "Draws cheerful blue blobs on a silly neighborhood map to mark the splashiest puddles after rain. Comes with a dramatic tiny umbrella alert.",
		buildTimeSeconds = 3,
		rarity = "Common",
	}),
	table.freeze({
		id = "Starter04",
		name = "Homework Timer Buddy",
		description = "Turns countdown minutes into a sleepy hamster running on a golden wheel. When time is up, it throws imaginary confetti and demands a stretch break.",
		buildTimeSeconds = 3,
		rarity = "Common",
	}),
	table.freeze({
		id = "Starter05",
		name = "Cloud Animal Spotter",
		description = "Uses overly confident guesswork to turn puffy sky shapes into dragons, giant llamas, or flying potatoes. Saves your best sky creatures in a glossy sticker book.",
		buildTimeSeconds = 8,
		rarity = "Rare",
	}),
	table.freeze({
		id = "Starter06",
		name = "Fort Blueprint Studio",
		description = "Calculates how many couch cushions, blankets, and hallway chairs you need for an unbeatable living-room castle. Even flags weak pillow towers before bedtime.",
		buildTimeSeconds = 8,
		rarity = "Rare",
	}),
}

local Reviews: { Review } = {
	table.freeze({
		id = "Starter01_R1",
		cardId = "Starter01",
		author = "ToastWizard99",
		stars = 5,
		mood = "Positive",
		text = "This app cheered me on so loudly when my waffle popped up that my whole kitchen felt like a stadium. I pressed the bounce button twelve extra times just to watch the cartoon toast do flips. Honestly, snack time has never felt more heroic.",
	}),
	table.freeze({
		id = "Starter01_R2",
		cardId = "Starter01",
		author = "ButterOrbit",
		stars = 3,
		mood = "Mixed",
		text = "The little chime makes me smile every single afternoon, and the butter animation is weirdly relaxing. However, it keeps congratulating me for eating imaginary bagels when I am just opening the fridge to stare inside. Three stars until it stops calling out my empty snack trips.",
	}),
	table.freeze({
		id = "Starter01_R3",
		cardId = "Starter01",
		author = "CrumbleBot",
		stars = 2,
		mood = "Bug",
		text = "Minor bug report: after I tapped the extra crispy toggle, the app switched to bagel siren mode and refused to stop yelling ding. My sleepy cat marched into the room just to stare at my screen in disappointment. I still like the toast hat sticker though.",
	}),
	table.freeze({
		id = "Starter02_R1",
		cardId = "Starter02",
		author = "MooseInSocks",
		stars = 5,
		mood = "Positive",
		text = "It told me my missing polka-dot sock is probably leading a secret marching band behind the dryer. That made laundry folding way funnier than it has any right to be. Now I cheer whenever I find a mismatched pair.",
	}),
	table.freeze({
		id = "Starter02_R2",
		cardId = "Starter02",
		author = "LaundryNinja",
		stars = 3,
		mood = "Mixed",
		text = "The detective badge stickers are awesome and the goofy clues keep everyone laughing. The downside is that it rated my neon striped socks as a mysterious soup recipe instead of footwear. Cool idea, just maybe needs better fashion glasses.",
	}),
	table.freeze({
		id = "Starter02_R3",
		cardId = "Starter02",
		author = "WobblyPenguin",
		stars = 1,
		mood = "Bug",
		text = "I scanned one fuzzy blue slipper by mistake and the app panicked and locked itself in drama mode. It spent four minutes playing detective chimes while announcing that a giant blue fuzzball was on the loose. Please fix before it accuses the rug next.",
	}),
	table.freeze({
		id = "Starter03_R1",
		cardId = "Starter03",
		author = "SplashCaptain",
		stars = 5,
		mood = "Positive",
		text = "My rain boots finally feel like they have a real mission! The map marked a super splashy spot near the park sidewalk and gave it a tiny golden crown. Best app for anyone who loves stomping around after a drizzle.",
	}),
	table.freeze({
		id = "Starter03_R2",
		cardId = "Starter03",
		author = "CloudNoodle",
		stars = 3,
		mood = "Mixed",
		text = "The cartoon clouds look super cute and the umbrella pop-up is really handy on gray mornings. Still, it thinks every shiny parked scooter and freshly watered flowerbed is a giant lake. Fun to check, just take the splash ratings with a pinch of silliness.",
	}),
	table.freeze({
		id = "Starter03_R3",
		cardId = "Starter03",
		author = "DryShoesClub",
		stars = 2,
		mood = "Bug",
		text = "Found a hilarious glitch where zooming in on the sunny park made the app spawn fifty fake duck icons in one dry sandbox. It also reminded me to wear flippers to math class. Please teach the radar what sand looks like.",
	}),
	table.freeze({
		id = "Starter04_R1",
		cardId = "Starter04",
		author = "PencilRocket",
		stars = 5,
		mood = "Positive",
		text = "Watching the sleepy hamster zoom faster whenever I finish a worksheet is pure genius. When the countdown hit zero, the confetti shower actually made me do a tiny victory dance by my desk. I somehow finished my spelling practice before dinner!",
	}),
	table.freeze({
		id = "Starter04_R2",
		cardId = "Starter04",
		author = "EraserDustFan",
		stars = 3,
		mood = "Mixed",
		text = "The hamster wheel keeps me on track much better than staring at a boring wall clock. The tricky part is that the stretch break alarm turns into a wacky stretch party that lasts twice as long as my reading. Nice timer, maybe a slightly calmer hamster option?",
	}),
	table.freeze({
		id = "Starter04_R3",
		cardId = "Starter04",
		author = "SnoozeButtonPro",
		stars = 1,
		mood = "Bug",
		text = "Huge goofy bug: when I paused the timer to grab a pencil, the hamster flew straight off the wheel and rolled across the whole screen. It got stuck behind the reset button and just blinked at me wearing tiny sunglasses. I could not stop laughing, so my notebook stayed completely blank.",
	}),
	table.freeze({
		id = "Starter05_R1",
		cardId = "Starter05",
		author = "SkyStickerFan",
		stars = 5,
		mood = "Positive",
		text = "This app turned a totally boring afternoon wait into a giant sky safari! It spotted a flying pancake turtle, a grumpy marshmallow dragon, and something it confidently called a sky teacup. My sticker book is already bursting with rare clouds.",
	}),
	table.freeze({
		id = "Starter05_R2",
		cardId = "Starter05",
		author = "BreezeWatcher",
		stars = 3,
		mood = "Mixed",
		text = "The glossy sticker frames are gorgeous and the silly captions make every cloud feel famous. Unfortunately, it insists that every completely empty blue sky is just an invisible chameleon hiding at full power. Creative answer, I guess, but I wanted a dragon sticker!",
	}),
	table.freeze({
		id = "Starter05_R3",
		cardId = "Starter05",
		author = "SunnyGoggles",
		stars = 2,
		mood = "Bug",
		text = "I accidentally tilted my screen while scanning and the app identified the ceiling fan as a rare five-winged helicopter moose. It even threw legendary sparkles for a lamp shade. Now my sticker book is mostly living-room furniture.",
	}),
	table.freeze({
		id = "Starter06_R1",
		cardId = "Starter06",
		author = "BlanketFortCEO",
		stars = 5,
		mood = "Positive",
		text = "Using the official cushion blueprint, I built a twin-tower hallway castle that survived three dramatic pillow avalanches. The structural wobble meter felt like real engineering from a cartoon movie. Instant five stars from the entire blanket kingdom!",
	}),
	table.freeze({
		id = "Starter06_R2",
		cardId = "Starter06",
		author = "PillowEngineer",
		stars = 3,
		mood = "Mixed",
		text = "The castle templates are awesome and the secret doorway icon is such a neat touch. Sadly, it keeps assuming I own forty-two giant beanbags and a spare wooden ladder. Give me a budget mode for one couch and two fuzzy throws!",
	}),
	table.freeze({
		id = "Starter06_R3",
		cardId = "Starter06",
		author = "HallwayKnight",
		stars = 2,
		mood = "Bug",
		text = "Weird bug: when I picked the roof stability test, the blueprint flipped completely upside down and told me to stack the couch on top of the throw pillows. Pretty sure gravity would disagree with that plan. Still keeping the app for the cool dragon banner stickers.",
	}),
}

local DevReplies: { DevReply } = {
	table.freeze({
		id = "Reply01",
		label = "Thanks!",
		text = "Thank you so much for the awesome review! We showed it to the pixel hamster and it did an extra celebratory lap.",
	}),
	table.freeze({
		id = "Reply02",
		label = "Bug Squished",
		text = "Oops, good catch! We poked that goofy bug with a giant foam mallet and pushed a fresh fix in the next update.",
	}),
	table.freeze({
		id = "Reply03",
		label = "Noted for V2",
		text = "Love that suggestion! We scribbled it on our giant idea whiteboard right next to 'more confetti buttons.'",
	}),
	table.freeze({
		id = "Reply04",
		label = "It's a Feature",
		text = "Believe it or not, our app was just feeling extra dramatic today! We are dialing down the silliness meter by about ten percent.",
	}),
	table.freeze({
		id = "Reply05",
		label = "Quick Refresh",
		text = "Sorry about the silly hiccup! Try giving the screen one gentle refresh while we untangle the imaginary wires.",
	}),
	table.freeze({
		id = "Reply06",
		label = "More Stickers",
		text = "Thanks for keeping us laughing with your honest feedback! Stay tuned for shinier stickers and way steadier buttons soon.",
	}),
}

return table.freeze({
	Cards = table.freeze(Cards),
	Reviews = table.freeze(Reviews),
	DevReplies = table.freeze(DevReplies),
})
