--!strict
-- The parts around the windows: tabs, the news banner, side buttons, the pity counter, and secrets on the desk. Show only.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Kit = require(Shared:WaitForChild("UIKit"))
local UITheme = require(Shared:WaitForChild("UITheme"))

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local strip = hud:WaitForChild("TabStrip") :: Frame
local banner = hud:WaitForChild("NewsBanner") :: Frame
local bannerLabel = banner:WaitForChild("Label") :: TextLabel
local sideRight = hud:WaitForChild("SideRight")
local NEWS_SECONDS = 4

-- Tabs: windows that belong together
local GROUPS = {
	{ { "Streak", "DAILY" }, { "Claim", "GIFTS" }, { "Wheel", "SPIN" }, { "Overnight", "NIGHT" }, { "Quests", "QUESTS" }, { "Season", "SEASON" } },
	{ { "Reviews", "REVIEWS" }, { "Apps", "APPS" }, { "Trade", "TRADE" }, { "Fuse", "FUSE" }, { "Titles", "TITLES" }, { "Leaders", "TOP 10" } },
	{ { "Shop", "SHOP" }, { "Passes", "PASSES" }, { "Looks", "LOOKS" }, { "WhatsNew", "NEWS" } },
	{ { "Upgrades", "UPGRADES" }, { "Path", "PATH" }, { "Stats", "STATS" } },
	{ { "Rebirth", "REBIRTH" }, { "Keep", "KEEP" } },
	{ { "CoOp", "TEAM" }, { "Offices", "VISIT" } },
}
local tabs: { { Button: TextButton, Window: string, Group: number, Dot: Frame } } = {}
for g, group in GROUPS do
	for i, item in group do
		local button = Kit.Button(strip, item[2], "Off", function()
			hud.OpenWindow:Fire(item[1])
		end)
		button.Size = UDim2.new(0, 120, 1, 0)
		button.LayoutOrder = i
		button:SetAttribute("Window", item[1])
		local dot = sideRight.StreakPanel.ReadyDot:Clone() :: Frame
		dot.Visible = false
		dot.Parent = button
		table.insert(tabs, { Button = button, Window = item[1], Group = g, Dot = dot })
	end
end
local function refreshTabs()
	local open = hud:GetAttribute("WindowOpen")
	local openGroup = 0
	for _, tab in tabs do
		if tab.Window == open then
			openGroup = tab.Group
		end
	end
	strip.Visible = openGroup ~= 0
	for _, tab in tabs do
		tab.Button.Visible = tab.Group == openGroup
		tab.Dot.Visible = tab.Window ~= open and hud:GetAttribute("Ready" .. tab.Window) == true
		Kit.Paint(tab.Button, if tab.Window == open then UITheme.Header("Choose") else UITheme.Button("Off"))
	end
end
hud.AttributeChanged:Connect(refreshTabs)
refreshTabs()

sideRight:WaitForChild("QuestsPanel"):WaitForChild("OpenButton").Activated:Connect(function()
	hud.OpenWindow:Fire("Quests")
end)
sideRight:WaitForChild("ReviewWallPanel"):WaitForChild("OpenButton").Activated:Connect(function()
	hud.OpenWindow:Fire("Reviews")
end)

-- News banner: one at a time, newest first
local newsCount = 0
hud:WaitForChild("News").Event:Connect(function(text: string)
	newsCount += 1
	local thisNews = newsCount
	bannerLabel.Text = text
	-- Over the window's title when one is open, so the tabs and the close button stay free.
	banner.Position = UDim2.fromScale(0.5, if (hud:GetAttribute("WindowOpen") or "") == "" then 0.062 else 0.215)
	banner.Visible = false -- so it pops again
	banner.Visible = true
	task.wait(NEWS_SECONDS)
	if thisNews == newsCount then
		Kit.ShrinkAway(banner)
	end
end)

-- Epic pity sits where "Pick a prompt" is, unless the swarm switch needs the space.
local header = hud:WaitForChild("CardPickerFrame"):WaitForChild("Header")
local pity = header:WaitForChild("PityLabel") :: Frame
pity.Position = UDim2.fromScale(0.985, 0.5)
pity.Size = UDim2.fromScale(0.27, 0.62)
local function refreshHeader()
	local data = Kit.Data()
	if data then
		pity.Visible = data.BuildsDone >= 2 and not header.SwarmButton.Visible
		header.SubtitleLabel.Visible = not pity.Visible and not header.SwarmButton.Visible;
		(pity:FindFirstChild("Text") :: TextLabel).Text = string.format("🍀 Epic drop: %d/150", data.PityEpic)
	end
end
header:WaitForChild("SwarmButton"):GetPropertyChangedSignal("Visible"):Connect(refreshHeader)
Kit.OnData(refreshHeader)

-- Secrets: tapping things on the desk. The first tap on each pays a little; after that they just wiggle.
-- A controller can't point at them, so there Y pokes the next one.
local SECRETS = { DuckBody = "Duck", DuckHead = "Duck", Mug = "Mug", Coffee = "Mug", Leaf = "Plant", Pot = "Plant" }
local POKES = { "DuckBody", "Mug", "Pot" }
local pokes = 0
local wiggling = false

local function poke(target: BasePart, secret: string)
	Kit.Play("ButtonClick")
	if not GuiService.ReducedMotionEnabled then
		wiggling = true
		local rest = target.CFrame
		local wiggle = TweenService:Create(target, TweenInfo.new(0.09, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 3, true), { CFrame = rest * CFrame.Angles(0, 0, 0.18) })
		-- The pretty parts around it (DeskDecor) move along.
		local props = workspace:FindFirstChild("DeskProps")
		local pretty = props and props:FindFirstChild(secret) :: Model?
		local home = if pretty then pretty:GetPivot() else rest
		local follow = target:GetPropertyChangedSignal("CFrame"):Connect(function()
			if pretty then
				pretty:PivotTo(target.CFrame * rest:Inverse() * home)
			end
		end)
		wiggle:Play()
		wiggle.Completed:Wait()
		target.CFrame = rest
		follow:Disconnect()
		if pretty then
			pretty:PivotTo(home)
		end
		wiggling = false
	end
	local data = Kit.Data()
	if data and not data.Secrets[secret] then
		local result = Kit.Ask("FindSecret", secret)
		if result then
			Kit.Celebrate(result.Reward)
			Kit.News(string.format("🔎 SECRET! You found the %s!", secret:lower()))
		end
	end
end

UserInputService.InputBegan:Connect(function(input, handled)
	local yButton = input.KeyCode == Enum.KeyCode.ButtonY and not GuiService.MenuIsOpen and not hud.BugPanel.Visible and (hud:GetAttribute("WindowOpen") or "") == ""
	if not yButton and (handled or (input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch)) then
		return
	end
	local screen = hud.Adornee :: BasePart?
	local decor = screen and screen.Parent and screen.Parent:FindFirstChild("Decor")
	if not decor or wiggling then
		return
	end
	if yButton then
		pokes += 1
		local name = POKES[(pokes - 1) % #POKES + 1]
		local target = decor:FindFirstChild(name)
		if target then
			poke(target :: BasePart, SECRETS[name])
		end
		return
	end
	local ray = workspace.CurrentCamera:ScreenPointToRay(input.Position.X, input.Position.Y)
	for _, part in decor:GetChildren() do
		local secret = SECRETS[part.Name]
		if not secret then
			continue
		end
		local target = part :: BasePart
		local along = (target.Position - ray.Origin):Dot(ray.Direction)
		if (ray.Origin + ray.Direction * along - target.Position).Magnitude > target.Size.Magnitude / 3 then
			continue
		end
		poke(target, secret)
		return
	end
end)
