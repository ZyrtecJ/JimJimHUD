# JimJimHUD

Modular, specialization-aware curved class HUDs with interactive secure buttons for **World of Warcraft: Forever** (`Interface: 16001`).

Built as a multi-class framework where each class gets its own tailored HUD aesthetic and tracking modules—starting with the **Paladin** module. Works cleanly without WeakAuras using hybrid out-of-combat aura sync and combat-safe event tracking (`UNIT_SPELLCAST_SUCCEEDED`, stance-bar checks, `issecretvalue` guards).

## Features

### Core Framework
- **Curved Character-Sized Arcs**: Smooth anti-aliased custom `.tga` arc segments, radial glow bloom, leading-edge spark, and dynamic radius scaling (`HUD.RegisterStyle(...)` ready for additional layouts later).
- **Interactive Circular Medallions**: Clickable `SecureActionButtonTemplate` buttons respecting `ActionButtonUseKeyDown`, portrait-masked icons, cooldown swipes, combat-lockdown-deferred attribute updates, and right-click picker flyouts.
- **Automatic Class & Spec Detection**: Reads 3-tree Classic/Forever talent allocations via `C_Traits` or `GetTalentTabInfo`, with leveling fallback and per-character **manual spec override**.
- **Optional Health & Mana Curved Bars**: Sleek outer curved Health & Power arcs (**disabled by default**).
- **3-Tab Settings Panel** (`/jjh`): General & Layout, Spec & Bars, and a pluggable Class tab.
- **Test / Preview Mode**: Simulate live combat arcs, Echo/Charge gems, procs, and alerts out of combat.

### Paladin Module (`Classes\Paladin.lua`)
Cathedral Gold & Radiant Light aesthetic:
- **Left Curved Arc — Active Seal Timer**: Color-coded for *Righteousness, Command, Fury, Crusader, Justice, Light, Wisdom* with expiring pulse/sound warning and missing-seal combat alert.
- **Right Curved Arc — Spec-Adaptive**:
  - **Retribution**: Melee swing timer with twist-window highlight, **3 Echo gems** for *Unsealed Wrath* (with 3-Echo swap callout), and *Vengeance* stacks.
  - **Protection**: **Holy Shield** duration arc + **4 charge gems**, *Redoubt* / *Shieldsworn* status, and urgent **Righteous Fury Missing** alert.
  - **Holy**: **Light's Vigil** AoE *Holy Shock* window, **Infusion of Light** proc glow, *Oath of Light* status, and **5-second rule** mana regen ticker.
- **Clickable Medallions**: Primary Seal (+ Ret Twist Seal), active Aura (live stance-bar tracking), Self-Blessing (`[@player]` macro), spec utility (*Righteous Fury* / *Oath of Light* / *Blessing of Freedom* or *Exorcism*), and a bottom crescent of up to 7 known cooldown spells (unknown spells auto-hide).

## Slash Commands
- `/jjh` or `/jimjimhud` — Open options panel
- `/jjh test` — Toggle live Test / Preview mode
- `/jjh unlock` / `/jjh lock` — Unlock or lock HUD dragging
- `/jjh bars` — Toggle outer curved Health & Mana arcs (off by default)
- `/jjh spec <auto|holy|prot|ret>` — Check or override specialization
- `/jjh reset` — Reset HUD position to screen center
- `/jjh debug` — Print class, spec, talent tree, and module diagnostics

## Installation
1. Download or clone this repository into your WoW Forever `Interface\AddOns\` folder as `JimJimHUD`.
2. Restart the game or `/reload`.
3. Run `/jjh` to configure layout, spec override, and class alerts.

## Automated Releases
Tagging a commit with `v*` (e.g., `v1.0.0`) triggers `.github/workflows/release.yml` using `BigWigsMods/packager@v2`.
