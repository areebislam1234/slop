--!strict
-- The TEAM window with the friend invites, and the teammates' pets that float to the left of the monitor. Show only: the server owns the startups.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cards = require(Shared:WaitForChild("Cards"))
local Daily = require(Shared:WaitForChild("Daily"))
local Invite = require(Shared:WaitForChild("Invite"))
local Looks = require(Shared:WaitForChild("Looks"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local Goals = require(Shared:WaitForChild("Goals"))
local Ideas = require(Shared:WaitForChild("Ideas"))
local Kit = require(Shared:WaitForChild("UIKit"))
local Startup = require(Shared:WaitForChild("Startup"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local petModels = ReplicatedStorage:WaitForChild("Pets")
local Remotes = ReplicatedStorage:WaitForChild("Remotes") :: any

local player = Players.LocalPlayer
local hud = player:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local teamButton = hud:WaitForChild("Dock"):WaitForChild("TeamButton") :: TextButton
local readyDot = teamButton:WaitForChild("ReadyDot") :: Frame
local window = hud:WaitForChild("CoOpWindow") :: Frame
-- Page one is the team, page two (List) is the invites and the other players here.
local body = window:WaitForChild("Body") :: any
local list = body:WaitForChild("List") :: ScrollingFrame
local seats = body:WaitForChild("SeatsRow")
local nameBar = body:WaitForChild("NameBar")
local bottomRow = body:WaitForChild("BottomRow")
local comboToast = hud:WaitForChild("ComboToast") :: any

local BONUS = math.floor(Startup.TeammateBonus * 100 + 0.5)

local appNames: { [string]: string } = {}
for _, card in Cards do
	appNames[card.Id] = card.Name
end
for _, prompt in Daily.Prompts do
	appNames[prompt.Id] = prompt.Name
end

local state: any = { HostId = player.UserId, StartupName = "", Members = {}, Invites = {}, Others = {} }
local leaving = false -- the player pressed LEAVE, so no news about it

local function ask(action: string, value: any?): boolean
	local ok, result = pcall(Remotes.StartupAction.InvokeServer, Remotes.StartupAction, action, value)
	if ok and result.Ok then
		Kit.Play("ButtonClick")
		return true
	end
	Kit.Refuse(if ok then result.Reason else nil)
	return false
end

local showPage: (people: boolean) -> ()

-- The name is typed right in the bar. RENAME puts the cursor there, which also opens the keyboard on phones and consoles.
local NAME_PROBLEMS: { [string]: string } = {
	BadName = string.format("Use %d to %d letters", Startup.MinNameLength, Startup.MaxNameLength),
	NotAllowed = "Roblox doesn't allow that. Try another!",
	TooSoon = "One new name a minute. Try again soon!",
	TryLater = "That didn't work. Try again soon!",
}
local nameBox = nameBar:WaitForChild("NameBox") :: TextBox
local nameTitle = nameBar:WaitForChild("NameTitle") :: TextLabel
local nameNote = 0
local function noteName(text: string?, color: Color3?)
	nameNote += 1
	nameTitle.Text = text or "STARTUP NAME"
	nameTitle.TextColor3 = color or UITheme.Muted
end
local function showName()
	if not nameBox:IsFocused() then
		nameBox.Text = state.StartupName
	end
end
nameBox.Focused:Connect(function()
	noteName(string.format("TYPE A NAME (UP TO %d LETTERS)", Startup.MaxNameLength), UITheme.Gold)
	task.defer(function() -- all of it is selected, so typing replaces the old name
		nameBox.CursorPosition = #nameBox.Text + 1
		nameBox.SelectionStart = 1
	end)
end)
nameBox:GetPropertyChangedSignal("Text"):Connect(function()
	local letters = utf8.len(nameBox.Text)
	if nameBox:IsFocused() and letters and letters > Startup.MaxNameLength then
		nameBox.Text = nameBox.Text:sub(1, utf8.offset(nameBox.Text, Startup.MaxNameLength + 1) :: number - 1)
	end
end)
nameBox.FocusLost:Connect(function(_, input)
	local typed = nameBox.Text
	noteName()
	if typed == "" or typed == state.StartupName or (input and input.KeyCode == Enum.KeyCode.Escape) then
		showName()
		return
	end
	local ok, result = pcall(Remotes.StartupAction.InvokeServer, Remotes.StartupAction, "Name", typed)
	if ok and result.Ok then
		Kit.Play("UnlockSuccess")
		noteName("NICE NAME!", UITheme.Good)
	else
		Kit.Play("LockedBump")
		noteName(NAME_PROBLEMS[if ok then result.Reason else ""] or NAME_PROBLEMS.TryLater, UITheme.Bad)
	end
	showName()
	local mine = nameNote
	task.delay(4, function()
		if mine == nameNote then
			noteName()
		end
	end)
end)

local function fillTeam()
	local isHost = state.HostId == player.UserId
	local count = #state.Members
	showName()
	nameBox.TextEditable = isHost
	nameBar.RenameButton.Visible = isHost
	body.BonusBanner.Text = if count > 1
		then string.format("+%d%% VibeCoin on every build! Start within %ds of a teammate: %dx COMBO!", (count - 1) * BONUS, Startup.ComboSeconds, Startup.ComboMult)
		else string.format("+%d%% VibeCoin per teammate • %dx Combo Build within %ds!", BONUS, Startup.ComboMult, Startup.ComboSeconds)
	for i = 1, Startup.MaxMembers do
		local seat, member = seats["Seat" .. i], state.Members[i]
		local host = member and member.UserId == state.HostId
		local title = if member then Goals.TitleName(member.Title) else ""
		seat.RoleLabel.Text = if title ~= "" then "★ " .. title:upper() elseif host then "HOST" elseif member then "TEAMMATE" else "OPEN"
		seat.AvatarGlyph.Text = if host then "👑" elseif member then "😎" else "＋"
		seat.PlayerLabel.Text = if not member then "Free seat" elseif member.UserId == player.UserId then "You" else member.Name
		seat.UIGradient.Color = if member then UITheme.Button("Go") else UITheme.Button("Off")
	end
	bottomRow.LeaveButton.Visible = count > 1
	bottomRow.LeaveButton.Label.Text = if isHost then "CLOSE" else "LEAVE"
	bottomRow.CreateButton.Label.Text = if isHost and count < Startup.MaxMembers then "INVITE" else "PLAYERS"
end

local function fillPeople()
	Kit.Clear(list)
	local now = workspace:GetServerTimeNow()
	local isHost = state.HostId == player.UserId
	local alone = #state.Members <= 1
	local back = Kit.Row(list, 0, {
		Icon = "🚀",
		Title = state.StartupName,
		Sub = if alone then "Invite someone, or join their startup" else string.format("%d of %d seats taken", #state.Members, Startup.MaxMembers),
		Button = function()
			Kit.Play("ButtonClick")
			showPage(false)
		end,
	})
	Kit.SetButton(back, "BACK", "Reward")
	for i, invite in state.Invites do
		if invite.EndsAt > now and alone then
			local row = Kit.Row(list, i, {
				Icon = "📨",
				Title = invite.Name .. " invited you!",
				Sub = "Join " .. invite.StartupName .. ". You keep your own coins and apps.",
				Tint = UITheme.Button("Reward"),
				Button = function()
					ask("Join", invite.HostId)
				end,
			})
			Kit.SetButton(row, "JOIN!", "Go")
		end
	end

	Kit.Section(list, "👋 PLAYERS HERE", 200)
	local canInvite = isHost and #state.Members < Startup.MaxMembers
	for i, other in state.Others do
		local invited = other.InvitedUntil > now
		local row = Kit.Row(list, 200 + i, {
			Icon = "🙂",
			Title = other.Name,
			Sub = if other.Busy then "Already in a startup" elseif invited then "Waiting for an answer" else "Free to join you",
			Button = if canInvite and not other.Busy
				then function()
					if not invited then
						ask("Invite", other.UserId)
					end
				end
				else nil,
		})
		Kit.SetButton(row, if invited then "INVITED" else "INVITE", if invited then "Off" else "Go")
	end
	if #state.Others == 0 then
		Kit.Row(list, 201, { Icon = "👀", Title = "Nobody else is here yet", Sub = "Invite a friend and they can join your team" })
	end

	local data = Kit.Data()
	if not data then
		return
	end
	local prize = Rewards.Text(data, Invite.Reward)
	Kit.Section(list, "🎁 INVITE FRIENDS, BOTH WIN", 100)
	if data.InvitedBy ~= 0 and not data.InviteDone then
		local mine = Kit.Row(list, 101, { Icon = "🎁", Title = "Your gift: " .. prize, Sub = "Ship apps to open it. Your friend gets one too!", Bar = true })
		Kit.SetBar(mine, data.BuildsDone, Invite.BuildsNeeded)
	end
	local friends = Kit.Row(list, 102, {
		Icon = "💖",
		Title = "You both get " .. prize,
		Sub = string.format("When a new friend ships %d apps. %d friends: %s!", Invite.BuildsNeeded, Invite.LookFriends, Looks.Get(Invite.LookId).Name),
		Tint = UITheme.Button("Reward"),
		Bar = true,
		Button = function()
			local ok, allowed = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
			if ok and allowed then
				pcall(SocialService.PromptGameInvite, SocialService, player)
			else
				Kit.Play("LockedBump")
			end
		end,
	})
	Kit.SetButton(friends, "INVITE", "Go")
	Kit.SetBar(friends, data.InvitesPaid, if data.InvitesPaid < Invite.LookFriends then Invite.LookFriends else Invite.MaxFriends)
end

local function fill()
	for _, part in { body.BonusBanner, nameBar, seats, bottomRow } do
		part.Visible = not list.Visible
	end
	if list.Visible then
		fillPeople()
	else
		fillTeam()
	end
end
function showPage(people: boolean)
	list.Visible = people
	fill()
end

-- Teammates' pets, each with a name tag that also shows what they are building.
type Mate = { Model: Model, Tag: BillboardGui, Name: TextLabel, Status: TextLabel, Info: any }
local PET_DEPTH = 2.6 -- the same as the player's own pet
local PET_MODEL_WIDTH = 2.3
local mates: { Mate } = {}

local function showMates()
	for _, mate in mates do
		mate.Model:Destroy()
		mate.Tag:Destroy()
	end
	mates = {}
	for _, member in state.Members do
		local template = petModels:FindFirstChild(member.PetId) :: Model?
		if member.UserId == player.UserId or not template then
			continue
		end
		local model = template:Clone()
		model.Name = "MatePet"
		model.Parent = workspace
		local tag = Instance.new("BillboardGui")
		tag.Name = "MateTag"
		tag.AlwaysOnTop = true
		tag.Adornee = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
		tag.ResetOnSpawn = false
		local back = Instance.new("Frame")
		back.Size = UDim2.fromScale(1, 1)
		back.BackgroundColor3 = UITheme.Ink
		back.BackgroundTransparency = 0.15
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.25, 0)
		corner.Parent = back
		back.Parent = tag
		local name = Kit.Text(back, member.Name, 22)
		name.Position = UDim2.fromScale(0.05, 0.04)
		name.Size = UDim2.fromScale(0.9, 0.46)
		local status = Kit.Text(back, "", 18, UITheme.Muted)
		status.Position = UDim2.fromScale(0.05, 0.5)
		status.Size = UDim2.fromScale(0.9, 0.44)
		tag.Parent = player.PlayerGui
		table.insert(mates, { Model = model, Tag = tag, Name = name, Status = status, Info = member })
	end
end

RunService.RenderStepped:Connect(function()
	local screen, camera = hud.Adornee :: BasePart?, workspace.CurrentCamera
	if not screen or #mates == 0 then
		return
	end
	local view = camera.ViewportSize
	local gap = camera:WorldToViewportPoint(screen.CFrame * Vector3.new(-screen.Size.X / 2, 0, 0)).X
	local left = hud:GetAttribute("DockRight") or 0 -- SHOP, PASSES and TEAM stand there (SideButtons)
	local room = gap - left
	local width = math.min(math.max(room * 0.4, view.X * 0.05), view.Y * 0.11)
	local scale = width * 2 * PET_DEPTH * math.tan(math.rad(camera.FieldOfView / 2)) / view.Y / PET_MODEL_WIDTH
	local now, serverNow = os.clock(), workspace:GetServerTimeNow()
	for i, mate in mates do
		if math.abs(mate.Model:GetScale() - scale) > 0.001 then
			mate.Model:ScaleTo(scale)
		end
		local bob = if GuiService.ReducedMotionEnabled then 0 else math.sin(now * 2 + i * 2) * 0.1 * scale
		local spot = camera:ViewportPointToRay(left + math.max(room * 0.45, width * 0.8), view.Y * (0.17 * i - 0.05), PET_DEPTH).Origin
		mate.Model:PivotTo(CFrame.lookAt(spot + Vector3.new(0, bob, 0), camera.CFrame.Position) * CFrame.Angles(0, -0.35, 0))
		mate.Tag.Size = UDim2.fromOffset(math.min(width * 2.1, room * 0.92), width * 0.55)
		mate.Tag.SizeOffset = Vector2.new(0, -1.35)

		local info = mate.Info
		local title = Goals.TitleName(info.Title)
		local text, color = if title ~= "" then "★ " .. title else "Picking a prompt", if title ~= "" then UITheme.Gold else UITheme.Muted
		if info.ComboUntil > serverNow then
			text, color = string.format("COMBO? %ds!", math.ceil(info.ComboUntil - serverNow)), UITheme.Gold
		elseif info.Build and info.Build.EndTime > serverNow then
			local idea = Ideas.Get(info.Build.IdeaId)
			text, color = if idea then idea.Name else appNames[info.Build.CardId], UITheme.Muted
		end
		if mate.Status.Text ~= text then
			mate.Status.Text, mate.Status.TextColor3 = text, color
		end
	end
end)

local function refreshInvites()
	local now = workspace:GetServerTimeNow()
	local waiting = false
	for _, invite in state.Invites do
		waiting = waiting or invite.EndsAt > now
	end
	readyDot.Visible = waiting
	if window.Visible then
		fill()
	end
end

local function apply(new: any)
	local old = state
	state = new
	local was, is = #old.Members, #new.Members
	hud:SetAttribute("Teammates", math.max(0, is - 1))
	local hostCity: string? = nil
	for _, member in new.Members do
		if member.UserId == new.HostId and new.HostId ~= player.UserId then
			hostCity = member.City
		end
	end
	hud:SetAttribute("HostCity", hostCity)

	local known: { [number]: boolean } = {}
	for _, invite in old.Invites do
		known[invite.HostId] = true
	end
	for _, invite in new.Invites do
		if not known[invite.HostId] then
			Kit.Play("UnlockSuccess")
			Kit.News("📨 " .. invite.Name .. " invited you! Open TEAM.")
		end
		task.delay(math.max(0, invite.EndsAt - workspace:GetServerTimeNow()) + 0.1, refreshInvites)
	end
	for _, other in new.Others do
		if other.InvitedUntil > workspace:GetServerTimeNow() then
			task.delay(other.InvitedUntil - workspace:GetServerTimeNow() + 0.1, refreshInvites)
		end
	end
	if is > was and is > 1 then
		list.Visible = false -- back to the team, to see the new seat
		Kit.Play("UnlockSuccess")
		Kit.News(string.format("🤝 %s: +%d%% coins!", new.StartupName, (is - 1) * BONUS))
	elseif was > 1 and is == 1 and new.HostId ~= old.HostId and not leaving then
		Kit.News("The team closed. You're back in your own office!")
	end
	leaving = false
	showMates()
	refreshInvites()
end

teamButton.Activated:Connect(function()
	hud.OpenWindow:Fire("CoOp")
end)
nameBar.RenameButton.Activated:Connect(function()
	nameBox:CaptureFocus()
end)
bottomRow.LeaveButton.Activated:Connect(function()
	leaving = true
	leaving = ask("Leave")
end)
bottomRow.CreateButton.Activated:Connect(function()
	Kit.Play("ButtonClick")
	showPage(true)
end)
window:GetPropertyChangedSignal("Visible"):Connect(function()
	if window.Visible then
		showPage(readyDot.Visible) -- an invite is waiting: show it first
	end
end)

local toasts = 0
local function showCombo(name: string)
	toasts += 1
	local mine = toasts
	comboToast.Label.Text = string.format("⚡ %dx COMBO with %s!", Startup.ComboMult, name)
	comboToast.Visible = true
	Kit.Play("ComboBuild")
	task.wait(3)
	if mine == toasts then
		Kit.ShrinkAway(comboToast)
	end
end

local INVITE_NEWS = {
	Welcome = "🎁 Your friend sent you a gift: %s!",
	Friend = "💖 You and your friend both got %s!",
	Inviter = "💖 Your friend is a real builder now! You got %s!",
}
Remotes.InviteNews.OnClientEvent:Connect(function(kind: string, reward: any)
	Kit.Celebrate(reward)
	Kit.News(string.format((INVITE_NEWS :: any)[kind], reward.Text))
end)

-- The server sends a new state, or news about a Combo Build.
Remotes.StartupChanged.OnClientEvent:Connect(function(new: any, combo: any)
	if new then
		apply(new)
	end
	if combo then
		task.spawn(showCombo, combo.With)
		if combo.Coins > 0 then
			hud.PayCoins:Fire(combo.Coins)
		end
	end
end)
