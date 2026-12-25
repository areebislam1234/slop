--!strict
-- Cosmetics: the city outside the window, and the mug. Looks only, never a bonus. Prices are drafts.
-- Never rename an Id: it is saved in Data.Looks.
export type Look = {
	Id: string,
	Kind: "City" | "Mug",
	Name: string,
	Icon: string,
	Colors: { Color3 }, -- City: the sky from top to bottom. Mug: one color.
	Cost: number?, -- in VibeCoin
	From: string?, -- how to earn it, for looks that aren't sold
	Rebirths: number?, -- a whole new office view (OfficeViews), free from this many rebirths on
}

local hex = Color3.fromHex
local List: { Look } = {
	{ Id = "Sunset", Kind = "City", Name = "Sunset City", Icon = "🌇", Colors = { hex("4a1fa8"), hex("a02fc4"), hex("ff5fa8"), hex("ffb07a") }, Cost = 0 },
	{ Id = "Midnight", Kind = "City", Name = "Midnight City", Icon = "🌙", Colors = { hex("070b2e"), hex("14206b"), hex("27449e"), hex("4a7fd0") }, Cost = 20_000 },
	{ Id = "Candy", Kind = "City", Name = "Candy City", Icon = "🍭", Colors = { hex("ff7fd0"), hex("ffa8dc"), hex("ffd0e8"), hex("fff0c8") }, Cost = 150_000 },
	{ Id = "Ocean", Kind = "City", Name = "Ocean City", Icon = "🌊", Colors = { hex("06406e"), hex("0a7fa8"), hex("22c4c4"), hex("b0fff0") }, Cost = 1_000_000 },
	{ Id = "Volcano", Kind = "City", Name = "Lava City", Icon = "🌋", Colors = { hex("2b0614"), hex("8a1224"), hex("ff5a1f"), hex("ffc23d") }, Cost = 250_000_000 },
	{ Id = "Crystal", Kind = "City", Name = "Crystal City", Icon = "🔮", Colors = { hex("2a0a5e"), hex("6a2fd6"), hex("3ad0ff"), hex("e8d8ff") }, Cost = 5_000_000_000 },
	{ Id = "Cosmic", Kind = "City", Name = "Cosmic City", Icon = "🌠", Colors = { hex("05030f"), hex("2b0f5a"), hex("d02f9c"), hex("ffb84a") }, Cost = 60_000_000_000 },
	{ Id = "Hologram", Kind = "City", Name = "Hologram City", Icon = "💠", Colors = { hex("0a2a5e"), hex("1fd6d6"), hex("ff6fe0"), hex("fff6a8") }, From = "🏅 Season step 30" },
	{ Id = "Morning", Kind = "City", Name = "Fresh Morning", Icon = "🌅", Colors = { hex("4aa8ff"), hex("8fd0ff"), hex("d8f0ff"), hex("fff3c0") }, From = "✅ First Steps" },
	{ Id = "Aurora", Kind = "City", Name = "Aurora Night", Icon = "🌌", Colors = { hex("0a0f3a"), hex("0f5a6e"), hex("2fd08f"), hex("8a5bff") }, From = "🎟️ Pass step 10" },
	{ Id = "Golden", Kind = "City", Name = "Golden City", Icon = "🏆", Colors = { hex("6e2f0a"), hex("c4700f"), hex("ffb52e"), hex("fff0a0") }, From = "👑 Roblox Plus" },
	{ Id = "Friendship", Kind = "City", Name = "Friendship City", Icon = "💖", Colors = { hex("5a1fd0"), hex("ff4fa8"), hex("ff9ac8"), hex("9ff0ff") }, From = "💌 Invite 3 friends" },
	{ Id = "Winter", Kind = "City", Name = "Snowy City", Icon = "⛄", Colors = { hex("1b2f6e"), hex("4a78c4"), hex("a8d4f5"), hex("f4fbff") }, From = "🔁 Every December" },
	{ Id = "Hearts", Kind = "City", Name = "Kindness City", Icon = "💌", Colors = { hex("7a1248"), hex("d43a7c"), hex("ff8fb8"), hex("ffe0ec") }, From = "🔁 Every February" },
	{ Id = "Bloom", Kind = "City", Name = "Blossom City", Icon = "🌷", Colors = { hex("5a8ff0"), hex("a8c8ff"), hex("ffc4e4"), hex("fff4c8") }, From = "🔁 Every spring" },
	{ Id = "Splash", Kind = "City", Name = "Beach City", Icon = "🏖️", Colors = { hex("0a7fe0"), hex("3cc4f5"), hex("a0f0ff"), hex("ffe8a8") }, From = "🔁 Every July" },
	{ Id = "Spooky", Kind = "City", Name = "Pumpkin City", Icon = "🎃", Colors = { hex("1a0a33"), hex("5a1f7a"), hex("e0641f"), hex("ffb84a") }, From = "🔁 Every October" },
	{ Id = "Penthouse", Kind = "City", Name = "Sky Penthouse", Icon = "🏙️", Colors = { hex("5a2fd0"), hex("ff6fc0"), hex("ffb37a"), hex("ffe6a8") }, From = "💎 Rebirth 5", Rebirths = 5 },
	{ Id = "MoonBase", Kind = "City", Name = "Moon Base", Icon = "🚀", Colors = { hex("03041a"), hex("0a0d38"), hex("1b1f66"), hex("3a2f8a") }, From = "💎 Rebirth 10", Rebirths = 10 },
	{ Id = "Coral", Kind = "Mug", Name = "Coral Mug", Icon = "☕", Colors = { hex("ff7a4d") }, Cost = 0 },
	{ Id = "Lime", Kind = "Mug", Name = "Lime Mug", Icon = "🍏", Colors = { hex("7de04a") }, Cost = 5_000 },
	{ Id = "Sky", Kind = "Mug", Name = "Sky Mug", Icon = "💙", Colors = { hex("4fc4ff") }, Cost = 40_000 },
	{ Id = "Diamond", Kind = "Mug", Name = "Diamond Mug", Icon = "💎", Colors = { hex("b8f0ff") }, Cost = 1_000_000_000 },
	{ Id = "Disco", Kind = "Mug", Name = "Disco Mug", Icon = "🕺", Colors = { hex("d94dff") }, From = "🏅 Season step 20" },
	{ Id = "Grape", Kind = "Mug", Name = "Grape Mug", Icon = "🍇", Colors = { hex("9b4dff") }, From = "⭐ 30 reviews" },
	{ Id = "Bubblegum", Kind = "Mug", Name = "Bubblegum Mug", Icon = "🌸", Colors = { hex("ff6fc4") }, From = "🏅 Season step 10" },
	{ Id = "SpaceJam", Kind = "Mug", Name = "Space Mug", Icon = "🪐", Colors = { hex("5b3fd6") }, From = "🔁 Space Jam Week" },
	{ Id = "SnackAttack", Kind = "Mug", Name = "Waffle Mug", Icon = "🧇", Colors = { hex("e8a04a") }, From = "🔁 Snack Attack Week" },
	{ Id = "RetroArcade", Kind = "Mug", Name = "Arcade Mug", Icon = "🕹️", Colors = { hex("ff3b6b") }, From = "🔁 Retro Arcade Week" },
	{ Id = "PetParade", Kind = "Mug", Name = "Pawprint Mug", Icon = "🐾", Colors = { hex("2fd6a8") }, From = "🔁 Pet Parade Week" },
	{ Id = "Breakfast", Kind = "Mug", Name = "Syrup Mug", Icon = "🥞", Colors = { hex("b5651d") }, From = "🌈 Breakfast Club" },
	{ Id = "Critter", Kind = "Mug", Name = "Jungle Mug", Icon = "🦖", Colors = { hex("1f9d55") }, From = "🌈 Animal House" },
	{ Id = "Hardhat", Kind = "Mug", Name = "Hard Hat Mug", Icon = "👷", Colors = { hex("ff9f1c") }, From = "🌈 Master Builders" },
	{ Id = "Encore", Kind = "Mug", Name = "Encore Mug", Icon = "🎤", Colors = { hex("c81d77") }, From = "🌈 Music Night" },
	{ Id = "Blackhole", Kind = "Mug", Name = "Black Hole Mug", Icon = "🕳️", Colors = { hex("15132b") }, From = "🌈 Space Race" },
	{ Id = "Explorer", Kind = "Mug", Name = "Explorer Mug", Icon = "🔭", Colors = { hex("ff8a1f") }, From = "🔭 Find all in the city" },
	{ Id = "Skywhale", Kind = "Mug", Name = "Sky Whale Mug", Icon = "🐋", Colors = { hex("6fa8ff") }, From = "🔭 Find all in the Penthouse" },
	{ Id = "Alien", Kind = "Mug", Name = "Alien Mug", Icon = "👽", Colors = { hex("58e04a") }, From = "🔭 Find all on the Moon" },
	{ Id = "Sunshine", Kind = "Mug", Name = "Sunshine Mug", Icon = "🌻", Colors = { hex("ffd23f") }, From = "🎒 Founder Starter" },
}

local byId: { [string]: Look } = {}
for _, look in List do
	byId[look.Id] = look
end

local Looks = { List = table.freeze(List), Start = table.freeze({ City = "Sunset", Mug = "Coral" }) }

function Looks.Find(id: string): Look?
	return byId[id]
end

-- For ids that are already known to be real.
function Looks.Get(id: string): Look
	return byId[id]
end

function Looks.Owns(data: { Looks: { [string]: boolean }, Premium: boolean, Rebirths: number }, look: Look): boolean
	return look.Cost == 0 or data.Looks[look.Id] == true or (look.Id == "Golden" and data.Premium) or (look.Rebirths ~= nil and data.Rebirths >= look.Rebirths)
end

return table.freeze(Looks)
