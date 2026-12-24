--!strict
-- The nice things on the desk: a smiling mug with steam, colorful keys, a duck with sunglasses, a plant and a lamp.
-- The model is ReplicatedStorage > DeskProps, built around the monitor's screen. Only the desk the player looks at gets it,
-- so the other eleven cost nothing. The plain parts in each desk's Decor stay for colors and secrets. Looks only.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local building = hud:WaitForChild("BuildProgressFrame") :: GuiObject
local props = ReplicatedStorage:WaitForChild("DeskProps"):Clone() :: Model

-- The simple parts that DeskProps draws better.
local REPLACED = { Keys = true, Mouse = true, LampHead = true, LampBulb = true, LampPole = true, Leaf = true, StickyNote = true, Coffee = true }
local TYPE_SECONDS = 0.11
local PRESS = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)

local colorWatch: RBXScriptConnection? = nil
local function moveIn()
	local screen = hud.Adornee :: BasePart?
	local decor = screen and screen.Parent and screen.Parent:WaitForChild("Decor", 10)
	if not screen or not decor then
		return
	end
	props:PivotTo(screen.CFrame)
	for _, part in decor:GetChildren() do
		if REPLACED[part.Name] and part:IsA("BasePart") then
			part.Transparency = 1
			part.CastShadow = false
		end
	end
	if colorWatch then
		colorWatch:Disconnect()
	end
	local mug = decor:WaitForChild("Mug") :: BasePart -- CityView paints it in the player's mug color
	local function paintMug()
		for _, part in props:FindFirstChild("Mug"):GetChildren() do
			if part.Name == "MugColor" then
				(part :: BasePart).Color = mug.Color
			end
		end
	end
	colorWatch = mug:GetPropertyChangedSignal("Color"):Connect(paintMug)
	paintMug()
	props.Parent = workspace
end
hud:GetPropertyChangedSignal("Adornee"):Connect(moveIn)
moveIn()

-- While an app builds, the keyboard types by itself.
local keys = props:FindFirstChild("Keys"):GetChildren() :: { any }
local lastKey: BasePart? = nil
while true do
	task.wait(TYPE_SECONDS)
	if building.Visible and not GuiService.ReducedMotionEnabled then
		local key = keys[math.random(#keys)] :: BasePart
		if key ~= lastKey then -- it is still on its way back up
			lastKey = key
			TweenService:Create(key, PRESS, { CFrame = key.CFrame * CFrame.new(0, -0.05, 0) }):Play()
		end
	end
end
