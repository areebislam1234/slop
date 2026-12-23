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
}

return PetLines
