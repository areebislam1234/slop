--!strict
-- The things outside the window a player can touch (Shared.Discoveries), and what each one does. Looks and sounds only.
-- CityView puts them in the view, ExploreClient puts a button over each. A thing reacts every time; the server pays only the first.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Kit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UIKit"))
local OfficeViews = require(script.Parent:WaitForChild("OfficeViews"))

-- At: where it is now. Size: how wide it is, in studs. Tap: found(id) is called for everything the tap discovers.
export type Target = { Id: string, At: () -> Vector3, Size: number, Tap: (found: (string) -> ()) -> () }

local ViewFun = {}
ViewFun.Offsets = {} :: { [Model]: CFrame } -- CityView adds these to the things that drive or float by

local NEON, GLASS = Enum.Material.Neon, Enum.Material.Glass
local COLORS = { "ff4f6d", "ff9a3d", "ffd23f", "58e04a", "22c1ff", "5b6bff", "b65bff", "ff5ad1" }
local TOGETHER = 9 -- seconds in which two things have to happen for a secret
local pi, hex = math.pi, Color3.fromHex
local rng = Random.new()

local origin: BasePart
local homes: { [Model]: CFrame } = {} -- things that stand still: their place from the middle of the screen
local busy: { [any]: boolean } = {}
local last: { [string]: number } = {} -- when each thing was last touched

local function stand(model: Model)
	homes[model] = origin.CFrame:ToObjectSpace(model:GetPivot())
end

local function move(model: Model, offset: CFrame)
	if homes[model] then
		model:PivotTo(origin.CFrame * homes[model] * offset)
	else
		ViewFun.Offsets[model] = offset
	end
end

-- Plays a trick for some seconds: pose(0 to 1) says how far the thing has moved. It always ends where it began.
local function trick(model: Model, seconds: number, pose: (number) -> CFrame)
	if busy[model] then
		return
	end
	busy[model] = true
	task.spawn(function()
		local start = os.clock()
		while os.clock() - start < seconds and model:IsDescendantOf(workspace) do
			if not GuiService.ReducedMotionEnabled then
				move(model, pose((os.clock() - start) / seconds))
			end
			RunService.Heartbeat:Wait()
		end
		if homes[model] then
			move(model, CFrame.identity)
		end
		ViewFun.Offsets[model] = nil
		busy[model] = nil
	end)
end

local function smooth(t: number): number
	return TweenService:GetValue(math.clamp(t, 0, 1), Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
end

local function tune(name: string, step: number, pitches: { number })
	for i, pitch in pitches do
		task.delay((i - 1) * step, Kit.Play, name, pitch)
	end
end

-- A round burst of sparks somewhere in the view.
local function sparks(at: Vector3, color: string, count: number, size: number?)
	local spot = Instance.new("Attachment")
	spot.Position = at
	spot.Parent = origin
	local burst = Instance.new("ParticleEmitter")
	burst.Enabled = false
	burst.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	burst.Color = ColorSequence.new(hex(color))
	burst.LightEmission = 0.4
	burst.Lifetime = NumberRange.new(0.9, 1.6)
	burst.Speed = NumberRange.new(6, 11)
	burst.SpreadAngle = Vector2.new(180, 180)
	burst.Drag = 2.2
	burst.Acceleration = Vector3.new(0, -3, 0)
	burst.Size = NumberSequence.new(size or 1.3, 0)
	burst.Parent = spot
	burst:Emit(if GuiService.ReducedMotionEnabled then count // 4 else count)
	Debris:AddItem(spot, 3)
end

local function show(at: Vector3, count: number, wide: number)
	for i = 1, count do
		task.delay(i * 0.22, function()
			sparks(at + Vector3.new(rng:NextNumber(-wide, wide), rng:NextNumber(-3, 4), 0), COLORS[(i - 1) % #COLORS + 1], 45)
			Kit.Play("BugSquash", rng:NextNumber(0.5, 0.8))
		end)
	end
end

local function model(parent: Instance, name: string): (Model, any)
	local made = Instance.new("Model")
	made.Name = name
	made.Parent = parent
	return made, OfficeViews.Placer(origin.CFrame, made)
end

-- Things that fill the middle of a view, which the monitor used to hide

function ViewFun.Build(viewId: string, parent: Instance, middle: BasePart)
	origin = middle
	table.clear(busy)
	if viewId == "City" then
		-- A park and a street in front of the town, where the gray baseplate used to show
		local place = OfficeViews.Placer(origin.CFrame, parent)
		place("Ground", "Block", Vector3.new(0, -6.6, -70), Vector3.new(400, 1, 132), "35216e")
		place("Grass", "Block", Vector3.new(0, -6.5, -25.5), Vector3.new(130, 1, 6), "2fbf7a")
		place("Road", "Block", Vector3.new(0, -6.5, -17), Vector3.new(130, 1, 9), "241a55")
		for side = -1, 1, 2 do
			place("Curb", "Block", Vector3.new(0, -6, -17 + side * 4.7), Vector3.new(130, 0.4, 0.4), if side < 0 then "ff5ad1" else "35e6ff", NEON)
		end
		for i = -8, 8 do
			place("Dash", "Block", Vector3.new(i * 5, -5.98, -17), Vector3.new(2.4, 0.06, 0.4), "ffd23f", NEON)
		end
		local steady = Random.new(5) -- always the same trees
		for i = -7, 7 do
			local tree = Vector3.new(i * 5 + steady:NextNumber(-1, 1), -6, -25 + steady:NextNumber(-1.5, 1))
			local tall = steady:NextNumber(1.4, 2.2)
			place("Trunk", "Block", tree + Vector3.new(0, tall / 2, 0), Vector3.new(0.5, tall, 0.5), "7a4a2a")
			place("Leaves", "Ball", tree + Vector3.new(0, tall + 0.9, 0), Vector3.new(2.6, 2.4, 2.4), if i % 3 == 0 then "ff8fd0" elseif i % 2 == 0 then "58e04a" else "22c98a")
		end

		local robot, onRobot = model(parent, "Robot")
		local at = Vector3.new(-3, 9, -33.5)
		robot.PrimaryPart = onRobot("Body", "Block", at + Vector3.new(0, 3, 0), Vector3.new(3.2, 2.6, 2.2), "22c1ff")
		onRobot("Belly", "Block", at + Vector3.new(0, 3, 1.1), Vector3.new(2, 1.3, 0.2), "ffd23f", NEON)
		onRobot("Head", "Block", at + Vector3.new(0, 5.6, 0), Vector3.new(3.8, 2.4, 2.4), "f4f6ff")
		onRobot("Face", "Block", at + Vector3.new(0, 5.6, 1.2), Vector3.new(3, 1.6, 0.2), "141a3c")
		onRobot("Tip", "Ball", at + Vector3.new(0, 7.8, 0), Vector3.new(0.9, 0.9, 0.9), "ff5ad1", NEON)
		onRobot("Mast", "Block", at + Vector3.new(0, 7.1, 0), Vector3.new(0.25, 0.8, 0.25), "f4f6ff")
		for side = -1, 1, 2 do
			onRobot("Eye", "Ball", at + Vector3.new(side * 0.75, 5.75, 1.3), Vector3.new(0.75, 0.9, 0.3), "35e6ff", NEON)
			onRobot("Leg", "Block", at + Vector3.new(side * 0.8, 0.9, 0), Vector3.new(0.9, 1.8, 1.1), "3b4a9c")
			onRobot("Hand", "Ball", at + Vector3.new(side * 2.5, 2.4, 0), Vector3.new(1.3, 1.3, 1.3), "ff5ad1", NEON)
			onRobot("Arm", "Block", at + Vector3.new(side * 2.1, 3.4, 0), Vector3.new(0.8, 1.8, 0.8), "3b4a9c")
		end
		stand(robot)

		local cat, onCat = model(parent, "Cat")
		at = Vector3.new(-14, 5, -33)
		cat.PrimaryPart = onCat("Body", "Ball", at + Vector3.new(0, 1.2, 0), Vector3.new(4.6, 2.6, 2.6), "ff9a3d")
		onCat("Tummy", "Ball", at + Vector3.new(0.2, 0.9, 0.6), Vector3.new(3.2, 1.8, 1.9), "ffe6c4")
		onCat("Head", "Ball", at + Vector3.new(-2, 2, 0.7), Vector3.new(2.5, 2.2, 2.1), "ff9a3d")
		onCat("Nose", "Ball", at + Vector3.new(-2, 1.8, 1.75), Vector3.new(0.4, 0.3, 0.3), "ff5ad1")
		onCat("Tail", "Ball", at + Vector3.new(2.6, 1.8, 0.4), Vector3.new(0.8, 2.8, 0.8), "e0702a", nil, CFrame.Angles(0, 0, -0.5))
		for side = -1, 1, 2 do
			onCat("Ear", "Block", at + Vector3.new(-2 + side * 0.75, 2.95, 0.6), Vector3.new(0.75, 0.75, 0.4), "ff9a3d", nil, CFrame.Angles(0, 0, pi / 4))
			onCat("Shut", "Block", at + Vector3.new(-2 + side * 0.6, 2.2, 1.7), Vector3.new(0.6, 0.13, 0.15), "3a1c0c")
		end
		stand(cat)

		local piano, onPiano = model(parent, "Piano")
		at = Vector3.new(8.5, 4.4, -31)
		piano.PrimaryPart = onPiano("Board", "Block", at, Vector3.new(11.4, 4.8, 0.6), "141a3c")
		onPiano("Rim", "Block", at - Vector3.new(0, 0, 0.1), Vector3.new(11.9, 5.3, 0.5), "ffd23f", NEON)
		for side = -1, 1, 2 do
			onPiano("Post", "Block", at + Vector3.new(side * 4, -5, -0.3), Vector3.new(0.6, 5.5, 0.6), "3b4a9c")
		end
		for i, color in COLORS do
			onPiano("Key" .. i, "Block", at + Vector3.new((i - 4.5) * 1.36, 0, 0.45), Vector3.new(1.14, 3.9, 0.5), color)
		end

		local box, onBox = model(parent, "FireworkBox")
		at = Vector3.new(25, 2, -33)
		box.PrimaryPart = onBox("Box", "Block", at + Vector3.new(0, 1.3, 0), Vector3.new(4.4, 2.6, 2.6), "ff4f6d")
		onBox("Stripe", "Block", at + Vector3.new(0, 1.3, 0.1), Vector3.new(4.5, 0.6, 2.6), "ffd23f", NEON)
		for i = -1, 1 do
			onBox("Tube", "Cylinder", at + Vector3.new(i * 1.3, 3.2, 0), Vector3.new(2, 0.9, 0.9), COLORS[i + 5], nil, CFrame.Angles(0, 0, pi / 2 - i * 0.2))
			onBox("Tip", "Ball", at + Vector3.new(i * 1.5, 4.3, 0), Vector3.new(1, 1, 1), COLORS[i + 3], NEON)
		end
		stand(box)
	elseif viewId == "Penthouse" then
		local place = OfficeViews.Placer(origin.CFrame, parent)
		place("CloudFloor", "Block", Vector3.new(0, -7.5, -68), Vector3.new(420, 1, 130), "ffe3f1")
		local steady = Random.new(11) -- always the same clouds
		for _, depth in { 34, 50, 68, 90 } do
			for i = -2, 2 do
				local size = depth * steady:NextNumber(0.2, 0.3)
				place("CloudSea", "Ball", Vector3.new(i * depth * 0.27, -depth * 0.13 + steady:NextNumber(-1, 0.4), -depth), Vector3.new(size * 1.5, size * 0.75, size), if i % 2 == 0 then "fff1f8" else "ffd6ea")
			end
		end

		local whale, onWhale = model(parent, "Whale") -- swims to the right; it rests nose down, so only the tail shows
		local at = Vector3.new(-8, -3.2, -42)
		whale.PrimaryPart = onWhale("Body", "Ball", at, Vector3.new(11, 5.6, 5.4), "4f8dff")
		onWhale("Tummy", "Ball", at + Vector3.new(0.6, -0.8, 0), Vector3.new(9.4, 4.4, 5), "e6f2ff")
		onWhale("Peduncle", "Ball", at + Vector3.new(-5.4, 0.4, 0), Vector3.new(4.4, 1.8, 1.7), "4f8dff")
		for side = -1, 1, 2 do
			onWhale("Fluke", "Ball", at + Vector3.new(-7.8, 0.6, side * 1.4), Vector3.new(1.9, 0.6, 3.4), "3b6fe0", nil, CFrame.Angles(0, side * 0.5, 0))
			onWhale("Eye", "Ball", at + Vector3.new(3.6, 0.4, side * 2), Vector3.new(0.6, 0.8, 0.5), "10183c")
			onWhale("Cheek", "Ball", at + Vector3.new(3.2, -0.5, side * 2.25), Vector3.new(0.9, 0.5, 0.3), "ff9ad8", NEON)
			onWhale("Fin", "Ball", at + Vector3.new(0.8, -1.6, side * 2.7), Vector3.new(2.6, 0.6, 1.8), "3b6fe0")
		end
		whale:PivotTo(whale:GetPivot() * CFrame.Angles(0, pi / 6, 0) * CFrame.Angles(0, 0, -pi / 2.3))
		stand(whale)

		local tower, onTower = model(parent, "DiscoTower")
		at = Vector3.new(21, -4, -52)
		tower.PrimaryPart = onTower("Core", "Block", at, Vector3.new(8, 28, 7), "6a3fe0")
		onTower("Glass", "Block", at, Vector3.new(8.3, 27, 5.6), "8fe0ff")
		for floor = 0, 5 do
			onTower("Floor", "Block", at + Vector3.new(0, floor * 3.6 - 5.5, 0), Vector3.new(8.8, 1.3, 7.8), COLORS[floor + 1], NEON)
		end
		onTower("DiscoBall", "Ball", at + Vector3.new(0, 16.6, 0), Vector3.new(4.6, 4.6, 4.6), "e8ecff", Enum.Material.DiamondPlate)
		stand(tower)

		local star, onStar = model(parent, "WishStar")
		at = Vector3.new(-17, 15, -48)
		star.PrimaryPart = onStar("Core", "Ball", at, Vector3.new(2.4, 2.4, 1.6), "ffd23f", NEON)
		for i = 0, 3 do
			onStar("Ray", "Block", at, Vector3.new(if i % 2 == 0 then 6 else 3.6, 0.7, 0.5), "ffe68a", NEON, CFrame.Angles(0, 0, i * pi / 4) * CFrame.Angles(pi / 4, 0, 0))
		end
		stand(star)
	elseif viewId == "MoonBase" then
		local place = OfficeViews.Placer(origin.CFrame, parent)
		for _, spot in { { -22, -58, 9 }, { 3, -70, 13 }, { 27, -64, 10 }, { -2, -36, 4 }, { 22, -36, 5 }, { -21, -38, 5 }, { -36, -80, 12 }, { 30, -92, 14 } } do
			local crater = Vector3.new(spot[1], -6.5, spot[2])
			place("CraterRim", "Ball", crater, Vector3.new(spot[3], 1, spot[3]), "c4c8dc")
			place("Crater", "Ball", crater + Vector3.new(0, 0.2, 0.2), Vector3.new(spot[3] * 0.76, 0.85, spot[3] * 0.76), "5f6388")
		end
		place("Pole", "Block", Vector3.new(2, -3.6, -47), Vector3.new(0.3, 6, 0.3), "f7f8ff")
		place("Flag", "Block", Vector3.new(4.2, -1.8, -47), Vector3.new(4.2, 2.6, 0.2), "ff5ad1", NEON)
		place("FlagHeart", "Ball", Vector3.new(4.2, -1.8, -46.9), Vector3.new(1.3, 1.3, 0.3), "ffd23f", NEON)
		for i, color in { "35e6ff", "ff5ad1", "b65bff", "35e6ff", "ffd23f", "ff5ad1" } do -- crystals
			local tall = 2 + i % 3 * 1.4
			place("Crystal", "Block", Vector3.new(({ -29, -27, -30.5, 33, 35, 31.5 })[i], -6.5 + tall / 3, -52), Vector3.new(1.1, tall, 1.1), color, NEON, CFrame.Angles(0, 0.6, (i % 3 - 1) * 0.3))
		end
		local at = Vector3.new(-9, -6.5, -45)
		place("CraterRim", "Ball", at, Vector3.new(12, 1.8, 11), "c4c8dc")
		place("Crater", "Ball", at + Vector3.new(0, 0.3, 0.2), Vector3.new(9.4, 1.6, 8.4), "4a4e74")
		local alien, onAlien = model(parent, "Alien") -- waits under the ground
		at -= Vector3.new(0, 4.4, 0)
		alien.PrimaryPart = onAlien("Body", "Ball", at, Vector3.new(2.6, 3.4, 2.4), "58e04a")
		onAlien("Head", "Ball", at + Vector3.new(0, 2.2, 0), Vector3.new(4, 3, 2.8), "7df06a")
		for side = -1, 1, 2 do
			onAlien("Eye", "Ball", at + Vector3.new(side * 0.85, 2.3, 1.2), Vector3.new(1.1, 1.5, 0.6), "10183c")
			onAlien("Shine", "Ball", at + Vector3.new(side * 0.85 + 0.2, 2.7, 1.5), Vector3.new(0.35, 0.4, 0.2), "ffffff", NEON)
			onAlien("Stalk", "Block", at + Vector3.new(side * 0.9, 3.9, 0), Vector3.new(0.2, 1.2, 0.2), "58e04a", nil, CFrame.Angles(0, 0, -side * 0.3))
			onAlien("Bulb", "Ball", at + Vector3.new(side * 1.1, 4.6, 0), Vector3.new(0.7, 0.7, 0.7), "ff5ad1", NEON)
			onAlien("Arm", "Ball", at + Vector3.new(side * 1.6, 0.5, 0.4), Vector3.new(1.5, 0.6, 0.6), "58e04a", nil, CFrame.Angles(0, 0, side * 0.8))
		end
		stand(alien)

		local pad = Vector3.new(13, -6.4, -42)
		place("Pad", "Cylinder", pad, Vector3.new(0.6, 9, 9), "3b3f63", nil, CFrame.Angles(0, 0, pi / 2))
		place("PadGlow", "Cylinder", pad + Vector3.new(0, 0.3, 0), Vector3.new(0.15, 9.3, 9.3), "ff9a3d", NEON, CFrame.Angles(0, 0, pi / 2))
		local rocket, onRocket = model(parent, "MiniRocket")
		rocket.PrimaryPart = onRocket("Hull", "Cylinder", pad + Vector3.new(0, 5.4, 0), Vector3.new(8, 3.4, 3.4), "f7f8ff", nil, CFrame.Angles(0, 0, pi / 2))
		onRocket("Nose", "Ball", pad + Vector3.new(0, 9.4, 0), Vector3.new(3.4, 5.6, 3.4), "ff4f6d")
		onRocket("Band", "Cylinder", pad + Vector3.new(0, 3.4, 0), Vector3.new(0.7, 3.55, 3.55), "22c1ff", NEON, CFrame.Angles(0, 0, pi / 2))
		onRocket("Porthole", "Ball", pad + Vector3.new(0, 6.8, 1.5), Vector3.new(1.6, 1.6, 0.8), "8fe0ff", NEON)
		onRocket("Fire", "Ball", pad + Vector3.new(0, 0.9, 0), Vector3.new(1.8, 1.2, 1.8), "ff9a3d", NEON)
		for side = -1, 1, 2 do
			onRocket("Fin", "Wedge", pad + Vector3.new(side * 2.4, 2.6, 0), Vector3.new(0.5, 3.4, 2), "ff4f6d", nil, CFrame.Angles(0, side * pi / 2, 0))
		end
		local hull = rocket.PrimaryPart :: BasePart
		hull.PivotOffset = hull.CFrame:Inverse() * CFrame.new(hull.Position) * origin.CFrame.Rotation -- the hull lies on its side, but up is up
		stand(rocket)

		local earth = Instance.new("Model") -- the loose parts of the Earth, so it can wave
		earth.Name = "EarthBall"
		for _, part in parent:GetChildren() do
			if part.Name == "Air" or part.Name == "Earth" or part.Name == "Land" or part.Name == "Weather" then
				part.Parent = earth
				if part.Name == "Earth" then
					earth.PrimaryPart = part :: BasePart
				end
			end
		end
		earth.Parent = parent
		stand(earth)
	end
end

-- What each one does

local function together(a: string, b: string): boolean
	return os.clock() - (last[a] or -99) < TOGETHER and os.clock() - (last[b] or -99) < TOGETHER
end

-- The rainbow, on the sky behind the town
local function rainbow()
	local sky = (origin.Parent :: any).Sky.SurfaceGui
	if sky:FindFirstChild("Rainbow") then
		return
	end
	local bow = Instance.new("Frame")
	bow.Name = "Rainbow"
	bow.BackgroundTransparency = 1
	bow.Size = UDim2.fromScale(1, 1)
	for i, color in { "ff4f6d", "ff9a3d", "ffd23f", "58e04a", "22c1ff", "b65bff" } do
		local ring = Instance.new("Frame")
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromScale(0.5, 0.64)
		ring.BackgroundTransparency = 1
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = ring
		local line = Instance.new("UIStroke")
		line.Thickness = 15
		line.Color = hex(color)
		line.Transparency = 1
		line.Parent = ring
		ring.Size = UDim2.fromOffset(620 - i * 30, 620 - i * 30)
		ring.Parent = bow
		TweenService:Create(line, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, i * 0.14), { Transparency = 0.15 }):Play()
		task.delay(9, function()
			TweenService:Create(line, TweenInfo.new(1), { Transparency = 1 }):Play()
		end)
	end
	bow.Parent = sky
	Debris:AddItem(bow, 10.2)
	tune("StarDing", 0.14, { 0.8, 0.9, 1, 1.07, 1.2, 1.35, 1.6 })
end

local HONKS = { 0.55, 0.7, 0.62 }
local NOTES = { 0.6, 0.675, 0.75, 0.8, 0.9, 1, 1.125, 1.2 } -- a scale
local JOKES = { "SMOOTH.", "SHOW-OFF!", "ONE MORE?", "HOLD ON!", "NICE SHOT!" }
local played: { [number]: boolean } = {}

local function middleOf(thing: Model): () -> Vector3
	return function()
		return thing:GetBoundingBox().Position
	end
end

-- Everything that can be touched in this view right now.
function ViewFun.Targets(viewId: string, city: Model): { Target }
	local list: { Target } = {}
	local function add(id: string, at: () -> Vector3, size: number, act: () -> (), secret: { string }?)
		table.insert(list, { Id = id, At = at, Size = size, Tap = function(found)
			last[id] = os.clock()
			act()
			found(id)
			if secret and together(secret[1], secret[2]) then
				found(secret[3])
			end
		end })
	end
	local function from(at: Vector3): () -> Vector3
		return function()
			return origin.CFrame * at
		end
	end

	if viewId == "City" then
		local fun = (city :: any).Fun
		add("Robot", middleOf(fun.Robot), 6, function()
			local dance = rng:NextInteger(1, 3) -- not always the same one
			tune("ButtonClick", 0.2, { 1, 1.2, 1.5, 1.2, 1, 1.35, 1.7, 1.35, 1, 1.2, 1.5, 2 })
			trick(fun.Robot, 2.6, function(t)
				local beat = math.abs(math.sin(t * pi * 6))
				if dance == 1 then
					return CFrame.new(0, beat * 1.6, 0) * CFrame.Angles(0, smooth(t) * pi * 4, 0)
				elseif dance == 2 then
					return CFrame.new(math.sin(t * pi * 6) * 1.4, beat * 0.8, 0) * CFrame.Angles(0, 0, math.sin(t * pi * 6) * 0.35)
				end
				return CFrame.new(0, math.sin(t * pi) * 7, 0) * CFrame.Angles(smooth(t) * pi * 2, 0, 0)
			end)
		end)
		add("Cat", middleOf(fun.Cat), 5.5, function()
			Kit.Play("PetVoice", 1.3)
			task.delay(0.9, Kit.Play, "PetVoice", 1.6)
			trick(fun.Cat, 2.2, function(t)
				if t < 0.25 then -- a big stretch
					return CFrame.Angles(0, 0, math.sin(t * 4 * pi) * 0.25)
				end
				local jump = (t - 0.25) / 0.75
				return CFrame.new(math.sin(jump * pi * 2) * 1.4, math.sin(jump * pi) * 5, 0) * CFrame.Angles(0, 0, -smooth(jump) * pi * 2)
			end)
		end)
		for i = 1, #COLORS do
			local key = fun.Piano["Key" .. i] :: BasePart
			table.insert(list, { Id = "Music", Size = 1.6, At = function()
				return key.Position
			end, Tap = function(found)
				Kit.Play("StarDing", NOTES[i])
				key.Material = NEON
				task.delay(0.35, function()
					key.Material = Enum.Material.SmoothPlastic
				end)
				sparks(origin.CFrame:PointToObjectSpace(key.Position) + Vector3.new(0, 2.4, 1), COLORS[i], 6, 0.8)
				played[i] = true
				local count = 0
				for _ in played do
					count += 1
				end
				if count >= 5 then
					found("Music")
				end
			end })
		end
		add("Fireworks", middleOf(fun.FireworkBox), 5, function()
			Kit.Play("RaceStart", 0.9)
			trick(fun.FireworkBox, 0.9, function(t)
				return CFrame.new(math.sin(t * 90) * 0.12, math.abs(math.sin(t * pi * 3)) * 0.4, 0)
			end)
			task.delay(0.5, show, Vector3.new(16, 16, -36), 8, 15)
		end)
		add("Sun", from(Vector3.new(-109, 30, -119)), 44, function()
			local sky = (city :: any).Sky.SurfaceGui
			local shades = Kit.Text(sky, "😎", 100)
			shades.AnchorPoint = Vector2.new(0.5, 0.5)
			shades.Position = UDim2.fromScale(0.24, 0.5)
			shades.Size = UDim2.fromOffset(150, 150)
			shades.ZIndex = 5
			local size = Instance.new("UIScale")
			size.Scale = 0.3
			size.Parent = shades
			TweenService:Create(size, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.5 }):Play()
			Debris:AddItem(shades, TOGETHER)
			Kit.Play("StarDing", 0.8)
			if together("Sun", "Cloud") then
				rainbow()
			end
		end, { "Sun", "Cloud", "Rainbow" })
	end

	local office = city:FindFirstChild(viewId) :: any
	for _, thing in city:GetDescendants() do
		if not thing:IsA("Model") then
			continue
		elseif thing.Name == "Car" and viewId == "City" then
			add("Car", middleOf(thing), 3, function()
				Kit.Play("Quack", HONKS[rng:NextInteger(1, #HONKS)])
				task.delay(0.22, Kit.Play, "Quack", 0.6)
				trick(thing, 1.2, function(t)
					return CFrame.new(0, math.sin(t * pi) * 1.8, 0) * CFrame.Angles(smooth(t) * pi * 2, 0, 0)
				end)
			end)
		elseif thing.Name == "Cloud" and viewId == "City" then
			add("Cloud", middleOf(thing), thing:GetExtentsSize().X * 0.7, function()
				Kit.Play("Whoosh", 1.3)
				local puff = thing:FindFirstChildWhichIsA("BasePart") :: BasePart
				if not puff:FindFirstChild("Rain") then
					local rain = Instance.new("ParticleEmitter")
					rain.Name = "Rain"
					rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
					rain.Color = ColorSequence.new(hex("7fd0ff"))
					rain.EmissionDirection = Enum.NormalId.Bottom
					rain.Rate = 45
					rain.Lifetime = NumberRange.new(1.6)
					rain.Speed = NumberRange.new(9, 13)
					rain.SpreadAngle = Vector2.new(9, 9)
					rain.Size = NumberSequence.new(puff.Size.Magnitude * 0.13)
					rain.Parent = puff
					task.delay(TOGETHER - 2, function()
						rain.Enabled = false
						Debris:AddItem(rain, 2)
					end)
				end
				trick(thing, 0.8, function(t)
					return CFrame.new(0, math.sin(t * pi * 3) * (1 - t) * 1.5, 0)
				end)
				if together("Sun", "Cloud") then
					rainbow()
				end
			end, { "Sun", "Cloud", "Rainbow" })
		elseif thing.Name == "Blimp" and viewId == "City" then
			add("Blimp", middleOf(thing), 12, function()
				Kit.Play("Whoosh", 0.6);
				(thing :: any).Sign.SurfaceGui.TextLabel.Text = JOKES[rng:NextInteger(1, #JOKES)]
				trick(thing, 2.4, function(t)
					local round = smooth(t) * pi * 2
					return CFrame.new(math.sin(round) * 6, (1 - math.cos(round)) * 3, 0) * CFrame.Angles(0, 0, round)
				end)
			end)
		elseif thing.Name == "Balloon" and viewId == "Penthouse" then
			add("Balloon", middleOf(thing), 7, function()
				Kit.Play("Whoosh", 1.1)
				trick(thing, 2, function(t)
					return CFrame.new(0, math.sin(t * pi) * 5, 0) * CFrame.Angles(0, smooth(t) * pi * 6, math.sin(t * pi * 4) * 0.2)
				end)
			end)
		elseif thing.Name == "Saucer" and viewId == "MoonBase" then
			add("Saucer", middleOf(thing), 9, function()
				if busy[thing] then
					return
				end
				tune("PetConfused", 0.3, { 0.6, 0.8, 0.6, 0.9 })
				local beam = Instance.new("Part")
				beam.Shape = Enum.PartType.Cylinder
				beam.Anchored, beam.CanCollide, beam.CanQuery, beam.CastShadow = true, false, false, false
				beam.Material, beam.Color, beam.Transparency = NEON, hex("9dff8a"), 0.6
				beam.Size = Vector3.new(16, 4.4, 4.4)
				beam.Parent = city
				Debris:AddItem(beam, 4)
				trick(thing, 4, function(t)
					beam.CFrame = CFrame.new((thing.PrimaryPart :: BasePart).Position - Vector3.new(0, 8.8, 0)) * CFrame.Angles(0, 0, pi / 2)
					return CFrame.Angles(0, t * pi * 6, math.sin(t * pi * 8) * 0.12)
				end)
			end, { "Saucer", "Alien", "Abduct" })
		elseif thing.Name == "Rover" and viewId == "MoonBase" then
			add("Rover", middleOf(thing), 5, function()
				Kit.Play("RaceStart", 1.3)
				trick(thing, 1.8, function(t)
					return CFrame.new(0, math.sin(t * pi) * 2.2, 0) * CFrame.Angles(0, 0, math.sin(t * pi) * 0.9)
				end)
			end)
		end
	end

	if viewId == "Penthouse" and office then
		local function party()
			if together("Whale", "Disco") then
				Kit.Play("RareReveal")
				show(Vector3.new(0, 12, -40), 14, 24)
			end
		end
		local secret = { "Whale", "Disco", "Party" }
		add("Whale", from(Vector3.new(-9, 1, -42)), 7, function()
			Kit.Play("PetVoice", 0.4)
			task.delay(0.3, Kit.Play, "Whoosh", 0.7)
			local home = homes[office.Whale]
			trick(office.Whale, 3, function(t) -- up out of the clouds and back in, nose first
				local round = -smooth(t) * pi
				local want = CFrame.new(home.Position + Vector3.new(smooth(t) * 24, math.sin(t * pi) * 13, 0)) * CFrame.Angles(0, pi / 6, 0) * CFrame.Angles(0, 0, pi / 2.6 + round * 0.77)
				if t > 0.93 then -- hidden in the clouds: back to its place
					want = home * CFrame.new((1 - t) / 0.07 * 8, 0, 0)
				end
				return home:Inverse() * want
			end)
			party()
		end, secret)
		add("Disco", from(Vector3.new(21, 4, -48)), 12, function()
			if busy.Disco then
				return
			end
			busy.Disco = true
			tune("StarDing", 0.25, { 0.6, 0.6, 0.9, 0.6, 0.75, 0.9, 1.2, 0.9 })
			task.spawn(function()
				local floors = {}
				for _, part in office.DiscoTower:GetChildren() do
					if part.Name == "Floor" then
						table.insert(floors, part)
					end
				end
				for beat = 1, 16 do
					for i, part in floors do
						part.Color = hex(COLORS[(i + beat) % #COLORS + 1])
					end
					task.wait(0.25) -- slow enough for everyone's eyes
				end
				busy.Disco = nil
			end)
			trick(office.DiscoTower, 4, function(t)
				return CFrame.new(0, math.abs(math.sin(t * pi * 8)) * 0.7, 0) * CFrame.Angles(0, 0, math.sin(t * pi * 8) * 0.04)
			end)
			party()
		end, secret)
		add("Star", middleOf(office.WishStar), 6, function()
			tune("StarDing", 0.12, { 1, 1.25, 1.5, 2 })
			trick(office.WishStar, 1.4, function(t)
				return CFrame.Angles(0, 0, smooth(t) * pi * 2)
			end)
			for i = 1, 6 do
				task.delay(i * 0.2, function()
					local start = Vector3.new(rng:NextNumber(-20, 34), rng:NextNumber(20, 28), -60)
					local streak = OfficeViews.Placer(origin.CFrame, city)("Streak", "Ball", start, Vector3.new(7, 0.5, 0.5), "fff6c8", NEON, CFrame.Angles(0, 0, 0.5))
					TweenService:Create(streak, TweenInfo.new(0.9, Enum.EasingStyle.Linear), { CFrame = streak.CFrame * CFrame.new(-34, 0, 0), Transparency = 1 }):Play()
					Debris:AddItem(streak, 1)
				end)
			end
		end)
	elseif viewId == "MoonBase" and office then
		add("Alien", from(Vector3.new(-9, -5, -45)), 10, function()
			local lifted = together("Saucer", "Alien")
			tune("PetVoice", 0.22, { 1.8, 2.1, 1.6 })
			trick(office.Alien, if lifted then 4 else 2.4, function(t)
				if lifted then
					return CFrame.new(0, math.sin(t * pi) * 24, 0) * CFrame.Angles(0, t * pi * 6, 0)
				end
				local up = math.clamp(math.min(t, 1 - t) * 6, 0, 1)
				return CFrame.new(0, TweenService:GetValue(up, Enum.EasingStyle.Back, Enum.EasingDirection.Out) * 5, 0) * CFrame.Angles(0, 0, math.sin(t * pi * 6) * 0.15)
			end)
		end, { "Saucer", "Alien", "Abduct" })
		add("Rocket", from(Vector3.new(13, -1, -42)), 8, function()
			if busy[office.MiniRocket] then
				return
			end
			tune("WheelTick", 0.25, { 1, 1, 1 })
			task.delay(0.8, Kit.Play, "RaceStart", 0.6)
			local fire = office.MiniRocket.Fire :: BasePart
			trick(office.MiniRocket, 5, function(t)
				local up = if t < 0.16 then 0 elseif t < 0.6 then ((t - 0.16) / 0.44) ^ 2 else (1 - smooth((t - 0.6) / 0.4))
				fire.Size = Vector3.new(1.8, if up > 0 then 3 + math.random() * 2 else 1.2, 1.8)
				return CFrame.new(if up == 0 then math.sin(t * 300) * 0.1 else 0, up * 44, 0)
			end)
			task.delay(5.1, function()
				fire.Size = Vector3.new(1.8, 1.2, 1.8)
				Kit.Play("BugSquash", 0.5)
			end)
		end)
		add("Earth", middleOf(office.EarthBall), 28, function()
			tune("StarDing", 0.2, { 0.75, 0.9, 1.1 })
			trick(office.EarthBall, 1.8, function(t)
				return CFrame.new(0, math.abs(math.sin(t * pi * 2)) * 4, 0) * CFrame.Angles(0, 0, math.sin(t * pi * 4) * 0.35)
			end)
			show(Vector3.new(-34, 12, -40), 3, 5)
		end)
	end
	return list
end

return ViewFun
