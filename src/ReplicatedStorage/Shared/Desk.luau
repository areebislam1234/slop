--!strict
-- The things on the desk a player can play with, each with its own key. The animation always plays;
-- the small reward comes back after WaitSeconds. The timer is Data.GiftTimes["Desk" .. Id]. Numbers are drafts.
-- Keys: stay away from W, A, S, D, the arrows, Space and the numbers, which the mini-games use.
local Rewards = require(script.Parent.Rewards)

export type Item = { Id: string, Key: string, Word: string, Emoji: string, Reward: Rewards.Reward }

local Desk = { WaitSeconds = 10 * 60 }

Desk.List = {
	{ Id = "Pet", Key = "E", Word = "Pet", Emoji = "💖", Reward = { Builds = 0.5 } },
	{ Id = "Rocket", Key = "R", Word = "Launch", Emoji = "🔥", Reward = { Builds = 0.5 } },
	{ Id = "Coffee", Key = "F", Word = "Sip", Emoji = "☕", Reward = { BoostBuilds = 1 } }, -- coffee makes the next build pay double
	{ Id = "Cookie", Key = "T", Word = "Bite", Emoji = "😋", Reward = { Builds = 0.5 } },
	{ Id = "Plant", Key = "Y", Word = "Water", Emoji = "💧", Reward = { Builds = 0.5 } },
	{ Id = "Duck", Key = "U", Word = "Squeak", Emoji = "🎵", Reward = { Builds = 0.5 } },
	{ Id = "Lamp", Key = "G", Word = "Light", Emoji = "💡", Reward = { Builds = 0.5 } },
} :: { Item }

-- id can be anything. Nil if there is no such thing on the desk.
function Desk.Find(id: unknown): Item?
	for _, item in Desk.List do
		if item.Id == id then
			return item
		end
	end
	return nil
end

-- Seconds until it pays again; 0 or less when it is ready.
function Desk.ReadyIn(giftTimes: { [string]: number }, item: Item, now: number): number
	return (giftTimes["Desk" .. item.Id] or 0) + Desk.WaitSeconds - now
end

return table.freeze(Desk)
