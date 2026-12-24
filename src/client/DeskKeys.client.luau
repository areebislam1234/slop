--!strict
-- Play with the desk: a key for each thing on it (Shared.Desk). Press it and the thing does its trick; when its key glows, it also pays a little.
-- Phones tap the thing itself, controllers press Y for the next one. Show only: the server decides what is paid.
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
local useDesk = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("UseDesk") :: RemoteFunction

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local hud = playerGui:WaitForChild("TycoonHUD") :: any
local props = workspace:WaitForChild("DeskProps") :: Model -- DeskDecor's; it moves with the desk the player looks at

local BUILDS_FIRST = 3 -- the keys show up after this many builds, so the first minute stays simple
local BADGE = 0.052 -- of the screen's height
local LAMP_COLORS = { Color3.fromHex("ff6fc4"), Color3.fromHex("35e6ff"), Color3.fromHex("7de04a"), Color3.fromHex("ffd23f") }

-- Everything is measured from the middle of the monitor's screen. Badge: where the key floats. At: its middle, for tapping and for growing.
-- Model and Parts: what moves, from DeskProps (all its parts without Parts) and from the desk's own Decor.
type Thing = { Badge: Vector3, At: Vector3, Radius: number, Model: string?, Parts: { [string]: boolean }?, Decor: { [string]: boolean }? }
local THINGS: { [string]: Thing } = {
	Rocket = { Badge = Vector3.new(-4.45, -0.42, -0.4), At = Vector3.new(-4.45, -1.05, -0.4), Radius = 0.45, Model = "Books", Parts = { Rocket = true, RocketNose = true, RocketWindow = true, Fin = true, Fire = true } },
	Coffee = { Badge = Vector3.new(-2.5, -0.98, 0.43), At = Vector3.new(-2.55, -1.6, 0.43), Radius = 0.5, Model = "Mug", Decor = { Mug = true } },
	Cookie = { Badge = Vector3.new(-1.72, -1.62, 0.62), At = Vector3.new(-1.72, -1.9, 0.62), Radius = 0.3, Model = "Extras", Parts = { Cookie = true, Chip = true } },
	Duck = { Badge = Vector3.new(2.45, -1.12, 0.5), At = Vector3.new(2.75, -1.95, 0.43), Radius = 0.45, Model = "Duck", Decor = { DuckBody = true, DuckHead = true, DuckBeak = true } },
	Plant = { Badge = Vector3.new(3.85, -1.5, 0.2), At = Vector3.new(3.5, -1.3, -0.22), Radius = 0.45, Model = "Plant", Parts = { LeafBlade = true, Petal = true, Stem = true, FlowerMiddle = true } },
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
	local middle = CFrame.new(thing.At)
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
		sound("PetVoice", 1.15, 1.2)
		task.delay(0.22, sound, "PetVoice", 0.95, 1.2)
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
local badges: { [string]: { Label: TextLabel, Stroke: UIStroke } } = {}

local function badgeSize(): number
	return math.max(26, workspace.CurrentCamera.ViewportSize.Y * BADGE)
end

for _, item in Desk.List do
	local label = Kit.Text(layer, item.Key, 60)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Visible = false
	label.BackgroundTransparency = 0
	label.BackgroundColor3 = UITheme.Ink
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.28, 0)
	corner.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = 3
	stroke.Parent = label
	badges[item.Id] = { Label = label, Stroke = stroke }
end

RunService.RenderStepped:Connect(function()
	local screen = hud.Adornee :: BasePart?
	if not screen then
		return
	end
	local camera = workspace.CurrentCamera
	local function look(id: string, at: Vector3)
		local point = camera:WorldToViewportPoint(at)
		spots[id] = Vector2.new(point.X, point.Y)
		badges[id].Label.Position = UDim2.fromOffset(point.X, point.Y)
	end
	for id, thing in THINGS do
		look(id, screen.CFrame * thing.Badge)
	end
	local pet = workspace:FindFirstChild("DeskPet") :: Model?
	if pet then -- on its side, toward the monitor
		local scale = pet:GetScale()
		look("Pet", pet:GetPivot().Position + screen.CFrame.RightVector * -1.15 * scale + Vector3.new(0, 1.15 * scale, 0))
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
	local show = data.BuildsDone >= BUILDS_FIRST and not data.Focus and not hud.BugPanel.Visible and not Kit.OnController()
	local size = badgeSize()
	for _, item in Desk.List do
		local badge, pays = badges[item.Id], ready(item)
		badge.Label.Visible = show and (pays or not touch) -- on a phone it only says "tap me"
		badge.Label.Size = UDim2.fromOffset(size, size)
		badge.Label.Text = if touch then "👆" else item.Key
		badge.Label.TextColor3 = if pays then UITheme.Gold else UITheme.Muted
		badge.Label.TextTransparency = if pays then 0 else 0.35
		badge.Label.BackgroundTransparency = if pays then 0.05 else 0.5
		badge.Stroke.Color = if pays then UITheme.Gold else UITheme.Edge
		badge.Stroke.Transparency = if pays then 0 else 0.6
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

local nextOne = 0
local keys: { [Enum.KeyCode]: Desk.Item } = {}
for _, item in Desk.List do
	keys[(Enum.KeyCode :: any)[item.Key]] = item
end
UserInputService.InputBegan:Connect(function(input, handled)
	if GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then
		return
	elseif input.KeyCode == Enum.KeyCode.ButtonY and not hud.BugPanel.Visible and (hud:GetAttribute("WindowOpen") or "") == "" then
		nextOne = nextOne % #Desk.List + 1
		use(Desk.List[nextOne])
	elseif handled then
		return
	elseif keys[input.KeyCode] then
		use(keys[input.KeyCode])
	elseif input.UserInputType == Enum.UserInputType.Touch then
		local ray = workspace.CurrentCamera:ScreenPointToRay(input.Position.X, input.Position.Y)
		local pet = workspace:FindFirstChild("DeskPet") :: Model?
		for _, item in Desk.List do -- the pet is first: it floats in front
			local thing = THINGS[item.Id]
			local at = if thing then (hud.Adornee :: BasePart).CFrame * thing.At elseif pet then pet:GetPivot().Position else nil
			local radius = if thing then thing.Radius elseif pet then pet:GetScale() * 1.2 else 0
			if at and (ray.Origin + ray.Direction * (at - ray.Origin):Dot(ray.Direction) - at).Magnitude < radius then
				use(item)
				return
			end
		end
	end
end)

Kit.OnData(refresh)
hud.BugPanel:GetPropertyChangedSignal("Visible"):Connect(refresh)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
while true do
	task.wait(2) -- a timer that ran out, or a new window size
	refresh()
end
