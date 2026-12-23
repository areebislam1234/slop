--!strict
-- Things that come back with time: gifts, the daily spin, the overnight build and the prompt of the day. All free, all drafts.
local Rewards = require(script.Parent.Rewards)

local MINUTE, HOUR, DAY = 60, 3600, 86400

export type Gift = { Id: string, Wait: number, Reward: Rewards.Reward }
export type Slice = { Weight: number, Text: string, Reward: Rewards.Reward }
export type Prompt = {
	Id: string,
	Name: string,
	Icon: string,
	Prompt: string,
	Reviews: { { Id: string, Author: string, Stars: number, Text: string } },
}

local Daily = {}

-- Each gift has its own timer, which starts again when it is claimed.
Daily.Gifts = {
	{ Id = "Tier15m", Wait = 15 * MINUTE, Reward = { Builds = 1 } },
	{ Id = "Tier30m", Wait = 30 * MINUTE, Reward = { Builds = 2 } },
	{ Id = "Tier1h", Wait = HOUR, Reward = { Builds = 3, BoostBuilds = 2 } },
	{ Id = "Tier6h", Wait = 6 * HOUR, Reward = { Builds = 10, BoostBuilds = 5 } },
} :: { Gift }

-- One free spin a day. Slice 1 is at the top of the wheel; the rest go clockwise. Weights add up to 100.
Daily.Slices = {
	{ Weight = 25, Text = "Coins", Reward = { Builds = 2 } },
	{ Weight = 20, Text = "Boost", Reward = { BoostBuilds = 3 } },
	{ Weight = 12, Text = "Lucky drop", Reward = { Drop = "Uncommon" } },
	{ Weight = 15, Text = "More coins", Reward = { Builds = 4 } },
	{ Weight = 12, Text = "Big boost", Reward = { BoostBuilds = 6 } },
	{ Weight = 3, Text = "Rare drop", Reward = { Drop = "Rare" } },
	{ Weight = 10, Text = "Lots of coins", Reward = { Builds = 8 } },
	{ Weight = 3, Text = "Dragon hoard", Reward = { Builds = 20 } },
} :: { Slice }

-- One big build that finishes while the player is away. It waits for them, however long that takes.
Daily.OvernightSeconds = 8 * HOUR
Daily.OvernightReward = { Builds = 25, Drop = "Uncommon" } :: Rewards.Reward

Daily.PromptAfterBuilds = 3 -- a new player learns the normal prompts first

-- Built once a day, with the player's best tier, and always golden.
Daily.Prompts = {
	{ Id = "Daily01", Name = "Pancake Weather Radar", Icon = "🥞", Prompt = "Predict when floating syrup clouds drift in", Reviews = {
		{ Id = "Daily01_R1", Author = "SyrupCaptain", Stars = 5, Text = "It said seventy percent chance of butter. I wore my raincoat to breakfast and I have never felt so ready." },
		{ Id = "Daily01_R2", Author = "WaffleWatcher", Stars = 4, Text = "Very good at pancakes, a little rude about waffles. One star off until it says sorry to my waffle." },
	} },
	{ Id = "Daily02", Name = "Rubber Duck Orchestra", Icon = "🦆", Prompt = "Conduct squeaky rubber ducks in harmony", Reviews = {
		{ Id = "Daily02_R1", Author = "MaestroQuack", Stars = 5, Text = "The third duck from the left is a genius. We gave it a standing ovation in the bathtub." },
		{ Id = "Daily02_R2", Author = "BubbleCritic", Stars = 4, Text = "Beautiful music, but the ducks keep asking for a longer lunch break. Honestly, fair." },
	} },
	{ Id = "Daily03", Name = "Sneaker Bounce Meter", Icon = "👟", Prompt = "Score how springy my jumping shoes feel", Reviews = {
		{ Id = "Daily03_R1", Author = "HopHopHenry", Stars = 5, Text = "My sneakers scored eleven out of ten. My left shoe is now impossible to talk to." },
		{ Id = "Daily03_R2", Author = "SocksOnly", Stars = 4, Text = "I tested my slippers and it just showed a picture of a nap. Accurate." },
	} },
	{ Id = "Daily04", Name = "Backyard Firefly Map", Icon = "✨", Prompt = "Sketch glowing paths for evening fireflies", Reviews = {
		{ Id = "Daily04_R1", Author = "GlowGetter", Stars = 5, Text = "The fireflies formed a line and used the crosswalk. I am so proud of them." },
		{ Id = "Daily04_R2", Author = "PorchPilot", Stars = 4, Text = "One firefly followed the map into my lemonade. It gave the lemonade five stars." },
	} },
	{ Id = "Daily05", Name = "Pillow Fort Intercom", Icon = "📻", Prompt = "Send walkie-talkie jokes between two forts", Reviews = {
		{ Id = "Daily05_R1", Author = "CushionCommander", Stars = 5, Text = "Fort B told a joke so good that Fort A fell down laughing. We are rebuilding with stronger pillows." },
		{ Id = "Daily05_R2", Author = "OverAndSnout", Stars = 4, Text = "My dog answered the intercom and is now in charge. Great app, new boss." },
	} },
	{ Id = "Daily06", Name = "Cartoon Comic Maker", Icon = "💥", Prompt = "Turn my doodles into bouncy comic panels", Reviews = {
		{ Id = "Daily06_R1", Author = "DoodleHero", Stars = 5, Text = "I drew a potato with a cape. It is now on issue nine and has its own sidekick, Gravy Boy." },
		{ Id = "Daily06_R2", Author = "StickFigureSue", Stars = 4, Text = "Every punch says KAPOW, even when the hero is only opening a door. I love it." },
	} },
	{ Id = "Daily07", Name = "Cozy Rainy Day Radio", Icon = "🌧️", Prompt = "Queue funny sounds for board game night", Reviews = {
		{ Id = "Daily07_R1", Author = "DiceAndSlice", Stars = 5, Text = "It played a tiny trumpet every time I lost. I have never enjoyed losing this much." },
		{ Id = "Daily07_R2", Author = "BlanketBurrito", Stars = 4, Text = "The rain sounds were so real that my cat asked for an umbrella." },
	} },
} :: { Prompt }

-- Days since 1970, UTC, so it changes for everyone at once.
function Daily.Today(now: number): number
	return now // DAY
end

-- Weeks start on Monday.
function Daily.Week(now: number): number
	return (now // DAY + 3) // 7
end

function Daily.PromptToday(now: number): Prompt
	return Daily.Prompts[(now // DAY + 3) % 7 + 1]
end

function Daily.GiftReadyIn(giftTimes: { [string]: number }, gift: Gift, now: number): number
	return math.max(0, (giftTimes[gift.Id] or now) + gift.Wait - now)
end

return table.freeze(Daily)
