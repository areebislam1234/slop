--!strict
-- Fills in the free reward windows: gifts, the daily spin, the overnight build, quests and the season. Show only: the server decides.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Daily = require(Shared:WaitForChild("Daily"))
local Events = require(Shared:WaitForChild("Events"))
local Goals = require(Shared:WaitForChild("Goals"))
local Kit = require(Shared:WaitForChild("UIKit"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local UITheme = require(Shared:WaitForChild("UITheme"))

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local SPIN_SECONDS = 3.4
local SPIN_TURNS = 5

local busy = false
local spinning = false

local function now(): number
	return workspace:GetServerTimeNow()
end

-- Gifts
local gifts = hud:WaitForChild("ClaimWindow"):WaitForChild("Body")
gifts:WaitForChild("SubtitleLabel").Text = "Free gifts that refill on their own. They wait for you, so there's no rush."
for _, gift in Daily.Gifts do
	local button = gifts.TiersRow:WaitForChild(gift.Id):WaitForChild("ActionButton") :: TextButton
	button.Activated:Connect(function()
		if busy then
			return
		end
		busy = true
		local result = Kit.Ask("ClaimGift", gift.Id)
		busy = false
		if result then
			Kit.Celebrate(result.Reward)
		end
	end)
end

-- Daily spin
local wheel = hud:WaitForChild("WheelWindow"):WaitForChild("Body")
local disc = wheel:WaitForChild("WheelHost"):WaitForChild("WheelDisc") :: Frame
local info = wheel:WaitForChild("InfoPanel")
local spinButton = info:WaitForChild("SpinButton") :: TextButton
do
	local odds = {}
	for i, slice in Daily.Slices do
		local icon = disc:WaitForChild("Slice" .. i):WaitForChild("Icon") :: TextLabel
		table.insert(odds, string.format("%s %s %d%%", if icon.Text == "V" then "💰" else icon.Text, slice.Text, slice.Weight))
	end
	info:WaitForChild("InfoSub").Text = table.concat(odds, "\n")
end
spinButton.Activated:Connect(function()
	if spinning then
		return
	end
	spinning = true
	local result = Kit.Ask("SpinWheel")
	if result then
		local stop = -(result.Slice - 1) * 45 -- slice 1 is at the top
		if GuiService.ReducedMotionEnabled then
			disc.Rotation = stop
		else
			disc.Rotation %= 360
			local turn = TweenService:Create(disc, TweenInfo.new(SPIN_SECONDS, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				Rotation = stop + 360 * SPIN_TURNS,
			})
			local lastSlice = 0
			local ticking = disc:GetPropertyChangedSignal("Rotation"):Connect(function()
				local slice = (disc.Rotation + 22.5) // 45
				if slice ~= lastSlice then
					lastSlice = slice
					Kit.Play("WheelTick")
				end
			end)
			turn:Play()
			turn.Completed:Wait()
			ticking:Disconnect()
		end
		Kit.Celebrate(result.Reward)
	end
	spinning = false
end)

-- Overnight build
local nightList = hud:WaitForChild("OvernightWindow"):WaitForChild("Body"):WaitForChild("List")
local night = Kit.Row(nightList, 1, {
	Icon = "🌙",
	Title = "One huge app, built while you're away",
	Sub = "",
	Bar = true,
	Tint = UITheme.Tier("Astronomical"),
	Button = function()
		if busy then
			return
		end
		busy = true
		local result = Kit.Ask("Overnight")
		busy = false
		if result then
			Kit.Celebrate(result.Reward)
		end
	end,
})
for i, line in {
	"Start it before you go. It's free and takes 8 hours.",
	"It keeps building when the game is closed, and it doesn't use an app slot.",
	"When it's done it waits for you, for as long as you like.",
} do
	local label = Kit.Text(nightList, line, 28, UITheme.Muted)
	label.Size = UDim2.new(1, 0, 0, 40)
	label.LayoutOrder = 1 + i
end

-- Quests and season
local questList = hud:WaitForChild("QuestsWindow"):WaitForChild("Body"):WaitForChild("List")
local seasonList = hud:WaitForChild("SeasonWindow"):WaitForChild("Body"):WaitForChild("List")
hud.SeasonWindow.Header.TitleLabel.Text = "🎟️ " .. Goals.SeasonName
type Refresh = (any) -> boolean
local startRows: { Refresh }, dailyRows: { Refresh }, weeklyRows: { Refresh }, seasonRows: { Refresh } = {}, {}, {}, {}
local questsDay = -1
local eventRows: { Refresh }, holidayRows: { Refresh } = {}, {}
local goalRow: Kit.Row? = nil -- the server goal
local holidayTitle: TextLabel? = nil
local partyRow: Kit.Row? = nil -- only the game's owners have it
local partySure = 0 -- until then a second press starts it
local eventTitle: TextLabel, dailyTitle: TextLabel, weeklyTitle: TextLabel

local function refreshParty()
	if partyRow then
		local left = Events.PartyEnd() - now()
		Kit.SetButton(partyRow, if left > 0 then Kit.Clock(left) elseif partySure > now() then "SURE?" else "START", if left > 0 then "Off" elseif partySure > now() then "Stop" else "Go")
	end
end

local function buildQuests(data: any)
	Kit.Clear(questList)
	startRows, dailyRows, weeklyRows, eventRows, holidayRows = {}, {}, {}, {}, {}
	local allStarted = true
	for _, goal in Goals.Lists.Start do
		allStarted = allStarted and data.GoalsClaimed[goal.Id] == true
	end
	local function add(rows: { Refresh }, order: number, title: string, goals: { Goals.Goal }): TextLabel
		local label = Kit.Section(questList, title, order)
		for i, goal in goals do
			table.insert(rows, Kit.GoalRow(questList, order + i, goal))
		end
		return label
	end
	if not allStarted then
		add(startRows, 0, "FIRST STEPS", Goals.Lists.Start)
	end
	if Players.LocalPlayer:GetAttribute("PartyHost") then
		partyRow = Kit.Row(questList, -100, {
			Icon = "🎉",
			Title = "Start a live party",
			Sub = "Every server: " .. Events.Party.Text:lower() .. ". Only owners see this.",
			Tint = UITheme.Button("Reward"),
			Button = function()
				if busy or Events.PartyEnd() > now() then
					Kit.Play("LockedBump")
				elseif partySure < now() then
					partySure = now() + 4
					Kit.Play("ButtonClick")
					refreshParty()
				else
					busy = true
					partySure = 0
					local result = Kit.Ask("StartParty")
					busy = false
					if result then
						hud.OpenWindow:Fire("")
						if not result.AllServers then
							Kit.News("🎉 Party on this server only")
						end
					end
				end
			end,
		})
	end
	goalRow = Kit.Row(questList, -80, {
		Icon = "🤝",
		Title = "Server goal",
		Sub = "",
		Tint = UITheme.Header("Choose"),
		Bar = true,
	})
	local holidayGoals = Goals.HolidayNow(now())
	holidayTitle = if #holidayGoals > 0 then add(holidayRows, -70, "", holidayGoals) else nil
	eventTitle = add(eventRows, -50, "", Goals.EventNow(now()))
	dailyTitle = add(dailyRows, 100, "", Goals.DailyToday(now()))
	weeklyTitle = add(weeklyRows, 200, "", Goals.WeeklyNow(now()))
end

-- The season is long, so only ten steps are on screen: the oldest with something to claim, or else the current ones.
local SEASON_ROWS = 20 -- ten steps, each with a free and a paid reward
local seasonPage = -1
local function buildSeason(data: any)
	local list = Goals.Lists.Season
	local first = #list
	for i, goal in list do
		if Goals.IsReady(data, goal) or data.SeasonApps < goal.Count then
			first = i
			break
		end
	end
	local page = (first - 1) // SEASON_ROWS
	if page == seasonPage then
		return
	end
	seasonPage = page
	Kit.Clear(seasonList)
	seasonRows = {}
	for i = page * SEASON_ROWS + 1, math.min(#list, (page + 1) * SEASON_ROWS) do
		table.insert(seasonRows, Kit.GoalRow(seasonList, i, list[i]))
	end
end

-- A finished quest says so right away, once the banner is free.
local wasReady: { [string]: boolean }? = nil
local doneNow: { Goals.Goal } = {}
local telling = false
local function tellDone()
	if telling then
		return
	end
	telling = true
	repeat
		task.wait(0.5)
	until not hud.NewsBanner.Visible and not hud.BugPanel.Visible
	telling = false
	local first = doneNow[1]
	if first then
		Kit.Play("StreakClaim")
		Kit.Burst(hud.SideRight.QuestsPanel)
		Kit.News(if #doneNow > 1
			then string.format("✅ %d GOALS DONE! Your prizes are waiting", #doneNow)
			elseif first.Kind == "Title" then string.format("🏅 TITLE EARNED: %s! Claim it in TITLES", first.Title :: string)
			elseif first.Kind == "Season" then "🎟️ SEASON STEP DONE! Claim your prize"
			else string.format("✅ DONE: %s! Claim your prize", first.Text))
	end
	table.clear(doneNow)
end
local function checkDone(data: any)
	local ready: { [string]: boolean } = {}
	local function check(goals: { Goals.Goal })
		for _, goal in goals do
			if Goals.IsReady(data, goal) then
				ready[goal.Id] = true
				if wasReady and not wasReady[goal.Id] then
					table.insert(doneNow, goal)
				end
			end
		end
	end
	for kind, list in Goals.Lists do
		if kind ~= "Daily" and kind ~= "Weekly" then
			check(list)
		end
	end
	check(Goals.DailyToday(now()))
	check(Goals.WeeklyNow(now()))
	check(Goals.EventNow(now()))
	check(Goals.HolidayNow(now()))
	wasReady = ready
	if #doneNow > 0 then
		task.spawn(tellDone)
	end
end

local questsPanel = hud:WaitForChild("SideRight"):WaitForChild("QuestsPanel")

local function refresh(data: any)
	if not data then
		return
	end
	local giftReady = false
	for _, gift in Daily.Gifts do
		local card = gifts.TiersRow[gift.Id]
		local wait = Daily.GiftReadyIn(data.GiftTimes, gift, now())
		giftReady = giftReady or wait <= 0
		card.RewardLabel.Text = Rewards.Text(data, gift.Reward)
		card.ActionButton.Label.Text = if wait <= 0 then "OPEN!" else Kit.Clock(wait)
		card.ActionButton.UIGradient.Color = UITheme.Button(if wait <= 0 then "Go" else "Off")
	end

	local canSpin = Daily.Today(now()) > data.WheelDay
	info.StatusLabel.Text = if canSpin then "Your free spin is ready!" else "Next spin in " .. Kit.Clock(86400 - now() % 86400)
	spinButton:FindFirstChild("Label").Text = if canSpin then "SPIN!" else "SEE YOU TOMORROW"
	spinButton:FindFirstChildOfClass("UIGradient").Color = UITheme.Button(if canSpin then "Go" else "Off")

	local building = data.OvernightStart > 0
	local left = if building then data.OvernightStart + Daily.OvernightSeconds - now() else 0
	local nightReady = building and left <= 0
	night.Sub.Text = "Pays " .. Rewards.Text(data, Daily.OvernightReward)
	Kit.SetBar(night, if building then Daily.OvernightSeconds - math.max(0, left) else 0, Daily.OvernightSeconds);
	(night.Amount :: TextLabel).Text = if nightReady then "Done!" elseif building then Kit.Clock(left) .. " left" else "Not started"
	Kit.SetButton(night, if nightReady then "SHIP IT!" elseif building then "BUILDING" else "START", if building and not nightReady then "Off" else "Go")

	buildSeason(data)
	if questsDay ~= data.CountDay then
		questsDay = data.CountDay
		buildQuests(data)
	end
	refreshParty()
	if goalRow then
		goalRow.Sub.Text = "Build together! Helpers get " .. Rewards.Text(data, Events.ServerGoalReward)
		Kit.SetBar(goalRow, ReplicatedStorage:GetAttribute("ServerGoalHave") or 0, ReplicatedStorage:GetAttribute("ServerGoalNeed") or Events.ServerGoalEach)
	end
	local holiday, _, holidayLeft = Events.HolidayNow(now())
	if holidayTitle and holiday then
		holidayTitle.Text = string.format(if holidayLeft <= Events.LastDaySeconds then "%s %s: LAST DAY! %s left" else "%s %s: %s left", holiday.Icon, holiday.Name, Kit.Clock(holidayLeft))
	end
	-- Real clocks: the event comes back in a few weeks, and new quests take the place of old ones.
	local theme, weekLeft = Events.Theme(now()), Events.WeekLeft(now())
	eventTitle.Text = string.format(if weekLeft <= Events.LastDaySeconds then "%s %s: LAST DAY! %s left" else "%s %s: %s left", theme.Icon, theme.Name, Kit.Clock(weekLeft))
	dailyTitle.Text = "TODAY: new quests in " .. Kit.Clock(86400 - now() % 86400)
	weeklyTitle.Text = "THIS WEEK: new quests in " .. Kit.Clock(weekLeft)
	local questReady, dailyDone = false, 0
	for _, rows in { startRows, holidayRows, eventRows, weeklyRows } do
		for _, row in rows do
			questReady = row(data) or questReady
		end
	end
	for _, row in dailyRows do
		questReady = row(data) or questReady
	end
	for _ in data.DayClaimed do
		dailyDone += 1
	end
	local seasonReady = false
	for _, row in seasonRows do
		seasonReady = row(data) or seasonReady
	end

	-- The tabs and side buttons show a green dot for these.
	hud:SetAttribute("ReadyClaim", giftReady)
	hud:SetAttribute("ReadyWheel", canSpin)
	hud:SetAttribute("ReadyOvernight", not building or nightReady)
	hud:SetAttribute("ReadyQuests", questReady)
	hud:SetAttribute("ReadySeason", seasonReady)
	hud:SetAttribute("RewardsReady", giftReady or canSpin or nightReady)
	questsPanel.Visible = data.BuildsDone >= 2 -- a new player learns to build first
	questsPanel.ReadyDot.Visible = questReady or seasonReady
	questsPanel.Bar.Amount.Text = dailyDone .. " / " .. #dailyRows
	questsPanel.Bar.Fill.Size = UDim2.fromScale(dailyDone / math.max(1, #dailyRows), 1)
end

Kit.OnData(refresh)
Kit.OnData(checkDone)
while true do -- the clocks
	task.wait(1)
	refresh(Kit.Data())
end
