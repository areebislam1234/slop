--!strict
-- Rebirth monitors: a frame of cut gemstones with a sparkle of light running around it, and a glow on the wall.
-- Only on the desk the player looks at, their own or the one they visit: the camera never sees the others. The server only sets the desk's Rebirths attribute.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Rebirths = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Rebirths"))
local gemTemplate = ReplicatedStorage:WaitForChild("MonitorGem") :: BasePart -- 1 stud wide, front facet toward Z
local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD")
local desks = workspace:WaitForChild("Office"):WaitForChild("Desks")

local GEM = 0.3 -- studs across
local CORNER_GEM = 0.62
local TOP_GEM = 0.56
local GLINT = TweenInfo.new(0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, true) -- flashes and fades back
local LAP_SECONDS = 1.6 -- for the light to run around the frame
local REST_SECONDS = 1.6

-- Sparkles drift away from one edge, so they never cover the screen.
local function addSparkles(folder: Folder, monitor: BasePart, size: Vector3, offset: Vector3, face: Enum.NormalId, color: Color3)
	local edge = Instance.new("Part")
	edge.Anchored = true
	edge.CanCollide = false
	edge.CanQuery = false
	edge.CanTouch = false
	edge.Transparency = 1
	edge.Size = size
	edge.CFrame = monitor.CFrame * CFrame.new(offset)
	edge.Parent = folder

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkles.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	sparkles.LightEmission = 1
	sparkles.Rate = 6
	sparkles.Lifetime = NumberRange.new(0.7, 1.4)
	sparkles.Speed = NumberRange.new(0.15, 0.4)
	sparkles.EmissionDirection = face
	sparkles.Rotation = NumberRange.new(0, 360)
	sparkles.RotSpeed = NumberRange.new(-90, 90)
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 0.2),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkles.Parent = edge
end

-- Gems in order around the frame, starting at the top left, so light can run through them.
local function addGems(folder: Folder, monitor: BasePart, color: Color3): { BasePart }
	local gems: { BasePart } = {}
	local halfX, halfY = monitor.Size.X / 2, monitor.Size.Y / 2
	local front = monitor.Size.Z / 2

	local function addGem(x: number, y: number, width: number)
		local gem = gemTemplate:Clone()
		gem.Size = Vector3.new(width, width, gemTemplate.Size.Z * width)
		gem.CFrame = monitor.CFrame * CFrame.new(x, y, front)
		-- Neighbors differ a little, like real stones.
		gem.Color = color:Lerp(if #gems % 2 == 0 then Color3.new(1, 1, 1) else Color3.new(0, 0, 0), if #gems % 2 == 0 then 0.05 else 0.25)
		gem.Reflectance = 0.04
		gem.Parent = folder
		table.insert(gems, gem)
	end
	local function addSide(fromX: number, fromY: number, toX: number, toY: number)
		addGem(fromX, fromY, CORNER_GEM)
		local length = math.max(math.abs(toX - fromX), math.abs(toY - fromY))
		local count = math.floor((length - CORNER_GEM) / GEM)
		for i = 1, count do
			local along = (CORNER_GEM / 2 + (i - 0.5) * (length - CORNER_GEM) / count) / length
			addGem(fromX + (toX - fromX) * along, fromY + (toY - fromY) * along, GEM)
		end
	end
	addSide(-halfX, halfY, halfX, halfY)
	addSide(halfX, halfY, halfX, -halfY)
	addSide(halfX, -halfY, -halfX, -halfY)
	addSide(-halfX, -halfY, -halfX, halfY)
	addGem(0, halfY + 0.12, TOP_GEM)
	return gems
end

local function dress(desk: Instance)
	local monitor = desk:WaitForChild("Monitor") :: BasePart
	local stand = desk:WaitForChild("MonitorStand") :: BasePart
	local plainColor = monitor.Color
	local effects: Folder? = nil

	local function refresh()
		if effects then
			effects:Destroy()
			effects = nil
		end
		local seen = desk:GetAttribute("OwnerUserId") == (hud:GetAttribute("VisitUserId") or Players.LocalPlayer.UserId)
		local rebirths = if seen then desk:GetAttribute("Rebirths") or 0 else 0
		local paint = if seen then hud:GetAttribute("MonitorPaint") else nil -- from the desk shop, set by DeskStage
		stand.Color = paint or plainColor
		if rebirths == 0 then
			monitor.Color = paint or plainColor
			return
		end
		local color = paint or Rebirths.MonitorSkin(rebirths).Color
		monitor.Color = color:Lerp(Color3.new(0, 0, 0), 0.45) -- the setting the gems sit in

		local folder = Instance.new("Folder")
		folder.Name = "SkinEffects"
		effects = folder
		local gems = addGems(folder, monitor, color)

		-- Lights up the wall behind the monitor.
		local lamp = Instance.new("Attachment")
		lamp.Position = Vector3.new(0, 0, -1)
		local glow = Instance.new("PointLight")
		glow.Color = color
		glow.Range = 9
		glow.Brightness = 0.8
		glow.Parent = lamp
		lamp.Parent = monitor
		folder.Destroying:Once(function()
			lamp:Destroy()
		end)
		folder.Parent = monitor

		if GuiService.ReducedMotionEnabled then
			return
		end
		local size = monitor.Size
		addSparkles(folder, monitor, Vector3.new(size.X, 0.1, 0.1), Vector3.new(0, size.Y / 2, size.Z / 2), Enum.NormalId.Top, color)
		addSparkles(folder, monitor, Vector3.new(0.1, size.Y, 0.1), Vector3.new(-size.X / 2, 0, size.Z / 2), Enum.NormalId.Left, color)
		addSparkles(folder, monitor, Vector3.new(0.1, size.Y, 0.1), Vector3.new(size.X / 2, 0, size.Z / 2), Enum.NormalId.Right, color)
		task.spawn(function()
			while effects == folder do
				for _, gem in gems do
					TweenService:Create(gem, GLINT, { Color = gem.Color:Lerp(Color3.new(1, 1, 1), 0.8) }):Play()
					task.wait(LAP_SECONDS / #gems)
					if effects ~= folder then
						return
					end
				end
				task.wait(REST_SECONDS)
			end
		end)
	end

	desk:GetAttributeChangedSignal("Rebirths"):Connect(refresh)
	hud:GetAttributeChangedSignal("MonitorPaint"):Connect(refresh)
	hud:GetAttributeChangedSignal("VisitUserId"):Connect(refresh)
	refresh()
end

for _, desk in desks:GetChildren() do
	task.spawn(dress, desk)
end
desks.ChildAdded:Connect(dress)
