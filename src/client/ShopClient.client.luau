--!strict
-- Fills in the Shop, Passes and Looks windows. Robux prices come from Roblox; a product without an Id can't be bought yet.
-- Show, don't tell: a name and a few chips. The price is only on the button.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Kit = require(Shared:WaitForChild("UIKit"))
local Looks = require(Shared:WaitForChild("Looks"))
local PetView = require(Shared:WaitForChild("PetView"))
local Products = require(Shared:WaitForChild("Products"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local UITheme = require(Shared:WaitForChild("UITheme"))

local player = Players.LocalPlayer
local hud = player:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local shopList = hud:WaitForChild("ShopWindow"):WaitForChild("Body"):WaitForChild("List")
local passList = hud:WaitForChild("PassesWindow"):WaitForChild("Body"):WaitForChild("List")
local looksList = hud:WaitForChild("LooksWindow"):WaitForChild("Body"):WaitForChild("List")

local refreshers: { (any) -> () } = {}

local function fetchLivePrice(id: number, kind: Enum.InfoType): number?
	local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, id, kind)
	if ok and info and typeof(info.PriceInRobux) == "number" and info.PriceInRobux > 0 then
		return info.PriceInRobux
	end
	return nil
end

local function highlightRow(row: Kit.Row, style: "Best" | "Good" | "Base")
	local stroke = row.Frame:FindFirstChildOfClass("UIStroke")
	if not stroke then
		return
	end
	local oldNeon = stroke:FindFirstChild("Neon")
	if oldNeon then
		oldNeon:Destroy()
	end
	if style == "Best" then
		stroke.Color = Color3.new(1, 1, 1)
		stroke.Thickness = 3.5
		local g = Instance.new("UIGradient")
		g.Name = "Neon" -- HudJuice spins this automatically
		g.Color = UITheme.NeonEdge
		g.Parent = stroke
		row.Title.TextColor3 = UITheme.Gold
		row.Sub.TextColor3 = UITheme.Text
	elseif style == "Good" then
		stroke.Color = UITheme.Gold
		stroke.Thickness = 2.5
		row.Sub.TextColor3 = UITheme.Text
	else
		stroke.Color = UITheme.Edge
		stroke.Thickness = 2
	end
end

-- Shop: VibeCoin packs, boost time, then codes
Kit.Section(shopList, "VIBECOIN PACKS", 0)
Kit.Section(shopList, "2X COINS (while you play)", 20)
Kit.Section(shopList, "SPECIAL", 30)
for i, product in Products.Products do
	local isBest = product.Tag == "BEST VALUE"
	local row = Kit.Row(shopList, if product.Coins then i elseif product.BoostSeconds then 20 + i else 30 + i, {
		Icon = product.Icon,
		Title = product.Name,
		Sub = "",
		Tint = if isBest then UITheme.Header("Reward") else UITheme.Button("Reward"),
		Button = function()
			Kit.Track("Want", product.Key)
			if product.KeepTickets then
				hud.OpenWindow:Fire("Keep") -- pick the app first
			elseif product.Id == 0 then
				Kit.Refuse("SoldOut")
			else
				MarketplaceService:PromptProductPurchase(player, product.Id)
			end
		end,
	})
	local chips = table.clone(product.Chips)
	if product.Tag then
		table.insert(chips, "*★ " .. product.Tag)
	end
	Kit.Chips(row, chips)
	if isBest then
		highlightRow(row, "Best")
	end
	if product.KeepTickets then
		Kit.SetButton(row, "PICK", "Go")
		continue
	end
	Kit.SetButton(row, product.Price .. " R$", "Off")
	if product.Id ~= 0 then
		task.spawn(function()
			local livePrice = fetchLivePrice(product.Id, Enum.InfoType.Product)
			Kit.SetButton(row, if livePrice then livePrice .. " R$" else "BUY", if isBest then "Reward" else "Go")
		end)
	end
end

Kit.Section(shopList, "CODE", 60)
do
	local box = Instance.new("TextBox")
	local busy = false
	local row = Kit.Row(shopList, 61, { Icon = "🎫", Title = "", Sub = "", Button = function()
		if busy or box.Text == "" then
			return
		end
		busy = true
		local result = Kit.Ask("UseCode", box.Text:sub(1, 30))
		busy = false
		if result then
			box.Text = ""
			Kit.Celebrate(result.Reward)
		end
	end })
	Kit.SetButton(row, "USE", "Go")
	row.Sub.Visible = false
	box.Position = UDim2.fromOffset(106, 18)
	box.Size = UDim2.new(1, -350, 0, 68)
	box.BackgroundColor3 = UITheme.Ink
	box.TextColor3 = UITheme.Text
	box.PlaceholderText = "..."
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
		Title = "Roblox Plus",
		Sub = "",
		Tint = UITheme.Button("Reward"),
		Button = function()
			if not Kit.Data().Premium then
				MarketplaceService:PromptRobloxSubscriptionPurchase(player)
			end
		end,
	})
	Kit.Chips(row, { "+💰 +15%", "+⏱️ -15%", "🏆 Golden City" })
	highlightRow(row, "Good")
	table.insert(refreshers, function(data)
		Kit.SetButton(row, if data.Premium then "ACTIVE" else "LOOK", if data.Premium then "Off" else "Go")
	end)
end

local PET_TILE = ColorSequence.new(Color3.fromRGB(104, 62, 190), Color3.fromRGB(44, 24, 98)) -- dark, so the pets stand out
for i, pass in Products.Passes do
	local price = pass.Price .. " R$"
	local isBundle = pass.Key == "Pro" or pass.Key == "Max" or pass.Key == "Starter"
	local isBestPass = pass.Key == "Pro" -- the most apps for the price

	local row = Kit.Row(passList, i, {
		Icon = pass.Icon,
		Title = pass.Name,
		Sub = "",
		Tint = if isBestPass or pass.Key == "Max" then UITheme.Header("Reward") elseif isBundle then UITheme.Button("Reward") elseif pass.PetId then PET_TILE else nil,
		Button = function()
			if Kit.Data().Passes[pass.Key] then
				Kit.Refuse("AlreadyOwned")
				return
			end
			Kit.Track("Want", pass.Key)
			if pass.Id == 0 then
				Kit.Refuse("SoldOut")
			else
				MarketplaceService:PromptGamePassPurchase(player, pass.Id)
			end
		end,
	})
	if pass.PetId then -- the real pet instead of an emoji
		row.Icon.Visible = false
		PetView.Show(row.Icon.Parent :: GuiObject, pass.PetId)
	end
	local chips = table.clone(pass.Chips)
	if isBestPass then
		table.insert(chips, "*★ BEST VALUE")
	end
	Kit.Chips(row, chips)
	if isBestPass or pass.Key == "Max" then
		highlightRow(row, "Best")
	elseif pass.Key == "Starter" then
		highlightRow(row, "Good")
	end

	local function refresh(data: any)
		local owned = data and data.Passes[pass.Key]
		Kit.SetButton(row, if owned then "YOURS" else price, if owned or pass.Id == 0 then "Off" elseif isBestPass or pass.Key == "Max" then "Reward" else "Go")
	end
	table.insert(refreshers, refresh)
	if pass.Id ~= 0 then
		task.spawn(function()
			local fetched = fetchLivePrice(pass.Id, Enum.InfoType.GamePass)
			price = if fetched then fetched .. " R$" else "BUY"
			refresh(Kit.Data())
		end)
	end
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
	local row: Kit.Row
	row = Kit.Row(looksList, SECTIONS[look.Kind].Order + i, {
		Icon = look.Icon,
		Title = look.Name,
		Sub = "",
		Tint = if #keys > 1 then ColorSequence.new(keys) else ColorSequence.new(look.Colors[1]),
		Button = function()
			local owned = Looks.Owns(Kit.Data(), look)
			if not owned and look.Cost and Kit.Data().VibeCoin < look.Cost then
				Kit.Refuse("NotEnoughVibeCoin", look.Cost)
			elseif Kit.Ask("UseLook", look.Id) then
				if owned then
					Kit.Play("ButtonClick")
					Kit.News(string.format("%s %s is on!", look.Icon, look.Name))
				else
					Kit.Win(string.format("%s %s IS YOURS!", look.Icon, look.Name:upper()), row.Frame)
				end
			end
		end,
	})
	table.insert(refreshers, function(data)
		local owned = Looks.Owns(data, look)
		local on = data.EquippedLooks[look.Kind] == look.Id
		Kit.Chips(row, if look.From and not owned then { look.From } else {})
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

-- Something bought with Robux has arrived. The server fires this once it is in the save.
(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PurchaseArrived") :: RemoteEvent).OnClientEvent:Connect(function(key: string)
	for _, list in { Products.Products, Products.Passes } :: { { any } } do
		for _, item in list do
			if item.Key == key then
				Kit.Win(string.format("💖 THANK YOU! %s %s is yours now!", item.Icon, item.Name))
				if item.Coins then
					hud.PayCoins:Fire(item.Coins)
				end
			end
		end
	end
end)

Kit.OnData(function(data)
	for _, refresh in refreshers do
		refresh(data)
	end
end)
