--!strict
-- The bug-squash mini-game screen. Every tier plays differently; the rules are in Shared.BugGame.
-- Show only: hits appear right away, but the server keeps the real score.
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
local Tiers = require(Shared:WaitForChild("Tiers"))
local UITheme = require(Shared:WaitForChild("UITheme"))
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

local RING_X = ringTemplate.Position.X.Scale
local RING_COLOR = (ringTemplate:WaitForChild("UIStroke") :: UIStroke).Color
local HOPS = 4 -- jumps from the edge to the ring
local LONE_LANE_HEIGHT = 0.8 -- one lane doesn't need the whole panel
local HIT_TEXT = { Perfect = "PERFECT!", Good = "GOOD!", Miss = "OOPS!", Friend = "HEY, A FRIEND!" }
local HIT_COLOR = { Perfect = UITheme.Gold, Good = UITheme.Good, Miss = UITheme.Muted, Friend = UITheme.Bad }
local LANE_KEYS: { [Enum.KeyCode]: number } = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.KeypadOne] = 1,
	[Enum.KeyCode.KeypadTwo] = 2,
	[Enum.KeyCode.KeypadThree] = 3,
}

type Build = { BuildId: number, CardId: string, Tier: string, StartTime: number, EndTime: number, Bugs: { BugGame.Bug } }
type Lane = { Frame: TextButton, Stroke: UIStroke, Scale: UIScale }
local build: Build? = nil
local score: BugGame.Game? = nil
local scores: { [number]: BugGame.Game } = {} -- by BuildId, so a build keeps its score while another one is on screen
local lanes: { Lane } = {}
local bugs: { [number]: TextLabel } = {} -- only the ones on screen

local function clear()
	for _, lane in lanes do
		lane.Frame:Destroy() -- its bugs go with it
	end
	lanes, bugs = {}, {}
	build, score = nil, nil
	panel.Visible = false
end

local function showScore(game: BugGame.Game)
	local share = BugGame.Score(game)
	bonusLabel.Text = string.format("+%d%%", math.floor(share * GameConfig.SkillBonusMax * 100 + 0.5))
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

local function tap(laneNumber: number)
	local current, game = build, score
	local lane = lanes[laneNumber]
	if not current or not game or not lane or not panel.Visible then
		return
	end
	local now = workspace:GetServerTimeNow()
	local hit, index = BugGame.Tap(game, now - current.StartTime, laneNumber)
	if not hit then
		return
	end
	buildTap:FireServer(current.BuildId, now, laneNumber)

	hitLabel.Text = HIT_TEXT[hit] .. (if game.Combo >= 3 then " x" .. game.Combo else "")
	hitLabel.TextColor3 = HIT_COLOR[hit]
	lane.Stroke.Color = HIT_COLOR[hit]
	TweenService:Create(lane.Stroke, TweenInfo.new(0.35), { Color = RING_COLOR }):Play()
	if not GuiService.ReducedMotionEnabled then
		lane.Scale.Scale = if hit == "Perfect" or hit == "Good" then 1.25 else 0.88
		TweenService:Create(lane.Scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	showScore(game)
	local bug = if index then bugs[index] else nil
	if index and bug then
		bugs[index] = nil -- the crawl loop leaves it where it was squashed
		bug.Text = if hit == "Friend" then "💔" else "💥"
		bug.TextTransparency = 0
		TweenService:Create(bug, TweenInfo.new(0.25), { TextTransparency = 1, Size = UDim2.fromScale(1.1, 1.1) }):Play()
		Debris:AddItem(bug, 0.3)
	end
	if hit == "Friend" then
		bumpSound:Play()
	elseif index then
		-- A copy each time, so quick squashes overlap cleanly. The pitch climbs with the combo.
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
	local newScore = scores[newBuild.BuildId] or BugGame.New(Tiers[newBuild.Tier].Order, newBuild.Bugs)
	scores[newBuild.BuildId] = newScore
	build, score = newBuild, newScore
	local level = newScore.Level

	for i = 1, level.Lanes do
		local frame = laneTemplate:Clone()
		frame.Size = if level.Lanes == 1 then UDim2.fromScale(1, LONE_LANE_HEIGHT) else UDim2.new(1, 0, 1 / level.Lanes, -8)
		frame.LayoutOrder = i
		frame.Visible = true
		local ring = frame:FindFirstChild("Ring") :: Frame
		local key = ring:FindFirstChild("Key") :: TextLabel
		key.Text = tostring(i)
		key.Visible = level.Lanes > 1 and UserInputService.KeyboardEnabled
		-- Judged on press, not release, so the timing feels right.
		frame.MouseButton1Down:Connect(function()
			tap(i)
		end)
		frame.Parent = laneHost
		lanes[i] = {
			Frame = frame,
			Stroke = ring:FindFirstChildOfClass("UIStroke") :: UIStroke,
			Scale = ring:FindFirstChildOfClass("UIScale") :: UIScale,
		}
	end

	local _, tierColor = UITheme.Tier(newBuild.Tier)
	panelEdge.Color = tierColor
	panelGlow.Color = tierColor.Keypoints[1].Value
	titleLabel.Text = level.Name
	hitLabel.Text = level.Hint
	hitLabel.TextColor3 = UITheme.Text
	showScore(newScore)
end)

panel.MouseButton1Down:Connect(function()
	if #lanes == 1 then
		tap(1) -- with one lane, the whole panel counts
	end
end)
UserInputService.InputBegan:Connect(function(input, handled)
	if handled then
		return
	elseif input.KeyCode == Enum.KeyCode.Space and #lanes == 1 then
		tap(1)
	elseif LANE_KEYS[input.KeyCode] then
		tap(LANE_KEYS[input.KeyCode])
	end
end)

-- Where a bug is (0 at the ring, 1 at the right edge) and how high it is jumping. Hoppers land in the ring exactly on time.
local function place(untilRing: number, hops: boolean): (number, number)
	if not hops then
		return untilRing, 0
	end
	local left = untilRing * HOPS
	local hop = math.ceil(left)
	local jump = math.clamp((hop - left - 0.4) / 0.6, 0, 1) -- sits first, then jumps
	return (hop - jump) / HOPS, math.sin(jump * math.pi) * 0.22
end

RunService.RenderStepped:Connect(function()
	local current, game = build, score
	panel.Visible = current ~= nil and progressFrame.Visible
	if not current or not game or not panel.Visible then
		return
	end
	local calm = GuiService.ReducedMotionEnabled
	local level = game.Level
	local at = workspace:GetServerTimeNow() - current.StartTime
	BugGame.Pass(game, at)
	for i, bug in current.Bugs do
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
			gui.TextTransparency = math.clamp((0.6 - untilRing) / 0.3, 0, 1)
		end
	end
end);

(Remotes:WaitForChild("BuildCompleted") :: RemoteEvent).OnClientEvent:Connect(function(result: any)
	scores[result.BuildId] = nil
	if build and build.BuildId == result.BuildId then
		clear()
	end
	local percent = math.floor(result.SkillBonus * 100 + 0.5)
	bonusSticker.Visible = percent > 0 and result.Payout > 0
	bonusStickerLabel.Text = string.format("BUG BONUS +%d%%", percent)
end)
