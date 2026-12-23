--!strict
-- The event pill at the top left: the next rush, or the week's event, each with its real time left. Show only: the server has the same clock.
local Debris = game:GetService("Debris")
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

-- Confetti falls over the whole screen for a few seconds.
local CONFETTI = { "ff4fd8", "22e6ff", "ffd43b", "3dff9a", "9b6bff" }
local coinsLayer = hud:WaitForChild("CoinsLayer") :: Frame
local rng = Random.new()
local function rainConfetti()
	if GuiService.ReducedMotionEnabled then
		return
	end
	for i = 1, 120 do
		local piece = Instance.new("Frame")
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.Size = UDim2.fromOffset(rng:NextInteger(10, 20), rng:NextInteger(10, 20))
		piece.BackgroundColor3 = Color3.fromHex(CONFETTI[i % #CONFETTI + 1])
		piece.BorderSizePixel = 0
		piece.ZIndex = 24
		local x = rng:NextNumber(0.02, 0.98)
		piece.Position = UDim2.fromScale(x, -0.03)
		piece.Parent = coinsLayer
		local seconds = rng:NextNumber(1.6, 2.8)
		TweenService:Create(piece, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
			Position = UDim2.fromScale(x + rng:NextNumber(-0.08, 0.08), 1.03),
			Rotation = rng:NextNumber(-540, 540),
		}):Play()
		Debris:AddItem(piece, seconds)
		task.wait(0.03)
	end
end

local function refresh()
	local data = Kit.Data()
	if not data then
		return
	end
	local now = workspace:GetServerTimeNow()
	local rush, running, left = Events.Rush(now, Events.PartyEnd())
	local theme, weekLeft = Events.Theme(now), Events.WeekLeft(now)
	local lastDay = weekLeft <= Events.LastDaySeconds
	local id = if running then rush.Id else ""
	hud:SetAttribute("Rush", id) -- TycoonClient shows it on the prompts
	pill.Visible = data.TutorialDone and (hud:GetAttribute("WindowOpen") or "") == ""

	if running then
		label.Text = string.format("%s %s  %s", rush.Icon, if id == "Party" then rush.Name else rush.Text, Kit.Clock(left))
		Kit.Paint(pill, UITheme.Button(if id == "Party" then "Reward" else "Go"))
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
			if id == "Party" then
				task.spawn(rainConfetti)
			end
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
