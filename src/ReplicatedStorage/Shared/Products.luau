--!strict
-- Everything sold for Robux. Always optional, fixed contents, never random.
-- Id = 0 means it doesn't exist on Roblox yet: the shop shows a grey price, says "Coming soon!" and nothing can be bought.
-- To open one: create it in the Creator Dashboard with the price below, then paste its number into Id. Prices are drafts.
export type Pass = { Key: string, Id: number, Price: number, Name: string, Icon: string, Chips: { string }, Cards: { string }?, LookId: string?, PetId: string?, BoostSeconds: number? }
export type Product = { Key: string, Id: number, Price: number, Name: string, Icon: string, Chips: { string }, Coins: number?, BoostSeconds: number?, PartySeconds: number?, KeepTickets: number?, Tag: string? }

local MINUTE, HOUR = 60, 3600
local PRO_CARDS = { "Uncommon01", "Uncommon02", "Starter05", "Starter06", "Epic01", "Epic02" }
local MAX_CARDS = { "Uncommon01", "Uncommon02", "Starter05", "Starter06", "Epic01", "Epic02", "Mythical01", "Mythical02", "Mythical03", "Mythical04", "Mythical05", "Mythical06", "Legendary01", "Legendary02" }

return table.freeze({
	Passes = {
		{ Key = "Starter", Id = 0, Price = 20, Name = "Founder Starter", Icon = "🎒", Chips = { "📱 +1 app", "🌻 Mug", "⚡ 2x 15m" }, Cards = { "Starter05" }, LookId = "Sunshine", BoostSeconds = 15 * MINUTE },
		{ Key = "Pro", Id = 0, Price = 20, Name = "Pro", Icon = "🥈", Chips = { "📱 6 apps", "up to Epic" }, Cards = PRO_CARDS },
		{ Key = "Max", Id = 0, Price = 200, Name = "Max", Icon = "🥇", Chips = { "📱 14 apps", "up to Legendary" }, Cards = MAX_CARDS },
		{ Key = "Slot", Id = 0, Price = 99, Name = "+1 App Slot", Icon = "📱", Chips = { "+📱 +1 at once" } },
		{ Key = "Speed", Id = 0, Price = 75, Name = "2x Build Speed", Icon = "🚀", Chips = { "+⏱️ -50%" } },
		{ Key = "Offline", Id = 0, Price = 50, Name = "Longer Offline", Icon = "🌙", Chips = { "+🌙 4h > 8h" } },
		{ Key = "AutoCollect", Id = 0, Price = 35, Name = "Auto-Collect", Icon = "🧲", Chips = { "🎁 Opens itself" } },
		{ Key = "AutoNext", Id = 0, Price = 25, Name = "Auto-Next", Icon = "⏩", Chips = { "⏩ Next prompts faster" } },
		{ Key = "Season", Id = 0, Price = 99, Name = "Season Pass", Icon = "🎟️", Chips = { "🎁 2nd prize row" } },
		{ Key = "PetFlutter", Id = 0, Price = 99, Name = "Flutter", Icon = "🤖", Chips = { "🐾 Butterfly pet" }, PetId = "Flutter" },
		{ Key = "PetRex", Id = 0, Price = 79, Name = "Rex", Icon = "🤖", Chips = { "🐾 Dinosaur pet" }, PetId = "Rex" },
		{ Key = "PetStarla", Id = 0, Price = 149, Name = "Starla", Icon = "🤖", Chips = { "🐾 Unicorn pet" }, PetId = "Starla" },
	} :: { Pass },
	-- VibeCoin packs: fixed amounts, and a bigger pack always gives more per Robux (Tests checks it).
	-- One Common build already pays up to 500, so the smallest pack is well above that.
	-- Boost time only runs while the player is in the game. Bigger packs give more minutes per Robux.
	Products = {
		{ Key = "CoinsPocket", Id = 0, Price = 10, Name = "2,500 VibeCoin", Icon = "💰", Chips = {}, Coins = 2_500 },
		{ Key = "CoinsStack", Id = 0, Price = 25, Name = "10,000 VibeCoin", Icon = "💵", Chips = {}, Coins = 10_000 },
		{ Key = "CoinsBag", Id = 0, Price = 90, Name = "50,000 VibeCoin", Icon = "🎒", Chips = {}, Coins = 50_000 },
		{ Key = "CoinsVault", Id = 0, Price = 140, Name = "100,000 VibeCoin", Icon = "🏦", Chips = {}, Coins = 100_000 },
		{ Key = "CoinsMega", Id = 0, Price = 195, Name = "250,000 VibeCoin", Icon = "💎", Chips = {}, Coins = 250_000, Tag = "BEST VALUE" },
		{ Key = "Boost30m", Id = 0, Price = 25, Name = "2x Coins: 30 min", Icon = "⚡", Chips = {}, BoostSeconds = 30 * MINUTE },
		{ Key = "BoostSmall", Id = 0, Price = 90, Name = "2x Coins: 2 hours", Icon = "🔋", Chips = {}, BoostSeconds = 2 * HOUR },
		{ Key = "BoostMedium", Id = 0, Price = 140, Name = "2x Coins: 3h 30m", Icon = "🔌", Chips = {}, BoostSeconds = 3.5 * HOUR },
		{ Key = "BoostLarge", Id = 0, Price = 195, Name = "2x Coins: 5h 30m", Icon = "🌟", Chips = {}, BoostSeconds = 5.5 * HOUR, Tag = "BEST VALUE" },
		-- No luck in here: anything paid that changes luck is a paid random item for Roblox, and against our rules.
		{ Key = "ServerParty", Id = 0, Price = 99, Name = "Server Party: 15 min", Icon = "🎈", Chips = { "💰 2x", "🚀 2x", "👥 Everyone" }, PartySeconds = 15 * MINUTE },
		{ Key = "KeepTicket", Id = 0, Price = 49, Name = "Keep an App", Icon = "📌", Chips = { "💎 Survives rebirths" }, KeepTickets = 1 },
	} :: { Product },
	-- Roblox badges: two for the streak, the rest for the titles in Shared.Goals with the same Id. 0 = not made yet.
	Badges = { Day3 = 0, Day7 = 0, TI_Rookie = 0, TI_Bugs = 0, TI_Pets = 0, TI_Fresh = 0, TI_Sky = 0, TI_Moon = 0 } :: { [string]: number },
})
