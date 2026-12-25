--!strict
-- What is outside the window in the two rebirth offices: the Sky Penthouse and the Moon Base. Looks only.
-- CityView shows them and moves every model inside that has a Speed attribute.
local OfficeViews = {}

local hex = Color3.fromHex
local NEON, GLASS = Enum.Material.Neon, Enum.Material.Glass
type Place = (name: string, shape: "Block" | "Ball" | "Cylinder" | "Wedge", at: Vector3, size: Vector3, color: string, material: Enum.Material?, turn: CFrame?) -> BasePart

-- Everything is placed from the middle of the monitor's screen; -Z is out of the window.
-- The monitor hides the middle, so what matters is about as far to the side as it is away.
OfficeViews.Placer = function(origin: CFrame, parent: Instance): Place
	return function(name, shape, at, size, color, material, turn)
		local part: BasePart
		if shape == "Wedge" then
			part = Instance.new("WedgePart")
		else
			local plain = Instance.new("Part")
			if shape == "Cylinder" then
				plain.Shape = Enum.PartType.Cylinder
			elseif shape == "Ball" then
				local mesh = Instance.new("SpecialMesh") -- balls that can be squashed
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = plain
			end
			part = plain
		end
		part.Name = name
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Size = size
		part.Color = hex(color)
		part.Material = material or Enum.Material.SmoothPlastic
		part.CFrame = origin * CFrame.new(at) * (turn or CFrame.identity)
		part.Parent = parent
		return part
	end
end

local UP = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder standing up

local placer = OfficeViews.Placer

local function mover(view: Model, origin: CFrame, name: string, speed: number, bob: number): (Model, Place)
	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("Speed", speed)
	model:SetAttribute("Bob", bob)
	model.Parent = view
	return model, placer(origin, model)
end

local function balloon(view: Model, origin: CFrame, at: Vector3, speed: number, colors: { string })
	local model, place = mover(view, origin, "Balloon", speed, 0.8)
	model.PrimaryPart = place("Bag", "Ball", at, Vector3.new(6, 7, 6), colors[1])
	place("Stripe", "Ball", at, Vector3.new(6.15, 7.1, 2.2), colors[2])
	place("Glow", "Ball", at - Vector3.new(0, 3.4, 0), Vector3.new(1.3, 0.8, 1.3), "ffd23f", NEON)
	place("Basket", "Block", at - Vector3.new(0, 5, 0), Vector3.new(1.6, 1.2, 1.6), "8a5226")
end

local function penthouse(view: Model, origin: CFrame, place: Place)
	local rng = Random.new(7) -- always the same clouds
	for _, depth in { 34, 50, 68, 90 } do
		for side = -1, 1, 2 do
			for i = 0, 6 do
				local size = depth * rng:NextNumber(0.2, 0.32)
				local x = side * depth * (0.7 + i * 0.19)
				place("CloudSea", "Ball", Vector3.new(x, -depth * 0.13 + rng:NextNumber(-1, 1), -depth), Vector3.new(size * 1.5, size * 0.75, size), if i % 2 == 0 then "fff1f8" else "ffd6ea")
			end
		end
	end
	-- A glass tower on each side with a glowing bridge that runs off to the next one
	for side = -1, 1, 2 do
		local x = side * 61
		place("Tower", "Block", Vector3.new(x, 0, -58), Vector3.new(11, 44, 9), "8a5bff")
		place("Glass", "Block", Vector3.new(x, 0, -58), Vector3.new(11.3, 43, 7.4), "8fe0ff")
		for floor = -1, 4 do
			place("Floor", "Block", Vector3.new(x, floor * 4.4 + 1, -58), Vector3.new(11.8, 0.4, 9.6), if floor % 2 == 0 then "ff5ad1" else "22c1ff", NEON)
		end
		place("Roof", "Block", Vector3.new(x, 22.4, -58), Vector3.new(12, 0.8, 10), "ffd23f", NEON)
		place("Bridge", "Block", Vector3.new(side * 87, 7, -57), Vector3.new(44, 1, 3), "f4f0ff")
		place("BridgeGlow", "Block", Vector3.new(side * 87, 6.3, -55.6), Vector3.new(44, 0.35, 0.35), "ffd23f", NEON)
	end
	balloon(view, origin, Vector3.new(-40, 13, -46), 1.6, { "ff5ad1", "ffd23f" })
	balloon(view, origin, Vector3.new(30, 18, -62), -1.2, { "22c1ff", "fff6c8" })
end

local function moonBase(view: Model, origin: CFrame, place: Place)
	local rng = Random.new(3)
	place("Ground", "Block", Vector3.new(0, -7, -70), Vector3.new(420, 1, 130), "a9adc4")
	for i = 1, 14 do
		local side = if i % 2 == 0 then 1 else -1
		local width = rng:NextNumber(26, 48)
		place("Hill", "Ball", Vector3.new(side * rng:NextNumber(70, 190), -7, -rng:NextNumber(98, 114)), Vector3.new(width, width * rng:NextNumber(0.3, 0.55), 16), if i % 3 == 0 then "8a8fb0" else "7a7fa3")
	end
	for i = 1, 16 do
		local side = if i % 2 == 0 then 1 else -1
		local depth = rng:NextNumber(38, 92)
		local width = rng:NextNumber(4, 9)
		local at = Vector3.new(side * depth * rng:NextNumber(0.85, 1.7), -6.5, -depth)
		place("CraterRim", "Ball", at, Vector3.new(width, 0.9, width), "c4c8dc")
		place("Crater", "Ball", at + Vector3.new(0, 0.18, 0.2), Vector3.new(width * 0.76, 0.75, width * 0.76), "5f6388")
	end

	-- Earth, with a soft glow around it
	local earth = Vector3.new(-104, 27, -100)
	local toViewer = -earth.Unit
	place("Air", "Ball", earth - toViewer * 3, Vector3.new(33, 33, 33), "7fd0ff", NEON).Transparency = 0.75
	place("Earth", "Ball", earth, Vector3.new(29, 29, 29), "2f7bff")
	for _, land in { { 0.2, 0.45, 11 }, { -0.42, 0.1, 13 }, { 0.3, -0.35, 10 }, { -0.1, -0.7, 7 } } do
		local right = toViewer:Cross(Vector3.yAxis).Unit
		local out = (toViewer + right * land[1] + right:Cross(toViewer) * land[2]).Unit
		place("Land", "Ball", earth + out * 11.4, Vector3.new(land[3], land[3] * 0.8, land[3] * 0.8), "35d07a")
	end
	place("Weather", "Ball", earth + toViewer * 13.6 + Vector3.new(2, 7, 0), Vector3.new(11, 1.8, 3), "ffffff")
	place("Weather", "Ball", earth + toViewer * 13.8 + Vector3.new(-3, -4, 0), Vector3.new(9, 1.6, 3), "ffffff")

	-- Domes to live in, joined by a tunnel
	for i, dome in { { 60, -52, 17 }, { 78, -62, 22 }, { -58, -50, 12 } } do
		local at = Vector3.new(dome[1], -6.5, dome[2])
		local wide = dome[3]
		place("Base", "Cylinder", at + Vector3.new(0, 0.5, 0), Vector3.new(1.6, wide * 1.06, wide * 1.06), "f4f6ff", nil, UP)
		place("BaseGlow", "Cylinder", at + Vector3.new(0, 1.4, 0), Vector3.new(0.35, wide * 1.09, wide * 1.09), if i == 2 then "ff5ad1" else "22c1ff", NEON, UP)
		place("Dome", "Ball", at + Vector3.new(0, 1.4, 0), Vector3.new(wide, wide, wide), "a8e6ff", GLASS).Transparency = 0.45
		place("Tree", "Ball", at + Vector3.new(-wide * 0.16, wide * 0.2, 0), Vector3.new(wide * 0.36, wide * 0.32, wide * 0.36), "4fe07a")
		place("Trunk", "Cylinder", at + Vector3.new(-wide * 0.16, wide * 0.08, 0), Vector3.new(wide * 0.2, wide * 0.05, wide * 0.05), "8a5226", nil, UP)
		place("Lamp", "Ball", at + Vector3.new(wide * 0.2, wide * 0.14, wide * 0.1), Vector3.new(wide * 0.16, wide * 0.16, wide * 0.16), "ffd23f", NEON)
	end

	-- A rocket on its pad
	local pad = Vector3.new(-78, -6, -62)
	place("Pad", "Cylinder", pad, Vector3.new(1, 13, 13), "3b3f63", nil, UP)
	place("PadGlow", "Cylinder", pad + Vector3.new(0, 0.5, 0), Vector3.new(0.2, 13.4, 13.4), "ff9a3d", NEON, UP)
	place("Rocket", "Cylinder", pad + Vector3.new(0, 9, 0), Vector3.new(13, 5, 5), "f7f8ff", nil, UP)
	place("Nose", "Ball", pad + Vector3.new(0, 15.5, 0), Vector3.new(5, 9, 5), "ff4f6d")
	place("Band", "Cylinder", pad + Vector3.new(0, 5, 0), Vector3.new(0.9, 5.15, 5.15), "22c1ff", NEON, UP)
	place("Porthole", "Ball", pad + Vector3.new(1.2, 10.6, 2.2), Vector3.new(2, 2, 1), "8fe0ff", NEON)
	for side = -1, 1, 2 do
		place("Fin", "Wedge", pad + Vector3.new(side * 3.6, 3.8, 0), Vector3.new(0.6, 5, 3), "ff4f6d", nil, CFrame.Angles(0, side * math.pi / 2, 0))
	end

	-- Two of each, half a round apart, so there is nearly always one to touch.
	for _, startX in { 20, -52 } do
		local rover, onRover = mover(view, origin, "Rover", 2.2, 0)
		local at = Vector3.new(startX, -5, -40)
		rover.PrimaryPart = onRover("Body", "Block", at, Vector3.new(4, 1, 2.2), "f4f6ff")
		onRover("Cabin", "Ball", at + Vector3.new(0.7, 0.9, 0), Vector3.new(2, 1.8, 1.8), "8fe0ff", GLASS)
		onRover("Glow", "Block", at + Vector3.new(0, -0.4, 1.12), Vector3.new(4, 0.2, 0.1), "ff5ad1", NEON)
		for side = -1, 1 do
			onRover("Wheel", "Ball", at + Vector3.new(side * 1.4, -0.7, 1), Vector3.new(1.1, 1.1, 0.7), "2a2d45")
		end
	end
	for _, startX in { -10, 68 } do
		local saucer, onSaucer = mover(view, origin, "Saucer", -4, 1.4)
		local up = Vector3.new(startX, 12, -44)
		saucer.PrimaryPart = onSaucer("Disc", "Ball", up, Vector3.new(8, 1.8, 8), "8a5bff")
		onSaucer("Top", "Ball", up + Vector3.new(0, 0.9, 0), Vector3.new(3.6, 3, 3.6), "9ff0ff", GLASS)
		onSaucer("Pilot", "Ball", up + Vector3.new(0, 1, 0), Vector3.new(1.4, 1.6, 1.4), "58e04a", NEON)
		for i = 0, 5 do
			local angle = i * math.pi / 3
			onSaucer("Light", "Ball", up + Vector3.new(math.cos(angle) * 3.4, -0.3, math.sin(angle) * 3.4), Vector3.new(0.7, 0.7, 0.7), if i % 2 == 0 then "ffd23f" else "ff5ad1", NEON)
		end
	end
end

local BUILDERS: { [string]: (Model, CFrame, Place) -> () } = { Penthouse = penthouse, MoonBase = moonBase }

function OfficeViews.Has(lookId: string): boolean
	return BUILDERS[lookId] ~= nil
end

-- lookId: an Id in Shared.Looks that Has() knows. origin: the middle of the player's screen.
function OfficeViews.Build(lookId: string, origin: CFrame): Model
	local view = Instance.new("Model")
	view.Name = lookId
	BUILDERS[lookId](view, origin, placer(origin, view))
	return view
end

return OfficeViews
