--!strict
-- Motion only: hover, press, pop-in, and flying-coin effects for TycoonHUD. No game logic here.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Kit = require(Shared:WaitForChild("UIKit"))
local UITheme = require(Shared:WaitForChild("UITheme"))

local hud = script.Parent
local picker = hud:WaitForChild("CardPickerFrame")
local toast = hud:WaitForChild("ReviewToastFrame")
local coinBadge = hud:FindFirstChild("VibeCoinBadge") or hud:WaitForChild("TopBar"):WaitForChild("VibeCoinBadge")
local coinIcon = coinBadge:WaitForChild("CoinIcon") :: Frame
local payoutBadge = toast:WaitForChild("Header"):WaitForChild("PayoutBadge") :: Frame
local coinsLayer = hud:WaitForChild("CoinsLayer") :: Frame

local BOUNCY = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local coinRng = Random.new()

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

local function reactCard(card: Instance)
	if card:IsA("GuiButton") then
		Kit.Springy(card, card:WaitForChild("AppIcon") :: GuiObject)
	end
end
local cardsGrid = picker:WaitForChild("CardsGrid")
cardsGrid.ChildAdded:Connect(reactCard) -- TycoonClient adds the higher tiers
for _, card in cardsGrid:GetChildren() do
	reactCard(card)
end
local openButton = hud:WaitForChild("OpenPickerButton")
Kit.Springy(openButton, openButton:WaitForChild("Label"))
Kit.Springy(picker:WaitForChild("Header"):WaitForChild("SwarmButton"))

-- Stacks a side column by hand, just like its list did: in a list, a button that squishes would push its neighbors.
local function stack(side: Instance)
	local list = side:FindFirstChildOfClass("UIListLayout")
	if not list then
		return
	end
	local gap = list.Padding.Scale
	list:Destroy()
	local buttons: { GuiObject } = {}
	for _, child in side:GetChildren() do
		if child:IsA("GuiObject") then
			table.insert(buttons, child)
		end
	end
	table.sort(buttons, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	local function place()
		local total = -gap
		for _, button in buttons do
			total += if button.Visible then button.Size.Y.Scale + gap else 0
		end
		local y = 0.5 - total / 2
		for _, button in buttons do
			if button.Visible then
				button.AnchorPoint = Vector2.new(0.5, 0.5)
				button.Position = UDim2.fromScale(0.5, y + button.Size.Y.Scale / 2)
				y += button.Size.Y.Scale + gap
			end
		end
	end
	for _, button in buttons do
		button:GetPropertyChangedSignal("Visible"):Connect(place)
	end
	place()
end

for _, side in { hud:WaitForChild("SideLeft"), hud:WaitForChild("SideRight") } do
	stack(side)
	for _, btn in side:GetChildren() do
		if btn:IsA("GuiButton") then
			local icon = btn:FindFirstChild("Icon")
			Kit.Springy(btn, if icon and icon:IsA("GuiObject") then icon else nil)
		end
	end
end

local rebirthPanel = hud:FindFirstChild("RebirthPanel")
local rebirthOpen = if rebirthPanel then rebirthPanel:FindFirstChild("OpenButton") else nil
if rebirthOpen and rebirthOpen:IsA("GuiButton") then
	Kit.Springy(rebirthOpen, nil, rebirthPanel :: GuiObject)
end

for _, panelName in { "StreakPanel", "QuestsPanel", "ReviewWallPanel" } do
	local panel = hud:WaitForChild("SideRight"):WaitForChild(panelName) :: Frame
	Kit.Springy(panel:WaitForChild("OpenButton") :: GuiButton, panel:WaitForChild("TitleLabel") :: GuiObject, panel)
end

for _, win in hud:GetChildren() do
	local winName = win.Name
	if winName:match("Window$") and win:IsA("GuiObject") then
		popWhenShown(win, 0.85)
		local header = win:FindFirstChild("Header")
		local closeBtn = if header then header:FindFirstChild("CloseButton") else nil
		if closeBtn and closeBtn:IsA("GuiButton") then
			local glyph = closeBtn:FindFirstChild("Glyph")
			Kit.Springy(closeBtn, if glyph and glyph:IsA("GuiObject") then glyph else nil)
		end
		local body = win:FindFirstChild("Body")
		if body then
			for _, child in body:GetDescendants() do
				if child:IsA("GuiButton") then
					-- On cards only the price strip grows, so a card never covers its neighbor.
					Kit.Springy(child, child:FindFirstChild("ActionStrip") :: GuiObject?)
				end
			end
		end
	end
end

popWhenShown(picker, 0.85)
popWhenShown(openButton, 0.8)
popWhenShown(hud:WaitForChild("BuildProgressFrame"), 0.85)
popWhenShown(toast, 0.7)
popWhenShown(hud:WaitForChild("NewsBanner"), 0.6)
popWhenShown(hud:WaitForChild("ComboToast"), 0.6)
Kit.Springy(toast:WaitForChild("AnswerButton"))

-- Gentle rocket wobble while a build runs (stops automatically when hidden).
local progressFrame = hud:WaitForChild("BuildProgressFrame") :: Frame
local rocket = progressFrame:WaitForChild("ProgressBarBg"):WaitForChild("ProgressBarFill"):FindFirstChild("Rocket") :: GuiObject?
local rocketBasePos = if rocket then rocket.Position else nil
local rocketConn: RBXScriptConnection? = nil
local function syncRocketMotion()
	if rocketConn then
		rocketConn:Disconnect()
		rocketConn = nil
	end
	if not rocket or not rocketBasePos then
		return
	end
	if not progressFrame.Visible or GuiService.ReducedMotionEnabled then
		rocket.Position = rocketBasePos
		rocket.Rotation = 0
		return
	end
	local t0 = os.clock()
	rocketConn = RunService.Heartbeat:Connect(function()
		local elapsed = os.clock() - t0
		rocket.Position = UDim2.new(rocketBasePos.X.Scale, rocketBasePos.X.Offset, rocketBasePos.Y.Scale, math.sin(elapsed * 9) * 3)
		rocket.Rotation = math.sin(elapsed * 7) * 5
	end)
end
progressFrame:GetPropertyChangedSignal("Visible"):Connect(syncRocketMotion)
syncRocketMotion()

-- Soft breathing pulse on NEXT while a review is open.
local nextPulseConn: RBXScriptConnection? = nil
local nextPulseToken = 0
local function syncNextPulse()
	if nextPulseConn then
		nextPulseConn:Disconnect()
		nextPulseConn = nil
	end
	local scale = getScale(openButton)
	if not openButton.Visible or GuiService.ReducedMotionEnabled then
		scale.Scale = 1
		return
	end
	local t0 = os.clock()
	nextPulseConn = RunService.Heartbeat:Connect(function()
		if not openButton.Visible or GuiService.ReducedMotionEnabled then
			if nextPulseConn then nextPulseConn:Disconnect(); nextPulseConn = nil end
			scale.Scale = 1
			return
		end
		scale.Scale = 1 + math.sin((os.clock() - t0) * 3.8) * 0.03
	end)
end
openButton:GetPropertyChangedSignal("Visible"):Connect(function()
	nextPulseToken += 1
	local myToken = nextPulseToken
	if not openButton.Visible then
		syncNextPulse()
		return
	end
	task.delay(0.36, function()
		if myToken == nextPulseToken then
			syncNextPulse()
		end
	end) -- let popWhenShown finish first
end)

-- The coin hops whenever the VibeCoin number changes.
coinBadge:WaitForChild("VibeCoinLabel"):GetPropertyChangedSignal("Text"):Connect(function()
	popFrom(coinIcon, 1.32)
end)

-- The income panel bounces when a newly shipped app raises the rate.
local incomePanel = hud:WaitForChild("SideRight"):WaitForChild("IncomePanel") :: Frame
incomePanel:WaitForChild("RateLabel"):GetPropertyChangedSignal("Text"):Connect(function()
	popFrom(incomePanel, 1.2)
end)

local coinMultBadge = hud:FindFirstChild("CoinMultBadge")
if coinMultBadge and coinMultBadge:IsA("GuiObject") then
	local val = coinMultBadge:FindFirstChild("ValueLabel")
	if val then
		val:GetPropertyChangedSignal("Text"):Connect(function()
			if coinMultBadge.Visible then
				popFrom(coinMultBadge, 1.25)
			end
		end)
	end
end

-- BindableEvent fired by TycoonClient on positive payouts; coins always destroy on arrival.
local coinBurst = script:FindFirstChild("CoinBurst") :: BindableEvent?
if not coinBurst then
	local ev = Instance.new("BindableEvent")
	ev.Name = "CoinBurst"
	ev.Parent = script
	coinBurst = ev
end

local function makeFlyingCoin(sizePx: number): Frame
	local coin = Instance.new("Frame")
	coin.Name = "FlyingCoin"
	coin.AnchorPoint = Vector2.new(0.5, 0.5)
	coin.Size = UDim2.fromOffset(sizePx, sizePx)
	coin.BackgroundColor3 = Color3.new(1, 1, 1)
	coin.BorderSizePixel = 0
	coin.ZIndex = 25

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = coin

	local stroke = Instance.new("UIStroke")
	stroke.Color = UITheme.Ink
	stroke.Thickness = 3
	stroke.Parent = coin

	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = UITheme.Button("Reward")
	grad.Parent = coin

	local glyph = Instance.new("TextLabel")
	glyph.BackgroundTransparency = 1
	glyph.Size = UDim2.fromScale(1, 1)
	glyph.Text = "V"
	glyph.TextScaled = true
	glyph.FontFace = UITheme.Font
	glyph.TextColor3 = UITheme.Ink
	glyph.ZIndex = 26
	glyph.Parent = coin

	return coin
end

local function centerInLayer(obj: GuiObject): Vector2
	return (obj.AbsolutePosition + obj.AbsoluteSize * 0.5) - coinsLayer.AbsolutePosition
end

local function launchCoin(startPos: Vector2, endPos: Vector2, delaySec: number, flightSec: number)
	task.delay(delaySec, function()
		if not coinsLayer.Parent then
			return
		end
		local coin = makeFlyingCoin(34)
		local scale = getScale(coin)
		scale.Scale = 0.4
		coin.Position = UDim2.fromOffset(startPos.X, startPos.Y)
		coin.Parent = coinsLayer
		Debris:AddItem(coin, flightSec + 1.0)

		-- Fan sideways slightly and arc upward so multiple coins read as a lively burst.
		local mid = (startPos + endPos) * 0.5
		local control = mid + Vector2.new(coinRng:NextNumber(-140, 140), coinRng:NextNumber(-150, -50))
		local startClock = os.clock()
		local conn: RBXScriptConnection? = nil
		conn = RunService.Heartbeat:Connect(function()
			if not coin.Parent then
				if conn then conn:Disconnect() end
				return
			end
			local t = math.clamp((os.clock() - startClock) / flightSec, 0, 1)
			local eased = 1 - (1 - t) * (1 - t) -- slight ease-out arc
			local u = 1 - eased
			local pos = u * u * startPos + 2 * u * eased * control + eased * eased * endPos
			coin.Position = UDim2.fromOffset(pos.X, pos.Y)
			coin.Rotation = eased * 360 * (if control.X > mid.X then 1 else -1)
			scale.Scale = if t < 0.2 then 0.4 + (t / 0.2) * 0.7 else 1.1 - ((t - 0.2) / 0.8) * 0.35

			if t >= 1 then
				if conn then conn:Disconnect() end
				coin:Destroy()
				popFrom(coinIcon, 1.35)
			end
		end)
	end)
end

(coinBurst :: BindableEvent).Event:Connect(function(coinCount: number, staggerSec: number, flightSec: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local count = math.clamp(math.floor(coinCount or 5), 1, 12)
	local stagger = tonumber(staggerSec) or 0.045
	local flight = tonumber(flightSec) or 0.55
	local startPos = if toast.Visible and payoutBadge.Visible then centerInLayer(payoutBadge) else coinsLayer.AbsoluteSize * 0.5
	local endPos = centerInLayer(coinIcon)
	for i = 1, count do
		launchCoin(startPos, endPos, stagger * (i - 1), flight)
	end
end)

-- Bounce any Brief 3 panel once when its green ReadyDot turns visible.
for _, desc in hud:GetDescendants() do
	if desc.Name == "ReadyDot" and desc:IsA("GuiObject") and desc.Parent and desc.Parent:IsA("GuiObject") then
		local parentGui = desc.Parent :: GuiObject
		desc:GetPropertyChangedSignal("Visible"):Connect(function()
			if desc.Visible then
				popFrom(parentGui, 1.15)
			end
		end)
	end
end

-- Bouncing guide on the player's very first build (respects ReducedMotionEnabled).
local guide = hud:FindFirstChild("FirstBuildPointer") :: GuiObject?
if guide then
	local guideConn: RBXScriptConnection? = nil
	local function syncGuide()
		if guideConn then guideConn:Disconnect(); guideConn = nil end
		local sc = getScale(guide)
		if not guide.Visible or GuiService.ReducedMotionEnabled then
			sc.Scale = 1
			guide.Rotation = 0
			return
		end
		local t0 = os.clock()
		guideConn = RunService.Heartbeat:Connect(function()
			if not guide.Visible then
				if guideConn then guideConn:Disconnect(); guideConn = nil end
				return
			end
			sc.Scale = 1 + math.sin((os.clock() - t0) * 6) * 0.08
			guide.Rotation = math.sin((os.clock() - t0) * 3) * 4
		end)
	end
	guide:GetPropertyChangedSignal("Visible"):Connect(syncGuide)
	syncGuide()
end

-- Light runs around the edge of every window that is open.
if not GuiService.ReducedMotionEnabled then
	local edges: { { Gradient: UIGradient, Window: GuiObject } } = {}
	for _, thing in hud:GetDescendants() do
		if thing.Name == "Neon" and thing:IsA("UIGradient") then
			table.insert(edges, { Gradient = thing, Window = thing:FindFirstAncestorWhichIsA("GuiObject") :: GuiObject })
		end
	end
	RunService.RenderStepped:Connect(function()
		local angle = os.clock() * 70 % 360
		for _, edge in edges do
			if edge.Window.Visible then
				edge.Gradient.Rotation = angle
			end
		end
	end)
end

-- The wallpaper is alive too: code symbols float gently and the city's lights blink.
if not GuiService.ReducedMotionEnabled then
	local lights: { Frame } = {}
	for i, thing in hud:WaitForChild("Wallpaper"):WaitForChild("Art"):GetChildren() do
		if thing.Name == "Floaty" then
			local label = thing :: TextLabel
			local float = TweenInfo.new(2.6 + i % 5 * 0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			TweenService:Create(label, float, { Position = label.Position - UDim2.fromScale(0, 0.06), Rotation = -label.Rotation }):Play()
		elseif thing.Name == "Light" then
			table.insert(lights, thing :: Frame)
		end
	end
	task.spawn(function()
		while true do
			task.wait(0.4)
			local light = lights[coinRng:NextInteger(1, #lights)]
			light.Visible = not light.Visible
		end
	end)
end
