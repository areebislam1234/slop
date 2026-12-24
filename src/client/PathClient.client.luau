--!strict
-- The PATH window (startup paths and expert mode) and the STATS window (rare collections and lifetime numbers).
-- Show only: the server decides.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BugGame = require(Shared:WaitForChild("BugGame"))
local Cards = require(Shared:WaitForChild("Cards"))
local Daily = require(Shared:WaitForChild("Daily"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Goals = require(Shared:WaitForChild("Goals"))
local Kit = require(Shared:WaitForChild("UIKit"))
local Paths = require(Shared:WaitForChild("Paths"))
local Ranks = require(Shared:WaitForChild("Ranks"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local UITheme = require(Shared:WaitForChild("UITheme"))

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local pathList = hud:WaitForChild("PathWindow"):WaitForChild("Body"):WaitForChild("List") :: ScrollingFrame
local statList = hud:WaitForChild("StatsWindow"):WaitForChild("Body"):WaitForChild("List") :: ScrollingFrame

local busy = false
local function ask(remoteName: string, value: any): boolean
	if busy then
		return false
	end
	busy = true
	local result = Kit.Ask(remoteName, value)
	busy = false
	return result ~= nil
end

-- PATH
local pathTop = Kit.Section(pathList, "", 0)
local pathRows: { [string]: Kit.Row } = {}
for i, path in Paths.List do
	pathRows[path.Id] = Kit.Row(pathList, i, {
		Icon = path.Icon,
		Title = path.Name,
		Sub = path.Text .. " " .. path.For .. ".",
		Tint = UITheme.Button("Reward"),
		Button = function()
			if Kit.Data().Path == path.Id then
				Kit.Play("LockedBump")
			elseif ask("ChoosePath", path.Id) then
				Kit.Celebrate(nil)
				Kit.News(string.format("%s NEW PATH: %s!", path.Icon, path.Name:upper()))
			end
		end,
	})
end
Kit.Section(pathList, "FEELING BRAVE?", 10)
local bonus = GameConfig.SkillBonusMax * 100
local expertRow = Kit.Row(pathList, 11, {
	Icon = "🎯",
	Title = "Expert mini-games",
	Sub = string.format("Faster games and tighter timing, but up to +%d%% coins instead of +%d%%.", bonus * BugGame.ExpertBonusMult, bonus),
	Button = function()
		local on = not Kit.Data().Expert
		if ask("SetExpert", on) then
			Kit.Play("UnlockSuccess")
			Kit.News(if on then "🎯 EXPERT MODE ON, from your next build!" else "Expert mode off. Easy does it!")
		end
	end,
})
local rankRow = Kit.Row(pathList, 12, { Icon = "🏅", Title = "", Sub = "", Tint = UITheme.Button("Reward") })
local runRow = Kit.Row(pathList, 13, { Icon = "🔥", Title = "", Sub = "" })

local function refreshPaths(data: any)
	local open = data.BuildsDone >= Paths.BuildsNeeded
	local canSwitch = data.Path == "" or Daily.Today(os.time()) > data.PathDay
	pathTop.Text = if not open
		then string.format("Ship %d apps to open this: %d / %d", Paths.BuildsNeeded, data.BuildsDone, Paths.BuildsNeeded)
		elseif data.Path == "" then "How do you run your startup? Pick one, it's free!"
		elseif canSwitch then "Your path. You can switch once a day."
		else "You switched today. You can switch again tomorrow."
	for id, row in pathRows do
		if not open then
			Kit.SetButton(row, "🔒", "Off")
		elseif data.Path == id then
			Kit.SetButton(row, "YOURS", "Reward")
		else
			Kit.SetButton(row, if canSwitch then "PICK" else "TOMORROW", if canSwitch then "Go" else "Off")
		end
	end
	Kit.SetButton(expertRow, if not open then "🔒" elseif data.Expert then "ON" else "OFF", if open and data.Expert then "Go" else "Off")
	local points = data.TotalCounts.ExpertPoints or 0
	local rank = Ranks.At(points)
	rankRow.Title.Text = string.format("%s Rank: %s", Ranks.Icon(rank), Ranks.Name(rank))
	rankRow.Sub.Text = if rank == Ranks.Count
		then "The top of the ladder. Wow!"
		else string.format("%s / %s points to %s", Rewards.Short(points), Rewards.Short(Ranks.Needs(rank + 1)), Ranks.Name(rank + 1))
	runRow.Title.Text = string.format("Streak: %s   Best: %s", Rewards.Short(data.ExpertRun), Rewards.Short(data.ExpertBest))
	runRow.Sub.Text = string.format("Great games in a row. Each is worth %dx points now.", Ranks.StreakMult(data.ExpertRun))
	hud:SetAttribute("ReadyPath", open and data.Path == "")
end

-- STATS
Kit.Section(statList, "RARE COLLECTIONS", 0)
local goalRows = {}
for i, goal in Goals.Lists.Collection do
	table.insert(goalRows, Kit.GoalRow(statList, i, goal))
end
Kit.Section(statList, "YOUR STORY SO FAR", 100)

local function counted(list: { [string]: any }): number
	local count = 0
	for _, value in list do
		if value ~= 0 then
			count += 1
		end
	end
	return count
end

local short = Rewards.Short
-- { icon, big line, small print }
local STATS: { { Icon: string, Text: (any) -> (string, string) } } = {
	{ Icon = "📱", Text = function(data)
		return short(data.BuildsDone) .. " apps shipped", string.format("%d of %d different ones", counted(data.AppsShipped), #Cards)
	end },
	{ Icon = "💰", Text = function(data)
		return short(data.CoinsEarned) .. " VibeCoin earned", "Best single build: " .. short(data.BestPayout)
	end },
	{ Icon = "🌈", Text = function(data)
		return string.format("%d Rainbow and %d Shiny apps", counted(data.RainbowApps), counted(data.ShinyApps)), string.format("Different ones, out of %d each", #Cards)
	end },
	{ Icon = "⭐", Text = function(data)
		return short(data.TotalCounts.FiveStar or 0) .. " five-star reviews", string.format("%d different reviews, %s replies", counted(data.ReviewsSeen), short(data.TotalCounts.Reply or 0))
	end },
	{ Icon = "🐞", Text = function(data)
		return short(data.TotalCounts.PerfectBugs or 0) .. " great mini-game scores", short(data.TotalCounts.ExpertGreat or 0) .. " of them in expert mode"
	end },
	{ Icon = "💎", Text = function(data)
		return string.format("Rebirth %d", data.Rebirths), string.format("Coins x%d", data.Rebirths + 1)
	end },
	{ Icon = "🧭", Text = function(data)
		local parts = {}
		for _, path in Paths.List do
			table.insert(parts, path.Icon .. " " .. short(data.TotalCounts["Path" .. path.Id] or 0))
		end
		return Paths.Get(data.Path).Name, "Apps shipped on each path: " .. table.concat(parts, "  ")
	end },
	{ Icon = "⏰", Text = function(data)
		return string.format("%d h %d min played", data.PlaySeconds // 3600, data.PlaySeconds % 3600 // 60), string.format("%d daily rewards claimed.", data.StreakDay)
	end },
}
local statRows: { Kit.Row } = {}
for i in STATS do
	statRows[i] = Kit.Row(statList, 100 + i, { Icon = STATS[i].Icon, Title = "", Sub = "" })
end

local function refreshStats(data: any)
	local ready = false
	for _, refresh in goalRows do
		ready = refresh(data) or ready
	end
	hud:SetAttribute("ReadyStats", ready)
	for i, stat in STATS do
		statRows[i].Title.Text, statRows[i].Sub.Text = stat.Text(data)
	end
end

local told = false
Kit.OnData(function(data)
	refreshPaths(data)
	refreshStats(data)
	-- Once per visit, right when the paths open.
	if data.BuildsDone == Paths.BuildsNeeded and data.Path == "" and not told then
		told = true
		Kit.News("🧭 NEW: startup paths! Open UPGRADES, then PATH")
	end
end)
