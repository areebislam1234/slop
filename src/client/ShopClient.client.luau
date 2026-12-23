--!strict
-- Fills in the Shop, Passes and Looks windows. Robux prices come from Roblox; a product without an Id can't be bought yet.
-- Shows honest unit-value comparisons (coins/R$, min/R$, apps/R$) calculated directly from real prices.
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

local function formatCommas(amount: number): string
	local rounded = math.floor(amount + 0.5)
	local digits = tostring(math.abs(rounded))
	local formatted = string.reverse(digits):gsub("(%d%d%d)", "%1,")
	formatted = string.reverse(formatted):gsub("^,", "")
	return (if rounded < 0 then "-" else "") .. formatted
end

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

-- Real baseline unit rates from Products (recomputed if live Roblox prices differ).
local coinPrices: { [string]: number } = {}
local boostPrices: { [string]: number } = {}
local coinEntries: { { Product: Products.Product, Row: Kit.Row } } = {}
local boostEntries: { { Product: Products.Product, Row: Kit.Row } } = {}
local baseCoinProduct: Products.Product? = nil
local baseBoostProduct: Products.Product? = nil

for _, product in Products.Products do
	if product.Coins then
		coinPrices[product.Key] = product.Price
		if not baseCoinProduct or (product.Coins / product.Price) < (baseCoinProduct.Coins :: number / baseCoinProduct.Price) then
			baseCoinProduct = product
		end
	elseif product.BoostSeconds then
		boostPrices[product.Key] = product.Price
		if not baseBoostProduct or (product.BoostSeconds / product.Price) < (baseBoostProduct.BoostSeconds :: number / baseBoostProduct.Price) then
			baseBoostProduct = product
		end
	end
end

local function bonusLabel(ratio: number): string
	if ratio >= 1.95 then
		return string.format("%.1f× more!", ratio)
	elseif ratio >= 1.05 then
		return string.format("+%d%% more", math.floor((ratio - 1) * 100 + 0.5))
	end
	return "Starter rate"
end

local function refreshCoinComparisons()
	if not baseCoinProduct then
		return
	end
	local basePrice = coinPrices[baseCoinProduct.Key] or baseCoinProduct.Price
	local baseRate = (baseCoinProduct.Coins :: number) / math.max(1, basePrice)
	for _, entry in coinEntries do
		local p = entry.Product
		local price = coinPrices[p.Key] or p.Price
		local rate = (p.Coins :: number) / math.max(1, price)
		local ratio = rate / math.max(0.01, baseRate)
		local priceTag = if p.Id == 0 then string.format("~%d R$", price) else string.format("%d R$", price)
		entry.Row.Sub.Text = string.format("%s • %s/R$ (%s) • %s", p.Text, formatCommas(rate), bonusLabel(ratio), priceTag)
		local style: "Best" | "Good" | "Base" = if p.Tag == "BEST VALUE" then "Best" elseif ratio >= 1.5 then "Good" else "Base"
		highlightRow(entry.Row, style)
	end
end

local function refreshBoostComparisons()
	if not baseBoostProduct then
		return
	end
	local basePrice = boostPrices[baseBoostProduct.Key] or baseBoostProduct.Price
	local baseRate = ((baseBoostProduct.BoostSeconds :: number) / 60) / math.max(1, basePrice)
	for _, entry in boostEntries do
		local p = entry.Product
		local price = boostPrices[p.Key] or p.Price
		local mins = (p.BoostSeconds :: number) / 60
		local rate = mins / math.max(1, price)
		local ratio = rate / math.max(0.01, baseRate)
		local priceTag = if p.Id == 0 then string.format("~%d R$", price) else string.format("%d R$", price)
		entry.Row.Sub.Text = string.format("%s • %.2f min/R$ (%s) • %s", p.Text, rate, bonusLabel(ratio), priceTag)
		local style: "Best" | "Good" | "Base" = if p.Tag == "BEST VALUE" then "Best" elseif ratio >= 1.2 then "Good" else "Base"
		highlightRow(entry.Row, style)
	end
end

-- Shop: value overview, VibeCoin packs, boost time, then codes
local tipBanner = Kit.Row(shopList, -1, {
	Icon = "💡",
	Title = "Compare & Save (Optional!)",
	Sub = "Bigger packs give way more per Robux — up to 5.1× VibeCoin & +41% boost time. Always fixed, never random.",
	Tint = UITheme.Header("Choose"),
})
highlightRow(tipBanner, "Good")

Kit.Section(shopList, "VIBECOIN PACKS", 0)
Kit.Section(shopList, "2X COINS (time only runs while you play)", 20)
Kit.Section(shopList, "SPECIAL", 30)
for i, product in Products.Products do
	local isBest = product.Tag == "BEST VALUE"
	local title = product.Name .. (if isBest then "  ★ BEST VALUE" elseif product.Tag then "  •  " .. product.Tag else "")
	local row = Kit.Row(shopList, if product.Coins then i elseif product.BoostSeconds then 20 + i else 30 + i, {
		Icon = product.Icon,
		Title = title,
		Sub = product.Text,
		Tint = if isBest then UITheme.Header("Reward") else UITheme.Button("Reward"),
		Button = function()
			if product.KeepTickets then
				hud.OpenWindow:Fire("Keep") -- pick the app first
			elseif product.Id == 0 then
				Kit.Play("LockedBump")
			else
				MarketplaceService:PromptProductPurchase(player, product.Id)
			end
		end,
	})
	if product.Coins then
		table.insert(coinEntries, { Product = product, Row = row })
	elseif product.BoostSeconds then
		table.insert(boostEntries, { Product = product, Row = row })
	end
	if not product.Coins and not product.BoostSeconds then
		row.Sub.Text = string.format("%s • ~%d R$", product.Text, product.Price)
	end
	if product.KeepTickets then
		Kit.SetButton(row, "PICK", "Go")
		continue
	end
	Kit.SetButton(row, "SOON", "Off")
	if product.Id ~= 0 then
		task.spawn(function()
			local livePrice = fetchLivePrice(product.Id, Enum.InfoType.Product)
			if livePrice then
				if product.Coins then
					coinPrices[product.Key] = livePrice
					refreshCoinComparisons()
				elseif product.BoostSeconds then
					boostPrices[product.Key] = livePrice
					refreshBoostComparisons()
				else
					row.Sub.Text = string.format("%s • %d R$", product.Text, livePrice)
				end
			end
			local btnLabel = if livePrice then livePrice .. " R$" else "BUY"
			Kit.SetButton(row, btnLabel, if isBest then "Reward" else "Go")
		end)
	end
end
refreshCoinComparisons()
refreshBoostComparisons()

Kit.Section(shopList, "GOT A CODE?", 60)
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

-- Passes: highlight best bundle value honestly and keep Free vs Paid clear
local passTip = Kit.Row(passList, -1, {
	Icon = "✨",
	Title = "Forever Passes (Optional!)",
	Sub = "Bought once, kept forever. Everything stays playable for free — helpers just save time.",
	Tint = UITheme.Header("Choose"),
})
highlightRow(passTip, "Good")

do
	local row = Kit.Row(passList, 0, {
		Icon = "👑",
		Title = "Roblox Plus",
		Sub = "Builds pay 15% more and finish 15% faster, 8 hours of offline coins, and the Golden City",
		Tint = UITheme.Button("Reward"),
		Button = function()
			if not Kit.Data().Premium then
				MarketplaceService:PromptRobloxSubscriptionPurchase(player)
			end
		end,
	})
	highlightRow(row, "Good")
	table.insert(refreshers, function(data)
		Kit.SetButton(row, if data.Premium then "ACTIVE" else "LOOK", if data.Premium then "Off" else "Go")
	end)
end

for i, pass in Products.Passes do
	local livePriceNum = pass.Price
	local price = "SOON"
	local isBundle = pass.Key == "Pro" or pass.Key == "Max" or pass.Key == "Starter"
	local isBestPass = pass.Key == "Pro" -- 6 permanent apps incl. Epics at 20 R$ (~3.3 R$/app)
	local title = pass.Name .. (if isBestPass then "  ★ BEST PER APP" elseif pass.Key == "Starter" then "  •  STARTER PICK" elseif pass.Key == "Max" then "  •  14 APPS" else "")

	local function subText(p: number): string
		local pTag = if pass.Id == 0 then string.format("~%d R$", p) else string.format("%d R$", p)
		if pass.Cards and #pass.Cards > 1 then
			return string.format("%s • %.1f R$/app • %s", pass.Text, p / #pass.Cards, pTag)
		end
		return string.format("%s • %s", pass.Text, pTag)
	end

	local row = Kit.Row(passList, i, {
		Icon = pass.Icon,
		Title = title,
		Sub = subText(livePriceNum),
		Tint = if isBestPass or pass.Key == "Max" then UITheme.Header("Reward") elseif isBundle then UITheme.Button("Reward") else nil,
		Button = function()
			if pass.Id == 0 or Kit.Data().Passes[pass.Key] then
				Kit.Play("LockedBump")
			else
				MarketplaceService:PromptGamePassPurchase(player, pass.Id)
			end
		end,
	})
	if isBestPass or pass.Key == "Max" then
		highlightRow(row, "Best")
	elseif pass.Key == "Starter" then
		highlightRow(row, "Good")
	end

	local function refresh(data: any)
		local owned = data and data.Passes[pass.Key]
		row.Sub.Text = subText(livePriceNum)
		Kit.SetButton(row, if owned then "YOURS" else price, if owned or pass.Id == 0 then "Off" elseif isBestPass or pass.Key == "Max" then "Reward" else "Go")
	end
	table.insert(refreshers, refresh)
	if pass.Id ~= 0 then
		task.spawn(function()
			local fetched = fetchLivePrice(pass.Id, Enum.InfoType.GamePass)
			if fetched then
				livePriceNum = fetched
				price = fetched .. " R$"
			else
				price = "BUY"
			end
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
