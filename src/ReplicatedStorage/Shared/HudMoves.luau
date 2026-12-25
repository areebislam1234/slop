--!strict
-- Client only: the little shows for the things a player does most. Picking and dealing cards, review stars, closing
-- windows and buying upgrades. Looks and sounds only. They play on top of the game, so nobody ever waits for them.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Kit = require(script.Parent.UIKit)
local Tiers = require(script.Parent.Tiers)

local FLY = TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.In) -- swells a little, then dives in
local DROP = TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local LAND = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local CLOSE = TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local ZOOM = TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local DEAL_GAP, RARE_PAUSE = 0.06, 0.25
local STAR_START, STAR_GAP = 0.2, 0.12
local STAR_ON, STAR_OFF = '<font color="#FFF59D">★</font>', '<font color="#6B5A38">☆</font>'
local TINY = 0.01 -- a card of size 0 has no place on the screen for the tutorial's pointer

local HudMoves = {}

local function hudGui(): any
	return Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD")
end

local function scaleOf(gui: GuiObject): UIScale
	local scale = gui:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = gui
	return scale
end

-- 0 for a plain card, then higher for every tier from Rare on. A golden one counts as Rare or better.
local function wow(card: GuiObject, golden: boolean): number
	local tier = (Tiers :: any)[card:GetAttribute("Rarity") or "Common"]
	local above = if tier then tier.Order - Tiers.Rare.Order + 1 else 0
	return math.max(above, if golden then 1 else 0)
end

local function reveal(level: number)
	Kit.Play("RareReveal", 0.95 + level * 0.06)
end

local function shownCards(grid: Instance): { GuiObject }
	local cards = {}
	for _, card in grid:GetChildren() do
		if card:IsA("GuiObject") and card.Visible then
			table.insert(cards, card)
		end
	end
	table.sort(cards, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	return cards
end

-- The picked card flies into the monitor while the others fall away. Call it before the cards change: it moves copies.
function HudMoves.Pick(picked: GuiObject, golden: boolean)
	Kit.Play("Whoosh", 1.15)
	local level = wow(picked, golden)
	if level > 0 then
		reveal(level)
	end
	if GuiService.ReducedMotionEnabled then
		return
	end
	local layer = hudGui().CoinsLayer :: Frame
	local middle = layer.AbsoluteSize / 2
	for i, card in shownCards(picked.Parent :: Instance) do
		local body = card:FindFirstChildOfClass("UIScale")
		local size = card.AbsoluteSize / (if body then math.max(body.Scale, TINY) else 1)
		local at = card.AbsolutePosition + card.AbsoluteSize / 2 - layer.AbsolutePosition
		local ghost = card:Clone() :: GuiObject
		ghost.Name = "CardGhost"
		ghost.Interactable = false
		ghost.AnchorPoint = Vector2.new(0.5, 0.5)
		ghost.Size = UDim2.fromOffset(size.X, size.Y)
		ghost.Position = UDim2.fromOffset(at.X, at.Y)
		ghost.ZIndex = if card == picked then 2 else 1
		local scale = scaleOf(ghost)
		scale.Scale = 1
		ghost.Parent = layer
		if card == picked then
			TweenService:Create(scale, FLY, { Scale = 0 }):Play()
			TweenService:Create(ghost, FLY, { Position = UDim2.fromOffset(middle.X, middle.Y), Rotation = 12 }):Play()
		else
			TweenService:Create(scale, DROP, { Scale = 0.5 }):Play()
			TweenService:Create(ghost, DROP, {
				Position = UDim2.fromOffset(at.X, layer.AbsoluteSize.Y + size.Y),
				Rotation = if i % 2 == 0 then 25 else -25,
			}):Play()
		end
		Debris:AddItem(ghost, DROP.Time)
	end
	if level > 0 then
		task.delay(FLY.Time, Kit.Burst)
	end
end

-- New prompts land one by one, with a short pause before the first Rare or better one.
local deals = 0
function HudMoves.Deal(grid: Instance, goldenCard: GuiObject?)
	deals += 1
	local thisDeal = deals
	if GuiService.ReducedMotionEnabled then
		return
	end
	local wait, paused = 0, false
	for i, card in shownCards(grid) do
		local level = wow(card, card == goldenCard)
		local first = level > 0 and not paused
		if first then
			paused = true
			wait += if i > 1 then RARE_PAUSE else 0
		end
		local scale = scaleOf(card)
		scale.Scale = TINY
		task.delay(wait, function()
			if thisDeal ~= deals then
				return
			end
			TweenService:Create(scale, LAND, { Scale = 1 }):Play()
			if not (card.Parent and (card.Parent.Parent :: GuiObject).Visible) then
				return -- a window opened: finish quietly
			end
			Kit.Play("Whiff", 1.3 + i * 0.1)
			if first then
				reveal(level)
			end
		end)
		wait += DEAL_GAP
	end
end

-- The stars of a review pop in one by one, each a note higher.
local reviews = 0
function HudMoves.Stars(label: TextLabel, toast: GuiObject, stars: number)
	reviews += 1
	local thisReview = reviews
	local function show(count: number)
		label.Text = string.rep(STAR_ON, count) .. string.rep(STAR_OFF, 5 - count)
	end
	if not toast.Visible or GuiService.ReducedMotionEnabled then
		show(stars)
		return
	end
	show(0)
	local scale = scaleOf(label)
	scale.Scale = 1
	for i = 1, stars do
		task.delay(STAR_START + i * STAR_GAP, function()
			if thisReview ~= reviews then
				return
			end
			show(i)
			if not toast.Visible then
				return
			end
			Kit.Play("StarDing", 2 ^ ((i - 1) * 2 / 12))
			scale.Scale = 1.2
			TweenService:Create(scale, LAND, { Scale = 1 }):Play()
			if i == 5 then
				Kit.Play("RareReveal", 1.2)
				Kit.Burst(label)
			end
		end)
	end
end

-- Nobody paid for the app: a silly slide down, and the review wobbles.
function HudMoves.Flop(toast: GuiObject)
	Kit.Play("Flop")
	if GuiService.ReducedMotionEnabled then
		return
	end
	toast.Rotation = 5
	TweenService:Create(toast, TweenInfo.new(0.9, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
end

-- Shows only the open window. The last one shrinks away; switching to another one is instant.
local closing: { [GuiObject]: Tween } = {}
function HudMoves.ShowWindow(windows: { [string]: GuiObject }, open: string?)
	for name, window in windows do
		local tween = closing[window]
		if open == nil and window.Visible and not GuiService.ReducedMotionEnabled then
			if tween then
				continue -- already on its way out
			end
			tween = TweenService:Create(scaleOf(window), CLOSE, { Scale = 0.6 })
			closing[window] = tween
			tween.Completed:Once(function(state)
				if state == Enum.PlaybackState.Completed and closing[window] == tween then
					closing[window] = nil
					window.Visible = false
				end
			end)
			tween:Play()
			continue
		end
		if tween then -- opened again, or another one took its place
			closing[window] = nil
			tween:Cancel()
			window.Visible = false -- so HudJuice pops it in again
		end
		window.Visible = open == name
	end
end

local function zoomRocket(layer: Frame)
	local size = layer.AbsoluteSize
	local function fly(text: string, big: number, y: number, late: number)
		local thing = Kit.Text(layer, text, 200)
		thing.AnchorPoint = Vector2.new(0.5, 0.5)
		thing.Size = UDim2.fromOffset(big, big)
		thing.Position = UDim2.fromOffset(-big, y)
		thing.Rotation = if text == "🚀" then 45 else 0
		TweenService:Create(thing, TweenInfo.new(ZOOM.Time, ZOOM.EasingStyle, ZOOM.EasingDirection, 0, false, late), {
			Position = UDim2.fromOffset(size.X + big, y),
		}):Play()
		Debris:AddItem(thing, ZOOM.Time + late)
	end
	fly("🚀", 190, size.Y * 0.5, 0)
	for i = 1, 5 do
		fly(if i % 2 == 0 then "✨" else "💨", 80, size.Y * (0.5 + (i - 3) * 0.05), 0.04 + i * 0.03)
	end
end

local function sparkleDesk(screen: BasePart)
	local part = Instance.new("Part")
	part.Name = "DeskSparkles"
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(7, 0.1, 1.2)
	part.CFrame = screen.CFrame * CFrame.new(0, -1.85, 0.8)
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Enabled = false
	sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkles.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("ffd54a"))
	sparkles.LightEmission = 1
	sparkles.Lifetime = NumberRange.new(0.7, 1.3)
	sparkles.Speed = NumberRange.new(0.8, 2)
	sparkles.EmissionDirection = Enum.NormalId.Top
	sparkles.SpreadAngle = Vector2.new(20, 20)
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 0.3),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkles.Parent = part
	part.Parent = workspace
	sparkles:Emit(45)
	Debris:AddItem(part, 1.5)
end

-- Shows what the upgrade the player just bought makes better.
function HudMoves.Upgrade(id: string)
	local hud = hudGui()
	if id == "BuildSpeed" then
		Kit.Play("GameLaunch", 1.1)
	else
		Kit.Play("RareReveal", if id == "CoinMult" then 1.3 else 1)
	end
	if GuiService.ReducedMotionEnabled then
		return
	elseif id == "BuildSpeed" then
		zoomRocket(hud.CoinsLayer)
	elseif id == "CoinMult" then
		local badge = hud:FindFirstChild("VibeCoinBadge") or hud.TopBar.VibeCoinBadge
		local scale = scaleOf(badge)
		scale.Scale = 1.35
		TweenService:Create(scale, TweenInfo.new(0.9, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		Kit.Burst(badge)
	elseif hud.Adornee then
		sparkleDesk(hud.Adornee)
	end
end

return HudMoves
