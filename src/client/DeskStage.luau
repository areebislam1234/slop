--!strict
-- Puts the desk shop's things and paints on the desk the player looks at, their own or the one they visit.
-- DeskShop moves things with it, DeskKeys asks where a thing went.
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DeskItems = require(Shared:WaitForChild("DeskItems"))
local DeskModels = require(Shared:WaitForChild("DeskModels"))
local Kit = require(Shared:WaitForChild("UIKit"))

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local props = workspace:WaitForChild("DeskProps") :: any -- DeskDecor's; it moves with the desk the player looks at

local AWAY = CFrame.new(0, -80, 0) -- far under the floor
local DROP_SECONDS = 0.45

local DeskStage = {}

-- The things that were there before the shop: which parts of DeskProps and of the desk's own Decor each one is made of.
local BUILT_IN: { [string]: { Models: { string }, Extras: { [string]: boolean }?, Decor: { [string]: boolean }? } } = {
	Rocket = { Models = { "Books" } },
	Coffee = { Models = { "Mug" }, Extras = { Coaster = true }, Decor = { Mug = true } },
	Cookie = { Models = {}, Extras = { Cookie = true, Chip = true, Plate = true } },
	Duck = { Models = { "Duck" }, Decor = { DuckBody = true, DuckHead = true, DuckBeak = true } },
	Plant = { Models = { "Plant" }, Decor = { Pot = true } },
	Lamp = { Models = { "Lamp" }, Decor = { LampBase = true } },
}

type Piece = { Part: BasePart, Rest: CFrame }
local pieces: { [string]: { Piece } } = {}
local colorAtRest: { [BasePart]: Color3 } = {}
do
	local home = props:GetPivot()
	local function add(id: string, part: BasePart)
		table.insert(pieces[id], { Part = part, Rest = home:ToObjectSpace(part.CFrame) })
	end
	for id, thing in BUILT_IN do
		pieces[id] = {}
		for _, name in thing.Models do
			for _, part in props:WaitForChild(name):GetChildren() do
				if part:IsA("BasePart") then
					add(id, part)
				end
			end
		end
		if thing.Extras then
			for _, part in props:WaitForChild("Extras"):GetChildren() do
				if thing.Extras[part.Name] then
					add(id, part)
				end
			end
		end
	end
	for _, name in { "Keys", "Extras" } do
		for _, part in props:WaitForChild(name):GetChildren() do
			if part:IsA("BasePart") then
				colorAtRest[part] = part.Color
			end
		end
	end
end
local decorRest: { [BasePart]: CFrame } = {} -- the desk's own parts, for each desk that was looked at

local folder = Instance.new("Folder")
folder.Name = "DeskThings"
folder.Parent = workspace
local models: { [string]: Model } = {}

type Layout = { DeskOwned: { [string]: boolean }, DeskPaint: { [string]: string }, DeskSpots: { [string]: DeskItems.Spot } }
local layout: Layout = { DeskOwned = {}, DeskPaint = DeskItems.Start, DeskSpots = {} }
local dragged: { [string]: DeskItems.Spot } = {} -- where the player holds a thing, until the server has it
local shownFor: number? = nil
local stage = 0

-- Where a thing of this layout stands now, or nil if it isn't on the desk.
function DeskStage.Spot(id: string): DeskItems.Spot?
	local item = DeskItems.Find(id)
	if not item or item.Colors or not DeskItems.Owns(layout.DeskOwned, item) then
		return nil
	end
	local held = dragged[id]
	if held then
		return if held.Away then nil else held
	end
	return DeskItems.SpotOf(layout.DeskSpots, item)
end

-- How far a built-in thing moved from where it started, measured from the monitor's middle.
function DeskStage.Moved(id: string): CFrame
	local item, spot = DeskItems.Find(id), DeskStage.Spot(id)
	if not spot then
		return AWAY
	end
	local home = (item :: DeskItems.Item).Home :: DeskItems.Spot
	return CFrame.new(spot.X, 0, spot.Z) * CFrame.Angles(0, spot.Turn * math.pi * 2 / DeskItems.Turns, 0) * CFrame.new(-home.X, 0, -home.Z)
end

local function place(id: string, lift: number)
	local screen = hud.Adornee :: BasePart?
	if not screen then
		return
	end
	if BUILT_IN[id] then
		local at = screen.CFrame * CFrame.new(0, lift, 0) * DeskStage.Moved(id)
		for _, piece in pieces[id] do
			piece.Part.CFrame = at * piece.Rest
		end
		local names, decor = BUILT_IN[id].Decor, (screen.Parent :: Instance):FindFirstChild("Decor")
		for _, part in if names and decor then decor:GetChildren() else {} do
			if (names :: any)[part.Name] and part:IsA("BasePart") then
				decorRest[part] = decorRest[part] or screen.CFrame:ToObjectSpace(part.CFrame)
				part.CFrame = at * decorRest[part]
			end
		end
	elseif models[id] then
		local spot = DeskStage.Spot(id)
		if spot then
			models[id]:PivotTo(screen.CFrame * CFrame.new(spot.X, DeskItems.Top + lift, spot.Z) * CFrame.Angles(0, spot.Turn * math.pi * 2 / DeskItems.Turns, 0))
		end
	end
end

-- Falls onto the desk with a little bounce.
local function drop(id: string)
	if GuiService.ReducedMotionEnabled then
		place(id, 0)
		return
	end
	local mine, start = stage, os.clock()
	while mine == stage or models[id] do
		local t = math.min((os.clock() - start) / DROP_SECONDS, 1)
		place(id, 1.1 * (1 - TweenService:GetValue(t, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)))
		if t >= 1 then
			return
		end
		RunService.RenderStepped:Wait()
	end
end

-- The mouse pad's pictures
local function drawPad(mat: BasePart, item: DeskItems.Item)
	local old = mat:FindFirstChild("Pattern")
	if old then
		old:Destroy()
	end
	if item.Id == DeskItems.Start.Pad then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Pattern"
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 100
	gui.LightInfluence = 0
	for i, at in { Vector2.new(0.05, 0.82), Vector2.new(0.17, 0.9), Vector2.new(0.3, 0.86), Vector2.new(0.68, 0.24), Vector2.new(0.68, 0.72), Vector2.new(0.95, 0.24), Vector2.new(0.95, 0.72), Vector2.new(0.81, 0.86) } do
		local picture = Kit.Text(gui, item.Icon, 80)
		picture.AnchorPoint = Vector2.new(0.5, 0.5)
		picture.Position = UDim2.fromScale(at.X, at.Y)
		picture.Size = UDim2.fromOffset(38, 38)
		picture.Rotation = i * 37 % 50 - 25
	end
	gui.Parent = mat
end

local lastPad = ""
local function paint()
	local function on(kind: string): DeskItems.Item
		return DeskItems.Find(layout.DeskPaint[kind]) or DeskItems.Find(DeskItems.Start[kind]) :: any
	end
	local extras = props.Extras
	local function color(name: string, new: Color3?)
		local part = extras:FindFirstChild(name) :: BasePart
		part.Color = new or colorAtRest[part]
	end
	local pad = on("Pad")
	local colors = pad.Colors :: { Color3 }
	color("Mat", colors[1])
	color("MatEdge", colors[2])
	local decor = hud.Adornee.Parent:FindFirstChild("Decor")
	local small = decor and decor:FindFirstChild("MousePad") -- the desk upgrade's own little pad
	if small then
		small.Transparency = if pad.Id == DeskItems.Start.Pad then 0 else 1
	end
	if lastPad ~= pad.Id then
		lastPad = pad.Id
		drawPad(extras.Mat, pad)
	end
	colors = on("Mouse").Colors :: { Color3 }
	color("MouseBody", colors[1])
	for _, name in { "MouseWheel", "MouseGlow", "MouseLine" } do
		color(name, colors[2])
	end
	colors = on("Keys").Colors :: { Color3 }
	color("KeyGlow", colors[1])
	for i, key in props.Keys:GetChildren() do
		key.Color = if #colors > 1 then colors[2 + i % (#colors - 1)] else colorAtRest[key]
	end
	local monitor = on("Monitor").Colors :: { Color3 }
	hud:SetAttribute("MonitorPaint", monitor[1]) -- MonitorSkins paints it
end

local listeners: { () -> () } = {}
function DeskStage.OnChange(callback: () -> ())
	table.insert(listeners, callback)
end

local function refresh()
	local data = Kit.Data()
	local visitDesk = hud:GetAttribute("VisitDesk")
	if not data or not hud.Adornee then
		return
	end
	layout = if visitDesk then HttpService:JSONDecode(visitDesk) else data
	stage += 1
	local moved = shownFor ~= hud:GetAttribute("VisitUserId")
	shownFor = hud:GetAttribute("VisitUserId")
	local fresh = {}
	for _, item in DeskItems.List do
		if item.Colors then
			continue
		end
		local id, spot = item.Id, DeskStage.Spot(item.Id)
		if not BUILT_IN[id] then
			if spot and not models[id] then
				models[id] = DeskModels.Build(id) :: Model
				models[id].Parent = folder
				if next(listeners) and not moved then
					table.insert(fresh, id)
				end
			elseif not spot and models[id] then
				models[id]:Destroy()
				models[id] = nil
			end
		end
		if not table.find(fresh, id) then
			place(id, 0)
		end
	end
	paint()
	for _, id in fresh do
		task.spawn(drop, id)
	end
	for _, callback in listeners do
		callback()
	end
end

-- Shows a thing somewhere else right away; the server gets it later. Nil means it is wherever the save says.
function DeskStage.Hold(id: string, spot: DeskItems.Spot?, lift: number)
	dragged[id] = spot
	if spot and spot.Away then
		refresh()
	else
		place(id, lift)
	end
end

-- Only when something about the desk changed: the save arrives many times a minute.
local lastSeen = ""
Kit.OnData(function(data)
	local now = HttpService:JSONEncode({ data.DeskOwned, data.DeskPaint, data.DeskSpots })
	if now ~= lastSeen then
		lastSeen = now
		refresh()
	end
end)
hud:GetPropertyChangedSignal("Adornee"):Connect(function()
	task.defer(refresh) -- after DeskDecor has moved everything over
end)
hud:GetAttributeChangedSignal("VisitDesk"):Connect(function()
	task.defer(refresh)
end)

return DeskStage
