--!strict
-- What there is to discover outside the window (LOOK OUTSIDE). Made like a museum: everything reacts when you touch it, every find
-- fills one "?", and a clue says where to look, never how. Each pays once, and a whole view pays a mug. No timers, nothing to lose.
-- Never rename an Id: it is saved in Data.Discoveries. What each one does is in StarterPlayerScripts > ViewFun.
local Looks = require(script.Parent.Looks)
local Rewards = require(script.Parent.Rewards)

export type Item = { Id: string, Icon: string, Name: string, Clue: string }
export type View = { Id: string, Mug: string, Items: { Item } }

local Discoveries = { Reward = { Builds = 1 } :: Rewards.Reward, Total = 0 }

local function item(id: string, icon: string, name: string, clue: string): Item
	return { Id = id, Icon = icon, Name = name, Clue = clue }
end

-- The last one in each view is the secret: it only happens when two others happen together.
Discoveries.Views = {
	{ Id = "City", Mug = "Explorer", Items = {
		item("Robot", "🤖", "DANCING ROBOT", "He loves music!"),
		item("Car", "🚗", "HONK HONK", "Beep! Who's flying by?"),
		item("Cat", "🐱", "ROOFTOP CAT", "Someone is napping on a roof..."),
		item("Music", "🎹", "ROOFTOP PIANO", "Play 5 different colors!"),
		item("Blimp", "🎈", "BLIMP LOOP", "Big, slow and full of air"),
		item("Fireworks", "🎆", "FIREWORKS", "What's in that box?"),
		item("Cloud", "🌧️", "RAIN CLOUD", "Fluffy... and full of water"),
		item("Sun", "😎", "COOL SUN", "It's very bright up there!"),
		item("Rainbow", "🌈", "SECRET RAINBOW", "Sun + rain = ?"),
	} },
	{ Id = "Penthouse", Mug = "Skywhale", Items = {
		item("Balloon", "🎈", "SPINNY BALLOON", "Up, up and away!"),
		item("Whale", "🐋", "SKY WHALE", "Is that a tail in the clouds?"),
		item("Disco", "🕺", "DISCO TOWER", "Glass towers love to dance"),
		item("Star", "🌠", "SHOOTING STARS", "Make a wish on the gold one"),
		item("Party", "🥳", "SECRET SKY PARTY", "Whale + disco = ?"),
	} },
	{ Id = "MoonBase", Mug = "Alien", Items = {
		item("Rocket", "🚀", "LIFT-OFF", "3... 2... 1..."),
		item("Saucer", "🛸", "TRACTOR BEAM", "Who's zooming around up there?"),
		item("Rover", "🚙", "MOON WHEELIE", "The only car on the Moon"),
		item("Alien", "👽", "SHY ALIEN", "Knock on the crater!"),
		item("Earth", "🌍", "HELLO, EARTH", "Wave at home!"),
		item("Abduct", "👾", "SECRET RIDE", "Alien + beam = ?"),
	} },
} :: { View }

local viewOf: { [string]: View } = {}
for _, view in Discoveries.Views do
	for _, found in view.Items do
		viewOf[found.Id] = view
		Discoveries.Total += 1
	end
end

-- The view an item belongs to. id can be anything.
function Discoveries.ViewOf(id: unknown): View?
	return if typeof(id) == "string" then viewOf[id] else nil
end

-- The view behind a city look: the two rebirth offices have their own, every other look is the city.
function Discoveries.ViewFor(lookId: string): View
	for _, view in Discoveries.Views do
		if view.Id == lookId then
			return view
		end
	end
	return Discoveries.Views[1]
end

-- Only what the player can really see from their own window.
function Discoveries.CanSee(data: { Looks: { [string]: boolean }, Premium: boolean, Rebirths: number }, view: View): boolean
	local look = Looks.Find(view.Id)
	return look == nil or Looks.Owns(data, look)
end

function Discoveries.Count(found: { [string]: boolean }, view: View): number
	local count = 0
	for _, one in view.Items do
		if found[one.Id] then
			count += 1
		end
	end
	return count
end

return table.freeze(Discoveries)
