--!strict
-- Client only: the pieces the HUD windows are built from, in the house style (see design/ui-style.md),
-- plus the latest player data and one way to ask the server for something.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UITheme = require(script.Parent.UITheme)

export type RowInfo = { Icon: string, Title: string, Sub: string, Tint: ColorSequence?, Bar: boolean?, Button: (() -> ())? }
export type Row = {
	Frame: Frame,
	Icon: TextLabel,
	Title: TextLabel,
	Sub: TextLabel,
	Button: TextButton?,
	Label: TextLabel?, -- the button's text
	Fill: Frame?,
	Amount: TextLabel?,
}

local ROW_HEIGHT = 104
local BUTTON_WIDTH = 210
local QUICK = TweenInfo.new(0.12)
local REST = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local SPRING = TweenInfo.new(0.55, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out)
local AWAY = TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.In) -- swells a little, then shrinks

local UIKit = {}
local latest: any = nil
local listeners: { (any) -> () } = {}
local started = false

local function hudGui(): any
	return Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD")
end

-- With a pitch it plays a copy, so quick ones can overlap.
function UIKit.Play(name: string, pitch: number?)
	local sound = SoundService:WaitForChild("SFX"):WaitForChild(name) :: Sound
	if pitch then
		local copy = sound:Clone()
		copy.PlaybackSpeed *= pitch
		copy.Parent = sound.Parent
		copy:Play()
		Debris:AddItem(copy, 5)
	else
		sound:Play()
	end
end

-- True while the player uses a controller. A console always does, even before the first button press.
function UIKit.OnController(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad or GuiService:IsTenFootInterface()
end

-- A picture of a controller button. Roblox draws the Xbox or the PlayStation one.
function UIKit.ButtonIcon(parent: Instance, key: Enum.KeyCode, size: number): ImageLabel
	local icon = Instance.new("ImageLabel")
	icon.Name = key.Name
	icon.BackgroundTransparency = 1
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Size = UDim2.fromOffset(size, size)
	icon.Image = UserInputService:GetImageForKeyCode(key)
	icon.ScaleType = Enum.ScaleType.Fit
	icon.ZIndex = 9
	icon.Parent = parent
	return icon
end

-- A short shake of the controller. Does nothing on other devices.
local rumbles: { [Enum.HapticEffectType]: HapticEffect } = {}
function UIKit.Rumble(kind: Enum.HapticEffectType)
	if not UIKit.OnController() then
		return
	end
	local effect = rumbles[kind]
	if not effect then
		effect = Instance.new("HapticEffect")
		effect.Type = kind
		effect.Parent = workspace
		rumbles[kind] = effect
	end
	effect:Play()
end

-- Calls back with the player's data now (once it has loaded) and after every change.
function UIKit.OnData(callback: (any) -> ())
	table.insert(listeners, callback)
	if latest then
		task.spawn(callback, latest)
	end
	if started then
		return
	end
	started = true
	local remotes = ReplicatedStorage:WaitForChild("Remotes") :: any
	local function update(data: any)
		latest = data
		for _, listener in listeners do
			task.spawn(listener, data)
		end
	end
	remotes.DataChanged.OnClientEvent:Connect(update)
	task.spawn(function()
		while not latest do
			local ok, state = pcall(remotes.GetState.InvokeServer, remotes.GetState)
			if ok and state and not latest then
				update(state.Data)
			end
			task.wait(1)
		end
	end)
end

-- A new player gets the buttons one after the other, after this many builds, so the first minutes stay simple. SKIP shows them all.
local FIRST_BUILDS = { Upgrades = 2, Gifts = 3, Pets = 4, Quests = 5, Reviews = 6, Rebirth = 6, Dock = 6 }
function UIKit.Reached(data: any, name: string): boolean
	return data.TutorialDone or data.BuildsDone >= FIRST_BUILDS[name]
end

function UIKit.Data(): any
	return latest
end

-- Big news on the banner at the top.
function UIKit.News(text: string)
	hudGui().News:Fire(text)
end

-- "Lucky drop" in words, or nil.
function UIKit.DropText(drop: any): string?
	if not drop then
		return nil
	elseif drop.CardId then
		for _, card in require(script.Parent.Cards) :: any do
			if card.Id == drop.CardId then
				return string.format("%s NEW %s APP: %s!", card.Icon, drop.Tier:upper(), card.Name)
			end
		end
	end
	return string.format("🍀 %s DROP! +%d VibeCoin", drop.Tier:upper(), drop.Coins)
end

-- Why the server said no, in words a player can use.
local WHY: { [string]: string } = {
	TooFast = "Too fast. Try that again.",
	NotReady = "Not ready yet. Keep going!",
	TooSoon = "You can change that again tomorrow!",
	TooEarly = "Ship 15 apps to open this!",
	AlreadyClaimed = "You already got this one!",
	AlreadyFound = "You already found this one!",
	AlreadyUsed = "You already used that code!",
	AlreadySpun = "One free spin a day. Come back tomorrow!",
	AlreadyChosen = "That's already your path!",
	AlreadyOwned = "This one is already yours!",
	UnknownCode = "That code doesn't work. Check the letters!",
	NotForSale = "This one can't be bought. You earn it!",
	NotEnoughVibeCoin = "Not enough VibeCoin yet. Keep building!",
	NotEnoughTokens = "You need more Rebirth Tokens. Every rebirth gives one!",
	NotEnoughSpares = "You need 3 spare Shiny copies first!",
	MaxLevel = "That's already the highest level!",
	NoFreeSlot = "All your app slots are busy. One moment!",
	CardLocked = "Unlock this app first!",
	NotOffered = "That prompt is gone. Pick another one!",
	NoTicket = "You need a Keep Ticket first!",
	CantKeep = "This one can't use a Keep Ticket right now.",
	NothingToAnswer = "You already answered this review!",
	NothingToFix = "Nothing to fix right now. Nice!",
	KeepGoing = "Keep going! This one is free when you get there.",
	NotEarned = "Finish this one first, then you can wear it!",
	NoSpare = "Someone has no spare left for that trade.",
	AlreadyOn = "That one is still running.",
	SoldOut = "Coming soon! You can't buy it yet.",
}

-- The player tapped something that didn't work: a bump, and always the reason. price: what it costs, if that was the problem.
function UIKit.Refuse(reason: string?, price: number?)
	UIKit.Play("LockedBump")
	local missing = if price and latest then math.ceil(price - latest.VibeCoin) else 0
	if reason == "NotEnoughVibeCoin" and missing > 0 then
		local short = (require(script.Parent.Rewards) :: any).Short
		UIKit.News(string.format("You need %s more VibeCoin!", short(missing)))
	else
		UIKit.News(WHY[reason or ""] or "That didn't work. Try again!")
	end
end

-- Stars fly out of the middle of something.
local BURST_STARS, BURST_SECONDS = 10, 0.7
function UIKit.Burst(gui: GuiObject?)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local hud = hudGui()
	local layer = hud.CoinsLayer
	local from = if gui and gui.AbsoluteSize.X > 0 then gui.AbsolutePosition + gui.AbsoluteSize / 2 - layer.AbsolutePosition else layer.AbsoluteSize / 2
	for i = 1, BURST_STARS do
		local star = UIKit.Text(layer, if i % 2 == 0 then "✨" else "⭐", 60)
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Size = UDim2.fromOffset(46, 46)
		star.Position = UDim2.fromOffset(from.X, from.Y)
		star.ZIndex = layer.ZIndex
		local angle = i / BURST_STARS * math.pi * 2 + math.random() * 0.5
		local far = 110 + math.random() * 90
		local tween = TweenService:Create(star, TweenInfo.new(BURST_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(from.X + math.cos(angle) * far, from.Y + math.sin(angle) * far),
			Rotation = math.random(-180, 180),
			TextTransparency = 1,
		})
		tween.Completed:Once(function()
			star:Destroy()
		end)
		tween:Play()
	end
end

-- The player bought or finished something: a happy sound, stars, a shake of the controller, and words that say what changed.
function UIKit.Win(text: string, gui: GuiObject?)
	UIKit.Play("UnlockSuccess")
	UIKit.Burst(gui)
	UIKit.Rumble(Enum.HapticEffectType.GameplayExplosion)
	UIKit.News(text)
end

-- Asks the server. Plays the sound, flies the coins and shows what the player got. Nil if it was refused.
function UIKit.Ask(remoteName: string, value: any?): any
	local remote = (ReplicatedStorage:WaitForChild("Remotes") :: any)[remoteName]
	local ok, result = pcall(remote.InvokeServer, remote, value)
	if not ok or not result.Ok then
		UIKit.Refuse(if ok then result.Reason else nil)
		return nil
	end
	return result
end

-- For the statistics (Services.Funnel): "Window" with its name, or "Want" with the key of something for Robux.
function UIKit.Track(action: string, value: string)
	(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Track") :: RemoteEvent):FireServer(action, value)
end

function UIKit.Celebrate(reward: any)
	if not reward then
		UIKit.Play("UnlockSuccess")
		return
	end
	UIKit.Play("StreakClaim")
	UIKit.Burst()
	if reward.Coins > 0 then
		hudGui().PayCoins:Fire(reward.Coins)
	end
	UIKit.News(UIKit.DropText(reward.Drop) or ("You got " .. reward.Text .. "!"))
end

-- Hides a pop-up by shrinking it to nothing. If it is shown again meanwhile, HudJuice's pop-in takes over and it stays.
function UIKit.ShrinkAway(gui: GuiObject)
	if GuiService.ReducedMotionEnabled then
		gui.Visible = false
		return
	end
	local scale = gui:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = gui
	local tween = TweenService:Create(scale, AWAY, { Scale = 0 })
	tween.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then
			gui.Visible = false
			scale.Scale = 1
		end
	end)
	tween:Play()
end

-- True if `gui` can grow and shrink around its middle without pushing its neighbors. Moves the anchor there if needed.
local function scalesFromMiddle(gui: GuiObject): boolean
	local layout = gui.Parent and gui.Parent:FindFirstChildWhichIsA("UIGridStyleLayout")
	if layout then
		return layout:IsA("UIGridLayout") -- in a list the neighbors would move
	end
	local middle = Vector2.new(0.5, 0.5)
	if gui.AnchorPoint ~= middle then
		if gui:FindFirstChildWhichIsA("UIConstraint") or gui.AutomaticSize ~= Enum.AutomaticSize.None then
			return false -- its real size isn't `Size`, so the new position would be wrong
		end
		local x, y = 0.5 - gui.AnchorPoint.X, 0.5 - gui.AnchorPoint.Y
		local size = gui.Size
		gui.Position += UDim2.new(size.X.Scale * x, size.X.Offset * x, size.Y.Scale * y, size.Y.Offset * y)
		gui.AnchorPoint = middle
	end
	return true
end

-- Not an attribute: a cloned button would copy it, but not its connections.
local springy: { [GuiButton]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- Makes a button feel springy: it squishes while pressed, and boings when clicked (mouse, touch and controller).
-- piece: the part that also grows on hover, like the icon. Without one it is the whole button.
-- whole: what the player sees as the button, when `button` is only an invisible cover.
function UIKit.Springy(button: GuiButton, piece: GuiObject?, whole: GuiObject?)
	if springy[button] then
		return
	end
	springy[button] = true
	local body: GuiObject = whole or button

	local function look(): (UIScale, number, boolean)
		local canScale = scalesFromMiddle(body)
		local part = piece or (if canScale then body else body:FindFirstChildWhichIsA("TextLabel") or body)
		local scale = part:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		scale.Parent = part
		local rest = if button.GuiState ~= Enum.GuiState.Hover then 1 elseif part == body then 1.05 else 1.12
		return scale, rest, canScale
	end

	button:GetPropertyChangedSignal("GuiState"):Connect(function()
		if GuiService.ReducedMotionEnabled then
			return
		end
		local scale, rest = look()
		if button.GuiState == Enum.GuiState.Press then
			TweenService:Create(scale, QUICK, { Scale = 0.86 }):Play()
		else
			TweenService:Create(scale, REST, { Scale = rest }):Play()
		end
	end)
	button.Activated:Connect(function()
		task.defer(function() -- after the press has ended, so this spring is the one that stays
			if GuiService.ReducedMotionEnabled then
				return
			end
			local scale, rest, canScale = look()
			scale.Scale = 0.8
			TweenService:Create(scale, SPRING, { Scale = rest }):Play()
			if scale.Parent == body then
				return
			elseif canScale then
				local bodyScale = body:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
				bodyScale.Parent = body
				bodyScale.Scale = 0.88
				TweenService:Create(bodyScale, SPRING, { Scale = 1 }):Play()
			else
				body.Rotation = math.min(6, 700 / math.max(body.AbsoluteSize.X, 1)) -- wide ones tilt less
				TweenService:Create(body, SPRING, { Rotation = 0 }):Play()
			end
		end)
	end)
end

function UIKit.Clock(seconds: number): string
	seconds = math.ceil(seconds)
	if seconds >= 86400 then
		return string.format("%dd %dh", seconds // 86400, seconds % 86400 // 3600)
	end
	if seconds >= 3600 then
		return string.format("%dh %02dm", seconds // 3600, seconds % 3600 // 60)
	end
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function round(gui: GuiObject, radius: number, outline: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = gui
	if outline then
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = outline
		stroke.Color = UITheme.Edge
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = gui
	end
	gui.BorderSizePixel = 0
end

local function paint(gui: GuiObject, colors: ColorSequence)
	gui.BackgroundColor3 = Color3.new(1, 1, 1)
	local gradient = gui:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = colors
	gradient.Parent = gui
end
UIKit.Paint = paint

-- Shrinks to fit its box, never above `size`.
function UIKit.Text(parent: Instance, text: string, size: number, color: Color3?): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = UITheme.Font
	label.Text = text
	label.TextColor3 = color or UITheme.Text
	label.TextScaled = true
	label.ZIndex = 3
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = label
	label.Parent = parent
	return label
end

function UIKit.Button(parent: Instance, text: string, kind: UITheme.ButtonKind, onTap: () -> ()): (TextButton, TextLabel)
	local button = Instance.new("TextButton")
	button.Text = ""
	button.AutoButtonColor = false
	button.ZIndex = 2
	round(button, 12, 2.5)
	paint(button, UITheme.Button(kind))
	local label = UIKit.Text(button, text, 34)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.46)
	label.Size = UDim2.fromScale(0.9, 0.62)
	local outline = Instance.new("UIStroke")
	outline.Thickness = 2
	outline.Color = UITheme.Ink
	outline.Parent = label
	UIKit.Springy(button)
	button.Activated:Connect(onTap)
	button.Parent = parent
	return button, label
end

function UIKit.SetButton(row: Row, text: string, kind: UITheme.ButtonKind)
	if row.Button and row.Label then
		row.Label.Text = text
		paint(row.Button, UITheme.Button(kind))
	end
end

function UIKit.SetBar(row: Row, have: number, need: number)
	if row.Fill and row.Amount then
		row.Fill.Size = UDim2.fromScale(math.clamp(have / need, 0, 1), 1)
		local short = (require(script.Parent.Rewards) :: any).Short
		have = math.min(have, need)
		row.Amount.Text = if need >= 1e6 then short(have) .. " / " .. short(need) else have .. " / " .. need
	end
end

function UIKit.Clear(list: Instance)
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

function UIKit.Section(list: Instance, text: string, order: number): TextLabel
	local label = UIKit.Text(list, text, 32, UITheme.Gold)
	label.Size = UDim2.new(1, 0, 0, 44)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.LayoutOrder = order
	return label
end

-- Little tags under a row's title, in place of a sentence: "⏱️ -25%". Start one with "+" for good news (green), "-" for a cost (red),
-- or "*" for gold. At most three short ones fit. Call it again to change them.
local CHIP_COLORS: { [string]: Color3 } = { ["+"] = UITheme.Good, ["-"] = UITheme.Bad, ["*"] = UITheme.Gold }
function UIKit.Chips(row: Row, chips: { string })
	local key = table.concat(chips, "|")
	local strip = row.Frame:FindFirstChild("Chips")
	if strip then
		if strip:GetAttribute("Key") == key then
			return
		end
		strip:Destroy()
	end
	row.Sub.Visible = #chips == 0
	row.Title.Position = UDim2.new(0, 106, 0, if #chips > 0 then 9 else 32)
	if #chips == 0 then
		return
	end
	local holder = Instance.new("Frame")
	holder.Name = "Chips"
	holder:SetAttribute("Key", key)
	holder.BackgroundTransparency = 1
	holder.Position = UDim2.new(0, 106, 0, 51)
	holder.Size = UDim2.new(row.Title.Size.X, UDim.new(0, 40))
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = holder
	for i, chip in chips do
		local color = CHIP_COLORS[chip:sub(1, 1)]
		local label = Instance.new("TextLabel")
		label.FontFace = UITheme.Font
		label.Text = if color then chip:sub(2) else chip
		label.TextColor3 = color or UITheme.Text
		label.TextSize = 24
		label.AutomaticSize = Enum.AutomaticSize.X
		label.Size = UDim2.fromScale(0, 1)
		label.BackgroundColor3 = UITheme.Ink
		label.LayoutOrder = i
		label.ZIndex = 3
		round(label, 12)
		local space = Instance.new("UIPadding")
		space.PaddingLeft, space.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
		space.Parent = label
		label.Parent = holder
	end
	holder.Parent = row.Frame
end

-- One line of a window: a tilted icon, a title, small print, and maybe a progress bar and a button.
function UIKit.Row(list: Instance, order: number, info: RowInfo): Row
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, ROW_HEIGHT)
	frame.LayoutOrder = order
	round(frame, 12, 2)
	paint(frame, UITheme.Tier("Common"))

	local tile = Instance.new("Frame")
	tile.AnchorPoint = Vector2.new(0, 0.5)
	tile.Position = UDim2.new(0, 14, 0.5, 0)
	tile.Size = UDim2.fromOffset(76, 76)
	tile.Rotation = if order % 2 == 0 then 3 else -3
	round(tile, 14, 2.5)
	local _, tagColors = UITheme.Tier("Common")
	paint(tile, info.Tint or tagColors)
	tile.Parent = frame
	local icon = UIKit.Text(tile, info.Icon, 54)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(0.8, 0.8)

	local reserved = 106 + (if info.Button then BUTTON_WIDTH + 28 else 16)
	local title = UIKit.Text(frame, info.Title, 32)
	title.Position = UDim2.new(0, 106, 0, if info.Sub == "" and not info.Bar then 32 else 9)
	title.Size = UDim2.new(1, -reserved, 0, 36)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local sub = UIKit.Text(frame, info.Sub, 25, UITheme.Muted)
	sub.Position = UDim2.new(0, 106, 0, if info.Bar then 42 else 45)
	sub.Size = UDim2.new(1, -reserved, 0, if info.Bar then 27 else 52)
	sub.TextWrapped = true
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.TextYAlignment = Enum.TextYAlignment.Top

	local row: Row = { Frame = frame, Icon = icon, Title = title, Sub = sub }
	sub:GetPropertyChangedSignal("Text"):Connect(function() -- without small print the title sits in the middle
		if not info.Bar and not frame:FindFirstChild("Chips") then
			title.Position = UDim2.new(0, 106, 0, if sub.Text == "" then 32 else 9)
		end
	end)
	if info.Bar then
		local bar = Instance.new("Frame")
		bar.Position = UDim2.new(0, 106, 0, 72)
		bar.Size = UDim2.new(1, -reserved, 0, 24)
		bar.BackgroundColor3 = UITheme.Ink
		round(bar, 10)
		bar.Parent = frame
		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(0, 1)
		round(fill, 10)
		paint(fill, UITheme.Button("Go"))
		fill.Parent = bar
		local amount = UIKit.Text(bar, "", 22)
		amount.Size = UDim2.fromScale(1, 1)
		row.Fill, row.Amount = fill, amount
	end
	if info.Button then
		local button, label = UIKit.Button(frame, "", "Off", info.Button)
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.new(1, -14, 0.5, 0)
		button.Size = UDim2.fromOffset(BUTTON_WIDTH, 78)
		row.Button, row.Label = button, label
	end
	frame.Parent = list
	return row
end

-- A quest line with a CLAIM button. Returns a function that refreshes it and says if it is ready to claim.
function UIKit.GoalRow(list: Instance, order: number, goal: any): (any) -> boolean
	local Goals = require(script.Parent.Goals) :: any
	local Rewards = require(script.Parent.Rewards) :: any
	local busy = false
	local row: Row
	row = UIKit.Row(list, order, {
		Icon = if goal.Reward.LookId then "🎨" elseif goal.Reward.BoostBuilds then "⚡" else "💰",
		Title = goal.Text,
		Sub = "",
		Bar = true,
		Tint = if goal.Paid then UITheme.Button("Reward") else nil,
		Button = function()
			if busy then
				return
			end
			busy = true
			local result = UIKit.Ask("ClaimGoal", goal.Id)
			busy = false
			if result then
				UIKit.Celebrate(result.Reward)
			end
		end,
	})
	return function(data: any): boolean
		local ready = Goals.IsReady(data, goal)
		local claimed = Goals.Claimed(data, goal)[goal.Id] == true
		row.Sub.Text = (if goal.Paid then "🎟️ " else "🎁 ") .. Rewards.Text(data, goal.Reward)
		UIKit.SetBar(row, Goals.Progress(data, goal), goal.Count)
		UIKit.SetButton(row, if claimed then "DONE" elseif ready then "CLAIM" elseif goal.Paid and not data.Passes.Season then "🔒 PASS" else "NOT YET", if ready then "Go" else "Off")
		return ready
	end
end

return UIKit
