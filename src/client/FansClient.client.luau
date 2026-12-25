--!strict
-- Reviews and what comes after them: the news banner, replies, fix-its, the Review Wall, My Apps and the leaderboards. Show only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildStats = require(Shared:WaitForChild("BuildStats"))
local Cards = require(Shared:WaitForChild("Cards"))
local Daily = require(Shared:WaitForChild("Daily"))
local Drops = require(Shared:WaitForChild("Drops"))
local Fans = require(Shared:WaitForChild("Fans"))
local Goals = require(Shared:WaitForChild("Goals"))
local Ideas = require(Shared:WaitForChild("Ideas"))
local Kit = require(Shared:WaitForChild("UIKit"))
local AppArt = require(Shared:WaitForChild("AppArt"))
local Reviews = require(Shared:WaitForChild("Reviews"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local Versions = require(Shared:WaitForChild("Versions"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes") :: any

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local answerButton = hud:WaitForChild("ReviewToastFrame"):WaitForChild("AnswerButton") :: TextButton
local reviewsPanel = hud:WaitForChild("SideRight"):WaitForChild("ReviewWallPanel")
local REPLIES_SHOWN = 3
local COMBO_NEWS = 3 -- good reviews in a row before it's news

local rng = Random.new()
local lastReview: any = nil
local canFix = false
local busy = false

local function listOf(windowName: string): Instance
	return hud:WaitForChild(windowName):WaitForChild("Body"):WaitForChild("List")
end
local function whenOpened(windowName: string, fill: () -> ())
	local window = hud:WaitForChild(windowName) :: Frame
	window:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.Visible and Kit.Data() then
			fill()
		end
	end)
end

-- Every review there is, in the order of the wall.
local allReviews: { any } = {}
for _, review in Reviews do
	table.insert(allReviews, review)
end
for _, idea in Ideas.List do
	for _, review in idea.Reviews do
		table.insert(allReviews, review)
	end
end
for _, prompt in Daily.Prompts do
	for _, review in prompt.Reviews do
		table.insert(allReviews, review)
	end
end
for chapter = 1, Fans.ChapterCount do
	table.insert(allReviews, Fans.Chapter(chapter))
end

local function answer(remoteName: string, value: string)
	if busy then
		return
	end
	busy = true
	local result = Kit.Ask(remoteName, value)
	busy = false
	if result then
		hud.OpenWindow:Fire("")
		if result.Reward then
			Kit.Celebrate(result.Reward)
		else
			Kit.News("Reply sent! (Reply coins are used up for today)")
		end
	end
end

local function quote(list: Instance)
	local label = Kit.Text(list, string.format('%s: "%s"', lastReview.Author, lastReview.Text), 25, UITheme.Muted)
	label.Size = UDim2.new(1, 0, 0, 112)
	label.TextWrapped = true
	label.LayoutOrder = 0
end

local function fillReplies()
	local list = listOf("ReplyWindow")
	Kit.Clear(list)
	quote(list)
	local choices = table.clone(Fans.Replies)
	rng:Shuffle(choices)
	for i = 1, REPLIES_SHOWN do
		local reply = choices[i]
		local row = Kit.Row(list, i, { Icon = "✉️", Title = reply.Label, Sub = reply.Text, Button = function()
			answer("ReplyReview", reply.Id)
		end })
		Kit.SetButton(row, "SEND", "Go")
	end
end

local FIX_ICONS = { Safe = "🧯", Bold = "💪", Chaos = "🌀" }
local function fillFix()
	local list = listOf("FixWindow")
	local data = Kit.Data()
	Kit.Clear(list)
	local fix = Fans.FixFor(data.FixCard) :: any
	hud.FixWindow.Header.TitleLabel.Text = "🔧 " .. fix.Title
	local label = Kit.Text(list, fix.Prompt .. " What do we do?", 30)
	label.Size = UDim2.new(1, 0, 0, 44)
	for i, id in Fans.ChoiceOrder do
		local choice = (Fans.Choices :: any)[id]
		local row = Kit.Row(list, i, {
			Icon = (FIX_ICONS :: any)[id],
			Title = fix[id],
			Sub = string.format("%s: %s VibeCoin now. %s.", id, Rewards.Text(data, { Builds = choice.Builds }), choice.Cost),
			Button = function()
				answer("FixIt", id)
			end,
		})
		Kit.SetButton(row, "PICK", "Go")
	end
end

answerButton.Activated:Connect(function()
	hud.OpenWindow:Fire(if canFix then "Fix" else "Reply")
end)
whenOpened("ReplyWindow", fillReplies)
whenOpened("FixWindow", fillFix)

Remotes.BuildCompleted.OnClientEvent:Connect(function(result: any)
	lastReview = result.Review
	local extra = result.Extra
	canFix = extra.CanFix
	answerButton.Visible = true;
	(answerButton:FindFirstChild("Label") :: TextLabel).Text = if canFix then "🔧 FIX IT!" else "💬 REPLY"
	Kit.Paint(answerButton, UITheme.Button(if canFix then "Reward" else "Off"))

	-- The biggest news wins; one banner per build. A new app or a special version gets its own show in BigMoments.
	local drop = Kit.DropText(extra.Drop)
	if (extra.Drop and extra.Drop.CardId) or extra.Version then
		return
	elseif extra.Mastery then
		Kit.Play("StreakClaim")
		Kit.News(string.format("%s MASTERY! +%s VibeCoin", string.rep("★", extra.Mastery), Rewards.Short(extra.Coins)))
	elseif drop then
		Kit.News(drop)
	elseif extra.FiveStar then
		Kit.News(string.format("★★★★★ Builds pay +%d%% for %d builds!", BuildStats.StarBoost(Kit.Data()) * 100 + 0.5, Fans.StarBuilds))
	elseif extra.Combo >= COMBO_NEWS then
		Kit.News(string.format("🔥 %d GOOD REVIEWS IN A ROW!", extra.Combo))
	end
end)

-- Review Wall
local function fillReviews()
	local list = listOf("ReviewsWindow")
	local data = Kit.Data()
	Kit.Clear(list)
	for i, goal in Goals.Lists.Reviews do
		if not data.GoalsClaimed[goal.Id] then
			Kit.GoalRow(list, i, goal)(data)
		end
	end
	for i, review in allReviews do
		if data.ReviewsSeen[review.Id] then
			local frame = Kit.Row(list, 10 + i, {
				Icon = tostring(review.Stars) .. "★",
				Title = review.Author .. "  " .. string.rep("★", review.Stars),
				Sub = review.Text,
				Tint = UITheme.Button(if review.Stars >= 4 then "Reward" elseif review.Stars == 3 then "Off" else "Stop"),
			})
			frame.Frame.Size = UDim2.new(1, 0, 0, 160)
			frame.Sub.Size = UDim2.new(1, -122, 0, 106)
		end
	end
	if next(data.ReviewsSeen) == nil then
		local empty = Kit.Text(list, "Ship an app and its review goes up here!", 32, UITheme.Muted)
		empty.Size = UDim2.new(1, 0, 0, 80)
		empty.LayoutOrder = 9
	end
end
whenOpened("ReviewsWindow", fillReviews)

-- The next prize of each album page: first ship all its apps, then find them all as Shiny or Rainbow
local albumRows: { (any) -> boolean } = {}
local albumClaimed = -1
local function nextPrizes(data: any): { Goals.Goal }
	local prizes, seen = {}, {}
	for _, goal in Goals.Lists.Album do
		local page = (goal.Cards :: { string })[1]
		if not seen[page] and not data.GoalsClaimed[goal.Id] then
			seen[page] = true
			table.insert(prizes, goal)
		end
	end
	return prizes
end

-- My Apps: every app, its mastery stars, and how lucky drops work
local function percent(chance: number): string
	local text = string.format("%.7f", chance * 100):gsub("0+$", ""):gsub("%.$", "")
	return text .. "%"
end
local function fillApps()
	local list = listOf("AppsWindow")
	local data = Kit.Data()
	Kit.Clear(list)
	albumRows, albumClaimed = {}, 0
	for _ in data.GoalsClaimed do
		albumClaimed += 1
	end
	Kit.Section(list, "📖 ALBUM PRIZES", -100)
	for i, goal in nextPrizes(data) do
		local row = Kit.GoalRow(list, i - 100, goal)
		row(data)
		table.insert(albumRows, row)
	end
	Kit.Section(list, "HOW TO FIND APPS", 0)
	local shine = {}
	for i = #Versions.List, 1, -1 do
		local version = Versions.List[i]
		table.insert(shine, string.format("%s %s: %s of builds, earns %dx", version.Icon, version.Id, percent(version.Chance), version.IncomeMult))
	end
	Kit.Row(list, 1, { Icon = "✨", Title = "SHINY AND RAINBOW APPS", Sub = table.concat(shine, ". ") .. ". Swap spares in TRADE!", Tint = UITheme.Button("Reward") })
	local odds = {}
	for i = #Drops.Chances, 1, -1 do
		table.insert(odds, Drops.Chances[i].Tier .. " " .. percent(Drops.Chances[i].Chance))
	end
	local luck = Kit.Row(list, 1, {
		Icon = "🍀",
		Title = "LUCKY DROPS: every build can drop an app",
		Sub = table.concat(odds, "  •  ") .. ". If you have every app of that tier, you get VibeCoin.",
		Tint = UITheme.Button("Go"),
	})
	luck.Frame.Size = UDim2.new(1, 0, 0, 176)
	luck.Sub.Size = UDim2.new(1, -122, 0, 120)
	for i, pity in Drops.Pity do
		local row = Kit.Row(list, 1 + i, { Icon = "🎯", Title = pity.Tier .. " for sure", Sub = "At the latest after this many builds without one", Bar = true })
		Kit.SetBar(row, data[pity.Key], pity.Rolls)
	end

	for i, card in Cards do
		local builds = data.CardBuilds[card.Id] or 0
		local stars = 0
		for _, needed in Fans.MasteryBuilds do
			if builds >= needed then
				stars += 1
			end
		end
		local nextStar = Fans.MasteryBuilds[math.min(stars + 1, #Fans.MasteryBuilds)]
		local _, tint = UITheme.Tier(card.Tier)
		local owned = card.UnlockCost == 0 or data.UnlockedCards[card.Id]
		local special = ""
		for _, version in Versions.List do
			local copies = Versions.Copies(data, version, card.Id)
			if copies > 0 then
				special ..= string.format(".  %s %s x%d", version.Icon, version.Id, copies)
			end
		end
		local row = Kit.Row(list, 10 + i, {
			Icon = if owned or builds > 0 then card.Icon else "🔒",
			Title = card.Name .. "  " .. string.rep("★", stars) .. string.rep("☆", #Fans.MasteryBuilds - stars),
			Sub = card.Tier .. (if owned then ". Build it to earn stars" else ". Not unlocked yet") .. special,
			Tint = tint,
			Bar = true,
		})
		local design = data.AppDesigns[card.Id]
		if design and (owned or builds > 0) then -- the logo the player made
			row.Icon.Visible = false
			AppArt.Logo(row.Icon.Parent :: GuiObject, design, card.Icon, 3)
		end
		Kit.SetBar(row, builds, nextStar)
	end
end
whenOpened("AppsWindow", fillApps)

-- Leaderboards
local BOARDS = {
	{ Key = "CoinsEarned", Title = "💰 MOST VIBECOIN EARNED" },
	{ Key = "BuildsDone", Title = "📱 MOST APPS BUILT" },
	{ Key = "Rebirths", Title = "💎 MOST REBIRTHS" },
	{ Key = "ExpertBest", Title = "🎯 BEST EXPERT STREAK" },
}
local MEDALS = { "🥇", "🥈", "🥉" }
local fillCount = 0
whenOpened("LeadersWindow", function()
	fillCount += 1
	local thisFill = fillCount
	local list = listOf("LeadersWindow")
	Kit.Clear(list)
	for b, board in BOARDS do
		local ok, rows = pcall(Remotes.GetLeaders.InvokeServer, Remotes.GetLeaders, board.Key)
		if thisFill ~= fillCount then
			return -- the window was opened again
		end
		Kit.Section(list, board.Title, b * 100)
		for i, entry in if ok and rows then rows else {} do
			local mine = entry.UserId == Players.LocalPlayer.UserId
			Kit.Row(list, b * 100 + i, {
				Icon = MEDALS[i] or tostring(i),
				Title = entry.Name .. (if mine then " (you)" else ""),
				Sub = Rewards.Short(entry.Score),
				Tint = if mine then UITheme.Button("Go") else nil,
			})
		end
		local you = Kit.Text(list, "You: " .. Rewards.Short(Kit.Data()[board.Key]), 28, UITheme.Muted)
		you.Size = UDim2.new(1, 0, 0, 38)
		you.LayoutOrder = b * 100 + 50
	end
end)

local wallShown = ""
Kit.OnData(function(data)
	local seen = 0
	for _ in data.ReviewsSeen do
		seen += 1
	end
	reviewsPanel.Visible = Kit.Reached(data, "Reviews")
	reviewsPanel.CountLabel.Text = seen .. "/" .. #allReviews
	local ready = false
	for _, goal in Goals.Lists.Reviews do
		ready = ready or Goals.IsReady(data, goal)
	end
	hud:SetAttribute("ReadyReviews", ready)
	local claimed = 0
	for _ in data.GoalsClaimed do
		claimed += 1
	end
	local prizeReady = false
	for _, goal in nextPrizes(data) do
		prizeReady = prizeReady or Goals.IsReady(data, goal)
	end
	hud:SetAttribute("ReadyApps", prizeReady)
	if hud.AppsWindow.Visible then
		if claimed ~= albumClaimed then
			fillApps() -- the page's next prize takes its place
		end
		for _, row in albumRows do
			row(data)
		end
	end
	local wall = seen .. "/" .. claimed
	if hud.ReviewsWindow.Visible and wall ~= wallShown then -- the wall can be hundreds of rows, so only when it changed
		fillReviews()
	end
end)
