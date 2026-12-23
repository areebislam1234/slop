--!strict
-- The cards players can build.
-- Never rename an Id: Phase 2 saves it in UnlockedCards.
export type Card = {
	Id: string,
	Name: string,
	Icon: string, -- emoji on the card
	Prompt: string, -- what the player picks on the computer screen
	Description: string,
	Tier: string, -- a key in Shared.Tiers
	UnlockCost: number, -- VibeCoin to unlock once (draft); 0 = free from the start
}

-- Listed in the order the card picker should show them.
local Cards: { Card } = {
	{ Id = "Starter01", Name = "Toaster Ping", Icon = "🍞", Prompt = "Make an app that cheers for my toast", Description = "Sends a tiny triumphant chime and a cartoon toast bounce whenever your snack break starts. Definitely cannot actually cook bread, even if you tap harder.", Tier = "Common", UnlockCost = 0 },
	{ Id = "Starter02", Name = "Sock Matcher", Icon = "🧦", Prompt = "Make an app that finds my missing sock", Description = "Snaps a pretend photo of lonely socks and suggests heroic reasons why the missing twin vanished. Awards bonus points for glittery stripes.", Tier = "Common", UnlockCost = 0 },
	{ Id = "Starter03", Name = "Puddle Radar", Icon = "☔", Prompt = "Make a map of the best puddles to jump in", Description = "Draws cheerful blue blobs on a silly neighborhood map to mark the splashiest puddles after rain. Comes with a dramatic tiny umbrella alert.", Tier = "Common", UnlockCost = 0 },
	{ Id = "Starter04", Name = "Homework Timer Buddy", Icon = "🐹", Prompt = "Make a homework timer with a sleepy hamster", Description = "Turns countdown minutes into a sleepy hamster running on a golden wheel. When time is up, it throws imaginary confetti and demands a stretch break.", Tier = "Common", UnlockCost = 0 },
	{ Id = "Starter05", Name = "Cloud Animal Spotter", Icon = "🐉", Prompt = "Make an app that spots dragons in the clouds", Description = "Uses overly confident guesswork to turn puffy sky shapes into dragons, giant llamas, or flying potatoes. Saves your best sky creatures in a glossy sticker book.", Tier = "Rare", UnlockCost = 1_000 },
	{ Id = "Starter06", Name = "Fort Blueprint Studio", Icon = "🏰", Prompt = "Design me the ultimate couch-cushion fort", Description = "Calculates how many couch cushions, blankets, and hallway chairs you need for an unbeatable living-room castle. Even flags weak pillow towers before bedtime.", Tier = "Rare", UnlockCost = 2_500 },
	{ Id = "Uncommon01", Name = "Lunchbox Translator", Icon = "🥪", Prompt = "Translate my squeaky lunchbox snacks", Description = "Pretends to translate crinkly sandwich wrappers and squeaky juice boxes into dramatic cafeteria announcements. Always insists your apple slices want a high-five.", Tier = "Uncommon", UnlockCost = 400 },
	{ Id = "Uncommon02", Name = "Bedhead Forecaster", Icon = "🌵", Prompt = "Predict tomorrow's wild bedhead shape", Description = "Reads fake pillow-fluff radar charts to guess whether your hair will wake up looking like a cactus, a volcano, or a fluffy cloud. Offers emergency comb pep talks.", Tier = "Uncommon", UnlockCost = 750 },
	{ Id = "Epic01", Name = "Backyard Dino DJ", Icon = "🦖", Prompt = "Make a DJ booth for toy dinosaurs", Description = "Drops bouncy cardboard-trumpet beats matched to how loudly you roar at plastic stegosauruses. Includes a glowing disco volcano backdrop.", Tier = "Epic", UnlockCost = 6_000 },
	{ Id = "Epic02", Name = "Treehouse Elevator Planner", Icon = "🌳", Prompt = "Blueprint a bucket elevator for my treehouse", Description = "Draws silly rope-and-pulley diagrams for hauling comic books, snacks, and lucky rocks up into a backyard hangout. Warns you before a waffle spills sideways.", Tier = "Epic", UnlockCost = 9_500 },
	{ Id = "Mythical01", Name = "Dragon Nap Coach", Icon = "🐲", Prompt = "Help sleepy baby dragons take naps", Description = "Plays tiny crackling campfire chimes and reads bedtime stories about brave marshmallows to tuck imaginary dragons in safely. Tracks sparkle-snore streaks.", Tier = "Mythical", UnlockCost = 20_000 },
	{ Id = "Mythical02", Name = "Paper Plane Air Traffic", Icon = "✈️", Prompt = "Direct hallway paper airplane flights", Description = "Assigns goofy runway numbers and pretend wind alerts across your living room for elite folded gliders. Hands out golden pilot stickers for couch landings.", Tier = "Mythical", UnlockCost = 32_000 },
	{ Id = "Legendary01", Name = "Moon Pancake Kitchen", Icon = "🥞", Prompt = "Flip gravity-free pancakes on the moon", Description = "Simulates low-gravity syrup swirls and floating blueberry stacks for totally imaginary astronaut brunches. Plays a proud fanfare every time a pancake lands flat.", Tier = "Legendary", UnlockCost = 60_000 },
	{ Id = "Legendary02", Name = "Submarine Recess Map", Icon = "🐳", Prompt = "Chart a cardboard submarine underwater", Description = "Turns any blue bedroom rug into a glowing reef expedition packed with giggling jellybeans and friendly pixel whales. Logs every pretend bubble discovery.", Tier = "Legendary", UnlockCost = 95_000 },
	{ Id = "Exotic01", Name = "Rainbow Traffic Control", Icon = "🌈", Prompt = "Guide zooming clouds and double rainbows", Description = "Lets you steer fluffy parade clouds into neat sky lanes so every backyard gets fair sunshine and extra bright rainbows. Awards glitter badges for smooth weather.", Tier = "Exotic", UnlockCost = 180_000 },
	{ Id = "Exotic02", Name = "Origami Robot Parade", Icon = "🤖", Prompt = "Choreograph dancing paper robots", Description = "Folds digital construction-paper bots and teaches them ridiculously enthusiastic marching routines. Every bot salutes with a tiny confetti pop.", Tier = "Exotic", UnlockCost = 280_000 },
	{ Id = "Astronomical01", Name = "Comet Pizza Tracker", Icon = "🍕", Prompt = "Track flying space-pizza delivery comets", Description = "Maps pretend sparkling comets zooming past ringed planets with imaginary cheese-slice orbits. Rings a cheerful bell whenever a meteor does a loop.", Tier = "Astronomical", UnlockCost = 550_000 },
	{ Id = "Astronomical02", Name = "Nebula Blanket Studio", Icon = "🌌", Prompt = "Paint glowing galaxies on ceiling stars", Description = "Blends swirled cotton-candy constellations you can stare at during rainy afternoons. Saves your favorite pretend planets with silly goofy names.", Tier = "Astronomical", UnlockCost = 850_000 },
	{ Id = "Celestial01", Name = "Starlight Choir Mixer", Icon = "🎵", Prompt = "Conduct a choir of humming constellations", Description = "Turns twinkle patterns into warm xylophone harmonies played by cartoon stars in matching bowties. Lets you tap any comet for a silly solo.", Tier = "Celestial", UnlockCost = 1_600_000 },
	{ Id = "Celestial02", Name = "Aurora Rollercoaster Builder", Icon = "🎢", Prompt = "Design loop-de-loops on northern lights", Description = "Sketches shimmering green-and-violet sky tracks for imaginary sleds packed with cheering penguins. Gives every loop a shiny thrill score.", Tier = "Celestial", UnlockCost = 2_400_000 },
	{ Id = "Improbable01", Name = "Upside-Down Bubble Lab", Icon = "🧪", Prompt = "Invent square bubbles that bounce upward", Description = "Mixes imaginary rainbow soap recipes to blow jelly-square bubbles that giggle when tapped. Keeps a trophy shelf for the bounciest creations.", Tier = "Improbable", UnlockCost = 4_200_000 },
	{ Id = "Improbable02", Name = "Time-Loop Toast Calendar", Icon = "⏰", Prompt = "Replay your favorite Saturday morning", Description = "Schedules endless cartoon-morning afternoons complete with fuzzy slippers, sunny windows, and extra waffle reminders. Always skips chores on the first try.", Tier = "Improbable", UnlockCost = 6_000_000 },
	{ Id = "Transcendental01", Name = "Pocket Universe Arcade", Icon = "👾", Prompt = "Build tiny galaxies inside a marble", Description = "Fills a swirling glass marble with miniature bouncing moons, cheerful alien bakeries, and glowing paper lanterns. Lets you zoom in for a cosmic hello.", Tier = "Transcendental", UnlockCost = 8_500_000 },
	{ Id = "Transcendental02", Name = "Infinity Confetti Engine", Icon = "🎉", Prompt = "Launch galaxy-sized celebration confetti", Description = "Fires sparkling geometric streamers across a cheerful cartoon skyline whenever you finish a big project. Comes with a tiny broom that celebrates too.", Tier = "Transcendental", UnlockCost = 10_000_000 },
}

return Cards
