--!strict
-- Rewards for bringing new players. Fixed, free, and never random. All numbers are drafts.
-- If these change, also change the banner in the Creator Hub (Engagement > Referral Rewards).
local Rewards = require(script.Parent.Rewards)

return table.freeze({
	BuildsNeeded = 30, -- the new friend ships this many apps first, so empty accounts earn nothing
	MaxFriends = 10, -- how many friends pay the inviter
	Welcome = { BoostBuilds = 10 } :: Rewards.Reward, -- for the new friend, right away
	Reward = { Builds = 25, BoostBuilds = 10 } :: Rewards.Reward, -- for both, once the friend gets there
	LookFriends = 3, -- the inviter also gets the look at this many friends
	LookId = "Friendship",
})
