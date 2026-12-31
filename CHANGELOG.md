# Changelog

## v2.9.17 (2026-12-30)

### Shaman Maelstrom `AuraContainer` Combat-Safety Fix (`Classes\Shaman.lua`)
- **Fixed Errors After Spending 5 Stacks & Re-Stacking**: Split the stacks view (`JJHShmMWStacksAC`) and 5-stack surge gate (`JJHShmMWFiveAC`) into **two separate `AuraContainer`s** (matching `ShamanForever`) so Blizzard's aura slot allocator never conflicts when Maelstrom Weapon is consumed by Lightning Bolt and gained again.
- **Zero In-Combat / Secret-Aura Mutations**: Added `AurasReadable()` guarding (`not InCombatLockdown()` and `not C_Secrets.ShouldAurasBeSecret()`), removed `SyncMWBoltGeometry()` from `OnUpdate()`, wrapped both `initializeFrame` callbacks in `pcall`, and sized/anchored the 5-stack lightning textures immediately on creation so nothing mutates inside or around the `AuraContainer`s during combat.
- **Deferred Setup & Clean Debug**: Only creates the native containers once Maelstrom Weapon is known (and retries safely on combat exit), skips redundant Cooldown Manager polling while native mode is active in combat, and includes `NativeMW=` in `/jjh debug`.

## v2.9.16 (2026-12-30)

### Shaman Real-Time Native `AuraContainer` 5-Point Maelstrom Weapon Tracker (`Classes\Shaman.lua`)
- **True Real-Time In-Combat & OOC Tracking**: Upgraded `JJHShmMWBar` to WoW Forever's native Blizzard `AuraContainer` API (`CustomAuraContainerTemplate`, `SetApplicationBar`, `SetApplicationCount`, `SetDurationBar`) driving spell IDs `408505` / `53817` directly from C++. Stacks `1 → 5`, the **30s buff timer drain bar**, and the **MAELSTROM X / 5** / **MAELSTROM READY!** label now update **instantaneously in real time both in combat (while values are secret!) and out of combat** with zero Cooldown Manager setup required.
- **5-Pip Masking & Native 5-Stack Surge Effects**: Added crisp dark pip dividers & hollow borders carving the native bar into 5 distinct storm-energy pips. A gated 5-stack `AuraContainer` slot drives a **gold 5-pip fill**, **5 pulsing additive sparks**, and **crackling Storm Collar lightning** automatically via pure C++ `AnimationGroup`s whenever you hit 5 stacks.
- **OOC Persistence, Click-Through & Fallback**: Empty pip sockets follow normal `alphaOOC` / `hideOOC` fading while active stacks stay at full `1.0` alpha in and out of combat; zero tooltips or mouse capture; removes Maelstrom Weapon from the Cooldown Manager setup prompt once native mode is active; keeps animated preview/fallback for `/jjh test`, `/jjh mw test`, and Edit Mode.

## v2.9.15 (2026-12-30)

### Shaman Persistent Out-of-Combat Maelstrom Weapon Self-Buff (`Classes\Shaman.lua`)
- **Persists Out of Combat & Across Pulls**: Reparented `JJHShmMWBar` to `UIParent` with `ignoreGlobalAlpha = true` so your active Maelstrom Weapon stacks stay at full visibility (even with no target, out of combat, or when **Hide Out of Combat** is enabled) until consumed or timed out — and respects `alphaOOC`/`hideOOC` normally once stacks hit `0`.
- **Reliable Stack & Transition Tracking**: Stopped `SyncBuffs()` from discarding Maelstrom data when other player buffs are secret, always syncs on `UNIT_AURA` and combat transitions, polls Maelstrom every `0.15s` both in combat and out of combat, and fixed the 1-stack Cooldown Manager bug (WoW omits the count text at 1 stack).
- **Duration Timer & 5-Stack Lightning Persistence**: Added remaining buff duration to the label (`MAELSTROM  3 / 5  (24s)` / `MAELSTROM READY!  (18s)`) and kept the 5-stack crackling lightning collar animation active out of combat until spent or expired.

## v2.9.14 (2026-12-30)

### Shaman Maelstrom Bar Tooltip Removed (`Classes\Shaman.lua`)
- Removed the hover tooltip and mouse capture from the 5-point **Maelstrom Weapon** top tracker (`JJHShmMWBar`) so it stays completely click-through (Edit Mode dragging still works normally via its overlay frame).

## v2.9.13 (2026-12-30)

### No Duplicate Right Mana Arc (`Core\ResourceArcs.lua` + `Core\Core.lua` + `Core\Options.lua`)
- When **Show Health & Mana Arcs** is enabled and a class's active primary power is **Mana** with a built-in left Mana arc (Mage, Warlock, Priest, Shaman, Hunter, and Druid in Mana forms), the outer right-side Mana arc now auto-hides so Mana is never shown twice.
- Keeps the outer left Health arc visible, keeps Paladin's outer right Mana arc visible (no built-in Mana arc), and automatically brings back the outer right Mana arc whenever a user turns off their class's built-in Mana arc or shifts into Cat/Bear form.

### Shaman 5-Point Maelstrom Weapon Top Tracker (`Classes\Shaman.lua`)
- Replaced the small single `38×38` Maelstrom icon inside the main row with a dedicated **5-point Maelstrom Weapon tracker** (`JJHShmMWBar`, Edit Mode **Maelstrom Weapon (5)**) at the top of the HUD (`0, 196`).
- Each stack lights up an individual storm-energy pip (`1–4` bright cyan, `5/5` pulsing storm-gold with **"MAELSTROM READY!"**), fires the storm-surge burst + crackling lightning collar loop when hitting 5 stacks, and tightens the remaining Shield / Imbue / Shocks row with no blank gap.
- Nudged the Windfury alert banner slightly higher (`0, 244`), broadened Maelstrom detection to check spell IDs `408498` / `408505`, and added live `1 → 5` cycling in `/jjh test`, `/jjh mw test`, and a **Preview Maelstrom** button under **Shields, Imbue & MW**.

## v2.9.12 (2026-12-29)

### Druid 6-Form Hand-Painted Blizzard Art Suite — 9/9 Classes Complete! (`Media\Druid\` + `Classes\Druid.lua`)
- **6 Unique Hand-Painted Form Artworks** (24 top-left `0x28` TGAs, `256×512` each, aligned identically to the curved thin arcs for zero-jump shapeshifting):
  - **Caster / Tree (`DruidNatureLeft/Right.tga`)**: Living ironwood, stag antlers, emerald moss/leaves, glowing cyan runes & bronze crescent moon.
  - **Cat (`DruidCatLeft/Right.tga`)**: Midnight-indigo & teal fur, silver crescent plate, curved saber claws, pink/amethyst collar charm & amber energy streaks.
  - **Bear (`DruidBearLeft/Right.tga`)**: Dire Bear slate-teal fur with white Druid spiral rune, mossy iron & bone claws, oak acorn & feathers & crimson rage embers.
  - **Moonkin (`DruidMoonkinLeft/Right.tga`)**: Midnight-blue/ivory/bronze owl wing, pale antler with dangling sun & moon medallions & starfire/solar runes.
  - **Travel / Flight (`DruidTravelLeft/Right.tga`)**: Branched forest stag antlers, emerald leaves, antique gold harness, turquoise runestones & wind-rush ribbons.
  - **Aquatic (`DruidAquaticLeft/Right.tga`)**: Twin diving orcas in ocean navy & pearl-ivory with antique gold wave filigree & glowing aqua seafoam currents.
- **Zero-Lag GPU Pre-Warming & Form-Reactive Surges**: Preloads all 6 form sets on login using hidden 1×1 textures so `UPDATE_SHAPESHIFT_FORM` is a sub-millisecond GPU swap paired with a matching additive surge flash. Matched the Cat Energy overcap glow to `DruidCatSurgeLeft.tga` and reset surge geometry cleanly between expanding bursts and Bear Rage / Eclipse / Cat 5-CP simmer glows.
- **Artwork Form Selector & Test Showcase**: Added an **Artwork form** dropdown (**Auto (Follow Form)** or pin any of the 6 forms) under **Settings → Druid HUD & Forms**, and updated `/jjh test` to cycle through all 6 forms automatically.

## v2.9.11 (2026-12-29)

### Warlock Hand-Painted T2 Nemesis Horns & Mirrored Succubus Artwork (`Media\Warlock\` + `Classes\Warlock.lua`)
- **Tier 2 Nemesis Horns & Rising Flames (Option A)**: Replaced the procedural Warlock edge textures with hand-painted segmented Nemesis helmet horns featuring glowing fel-green fissures, purple-enamel/bronze fel-eye clasp, and rising purple shadowfire & emerald fel flames (`WarlockFelLeft/Right.tga`) with silhouette-matched additive surge glow (`WarlockSurgeLeft/Right.tga`).
- **Mirrored Warlock Succubus (Option C)**: Added a hand-painted classic WoW Warlock Succubus mirrored on both sides of the curved arcs (`WarlockSuccubusLeft/Right.tga`) with crimson horns, glowing icy-cyan eyes, tattered bat wing, dark teal/gold armor bodice, coiled whip, flame-patterned legs, cloven hooves, spiked tail, and magenta-crimson Demonic Surge glow (`WarlockSuccubusSurgeLeft/Right.tga`).
- **Artwork Style Switcher**: Added an **Artwork style** dropdown under **Settings → Warlock HUD** to choose **Nemesis Horns (T2)**, **Mirrored Succubus**, or **Auto (Succubus pet)** (automatically displays the mirrored Succubus whenever your Succubus/Sayaad is summoned!). Brightened artwork during `/jjh test` and Edit Mode and updated the surge test to match the active art style.

## v2.9.10 (2026-12-28)

### Warlock Secret-Safe Execute Popup (`Classes\Warlock.lua`)
- **Execute Popup (`wl_exec`)**: Added a dedicated, movable Execute popup icon (`Drain Soul` / `Shadowburn` / `Decimation → Soul Fire`) positioned cleanly above the right cast arc (`156, 116`) with pulsing additive glow, native cooldown swipe, keybind text, range/mana dimming, optional alert sound, right-side fel/fire surge, and Edit Mode support.
- **Combat Secret-Safe HP Detection**: Uses `C_CurveUtil` step curve + `UnitHealthPercent("target", true, curve)` passed directly into `SetAlpha` when target HP is secret in combat on WoW Forever, with zero Lua arithmetic/comparisons on secret values.
- **Smart Spell Selection & Options**: Auto mode prioritizes **Soul Fire!** whenever **Decimation** procs, then ready **Shadowburn** (with Soul Shard), then **Drain Soul**. Configurable spell override, HP% threshold (10–40%), hide-on-CD, glow, sound, icon scale (70–180%), `Preview Execute` button under **DoTs & Procs**, and `/jjh exec test`.
- **Setup Guide Fix**: Fixed `WL:GetRequiredTrackedBuffs()` returning table entries instead of plain strings (filtered to learned talents) so `/jjh setup` works cleanly on Warlocks.

## v2.9.9 (2026-12-28)

### Priest Spec-Adaptive Hand-Painted Art (`Media\Priest\` + `Classes\Priest.lua`)
- **Holy & Discipline — Cathedral Halo & Seraphic Filigree**: Installed hand-painted alabaster marble, golden gothic arches, celestial-blue stained glass, and crossed-staves sunburst crest (`PriestLightLeft/Right.tga`) with silhouette-matched additive glow (`PriestSurgeLeft/Right.tga`).
- **Shadow — Twilight Eclipse & Power Word Orb**: Installed tarnished cathedral-silver & slate gothic filigree with twilight-violet runes cradling a faceted pearl-and-amethyst Eclipse orb (`PriestShadowLeft/Right.tga`) with silhouette-matched additive glow (`PriestShadowSurgeLeft/Right.tga`).
- **Automatic Spec Switching**: `Classes\Priest.lua` automatically swaps between the Cathedral Halo (Holy/Disc) and Twilight Eclipse (Shadow) artwork on spec detection/override changes, renders base art in true painted color (`SetVertexColor(1,1,1)`), brightens during `/jjh test` and Edit Mode, and keeps spec-tinted additive Halo/Shadow surge glows.

## v2.9.8 (2026-12-28)

### Rogue Hand-Painted Nightslayer & Venomfang Twin Daggers (`Media\Rogue\` + `Classes\Rogue.lua`)
- Replaced the procedural Rogue edge textures with hand-painted asymmetric Blizzard-style twin daggers:
  - **Left (`RogueBladeLeft.tga`)**: Purple shadow dagger pointing **DOWN** — dark-silver winged guard, glowing royal-purple shadow crystal, and violet-runed curved blade.
  - **Right (`RogueBladeRight.tga`)**: Green venom dagger pointing **UP** — dark-bronze fanged guard, emerald crystal, and neon-emerald poison-veined fang blade.
- Built silhouette-matched grayscale additive **Slash Surge / 5-CP Glow** layers (`RogueSurgeLeft.tga` / `RogueSurgeRight.tga`) hugging each dagger cleanly.
- Brightened the twin daggers during `/jjh test` and Edit Mode out of combat (`0.90` base alpha vs `0.42` idle OOC) and updated the toggle label to **Twin Daggers & Surge art**.

## v2.9.7 (2026-12-28)

### Mage Hand-Painted Crystalline Frostfire Spire Art (`Media\Mage\` + `Classes\Mage.lua`)
- Replaced the procedural Mage edge textures with hand-painted classic Blizzard-style **Crystalline Frostfire Spire** ornaments (`MageArcaneLeft.tga` / `MageArcaneRight.tga`): glacial frost-blue ice crystals above and molten-gold/ember fire runes below meeting at a swirling frostfire crystal nexus fitted to the thin curved HUD arcs.
- Built a silhouette-matched grayscale additive **Elemental / Proc Burst Glow** layer (`MageBurstLeft.tga` / `MageBurstRight.tga`) so per-school bursts (Hot Streak, Fingers of Frost, Clearcasting, Combustion, Ice Block, Counterspell, Arcane Power) hug the new spire cleanly.
- Brightened the Frostfire Spire during `/jjh test` and Edit Mode out of combat (`0.90` base alpha vs `0.42` idle OOC) and updated the toggle label to **Frostfire Spire & Burst art**.

## v2.9.6 (2026-12-27)

### Hunter Hand-Painted Stalker's Crest Art (`Media\Hunter\` + `Classes\Hunter.lua`)
- Replaced the procedural Hunter edge textures with hand-painted classic Blizzard-style **Stalker's Crest** ornaments (`HunterWildLeft.tga` / `HunterWildRight.tga`): seasoned dark yew wood & gunmetal ranger plate, stitched leather & antiqued bronze trim, inlaid glowing emerald ranger runes, sharp broadhead steel tips, and a recurve bow & crossed-arrows shield crest fitted to the thin curved HUD arcs.
- Built a silhouette-matched grayscale additive **Arrow-Flight / Rapid Fire Surge Glow** layer (`HunterSurgeLeft.tga` / `HunterSurgeRight.tga`) so shot surges, Bestial Wrath, and Dead Zone alerts hug the new crest cleanly.
- Brightened the Stalker's Crest during `/jjh test` and Edit Mode out of combat (`0.90` base alpha vs `0.42` idle OOC) and updated the toggle label to **Stalker's Crest & Surge art**.

## v2.9.5 (2026-12-27)

### Paladin Soaring Avenging Wrath Light Wings (`Media\Paladin\` + `Classes\Paladin.lua`)
- Replaced the procedural Paladin wings with soaring hand-painted **Avenging Wrath Light Wings** (`PaladinWingLeft.tga` / `PaladinWingRight.tga`): luminous golden-white arched wing crests, cascading feathered blades, crisp golden motes, and soft inner shoulder feathering tucked cleanly outside the thin gold HUD arcs (`0.78` scale, `±122px` anchor).
- Upgraded `Classes\Paladin.lua` to a **2-layer architecture**: base wings keep their true painted luminous colors while a dedicated additive **Seal / Proc Flare** layer (`PaladinWingFlareLeft.tga` / `PaladinWingFlareRight.tga`, `ADD` blend) breathes warm gold and expands outward tinted by your active Seal or Holy Shield flare.

## v2.9.4 (2026-12-27)

### Shaman Hand-Painted Stormcaller Crest Art (`Media\Shaman\` + `Classes\Shaman.lua`)
- Replaced the procedural Shaman edge textures with hand-painted classic Blizzard-style **Stormcaller Crest** ornaments (`ShamanStormLeft.tga` / `ShamanStormRight.tga`): dark storm-iron & carved wood, beaten bronze straps, glowing cobalt-cyan lightning runes, jagged spear tips, and a spirit-wolf crest medallion with four elemental gem accents fitted to the thin curved HUD arcs.
- Built a silhouette-matched grayscale additive **Elemental Surge Glow** layer (`ShamanLightningLeft.tga` / `ShamanLightningRight.tga`) so element-tinted Chain-Lightning surges and the Maelstrom Weapon 5-stack pulse hug the new crest cleanly.
- Brightened the Stormcaller Crest during `/jjh test` and Edit Mode out of combat (`0.90` base alpha vs `0.42` idle OOC) and updated the toggle label to **Stormcaller Crest & Surge art**.

## v2.9.3 (2026-12-27)

### Warrior Hand-Painted Forged Plate Art (`Media\Warrior\` + `Classes\Warrior.lua`)
- Replaced the procedural Warrior edge textures with hand-painted classic Blizzard-style **Forged Plate** ornaments (`WarriorHornLeft.tga` / `WarriorHornRight.tga`): riveted battle-scarred dark steel, worn bronze/brass trim, carved crimson enamel inlay, notched spearhead tips, and a crossed-swords-over-shield Warrior class crest fitted to the thin curved HUD arcs.
- Built a silhouette-matched grayscale additive **Shout / High-Rage Crimson Glow** layer (`WarriorShockwaveLeft.tga` / `WarriorShockwaveRight.tga`) so Battle/Demo/Commanding Shout shockwaves and the `>= 70%` Rage crimson simmer hug the new armor cleanly.
- Brightened the Forged Plate art during `/jjh test` and Edit Mode out of combat for easier previewing, and updated the toggle label to **Forged Plate & Shockwave art**.

## v2.9.2 (2026-12-27)

### Rogue Dual Right Arcs & `BAIL OUT!` Escape Bar (`Classes\Rogue.lua`)
- **Dual Concentric Right Arcs (Thin & Thick Modes)**: Replaced the unused inner racial arc with a dedicated inner **Spec Burst / Window Arc** (`burstArc`, toggleable in `Rogue HUD & Scheme`) paired with the outer **Upkeep Arc** (`buffArc`). Readout labels sit at opposite tips (outer bottom-right, inner top-right) so they never overlap.
  - **Combat**: Outer `Slice and Dice` (amber refresh `< 3s`) • Inner `AR + BF` (when stacked), `Adrenaline Rush`, or `Blade Flurry` (with hybrid fallbacks).
  - **Assassination**: Outer `Slice and Dice` (or `Envenom` fallback) • Inner `Venom`, `Envenom`, `Cold Blood`, or `Remorseless Attacks`.
  - **Subtlety**: Outer `Slice and Dice` (or `Hemorrhage` / `Premeditation` fallback) • Inner `Death Mark`, `Ghostly Strike` 7s opener window, `Boot Knife`, or `Premeditation`.
- **Combat-Safe Cast Timers & Test Mode**: Added combat-safe cast timers for *Envenom*, *Death Mark* / *Marked for Death*, *Hemorrhage*, and active racials, pushed *Death Mark* and *Hemorrhage* into the 5-row buff timer bars, and added live dual-arc simulation in `/jjh test`.
- **Renamed Escape Bar**: Changed the low-health escape mini action bar header, Edit Mode label, and settings labels to **`BAIL OUT!`**.

## v2.7.0 (2026-12-25)

Adds **Class #8: Rogue v2.0** (*Nightman's Rogue UI* parity + bespoke **Shadowsteel Twin Daggers, Night-Violet Stealth Mist & Venombite Edges** living artwork + additive crescent Slash Surges!).

### Rogue v2.0 (`Classes\Rogue.lua` + `Media\Rogue\`)
- **Shadowsteel Twin Daggers Artwork (`Media\Rogue\`)**: Edge-aligned gunmetal assassin daggers with alternating Night-Violet & Venombite glowing edges, crimson ruby inlays (`RogueBladeLeft.tga` / `RogueBladeRight.tga`), tintable additive **Crescent Slash Surge** layers (`RogueSurgeLeft.tga` / `RogueSurgeRight.tga`), and dagger-point ring bezel (`RogueRingFrame.tga`). Zero interior bleed, zero top crest!
- **Secret-Safe 5-Segment Combo Points Bar**: Uses Nightman's native C++ `StatusBar` segment pattern (`SetMinMaxValues(i - 1, i)` fed raw `UnitPower`), lighting cleanly even when secret in combat, shifting to crimson + subtle blade pulse at 5 CP!
- **Dual Main-Hand + Off-Hand Swing Timer**: Driven by native `PLAYER_SWING` (`MainHand` + `OffHand`) with **40% Parry Haste** on MH; off-hand bar auto-shows while dual-wielding (`OffhandHasWeapon()`).
- **Ghostly Strike 7s No-Stealth Window (`/jjh gs test`)**: Tracks Ghostly Strike's 7s window from cast (ends early if *Ambush* or *Garrote* lands!), lighting up **Garrote** & **Ambush** brightly on the Ability Row and filling the right curved arc!
- **Ability Row, Cooldowns (w/ Trinkets & Racials) & Mirrored Proc Alerts**: Tracks *Riposte* (usable glow + bouncing mirrored side alerts w/ optional sound!), *Ghostly Strike, Garrote, Ambush, Envenom, Slice and Dice, Expose Armor, Rupture, Death Mark, Kidney/Cheap Shot, Mutilate*, plus cooldown row (`Always / On CD / Ready`) including **Trinket 1 & 2** (`13/14`) and Racials.
- **3 Color Schemes (`/jjh scheme nightman|gold|venom`)**, **SnD / Envenom / GS Buff Timer Bars**, **MH & OH Weapon Poisons** (OOC reminder + **Ready Check** essentials), **Run Report**, **Edit Mode**, and **5 Dynamic Rogue Sidebar Tabs**.
- Zero `:SetAttribute`, zero CLEU, secret-safe Energy Arc.

## v2.6.0 (2026-12-25)

Adds **Class #7: Hunter v2.0** (*Nock* parity — **zero Ace3 / zero libraries / zero CLEU!** + bespoke **Wildwood Longbow & Feathered Fletching** edge-aligned living artwork & radially aligned Arrow-Flight surges!).

### Hunter v2.0 (`Classes\Hunter.lua` + `Media\Hunter\`)
- **Wildwood Bow & Fletching Artwork (`Media\Hunter\`)**: Edge-aligned dark Wildwood bow-limb collar with emerald/amber feathered fletching vanes (`HunterWildLeft.tga` / `HunterWildRight.tga`), tintable additive radially-aligned **Arrow-Flight Surge** streaks (`HunterSurgeLeft.tga` / `HunterSurgeRight.tga`), and precision **Crosshair Sight Ring** bezel (`HunterRingFrame.tga`). Zero interior bleed, zero top crest!
- **Dual Ranged Auto Shot (w/ `0.5s` Clip Zone!) & Melee Weave Swing Timers (`/jjh swing test`)**: Driven by native `PLAYER_SWING` (`MainHand` + `Ranged`) + `START/STOP_AUTOREPEAT_SPELL` + **40% Parry Haste**! Top lane shows Auto Shot with red `0.5s` clip zone & orange cast-clip marker; bottom lane shows Melee weave swing (emerald when *Raptor Strike* is ready, white for auto-attack weave).
- **Right Auto Shot / Cast / Feign Death Arc**: Mirrors live Auto Shot cycle, active casts (*Aimed Shot, Multi-Shot, Mend Pet, Revive Pet*), and **Feign Death** countdown, plus thin inner **Racial** arc.
- **Range Finder Proximity Bar w/ Dead Zone & Weave Sweet Spot (`/jjh range test`)**: Combat-plain Forever probes deferred to `OnUpdate` (never inside `PLAYER_TARGET_CHANGED`, cold-cache pre-requested via `C_Item.RequestLoadItemDataByID`) mapping **`MELEE 0-5y | DEAD ZONE 5-8y | WEAVE 8-10y | RANGED 10-35y | OOR >35y`** with optional **Dead Zone sound cues** & crimson artwork flash!
- **Pet Bar & Toggleable Hunter Warnings**: Live Pet Health % (`UnitHealthPercent` curve), **Happiness** (`C_PetInfo.GetPetHappiness()`), *Mend Pet* / *Frenzy* tracking, **Lone Wolf (`415370`)** detection, **Growl autocast warning** inside dungeons/raids, **Tranq Shot** frenzy alert, **Low Ammo** (`<400`), **No Aspect**, **Trueshot Aura (`1299346`)**, and **Dead Zone**.
- **Cooldown Grid, Aura Row, Ready Check & Run Report**: Tracks shots, traps, Forever talents (*Summon Hawk `1293241`, Hydra Shot `1293020`, Sniper Shot `1310687`, Strider Kick `1317257`*) with **blue OOM & red out-of-range tints**, live keybinds, **Ready Check Essentials** (Ammo, Aspect, Pet/Happiness, Growl OFF, Trueshot Aura), **Run Report**, and **5 Dynamic Hunter Sidebar Tabs**.

## v2.5.0 (2026-12-25)

Adds **Class #6: Priest v2.0** (*PriestHUD* parity + bespoke **Celestial Cathedral Filigree & Seraphic Halo** living artwork that dynamically shifts between **Holy Gold**, **Discipline Pearl-Blue**, and **Shadowform Void-Amethyst**!).

### Priest v2.0 (`Classes\Priest.lua` + `Media\Priest\`)
- **Dynamic Light / Shadowform Cathedral Artwork (`Media\Priest\`)**: Edge-aligned gothic cathedral tracery & radiant halo sunbeams (`PriestLightLeft.tga` / `PriestLightRight.tga`), tintable additive **Halo Radiance / Void Eclipse Surge** layers (`PriestSurgeLeft.tga` / `PriestSurgeRight.tga`), and trefoil halo ring bezel (`PriestRingFrame.tga`). Smoothly shifts from Holy Gold / Disc Pearl-Blue into Abyssal Shadowform Violet! Zero interior bleed, zero top crest.
- **Spec-Adaptive Primary Row (`Discipline / Holy / Shadow`)**: *Power Word: Shield* leads every spec! Tracks exact WoW Forever spells (*Holy Fire, Penance, Prayer of Mending, Mind Blast, Shadow Word: Pain, Devouring Plague, Vampiric Embrace, Shadow Weaving x5*) with **blue tint when OOM**, **red tint when out of target range**, and live action-bar/macro keybinds.
- **Talent Procs & Power Infusion Ally Timer (`/jjh pi test`)**: Tracks *Focused Casting (Martyrdom), Holy Purpose (Searing Light), Blessed Recovery, Spirit Tap, Inner Focus,* and *Power Infusion* (shows ally recipient name above the icon when cast on a teammate!). Direct aura + Cooldown Manager fallback.
- **Buffs, Inner Fire Charges, Utility & Mana Potions**: Tracks *Power Word: Fortitude, Inner Fire (live charge count!), Divine Spirit, Shadow Protection, Shadowform (Shadow),* and best **Mana Potion** carried (`Major` down to `Minor`), plus toggleable **Utility Row** (`/jjh util`: *Psychic Scream, Fade, Fear Ward*, Shadow's *Shadow Word: Death* execute glow & *Silence*, Undead *Touch of Weakness* & Forever *Dark Sacrifice*, and standard racials).
- **Cross-Spec "Add Other Specs"**, **Missing Buff Reminder Strip**, **Ready Check Essentials**, **Run Report**, and **5 Dynamic Priest Sidebar Tabs** (*Priest HUD, Spec & Procs, Buffs & Utility, Add Other Specs, Potions & Racials*).
- Zero `:SetAttribute`, zero CLEU, secret-safe Mana Arc & Cast/Channel Arc.

## v2.4.0 (2026-12-25)

Adds a universal **Core Ready Check Companion** (for ALL classes!) and **Class #5: Warlock v2.0** (*Warlock_Hud* parity + bespoke **Obsidian Demonic Horns & Fel Soulfire** edge-aligned living artwork + additive Void/Fel surges!).

### Core Ready Check Companion (`Core\ReadyCheck.lua`, `/jjh rc [preview]`)
- **Cross-Class Readiness Sidecar**: Opens automatically on Blizzard's `READY_CHECK` (never auto-answers Ready/Not Ready!) and auto-closes on `READY_CHECK_FINISHED`. Movable in Edit Mode (`readyCheck`) with **Preview** & **Refresh** buttons and its own **`Ready Check`** Settings tab across ALL classes!
- **6 Clear Status Badges**: `READY` (green), `MISSING` (red), `EXPIRING` (amber), `UNKNOWN` (grey when protected in combat), `OPT` (gold), `N/A` (slate-blue when no group provider class exists in `auto` mode).
- **Universal Checks**: *Well Fed* (Classic + Forever 1.60.1 IDs), *Flask*, *Forever Elixirs*, *Weapon Coating* (`GetWeaponEnchantInfo`), **Group Buffs** (*Arcane Intellect, Fortitude, Mark of the Wild, Divine Spirit, Kings, Salvation, Battle Shout*), **Fishing Rod Equipment Check** (flags if a fishing pole is still equipped!), and **Class Essentials** via `BuildReadyCheckRows` (Warlock, Paladin, Shaman, Mage built-in).

### Warlock v2.0 (`Classes\Warlock.lua` + `Media\Warlock\`)
- **Demonic Horns & Fel Soulfire Artwork (`Media\Warlock\`)**: Edge-aligned obsidian demonic curving horns backlit by fel-emerald soulfire flames and void-amethyst ribbons (`WarlockFelLeft.tga` / `WarlockFelRight.tga`), tintable additive **Fel/Void Surge** layers (`WarlockSurgeLeft.tga` / `WarlockSurgeRight.tga`), and horned obsidian ring bezel (`WarlockRingFrame.tga`). Zero interior arc bleed, zero top crest!
- **Left Mana Arc & Soul Shard Pill (`/jjh shards [clean]`)**: Secret-safe native curved Mana gauge + live Soul Shard counter with **Low / High / Regular-Bag Overflow** warnings and safe OOC excess shard deletion respecting minimum reserve.
- **Right Cast/Channel Arc with Tick Markers & Racial Arc**: School-tinted casts/channels with **gold tick notches** for *Drain Soul, Drain Life, Drain Mana, Wrack (1316697),* and *Rain of Fire*, plus thin inner **Racial** arc.
- **Target DoTs & Forever Procs**: Tracks *Corruption, Immolate, Siphon Life, Banes (Agony, Doom, Havoc), Curses (Elements, Weakness, Recklessness, Tongues, Exhaustion), Demonic Brand (1293696),* and *Improved Shadow Bolt*, plus **assignment mismatch alerts** and Forever procs (*Shadow Trance / Nightfall, Decimation, Soul Harvest, Shadow and Flame, Power Infusion*).
- **Multi-Target DoTs Window (`/jjh multi test`, view-only)**: Tracks up to **16 enemies** from `target/focus/mouseover/partyNtarget/raidNtarget/nameplate1..40` (zero CLEU) with raid markers, 20%/35% execute lines, threat tags (`LO/MD/HI`), DoT icons, and estimated remaining damage / `KILL` highlight!
- **Summon Request Queue (`/jjh summon [test|clear]`)**: Listens to party/raid/instance/whisper keywords (`123, summ, summon`), auto-removes nearby arrivals (`~40y`), and exposes clickable OOC `SecureActionButtonTemplate` summon buttons (`SecureHandlerStateTemplate [combat] hide; show`).
- **Raid Assignments (`/jjh assign [test]`)**, **Pet Health Warning (`<= 35%` or missing without Demonic Sacrifice)**, **Cooldowns Row** (`Only on cooldown` option + keybinds), **Run Report**, **Ready Check Essentials**, and **5 Dynamic Warlock Sidebar Tabs**.
- **Core Improvement**: `Options.lua` now omits the `Swing Timer` tab on non-melee classes (`usesSwingTimer == false`).

## v2.3.0 (2026-12-25)

Adds **Class #4: Mage v2.0** (*Max Mage Suite Forever* feature parity + bespoke **Dual-Elemental Glacial Frost / Blazing Phoenix Fire** edge-aligned living artwork & additive Arcane-Shatter surges!) with **zero CLEU**, full secret-value safety, and automated Run Report integration.

### Mage v2.0 (`Classes\Mage.lua` + `Media\Mage\`)
- **Dual-Elemental Living Artwork (`Media\Mage\`)**: Edge-aligned **Glacial Frost Crystals & Arcane Runic Lattice** on the left arc (`MageArcaneLeft.tga`), **Blazing Phoenix Fire Plumes & Gold Filigree** on the right arc (`MageArcaneRight.tga`), tintable additive **Arcane Shatter / Elemental Surge** burst layers (`MageBurstLeft.tga` / `MageBurstRight.tga`), and bespoke faceted **Arcane-Crystal Ring Bezel** (`MageRingFrame.tga`). Frost gently breathes, Fire flickers, and procs blast elemental surges outward!
- **Secret-Safe Mana Arc + Threshold Marks & Cast/Shield Arc**: Native masked curved Mana arc with visual **Low / Escape Reserve / Ready** notch ticks; right arc shows school-tinted spell casts & channels (waking OOC opacity) and active *Ice Barrier* / *Mana Shield* / *Ice Block* / *Arcane Power* / *Combustion* timers, plus thin inner **Racial** arc.
- **Spec-Adaptive Priority & Forever Procs**: Display-only priority row for **Arcane** (*Arcane Power, Presence of Mind, Arcane Missiles on Clearcasting / Missile Barrage, Arcane Blast*), **Fire** (*Combustion, Pyroblast on Hot Streak or opener, Improved Scorch stacks, Fire Blast, Fireball / Frostfire Bolt*), and **Frost** (*Ice Barrier, Ice Lance on Fingers of Frost / frozen targets, Frost Nova / Cone of Cold close-range, Frostbolt*). Includes *Counterspell* on casting target, *Remove Lesser Curse* on player curse, Escape Reserve mana gating, and live action-bar/macro keybinds. *(Note: `Icy Veins` and `Molten Armor` excluded — not in WoW Forever!)*
- **Hardcore Survival Escape Banner**: Below configurable HP % in combat, highlights the first ready escape (`Ice Block [+ Cold Snap]` → `Frost Nova [+ Blink]` → `Blink` → `Ice Barrier` → `Mana Shield` → `Polymorph`) plus contextual low-mana prompts (*Mana Gem*, *Evocation*, *Drink*).
- **Multi-Mage Polymorph & Frost Nova CC Panel (`/jjh poly [on|off|test|list]`)**: Tracks your *Polymorph* (all variants, `20/30/40/50s`) & *Frost Nova* (`8s`) plus party/raid Mages' *Polymorphs* via `UNIT_SPELLCAST_SUCCEEDED` and periodic unit/nameplate scans (**zero CLEU**, zero secure buttons — works in combat!). Optional break-warning sound.
- **Clickable OOC Group Buffs Panel (`/jjh group [on|off|test]`)**: `SecureHandlerStateTemplate` container auto-hidden in combat (`RegisterStateDriver("[combat] hide; show")`). Per-class rows with clickable **INT** (*Arcane Intellect / Brilliance*) and **MAGIC** (*Amplify / Dampen Magic*) macro cells.
- **Status Row, Cooldown Row, Reagents & 5 Dynamic Sidebar Tabs**: Tracks Armor, Arcane Intellect, Ice Barrier, best Mana Gem (count/CD), Evocation, low-reagent count (*Arcane Powder, Rune of Teleportation, Rune of Portals, Light Feather*), plus **Raid Buffs on You** & **Raid Bag / Reagents** panel inside **Group Buffs & Bags** tab.
- **Core Improvements**: Added `C.HasPlayerDebuffType` (`Core\Compat.lua`), automatic melee Swing Timer suppression for non-melee classes (`usesSwingTimer = false` in `Core\SwingTimer.lua`), and Mage **Run Report** metrics (`Core\RunReport.lua`).

## v2.2.0 (2026-12-25)

Completes **Shaman v2.0** (*ShamanForever* feature parity + keeping our Storm Sapphire Carved Totem Collar & Chain-Lightning Surges!) and **backports WoW Forever `16001` engine accuracy upgrades** from `PaladinSealHUD`, `ForeverWarriorHUD`, and `ShamanForever` across Core, Paladin, and Warrior!

### Shaman v2.0 (`Classes\Shaman.lua`)
- **Full Clickable Totem Bar, Totem Sets & Out-of-Range Warnings**: 4 element medallions (Fire, Earth, Water, Air) with keybinds, live durations, expiring pulse (`<10s`), right-click pickers, **red out-of-range mark** when outside buff totem range, utility button (*Call of the Elements / Ancestors / Spirits, Totemic Recall, Totemic Projection*), and **3 Saveable Totem Sets** (`/jjh set 1|2|3`).
- **Windfury Weapon & Totem Proc Alerts (`/jjh wf test`)**: Exact WoW Forever proc IDs (`439431, 439440, 439441, 461636, 8233, 8236, 10484, 16361, 16363` Weapon; `8516, 10608, 10610` Totem) triggering floating **`Windfury!`** alerts, icons, sound, and crackling air-cyan Chain-Lightning bursts!
- **Target Tracking (`Flame Shock` & `Purge`)**: Per-GUID **Flame Shock** timer with `UNIT_COMBAT` miss cancellation, expiring magenta highlight, & missing warning; **Purge** indicator that stays hidden until your target has a purgeable Magic buff (with max-duration filter) and glows gold!
- **Shield Helper, Weapon Imbues & Maelstrom Weapon**: Charge bar + `idleWhen` opacity control for *Lightning / Water / Earth Shield*, **MH/OH Weapon Imbue** tracker (`OH!` dual-wield alert), and **5-stack Maelstrom Weapon** bar (`408505`) with gold count & lightning surge at 5!
- **Shocks, Tremor Helper, Spec Abilities & Utility/Reagents**: *Earth / Flame / Frost Shock* CD + red out-of-range + blue OOM tint; **Tremor Totem** warning (`C_LossOfControl` fear/charm/sleep + watchlist + `/jjh tremor add`); **Reincarnation** (**Ankh `17030`** count warning), **Water Walking** (**Fish Oil `17058`**), **Water Breathing** (**Shiny Fish Scales `17057`** + **drowning alert**).
- **Run Report Integration, 5 Dedicated Shaman Sidebar Tabs** (*Totem Bar & Sets, Shields/Imbue & MW, Target, Windfury & Tremor, Abilities & Utility*), **Racial Countdown**, and **kept Storm & Chain-Lightning Surge animations**.

### WoW Forever `16001` Accuracy Backports
- **Core `CooldownManager.lua`** *(from `PaladinSealHUD`)*: **Per-icon `SetAlpha(0)` hiding** (leaves unrelated tracked buffs visible!), exact **`cooldownID`** & `isActive` matching, and auto-opening Cooldown Manager directly on the **Buffs** tab (`SetDisplayMode("auras")`).
- **Core `SwingTimer.lua`** *(from `ForeverWarriorHUD`)*: True Classic/Forever **40% Parry Haste** on `UNIT_COMBAT` `"PARRY"` (clamped to 20% remaining).
- **Core `Compat.lua`**: Added **Shaman racials** (*Shatter Curse, Rapid Regeneration, Skysight, Walk on Air*), `GetItemCountByID`, `HasPurgeableMagicBuff` (with duration filter), and `IsUnderwaterBreathing`.
- **Paladin v2.0** *(from `PaladinSealHUD`)*: Exact **`cooldownID = 200341`** for Unsealed Wrath, direct secret stack-string mirroring, and combat `auraInstanceID` correlation in `UNIT_AURA` for instant Seal removal & native `GetAuraDuration` clock binding!
- **Warrior v2.0** *(from `ForeverWarriorHUD`)*: **`UNIT_COMBAT` debuff miss cancellation** (`DODGE/PARRY/MISS/RESIST/IMMUNE` within `0.35s` reverts false debuff timers!) and `OffhandHasWeapon()` fallback when off-hand item IDs are hidden in combat.

## v2.1.0 (2026-12-25)

Adds two flagship shared Core systems (**Run Report** & **Tank-Spec-Only Tank Tools**), **dynamic capability-driven Settings**, **Profiles & Share Codes**, **arrow-key Edit Mode nudging**, **UI error spam suppression**, and a complete **Warrior v2.0 overhaul** (*Warcry 1.6.0* feature parity + keeping our Warcry Shout Shockwaves & High-Rage Crimson Simmer animations!).

### Core v2.1 Shared Systems
- **Run Report (`Core\RunReport.lua`, `/jjh run` / `/jjh run demo`)**: Quietly grades every dungeon/raid pull in the background (showing only a tiny movable `Run: N pulls • B+` pill inside instances), then pops open a themed **Run Report Card** when you leave with color-coded progress bars, letter grade (`S`..`D`), **`Post to party`**, and **`Each pull`** breakdown view. Extensible per-class via `BuildRunReportRows`.
- **Tank-Spec-Only Tank Tools (`Core\TankTools.lua`, `/jjh tank test`)**: Automatically active **only on Protection / Tank Warrior and Protection Paladin** (dormant on DPS/Healer specs!). Includes **`<Mob> is on <Ally>! TAUNT!`** aggro-loss warning banner, plus toggleable party callouts for **failed taunts**, **major cooldowns** (*Shield Wall, Last Stand, Divine Shield, Lay on Hands*), and **interrupts** (`"Interrupted <Mob>'s <Spell>!"`).
- **Dynamic Capability-Driven Settings (`Core\Options.lua`)**: Tabs mount dynamically per active HUD & role (e.g., **Tank Tools** appears only for Prot/Tank Warrior & Prot Paladin!).
- **Profiles & Share Codes (`Core\Core.lua`, `/jjh profile save|load|list`)**: Save/load named profiles and export/import `JJH1:...` share strings between friends.
- **UI Error Spam Suppression**: Filters repetitive `"There is nothing to attack."` / `"Not enough rage"` / `"Ability is not ready yet."` combat spam (toggleable in General).
- **Segmented Spec Arcs, Ghost Arcs & Inner Racial Arc (`Core\ArcEngine.lua`)**: New `CreateSegmentedArc` widget with piece dividers, shatter flash, breathing ghost outlines, and concentric thin inner racial timer arc.
- **Edit Mode Arrow-Key Nudging (`Core\EditMode.lua`)**: Click any Edit Mode box and nudge `1px` (`8px` with `Shift`) with arrow keys.
- **New `Core\Compat.lua` Helpers**: `FindSpellKeybind` (direct spells + macros), `GetPlayerRacialInfo` (8 races), `FindBagItemCount` (potions + Healthstones), `GetUnitGUIDSafe`, `GetUnitNameSafe`.

### Warrior v2.0 (`Classes\Warrior.lua`)
- **Left Segmented Spec Arc + Ghost Arc + Inner Racial Arc**:
  - **Protection**: **Shield Block** (`2` steel pieces over WoW Forever's **7s**, turns grey per block, shatters if used early).
  - **Arms**: **Sweeping Strikes** (`5` gold pieces).
  - **Fury**: **Enrage / Death Wish** (`1` crimson steel piece).
  - **Ghost arcs** breathe faintly when ready & off CD; **Inner racial arc** counts down *Stoneform, Blood Fury, Berserking, Elune's Light, Eureka!, Perception, Cannibalize,* or *War Stomp* in its own color.
- **Battle Shout Centerpiece**: Live countdown, pre-pull/mid-fight missing warning, **party members missing Battle Shout** list, keybind, and gold shockwave on cast.
- **Reactive Procs with Live Keybinds**: *Revenge, Shield Slam, Overpower, Execute, Victory Rush, Slam* with real action bar / macro keybinds and wrong-stance cues (`Battle!`, `Def!`, `Swap!`).
- **Per-Mob Debuff Timer Bars**: Tracks *Sunder Armor* (`xN` stacks), *Demoralizing Shout*, *Thunder Clap* (**4-mob cap**), *Rend*, *Hamstring*, *Piercing Howl*, and *Disarm* per target GUID with tenths & pulsing under `3s`.
- **Stance-Swapping Cooldown Bar + Secret-Safe Rage Bar + "Up Now" Row**: Swaps spells automatically per stance, shows Trinkets, Potions (count), and Healthstone (only while carried), plus active countdowns for *Shield Wall, Last Stand, Death Wish, Recklessness, Retaliation, Bloodrage, Berserker Rage*.
- **Mid-Fight Weapon Swap (`/jjh swap tank|two`), `NO SHIELD!` Alert & Trainer Reminder**, **8 border styles in 7 colors**, and **4 Dedicated Warrior Tabs** (*Warrior Arcs, Shout & Procs, Mob Debuffs, Bars & Swap*).
- **Kept Warcry Shout Shockwaves & High-Rage Crimson Simmer Animations** (`Animations`: Full / Reduced / Off).

### Paladin v2.0 Updates (`Classes\Paladin.lua`)
- Wired into **Run Report** (`Seal uptime`, Prot `Holy Shield` / `Taunts` / `Interrupts`, Ret `Hammer of Wrath`, Holy `Light's Vigil`) and **Prot Tank Tools**.

### Compatibility Note
- `Classes\Shaman.lua` remains untouched and compatible pending the Shaman reference addon.

## v2.0.0 (2026-12-25)

Major architecture & visual overhaul delivering a **sleek luminous ribbon HUD engine**, **real in-combat Cooldown Manager buff tracking**, **per-element Snap-to-Grid Edit Mode**, a **modern resizable Sidebar Settings window with 8 themes & live search**, a **standalone 10-style Swing Timer**, and **full PaladinSealHUD v1.7.6 feature parity** (while keeping Warrior & Shaman 100% compatible pending Phase 3!).

### Core v2.0 Engine
- **Blizzard Cooldown Manager Combat Reader (`Core\CooldownManager.lua`)**: Reads live stacks, charges, and duration objects directly from `BuffIconCooldownViewer` & `C_CooldownViewer` in combat (no guessing!), alpha-hides duplicate Blizzard icons automatically (`SetAlpha(0)` so updates keep running), and restores them cleanly inside Blizzard Edit Mode.
- **4-Step Guided Setup Window (`Core\SetupGuide.lua`, `/jjh setup`)**: Checks Cooldown Manager status, ONLY your learned spec buffs in `Tracked Buffs`, Edit Mode visibility (`Always Visible`), and reminds you to close Edit Mode before reloading. Auto-reopens after closing Blizzard Edit Mode/Cooldown Manager if steps remain.
- **Sleek Luminous Ribbon Arcs (`Core\ArcEngine.lua`)**: New razor-thin glowing `SleekArcSeg.tga` energy ribbon renderer with blazing 4-point comet tip (`SleekSpark.tga`), `LEFT` / `RIGHT` / `TOP` / mirrored `BOTH` placement, concentric nesting (max 2 arcs/side), framed square display-only icons, 6 countdown modes (`OFF`, `ABOVE`, `INSIDE`, `CLOCK`, `CLOCK_ABOVE`, `CLOCK_INSIDE`), square pip rows, and a **10-color customization palette** (`ArcSwatch.tga`).
- **Per-Element Snap-to-Grid Edit Mode (`Core\EditMode.lua`, `/jjh edit`)**: Drag every piece independently or move whole groups together, gold screen-center crosshairs, `Shift` free-drag, right-click reset, gear icon opening that part's settings tab, and mouse-wheel resize. Auto-closes on combat start.
- **Standalone 10-Style Swing Timer (`Core\SwingTimer.lua`, `/jjh sw test`)**: Haste-aware `PLAYER_SWING` bar with 10 styles (*Classic, Thin line, Holy light, Ember, Frost, Arcane, Chunky, Slim gold, Fel, Shadow*), Horizontal or Vertical, custom length/thickness, and Edit Mode placement.
- **Modern Resizable Sidebar Settings UI (`Core\Options.lua`)**: Left sidebar with `Setup guide`, `Edit mode`, **live Search settings**, **8 themes** (*Default, Midnight, Crimson, Emerald, Arcane, Holy, Pure black, Frost*), modern pill toggles, dropdowns, steppers, 10-color mini arc swatches, `?` hover tooltips, and saved window dimensions.
- **Zero-Idle CPU & Built-In Profiler (`Core\Core.lua`)**: Detaches `OnUpdate` completely when idle (`0.00%` idle CPU) and adds `/jjh cpu [secs]`.
- **New `Core\Compat.lua` Helpers**: `GetBaseWeaponSpeed` (un-hasted tooltip speed parser), `IsMountedOrDeadOrTaxi`, `GetTargetHealthPct`, `IsSpellInRange`, `HasAnyBuffName`.

### Paladin v2.0 (`Classes\Paladin.lua`)
- **All 8 Seals** (now including **Seal of Martyrdom**) with per-Seal 10-color arc pickers, low-time flash & sound (last 5s), separate arc/icon/number toggles & sizes, and `BOTH` mirrored option.
- **Unsealed Wrath Assistant**: Real in-combat Cooldown Manager stack reader (never guesses when unreadable), 3 square pips, optional **Echo Icon** (`Horizontal` / `Vertical`), **un-hasted weapon-speed bracket recommendation** (`<=2.5` *SoR×3→SoF×1*, `2.6-3.2` *SoR×2→SoC×1*, `>=3.3` *SoC×3→SoR×1*), plain-English `USE RIGHTEOUSNESS / COMMAND / FURY` calls, and adjustable text size.
- **Holy Shield Tracker (Protection)**: Dedicated sleek arc, 4 charge pips, `OPPOSITE / TOGETHER / LEFT / RIGHT` positioning, 10-color picker, and OOC duration learning.
- **Hammer of Wrath Execute Icon**: Shows ≤20% target HP with pulsing gold glow, hides while on CD, dims OOM/out-of-range, `ABOVE`/`BELOW` tip anchor.
- **Holy Support**: Independent **Infusion of Light** & **Light's Vigil** sleek arcs (max 2/side), **Divine Favor** icon with glow, and **clickable `Oath of Light` icons on party/raid frames** (protected by `[combat] hide; show`).
- **Clean OOC Clickable Buff Reminders**: `[combat] hide; show` state driver, hidden when mounted/taxi/dead, recognizes Greater Blessings & other Paladins' auras, configurable Spec & Blessing override.
- **Kept Angel Wings & Celestial Proc-Flare Animations**: Edge-aligned wings breathe softly while active and flare bright white-gold on Seal casts, Holy Shield, Light's Vigil, Divine Favor, and Hammer of Wrath!
- **Full Subcommand Parity**: `/jjh uw [test|gate]`, `/jjh hs [test]`, `/jjh hw [test]`, `/jjh hl [test]`, `/jjh br [test]`, `/jjh sw [test]`, `/jjh setup`, `/jjh edit`, `/jjh cpu [s]`.

### Compatibility Note
- `Classes\Warrior.lua` and `Classes\Shaman.lua` remain fully functional on the v2.0 Core (with the standalone swing bar defaulted off for them until Phase 3 upgrades each class using dedicated example addons).

## v1.3.0 (2026-12-25)

- **New Class Module — Shaman (`Classes\Shaman.lua`)**: Added a bespoke **Storm Sapphire, Carved Totem Runes & Chain Lightning** curved-arc HUD for Elemental, Enhancement, and Restoration Shamans in WoW Forever (`16001`), inspired by *TotemTimers Forever*, *Hanhar Enhancement HUD*, *ShamanPower*, *Maelstrom HUD*, and *Shaman Upkeep*:
  - **Bespoke Edge-Aligned Shaman Artwork (`Media\Shaman\`)**: Sleek carved tribal totem-stone collar with glowing teal/cyan rune diamonds and swirling Maelstrom currents (`ShamanStormLeft/Right.tga`), crackling tintable forked chain-lightning surge layer (`ShamanLightningLeft/Right.tga`) that blasts outward in element-matched colors on totems/shocks/procs (Fire orange, Tidal teal, Earth ochre, Storm cyan), and custom **Tribal Storm-Rune Ring** medallion bezels (`ShamanRingFrame.tga`). Respects global **Show Class Artwork Design** and **Class Design Opacity** with zero interior arc bleed and no top crest.
  - **Left Curved Arc — Secret-Safe Live Mana Gauge + Inner Gems**: Uses native C++ masked `StatusBar` passthrough so Mana stays fluid in combat when `UnitPower` returns secret values, shifts to indigo-violet pulsing alert below your low-Mana threshold (default `25%`), and displays **5 Maelstrom Weapon gems** (Enhancement, pulsing bright ice-white + surge at 5 stacks), **3 Flurry gems**, or **3 Shield Orb gems** (*Water* / *Lightning* / *Earth Shield*).
  - **Top-Left Shield Cap & Weapon Imbue Upkeep**: Clickable active/preferred Shield medallion with live charge badge and missing-shield combat alert, plus **MH/OH Weapon Imbue** tracking via `GetWeaponEnchantInfo` (showing remaining time, `OH!` dual-wield missing warning, right-click imbue picker flyout).
  - **Right Curved Arc — Cast/Channel Bar + Spec Mechanic**: Doubles seamlessly as a school-tinted Spell Cast / Channel Bar across all specs; tracks exact server-authoritative `PLAYER_SWING` + dual-wield **Off-Hand inner arc** for Enhancement (and low-level Shamans), **Flame Shock** window for *Lava Burst* crits on Elemental, and **Riptide** 15s HoT / *Nature's Swiftness* on Restoration.
  - **Top-Center 4-Element Totem Dock & Bottom Cooldown Crescent**: Color-ringed clickable Fire, Earth, Water, and Air totem medallions (auto-hiding elements without known totems) with live ticking durations, expiring alerts (`<10s`), right-click known-totem pickers, and optional *Call of the Elements* / *Totemic Recall* / *Totemic Projection* utility slot, plus up to 7 spec-ordered known cooldown spells along the bottom crescent.
  - **Dedicated Shaman Options Tab & Live Test Mode**: Full preview across all 3 specs (`/jjh test`), cycling elemental lightning surges, low-Mana slider, preferred Shield/Imbue quick-switch buttons, and granular toggles.
- **New Core Compatibility Helpers (`Core\Compat.lua`)**: Added secret-value-safe `Compat.GetWeaponEnchantState()` (supporting both 8-return modern and 6-return legacy `GetWeaponEnchantInfo`) and `Compat.GetTotemSlotInfo(slot)` (wrapping `GetTotemInfo`).

## v1.2.2 (2026-12-25)

- **Fixed Blank Rage Arc in Combat (Secret-Safe Curved `StatusBar`)**: On WoW Forever `16001`, `UnitPower` can return a protected secret value in combat, which previously froze the Warrior's left Rage arc empty at `0` and prevented high-Rage simmer animations from firing. Added native C++ masked curved `StatusBar` passthrough (`ArcFillMaskLeft.tga` / `ArcFillMaskRight.tga`) in `ArcEngine.lua` so **Warrior Rage** and optional **Health / Mana arcs** render smoothly with live numbers even when values are secret in combat.
- **Bolder High-Rage Simmer & Reactive Proc Pulses**: Cranked up the simmering red Warcry shockwave pulse in combat (with subtle breathing expansion), triggered by high Rage (or usable Rage spenders when Rage is secret), plus a crisp `0.75s` shockwave burst whenever *Overpower*, *Revenge*, *Execute*, or *Victory Rush* becomes newly ready.
- Added `UNIT_POWER_FREQUENT` registration and `RageSecret=...` to `/jjh debug`.

## v1.2.1 (2026-12-25)

- **Edge-Aligned Class Designs (Zero Interior Overlap, No Top Crests)**:
  - Removed the cluttered top halo (`PaladinHaloTop.tga`) and top spiked crown (`WarriorCrestTop.tga`) so both top docks and enemy nameplates stay completely clean.
  - Rebuilt **Paladin Angel Wings** (`PaladinWingLeft/Right.tga`) and **Warrior Spiked Iron Collar & Warcry Shockwaves** (`WarriorHornLeft/Right.tga`, `WarriorShockwaveLeft/Right.tga`) using exact 1:1 arc-edge coordinates with a circular inner-radius mask so **zero pixels bleed inside the curved arcs** toward your character.
- **Global Class Design Toggle & Opacity Slider**: Added **Show Class Artwork Design** (on by default) and **Class Design Opacity** (`0.10`–`1.00`, default **`0.90`** for crisper visibility) in `/jjh` → **General & Layout**.

## v1.2.0 (2026-12-24)

- **Distinct Bespoke Class Visuals — Paladin vs. Warrior**:
  - **Paladin (`Media\Paladin\`)**: Reworked to a radiant **Holy Yellow-Gold & Angel Wings** identity with sculpted layered feathered wings flanking the arcs (subtle celestial breathing + bright white-gold flare on procs/casts), a top **Celestial Halo & Sunburst Crest**, gilded amber tracks, yellow-to-ivory arc gradients, and ornate **Sunburst Cathedral Rings** on every medallion. Toggleable via **Angelic Wings & Celestial Halo Art** in `/jjh` → **Paladin**.
  - **Warrior (`Media\Warrior\`)**: Reworked to a fierce **Blood-Red Molten Rage & Warcry Shouts** identity with jagged **Forged Iron War-Horns** glowing with molten crimson fissures, a **Spiked Iron War-Crown**, **Riveted Spiked Iron Rings**, enlarged **Battle Shout** centerpiece button flanked by Stances and Rage generators, blood-red Rage & crimson swing arcs, and **expanding Warcry Shockwave Roar arcs** that blast outward whenever you cast *Battle Shout*, *Demoralizing Shout*, *Challenging Shout*, *Intimidating Shout*, *Bloodrage*, *Berserker Rage*, or *Death Wish* (and simmer at high Rage!). Toggleable via **Rage Horns & Warcry Shockwaves Art** in `/jjh` → **Warrior**.
- **Custom Medallion Ring Textures**: Extended `SecureButtons:CreateMedallion` with an optional `ringTexture` parameter so every future class module can ship its own signature medallion frame.

## v1.1.0 (2026-12-24)

- **New Class Module — Warrior (`Classes\Warrior.lua`)**: Added a bespoke **Forged Bloodsteel & Molten Rage** curved-arc HUD for Arms, Fury, and Protection Warriors in WoW Forever (`16001`), inspired by *Forever Warrior Hud*, *Ultimate Warrior*, *Max Warrior Suite*, *Warcry - Warrior HUD*, and *WeaponSwingTimer - Queuing*:
  - **Left Curved Arc — Live Rage Gauge (`0..100`)**: Crimson-to-molten gradient with pulsing `DUMP!` glow above your configurable Rage threshold (default `60`), **inner gem sockets** for *Shield Block* charges (Protection) or *Flurry* stacks (Fury), and a clickable **Heroic Strike / Cleave** cap medallion (right-click to switch).
  - **Right Curved Arc — Exact `PLAYER_SWING` Timer + Cast/Channel Bar**: Server-authoritative main-hand swing timer that turns **blazing forge-orange** when *Heroic Strike* or *Cleave* is queued (`Compat.IsCurrentSpell`), optional concentric **Off-Hand Dual-Wield** swing arc (auto-shown only when dual-wielding), and seamless doubling as a spell cast/channel bar.
  - **Top-Center Stance & Buff Dock**: Stance-colored clickable *Battle* / *Defensive* / *Berserker* stance buttons, **Battle Shout** status & missing-in-combat alert, and quick *Berserker Rage* / *Bloodrage* button.
  - **Combat-Safe Reactive Proc Row**: Clickable *Overpower*, *Revenge*, *Execute*, and *Victory Rush* buttons that stay dimmed when inactive and pop to full brightness + pulse + alert banner when proc-ready (with stance-dance cues like `BATTLE` / `DEF` when in the wrong stance).
  - **Bottom Cooldown Crescent & Dedicated Warrior Options Tab**: Up to 7 spec-ordered known cooldown spells (unknown spells auto-hide), full Test/Preview mode (`/jjh test`), and Rage dump threshold slider.
- **Added `Compat.IsCurrentSpell`**: Secret-value-safe helper for detecting queued next-melee abilities (*Heroic Strike* / *Cleave*).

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
