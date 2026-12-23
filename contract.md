# contract.md: Shared remotes, modules, data keys

Covers Phase 1, Step 1 (Core Loop). Last updated 2026-12-23.
The server decides everything. The client only sends a card Id and shows what comes back.

## Remotes (ReplicatedStorage > Remotes)

| Name | Class | Direction | Sends | Gets back |
|---|---|---|---|---|
| RequestBuild | RemoteFunction | client to server | `cardId: string` | `RequestResult` |
| UnlockCard | RemoteFunction | client to server | `cardId: string` | `UnlockResult` |
| GetState | RemoteFunction | client to server | nothing | `State`, or nil if not ready or called too fast |
| DataChanged | RemoteEvent | server to client | `Data` (the full table) | |
| BuildCompleted | RemoteEvent | server to client | `BuildResult` | |
| OfferChanged | RemoteEvent | server to client | `Offer` | |

- When a build ends, `DataChanged` fires first, then `BuildCompleted`. `DataChanged` fires even if the payout is 0.
- `DataChanged` also fires when a card is unlocked.
- `OfferChanged` fires on join and after every successful `RequestBuild`. Only cards in the current offer can be built.
- Call `GetState` once on join. If it returns nil, wait 1 second and try again.
- Rate limit, per player and per remote: 10 calls at once, then 5 per second.

### Payload shapes
```
RequestResult = { Ok: boolean, Reason: string?, Build: Build? }
  Reason (only when Ok is false):
    "NoFreeSlot"   every app slot is already building
    "UnknownCard"  the card Id is not in Cards
    "CardLocked"   the player has not unlocked this card
    "NotOffered"   the card is not in the player's current offer
    "NotReady"     player data is not loaded yet
    "TooFast"      rate limited

UnlockResult = { Ok: boolean, Reason: string? }
  Reason (only when Ok is false):
    "NotEnoughVibeCoin"  the player can't afford UnlockCost
    "AlreadyUnlocked"    already bought, or free from the start
    "UnknownCard", "NotReady", "TooFast"  same as above

Build       = { BuildId: number, CardId: string, StartTime: number, EndTime: number }
Offer       = { cardId, ... }   4 different card Ids in display order, at least 1 usable now
State       = { Data: Data, ActiveBuilds: {Build}, Offer: Offer }
BuildResult = { BuildId: number, CardId: string, Payout: number, Review: Review }
```
StartTime and EndTime use `workspace:GetServerTimeNow()`. Compare them with that, not `os.time()`.

## Shared modules (ReplicatedStorage > Shared)

| Module | Returns |
|---|---|
| GameConfig | `{ StartingVibeCoin = 0, StartingAppSlots = 1, OfferSize = 4 }` |
| Tiers | Dictionary by tier name: `{ Order, MinPayout, MaxPayout, ZeroChance, BuildSeconds }`. All 11 tiers. |
| Cards | List: `{ Id, Name, Prompt, Description, Tier, UnlockCost }`. The 6 starter cards. `Prompt` is the text the player picks. |
| Reviews | List: `{ Id, CardId, Author, Stars, Text }`. 3 per card, 18 total. |
| UITheme | HUD colors, `Button(kind)` and `Header(kind)` gradients. See design/ui-style.md. |

- `ReplicatedStorage > Modules > CardConfig` is the original content draft. The game reads `Shared > Cards` and `Shared > Reviews`, so edit those. Only its `DevReplies` (6 preset replies, for Phase 2) are not in Shared yet.
- Card Ids: `Starter01` to `Starter04` (Common), `Starter05` and `Starter06` (Rare).
- UnlockCost (draft): 0 for Starter01 to Starter04, 1,000 for Starter05, 2,500 for Starter06. 0 means free from the start.
- Review Ids: `<CardId>_R<number>`, for example `Starter01_R1`.
- Never rename or reuse an Id. Phase 2 saves card Ids in `UnlockedCards` and review Ids in `ReviewsSeen`.
- Every card needs at least one review. Stars is a whole number from 1 to 5.
- `Services > Catalog` checks this content at startup. A mistake stops the server scripts, with the reason in Output.

## Player data keys (in memory only during Phase 1)

| Key | Start value | Changes in |
|---|---|---|
| VibeCoin | 0 | Step 1 |
| Rebirths | 0 | Step 2 |
| Upgrades.BuildSpeedLevel | 0 | Step 2 |
| Upgrades.CoinMultLevel | 0 | Step 2 |
| Upgrades.DeskTier | 1 | Step 2 |
| UnlockedCards | empty | Step 1 |
| AppSlots | 1 | Step 2 (the slot limit is already enforced) |
| RebirthTokens | 0 | Step 2 |

- `Upgrades` is a nested table because Phase 2 saves one key called `Upgrades`. design/p1.md lists its three fields separately.
- Phase 2 keys that do not exist yet: StreakDay, StreakBadges, LastLoginTime, LastClaimTime, PityEpic, PityMythical, PityLegendary, ReviewsSeen, ProcessedReceipts, SeasonProgress.
- `UnlockedCards` is `{ [cardId]: true }` and lists only bought cards. A card is usable if `UnlockCost == 0` or `UnlockedCards[cardId]` is true.

## Workspace

| Path | What it is |
|---|---|
| Workspace > Office > Floor | Office floor |
| Workspace > Office > Spawn | SpawnLocation |
| Workspace > Office > Desks > Desk01 to Desk12 | One desk per player |

- Desk attribute `OwnerUserId` (number): the owner's UserId, or 0 if free. Set by the server.
- There is no character: `Players.CharacterAutoLoads` is off and a full-screen desktop covers the 3D view. Desks are kept for later steps. `BuildPrompt` was removed.
- If all 12 desks are taken, extra players get no desk but can still build.

## HUD (StarterGui, never read by the server)

Roblox does not copy StarterGui without a character, so `Main` copies each ScreenGui into PlayerGui on join.

| Path | What it is |
|---|---|
| DesktopBackground | Wallpaper behind everything |
| TycoonHUD > Taskbar, TopBar | Slots, always visible (with `RebirthPanel` and `GoalPanel` on the left/right of the taskbar) |
| TycoonHUD > VibeCoinBadge | VibeCoin counter, top right (always visible; payout coins fly here) |
| TycoonHUD > SideLeft > ShopButton, PassesButton | Calm side icon buttons that open `ShopWindow` / `PassesWindow` |
| TycoonHUD > SideRight | Empty side column reserved for later features |
| TycoonHUD > ShopWindow, PassesWindow | "Coming soon!" placeholder windows (`Visible = false`); no remotes or prices yet |
| TycoonHUD > CoinsLayer | Temporary layer for flying coins (always empty when idle) |
| TycoonHUD > CardPickerFrame > CardsGrid > Starter01 to Starter06 | One button per card. Only offered cards are visible, ordered by LayoutOrder. `FooterStrip` (unlock price) shows only while locked. |
| TycoonHUD > BuildProgressFrame | Progress bar |
| TycoonHUD > ReviewToastFrame | Review and payout |
| TycoonHUD > OpenPickerButton | "NEXT": skips the rest of the review. It skips itself after 8 seconds. |
| TycoonHUD > HudJuice (LocalScript) | Motion only |
| StarterPlayerScripts > TycoonClient (LocalScript) | Fills in and shows or hides all of the above |

## Server (ServerScriptService, never used by the client)

| Path | Job |
|---|---|
| Main (Script) | Player join and leave, answers the remotes |
| Services > PlayerData | `Load`, `Unload`, `Get`, `AddVibeCoin`, `BuyCard` |
| Services > Builds | `Request`, `GetActive`, `AddPlayer`, `RemovePlayer` |
| Services > Offers | `Deal(player)`, `Get(player)`, `RemovePlayer(player)` |
| Services > Unlocks | `IsUnlocked(data, card)`, `Request(player, cardId)` |
| Services > Payout | `Roll(tier, rng)` |
| Services > Catalog | `GetCard(cardId)`, `PickReview(cardId, rng)`, content checks |
| Services > Desks | `Assign(player)`, `Release(player)` |
| Services > RateLimiter | `AddPlayer`, `RemovePlayer`, `Allow(player, remoteName)` |

## Payout rule
On completion, the server first checks `ZeroChance` (Common 10%, all others 0%). Otherwise it rolls a whole number from the tier's MinPayout (at least 1) to MaxPayout.
