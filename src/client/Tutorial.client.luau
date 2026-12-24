--!strict
-- The tutorial: the pet coaches a new player through their first builds. It looks at what is on screen and in the
-- player's data, says the next thing to do, circles it, and moves a mouse pointer there. After the first steps it
-- explains every button. Nothing is blocked, and it can be skipped at any time.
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
local sideRight = hud:WaitForChild("SideRight")
local upgradesWindow = hud:WaitForChild("UpgradesWindow")

local MAX_BUILDS = 25 -- after this many builds, nobody needs a tutorial
local RING_GAP = 8 -- pixels around the thing to tap
local MOUSE_SPEED = 5 -- higher glides faster
local CLICK_EVERY = 1.1 -- seconds between the pointer's pretend clicks
local GOODBYE_SECONDS = 2.5
local LABEL_SPACE, LABEL_SPACE_TOUR = -190, -330 -- the tour has a second button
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

-- The tour: what every part of the screen is for. Parts that aren't on screen yet are left out.
local TOUR: { { Text: string, Target: (data: any) -> GuiObject? } } = {
	{ Text = "VIBECOIN is your money. Spend it on new apps and upgrades.", Target = function() return hud.VibeCoinBadge end },
	{ Text = "The yellow numbers are what an app pays. Next to them is how long it takes.", Target = firstPrompt },
	{ Text = "This bar fills up until you can unlock your NEXT app.", Target = function() return hud.GoalPanel end },
	{ Text = "SLOTS are how many apps you can build at the same time.", Target = function() return hud.TopBar.SlotsBadge end },
	{ Text = "MY APPS: every app you shipped keeps paying you, all by itself.", Target = function() return sideRight.IncomePanel end },
	{ Text = "PETS are your helpers. Each one gives you a different bonus.", Target = function() return sideRight.PetsButton end },
	{ Text = "GIFTS has free stuff every day, like the lucky spin.", Target = function() return sideRight.StreakPanel end },
	{ Text = "REVIEWS keeps what your customers say. Collect them for prizes!", Target = function() return sideRight.ReviewWallPanel end },
	{ Text = "QUESTS are little jobs with prizes. A green dot means one is ready!", Target = function() return sideRight.QuestsPanel end },
	{ Text = "UPGRADES make every build faster or pay more.", Target = function() return hud.SideLeft.UpgradesButton end },
	{ Text = "TEAM up with friends! Every teammate means more coins.", Target = function() return hud.SideLeft.TeamButton end },
	{ Text = "SHOP and PASSES have extras for Robux. Ask a grown-up first!", Target = function() return hud.SideLeft.ShopButton end },
	{ Text = "Fill this bar to REBIRTH: you start over, but everything pays more!", Target = function() return hud.RebirthPanel end },
}
-- One tip per build, so it never turns into a lesson. NEXT is for players who want the rest right away.
local tourStop = 1
local tipSeen = false
local buildsDone = 0

-- What to say while the prompts are on screen, and what to circle. Nil when there is nothing left to teach.
local function choosing(data: any): (string?, GuiObject?)
	if data.BuildsDone == 0 then
		return "Hi! I'm Byte, your robot cat. Tap a prompt and I'll build that app for you!", firstPrompt(data)
	end
	local ownsOne, shippedOne, cheapest = false, false, nil :: Cards.Card?
	local newApp: GuiObject? = nil
	for _, card in Cards do
		if card.UnlockCost == 0 then
			continue
		elseif owns(data, card) then
			ownsOne = true
			shippedOne = shippedOne or data.AppsShipped[card.Id] == true
			local button = picker.CardsGrid:FindFirstChild(card.Id) :: GuiObject?
			if button and button.Visible then
				newApp = button
			end
		elseif not cheapest or card.UnlockCost < cheapest.UnlockCost then
			cheapest = card
		end
	end
	if not ownsOne and cheapest then
		if data.VibeCoin < cheapest.UnlockCost then
			return "Every build pays VibeCoin. Build again to save up for a new app!", firstPrompt(data)
		end
		return "You can afford a better app! Rarer apps pay more. Tap it to unlock it.", picker.CardsGrid:FindFirstChild(cheapest.Id)
	elseif not shippedOne then
		return "It's yours! Rarer apps have trickier bugs too. Try your new one!", newApp
	elseif data.Upgrades.BuildSpeedLevel + data.Upgrades.CoinMultLevel == 0 then
		if data.VibeCoin < FIRST_UPGRADE then
			return string.format("Keep building! Your first upgrade costs %d VibeCoin.", FIRST_UPGRADE)
		end
		return "Upgrades make you faster or richer on every build. Tap UPGRADES!", hud.SideLeft.UpgradesButton
	elseif data.StreakDay == 0 then
		return "You get a free gift every day you play. Open today's!", sideRight.StreakPanel
	end
	return nil
end

-- What to say right now, and what to circle. Done is true once everything has been taught.
-- Touring is true while the tour explains a button.
local function advice(data: any): (string?, GuiObject?, boolean, boolean?)
	local open = hud:GetAttribute("WindowOpen") or ""
	local upgraded = data.Upgrades.BuildSpeedLevel + data.Upgrades.CoinMultLevel > 0
	if open == "Upgrades" then
		if upgraded then
			return "Nice! Upgrades work on every build. Close this when you're ready.", upgradesWindow.Header.CloseButton, false
		elseif data.VibeCoin >= FIRST_UPGRADE then
			return "BUILD SPEED makes apps finish sooner. Tap it to buy it!", upgradesWindow.Body.BuildSpeed, false
		end
	elseif open == "Streak" then -- the tabs are where the text would go, so only point
		return nil, if data.StreakDay == 0 then hud.StreakWindow.Body.BottomRow.ClaimButton else hud.StreakWindow.Header.CloseButton, false
	elseif open ~= "" then
		return nil, nil, false
	elseif bugPanel.Visible then
		return if data.BuildsDone < 3 then bugPanel:GetAttribute("Help") else nil, nil, false
	elseif nextButton.Visible then
		if data.BuildsDone == 1 then
			return "Your app shipped! Customers leave a review and you get paid. Tap NEXT.", nextButton, false
		elseif data.BuildsDone == 2 then
			return "Every app you ship keeps earning coins, even when you're away!", sideRight.IncomePanel, false
		end
	elseif picker.Visible then
		local text, target = choosing(data)
		if text then
			return text, target, false
		end
		while TOUR[tourStop] do
			local thing = TOUR[tourStop].Target(data)
			if thing and thing.Visible then
				return TOUR[tourStop].Text, thing, false, true
			end
			tourStop += 1
		end
		return nil, nil, true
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

local nextStop, nextLabel = Kit.Button(coach, "NEXT", "Go", function()
	tipSeen = false
	tourStop += 1
end)
nextStop.Name = "Next" -- GamepadClient starts here during the tour
nextStop.AnchorPoint = Vector2.new(1, 0.5)
nextStop.Position = UDim2.new(1, -114, 0.5, 0)
nextStop.Size = UDim2.new(0, 132, 0.74, 0)
nextStop.ZIndex = 8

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

local function step(dt: number)
	local text, target, done, touring = advice(Kit.Data())
	nextStop.Visible = touring == true
	tipSeen = tipSeen or touring == true
	nextLabel.Text = string.format("NEXT %d/%d", tourStop, #TOUR)
	label.Size = UDim2.new(1, if touring then LABEL_SPACE_TOUR else LABEL_SPACE, label.Size.Y.Scale, 0)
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
	if data.BuildsDone > buildsDone then
		buildsDone = data.BuildsDone
		if tipSeen then
			tipSeen = false
			tourStop += 1
		end
	end
	local needed = not data.TutorialDone and data.BuildsDone < MAX_BUILDS and data.Rebirths == 0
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
