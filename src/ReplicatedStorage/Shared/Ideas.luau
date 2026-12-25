--!strict
-- More prompts for every app. Once a player has shipped an app, its seat in the offer shows one of these at random.
-- Building one counts as building its app, so prices, App Income and mastery stay the same however long this list gets.
-- Ids come from the app and the place in its list, and reviews are saved by Id: only add new prompts at the END of a list.
export type Idea = {
	Id: string,
	Of: string, -- the app in Shared.Cards it belongs to
	Name: string,
	Icon: string,
	Prompt: string, -- about 40 characters
	Reviews: { { Id: string, Author: string, Stars: number, Text: string } },
}

local AUTHORS = {
	"PixelPickle", "CaptainNoodle", "NightShiftNora", "LateTrainLeo", "TurboTurtle", "WaffleKnight", "QuietKeyboard", "CosmicCarrot",
	"FuzzyRocket", "CoffeeAtNine", "PuddlePirate", "NapChampion", "ZigZagZebra", "CookieCadet", "PixelAndOak", "RobotRaccoon",
	"BananaBard", "DizzyDolphin", "MarbleMayor", "PopcornPilot", "SneakyPancake", "TabHoarder", "BlinkyBat", "SnackAttackMax",
	"MapsAndNaps", "DaisyInBeta", "LemonLlama", "GalaxyGecko", "ZeroUnread", "KazooQueen", "MuddyBoots", "SleepySloth7",
}

-- { icon, name, prompt, a happy review, a goofy complaint }
local LISTS: { [string]: { { string } } } = {
	Starter01 = {
		{ "🥣", "Cereal Forecast", "Forecast storms in my cereal bowl", "It warned me about a milk tsunami. I saved every last marshmallow.", "It said sunny and I got soggy. My spoon wants a refund." },
		{ "📵", "Phone Down Timer", "Get me off my phone for one hour", "Lasted the full hour. I had forgotten my kitchen has a window.", "It reminds me to stop looking at my phone, on my phone." },
		{ "🧀", "Cheese Radar", "Find the cheese hiding in my fridge", "Found cheese behind the pickles. I am basically an explorer.", "It beeped at my yellow sponge for an hour." },
		{ "🍿", "Popcorn Counter", "Count every pop in my popcorn", "Four hundred and twelve pops! My personal record.", "It lost count at seven and asked me to start over." },
		{ "🍞", "Toaster Glow Up", "Looksmax my toaster before guests arrive", "New chrome, sharp corners. The microwave won't look at it.", "It spends an hour in the mirror. My bread is cold." },
		{ "🍪", "Cookie Alarm", "Ring a bell when cookies are ready", "Best sound ever invented. My whole street came over.", "It also rings for broccoli. That is just mean." },
		{ "🍌", "Bananamaxxing", "Get my potassium up. We're bananamaxxing", "Day three. The monkeys at the zoo nodded at me.", "My backpack smells like a smoothie now." },
		{ "💧", "Water Reminder", "Remind me to drink water, but nicely", "I am now hydrated and slightly smug about it.", "It got passive-aggressive around four in the afternoon." },
		{ "📎", "Meeting Escaper", "Get me out of a meeting politely", "It said my toast needed me. Nobody asked a single question.", "It scheduled a meeting to talk about the meeting I left." },
		{ "☕", "Coffee Status Page", "Show if the office coffee is up or down", "Coffee is at 99.9 percent uptime. Morale has never been higher.", "Coffee went down on Monday. We don't talk about Monday." },
		{ "🐜", "Ant Size", "What if you were as small as an ant?", "A crumb is a sofa now. I'm never leaving.", "I met a real ant. He lifts more than me." },
	},
	Starter02 = {
		{ "🎧", "Earbud Finder", "Find the left earbud. Always the left one", "Found it in a jacket from last winter. Respect.", "It found three left earbuds. None of them are mine." },
		{ "😎", "Aura Checker", "Check my aura before I leave the house", "Plus 500 aura for matching socks. I walked taller.", "I waved back at a stranger. Minus 1,000 aura." },
		{ "🎒", "Backpack X-Ray", "See what is lost in my backpack", "It found a library book, two crayons and a raisin named Greg.", "It found nine old sandwiches. I did not want to know." },
		{ "🔑", "Key Whistler", "Make my lost keys whistle back", "My keys whistled a whole song from under the couch!", "Now my keys whistle at night. They take requests." },
		{ "👕", "Shirt Flipper", "Tell me if my shirt is inside out", "Saved me on picture day. My tag stayed secret.", "It said inside out, then outside in. I wear a towel now." },
		{ "🧊", "Fridge Mog Alert", "My fridge got frame mogged. Please help", "We added two magnets. It has its confidence back.", "The neighbor's fridge has two doors. It's over." },
		{ "🥿", "Slipper Racers", "Race my slippers down the hallway", "Left Slipper won by a fluff! The crowd went wild.", "Both slippers quit and opened a bakery." },
		{ "🧺", "Laundry Mountain", "Climb my laundry like a mountain", "I reached the top and planted a sock flag.", "It launched an avalanche alert over one T-shirt." },
		{ "🔐", "Password Memory Palace", "Remember the password I just made up", "It remembered! It also sighed at me, which is fair.", "My new password can't be my old password. Or any password." },
		{ "🗂️", "Final Final Version 7", "Find which file is really the final one", "It was report_final_v7_REAL. I would never have guessed.", "It found the final one, then made a copy called final_2." },
		{ "🙋", "Hello Again", "Introduce me again every ten seconds", "Everybody at the party knows my name. Everybody.", "Hi, it's me again. Hi, it's me again." },
		{ "🍲", "Soup Floor", "What if every floor was warm soup?", "I swam to school. My socks taste like carrots.", "Our cat has moved to the ceiling." },
	},
	Starter03 = {
		{ "🅿️", "Parking Memory", "Remember where I parked the car", "Walked straight to it like I had a plan.", "It says level B. The garage has six level Bs." },
		{ "🐌", "Snail Speedway", "Track the fastest snail in the garden", "Turbo Gary did one meter in a day. A legend!", "The race is still going. I have grown two inches." },
		{ "🚌", "Last Bus Alert", "Warn me before the last bus leaves", "Caught it with four seconds to spare. Cinematic.", "The warning arrived on the next bus." },
		{ "🐜", "Ant Traffic Map", "Show me where the ants are driving", "Rush hour at the picnic blanket! I made them a tiny stop sign.", "The ants honked at me." },
		{ "🌬️", "Kite Coach", "Teach my kite some new tricks", "My kite did a loop and waved at a bird.", "My kite says it needs a snack break. Every two minutes." },
		{ "🍓", "Berry Spotter", "Spot berries hiding under the leaves", "I found eleven strawberries and one very surprised frog.", "It called my red shoe a giant berry." },
		{ "🐸", "Frog Translator", "Tell me what the frogs are shouting", "They are shouting about flies. It is all about flies.", "One frog shouted my name. How does it know my name?" },
		{ "🥔", "Potato Jawline", "Give my potato a stronger jawline", "It has been mewing since Sunday. Incredible angles.", "It won't talk to me now. It just points at its jaw." },
		{ "🗓️", "Free Slot Finder", "Find one free hour in everyone's week", "Found it! Thursday, eleven years from now. I'll be there.", "The free hour was filled by a chat about free hours." },
		{ "📶", "Wifi Corner Map", "Map the one corner where the wifi works", "It is behind the plant. The whole team lives there now.", "The map needs wifi to load. Think about that." },
		{ "🍔", "Tiniest Bite Ever", "Take the tiniest bite of a giant burger", "One sesame seed. I called it delicious on camera.", "Day nine. I have almost reached the lettuce." },
		{ "🍋", "Lemonade Rain", "What if it rained lemonade for a week?", "Everybody brought a cup. Nobody brought an umbrella.", "The whole town is sticky. Send napkins." },
	},
	Starter04 = {
		{ "🧊", "Nonchalant Mode", "Help me act nonchalant at my own party", "I nodded at the cake. Everyone was impressed.", "I saw the cake and ran. Mode over." },
		{ "🐢", "Turtle Reading Club", "Read slowly with a friendly turtle", "We finished a whole chapter by lunch. Go us!", "The turtle is still on page one. We started in March." },
		{ "🧹", "Room Cleaning Quest", "Turn cleaning my room into a quest", "I defeated the Dust Dragon and found my floor!", "The final boss was under my bed. I moved to the couch." },
		{ "🎷", "Disaster Sax", "Play a dramatic sax when things go wrong", "I dropped my toast and it felt like a thriller.", "It has been playing since Tuesday." },
		{ "🧦", "Kinda Chic", "Prove that socks with sandals are kinda chic", "I dropped soup on my shirt. Kinda chic, actually.", "It called my broken umbrella chic. I got rained on." },
		{ "🎒", "Whimsymaxxing", "Whimsymaxx my very boring backpack", "It has a tiny door now. Something lives there.", "The tiny door is locked and I need my homework." },
		{ "🛏️", "Snooze Negotiator", "Talk me out of the snooze button", "We agreed on one snooze. It kept its word.", "It is better at arguing than I am at seven." },
		{ "🧮", "Number Ninja", "Fight math problems like a ninja", "Seven times eight never saw me coming.", "The fractions fought back. I need a smaller belt." },
		{ "⏳", "Five More Minutes", "Tell me how long five minutes really is", "Turns out my five minutes is forty. Finally, some honesty.", "It said it would be ready in five minutes. That was Tuesday." },
		{ "📚", "Deadline Whisperer", "Move my deadline without anyone noticing", "It asked nicely and got two more days. Pure wizardry.", "It moved my deadline. In the wrong direction." },
		{ "🍇", "47 Grapes", "Edit 47 grapes into my hamster's cheeks", "I counted twice. It is 47. Science has no answer.", "I count 46. The whole group chat is fighting." },
		{ "🐹", "Hamster Principal", "What if a hamster ran your whole school?", "Recess is six hours and there are wheels.", "I got detention for not storing enough seeds." },
	},
	Uncommon01 = {
		{ "🥕", "Fridge To Dinner", "Make dinner from what's in my fridge", "Turned one carrot and some rice into a real meal.", "It called ketchup a vegetable. Bold." },
		{ "🍦", "Ice Cream Rescue", "Save my ice cream before it melts", "Rescued two scoops and one brave sprinkle!", "It rescued the cone and forgot the ice cream." },
		{ "🐿️", "Squirrel Bank", "Help squirrels remember their acorns", "Mr. Nibbles found all ninety acorns and tipped me one.", "A squirrel asked for a loan. I said yes. I am out of nuts." },
		{ "🍜", "Noodle Untangler", "Untangle the longest noodle ever", "One noodle, nine meters. We measured it with pride.", "Now my noodle is tangled around the app." },
		{ "🔋", "One Percent Mode", "Make one percent battery last all day", "Got home on one percent. I felt like a pilot.", "It saved power by turning off the screen. Forever." },
		{ "🥨", "Pretzel Yoga", "Learn yoga from a bendy pretzel", "I can touch my toes! The pretzel cried salty tears of joy.", "I am stuck. Please send the pretzel." },
		{ "🧾", "Receipt Detective", "Find the receipt I definitely kept", "Found it in the car door. Got my money back.", "It found every receipt except the one I need." },
		{ "🌮", "Taco Tilt Meter", "Warn me before my taco tips over", "Saved four tacos in one lunch. Hero software.", "It yelled TILT so loudly that I dropped the taco." },
		{ "🥗", "Fridge Note Lawyer", "Write a firm but kind office fridge note", "My yogurt has been safe for a week. Justice is delicious.", "Someone replied to my note with a longer note. It has chapters." },
		{ "📧", "Email Tone Fixer", "Make my grumpy email sound friendly", "It turned AS I SAID BEFORE into a lovely little poem.", "Every email now ends with nine smiley faces. My boss is worried." },
		{ "🥪", "Lunch Texts Back", "What if your lunch could text you back?", "My sandwich said good luck today. I cried.", "The soup left me on read." },
	},
	Uncommon02 = {
		{ "🐕", "Dog Dream Movies", "Show me what my dog is dreaming", "It was a movie about a ball. Then a sequel about the ball.", "The dog wants to direct the next one. He is very picky." },
		{ "🐈", "Clapping Cat", "Get a cat to clap after everything I say", "I said good morning. Standing ovation.", "He clapped when I dropped my lunch." },
		{ "😴", "Snore Translator", "Turn snores into beautiful poems", "My grandpa's snore was a poem about boats. We all clapped.", "My own snore just said 'pizza' eleven times." },
		{ "🐔", "Chicken Alarm", "Wake me up with a polite chicken", "It knocks, clucks softly, and offers toast. Perfect chicken.", "The chicken overslept. We both missed the bus." },
		{ "🕶️", "Cool Walk Coach", "Teach me to walk like a movie star", "A pigeon stepped aside for me. I have made it.", "I walked so cool that I missed the stairs." },
		{ "👵", "Grandma Chatbot", "Let my grandma pretend to be a chatbot", "Asked for code. Got soup advice. Better answer.", "She said she's busy and to ask again after her show." },
		{ "🦜", "Parrot Podcast", "Record a radio show with my parrot", "He interrupts all the guests and it is amazing.", "Forty episodes, and every one is about crackers." },
		{ "🎤", "Tiny Documentary", "Film a documentary about my lost sock", "The interview with the other sock broke me.", "Four episodes in and they still blame the dryer." },
		{ "📹", "Camera-On Rescue", "Fix my hair before my camera turns on", "I looked awake for the first time since spring.", "Great hair. Shame about the pajamas and the open curtain." },
		{ "🔇", "You're On Mute", "Tell people that they are on mute", "It has saved me four hundred times. This week.", "It told me I was on mute. I was just being quiet." },
		{ "🍓", "Fruit Drama", "Make a very dramatic TV show about fruit", "The mango walked out and the grapes gasped. All of them.", "My favorite pear left in episode two." },
		{ "🤖", "Robot Meets Robot", "Send my robot to a robot's job interview", "They said great question to each other for six hours.", "My robot got the job. I did not." },
		{ "💇", "Hair Speedrun", "What if your hair grew a meter a day?", "By Friday I was a carpet. A great carpet.", "My barber moved in with us." },
	},
	Starter05 = {
		{ "🦄", "Unicorn Parking", "Find a parking spot for my unicorn", "Shady, near the grass, and no horn scratches. Five carrots!", "My unicorn got a ticket for glitter in a no-glitter zone." },
		{ "📼", "Jupiter Black Box", "Find out what happened on Jupiter in 2011", "Forty minutes of screaming about keys. I believe it.", "I was four in 2011. Why is my voice on this tape?" },
		{ "🦉", "Night Owl Library", "Borrow bedtime books from an owl", "The owl whispers all the voices. Even the dragon.", "She charged me one mouse for a late book." },
		{ "👻", "Ghosted Again", "Follow up when nobody answers me", "They replied in an hour and even apologized.", "It followed up with my mother. Twice." },
		{ "🐧", "Penguin Post Office", "Send letters by sliding penguin", "My letter arrived cold, flat and right on time.", "My penguin stopped for fish. My birthday was last week." },
		{ "🦥", "Sloth Express", "Deliver pizza by very calm sloth", "It took nine hours and it was worth the wait.", "The pizza is now an antique." },
		{ "🐞", "Make No Mistakes", "Fix my whole app and make no mistakes", "It fixed the bug. I am scared to ask how.", "It made one mistake: listening to me." },
		{ "🦔", "Hedgehog Hair Salon", "Open a hair salon for hedgehogs", "Spiky is in this year. So is last year's spiky.", "I have run out of brushes and bandages." },
		{ "🦄", "Unicorn Startup Finder", "Spot the next billion-coin startup", "It pointed at a mirror. Best pep talk I ever got.", "It picked a lemonade stand with no lemons and a great logo." },
		{ "☁️", "Where Is The Cloud", "Show me where my cloud files really are", "It's a big room of humming boxes. I waved at mine.", "I looked up all day. My photos were not up there." },
		{ "🤖", "Interview Escape", "Confuse the robot in my job interview", "I answered everything with soup. I start Monday.", "It confused me back. I think I hired it." },
		{ "🐦", "Birds With Jobs", "What if birds had nine-to-five jobs?", "A pigeon fixed my taxes. Very professional.", "The owl only takes meetings at midnight." },
	},
	Starter06 = {
		{ "🏴‍☠️", "Bathtub Pirates", "Sail my bathtub across the seven seas", "We found treasure! It was the soap.", "My rubber duck took over the ship. I row now." },
		{ "🔩", "Extra Screw Finder", "Tell me where the leftover screw goes", "The shelf no longer leans. I feel powerful.", "It said the screw is decorative. It was not." },
		{ "📽️", "Movie Night Vote", "Pick a film before we all fall asleep", "We watched a whole movie instead of trailers.", "It picked a four hour one. At eleven." },
		{ "🗝️", "Secret Door Maker", "Hide a secret door behind my bookcase", "Pull the green book, twice. Oops, I told everyone.", "It is so secret that I can't find it either." },
		{ "🌋", "Floor Is Lava", "Make a map of my lava living room", "I crossed the whole house on four pillows and one brave cat.", "It marked my bed as lava too. I slept on a chair." },
		{ "🔥", "Cozy Room Planner", "Make my room feel like a film scene", "Two lamps and a rug later, I live in a movie.", "It wants forty candles. My landlord does not." },
		{ "🏹", "Marshmallow Knights", "Joust with marshmallow lances", "Soft, squishy and very noble. I am Sir Squish now.", "I ate my lance before round one." },
		{ "🔦", "Flashlight Theater", "Put on a shadow show with flashlights", "My rabbit shadow got a standing ovation!", "Every animal I make looks like a potato." },
		{ "🏢", "Open Office Bunker", "Design a quiet spot in a noisy office", "Four cardboard walls and a sign. I got a whole year of work done.", "Everyone came to ask how I got such a quiet spot." },
		{ "🧱", "Legacy Code Museum", "Give tours of code nobody dares touch", "The guide whispered so we wouldn't wake it. Stunning exhibit.", "I leaned on one line and the gift shop disappeared." },
		{ "🙃", "Upside Down House", "What if your house was upside down?", "I sleep next to a lamp now. Cozy, honestly.", "I miss the fridge. It is very far up." },
	},
	Epic01 = {
		{ "🎸", "Garage Band Finder", "Find a drummer who shows up on time", "She was early. We are not sure how to act.", "Found eleven bass players. Nobody needed one." },
		{ "🦕", "Dino Dentist", "Brush a long-neck dinosaur's teeth", "Took a ladder, three brooms and a lot of trust. Sparkling!", "She sneezed. I landed two towns away." },
		{ "🏎️", "Shopping Cart Derby", "Race turbo shopping carts at night", "My cart has one wobbly wheel and the heart of a champion.", "I won the race and forgot the milk." },
		{ "🥁", "Thunder Drummers", "Teach storm clouds to play drums", "Boom, boom, TSSS! The whole sky was in sync.", "They rehearsed at three in the morning. All of them." },
		{ "🦍", "Gorilla Wedding Cake", "Bake a ten-floor cake with a gorilla", "He placed the cherry with one gentle finger. I cried.", "He is a banana cake guy. Every floor was banana." },
		{ "📢", "Go Go Go Button", "Yell go, go, go while my toast is toasting", "The toaster has never worked this hard.", "It yelled at my grandpa on the stairs. He sped up." },
		{ "🐊", "Crocodile Car Wash", "Run a car wash with polite crocodiles", "They scrub, they rinse, they smile a LOT.", "They ate the sponge. Then the other sponge." },
		{ "🏆", "Gnome Mog War", "Host a mog war between two garden gnomes", "Gerald won by one hat. The crowd went silent.", "They have been staring at each other since June." },
		{ "🦆", "Rubber Duck Debugger", "Explain my bug to a very patient duck", "Halfway through I found it myself. The duck just nodded.", "The duck asked a question I still can't answer." },
		{ "🎤", "Pitch Night Volcano", "Pitch my idea in ten seconds or it erupts", "I said it's like toast, but online. The crowd went wild!", "It erupted at the word SYNERGY. Honestly, good volcano." },
		{ "🐦", "Not For Sale", "Buy the robot bird that is not for sale", "They said no four times. The bird said maybe.", "I offered a million. The shop now has a guard." },
		{ "🌟", "Same Guy Again", "Put the same actor in every single movie", "He plays the hero, the villain and the boat.", "He was also the popcorn. I had questions." },
		{ "🦖", "Dino Roommate", "What if a T. rex was your roommate?", "He can't reach the light switch, so I help. Friends.", "He ate the couch, then asked where to sit." },
	},
	Epic02 = {
		{ "🛸", "UFO Landing Pad", "Build a UFO landing pad on my roof", "Three visitors so far, and one left a thank-you jelly.", "They parked across my chimney." },
		{ "🌉", "Spaghetti Bridge", "Build a bridge out of spaghetti", "Held one toy truck and my big sister's hopes.", "It rained. We have soup now." },
		{ "🧗", "Giraffe Elevator", "Ride giraffes to the top of trees", "Smooth ride, great view, very long goodbye hugs.", "Mine stopped at floor two to eat floor three." },
		{ "🏰", "Jelly Castle", "Design a bouncy castle made of jelly", "The towers wobble when you laugh. I laughed all day.", "I moved in and slowly sank to the basement." },
		{ "🏙️", "Tiny Flat Planner", "Fit a whole life into 20 square meters", "The bed is a desk is a table. It works.", "The app found room for a piano. I have no piano." },
		{ "🏠", "Dream House Sketch", "Sketch the house I can't afford yet", "I open it every night. The stairs are perfect.", "It added a price tag. I closed the app." },
		{ "🌿", "Balcony Farm", "Grow dinner on a very small balcony", "One tomato. The best tomato of my life.", "The tomato cost me about ninety dollars." },
		{ "🎡", "Hamster Theme Park", "Plan a theme park for hamsters", "The big wheel is just their normal wheel. They love it!", "One hamster rode it four hundred times and wants a job." },
		{ "🛗", "Elevator Pitch Elevator", "An elevator that only moves if I pitch well", "Floor nine! I have never been so convincing.", "Stuck between floors. It wants to see a business plan." },
		{ "📈", "Up And To The Right", "Make every chart go up and to the right", "Even my nap chart is growing. The investors clapped.", "I turned the chart around and learned the truth." },
		{ "🌳", "Sky High Trees", "What if trees grew taller than planes fly?", "The pilot waved at a squirrel. The squirrel waved back.", "One leaf fell. It covered my school." },
	},
	Mythical01 = {
		{ "🧜", "Mermaid Karaoke", "Host karaoke night under the sea", "The crab did backup vocals. Goosebumps on my scales!", "All I heard was blub. Beautiful blub, but blub." },
		{ "🧞", "Genie Help Desk", "Answer calls from confused genies", "Helped a genie find his own lamp. He was in it.", "He granted me one wish: to stay on hold." },
		{ "🐉", "Dragon Driving School", "Teach a teenage dragon to fly safely", "She signaled, checked her tail and landed like a feather.", "He parked on a castle. The castle was not a parking lot." },
		{ "🔐", "Two-Factor Oracle", "Know which device the code went to", "It was the old tablet. It is always the old tablet.", "To open it, enter the code we sent you." },
		{ "🔮", "Crystal Ball Repair", "Fix a crystal ball that only shows cats", "I fixed it, but we all voted to go back to cats.", "Now it shows cats looking at crystal balls." },
		{ "🐺", "Werewolf Barber", "Trim werewolves before the full moon", "He cried happy howls. The fade is perfect.", "It all grew back in four minutes." },
		{ "🧠", "Brain Laser Show", "Show my brain during a math lesson", "Pyramids, lasers, a goose. Very accurate.", "The teacher asked to see it. The goose is famous now." },
		{ "🧙", "Wizard Hat Laundry", "Wash wizard hats without losing magic", "Clean, pointy and only slightly on fire.", "I mixed the colors. All the spells are pink now." },
		{ "🐉", "Boss Fight Calendar", "Turn my monthly review into a boss fight", "I beat it with three bar charts and a smile.", "The boss had a second phase. It was called next steps." },
		{ "🧙", "It Works On My Machine", "Make it work on everyone's machine too", "It mailed everyone my machine. Problem solved!", "Works on my machine. I am the only customer." },
		{ "🐉", "Pocket Dragons", "What if dragons came in pocket size?", "Mine toasts one marshmallow at a time. Perfect.", "I put him in the wash. He was not happy." },
	},
	Mythical02 = {
		{ "🗺️", "Get Lost On Purpose", "Plan a trip with no plan at all", "Best weekend of the year. I have no idea where.", "I got lost. That was the feature." },
		{ "🐦", "Pigeon Airline", "Open an airline run by pigeons", "First class is a nicer breadcrumb. I felt very fancy.", "The pilot saw a french fry and we turned around." },
		{ "☁️", "Cloud Sofa Shop", "Sell comfy sofas made of real clouds", "I sat down on Monday. It is Friday. No regrets.", "Mine started raining on movie night." },
		{ "🎨", "Gray Wall Fixer", "Put color on every gray wall in town", "Our street looks like someone lives here now.", "My white cat is no longer white." },
		{ "🛬", "Airport Sprint", "Get me from gate A1 to gate Z99", "Made it with two minutes left and one shoe untied.", "It sent me past the pretzels. That cost me four." },
		{ "🎏", "Kite City", "Build a town that hangs from kites", "Windy, wobbly, wonderful. My house has a tail.", "No wind today. We are all in a bush." },
		{ "🧭", "Lost Island Finder", "Find islands that keep moving around", "Found Wobble Island twice. It waved both times.", "The island was behind me the whole time, giggling." },
		{ "🎻", "Wind Orchestra", "Teach the wind to play the violin", "The storm symphony gave me chills. Also actual chills.", "It played through my window, and then took my window." },
		{ "🛫", "Launch Day Control Tower", "Land my app launch without any panic", "Smooth landing! Only one tiny fire, and it was decorative.", "We launched on a Friday. The tower begged us not to." },
		{ "🧳", "Work From Anywhere", "Find me a desk on a beach with good wifi", "My keyboard has sand in it, and I regret nothing.", "A seagull joined my call and had better ideas than me." },
		{ "🐌", "Fastest Snail", "What if a snail moved at light speed?", "He circled the planet before I said go.", "He delivered my letter last week. I wrote it today." },
	},
	Mythical03 = {
		{ "🐧", "Penguin Disco", "Throw a disco for a hundred penguins", "They all slid in on their bellies. Best entrance ever.", "They ate the snacks, the ice and my left mitten." },
		{ "🌠", "Shooting Star Drums", "Play drums on falling stars", "Every boom made a wish come true. I wished for more booms.", "I hit one too hard and now it is Tuesday twice." },
		{ "🌌", "Aurora Chaser", "Drive me to where the sky lights up", "Green sky at two in the morning. Worth it.", "Clouds. Only clouds. Very pretty clouds." },
		{ "🎭", "Ringtone Musical", "Turn my ringtone into a Broadway musical", "Somebody called and the whole bus clapped.", "I can't pick up until the second act ends." },
		{ "🔦", "Flashlight Theater", "Put on a play with shadow puppets", "My rabbit got a standing ovation from my sock drawer!", "My scary dragon looked like a very polite mitten." },
		{ "🌃", "Night Light Painter", "Paint the dark with glowing colors", "My ceiling is now a purple ocean. I sleep in a boat.", "I painted a door and walked into it." },
		{ "🧣", "Scarf For The Moon", "Knit a scarf long enough for the moon", "It fits! The moon looks so cozy up there.", "I ran out of yarn at the clouds. A goose wears it now." },
		{ "🦉", "Owl Radio", "Run a radio show for owls at night", "Our top hit is called Hoo. All our hits are called Hoo.", "One caller just stared at me through the radio." },
		{ "🌃", "Night Mode For Real Life", "Turn on dark mode for the whole outside", "The sun is now a tasteful dark gray. My eyes thank you.", "Someone switched it back to light mode at noon. Monster." },
		{ "🎛️", "Vibe Check Machine", "Check the vibe of my code before I ship", "It said the vibe is immaculate and the tests are missing.", "Vibe: suspicious. It would not say anything else." },
		{ "🎶", "Hometown Anthem", "Write a smooth song about my tiny town", "We have one bench and now it has a saxophone solo.", "The mayor plays it at every red light. We have one." },
		{ "🔊", "Sun Volume", "What if you could hear the sun?", "It sounds like the biggest drum there is.", "It is loud. It has been loud this whole time." },
	},
	Mythical04 = {
		{ "🐿️", "Acorn Bank", "Open a savings bank for squirrels", "My squirrel is very responsible. He has a tiny briefcase.", "They buried the whole bank in the park." },
		{ "💌", "Letter To My Dog", "Mail my dog a letter every day", "He read it with his nose and wagged for an hour.", "He ate the letter. Then the stamp. Then the mailbox." },
		{ "🎙️", "Voice Note Archive", "Keep the voice notes I never want to lose", "I listened to my grandmother laugh. Thank you.", "It also kept the ten minute pocket recording." },
		{ "🎂", "Age Announcer", "Announce my age after everything I do", "He made toast. He is eleven years old. Chills.", "It told everyone my dad's age. He went to bed." },
		{ "🎂", "Birthday Rescue", "Remember birthdays the day before", "I am now known as the thoughtful one.", "It reminded me of my own. I was surprised." },
		{ "🧦", "Sock Time Machine", "Send my socks back to last week", "They came back clean! Science is amazing.", "One is stuck in last Thursday. I wave to it." },
		{ "🌞", "Jar Of Sunshine", "Save a sunny day in a jar", "Opened it during a storm. Got a tan in my pajamas.", "My jar had a cloud in it. It rained on my toast." },
		{ "📼", "Old Playlist Finder", "Find the songs I loved at fifteen", "I knew every word. My coworkers know that too.", "Some of these should have stayed lost." },
		{ "📝", "Note To Future Coder", "Explain my old code to me in a year", "Past me left a joke and a map. I could cry.", "The note just says SORRY. Past me knew." },
		{ "🗃️", "To-Do List Archaeology", "Dig up the oldest thing on my to-do list", "Buy milk, from nine years ago. I finally did it!", "Under the oldest list was another list. It goes very deep." },
		{ "🥤", "Very Careful Juice Bar", "Open a covid-conscious lesbian juice bar", "Best smoothies in town, and the air is cleaner than a hospital.", "Every window is open. My smoothie left without me." },
		{ "⏸️", "One Second Pause", "What if time stopped for one second?", "I used mine to fix my hair. Nobody knows.", "I blinked and missed it." },
	},
	Mythical05 = {
		{ "🐌", "Snail Grand Prix", "Host the world's slowest car race", "Edge of my seat for nine hours. Gary won by an eyeball!", "Everyone stopped for lettuce on lap one." },
		{ "🎳", "Planet Bowling", "Go bowling with the planets", "Strike! Pluto says he had the best day of his life.", "Jupiter does not fit in the ball return." },
		{ "🛝", "Slide Down A Rainbow", "Build a slide down the whole rainbow", "I went in through red and came out through giggles.", "My pants are seven colors now." },
		{ "🥏", "Space Frisbee", "Throw a frisbee all the way around Earth", "It came back in an hour with a postcard!", "It came back on Thursday and bonked my sandwich." },
		{ "🧲", "Marble Magnet", "Call back every marble I ever lost", "Two hundred marbles rolled home. It was very emotional.", "They all came at once. I live on the couch now." },
		{ "🚄", "Night Train Planner", "Cross a continent while I sleep", "Woke up in another country with coffee.", "The man in the lower bunk sings." },
		{ "🛌", "Sleepmaxxing Pro", "Sleepmaxx so hard that I wake up in spring", "Best nap of my life. What year is it?", "I overslept my own sleepmaxxing class." },
		{ "🏁", "Desk Grand Prix", "Race toy cars across the whole office", "Accounting won. Nobody saw that coming.", "Turn four is somebody's keyboard." },
		{ "🔄", "Pivot Pinball", "Bounce my startup to a brand new idea", "We went from socks to satellites in one afternoon!", "We pivoted so often that we are back at socks." },
		{ "🛰️", "Feature Creep Tracker", "Watch one small feature grow all by itself", "It started as a button. It has its own moon now.", "I asked for a clock. It does weather, taxes and jazz." },
		{ "🔮", "Heaviest Marble", "What if a marble weighed as much as Earth?", "I dropped it once. The floor remembers.", "My pocket has its own moon now." },
	},
	Mythical06 = {
		{ "🛏️", "Bed Submarine", "Turn my bed into a submarine", "I saw a whale at bedtime. It said good night first!", "There is a crab under my pillow and he pays no rent." },
		{ "🏕️", "Couch Camping", "Go camping behind the couch", "Found marshmallows AND the TV remote. Best trip ever.", "A wild cat attacked our tent. She lives here." },
		{ "🍟", "Fry Defense System", "Protect my fries at the table", "Zero fries lost. Some friends lost.", "It set off an alarm in a quiet restaurant." },
		{ "🪂", "Pillow Parachute", "Float to breakfast on a pillow", "Landed right next to the pancakes. Perfect score!", "I landed in the pancakes." },
		{ "🐑", "Sheep Traffic Lights", "Direct the sheep I count at night", "Very orderly. I was asleep by sheep number four.", "Sheep nine honked at me. Now I am wide awake." },
		{ "🐪", "Very Strange Camel", "Put a very strange camel on my roof", "Nobody can explain him. Property value went up.", "He stares at me through the skylight." },
		{ "🌛", "Moon Hammock", "Hang a hammock from the moon", "Gentle swings and a great view of my own house!", "I dropped my book and it is still falling." },
		{ "🛎️", "Butler For A Day", "Give me a butler with dry humor", "He called my outfit brave. I changed.", "He has started sighing before I speak." },
		{ "🧘", "Inbox Zero Garden", "A calm garden that grows as my inbox empties", "Inbox zero! One flower bloomed, and I sat very still.", "Someone replied to all. The garden is gone." },
		{ "🛋️", "Weekend Defender", "Guard my weekend from work messages", "It told my phone I was a cloud. Best Saturday in years.", "It guards so well that I missed my own birthday party." },
		{ "☁️", "Cloud Walk", "What if you could stand on a cloud?", "Soft, quiet, and the view is unreal.", "Mine started raining. I was the rain." },
	},
	Legendary01 = {
		{ "🧀", "Moon Cheese Mine", "Dig for rare cheese on the moon", "Struck a vein of pure cheddar! The crackers are on their way.", "It is ALL cheese. I have eaten my tunnel." },
		{ "👨‍🚀", "Astronaut Laundry", "Dry space socks on Saturn's rings", "Dry in six seconds and they smell like stardust.", "One sock is in orbit. I see it every ninety minutes." },
		{ "🌕", "Moon Night Light", "Give the moon a dimmer switch", "Set it to Cozy Glow. The owls sent a thank-you card.", "I leaned on the switch, and the ocean got confused." },
		{ "🚀", "Rocket Lunch Truck", "Sell tacos from a flying rocket", "Order up! And up, and up, and up.", "The salsa left the atmosphere without me." },
		{ "🦘", "Moon Kangaroo Games", "Host the high jump on the moon", "New record: she has not come down yet!", "The judges are still looking up. So is lunch." },
		{ "📡", "Signal From Nowhere", "Answer the strange signal from space", "It asked how we were. Nobody was ready.", "It was an ad. It came from very far away." },
		{ "🌍", "Planet Polisher", "Shine up dusty old planets", "I can see my face in Neptune. I look great.", "I wiped off a ring. Does anyone have a spare ring?" },
		{ "🎳", "Crater Bowling", "Go bowling with friendly asteroids", "STRIKE! Ten comets down in one roll.", "My ball comes back in seventy-six years." },
		{ "💸", "Moon Investor Brunch", "Serve pancakes to very serious investors", "They invested in the syrup. We are a syrup company now.", "They loved the pancakes and asked how those will scale." },
		{ "🌑", "Zero Gravity Budget", "Keep my budget from floating away", "I caught it by the snack section. That is where it always goes.", "The budget is fine. It is just in a higher orbit now." },
		{ "🧀", "Cheese Moon", "What if the moon was made of cheese?", "The astronauts came back with crackers.", "There is a bite missing. All mice deny it." },
	},
	Legendary02 = {
		{ "🐋", "Whale Choir Tour", "Take a whale choir on a world tour", "Sold out in five oceans. The low notes moved my boat.", "Their tour bus is a very sad puddle." },
		{ "🦑", "Giant Squid Artist", "Give a giant squid eight paintbrushes", "She painted the whole reef before lunch. Masterpiece!", "She ran out of paint and used ink. On me." },
		{ "🏝️", "Turtle Island Taxi", "Ride an island on a turtle's back", "Slow, sunny, and the palm tree has cup holders.", "He dives when he is hungry. Bring a snorkel." },
		{ "🚢", "Shipwreck Radio", "Tune in to old shipwreck messages", "One captain just wanted to talk about soup.", "Mostly static and one very polite ghost." },
		{ "🦀", "Crab Construction Co", "Build a sand city with crab workers", "Skyscrapers! And every door opens sideways.", "High tide was not in the plan." },
		{ "🌊", "Deep Quiet", "Find the quietest place in the ocean", "I heard my own thoughts. Good ones, too.", "A whale asked me to keep it down." },
		{ "💎", "Deep Sea Jeweler", "Sell shiny crowns to fancy lobsters", "He looked in the mirror and pinched himself. Then me.", "They pay in bubbles. My bank said no." },
		{ "🌊", "Tide Remote Control", "Get a remote control for the waves", "Paused a wave and drew a smiley face on it. Best day ever.", "I sat on the remote. Sorry about the beach." },
		{ "🌊", "Deep Dive Meeting", "Hold a deep dive meeting in the actual deep", "Everyone kept it short, because of the air. Best meeting ever.", "Let's circle back, said the shark. We did not circle back." },
		{ "🧊", "Tip Of The Iceberg", "Show how big a quick little fix really is", "It showed me the rest of the iceberg. I took a long walk.", "Just a tiny fix, I said. I am a penguin's coworker now." },
		{ "🛁", "Ocean Plug", "What if someone pulled the ocean's plug?", "Found nine ships and my lost beach ball.", "The whales would like a word." },
	},
	Exotic01 = {
		{ "🌪️", "Tornado Tidy-Up", "Train a tornado to clean my house", "Three seconds, and everything is sorted by color!", "Very clean. Also, where is my house?" },
		{ "❄️", "Snowflake Tailor", "Design every snowflake by hand", "Made one with tiny bunnies. It landed on my nose.", "I made two the same and got a stern letter from winter." },
		{ "🌞", "Sunrise Director", "Direct the most dramatic sunrise ever", "Take four was perfect. The sun even winked.", "The sun wants its name first in the credits." },
		{ "⚡", "Bottled Lightning", "Charge my phone with one lightning bolt", "Full battery in a thousandth of a second.", "My phone is now also a toaster." },
		{ "🌦️", "Weather Bargain", "Trade my sunny Monday for the weekend", "Swapped with a man in Oslo. Fair deal.", "He wants his sun back." },
		{ "🍭", "Candy Weather Machine", "Make it rain lollipops on Fridays", "I opened my umbrella upside down. Genius move.", "Jawbreaker hail. Please wear a helmet." },
		{ "🦚", "Peacock Fireworks", "Launch fireworks from peacock tails", "He took a bow after the big finish. What a pro.", "He only performs if you clap first. For an hour." },
		{ "🌳", "Walking Forest Guide", "Lead a parade of walking trees", "The oak waved its branches, and a squirrel held on tight!", "A birch stepped on my foot and told me to leaf." },
		{ "🌩️", "Server Weather Report", "Forecast when the servers will have a storm", "Light showers of errors, clearing by lunch. Spot on!", "It said sunny. I am standing in a warning-light hurricane." },
		{ "🚦", "Decision Traffic Light", "Help a big team pick one single color", "We chose blue in under a year. A new company record.", "The light is green, but we formed a group to discuss green." },
		{ "🎈", "Gravity Break", "What if gravity took a one minute break?", "Best minute ever. My cereal is still up there.", "Second sixty-one was a bit rude." },
	},
	Exotic02 = {
		{ "🕺", "Robot Dance Trend", "Teach robots the dance everyone is doing", "Forty robots, one dance, zero missed beats.", "They learned it. They will not stop." },
		{ "🦾", "High Five Machine", "Build a robot that gives perfect high fives", "The sound was so crisp that a bird saluted.", "It is stuck on high seven. My hand is confused." },
		{ "🕰️", "Dinosaur Time Taxi", "Pick up dinosaurs with a time machine", "The triceratops sat in the back and loved the radio.", "The T-rex can't reach the seat belt. We talked about it." },
		{ "🎩", "Robot Magician", "Make a robot pull itself out of a hat", "It vanished, came back and sawed a toaster in half!", "It turned my homework into a dove. My teacher said no." },
		{ "🧩", "Living Puzzle", "Make a jigsaw puzzle that solves itself", "The pieces hugged at the end. I got a bit teary.", "The last piece ran away to see the world." },
		{ "🦝", "Raccoon Manager", "Make a raccoon employee of the month", "He works nights and the bins have never been cleaner.", "He gave himself a raise. In sandwiches." },
		{ "🍳", "Robot Breakfast Chef", "Let twelve robots cook one egg", "One stirred, one salted, ten clapped. The egg was perfect.", "They held a meeting about the egg. I had cereal." },
		{ "🎮", "Giant Claw City", "Move real houses with a claw machine", "I put my school next to the ice cream shop. You're welcome.", "The claw dropped my house. It always drops it!" },
		{ "🦾", "Robot Intern Training", "Teach a robot intern how to use the printer", "It fixed the printer! Nobody has ever fixed the printer.", "The robot and the printer are friends now. They laugh at us." },
		{ "📛", "Name Badge Factory", "Give everyone in the office a fancy title", "I am now Senior Vice Wizard of Snacks. Mom is so proud.", "We have nine chiefs and one person who does the work." },
		{ "🤖", "Bored Robots", "What if robots got bored of their jobs?", "My vacuum paints now. It's pretty good.", "My toaster quit to find itself." },
	},
	Astronomical01 = {
		{ "🍩", "Black Hole Donuts", "Bake donuts with real black holes inside", "The hole ate the box, the table and my worries.", "I was told not to look into the donut. I looked." },
		{ "☄️", "Comet Hair Salon", "Style the tails of passing comets", "She left with beach waves and comes back in 2061.", "He moved during the trim. That is a whole new comet." },
		{ "🌟", "Star Retirement Plan", "Plan a graceful exit for an old star", "Ten billion years of service. Lovely speech.", "The farewell was brighter than expected." },
		{ "👽", "Alien Food Critic", "Cook dinner for picky aliens", "They gave my spaghetti nine tentacles up!", "They ate the plates and said the pasta was a nice napkin." },
		{ "💍", "Saturn Hula Hoop", "Win a hula hoop contest with Saturn", "She has had four billion years of practice, and I came SECOND.", "Jupiter tried it. There was a small incident." },
		{ "🔭", "Backwards Telescope", "Let aliens see what I had for lunch", "They wave every day at noon. My sandwich is famous.", "They sent notes about my lunch. Harsh notes." },
		{ "🛸", "Galaxy Lost Luggage", "Return suitcases to far-off planets", "Found a bag from Mars with nine left shoes. He was so happy!", "One suitcase opened up and had a smaller me inside." },
		{ "🏀", "Asteroid Dunk Contest", "Dunk asteroids through Saturn's rings", "I floated for eleven minutes. Best dunk in the galaxy!", "The ball is a moon now. People live on it." },
		{ "📦", "Out For Delivery Forever", "Track a package that is always almost here", "It visited eleven planets and sent a photo from each.", "It says delivered. To whom? TO WHOM?" },
		{ "🍽️", "Free Lunch Detector", "Find out if a free lunch really exists", "Found one! It came with a very long presentation.", "There is leftover pizza, and a survey. There's always a survey." },
		{ "🍕", "Planet Crust", "What if Earth was shaped like a pizza?", "I live on the crust. Quiet neighborhood.", "Somebody ate Tuesday's time zone." },
	},
	Astronomical02 = {
		{ "🎨", "Paint by Planets", "Mix new colors out of whole planets", "Mars plus Neptune is called Sleepy Violet. I love it!", "I dropped the brush. The Milky Way has a mustache." },
		{ "🎥", "Bad Luck Director", "Find the director behind all my bad luck", "He was in the sky with a headset. We talked.", "He said the rain scene needs one more take." },
		{ "💫", "Wish Fine Print", "Read the terms before I make a wish", "Turns out wishes expire. Good to know.", "I read the terms and missed the star." },
		{ "📷", "Universe Class Photo", "Take a class photo of every planet", "Say cheese! Pluto was so happy to be invited.", "Uranus was lying on its side in every shot." },
		{ "🌠", "Wish Sorting Office", "Sort a million wishes before bedtime", "Ninety percent ponies. I approved every one.", "Somebody wished for more wishes, and the machine fainted." },
		{ "🎆", "Supernova Slow Motion", "Film an exploding star in slow motion", "Worth the wait! Frame nine billion is my wallpaper.", "I blinked." },
		{ "🧊", "Ice Comet Rink", "Skate across a comet's icy tail", "I did a triple spin past Venus, and she clapped!", "No brakes. Currently passing Jupiter. Send cocoa." },
		{ "🛌", "Nebula Mattress Store", "Sell beds stuffed with fresh nebula", "I slept so well that I woke up in a different galaxy.", "My pillow became a star, and now it is too bright to nap." },
		{ "🔭", "Big Picture Telescope", "Help me see the big picture at work", "I saw it! It is mostly emails, but in a lovely spiral.", "I zoomed out too far and now I work in another galaxy." },
		{ "🖼️", "Make The Logo Bigger", "Make the logo big enough to please everyone", "It covers four planets. The client says we are getting close.", "Can it be bigger AND smaller? They asked. I took a nap." },
		{ "💡", "Sun Switch", "What if someone switched off the sun?", "Eight minutes of normal, then the best stars ever.", "Who touched it? Nobody move." },
	},
	Celestial01 = {
		{ "🎹", "Milky Way Piano", "Play the Milky Way like a piano", "Every key is a sun! I played a lullaby and Mars yawned.", "The low notes are nine light-years away. Tough on the arms." },
		{ "🎺", "Thunder Trumpet", "Wake up the sky with a giant trumpet", "The clouds sat up straight and saluted!", "I woke the North Star. She is not a morning star." },
		{ "👑", "Queen of the Night Sky", "Pick a crown for the evening sky", "She chose the one with nine moons. Very classy.", "Now she makes me bow every time it gets dark." },
		{ "💃", "Midnight Ballet", "Stage a ballet with no lights at all", "Nobody saw it. Everyone felt it.", "The front row got kicked." },
		{ "💌", "Letters to the Sun", "Send postcards to the sun and back", "It wrote back! My eyebrows are fine, thanks for asking.", "The reply came as toast." },
		{ "🎼", "Planet Mood Music", "Write a theme song for every planet", "Saturn's is a slow waltz with a lot of rings in it.", "Mercury's song is over before you press play." },
		{ "🌙", "Moon Aura Boost", "Give the moon more aura than the sun", "It rose slowly and said nothing. Legendary.", "Now the sun shows up late to look cool." },
		{ "🔔", "Bell of Good Mornings", "Ring one bell to wake every world", "Ten thousand planets said good morning. In harmony!", "One planet hit snooze and it is still night there." },
		{ "🎼", "Hold Music Symphony", "Turn hold music into a real masterpiece", "I hung up by accident and called back for the finale.", "Your call is important to us, sang the choir. For six hours." },
		{ "🔔", "Notification Orchestra", "Tune all my notifications into one song", "My inbox is in C major. I finally look forward to Mondays.", "The drum solo was my whole family chat waking up." },
		{ "🌠", "Caught A Star", "What if you caught a real falling star?", "Turns out it was tiny. And very polite.", "It granted my wish and burned my glove." },
	},
	Celestial02 = {
		{ "🐻", "Constellation Editor", "Draw better lines between the stars", "Finally one that looks like what it's called.", "I drew a chair. Sailors are furious." },
		{ "⛵", "Solar Wind Sailing", "Sail a ship on wind from the sun", "Past Venus by breakfast! The crew is three brave geese.", "No wind on Tuesday. We played cards near Mars." },
		{ "🏇", "Comet Rodeo", "Ride a wild comet for eight seconds", "I held on for nine! My hat is still in orbit.", "I let go at two. Hello from Neptune." },
		{ "🎿", "Milky Way Ski Trip", "Ski down the side of a galaxy", "Fresh stardust, no lines, and hot cocoa at the core!", "The ski lift takes four hundred years." },
		{ "🦢", "Aurora Curtain Shop", "Hang northern lights in my window", "Green waves at bedtime. My plants started dancing.", "My neighbor thinks I have a very fancy microwave." },
		{ "🚁", "Cloud Nine Airport", "Run the airport on Cloud Nine", "Everyone who lands here is SO happy. It is in the name!", "Cloud Eight keeps calling to complain." },
		{ "🏆", "Star Olympics", "Host the Olympics for constellations", "The archer won archery. Nobody was surprised, everyone cried.", "The crab ran the hundred meters sideways. Twice." },
		{ "🗺️", "Treasure Map of Heaven", "Hide treasure among the stars", "X marks the spot, and the spot was a star shaped like an X!", "The map is life-size. I can't fold it." },
		{ "🎢", "Startup Rollercoaster", "A ride that feels like running a startup", "Up, down, sideways, free snacks. Painfully realistic.", "Halfway through, they were still building the track." },
		{ "🧗", "Ladder Of Success", "Build a career ladder that isn't wobbly", "Made it to the top! It's a nice view of the next ladder.", "Step three is a trust fall. Nobody warned me." },
		{ "🌍", "Earth Brakes", "What if Earth stopped spinning for a second?", "My hat is in another country. Ten out of ten.", "Please wear a seat belt on your planet." },
	},
	Improbable01 = {
		{ "🥚", "Which Came First", "Ask the first chicken about the first egg", "She told me the answer. I promised not to tell.", "The egg gave a different story. This goes deep." },
		{ "🧦", "Sock Dimension", "Visit the world where lost socks go", "They have a city! My blue sock is a judge now.", "I went in with two shoes and came back with one." },
		{ "🐈", "Cat Box Mystery", "Check if the cat is in the box", "The cat is in the box, out of the box and on the box!", "I opened the lid and she was wearing MY coat." },
		{ "👀", "Mirror Swap Day", "Trade places with my reflection", "He did my homework backwards and got an A!", "He won't trade back. Hello from the bathroom." },
		{ "🍋", "Lemons to Anything", "Turn lemons into anything but lemonade", "I got a bicycle, a hat and a very sour kitten.", "I asked for lemonade as a joke. It is not speaking to me." },
		{ "🧲", "Good Luck Magnet", "Build a magnet that attracts good luck", "Found eleven four-leaf clovers stuck to my forehead!", "It also attracts spoons. So many lucky spoons." },
		{ "🃏", "Coincidence Engine", "Arrange one perfect coincidence", "Met my old teacher on a mountain. In Peru.", "Met my landlord on a mountain. In Peru." },
		{ "👤", "Invisible Meeting", "Hold a meeting nobody has to attend", "Best attended meeting we never had.", "Someone still asked for the notes." },
		{ "🐞", "It's Not A Bug", "Turn every bug into a planned feature", "My app runs backwards now, and I charge extra for it.", "It called a kitchen fire a warm new welcome screen." },
		{ "🧬", "Estimate Multiplier", "Turn my guess into how long it really takes", "I said two days. It laughed gently and wrote two months.", "It estimated itself. It should be done next century." },
		{ "🧼", "Zero Friction", "What if the world had no friction?", "I pushed off one wall on Monday. Still going.", "I can't open this jar. Nobody can." },
	},
	Improbable02 = {
		{ "⏳", "Extra Hour Machine", "Add one secret hour to every day", "I spent it eating pancakes with my dog. Ideal hour!", "I used the extra hour to look for the extra hour." },
		{ "📆", "Longer Weekend", "Hide a third day in the weekend", "Nobody at work noticed. I am very rested.", "I told one person. Now it's a meeting." },
		{ "📰", "Tomorrow's News", "Read tomorrow's paper before breakfast", "Brought an umbrella. Looked like a genius.", "It spoiled the final. And my lunch." },
		{ "🦖", "Dino Pen Pal", "Swap letters with a real T-rex", "Dear friend, ROAR. It is the nicest letter I ever got!", "His handwriting is terrible. You know why." },
		{ "🌅", "Rewind Button", "Rewind the best moment of my day", "I watched my dog catch that ball sixty-one times.", "I rewound too far, and now I like mashed peas again." },
		{ "🧓", "Future Me Hotline", "Call myself from the future", "Future me is nice, has a boat, and says floss.", "He hung up on me. I will remember this." },
		{ "🍞", "Never-Ending Sandwich", "Make a sandwich that never ends", "I am on bite nine thousand and it is still delicious!", "I would like to talk to someone about dessert." },
		{ "🐇", "Late Rabbit Helper", "Help a late rabbit get there early", "He was early for the first time ever, and wept into his watch!", "He got there before he left. Now there are two of him." },
		{ "🔁", "Monday Skipper", "Skip Monday and start the week at Tuesday", "Glorious! Now Tuesday feels a little like Monday, though.", "The skipped Mondays all arrived at once. It was a long day." },
		{ "↩️", "Undo Send For Real Life", "Take back what I said to the waiter", "He said enjoy your meal. I never said you too. Bliss.", "I undid the wrong thing, and now I have never met my dentist." },
		{ "🛋️", "Saturday Forever", "What if every single day was Saturday?", "Day four hundred. Still in pajamas.", "The mail has not come in a year." },
	},
	Transcendental01 = {
		{ "🔵", "Bubble Universe", "Blow a bubble with a universe inside", "They have tiny cities and they named a star after me!", "My cat popped it. We don't talk about it." },
		{ "🎲", "Rules of Everything", "Write the rulebook for a new universe", "Rule one: gravity is polite. It works so well!", "I forgot to add Tuesdays. They are quite upset." },
		{ "📖", "Book of All Stories", "Open a book with every story in it", "I am in chapter nine, and I am very brave in it!", "I lost my page. It is infinite. I started over." },
		{ "🌱", "Grow a Galaxy", "Plant one seed and grow a galaxy", "It sprouted! Four planets already, and one has puppies.", "I forgot to water it, and now it is a desert with rings." },
		{ "⏳", "Usage Limit Sprint", "Finish my app before I hit the limit", "Shipped with one message left. Pure cinema.", "I spent my last message saying thank you." },
		{ "📦", "Infinite Storage Box", "Fit everything I own into one box", "My flat is empty and I feel enlightened.", "I also fit inside. Please open the box." },
		{ "🧠", "Idea Factory", "Build a machine that invents ideas", "It invented a better machine, and they are best friends.", "Its first idea was a nap. The factory is closed." },
		{ "🌀", "Wormhole Mailbox", "Mail a letter through a wormhole", "It arrived before I wrote it. Very fast service!", "I got a letter back from me. I misspelled my own name." },
		{ "🌐", "Universe Terms And Conditions", "Read the fine print of the whole universe", "Page nine billion says to be kind. Worth the read.", "I scrolled down and pressed agree. What did I agree to?" },
		{ "🧠", "Shower Thought Vault", "Save the genius ideas I have in the shower", "It saved one! Why is it called a building if it's built?", "My best idea ever, and it wrote down: shampoo." },
		{ "🔍", "Cosmic Zoom Out", "What if the whole universe was one pixel?", "I zoomed out and saw somebody's desktop. Nice wallpaper.", "It was a dead pixel. We should talk." },
	},
	Transcendental02 = {
		{ "🎇", "Big Bang Replay", "Throw a party like the Big Bang", "Loud, bright, and everything came out of nowhere. Superb!", "It is still expanding, and we are out of chairs." },
		{ "🤖", "Robot That Builds Robots", "Build a robot who dreams up robots", "Generation nine made me a sandwich shaped like me!", "They held a family reunion in my garage. All of them." },
		{ "🎵", "Song of Everything", "Compose a song the whole universe hums", "The stars hummed, the sea hummed, even my toaster hummed!", "It has been stuck in my head since the dawn of time." },
		{ "🏅", "Quiet Heroes Award", "Thank the people nobody thanks", "Our night cleaner got a standing ovation.", "It thanked me for using the app. Too easy." },
		{ "💡", "Light Switch of Stars", "Turn every star on with one switch", "Click! Best thing I have ever done with one finger.", "Who turned it off? WHO TURNED IT OFF?" },
		{ "🧸", "Planet of Plushies", "Create a planet made of soft toys", "Soft mountains! I fell down one on purpose, eleven times.", "The rain is stuffing, and I can't find my shoes." },
		{ "🎻", "Orchestra of Worlds", "Conduct one hundred singing planets", "They all came in on time, even that big shy gas giant!", "Planet forty-two only knows one song. It's a good one." },
		{ "🌈", "Endless Rainbow Road", "Build a rainbow road with no end", "I have been skipping for a week and I feel fantastic!", "I asked how far to the end. The rainbow laughed." },
		{ "🏁", "Actually Finished Button", "Make a project be done, truly done", "I pressed it and heard birds. Is this what done feels like?", "It says done. A tiny voice added: version two starts now." },
		{ "🥂", "Work-Life Balance Beam", "Balance a whole career and a nice long nap", "Ten out of ten landing. The judges were also napping.", "I leaned toward the nap. I regret nothing." },
		{ "🔢", "Count To Infinity", "What if you counted all the way to infinity?", "I'm on nine. I feel good about this.", "I lost count and had to start over." },
	},
}

local Ideas = {}

-- By app: Ideas.For.Starter01 is the list for that app.
Ideas.For = {} :: { [string]: { Idea } }
Ideas.List = {} :: { Idea }

local LOW_STARS = { 3, 2, 3, 1 }
for appId, rows in LISTS do
	local list: { Idea } = {}
	for i, row in rows do
		local id = `{appId}_I{i}`
		local seed = i * 7
		for _, letter in { id:byte(1, -1) } do
			seed += letter
		end
		local idea: Idea = {
			Id = id,
			Of = appId,
			Icon = row[1],
			Name = row[2],
			Prompt = row[3],
			Reviews = {
				-- About one review in three has five stars, the same as for the first apps.
				{ Id = id .. "_R1", Author = AUTHORS[seed % #AUTHORS + 1], Stars = if i % 3 == 0 then 4 else 5, Text = row[4] },
				{ Id = id .. "_R2", Author = AUTHORS[(seed + 13) % #AUTHORS + 1], Stars = LOW_STARS[i % #LOW_STARS + 1], Text = row[5] },
			},
		}
		table.insert(list, idea)
		table.insert(Ideas.List, idea)
	end
	Ideas.For[appId] = list
end

local byId: { [string]: Idea } = {}
for _, idea in Ideas.List do
	byId[idea.Id] = idea
end

function Ideas.Get(ideaId: string?): Idea?
	return if ideaId then byId[ideaId] else nil
end

-- A random prompt for an app, never the one it showed last. Nil means the app's own first prompt.
function Ideas.Pick(appId: string, last: string?, rng: Random): string?
	local list = Ideas.For[appId]
	local index = rng:NextInteger(0, #list)
	if index == 0 and not last then
		index = 1
	end
	local pick = list[index]
	if pick and pick.Id == last then
		pick = list[index % #list + 1]
	end
	return if pick then pick.Id else nil
end

return table.freeze(Ideas)
