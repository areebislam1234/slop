--!strict
-- Focus Mode: a darker, calmer look for people who want less sparkle. The switch is at the top of the Looks window.
-- The room dims and the bright colors soften, so the monitor becomes the main light. CityView turns the sky to night.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Kit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UIKit"))
local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any

local FADE = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local ON = { Brightness = -0.04, Contrast = 0.1, Saturation = -0.35, TintColor = Color3.fromRGB(214, 222, 245) }
local OFF = { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) }
local dayLight, dayAmbient, dayOutdoor = Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient
local ROOM_LIGHT = 0.3 -- how much of the room's light stays on

local colors = Instance.new("ColorCorrectionEffect")
colors.Name = "FocusMode"
colors.Parent = Lighting

local list = hud:WaitForChild("LooksWindow"):WaitForChild("Body"):WaitForChild("List")
Kit.Section(list, "MOOD", -2)
local row = Kit.Row(list, -1, {
	Icon = "🌙",
	Title = "Focus Mode",
	Sub = "Dark, calm and easy on the eyes",
	Button = function()
		local on = not Kit.Data().Focus
		if Kit.Ask("SetFocus", on) then
			Kit.Play("UnlockSuccess")
			Kit.News(if on then "🌙 FOCUS MODE ON. Lights down, ideas up." else "☀️ FOCUS MODE OFF. Hello, colors!")
		end
	end,
})

local shown: boolean? = nil
Kit.OnData(function(data)
	if data.Focus == shown then
		return
	end
	local first = shown == nil
	shown = data.Focus
	Kit.SetButton(row, if shown then "ON" else "OFF", if shown then "Go" else "Off")
	local fade = if first or GuiService.ReducedMotionEnabled then TweenInfo.new(0) else FADE
	TweenService:Create(colors, fade, if shown then ON else OFF):Play()
	TweenService:Create(Lighting, fade, {
		Brightness = dayLight * (if shown then ROOM_LIGHT else 1),
		Ambient = dayAmbient:Lerp(Color3.new(), if shown then 1 - ROOM_LIGHT else 0),
		OutdoorAmbient = dayOutdoor:Lerp(Color3.new(), if shown then 1 - ROOM_LIGHT else 0),
	}):Play()
end)
