--!strict
-- The Pets window and the equipped pet that floats beside the monitor. Show only: the server owns pets and their bonuses.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Pets = require(Shared:WaitForChild("Pets"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local petModels = ReplicatedStorage:WaitForChild("Pets")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: SurfaceGui
local cards = hud:WaitForChild("PetsWindow"):WaitForChild("Body")
local clickSfx = SoundService:WaitForChild("SFX"):WaitForChild("ButtonClick") :: Sound

local PET_DEPTH = 2.6 -- studs from the camera, in front of everything on the desk
local PET_MODEL_WIDTH = 2.3 -- studs at scale 1, without wings
local HOP_SECONDS = 0.7

local coins = 0
local owned: { [string]: boolean } = {}
local equipped = ""
local deskPet: Model? = nil
local hopStart = -HOP_SECONDS

local function hop()
	hopStart = os.clock()
end

local function showDeskPet(petId: string)
	if deskPet then
		deskPet:Destroy()
	end
	local template = petModels:FindFirstChild(petId)
	if not template then
		return
	end
	local pet = template:Clone() :: Model
	pet.Parent = workspace
	deskPet = pet
	hop()
end

local function refreshCards()
	for _, pet in Pets.List do
		local card = cards:FindFirstChild(pet.Id) :: TextButton
		local strip = card:FindFirstChild("ActionStrip") :: Frame
		local gradient = strip:FindFirstChildOfClass("UIGradient") :: UIGradient
		local text, kind: UITheme.ButtonKind = "BUY: " .. string.format("%d", pet.Cost):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""), "Off"
		if pet.Id == equipped then
			text = "ON DESK"
		elseif owned[pet.Id] then
			text, kind = "USE", "Go"
		elseif coins >= pet.Cost then
			kind = "Reward"
		end
		(strip:FindFirstChild("ActionLabel") :: TextLabel).Text = text
		gradient.Color = UITheme.Button(kind)
	end
end

local function applyData(data: any)
	coins, owned = data.VibeCoin, data.OwnedPets
	if data.EquippedPet ~= equipped then
		equipped = data.EquippedPet
		showDeskPet(equipped)
	end
	refreshCards()
end

for _, pet in Pets.List do
	local card = cards:WaitForChild(pet.Id) :: TextButton
	(card:WaitForChild("NameLabel") :: TextLabel).Text = pet.Name;
	(card:WaitForChild("PerkLabel") :: TextLabel).Text = pet.Perk

	local view = card:WaitForChild("View") :: ViewportFrame
	local model = petModels:WaitForChild(pet.Id):Clone() :: Model
	model:PivotTo(CFrame.Angles(0, 0.3, 0))
	model.Parent = view
	local box, size = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt(box.Position + Vector3.new(0, 0.3, -math.max(size.X, size.Y) * 2.25), box.Position)
	camera.Parent = view
	view.CurrentCamera = camera

	local busy = false
	card.Activated:Connect(function()
		if busy or pet.Id == equipped then
			return
		end
		busy = true
		clickSfx:Play()
		local remote = (if owned[pet.Id] then Remotes:WaitForChild("EquipPet") else Remotes:WaitForChild("BuyPet")) :: RemoteFunction
		local ok, result = pcall(remote.InvokeServer, remote, pet.Id)
		busy = false
		if ok and result.Reason == "NotEnoughVibeCoin" then
			local stroke = card:FindFirstChildOfClass("UIStroke") :: UIStroke
			stroke.Color = UITheme.Bad
			task.delay(0.35, function()
				stroke.Color = UITheme.Ink
			end)
		end
	end)
end

(Remotes:WaitForChild("DataChanged") :: RemoteEvent).OnClientEvent:Connect(applyData);
(Remotes:WaitForChild("BuildCompleted") :: RemoteEvent).OnClientEvent:Connect(hop) -- the pet cheers for every app

task.spawn(function()
	local getState = Remotes:WaitForChild("GetState") :: RemoteFunction
	while equipped == "" do
		local ok, state = pcall(getState.InvokeServer, getState)
		if ok and state then
			applyData(state.Data)
		else
			task.wait(1)
		end
	end
end)

-- Float in the gap to the right of the monitor, sized to fit it on any screen.
RunService.RenderStepped:Connect(function()
	local pet, screen, camera = deskPet, hud.Adornee :: BasePart?, workspace.CurrentCamera
	if not pet or not screen then
		return
	end
	local view = camera.ViewportSize
	local edge = camera:WorldToViewportPoint(screen.CFrame * Vector3.new(screen.Size.X / 2, 0, 0))
	local gap = view.X - edge.X
	local width = math.max(gap * 0.55, view.X * 0.07)
	local studsPerPixel = 2 * PET_DEPTH * math.tan(math.rad(camera.FieldOfView / 2)) / view.Y
	local scale = width * studsPerPixel / PET_MODEL_WIDTH
	if math.abs(pet:GetScale() - scale) > 0.001 then
		pet:ScaleTo(scale)
	end

	local x = math.min(edge.X + gap * 0.55, view.X - width * 0.7)
	local position = camera:ViewportPointToRay(x, view.Y * 0.31, PET_DEPTH).Origin
	local lift, spin, sway = 0, 0, 0
	if not GuiService.ReducedMotionEnabled then
		local now = os.clock()
		local t = math.min((now - hopStart) / HOP_SECONDS, 1)
		lift = (math.sin(now * 2) * 0.1 + math.sin(t * math.pi) * 0.5) * scale
		spin = t * math.pi * 2
		sway = math.sin(now * 0.9) * 0.2
	end
	pet:PivotTo(CFrame.lookAt(position + Vector3.new(0, lift, 0), camera.CFrame.Position) * CFrame.Angles(0, 0.35 + sway + spin, 0))
end)
