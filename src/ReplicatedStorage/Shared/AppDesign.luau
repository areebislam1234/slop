--!strict
-- What a player can choose when they make an app: its logo, its features and its look. Used by the maker, the server and Tests.
-- Every choice comes from a list, so nothing a player makes can ever be rude. Never rename an Id: it is saved in Data.AppDesigns.
export type Design = {
	Symbol: string, -- "Own" is the prompt's own picture
	Badge: string, -- the little one in the corner, or "None"
	Shape: string,
	Color: string,
	Theme: string,
	Features: { string }, -- up to AppDesign.MaxFeatures
}
type Choice = { Id: string, Icon: string }
type Paint = { Id: string, Top: Color3, Bottom: Color3 }
export type Feature = { Id: string, Icon: string, Name: string, Wish: string } -- Wish: what a customer says who wants it

local hex = Color3.fromHex

local AppDesign = {
	MaxFeatures = 2,
	FeatureBonus = 0.1, -- more VibeCoin for each feature the customer wished for (draft)
}

AppDesign.Symbols = {
	{ Id = "Own", Icon = "" },
	{ Id = "Cat", Icon = "🐱" }, { Id = "Dog", Icon = "🐶" }, { Id = "Unicorn", Icon = "🦄" }, { Id = "Frog", Icon = "🐸" },
	{ Id = "Dino", Icon = "🦖" }, { Id = "Alien", Icon = "👾" }, { Id = "Robot", Icon = "🤖" }, { Id = "Ghost", Icon = "👻" },
	{ Id = "Pizza", Icon = "🍕" }, { Id = "Donut", Icon = "🍩" }, { Id = "IceCream", Icon = "🍦" }, { Id = "Star", Icon = "⭐" },
	{ Id = "Rainbow", Icon = "🌈" }, { Id = "Fire", Icon = "🔥" }, { Id = "Bolt", Icon = "⚡" }, { Id = "Gem", Icon = "💎" },
	{ Id = "Flower", Icon = "🌸" }, { Id = "Rocket", Icon = "🚀" }, { Id = "Ball", Icon = "🏀" },
} :: { Choice }

AppDesign.Badges = {
	{ Id = "None", Icon = "" }, { Id = "Heart", Icon = "❤️" }, { Id = "Sparkle", Icon = "✨" },
	{ Id = "Crown", Icon = "👑" }, { Id = "Bow", Icon = "🎀" }, { Id = "Cool", Icon = "😎" },
} :: { Choice }

-- Icon: a little picture of the shape
AppDesign.Shapes = {
	{ Id = "Soft", Icon = "" }, { Id = "Circle", Icon = "" }, { Id = "Block", Icon = "" }, { Id = "Diamond", Icon = "" },
} :: { Choice }

AppDesign.Colors = {
	{ Id = "Sky", Top = hex("5cd0ff"), Bottom = hex("2468ff") }, { Id = "Pink", Top = hex("ff9be0"), Bottom = hex("f0409a") },
	{ Id = "Lime", Top = hex("b8f55a"), Bottom = hex("28b04a") }, { Id = "Sun", Top = hex("ffe45c"), Bottom = hex("ff9a1f") },
	{ Id = "Red", Top = hex("ff8a7a"), Bottom = hex("e0283c") }, { Id = "Grape", Top = hex("c79bff"), Bottom = hex("6a2fe0") },
	{ Id = "Mint", Top = hex("9ff5dc"), Bottom = hex("17a894") }, { Id = "Snow", Top = hex("ffffff"), Bottom = hex("b8c8ec") },
	{ Id = "Night", Top = hex("4a5590"), Bottom = hex("12183c") }, { Id = "Candy", Top = hex("ff7ad0"), Bottom = hex("4fb8ff") },
} :: { Paint }

AppDesign.Themes = {
	{ Id = "Candy", Top = hex("ffd0ec"), Bottom = hex("ff8ac4") }, { Id = "Ocean", Top = hex("8ff0ff"), Bottom = hex("2a86e8") },
	{ Id = "Jungle", Top = hex("c8f59a"), Bottom = hex("2f9a5a") }, { Id = "Sunset", Top = hex("ffd27a"), Bottom = hex("f0507a") },
	{ Id = "Space", Top = hex("5a3fc0"), Bottom = hex("120c38") }, { Id = "Cloud", Top = hex("ffffff"), Bottom = hex("bcd2f8") },
} :: { Paint }

AppDesign.Features = {
	{ Id = "Music", Icon = "🎵", Name = "MUSIC", Wish = "I love songs!" },
	{ Id = "Photos", Icon = "📸", Name = "PHOTOS", Wish = "I take pictures all day!" },
	{ Id = "Map", Icon = "🗺️", Name = "MAP", Wish = "I always get lost!" },
	{ Id = "Games", Icon = "🎮", Name = "GAMES", Wish = "I get bored so fast!" },
	{ Id = "Chat", Icon = "💬", Name = "CHAT", Wish = "I want to talk to my friends!" },
	{ Id = "Pet", Icon = "🐾", Name = "TINY PET", Wish = "Cute animals, please!" },
	{ Id = "Alarm", Icon = "⏰", Name = "ALARM", Wish = "I forget everything!" },
	{ Id = "Prizes", Icon = "🏆", Name = "PRIZES", Wish = "I love to win!" },
} :: { Feature }

function AppDesign.Find(list: { any }, id: unknown): any
	for _, item in list do
		if item.Id == id then
			return item
		end
	end
	return nil
end

-- The two features this prompt's customer wants. key: the idea's Id, or the card's. The server and the screen get the same ones.
function AppDesign.Wants(key: string): { Feature }
	local seed = 7
	for i = 1, #key do
		seed = (seed * 31 + key:byte(i)) % 1_000_003
	end
	local first = seed % #AppDesign.Features
	local second = (first + 1 + seed // 97 % (#AppDesign.Features - 1)) % #AppDesign.Features
	return { AppDesign.Features[first + 1], AppDesign.Features[second + 1] }
end

-- How much more the app pays, for example 0.2.
function AppDesign.Bonus(design: Design?, key: string): number
	local bonus = 0
	if design then
		for _, feature in AppDesign.Wants(key) do
			if table.find(design.Features, feature.Id) then
				bonus += AppDesign.FeatureBonus
			end
		end
	end
	return bonus
end

-- A safe copy of what a client sent, or nil if anything in it is not on the lists. value can be anything.
function AppDesign.Clean(value: unknown): Design?
	if typeof(value) ~= "table" then
		return nil
	end
	local sent = value :: any
	for key, list in { Symbol = AppDesign.Symbols, Badge = AppDesign.Badges, Shape = AppDesign.Shapes, Color = AppDesign.Colors, Theme = AppDesign.Themes } :: { [string]: { any } } do
		if not AppDesign.Find(list, sent[key]) then
			return nil
		end
	end
	if typeof(sent.Features) ~= "table" then
		return nil
	end
	local features: { string } = {}
	for i = 1, AppDesign.MaxFeatures do
		local id = sent.Features[i]
		if id ~= nil then
			if not AppDesign.Find(AppDesign.Features, id) or table.find(features, id) then
				return nil
			end
			table.insert(features, id)
		end
	end
	return { Symbol = sent.Symbol, Badge = sent.Badge, Shape = sent.Shape, Color = sent.Color, Theme = sent.Theme, Features = features }
end

function AppDesign.Random(rng: Random): Design
	local function pick(list: { any }): string
		return list[rng:NextInteger(1, #list)].Id
	end
	return { Symbol = pick(AppDesign.Symbols), Badge = pick(AppDesign.Badges), Shape = pick(AppDesign.Shapes), Color = pick(AppDesign.Colors), Theme = pick(AppDesign.Themes), Features = {} }
end

return table.freeze(AppDesign)
