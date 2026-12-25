# JimJimHUD v2.1

Modular, specialization-aware curved class HUDs for **World of Warcraft: Forever** (`Interface: 16001`) — built with **no WeakAuras** and **no external libraries**.

## Core v2.1 Shared Systems
- **Run Report (`Core\RunReport.lua`)**: Quietly grades every dungeon/raid pull (tiny `Run: N pulls • B+` pill mid-run), opens a full color-coded Report Card on dungeon exit with **`Post to party`** and **`Each pull`** view (`/jjh run` / `/jjh run demo`).
- **Tank-Spec-Only Tank Tools (`Core\TankTools.lua`)**: Active **only on Prot/Tank Warrior & Prot Paladin** — `<Mob> is on <Ally>! TAUNT!` aggro warning plus party callouts for failed taunts, major cooldowns, and interrupts (`/jjh tank test`).
- **Blizzard Cooldown Manager Combat Reader (`Core\CooldownManager.lua`)**: Real in-combat stack/charge/timer tracking + 4-step setup guide (`/jjh setup`).
- **Dynamic Capability-Driven Settings (`Core\Options.lua`)**: Resizable Sidebar UI (8 themes, live Search, 10-color arc swatches), tabs auto-mounted per active HUD & role, plus **Profiles & `JJH1:` Share Codes** and **UI Error Spam suppression**.
- **Per-Element Edit Mode (`Core\EditMode.lua`)**: Snap-to-grid, gold centerlines, group drag, **arrow-key nudging** (`Shift = 8px`), gear shortcuts, mouse-wheel scaling (`/jjh edit`).
- **Standalone 10-Style Swing Timer (`Core\SwingTimer.lua`)** & **Zero-Idle CPU** (`/jjh cpu [secs]`).

## Class Modules
- **Paladin v2.0** (*PaladinSealHUD v1.7.6* parity + Angel Wings & Proc Flare): 8 Seals (incl. *Martyrdom*), Weapon-Speed *Unsealed Wrath* Assistant, *Holy Shield*, *Hammer of Wrath*, 3-arc *Holy* + clickable *Oath of Light* on party frames, OOC Buff Reminders, **Run Report** & **Prot Tank Tools**.
- **Warrior v2.0** (*Warcry 1.6.0* parity + Shout Shockwaves & High-Rage Simmer): Segmented spec arc (*Shield Block 2pc/7s*, *Sweeping Strikes 5pc*, *Enrage/Death Wish*), Ghost arcs, thin Inner Racial arc, Battle Shout + party missing list, keybound procs with stance cues, per-mob debuffs (*Thunder Clap* 4-mob cap), stance-swapping CD bar + Trinkets/Potions/Healthstone, mid-fight Weapon Swap (`/jjh swap tank|two`), `NO SHIELD!` alert, Trainer reminder, 8 border styles in 7 colors, **Run Report** & **Tank Tools**.
- **Shaman v1.3** (pending Phase 3 reference mod): Storm Runes & Chain Lightning surges, 4-element Totem Dock, Shield/Imbue upkeep, secret-safe Mana arc.

## Key Slash Commands
`/jjh` • `/jjh setup` • `/jjh edit` • `/jjh test` • `/jjh run [demo]` • `/jjh tank [test]` • `/jjh sw [test]` • `/jjh swap [tank|two]` • `/jjh profile <save|load|list> <name>` • `/jjh bars` • `/jjh cpu [s]` • `/jjh new` • `/jjh status`

## Automated Releases
Tagging `v*` triggers `.github/workflows/release.yml` (`BigWigsMods/packager@v2` + Discord webhook).
