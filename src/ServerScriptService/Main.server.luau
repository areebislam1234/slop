--!strict
-- Starts the server: sets up players and answers the client's remotes.
local Players = game:GetService("Players")
local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TextService = game:GetService("TextService")

local Services = script.Parent.Services
local Builds = require(Services.Builds)
local Desks = require(Services.Desks)
local Extras = require(Services.Extras)
local Funnel = require(Services.Funnel)
local Invites = require(Services.Invites)
local Leaders = require(Services.Leaders)
local Offers = require(Services.Offers)
local Party = require(Services.Party)
local PetShop = require(Services.PetShop)
local PlayerData = require(Services.PlayerData)
local Pranks = require(Services.Pranks)
local Purchases = require(Services.Purchases)
local RateLimiter = require(Services.RateLimiter)
local RebirthShop = require(Services.RebirthShop)
local Startups = require(Services.Startups)
local Trades = require(Services.Trades)
local Unlocks = require(Services.Unlocks)
local UpgradeShop = require(Services.UpgradeShop)
local AppIncome = require(ReplicatedStorage.Shared.AppIncome)
local Daily = require(ReplicatedStorage.Shared.Daily)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Products = require(ReplicatedStorage.Shared.Products)

local Remotes = ReplicatedStorage.Remotes

local rng = Random.new()

-- Counts something for the quests.
local function count(player: Player, event: string)
	PlayerData.Change(player, function(data)
		Extras.Roll(data, os.time())
		Extras.Count(data, event)
		return true
	end)
	Funnel.Check(player)
end

-- Startups: what each player's screen shows about their team and the other players here.
local function describe(member: Player): { [string]: any }
	local data = PlayerData.Get(member) :: PlayerData.Data
	local active = Builds.GetActive(member)
	local build = active[#active]
	return {
		PetId = data.EquippedPet,
		City = data.EquippedLooks.City, -- everyone sees the host's city
		Title = data.Title,
		Build = if build then { CardId = build.CardId, IdeaId = build.IdeaId, StartTime = build.StartTime, EndTime = build.EndTime } else nil,
	}
end
local function startupState(player: Player): any
	return Startups.StateFor(player, workspace:GetServerTimeNow(), describe)
end
Startups.OnChange = function(players: { Player })
	for _, player in players do
		if PlayerData.Get(player) then
			Remotes.StartupChanged:FireClient(player, startupState(player))
		end
	end
end

-- Roblox's text filter, for everything a player typed that others can read. Nil when it is down.
local function filterText(text: string, fromUserId: number): string?
	local ok, filtered = pcall(function()
		return TextService:FilterStringAsync(text, fromUserId):GetNonChatStringForBroadcastAsync()
	end)
	return if ok then filtered else nil
end

-- Does nothing for names that have no Roblox badge (yet).
local function awardBadge(player: Player, name: string?)
	local badgeId = if name then Products.Badges[name] or 0 else 0
	if badgeId ~= 0 then
		task.spawn(pcall, BadgeService.AwardBadgeAsync, BadgeService, player.UserId, badgeId)
	end
end

local joined: { [Player]: boolean } = {}

local function addPlayer(player: Player)
	if joined[player] then
		return -- already added by the loop below
	end
	joined[player] = true
	RateLimiter.AddPlayer(player)
	Funnel.AddPlayer(player)
	Desks.Assign(player)
	player:SetAttribute("PartyHost", Party.IsHost(player)) -- only shows the button; Party checks again

	-- Roblox only copies StarterGui when a character spawns, and Players.CharacterAutoLoads is off.
	local playerGui = player:WaitForChild("PlayerGui")
	for _, gui in StarterGui:GetChildren() do
		if not playerGui:FindFirstChild(gui.Name) then
			gui:Clone().Parent = playerGui
		end
	end

	-- Last, because it can take a while. Until then GetState returns nil and every request is refused.
	if PlayerData.Load(player) then
		local data = PlayerData.Get(player) :: PlayerData.Data
		Funnel.Check(player)
		Builds.AddPlayer(player)
		Desks.ShowRebirths(player, data.Rebirths)
		Desks.ShowTier(player, data.Upgrades.DeskTier, data.DeskPaint.Desk)
		Offers.Deal(player)
		Startups.AddPlayer(player)
		if data.StartupName ~= "" then
			task.spawn(Startups.Rename, player, data.StartupName, workspace:GetServerTimeNow(), filterText)
		end
		Trades.AddPlayer(player, data)
		Invites.AddPlayer(player)
	end
end

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(function(player: Player)
	local building = Builds.GetActive(player)[1]
	Funnel.RemovePlayer(player, if building then building.Game.Id else nil)
	Startups.RemovePlayer(player)
	Trades.RemovePlayer(player)
	Invites.RemovePlayer(player)
	Builds.RemovePlayer(player)
	Desks.Release(player)
	Offers.RemovePlayer(player)
	RateLimiter.RemovePlayer(player)
	joined[player] = nil
	Leaders.Forget(player.UserId)
	PlayerData.Unload(player) -- waits for the last save
end)
for _, player in Players:GetPlayers() do
	task.spawn(addPlayer, player)
end

-- Every few seconds: new days start, boost time runs, and the Auto-Collect pass opens gifts.
task.spawn(function()
	while true do
		task.wait(GameConfig.AppIncomeEverySeconds)
		Party.Update(Players:GetPlayers(), PlayerData.Get, workspace:GetServerTimeNow())
		for _, player in Players:GetPlayers() do
			PlayerData.Change(player, function(data)
				local now = os.time()
				local changed = Extras.Roll(data, now)
				data.PlaySeconds += GameConfig.AppIncomeEverySeconds
				if data.BoostSeconds > 0 then
					data.BoostSeconds = math.max(0, data.BoostSeconds - GameConfig.AppIncomeEverySeconds)
					changed = true
				end
				if data.Passes.AutoCollect then
					for _, gift in Daily.Gifts do
						changed = Extras.ClaimGift(data, gift.Id, now, rng).Ok or changed
					end
				end
				return if changed then true else nil
			end)
			Funnel.Check(player)
			task.spawn(Invites.Check, player)
		end
	end
end)

-- App Income: shipped apps keep earning while the player is in the game, even if they are AFK.
task.spawn(function()
	while true do
		task.wait(GameConfig.AppIncomeEverySeconds)
		for _, player in Players:GetPlayers() do
			local data = PlayerData.Get(player)
			local earned = if data
				then math.floor(AppIncome.PerSecond(data) * GameConfig.AppIncomeEverySeconds)
				else 0
			if earned > 0 then
				PlayerData.AddVibeCoin(player, earned)
			end
		end
	end
end)

Remotes.RequestBuild.OnServerInvoke = function(player: Player, cardId: unknown, swarm: unknown, design: unknown)
	if not RateLimiter.Allow(player, "RequestBuild") then
		return { Ok = false, Reason = "TooFast" }
	end
	local result = Builds.Request(player, cardId, swarm, design)
	if result.Ok then
		Funnel.Picked(player)
	end
	return result
end

-- What the player is looking at, only for the statistics.
Remotes.Track.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown)
	if RateLimiter.Allow(player, "Track") then
		Funnel.Track(player, action, value)
	end
end)

Remotes.BuildTap.OnServerEvent:Connect(function(player: Player, buildId: unknown, tapTime: unknown, value: unknown, round: unknown)
	if RateLimiter.Allow(player, "BuildTap", 2) then -- twice as many: some type fast in SPELL IT
		Builds.Tap(player, buildId, tapTime, value, round)
	end
end)

Remotes.UnlockCard.OnServerInvoke = function(player: Player, cardId: unknown)
	if not RateLimiter.Allow(player, "UnlockCard") then
		return { Ok = false, Reason = "TooFast" }
	end
	local result = Unlocks.Request(player, cardId)
	if result.Ok then
		count(player, "Unlock")
	end
	return result
end

Remotes.BuyPet.OnServerInvoke = function(player: Player, petId: unknown)
	if not RateLimiter.Allow(player, "BuyPet") then
		return { Ok = false, Reason = "TooFast" }
	end
	local result = PetShop.Buy(player, petId)
	if result.Ok then
		count(player, "Pet")
	end
	return result
end

Remotes.EquipPet.OnServerInvoke = function(player: Player, petId: unknown)
	if not RateLimiter.Allow(player, "EquipPet") then
		return { Ok = false, Reason = "TooFast" }
	end
	local result = PetShop.Equip(player, petId)
	Startups.OnChange(Startups.Members(player)) -- teammates see the pet
	return result
end

-- action: "Get", "Invite", "Join", "Leave" or "Name". Both values come from the client, so they can be anything.
Remotes.StartupAction.OnServerInvoke = function(player: Player, action: unknown, value: unknown): any
	if not RateLimiter.Allow(player, "StartupAction") then
		return { Ok = false, Reason = "TooFast" }
	elseif not Startups.IsHere(player) then
		return { Ok = false, Reason = "NotReady" }
	end
	local now = workspace:GetServerTimeNow()
	if action == "Get" then
		return { Ok = true, State = startupState(player) }
	elseif action == "Invite" then
		return Startups.Invite(player, value, now)
	elseif action == "Join" then
		return Startups.Join(player, value, now)
	elseif action == "Leave" then
		return Startups.Leave(player)
	elseif action == "Name" then
		local result = Startups.Rename(player, value, now, filterText)
		if result.Ok then
			PlayerData.Change(player, function(data)
				data.StartupName = result.Name :: string
				return true
			end)
		end
		return result
	end
	return { Ok = false, Reason = "UnknownAction" }
end

-- action: "Get", "Offer" (userId, give, want; an empty want is a gift) or "Accept" (offerId). All values come from the client.
Remotes.TradeAction.OnServerInvoke = function(player: Player, action: unknown, a: unknown, b: unknown, c: unknown): any
	if not RateLimiter.Allow(player, "TradeAction") then
		return { Ok = false, Reason = "TooFast" }
	elseif not PlayerData.Get(player) then
		return { Ok = false, Reason = "NotReady" }
	end
	local now = workspace:GetServerTimeNow()
	if action == "Get" then
		return { Ok = true, State = Trades.StateFor(player, now) }
	elseif action == "Offer" then
		local result, offer = Trades.Offer(player, a, b, c, now)
		if offer then
			Remotes.TradeNews:FireClient(offer.To, "Offer", player.DisplayName, offer.Give, #offer.Want == 0)
		end
		return result
	elseif action == "Accept" then
		local result, offer = Trades.Accept(player, a, now)
		if offer then
			Remotes.TradeNews:FireClient(offer.From, "Done", player.DisplayName, offer.Want)
			Remotes.TradeNews:FireClient(player, "Done", offer.From.DisplayName, offer.Give)
			for _, trader in { offer.From, player } do
				PlayerData.Change(trader, function()
					return true
				end)
				-- shortcut: two separate saves, so a server crash right between them could copy or lose one spare
				task.spawn(PlayerData.SaveNow, trader)
			end
		end
		return result
	end
	return { Ok = false, Reason = "UnknownAction" }
end

-- action: "List", or "Star" (userId). Both values come from the client. Visiting itself is only a different view, so the server isn't asked.
Remotes.OfficeAction.OnServerInvoke = function(player: Player, action: unknown, userId: unknown): any
	if not RateLimiter.Allow(player, "OfficeAction") then
		return { Ok = false, Reason = "TooFast" }
	end
	local data = PlayerData.Get(player)
	if not data then
		return { Ok = false, Reason = "NotReady" }
	end
	if action == "List" then
		local offices = {}
		for _, other in Players:GetPlayers() do
			local theirs = PlayerData.Get(other)
			if other ~= player and theirs then
				local office = Extras.Office(theirs)
				office.UserId, office.Name, office.StartupName = other.UserId, other.DisplayName, Startups.OwnName(other)
				office.Starred = data.StarsGiven[tostring(other.UserId)] == true
				table.insert(offices, office)
			end
		end
		return { Ok = true, Offices = offices }
	elseif action == "Star" then
		for _, owner in Players:GetPlayers() do
			local theirs = PlayerData.Get(owner)
			if owner.UserId == userId and theirs then
				local result, given = Extras.GiveStar(data, theirs, owner.UserId, os.time(), rng)
				if result.Ok then
					for _, both in { player, owner } do
						PlayerData.Change(both, function()
							return true
						end)
					end
					Remotes.OfficeStar:FireClient(owner, player.DisplayName, given)
				end
				return result
			end
		end
		return { Ok = false, Reason = "NotHere" }
	end
	return { Ok = false, Reason = "UnknownAction" }
end

Remotes.RequestRebirth.OnServerInvoke = function(player: Player)
	if not RateLimiter.Allow(player, "RequestRebirth") then
		return { Ok = false, Reason = "TooFast" }
	end
	local result = RebirthShop.Rebirth(player)
	if result.Ok then
		count(player, "Rebirth")
	end
	return result
end

Remotes.SpendRebirthToken.OnServerInvoke = function(player: Player, perkId: unknown)
	if not RateLimiter.Allow(player, "SpendRebirthToken") then
		return { Ok = false, Reason = "TooFast" }
	end
	return RebirthShop.BuyPerk(player, perkId)
end

Remotes.BuyUpgrade.OnServerInvoke = function(player: Player, upgradeId: unknown)
	if not RateLimiter.Allow(player, "BuyUpgrade") then
		return { Ok = false, Reason = "TooFast" }
	end
	local result = UpgradeShop.Buy(player, upgradeId)
	if result.Ok then
		count(player, "Upgrade")
	end
	return result
end

Remotes.ClaimOffline.OnServerInvoke = function(player: Player)
	if not RateLimiter.Allow(player, "ClaimOffline") then
		return { Ok = false, Reason = "TooFast" }
	end
	local coins = PlayerData.ClaimOffline(player)
	if coins == 0 then
		return { Ok = false, Reason = "NothingToClaim" }
	end
	return { Ok = true, Amount = coins }
end

Remotes.ClaimDailyStreak.OnServerInvoke = function(player: Player)
	if not RateLimiter.Allow(player, "ClaimDailyStreak") then
		return { Ok = false, Reason = "TooFast" }
	end
	if not PlayerData.Get(player) then
		return { Ok = false, Reason = "NotReady" }
	end
	local reward = PlayerData.ClaimStreak(player)
	if not reward then
		return { Ok = false, Reason = "AlreadyClaimed" }
	end
	if reward.CardId then
		Offers.Deal(player) -- the new card can show up right away
	end
	count(player, "Streak")
	awardBadge(player, reward.Badge)
	return { Ok = true, Reward = reward }
end

-- The free rewards of Phase 2. Each gets the player's data and one value from the client, which can be anything.
local actions: { [string]: (PlayerData.Data, unknown) -> Extras.Result } = {
	ClaimGift = function(data, giftId)
		return Extras.ClaimGift(data, giftId, os.time(), rng)
	end,
	SpinWheel = function(data)
		return Extras.SpinWheel(data, os.time(), rng)
	end,
	Overnight = function(data)
		return Extras.Overnight(data, os.time(), rng)
	end,
	ReplyReview = function(data, replyId)
		return Extras.Reply(data, replyId, os.time(), rng)
	end,
	FixIt = function(data, choiceId)
		return Extras.Fix(data, choiceId, os.time(), rng)
	end,
	ClaimGoal = function(data, goalId)
		return Extras.ClaimGoal(data, goalId, os.time(), rng)
	end,
	FuseApps = Extras.Fuse,
	KeepApp = Extras.Keep,
	UseLook = Extras.UseLook,
	UseDeskItem = Extras.UseDeskItem,
	MoveDeskItem = Extras.MoveDeskItem,
	UseTitle = Extras.UseTitle,
	ChoosePath = function(data, pathId)
		return Extras.ChoosePath(data, pathId, os.time())
	end,
	SetExpert = Extras.SetExpert,
	SetFocus = Extras.SetFocus,
	UseCode = function(data, code)
		return Extras.UseCode(data, code, rng)
	end,
	Discover = function(data, id)
		return Extras.Discover(data, id, os.time(), rng)
	end,
	UseDesk = function(data, id)
		return Extras.UseDesk(data, id, os.time(), rng)
	end,
	FinishTutorial = function(data)
		data.TutorialDone = true
		return { Ok = true }
	end,
}
for name, action in actions do
	(Remotes:FindFirstChild(name) :: RemoteFunction).OnServerInvoke = function(player: Player, value: unknown)
		if not RateLimiter.Allow(player, name) then
			return { Ok = false, Reason = "TooFast" }
		end
		local result: any = { Ok = false, Reason = "NotReady" }
		PlayerData.Change(player, function(data)
			result = action(data, value)
			return if result.Ok then true else nil
		end)
		if result.Reward and result.Reward.Drop and result.Reward.Drop.CardId then
			Offers.Deal(player) -- the new app can show up right away
		end
		if result.Ok and name == "UseDeskItem" then
			local data = PlayerData.Get(player) :: PlayerData.Data
			Desks.ShowTier(player, data.Upgrades.DeskTier, data.DeskPaint.Desk)
		end
		if result.Ok and name == "ClaimGoal" then
			awardBadge(player, value :: string)
		elseif result.Ok and (name == "UseTitle" or name == "UseLook") and Startups.IsHere(player) then
			Startups.OnChange(Startups.Members(player)) -- teammates see it
		end
		return result
	end
end

Remotes.GetLeaders.OnServerInvoke = function(player: Player, board: unknown)
	if not RateLimiter.Allow(player, "GetLeaders") then
		return nil
	end
	return Leaders.Top(board)
end

Remotes.StartParty.OnServerInvoke = function(player: Player)
	if not RateLimiter.Allow(player, "StartParty") then
		return { Ok = false, Reason = "TooFast" }
	end
	return Party.Start(player)
end

Remotes.StartPrank.OnServerInvoke = function(player: Player, prankId: unknown)
	if not RateLimiter.Allow(player, "StartPrank") then
		return { Ok = false, Reason = "TooFast" }
	end
	return Pranks.Start(player, prankId)
end

task.spawn(Party.Listen)
task.spawn(Pranks.Listen)
Purchases.OnBought = Funnel.Bought
Purchases.Start()

-- Returns nil if the player isn't ready yet or is calling too fast.
Remotes.GetState.OnServerInvoke = function(player: Player)
	local data = PlayerData.Get(player)
	if not data or not RateLimiter.Allow(player, "GetState") then
		return nil
	end
	Funnel.Loaded(player)
	return { Data = data, ActiveBuilds = Builds.GetActive(player), Offer = Offers.Get(player), Golden = Offers.GetGolden(player), Ideas = Offers.GetIdeas(player) }
end
