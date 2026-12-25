-- JimJimHUD: Shaman Class Module (Storm Sapphire, Carved Totem Runes & Chain Lightning Aesthetic)
-- Inspired by TotemTimers Forever, Hanhar Enhancement HUD, ShamanPower, Maelstrom HUD & Shaman Upkeep
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector
local AE = HUD.ArcEngine
local SB = HUD.SecureButtons

local S = {}
HUD:RegisterClassModule("SHAMAN", S)

S.classToken = "SHAMAN"
S.icon = "Interface\\Icons\\Spell_Nature_BloodLust"

-- Storm Sapphire, Electric Cyan & Maelstrom Teal Theme
local SHM_RING = HUD.MEDIA_PATH .. "Shaman\\ShamanRingFrame"
local THEME = {
    sapphire   = { 0.00, 0.44, 0.87 },
    cyan       = { 0.22, 0.76, 0.98 },
    maelstrom  = { 0.18, 0.86, 0.78 },
    arcWhite   = { 0.80, 0.96, 1.00 },
    lowMana    = { 0.54, 0.26, 0.94 },
    trackDark  = { 0.03, 0.06, 0.11, 0.88 },
    trimStorm  = { 0.22, 0.68, 0.96, 0.78 },
    fire       = { 1.00, 0.42, 0.14 },
    lavaHot    = { 1.00, 0.76, 0.26 },
    earth      = { 0.82, 0.60, 0.30 },
    water      = { 0.16, 0.68, 0.98 },
    air        = { 0.62, 0.92, 1.00 },
    healTeal   = { 0.18, 0.90, 0.68 },
    offhand    = { 0.22, 0.72, 0.96 },
    warningRed = { 0.96, 0.26, 0.22 },
}

-- =========================================================================
-- WoW Forever Shaman Spell Definitions (matched dynamically by name!)
-- =========================================================================
local SHIELDS = {
    { name = "Water Shield",     short = "WS", maxCharges = 3, color = THEME.water, fallbackIcon = "Interface\\Icons\\Ability_Shaman_WaterShield" },
    { name = "Lightning Shield", short = "LS", maxCharges = 3, color = THEME.cyan,  fallbackIcon = "Interface\\Icons\\Spell_Nature_LightningShield" },
    { name = "Earth Shield",     short = "ES", maxCharges = 6, color = THEME.earth, fallbackIcon = "Interface\\Icons\\Spell_Nature_SkinofEarth" },
}

local IMBUE_SPELLS = {
    { name = "Windfury Weapon",    short = "WF", color = THEME.air,      fallbackIcon = "Interface\\Icons\\Spell_Nature_Cyclone" },
    { name = "Flametongue Weapon", short = "FT", color = THEME.fire,     fallbackIcon = "Interface\\Icons\\Spell_Fire_FlameTounge" },
    { name = "Frostbrand Weapon",  short = "FB", color = THEME.water,    fallbackIcon = "Interface\\Icons\\Spell_Frost_FrostBrand" },
    { name = "Rockbiter Weapon",   short = "RB", color = THEME.earth,    fallbackIcon = "Interface\\Icons\\Spell_Nature_RockBiter" },
    { name = "Earthliving Weapon", short = "EL", color = THEME.healTeal, fallbackIcon = "Interface\\Icons\\Spell_Shaman_GiftEarthmother" },
}

-- 4 Totem Elements ordered strictly by WoW totem slot index (1=Fire, 2=Earth, 3=Water, 4=Air)
local TOTEM_ELEMENTS = {
    {
        slot = 1, label = "Fire", key = "fireTotem", color = THEME.fire,
        spells = {
            { name = "Searing Totem",           duration = 60,  fallbackIcon = "Interface\\Icons\\Spell_Fire_SearingTotem" },
            { name = "Magma Totem",             duration = 20,  fallbackIcon = "Interface\\Icons\\Spell_Fire_SelfDestruct" },
            { name = "Fire Nova Totem",         duration = 5,   fallbackIcon = "Interface\\Icons\\Spell_Fire_SealOfFire" },
            { name = "Flametongue Totem",       duration = 300, fallbackIcon = "Interface\\Icons\\Spell_Nature_GuardianWard" },
            { name = "Frost Resistance Totem",  duration = 300, fallbackIcon = "Interface\\Icons\\Spell_FrostResistanceTotem_01" },
        },
    },
    {
        slot = 2, label = "Earth", key = "earthTotem", color = THEME.earth,
        spells = {
            { name = "Strength of Earth Totem", duration = 300, fallbackIcon = "Interface\\Icons\\Spell_Nature_EarthBindTotem" },
            { name = "Stoneskin Totem",         duration = 300, fallbackIcon = "Interface\\Icons\\Spell_Nature_StoneSkinTotem" },
            { name = "Tremor Totem",            duration = 120, fallbackIcon = "Interface\\Icons\\Spell_Nature_TremorTotem" },
            { name = "Earthbind Totem",         duration = 45,  fallbackIcon = "Interface\\Icons\\Spell_Nature_StrengthOfEarthTotem02" },
            { name = "Stoneclaw Totem",         duration = 15,  fallbackIcon = "Interface\\Icons\\Spell_Nature_StoneClawTotem" },
        },
    },
    {
        slot = 3, label = "Water", key = "waterTotem", color = THEME.water,
        spells = {
            { name = "Mana Spring Totem",       duration = 300, fallbackIcon = "Interface\\Icons\\Spell_Nature_ManaRegenTotem" },
            { name = "Healing Stream Totem",    duration = 300, fallbackIcon = "Interface\\Icons\\INV_Spear_04" },
            { name = "Mana Tide Totem",         duration = 12,  fallbackIcon = "Interface\\Icons\\Spell_Frost_SummonWaterElemental" },
            { name = "Poison Cleansing Totem",  duration = 120, fallbackIcon = "Interface\\Icons\\Spell_Nature_PoisonCleansingTotem" },
            { name = "Disease Cleansing Totem", duration = 120, fallbackIcon = "Interface\\Icons\\Spell_Nature_DiseaseCleansingTotem" },
            { name = "Fire Resistance Totem",   duration = 300, fallbackIcon = "Interface\\Icons\\Spell_FireResistanceTotem_01" },
        },
    },
    {
        slot = 4, label = "Air", key = "airTotem", color = THEME.air,
        spells = {
            { name = "Windfury Totem",          duration = 300, fallbackIcon = "Interface\\Icons\\Spell_Nature_Windfury" },
            { name = "Grace of Air Totem",      duration = 300, fallbackIcon = "Interface\\Icons\\Spell_Nature_InvisibilityTotem" },
            { name = "Wrath of Air Totem",      duration = 300, fallbackIcon = "Interface\\Icons\\Spell_Nature_SlowingTotem" },
            { name = "Grounding Totem",         duration = 45,  fallbackIcon = "Interface\\Icons\\Spell_Nature_GroundingTotem" },
            { name = "Windwall Totem",          duration = 300, fallbackIcon = "Interface\\Icons\\Spell_Nature_EarthBind" },
            { name = "Nature Resistance Totem", duration = 300, fallbackIcon = "Interface\\Icons\\Spell_Nature_NatureResistanceTotem" },
            { name = "Tranquil Air Totem",      duration = 300, fallbackIcon = "Interface\\Icons\\Spell_Nature_Brilliance" },
            { name = "Sentry Totem",            duration = 300, fallbackIcon = "Interface\\Icons\\Spell_Nature_RemoveCurse" },
        },
    },
}

local TOTEM_UTILITY = {
    { name = "Call of the Elements", short = "CALL", color = THEME.cyan,      fallbackIcon = "Interface\\Icons\\Spell_Shaman_Dropall_01" },
    { name = "Totemic Recall",       short = "REC",  color = THEME.maelstrom, fallbackIcon = "Interface\\Icons\\Spell_Shaman_TotemRecall" },
    { name = "Totemic Projection",   short = "PROJ", color = THEME.air,       fallbackIcon = "Interface\\Icons\\Ability_Shaman_TotemRelocation" },
}

-- Spell-to-color mapping for crackling outer Chain-Lightning surge animations
local STORM_PULSE_SPELLS = {
    ["Lava Burst"]           = { 1.00, 0.44, 0.14 },
    ["Flame Shock"]          = { 1.00, 0.42, 0.12 },
    ["Fire Nova"]            = { 1.00, 0.36, 0.10 },
    ["Earth Shock"]          = { 0.86, 0.62, 0.28 },
    ["Riptide"]              = { 0.18, 0.90, 0.78 },
    ["Nature's Swiftness"]   = { 0.18, 0.90, 0.78 },
    ["Mana Tide Totem"]      = { 0.18, 0.82, 1.00 },
    ["Water Shield"]         = { 0.18, 0.72, 1.00 },
    ["Stormstrike"]          = { 0.26, 0.84, 1.00 },
    ["Chain Lightning"]      = { 0.28, 0.86, 1.00 },
    ["Elemental Mastery"]    = { 0.30, 0.88, 1.00 },
    ["Rage of the Farseer"]  = { 0.26, 0.84, 1.00 },
    ["Call of the Elements"] = { 0.24, 0.82, 1.00 },
    ["Totemic Recall"]       = { 0.18, 0.86, 0.78 },
    ["Lightning Shield"]     = { 0.24, 0.80, 1.00 },
    ["Windfury Weapon"]      = { 0.56, 0.92, 1.00 },
}

-- Quick lookup: spell name -> { slot, duration, color } for Totems
local TOTEM_BY_NAME = {}
for _, elem in ipairs(TOTEM_ELEMENTS) do
    for _, sp in ipairs(elem.spells) do
        TOTEM_BY_NAME[sp.name] = { slot = elem.slot, duration = sp.duration, color = elem.color, fallbackIcon = sp.fallbackIcon }
    end
end

-- Spec-ordered bottom cooldown crescent (unknown spells auto-hide!)
local CD_LISTS = {
    Elemental   = { "Lava Burst", "Flame Shock", "Earth Shock", "Chain Lightning", "Elemental Mastery", "Fire Nova", "Frost Shock", "Nature's Swiftness", "Ghost Wolf" },
    Enhancement = { "Stormstrike", "Earth Shock", "Flame Shock", "Rage of the Farseer", "Fire Nova", "Frost Shock", "Shamanistic Rage", "Ghost Wolf" },
    Restoration = { "Riptide", "Nature's Swiftness", "Mana Tide Totem", "Chain Heal", "Earth Shock", "Cleanse Spirit", "Cure Poison", "Cure Disease", "Ghost Wolf" },
}

local MAELSTROM_CONSUMERS = {
    ["Lightning Bolt"] = true,
    ["Chain Lightning"] = true,
    ["Healing Wave"] = true,
    ["Lesser Healing Wave"] = true,
    ["Chain Heal"] = true,
}

local DEFAULT_CLASS_DB = {
    showClassArt = true,
    showManaArc = true,
    showRightArc = true,
    showOffhandArc = true,
    showCastBar = true,
    showTotemDock = true,
    showImbueTracker = true,
    showCooldownRow = true,
    alertMissingShield = true,
    alertMissingImbue = true,
    alertProcs = true,
    alertTotemExpiring = true,
    lowManaThreshold = 25,
}

-- =========================================================================
-- Live Runtime State
-- =========================================================================
local state = {
    spec = "Elemental",
    -- Mana tracking (supports WoW Forever combat secret values via native StatusBar passthrough!)
    mana = 100,
    maxMana = 100,
    rawMana = 100,
    rawMaxMana = 100,
    manaIsSecret = false,
    -- Equipment state
    hasOffhandWeapon = false,
    has2HMelee = false,
    -- Active Shield
    activeShieldName = nil,
    activeShieldCharges = 0,
    activeShieldExpires = 0,
    -- Weapon Imbues (cached via GetWeaponEnchantInfo)
    weaponEnchant = {
        mh = { has = false, expirationMs = 0, charges = 0 },
        oh = { has = false, expirationMs = 0, charges = 0 },
    },
    lastEnchantPoll = 0,
    -- Totems (live API + secret-safe fallback from UNIT_SPELLCAST_SUCCEEDED)
    totemState = { {}, {}, {}, {} },
    totemFallback = {},
    lastTotemPoll = 0,
    -- Talent & proc tracking
    hasMaelstrom = false,
    hasFlurry = false,
    maelstromStacks = 0,
    flurryCharges = 0,
    hasClearcasting = false,
    emEnd = 0,
    nsEnd = 0,
    rotfEnd = 0,
    -- Spec right-arc timers
    flameShockEnd = 0,
    flameShockDur = 12,
    riptideEnd = 0,
    riptideDur = 15,
    -- Exact server-authoritative swing timers (Enhancement / leveling)
    swingStart = 0,
    swingDuration = 2.6,
    swingLastEnd = 0,
    ohSwingStart = 0,
    ohSwingDuration = 1.8,
    ohSwingLastEnd = 0,
    -- Cast / Channel bar (doubles on right curved arc)
    castActive = false,
    castIsChannel = false,
    castName = nil,
    castIcon = nil,
    castStart = 0,
    castEnd = 0,
    -- Lightning surge animation state
    pulseStart = 0,
    pulseDuration = 1.15,
    pulseColor = { 0.26, 0.84, 1.00 },
    pulsePhase = 0,
    -- Alert state
    lastAlertKey = nil,
    lastSoundTime = 0,
    -- Dynamic known spells
    knownShields = {},
    knownImbues = {},
    knownTotems = { {}, {}, {}, {} },
    knownUtilities = {},
    rightCapSpell = nil,
    cdSpells = {},
}

local function GetDB()
    return HUD:GetClassDB("SHAMAN", DEFAULT_CLASS_DB)
end

local function GetCharDB()
    if not JimJimHUDCharDB then JimJimHUDCharDB = {} end
    if type(JimJimHUDCharDB.shaman) ~= "table" then JimJimHUDCharDB.shaman = {} end
    return JimJimHUDCharDB.shaman
end

local function FindEntry(list, name)
    if not name or not list then return nil end
    for _, item in ipairs(list) do
        if item.name == name then return item end
    end
    return nil
end

local function FormatShortTime(sec)
    if not sec or sec <= 0 then return "" end
    if sec >= 60 then
        return string.format("%dm", math.ceil(sec / 60))
    elseif sec >= 10 then
        return string.format("%ds", math.ceil(sec))
    else
        return string.format("%.1f", sec)
    end
end

-- Inspect MH (16) and OH (17) slots for dual-wield or 2H melee weapon
local function RefreshWeaponEquipment()
    state.hasOffhandWeapon = false
    state.has2HMelee = false
    local ohID = GetInventoryItemID and GetInventoryItemID("player", 17)
    if ohID and not C.IsSecret(ohID) then
        local _, _, _, _, _, classID
        if C_Item and C_Item.GetItemInfoInstant then
            _, _, _, _, _, classID = C_Item.GetItemInfoInstant(ohID)
        elseif GetItemInfoInstant then
            _, _, _, _, _, classID = GetItemInfoInstant(ohID)
        end
        if classID == 2 then
            state.hasOffhandWeapon = true
        end
    end
    local mhID = GetInventoryItemID and GetInventoryItemID("player", 16)
    if mhID and not C.IsSecret(mhID) then
        local _, _, _, _, _, classID, subClassID
        if C_Item and C_Item.GetItemInfoInstant then
            _, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(mhID)
        elseif GetItemInfoInstant then
            _, _, _, _, _, classID, subClassID = GetItemInfoInstant(mhID)
        end
        -- 2H Axes (1), 2H Maces (5), Polearms (6), 2H Swords (8)
        if classID == 2 and (subClassID == 1 or subClassID == 5 or subClassID == 6 or subClassID == 8) then
            state.has2HMelee = true
        end
    end
end

function S:GetLevelingFallbackSpec()
    RefreshWeaponEquipment()
    if state.hasOffhandWeapon or state.has2HMelee then
        return "Enhancement"
    end
    return "Elemental"
end

-- =========================================================================
-- Dynamic Spellbook & Talent Discovery (hides unknown spells automatically!)
-- =========================================================================
local function RefreshKnownSpells()
    RefreshWeaponEquipment()
    local cdb = GetCharDB()

    -- Known Shields
    state.knownShields = {}
    for _, def in ipairs(SHIELDS) do
        local known = C.IsSpellKnownByName(def.name)
        if known then
            table.insert(state.knownShields, {
                name = def.name,
                short = def.short,
                maxCharges = def.maxCharges,
                color = def.color,
                spellID = known.spellID,
                icon = known.icon or def.fallbackIcon,
            })
        end
    end
    if not FindEntry(state.knownShields, cdb.preferredShield) then
        cdb.preferredShield = state.knownShields[1] and state.knownShields[1].name or nil
    end

    -- Known Weapon Imbues
    state.knownImbues = {}
    for _, def in ipairs(IMBUE_SPELLS) do
        local known = C.IsSpellKnownByName(def.name)
        if known then
            table.insert(state.knownImbues, {
                name = def.name,
                short = def.short,
                color = def.color,
                spellID = known.spellID,
                icon = known.icon or def.fallbackIcon,
            })
        end
    end
    if not FindEntry(state.knownImbues, cdb.preferredImbue) then
        cdb.preferredImbue = state.knownImbues[1] and state.knownImbues[1].name or nil
    end

    -- Known Totems grouped by element (1=Fire, 2=Earth, 3=Water, 4=Air)
    for slot = 1, 4 do
        local elem = TOTEM_ELEMENTS[slot]
        local list = {}
        for _, sp in ipairs(elem.spells) do
            local known = C.IsSpellKnownByName(sp.name)
            if known then
                table.insert(list, {
                    name = sp.name,
                    duration = sp.duration,
                    color = elem.color,
                    spellID = known.spellID,
                    icon = known.icon or sp.fallbackIcon,
                })
            end
        end
        state.knownTotems[slot] = list
        if not FindEntry(list, cdb[elem.key]) then
            cdb[elem.key] = list[1] and list[1].name or nil
        end
    end

    -- Totem Utility spells (Call of the Elements / Totemic Recall / Totemic Projection)
    state.knownUtilities = {}
    for _, def in ipairs(TOTEM_UTILITY) do
        local known = C.IsSpellKnownByName(def.name)
        if known then
            table.insert(state.knownUtilities, {
                name = def.name,
                short = def.short,
                color = def.color,
                spellID = known.spellID,
                icon = known.icon or def.fallbackIcon,
            })
        end
    end
    if not FindEntry(state.knownUtilities, cdb.preferredUtility) then
        cdb.preferredUtility = state.knownUtilities[1] and state.knownUtilities[1].name or nil
    end

    -- Key talent flags for left-arc inner gem sockets
    state.hasMaelstrom = C.HasTalentByName("Maelstrom Weapon")
    state.hasFlurry = C.HasTalentByName("Flurry")

    -- Top-Right Cap Spell (Elemental & Restoration; Enhancement uses Weapon Imbue!)
    state.rightCapSpell = nil
    if state.spec == "Elemental" then
        for _, sName in ipairs({ "Lava Burst", "Elemental Mastery", "Chain Lightning", "Lightning Bolt" }) do
            local known = C.IsSpellKnownByName(sName)
            if known then state.rightCapSpell = known; break end
        end
    elseif state.spec == "Restoration" then
        for _, sName in ipairs({ "Riptide", "Nature's Swiftness", "Chain Heal", "Healing Wave" }) do
            local known = C.IsSpellKnownByName(sName)
            if known then state.rightCapSpell = known; break end
        end
    end

    -- Spec-ordered bottom cooldown crescent (avoid duplicating top-right cap or top utility)
    state.cdSpells = {}
    local skipRight = (state.spec ~= "Enhancement" and state.rightCapSpell) and state.rightCapSpell.name or nil
    local skipUtil = cdb.preferredUtility
    local rawList = CD_LISTS[state.spec] or CD_LISTS.Elemental
    for _, sName in ipairs(rawList) do
        if sName ~= skipRight and sName ~= skipUtil then
            local known = C.IsSpellKnownByName(sName)
            if known and #state.cdSpells < 7 then
                table.insert(state.cdSpells, known)
            end
        end
    end
end

-- =========================================================================
-- Hybrid Mana / Aura / Totem / Imbue / Cast / Swing Sync
-- =========================================================================
local function SyncMana()
    local cur = UnitPower and UnitPower("player", 0) or 0
    local mx = UnitPowerMax and UnitPowerMax("player", 0) or 100
    state.rawMana = cur
    state.rawMaxMana = mx
    if C.IsSecret(cur) or C.IsSecret(mx) then
        state.manaIsSecret = true
        return
    end
    state.manaIsSecret = false
    state.mana = C.SafeNumber(cur) or 0
    state.maxMana = math.max(1, C.SafeNumber(mx) or 100)
end

local function SyncWeaponEnchants()
    state.weaponEnchant = C.GetWeaponEnchantState()
end

local function SyncTotems()
    local now = GetTime()
    for slot = 1, 4 do
        local info = C.GetTotemSlotInfo(slot)
        if not info.isSecret then
            if info.haveTotem and info.duration > 0 then
                local rem = (info.startTime + info.duration) - now
                if rem > 0 then
                    state.totemState[slot] = {
                        active = true,
                        name = info.name,
                        startTime = info.startTime,
                        duration = info.duration,
                        remaining = rem,
                        icon = info.icon,
                    }
                    state.totemFallback[slot] = nil
                else
                    state.totemState[slot] = { active = false, remaining = 0, duration = 0 }
                end
            else
                state.totemState[slot] = { active = false, remaining = 0, duration = 0 }
                state.totemFallback[slot] = nil
            end
        else
            -- Secret in combat: use UNIT_SPELLCAST_SUCCEEDED fallback timer!
            local fb = state.totemFallback[slot]
            if fb and (fb.startTime + fb.duration) > now then
                state.totemState[slot] = {
                    active = true,
                    name = fb.name,
                    startTime = fb.startTime,
                    duration = fb.duration,
                    remaining = (fb.startTime + fb.duration) - now,
                    icon = fb.icon,
                }
            else
                state.totemState[slot] = { active = false, remaining = 0, duration = 0 }
            end
        end
    end
end

local function SyncBuffsSafe()
    local buffs, hadSecret = C.ScanUnitBuffs("player")
    if hadSecret then return end

    local now = GetTime()

    -- Active Shield (priority: Water / Lightning / Earth)
    local foundShield = nil
    for _, def in ipairs(SHIELDS) do
        local b = buffs[def.name]
        if b then
            foundShield = b
            state.activeShieldName = def.name
            state.activeShieldCharges = (b.stacks and b.stacks > 0) and b.stacks or def.maxCharges
            state.activeShieldExpires = (b.expirationTime and b.expirationTime > 0) and b.expirationTime or 0
            break
        end
    end
    if not foundShield then
        state.activeShieldName = nil
        state.activeShieldCharges = 0
        state.activeShieldExpires = 0
    end

    -- Maelstrom Weapon stacks
    local mw = buffs["Maelstrom Weapon"]
    state.maelstromStacks = (mw and mw.stacks) and math.min(5, mw.stacks) or 0

    -- Flurry charges
    local fl = buffs["Flurry"]
    state.flurryCharges = (fl and fl.stacks) and math.min(3, fl.stacks) or 0

    -- Clearcasting (Elemental Focus)
    state.hasClearcasting = buffs["Clearcasting"] ~= nil

    -- Timed surge buffs
    local em = buffs["Elemental Mastery"]
    state.emEnd = (em and em.expirationTime and em.expirationTime > now) and em.expirationTime or 0
    local ns = buffs["Nature's Swiftness"]
    state.nsEnd = (ns and ns.expirationTime and ns.expirationTime > now) and ns.expirationTime or 0
    local rf = buffs["Rage of the Farseer"]
    state.rotfEnd = (rf and rf.expirationTime and rf.expirationTime > now) and rf.expirationTime or 0
end

local function RefreshWeaponSpeed()
    if UnitAttackSpeed then
        local ok, mainSpeed, offSpeed = pcall(UnitAttackSpeed, "player")
        mainSpeed = ok and C.SafeNumber(mainSpeed) or nil
        offSpeed = ok and C.SafeNumber(offSpeed) or nil
        if mainSpeed and mainSpeed > 0.4 then
            state.swingDuration = mainSpeed
        end
        if offSpeed and offSpeed > 0.4 then
            state.ohSwingDuration = offSpeed
        end
    end
end

local function SyncPlayerCast(isChannel)
    local name, texture, startMS, endMS
    local channelFlag = false

    local function TryRead(fn, flag)
        if not fn then return false end
        local ok, n, _, tex, sMS, eMS = pcall(fn, "player")
        if not ok or n == nil or C.IsSecret(n) or C.IsSecret(sMS) or C.IsSecret(eMS) then
            return false
        end
        local s = C.SafeNumber(sMS)
        local e = C.SafeNumber(eMS)
        if s and e and e > s then
            name = C.SafeString(n)
            texture = (not C.IsSecret(tex)) and tex or nil
            startMS = s
            endMS = e
            channelFlag = flag
            return true
        end
        return false
    end

    local found = false
    if isChannel == true then
        found = TryRead(UnitChannelInfo, true)
    elseif isChannel == false then
        found = TryRead(UnitCastingInfo, false)
    else
        found = TryRead(UnitCastingInfo, false) or TryRead(UnitChannelInfo, true)
    end

    if found then
        state.castActive = true
        state.castIsChannel = channelFlag
        state.castName = name
        state.castIcon = texture
        state.castStart = startMS / 1000
        state.castEnd = endMS / 1000
        HUD:SetCasting(true)
    else
        state.castActive = false
        state.castIsChannel = false
        state.castName = nil
        state.castIcon = nil
        state.castStart = 0
        state.castEnd = 0
        HUD:SetCasting(false)
    end
end

local function TriggerStormPulse(r, g, b, duration)
    state.pulseStart = GetTime()
    state.pulseDuration = duration or 1.15
    state.pulseColor = { r or THEME.cyan[1], g or THEME.cyan[2], b or THEME.cyan[3] }
end

local function OnPlayerSpellSucceeded(spellID)
    local name = C.GetSpellName(spellID) or C.knownByID[spellID]
    if not name then return end
    local now = GetTime()

    -- Lightning surge animation colored by element
    local pCol = STORM_PULSE_SPELLS[name]
    if pCol then
        TriggerStormPulse(pCol[1], pCol[2], pCol[3], 1.15)
    end

    -- Track totem drop fallback timestamps (for combat-secret GetTotemInfo safety)
    local tDef = TOTEM_BY_NAME[name]
    if tDef then
        TriggerStormPulse(tDef.color[1], tDef.color[2], tDef.color[3], 0.95)
        state.totemFallback[tDef.slot] = {
            name = name,
            startTime = now,
            duration = tDef.duration,
            icon = C.GetSpellTexture(spellID) or tDef.fallbackIcon,
        }
        SyncTotems()
    end

    if name == "Totemic Recall" then
        wipe(state.totemFallback)
        SyncTotems()
    elseif name == "Flame Shock" then
        state.flameShockEnd = now + state.flameShockDur
    elseif name == "Riptide" then
        state.riptideEnd = now + state.riptideDur
    elseif name == "Elemental Mastery" then
        state.emEnd = now + 15
    elseif name == "Nature's Swiftness" then
        state.nsEnd = now + 10
    elseif name == "Rage of the Farseer" then
        state.rotfEnd = now + 15
    elseif name == "Water Shield" or name == "Lightning Shield" or name == "Earth Shield" then
        local def = FindEntry(SHIELDS, name)
        state.activeShieldName = name
        state.activeShieldCharges = def and def.maxCharges or 3
        state.activeShieldExpires = now + 600
    elseif MAELSTROM_CONSUMERS[name] then
        state.hasClearcasting = false
        if state.maelstromStacks > 0 and state.hasMaelstrom then
            state.maelstromStacks = 0
        end
    end
end

-- =========================================================================
-- UI Construction
-- =========================================================================
function S:Init(anchor)
    self.anchor = anchor
    self.root = CreateFrame("Frame", "JimJimHUDShamanFrame", anchor)
    self.root:SetAllPoints(anchor)

    local radius = JimJimHUDDB.arcRadius or 155

    -- 0. Edge-Aligned Carved Totem-Stone Collar & Crackling Chain Lightning Layer (NO top crest!)
    local boltL = self.root:CreateTexture(nil, "BACKGROUND", nil, -6)
    boltL:SetTexture(HUD.MEDIA_PATH .. "Shaman\\ShamanLightningLeft")
    boltL:SetBlendMode("ADD")
    boltL:SetAlpha(0)
    self.boltLeft = boltL

    local boltR = self.root:CreateTexture(nil, "BACKGROUND", nil, -6)
    boltR:SetTexture(HUD.MEDIA_PATH .. "Shaman\\ShamanLightningRight")
    boltR:SetBlendMode("ADD")
    boltR:SetAlpha(0)
    self.boltRight = boltR

    local stormL = self.root:CreateTexture(nil, "BACKGROUND", nil, -4)
    stormL:SetTexture(HUD.MEDIA_PATH .. "Shaman\\ShamanStormLeft")
    stormL:SetAlpha(0.90)
    self.stormLeft = stormL

    local stormR = self.root:CreateTexture(nil, "BACKGROUND", nil, -4)
    stormR:SetTexture(HUD.MEDIA_PATH .. "Shaman\\ShamanStormRight")
    stormR:SetAlpha(0.90)
    self.stormRight = stormR

    -- 1. Left Primary Curved Arc: Secret-Safe Live Mana Gauge + Inner Pip Arc
    self.manaArc = AE:CreateCurvedArc(self.root, {
        name = "JJHShmManaArc",
        side = "LEFT",
        radius = radius,
        thickness = 18,
        topDeg = 138,
        botDeg = 222,
        segments = 64,
        fillDirection = "BOTTOM_TO_TOP",
        fillColor = THEME.sapphire,
        fillColorEnd = THEME.cyan,
        trackColor = THEME.trackDark,
        trimColor = THEME.trimStorm,
        showSpark = true,
    })
    -- Up to 5 inner gem sockets (Enh: 5 Maelstrom Weapon or 3 Flurry; Elem/Resto: 3 Shield Orbs)
    self.manaArc:CreatePipArc(5, 29, 16)
    self.manaArc:EnableNativeStatusBar()

    -- 2. Right Primary Curved Arc: Cast/Channel Bar + Spec Mechanic (Swing / Flame Shock / Riptide)
    self.rightArc = AE:CreateCurvedArc(self.root, {
        name = "JJHShmRightArc",
        side = "RIGHT",
        radius = radius,
        thickness = 18,
        topDeg = 42,
        botDeg = -42,
        segments = 64,
        fillDirection = "BOTTOM_TO_TOP",
        fillColor = THEME.cyan,
        fillColorEnd = THEME.maelstrom,
        trackColor = THEME.trackDark,
        trimColor = THEME.trimStorm,
        showSpark = true,
    })

    -- 2b. Concentric Inner Off-Hand Dual-Wield Swing Arc (Enhancement DW only)
    self.offhandArc = AE:CreateCurvedArc(self.root, {
        name = "JJHShmOHArc",
        side = "RIGHT",
        radius = math.max(95, radius - 21),
        thickness = 7,
        topDeg = 38,
        botDeg = -38,
        segments = 44,
        fillDirection = "BOTTOM_TO_TOP",
        fillColor = THEME.offhand,
        trackColor = { 0.03, 0.06, 0.10, 0.55 },
        trimColor = { 0.22, 0.68, 0.96, 0.35 },
        showSpark = false,
    })
    self.offhandArc.valueText:SetText("")
    self.offhandArc.labelText:SetText("")
    self.offhandArc:Hide()

    -- 3. Actionable Alert Banner (below Top-Center 4-Element Totem Dock; no top spec pill!)
    local alert = CreateFrame("Frame", "JJHShmAlertBanner", self.root, C.BACKDROP_TEMPLATE)
    alert:SetSize(212, 26)
    alert:SetPoint("TOP", self.root, "TOP", 0, -66)
    C.ApplyBlizzardBackdrop(alert, 0.92, THEME.cyan, false)
    local alertFS = alert:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    alertFS:SetPoint("CENTER")
    alertFS:SetTextColor(0.88, 0.96, 1.00)
    alert.text = alertFS
    alert:Hide()
    self.alertBanner = alert

    -- 4. Interactive Clickable Medallions (Carved Tribal Storm-Rune Rings)
    self.flyout = SB:CreatePickerFlyout("JJHShmFlyout")

    -- Arc Caps
    self.shieldBtn = SB:CreateMedallion(self.root, "JJHShmShieldBtn", 42, THEME.cyan, SHM_RING)
    self.rightCapBtn = SB:CreateMedallion(self.root, "JJHShmRightCapBtn", 42, THEME.maelstrom, SHM_RING)

    -- Top-Center 4-Element Totem Dock + Utility + Weapon Imbue
    self.totemUtilBtn = SB:CreateMedallion(self.root, "JJHShmTotemUtilBtn", 32, THEME.cyan, SHM_RING)
    self.totemUtilBtn:Hide()

    self.totemBtns = {}
    for slot = 1, 4 do
        local elem = TOTEM_ELEMENTS[slot]
        local b = SB:CreateMedallion(self.root, "JJHShmTotemBtn" .. slot, 32, elem.color, SHM_RING)
        b:Hide()
        self.totemBtns[slot] = b
    end

    self.dockImbueBtn = SB:CreateMedallion(self.root, "JJHShmDockImbueBtn", 32, THEME.air, SHM_RING)
    self.dockImbueBtn:Hide()

    -- Bottom Curved Cooldown Crescent (up to 7 known spells)
    self.cdButtons = {}
    for i = 1, 7 do
        local b = SB:CreateMedallion(self.root, "JJHShmCDBtn" .. i, 34, THEME.cyan, SHM_RING)
        b:Hide()
        self.cdButtons[i] = b
    end

    -- 5. Event Frame (zero forbidden events; unit-scoped where applicable)
    local ev = CreateFrame("Frame")
    ev:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_POWER_FREQUENT", "player")
    ev:RegisterUnitEvent("UNIT_MAXPOWER", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_DELAYED", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_UPDATE", "player")
    ev:RegisterUnitEvent("UNIT_AURA", "player")
    ev:RegisterUnitEvent("UNIT_ATTACK_SPEED", "player")
    ev:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
    ev:RegisterEvent("PLAYER_TOTEM_UPDATE")
    ev:RegisterEvent("PLAYER_SWING")
    ev:RegisterEvent("PLAYER_ENTER_COMBAT")
    ev:RegisterEvent("PLAYER_LEAVE_COMBAT")

    ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
        if event == "UNIT_POWER_UPDATE" or event == "UNIT_POWER_FREQUENT" or event == "UNIT_MAXPOWER" then
            if arg1 == "player" then SyncMana() end
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            if arg1 == "player" and arg3 then
                OnPlayerSpellSucceeded(arg3)
            end
        elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_DELAYED" then
            if arg1 == "player" then SyncPlayerCast(false) end
        elseif event == "UNIT_SPELLCAST_CHANNEL_START" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
            if arg1 == "player" then SyncPlayerCast(true) end
        elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_CHANNEL_STOP" then
            if arg1 == "player" then SyncPlayerCast(nil) end
        elseif event == "UNIT_AURA" then
            if arg1 == "player" then SyncBuffsSafe() end
        elseif event == "UNIT_ATTACK_SPEED" then
            RefreshWeaponSpeed()
        elseif event == "UNIT_INVENTORY_CHANGED" then
            RefreshWeaponEquipment()
            SyncWeaponEnchants()
            self:ApplyLayout()
        elseif event == "PLAYER_TOTEM_UPDATE" then
            SyncTotems()
        elseif event == "PLAYER_SWING" then
            local swingDuration, swingType = arg1, arg2
            local mhType = (Enum and Enum.PlayerSwingType and Enum.PlayerSwingType.MainHand) or 0
            local ohType = (Enum and Enum.PlayerSwingType and Enum.PlayerSwingType.OffHand) or 1
            if not C.IsSecret(swingType) then
                local dur = C.SafeNumber(swingDuration)
                local now = GetTime()
                if swingType == nil or swingType == mhType then
                    if dur and dur > 0 then
                        state.swingDuration = dur
                    else
                        RefreshWeaponSpeed()
                    end
                    state.swingStart = now
                    state.swingLastEnd = now + state.swingDuration
                    -- Combat-safe Maelstrom Weapon stack estimate if aura table is secret
                    if state.hasMaelstrom and HUD.inCombat and state.maelstromStacks < 5 then
                        local _, hadSecret = C.ScanUnitBuffs("player")
                        if hadSecret then
                            state.maelstromStacks = state.maelstromStacks + 1
                            if state.maelstromStacks == 5 then
                                TriggerStormPulse(THEME.arcWhite[1], THEME.arcWhite[2], THEME.arcWhite[3], 1.25)
                            end
                        end
                    end
                elseif swingType == ohType then
                    if dur and dur > 0 then
                        state.ohSwingDuration = dur
                    else
                        RefreshWeaponSpeed()
                    end
                    state.ohSwingStart = now
                    state.ohSwingLastEnd = now + state.ohSwingDuration
                end
            end
        elseif event == "PLAYER_ENTER_COMBAT" then
            RefreshWeaponSpeed()
        elseif event == "PLAYER_LEAVE_COMBAT" then
            -- Never start swings on combat enter; only refresh on leave
            SyncWeaponEnchants()
        end
    end)
    self.eventFrame = ev

    state.spec = SD.GetEffectiveSpec()
    RefreshKnownSpells()
    RefreshWeaponSpeed()
    SyncMana()
    SyncWeaponEnchants()
    SyncTotems()
    SyncBuffsSafe()
    self:BindInteractiveButtons()
    self:ApplyLayout()
end

-- Determine how many inner pips the left Mana arc should display
local function GetLeftPipMode()
    if state.spec == "Enhancement" and (state.hasMaelstrom or HUD.testMode) then
        return "maelstrom", 5
    elseif state.spec == "Enhancement" and state.hasFlurry then
        return "flurry", 3
    elseif #state.knownShields > 0 then
        return "shield", 3
    end
    return "none", 0
end

local function ShouldUseSwingOnRightArc()
    if state.spec == "Enhancement" then return true end
    if state.spec == "Elemental" and not C.IsSpellKnownByName("Flame Shock") then return true end
    if state.spec == "Restoration" and not C.IsSpellKnownByName("Riptide") then return true end
    return false
end

function S:ApplyLayout()
    if not self.root then return end
    local db = GetDB()
    local R = JimJimHUDDB.arcRadius or 155

    -- Position & scale edge-aligned storm collar & lightning surge (1:1 exact match to arc outer rim!)
    if self.stormLeft and self.stormRight and self.boltLeft and self.boltRight then
        local artOn = (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false)
        if artOn then
            local sc = R / 155.0
            local aw = 256 * sc
            local ah = 512 * sc
            local offset = 105 * sc
            self.stormLeft:SetSize(aw, ah)
            self.stormLeft:ClearAllPoints()
            self.stormLeft:SetPoint("RIGHT", self.root, "CENTER", -offset, 0)
            self.stormLeft:Show()

            self.stormRight:SetSize(aw, ah)
            self.stormRight:ClearAllPoints()
            self.stormRight:SetPoint("LEFT", self.root, "CENTER", offset, 0)
            self.stormRight:Show()

            self.boltLeft:SetSize(aw, ah)
            self.boltLeft:ClearAllPoints()
            self.boltLeft:SetPoint("RIGHT", self.root, "CENTER", -offset, 0)
            self.boltLeft:Show()

            self.boltRight:SetSize(aw, ah)
            self.boltRight:ClearAllPoints()
            self.boltRight:SetPoint("LEFT", self.root, "CENTER", offset, 0)
            self.boltRight:Show()
        else
            self.stormLeft:Hide()
            self.stormRight:Hide()
            self.boltLeft:Hide()
            self.boltRight:Hide()
        end
    end

    if db.showManaArc ~= false then
        self.manaArc:Show()
        self.manaArc:SetGeometry(R, 18)
        local _, pipCount = GetLeftPipMode()
        self.manaArc:SetPipCount(pipCount)
        self.manaArc:SetPipsShown(pipCount > 0)
    else
        self.manaArc:Hide()
    end

    if db.showRightArc ~= false then
        self.rightArc:Show()
        self.rightArc:SetGeometry(R, 18)
    else
        self.rightArc:Hide()
    end

    local showOH = db.showRightArc ~= false
        and db.showOffhandArc ~= false
        and ShouldUseSwingOnRightArc()
        and (state.hasOffhandWeapon or (HUD.testMode and state.spec == "Enhancement"))
    if showOH then
        self.offhandArc:Show()
        self.offhandArc:SetGeometry(math.max(95, R - 21), 7)
    else
        self.offhandArc:Hide()
    end

    -- Guard secure button show/hide/reposition during combat lockdown
    if InCombatLockdown() then
        self.pendingLayout = true
        return
    end
    self.pendingLayout = false

    -- Arc Cap Medallions
    local topL = math.rad(134)
    self.shieldBtn:ClearAllPoints()
    self.shieldBtn:SetPoint("CENTER", self.root, "CENTER", (R + 2) * math.cos(topL), (R + 2) * math.sin(topL) + 12)
    if db.showManaArc ~= false and #state.knownShields > 0 then
        self.shieldBtn:Show()
    else
        self.shieldBtn:Hide()
    end

    local topR = math.rad(46)
    self.rightCapBtn:ClearAllPoints()
    self.rightCapBtn:SetPoint("CENTER", self.root, "CENTER", (R + 2) * math.cos(topR), (R + 2) * math.sin(topR) + 12)
    if db.showRightArc ~= false and ((state.spec == "Enhancement" and #state.knownImbues > 0) or state.rightCapSpell ~= nil) then
        self.rightCapBtn:Show()
    else
        self.rightCapBtn:Hide()
    end

    -- Top-Center 4-Element Totem & Upkeep Dock (centered dynamically with only visible buttons!)
    local dockList = {}
    if db.showTotemDock ~= false then
        if #state.knownUtilities > 0 then
            table.insert(dockList, self.totemUtilBtn)
        else
            self.totemUtilBtn:Hide()
        end
        for slot = 1, 4 do
            if #state.knownTotems[slot] > 0 then
                table.insert(dockList, self.totemBtns[slot])
            else
                self.totemBtns[slot]:Hide()
            end
        end
    else
        self.totemUtilBtn:Hide()
        for slot = 1, 4 do self.totemBtns[slot]:Hide() end
    end

    -- Dock Weapon Imbue button for Elem/Resto (Enhancement puts Weapon Imbue on rightCapBtn!)
    local showDockImbue = db.showImbueTracker ~= false and #state.knownImbues > 0 and state.spec ~= "Enhancement"
    local showDockRecall = db.showTotemDock ~= false and state.spec == "Enhancement" and C.IsSpellKnownByName("Totemic Recall") and (GetCharDB().preferredUtility ~= "Totemic Recall")
    if showDockImbue or showDockRecall then
        table.insert(dockList, self.dockImbueBtn)
    else
        self.dockImbueBtn:Hide()
    end

    local dockSpacing = 36
    local dockStartX = -((#dockList - 1) * dockSpacing) * 0.5
    for idx, btn in ipairs(dockList) do
        btn:ClearAllPoints()
        btn:SetPoint("TOP", self.root, "TOP", dockStartX + (idx - 1) * dockSpacing, -24)
        btn:Show()
    end

    -- Bottom Curved Cooldown Crescent (only known spells!)
    local numCD = (db.showCooldownRow ~= false) and #state.cdSpells or 0
    local cdRadius = math.max(115, R - 6)
    for i = 1, 7 do
        local btn = self.cdButtons[i]
        if i <= numCD then
            local sp = state.cdSpells[i]
            local spanDeg = math.min(72, (numCD - 1) * 14)
            local t = (numCD == 1) and 0.5 or (i - 1) / (numCD - 1)
            local deg = -90 - (spanDeg * 0.5) + spanDeg * t
            local rad = math.rad(deg)
            btn:ClearAllPoints()
            btn:SetPoint("CENTER", self.root, "CENTER", cdRadius * math.cos(rad), cdRadius * math.sin(rad) - 24)
            btn:SetIcon(sp.icon)
            btn:SetSpellAction(sp.name, sp.spellID, nil)
            btn.tooltipTitle = sp.name
            btn.tooltipHint = "Left-click: Cast " .. sp.name
            btn:Show()
        else
            btn:Hide()
        end
    end
end

function S:BindInteractiveButtons()
    local cdb = GetCharDB()

    -- Top-left cap: Preferred / Active Shield
    local shieldEntry = FindEntry(state.knownShields, cdb.preferredShield) or state.knownShields[1]
    if shieldEntry then
        self.shieldBtn:SetIcon(shieldEntry.icon)
        self.shieldBtn:SetRingColor(shieldEntry.color[1], shieldEntry.color[2], shieldEntry.color[3], 1.0)
        self.shieldBtn:SetSpellAction(shieldEntry.name, shieldEntry.spellID, function(anchorBtn)
            self.flyout:Open(anchorBtn, "Select Shaman Shield", state.knownShields, cdb.preferredShield, function(item)
                cdb.preferredShield = item.name
                self:BindInteractiveButtons()
                if HUD.Options then HUD.Options:Refresh() end
            end)
        end)
        self.shieldBtn.tooltipTitle = shieldEntry.name
        self.shieldBtn.tooltipHint = "Left-click: Cast Shield  |  Right-click: Choose Shield"
    else
        self.shieldBtn:SetSpellAction(nil, nil, nil)
    end

    -- Top-right cap: Enhancement = Weapon Imbue; Elemental/Resto = Flagship Spec Spell
    local imbueEntry = FindEntry(state.knownImbues, cdb.preferredImbue) or state.knownImbues[1]
    if state.spec == "Enhancement" and imbueEntry then
        self.rightCapDefaultIcon = imbueEntry.icon
        self.rightCapBtn:SetIcon(imbueEntry.icon)
        self.rightCapBtn:SetRingColor(imbueEntry.color[1], imbueEntry.color[2], imbueEntry.color[3], 1.0)
        self.rightCapBtn:SetSpellAction(imbueEntry.name, imbueEntry.spellID, function(anchorBtn)
            self.flyout:Open(anchorBtn, "Select Weapon Imbue", state.knownImbues, cdb.preferredImbue, function(item)
                cdb.preferredImbue = item.name
                self:BindInteractiveButtons()
                if HUD.Options then HUD.Options:Refresh() end
            end)
        end)
        self.rightCapBtn.tooltipTitle = imbueEntry.name
        self.rightCapBtn.tooltipHint = "Left-click: Apply Imbue  |  Right-click: Choose Imbue"
    elseif state.rightCapSpell then
        self.rightCapDefaultIcon = state.rightCapSpell.icon
        self.rightCapBtn:SetIcon(state.rightCapSpell.icon)
        local rCol = (state.spec == "Elemental") and THEME.fire or THEME.healTeal
        self.rightCapBtn:SetRingColor(rCol[1], rCol[2], rCol[3], 1.0)
        self.rightCapBtn:SetSpellAction(state.rightCapSpell.name, state.rightCapSpell.spellID, nil)
        self.rightCapBtn.tooltipTitle = state.rightCapSpell.name
        self.rightCapBtn.tooltipHint = "Left-click: Cast " .. state.rightCapSpell.name
    else
        self.rightCapDefaultIcon = nil
        self.rightCapBtn:SetSpellAction(nil, nil, nil)
    end

    -- Top-Center Utility (Call of the Elements / Totemic Recall / Totemic Projection)
    local utilEntry = FindEntry(state.knownUtilities, cdb.preferredUtility) or state.knownUtilities[1]
    if utilEntry then
        self.totemUtilBtn:SetIcon(utilEntry.icon)
        self.totemUtilBtn:SetRingColor(utilEntry.color[1], utilEntry.color[2], utilEntry.color[3], 1.0)
        self.totemUtilBtn:SetSpellAction(utilEntry.name, utilEntry.spellID, function(anchorBtn)
            self.flyout:Open(anchorBtn, "Select Totem Utility", state.knownUtilities, cdb.preferredUtility, function(item)
                cdb.preferredUtility = item.name
                RefreshKnownSpells()
                self:BindInteractiveButtons()
                self:ApplyLayout()
            end)
        end)
        self.totemUtilBtn.tooltipTitle = utilEntry.name
        self.totemUtilBtn.tooltipHint = (#state.knownUtilities > 1)
            and "Left-click: Cast  |  Right-click: Switch Utility"
            or ("Left-click: Cast " .. utilEntry.name)
    else
        self.totemUtilBtn:SetSpellAction(nil, nil, nil)
    end

    -- Top-Center 4-Element Totem Buttons
    for slot = 1, 4 do
        local elem = TOTEM_ELEMENTS[slot]
        local list = state.knownTotems[slot]
        local chosen = FindEntry(list, cdb[elem.key]) or list[1]
        local btn = self.totemBtns[slot]
        if chosen then
            btn:SetIcon(chosen.icon)
            btn:SetRingColor(elem.color[1], elem.color[2], elem.color[3], 1.0)
            btn:SetSpellAction(chosen.name, chosen.spellID, function(anchorBtn)
                self.flyout:Open(anchorBtn, "Select " .. elem.label .. " Totem", list, cdb[elem.key], function(item)
                    cdb[elem.key] = item.name
                    self:BindInteractiveButtons()
                end)
            end)
            btn.tooltipTitle = chosen.name
            btn.tooltipHint = "Left-click: Drop Totem  |  Right-click: Choose " .. elem.label .. " Totem"
        else
            btn:SetSpellAction(nil, nil, nil)
        end
    end

    -- Top-Center Right Flank: Imbue Tracker (Elem/Resto) OR quick Totemic Recall (Enh)
    if state.spec == "Enhancement" then
        local recall = C.IsSpellKnownByName("Totemic Recall")
        if recall and cdb.preferredUtility ~= "Totemic Recall" then
            self.dockImbueBtn:SetIcon(recall.icon)
            self.dockImbueBtn:SetRingColor(THEME.maelstrom[1], THEME.maelstrom[2], THEME.maelstrom[3], 1.0)
            self.dockImbueBtn:SetSpellAction(recall.name, recall.spellID, nil)
            self.dockImbueBtn.tooltipTitle = "Totemic Recall"
            self.dockImbueBtn.tooltipHint = "Left-click: Recall active totems for mana"
        else
            self.dockImbueBtn:SetSpellAction(nil, nil, nil)
        end
    elseif imbueEntry then
        self.dockImbueBtn:SetIcon(imbueEntry.icon)
        self.dockImbueBtn:SetRingColor(imbueEntry.color[1], imbueEntry.color[2], imbueEntry.color[3], 1.0)
        self.dockImbueBtn:SetSpellAction(imbueEntry.name, imbueEntry.spellID, function(anchorBtn)
            self.flyout:Open(anchorBtn, "Select Weapon Imbue", state.knownImbues, cdb.preferredImbue, function(item)
                cdb.preferredImbue = item.name
                self:BindInteractiveButtons()
                if HUD.Options then HUD.Options:Refresh() end
            end)
        end)
        self.dockImbueBtn.tooltipTitle = imbueEntry.name
        self.dockImbueBtn.tooltipHint = "Left-click: Apply Imbue  |  Right-click: Choose Imbue"
    else
        self.dockImbueBtn:SetSpellAction(nil, nil, nil)
    end
end

-- =========================================================================
-- Callbacks from Core
-- =========================================================================
function S:OnSpecChanged()
    state.spec = SD.GetEffectiveSpec()
    RefreshKnownSpells()
    self:BindInteractiveButtons()
    self:ApplyLayout()
end

function S:OnSpellsOrTalentsChanged()
    state.spec = SD.GetEffectiveSpec()
    RefreshKnownSpells()
    self:BindInteractiveButtons()
    self:ApplyLayout()
end

function S:OnCombatChanged(inCombat)
    if not inCombat then
        if self.pendingLayout then
            self:ApplyLayout()
        end
        SyncBuffsSafe()
        SyncWeaponEnchants()
        SyncTotems()
    else
        RefreshWeaponSpeed()
        SyncMana()
    end
end

function S:OnTestModeChanged()
    self:ApplyLayout()
    if not HUD.testMode then
        self.alertBanner:Hide()
        self.shieldBtn:SetPulse(false)
        self.rightCapBtn:SetPulse(false)
        self.dockImbueBtn:SetPulse(false)
        for slot = 1, 4 do self.totemBtns[slot]:SetPulse(false) end
        SyncBuffsSafe()
        SyncTotems()
    end
end

local function SetAlert(self, key, text, r, g, b, withSound)
    if not key or not text then
        self.alertBanner:Hide()
        state.lastAlertKey = nil
        return
    end
    self.alertBanner.text:SetText(text)
    if self.alertBanner.SetBackdropBorderColor then
        self.alertBanner:SetBackdropBorderColor(r, g, b, 0.95)
    end
    self.alertBanner:Show()
    if withSound and key ~= state.lastAlertKey then
        local now = GetTime()
        if (now - state.lastSoundTime) > 4.0 then
            state.lastSoundTime = now
            C.PlayAlertSound()
        end
    end
    state.lastAlertKey = key
end

local function GetCastColor(castName, isChannel)
    if isChannel then
        return 0.36, 0.84, 1.00, 0.84, 0.96, 1.00
    end
    if castName then
        if castName:find("Lava") or castName:find("Flame") or castName:find("Fire") then
            return THEME.fire[1], THEME.fire[2], THEME.fire[3], THEME.lavaHot[1], THEME.lavaHot[2], THEME.lavaHot[3]
        elseif castName:find("Heal") or castName:find("Chain Heal") or castName:find("Riptide") then
            return THEME.healTeal[1], THEME.healTeal[2], THEME.healTeal[3], THEME.arcWhite[1], THEME.arcWhite[2], THEME.arcWhite[3]
        end
    end
    return THEME.sapphire[1], THEME.sapphire[2], THEME.sapphire[3], THEME.cyan[1], THEME.cyan[2], THEME.cyan[3]
end

-- Helper to render Weapon Imbue upkeep state onto either rightCapBtn (Enh) or dockImbueBtn (Elem/Resto)
local function UpdateImbueButton(btn, db, showWarning)
    if not btn or not btn:IsShown() or #state.knownImbues == 0 then return nil, nil end
    local mh = state.weaponEnchant.mh
    local oh = state.weaponEnchant.oh
    local mhSec = (mh.has and mh.expirationMs > 0) and (mh.expirationMs / 1000) or 0
    local ohMissing = state.hasOffhandWeapon and (not oh.has)
    local missingOrLow = (not mh.has) or ohMissing or (mhSec > 0 and mhSec < 300)

    if not mh.has then
        btn:SetDesaturated(true, 0.52)
        btn.badgeText:SetText("!")
        btn.badgeText:SetTextColor(1.0, 0.32, 0.26)
        btn.labelText:SetText("NO IMB")
        btn:SetPulse(showWarning and db.alertMissingImbue, THEME.warningRed[1], THEME.warningRed[2], THEME.warningRed[3])
        return "missing", "WEAPON IMBUE MISSING!"
    elseif ohMissing then
        btn:SetDesaturated(false, 0.90)
        btn.badgeText:SetText("OH!")
        btn.badgeText:SetTextColor(1.0, 0.58, 0.20)
        btn.labelText:SetText(FormatShortTime(mhSec))
        btn:SetPulse(showWarning and db.alertMissingImbue, THEME.fire[1], THEME.fire[2], THEME.fire[3])
        return "oh_missing", "OFF-HAND IMBUE MISSING!"
    else
        btn:SetDesaturated(false, 1.0)
        btn.badgeText:SetText("")
        btn.labelText:SetText(mhSec > 0 and FormatShortTime(mhSec) or "")
        if missingOrLow then
            btn:SetPulse(showWarning and db.alertMissingImbue, THEME.lavaHot[1], THEME.lavaHot[2], THEME.lavaHot[3])
            return nil, nil
        else
            btn:SetPulse(false)
            return nil, nil
        end
    end
end

-- =========================================================================
-- Live Update Loop
-- =========================================================================
function S:OnUpdate(elapsed)
    if not self.root then return end
    local db = GetDB()
    local now = GetTime()

    -- Expire local cast window cleanly
    if state.castActive and state.castEnd > 0 and now >= state.castEnd then
        state.castActive = false
        state.castIsChannel = false
        state.castName = nil
        state.castIcon = nil
        HUD:SetCasting(false)
    end

    -- Throttled polling for weapon enchants & totems (lightweight, smooth timers)
    state.lastEnchantPoll = state.lastEnchantPoll + elapsed
    if state.lastEnchantPoll >= 0.40 then
        state.lastEnchantPoll = 0
        SyncWeaponEnchants()
    end
    state.lastTotemPoll = state.lastTotemPoll + elapsed
    if state.lastTotemPoll >= 0.20 then
        state.lastTotemPoll = 0
        SyncTotems()
    end

    SyncMana()
    local alertKey, alertText, ar, ag, ab, alertSound
    local lowThreshold = (db.lowManaThreshold or 25) / 100
    local emActive = state.emEnd > now
    local nsActive = state.nsEnd > now
    local rotfActive = state.rotfEnd > now
    local fsRem = math.max(0, state.flameShockEnd - now)
    local rtRem = math.max(0, state.riptideEnd - now)

    -- 1. Left Arc: Secret-Safe Live Mana Gauge + Inner Gems
    if db.showManaArc ~= false then
        if state.manaIsSecret then
            local probeSpell = C.IsSpellKnownByName("Lightning Bolt") or C.IsSpellKnownByName("Healing Wave") or C.IsSpellKnownByName("Earth Shock")
            local _, isOOM = false, false
            if probeSpell then
                _, isOOM = C.IsSpellUsable(probeSpell.spellID or probeSpell.name)
            end
            local mr, mg, mb = THEME.cyan[1], THEME.cyan[2], THEME.cyan[3]
            if isOOM then
                mr, mg, mb = THEME.lowMana[1], THEME.lowMana[2], THEME.lowMana[3]
            end
            self.manaArc:SetNativeSecretValue(state.rawMana, state.rawMaxMana, mr, mg, mb)
            self.manaArc:SetPulse(isOOM and HUD.inCombat, THEME.lowMana[1], THEME.lowMana[2], THEME.lowMana[3], 0.72)
            local okFmt = pcall(self.manaArc.valueText.SetFormattedText, self.manaArc.valueText, "%d", state.rawMana)
            if not okFmt then pcall(self.manaArc.valueText.SetText, self.manaArc.valueText, state.rawMana) end
            self.manaArc.labelText:SetText(isOOM and "LOW MANA" or "MANA")
        else
            local pct = math.min(1, math.max(0, state.mana / state.maxMana))
            self.manaArc:SetNativeMode(false)
            self.manaArc:SetValue(pct)
            if pct <= lowThreshold then
                self.manaArc:SetColor(THEME.lowMana[1], THEME.lowMana[2], THEME.lowMana[3], THEME.warningRed[1], THEME.warningRed[2], THEME.warningRed[3])
                self.manaArc:SetPulse(HUD.inCombat, THEME.lowMana[1], THEME.lowMana[2], THEME.lowMana[3], 0.78)
                self.manaArc.labelText:SetText("LOW MANA")
            else
                self.manaArc:SetColor(THEME.sapphire[1], THEME.sapphire[2], THEME.sapphire[3], THEME.cyan[1], THEME.cyan[2], THEME.cyan[3])
                self.manaArc:SetPulse(false)
                self.manaArc.labelText:SetText(HUD.inCombat and "MANA" or "")
            end
            self.manaArc.valueText:SetText((pct < 0.999 or HUD.inCombat) and string.format("%d%%", math.floor(pct * 100 + 0.5)) or "")
        end

        -- Inner Pip Arc: Maelstrom (5) / Flurry (3) / Shield Orbs (3)
        local pipMode, pipCount = GetLeftPipMode()
        if pipMode == "maelstrom" then
            for i = 1, 5 do
                local lit = i <= state.maelstromStacks
                local maxReady = (state.maelstromStacks >= 5)
                local col = maxReady and THEME.arcWhite or THEME.cyan
                self.manaArc:SetPipState(i, lit, col[1], col[2], col[3], maxReady)
            end
            if state.maelstromStacks >= 5 and db.alertProcs then
                alertKey, alertText, ar, ag, ab, alertSound = "mw5", "5 MAELSTROM — INSTANT!", THEME.arcWhite[1], THEME.arcWhite[2], THEME.arcWhite[3], true
            end
        elseif pipMode == "flurry" then
            for i = 1, 3 do
                self.manaArc:SetPipState(i, i <= state.flurryCharges, THEME.maelstrom[1], THEME.maelstrom[2], THEME.maelstrom[3], false)
            end
        elseif pipMode == "shield" then
            local sDef = FindEntry(SHIELDS, state.activeShieldName)
            local col = (sDef and sDef.color) or THEME.cyan
            local showCharges = state.activeShieldName and math.min(3, math.max(1, state.activeShieldCharges)) or 0
            for i = 1, 3 do
                self.manaArc:SetPipState(i, i <= showCharges, col[1], col[2], col[3], showCharges == 1)
            end
        end
        self.manaArc:UpdateAnimation(elapsed)
    end

    -- Top-Left Shield Cap Medallion
    if self.shieldBtn:IsShown() then
        if state.activeShieldName then
            local sDef = FindEntry(SHIELDS, state.activeShieldName)
            if sDef then
                self.shieldBtn:SetRingColor(sDef.color[1], sDef.color[2], sDef.color[3], 1.0)
            end
            self.shieldBtn:SetDesaturated(false, 1.0)
            self.shieldBtn.badgeText:SetText(state.activeShieldCharges > 0 and tostring(state.activeShieldCharges) or "")
            self.shieldBtn.badgeText:SetTextColor(0.84, 0.96, 1.0)
            self.shieldBtn.labelText:SetText("")
            self.shieldBtn:SetPulse(false)
        else
            self.shieldBtn:SetDesaturated(true, 0.52)
            self.shieldBtn.badgeText:SetText("")
            if db.alertMissingShield and HUD.inCombat then
                self.shieldBtn:SetRingColor(THEME.warningRed[1], THEME.warningRed[2], THEME.warningRed[3], 1.0)
                self.shieldBtn:SetPulse(true, THEME.warningRed[1], THEME.warningRed[2], THEME.warningRed[3])
                self.shieldBtn.labelText:SetText("SHIELD")
                if not alertKey then
                    alertKey, alertText, ar, ag, ab, alertSound = "no_shield", "SHIELD MISSING!", THEME.warningRed[1], THEME.warningRed[2], THEME.warningRed[3], true
                end
            else
                self.shieldBtn:SetPulse(false)
                self.shieldBtn.labelText:SetText("")
            end
        end
    end

    -- 2. Right Arc: Cast/Channel Bar OR Spec Mechanic (Swing / Flame Shock / Riptide)
    if db.showRightArc ~= false then
        if db.showCastBar ~= false and state.castActive and state.castEnd > state.castStart then
            local dur = state.castEnd - state.castStart
            local rem = math.max(0, state.castEnd - now)
            local pct = state.castIsChannel and (rem / dur) or math.min(1, (now - state.castStart) / dur)
            local c1, c2, c3, c4, c5, c6 = GetCastColor(state.castName, state.castIsChannel)
            self.rightArc:SetColor(c1, c2, c3, c4, c5, c6)
            self.rightArc:SetValue(pct)
            self.rightArc:SetPulse(false)
            self.rightArc.valueText:SetText(string.format("%.1fs", rem))
            self.rightArc.labelText:SetText(state.castName and state.castName:sub(1, 10) or "CAST")
            if state.castIcon then self.rightCapBtn:SetIcon(state.castIcon) end
            self.rightCapBtn:SetDesaturated(false, 1.0)
            self.rightCapBtn:SetPulse(true, c1, c2, c3)
        else
            if self.rightCapDefaultIcon then
                self.rightCapBtn:SetIcon(self.rightCapDefaultIcon)
            end

            if ShouldUseSwingOnRightArc() then
                if state.swingLastEnd > now and (state.swingLastEnd - state.swingStart) > 0.05 then
                    local totalDur = state.swingLastEnd - state.swingStart
                    local swRem = math.max(0, state.swingLastEnd - now)
                    local swPct = math.min(1, math.max(0, (now - state.swingStart) / totalDur))
                    if rotfActive then
                        self.rightArc:SetColor(THEME.cyan[1], THEME.cyan[2], THEME.cyan[3], THEME.arcWhite[1], THEME.arcWhite[2], THEME.arcWhite[3])
                        self.rightArc:SetPulse(true, THEME.cyan[1], THEME.cyan[2], THEME.cyan[3], 0.72)
                        self.rightArc.labelText:SetText("FARSEER")
                    else
                        self.rightArc:SetColor(THEME.sapphire[1], THEME.sapphire[2], THEME.sapphire[3], THEME.maelstrom[1], THEME.maelstrom[2], THEME.maelstrom[3])
                        self.rightArc:SetPulse(false)
                        self.rightArc.labelText:SetText("SWING")
                    end
                    self.rightArc:SetValue(swPct)
                    self.rightArc.valueText:SetText(string.format("%.1fs", swRem))
                else
                    self.rightArc:SetValue(0)
                    self.rightArc:SetPulse(false)
                    self.rightArc.valueText:SetText("")
                    self.rightArc.labelText:SetText("")
                end
            elseif state.spec == "Elemental" then
                if fsRem > 0 then
                    self.rightArc:SetColor(THEME.fire[1], THEME.fire[2], THEME.fire[3], THEME.lavaHot[1], THEME.lavaHot[2], THEME.lavaHot[3])
                    self.rightArc:SetValue(math.min(1, fsRem / state.flameShockDur))
                    self.rightArc:SetPulse(fsRem <= 3.0, THEME.fire[1], THEME.fire[2], THEME.fire[3], 0.75)
                    self.rightArc.valueText:SetText(string.format("%.1fs", fsRem))
                    self.rightArc.labelText:SetText("FLAME")
                elseif emActive or state.hasClearcasting then
                    self.rightArc:SetColor(THEME.cyan[1], THEME.cyan[2], THEME.cyan[3], THEME.arcWhite[1], THEME.arcWhite[2], THEME.arcWhite[3])
                    self.rightArc:SetValue(emActive and math.min(1, (state.emEnd - now) / 15) or 1.0)
                    self.rightArc:SetPulse(true, THEME.cyan[1], THEME.cyan[2], THEME.cyan[3], 0.80)
                    self.rightArc.valueText:SetText(emActive and string.format("%.1fs", state.emEnd - now) or "PROC")
                    self.rightArc.labelText:SetText(emActive and "MASTERY" or "CLEAR")
                else
                    self.rightArc:SetValue(0)
                    self.rightArc:SetPulse(false)
                    self.rightArc.valueText:SetText("")
                    self.rightArc.labelText:SetText(HUD.inCombat and "NO FS" or "")
                end
            elseif state.spec == "Restoration" then
                if rtRem > 0 then
                    self.rightArc:SetColor(THEME.water[1], THEME.water[2], THEME.water[3], THEME.healTeal[1], THEME.healTeal[2], THEME.healTeal[3])
                    self.rightArc:SetValue(math.min(1, rtRem / state.riptideDur))
                    self.rightArc:SetPulse(rtRem <= 3.5, THEME.healTeal[1], THEME.healTeal[2], THEME.healTeal[3], 0.72)
                    self.rightArc.valueText:SetText(string.format("%.1fs", rtRem))
                    self.rightArc.labelText:SetText("RIPTIDE")
                elseif nsActive then
                    self.rightArc:SetColor(THEME.healTeal[1], THEME.healTeal[2], THEME.healTeal[3], THEME.arcWhite[1], THEME.arcWhite[2], THEME.arcWhite[3])
                    self.rightArc:SetValue(math.min(1, (state.nsEnd - now) / 10))
                    self.rightArc:SetPulse(true, THEME.healTeal[1], THEME.healTeal[2], THEME.healTeal[3], 0.82)
                    self.rightArc.valueText:SetText(string.format("%.1fs", state.nsEnd - now))
                    self.rightArc.labelText:SetText("SWIFT")
                else
                    self.rightArc:SetValue(0)
                    self.rightArc:SetPulse(false)
                    self.rightArc.valueText:SetText("")
                    self.rightArc.labelText:SetText("")
                end
            end

            -- Top-Right Cap live status
            if state.spec == "Enhancement" then
                local imbStatus, imbMsg = UpdateImbueButton(self.rightCapBtn, db, HUD.inCombat)
                if imbStatus and HUD.inCombat and db.alertMissingImbue and not alertKey then
                    alertKey, alertText, ar, ag, ab, alertSound = "imb_" .. imbStatus, imbMsg, THEME.fire[1], THEME.fire[2], THEME.fire[3], true
                end
            elseif state.rightCapSpell and self.rightCapBtn:IsShown() then
                local onCD = C.ApplySpellCooldown(self.rightCapBtn.cooldown, self.rightCapBtn.cdText, state.rightCapSpell.spellID or state.rightCapSpell.name)
                local lavaReady = (state.spec == "Elemental" and state.rightCapSpell.name == "Lava Burst" and fsRem > 0 and not onCD)
                if lavaReady then
                    self.rightCapBtn:SetDesaturated(false, 1.0)
                    self.rightCapBtn:SetPulse(true, THEME.fire[1], THEME.fire[2], THEME.fire[3])
                    self.rightCapBtn.labelText:SetText("CRIT!")
                    if db.alertProcs and not alertKey then
                        alertKey, alertText, ar, ag, ab, alertSound = "lvb_crit", "LAVA BURST READY!", THEME.fire[1], THEME.fire[2], THEME.fire[3], true
                    end
                else
                    self.rightCapBtn:SetDesaturated(onCD and true or false, onCD and 0.56 or 1.0)
                    self.rightCapBtn:SetPulse(false)
                    self.rightCapBtn.labelText:SetText("")
                end
            end
        end
        self.rightArc:UpdateAnimation(elapsed)
    end

    -- 2b. Concentric Inner Off-Hand Dual-Wield Swing Arc
    if self.offhandArc:IsShown() then
        if state.ohSwingLastEnd > now and (state.ohSwingLastEnd - state.ohSwingStart) > 0.05 then
            local ohDur = state.ohSwingLastEnd - state.ohSwingStart
            local ohPct = math.min(1, math.max(0, (now - state.ohSwingStart) / ohDur))
            self.offhandArc:SetValue(ohPct)
        else
            self.offhandArc:SetValue(0)
        end
    end

    -- Proc callout banners (Clearcasting / Elemental Mastery / Nature's Swiftness)
    if db.alertProcs and not alertKey then
        if state.hasClearcasting then
            alertKey, alertText, ar, ag, ab = "cc", "CLEARCASTING!", THEME.cyan[1], THEME.cyan[2], THEME.cyan[3]
        elseif emActive then
            alertKey, alertText, ar, ag, ab = "em", "ELEMENTAL MASTERY!", THEME.cyan[1], THEME.cyan[2], THEME.cyan[3]
        elseif nsActive then
            alertKey, alertText, ar, ag, ab = "ns", "NATURE'S SWIFTNESS!", THEME.healTeal[1], THEME.healTeal[2], THEME.healTeal[3]
        end
    end

    -- 3. Top-Center 4-Element Totem Dock + Utility + Dock Imbue/Recall
    if self.totemUtilBtn:IsShown() then
        local cdb = GetCharDB()
        local uEntry = FindEntry(state.knownUtilities, cdb.preferredUtility) or state.knownUtilities[1]
        if uEntry then
            local onCD = C.ApplySpellCooldown(self.totemUtilBtn.cooldown, self.totemUtilBtn.cdText, uEntry.spellID or uEntry.name)
            self.totemUtilBtn:SetDesaturated(onCD and true or false, onCD and 0.56 or 1.0)
        end
    end

    for slot = 1, 4 do
        local btn = self.totemBtns[slot]
        if btn and btn:IsShown() then
            local elem = TOTEM_ELEMENTS[slot]
            local ts = state.totemState[slot]
            if ts and ts.active and ts.remaining > 0 then
                local rem = math.max(0, (ts.startTime + ts.duration) - now)
                btn:SetDesaturated(false, 1.0)
                btn:SetRingColor(elem.color[1], elem.color[2], elem.color[3], 1.0)
                btn.labelText:SetText(FormatShortTime(rem))
                if rem <= 10 and ts.duration >= 12 then
                    btn:SetPulse(true, elem.color[1], elem.color[2], elem.color[3])
                    if HUD.inCombat and db.alertTotemExpiring ~= false and rem <= 8 and not alertKey then
                        alertKey, alertText, ar, ag, ab = "tot_exp_" .. slot, elem.label:upper() .. " TOTEM EXPIRING!", elem.color[1], elem.color[2], elem.color[3]
                    end
                else
                    btn:SetPulse(false)
                end
            else
                btn:SetDesaturated(true, 0.52)
                btn.labelText:SetText("")
                btn:SetPulse(false)
            end
            btn:UpdateAnimation(elapsed)
        end
    end

    if self.dockImbueBtn:IsShown() then
        if state.spec == "Enhancement" then
            local recall = C.IsSpellKnownByName("Totemic Recall")
            if recall then
                local onCD = C.ApplySpellCooldown(self.dockImbueBtn.cooldown, self.dockImbueBtn.cdText, recall.spellID or recall.name)
                self.dockImbueBtn:SetDesaturated(onCD and true or false, onCD and 0.56 or 1.0)
                self.dockImbueBtn:SetPulse(false)
            end
        else
            local imbStatus, imbMsg = UpdateImbueButton(self.dockImbueBtn, db, HUD.inCombat)
            if imbStatus and HUD.inCombat and db.alertMissingImbue and not alertKey then
                alertKey, alertText, ar, ag, ab, alertSound = "imb_" .. imbStatus, imbMsg, THEME.fire[1], THEME.fire[2], THEME.fire[3], true
            end
        end
        self.dockImbueBtn:UpdateAnimation(elapsed)
    end

    -- 4. Bottom Cooldown Crescent
    for i = 1, #state.cdSpells do
        local btn = self.cdButtons[i]
        local sp = state.cdSpells[i]
        if btn and btn:IsShown() and sp then
            local onCD = C.ApplySpellCooldown(btn.cooldown, btn.cdText, sp.spellID or sp.name)
            local usable, noMana = C.IsSpellUsable(sp.spellID or sp.name)
            if onCD then
                btn:SetDesaturated(true, 0.60)
                btn.icon:SetVertexColor(1, 1, 1)
                btn:SetPulse(false)
            elseif noMana then
                btn:SetDesaturated(false, 0.68)
                btn.icon:SetVertexColor(0.54, 0.62, 1.00)
                btn:SetPulse(false)
            elseif usable then
                btn:SetDesaturated(false, 1.0)
                btn.icon:SetVertexColor(1, 1, 1)
                btn:SetPulse(false)
            else
                btn:SetDesaturated(true, 0.55)
                btn.icon:SetVertexColor(1, 1, 1)
                btn:SetPulse(false)
            end
            btn:UpdateAnimation(elapsed)
        end
    end

    -- 5. Dynamic Storm Collar Glow & Crackling Chain-Lightning Surge Animations (respects Design Opacity!)
    if self.stormLeft and self.stormRight and self.boltLeft and self.boltRight and (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false) then
        local R = JimJimHUDDB.arcRadius or 155
        local sc = R / 155.0
        local offset = 105 * sc
        local dAlpha = (JimJimHUDDB and JimJimHUDDB.designAlpha) or 0.90
        state.pulsePhase = (state.pulsePhase or 0) + elapsed * 3.8
        local breathe = 0.5 + 0.5 * math.sin(state.pulsePhase * 0.65)
        local collarAlpha = math.min(1.0, ((HUD.inCombat and 0.88 or 0.78) + 0.12 * breathe) * dAlpha)
        self.stormLeft:SetAlpha(collarAlpha)
        self.stormRight:SetAlpha(collarAlpha)

        local pElapsed = now - (state.pulseStart or 0)
        local activeSurge = (state.maelstromStacks >= 5) or state.hasClearcasting or emActive or nsActive or rotfActive
        if state.pulseStart > 0 and pElapsed >= 0 and pElapsed < (state.pulseDuration or 1.15) then
            local p = pElapsed / (state.pulseDuration or 1.15)
            local expand = 1.0 + 0.14 * p
            local drift = 12 * p * sc
            local a = (1.0 - p) * 0.96 * dAlpha
            local pc = state.pulseColor
            self.boltLeft:SetSize(256 * sc * expand, 512 * sc * expand)
            self.boltLeft:ClearAllPoints()
            self.boltLeft:SetPoint("RIGHT", self.root, "CENTER", -offset - drift, 0)
            self.boltLeft:SetVertexColor(pc[1], pc[2], pc[3])
            self.boltLeft:SetAlpha(a)

            self.boltRight:SetSize(256 * sc * expand, 512 * sc * expand)
            self.boltRight:ClearAllPoints()
            self.boltRight:SetPoint("LEFT", self.root, "CENTER", offset + drift, 0)
            self.boltRight:SetVertexColor(pc[1], pc[2], pc[3])
            self.boltRight:SetAlpha(a)
        elseif HUD.inCombat and activeSurge then
            local flicker = 0.5 + 0.5 * math.sin(state.pulsePhase * 3.2)
            local scPulse = 1.0 + 0.04 * flicker
            local a = (0.34 + 0.42 * flicker) * dAlpha
            local cr, cg, cb = THEME.cyan[1], THEME.cyan[2], THEME.cyan[3]
            if nsActive then cr, cg, cb = THEME.healTeal[1], THEME.healTeal[2], THEME.healTeal[3] end
            if state.maelstromStacks >= 5 then cr, cg, cb = THEME.arcWhite[1], THEME.arcWhite[2], THEME.arcWhite[3] end
            self.boltLeft:SetSize(256 * sc * scPulse, 512 * sc * scPulse)
            self.boltLeft:ClearAllPoints()
            self.boltLeft:SetPoint("RIGHT", self.root, "CENTER", -offset, 0)
            self.boltLeft:SetVertexColor(cr, cg, cb)
            self.boltLeft:SetAlpha(a)

            self.boltRight:SetSize(256 * sc * scPulse, 512 * sc * scPulse)
            self.boltRight:ClearAllPoints()
            self.boltRight:SetPoint("LEFT", self.root, "CENTER", offset, 0)
            self.boltRight:SetVertexColor(cr, cg, cb)
            self.boltRight:SetAlpha(a)
        else
            self.boltLeft:SetAlpha(0)
            self.boltRight:SetAlpha(0)
        end
    end

    self.shieldBtn:UpdateAnimation(elapsed)
    self.rightCapBtn:UpdateAnimation(elapsed)
    SetAlert(self, alertKey, alertText, ar or THEME.cyan[1], ag or THEME.cyan[2], ab or THEME.cyan[3], alertSound)
end

-- =========================================================================
-- Live Test / Preview Mode
-- =========================================================================
local DEMO_SURGE_COLORS = {
    THEME.cyan,
    THEME.fire,
    THEME.healTeal,
    THEME.earth,
}

function S:UpdateTestMode(t, elapsed)
    local db = GetDB()
    local spec = state.spec
    local demoMana = 0.20 + 0.78 * (0.5 + 0.5 * math.sin(t * 0.75))

    if db.showManaArc ~= false then
        self.manaArc:SetNativeMode(false)
        self.manaArc:SetValue(demoMana)
        if demoMana <= ((db.lowManaThreshold or 25) / 100) then
            self.manaArc:SetColor(THEME.lowMana[1], THEME.lowMana[2], THEME.lowMana[3], THEME.warningRed[1], THEME.warningRed[2], THEME.warningRed[3])
            self.manaArc:SetPulse(true, THEME.lowMana[1], THEME.lowMana[2], THEME.lowMana[3], 0.76)
            self.manaArc.labelText:SetText("LOW MANA")
        else
            self.manaArc:SetColor(THEME.sapphire[1], THEME.sapphire[2], THEME.sapphire[3], THEME.cyan[1], THEME.cyan[2], THEME.cyan[3])
            self.manaArc:SetPulse(false)
            self.manaArc.labelText:SetText("MANA")
        end
        self.manaArc.valueText:SetText(string.format("%d%%", math.floor(demoMana * 100 + 0.5)))

        if spec == "Enhancement" then
            local mw = (math.floor(t * 1.1) % 5) + 1
            for i = 1, 5 do
                local col = (mw == 5) and THEME.arcWhite or THEME.cyan
                self.manaArc:SetPipState(i, i <= mw, col[1], col[2], col[3], mw == 5)
            end
        else
            local charges = (math.floor(t * 0.7) % 3) + 1
            for i = 1, 3 do
                self.manaArc:SetPipState(i, i <= charges, THEME.water[1], THEME.water[2], THEME.water[3], charges == 1)
            end
        end
        self.manaArc:UpdateAnimation(elapsed)
    end

    if db.showRightArc ~= false then
        if spec == "Enhancement" then
            local swPct = (t % 2.6) / 2.6
            self.rightArc:SetColor(THEME.sapphire[1], THEME.sapphire[2], THEME.sapphire[3], THEME.maelstrom[1], THEME.maelstrom[2], THEME.maelstrom[3])
            self.rightArc:SetValue(swPct)
            self.rightArc:SetPulse(false)
            self.rightArc.valueText:SetText(string.format("%.1fs", 2.6 * (1 - swPct)))
            self.rightArc.labelText:SetText("SWING")
            SetAlert(self, "test_enh", "5 MAELSTROM — INSTANT!  (Preview)", THEME.arcWhite[1], THEME.arcWhite[2], THEME.arcWhite[3], false)
        elseif spec == "Elemental" then
            local fsRem = 12 - (t % 12)
            self.rightArc:SetColor(THEME.fire[1], THEME.fire[2], THEME.fire[3], THEME.lavaHot[1], THEME.lavaHot[2], THEME.lavaHot[3])
            self.rightArc:SetValue(fsRem / 12)
            self.rightArc:SetPulse(fsRem <= 3.0, THEME.fire[1], THEME.fire[2], THEME.fire[3], 0.75)
            self.rightArc.valueText:SetText(string.format("%.1fs", fsRem))
            self.rightArc.labelText:SetText("FLAME")
            SetAlert(self, "test_ele", "LAVA BURST READY!  (Preview)", THEME.fire[1], THEME.fire[2], THEME.fire[3], false)
        else
            local rtRem = 15 - (t % 15)
            self.rightArc:SetColor(THEME.water[1], THEME.water[2], THEME.water[3], THEME.healTeal[1], THEME.healTeal[2], THEME.healTeal[3])
            self.rightArc:SetValue(rtRem / 15)
            self.rightArc:SetPulse(rtRem <= 3.5, THEME.healTeal[1], THEME.healTeal[2], THEME.healTeal[3], 0.72)
            self.rightArc.valueText:SetText(string.format("%.1fs", rtRem))
            self.rightArc.labelText:SetText("RIPTIDE")
            SetAlert(self, "test_res", "NATURE'S SWIFTNESS!  (Preview)", THEME.healTeal[1], THEME.healTeal[2], THEME.healTeal[3], false)
        end
        self.rightArc:UpdateAnimation(elapsed)
    end

    if self.offhandArc:IsShown() then
        self.offhandArc:SetValue((t % 1.8) / 1.8)
    end

    -- Demo ticking timers on Totem buttons
    local demoDurs = { 60, 300, 300, 300 }
    for slot = 1, 4 do
        local btn = self.totemBtns[slot]
        if btn and btn:IsShown() then
            local rem = demoDurs[slot] - ((t + slot * 11) % demoDurs[slot])
            btn:SetDesaturated(false, 1.0)
            btn.labelText:SetText(FormatShortTime(rem))
        end
    end

    if self.shieldBtn:IsShown() then
        self.shieldBtn:SetDesaturated(false, 1.0)
        self.shieldBtn.badgeText:SetText("3")
    end
    if self.dockImbueBtn:IsShown() and spec ~= "Enhancement" then
        self.dockImbueBtn:SetDesaturated(false, 1.0)
        self.dockImbueBtn.labelText:SetText("54m")
    elseif self.rightCapBtn:IsShown() and spec == "Enhancement" then
        self.rightCapBtn:SetDesaturated(false, 1.0)
        self.rightCapBtn.labelText:SetText("54m")
    end

    -- Crackling elemental lightning surge every 3.2s cycling Fire / Cyan / Teal / Earth!
    if self.stormLeft and self.stormRight and self.boltLeft and self.boltRight and (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false) then
        local R = JimJimHUDDB.arcRadius or 155
        local sc = R / 155.0
        local offset = 105 * sc
        local dAlpha = (JimJimHUDDB and JimJimHUDDB.designAlpha) or 0.90
        local cycle = math.floor(t / 3.2) % #DEMO_SURGE_COLORS
        local scCol = DEMO_SURGE_COLORS[cycle + 1]
        local p = (t % 3.2) / 1.25
        if p <= 1.0 then
            local expand = 1.0 + 0.14 * p
            local drift = 12 * p * sc
            local a = (1.0 - p) * 0.96 * dAlpha
            self.boltLeft:SetSize(256 * sc * expand, 512 * sc * expand)
            self.boltLeft:ClearAllPoints()
            self.boltLeft:SetPoint("RIGHT", self.root, "CENTER", -offset - drift, 0)
            self.boltLeft:SetVertexColor(scCol[1], scCol[2], scCol[3])
            self.boltLeft:SetAlpha(a)

            self.boltRight:SetSize(256 * sc * expand, 512 * sc * expand)
            self.boltRight:ClearAllPoints()
            self.boltRight:SetPoint("LEFT", self.root, "CENTER", offset + drift, 0)
            self.boltRight:SetVertexColor(scCol[1], scCol[2], scCol[3])
            self.boltRight:SetAlpha(a)
        else
            self.boltLeft:SetAlpha(0)
            self.boltRight:SetAlpha(0)
        end
        self.stormLeft:SetAlpha(0.92 * dAlpha)
        self.stormRight:SetAlpha(0.92 * dAlpha)
    end
end

-- =========================================================================
-- Shaman Options Tab (plugged into Options.lua Tab 3!)
-- =========================================================================
local optWidgets = {}

local function CyclePreferred(list, key)
    if not list or #list == 0 then return end
    local cdb = GetCharDB()
    local cur = cdb[key]
    local nextIdx = 1
    for i, item in ipairs(list) do
        if item.name == cur then
            nextIdx = (i % #list) + 1
            break
        end
    end
    cdb[key] = list[nextIdx].name
    S:BindInteractiveButtons()
    S:RefreshOptions()
end

function S:BuildOptionsPanel(panel, O)
    local db = GetDB()
    O.CreateSectionHeader(panel, "Mana & Spec Arcs", 0, -4, 500)

    optWidgets.showManaArc = O.CreateCheck(panel, "Left Mana Gauge Arc", 0, -28,
        function() return db.showManaArc ~= false end,
        function(v) db.showManaArc = v; S:ApplyLayout() end)

    optWidgets.showRightArc = O.CreateCheck(panel, "Right Spec / Swing Timer Arc", 220, -28,
        function() return db.showRightArc ~= false end,
        function(v) db.showRightArc = v; S:ApplyLayout() end)

    optWidgets.showOH = O.CreateCheck(panel, "Dual-Wield Off-Hand Inner Arc (Enh)", 0, -54,
        function() return db.showOffhandArc ~= false end,
        function(v) db.showOffhandArc = v; S:ApplyLayout() end)

    optWidgets.showCast = O.CreateCheck(panel, "Right Arc Cast / Channel Bar", 240, -54,
        function() return db.showCastBar ~= false end,
        function(v) db.showCastBar = v end)

    O.CreateSectionHeader(panel, "Totems, Imbues & Cooldowns", 0, -90, 500)

    optWidgets.showTotems = O.CreateCheck(panel, "Top 4-Element Totem Dock", 0, -114,
        function() return db.showTotemDock ~= false end,
        function(v) db.showTotemDock = v; S:ApplyLayout() end)

    optWidgets.showImbue = O.CreateCheck(panel, "Weapon Imbue Tracker", 240, -114,
        function() return db.showImbueTracker ~= false end,
        function(v) db.showImbueTracker = v; S:ApplyLayout() end)

    optWidgets.showCD = O.CreateCheck(panel, "Bottom Cooldown Crescent", 0, -140,
        function() return db.showCooldownRow ~= false end,
        function(v) db.showCooldownRow = v; S:ApplyLayout() end)

    optWidgets.showClassArt = O.CreateCheck(panel, "Storm Runes & Lightning Art", 240, -140,
        function() return db.showClassArt ~= false end,
        function(v) db.showClassArt = v; S:ApplyLayout() end)

    O.CreateSectionHeader(panel, "Alerts & Thresholds", 0, -176, 500)

    optWidgets.alShield = O.CreateCheck(panel, "Missing Shield Alert (Combat)", 0, -200,
        function() return db.alertMissingShield ~= false end,
        function(v) db.alertMissingShield = v end)

    optWidgets.alImbue = O.CreateCheck(panel, "Missing Weapon Imbue Alert", 240, -200,
        function() return db.alertMissingImbue ~= false end,
        function(v) db.alertMissingImbue = v end)

    optWidgets.alProcs = O.CreateCheck(panel, "Proc & Surge Alerts (MW / CC / LvB)", 0, -226,
        function() return db.alertProcs ~= false end,
        function(v) db.alertProcs = v end)

    optWidgets.alTotemExp = O.CreateCheck(panel, "Totem Expiring Warning (<8s)", 240, -226,
        function() return db.alertTotemExpiring ~= false end,
        function(v) db.alertTotemExpiring = v end)

    optWidgets.manaSlider = O.CreateSlider(panel, "Low Mana Warning Threshold", 0, -256, 232, 10, 50, 5, "%d%%",
        function() return db.lowManaThreshold or 25 end,
        function(v) db.lowManaThreshold = v end)

    O.CreateSectionHeader(panel, "Preferred Shield & Weapon Imbue", 0, -314, 500)
    local note = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("TOPLEFT", 0, -334)
    note:SetText("Tip: Right-click any Totem, Shield, Utility, or Imbue medallion out of combat to pick spells.")

    optWidgets.prefShieldBtn = O.CreateActionButton(panel, "Shield", 0, -356, 236, 26, function()
        CyclePreferred(state.knownShields, "preferredShield")
    end)
    optWidgets.prefImbueBtn = O.CreateActionButton(panel, "Imbue", 248, -356, 236, 26, function()
        CyclePreferred(state.knownImbues, "preferredImbue")
    end)
    self:RefreshOptions()
end

function S:RefreshOptions()
    for _, w in pairs(optWidgets) do
        if w.Refresh then w:Refresh() end
    end
    local cdb = GetCharDB()
    if optWidgets.prefShieldBtn then
        optWidgets.prefShieldBtn:SetText("Shield: " .. (cdb.preferredShield or "None"))
    end
    if optWidgets.prefImbueBtn then
        optWidgets.prefImbueBtn:SetText("Imbue: " .. (cdb.preferredImbue or "None"))
    end
end

function S:PrintDebug()
    local activeTotems = 0
    for slot = 1, 4 do
        if state.totemState[slot] and state.totemState[slot].active then
            activeTotems = activeTotems + 1
        end
    end
    HUD:Print(string.format("Shaman: Spec=%s Mana=%d/%d (Secret=%s) Shield=%s(%d) ImbueMH=%s ImbueOH=%s Totems=%d/4 MW=%d DW=%s Shields=%d Imbues=%d CDs=%d",
        tostring(state.spec), state.mana, state.maxMana, tostring(state.manaIsSecret),
        tostring(state.activeShieldName), state.activeShieldCharges,
        tostring(state.weaponEnchant.mh.has), tostring(state.weaponEnchant.oh.has),
        activeTotems, state.maelstromStacks, tostring(state.hasOffhandWeapon),
        #state.knownShields, #state.knownImbues, #state.cdSpells))
end
