--!strict
-- Fills in the Shop, Passes and Looks windows. Robux prices come from Roblox; a product without an Id can't be bought yet.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Kit = require(Shared:WaitForChild("UIKit"))
local Looks = require(Shared:WaitForChild("Looks"))
local Products = require(Shared:WaitForChild("Products"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local UITheme = require(Shared:WaitForChild("UITheme"))

local player = Players.LocalPlayer
local hud = player:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local shopList = hud:WaitForChild("ShopWindow"):WaitForChild("Body"):WaitForChild("List")
local passList = hud:WaitForChild("PassesWindow"):WaitForChild("Body"):WaitForChild("List")
local looksList = hud:WaitForChild("LooksWindow"):WaitForChild("Body"):WaitForChild("List")

local refreshers: { (any) -> () } = {}

local function priceText(id: number, kind: Enum.InfoType): string
	local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, id, kind)
	return if ok and info.PriceInRobux then info.PriceInRobux .. " R$" else "BUY"
end

-- Shop: boost time, then codes
Kit.Section(shopList, "2X COINS (time only runs while you play)", 0)
for i, product in Products.Products do
	local row = Kit.Row(shopList, i, {
		Icon = product.Icon,
		Title = product.Name .. (if product.Tag then "  •  " .. product.Tag else ""),
		Sub = product.Text,
		Tint = UITheme.Button("Reward"),
		Button = function()
			if product.Id == 0 then
				Kit.Play("LockedBump")
			else
				MarketplaceService:PromptProductPurchase(player, product.Id)
			end
		end,
	})
	Kit.SetButton(row, "SOON", "Off")
	if product.Id ~= 0 then
		task.spawn(function()
			Kit.SetButton(row, priceText(product.Id, Enum.InfoType.Product), "Go")
		end)
	end
end
Kit.Section(shopList, "GOT A CODE?", 50)
do
	local box = Instance.new("TextBox")
	local busy = false
	local row = Kit.Row(shopList, 51, { Icon = "🎫", Title = "", Sub = "", Button = function()
		if busy or box.Text == "" then
			return
		end
		busy = true
		local result = Kit.Ask("UseCode", box.Text:sub(1, 30))
		busy = false
		if result then
			box.Text = ""
			Kit.Celebrate(result.Reward)
		else
			Kit.News("That code doesn't work, or you already used it.")
		end
	end })
	Kit.SetButton(row, "USE", "Go")
	row.Sub.Visible = false
	box.Position = row.Title.Position + UDim2.fromOffset(0, 9)
	box.Size = UDim2.new(1, -350, 0, 68)
	box.BackgroundColor3 = UITheme.Ink
	box.TextColor3 = UITheme.Text
	box.PlaceholderText = "Type it here"
	box.Text = ""
	box.TextSize = 32
	box.FontFace = UITheme.Font
	box.ClearTextOnFocus = false
	box.ZIndex = 3
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = box
	box.Parent = row.Frame
end

-- Passes
do
	local row = Kit.Row(passList, 0, {
		Icon = "👑",
		Title = "Roblox Premium",
		Sub = "Builds pay 15% more and finish 15% faster, 8 hours of offline coins, and the Golden City",
		Button = function()
			if player.MembershipType ~= Enum.MembershipType.Premium then
				MarketplaceService:PromptPremiumPurchase(player)
			end
		end,
	})
	table.insert(refreshers, function(data)
		Kit.SetButton(row, if data.Premium then "ACTIVE" else "LOOK", if data.Premium then "Off" else "Go")
	end)
end
for i, pass in Products.Passes do
	local price = "SOON"
	local row = Kit.Row(passList, i, { Icon = pass.Icon, Title = pass.Name, Sub = pass.Text, Button = function()
		if pass.Id == 0 or Kit.Data().Passes[pass.Key] then
			Kit.Play("LockedBump")
		else
			MarketplaceService:PromptGamePassPurchase(player, pass.Id)
		end
	end })
	local function refresh(data: any)
		local owned = data and data.Passes[pass.Key]
		Kit.SetButton(row, if owned then "YOURS" else price, if owned or pass.Id == 0 then "Off" else "Go")
	end
	table.insert(refreshers, refresh)
	if pass.Id ~= 0 then
		task.spawn(function()
			price = priceText(pass.Id, Enum.InfoType.GamePass)
			refresh(Kit.Data())
		end)
	end
end
do
	local note = Kit.Text(passList, "Everything here is optional. The whole game is free to play.", 26, UITheme.Muted)
	note.Size = UDim2.new(1, 0, 0, 40)
	note.LayoutOrder = 100
end

-- Looks
local SECTIONS = { City = { Order = 0, Title = "YOUR CITY" }, Mug = { Order = 50, Title = "YOUR MUG" } }
for _, section in SECTIONS do
	Kit.Section(looksList, section.Title, section.Order)
end
for i, look in Looks.List do
	local keys = {}
	for k, color in look.Colors do
		table.insert(keys, ColorSequenceKeypoint.new((k - 1) / math.max(1, #look.Colors - 1), color))
	end
	local row = Kit.Row(looksList, SECTIONS[look.Kind].Order + i, {
		Icon = look.Icon,
		Title = look.Name,
		Sub = "",
		Tint = if #keys > 1 then ColorSequence.new(keys) else ColorSequence.new(look.Colors[1]),
		Button = function()
			local owned = Looks.Owns(Kit.Data(), look)
			if Kit.Ask("UseLook", look.Id) then
				Kit.Play(if owned then "ButtonClick" else "UnlockSuccess")
			end
		end,
	})
	table.insert(refreshers, function(data)
		local owned = Looks.Owns(data, look)
		local on = data.EquippedLooks[look.Kind] == look.Id
		row.Sub.Text = if owned then "It's yours" elseif look.From then "Earn it: " .. look.From else "Costs VibeCoin"
		if on then
			Kit.SetButton(row, "ON", "Off")
		elseif owned then
			Kit.SetButton(row, "USE", "Go")
		elseif look.Cost then
			Kit.SetButton(row, Rewards.Short(look.Cost), if data.VibeCoin >= look.Cost then "Reward" else "Off")
		else
			Kit.SetButton(row, "🔒", "Off")
		end
	end)
end

Kit.OnData(function(data)
	for _, refresh in refreshers do
		refresh(data)
	end
end)
