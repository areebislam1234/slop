--!strict
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local LOCAL_PLAYER = Players.LocalPlayer
local REMOTE_WAIT_SECONDS = 5
local REVIEW_SECONDS = 6 -- then the next prompts appear on their own
local REVIEW_SECONDS_NEW = 4 -- for the first builds: a new player wants to build, not wait
local NEW_BUILDS = 5
local REVIEW_SECONDS_PASS = 3 -- with the Auto-Next pass
local COIN_STAGGER_SECONDS = 0.045
local COIN_FLIGHT_SECONDS = 0.55
local MAX_COIN_SFX_PLAYS = 5
local DATA_SYNC_FALLBACK_SECONDS = 0.25

type BuildInfo = {
	BuildId: number,
	CardId: string,
	IdeaId: string?,
	StartTime: number,
	EndTime: number,
	SwarmCost: number,
	Boosted: boolean,
	UsesBoostBuild: boolean,
}

-- The parts of the save this script uses.
type PlayerData = {
	VibeCoin: number,
	BuildsDone: number,
	AppSlots: number,
	UnlockedCards: { [string]: boolean },
	Rebirths: number,
	AppsShipped: { [string]: boolean },
	AppDesigns: { [string]: any },
	ShinyApps: { [string]: number },
	RainbowApps: { [string]: number },
	EquippedPet: string,
	RebirthTokens: number,
	TokenPerks: { [string]: number },
	Upgrades: { BuildSpeedLevel: number, CoinMultLevel: number, DeskTier: number },
	BoostBuilds: number,
	BoostSeconds: number,
	StreakClaimDay: number,
	Passes: { [string]: boolean },
	Premium: boolean,
	StarStack: number,
	StarBuilds: number,
	SlowBuilds: number,
	LowPayBuilds: number,
	Path: string,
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
	IdeaId: string?,
	Payout: number,
	Review: ReviewPayload?,
}

type CardMeta = {
	id: string,
	name: string,
	rarity: string,
	buildTimeSeconds: number,
	unlockCost: number,
	prompt: string,
}

type FooterStyle = {
	bgColor: Color3,
	gradient: ColorSequence?,
	textColor: Color3,
}

-- All HUD colors come from Shared.UITheme; see design/ui-style.md.
local UITheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UITheme"))
local Kit = require(ReplicatedStorage.Shared:WaitForChild("UIKit"))
local AppArt = require(ReplicatedStorage.Shared:WaitForChild("AppArt"))
local AppDesign = require(ReplicatedStorage.Shared:WaitForChild("AppDesign"))
local Maker = require(script.Parent:WaitForChild("Maker"))
local HudMoves = require(ReplicatedStorage.Shared:WaitForChild("HudMoves"))
local Rebirths = require(ReplicatedStorage.Shared:WaitForChild("Rebirths"))
local AppIncome = require(ReplicatedStorage.Shared:WaitForChild("AppIncome"))
local Daily = require(ReplicatedStorage.Shared:WaitForChild("Daily"))
local BuildStats = require(ReplicatedStorage.Shared:WaitForChild("BuildStats"))
local GameConfig = require(ReplicatedStorage.Shared:WaitForChild("GameConfig"))
local Streak = require(ReplicatedStorage.Shared:WaitForChild("Streak"))
local Ideas = require(ReplicatedStorage.Shared:WaitForChild("Ideas"))
local Events = require(ReplicatedStorage.Shared:WaitForChild("Events"))
local Startup = require(ReplicatedStorage.Shared:WaitForChild("Startup"))
local Swarm = require(ReplicatedStorage.Shared:WaitForChild("Swarm"))
local Tiers = require(ReplicatedStorage.Shared:WaitForChild("Tiers"))
local AFFORDABLE_GRADIENT = UITheme.Button("Reward")
local ZERO_PAYOUT_GRADIENT = UITheme.Button("Off")
local FLASH_OK_COLOR = UITheme.Good
local FLASH_WARN_COLOR = UITheme.Bad

local function formatNumber(amount: number): string
	local rounded = math.floor(amount + 0.5)
	local sign = if rounded < 0 then "-" else ""
	local digits = tostring(math.abs(rounded))
	local formatted = string.reverse(digits):gsub("(%d%d%d)", "%1,")
	formatted = string.reverse(formatted):gsub("^,", "")
	return sign .. formatted
end

-- 1,234 stays as it is; 2,500,000 becomes 2.5M. Rounds down so a goal never looks reached early.
local function formatShort(amount: number): string
	if amount >= 1_000_000_000 then
		return string.format("%gB", math.floor(amount / 10_000_000) / 100)
	end
	if amount >= 1_000_000 then
		return string.format("%gM", math.floor(amount / 100_000) / 10)
	end
	return formatNumber(amount)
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
local hud = playerGui:WaitForChild("TycoonHUD") :: SurfaceGui

-- The player sits at their desk: the HUD is drawn on that desk's monitor and the camera faces it.
task.spawn(function()
	local desks = workspace:WaitForChild("Office"):WaitForChild("Desks")
	local camera = workspace.CurrentCamera

	local exploring = false -- LOOK OUTSIDE (ExploreClient): at the window, past the monitor
	local decorating = false -- in the DESK window: a step back, so the whole desk is in view
	local function sitDown(glide: boolean?)
		local myDesk = desks:WaitForChild("Desk01") -- used if every desk is taken
		local sitAt = hud:GetAttribute("VisitUserId") or LOCAL_PLAYER.UserId -- OfficesClient sets it during a visit
		for _, desk in ipairs(desks:GetChildren()) do
			if desk:GetAttribute("OwnerUserId") == sitAt then
				myDesk = desk
			end
		end
		local screen = myDesk:WaitForChild("Screen") :: BasePart
		hud.Adornee = screen

		local view = camera.ViewportSize
		-- Small screens and TVs lean in closer so the text stays readable. A TV still keeps a safe edge around the monitor.
		local fill = if view.Y < 500 then 0.84 elseif GuiService:IsTenFootInterface() then 0.8 else 0.68
		if decorating then
			fill *= if view.Y < 500 then 0.92 else 0.8
		end
		local wide = if decorating then (if view.Y < 500 then 0.68 else 0.62) elseif view.Y < 500 then 0.8 elseif view.X > view.Y and view.X < view.Y * 1.5 then 0.84 else 0.92 -- phones and tablets keep room for the buttons and the pet beside the monitor
		local slope = math.tan(math.rad(60 / 2))
		local distance = math.max(screen.Size.Y / fill / 2 / slope, screen.Size.X / wide / 2 / (slope * view.X / view.Y))
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = if exploring then math.deg(math.atan(math.clamp(1.12 * view.Y / view.X, slope, 1))) * 2 else 60 -- wide enough for the sun
		-- Eyes slightly above the screen's middle, looking a little below it, so the desk is in view.
		local lowerBy = screen.Size.Y * (1 / fill - 1) * 0.2
		local eyes = if decorating then CFrame.lookAt(Vector3.new(0, 1, distance), Vector3.new(0, -0.45, 0)) else CFrame.lookAt(Vector3.new(0, 0.15, distance), Vector3.new(0, -lowerBy, 0))
		if exploring then
			eyes = CFrame.lookAt(Vector3.new(0, 4, -2.6), Vector3.new(0, 5.5, -40))
		end
		if glide == true and not GuiService.ReducedMotionEnabled then
			TweenService:Create(camera, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = screen.CFrame * eyes }):Play()
		else
			camera.CFrame = screen.CFrame * eyes
		end
	end

	sitDown()
	hud:GetAttributeChangedSignal("VisitUserId"):Connect(function()
		sitDown()
	end)
	hud:GetAttributeChangedSignal("WindowOpen"):Connect(function()
		local open = hud:GetAttribute("WindowOpen")
		if decorating ~= (open == "Desk") or exploring ~= (open == "Explore") then
			decorating, exploring = open == "Desk", open == "Explore"
			sitDown(true)
		end
	end)
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		sitDown()
	end)
	camera:GetPropertyChangedSignal("CameraType"):Connect(function()
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			sitDown()
		end
	end)
	for _, desk in ipairs(desks:GetChildren()) do
		desk:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
			sitDown()
		end)
	end
end)

local topBar = hud:WaitForChild("TopBar") :: Frame
local vibeCoinBadge = (hud:FindFirstChild("VibeCoinBadge") or topBar:WaitForChild("VibeCoinBadge")) :: Frame
local vibeCoinLabel = vibeCoinBadge:WaitForChild("VibeCoinLabel") :: TextLabel
local slotsLabel = topBar:WaitForChild("SlotsBadge"):WaitForChild("SlotsLabel") :: TextLabel

local rebirthPanel = hud:WaitForChild("RebirthPanel") :: Frame
local tokensBadge = rebirthPanel:WaitForChild("RebirthTokensBadge") :: Frame
local coinMultBadge = hud:WaitForChild("CoinMultBadge") :: Frame
local goalPanel = hud:WaitForChild("GoalPanel") :: Frame
local welcomeWindow = hud:WaitForChild("WelcomeBackWindow") :: Frame
local buildShown = hud:WaitForChild("BuildShown") :: BindableEvent -- starts the bug-squash game (BugSquash)

local dock = hud:WaitForChild("Dock")
local shopButton = dock:WaitForChild("ShopButton") :: TextButton
local deskButton = dock:WaitForChild("DeskButton") :: TextButton
local passesButton = dock:WaitForChild("PassesButton") :: TextButton

-- Every window in the HUD, by its name without "Window". Each has its own script that fills it in.
local windows: { [string]: Frame } = {}
for _, child in hud:GetChildren() do
	local name = child.Name:match("^(%a+)Window$")
	if name and child:IsA("Frame") then
		windows[name] = child
	end
end

local incomePanel = hud:WaitForChild("SideRight"):WaitForChild("IncomePanel") :: Frame
local incomeLabel = incomePanel:WaitForChild("RateLabel") :: TextLabel

local hudJuiceScript = hud:FindFirstChild("HudJuice")
local coinBurstEvent: BindableEvent? = if hudJuiceScript
	then (hudJuiceScript:WaitForChild("CoinBurst", REMOTE_WAIT_SECONDS) :: BindableEvent?)
	else nil

local openPickerButton = hud:WaitForChild("OpenPickerButton") :: TextButton
local autoNextBar = openPickerButton:FindFirstChild("AutoNextBar") :: Frame?
local autoNextFill = if autoNextBar then autoNextBar:FindFirstChild("Fill") :: Frame? else nil

local cardPickerFrame = hud:WaitForChild("CardPickerFrame") :: Frame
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
local toastHeaderGradient = toastHeader:FindFirstChildOfClass("UIGradient")
local positiveHeaderGradient = if toastHeaderGradient then toastHeaderGradient.Color else nil
local starsLabel = toastHeader:WaitForChild("StarsLabel") :: TextLabel
starsLabel.RichText = true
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
local lockedBumpSfx = if sfxFolder then sfxFolder:FindFirstChild("LockedBump") :: Sound? else nil
if not sfxFolder then
	warn("[TycoonClient] SoundService.SFX folder not found; continuing muted.")
end

type SfxProfile = {
	pitchMin: number,
	pitchMax: number,
	volMin: number,
	volMax: number,
	minDelta: number,
}

local SFX_PROFILES: { [string]: SfxProfile } = {
	ButtonClick = { pitchMin = 0.98, pitchMax = 1.18, volMin = 0.92, volMax = 1.04, minDelta = 0.05 },
	BuildComplete = { pitchMin = 1.00, pitchMax = 1.12, volMin = 0.94, volMax = 1.04, minDelta = 0.03 },
	CoinChaChing = { pitchMin = 1.00, pitchMax = 1.16, volMin = 0.94, volMax = 1.05, minDelta = 0.04 },
	UnlockSuccess = { pitchMin = 1.00, pitchMax = 1.10, volMin = 0.95, volMax = 1.04, minDelta = 0.02 },
	LockedBump = { pitchMin = 0.98, pitchMax = 1.12, volMin = 0.90, volMax = 1.02, minDelta = 0.04 },
}

local sfxRng = Random.new()
local lastSfxPitch: { [Sound]: number } = {}

local function playSfx(sound: Sound?)
	if not sound or not sound:IsA("Sound") then
		return
	end
	local profile = SFX_PROFILES[sound.Name]
	if not profile then
		sound:Play()
		return
	end

	-- Avoid repeating nearly the same pitch twice in a row on rapid taps.
	local prev = lastSfxPitch[sound]
	local pitch = sfxRng:NextNumber(profile.pitchMin, profile.pitchMax)
	if prev then
		for _ = 1, 5 do
			if math.abs(pitch - prev) >= profile.minDelta then
				break
			end
			pitch = sfxRng:NextNumber(profile.pitchMin, profile.pitchMax)
		end
	end
	lastSfxPitch[sound] = pitch

	-- Clone so overlapping taps don't cut off or bend pitches of sounds already playing.
	local instance = sound:Clone()
	instance.PlaybackSpeed = sound.PlaybackSpeed * pitch
	instance.Volume = sound.Volume * sfxRng:NextNumber(profile.volMin, profile.volMax)
	instance.Parent = sound.Parent
	instance:Play()

	local fallbackSeconds = if sound.TimeLength > 0 then (sound.TimeLength / pitch) + 1 else 5
	Debris:AddItem(instance, fallbackSeconds)
	instance.Ended:Once(function()
		instance:Destroy()
	end)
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
			prompt = entry.name,
		}
	end
end

if sharedCardsData then
	for _, entry in ipairs(sharedCardsData) do
		cardMetaById[entry.Id] = {
			id = entry.Id,
			name = entry.Name,
			rarity = entry.Tier,
			buildTimeSeconds = Tiers[entry.Tier].BuildSeconds,
			unlockCost = entry.UnlockCost,
			prompt = entry.Prompt,
		}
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
local offerChangedRemote = waitForChildOfClass(remotesFolder, "OfferChanged", "RemoteEvent", "OfferChanged") :: RemoteEvent?

-- Mirror of server state for display only; server remains authoritative for all currency and unlocks.
local playerData: PlayerData = {
	VibeCoin = 0,
	AppSlots = 1,
	UnlockedCards = {},
	Rebirths = 0,
	AppsShipped = {},
	AppDesigns = {},
	ShinyApps = {},
	RainbowApps = {},
	EquippedPet = "",
	RebirthTokens = 0,
	TokenPerks = { StartingCoin = 0, StartingSpeed = 0, ExtraSlot = 0 },
	Upgrades = { BuildSpeedLevel = 0, CoinMultLevel = 0, DeskTier = 1 },
	BoostBuilds = 0,
	BoostSeconds = 0,
	Passes = {},
	Premium = false,
	StarStack = 0,
	StarBuilds = 0,
	SlowBuilds = 0,
	LowPayBuilds = 0,
	Path = "",
	StreakClaimDay = math.huge, -- not ready until the save has loaded
}
local displayedVibeCoin = 0
local coinAnimToken = 0
local coinsLandAt = 0 -- os.clock() when the last flying coin lands
local fallbackSyncToken = 0

local activeBuilds: { [number]: BuildInfo } = {}
local cardButtons: { [string]: TextButton } = {}
local cardIcons: { [string]: string } = {} -- each card's own icon
local baseStrokeColors: { [TextButton]: Color3 } = {}
local baseLockedStyles: { [string]: FooterStyle } = {}
local inFlightByCard: { [string]: boolean } = {}
local offer: { string } = {} -- card ids the server dealt, in display order
local offerIdeas: { [string]: string } = {} -- by card: which of its prompts to show
local making: string? = nil -- the card in the maker
local goldenCard = "" -- the one in the offer that pays double
local dealtOffer: any = nil -- the offer the player has seen land
local dailyIds: { [string]: boolean } = {}
local reviewOpen = false
local reviewCount = 0
local openWindow: string? = nil -- "Shop" shows ShopWindow, and so on for every window
local claimOffline: () -> ()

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
local autoNextTween: Tween? = nil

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

local function getCardDisplayName(cardId: string, ideaId: string?): string
	local idea = Ideas.Get(ideaId)
	if idea then
		return idea.Name
	end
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

local function showOfferedCards()
	for cardId, button in pairs(cardButtons) do
		local index = table.find(offer, cardId)
		button.Visible = index ~= nil
		button.LayoutOrder = index or 0
		local meta = cardMetaById[cardId]
		local iconLabel = button:FindFirstChild("Glyph", true)
		if index and meta and iconLabel then
			local idea = Ideas.Get(offerIdeas[cardId]);
			(button :: any).CardTitle.Text = if idea then idea.Prompt else meta.prompt;
			(iconLabel :: TextLabel).Text = if idea then idea.Icon else cardIcons[cardId]
		end
	end
end

-- One thing on screen at a time: side modal window, review, prompts, or progress bar.
local function syncPanelVisibility()
	HudMoves.ShowWindow(windows :: any, openWindow)
	hud:SetAttribute("WindowOpen", openWindow or "") -- HudExtras shows the tabs

	local modalOpen = openWindow ~= nil
	local activeCount = countActiveBuilds()
	local showPicker = not modalOpen and not reviewOpen and #offer > 0 and activeCount < math.max(1, playerData.AppSlots)
	if making and not table.find(offer, making) then
		making = nil -- the prompts changed
	end
	Maker.Panel.Visible = showPicker and making ~= nil
	showPicker = showPicker and making == nil
	if showPicker and not cardPickerFrame.Visible then
		showOfferedCards()
	end
	cardPickerFrame.Visible = showPicker
	if showPicker and dealtOffer ~= offer then -- not again after closing a window
		dealtOffer = offer
		HudMoves.Deal(cardsGrid, cardButtons[goldenCard])
	end
	openPickerButton.Visible = not modalOpen and reviewOpen
	reviewToastFrame.Visible = not modalOpen and reviewOpen
	buildProgressFrame.Visible = not modalOpen and not reviewOpen and not showPicker and not Maker.Panel.Visible and activeCount > 0
end

local function streakReady(): boolean
	return Streak.IsReady(playerData :: any, workspace:GetServerTimeNow())
end

local function setOpenWindow(target: string?)
	local wasWelcome = openWindow == "WelcomeBack"
	openWindow = if openWindow == target then nil else target
	if wasWelcome then
		task.spawn(claimOffline) -- however it closes, the player gets their coins
		if not openWindow and streakReady() then
			openWindow = "Streak"
		end
	end
	syncPanelVisibility()
end

local function dismissReviewToast()
	reviewOpen = false
	if toastTween then
		toastTween:Cancel()
		toastTween = nil
	end
	if autoNextTween then
		autoNextTween:Cancel()
		autoNextTween = nil
	end
	reviewToastFrame.Visible = false
	reviewToastFrame.Position = toastRestPosition
	syncPanelVisibility()
end

local function showProgress(panel: Frame, title: string, have: number, need: number)
	local bar = panel:FindFirstChild("Bar") :: Frame
	local ratio = math.clamp(have / need, 0, 1);
	(panel:FindFirstChild("Title") :: TextLabel).Text = title;
	(bar:FindFirstChild("Amount") :: TextLabel).Text = formatShort(math.min(have, need)) .. " / " .. formatShort(need)
	TweenService:Create(bar:FindFirstChild("Fill") :: Frame, TweenInfo.new(0.4, Enum.EasingStyle.Quad), {
		Size = UDim2.fromScale(ratio, 1),
	}):Play()
end

-- The two goals the player is always working toward: the next rebirth and the cheapest locked app.
local function refreshGoals()
	local coins = displayedVibeCoin -- climbs as each coin lands
	local rebirthCost = Rebirths.Cost(playerData.Rebirths)
	showProgress(rebirthPanel, if coins >= rebirthCost then "REBIRTH READY!" else "REBIRTHS: " .. playerData.Rebirths, coins, rebirthCost)

	local nextCard: CardMeta? = nil
	for cardId, meta in pairs(cardMetaById) do
		if not isCardUnlocked(cardId) and (not nextCard or meta.unlockCost < nextCard.unlockCost) then
			nextCard = meta
		end
	end
	local welcomeGoals = welcomeWindow:FindFirstChild("GoalsRow", true) :: any
	showProgress(welcomeGoals.RebirthGoal, "REBIRTH PROGRESS", coins, rebirthCost)
	welcomeGoals.NextItemGoal.ItemLabel.Text = if nextCard then nextCard.name .. " • " .. formatShort(nextCard.unlockCost) else "All apps unlocked!"
	goalPanel.Visible = nextCard ~= nil
	if nextCard then
		local goalPrefix = if playerData.VibeCoin >= nextCard.unlockCost then "READY: " else "NEXT: "
		showProgress(goalPanel, goalPrefix .. nextCard.name, coins, nextCard.unlockCost)
	end
end

local function refreshCoinLabel()
	-- From 1 million on, the number needs the whole badge to stay readable on a phone.
	vibeCoinLabel.Text = (if displayedVibeCoin < 1_000_000 then "VibeCoin: " else "") .. formatNumber(displayedVibeCoin)
	refreshGoals()
end

local function refreshTopBar()
	local maxSlots = math.max(1, math.floor(tonumber(playerData.AppSlots) or 1))
	local freeSlots = math.max(0, maxSlots - countActiveBuilds())
	refreshCoinLabel()
	slotsLabel.Text = string.format("Slots: %d/%d", freeSlots, maxSlots)
	local perSecond = AppIncome.PerSecond(playerData)
	incomePanel.Visible = perSecond > 0
	incomeLabel.Text = "+" .. formatShort(perSecond) .. "/s"
	coinMultBadge.Visible = playerData.Rebirths > 0;
	(coinMultBadge:FindFirstChild("ValueLabel") :: TextLabel).Text = "x" .. Rebirths.CoinMult(playerData.Rebirths)
	tokensBadge.Visible = playerData.RebirthTokens > 0;
	(tokensBadge:FindFirstChild("TokensLabel") :: TextLabel).Text = playerData.RebirthTokens .. (if playerData.RebirthTokens == 1 then " Token" else " Tokens")
end

-- Cosmetic count-up synced to flying coins; final value is always exact server Data.VibeCoin.
local function playPayoutCoins(payout: number)
	if payout <= 0 then
		coinAnimToken += 1
		displayedVibeCoin = playerData.VibeCoin
		refreshCoinLabel()
		return
	end

	coinAnimToken += 1
	local myToken = coinAnimToken
	local targetCoin = playerData.VibeCoin
	local startCoin = math.min(displayedVibeCoin, targetCoin)
	if startCoin == targetCoin then
		startCoin = math.max(0, targetCoin - payout)
	end

	if GuiService.ReducedMotionEnabled then
		displayedVibeCoin = targetCoin
		refreshCoinLabel()
		playSfx(coinChaChingSfx)
		return
	end

	local coinCount = math.clamp(math.floor(5 + payout / 280), 5, 12)
	if coinBurstEvent then
		coinBurstEvent:Fire(coinCount, COIN_STAGGER_SECONDS, COIN_FLIGHT_SECONDS)
	end

	local sfxStep = math.max(2, math.ceil(coinCount / MAX_COIN_SFX_PLAYS))
	local sfxPlayed = 0
	coinsLandAt = os.clock() + COIN_FLIGHT_SECONDS + COIN_STAGGER_SECONDS * coinCount
	for i = 1, coinCount do
		local landDelay = COIN_FLIGHT_SECONDS + COIN_STAGGER_SECONDS * (i - 1)
		task.delay(landDelay, function()
			if myToken ~= coinAnimToken then
				return
			end
			if i == coinCount then
				displayedVibeCoin = playerData.VibeCoin
			else
				local ratio = i / coinCount
				displayedVibeCoin = startCoin + math.floor((targetCoin - startCoin) * ratio + 0.5)
			end
			refreshCoinLabel()

			if (i - 1) % sfxStep == 0 and sfxPlayed < MAX_COIN_SFX_PLAYS then
				sfxPlayed += 1
				playSfx(coinChaChingSfx)
			end
		end)
	end
end

function claimOffline()
	local ok, result = pcall(function()
		return (remotesFolder :: any).ClaimOffline:InvokeServer()
	end)
	if ok and result.Ok then
		fallbackSyncToken += 1 -- the flying coins count up now
		playPayoutCoins(result.Amount)
	else
		playSfx(lockedBumpSfx) -- the coins stay in the save and are offered again next time
	end
end

local function formatAway(seconds: number): string
	local minutes = math.floor(seconds / 60)
	if minutes < 60 then
		return minutes .. "m"
	end
	return if minutes % 60 == 0 then minutes // 60 .. "h" else string.format("%dh %dm", minutes // 60, minutes % 60)
end

local function showWelcomeBack(coins: number, seconds: number)
	local card = (welcomeWindow :: any).Body.OfflineCard
	local cap = if playerData.Premium or playerData.Passes.Offline then GameConfig.OfflineCapPremiumSeconds else GameConfig.OfflineCapSeconds
	card.DurationLabel.Text = string.format("Your apps worked for %s (up to %s each time)", formatAway(seconds), formatAway(cap))
	card.AmountLabel.Text = "+" .. formatNumber(coins) .. " VibeCoin"
	openWindow = "WelcomeBack"
	syncPanelVisibility()
	if GuiService.ReducedMotionEnabled then
		return
	end
	card.CoinIcon.Rotation = -10
	TweenService:Create(card.CoinIcon, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 10 }):Play()
	local shown = Instance.new("NumberValue")
	shown.Changed:Connect(function(value)
		card.AmountLabel.Text = "+" .. formatNumber(value) .. " VibeCoin"
	end)
	TweenService:Create(shown, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = coins }):Play()
end

local function formatPayout(amount: number): string
	if amount >= 10_000 and amount < 1_000_000 then
		return string.format("%gK", math.floor(amount / 100) / 10)
	end
	return formatShort(amount)
end

-- Boosted builds the player can still start. A running one is only used up when it's done.
local function boostsLeft(): number
	local left = playerData.BoostBuilds
	for _, build in pairs(activeBuilds) do
		if build.UsesBoostBuild then
			left -= 1
		end
	end
	return left
end

-- The real numbers for this player: pet, upgrades, rebirths and a streak boost included. A good bug-squash game adds more on top.
local function refreshBuildNumbers(button: TextButton, cardId: string)
	-- The Prompt of the Day is built with the player's best tier.
	local tierName = if dailyIds[cardId] then BuildStats.BestTier(playerData) else cardMetaById[cardId].rarity
	local tier = Tiers[tierName]
	local mult = BuildStats.CoinMult(playerData, playerData.EquippedPet)
		* (if playerData.BoostSeconds > 0 or boostsLeft() > 0 then GameConfig.BoostMult else 1)
		* (if cardId == goldenCard then GameConfig.GoldenMult else 1)
		* Startup.CoinMult(hud:GetAttribute("Teammates") or 0) -- set by StartupClient
		* (if Events.Gives(hud:GetAttribute("Rush"), "Viral") then Events.ViralMult else 1) -- set by EventsClient
		* (if hud:GetAttribute("ServerParty") then Events.ServerPartyMult else 1) -- the same
	local seconds = BuildStats.Seconds(playerData, tierName) * (if Events.Gives(hud:GetAttribute("Rush"), "Turbo") then Events.TurboMult else 1) / (if hud:GetAttribute("ServerParty") then Events.ServerPartyMult else 1)
	local swarmCost = 0
	if hud:GetAttribute("SwarmOn") then -- set by SwarmClient
		swarmCost = Swarm.Cost(playerData, tierName)
		seconds *= Swarm.TimeMult
	end
	local extra = Swarm.PaysBack(swarmCost)
	local text = formatPayout(math.floor(tier.MinPayout * mult) + extra) .. "–" .. formatPayout(math.floor(tier.MaxPayout * mult) + extra)
	if swarmCost > 0 then
		local color = if playerData.VibeCoin >= swarmCost then "#c3c9d8" else "#ff8a90"
		text ..= string.format('\n<font color="%s">Swarm: -%s</font>', color, formatPayout(swarmCost))
	elseif tier.ZeroChance > 0 then
		text ..= string.format('\n<font color="#c3c9d8">%d%% pay 0</font>', tier.ZeroChance * 100 + 0.5)
	end
	(button:FindFirstChild("PayoutLabel") :: TextLabel).Text = text;
	(button:FindFirstChild("BuildTimeLabel", true) :: TextLabel).Text = string.format("%gs", math.floor(seconds * 10 + 0.5) / 10)
end

local function refreshCardStates()
	local balance = tonumber(playerData.VibeCoin) or 0
	local boosts = boostsLeft();
	(cardPickerFrame :: any).Header.TitleLabel.Text = if playerData.BoostSeconds > 0
		then string.format("⚡ %dX COINS: %d MIN", GameConfig.BoostMult, math.ceil(playerData.BoostSeconds / 60))
		elseif boosts > 0
		then string.format("⚡ %dX COINS: %d LEFT", GameConfig.BoostMult, boosts)
		else "WHAT SHOULD WE MAKE?"
	for cardId, button in pairs(cardButtons) do
		refreshBuildNumbers(button, cardId)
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

		-- Tapping a free prompt just sends it, so only locked ones show a price strip. A golden one says so there.
		local golden = cardId == goldenCard
		footer.Visible = not unlocked or golden
		if unlocked and golden then
			applyFooterStyle(button, { bgColor = Color3.new(1, 1, 1), gradient = AFFORDABLE_GRADIENT, textColor = Color3.new(1, 1, 1) })
			actionLabel.Text = string.format("★ GOLDEN %dX", GameConfig.GoldenMult)
		end
		if not unlocked then
			local cost = getCardUnlockCost(cardId)
			local lockedStyle = baseLockedStyles[cardId]
			if balance >= cost then
				applyFooterStyle(button, {
					bgColor = Color3.new(1, 1, 1),
					gradient = AFFORDABLE_GRADIENT,
					textColor = Color3.fromRGB(255, 255, 255),
				})
				actionLabel.Text = "UNLOCK: " .. formatShort(cost)
			else
				if lockedStyle then
					applyFooterStyle(button, lockedStyle)
				end
				actionLabel.Text = "UNLOCK: " .. formatShort(cost)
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

-- The app comes together beside the bar while it builds: first its shape, then the picture, the features and the finishing touch.
local making1 = Instance.new("Frame") -- left of the bar: the logo
making1.BackgroundTransparency = 1
making1.AnchorPoint = Vector2.new(1, 0.5)
making1.Position = UDim2.new(0, -26, 0.5, 0)
making1.Size = UDim2.fromOffset(88, 88)
making1.Parent = buildProgressFrame
local making2 = making1:Clone() -- right of it: the features
making2.AnchorPoint = Vector2.new(0, 0.5)
making2.Position = UDim2.new(1, 24, 0.5, 0)
making2.Size = UDim2.fromOffset(50, 104)
making2.Parent = buildProgressFrame
local function showMaking(build: any, elapsed: number, total: number)
	making1:ClearAllChildren()
	making2:ClearAllChildren()
	if not build.Design then
		return
	end
	local idea = Ideas.Get(build.IdeaId)
	local steps: { GuiObject } = {}
	for _, piece in AppArt.Logo(making1, build.Design, if idea then idea.Icon else cardIcons[build.CardId], 3):GetChildren() do
		if piece:IsA("GuiObject") then
			table.insert(steps, piece)
		end
	end
	for i, id in build.Design.Features do
		local icon = Kit.Text(making2, AppDesign.Find(AppDesign.Features, id).Icon, 48)
		icon.Size = UDim2.new(1, 0, 0, 48)
		icon.Position = UDim2.fromOffset(0, (i - 1) * 54)
		table.insert(steps, math.min(2 + i, #steps + 1), icon)
	end
	for i, piece in steps do
		local wait = (i - 1) / #steps * total * 0.9 - elapsed
		if wait > 0 then
			piece.Visible = false
			task.delay(wait, function()
				piece.Visible = true
				if not GuiService.ReducedMotionEnabled then
					local pop = Instance.new("UIScale")
					pop.Scale = 0.2
					pop.Parent = piece
					TweenService:Create(pop, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				end
			end)
		end
	end
end

local function startBuildProgress(build: BuildInfo)
	stopProgressVisuals()
	activeDisplayBuildId = build.BuildId
	buildShown:Fire(build)

	local totalDuration = math.max(0.05, build.EndTime - build.StartTime)
	local now = workspace:GetServerTimeNow()
	local elapsed = math.clamp(now - build.StartTime, 0, totalDuration)
	local progress = elapsed / totalDuration
	local remaining = math.max(0, build.EndTime - now)
	showMaking(build, elapsed, totalDuration)

	activeAppLabel.Text = (if build.Boosted then "⚡ " else "") .. (if build.SwarmCost > 0 then "Swarming: " else "Building: ") .. getCardDisplayName(build.CardId, build.IdeaId)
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

-- The logo the player made hangs on the corner of the review.
local logoSpot = Instance.new("Frame")
logoSpot.BackgroundTransparency = 1
logoSpot.AnchorPoint = Vector2.new(0.5, 0.5)
logoSpot.Position = UDim2.fromScale(-0.055, 0.02)
logoSpot.Size = UDim2.fromOffset(112, 112)
logoSpot.Rotation = -8
logoSpot.ZIndex = 8
logoSpot.Parent = reviewToastFrame
local function showLogo(payload: any)
	logoSpot:ClearAllChildren()
	if payload.Design then
		local idea = Ideas.Get(payload.IdeaId)
		AppArt.Logo(logoSpot, payload.Design, if idea then idea.Icon else cardIcons[payload.CardId], 8)
	end
end

local function showReviewToast(payload: BuildCompletedPayload)
	local payout = tonumber(payload.Payout) or 0
	local review = payload.Review or {}
	local author = review.Author or "Happy User"
	local stars = math.clamp(math.floor((tonumber(review.Stars) or 5) + 0.5), 1, 5)
	local text = review.Text or "Thanks for shipping this app!"

	appNameLabel.Text = getCardDisplayName(payload.CardId, payload.IdeaId)
	showLogo(payload)
	authorLabel.Text = "- " .. author
	reviewTextLabel.Text = string.format('"%s"', text)

	if payout > 0 then
		if toastHeaderGradient and positiveHeaderGradient then
			toastHeaderGradient.Color = positiveHeaderGradient
		end
		payoutBadge.BackgroundColor3 = positivePayoutBg
		payoutLabel.TextColor3 = positivePayoutText
		if payoutBadgeGradient and positivePayoutGradient then
			payoutBadgeGradient.Color = positivePayoutGradient
		end
		payoutLabel.Text = "+" .. formatNumber(payout) .. " VibeCoin"
	else
		if toastHeaderGradient then
			toastHeaderGradient.Color = ZERO_PAYOUT_GRADIENT
		end
		payoutBadge.BackgroundColor3 = Color3.new(1, 1, 1)
		payoutLabel.TextColor3 = Color3.fromRGB(226, 234, 248)
		if payoutBadgeGradient then
			payoutBadgeGradient.Color = ZERO_PAYOUT_GRADIENT
		end
		payoutLabel.Text = "OOPS! 0 VC"
	end

	if toastTween then
		toastTween:Cancel()
		toastTween = nil
	end

	-- Slide slightly downward while HudJuice handles the bouncy pop-in scale.
	reviewToastFrame.Visible = openWindow == nil
	HudMoves.Stars(starsLabel, reviewToastFrame, stars)
	if reviewToastFrame.Visible and not GuiService.ReducedMotionEnabled then
		reviewToastFrame.Position = toastEnterPosition
		toastTween = TweenService:Create(
			reviewToastFrame,
			TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = toastRestPosition }
		)
		toastTween:Play()
	else
		reviewToastFrame.Position = toastRestPosition
	end

	reviewCount += 1
	local thisReview = reviewCount
	local reviewSeconds = if playerData.Passes.AutoNext then REVIEW_SECONDS_PASS elseif (playerData.BuildsDone or 0) <= NEW_BUILDS then REVIEW_SECONDS_NEW else REVIEW_SECONDS
	if autoNextFill then
		if autoNextTween then
			autoNextTween:Cancel()
			autoNextTween = nil
		end
		autoNextFill.Size = UDim2.fromScale(1, 1)
		autoNextTween = TweenService:Create(autoNextFill, TweenInfo.new(reviewSeconds, Enum.EasingStyle.Linear), {
			Size = UDim2.fromScale(0, 1),
		})
		autoNextTween:Play()
	end
	local function moveOn()
		if not reviewOpen or reviewCount ~= thisReview then
			return
		end
		if openWindow == "Reply" or openWindow == "Fix" then
			task.delay(1, moveOn) -- still answering it
		else
			dismissReviewToast()
		end
	end
	task.delay(reviewSeconds, moveOn)
end

local function applyServerData(rawData: any, snapCoins: boolean?)
	if typeof(rawData) ~= "table" then
		return
	end
	local prevCoins = playerData.VibeCoin
	local nextCoins = tonumber(rawData.VibeCoin) or 0
	playerData = {
		VibeCoin = nextCoins,
		AppSlots = (tonumber(rawData.AppSlots) or 1) + (if rawData.Passes.Slot then 1 else 0),
		UnlockedCards = if typeof(rawData.UnlockedCards) == "table" then rawData.UnlockedCards else {},
		Rebirths = tonumber(rawData.Rebirths) or 0,
		AppDesigns = rawData.AppDesigns or {},
		BuildsDone = tonumber(rawData.BuildsDone) or 0,
		AppsShipped = if typeof(rawData.AppsShipped) == "table" then rawData.AppsShipped else {},
		EquippedPet = tostring(rawData.EquippedPet),
		RebirthTokens = tonumber(rawData.RebirthTokens) or 0,
		TokenPerks = rawData.TokenPerks,
		Upgrades = rawData.Upgrades,
		BoostBuilds = rawData.BoostBuilds,
		BoostSeconds = rawData.BoostSeconds,
		Passes = rawData.Passes,
		Premium = rawData.Premium,
		ShinyApps = rawData.ShinyApps,
		RainbowApps = rawData.RainbowApps,
		StarStack = rawData.StarStack,
		StarBuilds = rawData.StarBuilds,
		SlowBuilds = rawData.SlowBuilds,
		LowPayBuilds = rawData.LowPayBuilds,
		Path = rawData.Path,
		StreakClaimDay = rawData.StreakClaimDay,
	}

	-- DataChanged arrives right before BuildCompleted on payouts; wait briefly so coins can count up.
	if snapCoins or nextCoins <= prevCoins then
		fallbackSyncToken += 1
		coinAnimToken += 1
		displayedVibeCoin = nextCoins
	else
		fallbackSyncToken += 1
		local myFallback = fallbackSyncToken
		task.delay(DATA_SYNC_FALLBACK_SECONDS, function()
			-- While coins are flying, the last one to land shows the exact total.
			if os.clock() > coinsLandAt and fallbackSyncToken == myFallback and displayedVibeCoin ~= playerData.VibeCoin then
				coinAnimToken += 1
				displayedVibeCoin = playerData.VibeCoin
				refreshCoinLabel()
			end
		end)
	end

	refreshTopBar()
	refreshCardStates()
	syncPanelVisibility()
end

local requestBuild: (cardId: string, button: TextButton, design: any?) -> ()

-- Designing comes before building. The prompts wait behind it.
local function openMaker(cardId: string, button: TextButton)
	local ideaId = offerIdeas[cardId]
	local idea = Ideas.Get(ideaId)
	making = cardId
	Maker.Open({
		Key = ideaId or cardId,
		Icon = if idea then idea.Icon else cardIcons[cardId],
		Name = getCardDisplayName(cardId, ideaId),
		Prompt = if idea then idea.Prompt else cardMetaById[cardId].prompt,
		Saved = playerData.AppDesigns[cardId],
	}, function(design)
		requestBuild(cardId, button, design)
	end, function()
		making = nil
		syncPanelVisibility()
	end)
	syncPanelVisibility()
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
			Kit.Win(string.format("🔓 %s IS YOURS! Tap it to build it.", getCardDisplayName(cardId):upper()), button)
			flashCardStroke(button, FLASH_OK_COLOR)
		elseif result.Reason == "NotEnoughVibeCoin" then
			Kit.Refuse(result.Reason, getCardUnlockCost(cardId))
			flashCardStroke(button, FLASH_WARN_COLOR)
		elseif result.Reason ~= "AlreadyUnlocked" then
			warn("[TycoonClient] UnlockCard rejected:", result.Reason)
		end
		return
	end

	if (playerData.BuildsDone or 0) == 0 then
		requestBuild(cardId, button) -- the very first app is one tap away
	else
		openMaker(cardId, button)
	end
end

function requestBuild(cardId: string, button: TextButton, design: any?)
	if not requestBuildRemote or inFlightByCard[cardId] then
		return
	end
	inFlightByCard[cardId] = true
	local wasGolden = cardId == goldenCard
	local ok, result = pcall(function()
		return requestBuildRemote:InvokeServer(cardId, hud:GetAttribute("SwarmOn") == true, design)
	end)
	inFlightByCard[cardId] = nil

	if not ok or typeof(result) ~= "table" then
		warn("[TycoonClient] RequestBuild call failed:", result)
		return
	end
	making = nil
	if result.Ok and typeof(result.Build) == "table" then
		local build = result.Build :: BuildInfo
		HudMoves.Pick(button, wasGolden)
		activeBuilds[build.BuildId] = build
		refreshTopBar()
		refreshCardStates() -- one boost fewer to show
		showOfferedCards()
		startBuildProgress(build)
	elseif result.Reason == "NoFreeSlot" or result.Reason == "NotEnoughVibeCoin" or result.Reason == "CardLocked" or result.Reason == "NotOffered" then
		Kit.Refuse(result.Reason)
		flashCardStroke(button, FLASH_WARN_COLOR)
		syncPanelVisibility()
	else
		warn("[TycoonClient] RequestBuild rejected:", result.Reason)
		syncPanelVisibility()
	end
end

-- The Prompts of the Day look like Legendary cards, with their own tag.
local buttonCards = table.clone(sharedCardsData or {})
for _, daily in Daily.Prompts do
	dailyIds[daily.Id] = true
	cardMetaById[daily.Id] = { id = daily.Id, name = daily.Name, rarity = "Common", buildTimeSeconds = 0, unlockCost = 0, prompt = daily.Prompt }
	table.insert(buttonCards, { Id = daily.Id, Tier = "Legendary", Icon = daily.Icon, UnlockCost = 0, Tag = "DAILY" })
end

-- Cards without a hand-made button in Studio get one here, copied from the Rare card and painted in their tier's colors.
for _, card in buttonCards do
	if not cardsGrid:FindFirstChild(card.Id) then
		local button = cardsGrid:WaitForChild("Starter05"):Clone()
		button.Name = card.Id
		button:SetAttribute("CardId", card.Id)
		button:SetAttribute("Rarity", card.Tier)
		button:SetAttribute("UnlockCost", card.UnlockCost)
		local cardColor, tagColor = UITheme.Tier(card.Tier)
		button.UIGradient.Color = cardColor
		local tag = button.TopRow.RarityTag
		tag.UIGradient.Color = tagColor
		tag.RarityLabel.Text = card.Tag or card.Tier:upper()
		if #tag.RarityLabel.Text > 9 then -- long names need a wider tag to stay readable
			tag.Size = UDim2.fromScale(0.285, tag.Size.Y.Scale)
		end
		button.AppIcon.UIGradient.Color = tagColor
		button.AppIcon.Glyph.Text = card.Icon
		button.Visible = false
		button.Parent = cardsGrid
	end
end

for _, child in ipairs(cardsGrid:GetChildren()) do
	if child:IsA("TextButton") then
		local attrCardId = child:GetAttribute("CardId")
		local cardId = if typeof(attrCardId) == "string" then attrCardId else child.Name
		cardButtons[cardId] = child
		local iconLabel = child:FindFirstChild("Glyph", true) :: TextLabel?
		cardIcons[cardId] = if iconLabel then iconLabel.Text else ""

		local stroke = child:FindFirstChildOfClass("UIStroke")
		if stroke then
			baseStrokeColors[child] = stroke.Color
		end

		local unlockAttr = child:GetAttribute("UnlockCost")
		local style = captureFooterStyle(child)
		if style and typeof(unlockAttr) == "number" and unlockAttr > 0 then
			baseLockedStyles[cardId] = style
		end

		local titleLabel = child:FindFirstChild("CardTitle")
		if titleLabel and titleLabel:IsA("TextLabel") then
			local meta = cardMetaById[cardId]
			titleLabel.Text = if meta then meta.prompt else cardId
		end

		child.Activated:Connect(function()
			handleCardTap(cardId, child)
		end)
	end
end

hud:GetAttributeChangedSignal("SwarmOn"):Connect(refreshCardStates)
hud:GetAttributeChangedSignal("Teammates"):Connect(refreshCardStates)
hud:GetAttributeChangedSignal("Rush"):Connect(refreshCardStates)
hud:GetAttributeChangedSignal("ServerParty"):Connect(refreshCardStates)

openPickerButton.Activated:Connect(function()
	playSfx(buttonClickSfx)
	dismissReviewToast()
end)

deskButton.Activated:Connect(function()
	playSfx(buttonClickSfx)
	setOpenWindow("Desk")
end)

shopButton.Activated:Connect(function()
	playSfx(buttonClickSfx)
	setOpenWindow("Shop")
end)

passesButton.Activated:Connect(function()
	playSfx(buttonClickSfx)
	setOpenWindow("Passes")
end);

(hud:WaitForChild("SideLeft"):WaitForChild("PetsButton") :: TextButton).Activated:Connect(function()
	playSfx(buttonClickSfx)
	setOpenWindow("Pets")
end);

(rebirthPanel:WaitForChild("OpenButton") :: TextButton).Activated:Connect(function()
	playSfx(buttonClickSfx)
	setOpenWindow("Rebirth")
end);

(hud:WaitForChild("SideLeft"):WaitForChild("UpgradesButton") :: TextButton).Activated:Connect(function()
	playSfx(buttonClickSfx)
	setOpenWindow("Upgrades")
end)

local streakOpenButton = hud:WaitForChild("SideLeft"):WaitForChild("StreakPanel"):WaitForChild("OpenButton") :: TextButton
streakOpenButton.Activated:Connect(function()
	playSfx(buttonClickSfx)
	setOpenWindow("Streak")
end)

-- StreakClient fires this when a daily reward pays coins.
local payCoins = hud:WaitForChild("PayCoins") :: BindableEvent
payCoins.Event:Connect(function(amount: number)
	fallbackSyncToken += 1 -- the flying coins count up now
	playPayoutCoins(amount)
end)

local claimButton = welcomeWindow:WaitForChild("Body"):WaitForChild("ClaimButton") :: TextButton
claimButton.Activated:Connect(function()
	setOpenWindow(nil)
end)

for _, win in windows do
	(win:WaitForChild("Header"):WaitForChild("CloseButton") :: GuiButton).Activated:Connect(function()
		Kit.Play("Whiff", 0.8)
		setOpenWindow(nil)
	end)
end

-- Other scripts fire this to switch windows; "" closes the open one, and also the review. "Back" is just like its close button.
(hud:WaitForChild("OpenWindow") :: BindableEvent).Event:Connect(function(name: string)
	if name == "Back" or (name == "" and openWindow) then
		Kit.Play("Whiff", 0.8)
	else
		playSfx(buttonClickSfx)
	end
	if name == "Back" then
		setOpenWindow(nil)
		return
	end
	if reviewOpen and name == "" then
		dismissReviewToast() -- the review was answered
	end
	if name ~= openWindow then
		setOpenWindow(if name == "" then nil else name)
	end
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
		applyServerData(newData, false)
	end)
end

if offerChangedRemote then
	offerChangedRemote.OnClientEvent:Connect(function(newOffer: any, newGolden: string, newIdeas: { [string]: string })
		if typeof(newOffer) ~= "table" then
			return
		end
		offer = newOffer
		goldenCard = newGolden
		offerIdeas = newIdeas
		refreshCardStates()
		-- A tapped card is still waiting on the server, so don't swap the cards under the player's finger.
		if next(inFlightByCard) == nil then
			showOfferedCards()
			syncPanelVisibility()
		end
	end)
end

if buildCompletedRemote then
	buildCompletedRemote.OnClientEvent:Connect(function(result: any)
		if typeof(result) ~= "table" then
			return
		end
		fallbackSyncToken += 1 -- BuildCompleted owns the coin count-up now.
		local payload = result :: BuildCompletedPayload
		if payload.BuildId ~= nil then
			activeBuilds[payload.BuildId] = nil
		end
		reviewOpen = true
		refreshTopBar()
		refreshCardStates()

		if payload.BuildId == activeDisplayBuildId or activeDisplayBuildId == nil then
			showNextActiveBuildOrHide()
		end

		showReviewToast(payload)
		if (tonumber(payload.Payout) or 0) > 0 then
			playSfx(buildCompleteSfx)
		else
			HudMoves.Flop(reviewToastFrame)
		end
		playPayoutCoins(tonumber(payload.Payout) or 0)
	end)
end

if getStateRemote then
	task.spawn(function()
		while true do -- the server answers once the player's save has loaded
			local ok, state = pcall(function()
				return getStateRemote:InvokeServer()
			end)
			if ok and typeof(state) == "table" then
				if typeof(state.Offer) == "table" then
					offer = state.Offer
					goldenCard = state.Golden
					offerIdeas = state.Ideas
					showOfferedCards()
				end
				if state.Data then
					applyServerData(state.Data, true)
					if state.Data.OfflineCoins > 0 and openWindow == nil then
						showWelcomeBack(state.Data.OfflineCoins, state.Data.OfflineSeconds)
					elseif openWindow == nil and streakReady() and next(playerData.AppsShipped) ~= nil then
						setOpenWindow("Streak") -- not for a brand new player: they build something first
					end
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
	end)
end
