--!strict
-- The Rebirth window: what you get, what you keep, and the Rebirth Token perks. Show only: the server decides everything.
-- TycoonClient opens and closes it.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Looks = require(Shared:WaitForChild("Looks"))
local Rebirths = require(Shared:WaitForChild("Rebirths"))
local Swarm = require(Shared:WaitForChild("Swarm"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: SurfaceGui
local window = hud:WaitForChild("RebirthWindow") :: Frame
local tokensLabel = window:WaitForChild("Header"):WaitForChild("TokensLabel") :: TextLabel
local body = window:WaitForChild("Body")
local multLabel = body:WaitForChild("MultLabel") :: TextLabel
local rewardLabel = body:WaitForChild("RewardLabel") :: TextLabel
local rebirthButton = body:WaitForChild("RebirthButton") :: TextButton
local rebirthText = rebirthButton:WaitForChild("Label") :: TextLabel
local rebirthGradient = rebirthButton:WaitForChild("UIGradient") :: UIGradient
local flash = hud:WaitForChild("RebirthFlash") :: Frame
local sfx = SoundService:WaitForChild("SFX")
local clickSfx = sfx:WaitForChild("ButtonClick") :: Sound
local successSfx = sfx:WaitForChild("UnlockSuccess") :: Sound
local bumpSfx = sfx:WaitForChild("LockedBump") :: Sound

local CONFIRM_SECONDS = 4 -- the second tap must come within this time
local DOUBLE_TAP_SECONDS = 0.6 -- a tap this soon after another is an accident, not a yes

local rng = Random.new()
local data: any = nil
local confirming = false
local lastTap = 0
local confirmToken = 0
local busy = false

local function playSfx(sound: Sound)
	local inst = sound:Clone()
	inst.PlaybackSpeed = sound.PlaybackSpeed * rng:NextNumber(0.95, 1.06)
	inst.Parent = sfx
	inst:Play()
	Debris:AddItem(inst, if sound.TimeLength > 0 then sound.TimeLength + 1 else 4)
	inst.Ended:Once(function()
		inst:Destroy()
	end)
end

local function tokens(count: number): string
	return count .. (if count == 1 then " TOKEN" else " TOKENS")
end

-- The next whole office a rebirth opens, or nil when the player has them all.
local function nextOffice(rebirths: number): Looks.Look?
	for _, look in Looks.List do
		if look.Rebirths and look.Rebirths > rebirths then
			return look
		end
	end
	return nil
end

local function refresh()
	if not data then
		return
	end
	local cost = Rebirths.Cost(data.Rebirths)
	local ready = data.VibeCoin >= cost
	confirming = confirming and ready
	tokensLabel.Text = tokens(data.RebirthTokens)
	multLabel.Text = string.format("ALL COINS x%d > x%d", Rebirths.CoinMult(data.Rebirths), Rebirths.CoinMult(data.Rebirths + 1))
	rewardLabel.Text = string.format("+1 Rebirth Token and the %s monitor", Rebirths.MonitorSkin(data.Rebirths + 1).Name)
	if data.Rebirths + 1 == Swarm.RebirthsNeeded then
		rewardLabel.Text ..= " + AGENT SWARM!"
	elseif data.Rebirths < Swarm.RebirthsNeeded then
		rewardLabel.Text ..= string.format(" (Rebirth %d: Agent Swarm!)", Swarm.RebirthsNeeded)
	else
		local office = nextOffice(data.Rebirths)
		if office and office.Rebirths == data.Rebirths + 1 then
			rewardLabel.Text ..= " + " .. office.Name:upper() .. "!"
		elseif office then
			rewardLabel.Text ..= string.format(" (Rebirth %d: %s!)", office.Rebirths :: number, office.Name)
		end
	end
	rebirthText.Text = if confirming then "SURE? TAP AGAIN!" elseif ready then "REBIRTH NOW!" elseif cost >= 1e9 then string.format("NEED %gB VIBECOIN", cost / 1e9) elseif cost >= 1e6 then string.format("NEED %gM VIBECOIN", cost / 1e6) else string.format("NEED %gK VIBECOIN", cost / 1e3)
	rebirthGradient.Color = UITheme.Button(if confirming then "Reward" elseif ready then "Go" else "Off")

	for _, perk in Rebirths.Perks do
		local card = body:WaitForChild(perk.Id)
		local level = data.TokenPerks[perk.Id]
		local strip = card:WaitForChild("ActionStrip")
		local maxed = level >= perk.MaxLevel;
		(card:WaitForChild("NameLabel") :: TextLabel).Text = string.format("%s %d/%d", perk.Name, level, perk.MaxLevel);
		(card:WaitForChild("PerkLabel") :: TextLabel).Text = perk.Text;
		(strip:WaitForChild("ActionLabel") :: TextLabel).Text = if maxed then "MAX" else tokens(perk.Cost);
		(strip:WaitForChild("UIGradient") :: UIGradient).Color = UITheme.Button(if not maxed and data.RebirthTokens >= perk.Cost then "Go" else "Off")
	end
end

local function ask(remoteName: string, argument: string?): boolean
	if busy then
		return false
	end
	busy = true
	local remote = Remotes:WaitForChild(remoteName) :: RemoteFunction
	local ok, result = pcall(remote.InvokeServer, remote, argument)
	busy = false
	local accepted = ok and typeof(result) == "table" and result.Ok == true
	if accepted then
		playSfx(successSfx)
	else
		playSfx(bumpSfx)
	end
	return accepted
end

rebirthButton.Activated:Connect(function()
	if not data or data.VibeCoin < Rebirths.Cost(data.Rebirths) then
		playSfx(bumpSfx)
		return
	end
	if not confirming then
		playSfx(clickSfx)
		confirming = true
		lastTap = os.clock()
		confirmToken += 1
		local myToken = confirmToken
		refresh()
		task.delay(CONFIRM_SECONDS, function()
			if confirmToken == myToken and confirming then
				confirming = false
				refresh()
			end
		end)
		return
	end
	if os.clock() - lastTap < DOUBLE_TAP_SECONDS then
		lastTap = os.clock() -- so tapping wildly never confirms
		return
	end
	confirmToken += 1
	confirming = false
	local office = nextOffice(data.Rebirths)
	local before = data.Rebirths
	local done = ask("RequestRebirth")
	if done and office and office.Rebirths == before + 1 then
		(hud:WaitForChild("News") :: BindableEvent):Fire(string.format("%s NEW OFFICE: %s! Move in at SHOP > LOOKS", office.Icon, office.Name:upper()))
	end
	if done and not GuiService.ReducedMotionEnabled then
		flash.BackgroundTransparency = 0.25 -- soft, not a full white-out
		TweenService:Create(flash, TweenInfo.new(0.9), { BackgroundTransparency = 1 }):Play()
	end
	refresh()
end)

for _, perk in Rebirths.Perks do
	(body:WaitForChild(perk.Id) :: TextButton).Activated:Connect(function()
		ask("SpendRebirthToken", perk.Id)
	end)
end

(Remotes:WaitForChild("DataChanged") :: RemoteEvent).OnClientEvent:Connect(function(newData: any)
	data = newData
	refresh()
end)

task.spawn(function()
	local getState = Remotes:WaitForChild("GetState") :: RemoteFunction
	while not data do
		local ok, state = pcall(getState.InvokeServer, getState)
		if ok and state then
			data = state.Data
			refresh()
		else
			task.wait(1)
		end
	end
end)
