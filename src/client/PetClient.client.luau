--!strict
-- The Pets window and the equipped pet that floats beside the monitor. Show only: the server owns pets and their bonuses.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Pets = require(Shared:WaitForChild("Pets"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local petModels = ReplicatedStorage:WaitForChild("Pets")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: SurfaceGui
local cards = hud:WaitForChild("PetsWindow"):WaitForChild("Body")
local sfx = SoundService:WaitForChild("SFX")
local clickSfx = sfx:WaitForChild("ButtonClick") :: Sound
local petVoice = sfx:WaitForChild("PetVoice") :: Sound -- one beep; each pet bends it into its own cheer

local PET_DEPTH = 2.6 -- studs from the camera, in front of everything on the desk
local PET_MODEL_WIDTH = 2.3 -- studs at scale 1, without wings
local HOP_SECONDS = 0.7

-- Each note slides from one pitch to another: { start time, seconds, pitch from, pitch to }.
local CHEERS: { [string]: { { number } } } = {
	Byte = { { 0, 0.12, 1.5, 1.9 }, { 0.14, 0.32, 1.9, 2.9 } }, -- "mrr-OW!"
	Zippy = { { 0, 0.07, 2.6, 3 }, { 0.09, 0.07, 2.6, 3 }, { 0.2, 0.3, 2.8, 4.4 } }, -- "yip-yip-YEEE!"
	Dozer = { { 0, 0.22, 0.95, 0.8 }, { 0.28, 0.4, 0.95, 1.3 } }, -- "hoo-hooo?"
	Nova = { { 0, 0.1, 1.2, 1.2 }, { 0.12, 0.1, 1.5, 1.5 }, { 0.24, 0.1, 1.8, 1.8 }, { 0.36, 0.4, 2.4, 2.7 } }, -- "ta-da-da-DAAA!"
}

local coins = 0
local owned: { [string]: boolean } = {}
local equipped = ""
local deskPet: Model? = nil
local hopStart = -HOP_SECONDS

local function hop()
	hopStart = os.clock()
end

local function cheer()
	hop()
	for _, note in CHEERS[equipped] or {} do
		task.delay(note[1], function()
			local seconds = note[2]
			local voice = petVoice:Clone()
			voice.PlaybackSpeed = note[3]
			voice.Parent = sfx
			voice:Play()
			TweenService:Create(voice, TweenInfo.new(seconds), { PlaybackSpeed = note[4] }):Play()
			task.wait(seconds)
			local fade = TweenService:Create(voice, TweenInfo.new(0.08), { Volume = 0 })
			fade.Completed:Once(function()
				voice:Destroy()
			end)
			fade:Play()
		end)
	end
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
		local justJoined = equipped == ""
		equipped = data.EquippedPet
		showDeskPet(equipped)
		if not justJoined then
			cheer()
		end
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
(Remotes:WaitForChild("BuildCompleted") :: RemoteEvent).OnClientEvent:Connect(cheer) -- for every finished app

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
