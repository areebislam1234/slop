--!strict
-- The 3D things from the desk shop, made of a few simple parts each. Client only. The ones from the start are in ReplicatedStorage > DeskProps.
-- Sizes are studs: the bottom is at y = 0, and +z faces the player.
local hex = Color3.fromHex
type Add = (shape: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, color: string, material: string?, turn: Vector3?) -> Part

-- Shapes: Block, Ball (can be stretched), Can (stands up) and Disc (a can that faces the player)
local function adder(model: Model): Add
	return function(shape, x, y, z, sx, sy, sz, color, material, turn)
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Material = (Enum.Material :: any)[material or "SmoothPlastic"]
		part.Color = hex(color)
		local spin = turn or Vector3.zero
		local at = CFrame.new(x, y, z) * CFrame.Angles(math.rad(spin.X), math.rad(spin.Y), math.rad(spin.Z))
		if shape == "Can" then
			part.Shape = Enum.PartType.Cylinder
			part.Size = Vector3.new(sy, sx, sz)
			at *= CFrame.Angles(0, 0, math.pi / 2)
		elseif shape == "Disc" then
			part.Shape = Enum.PartType.Cylinder
			part.Size = Vector3.new(sz, sx, sy)
			at *= CFrame.Angles(0, math.pi / 2, 0)
		else
			part.Size = Vector3.new(sx, sy, sz)
			if shape == "Ball" then
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = part
			end
		end
		part.CFrame = at
		part.Parent = model
		return part
	end
end

local function light(part: Part, range: number, brightness: number)
	local glow = Instance.new("PointLight")
	glow.Color = part.Color
	glow.Range = range
	glow.Brightness = brightness
	glow.Parent = part
end

local function face(add: Add, y: number, z: number, gap: number)
	for _, side in { -1, 1 } do
		add("Ball", side * gap, y, z, 0.07, 0.1, 0.04, "161d4a")
		add("Ball", side * (gap + 0.07), y - 0.07, z - 0.01, 0.08, 0.05, 0.03, "ff9ecb")
	end
	add("Ball", 0, y - 0.05, z + 0.01, 0.07, 0.04, 0.03, "161d4a")
end

local function pc(add: Add, case: string, front: string, fans: { string })
	add("Block", 0, 0.72, 0, 0.72, 1.3, 0.95, case)
	add("Block", 0, 0.72, 0.48, 0.62, 1.2, 0.03, front)
	add("Block", 0, 0.04, 0, 0.6, 0.08, 0.8, "161d4a")
	for i, color in fans do
		local y = 1.12 - (i - 1) * 0.38
		add("Disc", 0, y, 0.49, 0.36, 0.36, 0.04, color, "Neon")
		add("Disc", 0, y, 0.5, 0.27, 0.27, 0.05, front)
		for turn = 0, 60, 60 do
			add("Block", 0, y, 0.52, 0.24, 0.05, 0.02, color, "Neon", Vector3.new(0, 0, turn + 15))
		end
		add("Disc", 0, y, 0.53, 0.08, 0.08, 0.03, case)
	end
	light(add("Block", 0.372, 0.75, 0, 0.02, 0.9, 0.6, fans[1], "Neon"), 3, 0.5)
	add("Block", -0.372, 0.75, 0, 0.02, 0.9, 0.6, fans[#fans], "Neon")
end

local BUILD: { [string]: (Add) -> () } = {
	PcMidnight = function(add)
		pc(add, "232a5c", "11163a", { "35e6ff", "5a8bff", "a35bff" })
	end,
	PcPink = function(add)
		pc(add, "ffb0da", "ffe3f2", { "ff5ab0", "ff8fcf" })
		for _, side in { -1, 1 } do -- kitty ears, and a sleepy face under the fans
			add("Block", side * 0.21, 1.4, 0.1, 0.24, 0.24, 0.2, "ffb0da", nil, Vector3.new(0, 0, 45))
			add("Block", side * 0.21, 1.41, 0.15, 0.14, 0.14, 0.12, "ff5ab0", nil, Vector3.new(0, 0, 45))
		end
		face(add, 0.36, 0.51, 0.13)
	end,
	PcMint = function(add)
		pc(add, "7fe08a", "d8ffd0", { "2fd06a", "b8f55a" })
		for _, side in { -1, 1 } do -- froggy eyes
			add("Ball", side * 0.2, 1.46, 0.2, 0.28, 0.28, 0.28, "7fe08a")
			add("Ball", side * 0.2, 1.48, 0.3, 0.17, 0.19, 0.12, "ffffff")
			add("Ball", side * 0.2, 1.48, 0.35, 0.08, 0.11, 0.05, "161d4a")
		end
		face(add, 0.36, 0.51, 0.13)
	end,
	PcSnow = function(add)
		pc(add, "ffffff", "dfe8ff", { "8fd0ff", "ffffff", "b8a8ff" })
	end,
	PcRainbow = function(add)
		pc(add, "15182e", "0b0d1c", { "ff4f6b", "ffd23f", "3df07a" })
		for i, color in { "ff4f6b", "ff9a1f", "ffd23f", "3df07a", "35b8ff", "a35bff" } do
			add("Block", -0.3 + i * 0.086, 1.38, 0, 0.08, 0.03, 0.95, color, "Neon")
		end
	end,
	PcGold = function(add)
		pc(add, "ffc83a", "fff0b0", { "fff6c8", "ffb52e", "fff6c8" })
		for i = -1, 1 do -- a crown
			add("Block", i * 0.2, 1.42, 0.2, 0.16, 0.16, 0.08, "ffd84a", "Foil", Vector3.new(0, 0, 45))
			add("Ball", i * 0.2, 1.55, 0.2, 0.08, 0.08, 0.08, "ff4f8a", "Neon")
		end
	end,
	Cactus = function(add)
		add("Can", 0, 0.2, 0, 0.62, 0.4, 0.62, "ff8f6b")
		add("Can", 0, 0.4, 0, 0.7, 0.1, 0.7, "ffb08a")
		add("Ball", 0, 0.75, 0, 0.5, 0.85, 0.5, "4fc46a")
		add("Ball", 0.3, 0.8, 0, 0.32, 0.2, 0.2, "4fc46a")
		add("Ball", 0.4, 0.93, 0, 0.17, 0.32, 0.17, "4fc46a")
		add("Ball", -0.3, 0.68, 0, 0.3, 0.18, 0.18, "4fc46a")
		add("Ball", -0.38, 0.8, 0, 0.16, 0.28, 0.16, "4fc46a")
		add("Ball", 0.05, 1.18, 0.04, 0.22, 0.14, 0.22, "ff6fc4")
		face(add, 0.8, 0.24, 0.1)
	end,
	Sunflower = function(add)
		add("Can", 0, 0.2, 0, 0.58, 0.4, 0.58, "5cc8ff")
		add("Can", 0, 0.4, 0, 0.66, 0.1, 0.66, "a0e4ff")
		add("Can", 0, 0.8, 0, 0.08, 0.8, 0.08, "3fae5a")
		add("Ball", 0.2, 0.72, 0, 0.34, 0.1, 0.18, "4fc46a", nil, Vector3.new(0, 0, 25))
		add("Ball", -0.2, 0.62, 0, 0.34, 0.1, 0.18, "4fc46a", nil, Vector3.new(0, 0, -25))
		for i = 0, 9 do
			local turn = i * 36
			local at = CFrame.Angles(0, 0, math.rad(turn)) * Vector3.new(0, 0.32, 0)
			add("Ball", at.X, 1.32 + at.Y, 0.06, 0.18, 0.3, 0.08, if i % 2 == 0 then "ffd23f" else "ffb52e", nil, Vector3.new(0, 0, turn))
		end
		add("Disc", 0, 1.32, 0.1, 0.46, 0.46, 0.1, "8a5a2b")
		face(add, 1.35, 0.16, 0.1)
	end,
	Blossom = function(add)
		add("Block", 0, 0.12, 0, 0.95, 0.24, 0.62, "4a3f8a")
		add("Block", 0, 0.25, 0, 0.85, 0.04, 0.52, "4fa35a")
		add("Can", -0.06, 0.5, 0, 0.14, 0.55, 0.14, "7a4a2c", nil, Vector3.new(0, 0, 14))
		add("Can", 0.06, 0.85, 0, 0.1, 0.4, 0.1, "7a4a2c", nil, Vector3.new(0, 0, -30))
		add("Ball", -0.24, 0.95, 0, 0.7, 0.44, 0.6, "ff9ed2")
		add("Ball", 0.28, 1.1, 0.02, 0.66, 0.46, 0.6, "ffb8de")
		add("Ball", 0, 1.3, -0.02, 0.6, 0.4, 0.52, "ffd0ea")
		for i, at in { Vector3.new(-0.3, 0.29, 0.18), Vector3.new(0.22, 0.29, 0.12), Vector3.new(0.34, 0.29, -0.1) } do
			add("Ball", at.X, at.Y, at.Z, 0.09, 0.03, 0.09, if i == 2 then "ffffff" else "ff9ed2")
		end
	end,
	Crystal = function(add)
		add("Can", 0, 0.08, 0, 0.95, 0.16, 0.95, "3a2f7a")
		for i, spike in { { 0, 1.05, 0, 0 }, { 0.26, 0.75, 0.1, -20 }, { -0.27, 0.8, 0.05, 20 }, { 0.12, 0.5, 0.26, -10 }, { -0.12, 0.45, 0.28, 12 } } do
			local color = ({ "a35bff", "35e6ff", "ff6fe0", "8fe3ff", "c79bff" })[i]
			local part = add("Block", spike[1], 0.1 + spike[2] / 2, spike[3], 0.2, spike[2], 0.2, color, "Neon", Vector3.new(0, 45, spike[4]))
			part.Transparency = 0.15
			if i == 1 then
				light(part, 4, 0.6)
			end
		end
	end,
	Lava = function(add)
		add("Can", 0, 0.15, 0, 0.5, 0.3, 0.5, "c4c9e0")
		local glass = add("Can", 0, 0.75, 0, 0.42, 0.95, 0.42, "8a3fff", "Neon")
		glass.Transparency = 0.35
		light(glass, 4, 0.7)
		for _, blob in { { 0.02, 0.5, 0.3 }, { -0.04, 0.8, 0.2 }, { 0.05, 1.02, 0.24 } } do
			add("Ball", blob[1], blob[2], 0.08, blob[3], blob[3], blob[3], "ff6fc4", "Neon")
		end
		add("Can", 0, 1.32, 0, 0.36, 0.2, 0.36, "c4c9e0")
	end,
	Moon = function(add)
		add("Can", 0, 0.06, 0, 0.5, 0.12, 0.5, "d9a86c", "Wood")
		light(add("Ball", 0, 0.52, 0, 0.8, 0.8, 0.8, "ffe9a8"), 4, 0.35)
		for _, hole in { { -0.16, 0.66, 0.32, 0.2 }, { 0.16, 0.44, 0.33, 0.15 }, { 0.12, 0.72, 0.29, 0.1 } } do
			add("Ball", hole[1], hole[2], hole[3], hole[4], hole[4], 0.06, "f2c65c")
		end
	end,
	Heart = function(add)
		add("Block", 0, 0.05, 0, 0.6, 0.1, 0.34, "ffffff")
		add("Can", 0, 0.2, 0, 0.06, 0.25, 0.06, "ffffff")
		light(add("Block", 0, 0.6, 0, 0.42, 0.42, 0.14, "ff4fa8", "Neon", Vector3.new(0, 0, 45)), 5, 0.7)
		for _, side in { -1, 1 } do
			add("Disc", side * 0.15, 0.75, 0, 0.42, 0.42, 0.14, "ff4fa8", "Neon")
		end
	end,
	Arch = function(add)
		for ring, color in { "ff4f6b", "ff9a1f", "ffd23f", "3df07a", "35b8ff", "a35bff" } do
			local radius = 0.68 - ring * 0.07
			for i = 0, 8 do
				local turn = math.rad(i * 20 + 10)
				local part = add("Block", math.cos(turn) * radius, 0.06 + math.sin(turn) * radius, 0, 0.072, radius * 0.37, 0.12, color, "Neon", Vector3.new(0, 0, math.deg(turn)))
				if ring == 3 and i == 4 then
					light(part, 4, 0.5)
				end
			end
		end
		for _, side in { -1, 1 } do
			add("Ball", side * 0.45, 0.12, 0.05, 0.42, 0.24, 0.32, "ffffff")
			add("Ball", side * 0.3, 0.1, 0.1, 0.28, 0.18, 0.24, "eaf2ff")
		end
	end,
	Teddy = function(add)
		add("Ball", 0, 0.32, 0, 0.6, 0.62, 0.5, "c98a4b")
		add("Ball", 0, 0.32, 0.16, 0.38, 0.42, 0.24, "f0cfa0")
		add("Ball", 0, 0.76, 0.02, 0.54, 0.48, 0.46, "c98a4b")
		add("Ball", 0, 0.68, 0.2, 0.24, 0.18, 0.16, "f0cfa0")
		add("Ball", 0, 0.73, 0.28, 0.08, 0.06, 0.05, "3a2118")
		for _, side in { -1, 1 } do
			add("Ball", side * 0.2, 0.97, 0, 0.2, 0.2, 0.12, "c98a4b")
			add("Ball", side * 0.2, 0.97, 0.04, 0.11, 0.11, 0.08, "ff9ecb")
			add("Ball", side * 0.12, 0.8, 0.23, 0.07, 0.09, 0.05, "161d4a")
			add("Ball", side * 0.3, 0.4, 0.12, 0.18, 0.34, 0.18, "c98a4b", nil, Vector3.new(-30, 0, side * 25))
			add("Ball", side * 0.2, 0.1, 0.24, 0.22, 0.22, 0.3, "c98a4b")
		end
		add("Block", 0, 0.54, 0.24, 0.12, 0.1, 0.06, "ff4f8a")
		for _, side in { -1, 1 } do
			add("Ball", side * 0.11, 0.54, 0.24, 0.17, 0.14, 0.06, "ff6fa8")
		end
	end,
	Cube = function(add)
		local colors = { "ff4f6b", "ffd23f", "3df07a", "35b8ff", "ff9a1f", "ffffff" }
		add("Block", 0, 0.3, 0, 0.58, 0.58, 0.58, "161d4a")
		for a = -1, 1 do
			for b = -1, 1 do
				local pick = (a * 5 + b * 7 + 20) % 6
				add("Block", a * 0.19, 0.3 + b * 0.19, 0.29, 0.165, 0.165, 0.03, colors[pick + 1])
				add("Block", 0.29, 0.3 + b * 0.19, a * 0.19, 0.03, 0.165, 0.165, colors[(pick + 2) % 6 + 1])
				add("Block", -0.29, 0.3 + b * 0.19, a * 0.19, 0.03, 0.165, 0.165, colors[(pick + 4) % 6 + 1])
				add("Block", a * 0.19, 0.59, b * 0.19, 0.165, 0.03, 0.165, colors[(pick + 3) % 6 + 1])
			end
		end
	end,
	Dino = function(add)
		add("Ball", 0, 0.36, -0.04, 0.5, 0.56, 0.5, "5fd67a")
		add("Ball", 0, 0.32, 0.12, 0.32, 0.4, 0.26, "d8ffb8")
		add("Ball", 0, 0.8, 0.06, 0.5, 0.42, 0.5, "5fd67a")
		add("Ball", 0, 0.72, 0.26, 0.36, 0.22, 0.24, "7fe896")
		add("Ball", 0.02, 0.2, -0.36, 0.2, 0.2, 0.4, "5fd67a", nil, Vector3.new(25, 0, 0))
		for i, y in { 1.02, 0.9, 0.62, 0.42 } do
			add("Block", 0, y, -0.1 - i * 0.06, 0.06, 0.14, 0.14, "ff9a1f", nil, Vector3.new(45, 0, 0))
		end
		for _, side in { -1, 1 } do
			add("Ball", side * 0.14, 0.09, 0.08, 0.18, 0.18, 0.28, "5fd67a")
			add("Ball", side * 0.22, 0.46, 0.2, 0.08, 0.08, 0.18, "5fd67a")
			add("Ball", side * 0.16, 0.88, 0.25, 0.11, 0.13, 0.08, "ffffff")
			add("Ball", side * 0.16, 0.88, 0.29, 0.06, 0.09, 0.04, "161d4a")
			add("Ball", side * 0.07, 0.75, 0.375, 0.03, 0.03, 0.03, "2f7a44")
		end
	end,
	Robot = function(add)
		add("Block", 0, 0.42, 0, 0.44, 0.4, 0.34, "e9eefc")
		add("Disc", 0, 0.42, 0.18, 0.18, 0.18, 0.04, "35e6ff", "Neon")
		add("Block", 0, 0.86, 0, 0.58, 0.42, 0.42, "8fb4ff")
		add("Block", 0, 0.86, 0.21, 0.46, 0.3, 0.03, "10132e")
		add("Can", 0, 1.13, 0, 0.04, 0.14, 0.04, "c4c9e0")
		add("Ball", 0, 1.22, 0, 0.12, 0.12, 0.12, "ff4fa8", "Neon")
		for _, side in { -1, 1 } do
			add("Ball", side * 0.11, 0.88, 0.23, 0.1, 0.13, 0.04, "35e6ff", "Neon")
			add("Block", side * 0.12, 0.11, 0.02, 0.14, 0.22, 0.2, "8fb4ff")
			add("Block", side * 0.29, 0.42, 0.03, 0.1, 0.3, 0.12, "8fb4ff", nil, Vector3.new(0, 0, side * 14))
			add("Disc", side * 0.31, 0.86, 0, 0.16, 0.16, 0.16, "ff9a1f")
		end
		add("Block", 0, 0.77, 0.23, 0.12, 0.03, 0.03, "35e6ff", "Neon")
	end,
	Trophy = function(add)
		add("Block", 0, 0.12, 0, 0.56, 0.24, 0.42, "3a2118", "Wood")
		add("Block", 0, 0.13, 0.215, 0.3, 0.12, 0.02, "ffd23f")
		add("Can", 0, 0.36, 0, 0.12, 0.26, 0.12, "ffc83a", "Foil")
		add("Can", 0, 0.76, 0, 0.52, 0.5, 0.52, "ffd23f", "Foil")
		add("Ball", 0, 0.53, 0, 0.52, 0.34, 0.52, "ffd23f", "Foil")
		add("Can", 0, 1.02, 0, 0.6, 0.06, 0.6, "fff0a0", "Foil")
		add("Ball", 0, 0.76, 0.27, 0.2, 0.2, 0.06, "fff6c8")
		for _, side in { -1, 1 } do
			add("Block", side * 0.33, 0.9, 0, 0.14, 0.06, 0.07, "ffc83a", "Foil")
			add("Block", side * 0.38, 0.77, 0, 0.06, 0.28, 0.07, "ffc83a", "Foil")
			add("Block", side * 0.32, 0.64, 0, 0.14, 0.06, 0.07, "ffc83a", "Foil")
		end
	end,
	Donut = function(add)
		add("Can", 0, 0.02, 0, 0.72, 0.04, 0.72, "ffffff")
		for i = 0, 9 do
			local turn = math.rad(i * 36)
			local x, z = math.cos(turn) * 0.18, math.sin(turn) * 0.18
			add("Ball", x, 0.13, z, 0.24, 0.2, 0.24, "e0a860")
			add("Ball", x, 0.17, z, 0.23, 0.17, 0.23, "ff8fcf")
			add("Block", x * 1.1, 0.262, z * 1.1, 0.07, 0.02, 0.025, ({ "ffffff", "35e6ff", "ffd23f", "7de04a" })[i % 4 + 1], nil, Vector3.new(0, i * 50, 0))
		end
	end,
	Boba = function(add)
		add("Can", 0, 0.36, 0, 0.44, 0.72, 0.44, "e8b98a")
		add("Can", 0, 0.62, 0, 0.45, 0.22, 0.45, "ffe6cc")
		add("Can", 0, 0.75, 0, 0.5, 0.06, 0.5, "ff8fcf")
		add("Can", 0.05, 0.92, 0, 0.09, 0.5, 0.09, "ff4fa8", nil, Vector3.new(0, 0, -8))
		for i, at in { Vector3.new(-0.13, 0.08, 0.17), Vector3.new(0.02, 0.07, 0.21), Vector3.new(0.15, 0.09, 0.16), Vector3.new(-0.06, 0.19, 0.2), Vector3.new(0.1, 0.2, 0.19) } do
			add("Ball", at.X, at.Y, at.Z, 0.11, 0.11, 0.07, "3a2118")
		end
		face(add, 0.48, 0.22, 0.09)
	end,
	Cake = function(add)
		add("Can", 0, 0.03, 0, 0.78, 0.06, 0.78, "ffffff")
		add("Can", 0, 0.2, 0, 0.62, 0.3, 0.62, "ffd9ec")
		add("Can", 0, 0.38, 0, 0.64, 0.08, 0.64, "ff8fcf")
		for i = 0, 7 do
			local turn = math.rad(i * 45)
			add("Ball", math.cos(turn) * 0.27, 0.35, math.sin(turn) * 0.27, 0.13, if i % 2 == 0 then 0.24 else 0.16, 0.13, "ff8fcf")
			add("Ball", math.cos(turn) * 0.22, 0.44, math.sin(turn) * 0.22, 0.1, 0.09, 0.1, "ffffff")
		end
		add("Can", 0, 0.52, 0, 0.06, 0.2, 0.06, "35b8ff")
		add("Ball", 0, 0.68, 0, 0.08, 0.13, 0.08, "ffb52e", "Neon")
	end,
	Ramen = function(add)
		add("Can", 0, 0.05, 0, 0.42, 0.1, 0.42, "c4283c")
		add("Ball", 0, 0.27, 0, 0.86, 0.5, 0.86, "e8304a")
		add("Can", 0, 0.38, 0, 0.88, 0.12, 0.88, "ffffff")
		add("Can", 0, 0.42, 0, 0.78, 0.06, 0.78, "f0a84a")
		for i = -2, 2 do
			add("Block", i * 0.1 - 0.05, 0.455, 0.08, 0.05, 0.03, 0.44, "ffe6a0", nil, Vector3.new(0, i * 9, 0))
		end
		add("Ball", 0.18, 0.47, 0.16, 0.24, 0.12, 0.2, "ffffff")
		add("Ball", 0.18, 0.52, 0.16, 0.12, 0.06, 0.1, "ffb52e")
		add("Can", -0.2, 0.47, 0.2, 0.18, 0.04, 0.18, "ffffff")
		add("Can", -0.2, 0.48, 0.2, 0.08, 0.04, 0.08, "ff6fc4")
		add("Block", 0.05, 0.56, -0.24, 0.24, 0.26, 0.03, "1f4a34")
		for _, side in { 0, 0.09 } do
			add("Block", -0.28 + side, 0.52, -0.04, 0.03, 0.03, 0.85, "8a5a2b", nil, Vector3.new(12, 18, 0))
		end
	end,
}

local DeskModels = {}

-- A new model of a bought thing, or nil for the ones in DeskProps. Its pivot is the middle of its bottom.
function DeskModels.Build(id: string): Model?
	local build = BUILD[id]
	if not build then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = id
	build(adder(model))
	model.WorldPivot = CFrame.identity
	return model
end

-- A picture of it, filling the parent. False if there is no model, so an emoji can stand in.
function DeskModels.Show(parent: GuiObject, id: string): boolean
	local model = DeskModels.Build(id)
	if not model then
		return false
	end
	local frame = Instance.new("ViewportFrame")
	frame.Name = "Thing"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Ambient = Color3.fromRGB(150, 146, 170)
	frame.LightColor = Color3.fromRGB(190, 186, 200)
	frame.LightDirection = Vector3.new(-0.5, -1, -0.8)
	frame.ZIndex = parent.ZIndex + 1
	model.Parent = frame
	local box, size = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 25
	local far = math.max(size.X * 1.15, size.Y) * 2.7 + size.Z / 2
	camera.CFrame = CFrame.lookAt(box.Position + Vector3.new(far * 0.35, far * 0.3, far * 0.9), box.Position)
	camera.Parent = frame
	frame.CurrentCamera = camera
	frame.Parent = parent
	return true
end

return DeskModels
