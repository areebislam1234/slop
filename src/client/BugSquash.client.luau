--!strict
-- Cycles through 10 interactive coding minigames per prompt (shuffle-bag, zero back-to-back repeats).
-- Show only: every tap routes into server-authoritative build.Bugs via BuildTap.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BugGame = require(Shared:WaitForChild("BugGame"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Kit = require(Shared:WaitForChild("UIKit"))
local Tiers = require(Shared:WaitForChild("Tiers"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local MiniGameModes = require(script.Parent:WaitForChild("MiniGameModes"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local buildTap = Remotes:WaitForChild("BuildTap") :: RemoteEvent

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: SurfaceGui
local progressFrame = hud:WaitForChild("BuildProgressFrame") :: Frame
local panel = hud:WaitForChild("BugPanel") :: TextButton
local titleLabel = panel:WaitForChild("Title") :: TextLabel
local hitLabel = panel:WaitForChild("Hit") :: TextLabel
local bonusLabel = panel:WaitForChild("Bonus") :: TextLabel
local meterFill = panel:WaitForChild("Meter"):WaitForChild("Fill") :: Frame
local laneHost = panel:WaitForChild("Lanes") :: Frame
local laneTemplate = laneHost:WaitForChild("Lane") :: TextButton
local ringTemplate = laneTemplate:WaitForChild("Ring") :: Frame
local bugTemplate = laneTemplate:WaitForChild("Bug") :: TextLabel
local panelEdge = panel:WaitForChild("Edge"):WaitForChild("UIGradient") :: UIGradient
local panelGlow = panel:WaitForChild("UIShadow") :: any
local bonusSticker = hud:WaitForChild("ReviewToastFrame"):WaitForChild("BugBonus") :: Frame
local bonusStickerLabel = bonusSticker:WaitForChild("Label") :: TextLabel
local sfx = SoundService:WaitForChild("SFX")
local squashSound = sfx:WaitForChild("BugSquash") :: Sound
local bumpSound = sfx:WaitForChild("LockedBump") :: Sound

-- Dedicated stage overlay matching Lanes bounds for the 9 extra minigame modes.
local stage = panel:FindFirstChild("MiniGameStage") :: Frame?
if not stage then
	local s = Instance.new("Frame")
	s.Name = "MiniGameStage"
	s.BackgroundTransparency = 1
	s.ClipsDescendants = true
	s.AnchorPoint = laneHost.AnchorPoint
	s.Position = laneHost.Position
	s.Size = laneHost.Size
	s.ZIndex = 3
	s.Visible = false
	s.Parent = panel
	stage = s
end

local RING_X = ringTemplate.Position.X.Scale
local RING_COLOR = (ringTemplate:WaitForChild("UIStroke") :: UIStroke).Color
local RING_FILL, RING_CLEAR = ringTemplate.BackgroundColor3, ringTemplate.BackgroundTransparency
local HOPS = 4
local GHOST_FAINT = 0.72 -- how see-through a ghost gets on its way; never fully gone
local LONE_LANE_HEIGHT = 0.8
local HIT_TEXT = { Perfect = "PERFECT!", Good = "GOOD!", Miss = "OOPS!", Friend = "HEY, A FRIEND!" }
local HIT_COLOR = { Perfect = UITheme.Gold, Good = UITheme.Good, Miss = UITheme.Muted, Friend = UITheme.Bad }
local LANE_KEYS: { [Enum.KeyCode]: number } = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.KeypadOne] = 1,
	[Enum.KeyCode.KeypadTwo] = 2,
	[Enum.KeyCode.KeypadThree] = 3,
	[Enum.KeyCode.A] = 1,
	[Enum.KeyCode.S] = 2,
	[Enum.KeyCode.D] = 3,
}

type Build = { BuildId: number, CardId: string, Tier: string, StartTime: number, EndTime: number, Expert: boolean, Bugs: { BugGame.Bug } }
type Lane = { Frame: TextButton, Ring: Frame, Stroke: UIStroke, Scale: UIScale }
local build: Build? = nil
local score: BugGame.Game? = nil
local scores: { [number]: BugGame.Game } = {}
local modesByBuild: { [number]: MiniGameModes.ModeSpec } = {}
local activeMode: MiniGameModes.ModeSpec? = nil
local activeHandle: MiniGameModes.ModeHandle? = nil
local lanes: { Lane } = {}
local bugs: { [number]: TextLabel } = {}

-- Shuffle-bag so players experience all 10 games evenly without immediate repeats.
local bagRng = Random.new()
local bag: { MiniGameModes.ModeSpec } = {}
local lastModeId = ""
local function pickNextMode(): MiniGameModes.ModeSpec
	if #bag == 0 then
		for _, spec in MiniGameModes.List do
			table.insert(bag, spec)
		end
		for i = #bag, 2, -1 do
			local j = bagRng:NextInteger(1, i)
			bag[i], bag[j] = bag[j], bag[i]
		end
		if bag[#bag].Id == lastModeId and #bag > 1 then
			bag[1], bag[#bag] = bag[#bag], bag[1]
		end
	end
	local picked = table.remove(bag) :: MiniGameModes.ModeSpec
	lastModeId = picked.Id
	return picked
end

local function clear()
	for _, lane in lanes do
		lane.Frame:Destroy()
	end
	lanes, bugs = {}, {}
	if activeHandle then
		activeHandle.Destroy()
		activeHandle = nil
	end
	laneHost.Visible = false
	if stage then
		stage.Visible = false
	end
	build, score, activeMode = nil, nil, nil
	panel.Visible = false
end

local function showScore(game: BugGame.Game)
	local share = BugGame.Score(game)
	local most = GameConfig.SkillBonusMax * (if build and build.Expert then BugGame.ExpertBonusMult else 1)
	bonusLabel.Text = string.format("+%d%%", math.floor(share * most * 100 + 0.5))
	TweenService:Create(meterFill, TweenInfo.new(0.15), { Size = UDim2.fromScale(share, 1) }):Play()
end

local function lookOf(bug: BugGame.Bug, level: BugGame.Level, index: number): string
	if bug.Friend then
		return "🤖"
	elseif level.Racers and bug.Crawl < level.Crawl * 0.85 then
		return "🐝"
	elseif level.Ghosts then
		return "👻"
	elseif level.Hops then
		return "🦗"
	end
	return if index % 2 == 0 then "🐛" else "🐞"
end

local function resolveTargetLane(requestedLane: number): number
	local current, game, mode = build, score, activeMode
	if not current or not game or not mode or not mode.SingleTap then
		return requestedLane
	end
	-- Single-tap modes aim at the earliest active bug so multi-lane tiers stay fair.
	local at = workspace:GetServerTimeNow() - current.StartTime
	local w = game.Level.Window
	for i, b in current.Bugs do
		if not game.Done[i] and b.At >= at - w then
			return b.Lane
		end
	end
	return requestedLane
end

local function tap(requestedLane: number)
	local current, game, mode = build, score, activeMode
	if not current or not game or not mode or not panel.Visible then
		return
	end
	local laneNumber = resolveTargetLane(requestedLane)
	local now = workspace:GetServerTimeNow()
	local hit, index = BugGame.Tap(game, now - current.StartTime, laneNumber)
	if not hit then
		return
	end
	buildTap:FireServer(current.BuildId, now, laneNumber)
	Kit.Rumble(if hit == "Miss" or hit == "Friend" then Enum.HapticEffectType.UINotification else Enum.HapticEffectType.UIClick)

	hitLabel.Text = HIT_TEXT[hit] .. (if game.Combo >= 3 then " x" .. game.Combo else "")
	hitLabel.TextColor3 = HIT_COLOR[hit]
	if mode.Id == "bug_squash" then
		local lane = lanes[laneNumber]
		if lane then
			lane.Stroke.Color = HIT_COLOR[hit]
			TweenService:Create(lane.Stroke, TweenInfo.new(0.35), { Color = RING_COLOR }):Play()
			if not GuiService.ReducedMotionEnabled then
				lane.Scale.Scale = if hit == "Perfect" or hit == "Good" then 1.25 else 0.88
				TweenService:Create(lane.Scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
		end
		local bug = if index then bugs[index] else nil
		if index and bug then
			bugs[index] = nil
			bug.Text = if hit == "Friend" then "💔" else "💥"
			bug.TextTransparency = 0
			TweenService:Create(bug, TweenInfo.new(0.25), { TextTransparency = 1, Size = UDim2.fromScale(1.1, 1.1) }):Play()
			Debris:AddItem(bug, 0.3)
		end
	elseif activeHandle then
		activeHandle.OnHit(hit, index, laneNumber)
	end
	showScore(game)

	if hit == "Friend" then
		local bump = bumpSound:Clone()
		bump.Parent = sfx
		bump:Play()
		Debris:AddItem(bump, 2)
	elseif index then
		local pop = squashSound:Clone()
		pop.PlaybackSpeed = squashSound.PlaybackSpeed * (1 + math.min(game.Combo, 12) * 0.05)
		pop.Parent = sfx
		pop:Play()
		Debris:AddItem(pop, 2)
	end
end

(hud:WaitForChild("BuildShown") :: BindableEvent).Event:Connect(function(newBuild: Build)
	if build and build.BuildId == newBuild.BuildId then
		return
	end
	clear()
	local newScore = scores[newBuild.BuildId] or BugGame.New(Tiers[newBuild.Tier].Order, newBuild.Bugs, newBuild.Expert)
	scores[newBuild.BuildId] = newScore
	local mode = modesByBuild[newBuild.BuildId] or pickNextMode()
	modesByBuild[newBuild.BuildId] = mode
	build, score, activeMode = newBuild, newScore, mode
	local level = newScore.Level

	local _, tierColor = UITheme.Tier(newBuild.Tier)
	panelEdge.Color = tierColor
	panelGlow.Color = tierColor.Keypoints[1].Value

	if mode.Id == "bug_squash" then
		laneHost.Visible = true
		if stage then stage.Visible = false end
		for i = 1, level.Lanes do
			local frame = laneTemplate:Clone()
			frame.Size = if level.Lanes == 1 then UDim2.fromScale(1, LONE_LANE_HEIGHT) else UDim2.new(1, 0, 1 / level.Lanes, -8)
			frame.LayoutOrder = i
			frame.Visible = true
			local ring = frame:FindFirstChild("Ring") :: Frame
			local key = ring:FindFirstChild("Key") :: TextLabel
			key.Text = tostring(i)
			key.Visible = level.Lanes > 1 and UserInputService.KeyboardEnabled and not Kit.OnController()
			if Kit.OnController() then
				local icon = Kit.ButtonIcon(ring, MiniGameModes.LaneButtons[level.Lanes][i], 0)
				icon.Position, icon.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.8, 0.8)
				icon.ZIndex = 1 -- under the bugs
			end
			frame.MouseButton1Down:Connect(function()
				tap(i)
			end)
			frame.Parent = laneHost
			lanes[i] = {
				Frame = frame,
				Ring = ring,
				Stroke = ring:FindFirstChildOfClass("UIStroke") :: UIStroke,
				Scale = ring:FindFirstChildOfClass("UIScale") :: UIScale,
			}
		end
		titleLabel.Text = level.Name
		hitLabel.Text = level.Hint
	else
		laneHost.Visible = false
		if stage then
			stage.Visible = true
			activeHandle = MiniGameModes.Build(mode, stage, newBuild.Tier, level, tap)
		end
		titleLabel.Text = mode.Title
		hitLabel.Text = mode.Hint
	end
	if newBuild.Expert then
		titleLabel.Text = "🎯 EXPERT: " .. titleLabel.Text
	end
	hitLabel.TextColor3 = UITheme.Text
	showScore(newScore)
end)

panel.MouseButton1Down:Connect(function()
	local mode = activeMode
	if not mode then
		return
	end
	if mode.SingleTap or #lanes == 1 then
		tap(1)
	end
end)
-- Roblox marks Space (jump) and A as "handled" even though nothing uses them here, so only typing and a chosen button count.
UserInputService.InputBegan:Connect(function(input)
	if not activeMode or not score or not panel.Visible or UserInputService:GetFocusedTextBox() or GuiService.MenuIsOpen then
		return
	end
	if GuiService.SelectedObject == nil then
		local lane = table.find(MiniGameModes.LaneButtons[score.Level.Lanes], input.KeyCode)
		if lane or (activeMode.SingleTap and input.KeyCode == Enum.KeyCode.ButtonA) then
			tap(lane or 1)
			return
		end
	end
	if input.KeyCode == Enum.KeyCode.Space and (activeMode.SingleTap or #lanes == 1) then
		tap(1)
	elseif LANE_KEYS[input.KeyCode] then
		tap(LANE_KEYS[input.KeyCode])
	end
end)

local function place(untilRing: number, hops: boolean): (number, number)
	if not hops then
		return untilRing, 0
	end
	local left = untilRing * HOPS
	local hop = math.ceil(left)
	local jump = math.clamp((hop - left - 0.4) / 0.6, 0, 1)
	return (hop - jump) / HOPS, math.sin(jump * math.pi) * 0.22
end

RunService.RenderStepped:Connect(function()
	local current, game, mode = build, score, activeMode
	panel.Visible = current ~= nil and progressFrame.Visible
	if not current or not game or not mode or not panel.Visible then
		return
	end
	local calm = GuiService.ReducedMotionEnabled
	local at = workspace:GetServerTimeNow() - current.StartTime
	BugGame.Pass(game, at)

	if mode.Id ~= "bug_squash" then
		if activeHandle then
			activeHandle.Update(at, game, current, calm)
		end
		return
	end

	local level = game.Level
	local ready: { [number]: boolean } = {} -- lanes where hitting now counts
	for i, bug in current.Bugs do
		if not game.Done[i] and not bug.Friend and math.abs(bug.At - at) <= level.Window then
			ready[bug.Lane] = true
		end
		local untilRing = (bug.At - at) / bug.Crawl
		local gui = bugs[i]
		if game.Done[i] or untilRing > 1 or untilRing < -0.35 then
			if gui then
				gui:Destroy()
				bugs[i] = nil
			end
			continue
		end
		if not gui then
			gui = bugTemplate:Clone()
			gui.Text = lookOf(bug, level, i)
			gui.Visible = true
			gui.Parent = lanes[bug.Lane].Frame
			bugs[i] = gui
		end
		local x, lift = place(untilRing, level.Hops)
		gui.Position = UDim2.fromScale(RING_X + x * (1.08 - RING_X), 0.5 - (if calm then 0 else lift))
		gui.Rotation = if calm or level.Hops then 0 else math.sin(at * 14 + i) * 10
		if level.Ghosts then
			-- Fades on the way, then pops back just before the ring.
			local back = math.clamp((0.24 - untilRing) / 0.1, 0, 1)
			gui.TextTransparency = math.clamp((0.75 - untilRing) / 0.2, 0, 1) * GHOST_FAINT * (1 - back)
		end
	end
	for i, lane in lanes do
		lane.Ring.BackgroundColor3 = if ready[i] then UITheme.Gold else RING_FILL
		lane.Ring.BackgroundTransparency = if ready[i] then 0.45 else RING_CLEAR
	end
end);

(Remotes:WaitForChild("BuildCompleted") :: RemoteEvent).OnClientEvent:Connect(function(result: any)
	scores[result.BuildId] = nil
	modesByBuild[result.BuildId] = nil
	if build and build.BuildId == result.BuildId then
		clear()
	end
	local percent = math.floor(result.SkillBonus * 100 + 0.5)
	bonusSticker.Visible = percent > 0 and result.Payout > 0
	bonusStickerLabel.Text = string.format("%s BONUS +%d%%", if result.Expert then "EXPERT" else "BUG", percent)
end)
