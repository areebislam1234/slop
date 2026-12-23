--!strict
-- Stops a client from flooding a remote. Each player can burst BURST calls, then PER_SECOND after that.
local PER_SECOND = 5
local BURST = 10

type Bucket = { Tokens: number, Last: number }

local RateLimiter = {}
local buckets: { [Player]: { [string]: Bucket } } = {}

function RateLimiter.AddPlayer(player: Player)
	buckets[player] = {}
end

function RateLimiter.RemovePlayer(player: Player)
	buckets[player] = nil
end

function RateLimiter.Allow(player: Player, remoteName: string): boolean
	local playerBuckets = buckets[player]
	if not playerBuckets then
		return false
	end
	local now = os.clock()
	local bucket = playerBuckets[remoteName] or { Tokens = BURST, Last = now }
	playerBuckets[remoteName] = bucket
	bucket.Tokens = math.min(BURST, bucket.Tokens + (now - bucket.Last) * PER_SECOND)
	bucket.Last = now
	if bucket.Tokens < 1 then
		return false
	end
	bucket.Tokens -= 1
	return true
end

return RateLimiter
