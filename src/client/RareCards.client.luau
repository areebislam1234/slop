--!strict
-- Makes Rare and better cards pop off the screen: a glowing border, a shine, a hopping icon, and 3D sparkles that fly
-- out of the monitor. The rarer the tier, the stronger everything gets. Looks only.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tiers = require(Shared:WaitForChild("Tiers"))
local UITheme = require(Shared:WaitForChild("UITheme"))

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: SurfaceGui
local picker = hud:WaitForChild("CardPickerFrame") :: Frame
local grid = picker:WaitForChild("CardsGrid")

local FIRST_TIER = Tiers.Rare.Order
local LAST_TIER = Tiers.Transcendental.Order
local TILT_TIER = Tiers.Legendary.Order -- from here on the whole card sways
local SHINE_SECONDS = 0.8

type Effect = {
	Power: number, -- 0 for Rare, 1 for Transcendental
	Tilts: boolean,
	Phase: number, -- so neighbors don't move in step
	Border: UIStroke,
	BorderGradient: UIGradient,
	Shine: UIGradient,
	Glyph: TextLabel,
	GlyphPosition: UDim2,
	SparklePart: Part,
	Sparkles: ParticleEmitter,
}
local effects: { [GuiButton]: Effect } = {}

local function makeSparkles(color: ColorSequence, power: number): (Part, ParticleEmitter)
	local part = Instance.new("Part")
	part.Name = "CardSparkles"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Enabled = false
	sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkles.Color = ColorSequence.new(Color3.new(1, 1, 1), color.Keypoints[1].Value)
	sparkles.LightEmission = 1
	sparkles.Rate = 4 + 14 * power
	sparkles.Lifetime = NumberRange.new(0.7, 1.3)
	sparkles.Speed = NumberRange.new(0.3, 0.7 + power) -- toward the player
	sparkles.EmissionDirection = Enum.NormalId.Back
	sparkles.SpreadAngle = Vector2.new(35, 35)
	sparkles.Acceleration = Vector3.new(0, 0.5, 0)
	sparkles.RotSpeed = NumberRange.new(-120, 120)
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 0.09 + 0.07 * power),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkles.Parent = part
	part.Parent = workspace
	return part, sparkles
end

-- A frame exactly over the card, undoing the card's padding.
local function cover(card: GuiButton, name: string): Frame
	local padding = card:FindFirstChildOfClass("UIPadding") :: UIPadding
	local left, top = padding.PaddingLeft.Scale, padding.PaddingTop.Scale
	local width, height = 1 - left - padding.PaddingRight.Scale, 1 - top - padding.PaddingBottom.Scale
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.ZIndex = 0 -- under the card's text
	frame.Position = UDim2.fromScale(-left / width, -top / height)
	frame.Size = UDim2.fromScale(1 / width, 1 / height);
	(card:FindFirstChildOfClass("UICorner") :: UICorner):Clone().Parent = frame
	return frame
end

local function decorate(card: GuiButton, order: number): Effect
	local power = (order - FIRST_TIER) / (LAST_TIER - FIRST_TIER)
	local _, color = UITheme.Tier(card:GetAttribute("Rarity") :: string)
	local bright, deep = color.Keypoints[1].Value, color.Keypoints[2].Value

	local glow = cover(card, "RareGlow")
	glow.BackgroundTransparency = 1
	local border = Instance.new("UIStroke")
	border.Color = Color3.new(1, 1, 1)
	border.Thickness = 5
	border.Parent = glow
	local borderGradient = Instance.new("UIGradient")
	borderGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, deep),
		ColorSequenceKeypoint.new(0.35, bright),
		ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.65, bright),
		ColorSequenceKeypoint.new(1, deep),
	})
	borderGradient.Parent = border
	glow.Parent = card

	local shineFrame = cover(card, "RareShine")
	shineFrame.BackgroundColor3 = Color3.new(1, 1, 1)
	local shine = Instance.new("UIGradient")
	shine.Rotation = 20
	shine.Offset = Vector2.new(-1, 0)
	shine.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.4, 1),
		NumberSequenceKeypoint.new(0.5, 0.6 - 0.25 * power),
		NumberSequenceKeypoint.new(0.6, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	shine.Parent = shineFrame
	shineFrame.Parent = card

	-- The picture is bigger than its box, so it looks like it is climbing out.
	local glyph = card:FindFirstChild("AppIcon"):FindFirstChild("Glyph") :: TextLabel
	local size = 0.85 + 0.25 * power
	glyph.Size = UDim2.fromScale(size, size)

	local part, sparkles = makeSparkles(color, power)
	return {
		Power = power,
		Tilts = order >= TILT_TIER,
		Phase = math.random() * 10,
		Border = border,
		BorderGradient = borderGradient,
		Shine = shine,
		Glyph = glyph,
		GlyphPosition = glyph.Position,
		SparklePart = part,
		Sparkles = sparkles,
	}
end

local function animate(card: GuiButton, effect: Effect, now: number)
	local t, power = now + effect.Phase, effect.Power
	effect.BorderGradient.Rotation = t * (60 + 120 * power) % 360
	effect.Border.Thickness = 5 + (1 + math.sin(t * 4)) * (1 + 1.5 * power)

	-- One quick sweep, then a rest. Rarer cards rest less.
	local cycle = 3.5 - 2 * power
	effect.Shine.Offset = Vector2.new(math.min(t % cycle / SHINE_SECONDS, 1) * 2 - 1, 0)

	local hop = math.abs(math.sin(t * (2 + power)))
	effect.Glyph.Position = effect.GlyphPosition - UDim2.fromScale(0, hop * (0.1 + 0.15 * power))
	effect.Glyph.Rotation = math.sin(t * (2 + power)) * (4 + 8 * power)
	if effect.Tilts then
		card.Rotation = math.sin(t * 1.7) * (0.5 + 0.9 * power)
	end

	local screen = hud.Adornee :: BasePart?
	if screen then
		local studs = screen.Size.X / hud.AbsoluteSize.X
		local middle = card.AbsolutePosition + card.AbsoluteSize / 2 - hud.AbsoluteSize / 2
		effect.SparklePart.Size = Vector3.new(card.AbsoluteSize.X * studs, card.AbsoluteSize.Y * studs, 0.05)
		effect.SparklePart.CFrame = screen.CFrame * CFrame.new(middle.X * studs, -middle.Y * studs, 0.05)
	end
end

RunService.RenderStepped:Connect(function()
	local moving = not GuiService.ReducedMotionEnabled
	for card, effect in effects do
		effect.Sparkles.Enabled = moving and picker.Visible and card.Visible
	end
	if not picker.Visible then
		return
	end
	-- Cards get their effects the first time they show up, after TycoonClient has made them all.
	for _, card in grid:GetChildren() do
		if card:IsA("GuiButton") and card.Visible then
			local tier = Tiers[card:GetAttribute("Rarity") :: string]
			if tier.Order >= FIRST_TIER then
				local effect = effects[card] or decorate(card, tier.Order)
				effects[card] = effect
				if moving then
					animate(card, effect, os.clock())
				end
			end
		end
	end
end)
