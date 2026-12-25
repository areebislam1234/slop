--!strict
-- The rules of everything around a build: lucky drops, gifts, the wheel, reviews, fix-its, quests, looks and codes.
-- No players or remotes here, so Tests can run it. Rules that can refuse return { Ok, Reason?, ... }.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BugGame = require(Shared.BugGame)
local BuildStats = require(Shared.BuildStats)
local Cards = require(Shared.Cards)
local Daily = require(Shared.Daily)
local Desk = require(Shared.Desk)
local Drops = require(Shared.Drops)
local Events = require(Shared.Events)
local Fans = require(Shared.Fans)
local GameConfig = require(Shared.GameConfig)
local Goals = require(Shared.Goals)
local DeskItems = require(ReplicatedStorage.Shared.DeskItems)
local Discoveries = require(ReplicatedStorage.Shared.Discoveries)
local Looks = require(Shared.Looks)
local Paths = require(Shared.Paths)
local Ranks = require(Shared.Ranks)
local Rebirths = require(Shared.Rebirths)
local Rewards = require(Shared.Rewards)
local Tiers = require(Shared.Tiers)
local Updates = require(Shared.Updates)
local Versions = require(Shared.Versions)
local Profile = require(script.Parent.Profile)

type Data = Profile.Data
export type Drop = { Tier: string, CardId: string?, Coins: number }
export type Given = { Coins: number, Text: string, Drop: Drop? }
export type Result = { Ok: boolean, Reason: string?, Reward: Given?, Slice: number?, Mug: string? }
export type Finished = { CardId: string, IdeaId: string?, Daily: boolean, Golden: boolean, Skill: number, Review: any, SpecialLuck: number?, Expert: number?, GameId: string? }
export type Extra = { Drop: Drop?, Combo: number, FiveStar: boolean, NewReview: boolean, CanFix: boolean, Mastery: number?, Coins: number, Version: string?, Rank: number? }

local STAR_REWARD: Rewards.Reward = { Builds = 1 } -- for the visitor and for the owner of the office
local STARS_GIVEN_PAID = 5 -- a day; more stars still count, they just don't pay
local STARS_GOT_PAID = 10
-- Written without spaces, in capitals. Each works once per player.
local CODES: { [string]: Rewards.Reward } = {
	BEEPBOOP = { BoostBuilds = 5 },
	HELLOBYTE = { Builds = 3 },
}
for _, update in Updates do
	CODES[update.Code] = update.Reward
end

local Extras = {}

local function no(reason: string): Result
	return { Ok = false, Reason = reason }
end

function Extras.Slots(data: Data): number
	return data.AppSlots + (if data.Passes.Slot then 1 else 0)
end

-- Starts new days, weeks, holidays and seasons. True if anything changed.
function Extras.Roll(data: Data, now: number): boolean
	local changed = false
	-- Only forward: another server's clock may be a little behind.
	if Daily.Today(now) > data.CountDay then
		data.CountDay, data.DayCounts, data.DayClaimed = Daily.Today(now), {}, {}
		data.StarsGiven = {}
		changed = true
	end
	if Daily.Week(now) > data.CountWeek then
		data.CountWeek, data.WeekCounts, data.WeekClaimed = Daily.Week(now), {}, {}
		changed = true
	end
	local holiday, key = Events.HolidayNow(now)
	if holiday and data.HolidayKey ~= key then
		data.HolidayKey, data.HolidayCounts, data.HolidayClaimed = key, {}, {}
		changed = true
	end
	if data.Season ~= Goals.Season then
		data.Season, data.SeasonApps, data.SeasonClaimed = Goals.Season, 0, {}
		changed = true
	end
	return changed
end

-- Runs when a save is opened.
function Extras.Start(data: Data, now: number)
	Extras.Roll(data, now)
	for _, gift in Daily.Gifts do
		data.GiftTimes[gift.Id] = data.GiftTimes[gift.Id] or now
	end
	local equipped = Looks.Find(data.EquippedLooks.City)
	if equipped and not Looks.Owns(data, equipped) then
		data.EquippedLooks.City = Looks.Start.City -- Premium ran out
	end
end

function Extras.Count(data: Data, event: string)
	for _, counts in { data.DayCounts, data.WeekCounts, data.HolidayCounts, data.TotalCounts } do
		counts[event] = (counts[event] or 0) + 1
	end
end

-- One lucky drop roll. atLeast: the worst tier it can be. Nil when nothing drops.
function Extras.RollDrop(data: Data, rng: Random, atLeast: string?): Drop?
	local tierName = atLeast
	local roll = rng:NextNumber()
	for _, chance in Drops.Chances do -- best first
		if roll < chance.Chance then
			if not tierName or Tiers[chance.Tier].Order > Tiers[tierName].Order then
				tierName = chance.Tier
			end
			break
		end
		roll -= chance.Chance
	end
	for _, pity in Drops.Pity do -- best first
		if (data :: any)[pity.Key] + 1 >= pity.Rolls and (not tierName or Tiers[tierName].Order < Tiers[pity.Tier].Order) then
			tierName = pity.Tier
		end
	end
	for _, pity in Drops.Pity do
		local hit = tierName and Tiers[tierName].Order >= Tiers[pity.Tier].Order;
		(data :: any)[pity.Key] = if hit then 0 else (data :: any)[pity.Key] + 1
	end
	if not tierName then
		return nil
	end

	local locked = {}
	for _, card in Cards do
		if card.Tier == tierName and card.UnlockCost > 0 and not data.UnlockedCards[card.Id] then
			table.insert(locked, card.Id)
		end
	end
	if #locked > 0 then
		local cardId = locked[rng:NextInteger(1, #locked)]
		data.UnlockedCards[cardId] = true
		data.KeptCards[cardId] = true
		return { Tier = tierName, CardId = cardId, Coins = 0 }
	end
	local coins = math.floor(Tiers[tierName].MinPayout * Drops.SpareShare * BuildStats.CoinMult(data, data.EquippedPet))
	Profile.Earn(data, coins)
	return { Tier = tierName, Coins = coins }
end

-- Did this build come out Shiny or Rainbow? Adds the copy. Best version first.
function Extras.RollVersion(data: Data, cardId: string, luck: number, rng: Random): string?
	local roll = rng:NextNumber()
	for _, version in Versions.List do
		if roll < version.Chance * luck then
			local copies = (data :: any)[version.Key]
			copies[cardId] = (copies[cardId] or 0) + 1
			return version.Id
		end
		roll -= version.Chance * luck
	end
	return nil
end

local function give(data: Data, reward: Rewards.Reward, rng: Random): Given
	local text = Rewards.Text(data, reward) -- before a drop can change the player's best app
	local coins = Rewards.Coins(data, reward)
	Profile.Earn(data, coins)
	data.BoostBuilds += reward.BoostBuilds or 0
	data.BoostSeconds += reward.BoostSeconds or 0
	if reward.LookId then
		data.Looks[reward.LookId] = true
	end
	local drop = if reward.Drop then Extras.RollDrop(data, rng, reward.Drop) else nil
	return { Coins = coins + (if drop then drop.Coins else 0), Text = text, Drop = drop }
end

Extras.Give = give

-- Every few builds a customer comes back with the next part of their story, instead of a normal review.
function Extras.NextChapter(data: Data): any
	if data.BuildsDone % Fans.ChapterEvery(data.StoryProgress) ~= 0 then
		return nil
	end
	local chapter = Fans.Chapter(data.StoryProgress + 1)
	if chapter then
		data.StoryProgress += 1
	end
	return chapter
end

-- Everything that happens when an app ships, except its payout. BuildsDone was already counted.
function Extras.AfterBuild(data: Data, done: Finished, now: number, rng: Random): Extra
	Extras.Roll(data, now)
	local stars = done.Review.Stars

	-- Boosts and costs that last a number of builds: this was one of them.
	data.LowPayBuilds = math.max(0, data.LowPayBuilds - 1)
	data.StarBuilds = math.max(0, data.StarBuilds - 1)
	if data.StarBuilds == 0 then
		data.StarStack = 0
	end
	if stars == 5 then
		data.StarStack = math.min(data.StarStack + 1, Fans.StarStackMax)
		data.StarBuilds = Fans.StarBuilds
		Extras.Count(data, "FiveStar")
	end
	if stars >= 4 then
		data.ReviewCombo += 1
		Extras.Count(data, "GoodReview")
	else
		data.ReviewCombo = 0
	end

	local newReview = not data.ReviewsSeen[done.Review.Id]
	if newReview then
		data.ReviewsSeen[done.Review.Id] = true
		Extras.Count(data, "NewReview")
	end
	data.CanReply = true
	data.FixCard = if stars <= 2 and (data.DayCounts.Fix or 0) < Fans.FixesPerDay then done.IdeaId or done.CardId else ""

	Extras.Count(data, "Build")
	data.SeasonApps += 1
	if done.Daily then
		Extras.Count(data, "DailyPrompt")
	elseif done.Golden then
		Extras.Count(data, "Golden")
	end
	local great = done.Skill >= BugGame.GreatScore
	local rankBefore = Ranks.At(data.TotalCounts.ExpertPoints or 0)
	if great then
		Extras.Count(data, "PerfectBugs")
		if done.GameId then
			Extras.Count(data, "Great" .. done.GameId)
		end
	end
	if done.Expert then -- an expert game the player really played: points for its rarity, until one goes wrong
		local points = if great then done.Expert * Ranks.StreakMult(data.ExpertRun) else 0
		data.TotalCounts.ExpertPoints = (data.TotalCounts.ExpertPoints or 0) + points
		data.ExpertRun = if great then data.ExpertRun + done.Expert else 0
		data.ExpertBest = math.max(data.ExpertBest, data.ExpertRun)
		if great then
			Extras.Count(data, "ExpertGreat")
		end
	end
	if data.Path ~= "" then
		Extras.Count(data, "Path" .. data.Path)
	end

	local extra: Extra = {
		Combo = data.ReviewCombo,
		FiveStar = stars == 5,
		NewReview = newReview,
		CanFix = data.FixCard ~= "",
		Coins = 0,
	}
	for rank = rankBefore + 1, Ranks.At(data.TotalCounts.ExpertPoints or 0) do
		extra.Rank = rank
		extra.Coins += give(data, { Builds = Ranks.Reward(rank) }, rng).Coins
	end
	if not done.Daily then
		data.CardBuilds[done.CardId] = (data.CardBuilds[done.CardId] or 0) + 1
		local star = table.find(Fans.MasteryBuilds, data.CardBuilds[done.CardId])
		if star then
			extra.Mastery = star
			extra.Coins += give(data, { Builds = Fans.MasteryReward[star] }, rng).Coins
		end
	end
	if not done.Daily then
		extra.Version = Extras.RollVersion(data, done.CardId, done.SpecialLuck or 1, rng)
		if not extra.Version and data.BuildsDone >= GameConfig.WelcomeShinyBuild and not next(data.ShinyApps) and not next(data.RainbowApps) then
			data.ShinyApps[done.CardId] = 1 -- everyone finds out early what Shiny is
			extra.Version = "Shiny"
		end
	end
	extra.Drop = Extras.RollDrop(data, rng)
	return extra
end

function Extras.ClaimGift(data: Data, giftId: unknown, now: number, rng: Random): Result
	for _, gift in Daily.Gifts do
		if gift.Id == giftId then
			if Daily.GiftReadyIn(data.GiftTimes, gift, now) > 0 then
				return no("NotReady")
			end
			data.GiftTimes[gift.Id] = now
			return { Ok = true, Reward = give(data, gift.Reward, rng) }
		end
	end
	return no("UnknownGift")
end

function Extras.SpinWheel(data: Data, now: number, rng: Random): Result
	if Daily.Today(now) <= data.WheelDay then
		return no("AlreadySpun")
	end
	local roll = rng:NextNumber() * 100
	local index = #Daily.Slices
	for i, slice in Daily.Slices do
		if roll < slice.Weight then
			index = i
			break
		end
		roll -= slice.Weight
	end
	data.WheelDay = Daily.Today(now)
	Extras.Count(data, "Spin")
	return { Ok = true, Slice = index, Reward = give(data, Daily.Slices[index].Reward, rng) }
end

-- The same button starts the overnight build and, once it is done, ships it.
function Extras.Overnight(data: Data, now: number, rng: Random): Result
	if data.OvernightStart == 0 then
		data.OvernightStart = now
		return { Ok = true }
	end
	if now - data.OvernightStart < Daily.OvernightSeconds then
		return no("NotReady")
	end
	data.OvernightStart = 0
	return { Ok = true, Reward = give(data, Daily.OvernightReward, rng) }
end

function Extras.Reply(data: Data, replyId: unknown, now: number, rng: Random): Result
	Extras.Roll(data, now)
	local known = false
	for _, reply in Fans.Replies do
		known = known or reply.Id == replyId
	end
	if not known then
		return no("UnknownReply")
	end
	if not data.CanReply then
		return no("NothingToAnswer")
	end
	data.CanReply = false
	Extras.Count(data, "Reply")
	if data.DayCounts.Reply > Fans.RepliesPerDay then
		return { Ok = true } -- still sent, just no more coins today
	end
	return { Ok = true, Reward = give(data, Fans.ReplyReward, rng) }
end

function Extras.Fix(data: Data, choiceId: unknown, now: number, rng: Random): Result
	Extras.Roll(data, now)
	local choice = if typeof(choiceId) == "string" then (Fans.Choices :: any)[choiceId] else nil
	if not choice then
		return no("UnknownChoice")
	end
	if data.FixCard == "" then
		return no("NothingToFix")
	end
	data.FixCard = ""
	data.CanReply = false -- the fix is the answer
	data.SlowBuilds += choice.SlowBuilds
	data.LowPayBuilds += choice.LowPayBuilds
	Extras.Count(data, "Fix")
	return { Ok = true, Reward = give(data, { Builds = choice.Builds }, rng) }
end

function Extras.ClaimGoal(data: Data, goalId: unknown, now: number, rng: Random): Result
	Extras.Roll(data, now)
	local goal = if typeof(goalId) == "string" then Goals.Find(goalId, now) else nil
	if not goal then
		return no("UnknownGoal")
	end
	if Goals.Claimed(data, goal)[goal.Id] then
		return no("AlreadyClaimed")
	end
	if not Goals.IsReady(data, goal) then
		return no("NotReady")
	end
	Goals.Claimed(data, goal)[goal.Id] = true
	return { Ok = true, Reward = give(data, goal.Reward, rng) }
end

-- Buys a look with VibeCoin if it isn't owned yet, then puts it on.
function Extras.UseLook(data: Data, lookId: unknown): Result
	local look = if typeof(lookId) == "string" then Looks.Find(lookId) else nil
	if not look then
		return no("UnknownLook")
	end
	if not Looks.Owns(data, look) then
		if not look.Cost then
			return no("NotForSale")
		end
		if data.VibeCoin < look.Cost then
			return no("NotEnoughVibeCoin")
		end
		data.VibeCoin -= look.Cost
		data.Looks[look.Id] = true
	end
	data.EquippedLooks[look.Kind] = look.Id
	return { Ok = true }
end

-- The desk shop. Buys the item if it isn't owned yet, then puts it on, or on the desk.
function Extras.UseDeskItem(data: Data, id: unknown): Result
	local item = DeskItems.Find(id)
	if not item then
		return no("UnknownItem")
	end
	if not DeskItems.Owns(data.DeskOwned, item) then
		if data.VibeCoin < item.Cost then
			return no("NotEnoughVibeCoin")
		end
		data.VibeCoin -= item.Cost
		data.DeskOwned[item.Id] = true
	end
	if item.Colors then
		data.DeskPaint[item.Kind] = item.Id
	elseif not DeskItems.SpotOf(data.DeskSpots, item) then
		local old = data.DeskSpots[item.Id]
		if old then
			old.Away = nil -- back to where it was
		else
			data.DeskSpots[item.Id] = DeskItems.FreeSpot(data.DeskSpots, item)
		end
	end
	return { Ok = true }
end

-- Moves, turns or puts away a thing. move comes from the client, so it can be anything.
function Extras.MoveDeskItem(data: Data, move: unknown): Result
	if typeof(move) ~= "table" then
		return no("UnknownItem")
	end
	local sent = move :: any
	local item = DeskItems.Find(sent.Id)
	if not item or item.Colors or not DeskItems.Owns(data.DeskOwned, item) then
		return no("UnknownItem")
	end
	for _, key in { "X", "Z", "Turn" } do
		local value = sent[key]
		if typeof(value) ~= "number" or value ~= value or math.abs(value) > 100 then
			return no("BadSpot")
		end
	end
	local x, z = DeskItems.Clamp(item, sent.X, sent.Z)
	data.DeskSpots[item.Id] = { X = x, Z = z, Turn = math.floor(sent.Turn) % DeskItems.Turns, Away = if sent.Away == true then true else nil }
	return { Ok = true }
end

local function total(copies: { [string]: number }): number
	local sum = 0
	for _, count in copies do
		sum += count
	end
	return sum
end

-- What a visitor sees of an office. Nothing private: no coins and no purchases.
function Extras.Office(data: Data): { [string]: any }
	local apps = 0
	for _ in data.AppsShipped do
		apps += 1
	end
	return {
		City = data.EquippedLooks.City,
		Mug = data.EquippedLooks.Mug,
		PetId = data.EquippedPet,
		Title = data.Title,
		Rebirths = data.Rebirths,
		Rank = Ranks.At(data.TotalCounts.ExpertPoints or 0),
		Apps = apps,
		Shiny = total(data.ShinyApps),
		Rainbow = total(data.RainbowApps),
		Stars = data.OfficeStars,
		DeskPaint = data.DeskPaint,
		DeskSpots = data.DeskSpots,
		DeskOwned = data.DeskOwned,
	}
end

-- A visitor gives an office a star: once a day for each office. The second result is what the owner gets, if anything.
function Extras.GiveStar(data: Data, owner: Data, ownerId: number, now: number, rng: Random): (Result, Given?)
	Extras.Roll(data, now)
	Extras.Roll(owner, now)
	local key = tostring(ownerId)
	if data == owner then
		return no("OwnOffice"), nil
	elseif data.StarsGiven[key] then
		return no("AlreadyStarred"), nil
	end
	data.StarsGiven[key] = true
	owner.OfficeStars += 1
	Extras.Count(data, "StarGiven")
	Extras.Count(owner, "StarGot")
	local mine = if data.DayCounts.StarGiven <= STARS_GIVEN_PAID then give(data, STAR_REWARD, rng) else nil
	local theirs = if owner.DayCounts.StarGot <= STARS_GOT_PAID then give(owner, STAR_REWARD, rng) else nil
	return { Ok = true, Reward = mine }, theirs
end

-- Uses a Keep Ticket: this app stays through every rebirth.
function Extras.Keep(data: Data, cardId: unknown): Result
	if data.KeepTickets < 1 then
		return no("NoTicket")
	end
	if not Rebirths.CanKeep(data, cardId) then
		return no("CantKeep")
	end
	data.KeepTickets -= 1
	data.KeptCards[cardId :: string] = true
	return { Ok = true }
end

-- The fuse machine: spare Shiny copies of one app become its Rainbow. Always works, no luck.
function Extras.Fuse(data: Data, cardId: unknown): Result
	if not Versions.CanFuse(data, cardId) then
		return no("NotEnoughSpares")
	end
	local id = cardId :: string
	data.ShinyApps[id] -= Versions.FuseCount
	data.RainbowApps[id] = (data.RainbowApps[id] or 0) + 1
	return { Ok = true }
end

-- Picks a startup path. The first pick can be changed right away; after that once a day.
function Extras.ChoosePath(data: Data, pathId: unknown, now: number): Result
	local path = Paths.Find(pathId)
	if not path then
		return no("UnknownPath")
	elseif data.BuildsDone < Paths.BuildsNeeded then
		return no("TooEarly")
	elseif data.Path == path.Id then
		return no("AlreadyChosen")
	end
	if data.Path ~= "" then
		if Daily.Today(now) <= data.PathDay then
			return no("TooSoon")
		end
		data.PathDay = Daily.Today(now)
	end
	data.Path = path.Id
	return { Ok = true }
end

-- Turns the harder mini-games on or off, from the next build on.
function Extras.SetExpert(data: Data, on: unknown): Result
	if typeof(on) ~= "boolean" then
		return no("BadValue")
	elseif data.BuildsDone < Paths.BuildsNeeded then
		return no("TooEarly")
	end
	data.Expert = on
	return { Ok = true }
end

-- Focus Mode: a darker, calmer look. Looks only.
function Extras.SetFocus(data: Data, on: unknown): Result
	if typeof(on) ~= "boolean" then
		return no("BadValue")
	end
	data.Focus = on
	return { Ok = true }
end

-- Wears a title the player has claimed. "" takes it off.
function Extras.UseTitle(data: Data, titleId: unknown): Result
	if titleId ~= "" and (typeof(titleId) ~= "string" or Goals.TitleName(titleId) == "") then
		return no("UnknownTitle")
	end
	if titleId ~= "" and not data.GoalsClaimed[titleId :: string] then
		return no("NotEarned")
	end
	data.Title = titleId :: string
	return { Ok = true }
end

function Extras.UseCode(data: Data, text: unknown, rng: Random): Result
	if typeof(text) ~= "string" or #text > 30 then
		return no("UnknownCode")
	end
	local code = text:upper():gsub("%s", "")
	local reward = CODES[code]
	if not reward then
		return no("UnknownCode")
	end
	if data.CodesUsed[code] then
		return no("AlreadyUsed")
	end
	data.CodesUsed[code] = true
	return { Ok = true, Reward = give(data, reward, rng) }
end

-- The player found something outside the window. Each pays once; the last one of a view brings its mug.
function Extras.Discover(data: Data, id: unknown, now: number, rng: Random): Result
	local view = Discoveries.ViewOf(id)
	if not view then
		return no("UnknownItem")
	elseif not Discoveries.CanSee(data, view) then
		return no("NotReady")
	elseif data.Discoveries[id :: string] then
		return no("AlreadyClaimed")
	end
	Extras.Roll(data, now)
	data.Discoveries[id :: string] = true
	Extras.Count(data, "Discover")
	local reward = give(data, Discoveries.Reward, rng)
	local all = Discoveries.Count(data.Discoveries, view) == #view.Items
	if all then
		data.Looks[view.Mug] = true
	end
	return { Ok = true, Reward = reward, Mug = if all then view.Mug else nil }
end

-- The player played with something on the desk.
function Extras.UseDesk(data: Data, id: unknown, now: number, rng: Random): Result
	local item = Desk.Find(id)
	if not item then
		return no("UnknownItem")
	elseif Desk.ReadyIn(data.GiftTimes, item, now) > 0 then
		return no("NotReady")
	end
	Extras.Roll(data, now)
	data.GiftTimes["Desk" .. item.Id] = now
	Extras.Count(data, "Desk")
	return { Ok = true, Reward = give(data, item.Reward, rng) }
end

return table.freeze(Extras)
