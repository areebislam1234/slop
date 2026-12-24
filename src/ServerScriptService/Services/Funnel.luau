--!strict
-- Tells Roblox's analytics where players stop playing. See it at Creator Hub > Analytics > Funnel, and Custom for "Quit" and "Wanted".
-- Roblox counts a skipped step as done, so a step is only sent once every step before it is done too.
-- Only published games send anything; in Studio nothing arrives.
local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local PlayerData = require(script.Parent.PlayerData)
local Products = require(ReplicatedStorage.Shared.Products)

type Data = PlayerData.Data
type Seen = { Loaded: boolean?, Picked: boolean? } -- what isn't in the save
export type Step = { Name: string, Reached: (Data, Seen) -> boolean }
type Visit = { Start: number, Seen: Seen, Window: string, ShopId: string, ShopStep: number, Wanted: { [string]: boolean } }

local function always(): boolean
	return true
end
local function apps(count: number): Step
	return { Name = if count == 1 then "1 app" else count .. " apps", Reached = function(data)
		return data.BuildsDone >= count
	end }
end
local function minutes(count: number): Step
	return { Name = count .. " min", Reached = function(data)
		return data.PlaySeconds >= count * 60
	end }
end
local function did(event: string, name: string): Step
	return { Name = name, Reached = function(data)
		return (data.TotalCounts[event] or 0) > 0
	end }
end

local Funnel = {}

-- Once per player, ever. Add new steps at the end: a player's place is saved as a number (Data.FunnelSteps).
Funnel.List = {
	Onboarding = { -- the first things to do, in the order the tutorial teaches them
		{ Name = "Joined", Reached = always },
		{ Name = "Game loaded", Reached = function(data, seen)
			return seen.Loaded == true or data.BuildsDone > 0
		end },
		{ Name = "Picked a prompt", Reached = function(data, seen)
			return seen.Picked == true or data.BuildsDone > 0
		end },
		{ Name = "First app shipped", Reached = function(data)
			return data.BuildsDone >= 1
		end },
		did("Unlock", "First unlock"),
		did("Upgrade", "First upgrade"),
		{ Name = "First daily gift", Reached = function(data)
			return data.StreakDay > 0
		end },
		did("Rebirth", "First rebirth"),
	},
	Apps = { { Name = "Joined", Reached = always }, apps(1), apps(2), apps(3), apps(5), apps(10), apps(25), apps(50), apps(100) },
	Minutes = { { Name = "Joined", Reached = always }, minutes(1), minutes(2), minutes(3), minutes(5), minutes(10), minutes(20), minutes(30), minutes(60) },
} :: { [string]: { Step } }
local SHOP_STEPS = { "Opened the shop", "Tapped a price", "Bought it" }
local SHOP_WINDOWS: { [string]: boolean } = { Shop = true, Passes = true }

local visits: { [Player]: Visit } = {}

-- The one place that talks to Roblox. Analytics must never break the game.
function Funnel.Send(method: string, player: Player, ...: any)
	pcall((AnalyticsService :: any)[method], AnalyticsService, player, ...)
end

-- Moves the player's place forward and returns the steps that are new. Players from before a funnel existed are left out.
function Funnel.Advance(data: Data, seen: Seen): { { Funnel: string, Step: number, Name: string } }
	local new = {}
	for name, steps in Funnel.List do
		local at = data.FunnelSteps[name] or 0
		if at == 0 and data.BuildsDone > 0 then
			continue
		end
		while steps[at + 1] and steps[at + 1].Reached(data, seen) do
			at += 1
			table.insert(new, { Funnel = name, Step = at, Name = steps[at].Name })
		end
		data.FunnelSteps[name] = at
	end
	return new
end

function Funnel.Check(player: Player)
	local data, visit = PlayerData.Get(player), visits[player]
	if not data or not visit then
		return
	end
	for _, step in Funnel.Advance(data, visit.Seen) do
		if step.Funnel == "Onboarding" then
			Funnel.Send("LogOnboardingFunnelStepEvent", player, step.Step, step.Name)
		else
			Funnel.Send("LogFunnelStepEvent", player, step.Funnel, "Once", step.Step, step.Name)
		end
	end
end

function Funnel.AddPlayer(player: Player)
	visits[player] = { Start = os.clock(), Seen = {}, Window = "", ShopId = "", ShopStep = 0, Wanted = {} }
end

function Funnel.Loaded(player: Player)
	local visit = visits[player]
	if visit and not visit.Seen.Loaded then
		visit.Seen.Loaded = true
		Funnel.Check(player)
	end
end

function Funnel.Picked(player: Player)
	local visit = visits[player]
	if visit and not visit.Seen.Picked then
		visit.Seen.Picked = true
		Funnel.Check(player)
	end
end

-- The shop funnel starts again each time the shop opens.
local function shopStep(player: Player, visit: Visit, step: number)
	if step == 1 or visit.ShopId == "" then
		visit.ShopId, visit.ShopStep = HttpService:GenerateGUID(false), 0
	end
	if step > visit.ShopStep then
		visit.ShopStep = step
		Funnel.Send("LogFunnelStepEvent", player, "Shop", visit.ShopId, step, SHOP_STEPS[step])
	end
end

local function isProduct(key: string): boolean
	for _, list in { Products.Products, Products.Passes } :: { { any } } do
		for _, item in list do
			if item.Key == key then
				return true
			end
		end
	end
	return false
end

-- From the client, so both values can be anything. action: "Window" (its name, or "") or "Want" (a key in Shared.Products).
function Funnel.Track(player: Player, action: unknown, value: unknown)
	local visit = visits[player]
	if not visit or typeof(value) ~= "string" or #value > 30 then
		return
	end
	if action == "Window" then
		local hud = StarterGui:FindFirstChild("TycoonHUD")
		if value ~= "" and not (hud and hud:FindFirstChild(value .. "Window")) then
			return
		end
		if SHOP_WINDOWS[value] and not SHOP_WINDOWS[visit.Window] then
			shopStep(player, visit, 1)
		end
		visit.Window = value
	elseif action == "Want" and isProduct(value) then
		shopStep(player, visit, 2)
		if not visit.Wanted[value] then
			visit.Wanted[value] = true
			Funnel.Send("LogCustomEvent", player, "Wanted", 1, { [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = value })
		end
	end
end

function Funnel.Bought(player: Player)
	local visit = visits[player]
	if visit then
		shopStep(player, visit, 3)
	end
end

local function bracket(value: number, starts: { number }): string
	local name = ""
	for i, from in starts do
		if value >= from then
			local upTo = starts[i + 1]
			name = if not upTo then from .. "+" elseif upTo - from == 1 then tostring(from) else from .. " to " .. upTo - 1
		end
	end
	return name
end

-- Where a player was when they left: what they were doing, how many apps they had, and how many minutes this visit took.
function Funnel.QuitFields(data: Data?, window: string, gameId: string?, seconds: number): { [string]: string }
	local doing = if not data then "Loading" elseif window ~= "" then "Window " .. window elseif gameId then "Game " .. gameId else "Choosing"
	local keys = Enum.AnalyticsCustomFieldKeys
	return {
		[keys.CustomField01.Name] = doing,
		[keys.CustomField02.Name] = "Apps " .. bracket(if data then data.BuildsDone else 0, { 0, 1, 2, 5, 10, 25, 100 }),
		[keys.CustomField03.Name] = "Minutes " .. bracket(seconds // 60, { 0, 1, 3, 10, 30 }),
	}
end

-- Call this first when a player leaves, while their data and builds are still there.
function Funnel.RemovePlayer(player: Player, gameId: string?)
	local visit = visits[player]
	if not visit then
		return
	end
	Funnel.Check(player)
	local seconds = os.clock() - visit.Start
	Funnel.Send("LogCustomEvent", player, "Quit", seconds, Funnel.QuitFields(PlayerData.Get(player), visit.Window, gameId, seconds))
	visits[player] = nil
end

return Funnel
