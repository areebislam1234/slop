--!strict
-- The DESK window: a shop with pictures on the monitor, while the desk around it can be decorated. The camera steps back (TycoonClient).
-- Tap a thing on the desk to pick it, drag it to move it, and use the two buttons above it to turn it or put it away.
-- Controller: right stick moves the picked thing, X turns it, Y puts it away.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DeskItems = require(Shared:WaitForChild("DeskItems"))
local DeskModels = require(Shared:WaitForChild("DeskModels"))
local DeskStage = require(script.Parent:WaitForChild("DeskStage"))
local Kit = require(Shared:WaitForChild("UIKit"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local moveRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("MoveDeskItem") :: RemoteFunction

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local hud = playerGui:WaitForChild("TycoonHUD") :: any
local body = hud:WaitForChild("DeskWindow"):WaitForChild("Body") :: Frame
local list = body:WaitForChild("List") :: ScrollingFrame
local COLUMNS = 5
local STICK_SPEED = 3 -- studs a second
local SAVE_WAIT = 0.4 -- after a controller stops moving a thing

local function corner(gui: Instance, pixels: number)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, pixels)
	round.Parent = gui
end
local function isOpen(): boolean
	return hud:GetAttribute("WindowOpen") == "Desk"
end

-- What is picked on the desk
local picked: string? = nil
local dragging: InputObject? = nil
local ring = Instance.new("Part")
ring.Name = "PickRing"
ring.Shape = Enum.PartType.Cylinder
ring.Material = Enum.Material.Neon
ring.Color = UITheme.Neon
ring.Transparency = 0.35
ring.Anchored = true
ring.CanCollide = false
ring.CanQuery = false
ring.CanTouch = false
ring.CastShadow = false

local layer = Instance.new("ScreenGui")
layer.Name = "DeskEdit"
layer.ResetOnSpawn = false
layer.IgnoreGuiInset = true
layer.DisplayOrder = 3
layer.Enabled = false
layer.Parent = playerGui
local tools = Instance.new("Frame")
tools.BackgroundTransparency = 1
tools.AnchorPoint = Vector2.new(0.5, 1)
tools.Visible = false
tools.Parent = layer
local hint = Kit.Text(layer, "👆 DRAG YOUR THINGS!", 60)
hint.AnchorPoint = Vector2.new(0.5, 1)
hint.Position = UDim2.fromScale(0.5, 0.985)
hint.Size = UDim2.fromScale(0.5, 0.055)
local hintLine = Instance.new("UIStroke")
hintLine.Thickness = 3
hintLine.Color = UITheme.Ink
hintLine.Parent = hint

local function stopPicking()
	picked, dragging = nil, nil
	tools.Visible = false
	ring.Parent = nil
end

local function send(id: string, spot: DeskItems.Spot)
	local ok, result = pcall(moveRemote.InvokeServer, moveRemote, { Id = id, X = spot.X, Z = spot.Z, Turn = spot.Turn, Away = spot.Away })
	if not ok or not result.Ok then
		Kit.Play("LockedBump")
	end
	if dragging == nil or picked ~= id then
		DeskStage.Hold(id, nil, 0) -- the save is here now, or it was refused
	end
end

local function pick(id: string)
	if picked ~= id then
		Kit.Play("GamePopUp")
	end
	picked = id
	local item = DeskItems.Find(id) :: DeskItems.Item
	ring.Size = Vector3.new(0.03, (item.R :: number) * 2.3, (item.R :: number) * 2.3)
	ring.Parent = workspace
	tools.Visible = true
end

local function turn()
	local spot = picked and DeskStage.Spot(picked)
	if not picked or not spot then
		return
	end
	Kit.Play("WheelTick", 1.3)
	local new = { X = spot.X, Z = spot.Z, Turn = (spot.Turn + (if spot.X > 0 then -1 else 1)) % DeskItems.Turns } -- toward the player first
	DeskStage.Hold(picked, new, 0)
	send(picked, new)
end
local function putAway()
	local id = picked
	local spot = id and DeskStage.Spot(id)
	if not id or not spot then
		return
	end
	Kit.Play("Whiff")
	local new = { X = spot.X, Z = spot.Z, Turn = spot.Turn, Away = true }
	stopPicking()
	DeskStage.Hold(id, new, 0)
	send(id, new)
end
for i, info in { { "🔄", "Go", turn }, { "🗑️", "Stop", putAway } } :: { any } do
	local button = Kit.Button(tools, info[1], info[2], info[3])
	button.Position = UDim2.fromScale((i - 1) * 0.52, 0)
	button.Size = UDim2.fromScale(0.48, 1)
end

-- The windows' pictures
local tiles: { { Item: DeskItems.Item, Refresh: (any) -> () } } = {}
local shownKind = DeskItems.Kinds[1].Id

local function use(item: DeskItems.Item, tile: GuiObject)
	local data = Kit.Data()
	local owned = DeskItems.Owns(data.DeskOwned, item)
	if owned and not item.Colors and DeskStage.Spot(item.Id) then
		pick(item.Id)
	elseif not owned and data.VibeCoin < item.Cost then
		Kit.Refuse("NotEnoughVibeCoin", item.Cost)
	elseif Kit.Ask("UseDeskItem", item.Id) then
		if owned then
			Kit.Play("GamePopUp")
		else
			Kit.Win(string.format("%s %s IS YOURS!", if item.Colors then item.Icon else "🎉", item.Name:upper()), tile)
		end
		if not item.Colors then
			task.wait(0.1) -- the save arrives first
			if DeskStage.Spot(item.Id) and isOpen() then
				pick(item.Id)
			end
		end
	end
end

local function fill()
	Kit.Clear(list)
	tiles = {}
	local order = 0
	for _, item in DeskItems.List do
		if item.Kind ~= shownKind then
			continue
		end
		order += 1
		local tile = Instance.new("TextButton")
		tile.Name = item.Id
		tile.Text = ""
		tile.AutoButtonColor = false
		tile.LayoutOrder = order
		corner(tile, 14)
		Kit.Paint(tile, UITheme.Button("Off"))
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = tile
		local picture = Instance.new("Frame")
		picture.AnchorPoint = Vector2.new(0.5, 0)
		picture.Position = UDim2.new(0.5, 0, 0, 6)
		picture.Size = UDim2.new(1, -12, 1, -70)
		picture.BackgroundTransparency = 1
		picture.ZIndex = 2
		picture.Parent = tile
		if item.Colors then -- its color, with a picture on it
			picture.BackgroundTransparency = 0
			corner(picture, 10)
			local colors = item.Colors
			Kit.Paint(picture, if #colors > 1 then ColorSequence.new(colors[1], colors[2]) elseif #colors == 1 then ColorSequence.new(colors[1]) else UITheme.Glass)
		end
		if item.Colors or not DeskModels.Show(picture, item.Id) then
			local icon = Kit.Text(picture, item.Icon, 64)
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.Position = UDim2.fromScale(0.5, 0.5)
			icon.Size = UDim2.fromScale(0.8, 0.8)
			icon.ZIndex = 3
		end
		local name = Kit.Text(tile, item.Name, 24)
		name.AnchorPoint = Vector2.new(0.5, 1)
		name.Position = UDim2.new(0.5, 0, 1, -40)
		name.Size = UDim2.new(0.92, 0, 0, 24)
		name.ZIndex = 3
		local price = Instance.new("Frame")
		price.AnchorPoint = Vector2.new(0.5, 1)
		price.Position = UDim2.new(0.5, 0, 1, -6)
		price.Size = UDim2.new(1, -14, 0, 32)
		price.ZIndex = 2
		corner(price, 10)
		price.Parent = tile
		local words = Kit.Text(price, "", 26)
		words.AnchorPoint = Vector2.new(0.5, 0.5)
		words.Position = UDim2.fromScale(0.5, 0.47)
		words.Size = UDim2.fromScale(0.92, 0.8)
		words.ZIndex = 3
		Kit.Springy(tile)
		tile.Activated:Connect(function()
			use(item, tile)
		end)
		tile.Parent = list
		table.insert(tiles, {
			Item = item,
			Refresh = function(data)
				local owned = DeskItems.Owns(data.DeskOwned, item)
				local on = if item.Colors then data.DeskPaint[item.Kind] == item.Id else DeskStage.Spot(item.Id) ~= nil
				words.Text = if not owned then Rewards.Short(item.Cost) elseif not on then (if item.Colors then "USE" else "PLACE") elseif item.Colors then "ON" else "MOVE"
				Kit.Paint(price, UITheme.Button(if not owned then (if data.VibeCoin >= item.Cost then "Reward" else "Off") elseif on then "Off" else "Go"))
				stroke.Color = if on then UITheme.Good else UITheme.Edge
				stroke.Thickness = if on then 4 else 2
			end,
		})
	end
	list.CanvasPosition = Vector2.zero
end
local function refresh()
	local data = Kit.Data()
	if data and isOpen() then
		for _, tile in tiles do
			tile.Refresh(data)
		end
	end
end

-- A tab for each category, over the list
local tabs: { [string]: TextButton } = {}
local strip = Instance.new("Frame")
strip.Name = "Kinds"
strip.BackgroundTransparency = 1
strip.Size = UDim2.new(1, 0, 0, 80)
strip.Parent = body
local function show(kind: string)
	shownKind = kind
	for id, tab in tabs do
		Kit.Paint(tab, if id == kind then UITheme.Header("Choose") else UITheme.Button("Off"))
	end
	fill()
	refresh()
end
for i, kind in DeskItems.Kinds do
	local tab = Kit.Button(strip, "", "Off", function()
		Kit.Play("ButtonClick")
		show(kind.Id)
	end)
	tab.Position = UDim2.new((i - 1) / #DeskItems.Kinds, 3, 0, 2)
	tab.Size = UDim2.new(1 / #DeskItems.Kinds, -6, 1, -6)
	local icon = Kit.Text(tab, kind.Icon, 44)
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.Position = UDim2.new(0.5, 0, 0, 5)
	icon.Size = UDim2.new(1, 0, 0, 40)
	icon.ZIndex = 4
	local name = Kit.Text(tab, kind.Name, 20)
	name.AnchorPoint = Vector2.new(0.5, 1)
	name.Position = UDim2.new(0.5, 0, 1, -7)
	name.Size = UDim2.new(0.94, 0, 0, 20)
	name.ZIndex = 4
	tabs[kind.Id] = tab
end
list.Position = UDim2.fromOffset(0, 88)
list.Size = UDim2.new(1, 0, 1, -88)
local layout = list:FindFirstChildOfClass("UIListLayout")
if layout then
	layout:Destroy()
end
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(1 / COLUMNS, -12, 0, 136)
grid.CellPadding = UDim2.fromOffset(12, 10)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = list

-- Where the mouse or finger points on the desk, from the monitor's middle
local function onDesk(position: Vector3): (Vector3?, Ray?)
	local screen = hud.Adornee :: BasePart?
	if not screen then
		return nil, nil
	end
	local ray = workspace.CurrentCamera:ScreenPointToRay(position.X, position.Y)
	local origin, way = screen.CFrame:PointToObjectSpace(ray.Origin), screen.CFrame:VectorToObjectSpace(ray.Direction)
	local at = if way.Y < -0.01 then origin + way * ((DeskItems.Top - origin.Y) / way.Y) else nil
	return at, Ray.new(origin, way)
end

local grab = Vector3.zero
local function hold(position: Vector3)
	local at = onDesk(position)
	local id = picked
	local spot = id and DeskStage.Spot(id)
	if at and id and spot then
		local x, z = DeskItems.Clamp(DeskItems.Find(id) :: DeskItems.Item, at.X + grab.X, at.Z + grab.Z)
		DeskStage.Hold(id, { X = x, Z = z, Turn = spot.Turn }, 0.16)
	end
end

UserInputService.InputBegan:Connect(function(input, handled)
	if not isOpen() or GuiService.MenuIsOpen then
		return
	elseif input.KeyCode == Enum.KeyCode.ButtonX then
		turn()
		return
	elseif input.KeyCode == Enum.KeyCode.ButtonY then
		putAway()
		return
	elseif handled or (input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch) then
		return
	end
	local at, ray = onDesk(input.Position)
	if not ray then
		return
	end
	local best, bestFar = nil :: string?, math.huge
	for _, item in DeskItems.List do
		local spot = if item.R then DeskStage.Spot(item.Id) else nil
		if spot then
			local tall = item.H :: number
			for _, up in { 0.15, 0.5, 0.85 } do -- three balls on top of each other are close enough to its shape
				local middle = Vector3.new(spot.X, DeskItems.Top + tall * up, spot.Z)
				local far = (middle - ray.Origin):Dot(ray.Direction)
				local miss = (ray.Origin + ray.Direction * far - middle).Magnitude
				if miss < math.max(item.R :: number, tall * 0.2) + 0.06 and far < bestFar then
					best, bestFar = item.Id, far
				end
			end
		end
	end
	if not best then
		stopPicking()
		return
	end
	pick(best)
	hint.Visible = false
	local spot = DeskStage.Spot(best) :: DeskItems.Spot
	grab = if at then Vector3.new(spot.X - at.X, 0, spot.Z - at.Z) else Vector3.zero
	dragging = input
end)
UserInputService.InputChanged:Connect(function(input)
	if dragging and (input == dragging or (input.UserInputType == Enum.UserInputType.MouseMovement and dragging.UserInputType == Enum.UserInputType.MouseButton1)) then
		hold(input.Position)
	end
end)
local function letGo()
	local id = picked
	dragging = nil
	local spot = id and DeskStage.Spot(id)
	local saved = id and (Kit.Data().DeskSpots[id] or (DeskItems.Find(id) :: DeskItems.Item).Home)
	if id and spot then
		DeskStage.Hold(id, spot, 0)
		if saved and (saved.X ~= spot.X or saved.Z ~= spot.Z) then
			Kit.Play("ButtonClick", 0.7)
			send(id, spot)
		end
	end
end
UserInputService.InputEnded:Connect(function(input)
	if input == dragging then
		letGo()
	end
end)

-- The ring and the buttons stay with the picked thing, and the right stick moves it.
local stickMoved = 0
RunService.RenderStepped:Connect(function(dt)
	local id = picked
	if not id then
		return
	end
	local screen, spot = hud.Adornee :: BasePart?, DeskStage.Spot(id)
	if not screen or not spot or not isOpen() then
		stopPicking()
		return
	end
	if Kit.OnController() then
		for _, input in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
			if input.KeyCode == Enum.KeyCode.Thumbstick2 and input.Position.Magnitude > 0.2 then
				local push = input.Position * STICK_SPEED * dt
				-- Over the monitor's side in one jump, because nothing can stand in the middle.
				local item = DeskItems.Find(id) :: DeskItems.Item
				local wanted = spot.X + push.X
				if math.abs(wanted) < math.abs(DeskItems.Clamp(item, spot.X, spot.Z)) and math.abs(input.Position.X) > 0.95 and math.abs(spot.X) <= 3 then
					wanted = -spot.X
				end
				local x, z = DeskItems.Clamp(item, wanted, spot.Z - push.Y)
				spot = { X = x, Z = z, Turn = spot.Turn }
				DeskStage.Hold(id, spot, 0.16)
				stickMoved = os.clock()
			end
		end
		if stickMoved > 0 and os.clock() - stickMoved > SAVE_WAIT then
			stickMoved = 0
			letGo()
		end
	end
	local item = DeskItems.Find(id) :: DeskItems.Item
	ring.CFrame = screen.CFrame * CFrame.new(spot.X, DeskItems.Top + 0.02, spot.Z) * CFrame.Angles(0, 0, math.pi / 2)
	local camera = workspace.CurrentCamera
	local view = camera.ViewportSize
	local size = math.max(46, view.Y * 0.075)
	local top = camera:WorldToViewportPoint(screen.CFrame * Vector3.new(spot.X, DeskItems.Top + (item.H :: number) + 0.15, spot.Z))
	tools.Size = UDim2.fromOffset(size * 2.15, size)
	tools.Position = UDim2.fromOffset(math.clamp(top.X, size * 1.2, view.X - size * 1.2), math.clamp(top.Y, size * 1.2, view.Y - 6))
end)

hud:GetAttributeChangedSignal("WindowOpen"):Connect(function()
	layer.Enabled = isOpen()
	if isOpen() then
		hint.Visible = true
		show(shownKind)
	else
		stopPicking()
		Kit.Clear(list) -- the little 3D pictures cost something
		tiles = {}
	end
end)
DeskStage.OnChange(refresh)
Kit.OnData(refresh)
