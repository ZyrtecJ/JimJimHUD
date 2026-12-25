# JimJimHUD

Modular, specialization-aware curved class HUDs with interactive secure buttons for **World of Warcraft: Forever** (`Interface: 16001`).

Built as a multi-class framework where each class gets its own tailored HUD aesthetic and tracking modules—currently featuring **Paladin**, **Warrior**, and **Shaman**. Works cleanly without WeakAuras using hybrid out-of-combat aura sync and combat-safe event tracking (`UNIT_SPELLCAST_SUCCEEDED`, stance-bar checks, `issecretvalue` guards).

## Features

### Core Framework
- **Curved Character-Sized Arcs**: Smooth anti-aliased custom `.tga` arc segments, radial glow bloom, leading-edge spark, and dynamic radius scaling (`HUD.RegisterStyle(...)` ready for additional layouts later).
- **Interactive Circular Medallions**: Clickable `SecureActionButtonTemplate` buttons respecting `ActionButtonUseKeyDown`, portrait-masked icons, cooldown swipes, combat-lockdown-deferred attribute updates, and right-click picker flyouts.
- **Automatic Class & Spec Detection**: Reads 3-tree Classic/Forever talent allocations via `C_Traits` or `GetTalentTabInfo`, with leveling fallback and per-character **manual spec override**.
- **Optional Health & Mana Curved Bars**: Sleek outer curved Health & Power arcs (**disabled by default**).
- **3-Tab Settings Panel** (`/jjh`): General & Layout, Spec & Bars, and a pluggable Class tab.
- **Test / Preview Mode**: Simulate live combat arcs, Echo/Charge gems, procs, and alerts out of combat.

### Paladin Module (`Classes\Paladin.lua`)
Holy Yellow-Gold & Angel Wings aesthetic (`Media\Paladin\` — layered feathered wings, celestial halo crest, and sunburst cathedral rings):
- **Left Curved Arc — Active Seal Timer**: Color-coded for *Righteousness, Command, Fury, Crusader, Justice, Light, Wisdom* with expiring pulse/sound warning and missing-seal combat alert.
- **Right Curved Arc — Spec-Adaptive + Cast/Channel Bar**:
  - **Retribution**: Exact `PLAYER_SWING` melee swing timer with twist-window highlight, **3 Echo gems** for *Unsealed Wrath* (with 3-Echo swap callout), and *Vengeance* stacks.
  - **Protection**: **Holy Shield** duration arc + **4 charge gems** (or live `PLAYER_SWING` before Holy Shield is trained), *Redoubt* / *Shieldsworn* status, and urgent **Righteous Fury Missing** alert.
  - **Holy**: **Light's Vigil** AoE *Holy Shock* window, **Infusion of Light** proc glow, *Oath of Light* status, and opt-in **5-second rule** mana regen ticker.
  - Doubles seamlessly as a curved **Spell Cast / Channel Bar** across all specs.
- **Interactive Medallions**: Primary Seal (+ Ret Twist Seal), spec-matched right cap, **Top-Center Buff & Aura Dock** (static status toggles — Aura, Self-Blessing, Spec Utility), and a bottom crescent of up to 7 known cooldown spells (unknown spells auto-hide).

### Warrior Module (`Classes\Warrior.lua`)
Blood-Red Molten Rage & Warcry Shockwaves aesthetic (`Media\Warrior\` — jagged spiked iron war-horns, spiked war-crown, riveted spiked rings, Battle Shout centerpiece, and expanding roar shockwaves on shouts/rages):
- **Left Curved Arc — Live Rage Gauge (`0..100`)**: Crimson-to-molten gradient with pulsing `DUMP!` glow above your Rage threshold, inner **Shield Block** (Prot) / **Flurry** (Fury) gem sockets, and clickable **Heroic Strike / Cleave** cap medallion.
- **Right Curved Arc — Exact `PLAYER_SWING` + Queue Highlight + Cast/Channel Bar**: Highlights **forge-orange** when *Heroic Strike* / *Cleave* is queued, includes an auto-shown concentric **Off-Hand Dual-Wield** swing arc, and doubles as a spell cast/channel bar.
- **Top-Center Stance & Shout Dock**: Clickable *Battle* / *Defensive* / *Berserker* stance buttons, **Battle Shout** tracker/missing alert, and quick *Berserker Rage* / *Bloodrage* button.
- **Reactive Proc Row & Cooldown Crescent**: Combat-safe clickable *Overpower*, *Revenge*, *Execute*, and *Victory Rush* medallions with stance-dance cues (`BATTLE` / `DEF`), plus up to 7 spec-ordered known cooldown spells.

### Shaman Module (`Classes\Shaman.lua`)
Storm Sapphire, Carved Totem Runes & Chain Lightning aesthetic (`Media\Shaman\` — edge-aligned tribal totem-stone collar, swirling Maelstrom currents, element-tinted crackling lightning surges, and carved storm-rune rings):
- **Left Curved Arc — Secret-Safe Live Mana Gauge + Inner Gems**: Fluid combat-safe Mana arc with low-Mana warning pulse, **5 Maelstrom Weapon** gems (Enhancement), **3 Flurry** gems, or **3 Shield Orb** gems (*Water / Lightning / Earth Shield*), plus a clickable **Shield** cap medallion with right-click flyout.
- **Right Curved Arc — Spec-Adaptive + Cast/Channel Bar**: Doubles as a school-tinted cast/channel bar across all specs; tracks exact `PLAYER_SWING` + dual-wield **Off-Hand inner arc** (Enhancement / leveling), **Flame Shock** window (Elemental *Lava Burst* crits), and **Riptide** 15s HoT / *Nature's Swiftness* (Restoration).
- **Top-Center 4-Element Totem Dock**: Color-ringed clickable Fire, Earth, Water, and Air totem medallions with live durations, expiring warnings, right-click pickers, **Weapon Imbue** upkeep tracker (`OH!` dual-wield warning), and *Call of the Elements* / *Totemic Recall* / *Totemic Projection* utility slot.
- **Bottom Cooldown Crescent**: Up to 7 spec-ordered known cooldown spells (unknown spells auto-hide).

## Slash Commands
- `/jjh` or `/jimjimhud` — Open options panel
- `/jjh test` — Toggle live Test / Preview mode
- `/jjh unlock` / `/jjh lock` — Unlock or lock HUD dragging
- `/jjh bars` — Toggle outer curved Health & Mana arcs (off by default)
- `/jjh spec <auto|elemental|enhancement|restoration|...>` — Check or override specialization
- `/jjh reset` — Reset HUD position to screen center
- `/jjh debug` — Print class, spec, talent tree, and module diagnostics

## Installation
1. Download or clone this repository into your WoW Forever `Interface\AddOns\` folder as `JimJimHUD`.
2. Restart the game or `/reload`.
3. Run `/jjh` to configure layout, spec override, and class alerts.

## Automated Releases
Tagging a commit with `v*` (e.g., `v1.0.0`) triggers `.github/workflows/release.yml` using `BigWigsMods/packager@v2`.
