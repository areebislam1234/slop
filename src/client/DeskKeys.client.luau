--!strict
-- Play with the desk: a key for each thing on it (Shared.Desk). Hold it until the bar is full and the thing does its trick; when its key
-- is gold, it also pays a little. Phones hold a finger on the thing itself, controllers hold Y for the next one. The server decides what is paid.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Desk = require(Shared:WaitForChild("Desk"))
local Kit = require(Shared:WaitForChild("UIKit"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local DeskStage = require(script.Parent:WaitForChild("DeskStage"))
local useDesk = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("UseDesk") :: RemoteFunction

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local hud = playerGui:WaitForChild("TycoonHUD") :: any
local props = workspace:WaitForChild("DeskProps") :: Model -- DeskDecor's; it moves with the desk the player looks at

local BUILDS_FIRST = 3 -- the keys show up after this many builds, so the first minute stays simple
local HOLD_SECONDS = 0.5
local BADGE = 0.056 -- a key's size, of the screen's height
local NEAR = 0.13 -- pointing this close to a thing shows its key, of the screen's height
local HINT_SECONDS = 8 -- otherwise one key that pays shows, and then the next one
local LAMP_COLORS = { Color3.fromHex("ff6fc4"), Color3.fromHex("35e6ff"), Color3.fromHex("7de04a"), Color3.fromHex("ffd23f") }

-- Everything is measured from the middle of the monitor's screen. Badge: where the key floats. At: its middle, for tapping and for growing.
-- Model and Parts: what moves, from DeskProps (all its parts without Parts) and from the desk's own Decor.
type Thing = { Badge: Vector3, At: Vector3, Radius: number, Model: string?, Parts: { [string]: boolean }?, Decor: { [string]: boolean }? }
local THINGS: { [string]: Thing } = {
	Rocket = { Badge = Vector3.new(-4.45, -1.6, -0.4), At = Vector3.new(-4.45, -1.05, -0.4), Radius = 0.45, Model = "Books", Parts = { Rocket = true, RocketNose = true, RocketWindow = true, Fin = true, Fire = true } },
	Coffee = { Badge = Vector3.new(-3.1, -1.3, 0.43), At = Vector3.new(-2.55, -1.7, 0.43), Radius = 0.4, Model = "Mug", Decor = { Mug = true } },
	Cookie = { Badge = Vector3.new(-1.72, -1.62, 0.62), At = Vector3.new(-1.72, -1.9, 0.62), Radius = 0.3, Model = "Extras", Parts = { Cookie = true, Chip = true } },
	Duck = { Badge = Vector3.new(2.45, -1.12, 0.5), At = Vector3.new(2.75, -1.95, 0.43), Radius = 0.45, Model = "Duck", Decor = { DuckBody = true, DuckHead = true, DuckBeak = true } },
	Plant = { Badge = Vector3.new(4.1, -1.72, 0.2), At = Vector3.new(3.5, -1.3, -0.22), Radius = 0.45, Model = "Plant", Parts = { LeafBlade = true, Petal = true, Stem = true, FlowerMiddle = true } },
	Lamp = { Badge = Vector3.new(-3.4, -0.02, -0.28), At = Vector3.new(-3.6, -0.9, -0.4), Radius = 0.6, Model = "Lamp", Parts = { Shade = true, Bulb = true } },
}

local function sound(name: string, pitch: number, volume: number?)
	local copy = (SoundService:WaitForChild("SFX"):WaitForChild(name) :: Sound):Clone()
	copy.PlaybackSpeed = pitch
	copy.Volume *= volume or 1
	copy.Parent = SoundService
	copy:Play()
	Debris:AddItem(copy, 3)
end

-- What a trick moves: every part with its place and size at rest.
type Piece = { Part: BasePart, Rest: CFrame, Size: Vector3, Own: boolean }
local function pieces(thing: Thing): { Piece }
	local screen = (hud.Adornee :: BasePart).CFrame
	local list: { Piece } = {}
	local function add(folder: Instance?, names: { [string]: boolean }?, own: boolean)
		for _, part in if folder then folder:GetChildren() else {} do
			if part:IsA("BasePart") and (not names or names[part.Name]) then
				table.insert(list, { Part = part, Rest = screen:ToObjectSpace(part.CFrame), Size = part.Size, Own = own })
			end
		end
	end
	add(props:FindFirstChild(thing.Model :: string), thing.Parts, true)
	if thing.Decor then
		add((hud.Adornee.Parent :: Instance):FindFirstChild("Decor"), thing.Decor, false)
	end
	return list
end

-- Plays a trick for some seconds. pose(0 to 1) says how far the thing has moved and turned, and how big it is. It always ends at rest.
local function animate(id: string, seconds: number, pose: (number) -> (CFrame, number?))
	local thing = THINGS[id]
	local list = pieces(thing)
	local home = (hud.Adornee :: BasePart).CFrame
	local middle = CFrame.new(DeskStage.Moved(id) * thing.At)
	local function place(move: CFrame, size: number)
		local now = (hud.Adornee :: BasePart).CFrame -- the pretty parts may have moved to another desk
		for _, piece in list do
			local rest = middle:Inverse() * piece.Rest
			piece.Part.Size = piece.Size * math.max(size, 0.01)
			piece.Part.CFrame = (if piece.Own then now else home) * middle * move * (rest - rest.Position + rest.Position * size)
		end
	end
	if not GuiService.ReducedMotionEnabled then
		local start = os.clock()
		while os.clock() - start < seconds do
			local move, size = pose((os.clock() - start) / seconds)
			place(move, size or 1)
			RunService.RenderStepped:Wait()
		end
	end
	place(CFrame.identity, 1)
end

local function puff(count: number)
	local steam = props:FindFirstChild("Mug") and (props :: any).Mug:FindFirstChild("Steam")
	local emitter = steam and steam:FindFirstChildOfClass("ParticleEmitter")
	if emitter then
		emitter:Emit(count)
	end
end

local lampColor = 0
local pi = math.pi
local TRICKS: { [string]: () -> () } = {
	Pet = function() -- PetClient hops and cheers, PetTalk says something
		hud:SetAttribute("PetTouched", (hud:GetAttribute("PetTouched") or 0) + 1)
		task.wait(0.8)
	end,
	Rocket = function()
		sound("RaceStart", 0.8)
		for i = 1, 6 do
			task.delay(0.45 + i * 0.09, sound, "WheelTick", 0.6 + i * 0.25, 1.5)
		end
		task.delay(2.75, sound, "BugSquash", 0.7)
		animate("Rocket", 2.8, function(t)
			if t < 0.18 then -- shaking, about to go
				return CFrame.new(math.sin(t * 400) * 0.03, 0, 0)
			elseif t < 0.5 then
				local up = (t - 0.18) / 0.32
				return CFrame.new(up * 0.5, up * up * 9, 0) * CFrame.Angles(0, up * 6, -up * 0.15)
			end
			local down = (1 - t) / 0.5 -- and softly back
			return CFrame.new(0, down * down * 6, 0) * CFrame.Angles(0, 0, math.sin(t * 25) * 0.08 * down)
		end)
	end,
	Coffee = function()
		for i = 1, 3 do
			task.delay(0.35 + i * 0.16, sound, "PetConfused", 1 + i * 0.25)
		end
		task.delay(0.9, puff, 14)
		animate("Coffee", 1.5, function(t)
			local up = math.sin(math.min(1, t * 1.15) * pi)
			return CFrame.new(0, up * 0.55, up * 0.25) * CFrame.Angles(up * 0.55, 0, 0)
		end)
	end,
	Cookie = function()
		for i = 0, 2 do
			task.delay(i * 0.32, sound, "BugSquash", 1.3 + i * 0.2)
		end
		task.delay(1.5, sound, "UnlockSuccess", 1.6, 0.5)
		animate("Cookie", 2, function(t)
			if t < 0.48 then
				local bite = math.floor(t / 0.16) + 1
				return CFrame.Angles(0, bite * 0.7, math.sin(t * 60) * 0.08), ({ 0.75, 0.5, 0.25 })[bite]
			elseif t < 0.75 then
				return CFrame.identity, 0
			end
			return CFrame.identity, TweenService:GetValue((t - 0.75) / 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end)
	end,
	Plant = function()
		for i = 1, 4 do
			task.delay(i * 0.14, sound, "WheelTick", 1 + i * 0.3, 1.5)
		end
		animate("Plant", 1.5, function(t)
			return CFrame.Angles(0, 0, math.sin(t * 18) * 0.12 * (1 - t)), 1 + math.sin(t * pi) * 0.3
		end)
	end,
	Duck = function()
		local pitch = 0.95 + math.random() * 0.15 -- never quite the same quack
		sound("Quack", pitch)
		task.delay(0.28, sound, "Quack", pitch * 0.93)
		animate("Duck", 0.9, function(t)
			return CFrame.new(0, math.sin(t * pi) * 0.55, 0) * CFrame.Angles(0, TweenService:GetValue(t, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut) * pi * 2, 0), 1 + math.sin(t * pi) * 0.12
		end)
	end,
	Lamp = function()
		sound("ButtonClick", 0.8)
		lampColor = lampColor % #LAMP_COLORS + 1
		local bulb = props:FindFirstChild("Bulb", true) :: BasePart?
		if bulb then
			local light = (bulb:FindFirstChildOfClass("PointLight") or Instance.new("PointLight")) :: PointLight
			light.Range, light.Brightness = 4, 0.7
			light.Color, bulb.Color = LAMP_COLORS[lampColor], LAMP_COLORS[lampColor]
			light.Parent = bulb
		end
		animate("Lamp", 0.7, function(t)
			return CFrame.Angles(0, 0, math.sin(t * 20) * 0.16 * (1 - t))
		end)
	end,
}

-- The keys that float over the desk
local layer = Instance.new("ScreenGui")
layer.Name = "DeskKeys"
layer.ResetOnSpawn = false
layer.IgnoreGuiInset = true
layer.DisplayOrder = -1 -- under the pet's speech bubble
layer.Parent = playerGui
local spots: { [string]: Vector2 } = {} -- where each key is on the screen
local middles: { [string]: Vector2 } = {} -- and the thing itself
local badges: { [string]: { Holder: Frame, Lip: Frame, Cap: Frame, Letter: TextLabel, Word: TextLabel, Bar: Frame, Fill: Frame, Pays: boolean } } = {}

local function badgeSize(): number
	return math.max(26, workspace.CurrentCamera.ViewportSize.Y * BADGE)
end

local held: { [string]: InputObject } = {}
local showKeys = false

-- False if the player put it away.
local function isThere(id: string): boolean
	return THINGS[id] == nil or DeskStage.Spot(id) ~= nil
end

-- Only one key shows at a time, so the desk stays tidy: the thing the mouse is near, or else a hint at one that pays.
local function pickKey(): string?
	local view = workspace.CurrentCamera.ViewportSize
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local mouse = UserInputService:GetMouseLocation()
		local best, bestFar = nil :: string?, view.Y * NEAR
		for id, spot in spots do
			local far = math.min((spot - mouse).Magnitude, (middles[id] - mouse).Magnitude)
			if far < bestFar and isThere(id) then
				best, bestFar = id, far
			end
		end
		if best then
			return best
		end
	end
	local paying = {}
	for _, item in Desk.List do
		if badges[item.Id].Pays and isThere(item.Id) then
			table.insert(paying, item.Id)
		end
	end
	return if #paying > 0 then paying[os.clock() // HINT_SECONDS % #paying + 1] else nil
end

-- A white key like on a keyboard, with one word under it.
for _, item in Desk.List do
	local holder = Instance.new("Frame")
	holder.Name = item.Id
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.BackgroundTransparency = 1
	holder.Visible = false
	holder.Parent = layer
	local function plate(color: Color3): Frame
		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = color
		frame.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.24, 0)
		corner.Parent = frame
		frame.Parent = holder
		return frame
	end
	local lip = plate(UITheme.Gold) -- the key's side; the cap sinks into it when pressed
	local outline = Instance.new("UIStroke")
	outline.Thickness = 3
	outline.Color = UITheme.Ink
	outline.Parent = lip
	local cap = plate(UITheme.Text)
	cap.Size = UDim2.fromScale(1, 0.86)
	cap.ZIndex = 2
	local letter = Kit.Text(cap, item.Key, 80, UITheme.Ink)
	letter.AnchorPoint = Vector2.new(0.5, 0.5)
	letter.Position = UDim2.fromScale(0.5, 0.5)
	letter.Size = UDim2.fromScale(0.84, 0.84)
	local word = Kit.Text(holder, item.Word, 60)
	word.AnchorPoint = Vector2.new(0.5, 0)
	word.Position = UDim2.fromScale(0.5, 1.06)
	word.Size = UDim2.fromScale(3, 0.52)
	local wordLine = Instance.new("UIStroke")
	wordLine.Thickness = 3
	wordLine.Color = UITheme.Ink
	wordLine.Parent = word
	local bar = Instance.new("Frame") -- takes the word's place while the key is held
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.fromScale(0.5, 1.14)
	bar.Size = UDim2.fromScale(1.7, 0.3)
	bar.BackgroundColor3 = UITheme.Ink
	bar.BorderSizePixel = 0
	bar.Visible = false
	bar.Parent = holder
	local barLine = Instance.new("UIStroke")
	barLine.Thickness = 3
	barLine.Color = UITheme.Text
	barLine.Parent = bar
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = UITheme.Gold
	fill.BorderSizePixel = 0
	fill.Parent = bar
	for _, part in { bar, fill } do
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = part
	end
	badges[item.Id] = { Holder = holder, Lip = lip, Cap = cap, Letter = letter, Word = word, Bar = bar, Fill = fill, Pays = false }
end

RunService.RenderStepped:Connect(function()
	local screen = hud.Adornee :: BasePart?
	if not screen then
		return
	end
	local camera = workspace.CurrentCamera
	local function look(id: string, at: Vector3, middle: Vector3)
		local center = camera:WorldToViewportPoint(middle)
		middles[id] = Vector2.new(center.X, center.Y)
		local point = camera:WorldToViewportPoint(at)
		local edge = badgeSize()
		local dock = hud:GetAttribute("DockRight") or 0 -- never behind SHOP, DESK, PASSES and TEAM
		local x = math.clamp(point.X, if dock > 0 then dock + edge * 0.8 else edge, camera.ViewportSize.X - edge)
		local y = math.clamp(point.Y, edge, camera.ViewportSize.Y - edge * 1.2) -- the word stays on the screen too
		spots[id] = Vector2.new(x, y)
		local bob = if badges[id].Lip.BackgroundColor3 == UITheme.Gold and not GuiService.ReducedMotionEnabled then math.sin(os.clock() * 3 + x) * edge * 0.05 else 0
		badges[id].Holder.Position = UDim2.fromOffset(x, y + bob)
	end
	for id, thing in THINGS do
		local moved = screen.CFrame * DeskStage.Moved(id) -- the player can move it around
		look(id, moved * thing.Badge, moved * thing.At)
	end
	local pet = workspace:FindFirstChild("DeskPet") :: Model?
	if pet then -- on its belly
		look("Pet", pet:GetPivot().Position + Vector3.new(0, -0.3 * pet:GetScale(), 0), pet:GetPivot().Position)
	end
	local picked = if showKeys then pickKey() else nil
	for id, badge in badges do
		local visible = held[id] ~= nil or (id == picked and next(held) == nil)
		if visible and not badge.Holder.Visible and not GuiService.ReducedMotionEnabled then
			local pop = badge.Holder:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
			pop.Scale = 0.5
			pop.Parent = badge.Holder
			TweenService:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
		badge.Holder.Visible = visible
	end
end)

-- An emoji or "+500" that floats up from a thing.
local function float(id: string, words: string, color: Color3, wait: number)
	task.wait(wait)
	local at, size = spots[id], badgeSize()
	if not at then
		return
	end
	local label = Kit.Text(layer, words, 100, color)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Size = UDim2.fromOffset(size * 5, size * 1.15)
	label.Position = UDim2.fromOffset(at.X, at.Y - size)
	label.ZIndex = 5
	local outline = Instance.new("UIStroke")
	outline.Thickness = 3
	outline.Color = UITheme.Ink
	outline.Parent = label
	if not GuiService.ReducedMotionEnabled then
		TweenService:Create(label, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(at.X, at.Y - size * 2.6) }):Play()
	end
	task.wait(0.9)
	TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
	TweenService:Create(outline, TweenInfo.new(0.4), { Transparency = 1 }):Play()
	Debris:AddItem(label, 0.5)
end

local function ready(item: Desk.Item): boolean
	local data = Kit.Data()
	return data ~= nil and Desk.ReadyIn(data.GiftTimes, item, workspace:GetServerTimeNow()) <= 0
end

local function refresh()
	local data = Kit.Data()
	if not data then
		return
	end
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	showKeys = data.BuildsDone >= BUILDS_FIRST and not data.Focus and not hud.BugPanel.Visible and hud:GetAttribute("WindowOpen") ~= "Desk" and hud:GetAttribute("WindowOpen") ~= "Explore" and not Kit.OnController()
	local size = badgeSize()
	for _, item in Desk.List do
		local badge, pays = badges[item.Id], ready(item)
		badge.Pays = pays
		badge.Holder.Size = UDim2.fromOffset(size, size)
		badge.Letter.Text = if touch then "👆" else item.Key
		badge.Lip.BackgroundColor3 = if pays then UITheme.Gold else UITheme.Edge
		badge.Cap.BackgroundColor3 = if pays then UITheme.Text else UITheme.Muted
		badge.Word.Text = if pays then item.Word else Kit.Clock(Desk.ReadyIn(data.GiftTimes, item, workspace:GetServerTimeNow()))
		badge.Word.TextColor3 = if pays then UITheme.Gold else UITheme.Muted
	end
end

local busy: { [string]: boolean } = {}
local function use(item: Desk.Item)
	if busy[item.Id] or not hud.Adornee then
		return
	end
	busy[item.Id] = true
	task.spawn(float, item.Id, item.Emoji, UITheme.Text, 0)
	if ready(item) then
		task.spawn(function()
			local ok, result = pcall(useDesk.InvokeServer, useDesk, item.Id)
			if ok and result.Ok then
				Kit.Rumble(Enum.HapticEffectType.GameplayExplosion)
				if result.Reward.Coins > 0 then
					hud.PayCoins:Fire(result.Reward.Coins)
				end
				float(item.Id, if result.Reward.Coins > 0 then "+" .. Rewards.Short(result.Reward.Coins) else "⚡ 2x", UITheme.Gold, 0.5)
			end
		end)
	end
	TRICKS[item.Id]()
	busy[item.Id] = nil
	refresh()
end

-- The key is down: the bar fills, and the trick starts when it is full. Letting go too early empties it.
local function hold(item: Desk.Item, input: InputObject): boolean
	if busy[item.Id] or held[item.Id] or not hud.Adornee or not isThere(item.Id) or hud:GetAttribute("WindowOpen") == "Desk" or hud:GetAttribute("WindowOpen") == "Explore" then
		return false
	end
	held[item.Id] = input
	local badge = badges[item.Id]
	refresh()
	if Kit.OnController() then
		badge.Letter.Text = "Y"
	end
	badge.Word.Visible, badge.Bar.Visible = false, true
	TweenService:Create(badge.Cap, TweenInfo.new(0.08), { Position = UDim2.fromScale(0, 0.12) }):Play()
	local start, ticks, part = os.clock(), 0, 0
	while part < 1 and held[item.Id] == input do
		part = math.min(1, (os.clock() - start) / HOLD_SECONDS)
		badge.Fill.Size = UDim2.fromScale(part, 1)
		if part * 5 >= ticks then
			ticks += 1
			sound("WheelTick", 0.9 + ticks * 0.15)
		end
		RunService.RenderStepped:Wait()
	end
	local full = part >= 1
	held[item.Id] = nil
	badge.Word.Visible, badge.Bar.Visible = true, false
	TweenService:Create(badge.Cap, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0, 0) }):Play()
	refresh()
	if full then
		task.spawn(use, item)
	else
		badge.Word.Text = "Hold!" -- until the next refresh
	end
	return full
end

local nextOne = 1
local keys: { [Enum.KeyCode]: Desk.Item } = {}
for _, item in Desk.List do
	keys[(Enum.KeyCode :: any)[item.Key]] = item
end
UserInputService.InputBegan:Connect(function(input, handled)
	if GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then
		return
	elseif input.KeyCode == Enum.KeyCode.ButtonY and not hud.BugPanel.Visible and (hud:GetAttribute("WindowOpen") or "") == "" then
		if hold(Desk.List[nextOne], input) then
			nextOne = nextOne % #Desk.List + 1
		end
	elseif handled then
		return
	elseif keys[input.KeyCode] then
		hold(keys[input.KeyCode], input)
	elseif input.UserInputType == Enum.UserInputType.Touch then
		local ray = workspace.CurrentCamera:ScreenPointToRay(input.Position.X, input.Position.Y)
		local pet = workspace:FindFirstChild("DeskPet") :: Model?
		for _, item in Desk.List do -- the pet is first: it floats in front
			local thing = THINGS[item.Id]
			local at = if thing then (hud.Adornee :: BasePart).CFrame * DeskStage.Moved(item.Id) * thing.At elseif pet then pet:GetPivot().Position else nil
			local radius = if thing then thing.Radius elseif pet then pet:GetScale() * 1.2 else 0
			if at and (ray.Origin + ray.Direction * (at - ray.Origin):Dot(ray.Direction) - at).Magnitude < radius then
				hold(item, input)
				return
			end
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	for id, start in held do
		if start == input or (input.KeyCode ~= Enum.KeyCode.Unknown and start.KeyCode == input.KeyCode) then
			held[id] = nil
		end
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	table.clear(held)
end)

Kit.OnData(refresh)
hud.BugPanel:GetPropertyChangedSignal("Visible"):Connect(refresh)
hud:GetAttributeChangedSignal("WindowOpen"):Connect(refresh)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
while true do
	task.wait(1) -- the timers, or a new window size
	refresh()
end
