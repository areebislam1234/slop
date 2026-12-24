--!strict
-- The server goal: everyone's builds fill one bar. When it is full, everyone who helped gets a gift and a new one starts.
-- The bar is two attributes on ReplicatedStorage: ServerGoalHave and ServerGoalNeed. It lives as long as the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Events = require(ReplicatedStorage.Shared.Events)
local Extras = require(script.Parent.Extras)
local PlayerData = require(script.Parent.PlayerData)

local ServerGoalDone = ReplicatedStorage.Remotes.ServerGoalDone

export type State = { Have: number, Need: number, Helpers: { [any]: boolean } }

local ServerGoal = {}
local rng = Random.new()

function ServerGoal.New(): State
	return { Have = 0, Need = Events.ServerGoalEach, Helpers = {} }
end

-- One more build. Returns everyone who helped when that fills the bar, and starts the next one.
-- Somebody joining halfway never moves the goal away; somebody leaving brings it closer.
function ServerGoal.Add(state: State, helper: any, playerCount: number): { any }?
	local need = Events.ServerGoalEach * math.max(1, playerCount)
	state.Need = if state.Have == 0 then need else math.min(state.Need, need)
	state.Have += 1
	state.Helpers[helper] = true
	if state.Have < state.Need then
		return nil
	end
	local helpers = {}
	for player in state.Helpers do
		table.insert(helpers, player)
	end
	state.Have, state.Need, state.Helpers = 0, need, {}
	return helpers
end

local live = ServerGoal.New()
local function show()
	ReplicatedStorage:SetAttribute("ServerGoalHave", live.Have)
	ReplicatedStorage:SetAttribute("ServerGoalNeed", live.Need)
end
show()

-- Called for every app that ships.
function ServerGoal.Built(player: Player)
	local helpers = ServerGoal.Add(live, player, #Players:GetPlayers())
	show()
	for _, helper in helpers or {} do
		local given = PlayerData.Change(helper, function(data) -- nil if they left
			return Extras.Give(data, Events.ServerGoalReward, rng)
		end)
		if given then
			ServerGoalDone:FireClient(helper, given)
		end
	end
end

return ServerGoal
