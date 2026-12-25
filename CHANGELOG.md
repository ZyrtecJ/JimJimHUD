# Changelog

## v1.0.4 (2026-12-24)

- **Exact Swing Timer Sync via `PLAYER_SWING`**: Switched the melee swing arc from estimated `PLAYER_ENTER_COMBAT` cadence to WoW Forever's native server-authoritative `PLAYER_SWING(swingDuration, swingType)` event so it never starts early when out of melee range and matches Blizzard's built-in `Main Hand` swing timer precisely. Also cleared swing state on cast end instead of guessing a fresh swing.
- **Low-Level Protection Swing Timer & Hidden Unused Gem Sockets**: Fixed `ArcEngine:SetPipsShown` showing 4 empty dark gem sockets inside the right arc on low-level Paladins who haven't unlocked *Unsealed Wrath* or *Holy Shield* yet, and enabled the live `PLAYER_SWING` arc for low-level Protection Paladins before *Holy Shield* is learned.

## v1.0.3 (2026-12-24)

- **Right Arc Doubles as a Spell Cast / Channel Bar**: Across all Paladin specs, casting or channeling any spell smoothly takes over the right curved arc (warm gold-to-white fill for casts, sky-blue drain for channels) with spell name, remaining time, and live cast icon in the top-right medallion. Out-of-combat casts automatically pop HUD opacity up to combat level while casting, then fade back to `0.25`. Toggleable via **Right Arc Cast / Channel Bar** in `/jjh` → **Paladin**.
- **Removed Top Specialization Pill**: Dropped the redundant top-center spec badge from the HUD and moved the Buff & Aura Dock and Alert Banner up for a tighter, cleaner profile.

## v1.0.2 (2026-12-24)

- **Separated Persistent Buffs & Auras from Timed Combat Arcs** *(modeled after PaladinSealHUD, Lightbringer & Pally HUD)*:
  - Moved **Aura**, **Self-Blessing**, and **Spec Utility** (*Righteous Fury* / *Oath of Light* / *Freedom*) into a clean **Top-Center Buff & Aura Status Dock** (`32px` static status/toggle icons directly below the Spec Pill). Auras never tick or trigger any countdown timer.
  - Added a dedicated **Top-Right Spec Cap Medallion** mirroring the Seal medallion on the left: **Protection** mounts clickable **Holy Shield**, **Holy** mounts clickable **Light's Vigil** / **Holy Shock** (no longer duplicated in the bottom crescent), and **Retribution** shows your equipped main-hand weapon + *Vengeance* stack badge.
- **Fixed 0-Mana Aura Triggering the Holy 5-Second Rule Arc**: Added `Compat.SpellCostsMana` so 0-mana toggles like *Devotion Aura* never trigger the FSR countdown. Made the **5-Second Mana Rule Ticker (Holy)** opt-in (disabled by default in the Paladin tab).
- **Cleaner Idle Out-of-Combat Arcs**: Removed idle `"-- / NO SEAL"`, `"-- / H-SHIELD"`, and `"REGEN"` clutter out of combat so the arcs stay sleek and quiet until you enter combat or activate a seal/proc.
- **Default Out-of-Combat Opacity → `0.25`**: Lowered `DEFAULT_DB.alphaOOC` from `0.72` to `0.25` (with a one-time migration for existing `0.72` configs) and expanded the slider range down to `0.00`.

## v1.0.1 (2026-12-24)

- **Fix Forbidden Function Error on WoW Forever (`1.60.1.16001`)**: Removed the forbidden `COMBAT_LOG_EVENT_UNFILTERED` event registration and `CombatLogGetCurrentEventInfo` handler from the Paladin module (which WoW Forever blocks even inside `pcall`). Swing timer and Unsealed Wrath Echo estimation continue smoothly via weapon attack-speed cadence and `UNIT_SPELLCAST_SUCCEEDED`.
- **Tighter Aura Event Filtering**: Scoped `UNIT_AURA` registration in the Paladin module to `"player"` via `RegisterUnitEvent`.

## v1.0.0 (2026-12-24)

- Initial release of **JimJimHUD** for **World of Warcraft: Forever** (`Interface: 16001` / `camelot`), packaged for **WoWUp** GitHub releases.
- **Modular Multi-Class Curved-Arc Framework**: Custom anti-aliased `.tga` curved character-sized arcs with radial glow bloom, leading-edge spark, dynamic radius scaling, and pluggable style registry (`HUD.RegisterStyle`).
- **Automatic 3-Tree Spec Detection & Manual Override**: Reads Classic/Forever talent allocations via `C_Traits` or `GetTalentTabInfo`, with leveling fallback and per-character spec override in `/jjh` → **Spec & Bars** or `/jjh spec <auto|holy|prot|ret>`.
- **Interactive Circular Secure Medallions**: Clickable `SecureActionButtonTemplate` buttons respecting `ActionButtonUseKeyDown`, portrait-masked icons, cooldown swipes, combat-lockdown-deferred attribute updates, and right-click picker flyouts.
- **Optional Curved Health & Mana Arcs**: Sleek outer curved Health & Power arcs with `%` readouts (**disabled by default**; toggle in `/jjh` or `/jjh bars`).
- **Paladin Module (`Classes\Paladin.lua`)**: Cathedral Gold & Radiant Light aesthetic with hybrid out-of-combat aura sync and combat-safe event tracking:
  - **Left Curved Arc**: Active Seal duration timer color-coded per Seal (*Righteousness, Command, Fury, Crusader, Justice, Light, Wisdom*) with expiring pulse/sound warning and missing-seal combat alert.
  - **Right Curved Arc (Spec-Adaptive)**: *Retribution* melee swing timer, 3 **Unsealed Wrath** Echo gems & swap callout, and *Vengeance* stacks; *Protection* **Holy Shield** duration & 4 charge gems, *Redoubt* / *Shieldsworn* status, and urgent **Righteous Fury Missing** alert; *Holy* **Light's Vigil** AoE *Holy Shock* window, **Infusion of Light** proc glow, *Oath of Light* status, and 5-second rule mana regen ticker.
  - **Interactive Medallions**: Primary Seal (+ Ret Twist Seal), active Aura (live stance-bar tracking), Self-Blessing (`[@player]` macro), spec utility (*Righteous Fury* / *Oath of Light* / *Blessing of Freedom* or *Exorcism*), and a bottom crescent of up to 7 known cooldown spells.
