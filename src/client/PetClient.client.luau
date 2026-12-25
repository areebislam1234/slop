--!strict
-- The Pets window and the equipped pet that floats beside the monitor. Show only: the server owns pets and their bonuses.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Pets = require(Shared:WaitForChild("Pets"))
local PetView = require(Shared:WaitForChild("PetView"))
local Products = require(Shared:WaitForChild("Products"))
local Kit = require(Shared:WaitForChild("UIKit"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local petModels = ReplicatedStorage:WaitForChild("Pets")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: SurfaceGui
local cards = hud:WaitForChild("PetsWindow"):WaitForChild("Body")
local sfx = SoundService:WaitForChild("SFX")
local clickSfx = sfx:WaitForChild("ButtonClick") :: Sound
local petVoice = sfx:WaitForChild("PetVoice") :: Sound -- quiet base beep; each pet bends it into its own chirp
local petConfused = (sfx:FindFirstChild("PetConfused") :: Sound?) or petVoice

local PET_DEPTH = 2.6 -- studs from the camera, in front of everything on the desk
local PET_MODEL_WIDTH = 2.3 -- studs at scale 1, without wings
local HOP_SECONDS = 0.7
local TILT_SECONDS = 1.05
local WIDE_EYE_SECONDS = 0.65

-- Each note slides from one pitch to another: { start time, seconds, pitch from, pitch to }.
local CHEERS: { [string]: { { number } } } = {
	Byte = { { 0, 0.11, 1.75, 2.2 }, { 0.13, 0.28, 2.2, 3.2 } }, -- "mrr-OW!"
	Zippy = { { 0, 0.06, 2.8, 3.2 }, { 0.08, 0.06, 2.9, 3.3 }, { 0.18, 0.26, 3.1, 4.5 } }, -- "yip-yip-YEEE!"
	Dozer = { { 0, 0.16, 1.25, 1.5 }, { 0.20, 0.30, 1.5, 1.85 } }, -- bright rising "hoo-HOO!"
	Nova = { { 0, 0.09, 1.5, 1.5 }, { 0.11, 0.09, 1.89, 1.89 }, { 0.22, 0.09, 2.25, 2.25 }, { 0.33, 0.34, 3.0, 3.3 } }, -- bright major chord
	Pebble = { { 0, 0.14, 1.3, 1.2 }, { 0.18, 0.14, 1.45, 1.35 }, { 0.36, 0.32, 1.6, 2.3 } }, -- "bop... bop... BEEEP!"
	Comet = { { 0, 0.05, 3.2, 3.5 }, { 0.07, 0.05, 3.2, 3.5 }, { 0.14, 0.05, 3.4, 3.7 }, { 0.22, 0.3, 2.4, 4.6 } }, -- "eek-eek-eek-WHEEE!"
	Mochi = { { 0, 0.1, 2.0, 2.6 }, { 0.12, 0.1, 2.2, 2.8 }, { 0.26, 0.3, 2.9, 2.5 } }, -- "bloop-bloop-blooo"
	Astro = { { 0, 0.08, 1.8, 2.4 }, { 0.1, 0.08, 2.2, 2.9 }, { 0.2, 0.42, 2.7, 4.0 } }, -- "ca-ca-CAWWW!"
	Buzz = { { 0, 0.05, 2.0, 2.3 }, { 0.06, 0.05, 2.3, 2.0 }, { 0.12, 0.05, 2.0, 2.3 }, { 0.2, 0.3, 2.3, 3.4 } }, -- "bz-bz-bz-ZEEE!"
	Bloop = { { 0, 0.09, 1.3, 2.0 }, { 0.12, 0.09, 1.5, 2.3 }, { 0.24, 0.09, 1.8, 2.7 }, { 0.36, 0.2, 2.2, 3.4 } }, -- bubbles going up
	Boo = { { 0, 0.3, 1.7, 2.9 }, { 0.32, 0.3, 2.9, 2.3 } }, -- "woo-OOO-ooh!"
	Rosie = { { 0, 0.08, 2.4, 2.9 }, { 0.12, 0.08, 2.4, 2.9 }, { 0.24, 0.24, 2.7, 3.6 } }, -- "yap-yap-YIP!"
	Frosty = { { 0, 0.1, 1.6, 1.4 }, { 0.12, 0.1, 1.9, 1.7 }, { 0.24, 0.26, 2.0, 2.8 } }, -- "honk-honk-HEEE!"
	Flutter = { { 0, 0.07, 3.0, 3.4 }, { 0.09, 0.07, 3.4, 3.8 }, { 0.18, 0.07, 3.8, 4.2 }, { 0.28, 0.32, 4.4, 3.8 } }, -- a tiny fairy bell
	Rex = { { 0, 0.1, 1.2, 1.5 }, { 0.12, 0.36, 1.6, 2.3 } }, -- "ra-RAWWR!"
	Starla = { { 0, 0.08, 2.0, 2.0 }, { 0.09, 0.08, 2.5, 2.5 }, { 0.18, 0.08, 3.0, 3.0 }, { 0.27, 0.36, 4.0, 4.3 } }, -- a magic harp
}
local LOUDER: { [string]: number } = { Byte = 2 } -- the cat was too quiet; CoinChaChing must stay the loudest SFX
local CONFUSED_NOTES: { { number } } = {
	{ 0, 0.12, 1.35, 1.15 },
	{ 0.14, 0.18, 1.25, 1.65 },
}

local rng = Random.new()
local coins = 0
local latest: any = nil
local readySaid: { [string]: boolean } = {}
local owned: { [string]: boolean } = {}
local equipped = ""
local deskPet: Model? = nil
local hopStart = -HOP_SECONDS
local tiltStart = -TILT_SECONDS
local tiltDir = 1
local wideEyeUntil = 0
local blinking = false
local eyeScaleX = 1
local eyeScaleY = 1
local petSize = 1 -- grows for the GIANT PETS prank (AdminClient)

type PartRef = {
	part: BasePart,
	baseSize: Vector3, -- unscaled size at model scale 1
	baseTrans: number,
}
local eyeRefs: { PartRef } = {}
local sparkleRefs: { PartRef } = {}

local function applyEyeExpression(pet: Model)
	local scale = pet:GetScale()
	local hideSparkles = eyeScaleY < 0.5
	for _, ref in eyeRefs do
		if ref.part.Parent then
			ref.part.Size = Vector3.new(
				ref.baseSize.X * scale * eyeScaleX,
				math.max(0.01, ref.baseSize.Y * scale * eyeScaleY),
				ref.baseSize.Z * scale
			)
		end
	end
	for _, ref in sparkleRefs do
		if ref.part.Parent then
			ref.part.Transparency = if hideSparkles then 1 else ref.baseTrans
		end
	end
end

local function playNotes(notes: { { number } }, baseSound: Sound)
	for _, note in notes do
		task.delay(note[1], function()
			local seconds = note[2]
			local voice = baseSound:Clone()
			voice.PlaybackSpeed = note[3]
			voice.Volume = math.min(baseSound.Volume, 0.24) * (LOUDER[equipped] or 1)
			voice.Looped = false
			voice.Parent = sfx
			voice:Play()
			Debris:AddItem(voice, seconds + 0.6)
			TweenService:Create(voice, TweenInfo.new(seconds), { PlaybackSpeed = note[4] }):Play()
			task.delay(seconds, function()
				if not voice.Parent then
					return
				end
				local fade = TweenService:Create(voice, TweenInfo.new(0.08), { Volume = 0 })
				fade.Completed:Once(function()
					voice:Destroy()
				end)
				fade:Play()
			end)
		end)
	end
end

local function hop()
	hopStart = os.clock()
end

local function cheer()
	hop()
	playNotes(CHEERS[equipped] or {}, petVoice)
end

local function reactToReview(result: any)
	local stars = 3
	if typeof(result) == "table" and typeof(result.Review) == "table" then
		stars = tonumber(result.Review.Stars) or 3
	end
	if stars >= 4 then
		wideEyeUntil = os.clock() + WIDE_EYE_SECONDS
		cheer()
	elseif stars <= 2 then
		-- Confused curious head tilt (never sad because the player did nothing wrong).
		tiltDir = -tiltDir
		tiltStart = os.clock()
		playNotes(CONFUSED_NOTES, petConfused)
	else
		cheer()
	end
end

local function showDeskPet(petId: string)
	if deskPet then
		deskPet:Destroy()
		deskPet = nil
	end
	eyeRefs = {}
	sparkleRefs = {}
	eyeScaleX, eyeScaleY = 1, 1
	wideEyeUntil = 0
	blinking = false

	local template = petModels:FindFirstChild(petId)
	if not template then
		return
	end
	local pet = template:Clone() :: Model
	local s = math.max(0.001, pet:GetScale())
	for _, desc in pet:GetDescendants() do
		if desc:IsA("BasePart") then
			if desc.Name == "Eye" then
				table.insert(eyeRefs, { part = desc, baseSize = desc.Size / s, baseTrans = desc.Transparency })
			elseif desc.Name == "Sparkle" then
				table.insert(sparkleRefs, { part = desc, baseSize = desc.Size / s, baseTrans = desc.Transparency })
			end
		end
	end
	pet.Name = "DeskPet" -- PetTalk finds it by this name, and reads PetId
	pet:SetAttribute("PetId", petId)
	pet.Parent = workspace
	deskPet = pet
end

-- Random blink every 3 to 6 seconds (skipped under ReducedMotionEnabled).
task.spawn(function()
	while true do
		task.wait(rng:NextNumber(3, 6))
		if deskPet and not GuiService.ReducedMotionEnabled and os.clock() > wideEyeUntil then
			blinking = true
			task.wait(0.13)
			blinking = false
		end
	end
end)

-- Pass pets: the pass and its price. Until Roblox answers, the draft price shows.
local petPass: { [string]: { Id: number, Price: number } } = {}
for _, pass in Products.Passes do
	if pass.PetId then
		local info = { Id = pass.Id, Price = pass.Price }
		petPass[pass.PetId] = info
		if pass.Id ~= 0 then
			task.spawn(function()
				local ok, real = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, pass.Id, Enum.InfoType.GamePass)
				info.Price = if ok and real.PriceInRobux then real.PriceInRobux else info.Price
			end)
		end
	end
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
		elseif pet.PassKey then
			text, kind = petPass[pet.Id].Price .. " R$", if petPass[pet.Id].Id ~= 0 then "Go" else "Off"
		elseif pet.Earn then
			local have = Pets.Progress(latest, pet)
			if have >= pet.Earn.Count then
				text, kind = "GET IT FREE!", "Reward"
				if not readySaid[pet.Id] then
					readySaid[pet.Id] = true
					Kit.News("🐾 " .. pet.Name .. " wants to join you! Open PETS.")
				end
			else
				text = string.format("%s: %d/%d", pet.Earn.Text, have, pet.Earn.Count)
			end
		elseif coins >= pet.Cost then
			kind = "Reward"
		end
		(strip:FindFirstChild("ActionLabel") :: TextLabel).Text = text
		gradient.Color = UITheme.Button(kind)
	end
end

local function applyData(data: any)
	latest = data
	coins, owned = data.VibeCoin, data.OwnedPets
	if data.EquippedPet ~= equipped then
		local justJoined = equipped == ""
		equipped = data.EquippedPet
		showDeskPet(hud:GetAttribute("VisitPet") or equipped)
		if not justJoined then
			cheer()
		end
	end
	refreshCards()
end

hud:GetAttributeChangedSignal("PetTouched"):Connect(function() -- a high five from the player (DeskKeys)
	wideEyeUntil = os.clock() + WIDE_EYE_SECONDS
	cheer()
end)

-- On a visit, that office's pet floats here and says hello (set by OfficesClient).
hud:GetAttributeChangedSignal("VisitPet"):Connect(function()
	local id = hud:GetAttribute("VisitPet") or equipped
	if id ~= "" then
		showDeskPet(id)
	end
end)

for _, pet in Pets.List do
	local card = cards:WaitForChild(pet.Id) :: TextButton
	(card:WaitForChild("NameLabel") :: TextLabel).Text = pet.Name;
	(card:WaitForChild("PerkLabel") :: TextLabel).Text = pet.Perk

	local view = card:WaitForChild("View") :: ViewportFrame
	PetView.Fill(view, pet.Id)

	local busy = false
	card.Activated:Connect(function()
		if busy or pet.Id == equipped then
			return
		end
		local mine = owned[pet.Id]
		if pet.PassKey and not mine then
			Kit.Track("Want", pet.PassKey)
			if petPass[pet.Id].Id == 0 then
				Kit.Refuse("SoldOut")
			else
				clickSfx:Play()
				MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, petPass[pet.Id].Id)
			end
			return
		end
		busy = true
		clickSfx:Play()
		local remote = (if mine then Remotes:WaitForChild("EquipPet") else Remotes:WaitForChild("BuyPet")) :: RemoteFunction
		local ok, result = pcall(remote.InvokeServer, remote, pet.Id)
		busy = false
		if ok and result.Ok then
			Kit.Win(string.format(if mine then "🐾 %s is helping you now! %s" else "🐾 %s JOINED YOUR TEAM! %s", if mine then pet.Name else pet.Name:upper(), pet.Perk), card)
		else
			Kit.Refuse(if ok then result.Reason else nil, pet.Cost)
			local stroke = card:FindFirstChildOfClass("UIStroke") :: UIStroke
			stroke.Color = UITheme.Bad
			task.delay(0.35, function()
				stroke.Color = UITheme.Edge
			end)
		end
	end)
end

(Remotes:WaitForChild("DataChanged") :: RemoteEvent).OnClientEvent:Connect(applyData);
(Remotes:WaitForChild("BuildCompleted") :: RemoteEvent).OnClientEvent:Connect(reactToReview)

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
RunService.RenderStepped:Connect(function(dt)
	local pet, screen, camera = deskPet, hud.Adornee :: BasePart?, workspace.CurrentCamera
	if not pet or not screen then
		return
	end
	local view = camera.ViewportSize
	local edge = camera:WorldToViewportPoint(screen.CFrame * Vector3.new(screen.Size.X / 2, 0, 0))
	local gap = view.X - edge.X
	local width = math.max(gap * 0.55, view.X * 0.07)
	petSize += ((hud:GetAttribute("PetSize") or 1) - petSize) * math.min(1, dt * 5)
	local studsPerPixel = 2 * PET_DEPTH * math.tan(math.rad(camera.FieldOfView / 2)) / view.Y
	local scale = width * petSize * studsPerPixel / PET_MODEL_WIDTH
	local rescaled = math.abs(pet:GetScale() - scale) > 0.001
	if rescaled then
		pet:ScaleTo(scale)
	end

	local now = os.clock()
	local reduced = GuiService.ReducedMotionEnabled
	local targetX, targetY = 1, 1
	if not reduced then
		if blinking then
			targetY = 0.14
		elseif now < wideEyeUntil then
			targetX, targetY = 1.24, 1.32
		end
	end
	local eyeChanged = rescaled or math.abs(eyeScaleX - targetX) > 0.01 or math.abs(eyeScaleY - targetY) > 0.01
	eyeScaleX += (targetX - eyeScaleX) * 0.45
	eyeScaleY += (targetY - eyeScaleY) * 0.45
	if eyeChanged then
		applyEyeExpression(pet)
	end

	if hud:GetAttribute("WindowOpen") == "Desk" or hud:GetAttribute("WindowOpen") == "Explore" then
		pet:PivotTo(CFrame.new(0, -500, 0)) -- out of the way while decorating
		return
	end
	local x = math.min(edge.X + gap * 0.55, view.X - width * petSize * 0.7)
	-- Float right below the speech bubble (PetTalk), which ends 26% down the monitor.
	local bubbleBottom = camera:WorldToViewportPoint(screen.CFrame * Vector3.new(0, 0.24 * screen.Size.Y, 0)).Y
	local position = camera:ViewportPointToRay(x, bubbleBottom + width * 1.5, PET_DEPTH).Origin
	local lift, spin, sway, tilt, nod = 0, 0, 0, 0, 0
	if not reduced then
		local tHop = math.min((now - hopStart) / HOP_SECONDS, 1)
		lift = (math.sin(now * 2) * 0.1 + math.sin(tHop * math.pi) * 0.5) * scale
		spin = tHop * math.pi * 2
		sway = math.sin(now * 0.9) * 0.2
		local tTilt = math.min((now - tiltStart) / TILT_SECONDS, 1)
		if tTilt < 1 then
			tilt = math.sin(tTilt * math.pi) * 0.38 * tiltDir
		end
		if pet:GetAttribute("Talking") then
			nod = math.sin(now * 11) * 0.07
		end
	end
	pet:PivotTo(
		CFrame.lookAt(position + Vector3.new(0, lift, 0), camera.CFrame.Position)
			* CFrame.Angles(0, 0.35 + sway + spin, tilt)
			* CFrame.Angles(nod, 0, nod * 0.6)
	)
end)
