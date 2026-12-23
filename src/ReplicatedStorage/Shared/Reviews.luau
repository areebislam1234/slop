--!strict
-- The fake reviews. The server picks one of the card's reviews at random after each build.
-- Never rename or reuse an Id: Phase 2 saves it in ReviewsSeen.
export type Review = {
	Id: string,
	CardId: string, -- an Id in Shared.Cards; every card needs at least one review
	Author: string,
	Stars: number, -- whole number, 1 to 5
	Text: string,
}

local Reviews: { Review } = {
	{ Id = "Starter01_R1", CardId = "Starter01", Author = "ToastWizard99", Stars = 5, Text = "This app cheered me on so loudly when my waffle popped up that my whole kitchen felt like a stadium. I pressed the bounce button twelve extra times just to watch the cartoon toast do flips. Honestly, snack time has never felt more heroic." },
	{ Id = "Starter01_R2", CardId = "Starter01", Author = "ButterOrbit", Stars = 3, Text = "The little chime makes me smile every single afternoon, and the butter animation is weirdly relaxing. However, it keeps congratulating me for eating imaginary bagels when I am just opening the fridge to stare inside. Three stars until it stops calling out my empty snack trips." },
	{ Id = "Starter01_R3", CardId = "Starter01", Author = "CrumbleBot", Stars = 2, Text = "Minor bug report: after I tapped the extra crispy toggle, the app switched to bagel siren mode and refused to stop yelling ding. My sleepy cat marched into the room just to stare at my screen in disappointment. I still like the toast hat sticker though." },
	{ Id = "Starter02_R1", CardId = "Starter02", Author = "MooseInSocks", Stars = 5, Text = "It told me my missing polka-dot sock is probably leading a secret marching band behind the dryer. That made laundry folding way funnier than it has any right to be. Now I cheer whenever I find a mismatched pair." },
	{ Id = "Starter02_R2", CardId = "Starter02", Author = "LaundryNinja", Stars = 3, Text = "The detective badge stickers are awesome and the goofy clues keep everyone laughing. The downside is that it rated my neon striped socks as a mysterious soup recipe instead of footwear. Cool idea, just maybe needs better fashion glasses." },
	{ Id = "Starter02_R3", CardId = "Starter02", Author = "WobblyPenguin", Stars = 1, Text = "I scanned one fuzzy blue slipper by mistake and the app panicked and locked itself in drama mode. It spent four minutes playing detective chimes while announcing that a giant blue fuzzball was on the loose. Please fix before it accuses the rug next." },
	{ Id = "Starter03_R1", CardId = "Starter03", Author = "SplashCaptain", Stars = 5, Text = "My rain boots finally feel like they have a real mission! The map marked a super splashy spot near the park sidewalk and gave it a tiny golden crown. Best app for anyone who loves stomping around after a drizzle." },
	{ Id = "Starter03_R2", CardId = "Starter03", Author = "CloudNoodle", Stars = 3, Text = "The cartoon clouds look super cute and the umbrella pop-up is really handy on gray mornings. Still, it thinks every shiny parked scooter and freshly watered flowerbed is a giant lake. Fun to check, just take the splash ratings with a pinch of silliness." },
	{ Id = "Starter03_R3", CardId = "Starter03", Author = "DryShoesClub", Stars = 2, Text = "Found a hilarious glitch where zooming in on the sunny park made the app spawn fifty fake duck icons in one dry sandbox. It also reminded me to wear flippers to math class. Please teach the radar what sand looks like." },
	{ Id = "Starter04_R1", CardId = "Starter04", Author = "PencilRocket", Stars = 5, Text = "Watching the sleepy hamster zoom faster whenever I finish a worksheet is pure genius. When the countdown hit zero, the confetti shower actually made me do a tiny victory dance by my desk. I somehow finished my spelling practice before dinner!" },
	{ Id = "Starter04_R2", CardId = "Starter04", Author = "EraserDustFan", Stars = 3, Text = "The hamster wheel keeps me on track much better than staring at a boring wall clock. The tricky part is that the stretch break alarm turns into a wacky stretch party that lasts twice as long as my reading. Nice timer, maybe a slightly calmer hamster option?" },
	{ Id = "Starter04_R3", CardId = "Starter04", Author = "SnoozeButtonPro", Stars = 1, Text = "Huge goofy bug: when I paused the timer to grab a pencil, the hamster flew straight off the wheel and rolled across the whole screen. It got stuck behind the reset button and just blinked at me wearing tiny sunglasses. I could not stop laughing, so my notebook stayed completely blank." },
	{ Id = "Starter05_R1", CardId = "Starter05", Author = "SkyStickerFan", Stars = 5, Text = "This app turned a totally boring afternoon wait into a giant sky safari! It spotted a flying pancake turtle, a grumpy marshmallow dragon, and something it confidently called a sky teacup. My sticker book is already bursting with rare clouds." },
	{ Id = "Starter05_R2", CardId = "Starter05", Author = "BreezeWatcher", Stars = 3, Text = "The glossy sticker frames are gorgeous and the silly captions make every cloud feel famous. Unfortunately, it insists that every completely empty blue sky is just an invisible chameleon hiding at full power. Creative answer, I guess, but I wanted a dragon sticker!" },
	{ Id = "Starter05_R3", CardId = "Starter05", Author = "SunnyGoggles", Stars = 2, Text = "I accidentally tilted my screen while scanning and the app identified the ceiling fan as a rare five-winged helicopter moose. It even threw legendary sparkles for a lamp shade. Now my sticker book is mostly living-room furniture." },
	{ Id = "Starter06_R1", CardId = "Starter06", Author = "BlanketFortCEO", Stars = 5, Text = "Using the official cushion blueprint, I built a twin-tower hallway castle that survived three dramatic pillow avalanches. The structural wobble meter felt like real engineering from a cartoon movie. Instant five stars from the entire blanket kingdom!" },
	{ Id = "Starter06_R2", CardId = "Starter06", Author = "PillowEngineer", Stars = 3, Text = "The castle templates are awesome and the secret doorway icon is such a neat touch. Sadly, it keeps assuming I own forty-two giant beanbags and a spare wooden ladder. Give me a budget mode for one couch and two fuzzy throws!" },
	{ Id = "Starter06_R3", CardId = "Starter06", Author = "HallwayKnight", Stars = 2, Text = "Weird bug: when I picked the roof stability test, the blueprint flipped completely upside down and told me to stack the couch on top of the throw pillows. Pretty sure gravity would disagree with that plan. Still keeping the app for the cool dragon banner stickers." },
}

return Reviews
