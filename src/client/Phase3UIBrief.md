# Phase 3 UI Handoff Brief (Multiplayer)

All client-side UI shells for **Phase 3** (`design/p3.md.txt`) are built in the futuristic neon HUD style (`UITheme.Glass`, rotating `Neon` `UIStroke` with `UITheme.NeonEdge`, `UITheme.TitleFont` headers), visually verified in Studio (`1280×720` `SurfaceGui`, `TextFits = true`, zero missing glyphs), and left **`Visible = false`** by default so Phase 1–2 gameplay stays undisturbed.

> **Multiplayer Prerequisite:** Server max players is currently **1** in Roblox settings. Raise it (up to **12**, one per desk) when turning Phase 3 live.
> **Boundaries:** Server owns all wallets, Co-Op teammate multipliers, 10s Combo Build timers, free Common gifts, Vibe Off sprints & buffs, Clans, Hackathons, and Global 500-app Rush counts. No free-text startup/clan names, no entry fees, no betting, no loss mechanics.

## 1. Studio Paths Created (Hidden by Default)

| Path (`StarterGui > TycoonHUD > ...`) | Step | Key Child Paths |
|---|---|---|
| `CoOpWindow` | Step 1 | `Body.BonusBanner`, `Body.NameBar.{PreviewLabel, AdjButton, NounButton}`, `Body.SeatsRow.Seat1..Seat4`, `Body.BottomRow.{RulesLabel, LeaveButton, CreateButton}` |
| `SocialWindow` | Step 2 | `Body.SubtitleLabel`, `Body.ModesRow.{VisitCard, GiftCard, RaceCard}.ActionButton`, `Body.StatusLabel` |
| `ClansWindow` | Step 4 | `Body.TopRow.{ClanCard, HackathonCard}.JoinButton`, `Body.GlobalMilestoneCard.GlobalBar.{Fill, Amount}` |
| `ComboToast` | Step 1 | `Label` (`"⚡ 2x COMBO BUILD!"`, floats cleanly at `Pos.Y = 0.015` above windows) |

All 3 windows end in `Window`, so `HudJuice` automatically hooks `popWhenShown`, `CloseButton`, and rotating `Neon` border strokes; body buttons are also hooked into `HudJuice`'s tactile hover/press bounce (`ReducedMotionEnabled` respected).

## 2. Phase 3 SFX Added (`SoundService > SFX`)

| Name | SoundId | Volume | PlaybackSpeed | Looped |
|---|---|---|---|---|
| `ComboBuild` | `rbxassetid://134959003375403` | 0.55 | 1.28 | `false` |
| `RaceStart` | `rbxasset://sounds/electronicpingshort.wav` | 0.26 | 1.35 | `false` |

## 3. Proposed Phase 3 Server Contract (For Claude to Finalize in `contract.md`)

| Name | Class | Direction | Sends | Returns / Payload |
|---|---|---|---|---|
| `CreateStartup` | `RemoteFunction` | C → S | `adjIndex: number, nounIndex: number` | `{ Ok, Startup?, Reason? }` |
| `JoinStartup` | `RemoteFunction` | C → S | `hostUserId: number` | `{ Ok, Startup?, Reason? }` |
| `LeaveStartup` | `RemoteFunction` | C → S | nothing | `{ Ok, Reason? }` |
| `SetStartupName` | `RemoteFunction` | C → S | `adjIndex: number, nounIndex: number` | `{ Ok, Name?, Reason? }` |
| `VisitOffice` | `RemoteFunction` | C → S | `targetUserId: number` | `{ Ok, Reason? }` |
| `SendCommonGift` | `RemoteFunction` | C → S | `targetUserId: number, cardId: string` | `{ Ok, Reason? }` |
| `ChallengeVibeOff` | `RemoteFunction` | C → S | `targetUserId: number` | `{ Ok, RaceId?, Reason? }` |
| `AcceptVibeOff` | `RemoteFunction` | C → S | `raceId: number` | `{ Ok, Race?, Reason? }` |
| `JoinClan` | `RemoteFunction` | C → S | `clanId: string` | `{ Ok, Clan?, Reason? }` |
| `StartHackathon` | `RemoteFunction` | C → S | nothing | `{ Ok, Hackathon?, Reason? }` |
| `CoOpChanged` | `RemoteEvent` | S → C | `Startup?` (host, members, preset name, teammate count) | — |
| `ComboTriggered` | `RemoteEvent` | S → C | `{ CardId, PartnerName, Mult }` | — |
| `RaceUpdated` | `RemoteEvent` | S → C | `{ RaceId, EndsAt, Scores, WinnerUserId? }` | — |
| `HackathonUpdated` | `RemoteEvent` | S → C | `{ EndsAt, Top3, GlobalApps, GlobalGoal }` | — |

## 4. Creative Content Draft Ready for Phase 3

- [Phase3ContentDraft.luau](file:///Users/user/.gemini/antigravity/scratch/slop/src/shared/Phase3ContentDraft.luau) (34 unique IDs, validated, zero overlap with existing `Cards.luau`):
  - `StartupAdjectives` (20) × `StartupNouns` (20) = **400 preset names** (no free text).
  - `EndgameOffices` (`SkyscraperPenthouse`, `MoonBase`).
  - `NewPets` (`Pebble`, `Comet`, `Mochi`, `Astro`) + `BuddySkins` (4 cosmetic skins).
  - `WeeklyEvents` (4 rotating event themes, no fake scarcity).
  - `MasteryTitles` (4 titles).
  - `MythicalCards` (`Mythical03`–`Mythical06`) + `MythicalReviews` (12 reviews, 1–5 integer stars).

## 5. Open Decision (`design/p3.md.txt`)
- Clan membership & Hackathon trophies: **DataStore vs server memory?** Needs partner/user confirmation before Claude builds Step 4 persistence.
