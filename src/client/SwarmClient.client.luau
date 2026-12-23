--!strict
-- The SWARM switch above the cards, and the crowd of little agents that fly around the monitor during a swarm build.
-- Show only: the server takes the coins and decides everything.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Swarm = require(Shared:WaitForChild("Swarm"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: SurfaceGui
local header = hud:WaitForChild("CardPickerFrame"):WaitForChild("Header")
local title = header:WaitForChild("TitleLabel") :: TextLabel
local subtitle = header:WaitForChild("SubtitleLabel") :: TextLabel
local button = header:WaitForChild("SwarmButton") :: TextButton
local buttonLabel = button:WaitForChild("Label") :: TextLabel
local buttonGradient = button:WaitForChild("UIGradient") :: UIGradient
local sfx = SoundService:WaitForChild("SFX")
local clickSfx = sfx:WaitForChild("ButtonClick") :: Sound
local chirpSfx = sfx:WaitForChild("PetVoice") :: Sound

local PLAIN_TITLE = title.Text

-- The switch. TycoonClient reads the SwarmOn attribute for the numbers on the cards and for RequestBuild.
local function setSwarm(on: boolean)
	hud:SetAttribute("SwarmOn", on)
	buttonLabel.Text = if on then "🤖 SWARM: ON" else "🤖 SWARM: OFF"
	buttonGradient.Color = UITheme.Button(if on then "Go" else "Off")
	title.Text = if on then "SEND IN THE AGENTS!" else PLAIN_TITLE
end

local function refresh(data: any)
	local unlocked = Swarm.IsUnlocked(data.Rebirths)
	button.Visible = unlocked
	subtitle.Visible = not unlocked
end

button.Activated:Connect(function()
	clickSfx:Play()
	setSwarm(not hud:GetAttribute("SwarmOn"))
end)

-- The agents
local AGENTS = 14
local FLY_SECONDS = 0.5 -- to fly in, and out again
local LAP_SECONDS = 11
local COLORS = { Color3.fromHex("22c1ff"), Color3.fromHex("ff7be5"), Color3.fromHex("ffd23f"), Color3.fromHex("58f05c") }
local SHAPE: { { Size: Vector3, At: Vector3, Color: Color3?, Glows: boolean } } = {
	{ Size = Vector3.one * 0.34, At = Vector3.zero, Glows = false }, -- body, in the agent's own color
	{ Size = Vector3.new(0.27, 0.19, 0.12), At = Vector3.new(0, 0.02, 0.13), Color = UITheme.Ink, Glows = false }, -- face
	{ Size = Vector3.one * 0.06, At = Vector3.new(-0.06, 0.03, 0.185), Color = Color3.new(1, 1, 1), Glows = true },
	{ Size = Vector3.one * 0.06, At = Vector3.new(0.06, 0.03, 0.185), Color = Color3.new(1, 1, 1), Glows = true },
	{ Size = Vector3.one * 0.09, At = Vector3.new(0, 0.23, 0), Glows = true }, -- antenna light
}

local crowd: Folder? = nil

local function makeAgent(folder: Folder, color: Color3): { BasePart }
	local parts = {}
	for i, piece in SHAPE do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false -- so they never block a tap on the screen
		part.CanTouch = false
		part.CastShadow = false
		part.Size = piece.Size
		part.Color = piece.Color or color
		part.Material = if piece.Glows then Enum.Material.Neon else Enum.Material.SmoothPlastic
		local ball = Instance.new("SpecialMesh")
		ball.MeshType = Enum.MeshType.Sphere
		ball.Parent = part
		part.Parent = folder
		parts[i] = part
	end
	return parts
end

-- A spot on the monitor's frame: 0 to 1 goes once around, clockwise from the top left.
local function onFrame(along: number, halfX: number, halfY: number): Vector3
	local distance = along % 1 * 4 * (halfX + halfY)
	if distance < 2 * halfX then
		return Vector3.new(distance - halfX, halfY, 0)
	end
	distance -= 2 * halfX
	if distance < 2 * halfY then
		return Vector3.new(halfX, halfY - distance, 0)
	end
	distance -= 2 * halfY
	if distance < 2 * halfX then
		return Vector3.new(halfX - distance, -halfY, 0)
	end
	return Vector3.new(-halfX, distance - 2 * halfX - halfY, 0)
end

local function sendAgents(endTime: number)
	local screen = hud.Adornee :: BasePart
	local folder = Instance.new("Folder")
	folder.Name = "AgentSwarm"
	crowd = folder
	local agents = {}
	for i = 1, AGENTS do
		agents[i] = makeAgent(folder, COLORS[(i - 1) % #COLORS + 1])
	end
	folder.Parent = workspace

	local calm = GuiService.ReducedMotionEnabled
	local halfX, halfY = screen.Size.X / 2 + 0.25, screen.Size.Y / 2 + 0.05
	local start = os.clock()
	local connection
	connection = RunService.RenderStepped:Connect(function()
		local now = os.clock() - start
		local left = endTime - workspace:GetServerTimeNow()
		if left <= 0 or crowd ~= folder then
			connection:Disconnect()
			folder:Destroy()
			return
		end
		local parts, frames = {}, {}
		for i, agent in agents do
			local near = if calm then 1 else math.clamp(math.min(now, left) / FLY_SECONDS, 0, 1)
			local moving = if calm then 0 else now
			local spot = onFrame(i / AGENTS + moving / LAP_SECONDS, halfX, halfY) * (1 + 0.8 * (1 - near) ^ 2)
			local bob = Vector3.new(math.sin(moving * 3 + i * 2) * 0.05, math.sin(moving * 7 + i) * 0.07, 0.3)
			local frame = screen.CFrame * CFrame.new(spot + bob) * CFrame.Angles(math.sin(moving * 5 + i) * 0.25, math.sin(moving * 2 + i) * 0.4, math.sin(moving * 6 + i) * 0.2)
			for p, part in agent do
				table.insert(parts, part)
				table.insert(frames, frame * CFrame.new(SHAPE[p].At))
			end
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)

	for i = 1, 3 do
		task.delay(i * 0.13, function()
			local chirp = chirpSfx:Clone()
			chirp.PlaybackSpeed = chirpSfx.PlaybackSpeed * (1.2 + i * 0.2)
			chirp.PlayOnRemove = false
			chirp.Parent = sfx
			chirp:Play()
			chirp.Ended:Once(function()
				chirp:Destroy()
			end)
		end)
	end
end

(hud:WaitForChild("BuildShown") :: BindableEvent).Event:Connect(function(build: any)
	crowd = nil -- the old crowd sees this and leaves
	if build.SwarmCost > 0 then
		sendAgents(build.EndTime)
	end
end);

(Remotes:WaitForChild("DataChanged") :: RemoteEvent).OnClientEvent:Connect(refresh)
setSwarm(false)

task.spawn(function()
	local getState = Remotes:WaitForChild("GetState") :: RemoteFunction
	while true do
		local ok, state = pcall(getState.InvokeServer, getState)
		if ok and state then
			refresh(state.Data)
			return
		end
		task.wait(1)
	end
end)
