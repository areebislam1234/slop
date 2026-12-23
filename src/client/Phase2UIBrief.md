# Phase 2 UI Handoff Brief (Steps 1–2)

All client-side UI shells for **Phase 2, Step 2** (`design/p2.md.txt`) are built, visually verified in Studio (`1280×720` `SurfaceGui`, `UITheme` colors only, `TextFits = true`, zero missing glyphs), and left **`Visible = false`** by default so Phase 1 gameplay stays untouched.

> **Boundaries:** Server owns `DataStoreService`, `ProcessReceipt`, `Player.MembershipType`, offline cap calculation, streak day advancing, wheel prize rolls, and claim timers. Client only displays server payloads and sends requests. No hardcoded prices, odds, or timers on the client.

## 1. Studio Paths Created (Hidden by Default)

| Window (`StarterGui > TycoonHUD > ...`) | Key Child Paths | Trigger Slot (Existing) |
|---|---|---|
| `WelcomeBackWindow` | `Body.OfflineCard.{AmountLabel, DurationLabel}`, `Body.GoalsRow.RebirthGoal.Bar.{Fill, Amount}`, `Body.GoalsRow.NextItemGoal.ItemLabel`, `Body.ClaimButton` | Shown once on join when offline earnings `> 0` |
| `StreakWindow` | `Body.DaysRow.Day1`..`Day7` (each has `DayLabel`, `RewardLabel`, `CheckBadge`; `Day3`/`Day7` have `BadgeTag`; `Day7` uses Rare purple), `Body.BottomRow.{TomorrowLabel, ClaimButton}` | `SideRight.StreakPanel` (+ `ReadyDot`) |
| `ClaimWindow` | `Body.TiersRow.{Tier15m, Tier30m, Tier1h, Tier6h}` (each has `TimeLabel`, `RewardLabel`, `ActionButton.Label`) | `SideRight.ClaimPanel` (+ `ReadyDot`) |
| `WheelWindow` | `Body.WheelHost.{WheelDisc (Slice1..Slice8), Pointer}`, `Body.InfoPanel.{StatusLabel, SpinButton}` | Open button inside `StreakWindow` or future `SideRight` slot |

All 4 windows match `ShopWindow` / `PetsWindow` / `RebirthWindow` chrome (`Size={0.72, 0}, {0.745, 0}`, `UIAspectRatioConstraint=1.72`, `ZIndex=4`, `Header.CloseButton`) and are already wired into `TycoonHUD.HudJuice` (`popWhenShown` + tactile button bounce, respecting `GuiService.ReducedMotionEnabled`).

## 2. Phase 2 SFX Added (`SoundService > SFX`)

| Name | SoundId | Volume | PlaybackSpeed | Looped |
|---|---|---|---|---|
| `WheelTick` | `rbxasset://sounds/electronicpingshort.wav` | 0.14 | 1.65 | `false` |
| `StreakClaim` | `rbxassetid://134959003375403` | 0.52 | 1.12 | `false` |

(`CoinChaChing` stays the loudest SFX at `0.65`.)

## 3. Proposed Step 1–2 Server Contract (For Claude to Finalize in `contract.md`)

- **Step 1 (Server-only, Claude):**
  - `DataStoreService` persistence (`pcall`, retries, `BindToClose`, autosave every 60s + on leave) for all keys in `design/p2a.md`.
  - Idempotent `ProcessReceipt` (`ProcessedReceipts`) + `Player.MembershipType` Premium check (`4h` free offline cap vs `8–12h` Premium).
- **Step 2 Proposed Remotes (`ReplicatedStorage > Remotes`):**

| Name | Class | Direction | Sends | Returns |
|---|---|---|---|---|
| `ClaimOffline` (built, see contract.md) | `RemoteFunction` | C → S | nothing | `{ Ok, Amount?, Reason? }` |
| `ClaimDailyStreak` (built, see contract.md for the real result) | `RemoteFunction` | C → S | nothing | `{ Ok, Day?, Reward?, NextRewardText?, BadgeAwarded?, Reason? }` |
| `ClaimGiftTier` | `RemoteFunction` | C → S | `tierId: "Tier15m" \| "Tier30m" \| "Tier1h" \| "Tier6h"` | `{ Ok, Reward?, NextReadyAt?, Reason? }` |
| `SpinWheel` | `RemoteFunction` | C → S | nothing | `{ Ok, SliceIndex?, Reward?, NextSpinAt?, Reason? }` |
| `WelcomeBack` (not needed so far: use `Data` from `GetState`) | `RemoteEvent` | S → C | `{ OfflineCoins, AwaySeconds, CapSeconds, StreakDay, StreakClaimable, WheelReady, GiftReadyAt }` | — |

## 4. Existing Phase 2 Assets Ready for Steps 3–6

- `src/shared/Phase2ContentDraft.luau`: 50 unique validated IDs covering `DevReplies`, `FixItQuests` (`Safe`/`Bold`/`Chaos`), `CustomerStories` (3 × 5 chapters), `DailyPrompts`, `WeeklyThemes`, `Quests` (6 Daily / 6 Weekly), and 7-day `OnboardingChecklist`.
- `src/shared/TierCatalogDraft.luau`: 18 cards across 9 tiers (`Uncommon`–`Transcendental`) + 54 reviews.
- Hidden HUD slots already placed in `TycoonHUD`: `CardPickerFrame.Header.PityLabel`, `SideLeft.UpgradesButton`, `SideRight.{StreakPanel, ClaimPanel, ReviewWallPanel, QuestsPanel}`.

## 5. Rules Checklist
- Luau only, built-in Roblox APIs only, server decides all money/rolls/timers/purchases, SFX only (`Looped = false`, zero music), kid-friendly, `UITheme` colors only, `GuiService.ReducedMotionEnabled` respected.
