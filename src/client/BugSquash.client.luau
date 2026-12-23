--!strict
-- The "Squash the bugs!" mini-game screen. Show only: hits appear right away, but the server keeps the real score.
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
local Cards = require(Shared:WaitForChild("Cards"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Tiers = require(Shared:WaitForChild("Tiers"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local buildTap = Remotes:WaitForChild("BuildTap") :: RemoteEvent

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: SurfaceGui
local progressFrame = hud:WaitForChild("BuildProgressFrame") :: Frame
local panel = hud:WaitForChild("BugPanel") :: TextButton
local titleLabel = panel:WaitForChild("Title") :: TextLabel
local bonusLabel = panel:WaitForChild("Bonus") :: TextLabel
local lane = panel:WaitForChild("Lane") :: Frame
local ring = lane:WaitForChild("Ring") :: Frame
local ringScale = ring:WaitForChild("UIScale") :: UIScale
local hitLabel = lane:WaitForChild("Hit") :: TextLabel
local bugTemplate = lane:WaitForChild("Bug") :: TextLabel
local pipRow = panel:WaitForChild("Pips") :: Frame
local pipTemplate = pipRow:WaitForChild("Pip") :: Frame
local bonusSticker = hud:WaitForChild("ReviewToastFrame"):WaitForChild("BugBonus") :: Frame
local bonusStickerLabel = bonusSticker:WaitForChild("Label") :: TextLabel
local squashSound = SoundService:WaitForChild("SFX"):WaitForChild("BugSquash") :: Sound

local RING_X = ring.Position.X.Scale
local LOOKS = { "🐛", "🐞", "🦗" } -- bright ones, easy to see
local HIT_TEXT = { Perfect = "PERFECT!", Good = "GOOD!", Miss = "OOPS!" }
local HIT_COLOR = { Perfect = UITheme.Gold, Good = UITheme.Good, Miss = UITheme.Muted }

type Build = { BuildId: number, CardId: string, StartTime: number, EndTime: number, Bugs: { number } }
local build: Build? = nil
local score: BugGame.Game? = nil
local bugs: { TextLabel } = {}
local pips: { Frame } = {}

local function clear()
	for _, gui in bugs do
		gui:Destroy()
	end
	for _, gui in pips do
		gui:Destroy()
	end
	bugs, pips = {}, {}
	build, score = nil, nil
	panel.Visible = false
end

local function showBonus(game: BugGame.Game)
	bonusLabel.Text = string.format("+%d%%", math.floor(BugGame.Score(game) * GameConfig.SkillBonusMax * 100 + 0.5))
end

(hud:WaitForChild("BuildShown") :: BindableEvent).Event:Connect(function(newBuild: Build)
	if build and build.BuildId == newBuild.BuildId then
		return
	end
	clear()
	local order = 1
	for _, card in Cards do
		if card.Id == newBuild.CardId then
			order = Tiers[card.Tier].Order
		end
	end
	local newScore = BugGame.New(order, newBuild.Bugs)
	build, score = newBuild, newScore
	for i in newBuild.Bugs do
		local bug = bugTemplate:Clone()
		bug.Text = LOOKS[(i + newBuild.BuildId) % #LOOKS + 1]
		bug.Parent = lane
		bugs[i] = bug
		local pip = pipTemplate:Clone()
		pip.Visible = true
		pip.Parent = pipRow
		pips[i] = pip
	end
	titleLabel.Text = "SQUASH THE BUGS!"
	hitLabel.Text = "TAP IN THE RING!"
	hitLabel.TextColor3 = UITheme.Text
	showBonus(newScore)
end)

local function tap()
	local current, game = build, score
	if not current or not game or not panel.Visible then
		return
	end
	local now = workspace:GetServerTimeNow()
	local hit, index = BugGame.Tap(game, now - current.StartTime)
	if not hit then
		return
	end
	buildTap:FireServer(current.BuildId, now)

	hitLabel.Text = HIT_TEXT[hit]
	hitLabel.TextColor3 = HIT_COLOR[hit]
	if not GuiService.ReducedMotionEnabled then
		ringScale.Scale = if hit == "Miss" then 0.9 else 1.25
		TweenService:Create(ringScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	showBonus(game)
	if index then
		pips[index].BackgroundColor3 = HIT_COLOR[hit]
		local bug = bugs[index]
		bug.Text = "💥"
		bug.TextTransparency = 0.01 -- tells the crawl loop to leave it where it was squashed
		TweenService:Create(bug, TweenInfo.new(0.25), { TextTransparency = 1, Size = UDim2.fromScale(1, 1) }):Play()
		-- Clone per hit so rapid squashes overlap cleanly without bending an active pop.
		local pop = squashSound:Clone()
		pop.PlaybackSpeed = squashSound.PlaybackSpeed * (1 + index * 0.06)
		pop.Parent = squashSound.Parent
		pop:Play()
		Debris:AddItem(pop, if squashSound.TimeLength > 0 then squashSound.TimeLength + 0.5 else 2)
		pop.Ended:Once(function()
			pop:Destroy()
		end)
	end
end

-- Judged on press, not release, so the timing feels right.
panel.MouseButton1Down:Connect(tap)
UserInputService.InputBegan:Connect(function(input, handled)
	if input.KeyCode == Enum.KeyCode.Space and not handled then
		tap()
	end
end)

RunService.RenderStepped:Connect(function()
	local current, game = build, score
	panel.Visible = current ~= nil and progressFrame.Visible
	if not current or not game then
		return
	end
	local at = workspace:GetServerTimeNow() - current.StartTime
	for i, bug in bugs do
		if bug.TextTransparency > 0 then
			continue -- squashed
		end
		local untilRing = current.Bugs[i] - at
		bug.Visible = untilRing < game.Level.CrawlSeconds
		-- Same speed all the way: from the right edge, through the ring, and out on the left.
		bug.Position = UDim2.fromScale(RING_X + untilRing / game.Level.CrawlSeconds * (1.08 - RING_X), 0.5)
		bug.Rotation = if GuiService.ReducedMotionEnabled then 0 else math.sin(at * 14 + i) * 10
	end
	if at > current.Bugs[#current.Bugs] + game.Level.Window then
		titleLabel.Text = if BugGame.Score(game) == 1 then "PERFECT GAME!" else "BUGS DONE!"
	end
end);

(Remotes:WaitForChild("BuildCompleted") :: RemoteEvent).OnClientEvent:Connect(function(result: any)
	if build and build.BuildId == result.BuildId then
		clear()
	end
	local percent = math.floor(result.SkillBonus * 100 + 0.5)
	bonusSticker.Visible = percent > 0 and result.Payout > 0
	bonusStickerLabel.Text = string.format("BUG BONUS +%d%%", percent)
end)
