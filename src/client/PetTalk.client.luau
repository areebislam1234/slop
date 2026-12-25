--!strict
-- The desk pet talks: a speech bubble, cute garbled babble, and a moving mouth. Show only.
-- PetClient owns the pet itself (workspace.DeskPet) and nods it while its Talking attribute is true.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local PetLines = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetLines"))
local BuildCompleted = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuildCompleted") :: RemoteEvent

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local hud = playerGui:WaitForChild("TycoonHUD") :: SurfaceGui
local bubble = playerGui:WaitForChild("PetSpeech"):WaitForChild("Bubble") :: Frame
local label = bubble:WaitForChild("Label") :: TextLabel
local tail = bubble:WaitForChild("Tail") :: Frame
local bubbleScale = bubble:WaitForChild("UIScale") :: UIScale
local sfx = SoundService:WaitForChild("SFX")
local talkSound = sfx:WaitForChild("PetTalk") :: Sound

local LETTERS_PER_SECOND = 24
local STAY_SECONDS = 2.5 -- after the last letter
local CHEER_SECONDS = 0.8 -- the pet cheers first, then talks
local TALK_PITCH: { [string]: number } = { Byte = 1.9, Zippy = 2.55, Dozer = 1.28, Nova = 1.58, Pebble = 1.15, Comet = 2.8, Mochi = 2.25, Astro = 1.75, Buzz = 2.4, Bloop = 1.5, Boo = 2.1, Rosie = 2.0, Frosty = 1.7, Flutter = 2.9, Rex = 1.4, Starla = 2.3 }

local LOUDER: { [string]: number } = { Byte = 2 } -- same as in PetClient

-- After a high five. The same for every pet; the voice makes the difference.
local TOUCHED = { "High five!", "Hey, that tickles!", "One more?", "Best team ever.", "Boop.", "Good to see you!", "Back to work, boss?" }

local rng = Random.new()
local speechCount = 0

-- One tiny syllable that bends from one pitch to another.
local function syllable(pitchFrom: number, pitchTo: number, louder: number)
	local voice = talkSound:Clone()
	voice.Volume = talkSound.Volume * louder
	voice.PlaybackSpeed = pitchFrom
	voice.Parent = sfx
	voice:Play()
	Debris:AddItem(voice, 0.5)
	TweenService:Create(voice, TweenInfo.new(0.06), { PlaybackSpeed = pitchTo }):Play()
	task.wait(0.06)
	local fade = TweenService:Create(voice, TweenInfo.new(0.08), { Volume = 0 })
	fade.Completed:Once(function()
		voice:Destroy()
	end)
	fade:Play()
end

local function say(pet: Instance, kind: string)
	local petId = pet:GetAttribute("PetId") :: string
	if not pet.Parent or not PetLines[petId] then
		return -- swapped for another pet before it could talk
	end
	speechCount += 1
	local thisSpeech = speechCount
	local lines = if kind == "Touched" then TOUCHED else (PetLines[petId] :: any)[kind] :: { string }
	local pick = rng:NextInteger(1, #lines)
	if lines[pick] == label.Text then
		pick = pick % #lines + 1 -- don't repeat the last line
	end
	local line = lines[pick]
	local animate = not GuiService.ReducedMotionEnabled

	label.Text = line
	label.MaxVisibleGraphemes = if animate then 0 else -1
	bubble.Visible = true
	if animate then
		bubbleScale.Scale = 0.5
		TweenService:Create(bubbleScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end

	-- Two letters at a time; each pair gets a syllable with its pitch taken from the letter.
	pet:SetAttribute("Talking", true)
	for i = 1, #line, 2 do
		if animate then
			label.MaxVisibleGraphemes = i + 1
		end
		local letter = line:sub(i, i):lower()
		if letter:match("%a") then
			local pitch = TALK_PITCH[petId] * (0.95 + (letter:byte() - 97) / 25 * 0.5)
			task.spawn(syllable, pitch, pitch * (if letter:match("[aeiou]") then 1.3 else 0.96), LOUDER[petId] or 1)
		end
		task.wait(2 / LETTERS_PER_SECOND)
		if speechCount ~= thisSpeech then
			return -- a newer line took over
		end
	end
	label.MaxVisibleGraphemes = -1
	pet:SetAttribute("Talking", false)

	task.wait(STAY_SECONDS)
	if speechCount == thisSpeech then
		if animate then
			local hideTween = TweenService:Create(bubbleScale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.8 })
			hideTween.Completed:Once(function()
				if speechCount == thisSpeech then
					bubble.Visible = false
					bubbleScale.Scale = 1
				end
			end)
			hideTween:Play()
		else
			bubble.Visible = false
		end
	end
end

BuildCompleted.OnClientEvent:Connect(function(result: any)
	local pet = workspace:FindFirstChild("DeskPet")
	if pet then
		local stars = if typeof(result.Review) == "table" then (tonumber(result.Review.Stars) or 5) else 5
		local kind = if result.Payout == 0 then "Zero" elseif stars >= 3 then "Good" else "LowStars"
		task.delay(CHEER_SECONDS, say, pet, kind)
	end
end)

local welcomeBack = hud:WaitForChild("WelcomeBackWindow") :: Frame
local function hello(): string
	return if welcomeBack.Visible then "Back" else "Hello"
end
welcomeBack:GetPropertyChangedSignal("Visible"):Connect(function()
	local pet = workspace:FindFirstChild("DeskPet")
	if welcomeBack.Visible and pet then
		say(pet, "Back")
	end
end)

hud:GetAttributeChangedSignal("PetTouched"):Connect(function() -- set by DeskKeys
	local pet = workspace:FindFirstChild("DeskPet")
	if pet then
		say(pet, "Touched")
	end
end)

hud:GetAttributeChangedSignal("StreakClaimed"):Connect(function() -- set by StreakClient
	local pet = workspace:FindFirstChild("DeskPet")
	if pet then
		say(pet, "Streak")
	end
end)

-- Say hello on joining, and whenever a different pet is picked.
workspace.ChildAdded:Connect(function(child)
	if child.Name == "DeskPet" then
		task.delay(CHEER_SECONDS, function()
			say(child, hello())
		end)
	end
end)
local firstPet = workspace:FindFirstChild("DeskPet")
if firstPet then
	task.spawn(say, firstPet, hello())
end

RunService.RenderStepped:Connect(function()
	local screen, camera = hud.Adornee :: BasePart?, workspace.CurrentCamera
	if hud:GetAttribute("WindowOpen") == "Explore" then
		bubble.Visible = false -- the pet stays at the desk
	end
	if not bubble.Visible or not screen then
		return
	end
	-- The bubble fills the free corner under the VibeCoin counter, from the monitor out to the edge of the view.
	local function onMonitor(x: number, y: number): Vector3
		return camera:WorldToViewportPoint(screen.CFrame * Vector3.new((x - 0.5) * screen.Size.X, (0.5 - y) * screen.Size.Y, 0))
	end
	local top, bottom = onMonitor(0.87, 0.105), onMonitor(0.87, 0.262)
	local right = camera.ViewportSize.X - 8
	bubble.Position = UDim2.fromOffset((top.X + right) / 2, bottom.Y)
	bubble.Size = UDim2.fromOffset(right - top.X, bottom.Y - top.Y)

	local pet = workspace:FindFirstChild("DeskPet") :: Model?
	if pet then
		tail.Position = UDim2.new(0, camera:WorldToViewportPoint(pet:GetPivot().Position).X - top.X, 1, 0)
		local mouth = pet:FindFirstChild("Mouth")
		local mesh = mouth and mouth:FindFirstChildOfClass("SpecialMesh")
		if mesh then
			local open = if pet:GetAttribute("Talking") and not GuiService.ReducedMotionEnabled then math.abs(math.sin(os.clock() * 15)) else 0
			mesh.Scale = Vector3.new(1 + open * 0.3, 1 + open * 3.5, 1)
		end
	end
end)
