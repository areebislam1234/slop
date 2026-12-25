--!strict
-- MAKE YOUR APP: after picking a prompt, the player designs the app. Left: a phone that shows it live. Right: four pages
-- (LOGO, STYLE, FEATURES, LOOK). A customer says what they wish for; features that fit pay more. TycoonClient opens it and starts the build.
-- Everything has a good start value, so BUILD IT! works right away.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AppArt = require(Shared:WaitForChild("AppArt"))
local AppDesign = require(Shared:WaitForChild("AppDesign"))
local Kit = require(Shared:WaitForChild("UIKit"))
local UITheme = require(Shared:WaitForChild("UITheme"))

export type App = { Key: string, Icon: string, Name: string, Prompt: string, Saved: AppDesign.Design? } -- Key: what AppDesign.Wants takes

local Maker = {}
local POP = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local PAGES = { "LOGO", "STYLE", "FEATURES", "LOOK" }

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local rng = Random.new()
local app: App = { Key = "", Icon = "", Name = "", Prompt = "" }
local design = AppDesign.Random(rng)
local onBuild: (AppDesign.Design) -> () = function() end
local onBack: () -> () = function() end

local function corner(gui: Instance, pixels: number)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, pixels)
	round.Parent = gui
end
local function edge(gui: Instance, thickness: number, color: Color3): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = thickness
	stroke.Color = color
	stroke.Parent = gui
	return stroke
end
local function pop(gui: GuiObject, from: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local scale = gui:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Scale = from
	scale.Parent = gui
	TweenService:Create(scale, POP, { Scale = 1 }):Play()
end

-- The window has the same place and size as the prompts.
local panel = Instance.new("Frame")
panel.Name = "MakerPanel"
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.fromScale(0.5, 0.108)
panel.Size = UDim2.fromScale(0.72, 0.745)
panel.ZIndex = 2
panel.Visible = false
corner(panel, 18)
Kit.Paint(panel, UITheme.Glass)
local neon = Instance.new("UIGradient")
neon.Name = "Neon" -- HudJuice turns it
neon.Color = UITheme.NeonEdge
neon.Parent = edge(panel, 3, Color3.new(1, 1, 1))
panel.Parent = hud
Maker.Panel = panel

local phoneSpot = Instance.new("Frame")
phoneSpot.BackgroundTransparency = 1
phoneSpot.Position = UDim2.fromOffset(20, 16)
phoneSpot.Size = UDim2.new(0, 280, 1, -32)
phoneSpot.Parent = panel
local phone = AppArt.Phone(phoneSpot, 3)

local side = Instance.new("Frame")
side.BackgroundTransparency = 1
side.Position = UDim2.fromOffset(318, 16)
side.Size = UDim2.new(1, -338, 1, -32)
side.Parent = panel

-- The customer
local customer = Instance.new("Frame")
customer.Size = UDim2.new(1, -78, 0, 82)
corner(customer, 16)
customer.BackgroundColor3 = UITheme.Text
customer.Parent = side
local face = Kit.Text(customer, "🧑", 60)
face.Position = UDim2.fromOffset(8, 8)
face.Size = UDim2.fromOffset(62, 66)
local wish = Kit.Text(customer, "", 27, UITheme.Ink)
wish.Position = UDim2.fromOffset(78, 6)
wish.Size = UDim2.new(1, -90, 1, -12)
wish.TextWrapped = true
wish.TextXAlignment = Enum.TextXAlignment.Left

local back = Kit.Button(side, "X", "Stop", function()
	Kit.Play("ButtonClick")
	onBack()
end)
back.AnchorPoint = Vector2.new(1, 0)
back.Position = UDim2.fromScale(1, 0)
back.Size = UDim2.fromOffset(66, 66)

local tabs, pages = {} :: { TextButton }, {} :: { Frame }
local content = Instance.new("Frame")
content.Name = "Content" -- GamepadClient starts here
content.BackgroundTransparency = 1
content.Position = UDim2.fromOffset(0, 156)
content.Size = UDim2.new(1, 0, 1, -244)
content.Parent = side

local function showPage(which: number)
	for i, page in pages do
		page.Visible = i == which
		Kit.Paint(tabs[i], if i == which then UITheme.Header("Choose") else UITheme.Button("Off"))
	end
end
for i, name in PAGES do
	local tab = Kit.Button(side, name, "Off", function()
		Kit.Play("ButtonClick")
		showPage(i)
	end)
	tab.Position = UDim2.new((i - 1) / #PAGES, if i > 1 then 5 else 0, 0, 94)
	tab.Size = UDim2.new(1 / #PAGES, -10, 0, 52)
	tabs[i] = tab
	local page = Instance.new("Frame")
	page.Name = name
	page.BackgroundTransparency = 1
	page.Size = UDim2.fromScale(1, 1)
	page.Parent = content
	pages[i] = page
end

local marks: { () -> () } = {} -- each one shows if its choice is on
local function redraw(part: string?)
	phone.Draw(design, app.Icon, app.Name)
	for _, mark in marks do
		mark()
	end
	if part == "Logo" then
		local logo = phone.Logo()
		if logo then
			pop(logo, 0.6)
		end
	elseif part == "Theme" then
		pop(phone.Frame, 0.94)
	end
end

-- One square to tap. isOn says if it is chosen.
local function choice(page: Frame, position: UDim2, size: UDim2, isOn: () -> boolean, tap: () -> ()): TextButton
	local button = Instance.new("TextButton")
	button.Text = ""
	button.AutoButtonColor = false
	button.Position = position
	button.Size = size
	button.BackgroundColor3 = UITheme.Ink
	button.ZIndex = 3
	corner(button, 12)
	local stroke = edge(button, 2, UITheme.Edge)
	Kit.Springy(button)
	button.Activated:Connect(tap)
	button.Parent = page
	table.insert(marks, function()
		local on = isOn()
		stroke.Color = if on then UITheme.Good else UITheme.Edge
		stroke.Thickness = if on then 5 else 2
	end)
	return button
end

-- LOGO: the picture. Big squares, so a finger on a small phone hits the right one.
local ownIcon: TextLabel
for i, symbol in AppDesign.Symbols do
	local button = choice(pages[1], UDim2.new((i - 1) % 7 / 7, 3, 0, 4 + (i - 1) // 7 * 85), UDim2.new(1 / 7, -8, 0, 77), function()
		return design.Symbol == symbol.Id
	end, function()
		Kit.Play("GamePopUp")
		design.Symbol = symbol.Id
		redraw("Logo")
	end)
	local icon = Kit.Text(button, symbol.Icon, 60)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(0.84, 0.84)
	icon.ZIndex = 4
	if symbol.Id == "Own" then
		ownIcon = icon
	end
end
-- STYLE: color, shape and a little extra
local stylePage = pages[2]
local function styleSpot(i: number): (UDim2, UDim2) -- 1 to 20
	return UDim2.new((i - 1) % 5 / 5, 3, 0, 4 + (i - 1) // 5 * 64), UDim2.new(0.2, -9, 0, 56)
end
for i, color in AppDesign.Colors do
	local at, size = styleSpot(i)
	local button = choice(stylePage, at, size, function()
		return design.Color == color.Id
	end, function()
		Kit.Play("GamePopUp", 1.2)
		design.Color = color.Id
		redraw("Logo")
	end)
	Kit.Paint(button, ColorSequence.new(color.Top, color.Bottom))
end
local ROUND = { Soft = 0.28, Circle = 0.5, Block = 0.04, Diamond = 0.1 }
for i, shape in AppDesign.Shapes do
	local at, size = styleSpot(10 + i)
	local button = choice(stylePage, at, size, function()
		return design.Shape == shape.Id
	end, function()
		Kit.Play("GamePopUp", 0.9)
		design.Shape = shape.Id
		redraw("Logo")
	end)
	local picture = Instance.new("Frame")
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.Position = UDim2.fromScale(0.5, 0.5)
	picture.Size = if shape.Id == "Diamond" then UDim2.fromOffset(25, 25) else UDim2.fromOffset(32, 32)
	picture.Rotation = if shape.Id == "Diamond" then 45 else 0
	picture.BackgroundColor3 = UITheme.Neon
	picture.ZIndex = 4
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(ROUND[shape.Id], 0)
	round.Parent = picture
	picture.Parent = button
end
for i, badge in AppDesign.Badges do
	local at, size = styleSpot(14 + i)
	local button = choice(stylePage, at, size, function()
		return design.Badge == badge.Id
	end, function()
		Kit.Play("GamePopUp", 1.1)
		design.Badge = badge.Id
		redraw("Logo")
	end)
	local icon = Kit.Text(button, if badge.Id == "None" then "🚫" else badge.Icon, 42)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(0.72, 0.72)
	icon.ZIndex = 4
end

-- FEATURES: up to two. The customer is happy about the ones they wished for.
local function showWish()
	local wants, happy = AppDesign.Wants(app.Key), 0
	for _, feature in wants do
		if table.find(design.Features, feature.Id) then
			happy += 1
		end
	end
	face.Text = if happy == 0 then "🙂" elseif happy == 1 then "😃" else "🤩"
	wish.Text = if happy == #wants
		then string.format("It's PERFECT! +%d%% coins!", happy * AppDesign.FeatureBonus * 100 + 0.5)
		else string.format('"%s %s"', wants[1].Wish, wants[2].Wish)
end
for i, feature in AppDesign.Features do
	local button = choice(pages[3], UDim2.new((i - 1) % 4 / 4, 3, 0, 4 + (i - 1) // 4 * 118), UDim2.new(0.25, -10, 0, 106), function()
		return table.find(design.Features, feature.Id) ~= nil
	end, function()
		local at = table.find(design.Features, feature.Id)
		if at then
			table.remove(design.Features, at)
			Kit.Play("ButtonClick")
		else
			if #design.Features >= AppDesign.MaxFeatures then
				table.remove(design.Features, 1)
			end
			table.insert(design.Features, feature.Id)
			local wanted = false
			for _, want in AppDesign.Wants(app.Key) do
				wanted = wanted or want.Id == feature.Id
			end
			Kit.Play(if wanted then "UnlockSuccess" else "GamePopUp")
			if wanted then
				Kit.Burst(customer)
			end
		end
		redraw()
		showWish()
		pop(face, 0.7)
		if not at then
			pop(phone.Slots[#design.Features], 0.6)
		end
	end)
	local icon = Kit.Text(button, feature.Icon, 56)
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.Position = UDim2.new(0.5, 0, 0, 8)
	icon.Size = UDim2.new(1, 0, 0, 56)
	icon.ZIndex = 4
	local name = Kit.Text(button, feature.Name, 24)
	name.AnchorPoint = Vector2.new(0.5, 1)
	name.Position = UDim2.new(0.5, 0, 1, -8)
	name.Size = UDim2.new(0.9, 0, 0, 28)
	name.ZIndex = 4
end

-- LOOK: the screen's colors
for i, theme in AppDesign.Themes do
	local button = choice(pages[4], UDim2.new((i - 1) % 3 / 3, 3, 0, 4 + (i - 1) // 3 * 118), UDim2.new(1 / 3, -10, 0, 106), function()
		return design.Theme == theme.Id
	end, function()
		Kit.Play("GamePopUp", 0.8)
		design.Theme = theme.Id
		redraw("Theme")
	end)
	Kit.Paint(button, ColorSequence.new(theme.Top, theme.Bottom))
	local name = Kit.Text(button, theme.Id:upper(), 32)
	name.AnchorPoint = Vector2.new(0.5, 0.5)
	name.Position = UDim2.fromScale(0.5, 0.5)
	name.Size = UDim2.new(0.9, 0, 0, 40)
	name.ZIndex = 4
	local outline = edge(name, 2.5, UITheme.Ink)
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
end

local dice = Kit.Button(side, "🎲", "Off", function()
	Kit.Play("WheelTick", 1.4)
	local features = design.Features
	design = AppDesign.Random(rng)
	design.Features = features
	redraw("Logo")
end)
dice.AnchorPoint = Vector2.new(0, 1)
dice.Position = UDim2.fromScale(0, 1)
dice.Size = UDim2.fromOffset(92, 78)
local build = Kit.Button(side, "BUILD IT!", "Go", function()
	onBuild(design)
end)
build.Name = "BuildButton"
build.AnchorPoint = Vector2.new(1, 1)
build.Position = UDim2.fromScale(1, 1)
build.Size = UDim2.new(1, -106, 0, 78)
Maker.BuildButton = build

UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonB and panel.Visible then
		onBack()
	end
end)

function Maker.Open(newApp: App, build_: (AppDesign.Design) -> (), back_: () -> ())
	app, onBuild, onBack = newApp, build_, back_
	design = if newApp.Saved then table.clone(newApp.Saved) else AppDesign.Random(rng)
	if not newApp.Saved then
		design.Symbol = "Own"
	end
	design.Features = {} -- every customer wishes for something else
	ownIcon.Text = newApp.Icon
	redraw()
	showWish()
	showPage(1)
	pop(panel, 0.85)
end

return Maker
