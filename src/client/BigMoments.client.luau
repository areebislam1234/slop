--!strict
-- The moments worth showing a friend: a mystery box with a special app inside, a new payout record, a rebirth,
-- and the player's pet, as big as a building, stomping through the city. Show only: everything was already decided by the server.
-- One at a time, never in the way of a mini-game, and calm when the player asked for less motion.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cards = require(Shared:WaitForChild("Cards"))
local Kit = require(Shared:WaitForChild("UIKit"))
local Looks = require(Shared:WaitForChild("Looks"))
local Pets = require(Shared:WaitForChild("Pets"))
local Ranks = require(Shared:WaitForChild("Ranks"))
local Rebirths = require(Shared:WaitForChild("Rebirths"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local Versions = require(Shared:WaitForChild("Versions"))
local BuildCompleted = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuildCompleted") :: RemoteEvent
local petModels = ReplicatedStorage:WaitForChild("Pets")

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local bugPanel = hud:WaitForChild("BugPanel") :: GuiObject

local PAYOUT_FIRST = 0.9 -- seconds for the payout and its coins, before a show starts
local RECORD_TIMES = 3 -- a payout this many times the old record is a show
local BIG_PET_EVERY = 50 -- builds
local BIG_PET_FIRST = 10
local RAYS = 12
local LAYER = 26 -- over the windows and the news, under the rebirth flash

type Show = { Icon: string, Title: string, Sub: string, Color: Color3, Box: boolean, Count: number?, News: string }

local function blip(pitch: number)
	local sound = (SoundService:WaitForChild("SFX"):WaitForChild("WheelTick") :: Sound):Clone()
	sound.PlaybackSpeed = pitch
	sound.Volume *= 2
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 1)
end

local function text(parent: Instance, words: string, size: number, y: number, height: number, color: Color3?): TextLabel
	local label = Kit.Text(parent, words, size, color)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, y)
	label.Size = UDim2.fromScale(0.86, height)
	label.ZIndex = LAYER + 3
	local outline = Instance.new("UIStroke")
	outline.Thickness = 4
	outline.Color = UITheme.Ink
	outline.Parent = label
	return label
end

local function popIn(gui: GuiObject, from: number, seconds: number)
	local scale = Instance.new("UIScale")
	scale.Scale = if GuiService.ReducedMotionEnabled then 1 else from
	scale.Parent = gui
	TweenService:Create(scale, TweenInfo.new(seconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function flash()
	if GuiService.ReducedMotionEnabled then
		return
	end
	hud.RebirthFlash.BackgroundTransparency = 0.25 -- soft, not a full white-out
	TweenService:Create(hud.RebirthFlash, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play()
end

-- Waits, but ends the show early when a mini-game starts. False if it did.
local function hold(seconds: number, each: ((number) -> ())?): boolean
	local start = os.clock()
	while os.clock() - start < seconds do
		if bugPanel.Visible then
			return false
		end
		if each then
			each((os.clock() - start) / seconds)
		end
		RunService.Heartbeat:Wait()
	end
	return true
end

local function perform(show: Show)
	local calm = GuiService.ReducedMotionEnabled
	local stage = Instance.new("Frame")
	stage.Name = "BigMoment"
	stage.Size = UDim2.fromScale(1, 1)
	stage.BackgroundColor3 = UITheme.Ink
	stage.BackgroundTransparency = 1
	stage.BorderSizePixel = 0
	stage.ClipsDescendants = true
	stage.ZIndex = LAYER
	stage.Parent = hud
	TweenService:Create(stage, TweenInfo.new(0.2), { BackgroundTransparency = 0.2 }):Play()

	local going = true
	if show.Box then
		local box = text(stage, "🎁", 100, 0.42, 0.14)
		text(stage, "WAIT... WHAT IS THAT?!", 64, 0.76, 0.12)
		popIn(box, 0.4, 0.25)
		local ticks = 0
		going = hold(1.1, function(part)
			if part * 9 > ticks then
				ticks += 1
				blip(0.8 + ticks * 0.13)
			end
			if not calm then
				box.Rotation = math.sin(part * 70) * (3 + 14 * part)

			end
		end)
		stage:ClearAllChildren()
	end

	if going then
		flash()
		Kit.Play("ComboBuild")
		Kit.Play("StreakClaim")
		Kit.Rumble(Enum.HapticEffectType.GameplayExplosion)
		local rays: { Frame } = {}
		if not calm then
			for i = 1, RAYS do
				local ray = Instance.new("Frame")
				ray.AnchorPoint = Vector2.new(0.5, 0.5)
				ray.Position = UDim2.fromScale(0.5, 0.42)
				ray.Size = UDim2.new(0, 46, 2.4, 0)
				ray.BackgroundColor3 = show.Color
				ray.BackgroundTransparency = 0.72
				ray.BorderSizePixel = 0
				ray.ZIndex = LAYER + 1
				ray.Parent = stage
				rays[i] = ray
			end
		end
		local icon = text(stage, show.Icon, 100, 0.38, 0.14)
		popIn(icon, 0.2, 0.45)
		local title = text(stage, show.Title, 92, 0.72, 0.16, show.Color)
		popIn(title, 0.4, 0.35)
		text(stage, show.Sub, 46, 0.86, 0.09)
		Kit.Burst()
		hold(2, function(part)
			for i, ray in rays do
				ray.Rotation = i / RAYS * 180 + part * 50
			end
			if show.Count then
				title.Text = "+" .. Rewards.Short(math.floor(show.Count * math.min(1, part * 2.2)))
			end
			if not calm then
				icon.Rotation = math.sin(part * 14) * 7
			end
		end)
	end
	stage:Destroy()
	Kit.News(show.News)
end

-- The pet, as big as a building, walks past behind the monitor.
local PET_SCALE, PET_DEPTH, PET_SECONDS, STEPS = 7, 32, 9, 12
local walking = false
local function bigPet(words: string)
	local screen, template = hud.Adornee :: BasePart?, petModels:FindFirstChild(Kit.Data().EquippedPet)
	if walking or not screen or not template or GuiService.ReducedMotionEnabled then
		return
	end
	walking = true
	local pet = template:Clone() :: Model
	pet.Name = "BigPet"
	pet:ScaleTo(PET_SCALE)
	for _, part in pet:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored, part.CanCollide, part.CanQuery, part.CastShadow = true, false, false, false
		end
	end
	local bubble = Instance.new("BillboardGui")
	bubble.Size = UDim2.fromScale(13, 3)
	bubble.StudsOffsetWorldSpace = Vector3.new(0, 12, 0)
	local label = Kit.Text(bubble, words, 100, UITheme.Text)
	label.Size = UDim2.fromScale(1, 1)
	local outline = Instance.new("UIStroke")
	outline.Thickness = 3
	outline.Color = UITheme.Ink
	outline.Parent = label
	bubble.Adornee = pet.PrimaryPart or pet:FindFirstChildWhichIsA("BasePart", true)
	bubble.Parent = pet
	pet.Parent = workspace

	local far = PET_DEPTH * 1.5 + 8
	local start, step = os.clock(), 0
	while os.clock() - start < PET_SECONDS do
		local part = (os.clock() - start) / PET_SECONDS
		local stride = part * STEPS
		if math.floor(stride) > step then
			step = math.floor(stride)
			blip(0.35) -- stomp
		end
		local spot = Vector3.new(-far + 2 * far * part, 4 + math.abs(math.sin(stride * math.pi)) * 2.2, -PET_DEPTH)
		pet:PivotTo(screen.CFrame * CFrame.new(spot) * CFrame.Angles(0, math.rad(-125), math.sin(stride * math.pi) * 0.12))
		RunService.Heartbeat:Wait()
	end
	pet:Destroy()
	walking = false
end

local queue: { () -> () } = {}
local playing = false
local function play(moment: () -> ())
	table.insert(queue, moment)
	if playing then
		return
	end
	playing = true
	while #queue > 0 do
		table.remove(queue, 1)()
	end
	playing = false
end

local function findCard(id: string): Cards.Card?
	for _, card in Cards do
		if card.Id == id then
			return card
		end
	end
	return nil
end

local record: number? = nil
local rebirths: number? = nil
Kit.OnData(function(data)
	record = record or data.BestPayout
	local before = rebirths
	rebirths = data.Rebirths
	if not before or data.Rebirths <= before then
		return
	end
	local gem = Rebirths.MonitorSkin(data.Rebirths)
	local news = string.format("💎 REBIRTH %d! All coins x%d", data.Rebirths, Rebirths.CoinMult(data.Rebirths))
	for _, look in Looks.List do
		if look.Rebirths == data.Rebirths then
			news = string.format("%s NEW OFFICE: %s! Move in at SHOP > LOOKS", look.Icon, look.Name:upper())
		end
	end
	play(function()
		perform({
			Icon = "💎",
			Title = string.format("REBIRTH %d!", data.Rebirths),
			Sub = string.format("ALL COINS x%d and a %s monitor", Rebirths.CoinMult(data.Rebirths), gem.Name),
			Color = gem.Color,
			Box = false,
			News = news,
		})
		task.spawn(bigPet, "WE'RE BACK!")
	end)
end)

BuildCompleted.OnClientEvent:Connect(function(result: any)
	local extra = result.Extra
	local best = record or 0
	record = math.max(best, result.Payout)
	local builds = Kit.Data().BuildsDone
	local card = if extra.Drop and extra.Drop.CardId then findCard(extra.Drop.CardId) else findCard(result.CardId)
	task.wait(PAYOUT_FIRST)
	if extra.Rank then
		play(function()
			perform({
				Icon = Ranks.Icon(extra.Rank),
				Title = "PROMOTED!",
				Sub = "Expert rank: " .. Ranks.Name(extra.Rank),
				Color = UITheme.Gold,
				Box = false,
				News = string.format("🎯 You are %s now! See UPGRADES > PATH", Ranks.Name(extra.Rank)),
			})
		end)
	end
	if extra.Drop and extra.Drop.CardId and card then
		play(function()
			perform({
				Icon = card.Icon,
				Title = string.format("NEW %s APP!", card.Tier:upper()),
				Sub = card.Name .. " fell out of the sky, for free!",
				Color = UITheme.Gold,
				Box = true,
				News = Kit.DropText(extra.Drop) :: string,
			})
		end)
	elseif extra.Version and card then
		local version = Versions.Get(extra.Version) :: Versions.Version
		play(function()
			perform({
				Icon = card.Icon,
				Title = string.format("%s %s! %s", version.Icon, version.Id:upper(), version.Icon),
				Sub = string.format("%s now earns %dx, forever!", card.Name, version.IncomeMult),
				Color = if version.Id == "Rainbow" then UITheme.Neon else UITheme.Gold,
				Box = true,
				News = string.format("%s %s APP! It earns %dx forever!", version.Icon, version.Id:upper(), version.IncomeMult),
			})
			if version.Id == "Rainbow" then
				task.spawn(bigPet, "RAINBOW!!!")
			end
		end)
	elseif best > 0 and result.Payout >= best * RECORD_TIMES then
		play(function()
			perform({
				Icon = "🤑",
				Title = "+0",
				Sub = string.format("NEW RECORD! %dx your old best", result.Payout // best),
				Color = UITheme.Gold,
				Box = false,
				Count = result.Payout,
				News = string.format("🤑 NEW RECORD: %s VibeCoin in one build!", Rewards.Short(result.Payout)),
			})
		end)
	end
	if builds == BIG_PET_FIRST or builds % BIG_PET_EVERY == 0 then
		bigPet(string.format("%d APPS! %s IS PROUD!", builds, Pets.Get(Kit.Data().EquippedPet).Name:upper()))
	end
end)
