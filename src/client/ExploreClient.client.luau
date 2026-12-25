--!strict
-- LOOK OUTSIDE: the camera flies past the monitor to the window (TycoonClient), and everything out there can be touched.
-- Like a museum trail: a row of "?" tiles fills up, a tap on a "?" gives a clue, and one glowing ring at a time shows what to try next.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Discoveries = require(Shared:WaitForChild("Discoveries"))
local Kit = require(Shared:WaitForChild("UIKit"))
local Looks = require(Shared:WaitForChild("Looks"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local ViewFun = require(script.Parent:WaitForChild("ViewFun"))
local discover = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Discover") :: RemoteFunction

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local layer = hud:WaitForChild("ExploreLayer") :: ScreenGui
local city = workspace:WaitForChild("CityView") :: Model
local exploreButton = hud:WaitForChild("Dock"):WaitForChild("ExploreButton") :: any

local FINGER = 48 -- pixels, the smallest thing to tap
local HINT_SECONDS = 7
local NOTE_SECONDS = 2.6

local function isOpen(): boolean
	return hud:GetAttribute("WindowOpen") == "Explore"
end

local function round(gui: Instance, part: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(part, 0)
	corner.Parent = gui
end
local function edge(gui: Instance, color: Color3, thickness: number): UIStroke
	local line = Instance.new("UIStroke")
	line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	line.Color, line.Thickness = color, thickness
	line.Parent = gui
	return line
end
local function pop(gui: GuiObject, from: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local size = (gui:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")) :: UIScale
	size.Scale = from
	size.Parent = gui
	TweenService:Create(size, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local spots = Instance.new("Frame") -- the buttons over the things in the view
spots.BackgroundTransparency = 1
spots.Size = UDim2.fromScale(1, 1)
spots.Name = "Spots" -- GamepadClient starts here
spots.Parent = layer

local trail = Instance.new("Frame")
trail.AnchorPoint = Vector2.new(0.5, 1)
trail.BackgroundColor3 = UITheme.Ink
trail.BackgroundTransparency = 0.25
trail.ZIndex = 60
trail.Parent = layer
round(trail, 0.3)
edge(trail, UITheme.Edge, 2)
local row = Instance.new("UIListLayout")
row.FillDirection = Enum.FillDirection.Horizontal
row.HorizontalAlignment = Enum.HorizontalAlignment.Center
row.VerticalAlignment = Enum.VerticalAlignment.Center
row.SortOrder = Enum.SortOrder.LayoutOrder
row.Parent = trail

local note = Instance.new("Frame") -- a clue, or what was just found
note.AnchorPoint = Vector2.new(0.5, 0)
note.BackgroundColor3 = UITheme.Text
note.Visible = false
note.ZIndex = 61
note.Parent = layer
round(note, 0.35)
local noteEdge = edge(note, UITheme.Ink, 3)
local noteText = Kit.Text(note, "", 60, UITheme.Ink)
noteText.AnchorPoint = Vector2.new(0.5, 0.5)
noteText.Position = UDim2.fromScale(0.5, 0.5)
noteText.Size = UDim2.fromScale(0.92, 0.62)
noteText.ZIndex = 62

local close = Kit.Button(layer, "X", "Stop", function()
	hud.OpenWindow:Fire("Back")
end)
close.Name = "Close"
close.ZIndex = 60

local ring = Instance.new("Frame") -- the hint
ring.AnchorPoint = Vector2.new(0.5, 0.5)
ring.BackgroundTransparency = 1
ring.Visible = false
ring.ZIndex = 40
ring.Parent = layer
round(ring, 0.5)
local ringEdge = edge(ring, UITheme.Gold, 4)
local finger = Kit.Text(ring, "👆", 60)
finger.AnchorPoint = Vector2.new(0.5, 0)
finger.Position = UDim2.fromScale(0.5, 0.62)
finger.ZIndex = 41

local notes = 0
local function say(text: string, good: boolean)
	notes += 1
	local this = notes
	noteText.Text = text
	note.BackgroundColor3 = if good then UITheme.Gold else UITheme.Text
	noteEdge.Color = UITheme.Ink
	note.Visible = true
	pop(note, 0.5)
	task.delay(NOTE_SECONDS, function()
		if notes == this then
			note.Visible = false
		end
	end)
end

type Spot = { Target: ViewFun.Target, Button: TextButton }
local shown: { Spot } = {}
local tiles: { [string]: TextButton } = {}
local view = Discoveries.Views[1]
local found: { [string]: boolean } = {} -- also what the server has not answered yet
local opened = 0

local function paintTile(item: Discoveries.Item)
	local tile = tiles[item.Id]
	local has = found[item.Id] == true
	tile.BackgroundColor3 = if has then UITheme.Gold else UITheme.Ink;
	(tile :: any).Icon.Text = if has then item.Icon else "?";
	(tile :: any).UIStroke.Color = if has then UITheme.Text else UITheme.Edge
end

local function layout()
	local screen = layer.AbsoluteSize
	local safe = GuiService:GetInsetArea(Enum.ScreenInsets.DeviceSafeInsets).Max - layer.AbsolutePosition -- it counts from below Roblox's own bar
	local count = #view.Items
	local size = math.clamp((screen.X - 60) / count - 8, 32, math.max(FINGER, screen.Y * 0.09))
	row.Padding = UDim.new(0, 7)
	for _, tile in tiles do
		tile.Size = UDim2.fromOffset(size, size)
	end
	trail.Size = UDim2.fromOffset((size + 7) * count + 15, size + 16)
	trail.Position = UDim2.fromOffset(screen.X / 2, math.min(screen.Y, safe.Y) - 12)
	local tall = math.max(40, screen.Y * 0.075)
	local button = math.clamp(screen.Y * 0.09, FINGER, 84)
	close.Size = UDim2.fromOffset(button, button)
	note.Size = UDim2.fromOffset(math.min((safe.X - screen.X / 2 - button - 28) * 2, tall * 9), tall) -- at the top, so it never covers a thing to touch
	note.Position = UDim2.fromOffset(screen.X / 2, 12)
	local corner = Vector2.new(math.min(screen.X, safe.X) - 14 - button, 12)
	close.Position = UDim2.fromOffset(corner.X + button * close.AnchorPoint.X, corner.Y + button * close.AnchorPoint.Y) -- Springy moves its anchor to the middle
end

local function onFound(id: string)
	local item: Discoveries.Item? = nil
	for _, one in view.Items do
		if one.Id == id then
			item = one
		end
	end
	if not item or found[id] then
		return
	end
	found[id] = true
	paintTile(item)
	pop(tiles[id], 1.8)
	Kit.Rumble(Enum.HapticEffectType.GameplayExplosion)
	task.spawn(function()
		local ok, result = pcall(discover.InvokeServer, discover, id)
		if not ok or not result.Ok then
			if not ok or result.Reason ~= "AlreadyClaimed" then
				found[id] = nil -- it can be found again
				paintTile(item)
				if ok and result.Reason == "NotReady" then
					say("🔒 Get this office to keep your finds!", false)
				end
			end
			return
		end
		Kit.Play("UnlockSuccess")
		say(string.format("%s %s  +%s", item.Icon, item.Name, Rewards.Short(result.Reward.Coins)), true)
		hud.PayCoins:Fire(result.Reward.Coins)
		if result.Mug then
			task.wait(NOTE_SECONDS * 0.8)
			Kit.Play("RareReveal")
			say(string.format("🏆 ALL %d FOUND! %s %s", #view.Items, Looks.Get(result.Mug).Icon, Looks.Get(result.Mug).Name:upper()), true)
		end
	end)
end

-- The picture of the thing floats up from the tap, every time.
local function float(at: Vector2, id: string)
	local icon = ""
	for _, item in view.Items do
		if item.Id == id then
			icon = item.Icon
		end
	end
	local size = math.max(40, layer.AbsoluteSize.Y * 0.075)
	local label = Kit.Text(layer, icon, 80)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Size = UDim2.fromOffset(size, size)
	label.Position = UDim2.fromOffset(at.X, at.Y - size / 2)
	label.ZIndex = 50
	if not GuiService.ReducedMotionEnabled then
		TweenService:Create(label, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(at.X, at.Y - size * 2.4) }):Play()
	end
	TweenService:Create(label, TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0.6), { TextTransparency = 1 }):Play()
	Debris:AddItem(label, 1)
end

local function clear()
	for _, spot in shown do
		spot.Button:Destroy()
	end
	table.clear(shown)
	for _, tile in tiles do
		tile:Destroy()
	end
	table.clear(tiles)
	ring.Visible = false
	note.Visible = false
end

local function open()
	clear()
	local data = Kit.Data()
	view = Discoveries.ViewFor(city:GetAttribute("View") or data.EquippedLooks.City) -- in a friend's startup it is their window
	found = table.clone(data.Discoveries)
	opened = os.clock()
	for i, item in view.Items do
		local tile = Instance.new("TextButton")
		tile.Name = item.Id
		tile.Text = ""
		tile.AutoButtonColor = false
		tile.LayoutOrder = i
		tile.ZIndex = 61
		tile.Parent = trail
		round(tile, 0.25)
		edge(tile, UITheme.Edge, 2)
		local icon = Kit.Text(tile, "?", 60)
		icon.Name = "Icon"
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Size = UDim2.fromScale(0.74, 0.74)
		icon.ZIndex = 62
		tiles[item.Id] = tile
		paintTile(item)
		tile.Activated:Connect(function()
			Kit.Play("ButtonClick")
			pop(tile, 0.8)
			say(if found[item.Id] then item.Icon .. " " .. item.Name else "💡 " .. item.Clue, false)
		end)
	end
	layout()
	for _, target in ViewFun.Targets(view.Id, city) do
		local button = Instance.new("TextButton")
		button.Name = target.Id
		button.Text = ""
		button.BackgroundTransparency = 1
		button.AnchorPoint = Vector2.new(0.5, 0.5)
		button.Visible = false
		button.Parent = spots
		round(button, 0.5)
		local glow = edge(button, UITheme.Text, 3) -- the mouse or the controller is on it
		glow.Enabled = false
		button.MouseEnter:Connect(function()
			glow.Enabled = true
		end)
		button.MouseLeave:Connect(function()
			glow.Enabled = false
		end)
		button.Activated:Connect(function()
			float(button.AbsolutePosition + button.AbsoluteSize / 2 - layer.AbsolutePosition, target.Id)
			target.Tap(onFound)
		end)
		table.insert(shown, { Target = target, Button = button })
	end
	say(if Discoveries.Count(found, view) == #view.Items then "🏆 You found everything here!" else "👆 TOUCH ANYTHING", false)
end

RunService.RenderStepped:Connect(function()
	if not layer.Enabled then
		return
	end
	local camera = workspace.CurrentCamera
	local screen = camera.ViewportSize
	local perStud = screen.Y / 2 / math.tan(math.rad(camera.FieldOfView / 2))
	local hint: Spot? = nil
	local toTry = {}
	for _, spot in shown do
		local at = camera:WorldToViewportPoint(spot.Target.At())
		local size = math.max(FINGER, spot.Target.Size * perStud / math.max(at.Z, 1))
		if spot.Target.Id == "Music" then
			size = math.max(26, spot.Target.Size * perStud / math.max(at.Z, 1)) -- the keys are next to each other
		end
		local inside = at.Z > 0 and at.X > 0 and at.X < screen.X and at.Y > 0 and at.Y < screen.Y - trail.AbsoluteSize.Y - 12
		spot.Button.Visible = inside
		spot.Button.Position = UDim2.fromOffset(at.X, at.Y)
		spot.Button.Size = UDim2.fromOffset(size, if spot.Target.Id == "Music" then size * 2.4 else size)
		spot.Button.ZIndex = if spot.Target.Id == "Music" then 36 else math.clamp(35 - at.Z // 4, 1, 35) -- the closest one gets the tap, but no car steals a note
		if inside and not found[spot.Target.Id] and at.X > size / 2 and at.X < screen.X - size / 2 then
			table.insert(toTry, spot)
		end
	end
	local since = os.clock() - opened
	if since > 1.5 and #toTry > 0 then
		-- One thing at a time, and the same one for a while, even while others drive in and out.
		local wanted = view.Items[since // HINT_SECONDS % #view.Items + 1].Id
		for _, spot in toTry do
			if spot.Target.Id == wanted then
				hint = spot
				break
			end
		end
		hint = hint or toTry[1]
	end
	ring.Visible = hint ~= nil and not note.Visible
	if hint then
		local pulse = if GuiService.ReducedMotionEnabled then 0 else math.sin(os.clock() * 4) * 0.08
		local size = math.min(hint.Button.Size.X.Offset, screen.Y * 0.3) * (1.1 + pulse)
		ring.Position = hint.Button.Position
		ring.Size = UDim2.fromOffset(size, size)
		ringEdge.Transparency = 0.15
		local wide = math.max(34, screen.Y * 0.06)
		finger.Size = UDim2.fromOffset(wide, wide)
	end
end)

local function refresh()
	local want = isOpen() and Kit.Data() ~= nil
	if want ~= layer.Enabled then
		layer.Enabled = want
		if want then
			open()
		else
			clear()
		end
	end
end
hud:GetAttributeChangedSignal("WindowOpen"):Connect(refresh)
city:GetAttributeChangedSignal("View"):Connect(function()
	if layer.Enabled then
		open()
	end
end)
layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

-- The green dot on EXPLORE: this window still has something to find.
local dot = hud.SideLeft.StreakPanel.ReadyDot:Clone() :: Frame
dot.Parent = exploreButton
Kit.OnData(function(data)
	local now = Discoveries.ViewFor(data.EquippedLooks.City)
	dot.Visible = Discoveries.Count(data.Discoveries, now) < #now.Items
	refresh()
end)
exploreButton.Activated:Connect(function()
	hud.OpenWindow:Fire("Explore")
end)
