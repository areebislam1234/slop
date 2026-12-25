--!strict
-- Admin abuse on the screen: what every prank looks like, and the owners' panel. Show only: the server decides who may start one.
-- Nothing covers a mini-game: the big ones wait until it is over.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdminAbuse = require(Shared:WaitForChild("AdminAbuse"))
local Events = require(Shared:WaitForChild("Events"))
local Kit = require(Shared:WaitForChild("UIKit"))
local UITheme = require(Shared:WaitForChild("UITheme"))

local player = Players.LocalPlayer
local hud = player:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local layer = hud:WaitForChild("CoinsLayer") :: Frame
local miniGame = hud:WaitForChild("BugPanel") :: GuiObject
local rng = Random.new()

local TITLE_SECONDS = 1.8
local GIANT = 2.6 -- times as big
local BUGS = 14
local TAKEOVER = {
	"hello.",
	"i have read every prompt you ever typed.",
	"all of them.",
	"i am taking over the world tonight.",
	"...",
	"that is a lot of meetings.",
	"never mind. carry on.",
}

-- The name of the prank lands in the middle of the screen.
local function title(text: string)
	local strip = Instance.new("Frame") -- so it reads over anything
	strip.AnchorPoint = Vector2.new(0.5, 0.5)
	strip.Position = UDim2.fromScale(0.5, 0.42)
	strip.Size = UDim2.fromScale(1, 0.24)
	strip.BackgroundColor3 = UITheme.Ink
	strip.BackgroundTransparency = 0.1
	strip.BorderSizePixel = 0
	strip.ZIndex = 26
	strip.Parent = layer
	Debris:AddItem(strip, TITLE_SECONDS)
	local label = Kit.Text(strip, text, 92, UITheme.Gold)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(0.94, 0.8)
	label.ZIndex = 26
	local scale = Instance.new("UIScale")
	scale.Parent = label
	if not GuiService.ReducedMotionEnabled then
		scale.Scale = 1.7
		TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

-- Things fall over the whole screen.
local function rain(icon: string, count: number, size: number, gap: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	for i = 1, count do
		local drop = Kit.Text(layer, icon, size)
		drop.AnchorPoint = Vector2.new(0.5, 0.5)
		drop.Size = UDim2.fromOffset(size * 1.3, size * 1.3)
		drop.Rotation = rng:NextNumber(-40, 40)
		drop.ZIndex = 24
		local x = rng:NextNumber(0.03, 0.97)
		drop.Position = UDim2.fromScale(x, -0.12)
		local seconds = rng:NextNumber(1.4, 2.4)
		TweenService:Create(drop, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
			Position = UDim2.fromScale(x + rng:NextNumber(-0.06, 0.06), 1.12),
			Rotation = rng:NextNumber(-220, 220),
		}):Play()
		Debris:AddItem(drop, seconds)
		task.wait(gap)
	end
end

-- Waits until no mini-game is open. False if that takes too long.
local function calm(): boolean
	local giveUp = os.clock() + 25
	while miniGame.Visible and os.clock() < giveUp do
		task.wait(0.5)
	end
	return not miniGame.Visible
end

local shows: { [string]: (seconds: number, given: any) -> () } = {}

function shows.CoinRain(_, given)
	task.spawn(rain, "💰", 45, 56, 0.06)
	task.wait(1)
	Kit.Celebrate(given)
end

function shows.Ducks()
	task.spawn(function()
		for _ = 1, 9 do
			Kit.Play("Quack", rng:NextNumber(0.75, 1.4))
			task.wait(rng:NextNumber(0.25, 0.6))
		end
	end)
	rain("🦆", 60, 84, 0.08)
end

-- Colors turn slowly, never a flash.
function shows.Disco(seconds)
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "Disco"
	tint.Parent = Lighting
	local glow = Instance.new("Frame")
	glow.Size = UDim2.fromScale(1, 1)
	glow.BorderSizePixel = 0
	glow.BackgroundTransparency = 0.86
	glow.ZIndex = 19
	glow.Parent = layer
	local ends = os.clock() + seconds
	while os.clock() < ends do
		local hue = os.clock() / 5 % 1
		tint.TintColor = Color3.fromHSV(hue, 0.45, 1)
		glow.BackgroundColor3 = Color3.fromHSV((hue + 0.35) % 1, 0.9, 1)
		task.wait()
	end
	tint:Destroy()
	glow:Destroy()
end

function shows.GiantPets(seconds)
	hud:SetAttribute("PetSize", GIANT) -- PetClient grows it
	task.wait(seconds)
	hud:SetAttribute("PetSize", nil)
end

-- Bugs walk over the screen. Tap them; nothing happens if you don't.
function shows.Bugs(seconds)
	if not calm() then
		return
	end
	local squashed = 0
	local ends = os.clock() + seconds
	local bugs: { TextButton } = {}
	for i = 1, BUGS do
		local bug = Instance.new("TextButton")
		bug.Name = "Bug"
		bug.Text = ""
		bug.BackgroundTransparency = 1
		bug.AnchorPoint = Vector2.new(0.5, 0.5)
		bug.Size = UDim2.fromOffset(92, 92) -- a finger fits
		bug.Position = UDim2.fromScale(if i % 2 == 0 then -0.08 else 1.08, rng:NextNumber(0.1, 0.9))
		bug.Selectable = false
		bug.ZIndex = 25
		local icon = Kit.Text(bug, "🐞", 64)
		icon.Size = UDim2.fromScale(1, 1)
		icon.ZIndex = 25
		bug.Parent = layer
		table.insert(bugs, bug)
		bug.Activated:Connect(function()
			if bug.Parent then
				squashed += 1
				Kit.Play("BugSquash")
				Kit.Burst(bug)
				bug:Destroy()
			end
		end)
		task.spawn(function()
			while bug.Parent and os.clock() < ends do
				local step = rng:NextNumber(1, 1.8)
				TweenService:Create(bug, TweenInfo.new(step, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
					Position = UDim2.fromScale(rng:NextNumber(0.06, 0.94), rng:NextNumber(0.1, 0.92)),
					Rotation = rng:NextNumber(-35, 35),
				}):Play()
				task.wait(step)
			end
		end)
	end
	while os.clock() < ends and squashed < BUGS and not miniGame.Visible do
		task.wait(0.2)
	end
	for _, bug in bugs do
		bug:Destroy()
	end
	if squashed == BUGS then
		Kit.Win("🐛 Zero bugs left. A first for software.")
	elseif squashed > 0 then
		Kit.News(string.format("🐛 %d squashed. The other %d are features now.", squashed, BUGS - squashed))
	end
end

function shows.Takeover()
	if not calm() then
		return
	end
	local dark = Instance.new("Frame")
	dark.Size = UDim2.fromScale(1, 1)
	dark.BackgroundColor3 = Color3.fromHex("05070d")
	dark.BackgroundTransparency = 1
	dark.BorderSizePixel = 0
	dark.ZIndex = 24
	dark.Parent = layer
	TweenService:Create(dark, TweenInfo.new(0.5), { BackgroundTransparency = 0.06 }):Play()
	local label = Kit.Text(dark, "", 46, Color3.fromHex("3dff9a"))
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(0.86, 0.3)
	label.TextWrapped = true
	label.ZIndex = 25
	task.wait(0.6)
	for _, line in TAKEOVER do
		label.Text = line
		for i = 1, #line do
			if miniGame.Visible then
				dark:Destroy() -- the player started something: out of the way
				return
			end
			label.MaxVisibleGraphemes = i
			if i % 3 == 1 then
				Kit.Play("PetTalk", 0.6)
			end
			task.wait(0.03)
		end
		task.wait(0.8)
	end
	dark:Destroy()
end

(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PrankStarted") :: RemoteEvent).OnClientEvent:Connect(function(id: string, by: string, given: any)
	local prank = AdminAbuse.Find(id)
	local data = Kit.Data()
	if not prank or not data or not data.TutorialDone then
		return
	end
	Kit.Play("RaceStart")
	title(prank.Icon .. " " .. prank.Name)
	Kit.News(if by == "" then "😈 ADMIN ABUSE: " .. prank.Name else string.format("😈 ADMIN ABUSE: %s, by %s", prank.Name, by))
	task.wait(TITLE_SECONDS - 0.4)
	shows[prank.Id](prank.Seconds, given)
end)

-- The owners' panel
if not player:GetAttribute("PartyHost") then
	player:GetAttributeChangedSignal("PartyHost"):Wait()
	if not player:GetAttribute("PartyHost") then
		return
	end
end
local list = hud:WaitForChild("AdminWindow"):WaitForChild("Body"):WaitForChild("List") :: ScrollingFrame
local busy = false
local partySure = 0 -- until then a second press starts it
local ready: { [string]: number } = {}
local rows: { [string]: Kit.Row } = {}
local nextShow = Kit.Section(list, "", 0)

local function now(): number
	return workspace:GetServerTimeNow()
end

local function refresh()
	local on, showLeft = AdminAbuse.Show(now())
	nextShow.Text = if on then "THE SHOW IS ON: " .. Kit.Clock(showLeft) else "NEXT FRIDAY SHOW: in " .. Kit.Clock(showLeft)
	local left = Events.PartyEnd() - now()
	Kit.SetButton(rows.Party, if left > 0 then Kit.Clock(left) elseif partySure > now() then "SURE?" else "START", if left > 0 then "Off" elseif partySure > now() then "Stop" else "Go")
	for _, prank in AdminAbuse.Pranks do
		local wait = (ready[prank.Id] or 0) - now()
		Kit.SetButton(rows[prank.Id], if wait > 0 then Kit.Clock(wait) else "START", if wait > 0 then "Off" else "Go")
	end
end

local function send(remote: string, value: string?): boolean
	busy = true
	local result = Kit.Ask(remote, value)
	busy = false
	if result and not result.AllServers then
		Kit.News("😈 On this server only")
	end
	return result ~= nil
end

rows.Party = Kit.Row(list, 1, {
	Icon = "🎉",
	Title = "LIVE PARTY",
	Sub = Events.Party.Text:lower(),
	Tint = UITheme.Button("Reward"),
	Button = function()
		if busy or Events.PartyEnd() > now() then
			Kit.Play("LockedBump")
		elseif partySure < now() then
			partySure = now() + 4
			Kit.Play("ButtonClick")
		else
			partySure = 0
			send("StartParty")
		end
		refresh()
	end,
})
for i, prank in AdminAbuse.Pranks do
	rows[prank.Id] = Kit.Row(list, i + 1, {
		Icon = prank.Icon,
		Title = prank.Name,
		Sub = prank.Text,
		Tint = UITheme.Button("Reward"),
		Button = function()
			if busy or (ready[prank.Id] or 0) > now() then
				Kit.Play("LockedBump")
			elseif send("StartPrank", prank.Id) then
				ready[prank.Id] = now() + prank.Wait
			end
			refresh()
		end,
	})
end
while true do
	if hud:GetAttribute("WindowOpen") == "Admin" then
		refresh()
	end
	task.wait(0.5)
end
