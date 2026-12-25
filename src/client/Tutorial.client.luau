--!strict
-- The tutorial: one short tip per build. A new player starts with only the prompts. After each build one more button
-- pops onto the screen (Kit.Reached), the pet says what it is in one line, and a ring and a mouse pointer show where.
-- Nothing is blocked, and SKIP shows everything at once.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cards = require(Shared:WaitForChild("Cards"))
local Kit = require(Shared:WaitForChild("UIKit"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local coach = hud:WaitForChild("Coach") :: Frame
local label = coach:WaitForChild("Label") :: TextLabel
local ring = hud:WaitForChild("CoachRing") :: Frame
local mouse = hud:WaitForChild("CoachMouse") :: ImageLabel
local goodbye = hud:WaitForChild("CoachDone") :: Frame
local picker = hud:WaitForChild("CardPickerFrame") :: Frame
local bugPanel = hud:WaitForChild("BugPanel") :: GuiObject
local nextButton = hud:WaitForChild("OpenPickerButton") :: GuiObject
local sideLeft = hud:WaitForChild("SideLeft")
local sideRight = hud:WaitForChild("SideRight")
local upgradesWindow = hud:WaitForChild("UpgradesWindow")

local LAST_BUILD = 7 -- after this many builds everything has been shown
local RING_GAP = 8 -- pixels around the thing to tap
local MOUSE_SPEED = 5 -- higher glides faster
local CLICK_EVERY = 1.1 -- seconds between the pointer's pretend clicks
local GOODBYE_SECONDS = 2.5
local FIRST_UPGRADE = math.min(Upgrades.Cost("BuildSpeed", 0), Upgrades.Cost("CoinMult", 0))

local function owns(data: any, card: Cards.Card): boolean
	return data.UnlockedCards[card.Id] == true or data.KeptCards[card.Id] == true
end

-- The first prompt on screen that can be built right now.
local function firstPrompt(data: any): GuiObject?
	local first: GuiObject? = nil
	for _, card in Cards do
		local button = picker.CardsGrid:FindFirstChild(card.Id) :: GuiObject?
		if button and button.Visible and (card.UnlockCost == 0 or owns(data, card)) and (not first or button.LayoutOrder < first.LayoutOrder) then
			first = button
		end
	end
	return first
end

-- The tip for each build: the button that is new now.
local function newButton(data: any): (string?, GuiObject?)
	local builds = data.BuildsDone
	if builds == 1 then
		return "MY APPS pay you all the time!", sideRight.IncomePanel
	elseif builds == 2 and data.Upgrades.BuildSpeedLevel + data.Upgrades.CoinMultLevel == 0 then
		return if data.VibeCoin >= FIRST_UPGRADE then "UPGRADES make you faster. Get one!" else "Save up for UPGRADES. They make you faster!", sideLeft.UpgradesButton
	elseif builds == 3 and data.StreakDay == 0 then
		return "A free gift, every day. Open it!", sideLeft.StreakPanel
	elseif builds == 4 then
		return "PETS help you. Meet them all!", sideLeft.PetsButton
	elseif builds == 5 then
		return "QUESTS give you prizes.", sideRight.QuestsPanel
	elseif builds == 6 then
		return "Fill this to REBIRTH and earn more!", hud.RebirthPanel
	end
	return nil
end

-- The first app a player can buy, once they can pay for it and as long as they have none.
local function firstUnlock(data: any): GuiObject?
	local cheapest: Cards.Card? = nil
	for _, card in Cards do
		if card.UnlockCost > 0 then
			if owns(data, card) then
				return nil
			elseif not cheapest or card.UnlockCost < cheapest.UnlockCost then
				cheapest = card
			end
		end
	end
	local button = if cheapest and data.VibeCoin >= cheapest.UnlockCost then picker.CardsGrid:FindFirstChild(cheapest.Id) else nil
	return if button and button.Visible then button else nil
end

-- What to say right now, and what to circle. Done is true once everything has been shown.
local opened = 0 -- the build after which the player last opened a window: that tip has done its job
local function advice(data: any): (string?, GuiObject?, boolean)
	local open = hud:GetAttribute("WindowOpen") or ""
	if open ~= "" then
		opened = data.BuildsDone
	end
	if open == "Upgrades" then
		if data.Upgrades.BuildSpeedLevel + data.Upgrades.CoinMultLevel > 0 then
			return "Nice! Now close this.", upgradesWindow.Header.CloseButton, false
		elseif data.VibeCoin >= FIRST_UPGRADE then
			return "Tap BUILD SPEED to buy it.", upgradesWindow.Body.BuildSpeed, false
		end
	elseif open == "Streak" then -- the tabs are where the text would go, so only point
		return nil, if data.StreakDay == 0 then hud.StreakWindow.Body.BottomRow.ClaimButton else hud.StreakWindow.Header.CloseButton, false
	elseif open ~= "" then
		return nil, nil, false
	elseif bugPanel.Visible then
		return if data.BuildsDone < 3 then bugPanel:GetAttribute("Help") else nil, nil, false
	elseif nextButton.Visible then
		if data.BuildsDone == 1 then
			return "Your app is out, and you got paid! Tap NEXT.", nextButton, false
		end
	elseif picker.Visible then
		if data.BuildsDone == 0 then
			return "Hi, I'm Byte! Pick an app to build.", firstPrompt(data), false
		elseif data.BuildsDone >= LAST_BUILD then
			return nil, nil, true
		end
		local unlock = firstUnlock(data)
		if unlock then
			return "You can get a better app! Tap it.", unlock, false
		elseif opened ~= data.BuildsDone then
			local text, target = newButton(data)
			return text, target, false
		end
	end
	return nil, nil, false
end

-- Nobody taps on a controller.
local function forController(text: string): string
	return (text:gsub("Tap when", "Press the button when"):gsub("Tap ", "Pick "))
end

local running: RBXScriptConnection? = nil
local ended = false

-- The last message pops in, waits a moment, and pops out again.
local function sayGoodbye(text: string)
	local scale = goodbye:FindFirstChildOfClass("UIScale") :: UIScale;
	(goodbye :: any).Label.Text = text
	local still = GuiService.ReducedMotionEnabled
	scale.Scale = if still then 1 else 0
	goodbye.Visible = true
	Kit.Play("UnlockSuccess")
	if not still then
		TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	task.wait(GOODBYE_SECONDS)
	if not still then
		local out = TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
		out:Play()
		out.Completed:Wait()
	end
	goodbye.Visible = false
end

local function finish(news: string)
	ended = true
	if running then
		running:Disconnect()
	end
	coach.Visible = false
	ring.Visible = false
	mouse.Visible = false
	task.spawn(sayGoodbye, news)
	Kit.Ask("FinishTutorial")
end

-- Glides to a spot on the target and keeps "clicking" there.
local clickTime = 0
local function moveMouse(target: GuiObject, dt: number)
	local goal = target.AbsolutePosition - hud.AbsolutePosition + target.AbsoluteSize * Vector2.new(0.62, 0.88)
	local still = GuiService.ReducedMotionEnabled
	local from = Vector2.new(mouse.Position.X.Offset, mouse.Position.Y.Offset)
	if not mouse.Visible and from == Vector2.zero then
		from = hud.AbsoluteSize / 2
	end
	local at = if still then goal else from:Lerp(goal, 1 - math.exp(-MOUSE_SPEED * dt))
	mouse.Position = UDim2.fromOffset(at.X, at.Y)
	mouse.Visible = true
	clickTime = if (goal - at).Magnitude < 12 then clickTime + dt else 0
	local press = math.max(0, 1 - math.abs(clickTime % CLICK_EVERY - CLICK_EVERY / 2) / 0.14);
	(mouse:FindFirstChildOfClass("UIScale") :: UIScale).Scale = if still then 1 else 1 - press * 0.25
end

local lastTarget: GuiObject? = nil
local function step(dt: number)
	local text, target, done = advice(Kit.Data())
	if done then
		finish("You know it all now!\nHappy building! 🎉")
		return
	end
	if text and Kit.OnController() then
		text = forController(text)
	end
	if text and label.Text ~= text then
		label.Text = text
	end
	coach.Visible = text ~= nil
	ring.Visible = target ~= nil and target.Visible
	if target ~= lastTarget then
		lastTarget = target
		if target and (target:IsDescendantOf(sideLeft) or target:IsDescendantOf(sideRight) or target == hud.RebirthPanel) then
			Kit.Burst(target) -- a new button
		end
	end
	if not (target and target.Visible) then
		mouse.Visible = false
	else
		if Kit.OnController() then
			mouse.Visible = false -- no mouse there, the ring is enough
		else
			moveMouse(target, dt)
		end
		local pulse = if GuiService.ReducedMotionEnabled then 0 else math.sin(os.clock() * 6) * 3
		local gap = RING_GAP + pulse
		local corner = target.AbsolutePosition - hud.AbsolutePosition
		ring.Position = UDim2.fromOffset(corner.X - gap, corner.Y - gap)
		ring.Size = UDim2.fromOffset(target.AbsoluteSize.X + gap * 2, target.AbsoluteSize.Y + gap * 2)
	end
end

local skip = Kit.Button(coach, "SKIP", "Off", function()
	if not ended then
		finish("Tutorial skipped.\nHave fun!")
	end
end)
skip.AnchorPoint = Vector2.new(1, 0.5)
skip.Position = UDim2.new(1, -10, 0.5, 0)
skip.Size = UDim2.new(0, 96, 0.74, 0)
skip.ZIndex = 8

Kit.OnData(function(data)
	local needed = not data.TutorialDone
	if needed and not running and not ended then
		running = RunService.RenderStepped:Connect(step)
	elseif not needed and running and not ended then
		ended = true
		running:Disconnect()
		coach.Visible = false
		ring.Visible = false
		mouse.Visible = false
	end
end)
