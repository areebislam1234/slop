--!strict
-- Delivers what players buy with Robux. A purchase only counts as delivered once it is saved, and never twice.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Shared.Products)
local Services = script.Parent
local Party = require(Services.Party)
local PurchaseArrived = ReplicatedStorage.Remotes:WaitForChild("PurchaseArrived") :: RemoteEvent -- (key): says thank you on the buyer's screen
local Passes = require(Services.Passes)
local PlayerData = require(Services.PlayerData)

local RECEIPTS_KEPT = 100
local LOAD_WAIT_SECONDS = 30
local CHECK_TRIES = 5 -- Roblox can take a moment to know about a new pass

local Purchases = {}
Purchases.OnBought = function(_player: Player) end -- set by Main

-- Gives a product once. Returns nil if this receipt was already handled.
function Purchases.Deliver(data: PlayerData.Data, product: Products.Product, receiptId: string): boolean?
	if table.find(data.ProcessedReceipts, receiptId) then
		return nil
	end
	data.VibeCoin += product.Coins or 0 -- not Profile.Earn: bought coins don't count on the leaderboard
	data.BoostSeconds += product.BoostSeconds or 0
	data.PartySeconds += product.PartySeconds or 0
	data.KeepTickets += product.KeepTickets or 0
	table.insert(data.ProcessedReceipts, receiptId)
	if #data.ProcessedReceipts > RECEIPTS_KEPT then
		table.remove(data.ProcessedReceipts, 1)
	end
	return true
end

-- NotProcessedYet makes Roblox ask again later, so a purchase is never lost.
local function onReceipt(receipt: any): Enum.ProductPurchaseDecision
	local later = Enum.ProductPurchaseDecision.NotProcessedYet
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local waitUntil = os.clock() + LOAD_WAIT_SECONDS
	while player and player.Parent and not PlayerData.Get(player) and os.clock() < waitUntil do
		task.wait(0.5) -- an old purchase can arrive before the save has loaded
	end
	if not player or not PlayerData.Get(player) then
		return later
	end
	for _, product in Products.Products do
		if product.Id ~= 0 and product.Id == receipt.ProductId then
			if PlayerData.Change(player, Purchases.Deliver, product, tostring(receipt.PurchaseId)) then
				PurchaseArrived:FireClient(player, product.Key)
				Purchases.OnBought(player)
			end
			Party.Update(Players:GetPlayers(), PlayerData.Get, workspace:GetServerTimeNow()) -- a server party starts at once
			return if PlayerData.SaveNow(player) then Enum.ProductPurchaseDecision.PurchaseGranted else later
		end
	end
	warn(`Purchases: unknown product {receipt.ProductId}. Is its Id in Shared.Products?`)
	return later
end

function Purchases.Start()
	MarketplaceService.ProcessReceipt = onReceipt

	local function memberChanged(player: Player)
		PlayerData.Change(player, function(data)
			data.Premium = Passes.IsMember(player)
			return true
		end)
	end
	local function watch(player: Player)
		player:GetPropertyChangedSignal("HasRobloxSubscription"):Connect(function()
			memberChanged(player)
		end)
	end
	Players.PlayerMembershipChanged:Connect(memberChanged)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end

	-- A cheater can fake this event, so Roblox is always asked if the pass is really owned.
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, bought: boolean)
		if not bought then
			return
		end
		for _, pass in Products.Passes do
			if pass.Id == 0 or pass.Id ~= passId then
				continue
			end
			for _ = 1, CHECK_TRIES do
				local ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
				if ok and owned then
					PlayerData.Change(player, function(data)
						Passes.Give(data, pass)
						return true
					end)
					PurchaseArrived:FireClient(player, pass.Key)
					Purchases.OnBought(player)
					return
				end
				task.wait(2)
			end
		end
	end)
end

return Purchases
