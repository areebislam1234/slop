--!strict
-- Step 2 DRAFT creative content for tiers above Rare (Uncommon through Transcendental).
-- Matches ReplicatedStorage.Shared.Cards and Shared.Reviews shapes (plus optional Prompt).
-- UnlockCost values are draft placeholders for partner tuning.
-- Kid-friendly only: no real names, real brands, insults, or adult content.

export type DraftCard = {
	Id: string,
	Name: string,
	Prompt: string,
	Description: string,
	Tier: string, -- key in ReplicatedStorage.Shared.Tiers
	UnlockCost: number, -- draft VibeCoin cost
}

export type DraftReview = {
	Id: string,
	CardId: string,
	Author: string,
	Stars: number, -- integer 1 to 5
	Text: string,
}

local Cards: { DraftCard } = {
	-- Uncommon (Order 2, 500-1,000, 5s)
	table.freeze({
		Id = "Uncommon01",
		Name = "Lunchbox Translator",
		Prompt = "Translate my squeaky lunchbox snacks",
		Description = "Pretends to translate crinkly sandwich wrappers and squeaky juice boxes into dramatic cafeteria announcements. Always insists your apple slices want a high-five.",
		Tier = "Uncommon",
		UnlockCost = 400,
	}),
	table.freeze({
		Id = "Uncommon02",
		Name = "Bedhead Forecaster",
		Prompt = "Predict tomorrow's wild bedhead shape",
		Description = "Reads fake pillow-fluff radar charts to guess whether your hair will wake up looking like a cactus, a volcano, or a fluffy cloud. Offers emergency comb pep talks.",
		Tier = "Uncommon",
		UnlockCost = 750,
	}),

	-- Epic (Order 4, 2,000-4,000, 12s)
	table.freeze({
		Id = "Epic01",
		Name = "Backyard Dino DJ",
		Prompt = "Make a DJ booth for toy dinosaurs",
		Description = "Drops bouncy cardboard-trumpet beats matched to how loudly you roar at plastic stegosauruses. Includes a glowing disco volcano backdrop.",
		Tier = "Epic",
		UnlockCost = 6_000,
	}),
	table.freeze({
		Id = "Epic02",
		Name = "Treehouse Elevator Planner",
		Prompt = "Blueprint a bucket elevator for my treehouse",
		Description = "Draws silly rope-and-pulley diagrams for hauling comic books, snacks, and lucky rocks up into a backyard hangout. Warns you before a waffle spills sideways.",
		Tier = "Epic",
		UnlockCost = 9_500,
	}),

	-- Mythical (Order 5, 4,000-8,000, 15s)
	table.freeze({
		Id = "Mythical01",
		Name = "Dragon Nap Coach",
		Prompt = "Help sleepy baby dragons take naps",
		Description = "Plays tiny crackling campfire chimes and reads bedtime stories about brave marshmallows to tuck imaginary dragons in safely. Tracks sparkle-snore streaks.",
		Tier = "Mythical",
		UnlockCost = 20_000,
	}),
	table.freeze({
		Id = "Mythical02",
		Name = "Paper Plane Air Traffic",
		Prompt = "Direct hallway paper airplane flights",
		Description = "Assigns goofy runway numbers and pretend wind alerts across your living room for elite folded gliders. Hands out golden pilot stickers for couch landings.",
		Tier = "Mythical",
		UnlockCost = 32_000,
	}),

	-- Legendary (Order 6, 8,000-16,000, 20s)
	table.freeze({
		Id = "Legendary01",
		Name = "Moon Pancake Kitchen",
		Prompt = "Flip gravity-free pancakes on the moon",
		Description = "Simulates low-gravity syrup swirls and floating blueberry stacks for totally imaginary astronaut brunches. Plays a proud fanfare every time a pancake lands flat.",
		Tier = "Legendary",
		UnlockCost = 60_000,
	}),
	table.freeze({
		Id = "Legendary02",
		Name = "Submarine Recess Map",
		Prompt = "Chart a cardboard submarine underwater",
		Description = "Turns any blue bedroom rug into a glowing reef expedition packed with giggling jellybeans and friendly pixel whales. Logs every pretend bubble discovery.",
		Tier = "Legendary",
		UnlockCost = 95_000,
	}),

	-- Exotic (Order 7, 16,000-32,000, 25s)
	table.freeze({
		Id = "Exotic01",
		Name = "Rainbow Traffic Control",
		Prompt = "Guide zooming clouds and double rainbows",
		Description = "Lets you steer fluffy parade clouds into neat sky lanes so every backyard gets fair sunshine and extra bright rainbows. Awards glitter badges for smooth weather.",
		Tier = "Exotic",
		UnlockCost = 180_000,
	}),
	table.freeze({
		Id = "Exotic02",
		Name = "Origami Robot Parade",
		Prompt = "Choreograph dancing paper robots",
		Description = "Folds digital construction-paper bots and teaches them ridiculously enthusiastic marching routines. Every bot salutes with a tiny confetti pop.",
		Tier = "Exotic",
		UnlockCost = 280_000,
	}),

	-- Astronomical (Order 8, 32,000-64,000, 30s)
	table.freeze({
		Id = "Astronomical01",
		Name = "Comet Pizza Tracker",
		Prompt = "Track flying space-pizza delivery comets",
		Description = "Maps pretend sparkling comets zooming past ringed planets with imaginary cheese-slice orbits. Rings a cheerful bell whenever a meteor does a loop.",
		Tier = "Astronomical",
		UnlockCost = 550_000,
	}),
	table.freeze({
		Id = "Astronomical02",
		Name = "Nebula Blanket Studio",
		Prompt = "Paint glowing galaxies on ceiling stars",
		Description = "Blends swirled cotton-candy constellations you can stare at during rainy afternoons. Saves your favorite pretend planets with silly goofy names.",
		Tier = "Astronomical",
		UnlockCost = 850_000,
	}),

	-- Celestial (Order 9, 64,000-128,000, 40s)
	table.freeze({
		Id = "Celestial01",
		Name = "Starlight Choir Mixer",
		Prompt = "Conduct a choir of humming constellations",
		Description = "Turns twinkle patterns into warm xylophone harmonies played by cartoon stars in matching bowties. Lets you tap any comet for a silly solo.",
		Tier = "Celestial",
		UnlockCost = 1_600_000,
	}),
	table.freeze({
		Id = "Celestial02",
		Name = "Aurora Rollercoaster Builder",
		Prompt = "Design loop-de-loops on northern lights",
		Description = "Sketches shimmering green-and-violet sky tracks for imaginary sleds packed with cheering penguins. Gives every loop a shiny thrill score.",
		Tier = "Celestial",
		UnlockCost = 2_400_000,
	}),

	-- Improbable (Order 10, 128,000-256,000, 50s)
	table.freeze({
		Id = "Improbable01",
		Name = "Upside-Down Bubble Lab",
		Prompt = "Invent square bubbles that bounce upward",
		Description = "Mixes imaginary rainbow soap recipes to blow jelly-square bubbles that giggle when tapped. Keeps a trophy shelf for the bounciest creations.",
		Tier = "Improbable",
		UnlockCost = 4_200_000,
	}),
	table.freeze({
		Id = "Improbable02",
		Name = "Time-Loop Toast Calendar",
		Prompt = "Replay your favorite Saturday morning",
		Description = "Schedules endless cartoon-morning afternoons complete with fuzzy slippers, sunny windows, and extra waffle reminders. Always skips chores on the first try.",
		Tier = "Improbable",
		UnlockCost = 6_000_000,
	}),

	-- Transcendental (Order 11, 256,000-512,000, 60s)
	table.freeze({
		Id = "Transcendental01",
		Name = "Pocket Universe Arcade",
		Prompt = "Build tiny galaxies inside a marble",
		Description = "Fills a swirling glass marble with miniature bouncing moons, cheerful alien bakeries, and glowing paper lanterns. Lets you zoom in for a cosmic hello.",
		Tier = "Transcendental",
		UnlockCost = 8_500_000,
	}),
	table.freeze({
		Id = "Transcendental02",
		Name = "Infinity Confetti Engine",
		Prompt = "Launch galaxy-sized celebration confetti",
		Description = "Fires sparkling geometric streamers across a cheerful cartoon skyline whenever you finish a big project. Comes with a tiny broom that celebrates too.",
		Tier = "Transcendental",
		UnlockCost = 10_000_000,
	}),
}

local Reviews: { DraftReview } = {
	-- Uncommon01
	table.freeze({ Id = "Uncommon01_R1", CardId = "Uncommon01", Author = "SnackTranslator", Stars = 5, Text = "It announced that my crunchy carrot stick was giving a royal speech about dip. My whole lunch table laughed so hard we nearly dropped our napkins. Easily my favorite fake gadget of the week!" }),
	table.freeze({ Id = "Uncommon01_R2", CardId = "Uncommon01", Author = "JuiceBoxPilot", Stars = 3, Text = "The crinkle translation voices are hilarious and super creative. Still, it keeps claiming every banana peel is writing a detective novel instead of just sitting there. Fun idea, just needs slightly calmer produce." }),
	table.freeze({ Id = "Uncommon01_R3", CardId = "Uncommon01", Author = "CrackerCrumb", Stars = 2, Text = "Goofy glitch: when I tapped the peanut butter icon, the app gasped dramatically and yelled that my lunchbox was secretly a submarine. Then it played whale noises for two straight minutes. Funny, but confusing!" }),
	-- Uncommon02
	table.freeze({ Id = "Uncommon02_R1", CardId = "Uncommon02", Author = "PillowSurfer", Stars = 5, Text = "It guessed I would wake up with level-four hedgehog bangs and nailed it completely. The cheerful comb pep talk actually made getting ready for school awesome. Five stars from my giant cowlick!" }),
	table.freeze({ Id = "Uncommon02_R2", CardId = "Uncommon02", Author = "CombWizard", Stars = 3, Text = "The fluffy cloud hair rankings are brilliant and crack me up every morning. However, it labels every hat day as an emergency mystery blizzard. Please add a sunny baseball-cap forecast soon." }),
	table.freeze({ Id = "Uncommon02_R3", CardId = "Uncommon02", Author = "StaticZapper", Stars = 1, Text = "When I ran the curly swirl scan, the forecast meter spun off the screen and rated my hair as a soaring alpaca tower. My comb sticker froze sideways too. Please fix the runaway meter!" }),

	-- Epic01
	table.freeze({ Id = "Epic01_R1", CardId = "Epic01", Author = "TinyTRexGroove", Stars = 5, Text = "My plastic triceratops immediately became the coolest DJ in the entire living room! The cardboard trumpet bassline goes ridiculously hard for a pretend volcano club. Best backyard dance party ever." }),
	table.freeze({ Id = "Epic01_R2", CardId = "Epic01", Author = "FossilBeats", Stars = 3, Text = "Super catchy beats and the disco lava lamp glows wonderfully on screen. Unfortunately, every slow lullaby track still sneaks in three giant goofy dino roars. Great energy, maybe add a sleepy brontosaurus button." }),
	table.freeze({ Id = "Epic01_R3", CardId = "Epic01", Author = "StegoSpinner", Stars = 2, Text = "Found a silly bug where tapping the cymbal sticker spawned forty tiny dancing velociraptors over the pause button. I could not stop the trumpet solo for five minutes. Still rocked though!" }),
	-- Epic02
	table.freeze({ Id = "Epic02_R1", CardId = "Epic02", Author = "RopeAndBucketKid", Stars = 5, Text = "The color-coded snack pulley plans are pure genius and look like a real cartoon blueprint. I drew an extra basket for my favorite puzzle book straight from the template. Instant backyard legend status!" }),
	table.freeze({ Id = "Epic02_R2", CardId = "Epic02", Author = "PineconeCrew", Stars = 3, Text = "Awesome pulley icons and super clear safety wobble alerts. It does keep suggesting I install a golden disco elevator for one tiny teddy bear, though. A bit dramatic, still super fun." }),
	table.freeze({ Id = "Epic02_R3", CardId = "Epic02", Author = "SquirrelLookout", Stars = 2, Text = "Weird glitch: my blueprint flipped sideways and put the bucket elevator straight into a pretend trampoline roof. The app still gave itself three gold stars for bravery. Please teach it which way up is!" }),

	-- Mythical01
	table.freeze({ Id = "Mythical01_R1", CardId = "Mythical01", Author = "EmberPillow", Stars = 5, Text = "The crackling marshmallow bedtime stories are so cozy that my stuffed dragon practically fell asleep in seconds. The little sparkle-snore counter made me giggle softly without waking anyone. Absolute magic!" }),
	table.freeze({ Id = "Mythical01_R2", CardId = "Mythical01", Author = "WingedNapClub", Stars = 3, Text = "Super cute animations and lovely gentle chimes for winding down. The funny catch is that the lullaby dragon sneezes tiny cartoon confetti every thirty seconds. Adorable, just not the quietest nap coach." }),
	table.freeze({ Id = "Mythical01_R3", CardId = "Mythical01", Author = "YawnCaptain", Stars = 1, Text = "Tiny bug report: after hitting bedtime mode, the baby dragon drank an imaginary cocoa cup and zoomed across the ceiling shouting storytime. Zero naps happened, maximum giggles did." }),
	-- Mythical02
	table.freeze({ Id = "Mythical02_R1", CardId = "Mythical02", Author = "FoldedGliderAce", Stars = 5, Text = "Our hallway officially became the world's silliest airport! Calling sofa lane clear for takeoff made every paper plane throw feel like an epic movie moment. Ten out of ten golden pilot stickers!" }),
	table.freeze({ Id = "Mythical02_R2", CardId = "Mythical02", Author = "CreaseMaster", Stars = 3, Text = "The pretend wind radar looks amazing and the runway lights are awesome. It does insist my houseplant is a dangerous mountain peak blocking flight nine. Good laughs, maybe gentler radar alarms." }),
	table.freeze({ Id = "Mythical02_R3", CardId = "Mythical02", Author = "DeskJetFold", Stars = 2, Text = "Hilarious bug: when I clicked landing check, the tower rerouted every glider directly into the laundry basket and announced mission accomplished. My folded dart never stood a chance." }),

	-- Legendary01
	table.freeze({ Id = "Legendary01_R1", CardId = "Legendary01", Author = "SyrupAstronaut", Stars = 5, Text = "Watching imaginary butter cubes orbit a giant blueberry pancake made my whole morning unforgettable! The triumphant flip fanfare is ridiculously satisfying every single time. Best pretend space brunch in history!" }),
	table.freeze({ Id = "Legendary01_R2", CardId = "Legendary01", Author = "CraterChef", Stars = 3, Text = "The floating syrup physics are pure cartoon joy and super colorful. Still, the spatula button bounces my pancakes straight past Saturn whenever I tap too fast. Fun challenge, maybe add moon-gravy brakes?" }),
	table.freeze({ Id = "Legendary01_R3", CardId = "Legendary01", Author = "WaffleRover", Stars = 2, Text = "Bug report: I flipped one giant stack too hard and it got stuck orbiting the toaster timer icon like a shiny breakfast planet. Now my butter satellite refuses to come down." }),
	-- Legendary02
	table.freeze({ Id = "Legendary02_R1", CardId = "Legendary02", Author = "BubblePeriscope", Stars = 5, Text = "I mapped out an entire glowing coral kingdom right between my desk chair and bookshelf! The giggling jellybean fish stickers are insanely cute. Never looked at my blue rug the same way again!" }),
	table.freeze({ Id = "Legendary02_R2", CardId = "Legendary02", Author = "CarpetDiver", Stars = 3, Text = "The sonar blips feel super adventurous and the pixel whales look awesome. However, it keeps labeling my stray flip-flop as a legendary sea monster cavern. Silly radar, great ocean vibes." }),
	table.freeze({ Id = "Legendary02_R3", CardId = "Legendary02", Author = "PortholePal", Stars = 2, Text = "Silly glitch: diving below the bedframe made the app draw fifty submarines piling up inside one tiny sock drawer. Then it played a heroic foghorn. Please widen the imaginary harbor!" }),

	-- Exotic01
	table.freeze({ Id = "Exotic01_R1", CardId = "Exotic01", Author = "CloudConductor", Stars = 5, Text = "Lining up puffy parade clouds until a triple rainbow popped out felt so peaceful and awesome! Every weather badge sparkles like crazy on screen. Pure sunshine energy in an app!" }),
	table.freeze({ Id = "Exotic01_R2", CardId = "Exotic01", Author = "PrismWatcher", Stars = 3, Text = "Gorgeous pastel sky colors and super satisfying cloud steering. The tricky bit is that one goofy zigzag cloud keeps cutting in line and stealing all the glitter points. Still super joyful to play." }),
	table.freeze({ Id = "Exotic01_R3", CardId = "Exotic01", Author = "DrizzleHopper", Stars = 2, Text = "Found a funny bug where tapping rainbow turbo turned every cloud neon polka-dot and made them bounce backward off the compass. Looked like a confetti parade in reverse!" }),
	-- Exotic02
	table.freeze({ Id = "Exotic02_R1", CardId = "Exotic02", Author = "PaperGearKid", Stars = 5, Text = "My tiny origami squad marched in perfect goofy triangles and popped confetti right on the final beat! The crinkly robot salute actually made me clap out loud. Absolute masterpiece!" }),
	table.freeze({ Id = "Exotic02_R2", CardId = "Exotic02", Author = "FoldBotFan", Stars = 3, Text = "Super clever dance steps and crisp colorful paper textures. One robot insists on doing the worm sideways through the marching band every round though. Adorable, maybe add a tiny tape button." }),
	table.freeze({ Id = "Exotic02_R3", CardId = "Exotic02", Author = "StapleFreeClub", Stars = 1, Text = "Glitch alert: hitting the big finale button made all six paper robots accidentally fold themselves into floating party hats and roll behind the scoreboard. Maximum chaos, zero marching." }),

	-- Astronomical01
	table.freeze({ Id = "Astronomical01_R1", CardId = "Astronomical01", Author = "MeteorSlice", Stars = 5, Text = "Tracking glittery pepperoni comets zooming around ringed planets is peak silly science! Every time a comet does a loop-de-loop, the cheerful bell makes me grin huge. Five stellar slices!" }),
	table.freeze({ Id = "Astronomical01_R2", CardId = "Astronomical01", Author = "OrbitBakers", Stars = 3, Text = "Amazing galaxy map and hilarious fake delivery ETAs like four million Tuesdays. It still marks every tiny dust speck on my screen as a stray olive meteor, though. Super fun, just extra cheesy." }),
	table.freeze({ Id = "Astronomical01_R3", CardId = "Astronomical01", Author = "RingedBoxFan", Stars = 2, Text = "Funny bug: turning on extra-crispy comet trails drew one giant golden pizza wedge circling the sun backwards. Even the pretend telescope looked confused!" }),
	-- Astronomical02
	table.freeze({ Id = "Astronomical02_R1", CardId = "Astronomical02", Author = "CottonCandySky", Stars = 5, Text = "Painting swirling marshmallow nebulae across my pretend ceiling stars felt ridiculously relaxing! I named my brightest purple constellation Sir Pancake and saved it forever. Best rainy-day studio ever!" }),
	table.freeze({ Id = "Astronomical02_R2", CardId = "Astronomical02", Author = "StarDoodler", Stars = 3, Text = "The blended galaxy sparkles look awesome and super vibrant. Sadly, my brushes keep accidentally adding googly eyes to every crescent moon. Cute, just maybe make eyes optional!" }),
	table.freeze({ Id = "Astronomical02_R3", CardId = "Astronomical02", Author = "GlowCeilingKid", Stars = 2, Text = "Quick bug: zooming out spun my entire pastel galaxy like a giant pinwheel and flung all the star stickers into one corner. Looked like glittering soup!" }),

	-- Celestial01
	table.freeze({ Id = "Celestial01_R1", CardId = "Celestial01", Author = "XyloComet", Stars = 5, Text = "Little bowtie stars humming warm xylophone chords together literally gave me goosebumps of joy! Tapping the shy comet for a squeaky solo is the cutest feature I have ever seen. Bravo!" }),
	table.freeze({ Id = "Celestial01_R2", CardId = "Celestial01", Author = "TwinkleChoir", Stars = 3, Text = "Lovely harmonies and charming sparkly visuals all around. Every once in a while, the back-row stars forget the tempo and start improvising jazzy triangle pings. Charming chaos!" }),
	table.freeze({ Id = "Celestial01_R3", CardId = "Celestial01", Author = "BatonSpark", Stars = 2, Text = "Goofy glitch: waving the conductor baton super fast made the whole constellation sing only one giant dramatic ding over and over. Even the galaxy moon looked surprised." }),
	-- Celestial02
	table.freeze({ Id = "Celestial02_R1", CardId = "Celestial02", Author = "AuroraRider", Stars = 5, Text = "Sending a sled full of cheering cartoon penguins upside down across glowing northern lights is pure genius! Every corkscrew loop felt silky smooth and sparkling bright. Top-tier thrill engineering!" }),
	table.freeze({ Id = "Celestial02_R2", CardId = "Celestial02", Author = "PenguinLoop", Stars = 3, Text = "The glowing sky ribbons are breathtaking and super easy to bend. My only wish is that the penguins stopped tossing imaginary snowballs at the speed sign every lap. Still awesome!" }),
	table.freeze({ Id = "Celestial02_R3", CardId = "Celestial02", Author = "GreenGlowSled", Stars = 2, Text = "Silly bug: when I stacked three mega loops together, the track turned into a giant neon pretzel and bounced the penguins gently into the clouds. They looked very proud anyway." }),

	-- Improbable01
	table.freeze({ Id = "Improbable01_R1", CardId = "Improbable01", Author = "CubeBubbleBoss", Stars = 5, Text = "Bouncing rainbow cube bubbles across an upside-down science lab kept me grinning for an hour straight! The tiny giggle pop sound when they stack into towers is perfection. Five cube-shaped stars!" }),
	table.freeze({ Id = "Improbable01_R2", CardId = "Improbable01", Author = "SoapSpiral", Stars = 3, Text = "Super inventive bubble recipes and shiny trophy shelf badges. My only complaint is that the ultra-bouncy mix makes bubbles hop right over the test hoop every time. Fun challenge, though!" }),
	table.freeze({ Id = "Improbable01_R3", CardId = "Improbable01", Author = "FizzySquare", Stars = 1, Text = "Hilarious glitch: adding double shimmer turned every square bubble into one giant wobbling marshmallow cube that slowly pushed the lab table off-screen. Needs smaller spoons!" }),
	-- Improbable02
	table.freeze({ Id = "Improbable02_R1", CardId = "Improbable02", Author = "WaffleSaturday", Stars = 5, Text = "A pretend calendar that replays sunny fuzzy-slipper mornings forever is the greatest invention in comedy history! Even the little clock smiles whenever it skips pretend chores. Instant five stars!" }),
	table.freeze({ Id = "Improbable02_R2", CardId = "Improbable02", Author = "SlipperSkipper", Stars = 3, Text = "Cheerful icons and super funny pancake-hour notifications. Still, it looped Tuesday lunch into Thursday brunch by mistake once and confused every sticker on the board. Silly time machine!" }),
	table.freeze({ Id = "Improbable02_R3", CardId = "Improbable02", Author = "ClockBounce", Stars = 2, Text = "Weird bug: hitting repeat Saturday triggered twelve breakfast alarms simultaneously and turned the calendar grid upside down. Very tasty emergency, very confusing date!" }),

	-- Transcendental01
	table.freeze({ Id = "Transcendental01_R1", CardId = "Transcendental01", Author = "MarbleVoyager", Stars = 5, Text = "Zooming into a swirling glass marble filled with tiny glowing bakeries and friendly waving moons blew my mind! Every corner hides another cheerful mini surprise. Unbelievable imagination!" }),
	table.freeze({ Id = "Transcendental01_R2", CardId = "Transcendental01", Author = "TinyLanterns", Stars = 3, Text = "Unmatched cozy detail and adorable miniature lanterns floating everywhere. My tiny alien baker did try to put three moons inside one oven icon, though. Fantastic vibe, slightly silly physics." }),
	table.freeze({ Id = "Transcendental01_R3", CardId = "Transcendental01", Author = "PocketStarMap", Stars = 2, Text = "Big goofy bug: spinning the marble super fast made the whole galaxy pop up like a giant snowglobe and rain miniature cinnamon rolls across the menu bar. Please keep the rolls optional!" }),
	-- Transcendental02
	table.freeze({ Id = "Transcendental02_R1", CardId = "Transcendental02", Author = "ConfettiCaptain", Stars = 5, Text = "The sparkling geometric streamers lit up the whole skyline like the grandest victory celebration ever! Watching the cheerful little broom do a victory jig at the end is pure gold. Worth every pretend coin!" }),
	table.freeze({ Id = "Transcendental02_R2", CardId = "Transcendental02", Author = "StreamerSpark", Stars = 3, Text = "Epic celebratory flair and satisfying popping chimes. It does keep throwing imaginary glitter bombs whenever I just hover near the close button. Super joyful, maybe slightly trigger-happy!" }),
	table.freeze({ Id = "Transcendental02_R3", CardId = "Transcendental02", Author = "GoldenBroom", Stars = 2, Text = "Funny bug: turning confetti power to max buried the entire title banner under shimmering triangle paper and made the broom give up and start tap dancing. Truly unforgettable!" }),
}

return table.freeze({
	Cards = table.freeze(Cards),
	Reviews = table.freeze(Reviews),
})
