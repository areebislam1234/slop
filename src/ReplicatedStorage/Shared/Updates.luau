--!strict
-- What's new in the game, newest first. The window shows the first one. With every update: add one at the top, with a new code.
-- Codes of older updates keep working. Written without spaces, in capitals. Keep the lines short.
local Rewards = require(script.Parent.Rewards)

export type Update = {
	Name: string,
	Code: string,
	Reward: Rewards.Reward,
	Lines: { { Icon: string, Title: string, Sub: string } },
}

local Updates: { Update } = {
	{
		Name = "THE WINTER UPDATE",
		Code = "WINTERBYTE",
		Reward = { Builds = 5, BoostBuilds = 5 },
		Lines = {
			{ Icon = "😈", Title = "Admin abuse", Sub = "Every other Friday, 5:30 PM New York time. Coins rain. So do ducks." },
			{ Icon = "🔭", Title = "Look outside", Sub = "Tap EXPLORE. 20 things to find out there, and 3 secrets." },
			{ Icon = "🕹️", Title = "19 new mini-games", Sub = "Mazes, pop-ups, sneaky snacks and more. Rarer apps are harder!" },
			{ Icon = "🐝", Title = "8 new pets", Sub = "A bee, an octopus, a ghost, a fox and a penguin are free to earn!" },
			{ Icon = "🍪", Title = "Play with your desk", Sub = "Hold E, R, T, Y, U, F or G. A golden key pays!" },
			{ Icon = "🎯", Title = "Expert ranks", Sub = "30 ranks, from Intern to Legend. Turn on expert games in UPGRADES, then PATH." },
			{ Icon = "🎁", Title = "Big moments", Sub = "Rare finds, records and rebirths now get a show on the whole screen." },
			{ Icon = "🌙", Title = "Focus Mode", Sub = "A darker, calmer look. Turn it on in SHOP, then LOOKS." },
			{ Icon = "🧭", Title = "Startup paths", Sub = "Move fast, polish everything or go viral. Open UPGRADES, then PATH." },
			{ Icon = "🎯", Title = "Expert mode", Sub = "Harder mini-games with twice the bonus, and a leaderboard. You choose!" },
			{ Icon = "🌈", Title = "Rare collections", Sub = "Sets of Rainbow apps with their own mugs, and 10 very hard titles." },
			{ Icon = "⛄", Title = "Holidays are here", Sub = "Special quests and a city look to earn. It snows outside, too!" },
			{ Icon = "🤝", Title = "Server goal", Sub = "Everyone's builds fill one bar. When it's full, everyone who helped gets a gift." },
			{ Icon = "🌈", Title = "Fuse machine", Sub = "3 spare Shiny copies of an app make 1 Rainbow. It always works." },
			{ Icon = "🔁", Title = "Trading", Sub = "Swap spare Shiny and Rainbow apps with players here, or give one away." },
			{ Icon = "🎉", Title = "Live parties", Sub = "Sometimes the makers start one: 2x coins, 2x speed and 5x more Shiny apps, all free." },
		},
	},
}

return table.freeze(Updates)
