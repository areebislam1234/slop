--!strict
-- The WHAT'S NEW window: the newest entry of Shared.Updates, with its free code. Opens by itself once per visit until the code is used.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Kit = require(Shared:WaitForChild("UIKit"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local update = require(Shared:WaitForChild("Updates"))[1]

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local list = hud:WaitForChild("WhatsNewWindow"):WaitForChild("Body"):WaitForChild("List") :: ScrollingFrame
local picker = hud:WaitForChild("CardPickerFrame") :: Frame
local MIN_BUILDS = 10 -- everything is new to a new player
local QUIET_SECONDS = 2 -- the prompts must be on screen this long, so it never covers a build or a review

Kit.Section(list, update.Name, 0)
local busy = false
local gift: Kit.Row
gift = Kit.Row(list, 1, {
	Icon = "🎁",
	Title = "Free code: " .. update.Code,
	Sub = "",
	Tint = UITheme.Button("Reward"),
	Button = function()
		local data = Kit.Data()
		if busy or not data or data.CodesUsed[update.Code] then
			Kit.Play("LockedBump")
			return
		end
		busy = true
		local result = Kit.Ask("UseCode", update.Code)
		busy = false
		if result then
			Kit.Celebrate(result.Reward)
		end
	end,
})
for i, line in update.Lines do
	Kit.Row(list, i + 1, { Icon = line.Icon, Title = line.Title, Sub = line.Sub })
end

Kit.OnData(function(data)
	local used = data.CodesUsed[update.Code] == true
	gift.Sub.Text = if used then "It's yours! Tell your friends the code." else "You get " .. Rewards.Text(data, update.Reward)
	Kit.SetButton(gift, if used then "DONE" else "CLAIM!", if used then "Off" else "Go")
	hud:SetAttribute("ReadyWhatsNew", not used)
end)

local quiet = 0
while quiet < QUIET_SECONDS do
	task.wait(1)
	local data = Kit.Data()
	local calm = data and data.TutorialDone and data.BuildsDone >= MIN_BUILDS and picker.Visible and (hud:GetAttribute("WindowOpen") or "") == ""
	quiet = if calm then quiet + 1 else 0
end
if not Kit.Data().CodesUsed[update.Code] then
	hud.OpenWindow:Fire("WhatsNew")
end
