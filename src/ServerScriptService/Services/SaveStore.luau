--!strict
-- Reads and writes one player's save, with a lock so only one server can use it at a time.
-- Without the lock, someone who hops servers quickly could lose or copy progress.
-- Works on any object with UpdateAsync, so Tests can use a fake one.
local HttpService = game:GetService("HttpService")

export type Lock = { Id: string, Time: number }
export type Record = {
	Version: number, -- of this layout; raise it if a saved key ever has to change meaning
	Data: any,
	Lock: Lock?, -- nil when nobody is playing on it
}
export type SaveResult = "Saved" | "LockLost" | "Failed"

local VERSION = 1
local LOCK_SECONDS = 180 -- a server that hasn't saved for this long has crashed, so its lock no longer counts
local LOCK_TRIES = 8 -- the player's last server may still be saving
local CALL_TRIES = 4

local SaveStore = {}

local function key(userId: number): string
	return "Player_" .. userId
end

local function deepCopy(value: any): any
	if typeof(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value do
		copy[k] = deepCopy(v)
	end
	return copy
end

-- waitSeconds is the first pause between tries; it doubles each time.
local function update(store: any, userId: number, waitSeconds: number, transform: (Record?) -> (Record?, { number }?)): boolean
	for try = 1, CALL_TRIES do
		local ok, problem = pcall(store.UpdateAsync, store, key(userId), transform)
		if ok then
			return true
		end
		warn(`Save data: try {try} of {CALL_TRIES} failed: {problem}`)
		if try < CALL_TRIES then
			task.wait(waitSeconds * 2 ^ (try - 1))
		end
	end
	return false
end

-- Takes the lock and returns its id with the saved data (nil for a new player).
-- Returns no id if the save can't be used now: "Busy" on another server, or "Failed" to load.
-- Then the player must not play: their next save would overwrite the real one.
function SaveStore.Open(store: any, userId: number, waitSeconds: number): (string?, any?, ("Busy" | "Failed")?)
	local lockId = HttpService:GenerateGUID(false)
	for try = 1, LOCK_TRIES do
		local data: any = nil
		local mine = false
		local reached = update(store, userId, waitSeconds, function(old: Record?)
			local lock = old and old.Lock
			mine = not lock or lock.Id == lockId or os.time() - lock.Time > LOCK_SECONDS
			if not mine then
				return nil -- changes nothing
			end
			data = old and old.Data
			return { Version = VERSION, Data = data, Lock = { Id = lockId, Time = os.time() } }, { userId }
		end)
		if not reached then
			return nil, nil, "Failed"
		end
		if mine then
			return lockId, deepCopy(data), nil
		end
		if try < LOCK_TRIES then
			task.wait(waitSeconds * 4)
		end
	end
	return nil, nil, "Busy"
end

-- Saves only while the lock is still ours, so an old server can never overwrite newer progress.
-- close: this is the last save, so the next server can open it right away.
function SaveStore.Save(store: any, userId: number, lockId: string, data: any, close: boolean, waitSeconds: number): SaveResult
	local mine = false
	local reached = update(store, userId, waitSeconds, function(old: Record?)
		mine = old ~= nil and old.Lock ~= nil and old.Lock.Id == lockId
		if not mine then
			return nil
		end
		-- Copied on every try, so a late retry never writes something older than another save already did.
		return { Version = VERSION, Data = deepCopy(data), Lock = if close then nil else { Id = lockId, Time = os.time() } }, { userId }
	end)
	if not reached then
		return "Failed"
	end
	return if mine then "Saved" else "LockLost"
end

return SaveStore
