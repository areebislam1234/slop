--!strict
-- The TRADE window: offers from others, and every swap that would give the player an app they are still missing.
-- Show only: the server checks every swap again.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cards = require(Shared:WaitForChild("Cards"))
local Kit = require(Shared:WaitForChild("UIKit"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local Versions = require(Shared:WaitForChild("Versions"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes") :: any

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local window = hud:WaitForChild("TradeWindow") :: Frame
local list = window:WaitForChild("Body"):WaitForChild("List")
local MAX_SHOWN = 20
local REFRESH_SECONDS = 3

type Swap = { UserId: number, Name: string, Version: any, Give: any, Want: any, TheyNeedIt: boolean }
local byId: { [string]: any } = {}
for _, card in Cards do
	byId[card.Id] = card
end
local busy = false
local shown = "" -- what the window shows now, so it is only rebuilt after a change
local clocks: { { Label: TextLabel, Text: string, EndsAt: number } } = {}

local function appName(versionId: string, cardId: string): string
	local version = Versions.Get(versionId) :: any
	return string.format("%s %s %s", version.Icon, version.Id, byId[cardId].Name)
end

-- For every app the player is missing: who has a spare, and which spare to give for it. Prefers one the other player needs too.
local function findSwaps(data: any, people: { any }): { Swap }
	local swaps: { Swap } = {}
	for _, person in people do
		for _, version in Versions.List do
			for _, want in Cards do
				if Versions.Copies(data, version, want.Id) > 0 or Versions.Copies(person, version, want.Id) < 2 then
					continue
				end
				local best: Swap? = nil
				for _, give in Cards do
					if Versions.CanSwap(data, person, version, give.Id, want.Id) then
						local needed = Versions.Copies(person, version, give.Id) == 0
						if not best or (needed and not best.TheyNeedIt) then
							best = { UserId = person.UserId, Name = person.Name, Version = version, Give = give, Want = want, TheyNeedIt = needed }
						end
					end
				end
				if best then
					table.insert(swaps, best)
				end
			end
		end
	end
	table.sort(swaps, function(a, b)
		if a.TheyNeedIt ~= b.TheyNeedIt then
			return a.TheyNeedIt
		end
		return a.Name .. a.Want.Id < b.Name .. b.Want.Id
	end)
	return swaps
end

local refresh: () -> ()
local function ask(...: any)
	if busy then
		return
	end
	busy = true
	local ok, result = pcall(Remotes.TradeAction.InvokeServer, Remotes.TradeAction, ...)
	busy = false
	Kit.Play(if ok and result.Ok then "ButtonClick" else "LockedBump")
	refresh()
end

local function fill(state: any, data: any)
	local swaps = findSwaps(data, state.People)
	local now = workspace:GetServerTimeNow()
	local waiting = state.OpenUntil > now
	local key = { tostring(waiting), tostring(#state.People) }
	for _, offer in state.Incoming do
		table.insert(key, tostring(offer.Id))
	end
	for _, swap in swaps do
		table.insert(key, swap.UserId .. swap.Version.Id .. swap.Give.Id .. swap.Want.Id)
	end
	local new = table.concat(key, "|")
	if new == shown then
		return
	end
	shown = new
	Kit.Clear(list)
	clocks = {}

	for i, offer in state.Incoming do
		local row = Kit.Row(list, i, {
			Icon = "🤝",
			Title = "You get " .. appName(offer.Version, offer.Give),
			Sub = "",
			Tint = UITheme.Button("Reward"),
			Button = function()
				ask("Accept", offer.Id)
			end,
		})
		Kit.SetButton(row, "SWAP!", "Go")
		table.insert(clocks, { Label = row.Sub, Text = offer.Name .. " gets your spare " .. appName(offer.Version, offer.Want), EndsAt = offer.EndsAt })
	end
	if waiting then
		local row = Kit.Row(list, 50, { Icon = "📨", Title = "Your offer is on its way", Sub = "" })
		table.insert(clocks, { Label = row.Sub, Text = "Waiting for an answer", EndsAt = state.OpenUntil })
	end

	Kit.Section(list, "SWAPS YOU CAN MAKE", 100)
	for i, swap in swaps do
		if i > MAX_SHOWN then
			break
		end
		local row = Kit.Row(list, 100 + i, {
			Icon = swap.Want.Icon,
			Title = "Get " .. appName(swap.Version.Id, swap.Want.Id),
			Sub = string.format("Give %s your spare %s%s", swap.Name, swap.Give.Name, if swap.TheyNeedIt then ". They need it too!" else ""),
			Button = function()
				ask("Offer", swap.UserId, swap.Version.Id, swap.Give.Id, swap.Want.Id)
			end,
		})
		Kit.SetButton(row, "OFFER", if waiting then "Off" else "Go")
	end
	if #swaps == 0 then
		Kit.Row(list, 101, {
			Icon = "👀",
			Title = if #state.People == 0 then "Nobody else is here yet" else "No swaps right now",
			Sub = "Swaps show up when you both have a spare the other can use",
		})
	end
	Kit.Section(list, "HOW IT WORKS", 200)
	Kit.Row(list, 201, { Icon = "⚖️", Title = "Always fair", Sub = "One app for one app, with the same rarity and the same shine" })
	Kit.Row(list, 202, { Icon = "🔒", Title = "Your last one is safe", Sub = "You can only give spares, so you never lose an app from your album" })
end

local function showClocks()
	local now = workspace:GetServerTimeNow()
	for _, clock in clocks do
		clock.Label.Text = string.format("%s  •  %s left", clock.Text, Kit.Clock(math.max(0, clock.EndsAt - now)))
	end
end

function refresh()
	local ok, result = pcall(Remotes.TradeAction.InvokeServer, Remotes.TradeAction, "Get")
	local data = Kit.Data()
	if not ok or not result.Ok or not data then
		return
	end
	hud:SetAttribute("ReadyTrade", #result.State.Incoming > 0)
	if window.Visible then
		fill(result.State, data)
		showClocks()
	end
end

Remotes.TradeNews.OnClientEvent:Connect(function(kind: string, name: string, versionId: string, cardId: string)
	if kind == "Offer" then
		Kit.Play("ButtonClick")
		Kit.News(string.format("🤝 %s offers you %s!", name, appName(versionId, cardId)))
	else
		Kit.Play("UnlockSuccess")
		Kit.News(string.format("🤝 Swapped! You got %s!", appName(versionId, cardId)))
	end
	refresh()
end)
window:GetPropertyChangedSignal("Visible"):Connect(function()
	if window.Visible then
		shown = ""
		refresh()
	end
end)

local seconds = 0
while true do
	task.wait(1)
	seconds += 1
	if window.Visible then
		showClocks()
	end
	if seconds % REFRESH_SECONDS == 0 and (window.Visible or hud:GetAttribute("ReadyTrade")) then
		refresh()
	end
end
