# Changelog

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
