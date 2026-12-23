--!strict
-- The TRADE window. Page one: offers from others and the players here. Page two: pick your spares and theirs, then send the offer. Picking nothing of theirs makes it a gift.
-- Show only: the server checks every trade again.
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
local body = window:WaitForChild("Body") :: Frame
local list = body:WaitForChild("List") :: ScrollingFrame
local REFRESH_SECONDS = 3
local OFFER_HEIGHT = 160
local SLIM_HEIGHT = 66 -- rows on page two, so more fit
local BAR_HEIGHT = 112 -- the offer at the bottom of page two

type Picked = { [string]: boolean }
local names: { [string]: string } = {}
for _, card in Cards do
	names[card.Id] = card.Name
end
local busy = false
local partner: any = nil -- set on page two
local shown = "" -- what page one shows now, so it is only rebuilt after a change
local clocks: { { Label: TextLabel, Text: string, EndsAt: number } } = {}
local offerBar: Kit.Row? = nil

local function itemName(item: string): string
	local version, cardId = Versions.Read(item)
	return string.format("%s %s", (version :: any).Icon, names[cardId :: string])
end
local function itemNames(items: { string }): string
	local texts = {}
	for _, item in items do
		table.insert(texts, itemName(item))
	end
	return table.concat(texts, ", ")
end

-- Everything this player could give away, best version first.
local function sparesOf(data: any): { string }
	local spares = {}
	for _, version in Versions.List do
		for i = #Cards, 1, -1 do
			if Versions.Copies(data, version, Cards[i].Id) >= 2 then
				table.insert(spares, Versions.Item(version, Cards[i].Id))
			end
		end
	end
	return spares
end
local function has(data: any, item: string): boolean
	local version, cardId = Versions.Read(item)
	return Versions.Copies(data, version :: any, cardId :: string) > 0
end

local function slim(row: Kit.Row)
	row.Frame.Size = UDim2.new(1, 0, 0, SLIM_HEIGHT);
	(row.Icon.Parent :: Frame).Size = UDim2.fromOffset(50, 50)
	row.Title.Position = UDim2.new(0, 84, 0.5, -17)
	row.Sub.Visible = false
	if row.Button then
		row.Button.Size = UDim2.fromOffset(170, 52)
	end
end

local refresh: () -> ()
local function ask(...: any): boolean
	if busy then
		return false
	end
	busy = true
	local ok, result = pcall(Remotes.TradeAction.InvokeServer, Remotes.TradeAction, ...)
	busy = false
	local done = ok and result.Ok
	Kit.Play(if done then "ButtonClick" else "LockedBump")
	if ok and result.Reason == "NoSpare" then
		Kit.News("Someone has no spare left for that trade")
	end
	return done
end

local function closePage()
	partner = nil
	shown = ""
	if offerBar then
		offerBar.Frame:Destroy()
		offerBar = nil
	end
	list.Size = UDim2.fromScale(1, 1)
	list.CanvasPosition = Vector2.zero
end

local function openPage(person: any)
	closePage()
	partner = person
	clocks = {}
	Kit.Clear(list)
	list.Size = UDim2.new(1, 0, 1, -BAR_HEIGHT)
	local mine, theirs: Picked, Picked = {}, {}
	local data = Kit.Data()
	local bar: Kit.Row
	local sure = false

	local function chosen(picked: Picked): { string }
		local items = {}
		for item in picked do
			table.insert(items, item)
		end
		return items
	end
	local function showOffer()
		local give, get = chosen(mine), chosen(theirs)
		local ready = #give > 0
		local gift = ready and #get == 0
		local unfair = ready and Versions.IsUnfair(give, get)
		sure = false
		bar.Title.Text = if gift then "🎁 A gift: you get nothing back" elseif unfair then "⚠️ You give much more than you get!" else "Pick up to 4 from each side"
		bar.Title.TextColor3 = if unfair then UITheme.Gold else UITheme.Text
		bar.Sub.Text = string.format("You give: %s\nYou get: %s", if #give > 0 then itemNames(give) else "nothing yet", if #get > 0 then itemNames(get) else "nothing yet")
		Kit.SetButton(bar, if gift then "GIVE" else "OFFER", if not ready then "Off" elseif unfair then "Reward" else "Go")
	end

	bar = Kit.Row(body, 0, {
		Icon = "🤝",
		Title = "",
		Sub = "",
		Tint = UITheme.Button("Reward"),
		Button = function()
			local give, get = chosen(mine), chosen(theirs)
			if #give == 0 then
				Kit.Play("LockedBump")
			elseif Versions.IsUnfair(give, get) and not sure then
				sure = true
				Kit.Play("LockedBump")
				Kit.SetButton(bar, "SURE?", "Stop")
			elseif ask("Offer", person.UserId, give, get) then
				closePage()
				refresh()
			end
		end,
	})
	bar.Frame.AnchorPoint = Vector2.new(0, 1)
	bar.Frame.Position = UDim2.fromScale(0, 1)
	offerBar = bar

	local back = Kit.Row(list, 0, { Icon = "🙂", Title = "Trading with " .. person.Name, Sub = "", Button = function()
		Kit.Play("ButtonClick")
		closePage()
		refresh()
	end })
	Kit.SetButton(back, "BACK", "Reward")
	slim(back)

	local function side(title: string, order: number, spares: { string }, other: any, need: string, picked: Picked)
		Kit.Section(list, title, order)
		for i, item in spares do
			local version, cardId = Versions.Read(item)
			local row: Kit.Row
			row = Kit.Row(list, order + i, {
				Icon = (version :: any).Icon,
				Title = (version :: any).Id .. " " .. names[cardId :: string] .. (if has(other, item) then "" else need),
				Sub = "",
				Button = function()
					if not picked[item] and #chosen(picked) >= Versions.TradeItems then
						Kit.Play("LockedBump")
						return
					end
					picked[item] = if picked[item] then nil else true
					Kit.Play("ButtonClick")
					Kit.SetButton(row, if picked[item] then "PICKED" else "PICK", if picked[item] then "Go" else "Off")
					showOffer()
				end,
			})
			Kit.SetButton(row, "PICK", "Off")
			slim(row)
		end
		if #spares == 0 then
			Kit.Row(list, order + 1, { Icon = "👀", Title = "No spares yet", Sub = "A second copy of a Shiny or Rainbow app is a spare" })
		end
	end
	side("THEIR SPARES", 100, sparesOf(person), data, "  •  NEW!", theirs)
	side("YOUR SPARES", 200, sparesOf(data), person, "  •  They need it!", mine)
	showOffer()
end

local function fill(state: any)
	local waiting = state.OpenUntil > workspace:GetServerTimeNow()
	local key = { tostring(waiting) }
	for _, offer in state.Incoming do
		table.insert(key, tostring(offer.Id))
	end
	for _, person in state.People do
		table.insert(key, person.UserId .. "=" .. #sparesOf(person))
	end
	local canTrade = #sparesOf(Kit.Data()) > 0 and not waiting
	table.insert(key, tostring(canTrade))
	local new = table.concat(key, "|")
	if new == shown then
		return
	end
	shown = new
	Kit.Clear(list)
	clocks = {}

	for i, offer in state.Incoming do
		local unfair = Versions.IsUnfair(offer.Want, offer.Give)
		local gift = #offer.Want == 0
		local sure = false
		local row: Kit.Row
		row = Kit.Row(list, i, {
			Icon = if gift then "🎁" elseif unfair then "⚠️" else "🤝",
			Title = "",
			Sub = string.format("You get: %s\nYou give: %s%s", itemNames(offer.Give), if gift then "nothing, it's free" else itemNames(offer.Want), if unfair then "\nCareful: you give much more than you get!" else ""),
			Tint = UITheme.Button("Reward"),
			Button = function()
				if unfair and not sure then
					sure = true
					Kit.Play("LockedBump")
					Kit.SetButton(row, "SURE?", "Stop")
				else
					ask("Accept", offer.Id)
					refresh()
				end
			end,
		})
		row.Frame.Size = UDim2.new(1, 0, 0, OFFER_HEIGHT)
		row.Sub.Size = UDim2.new(row.Sub.Size.X, UDim.new(0, OFFER_HEIGHT - 54))
		Kit.SetButton(row, if gift then "TAKE IT!" else "SWAP!", if unfair then "Reward" else "Go")
		table.insert(clocks, { Label = row.Title, Text = offer.Name .. (if gift then " has a gift for you" else " wants to trade"), EndsAt = offer.EndsAt })
	end
	if waiting then
		local row = Kit.Row(list, 50, { Icon = "📨", Title = "Your offer is on its way", Sub = "" })
		table.insert(clocks, { Label = row.Sub, Text = "Waiting for an answer", EndsAt = state.OpenUntil })
	end

	Kit.Section(list, "PLAYERS HERE", 100)
	for i, person in state.People do
		local spares = #sparesOf(person)
		local row = Kit.Row(list, 100 + i, {
			Icon = "🙂",
			Title = person.Name,
			Sub = if spares == 1 then "1 spare to trade" else spares .. " spares to trade",
			Button = function()
				Kit.Play("ButtonClick")
				openPage(person)
			end,
		})
		Kit.SetButton(row, "TRADE", if canTrade then "Go" else "Off")
	end
	if #state.People == 0 then
		Kit.Row(list, 101, { Icon = "👀", Title = "Nobody else is here yet", Sub = "Invite a friend to swap Shiny and Rainbow apps" })
	end
	Kit.Section(list, "HOW IT WORKS", 200)
	Kit.Row(list, 201, { Icon = "🔄", Title = "Swap spares, or give them away", Sub = "Up to 4 apps from each side. Look closely first: it can't be undone" })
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
	if not ok or not result.Ok or not Kit.Data() then
		return
	end
	hud:SetAttribute("ReadyTrade", #result.State.Incoming > 0)
	if not window.Visible then
		return
	end
	if partner then
		for _, person in result.State.People do
			if person.UserId == partner.UserId then
				return -- still here, so leave the picks alone
			end
		end
		closePage()
		Kit.News("They left the game")
	end
	fill(result.State)
	showClocks()
end

Remotes.TradeNews.OnClientEvent:Connect(function(kind: string, name: string, items: { string }, gift: boolean?)
	if kind == "Offer" then
		Kit.Play("ButtonClick")
		Kit.News(string.format(if gift then "🎁 %s has a gift for you! See TRADE." else "🤝 %s wants to trade! See TRADE.", name))
	else
		Kit.Play("UnlockSuccess")
		Kit.News(if #items == 0 then "🎁 " .. name .. " took your gift. So kind!" else "You got " .. itemNames(items) .. "!")
	end
	refresh()
end)
window:GetPropertyChangedSignal("Visible"):Connect(function()
	closePage()
	if window.Visible then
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
