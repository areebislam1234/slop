--!strict
-- The KEEP window: a Keep Ticket (Robux) makes one app stay through every rebirth. Show only: the server decides.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cards = require(Shared:WaitForChild("Cards"))
local Kit = require(Shared:WaitForChild("UIKit"))
local Products = require(Shared:WaitForChild("Products"))
local Rebirths = require(Shared:WaitForChild("Rebirths"))
local UITheme = require(Shared:WaitForChild("UITheme"))

local player = Players.LocalPlayer
local hud = player:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local list = hud:WaitForChild("KeepWindow"):WaitForChild("Body"):WaitForChild("List") :: ScrollingFrame

local SURE_SECONDS = 4
local ticket: Products.Product
for _, product in Products.Products do
	if product.KeepTickets then
		ticket = product
	end
end

local price = if ticket.Id == 0 then "SOON" else "BUY"
local buying: string? = nil -- the app to keep as soon as the ticket arrives
local sure: string? = nil -- a second press uses a ticket on it
local busy = false
local rows: { [string]: Kit.Row } = {}

local top = Kit.Section(list, "", -20_000_000)
local empty = Kit.Row(list, 1, {
	Icon = ticket.Icon,
	Title = "Nothing to keep yet",
	Sub = "Unlock more apps first. The 2 cheapest ones and every app from a pass or lucky drop always stay.",
}).Frame

local function refresh()
	local data = Kit.Data()
	if not data then
		return
	end
	local any = false
	for _, card in Cards do
		local row = rows[card.Id]
		if not row then
			continue
		end
		local can = Rebirths.CanKeep(data, card.Id)
		local owned = data.UnlockedCards[card.Id] == true
		any = any or can
		row.Frame.Visible = owned
		row.Frame.LayoutOrder = if can then -card.UnlockCost else 100 -- the most expensive first, the safe ones last
		row.Sub.Text = if can then "Not kept yet. After a rebirth you can unlock it again." else "Yours through every rebirth"
		if not can then
			Kit.SetButton(row, "KEPT", "Off")
		elseif data.KeepTickets > 0 then
			Kit.SetButton(row, if sure == card.Id then "SURE?" else "KEEP", if sure == card.Id then "Reward" else "Go")
		else
			Kit.SetButton(row, price, if ticket.Id == 0 then "Off" else "Go")
		end
	end
	empty.Visible = not any
	top.Text = if data.KeepTickets > 0 then string.format("%s Your tickets: %d. Pick an app!", ticket.Icon, data.KeepTickets) else "Pick one app to keep through every rebirth. Optional!"
end

local function keep(card: any)
	busy = true
	local result = Kit.Ask("KeepApp", card.Id)
	busy = false
	if result then
		Kit.Celebrate(nil)
		Kit.News(string.format("%s %s %s stays with you forever!", ticket.Icon, card.Icon, card.Name))
	end
end

local function press(card: any)
	local data = Kit.Data()
	if busy or not Rebirths.CanKeep(data, card.Id) then
		Kit.Play("LockedBump")
	elseif data.KeepTickets > 0 then
		if sure == card.Id then
			sure = nil
			keep(card)
			return
		end
		sure = card.Id
		Kit.Play("ButtonClick")
		refresh()
		task.delay(SURE_SECONDS, function()
			if sure == card.Id then
				sure = nil
				refresh()
			end
		end)
	elseif ticket.Id == 0 then
		Kit.Play("LockedBump")
	else
		buying = card.Id
		MarketplaceService:PromptProductPurchase(player, ticket.Id)
	end
end

for _, card in Cards do
	if card.UnlockCost > 0 then
		rows[card.Id] = Kit.Row(list, 0, {
			Icon = card.Icon,
			Title = card.Name,
			Sub = "",
			Tint = (UITheme.Tier(card.Tier)),
			Button = function()
				press(card)
			end,
		})
	end
end

MarketplaceService.PromptProductPurchaseFinished:Connect(function(_userId, productId, bought)
	if productId == ticket.Id and not bought then
		buying = nil
	end
end)

Kit.OnData(function(data)
	local wanted = buying
	if wanted and data.KeepTickets > 0 and not busy then
		buying = nil
		for _, card in Cards do
			if card.Id == wanted and Rebirths.CanKeep(data, wanted) then
				task.spawn(keep, card)
			end
		end
	end
	refresh()
end)

if ticket.Id ~= 0 then
	local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, ticket.Id, Enum.InfoType.Product)
	if ok and info and info.PriceInRobux then
		price = info.PriceInRobux .. " R$"
		refresh()
	end
end
