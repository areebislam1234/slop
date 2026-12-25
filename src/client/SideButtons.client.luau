--!strict
-- SHOP, DESK, EXPLORE, PASSES and TEAM stand beside the monitor, so the screen itself stays free for the game. They are in
-- TycoonHUD > Dock, a ScreenGui. Without a gap beside the monitor (a tablet, an upright phone) they lie in a row below it.
-- Also shows UPGRADES, PETS and the rebirth bar once a new player has built enough (Kit.Reached).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UIKit"))
local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local dock = hud:WaitForChild("Dock") :: ScreenGui
local afk = hud:WaitForChild("AfkOverlay") :: GuiObject
local buttons = { dock:WaitForChild("ShopButton"), dock:WaitForChild("DeskButton"), dock:WaitForChild("ExploreButton"), dock:WaitForChild("PassesButton"), dock:WaitForChild("TeamButton") } :: { GuiObject }

local FRAME, RIM = 0.4, 0.05 -- studs from the screen to the outside and the inside of its frame, with gems
local EDGE = 10 -- pixels to the edge of the view
local SPACE = 1.22 -- from one button to the next, in buttons
local SMALLEST, SMALL, BIGGEST = 44, 60, 104 -- pixels. A finger needs 44. Up to 60 they may cover the frame, never the screen.

local function place()
	local screen, camera = hud.Adornee :: BasePart?, workspace.CurrentCamera
	if not screen then
		return
	end
	local view = camera.ViewportSize
	local safe = GuiService:GetInsetArea(Enum.ScreenInsets.DeviceSafeInsets) -- keeps clear of a phone's notch
	local function gapTo(studs: number): number
		return camera:WorldToViewportPoint(screen.CFrame * Vector3.new(-screen.Size.X / 2 - studs, 0, 0)).X - safe.Min.X - EDGE
	end
	local beside = gapTo(RIM) >= SMALLEST
	local size = if beside then math.min(math.max(gapTo(FRAME), math.min(gapTo(RIM), SMALL)), view.Y * 0.125) else view.X * 0.12
	size = math.clamp(size, SMALLEST, BIGGEST)
	local top = GuiService:GetInsetArea(Enum.ScreenInsets.CoreUISafeInsets).Min.Y + 8 + size / 2 -- below Roblox's own buttons
	local middle = math.max(view.Y * 0.4, top + size * SPACE * (#buttons - 1) / 2)
	for i, button in buttons do
		local step = (i - (#buttons + 1) / 2) * size * SPACE
		button.Size = UDim2.fromOffset(size, size)
		button.Position = if beside
			then UDim2.fromOffset(safe.Min.X + EDGE + size / 2, middle + step)
			else UDim2.fromOffset(view.X / 2 + step, safe.Max.Y - EDGE - size / 2)
	end
	hud:SetAttribute("DockRight", if beside and dock.Enabled then safe.Min.X + EDGE * 2 + size else 0) -- the teammates' pets float next to it
end

local function refresh()
	local data = Kit.Data()
	if not data then
		return
	end
	hud.SideLeft.UpgradesButton.Visible = Kit.Reached(data, "Upgrades")
	hud.SideLeft.PetsButton.Visible = Kit.Reached(data, "Pets")
	hud.RebirthPanel.Visible = Kit.Reached(data, "Rebirth")
	dock.Enabled = Kit.Reached(data, "Dock") and not afk.Visible and hud:GetAttribute("WindowOpen") ~= "Desk" and hud:GetAttribute("WindowOpen") ~= "Explore"
	place()
end

-- Nothing extra shows before the save is here.
hud.SideLeft.UpgradesButton.Visible = false
hud.SideLeft.PetsButton.Visible = false
hud.RebirthPanel.Visible = false

local camera = workspace.CurrentCamera
for _, property in { "CFrame", "ViewportSize", "FieldOfView" } do
	camera:GetPropertyChangedSignal(property):Connect(place)
end
hud:GetPropertyChangedSignal("Adornee"):Connect(place)
afk:GetPropertyChangedSignal("Visible"):Connect(refresh)
hud:GetAttributeChangedSignal("WindowOpen"):Connect(refresh)
Kit.OnData(refresh)
