--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local LOCAL_PLAYER = Players.LocalPlayer
local REMOTE_WAIT_SECONDS = 5
local TOAST_HOLD_SECONDS = 4.5
local GET_STATE_MAX_ATTEMPTS = 30
local COIN_SFX_DELAY_SECONDS = 0.12

type BuildInfo = {
	BuildId: number,
	CardId: string,
	StartTime: number,
	EndTime: number,
}

type PlayerData = {
	VibeCoin: number,
	AppSlots: number,
	UnlockedCards: { [string]: boolean },
}

type ReviewPayload = {
	Id: string?,
	CardId: string?,
	Author: string?,
	Stars: number?,
	Text: string?,
}

type BuildCompletedPayload = {
	BuildId: number?,
	CardId: string,
	Payout: number,
	Review: ReviewPayload?,
}

type CardMeta = {
	id: string,
	name: string,
	rarity: string,
	buildTimeSeconds: number,
	unlockCost: number,
}

type FooterStyle = {
	bgColor: Color3,
	gradient: ColorSequence?,
	textColor: Color3,
}

local AFFORDABLE_GRADIENT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 228, 92)),
	ColorSequenceKeypoint.new(0.82, Color3.fromRGB(240, 168, 28)),
	ColorSequenceKeypoint.new(0.825, Color3.fromRGB(168, 96, 12)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(168, 96, 12)),
})

local ZERO_PAYOUT_GRADIENT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(120, 134, 164)),
	ColorSequenceKeypoint.new(0.82, Color3.fromRGB(82, 94, 122)),
	ColorSequenceKeypoint.new(0.825, Color3.fromRGB(50, 58, 78)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(50, 58, 78)),
})

local FLASH_OK_COLOR = Color3.fromRGB(76, 232, 118)
local FLASH_WARN_COLOR = Color3.fromRGB(255, 92, 108)

local function formatNumber(amount: number): string
	local rounded = math.floor(amount + 0.5)
	local sign = if rounded < 0 then "-" else ""
	local digits = tostring(math.abs(rounded))
	local formatted = string.reverse(digits):gsub("(%d%d%d)", "%1,")
	formatted = string.reverse(formatted):gsub("^,", "")
	return sign .. formatted
end

local function waitForChildOfClass(parent: Instance?, childName: string, className: string, label: string): Instance?
	if not parent then
		return nil
	end
	local child = parent:WaitForChild(childName, REMOTE_WAIT_SECONDS)
	if not child then
		warn(string.format("[TycoonClient] %s '%s' not found under %s (solo UI mode?)", className, label, parent:GetFullName()))
		return nil
	end
	if not child:IsA(className) then
		warn(string.format("[TycoonClient] Expected %s for '%s', got %s", className, label, child.ClassName))
		return nil
	end
	return child
end

local playerGui = LOCAL_PLAYER:WaitForChild("PlayerGui") :: PlayerGui
local hud = playerGui:WaitForChild("TycoonHUD") :: ScreenGui

local topBar = hud:WaitForChild("TopBar") :: Frame
local vibeCoinLabel = topBar:WaitForChild("VibeCoinBadge"):WaitForChild("VibeCoinLabel") :: TextLabel
local slotsLabel = topBar:WaitForChild("SlotsBadge"):WaitForChild("SlotsLabel") :: TextLabel

local openPickerButton = hud:WaitForChild("OpenPickerButton") :: TextButton

local cardPickerFrame = hud:WaitForChild("CardPickerFrame") :: Frame
local pickerHeader = cardPickerFrame:WaitForChild("Header") :: Frame
local closeButton = pickerHeader:WaitForChild("CloseButton") :: TextButton
local cardsGrid = cardPickerFrame:WaitForChild("CardsGrid") :: Frame

local buildProgressFrame = hud:WaitForChild("BuildProgressFrame") :: Frame
local progressTopRow = buildProgressFrame:WaitForChild("TopRow") :: Frame
local activeAppLabel = progressTopRow:WaitForChild("ActiveAppLabel") :: TextLabel
local timerLabel = progressTopRow:WaitForChild("TimerLabel") :: TextLabel
local progressBarBg = buildProgressFrame:WaitForChild("ProgressBarBg") :: Frame
local progressBarFill = progressBarBg:WaitForChild("ProgressBarFill") :: Frame
local percentLabel = progressBarBg:WaitForChild("PercentLabel") :: TextLabel

local reviewToastFrame = hud:WaitForChild("ReviewToastFrame") :: Frame
local toastHeader = reviewToastFrame:WaitForChild("Header") :: Frame
local starsLabel = toastHeader:WaitForChild("StarsLabel") :: TextLabel
local payoutBadge = toastHeader:WaitForChild("PayoutBadge") :: Frame
local payoutBadgeGradient = payoutBadge:FindFirstChildOfClass("UIGradient")
local payoutLabel = payoutBadge:WaitForChild("PayoutLabel") :: TextLabel
local reviewTextLabel = reviewToastFrame:WaitForChild("ReviewTextLabel") :: TextLabel
local toastFooter = reviewToastFrame:WaitForChild("Footer") :: Frame
local authorLabel = toastFooter:WaitForChild("AuthorLabel") :: TextLabel
local appNameLabel = toastFooter:WaitForChild("AppNameLabel") :: TextLabel

local positivePayoutBg = payoutBadge.BackgroundColor3
local positivePayoutText = payoutLabel.TextColor3
local positivePayoutGradient = if payoutBadgeGradient then payoutBadgeGradient.Color else nil

local sfxFolder = SoundService:WaitForChild("SFX", REMOTE_WAIT_SECONDS)
local buttonClickSfx = if sfxFolder then sfxFolder:FindFirstChild("ButtonClick") :: Sound? else nil
local buildCompleteSfx = if sfxFolder then sfxFolder:FindFirstChild("BuildComplete") :: Sound? else nil
local coinChaChingSfx = if sfxFolder then sfxFolder:FindFirstChild("CoinChaChing") :: Sound? else nil
if not sfxFolder then
	warn("[TycoonClient] SoundService.SFX folder not found; continuing muted.")
end

local function playSfx(sound: Sound?)
	if sound and sound:IsA("Sound") then
		sound:Play()
	end
end

local modulesFolder = ReplicatedStorage:WaitForChild("Modules", REMOTE_WAIT_SECONDS)
local cardConfigModule = waitForChildOfClass(modulesFolder, "CardConfig", "ModuleScript", "CardConfig") :: ModuleScript?
local cardConfig: any = nil
if cardConfigModule then
	local ok, loaded = pcall(require, cardConfigModule)
	if ok then
		cardConfig = loaded
	else
		warn("[TycoonClient] Failed to require CardConfig:", loaded)
	end
end

local sharedFolder = ReplicatedStorage:FindFirstChild("Shared")
local sharedCardsData: { any }? = nil
if sharedFolder then
	local sharedCardsMod = sharedFolder:FindFirstChild("Cards")
	if sharedCardsMod and sharedCardsMod:IsA("ModuleScript") then
		local ok, loaded = pcall(require, sharedCardsMod)
		if ok and typeof(loaded) == "table" then
			sharedCardsData = loaded
		end
	end
end

local cardMetaById: { [string]: CardMeta } = {}
if cardConfig and typeof(cardConfig.Cards) == "table" then
	for _, entry in ipairs(cardConfig.Cards) do
		cardMetaById[entry.id] = {
			id = entry.id,
			name = entry.name,
			rarity = entry.rarity,
			buildTimeSeconds = entry.buildTimeSeconds,
			unlockCost = 0,
		}
	end
end

if sharedCardsData then
	for _, entry in ipairs(sharedCardsData) do
		local meta = cardMetaById[entry.Id]
		if meta then
			meta.unlockCost = tonumber(entry.UnlockCost) or 0
		end
	end
end

local remotesFolder = ReplicatedStorage:WaitForChild("Remotes", REMOTE_WAIT_SECONDS)
if not remotesFolder then
	warn("[TycoonClient] ReplicatedStorage.Remotes not found; buttons will run in preview mode.")
end

local requestBuildRemote = waitForChildOfClass(remotesFolder, "RequestBuild", "RemoteFunction", "RequestBuild") :: RemoteFunction?
local unlockCardRemote = waitForChildOfClass(remotesFolder, "UnlockCard", "RemoteFunction", "UnlockCard") :: RemoteFunction?
local getStateRemote = waitForChildOfClass(remotesFolder, "GetState", "RemoteFunction", "GetState") :: RemoteFunction?
local dataChangedRemote = waitForChildOfClass(remotesFolder, "DataChanged", "RemoteEvent", "DataChanged") :: RemoteEvent?
local buildCompletedRemote = waitForChildOfClass(remotesFolder, "BuildCompleted", "RemoteEvent", "BuildCompleted") :: RemoteEvent?

-- Mirror of server state for display only; server remains authoritative for all currency and unlocks.
local playerData: PlayerData = {
	VibeCoin = 0,
	AppSlots = 1,
	UnlockedCards = {},
}
local activeBuilds: { [number]: BuildInfo } = {}
local cardButtons: { [string]: TextButton } = {}
local baseStrokeColors: { [TextButton]: Color3 } = {}
local baseLockedStyles: { [string]: FooterStyle } = {}
local unlockedFooterStyle: FooterStyle? = nil
local inFlightByCard: { [string]: boolean } = {}

local activeDisplayBuildId: number? = nil
local progressTween: Tween? = nil
local heartbeatConn: RBXScriptConnection? = nil

local toastRestPosition = reviewToastFrame.Position
local toastEnterPosition = UDim2.new(
	toastRestPosition.X.Scale,
	toastRestPosition.X.Offset,
	toastRestPosition.Y.Scale - 0.035,
	toastRestPosition.Y.Offset
)
local toastTween: Tween? = nil
local toastSequence = 0

local function captureFooterStyle(button: TextButton): FooterStyle?
	local footer = button:FindFirstChild("FooterStrip")
	if not footer or not footer:IsA("Frame") then
		return nil
	end
	local actionLabel = footer:FindFirstChild("ActionLabel")
	if not actionLabel or not actionLabel:IsA("TextLabel") then
		return nil
	end
	local grad = footer:FindFirstChildOfClass("UIGradient")
	return {
		bgColor = footer.BackgroundColor3,
		gradient = if grad then grad.Color else nil,
		textColor = actionLabel.TextColor3,
	}
end

local function applyFooterStyle(button: TextButton, style: FooterStyle)
	local footer = button:FindFirstChild("FooterStrip")
	if not footer or not footer:IsA("Frame") then
		return
	end
	local actionLabel = footer:FindFirstChild("ActionLabel")
	if not actionLabel or not actionLabel:IsA("TextLabel") then
		return
	end
	footer.BackgroundColor3 = style.bgColor
	actionLabel.TextColor3 = style.textColor
	local grad = footer:FindFirstChildOfClass("UIGradient")
	if grad and style.gradient then
		grad.Color = style.gradient
	end
end

local function flashCardStroke(button: TextButton, color: Color3)
	local stroke = button:FindFirstChildOfClass("UIStroke")
	if not stroke then
		return
	end
	local original = baseStrokeColors[button] or stroke.Color
	stroke.Color = color
	TweenService:Create(stroke, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Color = original,
	}):Play()
end

local function getCardDisplayName(cardId: string): string
	local meta = cardMetaById[cardId]
	if meta and meta.name ~= "" then
		return meta.name
	end
	return cardId
end

local function getCardUnlockCost(cardId: string): number
	local button = cardButtons[cardId]
	local meta = cardMetaById[cardId]
	if meta and sharedCardsData then
		return meta.unlockCost
	end
	if button then
		local attr = button:GetAttribute("UnlockCost")
		if typeof(attr) == "number" then
			return attr
		end
	end
	return if meta then meta.unlockCost else 0
end

local function isCardUnlocked(cardId: string): boolean
	local unlockCost = getCardUnlockCost(cardId)
	if unlockCost <= 0 then
		return true
	end
	return playerData.UnlockedCards[cardId] == true
end

local function countActiveBuilds(): number
	local count = 0
	for _ in pairs(activeBuilds) do
		count += 1
	end
	return count
end

local function dismissReviewToast()
	toastSequence += 1
	if toastTween then
		toastTween:Cancel()
		toastTween = nil
	end
	reviewToastFrame.Visible = false
	reviewToastFrame.Position = toastRestPosition
end

local function syncPanelVisibility()
	local pickerOpen = cardPickerFrame.Visible
	local hasActiveBuild = countActiveBuilds() > 0
	-- OpenPickerButton and BuildProgressFrame share the bottom anchor, so only one shows at a time.
	openPickerButton.Visible = (not pickerOpen) and (not hasActiveBuild)
	buildProgressFrame.Visible = (not pickerOpen) and hasActiveBuild
	if pickerOpen then
		dismissReviewToast()
	end
end

local function setPickerOpen(isOpen: boolean)
	cardPickerFrame.Visible = isOpen
	syncPanelVisibility()
end

local function refreshTopBar()
	local maxSlots = math.max(1, math.floor(tonumber(playerData.AppSlots) or 1))
	local freeSlots = math.max(0, maxSlots - countActiveBuilds())
	vibeCoinLabel.Text = "VibeCoin: " .. formatNumber(tonumber(playerData.VibeCoin) or 0)
	slotsLabel.Text = string.format("Slots: %d/%d", freeSlots, maxSlots)
end

local function refreshCardStates()
	local balance = tonumber(playerData.VibeCoin) or 0
	for cardId, button in pairs(cardButtons) do
		local footer = button:FindFirstChild("FooterStrip")
		if not footer or not footer:IsA("Frame") then
			continue
		end
		local actionLabel = footer:FindFirstChild("ActionLabel")
		if not actionLabel or not actionLabel:IsA("TextLabel") then
			continue
		end

		local unlocked = isCardUnlocked(cardId)
		local appIcon = button:FindFirstChild("AppIcon")
		local lockIcon = if appIcon then appIcon:FindFirstChild("LockIcon") else nil
		if lockIcon and lockIcon:IsA("GuiObject") then
			lockIcon.Visible = not unlocked
		end

		if unlocked then
			if unlockedFooterStyle then
				applyFooterStyle(button, unlockedFooterStyle)
			end
			actionLabel.Text = "BUILD!"
		else
			local cost = getCardUnlockCost(cardId)
			local lockedStyle = baseLockedStyles[cardId]
			if balance >= cost then
				applyFooterStyle(button, {
					bgColor = Color3.fromRGB(240, 168, 28),
					gradient = AFFORDABLE_GRADIENT,
					textColor = Color3.fromRGB(255, 255, 255),
				})
				actionLabel.Text = "UNLOCK: " .. formatNumber(cost)
			else
				if lockedStyle then
					applyFooterStyle(button, lockedStyle)
				end
				actionLabel.Text = "UNLOCK: " .. formatNumber(cost)
			end
		end
	end
end

local function stopProgressVisuals()
	if progressTween then
		progressTween:Cancel()
		progressTween = nil
	end
	if heartbeatConn then
		heartbeatConn:Disconnect()
		heartbeatConn = nil
	end
end

local function startBuildProgress(build: BuildInfo)
	stopProgressVisuals()
	activeDisplayBuildId = build.BuildId

	local totalDuration = math.max(0.05, build.EndTime - build.StartTime)
	local now = workspace:GetServerTimeNow()
	local elapsed = math.clamp(now - build.StartTime, 0, totalDuration)
	local progress = elapsed / totalDuration
	local remaining = math.max(0, build.EndTime - now)

	activeAppLabel.Text = "Building: " .. getCardDisplayName(build.CardId)
	timerLabel.Text = string.format("%.1fs / %.1fs", elapsed, totalDuration)
	percentLabel.Text = string.format("%d%%", math.floor(progress * 100 + 0.5))
	progressBarFill.Size = UDim2.new(progress, 0, 1, 0)
	syncPanelVisibility()

	if remaining > 0 then
		progressTween = TweenService:Create(
			progressBarFill,
			TweenInfo.new(remaining, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
			{ Size = UDim2.new(1, 0, 1, 0) }
		)
		progressTween:Play()

		heartbeatConn = RunService.Heartbeat:Connect(function()
			local currentElapsed = math.clamp(workspace:GetServerTimeNow() - build.StartTime, 0, totalDuration)
			local currentProgress = currentElapsed / totalDuration
			timerLabel.Text = string.format("%.1fs / %.1fs", currentElapsed, totalDuration)
			percentLabel.Text = string.format("%d%%", math.floor(currentProgress * 100 + 0.5))
			if currentProgress >= 1 and heartbeatConn then
				heartbeatConn:Disconnect()
				heartbeatConn = nil
			end
		end)
	end
end

local function showNextActiveBuildOrHide()
	local nextBuild: BuildInfo? = nil
	for _, build in pairs(activeBuilds) do
		if not nextBuild or build.EndTime < nextBuild.EndTime then
			nextBuild = build
		end
	end

	if nextBuild then
		startBuildProgress(nextBuild)
	else
		stopProgressVisuals()
		activeDisplayBuildId = nil
		progressBarFill.Size = UDim2.new(1, 0, 1, 0)
		percentLabel.Text = "100%"
		syncPanelVisibility()
	end
end

local function showReviewToast(payload: BuildCompletedPayload)
	toastSequence += 1
	local currentToken = toastSequence

	local payout = tonumber(payload.Payout) or 0
	local review = payload.Review or {}
	local author = review.Author or "Happy User"
	local stars = math.clamp(math.floor((tonumber(review.Stars) or 5) + 0.5), 1, 5)
	local text = review.Text or "Thanks for shipping this app!"

	appNameLabel.Text = getCardDisplayName(payload.CardId)
	authorLabel.Text = "- " .. author
	starsLabel.Text = string.rep("★", stars) .. string.rep("☆", 5 - stars)
	reviewTextLabel.Text = string.format('"%s"', text)

	if payout > 0 then
		payoutBadge.BackgroundColor3 = positivePayoutBg
		payoutLabel.TextColor3 = positivePayoutText
		if payoutBadgeGradient and positivePayoutGradient then
			payoutBadgeGradient.Color = positivePayoutGradient
		end
		payoutLabel.Text = "+" .. formatNumber(payout) .. " VibeCoin"
	else
		payoutBadge.BackgroundColor3 = Color3.fromRGB(82, 94, 122)
		payoutLabel.TextColor3 = Color3.fromRGB(226, 234, 248)
		if payoutBadgeGradient then
			payoutBadgeGradient.Color = ZERO_PAYOUT_GRADIENT
		end
		payoutLabel.Text = "0 VibeCoin"
	end

	if toastTween then
		toastTween:Cancel()
		toastTween = nil
	end

	-- Slide slightly downward while HudJuice handles the bouncy pop-in scale.
	reviewToastFrame.Position = toastEnterPosition
	reviewToastFrame.Visible = true
	toastTween = TweenService:Create(
		reviewToastFrame,
		TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = toastRestPosition }
	)
	toastTween:Play()

	task.delay(TOAST_HOLD_SECONDS, function()
		if toastSequence ~= currentToken then
			return
		end
		if toastTween then
			toastTween:Cancel()
		end
		local hideTween = TweenService:Create(
			reviewToastFrame,
			TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = toastEnterPosition }
		)
		toastTween = hideTween
		hideTween.Completed:Once(function(playbackState)
			if toastSequence == currentToken and playbackState == Enum.PlaybackState.Completed then
				reviewToastFrame.Visible = false
				reviewToastFrame.Position = toastRestPosition
			end
		end)
		hideTween:Play()
	end)
end

local function applyServerData(rawData: any)
	if typeof(rawData) ~= "table" then
		return
	end
	playerData = {
		VibeCoin = tonumber(rawData.VibeCoin) or 0,
		AppSlots = tonumber(rawData.AppSlots) or 1,
		UnlockedCards = if typeof(rawData.UnlockedCards) == "table" then rawData.UnlockedCards else {},
	}
	refreshTopBar()
	refreshCardStates()
end

local function handleCardTap(cardId: string, button: TextButton)
	playSfx(buttonClickSfx)

	if inFlightByCard[cardId] then
		return
	end

	if not isCardUnlocked(cardId) then
		if not unlockCardRemote then
			return
		end
		inFlightByCard[cardId] = true
		local ok, result = pcall(function()
			return unlockCardRemote:InvokeServer(cardId)
		end)
		inFlightByCard[cardId] = nil

		if not ok or typeof(result) ~= "table" then
			warn("[TycoonClient] UnlockCard call failed:", result)
			return
		end
		if result.Ok then
			flashCardStroke(button, FLASH_OK_COLOR)
		elseif result.Reason == "NotEnoughVibeCoin" then
			flashCardStroke(button, FLASH_WARN_COLOR)
		elseif result.Reason ~= "AlreadyUnlocked" then
			warn("[TycoonClient] UnlockCard rejected:", result.Reason)
		end
		return
	end

	if not requestBuildRemote then
		return
	end
	inFlightByCard[cardId] = true
	local ok, result = pcall(function()
		return requestBuildRemote:InvokeServer(cardId)
	end)
	inFlightByCard[cardId] = nil

	if not ok or typeof(result) ~= "table" then
		warn("[TycoonClient] RequestBuild call failed:", result)
		return
	end
	if result.Ok and typeof(result.Build) == "table" then
		local build = result.Build :: BuildInfo
		activeBuilds[build.BuildId] = build
		refreshTopBar()
		cardPickerFrame.Visible = false
		startBuildProgress(build)
	elseif result.Reason == "NoFreeSlot" or result.Reason == "CardLocked" then
		flashCardStroke(button, FLASH_WARN_COLOR)
	else
		warn("[TycoonClient] RequestBuild rejected:", result.Reason)
	end
end

for _, child in ipairs(cardsGrid:GetChildren()) do
	if child:IsA("TextButton") then
		local attrCardId = child:GetAttribute("CardId")
		local cardId = if typeof(attrCardId) == "string" then attrCardId else child.Name
		cardButtons[cardId] = child

		local stroke = child:FindFirstChildOfClass("UIStroke")
		if stroke then
			baseStrokeColors[child] = stroke.Color
		end

		local unlockAttr = child:GetAttribute("UnlockCost")
		local style = captureFooterStyle(child)
		if style then
			if typeof(unlockAttr) == "number" and unlockAttr > 0 then
				baseLockedStyles[cardId] = style
			elseif not unlockedFooterStyle then
				unlockedFooterStyle = style
			end
		end

		local titleLabel = child:FindFirstChild("CardTitle")
		if titleLabel and titleLabel:IsA("TextLabel") then
			titleLabel.Text = getCardDisplayName(cardId)
		end

		child.Activated:Connect(function()
			handleCardTap(cardId, child)
		end)
	end
end

openPickerButton.Activated:Connect(function()
	playSfx(buttonClickSfx)
	setPickerOpen(true)
end)

closeButton.Activated:Connect(function()
	playSfx(buttonClickSfx)
	setPickerOpen(false)
end)

reviewToastFrame.Visible = false
progressBarFill.Size = UDim2.new(0, 0, 1, 0)
percentLabel.Text = "0%"
cardPickerFrame.Visible = false
refreshTopBar()
refreshCardStates()
syncPanelVisibility()

if dataChangedRemote then
	dataChangedRemote.OnClientEvent:Connect(function(newData: any)
		applyServerData(newData)
	end)
end

if buildCompletedRemote then
	buildCompletedRemote.OnClientEvent:Connect(function(result: any)
		if typeof(result) ~= "table" then
			return
		end
		local payload = result :: BuildCompletedPayload
		if payload.BuildId ~= nil then
			activeBuilds[payload.BuildId] = nil
		end
		refreshTopBar()

		if payload.BuildId == activeDisplayBuildId or activeDisplayBuildId == nil then
			showNextActiveBuildOrHide()
		end

		playSfx(buildCompleteSfx)
		if (tonumber(payload.Payout) or 0) > 0 then
			task.delay(COIN_SFX_DELAY_SECONDS, function()
				playSfx(coinChaChingSfx)
			end)
		end

		showReviewToast(payload)
	end)
end

if getStateRemote then
	task.spawn(function()
		for _ = 1, GET_STATE_MAX_ATTEMPTS do
			local ok, state = pcall(function()
				return getStateRemote:InvokeServer()
			end)
			if ok and typeof(state) == "table" then
				if state.Data then
					applyServerData(state.Data)
				end
				if typeof(state.ActiveBuilds) == "table" then
					for _, build in ipairs(state.ActiveBuilds) do
						activeBuilds[build.BuildId] = build
					end
				end
				refreshTopBar()
				if countActiveBuilds() > 0 then
					showNextActiveBuildOrHide()
				end
				return
			end
			task.wait(1)
		end
		warn("[TycoonClient] GetState returned nil after repeated attempts.")
	end)
end

-- Client enables only its own desk's BuildPrompt per contract.md; server never listens to it.
local function bindDeskPrompt(desk: Instance)
	local monitor = desk:FindFirstChild("Monitor") or desk:WaitForChild("Monitor", 10)
	if not monitor then
		return
	end
	local prompt = monitor:FindFirstChild("BuildPrompt") or monitor:WaitForChild("BuildPrompt", 10)
	if not prompt or not prompt:IsA("ProximityPrompt") then
		return
	end

	local function syncPrompt()
		prompt.Enabled = desk:GetAttribute("OwnerUserId") == LOCAL_PLAYER.UserId
	end

	syncPrompt()
	desk:GetAttributeChangedSignal("OwnerUserId"):Connect(syncPrompt)
	prompt.Triggered:Connect(function()
		if desk:GetAttribute("OwnerUserId") == LOCAL_PLAYER.UserId then
			playSfx(buttonClickSfx)
			setPickerOpen(true)
		end
	end)
end

task.spawn(function()
	local office = workspace:WaitForChild("Office", 10)
	if not office then
		return
	end
	local desks = office:WaitForChild("Desks", 10)
	if not desks then
		return
	end
	for _, desk in ipairs(desks:GetChildren()) do
		task.spawn(bindDeskPrompt, desk)
	end
	desks.ChildAdded:Connect(function(desk)
		task.spawn(bindDeskPrompt, desk)
	end)
end)
