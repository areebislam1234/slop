--!strict
-- Leaderboards across all servers. One whole number per player and board, keyed by UserId.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local TOP = 10
local REFRESH_SECONDS = 120
local MAX_SCORE = 2 ^ 53

export type Row = { UserId: number, Name: string, Score: number }
type Scores = { CoinsEarned: number, BuildsDone: number, Rebirths: number, ExpertBest: number }

local Leaders = {}
local KEYS = { "CoinsEarned", "BuildsDone", "Rebirths", "ExpertBest" }
local stores: { [string]: OrderedDataStore } = {}
local cache: { [string]: { Rows: { Row }, Time: number } } = {}
local posted: { [number]: { [string]: number } } = {}

-- Studio playtests never write to the real boards.
if not RunService:IsStudio() then
	for _, key in KEYS do
		stores[key] = DataStoreService:GetOrderedDataStore("Leaders_" .. key)
	end
end

-- Runs with every save. Only writes what changed.
function Leaders.Post(userId: number, data: Scores)
	local last = posted[userId] or {}
	posted[userId] = last
	for key, store in stores do
		local score = math.min(math.floor((data :: any)[key]), MAX_SCORE)
		if score > 0 and score ~= last[key] then
			local ok = pcall(store.UpdateAsync, store, tostring(userId), function()
				return score, { userId }
			end)
			if ok then
				last[key] = score
			end
		end
	end
end

function Leaders.Forget(userId: number)
	posted[userId] = nil
end

-- Nil for boards that don't exist. An empty list if nobody is on it yet or Roblox can't answer.
function Leaders.Top(key: unknown): { Row }?
	if typeof(key) ~= "string" or not table.find(KEYS, key) then
		return nil
	end
	local known = cache[key]
	if known and os.clock() - known.Time < REFRESH_SECONDS then
		return known.Rows
	end
	local fresh = { Rows = if known then known.Rows else {}, Time = os.clock() }
	cache[key] = fresh -- before waiting, so many requests at once ask Roblox only once
	local store = stores[key]
	if not store then
		return fresh.Rows
	end
	local ok, page = pcall(function()
		return store:GetSortedAsync(false, TOP):GetCurrentPage()
	end)
	if ok then
		local rows, ids = {}, {}
		for _, entry in page do
			local userId = tonumber(entry.key) :: number
			table.insert(ids, userId)
			table.insert(rows, { UserId = userId, Name = "Player", Score = entry.value })
		end
		local named, infos = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, ids)
		for _, row in rows do
			for _, info in if named then infos else {} do
				if info.Id == row.UserId then
					row.Name = info.DisplayName
				end
			end
		end
		fresh.Rows = rows
	end
	return fresh.Rows
end

return Leaders
