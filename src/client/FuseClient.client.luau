--!strict
-- The FUSE window: 3 spare Shiny copies of an app become its Rainbow, every time. Show only: the server decides.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cards = require(Shared:WaitForChild("Cards"))
local Kit = require(Shared:WaitForChild("UIKit"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local Versions = require(Shared:WaitForChild("Versions"))

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local body = hud:WaitForChild("FuseWindow"):WaitForChild("Body") :: Frame
local list = body:WaitForChild("List") :: ScrollingFrame

local FLY = TweenInfo.new(0.75, Enum.EasingStyle.Back, Enum.EasingDirection.In)
local POP = TweenInfo.new(0.7, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out)
local shiny = Versions.Get("Shiny") :: Versions.Version
local rainbow = Versions.Get("Rainbow") :: Versions.Version
local busy = false
local rows: { [string]: Kit.Row } = {}

-- Three copies fly into each other, and the Rainbow pops out.
local function showFuse(icon: string, name: string)
	local stage = Instance.new("Frame")
	stage.Name = "FuseStage"
	stage.Active = true -- no clicks on the list below
	stage.Size = UDim2.fromScale(1, 1)
	stage.BackgroundColor3 = UITheme.Ink
	stage.BackgroundTransparency = 0.12
	stage.BorderSizePixel = 0
	stage.ZIndex = 10
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = stage
	stage.Parent = body

	local function picture(text: string, size: number): TextLabel
		local label = Kit.Text(stage, text, 200)
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Size = UDim2.fromOffset(size, size)
		label.ZIndex = 12
		return label
	end
	local middle = UDim2.fromScale(0.5, 0.42)
	if not GuiService.ReducedMotionEnabled then
		local copies = {}
		for i = 1, Versions.FuseCount do
			local copy = picture(icon, 110)
			local star = Kit.Text(copy, shiny.Icon, 60)
			star.Position = UDim2.fromScale(0.6, -0.1)
			star.Size = UDim2.fromScale(0.5, 0.5)
			star.ZIndex = 13
			copy.Position = UDim2.fromScale(0.5 + (i - (Versions.FuseCount + 1) / 2) * 0.3, 0.42)
			table.insert(copies, copy)
		end
		task.wait(0.35)
		for _, copy in copies do
			TweenService:Create(copy, FLY, { Position = middle, Rotation = 360, Size = UDim2.fromOffset(60, 60) }):Play()
		end
		task.wait(FLY.Time)
		for _, copy in copies do
			copy:Destroy()
		end
	end

	local result = picture(icon, 170)
	result.Position = middle
	local arc = Kit.Text(result, rainbow.Icon, 110)
	arc.Position = UDim2.fromScale(0.62, -0.15)
	arc.Size = UDim2.fromScale(0.55, 0.55)
	arc.ZIndex = 13
	local label = Kit.Text(stage, string.format("RAINBOW %s!", name:upper()), 54, UITheme.Gold)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.78)
	label.Size = UDim2.fromScale(0.9, 0.16)
	label.ZIndex = 12
	Kit.Play("StreakClaim")
	Kit.Rumble(Enum.HapticEffectType.GameplayExplosion)
	if not GuiService.ReducedMotionEnabled then
		local scale = Instance.new("UIScale")
		scale.Scale = 0.2
		scale.Parent = result
		TweenService:Create(scale, POP, { Scale = 1 }):Play()
	end
	task.wait(1.8)
	stage:Destroy()
end

Kit.Section(list, string.format("%d spare %s Shiny copies make 1 %s Rainbow. It always works!", Versions.FuseCount, shiny.Icon, rainbow.Icon), -1000)
local empty = Kit.Row(list, 900, {
	Icon = shiny.Icon,
	Title = "No Shiny apps yet",
	Sub = "Any build can come out Shiny. Extra copies go in here, or swap for them in TRADE.",
}).Frame

for i, card in Cards do
	local row = Kit.Row(list, i, {
		Icon = card.Icon,
		Title = shiny.Icon .. " " .. card.Name,
		Sub = "",
		Bar = true,
		Tint = (UITheme.Tier(card.Tier)),
		Button = function()
			if busy then
				return
			end
			busy = true
			if Kit.Ask("FuseApps", card.Id) then
				showFuse(card.Icon, card.Name)
				Kit.News(string.format("%s RAINBOW %s! It earns %dx forever.", rainbow.Icon, card.Name:upper(), rainbow.IncomeMult))
			end
			busy = false
		end,
	})
	rows[card.Id] = row
end

Kit.OnData(function(data)
	local any, ready = false, false
	for i, card in Cards do
		local row = rows[card.Id]
		local copies = Versions.Copies(data, shiny, card.Id)
		local spares = Versions.Spares(data, shiny, card.Id)
		local can = Versions.CanFuse(data, card.Id)
		local rainbows = Versions.Copies(data, rainbow, card.Id)
		any, ready = any or copies > 0, ready or can
		row.Frame.Visible = copies > 0
		row.Frame.LayoutOrder = i - math.min(spares, Versions.FuseCount) * 100 -- closest to a Rainbow first
		row.Sub.Text = if rainbows > 0 then string.format("You keep 1 Shiny. Rainbows: %d", rainbows) else "You keep 1 Shiny. No Rainbow yet!"
		Kit.SetBar(row, spares, Versions.FuseCount)
		Kit.SetButton(row, if can then "FUSE!" else string.format("NEED %d", Versions.FuseCount - spares), if can then "Go" else "Off")
	end
	empty.Visible = not any
	hud:SetAttribute("ReadyFuse", ready)
end)
