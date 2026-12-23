--!strict
-- Motion only: hover, press and pop-in effects for TycoonHUD. No game logic here.
-- It reacts to Visible and Text changing, so the HUD controllers never need to call it.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local hud = script.Parent
local picker = hud:WaitForChild("CardPickerFrame")
local toast = hud:WaitForChild("ReviewToastFrame")
local coinBadge = hud:WaitForChild("TopBar"):WaitForChild("VibeCoinBadge")

local QUICK = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local BOUNCY = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function getScale(gui: GuiObject): UIScale
	local scale = gui:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Parent = gui
	end
	return scale :: UIScale
end

local function popFrom(gui: GuiObject, startScale: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local scale = getScale(gui)
	scale.Scale = startScale
	TweenService:Create(scale, BOUNCY, { Scale = 1 }):Play()
end

local function popWhenShown(gui: GuiObject, startScale: number)
	gui:GetPropertyChangedSignal("Visible"):Connect(function()
		if gui.Visible then
			popFrom(gui, startScale)
		end
	end)
end

-- Grows `target` while `button` is hovered and squishes it while pressed (mouse, touch and gamepad).
local function react(button: GuiButton, target: GuiObject)
	local scale = getScale(target)
	button:GetPropertyChangedSignal("GuiState"):Connect(function()
		local goal = 1
		if button.GuiState == Enum.GuiState.Press then
			goal = 0.9
		elseif button.GuiState == Enum.GuiState.Hover then
			goal = 1.12
		end
		if GuiService.ReducedMotionEnabled then
			goal = 1
		end
		TweenService:Create(scale, if goal == 0.9 then QUICK else BOUNCY, { Scale = goal }):Play()
	end)
end

for _, card in picker:WaitForChild("CardsGrid"):GetChildren() do
	if card:IsA("GuiButton") then
		react(card, card:WaitForChild("AppIcon") :: GuiObject)
	end
end
local openButton = hud:WaitForChild("OpenPickerButton")
react(openButton, openButton:WaitForChild("Label"))

popWhenShown(picker, 0.85)
popWhenShown(openButton, 0.8)
popWhenShown(hud:WaitForChild("BuildProgressFrame"), 0.85)
popWhenShown(toast, 0.7)

-- The coin hops whenever the VibeCoin number changes.
local coinIcon = coinBadge:WaitForChild("CoinIcon")
coinBadge:WaitForChild("VibeCoinLabel"):GetPropertyChangedSignal("Text"):Connect(function()
	popFrom(coinIcon, 1.35)
end)
