--!strict
-- The city outside the window behind the player's desk: clouds, hover cars, a blimp, twinkling lights,
-- and fireworks when an app ships. Looks only. The model is ReplicatedStorage > CityView, built around the monitor's screen.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Events = require(Shared:WaitForChild("Events"))
local Kit = require(Shared:WaitForChild("UIKit"))
local Looks = require(Shared:WaitForChild("Looks"))
local OfficeViews = require(script.Parent:WaitForChild("OfficeViews"))
local ViewFun = require(script.Parent:WaitForChild("ViewFun"))
local Tiers = require(Shared:WaitForChild("Tiers"))
local BuildCompleted = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuildCompleted") :: RemoteEvent
local desks = workspace:WaitForChild("Office"):WaitForChild("Desks")

local TWINKLE_SECONDS = 0.25
local SIGN_SECONDS = 6
local SIGN_TEXTS = { "SHIP IT!", "HI, BUILDER!", "NO BUGS TODAY", "NICE APP!", "THINK BIG", "COFFEE FIRST" }
local FIREWORK_COLORS = { Color3.fromHex("22c1ff"), Color3.fromHex("ff4fc8"), Color3.fromHex("ff9a3d"), Color3.fromHex("9b6bff") }

local city = ReplicatedStorage:WaitForChild("CityView"):Clone() :: Model
local origin = city:WaitForChild("Origin") :: BasePart -- the middle of the monitor's screen; +Z is toward the player
local rng = Random.new()

local fun = Instance.new("Model") -- what a player can touch in the middle of town
fun.Name = "Fun"
fun.Parent = city
ViewFun.Build("City", fun, origin)

-- Things that cross the view: each drives along X and comes back in on the other side.
type Mover = { Model: Model, Start: CFrame, Speed: number, Edge: number, Bob: number, Phase: number }
local movers: { Mover } = {}
local function addMover(model: Model, speed: number, bob: number)
	local start = origin.CFrame:ToObjectSpace(model:GetPivot())
	if speed < 0 then
		start *= CFrame.Angles(0, math.pi, 0) -- nose first
	end
	-- Past the edge of the view at that distance, even on a wide screen.
	table.insert(movers, { Model = model, Start = start, Speed = speed, Edge = -start.Z * 1.5 + 12, Bob = bob, Phase = rng:NextNumber(0, 6) })
end

local cars = 0
for _, child in city:GetChildren() do
	if child.Name == "Car" then
		cars += 1
		addMover(child :: Model, (if cars % 2 == 0 then -1 else 1) * rng:NextNumber(3.5, 6), 0.25)
	elseif child.Name == "Cloud" then
		addMover(child :: Model, rng:NextNumber(0.5, 1.1), 0)
	elseif child.Name == "Blimp" then
		addMover(child :: Model, 1.8, 0.6)
	end
end

-- The two rebirth offices swap the city for their own view. Only the sky, the wall and the ledge stay.
local KEEP: { [string]: { [string]: boolean } } = { Penthouse = { Cloud = true, Blimp = true } }
local cityParts: { Instance } = {}
for _, child in city:GetChildren() do
	if child:IsA("Model") or child:IsA("Folder") then
		table.insert(cityParts, child)
	end
end
local office: Model? = nil
local shownOffice = ""
local function showOffice(lookId: string)
	if lookId == shownOffice then
		return
	end
	shownOffice = lookId
	if office then
		for i = #movers, 1, -1 do
			if movers[i].Model:IsDescendantOf(office) then
				table.remove(movers, i)
			end
		end
		office:Destroy()
		office = nil
	end
	local special = OfficeViews.Has(lookId)
	local keep = KEEP[lookId] or {}
	for _, part in cityParts do
		part.Parent = if special and not keep[part.Name] then nil else city
	end
	for _, item in (city :: any).Sky.SurfaceGui:GetChildren() do
		if item.Name == "Sun" or item.Name == "Moon" then
			item.Visible = lookId ~= "MoonBase" -- you are on it
		end
	end
	if special then
		local view = OfficeViews.Build(lookId, origin.CFrame)
		for _, child in view:GetChildren() do
			local speed = child:GetAttribute("Speed")
			if speed then
				addMover(child :: Model, speed, child:GetAttribute("Bob"))
			end
		end
		view.Parent = city
		ViewFun.Build(lookId, view, origin)
		office = view
	end
	city:SetAttribute("View", lookId) -- for ExploreClient, when everything is there
end

local function animate()
	local clock = 0
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		for _, mover in movers do
			local x = (mover.Start.X + mover.Speed * clock + mover.Edge) % (mover.Edge * 2) - mover.Edge
			local y = mover.Start.Y + math.sin(clock * 1.3 + mover.Phase) * mover.Bob
			mover.Model:PivotTo(origin.CFrame * CFrame.new(x, y, mover.Start.Z) * mover.Start.Rotation * (ViewFun.Offsets[mover.Model] or CFrame.identity))
		end
	end)

	task.spawn(function() -- lights go off and on around town
		local windows = city:WaitForChild("Windows"):GetChildren()
		while true do
			local window = windows[rng:NextInteger(1, #windows)] :: BasePart
			window.Transparency = 1 - window.Transparency
			task.wait(TWINKLE_SECONDS)
		end
	end)
	task.spawn(function()
		local label = (city :: any).Blimp.Sign.SurfaceGui.TextLabel :: TextLabel
		local i = 1
		while true do
			label.Text = SIGN_TEXTS[i]
			i = i % #SIGN_TEXTS + 1
			task.wait(SIGN_SECONDS)
		end
	end)
end

local function makeFirework(): (Attachment, ParticleEmitter)
	local spot = Instance.new("Attachment")
	spot.Parent = origin
	local sparks = Instance.new("ParticleEmitter")
	sparks.Enabled = false
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.LightEmission = 0.4 -- more would wash the colors out to white
	sparks.Lifetime = NumberRange.new(0.9, 1.5)
	sparks.Speed = NumberRange.new(5, 9)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Drag = 2.5
	sparks.Acceleration = Vector3.new(0, -2, 0)
	sparks.Size = NumberSequence.new(1.1, 0)
	sparks.Parent = spot
	return spot, sparks
end
local fireworks: { { Spot: Attachment, Sparks: ParticleEmitter } } = {}
for _ = 1, 4 do
	local spot, sparks = makeFirework()
	table.insert(fireworks, { Spot = spot, Sparks = sparks })
end

-- Bigger shows for rarer apps. They go off beside the monitor, where the player can see them.
local function celebrate(tierOrder: number)
	local depth = 26
	for i = 1, math.min(2 + tierOrder, 10) do
		local firework = fireworks[(i - 1) % #fireworks + 1]
		local side = if i % 2 == 0 then 1 else -1
		firework.Spot.Position = Vector3.new(side * depth * rng:NextNumber(0.8, 1.05), depth * rng:NextNumber(0.15, 0.38), -depth)
		firework.Sparks.Color = ColorSequence.new(FIREWORK_COLORS[rng:NextInteger(1, #FIREWORK_COLORS)])
		firework.Sparks:Emit(45)
		task.wait(rng:NextNumber(0.2, 0.4))
	end
end

-- Holiday weather: snow, petals and so on fall past the window. The holiday looks have theirs all year.
local weather = Instance.new("Part")
weather.Name = "Weather"
weather.Anchored = true
weather.CanCollide, weather.CanQuery, weather.CanTouch = false, false, false
weather.Transparency = 1
weather.Size = Vector3.new(70, 1, 8)
weather.CFrame = origin.CFrame * CFrame.new(0, 17, -20)
weather.Parent = city
local flakes = Instance.new("ParticleEmitter")
flakes.Enabled = false
flakes.EmissionDirection = Enum.NormalId.Bottom
flakes.Shape = Enum.ParticleEmitterShape.Box
flakes.Texture = "rbxasset://textures/particles/smoke_main.dds" -- tiny, so it looks like a soft flake
flakes.LightEmission = 0.3
flakes.Rate = 55
flakes.Lifetime = NumberRange.new(8)
flakes.Speed = NumberRange.new(2.5, 4.5)
flakes.SpreadAngle = Vector2.new(12, 12)
flakes.RotSpeed = NumberRange.new(-60, 60)
flakes.Size = NumberSequence.new(0.55)
flakes.Transparency = NumberSequence.new(0)
flakes.Parent = weather
local function showWeather(cityLook: string)
	local shown = Events.HolidayNow(workspace:GetServerTimeNow())
	for _, holiday in Events.Holidays do
		if holiday.Id == cityLook then
			shown = holiday
		end
	end
	flakes.Enabled = shown ~= nil and cityLook ~= "MoonBase" and not GuiService.ReducedMotionEnabled -- no weather on the moon
	if shown then
		flakes.Color = ColorSequence.new(shown.Weather[1], shown.Weather[2])
	end
end

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD")

-- The window belongs to the desk the player sits at (or visits), which is Desk01 if every desk is taken.
local openWall: BasePart? = nil
local function moveToMyDesk()
	local desk = desks:WaitForChild("Desk01")
	local sitAt = hud:GetAttribute("VisitUserId") or Players.LocalPlayer.UserId
	for _, other in desks:GetChildren() do
		if other:GetAttribute("OwnerUserId") == sitAt then
			desk = other
		end
	end
	if openWall then
		openWall.Transparency = 0
	end
	local wall = desk:WaitForChild("Decor"):WaitForChild("BackWall") :: BasePart
	wall.Transparency = 1
	openWall = wall
	city:PivotTo((desk:WaitForChild("Screen") :: BasePart).CFrame)
end
for _, desk in desks:GetChildren() do
	desk:GetAttributeChangedSignal("OwnerUserId"):Connect(moveToMyDesk)
end
moveToMyDesk()
city.Parent = workspace
local baseplate = workspace:FindFirstChild("Baseplate")
if baseplate then
	(baseplate :: BasePart).Transparency = 1 -- every view has its own ground
end

-- The equipped looks: the sky's colors and this player's mug.
local skyGradient = (city :: any).Sky.SurfaceGui.Frame.UIGradient :: UIGradient
local sunsetSky = skyGradient.Color -- hand-made, so it stays exactly as it is
local focusSky = ColorSequence.new({ -- a quiet night, for Focus Mode
	ColorSequenceKeypoint.new(0, Color3.fromHex("070b1f")),
	ColorSequenceKeypoint.new(0.55, Color3.fromHex("121b45")),
	ColorSequenceKeypoint.new(1, Color3.fromHex("27376e")),
})
local function paintLooks(data: any)
	-- In someone's startup you sit in their office, so you see their city (set by StartupClient).
	-- On a visit you see that office's city and mug (set by OfficesClient).
	local cityLook = hud:GetAttribute("VisitCity") or hud:GetAttribute("HostCity") or data.EquippedLooks.City
	showOffice(cityLook)
	showWeather(cityLook)
	flakes.Enabled = flakes.Enabled and not data.Focus
	for _, item in (city :: any).Sky.SurfaceGui:GetChildren() do
		if item.Name == "Sun" then
			item.Visible = cityLook ~= "MoonBase" and not data.Focus
		end
	end
	local colors = Looks.Get(cityLook).Colors
	skyGradient.Color = if data.Focus
		then focusSky
		elseif cityLook == Looks.Start.City
		then sunsetSky
		else ColorSequence.new({
			ColorSequenceKeypoint.new(0, colors[1]),
			ColorSequenceKeypoint.new(0.3, colors[2]),
			ColorSequenceKeypoint.new(0.55, colors[3]),
			ColorSequenceKeypoint.new(0.75, colors[4]),
			ColorSequenceKeypoint.new(1, colors[4]),
		})
	if openWall then
		(openWall.Parent :: any).Mug.Color = Looks.Get(hud:GetAttribute("VisitMug") or data.EquippedLooks.Mug).Colors[1]
	end
end
Kit.OnData(paintLooks)
hud:GetAttributeChangedSignal("HostCity"):Connect(function()
	if Kit.Data() then
		paintLooks(Kit.Data())
	end
end)

hud:GetAttributeChangedSignal("VisitUserId"):Connect(function()
	moveToMyDesk()
	if Kit.Data() then
		paintLooks(Kit.Data())
	end
end)

if not GuiService.ReducedMotionEnabled then
	animate()
	BuildCompleted.OnClientEvent:Connect(function(result: any)
		if result.Payout == 0 then
			return
		end
		celebrate(Tiers[result.Tier].Order)
	end)
end
