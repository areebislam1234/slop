--!strict
-- The daily streak: fills in the 7-day window and its side panel, and celebrates a claim. Show only: the server gives the rewards.
-- TycoonClient opens and closes the window and flies the coins.
local Debris = game:GetService("Debris")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cards = require(Shared:WaitForChild("Cards"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Streak = require(Shared:WaitForChild("Streak"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local claimStreak = Remotes:WaitForChild("ClaimDailyStreak") :: RemoteFunction

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: SurfaceGui
local body = hud:WaitForChild("StreakWindow"):WaitForChild("Body")
local subtitle = body:WaitForChild("SubtitleLabel") :: TextLabel
local SUBTITLE_TEXT = subtitle.Text
local daysRow = body:WaitForChild("DaysRow")
local bottomRow = body:WaitForChild("BottomRow")
local tomorrowLabel = bottomRow:WaitForChild("TomorrowLabel") :: TextLabel
local claimButton = bottomRow:WaitForChild("ClaimButton") :: TextButton
local claimLabel = claimButton:WaitForChild("Label") :: TextLabel
local claimGradient = claimButton:WaitForChild("UIGradient") :: UIGradient
local panel = hud:WaitForChild("SideRight"):WaitForChild("StreakPanel") :: Frame
local coinsLayer = hud:WaitForChild("CoinsLayer") :: Frame
local payCoins = hud:WaitForChild("PayCoins") :: BindableEvent
local sfx = SoundService:WaitForChild("SFX")
local claimSfx = sfx:WaitForChild("StreakClaim") :: Sound
local rareSfx = sfx:WaitForChild("UnlockSuccess") :: Sound
local bumpSfx = sfx:WaitForChild("LockedBump") :: Sound

local DAYS = 7
local CLOCK_SECONDS = 10 -- how often the countdown updates
local CLAIMED_TINT = Color3.fromRGB(120, 125, 140) -- darkens a day that's done
local PULSE = TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
local WOBBLE = TweenInfo.new(0.06, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 5, true)
local BOUNCY = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local CONFETTI = { UITheme.Good, Color3.fromHex("22c1ff"), Color3.fromHex("ff7be5"), Color3.fromHex("ffb02e"), UITheme.Text }

local rng = Random.new()
local data: any = nil
local busy = false
local pulsingCell: Instance? = nil
local pulse: Tween? = nil

local function formatShort(amount: number): string
	for _, unit in { { 1e9, "B" }, { 1e6, "M" }, { 1e4, "K" } } do
		local size = if unit[2] == "K" then 1e3 else unit[1] :: number
		if amount >= (unit[1] :: number) then
			return string.format("%g%s", math.floor(amount / size * 10) / 10, unit[2] :: string)
		end
	end
	return (string.format("%d", amount):gsub("^(%d)(%d%d%d)$", "%1,%2"))
end

local function formatWait(seconds: number): string
	local minutes = math.ceil(seconds / 60)
	return if minutes >= 60 then string.format("%dh %dm", minutes // 60, minutes % 60) else minutes .. "m"
end

local function cardById(cardId: string): Cards.Card?
	for _, card in Cards do
		if card.Id == cardId then
			return card
		end
	end
	return nil
end

-- The whole reward in a few words.
local function describe(reward: Streak.Reward): string
	local card = if reward.CardId then cardById(reward.CardId) else nil
	if card then
		return "Rare app: " .. card.Name
	elseif reward.BoostBuilds > 0 then
		return string.format("%dx coins for %d builds", GameConfig.BoostMult, reward.BoostBuilds)
	end
	return formatShort(reward.Coins) .. " VibeCoin"
end

local function iconOf(cell: Instance): GuiObject
	return (cell:FindFirstChild("CoinIcon") or cell:WaitForChild("IconLabel")) :: GuiObject
end

local function scaleOf(gui: GuiObject): UIScale
	local scale = gui:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = gui
	return scale
end

local function setPulse(cell: Instance?)
	if cell == pulsingCell then
		return
	end
	if pulse and pulsingCell then
		pulse:Cancel()
		scaleOf(iconOf(pulsingCell)).Scale = 1
	end
	pulsingCell, pulse = cell, nil
	if cell and not GuiService.ReducedMotionEnabled then
		local newPulse = TweenService:Create(scaleOf(iconOf(cell)), PULSE, { Scale = 1.18 })
		newPulse:Play()
		pulse = newPulse
	end
end

local function refresh()
	if not data then
		return
	end
	local now = workspace:GetServerTimeNow()
	local ready = Streak.IsReady(data, now)
	local nextDay = Streak.NextDay(data)
	-- After day 7 the full row stays up until the new week starts tomorrow.
	local done = if nextDay == 1 and not ready and data.StreakDay > 0 then DAYS else nextDay - 1

	for day = 1, DAYS do
		local cell = daysRow:WaitForChild("Day" .. day) :: Frame
		local claimed = day <= done
		local isNext = day == nextDay and not claimed
		local reward = Streak.Reward(data, day)
		local rewardLabel = cell:WaitForChild("RewardLabel") :: TextLabel
		local card = if reward.CardId then cardById(reward.CardId) else nil
		if claimed then
			rewardLabel.Text = "" -- the big check mark sits here
		elseif card then
			rewardLabel.Text = "RARE\nAPP";
			(cell:WaitForChild("IconLabel") :: TextLabel).Text = card.Icon
		elseif reward.BoostBuilds > 0 then
			rewardLabel.Text = string.format("%dx coins\n%d builds", GameConfig.BoostMult, reward.BoostBuilds)
		else
			rewardLabel.Text = "+" .. formatShort(reward.Coins)
		end
		cell.BackgroundColor3 = if claimed then CLAIMED_TINT else Color3.new(1, 1, 1);
		(cell:WaitForChild("CheckBadge") :: TextLabel).Visible = claimed;
		(cell:WaitForChild("UIStroke") :: UIStroke).Color = if isNext and ready then UITheme.Good else UITheme.Edge
		if isNext and ready then
			setPulse(cell)
		end
	end
	if not ready then
		setPulse(nil)
	end

	local waitText = formatWait(Streak.SecondsToNextDay(now))
	local upcoming = if ready then nextDay % DAYS + 1 else nextDay
	tomorrowLabel.Text = "Tomorrow: " .. describe(Streak.Reward(data, upcoming))
	claimLabel.Text = if ready then "CLAIM DAY " .. nextDay else "NEXT IN " .. waitText
	claimGradient.Color = UITheme.Button(if ready then "Go" else "Off");

	(panel:WaitForChild("TitleLabel") :: TextLabel).Text = "DAY " .. (if ready then nextDay else done);
	local more = hud:GetAttribute("RewardsReady") == true; -- set by RewardsClient: a gift, spin or overnight build is waiting
	(panel:WaitForChild("RewardLabel") :: TextLabel).Text = if ready then "CLAIM!" elseif more then "GIFTS!" else waitText
	panel.Visible = next(data.AppsShipped) ~= nil -- a new player ships an app first
	local dot = panel:WaitForChild("ReadyDot") :: Frame
	dot.Visible = ready or more
end
hud:GetAttributeChangedSignal("RewardsReady"):Connect(refresh)

local function throwConfetti(cell: Frame, pieces: number)
	local start = cell.AbsolutePosition + cell.AbsoluteSize / 2 - coinsLayer.AbsolutePosition
	for i = 1, pieces do
		local piece = Instance.new("Frame")
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.Size = UDim2.fromOffset(rng:NextInteger(9, 16), rng:NextInteger(9, 16))
		piece.Position = UDim2.fromOffset(start.X, start.Y)
		piece.BackgroundColor3 = CONFETTI[i % #CONFETTI + 1]
		piece.BorderSizePixel = 0
		piece.ZIndex = 24
		piece.Parent = coinsLayer
		local angle, reach = rng:NextNumber(0, 2 * math.pi), rng:NextNumber(90, 90 + pieces * 9)
		local seconds = rng:NextNumber(0.6, 1.1)
		TweenService:Create(piece, TweenInfo.new(seconds, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(start.X + math.cos(angle) * reach, start.Y + math.sin(angle) * reach * 0.8),
			Rotation = rng:NextNumber(-360, 360),
		}):Play()
		TweenService:Create(piece, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
		Debris:AddItem(piece, seconds)
	end
end

local function celebrate(cell: Frame, reward: Streak.Reward)
	local isBig = reward.Day == DAYS
	local pop = claimSfx:Clone()
	pop.PlaybackSpeed = claimSfx.PlaybackSpeed * (0.98 + reward.Day * 0.04) -- climbs brightly from Day 1
	pop.Parent = sfx
	pop:Play()
	Debris:AddItem(pop, if claimSfx.TimeLength > 0 then claimSfx.TimeLength + 1 else 4)
	pop.Ended:Once(function()
		pop:Destroy()
	end)
	if isBig then
		rareSfx:Play()
	end
	if reward.CardId then
		subtitle.Text = "NEW " .. describe(reward) .. "!"
	else
		subtitle.Text = "You got " .. describe(reward) .. "!"
	end
	subtitle.TextColor3 = UITheme.Text
	if reward.Coins > 0 then
		payCoins:Fire(reward.Coins)
	end
	hud:SetAttribute("StreakClaimed", data.StreakDay) -- PetTalk cheers
	if GuiService.ReducedMotionEnabled then
		return
	end

	local scale = scaleOf(iconOf(cell))
	scale.Scale = if isBig then 2.2 else 1.6
	TweenService:Create(scale, BOUNCY, { Scale = 1 }):Play()

	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BorderSizePixel = 0
	flash.ZIndex = 9;
	(cell:WaitForChild("UICorner") :: UICorner):Clone().Parent = flash
	flash.Parent = cell
	TweenService:Create(flash, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
	Debris:AddItem(flash, 0.4)

	throwConfetti(cell, if isBig then 40 else 16)
end

local window = hud:WaitForChild("StreakWindow") :: Frame
window:GetPropertyChangedSignal("Visible"):Connect(function()
	if not window.Visible then -- forget the last claim message
		subtitle.Text = SUBTITLE_TEXT
		subtitle.TextColor3 = UITheme.Muted
	end
end)

claimButton.Activated:Connect(function()
	if busy or not data then
		return
	end
	if not Streak.IsReady(data, workspace:GetServerTimeNow()) then
		bumpSfx:Play()
		return
	end
	busy = true
	local cell = daysRow:WaitForChild("Day" .. Streak.NextDay(data)) :: Frame
	if not GuiService.ReducedMotionEnabled then -- a short wind-up, then the reveal
		local icon = iconOf(cell)
		icon.Rotation = -12
		local wobble = TweenService:Create(icon, WOBBLE, { Rotation = 12 })
		wobble:Play()
		wobble.Completed:Wait()
		icon.Rotation = 0
	end
	local ok, result = pcall(claimStreak.InvokeServer, claimStreak)
	busy = false
	if ok and result.Ok then
		celebrate(cell, result.Reward)
	else
		bumpSfx:Play()
	end
end);

(Remotes:WaitForChild("DataChanged") :: RemoteEvent).OnClientEvent:Connect(function(newData)
	data = newData
	refresh()
end)

task.spawn(function()
	local getState = Remotes:WaitForChild("GetState") :: RemoteFunction
	while not data do
		local ok, state = pcall(getState.InvokeServer, getState)
		if ok and state then
			data = data or state.Data
		else
			task.wait(1)
		end
	end
	while true do
		refresh()
		task.wait(CLOCK_SECONDS)
	end
end)
