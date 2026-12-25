# JimJimHUD v2.0

Modular, specialization-aware sleek curved class HUDs for **World of Warcraft: Forever** (`Interface: 16001`).

Built with **no WeakAuras** and **no external libraries** — combining real **Blizzard Cooldown Manager** in-combat tracking, **per-element Snap-to-Grid Edit Mode**, **zero-idle CPU**, a **modern resizable Sidebar Settings window (8 themes + live search)**, a **standalone 10-style Swing Timer**, and bespoke **class animations** (Paladin Angel Wings & Proc Flare, Warrior Warcry Shouts & High-Rage Simmer, Shaman Chain-Lightning Surges).

## Core v2.0 Engine
- **Real In-Combat Tracking (`Core\CooldownManager.lua`)**: Reads live stacks, charges, and duration objects from Blizzard's `Tracked Buffs` (`BuffIconCooldownViewer`), alpha-hiding duplicate icons cleanly. Guided 4-step setup via `/jjh setup`.
- **Sleek Luminous Ribbon Arcs (`Core\ArcEngine.lua`)**: Razor-thin glowing arcs with comet-head sparks, `LEFT` / `RIGHT` / `TOP` / `BOTH` placement, concentric nesting (max 2/side), 6 countdown modes, and **10-color arc swatch pickers**.
- **Per-Element Edit Mode (`Core\EditMode.lua`)**: Drag every part independently or by group with snap-to-grid, gold center crosshairs, `Shift` free-drag, right-click reset, gear icon shortcuts, and mouse-wheel scaling.
- **Standalone 10-Style Swing Timer (`Core\SwingTimer.lua`)**: Haste-aware `PLAYER_SWING` bar (*Classic, Thin line, Holy light, Ember, Frost, Arcane, Chunky, Slim gold, Fel, Shadow*), Horizontal or Vertical.
- **Modern Sidebar Settings (`Core\Options.lua`)**: Searchable, resizable, **8 window themes**, pill toggles, dropdowns, steppers, and color swatch rows.
- **Zero-Idle CPU**: Halts `OnUpdate` when idle (`0.00%` idle CPU); profile live with `/jjh cpu [secs]`.

## Paladin v2.0 (`Classes\Paladin.lua`)
Full feature parity with *PaladinSealHUD v1.7.6* + edge-aligned **Angel Wings & Celestial Proc-Flare** animations:
- **8 Seals** (incl. *Seal of Martyrdom*) with per-Seal 10-color swatches, mirrored `BOTH` mode, low-time flash & sound.
- **Unsealed Wrath Assistant**: Live Cooldown Manager stack reader (never guesses), 3 square pips, optional **Echo Icon** (`Horizontal` / `Vertical`), **un-hasted weapon-speed brackets**, plain-English `USE RIGHTEOUSNESS / COMMAND / FURY` calls.
- **Holy Shield Tracker**, **Hammer of Wrath** execute icon, **Holy Support** (*Infusion of Light*, *Light's Vigil*, *Divine Favor*, clickable *Oath of Light* on party/raid frames), and clean **OOC Clickable Buff Reminders**.

## Warrior & Shaman Modules (`Classes\Warrior.lua`, `Classes\Shaman.lua`)
Remain fully functional on v2.0 Core (scheduled for Phase 3 upgrade onto the v2.0 sleek engine).

## Slash Commands
- `/jjh` — Open settings window
- `/jjh setup` — Open 4-step in-combat tracking setup guide
- `/jjh edit` — Open/close snap-to-grid Edit mode
- `/jjh test` — Toggle full preview mode
- `/jjh sw [test]` — Standalone Swing Timer status / preview
- `/jjh uw [test|gate]` / `/jjh hs [test]` / `/jjh hw [test]` / `/jjh hl [test]` / `/jjh br [test]` — Paladin module status & previews
- `/jjh bars` — Toggle optional outer curved Health & Mana arcs (off by default)
- `/jjh scale <0.5-2.5>` / `/jjh reset` / `/jjh cpu [secs]` / `/jjh status`
- `/jjh spec <auto|...>` — Inspect or override specialization

## Automated Releases
Tagging a commit with `v*` triggers `.github/workflows/release.yml` using `BigWigsMods/packager@v2` + Discord webhook notification.
