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
		Sub = "",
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
-- What a path changes, as chips: 1.25 is "+25%". lessIsGood: for time.
local function change(icon: string, mult: number, lessIsGood: boolean?): string
	return string.format("%s%s %+d%%", if (mult < 1) == (lessIsGood == true) then "+" else "-", icon, math.round((mult - 1) * 100))
end
for _, path in Paths.List do
	local chips = {}
	if path.TimeMult ~= 1 then
		table.insert(chips, change("⏱️", path.TimeMult, true))
	end
	if path.StarMult ~= 1 then
		table.insert(chips, string.format("+⭐ x%d", path.StarMult))
	end
	table.insert(chips, change("💰", path.PayMult))
	table.insert(chips, path.For)
	Kit.Chips(pathRows[path.Id], chips)
end
Kit.Section(pathList, "EXPERT", 10)
local bonus = GameConfig.SkillBonusMax * 100
local expertRow = Kit.Row(pathList, 11, {
	Icon = "🎯",
	Title = "Expert mini-games",
	Sub = "",
	Button = function()
		local on = not Kit.Data().Expert
		if ask("SetExpert", on) then
			Kit.Play("UnlockSuccess")
			Kit.News(if on then "🎯 EXPERT MODE ON, from your next build!" else "Expert mode off. Easy does it!")
		end
	end,
})
Kit.Chips(expertRow, { "-🔥 Harder", string.format("+💰 up to +%d%%", bonus * BugGame.ExpertBonusMult) })
local rankRow = Kit.Row(pathList, 12, { Icon = "🏅", Title = "", Sub = "", Bar = true, Tint = UITheme.Button("Reward") })
local runRow = Kit.Row(pathList, 13, { Icon = "🔥", Title = "", Sub = "" })

local function refreshPaths(data: any)
	local open = data.BuildsDone >= Paths.BuildsNeeded
	local canSwitch = data.Path == "" or Daily.Today(os.time()) > data.PathDay
	pathTop.Text = if not open
		then string.format("🔒 SHIP APPS: %d / %d", data.BuildsDone, Paths.BuildsNeeded)
		elseif data.Path == "" then "PICK ONE, IT'S FREE!"
		elseif canSwitch then "YOUR PATH"
		else "YOUR PATH  🔒 until tomorrow"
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
	local top = rank == Ranks.Count
	rankRow.Icon.Text = if rank == 0 then "🏅" else Ranks.Icon(rank)
	rankRow.Title.Text = Ranks.Name(rank)
	rankRow.Sub.Text = if top then "👑 TOP RANK!" else string.format("> %s %s", Ranks.Icon(rank + 1), Ranks.Name(rank + 1))
	Kit.SetBar(rankRow, points, Ranks.Needs(math.min(rank + 1, Ranks.Count)))
	runRow.Title.Text = "Streak " .. Rewards.Short(data.ExpertRun)
	Kit.Chips(runRow, { "🏆 Best " .. Rewards.Short(data.ExpertBest), string.format("+🏅 x%d points", Ranks.StreakMult(data.ExpertRun)) })
	hud:SetAttribute("ReadyPath", open and data.Path == "")
end

-- STATS
Kit.Section(statList, "COLLECTIONS", 0)
local goalRows = {}
for i, goal in Goals.Lists.Collection do
	table.insert(goalRows, Kit.GoalRow(statList, i, goal))
end
Kit.Section(statList, "YOUR STATS", 100)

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
-- { icon, big line, chips }
local STATS: { { Icon: string, Text: (any) -> (string, { string }) } } = {
	{ Icon = "📱", Text = function(data)
		return short(data.BuildsDone) .. " apps", { string.format("📖 %d / %d", counted(data.AppsShipped), #Cards) }
	end },
	{ Icon = "💰", Text = function(data)
		return short(data.CoinsEarned) .. " VibeCoin", { "🏆 Best " .. short(data.BestPayout) }
	end },
	{ Icon = "🌈", Text = function(data)
		return "Special apps", { string.format("🌈 %d / %d", counted(data.RainbowApps), #Cards), string.format("✨ %d / %d", counted(data.ShinyApps), #Cards) }
	end },
	{ Icon = "⭐", Text = function(data)
		return short(data.TotalCounts.FiveStar or 0) .. " five-stars", { "📖 " .. counted(data.ReviewsSeen) .. " reviews", "💬 " .. short(data.TotalCounts.Reply or 0) }
	end },
	{ Icon = "🐞", Text = function(data)
		return short(data.TotalCounts.PerfectBugs or 0) .. " great scores", { "🎯 " .. short(data.TotalCounts.ExpertGreat or 0) .. " expert" }
	end },
	{ Icon = "💎", Text = function(data)
		return string.format("Rebirth %d", data.Rebirths), { string.format("+💰 x%d", data.Rebirths + 1) }
	end },
	{ Icon = "🧭", Text = function(data)
		local parts = {}
		for _, path in Paths.List do
			table.insert(parts, path.Icon .. " " .. short(data.TotalCounts["Path" .. path.Id] or 0))
		end
		return Paths.Get(data.Path).Name, parts
	end },
	{ Icon = "⏰", Text = function(data)
		return string.format("%dh %dm", data.PlaySeconds // 3600, data.PlaySeconds % 3600 // 60), { string.format("📅 %d days", data.StreakDay) }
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
		local title, chips = stat.Text(data)
		statRows[i].Title.Text = title
		Kit.Chips(statRows[i], chips)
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
