--!strict
-- Explicit AFK Lounge mode: calm screen-saver view showing real server-paid passive income,
-- next playtime gift, overnight build, and next rush to encourage staying or coming back.
-- Display only: server decides all VibeCoin, gifts, boosts, and overnight rewards. No anti-kick spoofing.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AppIncome = require(Shared:WaitForChild("AppIncome"))
local Daily = require(Shared:WaitForChild("Daily"))
local Events = require(Shared:WaitForChild("Events"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Kit = require(Shared:WaitForChild("UIKit"))
local Pets = require(Shared:WaitForChild("Pets"))
local UITheme = require(Shared:WaitForChild("UITheme"))

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local incomePanel = hud:WaitForChild("SideRight"):WaitForChild("IncomePanel") :: Frame
local incomeHint = incomePanel:WaitForChild("Hint") :: TextLabel
local buildProgress = hud:WaitForChild("BuildProgressFrame") :: Frame

local AUTO_AFK_SECONDS = 120 -- only enters automatically after 2 min of no input while idle
local DIM_FACTOR = 0.45
local FADE = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- Make IncomePanel clearly discoverable and tappable.
incomeHint.Text = "tap: AFK 💤"
incomeHint.TextColor3 = UITheme.Neon

local openBtn = incomePanel:FindFirstChild("OpenAfkButton") :: TextButton?
if not openBtn then
	local b = Instance.new("TextButton")
	b.Name = "OpenAfkButton"
	b.Size = UDim2.fromScale(1, 1)
	b.BackgroundTransparency = 1
	b.Text = ""
	b.AutoButtonColor = false
	b.ZIndex = 10
	b.Parent = incomePanel
	openBtn = b
end
Kit.Springy(openBtn :: TextButton)

local function formatCommas(amount: number): string
	local rounded = math.floor(amount + 0.5)
	local digits = tostring(math.abs(rounded))
	local formatted = string.reverse(digits):gsub("(%d%d%d)", "%1,")
	formatted = string.reverse(formatted):gsub("^,", "")
	return (if rounded < 0 then "-" else "") .. formatted
end

local function formatElapsed(sec: number): string
	local s = math.max(0, math.floor(sec))
	local h = s // 3600
	local m = (s % 3600) // 60
	local r = s % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, r)
	end
	return string.format("%02d:%02d", m, r)
end

local function addCorner(inst: Instance, scale: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(scale, 0)
	c.Parent = inst
end

local function addStroke(inst: Instance, thick: number, neon: boolean?, color: Color3?): UIStroke
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Thickness = thick
	if neon then
		s.Color = Color3.new(1, 1, 1)
		local g = Instance.new("UIGradient")
		g.Name = "Neon" -- HudJuice turns this automatically
		g.Color = UITheme.NeonEdge
		g.Parent = s
	else
		s.Color = color or UITheme.Edge
	end
	s.Parent = inst
	return s
end

local function addLabel(parent: Instance, text: string, size: UDim2, pos: UDim2, anchor: Vector2, color: Color3?, maxT: number, titleFont: boolean?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.AnchorPoint = anchor
	l.FontFace = if titleFont then UITheme.TitleFont else UITheme.Font
	l.Text = text
	l.TextColor3 = color or UITheme.Text
	l.TextScaled = true
	l.TextWrapped = true
	l.ZIndex = if parent:IsA("GuiObject") then parent.ZIndex + 1 else 31
	l.Parent = parent
	local tc = Instance.new("UITextSizeConstraint")
	tc.MinTextSize = 10
	tc.MaxTextSize = maxT
	tc.Parent = l
	local st = Instance.new("UIStroke")
	st.Color = UITheme.Ink
	st.Thickness = 2
	st.Parent = l
	return l
end

local function makeTile(parent: Instance, size: UDim2, pos: UDim2, anchor: Vector2, neon: boolean?): Frame
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos
	f.AnchorPoint = anchor
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	f.ZIndex = 32
	f.Parent = parent
	addCorner(f, 0.14)
	addStroke(f, if neon then 3 else 2, neon, UITheme.Edge)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = UITheme.Glass
	g.Parent = f
	return f
end

local function makeActionBtn(parent: Instance, text: string, kind: UITheme.ButtonKind, size: UDim2, pos: UDim2, anchor: Vector2, maxT: number): (TextButton, TextLabel, UIGradient)
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.AnchorPoint = anchor
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.BorderSizePixel = 0
	b.Text = ""
	b.AutoButtonColor = false
	b.ZIndex = 33
	b.Parent = parent
	addCorner(b, 0.22)
	addStroke(b, 2.5, false, UITheme.Edge)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = UITheme.Button(kind)
	g.Parent = b
	local l = addLabel(b, text, UDim2.fromScale(0.92, 0.68), UDim2.fromScale(0.5, 0.45), Vector2.new(0.5, 0.5), UITheme.Text, maxT, false)
	Kit.Springy(b)
	return b, l, g
end

-- Build calm AFK Lounge overlay inside TycoonHUD (stays on the monitor, never a ScreenGui).
local oldOverlay = hud:FindFirstChild("AfkOverlay")
if oldOverlay then
	oldOverlay:Destroy()
end

local overlay = Instance.new("Frame")
overlay.Name = "AfkOverlay"
overlay.Size = UDim2.fromScale(1, 1)
overlay.BackgroundColor3 = UITheme.Ink
overlay.BackgroundTransparency = 0.22
overlay.BorderSizePixel = 0
overlay.Visible = false
overlay.Active = true
overlay.ZIndex = 30
overlay.Parent = hud

local card = makeTile(overlay, UDim2.fromScale(0.80, 0.80), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), true)
card.ZIndex = 31

local headerTitle = addLabel(card, "💤 AFK LOUNGE • EARNING LIVE", UDim2.fromScale(0.92, 0.13), UDim2.fromScale(0.5, 0.04), Vector2.new(0.5, 0), UITheme.Neon, 42, true)
local petStatus = addLabel(card, "Your pet is keeping your desk cozy!", UDim2.fromScale(0.90, 0.075), UDim2.fromScale(0.5, 0.165), Vector2.new(0.5, 0), UITheme.Muted, 24, false)

-- Center row: Session Timer + Real Earned VibeCoin
local statsRow = Instance.new("Frame")
statsRow.BackgroundTransparency = 1
statsRow.Size = UDim2.fromScale(0.92, 0.26)
statsRow.Position = UDim2.fromScale(0.5, 0.26)
statsRow.AnchorPoint = Vector2.new(0.5, 0)
statsRow.ZIndex = 32
statsRow.Parent = card

local timerTile = makeTile(statsRow, UDim2.fromScale(0.485, 1), UDim2.fromScale(0, 0), Vector2.new(0, 0), false)
addLabel(timerTile, "TIME IN AFK LOUNGE", UDim2.fromScale(0.90, 0.26), UDim2.fromScale(0.5, 0.12), Vector2.new(0.5, 0), UITheme.Muted, 20, false)
local elapsedLabel = addLabel(timerTile, "00:00", UDim2.fromScale(0.90, 0.52), UDim2.fromScale(0.5, 0.86), Vector2.new(0.5, 1), UITheme.Text, 52, true)

local earnedTile = makeTile(statsRow, UDim2.fromScale(0.485, 1), UDim2.fromScale(1, 0), Vector2.new(1, 0), false)
addLabel(earnedTile, "EARNED THIS AFK (REAL)", UDim2.fromScale(0.90, 0.26), UDim2.fromScale(0.5, 0.12), Vector2.new(0.5, 0), UITheme.Muted, 20, false)
local earnedLabel = addLabel(earnedTile, "+0 VibeCoin", UDim2.fromScale(0.92, 0.52), UDim2.fromScale(0.5, 0.86), Vector2.new(0.5, 1), UITheme.Gold, 44, false)

-- Rate comparison bar: honest 4x in-game vs offline rate
local rateTile = makeTile(card, UDim2.fromScale(0.92, 0.145), UDim2.fromScale(0.5, 0.545), Vector2.new(0.5, 0), false)
local liveRateLabel = addLabel(rateTile, "IN-GAME: +0/s (4× FASTER!)", UDim2.fromScale(0.47, 0.70), UDim2.fromScale(0.03, 0.5), Vector2.new(0, 0.5), UITheme.Good, 26, false)
liveRateLabel.TextXAlignment = Enum.TextXAlignment.Left
local offlineRateLabel = addLabel(rateTile, "OFFLINE: +0/s • 4h cap", UDim2.fromScale(0.46, 0.70), UDim2.fromScale(0.97, 0.5), Vector2.new(1, 0.5), UITheme.Muted, 24, false)
offlineRateLabel.TextXAlignment = Enum.TextXAlignment.Right

-- Rush banner + Gift & Overnight shortcuts
local rushLabel = addLabel(card, "Next free rush in --:--", UDim2.fromScale(0.90, 0.08), UDim2.fromScale(0.5, 0.705), Vector2.new(0.5, 0), UITheme.Gold, 24, false)

local btnRow = Instance.new("Frame")
btnRow.BackgroundTransparency = 1
btnRow.Size = UDim2.fromScale(0.92, 0.165)
btnRow.Position = UDim2.fromScale(0.5, 0.96)
btnRow.AnchorPoint = Vector2.new(0.5, 1)
btnRow.ZIndex = 32
btnRow.Parent = card

local giftBtn, giftText, giftGrad = makeActionBtn(btnRow, "GIFT: --:--", "Off", UDim2.fromScale(0.31, 0.92), UDim2.fromScale(0, 0.5), Vector2.new(0, 0.5), 22)
local nightBtn, nightText, nightGrad = makeActionBtn(btnRow, "NIGHT: READY", "Off", UDim2.fromScale(0.31, 0.92), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), 22)
local backBtn = makeActionBtn(btnRow, "I'M BACK!", "Go", UDim2.fromScale(0.33, 0.96), UDim2.fromScale(1, 0.5), Vector2.new(1, 0.5), 32)

-- State
local afkActive = false
local afkStartClock = 0
local afkEarned = 0
local lastSeenCoins: number? = nil
local lastInputAt = os.clock()
local savedBrightness = Lighting.Brightness
local dimmedRoom = false

local function setRoomDim(dim: boolean)
	local data = Kit.Data()
	if dim then
		if dimmedRoom or (data and data.Focus) then
			return
		end
		savedBrightness = Lighting.Brightness
		dimmedRoom = true
		local t = if GuiService.ReducedMotionEnabled then TweenInfo.new(0) else FADE
		TweenService:Create(Lighting, t, { Brightness = savedBrightness * DIM_FACTOR }):Play()
	elseif dimmedRoom then
		dimmedRoom = false
		local t = if GuiService.ReducedMotionEnabled then TweenInfo.new(0) else FADE
		if not (data and data.Focus) then
			TweenService:Create(Lighting, t, { Brightness = savedBrightness }):Play()
		end
	end
end

local function refreshAfkUi()
	if not afkActive then
		return
	end
	local data = Kit.Data()
	if not data then
		return
	end
	local now = workspace:GetServerTimeNow()
	elapsedLabel.Text = formatElapsed(os.clock() - afkStartClock)
	earnedLabel.Text = "+" .. formatCommas(afkEarned) .. " VibeCoin"

	local perSec = AppIncome.PerSecond(data)
	local offlinePerSec = perSec * GameConfig.OfflineShare
	local offlineStr = if offlinePerSec >= 10 then formatCommas(offlinePerSec) else string.format("%.1f", offlinePerSec)
	local hasLongOffline = data.Premium == true or (data.Passes and data.Passes.Offline == true)
	local capHours = math.floor((if hasLongOffline then GameConfig.OfflineCapPremiumSeconds else GameConfig.OfflineCapSeconds) / 3600 + 0.5)
	liveRateLabel.Text = string.format("IN-GAME: +%s/s (4× FASTER!)", formatCommas(perSec))
	offlineRateLabel.Text = string.format("OFFLINE: +%s/s • %dh cap", offlineStr, capHours)

	local pet = Pets.Get(data.EquippedPet)
	petStatus.Text = string.format("💤 %s is keeping your desk cozy while your apps earn!", pet.Name)

	-- Real next free rush countdown
	local rush, running, left = Events.Rush(now, Events.PartyEnd())
	if running then
		rushLabel.Text = string.format("%s %s LIVE! %s (%s left)", rush.Icon, rush.Name, rush.Text, Kit.Clock(left))
		rushLabel.TextColor3 = UITheme.Good
	else
		rushLabel.Text = string.format("%s Next: %s in %s", rush.Icon, rush.Name, Kit.Clock(left))
		rushLabel.TextColor3 = UITheme.Gold
	end

	-- Real next free gift status
	local bestWait = math.huge
	for _, gift in Daily.Gifts do
		local w = Daily.GiftReadyIn(data.GiftTimes, gift, now)
		if w < bestWait then
			bestWait = w
		end
	end
	if bestWait <= 0 then
		giftText.Text = "🎁 GIFT READY!"
		giftGrad.Color = UITheme.Button("Go")
	else
		giftText.Text = "GIFT: " .. Kit.Clock(bestWait)
		giftGrad.Color = UITheme.Button("Off")
	end

	-- Real overnight build status
	local building = data.OvernightStart > 0
	local nLeft = if building then data.OvernightStart + Daily.OvernightSeconds - now else 0
	if building and nLeft <= 0 then
		nightText.Text = "🌙 SHIP NIGHT!"
		nightGrad.Color = UITheme.Button("Reward")
	elseif building then
		nightText.Text = "NIGHT: " .. Kit.Clock(nLeft)
		nightGrad.Color = UITheme.Button("Off")
	else
		nightText.Text = "🌙 START NIGHT"
		nightGrad.Color = UITheme.Button("Go")
	end
end

local function enterAfk()
	if afkActive then
		return
	end
	local data = Kit.Data()
	if not data then
		return
	end
	afkActive = true
	afkStartClock = os.clock()
	afkEarned = 0
	lastSeenCoins = data.VibeCoin or 0
	overlay.Visible = true
	hud:SetAttribute("AfkActive", true)
	setRoomDim(true)
	refreshAfkUi()
end

local function exitAfk(openTarget: string?)
	if not afkActive then
		return
	end
	afkActive = false
	overlay.Visible = false
	hud:SetAttribute("AfkActive", false)
	lastInputAt = os.clock()
	setRoomDim(false)
	if openTarget then
		hud.OpenWindow:Fire(openTarget)
	end
end

(openBtn :: TextButton).Activated:Connect(function()
	Kit.Play("ButtonClick")
	enterAfk()
end)

backBtn.Activated:Connect(function()
	Kit.Play("ButtonClick")
	exitAfk()
end)

giftBtn.Activated:Connect(function()
	Kit.Play("ButtonClick")
	exitAfk("Claim")
end)

nightBtn.Activated:Connect(function()
	Kit.Play("ButtonClick")
	exitAfk("Overnight")
end)

-- Track genuine player activity; Escape exits AFK cleanly.
UserInputService.InputBegan:Connect(function(input)
	lastInputAt = os.clock()
	if afkActive and (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB) then
		Kit.Play("ButtonClick")
		exitAfk()
	end
end)
UserInputService.InputChanged:Connect(function()
	lastInputAt = os.clock()
end)

-- Only count positive VibeCoin deltas that genuinely arrive from the server.
Kit.OnData(function(data)
	local coins = tonumber(data.VibeCoin) or 0
	if afkActive and lastSeenCoins ~= nil and coins > lastSeenCoins then
		afkEarned += (coins - lastSeenCoins)
	end
	lastSeenCoins = coins
	refreshAfkUi()
end)

-- Gentle slow breathing pulse on AFK title (respects ReducedMotionEnabled).
local breathBase = headerTitle.Position
RunService.Heartbeat:Connect(function()
	if not afkActive or GuiService.ReducedMotionEnabled then
		headerTitle.Position = breathBase
		return
	end
	headerTitle.Position = UDim2.new(breathBase.X.Scale, breathBase.X.Offset, breathBase.Y.Scale, math.sin(os.clock() * 1.4) * 3)
end)

-- 1 Hz clock for AFK dashboard and gentle idle auto-enter.
task.spawn(function()
	while true do
		task.wait(1)
		if afkActive then
			refreshAfkUi()
		else
			local data = Kit.Data()
			local noWindow = (hud:GetAttribute("WindowOpen") or "") == ""
			if data and data.BuildsDone >= 2 and noWindow and not buildProgress.Visible and AppIncome.PerSecond(data) > 0 then
				if os.clock() - lastInputAt >= AUTO_AFK_SECONDS then
					enterAfk()
				end
			end
		end
	end
end)
