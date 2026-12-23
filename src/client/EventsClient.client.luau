--!strict
-- The event pill at the top left: the next rush, or the week's event, each with its real time left. Show only: the server has the same clock.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Events = require(Shared:WaitForChild("Events"))
local Kit = require(Shared:WaitForChild("UIKit"))
local UITheme = require(Shared:WaitForChild("UITheme"))

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local pill = hud:WaitForChild("EventPill") :: TextButton
local label = pill:WaitForChild("Label") :: TextLabel
local scale = pill:WaitForChild("Scale") :: UIScale
local SWAP_SECONDS = 6 -- between the rush and the week's event
local lastRush = ""
local toldLastDay = false

Kit.Springy(pill)
pill.Activated:Connect(function()
	Kit.Play("ButtonClick")
	hud.OpenWindow:Fire("Quests")
end)

local function refresh()
	local data = Kit.Data()
	if not data then
		return
	end
	local now = workspace:GetServerTimeNow()
	local rush, running, left = Events.Rush(now)
	local theme, weekLeft = Events.Theme(now), Events.WeekLeft(now)
	local lastDay = weekLeft <= Events.LastDaySeconds
	local id = if running then rush.Id else ""
	hud:SetAttribute("Rush", id) -- TycoonClient shows it on the prompts
	pill.Visible = data.TutorialDone and (hud:GetAttribute("WindowOpen") or "") == ""

	if running then
		label.Text = string.format("%s %s  %s", rush.Icon, rush.Text, Kit.Clock(left))
		Kit.Paint(pill, UITheme.Button("Go"))
	elseif now // SWAP_SECONDS % 2 == 0 then
		label.Text = string.format("%s %s in %s", rush.Icon, rush.Name, Kit.Clock(left))
		Kit.Paint(pill, UITheme.Button("Off"))
	else
		label.Text = string.format(if lastDay then "%s LAST DAY! %s" else "%s EVENT: %s", theme.Icon, Kit.Clock(weekLeft))
		Kit.Paint(pill, if lastDay then UITheme.Button("Reward") else UITheme.Button("Off"))
	end
	if running and not GuiService.ReducedMotionEnabled then
		scale.Scale = 1.06
		TweenService:Create(scale, TweenInfo.new(0.5), { Scale = 1 }):Play()
	end

	if data.TutorialDone then
		if id ~= "" and id ~= lastRush then
			Kit.Play("RaceStart")
			Kit.News(string.format("%s %s! %s for everyone!", rush.Icon, rush.Name, rush.Text))
		elseif lastDay and not toldLastDay then
			toldLastDay = true
			Kit.News(string.format("%s Last day of %s!", theme.Icon, theme.Name))
		end
		lastRush = id
	end
end

while true do
	refresh()
	task.wait(1)
end
