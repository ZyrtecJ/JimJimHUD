-- JimJimHUD: Shaman v2.0 Class Module (ShamanForever Parity + Storm Runes & Chain-Lightning Surges!)
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector
local AE = HUD.ArcEngine
local SB = HUD.SecureButtons
local CM = HUD.CooldownManager
local EM = HUD.EditMode

local S = {}
HUD:RegisterClassModule("SHAMAN", S)

S.classToken = "SHAMAN"
S.icon = "Interface\\Icons\\Spell_Nature_BloodLust"
S.isV2 = true
S.capabilities = { tankCapable = false, hasRunReport = true, usesSwingTimer = true, usesCooldownManager = true }

local SHM_RING = HUD.MEDIA_PATH .. "Shaman\\ShamanRingFrame"
local THEME = {
    sapphire   = { 0.00, 0.44, 0.87 },
    cyan       = { 0.22, 0.76, 0.98 },
    maelstrom  = { 0.18, 0.86, 0.78 },
    arcWhite   = { 0.80, 0.96, 1.00 },
    lowMana    = { 0.54, 0.26, 0.94 },
    trackDark  = { 0.03, 0.06, 0.11, 0.82 },
    trimStorm  = { 0.22, 0.68, 0.96, 0.70 },
    fire       = { 1.00, 0.42, 0.14 },
    earth      = { 0.82, 0.60, 0.30 },
    water      = { 0.16, 0.68, 0.98 },
    air        = { 0.62, 0.92, 1.00 },
    healTeal   = { 0.18, 0.90, 0.68 },
    gold       = { 1.00, 0.82, 0.26 },
    warnRed    = { 0.96, 0.26, 0.22 },
}

-- Exact WoW Forever Windfury proc spell IDs (from ShamanForever!)
local WF_PROCS = {
    [439431] = "weapon", [439440] = "weapon", [439441] = "weapon", [461636] = "weapon",
    [8233] = "weapon",   [8236] = "weapon",   [10484] = "weapon",  [16361] = "weapon", [16363] = "weapon",
    [8516] = "totem",    [10608] = "totem",   [10610] = "totem",
}

-- Reagent item IDs
local ITEM_ANKH   = 17030
local ITEM_SCALES = 17057
local ITEM_OIL    = 17058

local SHIELDS = {
    { name = "Water Shield",     maxCharges = 3, color = THEME.water, fallbackIcon = "Interface\\Icons\\Ability_Shaman_WaterShield" },
    { name = "Lightning Shield", maxCharges = 3, color = THEME.cyan,  fallbackIcon = "Interface\\Icons\\Spell_Nature_LightningShield" },
    { name = "Earth Shield",     maxCharges = 6, color = THEME.earth, fallbackIcon = "Interface\\Icons\\Spell_Nature_SkinofEarth" },
}

local IMBUE_SPELLS = {
    { name = "Windfury Weapon",    color = THEME.air,      fallbackIcon = "Interface\\Icons\\Spell_Nature_Cyclone" },
    { name = "Flametongue Weapon", color = THEME.fire,     fallbackIcon = "Interface\\Icons\\Spell_Fire_FlameTounge" },
    { name = "Frostbrand Weapon",  color = THEME.water,    fallbackIcon = "Interface\\Icons\\Spell_Frost_FrostBrand" },
    { name = "Rockbiter Weapon",   color = THEME.earth,    fallbackIcon = "Interface\\Icons\\Spell_Nature_RockBiter" },
    { name = "Earthliving Weapon", color = THEME.healTeal, fallbackIcon = "Interface\\Icons\\Spell_Shaman_GiftEarthmother" },
}

local TOTEM_ELEMENTS = {
    { slot = 1, label = "Fire",  key = "fireTotem",  color = THEME.fire, spells = {
        { name = "Searing Totem",           dur = 60,  icon = "Interface\\Icons\\Spell_Fire_SearingTotem" },
        { name = "Magma Totem",             dur = 20,  icon = "Interface\\Icons\\Spell_Fire_SelfDestruct" },
        { name = "Fire Nova Totem",         dur = 5,   icon = "Interface\\Icons\\Spell_Fire_SealOfFire" },
        { name = "Flametongue Totem",       dur = 300, buff = "Flametongue Totem", icon = "Interface\\Icons\\Spell_Nature_GuardianWard" },
        { name = "Frost Resistance Totem",  dur = 300, buff = "Frost Resistance",  icon = "Interface\\Icons\\Spell_FrostResistanceTotem_01" },
    } },
    { slot = 2, label = "Earth", key = "earthTotem", color = THEME.earth, spells = {
        { name = "Strength of Earth Totem", dur = 300, buff = "Strength of Earth", icon = "Interface\\Icons\\Spell_Nature_EarthBindTotem" },
        { name = "Stoneskin Totem",         dur = 300, buff = "Stoneskin",         icon = "Interface\\Icons\\Spell_Nature_StoneSkinTotem" },
        { name = "Tremor Totem",            dur = 120, icon = "Interface\\Icons\\Spell_Nature_TremorTotem" },
        { name = "Earthbind Totem",         dur = 45,  icon = "Interface\\Icons\\Spell_Nature_StrengthOfEarthTotem02" },
        { name = "Stoneclaw Totem",         dur = 15,  icon = "Interface\\Icons\\Spell_Nature_StoneClawTotem" },
    } },
    { slot = 3, label = "Water", key = "waterTotem", color = THEME.water, spells = {
        { name = "Mana Spring Totem",       dur = 300, buff = "Mana Spring",       icon = "Interface\\Icons\\Spell_Nature_ManaRegenTotem" },
        { name = "Healing Stream Totem",    dur = 300, buff = "Healing Stream",    icon = "Interface\\Icons\\INV_Spear_04" },
        { name = "Mana Tide Totem",         dur = 12,  buff = "Mana Tide",         icon = "Interface\\Icons\\Spell_Frost_SummonWaterElemental" },
        { name = "Poison Cleansing Totem",  dur = 120, icon = "Interface\\Icons\\Spell_Nature_PoisonCleansingTotem" },
        { name = "Disease Cleansing Totem", dur = 120, icon = "Interface\\Icons\\Spell_Nature_DiseaseCleansingTotem" },
        { name = "Fire Resistance Totem",   dur = 300, buff = "Fire Resistance",   icon = "Interface\\Icons\\Spell_FireResistanceTotem_01" },
    } },
    { slot = 4, label = "Air",   key = "airTotem",   color = THEME.air, spells = {
        { name = "Windfury Totem",          dur = 300, buff = "Windfury Totem",    icon = "Interface\\Icons\\Spell_Nature_Windfury" },
        { name = "Grace of Air Totem",      dur = 300, buff = "Grace of Air",      icon = "Interface\\Icons\\Spell_Nature_InvisibilityTotem" },
        { name = "Wrath of Air Totem",      dur = 300, buff = "Wrath of Air Totem",icon = "Interface\\Icons\\Spell_Nature_SlowingTotem" },
        { name = "Grounding Totem",         dur = 45,  icon = "Interface\\Icons\\Spell_Nature_GroundingTotem" },
        { name = "Windwall Totem",          dur = 300, buff = "Windwall",          icon = "Interface\\Icons\\Spell_Nature_EarthBind" },
        { name = "Nature Resistance Totem", dur = 300, buff = "Nature Resistance", icon = "Interface\\Icons\\Spell_Nature_NatureResistanceTotem" },
        { name = "Tranquil Air Totem",      dur = 300, buff = "Tranquil Air",      icon = "Interface\\Icons\\Spell_Nature_Brilliance" },
    } },
}

local TOTEM_BY_NAME = {}
for _, elem in ipairs(TOTEM_ELEMENTS) do
    for _, sp in ipairs(elem.spells) do TOTEM_BY_NAME[sp.name] = { slot = elem.slot, dur = sp.dur, color = elem.color, buff = sp.buff, icon = sp.icon } end
end

local UTILITY_CALLS = {
    { name = "Call of the Elements",  color = THEME.cyan,      icon = "Interface\\Icons\\Spell_Shaman_Dropall_01" },
    { name = "Call of the Ancestors", color = THEME.earth,     icon = "Interface\\Icons\\Spell_Shaman_Dropall_02" },
    { name = "Call of the Spirits",   color = THEME.maelstrom, icon = "Interface\\Icons\\Spell_Shaman_Dropall_03" },
    { name = "Totemic Recall",        color = THEME.teal or THEME.maelstrom, icon = "Interface\\Icons\\Spell_Shaman_TotemRecall" },
    { name = "Totemic Projection",    color = THEME.air,       icon = "Interface\\Icons\\Ability_Shaman_TotemRelocation" },
}

local SHOCK_SPELLS = { "Earth Shock", "Flame Shock", "Frost Shock" }
local SPEC_ABILITIES = {
    Elemental   = { "Lava Burst", "Chain Lightning", "Elemental Mastery", "Fire Nova", "Nature's Swiftness", "Grounding Totem" },
    Enhancement = { "Stormstrike", "Fire Nova", "Rage of the Farseer", "Earthbind Totem", "Stoneclaw Totem", "Grounding Totem" },
    Restoration = { "Riptide", "Nature's Swiftness", "Mana Tide Totem", "Chain Heal", "Grounding Totem", "Tremor Totem" },
}

local STORM_PULSE = {
    ["Lava Burst"]           = THEME.fire,
    ["Flame Shock"]          = THEME.fire,
    ["Fire Nova"]            = THEME.fire,
    ["Earth Shock"]          = THEME.earth,
    ["Riptide"]              = THEME.healTeal,
    ["Nature's Swiftness"]   = THEME.healTeal,
    ["Mana Tide Totem"]      = THEME.water,
    ["Stormstrike"]          = THEME.cyan,
    ["Chain Lightning"]      = THEME.cyan,
    ["Elemental Mastery"]    = THEME.cyan,
    ["Rage of the Farseer"]  = THEME.cyan,
    ["Call of the Elements"] = THEME.cyan,
    ["Purge"]                = THEME.gold,
}

-- Seed fear/charm/sleep caster list (plus user-added via /jjh tremor add)
local DEFAULT_TREMOR_MOBS = {
    ["blackened basilisk"] = true, ["blighted horror"] = true, ["cold eye basilisk"] = true,
    ["crushridge enforcer"] = true, ["death singer"] = true, ["dread weaver"] = true,
    ["shadowweaver"] = true, ["warlock"] = true, ["necromancer"] = true,
    ["magram wrangler"] = true, ["nefarian"] = true, ["onyxia"] = true,
    ["magmadar"] = true, ["hakkar"] = true, ["kel'thuzad"] = true,
}

local MW_BUFF_IDS = { [408505] = true, [53817] = true }
local TIMER_REMAINING = (Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime) or 1
local TIMER_IMMEDIATE = (Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate) or 0

local function AurasSecret()
    if C_Secrets and C_Secrets.ShouldAurasBeSecret then
        local ok, v = pcall(C_Secrets.ShouldAurasBeSecret)
        if ok and (C.IsSecret(v) or v == true) then return true end
    end
    return false
end

local function AurasReadable()
    return (not InCombatLockdown()) and (not AurasSecret())
end

local DEFAULT_CLASS_DB = {
    showClassArt = true,
    showManaArc = true,
    showRacialArc = true,
    lowManaPct = 25,
    showTotemBar = true,
    showTotemRange = true,
    showKeybinds = true,
    showShield = true,
    shieldIdleWhen = "2PLUS", -- NEVER | 2PLUS | MISSING
    showMaelstrom = true,
    showImbue = true,
    showFlameShock = true,
    fsExpireSec = 4,
    showPurge = true,
    purgeSkipLong = true,
    purgeMaxMins = 2,
    showShocks = true,
    showAbilities = true,
    showWFWeapon = true,
    showWFTotem = true,
    wfSound = false,
    showTremor = true,
    tremorSound = false,
    showUtility = true,
    ankhWarnAt = 3,
    totemSets = { {}, {}, {} },
    customTremorMobs = {},
}

-- =========================================================================
-- Live Runtime State
-- =========================================================================
local state = {
    spec = "Elemental",
    mana = 100, maxMana = 100, rawMana = 100, rawMaxMana = 100, manaSecret = false,
    hasOH = false,
    racialDef = nil, racialByName = nil, racialActive = false, racialName = nil, racialEnd = 0, racialDur = 10, racialColor = THEME.cyan,
    activeShield = nil, shieldCharges = 0,
    mwStacks = 0, mwExpires = 0, hasMW = false, prevMWStacks = 0, mwPreview = false, mwPreviewTime = 0,
    mwNativeOK = false, mwNativePending = false, mwLayoutPending = false,
    hasClearcasting = false,
    weaponEnchant = { mh = { has = false, expirationMs = 0 }, oh = { has = false, expirationMs = 0 } },
    totemState = { {}, {}, {}, {} },
    totemFallback = {},
    playerBuffs = {},
    -- Per-GUID Flame Shock tracking with UNIT_COMBAT miss detection!
    fsByGUID = {}, pendingFS = nil,
    -- Purge
    purgeReady = false, purgeIcon = nil,
    -- Windfury proc banner
    wfText = "", wfIcon = nil, wfUntil = 0, wfColor = THEME.air,
    -- Tremor warning
    tremorWarn = false,
    -- Reagents
    ankhCount = 0, scalesCount = 0, oilCount = 0,
    hasWW = false, hasWB = false,
    -- Storm & Chain-Lightning Surge animations (KEPT!)
    pulseStart = 0, pulseDur = 1.15, pulseColor = THEME.cyan, pulsePhase = 0,
    -- Known spells
    knownShields = {}, knownImbues = {}, knownTotems = { {}, {}, {}, {} }, knownUtils = {},
    -- Previews & throttles
    prevWF = false, prevPurge = false, prevTremor = false, editShown = false,
    lastSlowPoll = 0, lastCMScan = 0, lastTotemPoll = 0,
}

local function GetDB() return HUD:GetClassDB("SHAMAN", DEFAULT_CLASS_DB) end
local function GetCharDB()
    if not JimJimHUDCharDB then JimJimHUDCharDB = {} end
    if type(JimJimHUDCharDB.shaman) ~= "table" then JimJimHUDCharDB.shaman = {} end
    return JimJimHUDCharDB.shaman
end
local function FindEntry(list, name)
    if not name or not list then return nil end
    for _, it in ipairs(list) do if it.name == name then return it end end
    return nil
end
local function FmtShort(sec)
    if not sec or sec <= 0 then return "" end
    if sec >= 60 then return string.format("%dm", math.ceil(sec / 60)) end
    if sec >= 10 then return string.format("%ds", math.ceil(sec)) end
    return string.format("%.1f", sec)
end

local function TriggerStormPulse(col, dur)
    state.pulseStart = GetTime()
    state.pulseDur = dur or 1.15
    state.pulseColor = col or THEME.cyan
    HUD:WakeUpdate()
end

local function TriggerWFAlert(kind)
    local db = GetDB()
    if kind == "weapon" and not db.showWFWeapon then return end
    if kind == "totem" and not db.showWFTotem then return end
    state.wfText = "Windfury!"
    state.wfIcon = (kind == "totem") and "Interface\\Icons\\Spell_Nature_Windfury" or "Interface\\Icons\\Spell_Nature_Cyclone"
    state.wfColor = (kind == "totem") and THEME.cyan or THEME.arcWhite
    state.wfUntil = GetTime() + 1.6
    TriggerStormPulse(THEME.air, 0.95)
    if db.wfSound then C.PlayAlertSound() end
    if HUD.RunReport then HUD.RunReport:RecordMetric("wfProcs", 1) end
    HUD:WakeUpdate()
end

function S:GetRequiredTrackedBuffs()
    local list = {}
    if (not state.mwNativeOK) and C.HasTalentByName("Maelstrom Weapon") then table.insert(list, "Maelstrom Weapon") end
    if C.IsSpellKnownByName("Lightning Shield") then table.insert(list, "Lightning Shield") end
    if C.IsSpellKnownByName("Water Shield") then table.insert(list, "Water Shield") end
    if C.HasTalentByName("Elemental Focus") then table.insert(list, "Clearcasting") end
    if C.IsSpellKnownByName("Elemental Mastery") then table.insert(list, "Elemental Mastery") end
    if C.IsSpellKnownByName("Rage of the Farseer") then table.insert(list, "Rage of the Farseer") end
    return list
end

local function RefreshEquipment()
    state.hasOH = false
    local ohID = GetInventoryItemID and GetInventoryItemID("player", 17)
    if ohID and not C.IsSecret(ohID) then
        local getInfo = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
        if getInfo then
            local _, _, _, _, _, clsID = getInfo(ohID)
            state.hasOH = (clsID == 2)
        end
    end
end

function S:GetLevelingFallbackSpec()
    RefreshEquipment()
    return state.hasOH and "Enhancement" or "Elemental"
end

local function RefreshKnownSpells()
    RefreshEquipment()
    local cdb = GetCharDB()

    state.knownShields = {}
    for _, d in ipairs(SHIELDS) do
        local k = C.IsSpellKnownByName(d.name)
        if k then table.insert(state.knownShields, { name = d.name, maxCharges = d.maxCharges, color = d.color, spellID = k.spellID, icon = k.icon or d.fallbackIcon }) end
    end
    if not FindEntry(state.knownShields, cdb.preferredShield) then cdb.preferredShield = state.knownShields[1] and state.knownShields[1].name or nil end

    state.knownImbues = {}
    for _, d in ipairs(IMBUE_SPELLS) do
        local k = C.IsSpellKnownByName(d.name)
        if k then table.insert(state.knownImbues, { name = d.name, color = d.color, spellID = k.spellID, icon = k.icon or d.fallbackIcon }) end
    end
    if not FindEntry(state.knownImbues, cdb.preferredImbue) then cdb.preferredImbue = state.knownImbues[1] and state.knownImbues[1].name or nil end

    for slot = 1, 4 do
        local elem = TOTEM_ELEMENTS[slot]
        local list = {}
        for _, sp in ipairs(elem.spells) do
            local k = C.IsSpellKnownByName(sp.name)
            if k then table.insert(list, { name = sp.name, dur = sp.dur, buff = sp.buff, color = elem.color, spellID = k.spellID, icon = k.icon or sp.icon }) end
        end
        state.knownTotems[slot] = list
        if not FindEntry(list, cdb[elem.key]) then cdb[elem.key] = list[1] and list[1].name or nil end
    end

    state.knownUtils = {}
    for _, d in ipairs(UTILITY_CALLS) do
        local k = C.IsSpellKnownByName(d.name)
        if k then table.insert(state.knownUtils, { name = d.name, color = d.color, spellID = k.spellID, icon = k.icon or d.icon }) end
    end
    if not FindEntry(state.knownUtils, cdb.preferredUtility) then cdb.preferredUtility = state.knownUtils[1] and state.knownUtils[1].name or nil end

    state.hasMW = C.HasTalentByName("Maelstrom Weapon") or C.IsSpellIDKnown(408498) or C.IsSpellIDKnown(408505)
end

-- Totem Sets (1/2/3)
function S:SaveTotemSet(idx)
    local cdb, db = GetCharDB(), GetDB()
    db.totemSets[idx] = { fireTotem = cdb.fireTotem, earthTotem = cdb.earthTotem, waterTotem = cdb.waterTotem, airTotem = cdb.airTotem }
    HUD:Print("Saved Totem Set #" .. idx .. ".")
end
function S:LoadTotemSet(idx)
    local cdb, db = GetCharDB(), GetDB()
    local set = db.totemSets[idx]
    if not set or not next(set) then HUD:Print("Totem Set #" .. idx .. " is empty."); return end
    for _, k in ipairs({ "fireTotem", "earthTotem", "waterTotem", "airTotem" }) do
        if set[k] then cdb[k] = set[k] end
    end
    self:BindTotemButtons()
    HUD:Print("Loaded Totem Set #" .. idx .. ".")
end

-- Sync helpers
local function SyncMana()
    local cur = UnitPower and UnitPower("player", 0) or 0
    local mx = UnitPowerMax and UnitPowerMax("player", 0) or 100
    state.rawMana, state.rawMaxMana = cur, mx
    if C.IsSecret(cur) or C.IsSecret(mx) then state.manaSecret = true; return end
    state.manaSecret = false
    state.mana = C.SafeNumber(cur) or 0
    state.maxMana = math.max(1, C.SafeNumber(mx) or 100)
end

local function SyncTotems()
    local now = GetTime()
    for slot = 1, 4 do
        local info = C.GetTotemSlotInfo(slot)
        if not info.isSecret then
            if info.haveTotem and info.duration > 0 then
                local rem = (info.startTime + info.duration) - now
                state.totemState[slot] = rem > 0 and { active = true, name = info.name, startTime = info.startTime, duration = info.duration, remaining = rem, icon = info.icon } or { active = false, remaining = 0 }
                if rem > 0 then state.totemFallback[slot] = nil end
            else
                state.totemState[slot] = { active = false, remaining = 0 }
                state.totemFallback[slot] = nil
            end
        else
            local fb = state.totemFallback[slot]
            if fb and (fb.startTime + fb.duration) > now then
                state.totemState[slot] = { active = true, name = fb.name, startTime = fb.startTime, duration = fb.duration, remaining = (fb.startTime + fb.duration) - now, icon = fb.icon }
            else
                state.totemState[slot] = { active = false, remaining = 0 }
            end
        end
    end
end

local function SyncMaelstromFromCDM()
    if not (state.hasMW or state.mwStacks > 0) or not CM then return end
    local mw = CM:ReadTrackedBuff("Maelstrom Weapon", 408505)
    if not mw or not mw.tracked then return end
    if mw.active then
        if mw.stacks ~= nil then
            state.mwStacks = math.max(1, math.min(5, mw.stacks))
        elseif mw.rawStacks ~= nil and not C.IsSecret(mw.rawStacks) and mw.rawStacks == "" then
            state.mwStacks = 1
        elseif mw.rawStacks == nil then
            state.mwStacks = 1
        else
            -- Secret stack string in combat: guarantee at least 1 while active
            state.mwStacks = math.max(1, state.mwStacks or 0)
        end
        if mw.startTime and mw.duration and mw.duration > 0 then
            state.mwExpires = mw.startTime + mw.duration
        end
    else
        state.mwStacks = 0
        state.mwExpires = 0
    end
end

local function SyncBuffs()
    local buffs, sec = C.ScanUnitBuffs("player")
    -- Check Maelstrom Weapon BEFORE skipping on other secret buffs!
    local mw = buffs["Maelstrom Weapon"]
    if mw then
        state.mwStacks = math.max(1, math.min(5, mw.stacks or 1))
        state.mwExpires = mw.expirationTime or 0
    elseif not sec then
        state.mwStacks = 0
        state.mwExpires = 0
    else
        SyncMaelstromFromCDM()
    end

    if sec then return end
    state.playerBuffs = buffs
    local now = GetTime()
    state.activeShield = nil; state.shieldCharges = 0
    for _, d in ipairs(SHIELDS) do
        if buffs[d.name] then
            state.activeShield = d.name
            state.shieldCharges = (buffs[d.name].stacks and buffs[d.name].stacks > 0) and buffs[d.name].stacks or d.maxCharges
            break
        end
    end
    state.hasClearcasting = buffs["Clearcasting"] ~= nil
    state.hasWW = buffs["Water Walking"] ~= nil
    state.hasWB = (buffs["Water Breathing"] ~= nil) or (buffs["Unending Breath"] ~= nil)
    if state.racialByName then
        state.racialActive = false
        for rName, rDef in pairs(state.racialByName) do
            if buffs[rName] then
                state.racialActive = true; state.racialName = rName; state.racialDur = rDef.dur; state.racialColor = rDef.color
                state.racialEnd = (buffs[rName].expirationTime and buffs[rName].expirationTime > now) and buffs[rName].expirationTime or (now + rDef.dur)
                break
            end
        end
    end
end

local function SyncCombatCDM()
    SyncMaelstromFromCDM()
end

local function SyncReagents()
    state.ankhCount = C.GetItemCountByID(ITEM_ANKH)
    state.scalesCount = C.GetItemCountByID(ITEM_SCALES)
    state.oilCount = C.GetItemCountByID(ITEM_OIL)
end

local function CheckTremorWarning()
    local db = GetDB()
    if not db.showTremor then state.tremorWarn = false; return end
    if state.totemState[2] and state.totemState[2].active and state.totemState[2].name == "Tremor Totem" then
        state.tremorWarn = false; return
    end
    -- Feared/charmed/asleep check via C_LossOfControl
    if C_LossOfControl and C_LossOfControl.GetActiveLossOfControlData then
        local ok, data = pcall(C_LossOfControl.GetActiveLossOfControlData, 1)
        if ok and data and not C.IsSecret(data.locType) then
            local lt = data.locType
            if lt == "FEAR" or lt == "CHARM" or lt == "POSSESS" or lt == "SLEEP" then
                state.tremorWarn = true; return
            end
        end
    end
    -- Target watchlist check
    local tName = C.GetUnitNameSafe("target")
    if tName and UnitCanAttack("player", "target") and not UnitIsDeadOrGhost("target") then
        local low = tName:lower()
        if DEFAULT_TREMOR_MOBS[low] or (db.customTremorMobs and db.customTremorMobs[low]) then
            state.tremorWarn = true; return
        end
    end
    state.tremorWarn = false
end

local function OnSpellSucceeded(spellID)
    if not spellID then return end
    local now = GetTime()
    local wfKind = WF_PROCS[spellID]
    if wfKind then TriggerWFAlert(wfKind); return end

    local name = C.GetSpellName(spellID) or C.knownByID[spellID]
    if not name then return end

    if STORM_PULSE[name] then TriggerStormPulse(STORM_PULSE[name], 1.1) end
    if state.racialByName and state.racialByName[name] then
        local rd = state.racialByName[name]
        state.racialActive = true; state.racialName = name; state.racialDur = rd.dur; state.racialColor = rd.color; state.racialEnd = now + rd.dur
        TriggerStormPulse(rd.color, 0.9)
    end

    local tDef = TOTEM_BY_NAME[name]
    if tDef then
        TriggerStormPulse(tDef.color, 0.95)
        state.totemFallback[tDef.slot] = { name = name, startTime = now, duration = tDef.dur, icon = C.GetSpellTexture(spellID) or tDef.icon }
        SyncTotems()
        if HUD.RunReport then HUD.RunReport:RecordMetric("totemsDropped", 1) end
    elseif name == "Totemic Recall" then
        wipe(state.totemFallback); SyncTotems()
    elseif name == "Flame Shock" then
        local tg = C.GetUnitGUIDSafe("target")
        if tg then
            local prev = state.fsByGUID[tg]
            state.pendingFS = { guid = tg, time = now, prev = prev }
            state.fsByGUID[tg] = { endTime = now + 12, dur = 12 }
        end
        if HUD.RunReport then HUD.RunReport:RecordMetric("shocksUsed", 1) end
    elseif name == "Earth Shock" or name == "Frost Shock" then
        if HUD.RunReport then HUD.RunReport:RecordMetric("shocksUsed", 1) end
    elseif name == "Purge" then
        if HUD.RunReport then HUD.RunReport:RecordMetric("purgeUsed", 1) end
    elseif name == "Riptide" then
        if HUD.RunReport then HUD.RunReport:RecordMetric("riptideUsed", 1) end
    end
    HUD:WakeUpdate()
end

-- =========================================================================
-- UI Construction
-- =========================================================================
local function MakeIconTile(parent, name, size, color)
    local f = CreateFrame("Frame", name, parent, C.BACKDROP_TEMPLATE)
    f:SetSize(size, size)
    if f.SetBackdrop then
        f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        f:SetBackdropColor(0.04, 0.06, 0.10, 0.90)
        f:SetBackdropBorderColor(color[1], color[2], color[3], 0.90)
    end
    local glow = f:CreateTexture(nil, "BACKGROUND", nil, -1)
    glow:SetTexture(HUD.MEDIA_PATH .. "RingGlow"); glow:SetBlendMode("ADD"); glow:SetPoint("CENTER"); glow:SetSize(size * 1.8, size * 1.8); glow:SetAlpha(0)
    local ic = f:CreateTexture(nil, "ARTWORK"); ic:SetPoint("TOPLEFT", 2, -2); ic:SetPoint("BOTTOMRIGHT", -2, 2); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local cd = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate"); cd:SetPoint("TOPLEFT", 2, -2); cd:SetPoint("BOTTOMRIGHT", -2, 2); cd:SetHideCountdownNumbers(true)
    local bar = CreateFrame("StatusBar", nil, f); bar:SetHeight(5); bar:SetPoint("BOTTOMLEFT", 2, 2); bar:SetPoint("BOTTOMRIGHT", -2, 2); bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8"); bar:SetMinMaxValues(0, 1); bar:Hide()
    local num = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); num:SetPoint("CENTER"); num:SetShadowOffset(1, -1)
    local sub = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); sub:SetPoint("TOP", f, "BOTTOM", 0, -2); sub:SetShadowOffset(1, -1)
    local kb = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); kb:SetPoint("TOPRIGHT", -1, -1); kb:SetShadowOffset(1, -1)
    f.glow = glow; f.icon = ic; f.cooldown = cd; f.bar = bar; f.num = num; f.sub = sub; f.kb = kb
    if HUD.AttachIconTooltip then
        HUD:AttachIconTooltip(f, function(self) return self._tipInfo end)
    end
    return f
end

function S:Init(anchor)
    self.anchor = anchor
    self.root = CreateFrame("Frame", "JimJimHUDShamanFrame", anchor)
    self.root:SetAllPoints(anchor)

    -- 0. Edge-Aligned Storm Collar & Element-Tinted Chain-Lightning Surges (KEPT!)
    local boltL = self.root:CreateTexture(nil, "BACKGROUND", nil, -6)
    boltL:SetTexture(HUD.MEDIA_PATH .. "Shaman\\ShamanLightningLeft"); boltL:SetBlendMode("ADD"); boltL:SetAlpha(0)
    self.boltLeft = boltL
    local boltR = self.root:CreateTexture(nil, "BACKGROUND", nil, -6)
    boltR:SetTexture(HUD.MEDIA_PATH .. "Shaman\\ShamanLightningRight"); boltR:SetBlendMode("ADD"); boltR:SetAlpha(0)
    self.boltRight = boltR
    local stormL = self.root:CreateTexture(nil, "BACKGROUND", nil, -4)
    stormL:SetTexture(HUD.MEDIA_PATH .. "Shaman\\ShamanStormLeft"); stormL:SetAlpha(0.88)
    self.stormLeft = stormL
    local stormR = self.root:CreateTexture(nil, "BACKGROUND", nil, -4)
    stormR:SetTexture(HUD.MEDIA_PATH .. "Shaman\\ShamanStormRight"); stormR:SetAlpha(0.88)
    self.stormRight = stormR

    -- 1. Left Secret-Safe Mana Arc
    self.manaArc = AE:CreateCurvedArc(self.root, {
        name = "JJHShmV2ManaArc", side = "LEFT", radius = 152, thickness = 12,
        topDeg = 138, botDeg = 222, segments = 56, fillDirection = "BOTTOM_TO_TOP",
        fillColor = THEME.sapphire, fillColorEnd = THEME.cyan, trackColor = THEME.trackDark, trimColor = THEME.trimStorm, showSpark = true,
    })
    self.manaArc:EnableNativeStatusBar()

    -- Racial pill beside Mana arc
    local rFS = self.root:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    rFS:SetPoint("CENTER", UIParent, "CENTER", -118, -62)
    rFS:SetShadowOffset(1, -1)
    self.racialText = rFS

    -- 2. Clickable 4-Element Totem Bar + Utility (Call / Recall / Projection) + Range dot!
    local totRoot = CreateFrame("Frame", "JJHShmTotemRoot", self.root)
    totRoot:SetSize(200, 46)
    totRoot:SetPoint("CENTER", UIParent, "CENTER", 0, -144)
    self.totemRoot = totRoot
    self.flyout = SB:CreatePickerFlyout("JJHShmV2Flyout")

    self.utilBtn = SB:CreateMedallion(totRoot, "JJHShmUtilBtn", 34, THEME.cyan, SHM_RING)
    self.utilBtn:SetPoint("LEFT", 0, 0)
    self.totemBtns = {}
    for slot = 1, 4 do
        local elem = TOTEM_ELEMENTS[slot]
        local b = SB:CreateMedallion(totRoot, "JJHShmTotemBtn" .. slot, 34, elem.color, SHM_RING)
        b:SetPoint("LEFT", slot * 38, 0)
        local rDot = b:CreateTexture(nil, "OVERLAY")
        rDot:SetSize(30, 4); rDot:SetPoint("TOP", b, "TOP", 0, 5); rDot:SetColorTexture(1, 0.22, 0.20, 1); rDot:Hide()
        b.rangeDot = rDot
        self.totemBtns[slot] = b
    end

    -- 3. Target Elements Group (Flame Shock + Purge)
    local tgtRoot = CreateFrame("Frame", "JJHShmTargetRoot", self.root)
    tgtRoot:SetSize(92, 48)
    tgtRoot:SetPoint("CENTER", UIParent, "CENTER", 142, 42)
    self.targetRoot = tgtRoot
    self.fsTile = MakeIconTile(tgtRoot, "JJHShmFSTile", 40, THEME.fire)
    self.fsTile:SetPoint("LEFT", 0, 0); self.fsTile.icon:SetTexture("Interface\\Icons\\Spell_Fire_FlameShock")
    self.purgeTile = MakeIconTile(tgtRoot, "JJHShmPurgeTile", 40, THEME.gold)
    self.purgeTile:SetPoint("LEFT", 48, 0); self.purgeTile.icon:SetTexture("Interface\\Icons\\Spell_Nature_Purge")

    -- 4. Main Tracking Group (Shields, Weapon Imbue, Shocks, Spec Abilities)
    local mainRoot = CreateFrame("Frame", "JJHShmMainRoot", self.root)
    mainRoot:SetSize(206, 92)
    mainRoot:SetPoint("CENTER", UIParent, "CENTER", 0, 134)
    self.mainRoot = mainRoot
    self.shieldTile = MakeIconTile(mainRoot, "JJHShmShieldTile", 38, THEME.cyan)
    self.shieldTile:SetPoint("TOPLEFT", 0, 0)
    self.imbueTile = MakeIconTile(mainRoot, "JJHShmImbueTile", 38, THEME.air)
    self.imbueTile:SetPoint("TOPLEFT", 44, 0)
    self.shockTiles = {}
    for i, spName in ipairs(SHOCK_SPELLS) do
        local t = MakeIconTile(mainRoot, nil, 32, THEME.cyan)
        t:SetPoint("TOPLEFT", 92 + (i - 1) * 36, -3)
        self.shockTiles[i] = { frame = t, name = spName }
    end
    self.abilityTiles = {}
    for i = 1, 6 do
        local t = MakeIconTile(mainRoot, nil, 32, THEME.sapphire)
        t:SetPoint("TOPLEFT", (i - 1) * 36, -50)
        t:Hide()
        self.abilityTiles[i] = t
    end

    -- 4b. Dedicated Top-of-HUD 5-Point Maelstrom Weapon Tracker (native AuraContainer, click-through, persists OOC!)
    local mwBar = CreateFrame("Frame", "JJHShmMWBar", UIParent)
    mwBar:SetSize(224, 40)
    mwBar:SetPoint("CENTER", UIParent, "CENTER", 0, 196)
    pcall(mwBar.EnableMouse, mwBar, false)
    local mwBaseLvl = mwBar:GetFrameLevel()

    -- Layer 1: Empty recessed 5-pip slot backgrounds (respects alphaOOC/hideOOC when 0 stacks)
    local emptyShell = CreateFrame("Frame", nil, mwBar)
    emptyShell:SetAllPoints(mwBar)
    emptyShell:SetFrameLevel(mwBaseLvl + 1)
    pcall(emptyShell.EnableMouse, emptyShell, false)
    for i = 1, 5 do
        local slotBg = CreateFrame("Frame", nil, emptyShell, C.BACKDROP_TEMPLATE)
        slotBg:SetSize(38, 14)
        slotBg:SetPoint("TOPLEFT", 5 + (i - 1) * 44, -16)
        if slotBg.SetBackdrop then
            slotBg:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
            slotBg:SetBackdropColor(0.04, 0.07, 0.12, 0.88)
            slotBg:SetBackdropBorderColor(0.18, 0.34, 0.46, 0.72)
        end
    end
    mwBar.emptyShell = emptyShell

    -- Layer 1b: Safe wrapper holding separate native AuraContainers (mutated strictly when AurasReadable()!)
    local nativeHost = CreateFrame("Frame", nil, mwBar)
    nativeHost:SetAllPoints(mwBar)
    nativeHost:SetFrameLevel(mwBaseLvl + 1)
    pcall(nativeHost.EnableMouse, nativeHost, false)
    mwBar.nativeHost = nativeHost

    -- Layer 7: Vertical separator masks + hollow crisp borders carving the continuous StatusBar into 5 distinct pips
    local dividerLayer = CreateFrame("Frame", nil, mwBar)
    dividerLayer:SetAllPoints(mwBar)
    dividerLayer:SetFrameLevel(mwBaseLvl + 7)
    pcall(dividerLayer.EnableMouse, dividerLayer, false)
    local endCapL = dividerLayer:CreateTexture(nil, "OVERLAY")
    endCapL:SetSize(4, 16); endCapL:SetPoint("TOPLEFT", 1, -15); endCapL:SetColorTexture(0.02, 0.04, 0.07, 0.96)
    local endCapR = dividerLayer:CreateTexture(nil, "OVERLAY")
    endCapR:SetSize(4, 16); endCapR:SetPoint("TOPLEFT", 219, -15); endCapR:SetColorTexture(0.02, 0.04, 0.07, 0.96)
    for i = 1, 4 do
        local sep = dividerLayer:CreateTexture(nil, "OVERLAY")
        sep:SetSize(6, 16)
        sep:SetPoint("TOPLEFT", 43 + (i - 1) * 44, -15)
        sep:SetColorTexture(0.02, 0.04, 0.07, 0.96)
    end
    for i = 1, 5 do
        local brd = CreateFrame("Frame", nil, dividerLayer, C.BACKDROP_TEMPLATE)
        brd:SetSize(38, 14)
        brd:SetPoint("TOPLEFT", 5 + (i - 1) * 44, -16)
        if brd.SetBackdrop then
            brd:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
            brd:SetBackdropBorderColor(0.26, 0.56, 0.74, 0.85)
        end
    end
    mwBar.dividerLayer = dividerLayer

    -- Layer 9: Preview / Test / Edit Mode / Non-Forever Fallback layer
    local previewLayer = CreateFrame("Frame", nil, mwBar)
    previewLayer:SetAllPoints(mwBar)
    previewLayer:SetFrameLevel(mwBaseLvl + 9)
    pcall(previewLayer.EnableMouse, previewLayer, false)
    mwBar.label = previewLayer:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    mwBar.label:SetPoint("TOP", previewLayer, "TOP", 0, 0)
    mwBar.label:SetShadowOffset(1, -1); mwBar.label:SetShadowColor(0, 0, 0, 1)
    mwBar.label:SetText("MAELSTROM")
    mwBar.pips = {}
    for i = 1, 5 do
        local pip = CreateFrame("Frame", nil, previewLayer, C.BACKDROP_TEMPLATE)
        pip:SetSize(38, 14)
        pip:SetPoint("TOPLEFT", 5 + (i - 1) * 44, -16)
        if pip.SetBackdrop then
            pip:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
            pip:SetBackdropColor(0.04, 0.07, 0.12, 0.90)
            pip:SetBackdropBorderColor(0.18, 0.42, 0.56, 0.85)
        end
        pip.glow = pip:CreateTexture(nil, "BACKGROUND", nil, -1)
        pip.glow:SetTexture(HUD.MEDIA_PATH .. "SleekSpark")
        pip.glow:SetBlendMode("ADD")
        pip.glow:SetSize(68, 36)
        pip.glow:SetPoint("CENTER")
        pip.glow:SetAlpha(0)
        pip.fill = pip:CreateTexture(nil, "ARTWORK")
        pip.fill:SetTexture("Interface\\Buttons\\WHITE8X8")
        pip.fill:SetPoint("TOPLEFT", 2, -2)
        pip.fill:SetPoint("BOTTOMRIGHT", -2, 2)
        pip.fill:Hide()
        mwBar.pips[i] = pip
    end
    previewLayer:Hide()
    mwBar.previewLayer = previewLayer
    mwBar:Hide()
    self.mwBar = mwBar

    -- 5. Windfury Proc Alert Banner
    local wfF = CreateFrame("Frame", "JJHShmWFAlert", self.root)
    wfF:SetSize(240, 48)
    wfF:SetPoint("CENTER", UIParent, "CENTER", 0, 244)
    wfF:Hide()
    local wfIc = wfF:CreateTexture(nil, "ARTWORK"); wfIc:SetSize(32, 32); wfIc:SetPoint("LEFT", 28, 0); wfIc:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local wfTxt = wfF:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge"); wfTxt:SetPoint("LEFT", wfIc, "RIGHT", 8, 0); wfTxt:SetShadowOffset(2, -2)
    wfF.icon = wfIc; wfF.text = wfTxt
    self.wfFrame = wfF

    -- 6. Tremor Warning
    local trF = MakeIconTile(self.root, "JJHShmTremorWarn", 42, THEME.earth)
    trF:SetPoint("CENTER", UIParent, "CENTER", -148, 42)
    trF.icon:SetTexture("Interface\\Icons\\Spell_Nature_TremorTotem")
    trF.sub:SetText("Tremor!"); trF:Hide()
    self.tremorFrame = trF

    -- 7. Utility & Reagents (Reincarnation/Ankh, Water Walking/Fish Oil, Water Breathing/Scales)
    local utilRoot = CreateFrame("Frame", "JJHShmReagentRoot", self.root)
    utilRoot:SetSize(120, 38)
    utilRoot:SetPoint("CENTER", UIParent, "CENTER", 148, -42)
    self.reagentRoot = utilRoot
    self.ankhTile = MakeIconTile(utilRoot, nil, 30, THEME.gold); self.ankhTile:SetPoint("LEFT", 0, 0); self.ankhTile.icon:SetTexture("Interface\\Icons\\INV_Jewelry_Talisman_06")
    self.wwTile = MakeIconTile(utilRoot, nil, 30, THEME.water); self.wwTile:SetPoint("LEFT", 36, 0); self.wwTile.icon:SetTexture("Interface\\Icons\\Spell_Frost_WindWalkOn")
    self.wbTile = MakeIconTile(utilRoot, nil, 30, THEME.healTeal); self.wbTile:SetPoint("LEFT", 72, 0); self.wbTile.icon:SetTexture("Interface\\Icons\\Spell_Shadow_DemonBreath")

    -- Register Edit Mode Elements
    EM:RegisterElement("shmTotems", { frame = totRoot, label = "Totem Bar", settingsTab = "shm_totems", getDefaultPos = function() return 0, -144 end, onEditToggle = function(a) state.editShown = a; HUD:WakeUpdate() end })
    EM:RegisterElement("shmMain", { frame = mainRoot, label = "Shields/Imbue/Shocks", settingsTab = "shm_core", getDefaultPos = function() return 0, 134 end })
    EM:RegisterElement("shmMW", { frame = mwBar, label = "Maelstrom Weapon (5)", settingsTab = "shm_core", ignoreGlobalAlpha = true, getDefaultPos = function() return 0, 196 end })
    EM:RegisterElement("shmTarget", { frame = tgtRoot, label = "Target (FS & Purge)", settingsTab = "shm_target", getDefaultPos = function() return 142, 42 end })
    EM:RegisterElement("shmWF", { frame = wfF, label = "Windfury Alert", settingsTab = "shm_wf", getDefaultPos = function() return 0, 244 end, onEditToggle = function(a) if a then wfF.text:SetText("Windfury!"); wfF:Show() elseif not state.prevWF then wfF:Hide() end end })
    EM:RegisterElement("shmTremor", { frame = trF, label = "Tremor Warning", settingsTab = "shm_wf", getDefaultPos = function() return -148, 42 end })
    EM:RegisterElement("shmUtil", { frame = utilRoot, label = "Utility & Reagents", settingsTab = "shm_util", getDefaultPos = function() return 148, -42 end })

    -- Events (zero forbidden events!)
    local ev = CreateFrame("Frame")
    ev:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_POWER_FREQUENT", "player")
    ev:RegisterUnitEvent("UNIT_MAXPOWER", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    ev:RegisterUnitEvent("UNIT_AURA", "player")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_COMBAT", "target")
    ev:RegisterEvent("PLAYER_TOTEM_UPDATE")
    ev:RegisterEvent("PLAYER_TARGET_CHANGED")
    ev:RegisterEvent("BAG_UPDATE_DELAYED")
    ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
        if event == "UNIT_POWER_UPDATE" or event == "UNIT_POWER_FREQUENT" or event == "UNIT_MAXPOWER" then
            if arg1 == "player" then SyncMana(); HUD:WakeUpdate() end
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" and arg1 == "player" and arg3 then
            OnSpellSucceeded(arg3)
        elseif event == "UNIT_COMBAT" and arg1 == "target" and state.pendingFS and not C.IsSecret(arg2) then
            local p = state.pendingFS
            if (GetTime() - p.time) < 0.45 and (arg2 == "DODGE" or arg2 == "PARRY" or arg2 == "MISS" or arg2 == "RESIST" or arg2 == "IMMUNE") then
                state.fsByGUID[p.guid] = p.prev
                state.pendingFS = nil
            end
        elseif event == "UNIT_AURA" and arg1 == "player" then
            SyncBuffs()
            HUD:WakeUpdate()
        elseif event == "PLAYER_TOTEM_UPDATE" then
            SyncTotems()
        elseif event == "PLAYER_TARGET_CHANGED" then
            CheckTremorWarning(); HUD:WakeUpdate()
        elseif event == "BAG_UPDATE_DELAYED" then
            SyncReagents()
        elseif event == "PLAYER_EQUIPMENT_CHANGED" then
            RefreshEquipment()
        end
    end)
    self.eventFrame = ev

    state.spec = SD.GetEffectiveSpec()
    state.racialDef, state.racialByName = C.GetPlayerRacialInfo()
    RefreshKnownSpells(); SyncMana(); SyncTotems(); SyncBuffs(); SyncReagents()
    self:SetupNativeMaelstrom()
    self:BindTotemButtons()
    self:ApplyLayout()
end

local function BuildMWCountFormatter()
    if not (C_StringUtil and C_StringUtil.CreateNumericRuleFormatter) then return nil end
    local ok, fmt = pcall(function()
        local f = C_StringUtil.CreateNumericRuleFormatter()
        f:SetBreakpoints({
            { threshold = 0, format = "" },
            { threshold = 1, format = "|cff66f0ffMAELSTROM  %d / 5|r" },
            { threshold = 5, format = "|cffffe04dMAELSTROM READY! (%d)|r" },
        })
        -- Validate across 0..5 before handing to Blizzard's secure aura update
        for n = 0, 5 do
            local txt = f:FormatNumber(n)
            if type(txt) ~= "string" or C.IsSecret(txt) then
                error("invalid MW formatter output")
            end
        end
        return f
    end)
    return ok and fmt or nil
end

function S:SyncMWBoltGeometry()
    if not self.mwBoltHost or not self.root then return end
    if not AurasReadable() then
        state.mwLayoutPending = true
        return
    end
    pcall(function()
        local db = GetDB()
        local artOn = (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false)
        if not artOn then
            self.mwBoltHost:SetAlpha(0)
            return
        end
        local R = JimJimHUDDB.arcRadius or 155
        local sc = R / 155.0
        local off = 105 * sc
        local dAlpha = (JimJimHUDDB and JimJimHUDDB.designAlpha) or 0.90
        self.mwBoltHost:SetAlpha(dAlpha)
        if self.mwBoltLeft then
            self.mwBoltLeft:SetSize(256 * sc, 512 * sc)
            self.mwBoltLeft:ClearAllPoints()
            self.mwBoltLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
        end
        if self.mwBoltRight then
            self.mwBoltRight:SetSize(256 * sc, 512 * sc)
            self.mwBoltRight:ClearAllPoints()
            self.mwBoltRight:SetPoint("LEFT", self.root, "CENTER", off, 0)
        end
    end)
end

function S:SetupNativeMaelstrom()
    if state.mwNativeOK or not self.mwBar or not self.mwBar.nativeHost then return end
    if not (state.hasMW or state.mwStacks > 0) then return end
    if not AurasReadable() then
        state.mwNativePending = true
        return
    end
    local mwBar = self.mwBar
    local host = mwBar.nativeHost
    local baseLvl = mwBar:GetFrameLevel()
    local ok, c1, c2 = pcall(function()
        -- Container 1: Real-time 5-pip application bar, 30s drain bar & stack label
        local stacksAC = CreateFrame("AuraContainer", "JJHShmMWStacksAC", host, "CustomAuraContainerTemplate")
        stacksAC:SetSize(224, 40)
        stacksAC:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
        stacksAC:SetUnit("player")
        pcall(stacksAC.EnableMouse, stacksAC, false)

        stacksAC:AddAuraSlot("mw-stacks", "HELPFUL", {
            candidateFilters = { includeSpellIDs = MW_BUFF_IDS },
            initializeFrame = function(button)
                pcall(function()
                    button:SetSize(224, 40)
                    button:SetPoint("TOPLEFT", stacksAC, "TOPLEFT", 0, 0)
                    pcall(button.EnableMouse, button, false)

                    local bar = CreateFrame("StatusBar", nil, button)
                    bar:SetSize(220, 12)
                    bar:SetPoint("TOPLEFT", button, "TOPLEFT", 2, -17)
                    bar:SetFrameLevel(baseLvl + 2)
                    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
                    bar:SetStatusBarColor(0.18, 0.88, 0.96, 1.0)
                    pcall(button.SetApplicationBar, button, bar, {
                        minApplications = 0,
                        maxApplications = 5,
                        interpolation = TIMER_IMMEDIATE,
                    })

                    local dBar = CreateFrame("StatusBar", nil, button)
                    dBar:SetSize(214, 3)
                    dBar:SetPoint("TOPLEFT", button, "TOPLEFT", 5, -33)
                    dBar:SetFrameLevel(baseLvl + 3)
                    dBar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
                    dBar:SetStatusBarColor(0.32, 0.94, 1.00, 0.92)
                    local dbg = dBar:CreateTexture(nil, "BACKGROUND")
                    dbg:SetAllPoints(); dbg:SetColorTexture(0.03, 0.06, 0.10, 0.78)
                    pcall(button.SetDurationBar, button, dBar, {
                        interpolation = TIMER_IMMEDIATE,
                        direction = TIMER_REMAINING,
                    })

                    local lblHost = CreateFrame("Frame", nil, button)
                    lblHost:SetAllPoints(button)
                    lblHost:SetFrameLevel(baseLvl + 8)
                    local fs = lblHost:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                    fs:SetPoint("TOP", lblHost, "TOP", 0, 0)
                    fs:SetShadowOffset(1, -1); fs:SetShadowColor(0, 0, 0, 1)
                    local fmt = BuildMWCountFormatter()
                    pcall(button.SetApplicationCount, button, fs, fmt and { formatter = fmt } or nil)
                end)
            end,
        })

        -- Container 2 (separate AuraContainer!): 5-stack gate driving gold overlay, sparks & lightning in pure C++
        local fiveAC = CreateFrame("AuraContainer", "JJHShmMWFiveAC", host, "CustomAuraContainerTemplate")
        fiveAC:SetSize(224, 40)
        fiveAC:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
        fiveAC:SetUnit("player")
        pcall(fiveAC.EnableMouse, fiveAC, false)

        fiveAC:AddAuraSlot("mw-five", "HELPFUL", {
            candidateFilters = { includeSpellIDs = MW_BUFF_IDS },
            initializeFrame = function(button)
                pcall(function()
                    button:SetSize(224, 40)
                    button:SetPoint("TOPLEFT", fiveAC, "TOPLEFT", 0, 0)
                    pcall(button.EnableMouse, button, false)

                    local gateBar = CreateFrame("StatusBar", nil, button)
                    gateBar:SetAllPoints(button)
                    gateBar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
                    gateBar:SetStatusBarColor(0, 0, 0, 0)
                    gateBar:Hide()

                    local okGate = pcall(button.SetApplicationBar, button, gateBar, {
                        minApplications = 5,
                        maxApplications = 5,
                        interpolation = TIMER_IMMEDIATE,
                    })
                    if not okGate then return end

                    -- Gold 5-pip fill overlay
                    local goldHost = CreateFrame("Frame", nil, gateBar)
                    goldHost:SetSize(224, 40)
                    goldHost:SetPoint("TOPLEFT", fiveAC, "TOPLEFT", 0, 0)
                    goldHost:SetFrameLevel(baseLvl + 4)
                    local goldTex = goldHost:CreateTexture(nil, "ARTWORK")
                    goldTex:SetSize(220, 12)
                    goldTex:SetPoint("TOPLEFT", goldHost, "TOPLEFT", 2, -17)
                    goldTex:SetColorTexture(1.00, 0.86, 0.28, 1.0)

                    -- 5 pulsing additive sparks
                    local sparkHost = CreateFrame("Frame", nil, gateBar)
                    sparkHost:SetSize(224, 40)
                    sparkHost:SetPoint("TOPLEFT", fiveAC, "TOPLEFT", 0, 0)
                    sparkHost:SetFrameLevel(baseLvl + 5)
                    for i = 1, 5 do
                        local sp = sparkHost:CreateTexture(nil, "OVERLAY")
                        sp:SetTexture(HUD.MEDIA_PATH .. "SleekSpark")
                        sp:SetBlendMode("ADD")
                        sp:SetSize(68, 36)
                        sp:SetPoint("CENTER", sparkHost, "TOPLEFT", 24 + (i - 1) * 44, -23)
                        sp:SetVertexColor(THEME.arcWhite[1], THEME.arcWhite[2], THEME.arcWhite[3])
                        local ag = sp:CreateAnimationGroup()
                        ag:SetLooping("BOUNCE")
                        local anim = ag:CreateAnimation("Alpha")
                        anim:SetFromAlpha(0.30); anim:SetToAlpha(0.95); anim:SetDuration(0.32); anim:SetSmoothing("IN_OUT")
                        ag:Play()
                    end

                    -- Native 5-stack crackling Storm Collar lightning (sized & anchored immediately so zero combat mutations!)
                    local db = GetDB()
                    local artOn = (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false)
                    local R = JimJimHUDDB.arcRadius or 155
                    local sc = R / 155.0
                    local off = 105 * sc
                    local dAlpha = (JimJimHUDDB and JimJimHUDDB.designAlpha) or 0.90

                    local boltHost = CreateFrame("Frame", nil, gateBar)
                    boltHost:SetAllPoints(S.root)
                    boltHost:SetFrameStrata(S.root:GetFrameStrata())
                    boltHost:SetFrameLevel(math.max(1, S.root:GetFrameLevel()))
                    boltHost:SetAlpha(artOn and dAlpha or 0)

                    local bL = boltHost:CreateTexture(nil, "BACKGROUND", nil, -5)
                    bL:SetTexture(HUD.MEDIA_PATH .. "Shaman\\ShamanLightningLeft")
                    bL:SetBlendMode("ADD")
                    bL:SetSize(256 * sc, 512 * sc)
                    bL:SetPoint("RIGHT", S.root, "CENTER", -off, 0)
                    bL:SetVertexColor(THEME.arcWhite[1], THEME.arcWhite[2], THEME.arcWhite[3])

                    local bR = boltHost:CreateTexture(nil, "BACKGROUND", nil, -5)
                    bR:SetTexture(HUD.MEDIA_PATH .. "Shaman\\ShamanLightningRight")
                    bR:SetBlendMode("ADD")
                    bR:SetSize(256 * sc, 512 * sc)
                    bR:SetPoint("LEFT", S.root, "CENTER", off, 0)
                    bR:SetVertexColor(THEME.arcWhite[1], THEME.arcWhite[2], THEME.arcWhite[3])

                    for _, bt in ipairs({ bL, bR }) do
                        local ag = bt:CreateAnimationGroup()
                        ag:SetLooping("BOUNCE")
                        local anim = ag:CreateAnimation("Alpha")
                        anim:SetFromAlpha(0.36); anim:SetToAlpha(0.92); anim:SetDuration(0.26); anim:SetSmoothing("IN_OUT")
                        ag:Play()
                    end
                    S.mwBoltHost = boltHost
                    S.mwBoltLeft = bL
                    S.mwBoltRight = bR
                end)
            end,
        })
        return stacksAC, fiveAC
    end)

    if ok and c1 and c2 then
        self.mwStacksAC = c1
        self.mwFiveAC = c2
        state.mwNativeOK = true
        state.mwNativePending = false
        if JimJimHUDDB and JimJimHUDDB.enabled and (GetDB().showMaelstrom ~= false) then
            mwBar:SetAlpha(1)
            mwBar:Show()
            host:Show()
        end
    else
        state.mwNativeOK = false
        state.mwNativePending = false
    end
end

function S:BindTotemButtons()
    local cdb = GetCharDB()
    local uEntry = FindEntry(state.knownUtils, cdb.preferredUtility) or state.knownUtils[1]
    if uEntry then
        self.utilBtn:SetIcon(uEntry.icon)
        self.utilBtn:SetSpellAction(uEntry.name, uEntry.spellID, function(anchorBtn)
            self.flyout:Open(anchorBtn, "Totem Utility", state.knownUtils, cdb.preferredUtility, function(it)
                cdb.preferredUtility = it.name; self:BindTotemButtons()
            end)
        end)
        self.utilBtn.tooltipTitle = uEntry.name
        self.utilBtn.tooltipHint = "Left-click: Cast  |  Right-click: Switch"
    end
    for slot = 1, 4 do
        local elem = TOTEM_ELEMENTS[slot]
        local list = state.knownTotems[slot]
        local chosen = FindEntry(list, cdb[elem.key]) or list[1]
        local btn = self.totemBtns[slot]
        if chosen then
            btn:SetIcon(chosen.icon)
            btn:SetSpellAction(chosen.name, chosen.spellID, function(anchorBtn)
                self.flyout:Open(anchorBtn, elem.label .. " Totem", list, cdb[elem.key], function(it)
                    cdb[elem.key] = it.name; self:BindTotemButtons()
                end)
            end)
            btn.tooltipTitle = chosen.name
            btn.tooltipHint = "Left-click: Drop  |  Right-click: Pick"
        end
    end
end

function S:ApplyLayout()
    if not self.root then return end
    local db = GetDB()
    local R = JimJimHUDDB.arcRadius or 155
    local sc = R / 155.0
    local off = 105 * sc
    local artOn = (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false)
    if artOn then
        self.stormLeft:SetSize(256 * sc, 512 * sc); self.stormLeft:ClearAllPoints(); self.stormLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0); self.stormLeft:Show()
        self.stormRight:SetSize(256 * sc, 512 * sc); self.stormRight:ClearAllPoints(); self.stormRight:SetPoint("LEFT", self.root, "CENTER", off, 0); self.stormRight:Show()
        self.boltLeft:SetSize(256 * sc, 512 * sc); self.boltLeft:ClearAllPoints(); self.boltLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0); self.boltLeft:Show()
        self.boltRight:SetSize(256 * sc, 512 * sc); self.boltRight:ClearAllPoints(); self.boltRight:SetPoint("LEFT", self.root, "CENTER", off, 0); self.boltRight:Show()
    else
        self.stormLeft:Hide(); self.stormRight:Hide(); self.boltLeft:Hide(); self.boltRight:Hide()
    end
    self.manaArc:SetShown(db.showManaArc ~= false)
    self.manaArc:SetGeometry(R, 12)
    self.totemRoot:SetShown(db.showTotemBar ~= false)
    self.reagentRoot:SetShown(db.showUtility ~= false)
    if self.mwBar then
        if AurasReadable() then
            self.mwBar:SetScale(JimJimHUDDB.scale or 1.0)
        else
            state.mwLayoutPending = true
        end
    end
    self:SyncMWBoltGeometry()
end

function S:IsIdle()
    if HUD.testMode or state.editShown or state.prevWF or state.prevPurge or state.prevTremor or state.mwPreview or state.mwStacks > 0 then return false end
    local now = GetTime()
    if state.pulseStart > 0 and (now - state.pulseStart) < state.pulseDur then return false end
    if now < state.wfUntil or state.tremorWarn or state.purgeReady then return false end
    for slot = 1, 4 do if state.totemState[slot] and state.totemState[slot].active then return false end end
    return true
end

function S:OnUpdate(elapsed)
    if not self.root then return end
    local db = GetDB()
    local now = GetTime()
    SyncMana()

    state.lastTotemPoll = state.lastTotemPoll + elapsed
    if state.lastTotemPoll >= 0.25 then state.lastTotemPoll = 0; SyncTotems(); CheckTremorWarning() end
    state.lastSlowPoll = state.lastSlowPoll + elapsed
    if state.lastSlowPoll >= 0.45 then
        state.lastSlowPoll = 0
        state.weaponEnchant = C.GetWeaponEnchantState()
        if db.showPurge then
            local maxD = db.purgeSkipLong and ((db.purgeMaxMins or 2) * 60) or nil
            state.purgeReady, state.purgeIcon = C.HasPurgeableMagicBuff("target", maxD)
        end
    end
    if (not state.mwNativeOK or AurasReadable()) and (HUD.inCombat or state.hasMW or state.mwStacks > 0) then
        state.lastCMScan = state.lastCMScan + elapsed
        if state.lastCMScan >= 0.15 then
            state.lastCMScan = 0
            if HUD.inCombat then
                SyncCombatCDM()
            else
                SyncBuffs()
            end
        end
    end

    -- 1. Mana Arc + Racial readout
    if db.showManaArc ~= false then
        if state.manaSecret then
            self.manaArc:SetNativeSecretValue(state.rawMana, state.rawMaxMana, THEME.cyan[1], THEME.cyan[2], THEME.cyan[3])
            pcall(self.manaArc.valueText.SetFormattedText, self.manaArc.valueText, "%d", state.rawMana)
        else
            local pct = math.min(1, math.max(0, state.mana / state.maxMana))
            self.manaArc:SetNativeMode(false)
            self.manaArc:SetValue(pct)
            self.manaArc:SetColor(pct * 100 <= (db.lowManaPct or 25) and THEME.lowMana[1] or THEME.sapphire[1], THEME.sapphire[2], pct * 100 <= (db.lowManaPct or 25) and THEME.warnRed[2] or THEME.cyan[2], THEME.cyan[3])
            self.manaArc.valueText:SetText((pct < 0.99 or HUD.inCombat) and string.format("%d%%", math.floor(pct * 100 + 0.5)) or "")
        end
        self.manaArc:UpdateAnimation(elapsed)
    end
    if db.showRacialArc and state.racialActive and state.racialEnd > now then
        self.racialText:SetText(string.format("%s %ds", state.racialName or "", math.ceil(state.racialEnd - now)))
        self.racialText:SetTextColor(state.racialColor[1], state.racialColor[2], state.racialColor[3])
    else
        self.racialText:SetText("")
    end

    -- 2. Totem Bar + Out-of-Range mark
    if db.showTotemBar ~= false then
        for slot = 1, 4 do
            local btn = self.totemBtns[slot]
            local ts = state.totemState[slot]
            if ts and ts.active and ts.remaining > 0 then
                local rem = math.max(0, (ts.startTime + ts.duration) - now)
                btn:SetDesaturated(false, 1.0)
                btn.labelText:SetText(FmtShort(rem))
                btn:SetPulse(rem <= 10 and ts.duration >= 12, TOTEM_ELEMENTS[slot].color[1], TOTEM_ELEMENTS[slot].color[2], TOTEM_ELEMENTS[slot].color[3])
                local tMeta = ts.name and TOTEM_BY_NAME[ts.name]
                local outOfRange = db.showTotemRange and tMeta and tMeta.buff and (not InCombatLockdown()) and (not state.playerBuffs[tMeta.buff])
                btn.rangeDot:SetShown(outOfRange == true)
            else
                btn:SetDesaturated(true, 0.50); btn.labelText:SetText(""); btn:SetPulse(false); btn.rangeDot:Hide()
            end
            btn:UpdateAnimation(elapsed)
        end
    end

    -- 3. Target Elements: Flame Shock & Purge
    local tGUID = C.GetUnitGUIDSafe("target")
    local fs = tGUID and state.fsByGUID[tGUID]
    if db.showFlameShock then
        local hostile = UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsDeadOrGhost("target")
        if fs and fs.endTime > now then
            local rem = fs.endTime - now
            self.fsTile.icon:SetDesaturated(false); self.fsTile.num:SetText(FmtShort(rem))
            self.fsTile.bar:Show(); self.fsTile.bar:SetValue(rem / fs.dur)
            local exp = rem <= (db.fsExpireSec or 4)
            self.fsTile.bar:SetStatusBarColor(exp and 1 or THEME.fire[1], exp and 0.2 or THEME.fire[2], exp and 0.8 or THEME.fire[3])
            self.fsTile.glow:SetAlpha(exp and 0.65 or 0)
            self.fsTile:Show()
            if HUD.inCombat and HUD.RunReport then HUD.RunReport:AddUptime("flameShockUp", elapsed) end
        elseif hostile or HUD.testMode or state.editShown then
            self.fsTile.icon:SetDesaturated(true); self.fsTile.num:SetText(""); self.fsTile.bar:Hide()
            self.fsTile.glow:SetVertexColor(THEME.fire[1], THEME.fire[2], THEME.fire[3]); self.fsTile.glow:SetAlpha(0.45 + 0.35 * math.sin(now * 5))
            self.fsTile:Show()
        else
            self.fsTile:Hide()
        end
    else
        self.fsTile:Hide()
    end

    if db.showPurge and (state.purgeReady or state.prevPurge or HUD.testMode or state.editShown) then
        self.purgeTile.icon:SetDesaturated(false)
        self.purgeTile.glow:SetVertexColor(THEME.gold[1], THEME.gold[2], THEME.gold[3])
        self.purgeTile.glow:SetAlpha(0.55 + 0.35 * math.sin(now * 6))
        self.purgeTile:Show()
    else
        self.purgeTile:Hide()
    end

    -- 4. Shields, Weapon Imbue & Maelstrom Weapon
    if db.showShield and ((#state.knownShields > 0) or state.activeShield or state.editShown or HUD.testMode) then
        local sh = FindEntry(SHIELDS, state.activeShield) or state.knownShields[1]
        if sh then self.shieldTile.icon:SetTexture(sh.icon) end
        if state.activeShield then
            self.shieldTile.icon:SetDesaturated(false)
            self.shieldTile.num:SetText(tostring(state.shieldCharges))
            self.shieldTile.bar:Show(); self.shieldTile.bar:SetValue(math.min(1, state.shieldCharges / 3))
            self.shieldTile.bar:SetStatusBarColor(THEME.cyan[1], THEME.cyan[2], THEME.cyan[3])
            local idle = (db.shieldIdleWhen == "2PLUS" and state.shieldCharges >= 2)
            self.shieldTile:SetAlpha(idle and 0.40 or 1.0)
            self.shieldTile.glow:SetAlpha(0)
            self.shieldTile._tipInfo = { spellName = state.activeShield, title = state.activeShield, desc = state.shieldCharges .. " charges remaining" }
        else
            self.shieldTile.icon:SetDesaturated(true); self.shieldTile.num:SetText(""); self.shieldTile.bar:Hide()
            self.shieldTile:SetAlpha(1.0)
            self.shieldTile.glow:SetVertexColor(THEME.warnRed[1], THEME.warnRed[2], THEME.warnRed[3])
            self.shieldTile.glow:SetAlpha(HUD.inCombat and (0.5 + 0.4 * math.sin(now * 6)) or 0.25)
            self.shieldTile._tipInfo = { spellName = sh and sh.name, title = sh and sh.name or "Shield", desc = "Missing shield buff!" }
        end
        self.shieldTile:Show()
    else
        self.shieldTile:Hide()
    end

    if db.showImbue then
        local mh, oh = state.weaponEnchant.mh, state.weaponEnchant.oh
        local imb = FindEntry(state.knownImbues, GetCharDB().preferredImbue) or state.knownImbues[1]
        if imb then self.imbueTile.icon:SetTexture(imb.icon) end
        local ohMiss = state.hasOH and not oh.has
        if mh.has and not ohMiss then
            self.imbueTile.icon:SetDesaturated(false)
            self.imbueTile.sub:SetText(FmtShort((mh.expirationMs or 0) / 1000))
            self.imbueTile.glow:SetAlpha(0)
        else
            self.imbueTile.icon:SetDesaturated(not mh.has)
            self.imbueTile.sub:SetText(ohMiss and "OH!" or "IMB")
            self.imbueTile.glow:SetVertexColor(THEME.fire[1], THEME.fire[2], THEME.fire[3])
            self.imbueTile.glow:SetAlpha(0.45)
        end
        self.imbueTile:Show()
    else
        self.imbueTile:Hide()
    end

    local mwDisplayStacks = 0
    local isMWPreview = HUD.testMode or state.mwPreview or state.editShown
    local mwEnabled = JimJimHUDDB and JimJimHUDDB.enabled and (db.showMaelstrom ~= false)
    if isMWPreview then
        state.mwPreviewTime = state.mwPreviewTime + elapsed
        local step = math.floor((state.mwPreviewTime / 0.55) % 7) + 1
        mwDisplayStacks = (state.editShown and not HUD.testMode and not state.mwPreview) and 5 or math.min(5, step)
        if mwDisplayStacks >= 5 and (state.prevMWStacks or 0) < 5 then
            TriggerStormPulse(THEME.arcWhite, 1.05)
        end
        state.prevMWStacks = mwDisplayStacks
    else
        state.mwPreviewTime = 0
        mwDisplayStacks = state.mwStacks or 0
        if (not state.mwNativeOK) and mwDisplayStacks >= 5 and (state.prevMWStacks or 0) < 5 then
            TriggerStormPulse(THEME.arcWhite, 1.05)
        end
        state.prevMWStacks = mwDisplayStacks
    end

    if mwEnabled and (state.hasMW or mwDisplayStacks > 0 or isMWPreview) then
        local hasEnemyTarget = (JimJimHUDDB.oocShowOnTarget ~= false)
            and UnitExists and UnitExists("target")
            and UnitCanAttack and C.SafeBool(UnitCanAttack("player", "target")) == true
        local activeView = HUD.inCombat or HUD.isCasting or hasEnemyTarget or isMWPreview

        if state.mwNativeOK and (not isMWPreview) then
            -- Live real-time mode: ZERO mutations to AuraContainers or their children during combat/secret auras!
            self.mwBar.previewLayer:Hide()
            if AurasReadable() then
                if not self.mwBar:IsShown() then self.mwBar:Show() end
                self.mwBar:SetAlpha(1)
                if not self.mwBar.nativeHost:IsShown() then self.mwBar.nativeHost:Show() end
            end
            if JimJimHUDDB.hideOOC and (not activeView) then
                self.mwBar.emptyShell:Hide()
            else
                self.mwBar.emptyShell:SetAlpha(activeView and (JimJimHUDDB.alphaCombat or 1.0) or (JimJimHUDDB.alphaOOC or 0.25))
                self.mwBar.emptyShell:Show()
            end
            self.mwBar.dividerLayer:SetAlpha(1)
        else
            -- Preview / Edit Mode / Non-Forever Fallback
            if self.mwBar.nativeHost and AurasReadable() and self.mwBar.nativeHost:IsShown() then
                self.mwBar.nativeHost:Hide()
            end
            self.mwBar.emptyShell:Show()
            self.mwBar.emptyShell:SetAlpha(1)
            self.mwBar.dividerLayer:SetAlpha(1)
            self.mwBar.previewLayer:Show()
            local showStacks = mwDisplayStacks
            local full = (showStacks >= 5)
            for i = 1, 5 do
                local pip = self.mwBar.pips[i]
                local lit = (i <= showStacks)
                if lit then
                    pip.fill:Show()
                    if full then
                        pip.fill:SetColorTexture(1.00, 0.86, 0.28, 1.0)
                        if pip.SetBackdropBorderColor then pip:SetBackdropBorderColor(1.00, 0.90, 0.36, 1.0) end
                        pip.glow:SetVertexColor(THEME.arcWhite[1], THEME.arcWhite[2], THEME.arcWhite[3])
                        pip.glow:SetAlpha(0.60 + 0.35 * math.sin(now * 9))
                    else
                        pip.fill:SetColorTexture(0.18, 0.88, 0.96, 1.0)
                        if pip.SetBackdropBorderColor then pip:SetBackdropBorderColor(0.32, 0.92, 1.00, 0.95) end
                        pip.glow:SetVertexColor(THEME.cyan[1], THEME.cyan[2], THEME.cyan[3])
                        pip.glow:SetAlpha(0.35)
                    end
                else
                    pip.fill:Hide()
                    if pip.SetBackdropBorderColor then pip:SetBackdropBorderColor(0.18, 0.34, 0.46, 0.72) end
                    pip.glow:SetAlpha(0)
                end
            end
            local mwRem = isMWPreview and 28 or ((state.mwExpires and state.mwExpires > now) and (state.mwExpires - now) or 0)
            local remStr = (mwRem > 0.1) and string.format("  (%.0fs)", mwRem) or ""
            if full then
                self.mwBar.label:SetText("MAELSTROM READY!" .. remStr)
                self.mwBar.label:SetTextColor(1.0, 0.88, 0.30)
            elseif showStacks > 0 then
                self.mwBar.label:SetText(string.format("MAELSTROM  %d / 5%s", showStacks, remStr))
                self.mwBar.label:SetTextColor(0.40, 0.94, 1.0)
            else
                self.mwBar.label:SetText("MAELSTROM")
                self.mwBar.label:SetTextColor(0.55, 0.72, 0.82)
            end
            local fallActive = activeView or (showStacks > 0)
            if AurasReadable() or (not state.mwNativeOK) then
                if JimJimHUDDB.hideOOC and (not fallActive) then
                    self.mwBar:Hide()
                else
                    self.mwBar:SetAlpha(fallActive and (JimJimHUDDB.alphaCombat or 1.0) or (JimJimHUDDB.alphaOOC or 0.25))
                    self.mwBar:Show()
                end
            end
        end
    else
        if AurasReadable() or (not state.mwNativeOK) then
            if self.mwBar:IsShown() then self.mwBar:Hide() end
        end
    end

    -- Shocks (CD, range red tint, OOM blue tint)
    if db.showShocks then
        for _, sh in ipairs(self.shockTiles) do
            local k = C.IsSpellKnownByName(sh.name)
            if k then
                sh.frame.icon:SetTexture(k.icon)
                local onCD = C.ApplySpellCooldown(sh.frame.cooldown, sh.frame.num, k.spellID)
                local usable, oom = C.IsSpellUsable(k.spellID)
                local inR = C.IsSpellInRange(k.spellID, "target")
                sh.frame.icon:SetDesaturated(onCD and true or false)
                if inR == false then sh.frame.icon:SetVertexColor(1, 0.35, 0.35)
                elseif oom then sh.frame.icon:SetVertexColor(0.45, 0.55, 1)
                else sh.frame.icon:SetVertexColor(1, 1, 1) end
                sh.frame.kb:SetText(db.showKeybinds and C.FindSpellKeybind(sh.name) or "")
                sh.frame:Show()
            else
                sh.frame:Hide()
            end
        end
    else
        for _, sh in ipairs(self.shockTiles) do sh.frame:Hide() end
    end

    -- Spec Abilities
    local abIdx = 0
    if db.showAbilities then
        for _, sName in ipairs(SPEC_ABILITIES[state.spec] or SPEC_ABILITIES.Elemental) do
            local k = C.IsSpellKnownByName(sName)
            if k and abIdx < 6 then
                abIdx = abIdx + 1
                local t = self.abilityTiles[abIdx]
                t.icon:SetTexture(k.icon)
                local onCD = C.ApplySpellCooldown(t.cooldown, t.num, k.spellID)
                t.icon:SetDesaturated(onCD and true or false)
                t.kb:SetText(db.showKeybinds and C.FindSpellKeybind(sName) or "")
                t:Show()
            end
        end
    end
    for j = abIdx + 1, 6 do self.abilityTiles[j]:Hide() end

    -- 5. Windfury Proc Alert & Tremor Warning
    if state.prevWF or now < state.wfUntil then
        self.wfFrame.text:SetText("Windfury!")
        self.wfFrame.text:SetTextColor(state.wfColor[1], state.wfColor[2], state.wfColor[3])
        if state.wfIcon then self.wfFrame.icon:SetTexture(state.wfIcon) end
        self.wfFrame:Show()
    elseif not state.editShown then
        self.wfFrame:Hide()
    end
    if state.tremorWarn or state.prevTremor then
        self.tremorFrame.glow:SetVertexColor(THEME.earth[1], THEME.earth[2], THEME.earth[3])
        self.tremorFrame.glow:SetAlpha(0.55 + 0.35 * math.sin(now * 6))
        self.tremorFrame:Show()
    else
        self.tremorFrame:Hide()
    end

    -- 6. Utility & Reagents (Ankh / Water Walking / Water Breathing + Drowning!)
    if db.showUtility ~= false then
        self.ankhTile.num:SetText(tostring(state.ankhCount))
        self.ankhTile.glow:SetAlpha(state.ankhCount < (db.ankhWarnAt or 3) and 0.55 or 0)
        self.ankhTile:Show()
        self.wwTile.num:SetText(tostring(state.oilCount)); self.wwTile.icon:SetDesaturated(not state.hasWW); self.wwTile:Show()
        local drowning = C.IsUnderwaterBreathing() and not state.hasWB
        self.wbTile.num:SetText(tostring(state.scalesCount)); self.wbTile.icon:SetDesaturated(not state.hasWB)
        self.wbTile.glow:SetVertexColor(1, 0.25, 0.20); self.wbTile.glow:SetAlpha(drowning and (0.55 + 0.4 * math.sin(now * 8)) or 0)
        self.wbTile:Show()
    end

    -- 7. Signature Storm Collar & Crackling Chain-Lightning Surges (KEPT!)
    if self.stormLeft and self.boltLeft and (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false) then
        local R = JimJimHUDDB.arcRadius or 155
        local sc = R / 155.0
        local off = 105 * sc
        local dAlpha = (JimJimHUDDB and JimJimHUDDB.designAlpha) or 0.90
        state.pulsePhase = state.pulsePhase + elapsed * 3.8
        local breathe = 0.5 + 0.5 * math.sin(state.pulsePhase * 0.65)
        local baseA = (HUD.inCombat or HUD.testMode or state.editShown) and 0.90 or 0.42
        self.stormLeft:SetAlpha(math.min(1, (baseA + 0.10 * breathe) * dAlpha))
        self.stormRight:SetAlpha(math.min(1, (baseA + 0.10 * breathe) * dAlpha))
        local pAge = now - (state.pulseStart or 0)
        if state.pulseStart > 0 and pAge >= 0 and pAge < state.pulseDur then
            local p = pAge / state.pulseDur
            local exp = 1.0 + 0.14 * p
            local drift = 12 * p * sc
            local a = (1.0 - p) * 0.96 * dAlpha
            local pc = state.pulseColor
            self.boltLeft:SetSize(256 * sc * exp, 512 * sc * exp); self.boltLeft:ClearAllPoints(); self.boltLeft:SetPoint("RIGHT", self.root, "CENTER", -off - drift, 0)
            self.boltLeft:SetVertexColor(pc[1], pc[2], pc[3]); self.boltLeft:SetAlpha(a)
            self.boltRight:SetSize(256 * sc * exp, 512 * sc * exp); self.boltRight:ClearAllPoints(); self.boltRight:SetPoint("LEFT", self.root, "CENTER", off + drift, 0)
            self.boltRight:SetVertexColor(pc[1], pc[2], pc[3]); self.boltRight:SetAlpha(a)
        elseif ((not state.mwNativeOK) and state.mwStacks >= 5) or (isMWPreview and mwDisplayStacks >= 5) then
            self.boltLeft:SetSize(256 * sc, 512 * sc); self.boltLeft:ClearAllPoints(); self.boltLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
            self.boltRight:SetSize(256 * sc, 512 * sc); self.boltRight:ClearAllPoints(); self.boltRight:SetPoint("LEFT", self.root, "CENTER", off, 0)
            local f = 0.4 + 0.45 * math.abs(math.sin(now * 9))
            self.boltLeft:SetVertexColor(THEME.arcWhite[1], THEME.arcWhite[2], THEME.arcWhite[3]); self.boltLeft:SetAlpha(f * dAlpha)
            self.boltRight:SetVertexColor(THEME.arcWhite[1], THEME.arcWhite[2], THEME.arcWhite[3]); self.boltRight:SetAlpha(f * dAlpha)
        else
            self.boltLeft:SetAlpha(0); self.boltRight:SetAlpha(0)
        end
    end
end

function S:UpdateTestMode(t, elapsed)
    if (t % 3.2) < elapsed then
        local cols = { THEME.cyan, THEME.fire, THEME.healTeal, THEME.earth }
        TriggerStormPulse(cols[(math.floor(t / 3.2) % 4) + 1], 1.15)
    end
    self:OnUpdate(elapsed)
end
function S:OnSpecChanged() state.spec = SD.GetEffectiveSpec(); RefreshKnownSpells(); self:BindTotemButtons(); self:ApplyLayout() end
function S:OnSpellsOrTalentsChanged()
    state.spec = SD.GetEffectiveSpec(); RefreshKnownSpells(); self:BindTotemButtons()
    if state.hasMW and not state.mwNativeOK then self:SetupNativeMaelstrom() end
    self:ApplyLayout()
end
function S:OnCombatChanged(inCombat)
    if not inCombat then
        if state.mwNativePending or (state.hasMW and not state.mwNativeOK) then
            self:SetupNativeMaelstrom()
        end
        if state.mwLayoutPending then
            state.mwLayoutPending = false
            self:ApplyLayout()
        end
    end
    SyncBuffs(); SyncTotems(); HUD:WakeUpdate()
end
function S:OnTestModeChanged(on) if not on then state.prevWF = false; state.prevPurge = false; state.prevTremor = false; state.mwPreview = false; state.mwPreviewTime = 0 end end

function S:HandleSlashCommand(cmd, arg)
    arg = (arg or ""):lower()
    if cmd == "wf" and arg == "test" then TriggerWFAlert("weapon"); return true
    elseif cmd == "mw" and arg == "test" then state.mwPreview = not state.mwPreview; state.mwPreviewTime = 0; state.prevMWStacks = 0; HUD:WakeUpdate(); return true
    elseif cmd == "purge" and arg == "test" then state.prevPurge = not state.prevPurge; HUD:WakeUpdate(); return true
    elseif cmd == "set" then local n = tonumber(arg); if n and n >= 1 and n <= 3 then self:LoadTotemSet(n) end; return true
    elseif cmd == "tremor" then
        if arg == "test" then state.prevTremor = not state.prevTremor; HUD:WakeUpdate()
        elseif arg == "add" then
            local nm = C.GetUnitNameSafe("target")
            if nm then GetDB().customTremorMobs[nm:lower()] = true; HUD:Print("Added '" .. nm .. "' to Tremor watchlist.") end
        end
        return true
    end
    return false
end

function S:BuildRunReportRows(summary)
    local m = summary.metrics
    local ct = math.max(1, m.combatTime or 1)
    local fsPct = math.min(100, math.floor((m.flameShockUp or 0) / ct * 100 + 0.5))
    return {
        { label = "Totems dropped",    pct = math.min(100, (m.totemsDropped or 0) * 8), valueText = tostring(m.totemsDropped or 0), note = "" },
        { label = "Flame Shock uptime",pct = fsPct, valueText = fsPct .. "%", note = fsPct >= 80 and "solid burn uptime" or "refresh FS earlier" },
        { label = "Windfury procs",    pct = (m.wfProcs or 0) > 0 and 92 or 60, valueText = tostring(m.wfProcs or 0), note = "Weapon & Totem" },
        { label = "Purges",            pct = (m.purgeUsed or 0) > 0 and 95 or 65, valueText = tostring(m.purgeUsed or 0), note = "Magic buffs stripped" },
        { label = "Shocks cast",       pct = math.min(100, (m.shocksUsed or 0) * 5), valueText = tostring(m.shocksUsed or 0), note = "" },
        { label = "Riptides",          pct = (m.riptideUsed or 0) > 0 and 90 or 60, valueText = tostring(m.riptideUsed or 0), note = "Restoration" },
    }
end

function S:BuildSidebarTabs(O)
    local db = GetDB()
    O.AddTab("shm_totems", "Totem Bar & Sets", "Interface\\Icons\\Spell_Nature_Windfury", function(p)
        O.CreateSectionHeader(p, "Totem Bar", 0, -4, 452)
        O.CreateToggle(p, "Show Totem Bar", "4-element clickable bar + Call/Recall.", 0, -26, 214, function() return db.showTotemBar end, function(v) db.showTotemBar = v; S:ApplyLayout() end)
        O.CreateToggle(p, "Out-of-range mark", "Red strip when outside your buff totem range.", 234, -26, 214, function() return db.showTotemRange end, function(v) db.showTotemRange = v end)
        O.CreateToggle(p, "Show keybinds", "Action bar / macro keycaps on icons.", 0, -54, 214, function() return db.showKeybinds end, function(v) db.showKeybinds = v end)
        O.CreateToggle(p, "Stormcaller Crest & Surge art", "Toggle Stormcaller crest & lightning surges.", 234, -54, 214, function() return db.showClassArt end, function(v) db.showClassArt = v; S:ApplyLayout() end)
        O.CreateSectionHeader(p, "Totem Sets (Switch anytime with /jjh set <1|2|3>)", 0, -94, 452)
        for i = 1, 3 do
            O.CreateActionButton(p, "Save Set " .. i, (i - 1) * 150, -118, 70, 24, function() S:SaveTotemSet(i) end)
            O.CreateActionButton(p, "Load " .. i, (i - 1) * 150 + 74, -118, 66, 24, function() S:LoadTotemSet(i) end)
        end
    end)
    O.AddTab("shm_core", "Shields, Imbue & MW", "Interface\\Icons\\Ability_Shaman_WaterShield", function(p)
        O.CreateSectionHeader(p, "Shields, Weapon Imbue & Maelstrom", 0, -4, 452)
        O.CreateToggle(p, "Show Shields", "Charge bar, count & missing alert.", 0, -26, 214, function() return db.showShield end, function(v) db.showShield = v end)
        O.CreateDropdown(p, "Idle when", "Fade shield icon while healthy.", 234, -26, 214,
            { { value = "NEVER", label = "Never" }, { value = "2PLUS", label = "2+ charges" } },
            function() return db.shieldIdleWhen end, function(v) db.shieldIdleWhen = v end)
        O.CreateToggle(p, "Show Weapon Imbue", "MH timer + OH! dual-wield warning.", 0, -54, 214, function() return db.showImbue end, function(v) db.showImbue = v end)
        O.CreateToggle(p, "Show Maelstrom Weapon", "Top 5-point Maelstrom tracker & surge at 5.", 234, -54, 214, function() return db.showMaelstrom end, function(v) db.showMaelstrom = v; HUD:WakeUpdate() end)
        O.CreateToggle(p, "Show Mana Arc", "Secret-safe left Mana gauge.", 0, -82, 214, function() return db.showManaArc end, function(v) db.showManaArc = v; S:ApplyLayout() end)
        O.CreateStepper(p, "Low Mana %", "Pulse violet below this %.", 234, -82, 214, 10, 50, 5, "%d%%", function() return db.lowManaPct end, function(v) db.lowManaPct = v end)
        O.CreateActionButton(p, "Preview Maelstrom", 0, -116, 156, 24, function() state.mwPreview = not state.mwPreview; state.mwPreviewTime = 0; state.prevMWStacks = 0; HUD:WakeUpdate() end)
    end)
    O.AddTab("shm_target", "Target (FS & Purge)", "Interface\\Icons\\Spell_Nature_Purge", function(p)
        O.CreateSectionHeader(p, "Target Tracking", 0, -4, 452)
        O.CreateToggle(p, "Track Flame Shock", "Expiring highlight & missing glow.", 0, -26, 214, function() return db.showFlameShock end, function(v) db.showFlameShock = v end)
        O.CreateStepper(p, "Expiring warn (s)", "Magenta highlight threshold.", 234, -26, 214, 1, 8, 1, "%ds", function() return db.fsExpireSec end, function(v) db.fsExpireSec = v end)
        O.CreateToggle(p, "Purge indicator", "Glows when target has a Magic buff.", 0, -56, 214, function() return db.showPurge end, function(v) db.showPurge = v end)
        O.CreateToggle(p, "Skip long buffs", "Ignore long buffs above Max mins.", 234, -56, 214, function() return db.purgeSkipLong end, function(v) db.purgeSkipLong = v end)
        O.CreateActionButton(p, "Preview Purge", 0, -96, 140, 24, function() state.prevPurge = not state.prevPurge; HUD:WakeUpdate() end)
    end)
    O.AddTab("shm_wf", "Windfury & Tremor", "Interface\\Icons\\Spell_Nature_Cyclone", function(p)
        O.CreateSectionHeader(p, "Windfury Proc Alerts", 0, -4, 452)
        O.CreateToggle(p, "Windfury Weapon procs", "Flash Windfury! on Weapon procs.", 0, -26, 214, function() return db.showWFWeapon end, function(v) db.showWFWeapon = v end)
        O.CreateToggle(p, "Windfury Totem procs", "Flash Windfury! on Totem procs.", 234, -26, 214, function() return db.showWFTotem end, function(v) db.showWFTotem = v end)
        O.CreateToggle(p, "Windfury sound", "Play sound on proc.", 0, -54, 214, function() return db.wfSound end, function(v) db.wfSound = v end)
        O.CreateActionButton(p, "Test Windfury!", 234, -54, 140, 24, function() TriggerWFAlert("weapon") end)
        O.CreateSectionHeader(p, "Tremor Totem Warning", 0, -96, 452)
        O.CreateToggle(p, "Enable Tremor warning", "Warns on fear/charm/sleep or watchlist mobs.", 0, -118, 280, function() return db.showTremor end, function(v) db.showTremor = v end)
        O.CreateActionButton(p, "Preview Tremor!", 0, -152, 140, 24, function() state.prevTremor = not state.prevTremor; HUD:WakeUpdate() end)
    end)
    O.AddTab("shm_util", "Abilities & Utility", "Interface\\Icons\\INV_Jewelry_Talisman_06", function(p)
        O.CreateSectionHeader(p, "Shocks, Spec Abilities & Reagents", 0, -4, 452)
        O.CreateToggle(p, "Shock trackers", "Earth / Flame / Frost CD, range & mana.", 0, -26, 214, function() return db.showShocks end, function(v) db.showShocks = v end)
        O.CreateToggle(p, "Spec abilities row", "Shows learned core abilities.", 234, -26, 214, function() return db.showAbilities end, function(v) db.showAbilities = v end)
        O.CreateToggle(p, "Utility & Reagents", "Ankh, Fish Oil, Shiny Fish Scales & drowning.", 0, -54, 280, function() return db.showUtility end, function(v) db.showUtility = v; S:ApplyLayout() end)
        O.CreateStepper(p, "Ankh low warn", "Glow Reincarnation below count.", 0, -84, 214, 1, 10, 1, "%d", function() return db.ankhWarnAt end, function(v) db.ankhWarnAt = v end)
    end)
end

function S:PrintDebug()
    HUD:Print(string.format("Shaman v2: Spec=%s Shield=%s(%d) MW=%d(NativeMW=%s) WF=%s Purge=%s Ankh=%d Scales=%d Oil=%d",
        tostring(state.spec), tostring(state.activeShield), state.shieldCharges, state.mwStacks, tostring(state.mwNativeOK),
        tostring(state.wfUntil > GetTime()), tostring(state.purgeReady), state.ankhCount, state.scalesCount, state.oilCount))
end
