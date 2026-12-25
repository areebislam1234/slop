--!strict
-- Draws what a player made: an app's logo, and the phone that shows the whole app. Client only.
local AppDesign = require(script.Parent.AppDesign)
local Kit = require(script.Parent.UIKit)
local UITheme = require(script.Parent.UITheme)

local AppArt = {}

local ROUND: { [string]: number } = { Soft = 0.28, Circle = 0.5, Block = 0.08, Diamond = 0.16 }

local function box(parent: Instance, size: UDim2, position: UDim2, round: number, z: number): Frame
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = size
	frame.Position = position
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	frame.BorderSizePixel = 0
	frame.ZIndex = z
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(round, 0)
	corner.Parent = frame
	frame.Parent = parent
	return frame
end

local function edge(parent: Instance, thickness: number, color: Color3)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = thickness
	stroke.Color = color
	stroke.Parent = parent
end

local function words(parent: Instance, text: string, size: UDim2, position: UDim2, max: number, z: number): TextLabel
	local label = Kit.Text(parent, text, max)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Size = size
	label.Position = position
	label.ZIndex = z
	return label
end

-- A logo that fills the parent, as a square. icon: the prompt's own picture.
function AppArt.Logo(parent: Instance, design: AppDesign.Design, icon: string, z: number): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Logo"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = z
	Instance.new("UIAspectRatioConstraint").Parent = holder

	local diamond = design.Shape == "Diamond"
	local side = if diamond then 0.74 else 0.94
	local back = box(holder, UDim2.fromScale(side, side), UDim2.fromScale(0.5, 0.5), ROUND[design.Shape] or 0.28, z)
	back.Rotation = if diamond then 45 else 0
	local color = AppDesign.Find(AppDesign.Colors, design.Color)
	Kit.Paint(back, ColorSequence.new(color.Top, color.Bottom));
	(back:FindFirstChildOfClass("UIGradient") :: UIGradient).Rotation = if diamond then 45 else 90
	edge(back, 3, Color3.new(1, 1, 1))

	local symbol = AppDesign.Find(AppDesign.Symbols, design.Symbol)
	words(holder, if symbol.Id == "Own" then icon else symbol.Icon, UDim2.fromScale(0.62, 0.62), UDim2.fromScale(0.5, 0.5), 100, z + 1)
	if design.Badge ~= "None" then
		words(holder, AppDesign.Find(AppDesign.Badges, design.Badge).Icon, UDim2.fromScale(0.36, 0.36), UDim2.fromScale(0.86, 0.84), 60, z + 2).Rotation = 10
	end
	holder.Parent = parent
	return holder
end

-- The phone. Calling Draw again shows another design.
export type Phone = { Frame: Frame, Draw: (design: AppDesign.Design, icon: string, name: string) -> (), Logo: () -> GuiObject?, Slots: { Frame } }
function AppArt.Phone(parent: Instance, z: number): Phone
	local body = box(parent, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 0.12, z)
	body.Name = "Phone"
	body.BackgroundColor3 = UITheme.Ink
	edge(body, 4, UITheme.Edge)
	local shape = Instance.new("UIAspectRatioConstraint")
	shape.AspectRatio = 0.56
	shape.Parent = body
	local screen = box(body, UDim2.fromScale(0.9, 0.93), UDim2.fromScale(0.5, 0.5), 0.1, z)
	local notch = box(screen, UDim2.fromScale(0.34, 0.035), UDim2.fromScale(0.5, 0.03), 0.5, z + 1)
	notch.BackgroundColor3 = UITheme.Ink

	local logoSpot = Instance.new("Frame")
	logoSpot.BackgroundTransparency = 1
	logoSpot.AnchorPoint = Vector2.new(0.5, 0.5)
	logoSpot.Position = UDim2.fromScale(0.5, 0.235)
	logoSpot.Size = UDim2.fromScale(0.54, 0.28)
	logoSpot.ZIndex = z + 1
	logoSpot.Parent = screen
	local title = words(screen, "", UDim2.fromScale(0.88, 0.1), UDim2.fromScale(0.5, 0.445), 30, z + 1)
	title.TextWrapped = true
	edge(title, 2.5, UITheme.Ink)

	local slots: { Frame } = {}
	for i = 1, AppDesign.MaxFeatures do
		local slot = box(screen, UDim2.fromScale(0.84, 0.15), UDim2.fromScale(0.5, 0.6 + (i - 1) * 0.17), 0.25, z + 1)
		slot.BackgroundTransparency = 0.25
		words(slot, "", UDim2.fromScale(0.26, 0.76), UDim2.fromScale(0.17, 0.5), 60, z + 2).Name = "Icon"
		local name = words(slot, "", UDim2.fromScale(0.6, 0.5), UDim2.fromScale(0.65, 0.5), 24, z + 2)
		name.Name = "Title"
		name.TextColor3 = UITheme.Ink
		slots[i] = slot
	end
	local open = box(screen, UDim2.fromScale(0.6, 0.085), UDim2.fromScale(0.5, 0.925), 0.5, z + 1)
	Kit.Paint(open, UITheme.Button("Go"))
	words(open, "OPEN", UDim2.fromScale(0.8, 0.7), UDim2.fromScale(0.5, 0.47), 24, z + 2)

	local function draw(design: AppDesign.Design, icon: string, name: string)
		local theme = AppDesign.Find(AppDesign.Themes, design.Theme)
		Kit.Paint(screen, ColorSequence.new(theme.Top, theme.Bottom))
		local old = logoSpot:FindFirstChild("Logo")
		if old then
			old:Destroy()
		end
		AppArt.Logo(logoSpot, design, icon, z + 1)
		title.Text = name
		for i, slot in slots do
			local feature = AppDesign.Find(AppDesign.Features, design.Features[i])
			slot.BackgroundTransparency = if feature then 0.1 else 0.65;
			(slot :: any).Icon.Text = if feature then feature.Icon else "➕";
			(slot :: any).Title.Text = if feature then feature.Name else "FEATURE"
		end
	end
	return { Frame = body, Draw = draw, Slots = slots, Logo = function(): GuiObject?
		return logoSpot:FindFirstChild("Logo") :: GuiObject?
	end }
end

return AppArt
