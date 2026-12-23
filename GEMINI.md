# GEMINI.md: Client, Audio & Content Rules (Roblox Tycoon)

## Current Status
- **Current Step:** Phase 1 & Phase 2 built (`6952225`, incl. rarity bug-squash minigames, 192 prompts, and interactive tutorial); **Phase 3** client UI shells (`CoOpWindow`, `SocialWindow`, `ClansWindow`, `ComboToast`), SFX (`ComboBuild`, `RaceStart`), content draft (`src/shared/Phase3ContentDraft.luau`), and handoff brief (`src/client/Phase3UIBrief.md`) ready for server wiring once server max players is raised from `1` → `12`.
- **No Background Loops:** Never create cron jobs, recurring schedules, or background Git polling timers. Execute tasks once and finish cleanly.

- **Your UI jobs:** `design/gemini-briefs.md.txt` (do them in order) and `design/ui-style.md.txt` (how everything must look). Read both before any UI work. Claude reviews and polishes the result.

## Strict Studio Boundaries
- **Allowed Paths:** `StarterGui`, `StarterPlayer > StarterPlayerScripts`, `SoundService` (plus `ReplicatedStorage > Modules > CardConfig` ONLY when specified in a brief or missing).
- **Forbidden Paths:** NEVER create, edit, or delete anything inside `ServerScriptService` or `Workspace`.

## Sync & Contract Rules
- **Inspect First:** Always inspect `ReplicatedStorage`, `StarterGui`, `StarterPlayerScripts`, and `SoundService` via `Roblox_Studio` before creating or modifying instances.
- **Contract Sync:** Check `contract.md` and `contract.md.txt` before wiring remotes or data keys so every `RemoteEvent`, `RemoteFunction`, `ModuleScript`, and attribute matches 100%.

## Code & Game Rules
- **Technical:** Luau only, built-in Roblox APIs only, output exact Studio paths, comment only tricky lines.
- **Server Authority:** Server decides all money (`VibeCoin`), rolls, slots, upgrades, and purchases. Never compute or grant money on the client.
- **Audio:** SFX only (`Looped = false`). Zero background music. Subtle pitch/volume jitter on repeated UI SFX keeps taps fresh.
- **Content & UX:** Strictly kid-friendly (no real names, real brands, insults, or adult content). Mobile-friendly UI using Scale sizing with `UIAspectRatioConstraint` and `UITextSizeConstraint`.
