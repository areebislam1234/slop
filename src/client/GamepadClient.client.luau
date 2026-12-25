--!strict
-- Playing with a controller, on a console or plugged into a computer. Roblox moves the highlight between buttons and
-- presses them; this script makes sure something sensible is always highlighted, and adds the shortcuts:
-- B closes a window, L1/R1 switch tabs (or jump to the side buttons when no window is open; L1 twice for SHOP, PASSES and TEAM).
-- During the bug game nothing is highlighted, so the buttons are free to hit bugs. See BugSquash.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Kit = require(Shared:WaitForChild("UIKit"))
local UITheme = require(Shared:WaitForChild("UITheme"))

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
local hud = playerGui:WaitForChild("TycoonHUD") :: any
local bugPanel = hud:WaitForChild("BugPanel") :: GuiObject
local nextButton = hud:WaitForChild("OpenPickerButton") :: GuiObject
local picker = hud:WaitForChild("CardPickerFrame") :: GuiObject
local makerPanel = hud:WaitForChild("MakerPanel") :: GuiObject
local tabStrip = hud:WaitForChild("TabStrip") :: Frame
local sideLeft = hud:WaitForChild("SideLeft") :: Frame
local sideRight = hud:WaitForChild("SideRight") :: Frame
local dock = hud:WaitForChild("Dock") :: ScreenGui -- SHOP, PASSES and TEAM, left of the monitor

local REVIEW_WAIT = 1 -- seconds before NEXT is highlighted, so hitting bugs until the end doesn't skip the review
local ICON_SIZE = 50

-- The highlight around the chosen button
local highlight = Instance.new("Frame")
highlight.BackgroundTransparency = 1
highlight.Size = UDim2.new(1, 8, 1, 8)
highlight.Position = UDim2.fromOffset(-4, -4)
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 18)
corner.Parent = highlight
local edge = Instance.new("UIStroke")
edge.Color = UITheme.Text
edge.Thickness = 6
edge.Parent = highlight

local moveSound = (SoundService:WaitForChild("SFX"):WaitForChild("ButtonClick") :: Sound):Clone()
moveSound.Name = "MenuMove"
moveSound.Volume *= 0.4
moveSound.PlaybackSpeed *= 1.5
moveSound.Parent = SoundService

local closeIcon = Kit.ButtonIcon(hud, Enum.KeyCode.ButtonB, ICON_SIZE)
local leftIcon = Kit.ButtonIcon(hud, Enum.KeyCode.ButtonL1, ICON_SIZE)
local rightIcon = Kit.ButtonIcon(hud, Enum.KeyCode.ButtonR1, ICON_SIZE)

local function middle(gui: GuiObject): Vector2
	return gui.AbsolutePosition + gui.AbsoluteSize / 2
end

local function isShown(gui: GuiObject): boolean
	local at: Instance? = gui
	while at and at ~= hud do
		if at:IsA("GuiObject") and not at.Visible then
			return false
		end
		at = at.Parent
	end
	return at == hud
end

-- The button closest to `near`, or the first one in reading order. Locked apps come last, so a quick A never buys one by accident.
local function pickIn(root: Instance, near: Vector2?): GuiObject?
	local best: GuiObject? = nil
	local bestScore = math.huge
	local all = root:GetDescendants()
	table.insert(all, root)
	for _, gui in all do
		if gui:IsA("GuiButton") and gui.Selectable and isShown(gui) then
			local spot = middle(gui)
			local score = if near then (spot - near).Magnitude else spot.Y * 4 + spot.X
			local lock = gui:FindFirstChild("LockIcon", true) :: GuiObject?
			if lock and lock.Visible then
				score += 1e6
			end
			if score < bestScore then
				best, bestScore = gui, score
			end
		end
	end
	return best or root:FindFirstChildWhichIsA("ScrollingFrame") -- a window with only text still has to scroll
end

-- What the player is looking at, and where its buttons are. No place means nothing should be highlighted by itself.
local reviewSince = 0
local function screenNow(): (string, Instance?)
	local open = hud:GetAttribute("WindowOpen") or ""
	if open == "Explore" then
		return open, hud.ExploreLayer:FindFirstChild("Spots")
	elseif open ~= "" then
		return open, hud[open .. "Window"].Body
	elseif bugPanel.Visible then
		return "Bugs", nil
	elseif nextButton.Visible then
		return "Review", if os.clock() - reviewSince > REVIEW_WAIT then nextButton else nil
	elseif makerPanel.Visible then
		return "Maker", makerPanel:FindFirstChild("BuildButton", true)
	elseif picker.Visible then
		return "Picker", picker:FindFirstChild("CardsGrid")
	end
	return "Waiting", nil
end
nextButton:GetPropertyChangedSignal("Visible"):Connect(function()
	reviewSince = os.clock()
end)

local active = false
local screen = ""
local lastSpot: Vector2? = nil
local lastChosen: GuiObject? = nil

local function shownTabs(): { GuiObject }
	local tabs = {}
	for _, tab in tabStrip:GetChildren() do
		if tab:IsA("GuiButton") and tab.Visible then
			table.insert(tabs, tab)
		end
	end
	table.sort(tabs, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	return tabs
end

local function placeIcons()
	local window = hud:FindFirstChild(screen .. "Window")
	local tabs = if window and tabStrip.Visible then shownTabs() else {}
	closeIcon.Visible = active and window ~= nil
	leftIcon.Visible = active and (window == nil or #tabs > 1)
	rightIcon.Visible = leftIcon.Visible
	if window then
		local close = window.Header.CloseButton :: GuiObject
		closeIcon.Position = UDim2.fromOffset(close.AbsolutePosition.X - ICON_SIZE * 0.7, middle(close).Y)
	end
	if #tabs > 1 then
		local first, last = tabs[1], tabs[#tabs]
		leftIcon.Position = UDim2.fromOffset(first.AbsolutePosition.X - ICON_SIZE * 0.6, middle(first).Y)
		rightIcon.Position = UDim2.fromOffset(last.AbsolutePosition.X + last.AbsoluteSize.X + ICON_SIZE * 0.6, middle(last).Y)
	else
		leftIcon.Position = UDim2.fromOffset(sideLeft.AbsolutePosition.X + ICON_SIZE * 0.4, sideLeft.AbsolutePosition.Y + 4)
		rightIcon.Position = UDim2.fromOffset(sideRight.AbsolutePosition.X + sideRight.AbsoluteSize.X - ICON_SIZE * 0.4, sideRight.AbsolutePosition.Y + 4)
	end
end

placeIcons() -- hidden until there is a controller

RunService.Heartbeat:Connect(function()
	local nowActive = Kit.OnController() and not GuiService.MenuIsOpen
	if nowActive ~= active then
		active = nowActive
		screen, lastSpot = "", nil
		playerGui.SelectionImageObject = if active then highlight else nil
		if not active then
			GuiService.SelectedObject = nil
		end
		for _, icon in { closeIcon, leftIcon, rightIcon } do -- it may be another kind of controller now
			icon.Image = UserInputService:GetImageForKeyCode((Enum.KeyCode :: any)[icon.Name])
		end
		placeIcons()
	end
	if not active then
		return
	end
	local name, root = screenNow()
	if name ~= screen then
		screen, lastSpot = name, if name == "Explore" then hud.ExploreLayer.AbsoluteSize / 2 else nil -- outside, start in the middle
		GuiService.SelectedObject = nil
	end
	placeIcons()
	local chosen = GuiService.SelectedObject
	if chosen and isShown(chosen) then
		if chosen ~= lastChosen then
			moveSound:Play() -- the player moved it
		end
		lastSpot, lastChosen = middle(chosen), chosen
	else
		lastChosen = if root then pickIn(root, lastSpot) else nil -- near the last one, in case a list was redrawn
		GuiService.SelectedObject = lastChosen
	end
end)

local function switchTab(by: number)
	local tabs = shownTabs()
	for i, tab in tabs do
		if tab:GetAttribute("Window") == screen then
			hud.OpenWindow:Fire((tabs[(i - 1 + by) % #tabs + 1] :: any):GetAttribute("Window"))
			return
		end
	end
end

UserInputService.InputBegan:Connect(function(input)
	if not active then
		return
	end
	local key = input.KeyCode
	local windowOpen = (hud:GetAttribute("WindowOpen") or "") ~= ""
	if windowOpen then
		if key == Enum.KeyCode.ButtonB then
			hud.OpenWindow:Fire("Back")
		elseif key == Enum.KeyCode.ButtonL1 then
			switchTab(-1)
		elseif key == Enum.KeyCode.ButtonR1 then
			switchTab(1)
		end
		return
	end
	local free = GuiService.SelectedObject == nil -- the D-pad does nothing by itself then, except in the mini-games
	if key == Enum.KeyCode.ButtonL1 or (free and screen ~= "Bugs" and key == Enum.KeyCode.DPadLeft) then
		local chosen = GuiService.SelectedObject
		GuiService.SelectedObject = pickIn(if dock.Enabled and chosen and chosen:IsDescendantOf(sideLeft) then dock else sideLeft)
	elseif key == Enum.KeyCode.ButtonR1 or (free and screen ~= "Bugs" and key == Enum.KeyCode.DPadRight) then
		GuiService.SelectedObject = pickIn(sideRight)
	elseif key == Enum.KeyCode.ButtonB and not free and (screen == "Bugs" or (GuiService.SelectedObject :: Instance):IsDescendantOf(dock)) then
		task.defer(function() -- after BugSquash has seen this press
			GuiService.SelectedObject = nil
		end)
	end
end)
