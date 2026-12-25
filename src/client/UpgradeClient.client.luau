--!strict
-- The Upgrades window: spend VibeCoin on faster builds, bigger payouts and a better desk. Show only: the server decides everything.
-- TycoonClient opens and closes it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Kit = require(Shared:WaitForChild("UIKit"))
local HudMoves = require(Shared:WaitForChild("HudMoves"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local buyUpgrade = Remotes:WaitForChild("BuyUpgrade") :: RemoteFunction

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: SurfaceGui
local body = hud:WaitForChild("UpgradesWindow"):WaitForChild("Body")
local readyDot = hud:WaitForChild("SideLeft"):WaitForChild("UpgradesButton"):WaitForChild("ReadyDot") :: Frame

local WHAT_IT_DOES: { [string]: string } = {
	BuildSpeed = "⏱️",
	CoinMult = "💰",
	DeskTier = "📱",
}

local function formatPrice(amount: number): string
	if amount >= 1_000_000 then
		return string.format("%.4gM", amount / 1_000_000)
	end
	return string.format("%gK", amount / 1_000)
end

local latest: any = nil

local function refresh(data: any)
	latest = data
	local anyReady = false
	for _, upgrade in Upgrades.List do
		local card = body:WaitForChild(upgrade.Id)
		local level = data.Upgrades[upgrade.Key]
		local maxed = level >= upgrade.MaxLevel
		local ready = not maxed and data.VibeCoin >= Upgrades.Cost(upgrade.Id, level)
		anyReady = anyReady or ready

		local bar = card:WaitForChild("LevelBar")
		local strip = card:WaitForChild("ActionStrip")
		local effect = Upgrades.Effect(upgrade.Id, level)
		if not maxed then
			effect ..= " > " .. Upgrades.Effect(upgrade.Id, level + 1)
		end
		(card:WaitForChild("NameLabel") :: TextLabel).Text = if upgrade.Id == "DeskTier" then Upgrades.DeskName(level) else upgrade.Name;
		(card:WaitForChild("PerkLabel") :: TextLabel).Text = WHAT_IT_DOES[upgrade.Id] .. " " .. effect;
		(bar:WaitForChild("Amount") :: TextLabel).Text = level .. " / " .. upgrade.MaxLevel
		TweenService:Create(bar:WaitForChild("Fill") :: Frame, TweenInfo.new(0.3), { Size = UDim2.fromScale(level / upgrade.MaxLevel, 1) }):Play();
		(strip:WaitForChild("ActionLabel") :: TextLabel).Text = if maxed then "MAX" else formatPrice(Upgrades.Cost(upgrade.Id, level));
		(strip:WaitForChild("UIGradient") :: UIGradient).Color = UITheme.Button(if ready then "Reward" else "Off")
	end
	readyDot.Visible = anyReady
end

local busy = false
for _, upgrade in Upgrades.List do
	local card = body:WaitForChild(upgrade.Id) :: TextButton
	local stroke = card:WaitForChild("UIStroke") :: UIStroke
	card.Activated:Connect(function()
		if busy then
			return
		end
		busy = true
		local level = if latest then latest.Upgrades[upgrade.Key] else 0
		local ok, result = pcall(buyUpgrade.InvokeServer, buyUpgrade, upgrade.Id)
		busy = false
		local bought = ok and result.Ok
		if bought then
			local name = if upgrade.Id == "DeskTier" then Upgrades.DeskName(level + 1) else string.format("%s LEVEL %d", upgrade.Name, level + 1)
			Kit.Win(string.format("⬆️ %s! %s %s", name, WHAT_IT_DOES[upgrade.Id], Upgrades.Effect(upgrade.Id, level + 1)), card)
			HudMoves.Upgrade(upgrade.Id)
		else
			Kit.Refuse(if ok then result.Reason else nil, if level < upgrade.MaxLevel then Upgrades.Cost(upgrade.Id, level) else nil)
		end
		stroke.Color = if bought then UITheme.Good else UITheme.Bad
		TweenService:Create(stroke, TweenInfo.new(0.5), { Color = UITheme.Edge }):Play()
	end)
end

(Remotes:WaitForChild("DataChanged") :: RemoteEvent).OnClientEvent:Connect(refresh)

task.spawn(function()
	local getState = Remotes:WaitForChild("GetState") :: RemoteFunction
	while true do
		local ok, state = pcall(getState.InvokeServer, getState)
		if ok and state then
			refresh(state.Data)
			return
		end
		task.wait(1)
	end
end)
