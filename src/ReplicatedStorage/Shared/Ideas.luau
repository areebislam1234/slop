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
	"PixelPickle", "CaptainNoodle", "GiggleGoose", "MoonMuffin", "TurboTurtle", "WaffleKnight", "SirBounceALot", "CosmicCarrot",
	"FuzzyRocket", "JellyJuggler", "PuddlePirate", "NapChampion", "ZigZagZebra", "CookieCadet", "SparkleSprout", "RobotRaccoon",
	"BananaBard", "DizzyDolphin", "MarbleMayor", "PopcornPilot", "SneakyPancake", "WigglyWizard", "BlinkyBat", "SnackAttackMax",
	"TinyTuba", "OopsieDaisy", "LemonLlama", "GalaxyGecko", "BubbleBaron", "KazooQueen", "MuddyBoots", "SleepySloth7",
}

-- { icon, name, prompt, a happy review, a goofy complaint }
local LISTS: { [string]: { { string } } } = {
	Starter01 = {
		{ "🥣", "Cereal Forecast", "Forecast storms in my cereal bowl", "It warned me about a milk tsunami. I saved every last marshmallow.", "It said sunny and I got soggy. My spoon wants a refund." },
		{ "🍌", "Banana Phone", "Turn my banana into a phone", "I called my lunchbox and it picked up on the first ring!", "Great calls, but I got hungry and ate my phone." },
		{ "🧀", "Cheese Radar", "Find the cheese hiding in my fridge", "Found cheese behind the pickles. I am basically an explorer.", "It beeped at my yellow sponge for an hour." },
		{ "🍿", "Popcorn Counter", "Count every pop in my popcorn", "Four hundred and twelve pops! My personal record.", "It lost count at seven and asked me to start over." },
		{ "🥒", "Pickle Pep Talk", "Get a pep talk from a wise pickle", "The pickle believes in me. I aced my spelling test.", "My pickle fell asleep in the middle of my big moment." },
		{ "🍪", "Cookie Alarm", "Ring a bell when cookies are ready", "Best sound ever invented. My whole street came over.", "It also rings for broccoli. That is just mean." },
		{ "🍉", "Watermelon Drum", "Play drums on a pile of watermelons", "My fruit band has three fans, and two of them are grapes.", "The melon solo went on for forty minutes." },
		{ "🧃", "Juice Box Judge", "Rate my juice box from zero to wow", "My apple juice scored a WOW. I framed the empty box.", "It gave my water bottle a two. Water has feelings!" },
	},
	Starter02 = {
		{ "🧤", "Mitten Matchmaker", "Find a new friend for my lonely mitten", "My red mitten met a green one. They are very happy.", "It paired my mitten with an oven glove. Awkward." },
		{ "👒", "Hat Chooser", "Pick the silliest hat for today", "Tuesday was a colander. I have never looked better.", "It picks the lampshade every single day." },
		{ "🎒", "Backpack X-Ray", "See what is lost in my backpack", "It found a library book, two crayons and a raisin named Greg.", "It found nine old sandwiches. I did not want to know." },
		{ "🔑", "Key Whistler", "Make my lost keys whistle back", "My keys whistled a whole song from under the couch!", "Now my keys whistle at night. They take requests." },
		{ "👕", "Shirt Flipper", "Tell me if my shirt is inside out", "Saved me on picture day. My tag stayed secret.", "It said inside out, then outside in. I wear a towel now." },
		{ "🧸", "Teddy Tracker", "Track where my teddy goes at night", "Teddy walked to the kitchen. The honey is gone. I have questions.", "It turns out Teddy just sits there. I wanted drama." },
		{ "🥿", "Slipper Racers", "Race my slippers down the hallway", "Left Slipper won by a fluff! The crowd went wild.", "Both slippers quit and opened a bakery." },
		{ "🧺", "Laundry Mountain", "Climb my laundry like a mountain", "I reached the top and planted a sock flag.", "It launched an avalanche alert over one T-shirt." },
	},
	Starter03 = {
		{ "🍂", "Leaf Pile Finder", "Find the crunchiest leaf pile nearby", "Ten out of ten crunch. I am still wearing three leaves.", "It sent me to a salad." },
		{ "🐌", "Snail Speedway", "Track the fastest snail in the garden", "Turbo Gary did one meter in a day. A legend!", "The race is still going. I have grown two inches." },
		{ "⛄", "Snowman Planner", "Design a snowman with cool eyebrows", "His eyebrows are so good that he got his own fan club.", "It asked for snow. It is July." },
		{ "🐜", "Ant Traffic Map", "Show me where the ants are driving", "Rush hour at the picnic blanket! I made them a tiny stop sign.", "The ants honked at me." },
		{ "🌬️", "Kite Coach", "Teach my kite some new tricks", "My kite did a loop and waved at a bird.", "My kite says it needs a snack break. Every two minutes." },
		{ "🍓", "Berry Spotter", "Spot berries hiding under the leaves", "I found eleven strawberries and one very surprised frog.", "It called my red shoe a giant berry." },
		{ "🐸", "Frog Translator", "Tell me what the frogs are shouting", "They are shouting about flies. It is all about flies.", "One frog shouted my name. How does it know my name?" },
		{ "🌻", "Sunflower Selfies", "Take the best selfie with a sunflower", "The sunflower knew exactly how to pose.", "The sunflower blinked in every picture. Somehow." },
	},
	Starter04 = {
		{ "✏️", "Pencil Coach", "Cheer for my pencil while I write", "My pencil has never felt so loved. Neat letters everywhere!", "It booed my eraser. That was not needed." },
		{ "🐢", "Turtle Reading Club", "Read slowly with a friendly turtle", "We finished a whole chapter by lunch. Go us!", "The turtle is still on page one. We started in March." },
		{ "🧹", "Room Cleaning Quest", "Turn cleaning my room into a quest", "I defeated the Dust Dragon and found my floor!", "The final boss was under my bed. I moved to the couch." },
		{ "🦷", "Toothbrush DJ", "Play a dance beat while I brush", "Two minutes of pure party. My dentist asked for the song.", "I did the splits and got foam on the ceiling." },
		{ "📚", "Spelling Bee Bee", "Practice spelling with a real bee", "B-R-I-L-L-I-A-N-T. The bee buzzed with pride.", "The bee only knows words with a lot of Z's." },
		{ "🎨", "Crayon Namer", "Invent names for all my crayons", "My favorite is now called Grumpy Blueberry Sunset.", "It named every single brown crayon Kevin." },
		{ "🛏️", "Bed Maker Medal", "Give me a medal for making my bed", "Gold medal! I stood on a pillow for the ceremony.", "It took my medal back over one wrinkle." },
		{ "🧮", "Number Ninja", "Fight math problems like a ninja", "Seven times eight never saw me coming.", "The fractions fought back. I need a smaller belt." },
	},
	Uncommon01 = {
		{ "🥕", "Carrot Compliments", "Let my vegetables say nice things", "My carrot said I have kind eyes. I ate it politely.", "The broccoli only said 'hmm'." },
		{ "🍦", "Ice Cream Rescue", "Save my ice cream before it melts", "Rescued two scoops and one brave sprinkle!", "It rescued the cone and forgot the ice cream." },
		{ "🐿️", "Squirrel Bank", "Help squirrels remember their acorns", "Mr. Nibbles found all ninety acorns and tipped me one.", "A squirrel asked for a loan. I said yes. I am out of nuts." },
		{ "🍜", "Noodle Untangler", "Untangle the longest noodle ever", "One noodle, nine meters. We measured it with pride.", "Now my noodle is tangled around the app." },
		{ "🧁", "Cupcake Elevator", "Lift cupcakes up to my top bunk", "Room service for bunk beds. The future is here.", "It stopped between floors with my cupcake inside." },
		{ "🥨", "Pretzel Yoga", "Learn yoga from a bendy pretzel", "I can touch my toes! The pretzel cried salty tears of joy.", "I am stuck. Please send the pretzel." },
		{ "🍯", "Honey Traffic Jam", "Direct slow honey onto my pancakes", "Smooth, steady, sticky. Five spoons out of five.", "The honey took the wrong exit onto my elbow." },
		{ "🌮", "Taco Tilt Meter", "Warn me before my taco tips over", "Saved four tacos in one lunch. Hero software.", "It yelled TILT so loudly that I dropped the taco." },
	},
	Uncommon02 = {
		{ "🐕", "Dog Dream Movies", "Show me what my dog is dreaming", "It was a movie about a ball. Then a sequel about the ball.", "The dog wants to direct the next one. He is very picky." },
		{ "🎈", "Balloon Barber", "Give fancy haircuts to balloons", "My balloon looks like a movie star.", "One tiny snip and POP. I should have seen that coming." },
		{ "😴", "Snore Translator", "Turn snores into beautiful poems", "My grandpa's snore was a poem about boats. We all clapped.", "My own snore just said 'pizza' eleven times." },
		{ "🐔", "Chicken Alarm", "Wake me up with a polite chicken", "It knocks, clucks softly, and offers toast. Perfect chicken.", "The chicken overslept. We both missed the bus." },
		{ "🕶️", "Cool Walk Coach", "Teach me to walk like a movie star", "A pigeon stepped aside for me. I have made it.", "I walked so cool that I missed the stairs." },
		{ "🧼", "Bubble Beard Studio", "Style the best bubble beard", "I went with The Wise Wizard. Bath time is art now.", "My beard floated away and joined a circus." },
		{ "🦜", "Parrot Podcast", "Record a radio show with my parrot", "He interrupts all the guests and it is amazing.", "Forty episodes, and every one is about crackers." },
		{ "🎭", "Funny Face Gym", "Train my face to be extra funny", "My eyebrows can lift five kilos now.", "My face got stuck on 'surprised fish' until dinner." },
	},
	Starter05 = {
		{ "🦄", "Unicorn Parking", "Find a parking spot for my unicorn", "Shady, near the grass, and no horn scratches. Five carrots!", "My unicorn got a ticket for glitter in a no-glitter zone." },
		{ "🐙", "Octopus Handshake", "Teach an octopus my secret handshake", "Eight handshakes at once! It took all day and I loved it.", "I lost count at arm five and had to start again." },
		{ "🦉", "Night Owl Library", "Borrow bedtime books from an owl", "The owl whispers all the voices. Even the dragon.", "She charged me one mouse for a late book." },
		{ "👻", "Shy Ghost Friend", "Help a shy ghost make new friends", "Boo came to my party and danced with a curtain!", "He is so shy that I still have not met him." },
		{ "🐧", "Penguin Post Office", "Send letters by sliding penguin", "My letter arrived cold, flat and right on time.", "My penguin stopped for fish. My birthday was last week." },
		{ "🦥", "Sloth Express", "Deliver pizza by very calm sloth", "It took nine hours and it was worth the wait.", "The pizza is now an antique." },
		{ "🐝", "Bee Ballet", "Put on a ballet with fifty bees", "They did a perfect twirl. I threw flowers, and they LOVED that.", "All fifty wanted to be the star." },
		{ "🦔", "Hedgehog Hair Salon", "Open a hair salon for hedgehogs", "Spiky is in this year. So is last year's spiky.", "I have run out of brushes and bandages." },
	},
	Starter06 = {
		{ "🏴‍☠️", "Bathtub Pirates", "Sail my bathtub across the seven seas", "We found treasure! It was the soap.", "My rubber duck took over the ship. I row now." },
		{ "🚂", "Couch Train", "Turn my couch into a train", "Next stop, Kitchen Station! The snack car is excellent.", "My dad missed his stop and slept until Tuesday." },
		{ "🎪", "Backyard Circus", "Run a circus with my garden gnomes", "The gnomes stood perfectly still. Such control!", "The gnomes want a raise and tiny capes." },
		{ "🗝️", "Secret Door Maker", "Hide a secret door behind my bookcase", "Pull the green book, twice. Oops, I told everyone.", "It is so secret that I can't find it either." },
		{ "🌋", "Floor Is Lava", "Make a map of my lava living room", "I crossed the whole house on four pillows and one brave cat.", "It marked my bed as lava too. I slept on a chair." },
		{ "🐫", "Blanket Desert", "Cross the blanket desert by camel", "We drank juice at the pillow oasis. A true adventure.", "My camel was a chair. It did not want to go." },
		{ "🏹", "Marshmallow Knights", "Joust with marshmallow lances", "Soft, squishy and very noble. I am Sir Squish now.", "I ate my lance before round one." },
		{ "🔦", "Flashlight Theater", "Put on a shadow show with flashlights", "My rabbit shadow got a standing ovation!", "Every animal I make looks like a potato." },
	},
	Epic01 = {
		{ "🎸", "Volcano Rock Band", "Start a rock band inside a volcano", "The drummer is a lava bubble with perfect timing.", "Our guitar melted during the slow song." },
		{ "🦕", "Dino Dentist", "Brush a long-neck dinosaur's teeth", "Took a ladder, three brooms and a lot of trust. Sparkling!", "She sneezed. I landed two towns away." },
		{ "🏎️", "Shopping Cart Derby", "Race turbo shopping carts at night", "My cart has one wobbly wheel and the heart of a champion.", "I won the race and forgot the milk." },
		{ "🥁", "Thunder Drummers", "Teach storm clouds to play drums", "Boom, boom, TSSS! The whole sky was in sync.", "They rehearsed at three in the morning. All of them." },
		{ "🦍", "Gorilla Wedding Cake", "Bake a ten-floor cake with a gorilla", "He placed the cherry with one gentle finger. I cried.", "He is a banana cake guy. Every floor was banana." },
		{ "🕺", "Skeleton Dance Class", "Teach silly skeletons to dance", "They have rhythm in their bones. Literally.", "One lost an arm in the spin. It waved at me." },
		{ "🐊", "Crocodile Car Wash", "Run a car wash with polite crocodiles", "They scrub, they rinse, they smile a LOT.", "They ate the sponge. Then the other sponge." },
		{ "🎬", "Monster Movie Studio", "Film a movie starring a tiny monster", "Three inches tall and full of talent. Best roar ever.", "He wants a bigger trailer. He sleeps in a teacup." },
	},
	Epic02 = {
		{ "🛸", "UFO Landing Pad", "Build a UFO landing pad on my roof", "Three visitors so far, and one left a thank-you jelly.", "They parked across my chimney." },
		{ "🌉", "Spaghetti Bridge", "Build a bridge out of spaghetti", "Held one toy truck and my big sister's hopes.", "It rained. We have soup now." },
		{ "🧗", "Giraffe Elevator", "Ride giraffes to the top of trees", "Smooth ride, great view, very long goodbye hugs.", "Mine stopped at floor two to eat floor three." },
		{ "🏰", "Jelly Castle", "Design a bouncy castle made of jelly", "The towers wobble when you laugh. I laughed all day.", "I moved in and slowly sank to the basement." },
		{ "🚠", "Snack Cable Car", "Send snacks between houses by cable car", "Fresh cookies from next door in nine seconds!", "A seagull figured out the timetable." },
		{ "🐘", "Elephant Fire Truck", "Turn an elephant into a fire truck", "Wee-woo-TOOT! Put out the birthday candles in one go.", "She put out the candles, the cake and my uncle." },
		{ "🌊", "Pillow Wave Pool", "Make a wave pool full of pillows", "I surfed a fluffy one all the way to the kitchen.", "Low tide. I am just lying on the floor." },
		{ "🎡", "Hamster Theme Park", "Plan a theme park for hamsters", "The big wheel is just their normal wheel. They love it!", "One hamster rode it four hundred times and wants a job." },
	},
	Mythical01 = {
		{ "🧜", "Mermaid Karaoke", "Host karaoke night under the sea", "The crab did backup vocals. Goosebumps on my scales!", "All I heard was blub. Beautiful blub, but blub." },
		{ "🧞", "Genie Help Desk", "Answer calls from confused genies", "Helped a genie find his own lamp. He was in it.", "He granted me one wish: to stay on hold." },
		{ "🐉", "Dragon Driving School", "Teach a teenage dragon to fly safely", "She signaled, checked her tail and landed like a feather.", "He parked on a castle. The castle was not a parking lot." },
		{ "🧚", "Fairy Lost and Found", "Return lost wands to busy fairies", "Reunited forty wands. I am paid in sparkles.", "I tested one wand. My hamster is now the mayor." },
		{ "🔮", "Crystal Ball Repair", "Fix a crystal ball that only shows cats", "I fixed it, but we all voted to go back to cats.", "Now it shows cats looking at crystal balls." },
		{ "🐺", "Werewolf Barber", "Trim werewolves before the full moon", "He cried happy howls. The fade is perfect.", "It all grew back in four minutes." },
		{ "🗿", "Statue Joke Book", "Make stone statues laugh out loud", "The big one cracked a smile. Then a tiny bit of shoulder.", "Tough crowd. Two thousand years and not one giggle." },
		{ "🧙", "Wizard Hat Laundry", "Wash wizard hats without losing magic", "Clean, pointy and only slightly on fire.", "I mixed the colors. All the spells are pink now." },
	},
	Mythical02 = {
		{ "🎠", "Carousel Escape", "Help the carousel horses go on vacation", "Postcard from the beach! They are still going in circles.", "I was riding one at the time. Send sunscreen." },
		{ "🐦", "Pigeon Airline", "Open an airline run by pigeons", "First class is a nicer breadcrumb. I felt very fancy.", "The pilot saw a french fry and we turned around." },
		{ "☁️", "Cloud Sofa Shop", "Sell comfy sofas made of real clouds", "I sat down on Monday. It is Friday. No regrets.", "Mine started raining on movie night." },
		{ "🎯", "Rainbow Slingshot", "Fling color back into gray cities", "One shot and the whole bus station turned turquoise!", "I sneezed. The mayor is now plaid." },
		{ "🦅", "Eagle Taxi", "Order a ride from a giant eagle", "Got me to school in one swoop. Great small talk.", "He took me to his nest and introduced me to his mom." },
		{ "🎏", "Kite City", "Build a town that hangs from kites", "Windy, wobbly, wonderful. My house has a tail.", "No wind today. We are all in a bush." },
		{ "🧭", "Lost Island Finder", "Find islands that keep moving around", "Found Wobble Island twice. It waved both times.", "The island was behind me the whole time, giggling." },
		{ "🎻", "Wind Orchestra", "Teach the wind to play the violin", "The storm symphony gave me chills. Also actual chills.", "It played through my window, and then took my window." },
	},
	Mythical03 = {
		{ "🐧", "Penguin Disco", "Throw a disco for a hundred penguins", "They all slid in on their bellies. Best entrance ever.", "They ate the snacks, the ice and my left mitten." },
		{ "🌠", "Shooting Star Drums", "Play drums on falling stars", "Every boom made a wish come true. I wished for more booms.", "I hit one too hard and now it is Tuesday twice." },
		{ "❄️", "Snowflake Stamper", "Design my own snowflakes", "Mine has tiny skateboards on it. Winter is saved.", "All of mine came out shaped like a potato." },
		{ "🐻‍❄️", "Polar Bear Karaoke", "Sing karaoke with a polar bear", "He hit the high note and an iceberg clapped.", "He only knows one song and it is mostly growling." },
		{ "🔦", "Flashlight Theater", "Put on a play with shadow puppets", "My rabbit got a standing ovation from my sock drawer!", "My scary dragon looked like a very polite mitten." },
		{ "🌃", "Night Light Painter", "Paint the dark with glowing colors", "My ceiling is now a purple ocean. I sleep in a boat.", "I painted a door and walked into it." },
		{ "🧣", "Scarf For The Moon", "Knit a scarf long enough for the moon", "It fits! The moon looks so cozy up there.", "I ran out of yarn at the clouds. A goose wears it now." },
		{ "🦉", "Owl Radio", "Run a radio show for owls at night", "Our top hit is called Hoo. All our hits are called Hoo.", "One caller just stared at me through the radio." },
	},
	Mythical04 = {
		{ "🐿️", "Acorn Bank", "Open a savings bank for squirrels", "My squirrel is very responsible. He has a tiny briefcase.", "They buried the whole bank in the park." },
		{ "💌", "Letter To My Dog", "Mail my dog a letter every day", "He read it with his nose and wagged for an hour.", "He ate the letter. Then the stamp. Then the mailbox." },
		{ "🧊", "Frozen Giggles", "Freeze a giggle and thaw it later", "I opened one in January. The whole kitchen cracked up.", "My little brother's giggle escaped and lives in the vents." },
		{ "🍎", "Apple Autobiography", "Let my apple write its life story", "Chapter one: Tree. Chapter two: Lunchbox. I cried.", "It ended right when I got hungry." },
		{ "🗓️", "Birthday For Everything", "Give every spoon its own birthday", "Happy third birthday, Big Spoon! The forks came too.", "I have eleven cakes to bake before dinner." },
		{ "🧦", "Sock Time Machine", "Send my socks back to last week", "They came back clean! Science is amazing.", "One is stuck in last Thursday. I wave to it." },
		{ "🫙", "Jar Of Sunshine", "Save a sunny day in a jar", "Opened it during a storm. Got a tan in my pajamas.", "My jar had a cloud in it. It rained on my toast." },
		{ "🥕", "Carrot Mailbox", "Trade secret notes with a rabbit", "He writes back in tiny bites. I treasure them all.", "Every single letter just says MORE CARROTS." },
	},
	Mythical05 = {
		{ "🐌", "Snail Grand Prix", "Host the world's slowest car race", "Edge of my seat for nine hours. Gary won by an eyeball!", "Everyone stopped for lettuce on lap one." },
		{ "🎳", "Planet Bowling", "Go bowling with the planets", "Strike! Pluto says he had the best day of his life.", "Jupiter does not fit in the ball return." },
		{ "🛝", "Slide Down A Rainbow", "Build a slide down the whole rainbow", "I went in through red and came out through giggles.", "My pants are seven colors now." },
		{ "🥏", "Space Frisbee", "Throw a frisbee all the way around Earth", "It came back in an hour with a postcard!", "It came back on Thursday and bonked my sandwich." },
		{ "🧲", "Marble Magnet", "Call back every marble I ever lost", "Two hundred marbles rolled home. It was very emotional.", "They all came at once. I live on the couch now." },
		{ "🚂", "Teacup Train", "Run a train through my tea set", "All aboard! Next stop: Sugar Bowl!", "The driver took the wrong turn into the teapot." },
		{ "🦘", "Kangaroo Bus", "Ride to school in a kangaroo pocket", "Smoothest bounce ever. Free snacks in the pocket!", "I got off at the wrong hop." },
		{ "🍩", "Donut Loop", "Race toy cars through a giant donut", "My car won, and then I ate the track.", "The sprinkles are way too slippery in turn three." },
	},
	Mythical06 = {
		{ "🛏️", "Bed Submarine", "Turn my bed into a submarine", "I saw a whale at bedtime. It said good night first!", "There is a crab under my pillow and he pays no rent." },
		{ "🏕️", "Couch Camping", "Go camping behind the couch", "Found marshmallows AND the TV remote. Best trip ever.", "A wild cat attacked our tent. She lives here." },
		{ "🏰", "Snack Castle Guard", "Hire a knight to guard my snacks", "Sir Crunch has never lost a cracker.", "Sir Crunch has crumbs on his helmet. I have doubts." },
		{ "🪂", "Pillow Parachute", "Float to breakfast on a pillow", "Landed right next to the pancakes. Perfect score!", "I landed in the pancakes." },
		{ "🐑", "Sheep Traffic Lights", "Direct the sheep I count at night", "Very orderly. I was asleep by sheep number four.", "Sheep nine honked at me. Now I am wide awake." },
		{ "🧱", "Blanket Skyscraper", "Build a skyscraper out of blankets", "Forty floors, all of them cozy. The elevator is a nap.", "The top floor fell down softly for two hours." },
		{ "🌛", "Moon Hammock", "Hang a hammock from the moon", "Gentle swings and a great view of my own house!", "I dropped my book and it is still falling." },
		{ "🧞", "Fort Butler", "Get a tiny butler for my pillow fort", "He announced my teddy bear by his full name.", "He says the fort is closed for cleaning. It's MY fort." },
	},
	Legendary01 = {
		{ "🧀", "Moon Cheese Mine", "Dig for rare cheese on the moon", "Struck a vein of pure cheddar! The crackers are on their way.", "It is ALL cheese. I have eaten my tunnel." },
		{ "👨‍🚀", "Astronaut Laundry", "Dry space socks on Saturn's rings", "Dry in six seconds and they smell like stardust.", "One sock is in orbit. I see it every ninety minutes." },
		{ "🌕", "Moon Night Light", "Give the moon a dimmer switch", "Set it to Cozy Glow. The owls sent a thank-you card.", "I leaned on the switch, and the ocean got confused." },
		{ "🚀", "Rocket Lunch Truck", "Sell tacos from a flying rocket", "Order up! And up, and up, and up.", "The salsa left the atmosphere without me." },
		{ "🦘", "Moon Kangaroo Games", "Host the high jump on the moon", "New record: she has not come down yet!", "The judges are still looking up. So is lunch." },
		{ "🛰️", "Satellite Pen Pals", "Send letters between lonely satellites", "Two of them fell in love and now they orbit together.", "Every letter just says beep. Heartfelt beep, but still." },
		{ "🌍", "Planet Polisher", "Shine up dusty old planets", "I can see my face in Neptune. I look great.", "I wiped off a ring. Does anyone have a spare ring?" },
		{ "🎳", "Crater Bowling", "Go bowling with friendly asteroids", "STRIKE! Ten comets down in one roll.", "My ball comes back in seventy-six years." },
	},
	Legendary02 = {
		{ "🐋", "Whale Choir Tour", "Take a whale choir on a world tour", "Sold out in five oceans. The low notes moved my boat.", "Their tour bus is a very sad puddle." },
		{ "🦑", "Giant Squid Artist", "Give a giant squid eight paintbrushes", "She painted the whole reef before lunch. Masterpiece!", "She ran out of paint and used ink. On me." },
		{ "🏝️", "Turtle Island Taxi", "Ride an island on a turtle's back", "Slow, sunny, and the palm tree has cup holders.", "He dives when he is hungry. Bring a snorkel." },
		{ "🐚", "Seashell Phone Line", "Connect the whole ocean by seashell", "I called a clam. It was a short talk but a good one.", "The octopus answered on all eight shells." },
		{ "🦀", "Crab Construction Co", "Build a sand city with crab workers", "Skyscrapers! And every door opens sideways.", "High tide was not in the plan." },
		{ "🐠", "Fish School Bus", "Drive a bus for a school of fish", "Two hundred kids, all in their seats, all going the same way!", "They ALL turned left. I was turning right." },
		{ "💎", "Deep Sea Jeweler", "Sell shiny crowns to fancy lobsters", "He looked in the mirror and pinched himself. Then me.", "They pay in bubbles. My bank said no." },
		{ "🌊", "Tide Remote Control", "Get a remote control for the waves", "Paused a wave and drew a smiley face on it. Best day ever.", "I sat on the remote. Sorry about the beach." },
	},
	Exotic01 = {
		{ "🌪️", "Tornado Tidy-Up", "Train a tornado to clean my house", "Three seconds, and everything is sorted by color!", "Very clean. Also, where is my house?" },
		{ "❄️", "Snowflake Tailor", "Design every snowflake by hand", "Made one with tiny bunnies. It landed on my nose.", "I made two the same and got a stern letter from winter." },
		{ "🌞", "Sunrise Director", "Direct the most dramatic sunrise ever", "Take four was perfect. The sun even winked.", "The sun wants its name first in the credits." },
		{ "⚡", "Lightning Pet Trainer", "Teach a lightning bolt to sit", "Good bolt! He can sit, stay and charge my tablet.", "He does fetch, but the stick never makes it back." },
		{ "🌈", "Rainbow Slide Park", "Turn rainbows into giant slides", "Red is fastest and purple tastes like grapes!", "I landed in a pot of gold. Ouch. Very shiny ouch." },
		{ "🍭", "Candy Weather Machine", "Make it rain lollipops on Fridays", "I opened my umbrella upside down. Genius move.", "Jawbreaker hail. Please wear a helmet." },
		{ "🦚", "Peacock Fireworks", "Launch fireworks from peacock tails", "He took a bow after the big finish. What a pro.", "He only performs if you clap first. For an hour." },
		{ "🌳", "Walking Forest Guide", "Lead a parade of walking trees", "The oak waved its branches, and a squirrel held on tight!", "A birch stepped on my foot and told me to leaf." },
	},
	Exotic02 = {
		{ "🤹", "Robot Circus School", "Teach robots to juggle themselves", "Bolts threw his own head and caught it. Standing ovation!", "Now nobody knows whose arm is whose." },
		{ "🦾", "High Five Machine", "Build a robot that gives perfect high fives", "The sound was so crisp that a bird saluted.", "It is stuck on high seven. My hand is confused." },
		{ "🕰️", "Dinosaur Time Taxi", "Pick up dinosaurs with a time machine", "The triceratops sat in the back and loved the radio.", "The T-rex can't reach the seat belt. We talked about it." },
		{ "🎩", "Robot Magician", "Make a robot pull itself out of a hat", "It vanished, came back and sawed a toaster in half!", "It turned my homework into a dove. My teacher said no." },
		{ "🧩", "Living Puzzle", "Make a jigsaw puzzle that solves itself", "The pieces hugged at the end. I got a bit teary.", "The last piece ran away to see the world." },
		{ "🐲", "Paper Dragon Pilots", "Fly paper dragons through hoops", "Folded, fierce and faster than my cousin's drone!", "It breathed paper fire. Now I have confetti." },
		{ "🍳", "Robot Breakfast Chef", "Let twelve robots cook one egg", "One stirred, one salted, ten clapped. The egg was perfect.", "They held a meeting about the egg. I had cereal." },
		{ "🎮", "Giant Claw City", "Move real houses with a claw machine", "I put my school next to the ice cream shop. You're welcome.", "The claw dropped my house. It always drops it!" },
	},
	Astronomical01 = {
		{ "🍩", "Black Hole Donuts", "Bake donuts with real black holes inside", "The hole ate the box, the table and my worries.", "I was told not to look into the donut. I looked." },
		{ "☄️", "Comet Hair Salon", "Style the tails of passing comets", "She left with beach waves and comes back in 2061.", "He moved during the trim. That is a whole new comet." },
		{ "🌟", "Star Birthday Planner", "Throw a birthday party for a star", "Four billion candles! We needed a very big wish.", "The star blew out the candles, and the solar system." },
		{ "👽", "Alien Food Critic", "Cook dinner for picky aliens", "They gave my spaghetti nine tentacles up!", "They ate the plates and said the pasta was a nice napkin." },
		{ "💍", "Saturn Hula Hoop", "Win a hula hoop contest with Saturn", "She has had four billion years of practice, and I came SECOND.", "Jupiter tried it. There was a small incident." },
		{ "🔭", "Backwards Telescope", "Let aliens see what I had for lunch", "They wave every day at noon. My sandwich is famous.", "They sent notes about my lunch. Harsh notes." },
		{ "🛸", "Galaxy Lost Luggage", "Return suitcases to far-off planets", "Found a bag from Mars with nine left shoes. He was so happy!", "One suitcase opened up and had a smaller me inside." },
		{ "🏀", "Asteroid Dunk Contest", "Dunk asteroids through Saturn's rings", "I floated for eleven minutes. Best dunk in the galaxy!", "The ball is a moon now. People live on it." },
	},
	Astronomical02 = {
		{ "🎨", "Paint by Planets", "Mix new colors out of whole planets", "Mars plus Neptune is called Sleepy Violet. I love it!", "I dropped the brush. The Milky Way has a mustache." },
		{ "🧵", "Galaxy Sweater", "Knit a warm sweater for a galaxy", "It fits perfectly, and it only took nine billion stitches.", "It shrank in the wash. Sorry, everyone inside." },
		{ "💫", "Shooting Star School", "Teach baby stars how to shoot", "Little Twinkle did her first swoosh! We all wished at once.", "Three of them shot sideways into my lemonade." },
		{ "📷", "Universe Class Photo", "Take a class photo of every planet", "Say cheese! Pluto was so happy to be invited.", "Uranus was lying on its side in every shot." },
		{ "🌠", "Wish Sorting Office", "Sort a million wishes before bedtime", "Ninety percent ponies. I approved every one.", "Somebody wished for more wishes, and the machine fainted." },
		{ "🎆", "Supernova Slow Motion", "Film an exploding star in slow motion", "Worth the wait! Frame nine billion is my wallpaper.", "I blinked." },
		{ "🧊", "Ice Comet Rink", "Skate across a comet's icy tail", "I did a triple spin past Venus, and she clapped!", "No brakes. Currently passing Jupiter. Send cocoa." },
		{ "🛌", "Nebula Mattress Store", "Sell beds stuffed with fresh nebula", "I slept so well that I woke up in a different galaxy.", "My pillow became a star, and now it is too bright to nap." },
	},
	Celestial01 = {
		{ "🎹", "Milky Way Piano", "Play the Milky Way like a piano", "Every key is a sun! I played a lullaby and Mars yawned.", "The low notes are nine light-years away. Tough on the arms." },
		{ "🎺", "Thunder Trumpet", "Wake up the sky with a giant trumpet", "The clouds sat up straight and saluted!", "I woke the North Star. She is not a morning star." },
		{ "👑", "Queen of the Night Sky", "Pick a crown for the evening sky", "She chose the one with nine moons. Very classy.", "Now she makes me bow every time it gets dark." },
		{ "🕊️", "Star Swan Lake", "Skate with swans made of starlight", "They glow, they glide, and they share their bread!", "One swan honked and it echoed for a thousand years." },
		{ "💌", "Letters to the Sun", "Send postcards to the sun and back", "It wrote back! My eyebrows are fine, thanks for asking.", "The reply came as toast." },
		{ "🎼", "Planet Mood Music", "Write a theme song for every planet", "Saturn's is a slow waltz with a lot of rings in it.", "Mercury's song is over before you press play." },
		{ "🌙", "Moon Switcheroo", "Swap our moon for a fancier one", "The new one has stripes! The wolves needed a minute.", "I lost the receipt. We have two moons now." },
		{ "🔔", "Bell of Good Mornings", "Ring one bell to wake every world", "Ten thousand planets said good morning. In harmony!", "One planet hit snooze and it is still night there." },
	},
	Celestial02 = {
		{ "🐻", "Great Bear Hug", "Get a hug from the Great Bear stars", "Warm, sparkly and seven stars wide. Best hug ever.", "She hugged the whole town. We are a bit wrinkled." },
		{ "⛵", "Solar Wind Sailing", "Sail a ship on wind from the sun", "Past Venus by breakfast! The crew is three brave geese.", "No wind on Tuesday. We played cards near Mars." },
		{ "🏇", "Comet Rodeo", "Ride a wild comet for eight seconds", "I held on for nine! My hat is still in orbit.", "I let go at two. Hello from Neptune." },
		{ "🎿", "Milky Way Ski Trip", "Ski down the side of a galaxy", "Fresh stardust, no lines, and hot cocoa at the core!", "The ski lift takes four hundred years." },
		{ "🦢", "Aurora Curtain Shop", "Hang northern lights in my window", "Green waves at bedtime. My plants started dancing.", "My neighbor thinks I have a very fancy microwave." },
		{ "🚁", "Cloud Nine Airport", "Run the airport on Cloud Nine", "Everyone who lands here is SO happy. It is in the name!", "Cloud Eight keeps calling to complain." },
		{ "🏆", "Star Olympics", "Host the Olympics for constellations", "The archer won archery. Nobody was surprised, everyone cried.", "The crab ran the hundred meters sideways. Twice." },
		{ "🗺️", "Treasure Map of Heaven", "Hide treasure among the stars", "X marks the spot, and the spot was a star shaped like an X!", "The map is life-size. I can't fold it." },
	},
	Improbable01 = {
		{ "🥚", "Which Came First", "Ask the first chicken about the first egg", "She told me the answer. I promised not to tell.", "The egg gave a different story. This goes deep." },
		{ "🧦", "Sock Dimension", "Visit the world where lost socks go", "They have a city! My blue sock is a judge now.", "I went in with two shoes and came back with one." },
		{ "🐈", "Cat Box Mystery", "Check if the cat is in the box", "The cat is in the box, out of the box and on the box!", "I opened the lid and she was wearing MY coat." },
		{ "👀", "Mirror Swap Day", "Trade places with my reflection", "He did my homework backwards and got an A!", "He won't trade back. Hello from the bathroom." },
		{ "🍋", "Lemons to Anything", "Turn lemons into anything but lemonade", "I got a bicycle, a hat and a very sour kitten.", "I asked for lemonade as a joke. It is not speaking to me." },
		{ "🧲", "Good Luck Magnet", "Build a magnet that attracts good luck", "Found eleven four-leaf clovers stuck to my forehead!", "It also attracts spoons. So many lucky spoons." },
		{ "🐄", "Cow Over Moon", "Coach the cow who jumps over the moon", "New high score! The little dog laughed right on time.", "The dish and the spoon left with my car." },
		{ "🔊", "Invisible Parade", "Lead a parade that nobody can see", "I heard forty trombones and felt a balloon go by. Wow!", "I think I was in the way. Something honked at me." },
	},
	Improbable02 = {
		{ "⏳", "Extra Hour Machine", "Add one secret hour to every day", "I spent it eating pancakes with my dog. Ideal hour!", "I used the extra hour to look for the extra hour." },
		{ "🎂", "Birthday Every Day", "Make every day my birthday", "Day forty! The cake is still amazing, and so am I.", "I am technically three hundred years old now." },
		{ "📺", "Tomorrow's Cartoons", "Watch cartoons before they are made", "I laughed at a joke that nobody has written yet.", "I spoiled the ending for the person who draws it." },
		{ "🦖", "Dino Pen Pal", "Swap letters with a real T-rex", "Dear friend, ROAR. It is the nicest letter I ever got!", "His handwriting is terrible. You know why." },
		{ "🌅", "Rewind Button", "Rewind the best moment of my day", "I watched my dog catch that ball sixty-one times.", "I rewound too far, and now I like mashed peas again." },
		{ "🧓", "Future Me Hotline", "Call myself from the future", "Future me is nice, has a boat, and says floss.", "He hung up on me. I will remember this." },
		{ "🍞", "Never-Ending Sandwich", "Make a sandwich that never ends", "I am on bite nine thousand and it is still delicious!", "I would like to talk to someone about dessert." },
		{ "🐇", "Late Rabbit Helper", "Help a late rabbit get there early", "He was early for the first time ever, and wept into his watch!", "He got there before he left. Now there are two of him." },
	},
	Transcendental01 = {
		{ "🔵", "Bubble Universe", "Blow a bubble with a universe inside", "They have tiny cities and they named a star after me!", "My cat popped it. We don't talk about it." },
		{ "🎲", "Rules of Everything", "Write the rulebook for a new universe", "Rule one: gravity is polite. It works so well!", "I forgot to add Tuesdays. They are quite upset." },
		{ "📖", "Book of All Stories", "Open a book with every story in it", "I am in chapter nine, and I am very brave in it!", "I lost my page. It is infinite. I started over." },
		{ "🌱", "Grow a Galaxy", "Plant one seed and grow a galaxy", "It sprouted! Four planets already, and one has puppies.", "I forgot to water it, and now it is a desert with rings." },
		{ "🐢", "World Turtle Spa", "Give the World Turtle a back rub", "She smiled, and every ocean purred a little.", "She wiggled. Sorry about all your soup." },
		{ "🎁", "Box Bigger Inside", "Wrap a whole world as a present", "It took nine moons of tape. She loved it!", "He shook the box to guess. THE BOX HAS PEOPLE IN IT." },
		{ "🧠", "Idea Factory", "Build a machine that invents ideas", "It invented a better machine, and they are best friends.", "Its first idea was a nap. The factory is closed." },
		{ "🌀", "Wormhole Mailbox", "Mail a letter through a wormhole", "It arrived before I wrote it. Very fast service!", "I got a letter back from me. I misspelled my own name." },
	},
	Transcendental02 = {
		{ "🎇", "Big Bang Replay", "Throw a party like the Big Bang", "Loud, bright, and everything came out of nowhere. Superb!", "It is still expanding, and we are out of chairs." },
		{ "🤖", "Robot That Builds Robots", "Build a robot who dreams up robots", "Generation nine made me a sandwich shaped like me!", "They held a family reunion in my garage. All of them." },
		{ "🎵", "Song of Everything", "Compose a song the whole universe hums", "The stars hummed, the sea hummed, even my toaster hummed!", "It has been stuck in my head since the dawn of time." },
		{ "🏅", "Medal for Everyone", "Give a gold medal to every living thing", "The ants held a tiny parade and I cried for an hour!", "The snails are still walking up to the podium." },
		{ "💡", "Light Switch of Stars", "Turn every star on with one switch", "Click! Best thing I have ever done with one finger.", "Who turned it off? WHO TURNED IT OFF?" },
		{ "🧸", "Planet of Plushies", "Create a planet made of soft toys", "Soft mountains! I fell down one on purpose, eleven times.", "The rain is stuffing, and I can't find my shoes." },
		{ "🎻", "Orchestra of Worlds", "Conduct one hundred singing planets", "They all came in on time, even that big shy gas giant!", "Planet forty-two only knows one song. It's a good one." },
		{ "🌈", "Endless Rainbow Road", "Build a rainbow road with no end", "I have been skipping for a week and I feel fantastic!", "I asked how far to the end. The rainbow laughed." },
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
