--!strict
-- Client only. A small living picture of a pet: Show(tile, "Rex") for an icon, or Fill(viewportFrame, "Rex"). The pet breathes, blinks, and now and then does one of its moves.
-- It only moves while it can be seen, and stands still with reduced motion.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FRAME_SECONDS = 1 / 30
local MOVE_SECONDS = 1.4
local REST_SECONDS = 0.9
local MOVES: { [string]: { string } } = {
	Byte = { "Look", "Hop", "Wave" },
	Zippy = { "Hop", "Prance", "Wave" },
	Dozer = { "Nap", "Look", "Nap", "Wave" },
	Nova = { "Stomp", "Wave", "Twirl" },
	Pebble = { "Look", "Wave", "Nap" },
	Comet = { "Hop", "Twirl", "Wave" },
	Mochi = { "Prance", "Wave", "Look" },
	Astro = { "Twirl", "Hop", "Look" },
	Buzz = { "Look", "Twirl", "Hop" },
	Bloop = { "Prance", "Hop", "Wave" },
	Boo = { "Twirl", "Look", "Wave" },
	Rosie = { "Hop", "Wave", "Prance" },
	Frosty = { "Prance", "Wave", "Stomp" },
	Flutter = { "Twirl", "Wave", "Look" },
	Rex = { "Stomp", "Look", "Wave" },
	Starla = { "Prance", "Wave", "Twirl" },
}
local ANY_MOVES = { "Wave", "Look", "Hop" }
local FAST_WINGS: { [string]: boolean } = { Flutter = true, Buzz = true }
local MANY = 4 -- with more pets than this on the screen, each one moves every other frame

type Piece = { Part: BasePart, Rest: CFrame, Size: Vector3, Group: string, Side: number }
type View = { Frame: ViewportFrame, Parents: { GuiObject }, Pieces: { Piece }, Moves: { string }, FastWings: boolean, Offset: number }

local views: { View } = {}
local rng = Random.new()

local function groupOf(name: string, at: Vector3): string
	if name:find("^Wing") or name == "Feather" or name == "Flipper" then
		return "Wing"
	elseif name:find("^Paw") then
		return "Paw"
	elseif name:find("^Tail") then
		return "Tail"
	elseif at.Y > 0.5 and name ~= "Plate" and not (name == "Spike" and at.Z > 0.3) then
		return if name == "Eye" then "Eye" else "Head"
	end
	return "Body"
end

local function turnAround(hinge: Vector3, turn: CFrame): CFrame
	return CFrame.new(hinge) * turn * CFrame.new(-hinge)
end

local function pose(view: View, now: number, still: boolean)
	local t = if still then 0 else now + view.Offset
	local round = MOVE_SECONDS + REST_SECONDS
	local move = view.Moves[t // round % #view.Moves + 1]
	local part = math.min(t % round / MOVE_SECONDS, 1) -- 0 to 1 through the move, then a rest
	local bump = math.sin(part * math.pi)

	local lift, spin, lean = math.sin(t * 2.4) * 0.06, 0.3 + math.sin(t * 0.9) * 0.16, 0
	local wave, look, nod = 0, math.sin(t * 1.3) * 0.08, 0
	if move == "Twirl" then
		spin += part * part * (3 - 2 * part) * math.pi * 2
		lift += bump * 0.14
	elseif move == "Wave" then
		wave, lean = bump, bump * 0.12
	elseif move == "Look" then
		look += math.sin(part * math.pi * 2) * 0.5
	elseif move == "Hop" then
		lift += math.abs(math.sin(part * math.pi * 2)) * 0.22
	elseif move == "Prance" then
		lift += math.abs(math.sin(part * math.pi * 3)) * 0.2
		lean = math.sin(part * math.pi * 3) * 0.16
	elseif move == "Stomp" then
		lean = math.sin(part * math.pi * 4) * 0.2 * bump
		lift += math.abs(math.sin(part * math.pi * 4)) * 0.12
		nod = bump * 0.22 -- head up: rawr!
	elseif move == "Nap" then
		nod, lean = -bump * 0.3, bump * 0.1
	end

	local body = CFrame.new(0, lift, 0) * CFrame.Angles(0, spin, lean)
	local head = body * turnAround(Vector3.new(0, 0.45, 0), CFrame.Angles(nod, look, 0))
	local tail = body * turnAround(Vector3.new(0, -0.3, 0.3), CFrame.Angles(0, math.sin(t * 5) * 0.3, 0))
	local flap = if view.FastWings then math.sin(t * 11) * 0.45 - 0.15 else math.sin(t * 4) * 0.2
	local blink = not still and (t % 3.7 < 0.13 or (move == "Nap" and bump > 0.35))
	for _, piece in view.Pieces do
		local at = body
		if piece.Group == "Head" or piece.Group == "Eye" then
			at = head
		elseif piece.Group == "Tail" then
			at = tail
		elseif piece.Group == "Wing" and not still then
			at = body * turnAround(Vector3.new(piece.Side * 0.2, 0, 0.4), CFrame.Angles(0, flap * piece.Side, 0))
		elseif piece.Group == "Paw" then
			local swing = if piece.Side < 0 and wave > 0 then CFrame.Angles(0, 0, -wave * (2.1 + math.sin(t * 16) * 0.35)) else CFrame.Angles(math.sin(t * 2.4 + piece.Side) * 0.18, 0, 0)
			at = body * turnAround(Vector3.new(piece.Side * 0.5, 0.15, -0.1), swing)
		elseif piece.Part.Name == "Body" then
			piece.Part.Size = piece.Size * (1 + math.sin(t * 2.4) * 0.02)
		end
		piece.Part.CFrame = at * piece.Rest
		if piece.Group == "Eye" then
			piece.Part.Size = if blink then piece.Size * Vector3.new(1, 0.14, 1) else piece.Size
		end
	end
end

local function canSee(view: View): boolean
	for _, parent in view.Parents do
		if not parent.Visible then
			return false
		elseif parent:IsA("ScrollingFrame") then
			local y = view.Frame.AbsolutePosition.Y - parent.AbsolutePosition.Y
			if y > parent.AbsoluteSize.Y or y + view.Frame.AbsoluteSize.Y < 0 then
				return false
			end
		end
	end
	return true
end

local PetView = {}

-- Fills the tile with the pet. It sticks out a little over the edge.
function PetView.Show(tile: GuiObject, petId: string): ViewportFrame
	local frame = Instance.new("ViewportFrame")
	frame.Name = "Pet"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.46)
	frame.Size = UDim2.fromScale(1.36, 1.36)
	frame.BackgroundTransparency = 1
	frame.Ambient = Color3.fromRGB(120, 116, 140)
	frame.LightColor = Color3.fromRGB(190, 186, 200)
	frame.LightDirection = Vector3.new(-0.4, -1, 0.8)
	frame.ZIndex = 3
	frame.Parent = tile
	PetView.Fill(frame, petId)
	return frame
end

-- Puts the pet into a ViewportFrame that is already in its place.
function PetView.Fill(frame: ViewportFrame, petId: string)
	local model = ReplicatedStorage:WaitForChild("Pets"):WaitForChild(petId):Clone() :: Model
	local middle = model:GetPivot()
	local box, size = model:GetBoundingBox()
	local pieces: { Piece } = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local rest = middle:ToObjectSpace(part.CFrame)
			part.Anchored = true
			table.insert(pieces, { Part = part, Rest = rest, Size = part.Size, Group = groupOf(part.Name, rest.Position), Side = if rest.X < 0 then -1 else 1 })
		elseif part:IsA("ParticleEmitter") or part:IsA("Light") then
			part:Destroy() -- not drawn in here
		end
	end
	model.Parent = frame

	local center = middle:PointToObjectSpace(box.Position)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt(Vector3.new(0, center.Y + 0.35, -math.max(size.X * 0.85, size.Y) * 1.95), Vector3.new(0, center.Y + 0.08, 0))
	camera.Parent = frame
	frame.CurrentCamera = camera

	local parents: { GuiObject } = {}
	local parent: Instance? = frame.Parent
	while parent and parent:IsA("GuiObject") do
		table.insert(parents, parent)
		parent = parent.Parent
	end
	local view: View = { Frame = frame, Parents = parents, Pieces = pieces, Moves = MOVES[petId] or ANY_MOVES, FastWings = FAST_WINGS[petId] == true, Offset = rng:NextNumber(0, 20) }
	pose(view, 0, true)
	table.insert(views, view)
	frame.Destroying:Once(function()
		local at = table.find(views, view)
		if at then
			table.remove(views, at)
		end
	end)
end

local waited, turn = 0, 0
RunService.Heartbeat:Connect(function(dt)
	waited += dt
	if waited < FRAME_SECONDS or GuiService.ReducedMotionEnabled then
		return
	end
	waited = 0
	turn = 1 - turn
	local seen = {}
	for _, view in views do
		if canSee(view) then
			table.insert(seen, view)
		end
	end
	for i, view in seen do
		if #seen <= MANY or i % 2 == turn then
			pose(view, os.clock(), false)
		end
	end
end)

return PetView
