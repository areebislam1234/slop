--!strict
-- The desk shop: everything a player can buy for the desk. Looks only, never a bonus. VibeCoin only, and prices are drafts.
-- Two sorts: a paint colors something that is always there (one per kind is on), a thing stands on the desk and can be moved,
-- turned and put away. Nothing is ever lost: what is put away can come back for free. Never rename an Id: it is saved.
export type Spot = { X: number, Z: number, Turn: number, Away: boolean? } -- studs from the monitor's middle; Z is toward the player; Turn: 0 to 7, in 45 degrees
export type Item = {
	Id: string,
	Kind: string,
	Name: string,
	Icon: string,
	Cost: number, -- 0: everybody has it
	Colors: { Color3 }?, -- a paint: the color, then the glow. Keyboards have a glow and then the keys from left to right.
	Material: Enum.Material?, -- for desks
	R: number?, -- a thing: half its width
	H: number?, -- and its height
	Home: Spot?, -- where it stands from the start
}
export type Kind = { Id: string, Icon: string, Name: string, Paint: boolean }

local hex = Color3.fromHex
local DeskItems = {
	Top = -1.98, -- the desk's surface, from the monitor's middle
	Turns = 8,
}

DeskItems.Kinds = {
	{ Id = "Pc", Icon = "🖥️", Name = "PCs", Paint = false },
	{ Id = "Monitor", Icon = "📺", Name = "SCREEN", Paint = true },
	{ Id = "Keys", Icon = "⌨️", Name = "KEYS", Paint = true },
	{ Id = "Mouse", Icon = "🖱️", Name = "MOUSE", Paint = true },
	{ Id = "Pad", Icon = "🟪", Name = "PADS", Paint = true },
	{ Id = "Desk", Icon = "🟫", Name = "DESKS", Paint = true },
	{ Id = "Plants", Icon = "🌱", Name = "PLANTS", Paint = false },
	{ Id = "Lights", Icon = "💡", Name = "LIGHTS", Paint = false },
	{ Id = "Toys", Icon = "🧸", Name = "TOYS", Paint = false },
	{ Id = "Snacks", Icon = "🍩", Name = "SNACKS", Paint = false },
} :: { Kind }

local function paint(kind: string, id: string, name: string, icon: string, cost: number, ...: string): Item
	local colors = {}
	for _, color in { ... } do
		table.insert(colors, hex(color))
	end
	return { Id = kind .. id, Kind = kind, Name = name, Icon = icon, Cost = cost, Colors = colors }
end
local function desk(id: string, name: string, icon: string, cost: number, top: string, legs: string, material: Enum.Material): Item
	local item = paint("Desk", id, name, icon, cost, top, legs)
	item.Material = material
	return item
end
local function thing(kind: string, id: string, name: string, icon: string, cost: number, r: number, h: number, home: Spot?): Item
	return { Id = id, Kind = kind, Name = name, Icon = icon, Cost = cost, R = r, H = h, Home = home }
end

DeskItems.List = {
	thing("Pc", "PcMidnight", "Midnight", "", 5_000, 0.55, 1.45),
	thing("Pc", "PcPink", "Kitty", "", 20_000, 0.55, 1.65),
	thing("Pc", "PcMint", "Froggy", "", 20_000, 0.55, 1.65),
	thing("Pc", "PcSnow", "Snow", "", 60_000, 0.55, 1.45),
	thing("Pc", "PcRainbow", "Rainbow", "", 500_000, 0.55, 1.45),
	thing("Pc", "PcGold", "Golden", "", 50_000_000, 0.55, 1.45),

	paint("Monitor", "Classic", "Classic", "📺", 0), -- the rebirth gems keep their own color
	paint("Monitor", "Pink", "Pink", "🌸", 10_000, "ff8fcf"),
	paint("Monitor", "Mint", "Mint", "🍃", 10_000, "7ff0c4"),
	paint("Monitor", "Lilac", "Lilac", "🔮", 10_000, "b78bff"),
	paint("Monitor", "Snow", "Snow", "🤍", 30_000, "f4f7ff"),
	paint("Monitor", "Night", "Night", "🌙", 30_000, "2a2f52"),
	paint("Monitor", "Sunny", "Sunny", "🌻", 90_000, "ffc42e"),
	paint("Monitor", "Lava", "Lava", "🌋", 5_000_000, "ff5a1f"),

	paint("Keys", "Rainbow", "Rainbow", "🌈", 0),
	paint("Keys", "Berry", "Berry", "🍓", 4_000, "ff5a9a", "ff8fc0", "ffffff", "ffb3d6"),
	paint("Keys", "Ocean", "Ocean", "🐬", 4_000, "22c1ff", "2b7fff", "8fe3ff", "ffffff"),
	paint("Keys", "Matcha", "Matcha", "🍵", 15_000, "9be36a", "5fae5a", "fff6e0", "b9e59a"),
	paint("Keys", "Grape", "Grape", "🍇", 15_000, "a35bff", "6a3fd6", "d9c2ff", "9b6bff"),
	paint("Keys", "Snow", "Snow", "🤍", 40_000, "ffffff", "ffffff", "e6ecff"),
	paint("Keys", "Night", "Night", "🌙", 40_000, "35e6ff", "1c2140", "2b3266"),
	paint("Keys", "Gold", "Golden", "👑", 8_000_000, "ffd23f", "ffd23f", "fff0a0", "ffb52e"),

	paint("Mouse", "Snow", "Snow", "🤍", 0),
	paint("Mouse", "Pink", "Pink", "🌸", 2_000, "ff8fcf", "ff4fa8"),
	paint("Mouse", "Mint", "Mint", "🍃", 2_000, "8ff0cc", "17a894"),
	paint("Mouse", "Bee", "Bee", "🐝", 8_000, "ffd23f", "2a2118"),
	paint("Mouse", "Night", "Night", "🌙", 25_000, "20264a", "a35bff"),
	paint("Mouse", "Cherry", "Cherry", "🍒", 25_000, "e8304a", "ffb3c4"),

	paint("Pad", "Classic", "Classic", "🌌", 0),
	paint("Pad", "Blossom", "Blossom", "🌸", 3_000, "ffb8de", "ff5ab0"),
	paint("Pad", "Froggy", "Froggy", "🐸", 3_000, "a8e87a", "2fae4a"),
	paint("Pad", "Ocean", "Ocean", "🐬", 10_000, "5cc8ff", "ffffff"),
	paint("Pad", "Kitty", "Kitty", "🐱", 10_000, "ffe0b8", "ff9a4a"),
	paint("Pad", "Hearts", "Hearts", "💖", 35_000, "d9b8ff", "ff6fc4"),
	paint("Pad", "Stars", "Stars", "⭐", 35_000, "27307a", "ffd23f"),
	paint("Pad", "Clouds", "Clouds", "☁️", 120_000, "8fd0ff", "ffffff"),
	paint("Pad", "Lava", "Lava", "🔥", 2_000_000, "3a0f14", "ff5a1f"),

	paint("Desk", "Classic", "Classic", "🟫", 0), -- the look of the desk upgrade
	desk("Pink", "Pink", "🌸", 15_000, "ffb0da", "ffffff", Enum.Material.SmoothPlastic),
	desk("White", "White", "🤍", 40_000, "f6f3ee", "d9a86c", Enum.Material.SmoothPlastic),
	desk("Mint", "Mint", "🍃", 40_000, "a6f0d2", "ffffff", Enum.Material.SmoothPlastic),
	desk("Cherry", "Cherry", "🍒", 80_000, "8a3a2c", "5a2219", Enum.Material.Wood),
	desk("Night", "Night", "🌙", 150_000, "23284a", "35e6ff", Enum.Material.SmoothPlastic),
	desk("Marble", "Marble", "🏛️", 1_000_000, "f2f4fa", "ffd23f", Enum.Material.Marble),
	desk("Gold", "Golden", "👑", 25_000_000, "ffcf3a", "fff0a0", Enum.Material.Foil),

	thing("Plants", "Plant", "Bud", "🌿", 0, 0.49, 2.2, { X = 3.5, Z = -0.22, Turn = 0 }),
	thing("Plants", "Cactus", "Cactus", "", 3_000, 0.4, 1.2),
	thing("Plants", "Sunflower", "Sunny", "", 12_000, 0.45, 1.7),
	thing("Plants", "Blossom", "Blossom", "", 80_000, 0.6, 1.5),
	thing("Plants", "Crystal", "Crystals", "", 5_000_000, 0.55, 1.3),

	thing("Lights", "Lamp", "Lamp", "💡", 0, 0.5, 2.1, { X = -3.6, Z = -0.42, Turn = 0 }),
	thing("Lights", "Lava", "Lava lamp", "", 8_000, 0.32, 1.5),
	thing("Lights", "Moon", "Moon", "", 40_000, 0.42, 1.05),
	thing("Lights", "Heart", "Heart", "", 120_000, 0.5, 1.1),
	thing("Lights", "Arch", "Rainbow", "", 2_000_000, 0.7, 0.85),

	thing("Toys", "Rocket", "Rocket", "🚀", 0, 0.55, 1.4, { X = -4.45, Z = -0.4, Turn = 0 }),
	thing("Toys", "Duck", "Ducky", "🦆", 0, 0.38, 0.9, { X = 2.75, Z = 0.43, Turn = 0 }),
	thing("Toys", "Teddy", "Teddy", "", 6_000, 0.42, 1.0),
	thing("Toys", "Cube", "Cube", "", 15_000, 0.36, 0.6),
	thing("Toys", "Dino", "Dino", "", 50_000, 0.45, 1.05),
	thing("Toys", "Robot", "Robot", "", 200_000, 0.4, 1.2),
	thing("Toys", "Trophy", "Trophy", "", 10_000_000, 0.4, 1.15),

	thing("Snacks", "Coffee", "Mug", "☕", 0, 0.49, 0.8, { X = -2.55, Z = 0.43, Turn = 0 }), -- its color is in LOOKS
	thing("Snacks", "Cookie", "Cookie", "🍪", 0, 0.31, 0.15, { X = -1.72, Z = 0.62, Turn = 0 }),
	thing("Snacks", "Donut", "Donut", "", 2_000, 0.36, 0.3),
	thing("Snacks", "Boba", "Boba", "", 10_000, 0.28, 1.15),
	thing("Snacks", "Cake", "Cake", "", 35_000, 0.4, 0.75),
	thing("Snacks", "Ramen", "Ramen", "", 90_000, 0.45, 0.7),
} :: { Item }

local byId: { [string]: Item } = {}
DeskItems.Start = {} :: { [string]: string } -- the paint of each kind that is on from the start
for _, item in DeskItems.List do
	byId[item.Id] = item
	if item.Colors and item.Cost == 0 then
		DeskItems.Start[item.Kind] = item.Id
	end
end

-- id can be anything.
function DeskItems.Find(id: unknown): Item?
	return if typeof(id) == "string" then byId[id] else nil
end

function DeskItems.Owns(owned: { [string]: boolean }, item: Item): boolean
	return item.Cost == 0 or owned[item.Id] == true
end

-- Where a thing stands, or nil if it is put away or was never bought.
function DeskItems.SpotOf(spots: { [string]: Spot }, item: Item): Spot?
	local spot = spots[item.Id] or item.Home
	return if spot and not spot.Away then spot else nil
end

-- The closest place that is on the desk and not in front of the screen or on the keyboard.
function DeskItems.Clamp(item: Item, x: number, z: number): (number, number)
	local r = item.R or 0.4
	local inner = if (item.H or 1) > 0.95 then 2.45 + r elseif x < 0 then 1.4 + r else 2 + r
	local side = if x < 0 then -1 else 1
	local function round(value: number): number
		return math.floor(value * 100 + 0.5) / 100
	end
	z = round(math.clamp(z, -0.6, 1.25))
	local outer = math.max(inner, 4.45 - math.max(z, 0) * 1.1) -- closer to the player, the view is narrower
	return side * round(math.clamp(math.abs(x), inner, outer)), z
end

-- The emptiest place for a new thing.
function DeskItems.FreeSpot(spots: { [string]: Spot }, item: Item): Spot
	local best, bestRoom = { X = 3.5, Z = 0.6, Turn = 0 }, -math.huge
	for _, side in { 1, -1 } do
		for x = 2.4, 4.4, 0.4 do
			for z = -0.5, 1, 0.3 do
				local atX, atZ = DeskItems.Clamp(item, x * side, z)
				local room = math.huge
				for _, other in DeskItems.List do
					local spot = if other ~= item and other.R then DeskItems.SpotOf(spots, other) else nil
					if spot then
						room = math.min(room, Vector2.new(spot.X - atX, spot.Z - atZ).Magnitude - (other.R :: number) - (item.R :: number))
					end
				end
				if room > bestRoom then
					best, bestRoom = { X = atX, Z = atZ, Turn = if side > 0 then 7 else 1 }, room -- looks at the player
				end
			end
		end
	end
	return best
end

return table.freeze(DeskItems)
