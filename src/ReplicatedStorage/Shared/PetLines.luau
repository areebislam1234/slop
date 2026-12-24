--!strict
-- What each pet says. Keep lines short (about 30 letters), kind, and kid-friendly:
-- a pet never blames the player, asks for money, or begs them to stay.
export type Lines = {
	Hello: { string }, -- joining, or just equipped
	Back: { string }, -- the Welcome Back window opened
	Streak: { string }, -- a daily reward was claimed
	Good: { string }, -- 3 to 5 stars
	LowStars: { string }, -- 1 or 2 stars
	Zero: { string }, -- the app paid 0
}

local PetLines: { [string]: Lines } = {
	Byte = {
		Hello = { "Hi! I'm Byte! Pick a prompt!", "Meow-dy! What shall we make?" },
		Back = { "Look what our apps earned!", "I napped on the coins! Meow!" },
		Streak = { "Ooh, a present! Meow!", "Shiny! Can I bat at it?" },
		Good = { "You're doing great!", "Purr-fect app!", "They love it! Meow!", "Best. App. Ever!" },
		LowStars = { "I liked it a lot!", "Bugs? I love chasing bugs!", "Every app teaches us stuff!" },
		Zero = { "Oopsie! Next one's ours!", "Zero? Let's try again!" },
	},
	Zippy = {
		Hello = { "Zippy here! Let's zoom!", "Ready, set, BUILD!" },
		Back = { "Our apps ran laps! Look!", "Coins! Coins! So many!" },
		Streak = { "Prize! Prize! Prize!", "I hopped so high for that!" },
		Good = { "Woo! That was speedy!", "Hop hop hooray!", "You're on a roll!", "Zoom! Another hit!" },
		LowStars = { "Shake it off! Hop on!", "Quick! I've got ideas!", "Still super fun to make!" },
		Zero = { "Whoops! Hop to the next!", "Zero coins, ten giggles!" },
	},
	Dozer = {
		Hello = { "*yawn* Oh, hello friend!", "Hoo's ready to build?" },
		Back = { "The apps worked all night!", "I guarded the coins. Mostly." },
		Streak = { "Hoo got a gift? You did!", "A treat before my nap!" },
		Good = { "Hoo-ray! So cozy!", "I dreamed of this app!", "You're a dream builder!", "Wow... I'm wide awake!" },
		LowStars = { "Let's sleep on it. Zzz...", "Hoo cares? I like it!", "A nap fixes most bugs!" },
		Zero = { "Zero? I must be dreaming!", "No coins, sweet dreams!" },
	},
	Nova = {
		Hello = { "Nova is here! Rawr!", "Let's make a legend!" },
		Back = { "Behold! A pile of treasure!", "I kept our coins toasty!" },
		Streak = { "Treasure! Dragons LOVE it!", "Rawr! That one sparkles!" },
		Good = { "RAWR! That was epic!", "Out of this world!", "You're a superstar!", "Hot stuff! Literally!" },
		LowStars = { "Dragons never give up!", "They'll love the next one!", "I give it five flames!" },
		Zero = { "Pfft! Just warming up!", "Even dragons sneeze!" },
	},
	Pebble = {
		Hello = { "Hi there. No rush. Beep.", "Slow and steady ships apps!" },
		Back = { "I carried all our coins!", "I waited right here. Cozy!" },
		Streak = { "A gift! It fits my shell!", "Ooh. Worth the walk!" },
		Good = { "Turtle-y awesome!", "I came out of my shell!", "Rock solid app!", "That made my leaf wiggle!" },
		LowStars = { "One step at a time!", "Shells have bumps too!", "I like it. Slowly. A lot." },
		Zero = { "Oops. I walked past it.", "We'll get there!" },
	},
	Comet = {
		Hello = { "Comet to base: let's build!", "Three, two, one, SNACKS!" },
		Back = { "I stuffed coins in my cheeks!", "Mission report: LOTS of coins!" },
		Streak = { "Space snacks! Thank you!", "Daily cargo has landed!" },
		Good = { "We have lift-off!", "Out of orbit, that good!", "One giant leap for apps!", "Houston, we have a HIT!" },
		LowStars = { "Tiny meteor. No problem!", "Adjusting course! Squeak!", "My wheel still spins for it!" },
		Zero = { "Oops, zero gravity coins!", "Relaunch in three, two..." },
	},
	Mochi = {
		Hello = { "Blub! It's cloud time!", "Hi hi! I'm squishy!" },
		Back = { "I floated over our coins!", "So many coins! Blub blub!" },
		Streak = { "A gift! My gills tickle!", "Squishy happy dance!" },
		Good = { "Soft, sweet and super!", "I'm on cloud nine!", "Blub-tastic!", "That app is a big hug!" },
		LowStars = { "Need a squish? Here!", "Clouds pass. We float!", "I'd give it a big hug!" },
		Zero = { "Poof! A cloud ate it!", "Blub? Again, again!" },
	},
	Astro = {
		Hello = { "Astro's here! Feel the glow!", "Let's light up the city!" },
		Back = { "I kept the coins warm!", "Look! A mountain of gold!" },
		Streak = { "That gift is ON FIRE!", "Shiny! Matches my tail!" },
		Good = { "Blazing brilliant!", "That app has wings!", "You're on fire! Nicely!", "Up, up and AMAZING!" },
		LowStars = { "Phoenixes always rise!", "A spark is all we need!", "Warm-up lap! Here we go!" },
		Zero = { "Just a little smoke!", "From ashes to apps!" },
	},
	Buzz = {
		Hello = { "Buzz buzz! Busy day!", "Bee-lieve it, I'm here!" },
		Back = { "The hive is full of coins!", "I guarded the honey money!" },
		Streak = { "Sweet! Like honey!", "A gift? How buzz-worthy!" },
		Good = { "Un-bee-lievable!", "That app is the bee's knees!", "Sweet as honey!", "Everyone's buzzing!" },
		LowStars = { "Just bee yourself!", "I still think it's sweet!", "On to the next flower!" },
		Zero = { "Oops! I spilled the honey!", "No buzz? Try again!" },
	},
	Bloop = {
		Hello = { "Eight arms, ready to help!", "Bloop! High eight!" },
		Back = { "I counted coins on 8 arms!", "The tide brought coins!" },
		Streak = { "I'll unwrap it 8 times!", "Bubbly! Bloop bloop!" },
		Good = { "Eight thumbs up!", "Ink-redible!", "That made a splash!", "Bloop! They love it!" },
		LowStars = { "Need a hug? I have 8 arms!", "Just a small wave!", "Keep swimming with me!" },
		Zero = { "Oops, butter-tentacles!", "Down, then up again!" },
	},
	Boo = {
		Hello = { "Boo! Hi! Did I scare you?", "I'm a very friendly ghost!" },
		Back = { "I haunted our apps nicely!", "Boo! Look, coins!" },
		Streak = { "A treat! No tricks!", "Boo-tiful present!" },
		Good = { "Spook-tacular!", "Fa-boo-lous!", "I floated with joy!", "Scary good!" },
		LowStars = { "Nothing to be scared of!", "I see right through it. Nice!", "We'll be boo-tter!" },
		Zero = { "It vanished! Like me!", "Boo-hoo? No, woo-hoo!" },
	},
	Rosie = {
		Hello = { "Hi friend! Rosie's here!", "Friends make it fun!" },
		Back = { "I kept the coins cozy!", "Yay, it's you!" },
		Streak = { "Ooh, for us? So sweet!", "My tail is wagging!" },
		Good = { "Fox-tastic!", "You clever fox!", "My heart is glowing!", "Let's show our friends!" },
		LowStars = { "Friends stick together!", "I love it anyway!", "Clever foxes try again!" },
		Zero = { "Oopsie! I tripped on my tail!", "We'll sniff out a new one!" },
	},
	Frosty = {
		Hello = { "Waddle waddle! Hello!", "Cool! Let's build!" },
		Back = { "Our coins stayed cool!", "I slid through the coins!" },
		Streak = { "Ice to see a gift!", "Brrr-illiant!" },
		Good = { "That is so cool!", "Belly slide of joy!", "Ice job!", "They're melting for it!" },
		LowStars = { "Chill! It's a good app!", "Slip, slide, try again!", "I'd give it a snowball!" },
		Zero = { "Whoops, slippery!", "Frozen! Let's warm up!" },
	},
	Flutter = {
		Hello = { "Hiii! I'm Flutter! *twirl*", "Let's make it sparkle!" },
		Back = { "Look, coins and glitter!", "I sprinkled our apps!" },
		Streak = { "Eee! A bow on it!", "So pretty! Thank you!" },
		Good = { "Oh my glitter!", "So, so pretty!", "Butterflies in my tummy!", "You sparkle!" },
		LowStars = { "It's pretty to me!", "Add a little glitter!", "Flap, flap, try again!" },
		Zero = { "Oops! Glitter spill!", "New wings, new try!" },
	},
	Rex = {
		Hello = { "Rawr! That means hi!", "Tiny arms, BIG ideas!" },
		Back = { "I sat on the coins. Rawr!", "Dino-sized coin pile!" },
		Streak = { "Can't reach it! Help?", "RAWR! Present!" },
		Good = { "Dino-mite!", "Rawr-some!", "Stomp stomp, hooray!", "A roaring hit!" },
		LowStars = { "Rexes roar, then retry!", "I like it a dino-lot!", "Stomp it off!" },
		Zero = { "Oops! I ate it. Rawr.", "It went extinct! Next!" },
	},
	Starla = {
		Hello = { "Starla shines for you!", "Let's ride a rainbow!" },
		Back = { "I followed a coin rainbow!", "Stars watched our apps!" },
		Streak = { "Magic! Pure magic!", "A star-wrapped gift!" },
		Good = { "Magical!", "You made a wish come true!", "Out of this galaxy!", "Neigh-mazing!" },
		LowStars = { "Every star twinkles!", "Magic takes practice!", "I see a sparkle in it!" },
		Zero = { "The magic hiccuped!", "Make a wish! Again!" },
	},
}

return PetLines
