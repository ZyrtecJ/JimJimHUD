# JimJimHUD v2.2

Modular, specialization-aware curved class HUDs for **World of Warcraft: Forever** (`Interface: 16001`) — built with **no WeakAuras** and **no external libraries**.

## Core v2.2 Shared Systems
- **Run Report (`Core\RunReport.lua`)**: Quietly grades every dungeon/raid pull (`Run: N pulls • B+` pill mid-run), opens a full color-coded Report Card on exit with **`Post to party`** and **`Each pull`** view (`/jjh run` / `/jjh run demo`).
- **Tank-Spec-Only Tank Tools (`Core\TankTools.lua`)**: Active **only on Prot/Tank Warrior & Prot Paladin** — `<Mob> is on <Ally>! TAUNT!` aggro warning plus party callouts for failed taunts, major cooldowns, and interrupts (`/jjh tank test`).
- **Blizzard Cooldown Manager Combat Reader (`Core\CooldownManager.lua`)**: Per-icon alpha hiding, exact `cooldownID`/`isActive` matching, auto-opens Buffs tab, + 4-step setup guide (`/jjh setup`).
- **Dynamic Capability-Driven Settings (`Core\Options.lua`)**: Resizable Sidebar UI (8 themes, live Search, 10-color arc swatches), tabs auto-mounted per HUD & role, **Profiles & `JJH1:` Share Codes**, and **UI Error Spam suppression**.
- **Per-Element Edit Mode (`Core\EditMode.lua`)**: Snap-to-grid, gold centerlines, group drag, **arrow-key nudging** (`Shift = 8px`), gear shortcuts, mouse-wheel scaling (`/jjh edit`).
- **Standalone 10-Style Swing Timer (`Core\SwingTimer.lua`)**: Exact `PLAYER_SWING` + **40% Parry Haste**. Zero-idle CPU (`/jjh cpu [secs]`).

## Class Modules (All v2.0 Complete!)
- **Paladin v2.0** (*PaladinSealHUD* parity + Angel Wings & Proc Flare): 8 Seals (incl. *Martyrdom*), `auraInstanceID` combat binding, Weapon-Speed *Unsealed Wrath* Assistant (`cooldownID 200341`), *Holy Shield*, *Hammer of Wrath*, 3-arc *Holy* + clickable *Oath of Light* on party frames, OOC Buff Reminders, **Run Report** & **Prot Tank Tools**.
- **Warrior v2.0** (*Warcry* / *ForeverWarriorHUD* parity + Shout Shockwaves & High-Rage Simmer): Segmented spec arc (*Shield Block 2pc/7s*, *Sweeping Strikes 5pc*, *Enrage/Death Wish*), Ghost arcs, Inner Racial arc, Battle Shout + party missing list, keybound procs with stance cues, per-mob debuffs w/ `UNIT_COMBAT` miss cancellation (*Thunder Clap* 4-mob cap), stance-swapping CD bar + Trinkets/Potions/Healthstone, mid-fight Weapon Swap (`/jjh swap tank|two`), `NO SHIELD!` alert, Trainer reminder, 8 border styles in 7 colors, **Run Report** & **Tank Tools**.
- **Shaman v2.0** (*ShamanForever* parity + Storm Runes & Chain-Lightning Surges): Clickable 4-element Totem Bar + **3 Totem Sets** (`/jjh set 1|2|3`) + out-of-range marks, **Windfury Weapon/Totem proc alerts** (`/jjh wf test`), **Flame Shock** (miss-cancelled) & **Purge** magic-buff glow, Shield charge bar (`idleWhen`), **Maelstrom Weapon** 5-stack bar (`408505`), MH/OH Imbues, Shock trackers (range/mana tint), **Tremor** fear/charm/sleep warning, **Ankh / Fish Oil / Shiny Fish Scales** reagents + drowning alert, Racial countdown, and **Run Report**.

## Key Slash Commands
`/jjh` • `/jjh setup` • `/jjh edit` • `/jjh test` • `/jjh run [demo]` • `/jjh tank [test]` • `/jjh sw [test]` • `/jjh swap [tank|two]` • `/jjh wf test` • `/jjh set <1|2|3>` • `/jjh tremor [test|add]` • `/jjh purge test` • `/jjh profile <save|load|list> <name>` • `/jjh bars` • `/jjh cpu [s]` • `/jjh new` • `/jjh status`

## Automated Releases
Tagging `v*` triggers `.github/workflows/release.yml` (`BigWigsMods/packager@v2` + Discord webhook).
