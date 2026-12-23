# Step 2 Client UI & Remotes Handoff Brief (Upgrades & Rebirth)

Matches `design/p1.md.txt` Step 2 and `CLAUDE.md.txt` brief rules.
All remote names, formulas, and costs below are **proposals** for partner review before editing `contract.md` or wiring `TycoonClient`.

> Luau only, built-in APIs only, server decides all money/upgrades/rebirths, SFX only (no music), strictly kid-friendly, mobile-friendly Scale layouts (`UIAspectRatioConstraint` + `UITextSizeConstraint`).

## 1. Proposed Server → Client State Additions (`DataChanged` / `GetState`)
Existing keys already reserved in `contract.md`:
- `Rebirths: number` (starts `0`)
- `Upgrades.BuildSpeedLevel: number` (starts `0`)
- `Upgrades.CoinMultLevel: number` (starts `0`)
- `Upgrades.DeskTier: number` (starts `1`, max `3`)
- `AppSlots: number` (starts `1`)
- `RebirthTokens: number` (starts `0`)

Proposed new key for token perks (confirm name before saving in Phase 2):
- `TokenUpgrades: { StartingCoinLevel: number, StartingSpeedLevel: number, ExtraSlots: number }` *(draft)*

## 2. Proposed Remotes (`ReplicatedStorage > Remotes`)

| Name | Class | Direction | Sends | Gets back |
|---|---|---|---|---|
| `BuyUpgrade` | `RemoteFunction` | Client → Server | `upgradeKey: "BuildSpeed" \| "CoinMult" \| "DeskTier"` | `{ Ok: boolean, Reason: string? }` |
| `RequestRebirth` | `RemoteFunction` | Client → Server | nothing | `{ Ok: boolean, Reason: string?, NewRebirths: number? }` |
| `SpendRebirthToken` | `RemoteFunction` | Client → Server | `perkKey: "StartingCoin" \| "StartingSpeed" \| "ExtraSlot"` | `{ Ok: boolean, Reason: string? }` |

Suggested rejection reasons: `"NotEnoughVibeCoin"`, `"MaxLevel"`, `"NotEnoughTokens"`, `"UnknownUpgrade"`, `"NotReady"`, `"TooFast"`.
Cost queries: either include `NextCosts = { BuildSpeed, CoinMult, DeskTier, Rebirth }` in `GetState()` / `DataChanged` or expose a shared formula module in `ReplicatedStorage > Shared > UpgradeConfig` so client displays authoritative prices without duplicating math.

## 3. Client UI Plan (`StarterGui > TycoonHUD`)
Designed for the verified responsive targets (`iPhone 17 Pro 750x381`, `Galaxy A06 705x338`, `iPad Pro M5 1375x1032`, touch targets ≥ `44x44`):

1. **Taskbar Buttons (compact Scale pills flanking `TopBar`):**
   - `UpgradesButton` (`🛠 Upgrades`) — opens `UpgradesPanel`, closes other overlays.
   - `RebirthButton` (`✨ Rebirth`) — shows pulsing glow badge when player meets Rebirth cost (10M draft).
2. **`UpgradesPanel` (`Frame`, centered, `MaxSize` capped to fit 705×338 landscape):**
   - 3 big horizontal rows/cards:
     - **Build Speed** — shows level, current speed bonus (e.g. `1.0x → 1.15x`), cost button.
     - **Coin Multiplier** — shows level, current mult (e.g. `1.0x → 1.25x`), cost button.
     - **Desk Tier** — shows tier `1/3 → 2/3 → 3/3` with upgrade cost (`MAXED` at tier 3).
   - Server always returns `{ Ok }` and fires `DataChanged`; button flashes green on success, coral on `"NotEnoughVibeCoin"`.
3. **`RebirthPanel` (`Frame`, centered confirmation modal):**
   - Displays current `Rebirths`, permanent multiplier (`+1x` additive per rebirth), `RebirthTokens` count, exclusive cosmetic badge preview, and Rebirth cost (`10,000,000 VC` draft).
   - Clear kid-friendly note: *"Keeps your first 2 upgrades unlocked!"*
   - Token Shop row with 3 buttons: **Starting VibeCoin**, **Starting Speed**, **Extra App Slot**.
4. **Multi-Slot Progress Bar (`BuildProgressFrame`):**
   - When `AppSlots > 1`, turn `BuildProgressFrame` into a `UIListLayout` stack of compact progress bars keyed by `BuildId` (max 3 visible stacked cleanly on phone landscape).
5. **Step 3 Preview — Guided First-Build Arrow:**
   - Soft bouncing arrow highlighting the first offered Common prompt card when `VibeCoin == 0` and no builds have completed yet (hides permanently after first completed build).

## 4. Planned Step 2 Audio (`SoundService > SFX`, all `Looped = false`)
- `UnlockSuccess` — bright rising ding when unlocking a new app tier/card.
- `UpgradeBuy` — punchy mechanical-pop chime when buying an upgrade.
- `RebirthFanfare` — short celebratory 2s arpeggio on rebirth (SFX only, never looping).
- `LockedBump` — gentle muted wooden tap when tapping a locked card the player can't afford yet.
All wired through the existing pitch/volume jitter helper in `TycoonClient` so rapid taps stay pleasant.

## 5. Creative Content Ready for Review
- [TierCatalogDraft.luau](../shared/TierCatalogDraft.luau) contains **18 new cards** (2 per tier across all 9 tiers above Rare: `Uncommon` → `Transcendental`) and **54 kid-friendly multi-sentence reviews** (3 per card: Positive, Mixed, Silly Bug), formatted to match `ReplicatedStorage.Shared.Cards` and `Shared.Reviews`.
- **Open questions for partner:**
  1. Confirm `BuyUpgrade` / `RequestRebirth` / `SpendRebirthToken` names (or adjust to match server plans).
  2. Confirm whether `Prompt` text moves into `Shared > Cards` and `OfferChanged` gets added to `contract.md.txt`.
  3. Confirm upgrade cost scaling curves, level caps, and `AppSlots` max (drafts needed before locking UI copy).
