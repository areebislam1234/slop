--!strict
-- Runs the mini-game of the build on screen: reads the mouse, touch, keys and controller, and shows the score.
-- Draws "Squash the bugs" itself; MiniGameModes draws the others. Show only: the server keeps the real score (BuildTap).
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
local MiniGames = require(Shared:WaitForChild("MiniGames"))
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
local bumpSound = sfx:WaitForChild("LockedBump") :: Sound

-- Where the other games are drawn: the same place as the lanes.
local stage = Instance.new("Frame")
stage.Name = "MiniGameStage"
stage.BackgroundTransparency = 1
stage.ClipsDescendants = true
stage.AnchorPoint, stage.Position, stage.Size = laneHost.AnchorPoint, laneHost.Position, laneHost.Size
stage.ZIndex = 3
stage.Visible = false
stage.Parent = panel

local RING_X = ringTemplate.Position.X.Scale
local RING_COLOR = (ringTemplate:WaitForChild("UIStroke") :: UIStroke).Color
local RING_FILL, RING_CLEAR = ringTemplate.BackgroundColor3, ringTemplate.BackgroundTransparency
local HOPS = 4
local GHOST_FAINT = 0.72 -- how see-through a ghost gets on its way; never fully gone
local LONE_LANE_HEIGHT = 0.8
local HIT_TEXT: { [string]: { [string]: string } } = {
	Squash = { Perfect = "PERFECT!", Good = "GOOD!", Miss = "OOPS!", Friend = "HEY, A FRIEND!" },
	Catch = { Perfect = "GOT IT!", Good = "GOT IT!", Miss = "DROPPED!", Friend = "THAT'S A BUG!" },
	Launch = { Perfect = "PERFECT!", Good = "LIFT-OFF!", Miss = "MISSED IT!" },
	Ride = { Perfect = "ON THE WAVE!", Good = "ON THE WAVE!", Miss = "GET BACK ON!" },
	Copy = { Perfect = "CODE COPIED!", Good = "KEEP GOING!", Miss = "OOPS!" },
	Plug = { Perfect = "ALL CONNECTED!", Good = "CLICK!", Miss = "WRONG SOCKET!" },
	Find = { Perfect = "FOUND IT!", Miss = "NOT THAT ONE!" },
	Sort = { Perfect = "YES!", Miss = "OTHER SIDE!" },
	PopUp = { Perfect = "CLOSED!", Miss = "IT'S A TRAP!" },
	Shadow = { Perfect = "THAT'S THE ONE!", Miss = "NOT ME!" },
	Drop = { Perfect = "PERFECT!", Good = "DELIVERED!", Miss = "SPLAT!" },
	Spell = { Perfect = "WORD DONE!", Good = "YES!", Miss = "OTHER LETTER!" },
	Count = { Perfect = "RIGHT!", Miss = "COUNT AGAIN!" },
	Tune = { Perfect = "PERFECT!", Good = "GOT A SIGNAL!", Miss = "NO SIGNAL!" },
	Slice = { Perfect = "SLICED!", Friend = "BOOM! A BOMB!" },
	Jump = { Good = "NICE JUMP!", Miss = "OUCH!", Friend = "WATCH THE BIRDS!" },
	Boss = { Good = "SNACK!", Friend = "CAUGHT!" },
	Cups = { Perfect = "FOUND IT!", Miss = "EMPTY!" },
	Maze = { Perfect = "CONNECTED!", Miss = "LOST!" },
	Match = { Perfect = "ALL FOUND!", Good = "A PAIR!", Miss = "NOT THE SAME!" },
}
local PRAISE_TIER = Tiers.Rare.Order -- from here on a full bonus is hard to get, so it gets a bigger sound
local HIT_COLOR = { Perfect = UITheme.Gold, Good = UITheme.Good, Miss = UITheme.Muted, Friend = UITheme.Bad }
-- Controller buttons for 1, 2 and 3 lanes. Lane 1 is the top one.
local LANE_BUTTONS = {
	{ Enum.KeyCode.ButtonA },
	{ Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonA },
	{ Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonA },
}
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

type Build = { BuildId: number, CardId: string, Tier: string, StartTime: number, EndTime: number, Expert: boolean, Game: MiniGames.Plan }
type Lane = { Frame: TextButton, Ring: Frame, Stroke: UIStroke, Scale: UIScale }
local build: Build? = nil
local score: MiniGames.State? = nil
local scores: { [number]: MiniGames.State } = {}
local handle: MiniGameModes.Handle? = nil -- nil while Squash is on
local lanes: { Lane } = {}
local bugs: { [number]: TextLabel } = {}
local lastHit: string? = nil
local fullBuild: number? = nil -- the build that already got its party for a full bonus
local stick = Vector2.zero

local function clear()
	for _, lane in lanes do
		lane.Frame:Destroy()
	end
	lanes, bugs = {}, {}
	handle, lastHit = nil, nil
	stage:ClearAllChildren()
	laneHost.Visible, stage.Visible = false, false
	build, score = nil, nil
	panel.Visible = false
end

local function showScore(game: MiniGames.State)
	local share = MiniGames.Score(game)
	local most = GameConfig.SkillBonusMax * (if build and build.Expert then BugGame.ExpertBonusMult else 1)
	bonusLabel.Text = string.format("+%d%%", math.floor(share * most * 100 + 0.5))
	TweenService:Create(meterFill, TweenInfo.new(0.15), { Size = UDim2.fromScale(share, 1) }):Play()
end

local function playCopy(sound: Sound, pitch: number)
	local copy = sound:Clone()
	copy.PlaybackSpeed = sound.PlaybackSpeed * pitch
	copy.Parent = sfx
	copy:Play()
	Debris:AddItem(copy, 2)
end

-- Every game has its own sound: GameSquash, GameSort and so on.
local function gameSound(game: MiniGames.State): Sound
	return sfx:WaitForChild("Game" .. game.Plan.Id) :: Sound
end

-- The whole bonus is in: a party, once per build.
local function celebrateFull(current: Build)
	if fullBuild == current.BuildId then
		return
	end
	fullBuild = current.BuildId
	hitLabel.Text = "FULL BONUS!"
	hitLabel.TextColor3 = UITheme.Gold
	if Tiers[current.Tier].Order >= PRAISE_TIER then
		playCopy(sfx:WaitForChild("RareReveal") :: Sound, 1)
	else
		playCopy(sfx:WaitForChild("Perfect") :: Sound, 0.8)
	end
	Kit.Burst(panel)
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

-- One move in the game on screen. `at` is only for games that are judged at set times.
local function send(value: number, at: number?): (MiniGames.Hit?, number?)
	local current, game = build, score
	if not current or not game or not panel.Visible then
		return nil
	end
	local moment = at or workspace:GetServerTimeNow() - current.StartTime
	local round = game.Next
	local hit, index = MiniGames.Input(game, moment, value)
	buildTap:FireServer(current.BuildId, current.StartTime + moment, value, round)
	if not hit then
		return nil, index
	end
	local bad = hit == "Miss" or hit == "Friend"
	local steady = game.Plan.Wave or game.Plan.Looks -- judged all the time
	local combo = if game.Squash then game.Squash.Combo else game.Combo
	hitLabel.Text = HIT_TEXT[game.Plan.Id][hit] .. (if combo >= 3 and not steady then " x" .. combo else "")
	hitLabel.TextColor3 = HIT_COLOR[hit]
	showScore(game)
	if not bad and MiniGames.Score(game) >= 1 then
		celebrateFull(current)
	end
	local changed = bad ~= (lastHit == "Miss" or lastHit == "Friend") or lastHit == nil
	lastHit = hit
	if steady and not changed then
		return hit, index -- it only makes a sound when something changes
	end
	Kit.Rumble(if bad then Enum.HapticEffectType.UINotification else Enum.HapticEffectType.UIClick)
	if hit == "Friend" or (bad and not game.Squash) then
		playCopy(bumpSound, 1)
	elseif bad and not index then
		playCopy(sfx:WaitForChild("Whiff") :: Sound, 1) -- hit nothing at all
	else
		playCopy(gameSound(game), 1 + math.min(combo, 12) * 0.05)
		if hit == "Perfect" and HIT_TEXT[game.Plan.Id].Good and not game.Plan.Targets then -- elsewhere a Perfect is nothing special
			playCopy(sfx:WaitForChild("Perfect") :: Sound, 1)
		end
	end
	return hit, index
end

local function tapLane(laneNumber: number)
	local game = score
	if not game or not game.Squash then
		return
	end
	local hit, index = send(laneNumber)
	local lane = lanes[laneNumber]
	if not hit or not lane then
		return
	end
	lane.Stroke.Color = HIT_COLOR[hit]
	TweenService:Create(lane.Stroke, TweenInfo.new(0.35), { Color = RING_COLOR }):Play()
	if not GuiService.ReducedMotionEnabled then
		lane.Scale.Scale = if hit == "Perfect" or hit == "Good" then 1.25 else 0.88
		TweenService:Create(lane.Scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	local bug = if index then bugs[index] else nil
	if index and bug then
		bugs[index] = nil
		bug.Text = if hit == "Friend" then "💔" else "💥"
		bug.TextTransparency = 0
		TweenService:Create(bug, TweenInfo.new(0.25), { TextTransparency = 1, Size = UDim2.fromScale(1.1, 1.1) }):Play()
		Debris:AddItem(bug, 0.3)
	end
end

local function drawLanes(level: BugGame.Level)
	laneHost.Visible = true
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
			local icon = Kit.ButtonIcon(ring, LANE_BUTTONS[level.Lanes][i], 0)
			icon.Position, icon.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.8, 0.8)
			icon.ZIndex = 1 -- under the bugs
		end
		frame.MouseButton1Down:Connect(function()
			tapLane(i)
		end)
		frame.Parent = laneHost
		lanes[i] = {
			Frame = frame,
			Ring = ring,
			Stroke = ring:FindFirstChildOfClass("UIStroke") :: UIStroke,
			Scale = ring:FindFirstChildOfClass("UIScale") :: UIScale,
		}
	end
end

(hud:WaitForChild("BuildShown") :: BindableEvent).Event:Connect(function(newBuild: Build)
	if build and build.BuildId == newBuild.BuildId then
		return
	end
	clear()
	local plan = newBuild.Game
	local newScore = scores[newBuild.BuildId] or MiniGames.New(plan, Tiers[newBuild.Tier].Order, newBuild.Expert)
	scores[newBuild.BuildId] = newScore
	build, score = newBuild, newScore
	local info = MiniGames.Info(plan.Id)
	local title, hint = info.Title, info.Hint

	local _, tierColor = UITheme.Tier(newBuild.Tier)
	panelEdge.Color = tierColor
	panelGlow.Color = tierColor.Keypoints[1].Value

	if newScore.Squash then
		local level = newScore.Squash.Level
		drawLanes(level)
		title, hint = level.Name, level.Hint
	else
		stage.Visible = true
		handle = MiniGameModes.Build({
			Stage = stage,
			State = newScore,
			Color = tierColor,
			Calm = function()
				return GuiService.ReducedMotionEnabled
			end,
			Send = send,
			Stick = function()
				return stick
			end,
			Blip = function(pitch)
				playCopy(gameSound(newScore), pitch)
			end,
		}, workspace:GetServerTimeNow() - newBuild.StartTime)
	end
	titleLabel.Text = if newBuild.Expert then "🎯 EXPERT: " .. title else title
	hitLabel.Text = hint
	hitLabel.TextColor3 = UITheme.Text
	panel:SetAttribute("Help", info.Help) -- for the tutorial
	showScore(newScore)
end)

panel.MouseButton1Down:Connect(function()
	if #lanes == 1 then
		tapLane(1)
	end
end)

-- Where a mouse or finger is on the stage: 0, 0 is the top left and 1, 1 the bottom right. The HUD is on the monitor's back face.
local function onStage(input: InputObject): Vector2?
	local screen = hud.Adornee :: BasePart?
	local camera = workspace.CurrentCamera
	if not screen or not camera then
		return nil
	end
	local ray = camera:ScreenPointToRay(input.Position.X, input.Position.Y)
	local origin, way = screen.CFrame:PointToObjectSpace(ray.Origin), screen.CFrame:VectorToObjectSpace(ray.Direction)
	if math.abs(way.Z) < 1e-4 then
		return nil
	end
	local point = origin + way * ((screen.Size.Z / 2 - origin.Z) / way.Z)
	local pixel = Vector2.new(0.5 + point.X / screen.Size.X, 0.5 - point.Y / screen.Size.Y) * hud.CanvasSize
	return (pixel - stage.AbsolutePosition) / stage.AbsoluteSize
end

local function playing(): boolean
	return score ~= nil and panel.Visible and (hud:GetAttribute("WindowOpen") or "") == ""
		and not UserInputService:GetFocusedTextBox() and not GuiService.MenuIsOpen
end
local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

-- Roblox marks Space (jump) and A as "handled" even though nothing uses them here, so only typing and a chosen button count.
UserInputService.InputBegan:Connect(function(input)
	local game = score
	if not game or not playing() then
		return
	end
	local isPad = input.UserInputType.Name:find("^Gamepad") ~= nil
	if isPad and GuiService.SelectedObject then
		return -- the button is for what the player chose
	end
	if handle then
		if isPress(input) then
			local spot = onStage(input)
			if spot and handle.Down and spot.X >= 0 and spot.X <= 1 and spot.Y >= 0 and spot.Y <= 1 then
				handle.Down(spot)
			end
		elseif handle.Key then
			handle.Key(input.KeyCode, true)
		end
		return
	end
	local lane = LANE_KEYS[input.KeyCode] or table.find(LANE_BUTTONS[#lanes], input.KeyCode)
	if input.KeyCode == Enum.KeyCode.Space and #lanes == 1 then
		lane = 1
	end
	if lane then
		tapLane(lane)
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Thumbstick1 then
		local push = Vector2.new(input.Position.X, input.Position.Y)
		stick = if push.Magnitude < 0.2 then Vector2.zero else push
	elseif handle and handle.Move and playing() and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local spot = onStage(input)
		if spot then
			handle.Move(spot)
		end
	end
end)
-- Letting go always counts, even when a window opened in the meantime.
UserInputService.InputEnded:Connect(function(input)
	if not handle then
		return
	end
	if isPress(input) then
		local spot = onStage(input)
		if handle.Up and spot then
			handle.Up(spot)
		end
	elseif handle.Key then
		handle.Key(input.KeyCode, false)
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

RunService.RenderStepped:Connect(function(dt)
	local current, state = build, score
	panel.Visible = current ~= nil and progressFrame.Visible
	if not current or not state or not panel.Visible then
		return
	end
	local at = workspace:GetServerTimeNow() - current.StartTime
	if handle then
		handle.Update(at, math.min(dt, 0.1))
		return
	end
	local game = state.Squash :: BugGame.Game
	local calm = GuiService.ReducedMotionEnabled
	BugGame.Pass(game, at)

	local level = game.Level
	local ready: { [number]: boolean } = {} -- lanes where hitting now counts
	for i, bug in game.Bugs do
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
	if build and build.BuildId == result.BuildId then
		clear()
	end
	local percent = math.floor(result.SkillBonus * 100 + 0.5)
	bonusSticker.Visible = percent > 0 and result.Payout > 0
	bonusStickerLabel.Text = string.format("%s BONUS +%d%%", if result.Expert then "EXPERT" else "SKILL", percent)
end)
