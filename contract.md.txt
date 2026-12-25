# contract.md: Shared remotes, modules, data keys

Covers Phase 1, Phase 2 and Phase 3 Step 1. Last updated 2026-12-23.
The server decides everything. The client only sends a card Id and shows what comes back.

## Remotes (ReplicatedStorage > Remotes)

| Name | Class | Direction | Sends | Gets back |
|---|---|---|---|---|
| RequestBuild | RemoteFunction | client to server | `cardId: string, swarm: boolean?, design: Design?` (what the player made in the app maker, see App maker) | `RequestResult` |
| UnlockCard | RemoteFunction | client to server | `cardId: string` | `UnlockResult` |
| RequestRebirth | RemoteFunction | client to server | nothing | `{ Ok, Reason? }` |
| SpendRebirthToken | RemoteFunction | client to server | `perkId: string` | `{ Ok, Reason? }` |
| BuyUpgrade | RemoteFunction | client to server | `upgradeId: string` (`BuildSpeed`, `CoinMult`, `DeskTier`) | `{ Ok, Reason? }` |
| ClaimOffline | RemoteFunction | client to server | nothing | `{ Ok, Amount?, Reason? }` (`TooFast`, `NothingToClaim`) |
| ClaimDailyStreak | RemoteFunction | client to server | nothing | `{ Ok, Reward?, Reason? }` (`TooFast`, `NotReady`, `AlreadyClaimed`). `Reward = { Day, Coins, BoostBuilds, CardId?, Badge? }` |
| ClaimGift | RemoteFunction | client to server | `giftId: string` (`Tier15m`, `Tier30m`, `Tier1h`, `Tier6h`) | `Result` |
| SpinWheel | RemoteFunction | client to server | nothing | `Result` with `Slice` (1 to 8) |
| Overnight | RemoteFunction | client to server | nothing. Starts the build, or claims it when done | `Result` (no `Reward` when it only started) |
| ReplyReview | RemoteFunction | client to server | `replyId: string` | `Result` (no `Reward` after the daily limit) |
| FixIt | RemoteFunction | client to server | `choice: string` (`Safe`, `Bold`, `Chaos`) | `Result` |
| ClaimGoal | RemoteFunction | client to server | `goalId: string` | `Result` |
| UseLook | RemoteFunction | client to server | `lookId: string`. Buys it if needed, then puts it on | `Result` |
| UseTitle | RemoteFunction | client to server | `titleId: string`. Wears a claimed title; `""` takes it off | `Result` (`UnknownTitle`, `NotEarned`) |
| FuseApps | RemoteFunction | client to server | `cardId: string`. 3 spare Shiny copies of that app become 1 Rainbow | `Result` (`NotEnoughSpares`) |
| KeepApp | RemoteFunction | client to server | `cardId: string`. Uses a Keep Ticket: that app stays through every rebirth | `Result` (`NoTicket`, `CantKeep`) |
| OfficeAction | RemoteFunction | client to server | `action: string, userId: number?`: `List`; `Star` (the owner's UserId) | `List`: `{ Ok, Offices: { Office } }`. `Star`: `Result` (`OwnOffice`, `AlreadyStarred`, `NotHere`). Also `NotReady`, `TooFast`, `UnknownAction` |
| StartParty | RemoteFunction | client to server | nothing. Owners only | `{ Ok, Reason?, AllServers? }` (`TooFast`, `NotHost`, `AlreadyOn`) |
| StartPrank | RemoteFunction | client to server | prank id (from `Shared > AdminAbuse`). Owners only | `{ Ok, Reason?, AllServers? }` (`TooFast`, `NotHost`, `UnknownPrank`, `AlreadyOn`) |
| PrankStarted | RemoteEvent | server to client | prank id, who started it (display name, `""` for the Friday show), what the player got or nil | |
| UseCode | RemoteFunction | client to server | `code: string` | `Result` |
| Discover | RemoteFunction | client to server | `id: string` from `Shared.Discoveries`. Pays 1 average build once per Id. The Penthouse and Moon ones need that office | `Result`, plus `Mug` (a look Id) when a whole view is found (`UnknownItem`, `NotReady`, `AlreadyClaimed`) |
| UseDeskItem | RemoteFunction | client to server | `id: string` from `Shared.DeskItems`. Buys it if it isn't owned, then paints with it or puts it on the desk | `Result` |
| MoveDeskItem | RemoteFunction | client to server | `{ Id, X, Z, Turn, Away: boolean? }`. The server keeps it on the desk. `Away = true` puts it in storage | `Result` |
| UseDesk | RemoteFunction | client to server | `id: string` from `Shared.Desk` (`Pet`, `Rocket`, `Coffee`, `Cookie`, `Plant`, `Duck`, `Lamp`). It replaced `FindSecret` | `Result` |
| Track | RemoteEvent | client to server | `action: string`, `value: string`: `"Window"` with the open window's name (`""` when closed), or `"Want"` with a key from `Shared.Products` when a Robux price is pressed. Only for statistics: it never gives anything. Use `UIKit.Track` | none |
| ChoosePath | RemoteFunction | client to server | `pathId: string` (`Fast`, `Craft`, `Viral`) | `Result` (`UnknownPath`, `TooEarly`, `AlreadyChosen`, `TooSoon`) |
| SetExpert | RemoteFunction | client to server | `on: boolean`. Harder mini-games, from the next build on | `Result` (`BadValue`, `TooEarly`) |
| GetLeaders | RemoteFunction | client to server | `board: string` (`CoinsEarned`, `BuildsDone`, `Rebirths`, `ExpertBest`) | `{ { UserId, Name, Score } }`, or nil |
| FinishTutorial | RemoteFunction | client to server | nothing. The tutorial was finished or skipped | `Result` |
| StartupAction | RemoteFunction | client to server | `action: string, value: any?`: `Get`; `Invite` (UserId); `Join` (the host's UserId); `Leave`; `Name` (the typed name, host only) | `{ Ok, Reason?, State: StartupState?, Name: string? }` (`State` for `Get`, `Name` for `Name`) |
| ServerGoalDone | RemoteEvent | server to client | `Given`: `{ Coins, Text, Drop? }`. The server goal is full and this player helped; already paid | |
| OfficeStar | RemoteEvent | server to client | `name: string, reward: Given?`. A visitor gave this player's office a star; already paid | |
| StartupChanged | RemoteEvent | server to client | `StartupState?, combo: { With: string, Coins: number }?`. `Coins` is the rest of the double pay if that build was already done, else 0 | |
| InviteNews | RemoteEvent | server to client | `kind: "Welcome" or "Friend" or "Inviter", reward: Reward` (as in `Result`) | |
| TradeAction | RemoteFunction | client to server | `action: "Get"`, `"Offer", userId, give: {item}, want: {item}` (an empty `want` is a gift) or `"Accept", offerId` | `{ Ok, Reason?, State? }`. Reasons: `TooFast`, `NotReady`, `NotHere`, `OfferOpen`, `NoSpare`, `OfferGone`, `UnknownAction` |
| TradeNews | RemoteEvent | server to client | `kind: "Offer" or "Done", name: string, items: {item}, gift: boolean?` (items: the apps you get, empty when your gift was taken; gift: only with "Offer", true when it asks for nothing back) | |
| BuildTap | RemoteEvent | client to server | `buildId: number, tapTime: number, value: number, round: number?`. What value means depends on the mini-game (see Mini-games) | |
| SetFocus | RemoteFunction | client to server | `on: boolean`. Focus Mode | `Result` |
| PurchaseArrived | RemoteEvent | server to client | `key: string`: a pass or product from `Shared.Products` was just delivered. The client says thank you | |
| GetState | RemoteFunction | client to server | nothing | `State`, or nil if not ready or called too fast |
| DataChanged | RemoteEvent | server to client | `Data` (the full table) | |
| BuildCompleted | RemoteEvent | server to client | `BuildResult` | |
| OfferChanged | RemoteEvent | server to client | `Offer, golden: string` (card Id, or `""`), `ideas: { [cardId]: ideaId }` (which prompt each card shows; a missing one shows its own) | |

- When a build ends, `DataChanged` fires first, then `BuildCompleted`. `DataChanged` fires even if the payout is 0.
- `DataChanged` also fires when a card is unlocked.
- `OfferChanged` fires on join, after every successful `RequestBuild`, and when a payout makes a missing unlock affordable. Only cards in the current offer can be built.
- Call `GetState` once on join. If it returns nil, the save is still loading: wait 1 second and try again, for as long as it takes.
- Rate limit, per player and per remote: 10 calls at once, then 5 per second. `BuildTap` gets twice that.

### Payload shapes
```
RequestResult = { Ok: boolean, Reason: string?, Build: Build? }
  Reason (only when Ok is false):
    "NoFreeSlot"   every app slot is already building
    "UnknownCard"  the card Id is not in Cards
    "CardLocked"   the player has not unlocked this card
    "SwarmLocked"  agent swarms need Rebirth 2
    "NotEnoughVibeCoin"  the player can't afford the swarm
    "NotOffered"   the card is not in the player's current offer
    "NotReady"     player data is not loaded yet
    "TooFast"      rate limited

UnlockResult = { Ok: boolean, Reason: string? }
  Reason (only when Ok is false):
    "NotEnoughVibeCoin"  the player can't afford UnlockCost
    "AlreadyUnlocked"    already bought, or free from the start
    "UnknownCard", "NotReady", "TooFast"  same as above

Build       = { BuildId: number, CardId: string, PetId: string, StartTime: number, EndTime: number, SwarmCost: number,
                Tier: string, Boosted: boolean, UsesBoostBuild: boolean, Golden: boolean, Game: Game, IdeaId: string?,
                Teammates: number, Combo: boolean, Rush: "Viral" or "Turbo" or "Sparkle" or "Party" or nil,
                ServerParty: boolean, Expert: boolean }
              SwarmCost: paid for an agent swarm, 0 without one
              Game: the mini-game of this build, made by `MiniGames.Plan`. `Game.Id` says which one
Offer       = { cardId, ... }   4 different card Ids in display order, at least 1 usable now, and always the cheapest unlock the player can afford
State       = { Data: Data, ActiveBuilds: {Build}, Offer: Offer, Golden: string, Ideas: { [cardId]: ideaId } }
BuildResult = { BuildId: number, CardId: string, IdeaId: string?, Tier: string, Payout: number, SkillBonus: number, Expert: boolean, Review: Review, Extra: Extra }
Extra       = { Drop: Drop?, Combo: number, FiveStar: boolean, NewReview: boolean, CanFix: boolean, Mastery: number?, Coins: number,
                Version: "Shiny" or "Rainbow" or nil, Rank: number? }   Rank: the expert rank just reached
              Mastery: the star just earned (1 to 3); Coins: what it paid
Drop        = { Tier: string, CardId: string?, Coins: number }   CardId for a new app, Coins for a spare
Result      = { Ok: boolean, Reason: string?, Slice: number?, Reward: { Coins: number, Text: string, Drop: Drop? }? }
              SkillBonus: 0 to 0.5 (to 1 for an expert build), already included in Payout
StartupState = { HostId: number, StartupName: string, Members: {Member}, Invites: {Invite}, Others: {Other} }
              HostId is you when you are alone; Members always has you
Member      = { UserId, Name, PetId, City, ComboUntil: number, Build: { CardId, IdeaId?, StartTime, EndTime }? }
Invite      = { HostId, Name, StartupName, EndsAt }
Other       = { UserId, Name, Busy: boolean, InvitedUntil: number }
TradeState  = { People: { { UserId, Name, ShinyApps, RainbowApps } }, OpenUntil: number,
                Incoming: { { Id, Name, Give: {item}, Want: {item}, EndsAt } } }   OpenUntil: when your own offer ends, 0 without one
item        = "<versionId>/<cardId>", for example "Shiny/Starter01"
```
StartTime and EndTime use `workspace:GetServerTimeNow()`. Compare them with that, not `os.time()`.

## Shared modules (ReplicatedStorage > Shared)

| Module | Returns |
|---|---|
| GameConfig | `{ StartingVibeCoin = 0, StartingAppSlots = 1, OfferSize = 4, WelcomeLuck = { 1, 0.5, 0.5 }, BoostMult = 2, SkillBonusMax = 0.5, AppIncomeShare = 1/500, AppIncomeEverySeconds = 5, OfflineShare = 0.25, OfflineCapSeconds = 4h, OfflineCapPremiumSeconds = 8h, OfflineMinSeconds = 5min }` |
| | `WelcomeLuck`: a new player's first builds pay at least this share of the tier's MaxPayout. |
| AppIncome | `PerSecond(data)`: VibeCoin per second from shipped apps, with the pet, rebirth and desk bonuses. The server pays with it and the HUD shows it. |
| Rebirths | `Cost(rebirths)`, `CoinMult(rebirths)`, `StartingVibeCoin(perks)`, `TimeCut(perks)`, `MonitorSkin(rebirths)`, `Perks`, `KeptUnlocks`, `Kept` (the ids of those), `CanKeep(data, cardId)` |
| Upgrades | `List`, `Cost(id, level)`, `TimeCut(levels)`, `CoinBonus(levels)`, `IncomeMult(levels)`, `DeskName(tier)`, `Effect(id, level)` |
| Paths | The 3 startup paths: `List`, `Find(id)`, `Get(id)`, `BuildsNeeded` |
| BuildStats | `Seconds(data, tierName)`, `CoinMult(data, petId)`, `StarBoost(data)`: every build bonus in one place. The server builds with it; the cards show it. |
| Swarm | `RebirthsNeeded`, `TimeMult`, `IsUnlocked(rebirths)`, `Cost(data, tierName)`, `PaysBack(cost)` |
| Startup | Co-Op numbers (`MaxMembers`, `TeammateBonus`, `ComboSeconds`, `ComboMult`, `InviteSeconds`), `MinNameLength`, `MaxNameLength`, `RenameSeconds`, `RetrySeconds`, `CleanName(text)`, `CoinMult(teammates)` |
| Invite | Friend invite rewards: `BuildsNeeded`, `MaxFriends`, `Welcome`, `Reward`, `LookFriends`, `LookId` |
| Events | `Rush(now, partyEnd?)`: the rush or live party, if it is running, and the seconds left. `Theme(now)`, `WeekLeft(now)`, `PartyEnd()`, `Gives(rushId, bonus)`, `ServerPartyLeft(now)`, `ServerPartyMult`, `Holidays`, `HolidayNow(now)` (the holiday or nil, its key, seconds left), `ServerGoalEach`, `ServerGoalReward`, and what each rush does |
| AdminAbuse | `Pranks` (id, icon, name, seconds, wait, reward), `Find(id)`, `Show(now)`: is the Friday show on, seconds until it ends or starts, which prank it is on; `FirstShow`, `ShowEvery`, `ShowSeconds`, `PrankEvery` |
| Versions | Shiny and Rainbow apps: `List` (chance, income), `Copies`, `IncomeMult`, `CanGive`, `Spares`, `CanFuse`, `FuseCount`, `IsUnfair`, `Pages` |
| MiniGames | The 20 mini-games: plans, rules and scores. The server scores with it, the client draws with it. |
| BugGame | Rules of Squash, one of the 8: `Level(tierOrder, expert)`, `Plan`, `New`, `Tap`, `Score`, `WasPlayed`, `GreatScore`, `ExpertBonusMult`. The server scores with it; the client shows hits with it. |
| Tiers | Dictionary by tier name: `{ Order, MinPayout, MaxPayout, ZeroChance, BuildSeconds }`. All 11 tiers. |
| Cards | List: `{ Id, Name, Icon, Prompt, Description, Tier, UnlockCost }`. All 28 cards. `Prompt` is the text the player picks. |
| Ideas | 192 more prompts, 8 per card, with 2 reviews each: `For[cardId]`, `List`, `Get(ideaId)`, `Pick(cardId, last, rng)`. Add new ones only at the end of a card's list: their Ids (`Starter01_I1`) are saved. |
| Reviews | List: `{ Id, CardId, Author, Stars, Text }`. The reviews of each card's own prompt, 3 per card. The others are in `Ideas`. |
| Rewards | What a reward is: `{ Builds?, BoostBuilds?, BoostSeconds?, LookId?, Drop? }`. `Builds` = coins worth that many average builds. |
| Daily | Gifts, wheel slices, overnight build, and the Prompts of the Day with their reviews |
| Drops | Drop chances and pity |
| Ranks | Expert ranks: `Count`, `Needs(rank)`, `At(points)`, `Name(rank)`, `Icon(rank)`, `StreakMult(run)`, `Reward(rank)` |
| Goals | Quests, first steps, review milestones, the season, the week's event, holidays, album pages, rare collections, titles |
| Updates | What's new, newest first: `{ Name, Code, Reward, Lines }`. Add one at the top with every update. Its code works by itself |
| Fans | Replies, fix-its, customer stories, star boost and mastery numbers |
| Looks | City and mug looks |
| PetView | Client only. `Show(tile, petId)` puts a small living pet in an icon (Passes window). `Fill(viewportFrame, petId)` does the same in a frame that is already there (Pets window). It only moves while it can be seen. A new pet gets its own moves in `MOVES` |
| AppDesign | The lists of the app maker: `Symbols`, `Badges`, `Shapes`, `Colors`, `Themes`, `Features`. `Find`, `Wants(ideaId or cardId)`, `Bonus(design, key)`, `Clean(value)` (server check), `Random(rng)` |
| AppArt | Client only. `Logo(parent, design, icon, z)` and `Phone(parent, z)` draw an app |
| DeskItems | The desk shop: `Kinds`, `List`, `Start`, `Find`, `Owns`, `SpotOf`, `Clamp`, `FreeSpot`, `Turns` |
| DeskModels | Client only. `Build(id)` makes the 3D thing, `Show(parent, id)` its picture |
| Desk | The 7 things on the desk with a key: `List` (`Id`, `Key`, `Word`, `Emoji`, `Reward`), `Find(id)`, `ReadyIn(giftTimes, item, now)`, `WaitSeconds` (10 min). The timer is `Data.GiftTimes["Desk" .. Id]`. The tricks are in `StarterPlayerScripts > DeskKeys`. Only one key shows at a time: the thing the mouse is near, or else a hint at one that pays. Hold the key half a second to fill its bar; letting go early does nothing. Phones hold a finger on the thing, controllers hold Y. Keep W, A, S, D, Space and numbers free for the mini-games |
| Products | Everything sold for Robux, and the badge ids. A product has `Coins` (VibeCoin pack), `BoostSeconds`, `PartySeconds` (server party) or `KeepTickets`. A pass can bring a pet (`PetId`). `Chips` are the short tags that say what you get; the price is only on the button |
| UIKit | Client only. Rows, buttons and sections for windows, `OnData`, `Ask`, `Celebrate`, `News`. Feedback: `Refuse(reason, price?)` for anything that didn't work, `Win(text, gui?)` for anything gained, `Burst(gui?)` for stars. Show, don't tell: use `Chips(row, { "+⏱️ -25%" })` instead of a sentence (`+` green, `-` red, `*` gold, at most three). Every new action must use one of them. `Springy(button, piece?, whole?)` gives a button its squish and spring: every new button must use it (`Kit.Button` already does). For controllers: `OnController`, `ButtonIcon`, `Rumble` |
| HudMoves | Client only. The shows for what players do most: `Pick` (card flies into the monitor), `Deal` (cards land one by one, a pause before a Rare or better), `Stars`, `Flop`, `ShowWindow` (closing shrinks), `Upgrade(id)`. They play on top of the game: never make a player wait for one, and skip the motion with `ReducedMotionEnabled` |
| UITheme | HUD colors, `Button(kind)` and `Header(kind)` gradients. See design/ui-style.md. |

- `ReplicatedStorage > Modules > CardConfig` is the original content draft. The game reads `Shared > Cards` and `Shared > Reviews`, so edit those. Only its `DevReplies` (6 preset replies, for Phase 2) are not in Shared yet.
- Card Ids: `Starter01` to `Starter04` (Common), `Starter05` and `Starter06` (Rare).
- UnlockCost (draft): 0 for Starter01 to Starter04, 1,000 for Starter05, 2,500 for Starter06. 0 means free from the start.
- Review Ids: `<CardId>_R<number>`, for example `Starter01_R1`.
- Never rename or reuse an Id. Phase 2 saves card Ids in `UnlockedCards` and review Ids in `ReviewsSeen`.
- Every card needs at least one review. Stars is a whole number from 1 to 5.
- `Services > Catalog` checks this content at startup. A mistake stops the server scripts, with the reason in Output.

## Player data keys (all saved)

| Key | Start value | Changes in |
|---|---|---|
| VibeCoin | 0 | Step 1 |
| Rebirths | 0 | Rebirth |
| Upgrades.BuildSpeedLevel | 0 | `BuyUpgrade`, max 10. A rebirth resets it. |
| Upgrades.CoinMultLevel | 0 | `BuyUpgrade`, max 10. A rebirth resets it. |
| Upgrades.DeskTier | 1 | `BuyUpgrade`, max 3. A rebirth resets it. |
| UnlockedCards | empty | Step 1 |
| AppSlots | 1 | Rebirth perk `ExtraSlot` |
| RebirthTokens | 0 | Rebirth |
| TokenPerks | `{ StartingCoin = 0, StartingSpeed = 0, ExtraSlot = 0 }` | Rebirth. Level of each perk. |
| AppsShipped | `{}` | Step 1. `{ [cardId]: true }`: apps finished at least once. Each one earns App Income. |
| OwnedPets | `{ Byte = true }` | `{ [petId]: true }` |
| EquippedPet | `"Byte"` | One pet at a time |
| SwarmPending | 0 | Paid for swarms still building. Given back on the next join if the build never finished. |
| LastSeenTime | 0 | `os.time()` of the last save. 0 for a new player. |
| OfflineCoins | 0 | Earned while away, waiting to be claimed. |
| OfflineSeconds | 0 | How long the apps worked for `OfflineCoins`. |
| StreakDay | 0 | Daily rewards claimed ever. Day 8 is day 1 of the next week. |
| StreakClaimDay | 0 | `Streak.Today()` of the last claim (days since 1970, UTC). |
| StreakBadges | {} | `Day3`, `Day7` once earned. |
| BoostBuilds | 0 | How many more builds pay `GameConfig.BoostMult` times as much. |
| BuildsDone | 0 | Step 1. Finished builds ever. Never reset by a rebirth. |

| BoostSeconds | 0 | Boost time left. Only runs in the game. Used before `BoostBuilds`; they never stack. |
| CoinsEarned | 0 | VibeCoin earned ever, for the leaderboard |
| PartySeconds | 0 | Bought server party time left. Only runs in the game |
| KeepTickets | 0 | Bought with Robux and not used yet |
| KeptCards | {} | `{ [cardId]: true }` from drops, passes and Keep Tickets. A rebirth keeps these. They are in `UnlockedCards` too. |
| PityEpic, PityMythical, PityLegendary | 0 | Drop rolls since the last one of that tier or better |
| CardBuilds | {} | `{ [cardId]: count }` for mastery stars |
| ReviewsSeen | {} | `{ [reviewId]: true }` |
| StoryProgress | 0 | Customer story chapters read |
| StarStack, StarBuilds | 0 | Five-star boost: how strong, and for how many more builds |
| ReviewCombo | 0 | Good reviews in a row |
| CanReply, FixCard | false, "" | Whether the last review can be answered; the app or idea with an open fix-it |
| TutorialDone | false | The tutorial was finished or skipped |
| InvitedBy | 0 | UserId of the friend who invited this new player |
| InviteDone | false | Got the reward for being invited |
| InvitesPaid | 0 | Friends this player was already paid for, up to `Invite.MaxFriends` |
| ShinyApps, RainbowApps | {} | `{ [cardId]: copies }`. Kept through rebirths |
| SlowBuilds, LowPayBuilds | 0 | Builds left with a fix-it cost |
| AppDesigns | {} | `{ [cardId]: Design }`, the last design of each app |
| Discoveries | {} | `{ [id]: true }`, found outside the window. Kept through rebirths |
| DeskOwned | {} | `{ [itemId]: true }`, bought in the desk shop. Kept through rebirths |
| DeskPaint | `DeskItems.Start` | `{ [kind]: itemId }`, the color that is on |
| DeskSpots | {} | `{ [itemId]: { X, Z, Turn, Away? } }`. A missing one stands at its first place |
| GiftTimes | {} | `{ [giftId]: os.time() }` when its timer started |
| WheelDay, DailyPromptDay | 0 | Day number of the last spin and the last Prompt of the Day |
| OvernightStart | 0 | `os.time()`, or 0 when nothing is building |
| CountDay, CountWeek | 0 | The day and week the counts are for |
| DayCounts, WeekCounts, TotalCounts | {} | `{ [event]: count }` for the quests |
| HolidayKey | "" | The last holiday that started, with its year, like `Winter2026` |
| HolidayCounts | {} | Like `WeekCounts`, since that holiday started |
| DayClaimed, WeekClaimed, HolidayClaimed, GoalsClaimed | {} | `{ [goalId]: true }` |
| Path, PathDay | "", 0 | The startup path (`Shared.Paths`), and the day of the last switch |
| Expert | false | Wants the harder mini-games |
| Focus | false | Focus Mode is on |
| ExpertRun, ExpertBest | 0, 0 | Points of great expert games in a row: now, and the best ever (leaderboard) |
| BestPayout, PlaySeconds | 0, 0 | For the STATS window |
| OfficeStars | 0 | Stars from visitors, ever |
| StarsGiven | {} | `{ [UserId as text]: true }`, the offices this player gave a star today |
| Season, SeasonApps, SeasonClaimed | 0, 0, {} | Start over when `Goals.Season` goes up |
| Looks, EquippedLooks | {}, `{ City, Mug }` | Owned and worn looks |
| StartupName | `""` | The startup name the player typed. Always send it through the text filter before anyone sees it |
| Title | `""` | Id of the title the player wears (goals of kind `Title`), or `""` |
| CodesUsed | {} | Each pays once |
| Premium, Passes | false, {} | Checked with Roblox on every join. `Premium` is true with Roblox Plus (`HasRobloxSubscription`) or the older Roblox Premium |
| PassGifts | {} | One-time pass contents already given |
| FunnelSteps | {} | `{ [list]: step }`, the last step sent for each list in `Services.Funnel` |
| ProcessedReceipts | {} | Last 100 purchase ids, so nothing is delivered twice |

- `Upgrades` is a nested table because it is saved as one key called `Upgrades`. design/p1.md lists its three fields separately.
- `UnlockedCards` is `{ [cardId]: true }` and lists only bought cards. A card is usable if `UnlockCost == 0` or `UnlockedCards[cardId]` is true.

## Workspace

| Path | What it is |
|---|---|
| Workspace > Office > Floor | Office floor |
| Workspace > Office > Spawn | SpawnLocation |
| Workspace > Office > Desks > Desk01 to Desk12 | One desk per player |

- Desk attribute `Rebirths` (number): the owner's rebirths. `StarterPlayerScripts > MonitorSkins` draws the gemstone monitor from it, using `ReplicatedStorage > MonitorGem` (the cut gem, kept in Studio only).
- Desk attribute `OwnerUserId` (number): the owner's UserId, or 0 if free. Set by the server.
- There is no character: `Players.CharacterAutoLoads` is off. The camera sits at the player's own desk, facing `DeskXX > Screen`, and the HUD is drawn on that screen.
- `DeskXX > Decor` (lamp, mug, plant, duck, notes) is only for looks. The pretty version is `ReplicatedStorage > DeskProps` (Studio only): `DeskDecor` puts one copy on the desk the player looks at and hides the plain parts there. The mug copies the color of `Decor > Mug`. `BuildPrompt` was removed.
- The view out of the window is `ReplicatedStorage > CityView` (a model built around the monitor's screen, kept in Studio only). `StarterPlayerScripts > CityView` puts a copy behind the player's own desk, hides that desk's `Decor > BackWall`, and runs the clouds, cars, blimp, lights and fireworks. Rarer apps get bigger fireworks. All of it is still when reduced motion is on.
- Lighting (set in Studio only): `ClockTime` 15.7, `Brightness` 2, `Ambient` and `OutdoorAmbient` 105, 135, 165 (lighter blues burn out the white things on the desk), an `Atmosphere` with `Density` 0.2, and a `ColorCorrection` with `Contrast` 0.05 and `Saturation` 0.1. `FocusClient` dims the brightness and both ambients.
- Server size is a setting on Roblox, not in the code. Startups need more than 1. 12 at most: one per desk.
- If all 12 desks are taken, extra players get no desk but can still build.

## HUD (StarterGui, never read by the server)

Roblox does not copy StarterGui without a character, so `Main` copies everything in StarterGui into PlayerGui on join.

| Path | What it is |
|---|---|
| TycoonHUD (SurfaceGui) | Drawn on the monitor. Fixed 1280 x 720 canvas on every device. TycoonClient sets `Adornee`. |
| TycoonHUD > Wallpaper | Desktop background. `Art` holds the city, stars and floating symbols; HudJuice moves them. Keep it dimmer than the panels. |
| TycoonHUD > RebirthPanel | Rebirth count and progress to the next rebirth. Tap it to open RebirthWindow. |
| TycoonHUD > RebirthWindow | What a rebirth gives, keeps and resets, plus the token perks (`StarterPlayerScripts > RebirthClient`) |
| TycoonHUD > UpgradesWindow | The three upgrades (`StarterPlayerScripts > UpgradeClient`). Opened by `SideLeft > UpgradesButton`; its ReadyDot shows when one is affordable. |
| TycoonHUD > StreakWindow | The 7-day streak (`StarterPlayerScripts > StreakClient`). Opened by `SideLeft > StreakPanel`. |
| TycoonHUD > VibeCoinBadge | Top right. The count and goal bars climb as each flying coin lands. |
| TycoonHUD > CoinsLayer | Holds the flying coins (made by HudJuice) |
| TycoonHUD > SideLeft | UpgradesButton, PetsButton, StreakPanel (GIFTS) |
| TycoonHUD > Dock | A ScreenGui: ShopButton, DeskButton, PassesButton, TeamButton. `SideButtons` puts them beside the monitor, or in a row below it when there is no room. |
| TycoonHUD > ShopWindow, PassesWindow, LooksWindow | VibeCoin packs, boosts and codes; passes; looks (`ShopClient`), and the Focus Mode switch (`FocusClient`) |
| TycoonHUD > ClaimWindow, WheelWindow, OvernightWindow, QuestsWindow, SeasonWindow | Free rewards (`RewardsClient`) |
| TycoonHUD > ReviewsWindow, AppsWindow, LeadersWindow, ReplyWindow, FixWindow | Reviews, apps and drop chances, top 10, answers (`FansClient`) |
| TycoonHUD > Dock > TeamButton, CoOpWindow, ComboToast | Startups (`StartupClient`). `CoOpWindow > Body > List` is page two: invites and the players here |
| TycoonHUD > EventPill | The next rush, the week's event, a holiday and the server goal, one after the other (`EventsClient`). Tap: Quests |
| TycoonHUD > TradeWindow | Swapping spares (`TradeClient`). A tab next to Apps |
| TycoonHUD > FuseWindow | The fuse machine (`FuseClient`). A tab next to Trade |
| TycoonHUD > KeepWindow | Keep an app through rebirths (`KeepClient`). A tab next to Rebirth; the Shop opens it too |
| TycoonHUD > PathWindow, StatsWindow | Startup paths and expert mode; rare collections and lifetime numbers (`PathClient`). Tabs next to Upgrades |
| TycoonHUD > OfficesWindow | Visit the other players' offices (`OfficesClient`). A tab next to Team |
| TycoonHUD > WhatsNewWindow | The newest update and its free code (`WhatsNewClient`). A tab next to Looks. Opens by itself once per visit until the code is used, from 10 builds on |
| TycoonHUD > SocialWindow, ClansWindow | Hidden shells for Phase 3 Steps 2 and 4. Not used yet |
| TycoonHUD > Coach, CoachRing, CoachMouse, CoachDone | The tutorial: what the pet says, the green ring, the moving mouse, the goodbye (`Tutorial`) |
| TycoonHUD > TabStrip, NewsBanner | Tabs between windows that belong together; news at the top (`HudExtras`) |
| TycoonHUD > SideRight > IncomePanel | App Income per second. Hidden at 0. Not a button. |
| TycoonHUD > GoalPanel | Cheapest locked app and progress to its price. Hidden when everything is unlocked. |
| TycoonHUD > Taskbar, TopBar | Slots, always visible |
| TycoonHUD > CardPickerFrame > CardsGrid > Starter01 to Starter06 | One button per card. Only offered cards are visible, ordered by LayoutOrder. `FooterStrip` (unlock price) shows only while locked. |
| TycoonHUD > BuildProgressFrame | Progress bar |
| TycoonHUD > ReviewToastFrame | Review and payout |
| TycoonHUD > OpenPickerButton | "NEXT": skips the rest of the review. It skips itself after 6 seconds (4 for the first 5 builds, 3 with Auto-Next). |
| TycoonHUD > HudJuice (LocalScript) | Motion only |
| TycoonHUD > OpenWindow, News (BindableEvents) | Fire `OpenWindow` with `"Shop"` to show `ShopWindow`, `""` to close (this also closes the review), `"Back"` to close only the window. Fire `News` with a text for the banner. |
| StarterPlayerScripts > TycoonClient (LocalScript) | Fills in and shows or hides all of the above |
| StarterPlayerScripts > GamepadClient (LocalScript) | Controllers and consoles; see "Console and controllers" |

## Server (ServerScriptService, never used by the client)

| Path | Job |
|---|---|
| Main (Script) | Player join and leave, answers the remotes |
| Services > PlayerData | `Load`, `Unload`, `Get`, `AddVibeCoin`, `CountBuild`, `BuyCard` |
| Services > Builds | `Request`, `GetActive`, `AddPlayer`, `RemovePlayer` |
| Services > Offers | `Deal(player)`, `ShowAffordableUnlock(player)`, `Get(player)`, `RemovePlayer(player)` |
| Services > Unlocks | `IsUnlocked(data, card)`, `Request(player, cardId)` |
| Services > Payout | `Roll(tier, rng, minShare?)` |
| Services > Catalog | `GetCard(cardId)`, `PickReview(cardId, rng)`, content checks |
| Services > RebirthShop | `Rebirth(player)`, `BuyPerk(player, perkId)` |
| Services > Desks | `Assign(player)`, `Release(player)`, `ShowRebirths(player, rebirths)`, `ShowTier(player, tier)` |
| Services > Extras | The rules of everything free in Phase 2. Pure functions on the data, checked by Tests. |
| Services > Passes, Purchases | Pass ownership, Roblox Plus and Premium, receipts |
| Services > Funnel | Tells Roblox analytics where players stop (see "Where players stop") |
| Services > Leaders | Leaderboards (`OrderedDataStore`, off in Studio) |
| Services > UpgradeShop | `Buy(player, upgradeId)` |
| Services > RateLimiter | `AddPlayer`, `RemovePlayer`, `Allow(player, remoteName, more?)` |

## Pets
| Pet | Price (draft) | Perk (draft) |
|---|---|---|
| Byte (cat) | free, owned from the start | Builds pay +10% |
| Zippy (bunny) | 4,000 | Builds take 20% less time |
| Dozer (owl) | 8,000 | App Income x2 |
| Nova (dragon) | 25,000 | Builds pay +25% |
| Pebble (turtle) | 250,000 | App Income x3 |
| Comet (hamster) | 1,000,000 | Builds take 30% less time |
| Mochi (axolotl) | 4,000,000 | Builds pay +50% |
| Astro (phoenix) | 25,000,000 | Builds pay +60% and take 25% less time |
| Buzz (bee) | free: ship 50 apps | Builds pay +20% |
| Bloop (octopus) | free: 7 daily gifts | Builds pay +35% |
| Boo (ghost) | free: 50 great mini-games | Builds take 25% less time |
| Rosie (fox) | free: 1 new friend invited | Builds pay +40% |
| Frosty (penguin) | free: 5 rebirths | App Income x4 |
| Flutter (pink butterfly) | pass `PetFlutter`, 99 R$ | Builds pay +50%, same as Mochi |
| Rex (dinosaur) | pass `PetRex`, 79 R$ | Builds take 30% less time, same as Comet |
| Starla (unicorn) | pass `PetStarla`, 149 R$ | Same as Astro |

- `Shared > Pets`: the list and numbers. `ReplicatedStorage > Pets`: the models, named by Id (kept in Studio only).
- RemoteFunction `BuyPet(petId)` returns `{ Ok, Reason? }`. Reasons: `TooFast`, `NotReady`, `UnknownPet`, `AlreadyOwned`, `NotEnoughVibeCoin`, `KeepGoing` (an earned pet that isn't reached yet), `NotForSale` (a pass pet). Also used to take an earned pet. A new pet is equipped at once.
- RemoteFunction `EquipPet(petId)` returns `{ Ok, Reason? }`. Reasons: `TooFast`, `NotReady`, `NotOwned`.
- `Services > PetShop` checks both. The pet equipped when a build starts gives every bonus for that build. It is saved as `PetId` in the build, which the client also receives in `RequestBuild` and `GetState`.
- Fixed prices, never random. A pass pet is never stronger than a pet everyone can get by playing (Tests checks it), and the title for all pets doesn't need them. Passes with Id 0 can't be bought yet.
- Every model has parts named `Tech`: the glowing face rim, metal joints and lights that make it look like a little robot. `Eye`, `Sparkle` and `Mouth` are moved by the scripts.
- Sound: `SoundService > SFX > PetVoice`. PetClient bends it into a different cheer per pet, for every finished build and when a pet is equipped.
- Sound: `SFX > Quack` is the desk duck (APM "Duck Squawk", Roblox's licensed library). `PlaybackRegion` cuts out just the quack.
- Speech: `StarterPlayerScripts > PetTalk` types a line from `Shared > PetLines` into `StarterGui > PetSpeech`, with garbled babble (`SFX > PetTalk`) and a moving mouth. PetClient names the pet `workspace.DeskPet` with attributes `PetId` and `Talking`.
- Client: `StarterPlayerScripts > PetClient`, `TycoonHUD > PetsWindow`, `TycoonHUD > SideLeft > PetsButton`.

## Mini-games
Played while an app builds, in `TycoonHUD > BugPanel`. `Shared > MiniGames` has the rules, `BugSquash` draws Squash and `MiniGameModes` seven and `MiniGameModes2` twelve (they share `MiniGameParts`). Every rarity gets harder.
| Game | What to do | `value` in `BuildTap` |
|---|---|---|
| Squash | Tap the lane as the bug reaches the ring | lane |
| Catch, Ride | Steer | position, 0 to 1 |
| Launch | Hold, then let go | 1 hold, 0 let go |
| Copy | Repeat the pads | pad |
| Plug | Drag plugs to sockets | plug * 10 + socket |
| Find | Find the picture | picture |
| Sort | Swipe left or right | 1 left, 2 right |
| PopUp | Close the ad with its X | corner: 1 and 2 on top, 3 and 4 below |
| Shadow | Pick who the shadow belongs to | choice |
| Count | Count them, pick the number | choice |
| Cups | Follow the folder with the file | place |
| Drop | Drop the package on the truck | position, 0 to 1 |
| Tune | Drag until the waves match | position, 0 to 1 |
| Spell | Tap (or type) the letters in order | tile |
| Match | Find the pairs | card * 100 + card |
| Slice | Swipe through the spam, not the bombs | number of the target |
| Jump | Over the bugs, under the birds | height, 0 to 1 |
| Boss | Hold to snack while the boss naps | 1 while holding |
| Maze | Drag the robot to the wifi | the way: 1, then each step as a digit in base 4 (0 left, 1 right, 2 up, 3 down) |
- A game that one of today's open quests asks for comes about half of the time (`wanted` in `MiniGames.Pick`).
- Each move sends `BuildTap` with `workspace:GetServerTimeNow()`. The server refuses moves more than 1 second old and keeps the real score.
- A great score also counts as `Great<Game>` (for example `GreatSort`) for quests.
- Score 0 to 1 gives up to +50% payout and lowers the chance of a 0 (a perfect game never pays 0). Not playing costs nothing.
- `TycoonHUD > BuildShown` (BindableEvent): TycoonClient fires it with the `Build` it puts on screen.

- Sounds: every game plays `SFX > Game<Id>` (`GameSquash`, `GameSort`...), so a new game needs one. `Perfect` sparkles on top where a hit can also be just good, `Whiff` is a tap that hit nothing, `Cheer` is a full bonus on a Rare or better build.

## Sounds
- All in `SoundService > SFX`. Only Roblox's own (`rbxasset://`), Pro Sound Effects or APM: many others in the Creator Store are copied from real games.
- `Kit.Play(name, pitch?)`. With a pitch it plays a copy, so quick ones can overlap.
- Wins have three sizes: `UnlockSuccess` (bought something), `StreakClaim` (got a reward), `ComboBuild` (a cheer, for the biggest moments).
- Emoji newer than 2020 show as an empty box in Roblox. Look at a new one in the game first.

## Rebirth
- Costs 150,000 VibeCoin, then doubles each time: 150K, 300K, 600K... From the 17th on it only grows 10% each time (draft). The button asks for a second tap.
- Gives: +1 to the coin multiplier for builds and App Income (x2, x3...), 1 Rebirth Token, and the next gemstone monitor (Topaz, Ruby, Emerald, Sapphire, Amethyst, Diamond, then repeats).
- Keeps: pets, AppsShipped (App Income), tokens and perks, BuildsDone, and the 2 cheapest unlocks.
- Resets: VibeCoin, all other unlocks, `Upgrades`.
- Perks (draft): `StartingCoin` +50,000 VibeCoin after each rebirth (1 token, max 5), `StartingSpeed` builds 5% faster (1 token, max 5), `ExtraSlot` +1 app slot (3 tokens, max 2). Speed and slots work right away.
- `RequestRebirth` reasons: `TooFast`, `NotReady`, `NotEnoughVibeCoin`. `SpendRebirthToken` reasons: `TooFast`, `NotReady`, `UnknownPerk`, `MaxLevel`, `NotEnoughTokens`.

## Startup paths and expert mode
- Both are free and optional, and open after 15 builds (`Paths.BuildsNeeded`). A rebirth keeps them.
- `Fast`: 25% less time, 10% less pay. `Craft`: 25% more time, 50% more pay. `Viral`: five-star boosts twice as strong, 10% less pay. All come out at about 1.2x per second. Paths never change gifts, quests or App Income.
- The first pick can be changed right away; after that once a day (UTC).
- Every build on a path counts as `PathFast`, `PathCraft` or `PathViral` in `TotalCounts`.
- Expert mode: 25% tighter timing, 20% less time between bugs, 20% faster bugs, and twice the bonus (up to +100%).
- Expert streak: every great game (70% or more) adds the rarity's order (Common 1 to Transcendental 11). A worse one ends the streak. A build nobody tapped in doesn't count. `ExpertBest` never goes down.
- Expert ranks: 30, from Intern I to Legend III. A great expert game gives the rarity's order in points, times 1 to 5 (one more for every 25 streak points). Points are `TotalCounts.ExpertPoints` and never go down. Every rank pays coins and shows on the whole screen. Skill only, never for sale.

## Rare collections
- 5 goals of kind `Collection` in `Shared > Goals`, claimed with `ClaimGoal`. Each needs 4 apps as Rainbow and gives a mug that is never sold.

## Titles
- 29 goals of kind `Title` in `Shared > Goals`, claimed with `ClaimGoal` like the others (saved in `GoalsClaimed`). Each pays once and can be worn with `UseTitle`.
- `TycoonHUD > TitlesWindow` (`TitlesClient`), a tab next to TOP 10. The worn title is on a golden plaque under the monitor, and teammates see it: every member in the startup state has `Title`.
- To give a Roblox badge with a title, put the badge id in `Shared.Products.Badges` under the title's Id. 0 = no badge.

## Rebirth offices
- Two looks of kind `City` with `Rebirths`: `Penthouse` (Rebirth 5) and `MoonBase` (Rebirth 10). Looks only, never for sale, nothing extra is saved: `Looks.Owns` checks `Data.Rebirths`.
- `StarterPlayerScripts > OfficeViews` (ModuleScript) builds what is outside the window. `CityView` swaps it in.

## Agent swarm (from Rebirth 2)
- The switch `CardPickerFrame > Header > SwarmButton` sets the attribute `SwarmOn` on `TycoonHUD`. `SwarmClient` runs the switch and the agents that fly around the monitor.
- Costs 25% of the build's average payout. The build takes half the time and pays double the cost back on top of its normal payout, so it can never lose coins. All numbers are drafts.
- The catch: half the time to earn it, and the mini-game is just as fast.

## Welcome back
- While a player is away, their apps earn 25% of App Income, for up to 4 hours (8 with Roblox Plus or the Longer Offline pass). Breaks under 5 minutes don't count. All numbers are drafts.
- The server works it out when the save loads and keeps it in `OfflineCoins`. TycoonClient opens `WelcomeBackWindow` on join if any are waiting.
- Closing the window in any way claims the coins. Unclaimed coins stay in the save for next time.
- There is no `WelcomeBack` remote: everything the window needs is in `Data`.
- The pet says a `Back` line from `PetLines`.

## Daily streak
- `Shared.Streak` has the rules and rewards; the server gives them and the window shows them. All numbers are drafts.
- One claim per day. A new day starts at midnight UTC. Missing days only pauses the streak. After day 7 it starts over.
- Days 1, 3, 4 and 6 pay coins, counted in average builds of the player's best app (3, 5, 6, 12), so they grow with the player.
- Days 2 and 5 give 5 and 10 boosted builds that pay 2x. A boost is used up when its build is done.
- Day 7 unlocks the cheapest locked Rare app, or pays 20 builds of coins if there is none.
- Days 3 and 7 set `StreakBadges`, and award the Roblox badge once its id is in `Shared.Products.Badges`.
- The window opens on join when a reward is ready (after Welcome back, if that shows), but not for a player without any apps.
- `TycoonHUD > PayCoins` (BindableEvent): StreakClient fires it with the coins so TycoonClient flies them.
- StreakClient sets the attribute `StreakClaimed` on `TycoonHUD`; the pet says a `Streak` line.

## Saving
- `Services > Profile` holds the data shape and the rules that change many keys at once. `Services > SaveStore` reads and writes. `Services > PlayerData` decides when.
- Data store `PlayerData`, key `Player_<UserId>`, value `{ Version, Data, Lock }`. Studio uses its own store, `PlayerData_Studio`.
- Saves every 60 seconds, on leave, and when the server closes.
- `Lock` lets only one server use a save. It runs out 180 seconds after the last save, in case a server crashed.
- If a save can't load, the player is kicked with a friendly message. They never start over by accident.
- New data keys: add them to `Profile.New()`. Old saves get the start value. Never rename a key.
- `ServerScriptService > Tests` checks saving and rebirth. How to run it is at the top of the script.
- `studio-backup/*.rbxm` are copies of what lives only in Studio (screens, office, city, pets, sounds, remotes). To restore one, drag it into Studio. For pets and remotes use `PetsRemotes.rbxm`, for sounds `Sounds.rbxm` (goes in SoundService); the ones in `OfficePetsSounds.rbxm` are older.

## Upgrades
Bought with VibeCoin, one level at a time. All numbers are drafts.
| Id | Each level | Max | Price |
|---|---|---|---|
| BuildSpeed | Builds take 3% less time | 10 | 1,000, then doubles |
| CoinMult | Builds pay +10% | 10 | 1,500, then doubles |
| DeskTier | My Apps x1, x1.5, x2, and a new desk: wood, marble, galaxy | 3 | 25,000, then 500,000 |

- `BuyUpgrade` reasons: `TooFast`, `NotReady`, `UnknownUpgrade`, `MaxLevel`, `NotEnoughVibeCoin`.

## Cards and offers
- 28 cards: 4 Common, 6 Mythical, and 2 in every other tier from Uncommon to Transcendental. `Icon` is the emoji on the card.
- Cards without a button in Studio get one from TycoonClient, painted with `UITheme.Tier(tierName)`.
- `StarterPlayerScripts > RareCards` makes Rare and better cards glow, shine, hop and throw 3D sparkles, stronger per tier. Off with reduced motion.
- Each offer: one of the player's two best cards, the next card to unlock, one more from their five best (or any they never built), and one from any app they own.
- Once an app has shipped, its seat shows a random prompt from `Shared.Ideas` (never the same one twice in a row). Building it counts as building that app: same tier, pay, App Income and mastery. `Build` and `BuildResult` carry `IdeaId`; the client still only sends the card Id.

## App maker
- `StarterPlayerScripts > Maker` (a ModuleScript that makes `TycoonHUD > MakerPanel`). Picking a card opens it: LOGO, STYLE, FEATURES, LOOK, a dice, BUILD IT. The very first build skips it.
- `Design`: `{ Symbol, Badge, Shape, Color, Theme, Features }`, all Ids from `Shared.AppDesign`. No typed text, so nothing can be rude. The server drops a design it doesn't know, and the build goes on without it.
- A customer says what they wish for. Each wished feature (up to 2) pays 10% more. The server works it out.
- `BuildResult` has `Design` and `DesignBonus`. The build in `RequestBuild` and `GetState` has `Design`.
- The logo comes together beside the progress bar, and shows on the review and in MY APPS.

## Desk shop
- `DeskShop` (the DESK window, `TycoonHUD > DeskWindow`) and `DeskStage` (puts things on the desk). Ten kinds: PCs, screens, keyboards, mice, pads, desks, plants, lights, toys, snacks. VibeCoin only.
- In the DESK window the camera steps back: tap or drag a thing, turn it, or put it away. What is put away stays owned.
- `DeskStage` sets `MonitorPaint` on `TycoonHUD` for `MonitorSkins`. Visitors see the desk (see Office visits).
- To add a thing: one line in `Shared.DeskItems` and one recipe in `Shared.DeskModels`. Never rename an Id, it is saved.

## Look outside (EXPLORE)
- `Dock > ExploreButton` opens `ExploreWindow` (an empty frame, so open, close and B work as always). `TycoonClient` flies the camera to the window. `ExploreClient` fills `TycoonHUD > ExploreLayer`: buttons over the things (in `Spots`), a row of "?" tiles, clues and one hint ring.
- Made like a museum trail: everything reacts every time, one hint at a time, clues say where and never how, no timers.
- `Shared.Discoveries`: 3 views, 20 things, 3 secrets (two things within 9 seconds). A full view gives a mug: `Explorer`, `Skywhale`, `Alien`. Titles: `TI_Explorer` (9), `TI_Museum` (20).
- `StarterPlayerScripts > ViewFun` builds the things and says what each one does. `CityView` places them, sets `View` on `workspace.CityView`, and hides the Baseplate.
- To add a thing: one line in `Shared.Discoveries` (secret last) and one `add(...)` in `ViewFun`. Never rename an Id, it is saved.

## Tone (for every text and sound)
A mix: about half dry and clever for older players, half playful for kids. Pets may be cute. No baby talk (yay, oopsie, wheee), no crowd cheering, and "!" only for real news, not on every button. Meme prompts (in `Shared.Ideas`) are for right now, so swap old ones out: retell the joke, and use no real people, show characters, brands, politics, or slang that is an insult. Looksmaxxing and mogging jokes are only about things (a toaster, a potato), never about how a person looks.

## Tutorial
`StarterPlayerScripts > Tutorial` runs until `TutorialDone`. A new player starts with only the prompts. One more button appears after each build (`Kit.Reached(data, name)`, builds in `UIKit`), with a one-line tip, a ring and a mouse pointer. It ends after 7 builds, or with SKIP, which shows everything.

## App Income (passive, works while AFK)
Each app shipped at least once earns 1/500 of its tier's MaxPayout per second (draft): Common 1/s, Rare 4/s. The server pays it every 5 seconds through `DataChanged`, only while the player is in the game.

## Payout rule
Builds 1 to 3 of a new player use `WelcomeLuck`: 100%, then at least 50%, then at least 50% of MaxPayout, never 0. That always covers the first Rare unlock.
After that, the server first checks `ZeroChance` (Common 10%, all others 0%). Otherwise it rolls a whole number from the tier's MinPayout (at least 1) to MaxPayout.

## Co-Op Startups (Phase 3 Step 1)
- `Services > Startups` owns the teams. They live in server memory only. Only the player's own startup name is saved (`StartupName`).
- 2 to 4 players in one server. Only the host invites, and nobody joins without an invite (it lasts 60 seconds).
- Everybody keeps their own coins, apps, slots and desk. Since there are no characters, the shared office is: the host's city in the window, and teammates' pets beside the monitor with what they are building.
- Builds pay +15% per teammate, counted when the build starts. Income and gifts are not changed.
- Combo Build: two teammates start builds within 10 seconds, and both pay 2x. Each build can combo once. If the first one was already done, that player gets the rest at once.
- The host leaving closes the startup: the others are back in their own office. Nobody loses anything.
- Players type their own startup name (2 to 20 letters), in `CoOpWindow > NameBar > NameBox`. Until then it is "<display name>'s Startup".
- The server sends every typed name through Roblox's text filter, also a saved one on join. If the filter changes it or is down, the name isn't used. One new name per 60 seconds, because Roblox limits games where names work as a chat. Never show typed text that skipped this.
- `Name` reasons: `NotHost`, `BadName`, `TooSoon`, `NotAllowed`, `TryLater`.
- `StartupClient` sets the attributes `Teammates` (number, used for the payouts on the cards) and `HostCity` (a look Id, or nil) on `TycoonHUD`.

## Office visits
- `Services > Extras` (`Office`, `GiveStar`), `OfficesClient`. A visit only moves the view: you sit at that player's desk and see their city, monitor, mug, pet and title. Your own builds and coins go on as usual. Closing the window goes home.
- `Office`: `{ UserId, Name, StartupName, City, Mug, PetId, Title, Rebirths, Rank, Apps, Shiny, Rainbow, Stars, Starred, DeskPaint, DeskSpots, DeskOwned }`. Never coins or purchases.
- One star per office per day, never your own. It pays both players 1 average build: the visitor for 5 stars a day, the owner for 10 a day. More stars still count.
- `OfficesClient` sets these attributes on `TycoonHUD` during a visit, and they are nil at home: `VisitCity`, `VisitMug`, `VisitTitle`, `VisitUserId`, `VisitPet`, `VisitDesk` (JSON of the three desk fields). Any script that shows something on or around the desk must use them first.

## Friend invites
- `Services > Invites`. Roblox tells the server who sent the invite (`GetJoinData().ReferredByPlayerId`), so the client can't fake it.
- Only someone who has never built anything counts. They get 2x for 10 builds at once. After 30 builds, both get coins worth 25 average builds and 2x for 10 builds.
- 3 friends also unlock the look Friendship City. The inviter is paid for 10 friends at most.
- The data store `Invites` (`Invites_Studio` in Studio) has one list of friend ids per inviter, `Friends_<UserId>`, so an inviter who is away is paid the next time they play.
- To show the reward in Roblox's own invite menu, make a banner: Creator Hub > Engagement > Referral Rewards. It must say the same as `Shared > Invite`.

## Events
- Everything comes from the clock (`Shared > Events`), so all servers and players see the same event and nothing is sent. Only the live party is started by hand.
- Rush: every 12 minutes, 90 seconds long, in turn: Viral (2x coins), Turbo (builds take half the time), Sparkle (5x the chance of Shiny and Rainbow). A build counts if it started during the rush.
- Week: 4 themes in turn, Monday to Sunday UTC. Three goals in the Quests window; the last one gives that week's mug. They use `WeekCounts` and `WeekClaimed`, so there are no new keys.
- "LAST DAY" shows in the real last 24 hours. Every timer is true, everything comes back, and nothing sold for Robux has a timer.
- Live party (`Services > Party`): an owner presses START on LIVE PARTY in the admin panel twice. Every server gets 3 minutes with all three rush bonuses, confetti and a message. It takes the place of a normal rush.
- Who may start it: the game's creator, and the UserIds in `HOSTS` in `Services > Party`. The server checks every time. The player attribute `PartyHost` only shows the admin panel.
- It goes out with `MessagingService` (topic `LiveParty`), and a `MemoryStore` hash map of the same name tells servers that start during the party. Each server puts the end on `ReplicatedStorage` as the attribute `PartyEndsAt`. In Studio it stays on the test server.
- Admin abuse (`Shared > AdminAbuse`, `Services > Pranks`, `AdminClient`): the same owners start pranks for everyone on every server, any time. Quests > Admin abuse > PANEL opens `AdminWindow`. Pranks: AI takeover, coin rain (2 average builds for everyone, at most once a minute), duck storm, silent disco, bug outbreak, giant pets. Free, nobody loses anything, no luck, nothing typed by hand. Big ones wait for a mini-game to end; players in the tutorial see nothing.
- The Friday show: every other Friday at 5:30 PM New York time (summer time is handled), 20 minutes, first on 8 January 2027. Every server runs it by itself from the clock: all rush bonuses, and a prank every 40 seconds. So the countdown in the event pill and in Quests is true even if no owner is there; owners can add more on top. To move it, change `FirstShow`.
- Pranks go to the other servers with `MessagingService` (topic `AdminPrank`). In Studio they stay on the test server. `AdminClient` sets the attribute `PetSize` on `TycoonHUD` for giant pets.
- Holidays: 5 a year by date (UTC): Winter 15 Dec to 5 Jan, Kindness 7 to 21 Feb, Bloom 20 Mar to 10 Apr, Splash 1 to 21 Jul, Spooky 17 Oct to 1 Nov. Three goals each; the last one gives a city look with the same Id. `CityView` lets snow, petals and so on fall past the window, and a holiday look has its weather all year.
- Server goal (`Services > ServerGoal`): 40 builds for every player who is here. Everyone who shipped at least one app for it is paid, then a new one starts. The attributes `ServerGoalHave` and `ServerGoalNeed` on `ReplicatedStorage` are the bar. Nothing is saved.
- Server party (product `ServerParty`): 15 minutes of 2x coins and 2x speed for everyone on the buyer's server, on top of any rush. Never luck. The time is `PartySeconds` in the buyer's save and only runs while they are here, so nothing is lost when they leave. If two players bought one, they take turns (`Party.Update`). The attributes `ServerPartyBy` (display name) and `ServerPartyEndsAt` on `ReplicatedStorage` tell the clients.
- Keep Ticket (product `KeepTicket`): one ticket keeps one app the player owns now. If the ticket was bought but not used, it waits in the save.
- `EventsClient` sets the attributes `ServerParty` (boolean) and `Rush` on `TycoonHUD` (`""` when none is running) for the numbers on the prompts.

## Shiny and Rainbow apps, album, trading
- Every build of a normal app can come out Shiny (1 in 50, that app earns 3x App Income) or Rainbow (1 in 500, 10x). Free only, and the chances are shown in My Apps.
- Album: one page per rarity. Ship every app on it, then own each as Shiny or Rainbow. These are goals of kind `Album`, claimed with `ClaimGoal`.
- Trading (`Services > Trades`): any Shiny or Rainbow apps for any others, 1 to 4 from each side. Or ask for nothing: then it is a gift, and the other player still has to take it. Nobody can ask for apps without giving any. Only spares (2 or more), so nobody can lose their last copy. VibeCoin can't be traded.
- Fuse machine (`Extras.Fuse`): 3 spare Shiny copies of one app always make 1 Rainbow of it. Free, no luck, and the last copy always stays, so it takes 4. It uses `ShinyApps` and `RainbowApps`; there are no new data keys.
- When a player gives over 1.5 times what they get (counted in App Income), the window warns them and asks twice. It doesn't stop the trade.
- One open offer per player, for 60 seconds. It can't be changed after sending, and the server checks everything again on accept. Offers are not saved; both players are saved right after a swap.

## Phase 2 extras
All numbers are drafts. A new window needs only a Frame named `<Name>Window` with a `Header > CloseButton`; TycoonClient finds it.

### Lucky drops
- Every finished build rolls once. Chances and pity are in `Shared.Drops` and shown in the My Apps window.
- The wheel and the overnight build can roll one too (at least the tier they promise). Gifts never do, because Auto-Collect is paid.
- A drop gives a random locked app of that tier, kept through rebirths. With none left it pays coins.
- VibeCoin packs add to `VibeCoin` only, not to `CoinsEarned`, so nobody can buy a place on the leaderboard.
- Nothing sold for Robux gives, speeds up or improves a roll. Tests checks the season and the gifts.

### Prompts
- Golden Prompt: each usable prompt has a 1 in 20 chance (at most one per offer) and pays 2x.
- Prompt of the Day: once a day after 3 builds. Always golden, and pays like the player's best app. It is spent when the build starts.

### Reviews
- 5 stars: +10% pay for 10 builds, up to +50%. Low reviews never take anything.
- 1 or 2 stars: a fix-it (5 a day). Safe has no cost, Bold makes 2 builds 50% slower, Chaos makes 10 builds pay 20% less. The cost shows before picking.
- Replies pay a little, 10 times a day. Customer stories (30 chapters) continue every few builds at first, later every 120 builds.

### Long-run goals
- Season: 30 steps, step n needs `5 * n * (n + 1)` apps. Looks at 10, 20 and 30. The window shows 10 steps at a time.
- Weekly quests: the first is always there, 4 of the other 9 change every week (`Goals.WeeklyNow`). Daily: 3 of 15.
- First visit: the third prompt is golden, and the fifth app is Shiny if the player has none yet. Free only.

### Big moments
- `BigMoments` shows rare finds, a payout 3 times the old best, and rebirths on the whole screen, one after the other, and stops when a mini-game starts. A giant pet walks past the window for rebirths, Rainbows, build 10 and every 50 builds. Calm with reduced motion.

### Shop
- `Id = 0` in `Shared.Products` means the item shows a grey price, says "Coming soon!" and can't be bought. To open it: create it in the Creator Dashboard, then paste its number.
- A product is only confirmed to Roblox after the save worked. Its receipt id is saved with it, so it is never delivered twice.
- Codes are in `Services > Extras`, on the server only.

### Not built
Prompt Queue and Pin, Instant Finish, single named cards, bundles, limited items for sale, launch event, notifications. Friend features and trading need more than one player per server.

## Console and controllers

Works on Xbox, PlayStation and any controller plugged into a computer. `GamepadClient` does it; `UIKit.OnController()` says if it is on.

- Roblox moves the highlight and A presses the chosen button. `GamepadClient` picks the first one on every screen. Locked prompts come last, so a quick A never spends coins by accident.
- B closes the window. LB and RB switch tabs, or jump to the left and right side buttons when no window is open. Y pokes the things on the desk.
- Bug game: A for one lane, Y and A for two, Y, B and A for three (top to bottom). Nothing is highlighted then. LB, RB or the D-pad go to the side buttons, and B goes back to the bugs.
- On a TV the camera sits closer (monitor at 80% of the height), so text is bigger and the edges stay inside the TV-safe area.

Rules for every new screen:

- Name it `<Name>Window`, with `Header > CloseButton` and `Body`, like the others. Then the highlight, B and the tabs work by themselves.
- Everything that can be pressed is a `GuiButton`, connected with `Activated`. `MouseButton1Click` and `MouseEnter` alone don't work on a controller.
- Long lists go in a `ScrollingFrame` right inside `Body`.
- Say "pick", "open" or "press", not "tap" or "click".
- Button pictures come from `UIKit.ButtonIcon`, never drawn by hand: PlayStation has different ones.

## Where players stop

`Services.Funnel` sends steps to Roblox. Only the published game sends them, never Studio. See them in the Creator Hub under Analytics.

| Name | Where | What it shows |
|---|---|---|
| Onboarding | Funnel | Joined, game loaded, picked a prompt, first app shipped, first unlock, first upgrade, first daily gift, first rebirth |
| Apps | Funnel | How many reach 1, 2, 3, 5, 10, 25, 50 and 100 apps |
| Minutes | Funnel | How many reach 1, 2, 3, 5, 10, 20, 30 and 60 minutes of play |
| Shop | Funnel | Each visit: opened the shop, tapped a price, bought it |
| Quit | Custom | On leaving: seconds played, what they were doing (window, mini-game or choosing), number of apps, minutes |
| Wanted | Custom | Which Robux item was pressed, once per item per visit |

- Roblox counts a skipped step as done, so a step waits until every step before it is done.
- Add new steps at the end of a list only: a player's place is saved as a number.
- Players who already had apps before this existed are left out of the first three.
- A new Robux button must call `UIKit.Track("Want", key)`.
