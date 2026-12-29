-- JimJimHUD: Mage v2.0 Class Module (Max Mage Suite Forever Parity + Dual-Elemental Frost/Fire Living Art!)
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector
local AE = HUD.ArcEngine
local CM = HUD.CooldownManager
local EM = HUD.EditMode

local M = {}
HUD:RegisterClassModule("MAGE", M)

M.classToken = "MAGE"
M.icon = "Interface\\Icons\\Spell_Holy_MagicalSentry"
M.isV2 = true
M.capabilities = { tankCapable = false, hasRunReport = true, usesSwingTimer = false, usesCooldownManager = true }

local MAGE_RING = HUD.MEDIA_PATH .. "Mage\\MageRingFrame"
local THEME = {
    manaLow    = { 0.42, 0.24, 0.72 },
    manaNorm   = { 0.24, 0.48, 0.96 },
    manaHigh   = { 0.34, 0.70, 1.00 },
    manaCap    = { 0.62, 0.88, 1.00 },
    frost      = { 0.28, 0.76, 1.00 },
    frostBright= { 0.72, 0.92, 1.00 },
    fire       = { 0.98, 0.45, 0.09 },
    fireHot    = { 1.00, 0.78, 0.24 },
    arcane     = { 0.70, 0.40, 0.98 },
    arcaneGlow = { 0.88, 0.66, 1.00 },
    poly       = { 0.94, 0.48, 0.88 },
    polyGroup  = { 0.78, 0.56, 0.96 },
    good       = { 0.28, 0.90, 0.52 },
    warn       = { 1.00, 0.82, 0.26 },
    danger     = { 0.96, 0.28, 0.24 },
    trackDark  = { 0.03, 0.04, 0.09, 0.84 },
    trimArcane = { 0.54, 0.68, 0.98, 0.68 },
}

-- =========================================================================
-- Exact WoW Forever (16001) Mage Spell, Proc, Item & CC Tables
-- =========================================================================
local SPELLS = {
    FROSTBOLT           = { name = "Frostbolt",           cost = 290, offensive = true, school = "frost",  ids = {116,205,837,7322,8406,8407,8408,10179,10180,10181,25304} },
    FIREBALL            = { name = "Fireball",            cost = 410, offensive = true, school = "fire",   ids = {133,143,145,3140,8400,8401,8402,10148,10149,10150,10151,25306} },
    FROSTFIRE_BOLT      = { name = "Frostfire Bolt",      cost = 330, offensive = true, school = "fire",   ids = {401502,1237312,1237313} },
    ARCANE_MISSILES     = { name = "Arcane Missiles",     cost = 655, offensive = true, school = "arcane", ids = {5143,5144,5145,8416,8417,10211,10212,25345} },
    ARCANE_BLAST        = { name = "Arcane Blast",        cost = 195, offensive = true, school = "arcane", ids = {400574,1239696,1239697,1239699,1239700} },
    ICE_LANCE           = { name = "Ice Lance",           cost = 150, offensive = true, school = "frost",  ids = {1312002,400640,1240044,1240045,1240046,1240047} },
    FIRE_BLAST          = { name = "Fire Blast",          cost = 340, offensive = true, school = "fire",   ids = {2136,2137,2138,8412,8413,10197,10199} },
    SCORCH              = { name = "Scorch",              cost = 150, offensive = true, school = "fire",   ids = {2948,8444,8445,8446,10205,10206,10207} },
    PYROBLAST           = { name = "Pyroblast",           cost = 440, offensive = true, school = "fire",   ids = {11366,12505,12522,12523,12524,12525,12526,18809} },
    CONE_OF_COLD        = { name = "Cone of Cold",        cost = 465, offensive = true, school = "frost",  ids = {120,8492,10159,10160,10161} },
    BLAST_WAVE          = { name = "Blast Wave",          cost = 545, offensive = true, school = "fire",   ids = {11113,13018,13019,13020,13021} },
    ARCANE_POWER        = { name = "Arcane Power",        cost = 0,   cd = 180, dur = 15, school = "arcane", ids = {12042} },
    PRESENCE_OF_MIND    = { name = "Presence of Mind",    cost = 0,   cd = 180, dur = 10, school = "arcane", ids = {12043} },
    COMBUSTION          = { name = "Combustion",          cost = 0,   cd = 180, dur = 15, school = "fire",   ids = {11129} },
    COLD_SNAP           = { name = "Cold Snap",           cost = 0,   cd = 600, school = "frost",  ids = {12472} },
    EVOCATION           = { name = "Evocation",           cost = 0,   cd = 480, school = "arcane", ids = {12051}, reserveExempt = true },
    ICE_BLOCK           = { name = "Ice Block",           cost = 0,   cd = 300, dur = 10, school = "frost",  ids = {11958}, reserveExempt = true },
    FROST_NOVA          = { name = "Frost Nova",          cost = 55,  cd = 25,  dur = 8,  school = "frost",  ids = {122,865,6131,10230}, reserveExempt = true },
    BLINK               = { name = "Blink",               cost = 168, cd = 15,  school = "arcane", ids = {1953}, reserveExempt = true },
    ICE_BARRIER         = { name = "Ice Barrier",         cost = 305, cd = 30,  dur = 60, school = "frost",  ids = {11426,13031,13032,13033}, reserveExempt = true },
    MANA_SHIELD         = { name = "Mana Shield",         cost = 545, dur = 60, school = "arcane", ids = {1463,8494,8495,10191,10192,10193}, reserveExempt = true },
    COUNTERSPELL        = { name = "Counterspell",        cost = 300, cd = 30,  school = "arcane", ids = {2139}, reserveExempt = true },
    REMOVE_LESSER_CURSE = { name = "Remove Lesser Curse", cost = 150, school = "arcane", ids = {475}, reserveExempt = true },
    POLYMORPH           = { name = "Polymorph",           cost = 150, school = "arcane", ids = {118,12824,12825,12826,28270,28271,28272}, reserveExempt = true },
    FROST_ARMOR         = { name = "Frost Armor",         cost = 60,  dur = 1800, school = "frost",  ids = {168,7300,7301} },
    ICE_ARMOR           = { name = "Ice Armor",           cost = 600, dur = 1800, school = "frost",  ids = {7302,7320,10219,10220} },
    MAGE_ARMOR          = { name = "Mage Armor",          cost = 575, dur = 1800, school = "arcane", ids = {6117,22782,22783} },
    ARCANE_INTELLECT    = { name = "Arcane Intellect",    cost = 600, dur = 1800, school = "arcane", ids = {1459,1460,1461,10156,10157} },
    ARCANE_BRILLIANCE   = { name = "Arcane Brilliance",   cost = 1500,dur = 3600, school = "arcane", ids = {23028} },
    AMPLIFY_MAGIC       = { name = "Amplify Magic",       cost = 250, dur = 600,  school = "arcane", ids = {1008,8455,10169,10170} },
    DAMPEN_MAGIC        = { name = "Dampen Magic",        cost = 250, dur = 600,  school = "arcane", ids = {604,8450,8451,10173,10174} },
}

local FALLBACK_ICONS = {
    FROSTBOLT           = "Interface\\Icons\\Spell_Frost_FrostBolt02",
    FIREBALL            = "Interface\\Icons\\Spell_Fire_FlameBolt",
    FROSTFIRE_BOLT      = "Interface\\Icons\\Ability_Mage_FrostFireBolt",
    ARCANE_MISSILES     = "Interface\\Icons\\Spell_Nature_StarFall",
    ARCANE_BLAST        = "Interface\\Icons\\Spell_Arcane_Blast",
    ICE_LANCE           = "Interface\\Icons\\Spell_Frost_FrostBlast",
    FIRE_BLAST          = "Interface\\Icons\\Spell_Fire_Fireball",
    SCORCH              = "Interface\\Icons\\Spell_Fire_SoulBurn",
    PYROBLAST           = "Interface\\Icons\\Spell_Fire_Fireball02",
    CONE_OF_COLD        = "Interface\\Icons\\Spell_Frost_Glacier",
    BLAST_WAVE          = "Interface\\Icons\\Spell_Holy_Excorcism_02",
    ARCANE_POWER        = "Interface\\Icons\\Spell_Nature_Lightning",
    PRESENCE_OF_MIND    = "Interface\\Icons\\Spell_Nature_EnchantArmor",
    COMBUSTION          = "Interface\\Icons\\Spell_Fire_SealOfFire",
    COLD_SNAP           = "Interface\\Icons\\Spell_Frost_WizardMark",
    EVOCATION           = "Interface\\Icons\\Spell_Nature_Purge",
    ICE_BLOCK           = "Interface\\Icons\\Spell_Frost_Frost",
    FROST_NOVA          = "Interface\\Icons\\Spell_Frost_FrostNova",
    BLINK               = "Interface\\Icons\\Spell_Arcane_Blink",
    ICE_BARRIER         = "Interface\\Icons\\Spell_Ice_Lament",
    MANA_SHIELD         = "Interface\\Icons\\Spell_Shadow_DetectLesserInvisibility",
    COUNTERSPELL        = "Interface\\Icons\\Spell_Frost_IceShock",
    REMOVE_LESSER_CURSE = "Interface\\Icons\\Spell_Nature_RemoveCurse",
    POLYMORPH           = "Interface\\Icons\\Spell_Nature_Polymorph",
    FROST_ARMOR         = "Interface\\Icons\\Spell_Frost_FrostArmor02",
    ICE_ARMOR           = "Interface\\Icons\\Spell_Frost_FrostArmor02",
    MAGE_ARMOR          = "Interface\\Icons\\Spell_MageArmor",
    ARCANE_INTELLECT    = "Interface\\Icons\\Spell_Holy_MagicalSentry",
    ARCANE_BRILLIANCE   = "Interface\\Icons\\Spell_Holy_ArcaneIntellect",
    AMPLIFY_MAGIC       = "Interface\\Icons\\Spell_Holy_FlashHeal",
    DAMPEN_MAGIC        = "Interface\\Icons\\Spell_Nature_AbolishMagic",
}

local POLY_DURATIONS = {
    [118] = 20, [12824] = 30, [12825] = 40, [12826] = 50,
    [28270] = 50, [28271] = 50, [28272] = 50,
}
local POLY_IDS = {}
for id in pairs(POLY_DURATIONS) do POLY_IDS[id] = true end
local NOVA_IDS = { [122] = true, [865] = true, [6131] = true, [10230] = true }

local ARMOR_KEYS = { "MAGE_ARMOR", "ICE_ARMOR", "FROST_ARMOR" }
local INTELLECT_IDS = { 1459, 1460, 1461, 10156, 10157, 23028 }
local MAGIC_IDS = { 1008, 8455, 10169, 10170, 604, 8450, 8451, 10173, 10174 }
local AMPLIFY_IDS = { 1008, 8455, 10169, 10170 }
local DAMPEN_IDS  = { 604, 8450, 8451, 10173, 10174 }

local ESCAPE_ORDER = { "ICE_BLOCK", "FROST_NOVA", "BLINK", "ICE_BARRIER", "MANA_SHIELD", "POLYMORPH" }
local COOLDOWN_DEFS = {
    { key = "ICE_BLOCK",        cd = 300 },
    { key = "COLD_SNAP",        cd = 600 },
    { key = "EVOCATION",        cd = 480 },
    { key = "BLINK",            cd = 15  },
    { key = "COUNTERSPELL",     cd = 30  },
    { key = "FROST_NOVA",       cd = 25  },
    { key = "ICE_BARRIER",      cd = 30  },
    { key = "BLAST_WAVE",       cd = 45  },
    { key = "ARCANE_POWER",     cd = 180 },
    { key = "PRESENCE_OF_MIND", cd = 180 },
    { key = "COMBUSTION",       cd = 180 },
}

local PROCS_DEFS = {
    { key = "CLEARCASTING",    name = "Clearcasting",       ids = {12536},       color = THEME.arcaneGlow, icon = "Interface\\Icons\\Spell_Shadow_ManaBurn",          metric = "clearcastProcs" },
    { key = "MISSILE_BARRAGE", name = "Missile Barrage",    ids = {400588,400589},color = THEME.arcane,    icon = "Interface\\Icons\\Ability_Mage_MissileBarrage",    metric = "missileBarrageProcs" },
    { key = "HEATING_UP",      name = "Heating Up",         ids = {400624,48107},color = THEME.fire,       icon = "Interface\\Icons\\Ability_Mage_HotStreak",          metric = nil },
    { key = "HOT_STREAK",      name = "Hot Streak",         ids = {48108},       color = THEME.fireHot,    icon = "Interface\\Icons\\Ability_Mage_HotStreak",          metric = "hotStreakProcs" },
    { key = "FINGERS_OF_FROST",name = "Fingers of Frost",   ids = {400647,44544},color = THEME.frostBright,icon = "Interface\\Icons\\Ability_Mage_WintersGrasp",       metric = "fofProcs" },
    { key = "ARCANE_POWER",    name = "Arcane Power",       ids = {12042},       color = THEME.arcane,     icon = FALLBACK_ICONS.ARCANE_POWER },
    { key = "PRESENCE_OF_MIND",name = "Presence of Mind",   ids = {12043},       color = THEME.arcaneGlow, icon = FALLBACK_ICONS.PRESENCE_OF_MIND },
    { key = "COMBUSTION",      name = "Combustion",         ids = {11129,28682}, color = THEME.fireHot,    icon = FALLBACK_ICONS.COMBUSTION },
    { key = "ICE_BLOCK",       name = "Ice Block",          ids = {11958},       color = THEME.frost,      icon = FALLBACK_ICONS.ICE_BLOCK },
    { key = "ICE_BARRIER",     name = "Ice Barrier",        ids = {11426,13031,13032,13033}, color = THEME.frost, icon = FALLBACK_ICONS.ICE_BARRIER },
    { key = "MANA_SHIELD",     name = "Mana Shield",        ids = {1463,8494,8495,10191,10192,10193}, color = THEME.arcane, icon = FALLBACK_ICONS.MANA_SHIELD },
}

local MANA_GEMS = { 8008, 8007, 5513, 5514 } -- Ruby, Citrine, Jade, Agate
local REAGENTS = {
    { id = 17020, label = "Arcane Powder",         warnAt = 5 },
    { id = 17031, label = "Rune of Teleportation", warnAt = 3 },
    { id = 17032, label = "Rune of Portals",       warnAt = 3 },
    { id = 17056, label = "Light Feather",         warnAt = 5 },
}

local RAID_BUFFS = {
    { label = "Power Word: Fortitude", ids = {1243,1244,1245,2791,10937,10938,21562,21564} },
    { label = "Divine Spirit",         ids = {14752,14818,14819,27841,27681} },
    { label = "Mark of the Wild",      ids = {1126,5232,6756,5234,8907,9884,9885,21849,21850} },
    { label = "Blessing of Wisdom",    ids = {19742,19850,19852,19853,19854,25290,25894,25918} },
    { label = "Blessing of Kings",     ids = {20217,25898} },
    { label = "Mana Spring",           ids = {5677,10491,10493,10494,5675,10495,10496,10497} },
    { label = "Moonkin Aura",          ids = {24907} },
}

local RAID_BAG = {
    { id = 13512, label = "Flask of Supreme Power" },
    { id = 13511, label = "Flask of Distilled Wisdom" },
    { id = 13454, label = "Greater Arcane Elixir" },
    { id = 21546, label = "Elixir of Greater Firepower" },
    { id = 17708, label = "Elixir of Frost Power" },
    { id = 20749, label = "Brilliant Wizard Oil" },
    { id = 13444, label = "Major Mana Potion" },
    { id = 12662, label = "Demonic Rune" },
    { id = 20520, label = "Dark Rune" },
    { id = 8008,  label = "Mana Ruby" },
    { id = 8007,  label = "Mana Citrine" },
    { id = 17020, label = "Arcane Powder", reagent = true },
    { id = 17031, label = "Rune of Teleportation", reagent = true },
    { id = 17032, label = "Rune of Portals", reagent = true },
    { id = 17056, label = "Light Feather", reagent = true },
}

local CLASS_ORDER = { "WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID" }

-- Forever talent/spell spec fallback keys (from Max_Mage_Suite_Forever)
local SPEC_KEYS = {
    Arcane = { 11213, 400588, 400574, 1239696, 1326079, 12043, 11232, 15058, 12042, 18462 },
    Fire   = { 11119, 11103, 11366, 11095, 400624, 29074, 11115, 11113, 11124, 11129 },
    Frost  = { 11207, 11071, 1312002, 11958, 11170, 12472, 400647, 11180, 11426, 16757 },
}

local DEFAULT_MAGE_DB = {
    showClassArt    = true,
    showManaArc     = true,
    showCastArc     = true,
    showStatusRow   = true,
    showPriority    = true,
    showProcs       = true,
    showCooldowns   = true,
    showSurvival    = true,
    showPolyPanel   = true,
    showPolyMine    = true,
    showGroupPoly   = true,
    polySound       = false,
    ccWarnSec       = 8,
    showGroupBuffs  = true,
    showKeybinds    = true,
    buffReminders   = true,
    interruptHint   = true,
    closeRangeHint  = true,
    drinkHint       = true,
    gemHint         = true,
    evocationHint   = true,
    resLow          = 20,
    resHigh         = 60,
    resCap          = 95,
    resReserve      = 20,
    escapeHpPct     = 40,
}

local function GetDB()
    return HUD:GetClassDB("MAGE", DEFAULT_MAGE_DB)
end

local function GetCharDB()
    if not JimJimHUDCharDB then JimJimHUDCharDB = {} end
    if type(JimJimHUDCharDB.mage) ~= "table" then JimJimHUDCharDB.mage = { armorChoice = "AUTO" } end
    return JimJimHUDCharDB.mage
end

-- =========================================================================
-- Live Runtime State (secret-safe!)
-- =========================================================================
local state = {
    spec = "Frost",
    manaPct = 100,
    manaCur = 0,
    manaMax = 1,
    manaSecret = false,
    lastMeleeHit = -100,
    knownSpells = {},
    spellIcons = {},
    spellCosts = {},
    castAuras = {},      -- key -> { start, expires, dur, icon }
    learnedDurs = {},    -- key -> seconds learned OOC
    castCooldowns = {},  -- key -> expires
    activeProcs = {},    -- key -> { expires, dur, count, icon }
    prevProcs = {},      -- edge-trigger detection for surges & Run Report metrics
    scorchStacks = 0,
    scorchExp = 0,
    wcStacks = 0,
    wcExp = 0,
    casting = false,
    castStart = 0,
    castEnd = 0,
    castSchool = "arcane",
    castName = "",
    castIsChannel = false,
    ccBars = {},         -- key -> { kind, group, casterName, casterGUID, casterUnit, targetName, targetGUID, spellID, icon, start, dur, expires, seenAura, missingSince, warned }
    polyNames = nil,
    polyScanTimer = 0,
    groupRefreshTimer = 0,
    surgeStart = 0,
    surgeDur = 1.0,
    surgeSide = "BOTH",  -- "LEFT", "RIGHT", "BOTH"
    surgeColor = THEME.arcane,
    pulsePhase = 0,
    editShown = false,
    polyPreview = false,
    survivalPreview = false,
    groupPreview = false,
    lastManaWarnTime = 0,
    reagentCounts = {},
    racialDef = nil,
    racialByName = nil,
}

-- =========================================================================
-- Helpers: Spell Lookup, School Tint, Secret-Safe Reading
-- =========================================================================
local function SpellIcon(key)
    if state.spellIcons[key] then return state.spellIcons[key] end
    local def = SPELLS[key]
    if def and def.name then
        local ent = C.IsSpellKnownByName(def.name)
        if ent and ent.icon then state.spellIcons[key] = ent.icon; return ent.icon end
        local tex = C.GetSpellTexture(def.ids and def.ids[1] or def.name)
        if tex then state.spellIcons[key] = tex; return tex end
    end
    return FALLBACK_ICONS[key] or 134400
end

local function SpellNameByID(id)
    if not id then return nil end
    return C.GetSpellName(id)
end

local function RefreshKnownSpells()
    wipe(state.knownSpells)
    for key, def in pairs(SPELLS) do
        local known = false
        local ent = C.IsSpellKnownByName(def.name)
        if ent then
            known = true
            if ent.icon then state.spellIcons[key] = ent.icon end
        elseif def.ids then
            for _, id in ipairs(def.ids) do
                if C.IsSpellIDKnown(id) then
                    known = true
                    break
                end
            end
        end
        state.knownSpells[key] = known
        -- Grab real tooltip cost when readable
        if known and C_Spell and C_Spell.GetSpellPowerCost then
            local sid = (ent and ent.spellID) or (def.ids and def.ids[1])
            if sid then
                local ok, costs = pcall(C_Spell.GetSpellPowerCost, sid)
                if ok and costs and not C.IsSecret(costs) and costs[1] then
                    local cost = C.SafeNumber(costs[1].cost)
                    if cost and cost >= 0 then state.spellCosts[key] = cost end
                end
            end
        end
    end
    state.racialDef, state.racialByName = C.GetPlayerRacialInfo()
end

local function IsKnown(key)
    return state.knownSpells[key] == true
end

local function SpellCost(key)
    if state.spellCosts[key] ~= nil then return state.spellCosts[key] end
    return (SPELLS[key] and SPELLS[key].cost) or 0
end

local function SpellCDRemaining(key)
    local def = SPELLS[key]
    if not def then return 0 end
    local sid = C.ResolveSpellID(def.name) or (def.ids and def.ids[1])
    if sid and C_Spell and C_Spell.GetSpellCooldown then
        local ok, info = pcall(C_Spell.GetSpellCooldown, sid)
        if ok and info and not C.IsSecret(info.startTime) and not C.IsSecret(info.duration) then
            local st = C.SafeNumber(info.startTime) or 0
            local dr = C.SafeNumber(info.duration) or 0
            if st > 0 and dr > 1.5 then
                return math.max(0, (st + dr) - GetTime())
            end
            return 0
        end
    elseif sid and GetSpellCooldown then
        local ok, s, d = pcall(GetSpellCooldown, sid)
        if ok and not C.IsSecret(s) and not C.IsSecret(d) then
            local st = C.SafeNumber(s) or 0
            local dr = C.SafeNumber(d) or 0
            if st > 0 and dr > 1.5 then return math.max(0, (st + dr) - GetTime()) end
            return 0
        end
    end
    local exp = state.castCooldowns[key]
    if exp and exp > GetTime() then return exp - GetTime() end
    return 0
end

local function IsSpellReady(key)
    return IsKnown(key) and SpellCDRemaining(key) <= 0.1
end

local function SchoolColor(school)
    if school == "frost" then return THEME.frost
    elseif school == "fire" then return THEME.fire
    else return THEME.arcane end
end

local function TriggerElementalSurge(color, side, dur)
    state.surgeColor = color or THEME.arcane
    state.surgeSide = side or "BOTH"
    state.surgeStart = GetTime()
    state.surgeDur = dur or 1.05
    HUD:WakeUpdate()
end

local function FormatShortTime(sec)
    if not sec or sec <= 0 then return "" end
    if sec >= 3600 then return string.format("%dh", math.floor(sec / 3600 + 0.5)) end
    if sec >= 60 then return string.format("%dm", math.ceil(sec / 60)) end
    if sec >= 10 then return string.format("%d", math.ceil(sec)) end
    return string.format("%.1f", sec)
end

local function IsHostileTarget()
    if not UnitExists or not UnitExists("target") then return false end
    if UnitIsDeadOrGhost and UnitIsDeadOrGhost("target") then return false end
    local ok, atk = pcall(UnitCanAttack, "player", "target")
    return ok and C.SafeBool(atk) == true
end

local function TargetIsCasting()
    if not IsHostileTarget() then return false end
    if UnitCastingInfo then
        local ok, nm = pcall(UnitCastingInfo, "target")
        if ok and nm ~= nil then return true end
    end
    if UnitChannelInfo then
        local ok, nm = pcall(UnitChannelInfo, "target")
        if ok and nm ~= nil then return true end
    end
    return false
end

local function TargetIsClose()
    if not IsHostileTarget() then return false end
    if HUD.inCombat or InCombatLockdown() then
        return (GetTime() - state.lastMeleeHit) < 2.5
    end
    if CheckInteractDistance then
        local ok, close = pcall(CheckInteractDistance, "target", 3)
        if ok and not C.IsSecret(close) then return close == true end
    end
    return false
end

local function BestManaGem()
    for _, itemID in ipairs(MANA_GEMS) do
        local cnt = C.GetItemCountByID(itemID)
        if cnt > 0 then
            local cd = 0
            if C_Item and C_Item.GetItemCooldown then
                local ok, st, dr = pcall(C_Item.GetItemCooldown, itemID)
                if ok and not C.IsSecret(st) and not C.IsSecret(dr) then
                    st = C.SafeNumber(st) or 0; dr = C.SafeNumber(dr) or 0
                    if st > 0 and dr > 1.5 then cd = math.max(0, (st + dr) - GetTime()) end
                end
            elseif GetItemCooldown then
                local ok, st, dr = pcall(GetItemCooldown, itemID)
                if ok and not C.IsSecret(st) and not C.IsSecret(dr) then
                    st = C.SafeNumber(st) or 0; dr = C.SafeNumber(dr) or 0
                    if st > 0 and dr > 1.5 then cd = math.max(0, (st + dr) - GetTime()) end
                end
            end
            return itemID, cnt, cd
        end
    end
    return nil, 0, 0
end

local function RefreshReagents()
    for _, r in ipairs(REAGENTS) do
        state.reagentCounts[r.id] = C.GetItemCountByID(r.id)
    end
end

-- =========================================================================
-- Safe Aura Scanning (Player Buffs, Target Debuffs, Polymorph Detection)
-- =========================================================================
local function ScanUnitAurasSafe(unit, filter)
    local byID, byName = {}, {}
    local hidden = false
    if not UnitExists or not UnitExists(unit) then return byID, byName, false end
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        for i = 1, 40 do
            local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
            if not ok or not a then break end
            local sid = C.SafeNumber(a.spellId)
            local nm = C.SafeString(a.name)
            local exp = C.SafeNumber(a.expirationTime)
            local dur = C.SafeNumber(a.duration)
            local cnt = C.SafeNumber(a.applications)
            local icon = (not C.IsSecret(a.icon)) and a.icon or nil
            local src = C.SafeString(a.sourceUnit)
            if sid == nil and nm == nil then
                hidden = true
            else
                local entry = { spellID = sid, name = nm, expires = exp or 0, dur = dur or 0, count = cnt or 0, icon = icon, source = src }
                if sid then byID[sid] = entry end
                if nm and not byName[nm] then byName[nm] = entry end
            end
        end
    end
    return byID, byName, hidden
end

local function FindAura(byID, byName, ids, nameFallback)
    if ids then
        for _, id in ipairs(ids) do
            if byID[id] then return byID[id] end
        end
    end
    if nameFallback and byName[nameFallback] then return byName[nameFallback] end
    return nil
end

local function GetPolyNames()
    if state.polyNames and state.polyNames.ready then return state.polyNames end
    local tbl = { ready = false, base = "Polymorph" }
    local any = false
    for id in pairs(POLY_DURATIONS) do
        local nm = SpellNameByID(id)
        if nm and nm ~= "" then tbl[nm] = true; any = true end
    end
    tbl.base = SpellNameByID(118) or "Polymorph"
    tbl.ready = any
    state.polyNames = tbl
    return tbl
end

local function IsPolymorphAura(id, name)
    if id and POLY_IDS[id] then return true end
    if type(name) ~= "string" or name == "" then return false end
    local pn = GetPolyNames()
    if pn[name] then return true end
    return pn.base ~= "" and name:sub(1, #pn.base) == pn.base
end

local function GetPreferredArmor()
    local choice = (GetCharDB().armorChoice or "AUTO")
    if choice ~= "AUTO" and IsKnown(choice) then return choice end
    if state.spec == "Arcane" and IsKnown("MAGE_ARMOR") then return "MAGE_ARMOR" end
    if IsKnown("ICE_ARMOR") then return "ICE_ARMOR" end
    if IsKnown("FROST_ARMOR") then return "FROST_ARMOR" end
    return "MAGE_ARMOR"
end

local function GetCastAura(key)
    local ca = state.castAuras[key]
    if ca and (ca.expires == 0 or ca.expires > GetTime()) then
        return ca
    end
    return nil
end

local function RecordCastAura(key, spellKey)
    local now = GetTime()
    local dur = state.learnedDurs[key] or (SPELLS[spellKey] and SPELLS[spellKey].dur) or 60
    state.castAuras[key] = { start = now, expires = now + dur, dur = dur, icon = SpellIcon(spellKey), spellKey = spellKey }
end

-- =========================================================================
-- Sync Live Player Buffs, Procs & Target Debuffs (with CDM fallback!)
-- =========================================================================
local function SyncPlayerAndTargetAuras()
    local now = GetTime()
    local pID, pName, pHidden = ScanUnitAurasSafe("player", "HELPFUL")

    -- 1. Armor (Mage / Ice / Frost Armor)
    local activeArmorKey, activeArmorAura = nil, nil
    for _, ak in ipairs(ARMOR_KEYS) do
        local a = FindAura(pID, pName, SPELLS[ak].ids, SPELLS[ak].name)
        if a then activeArmorKey = ak; activeArmorAura = a; break end
    end
    if activeArmorAura then
        if activeArmorAura.dur and activeArmorAura.dur > 0 then state.learnedDurs.armor = activeArmorAura.dur end
        state.castAuras.armor = { start = activeArmorAura.expires - activeArmorAura.dur, expires = activeArmorAura.expires, dur = activeArmorAura.dur, icon = activeArmorAura.icon or SpellIcon(activeArmorKey), spellKey = activeArmorKey }
    elseif not pHidden then
        state.castAuras.armor = nil
    end

    -- 2. Arcane Intellect / Brilliance
    local intAura = FindAura(pID, pName, INTELLECT_IDS, "Arcane Intellect") or pName["Arcane Brilliance"]
    if intAura then
        if intAura.dur and intAura.dur > 0 then state.learnedDurs.intellect = intAura.dur end
        state.castAuras.intellect = { start = intAura.expires - intAura.dur, expires = intAura.expires, dur = intAura.dur, icon = intAura.icon or SpellIcon("ARCANE_INTELLECT"), spellKey = "ARCANE_INTELLECT" }
    elseif not pHidden then
        state.castAuras.intellect = nil
    end

    -- 3. Shield/Defensive self-buffs
    for _, pair in ipairs({ { "iceBarrier", "ICE_BARRIER" }, { "manaShield", "MANA_SHIELD" }, { "iceBlock", "ICE_BLOCK" } }) do
        local k, sk = pair[1], pair[2]
        local a = FindAura(pID, pName, SPELLS[sk].ids, SPELLS[sk].name)
        if a then
            if a.dur and a.dur > 0 then state.learnedDurs[k] = a.dur end
            state.castAuras[k] = { start = a.expires - a.dur, expires = a.expires, dur = a.dur, icon = a.icon or SpellIcon(sk), spellKey = sk }
        elseif not pHidden then
            state.castAuras[k] = nil
        end
    end

    -- 4. Timed Procs (Direct aura out of combat + Cooldown Manager in combat!)
    for _, pd in ipairs(PROCS_DEFS) do
        local prevUp = state.prevProcs[pd.key] == true
        local active, exp, dur, cnt, icon = false, 0, 0, 0, pd.icon
        local a = FindAura(pID, pName, pd.ids, pd.name)
        if a then
            active = true; exp = a.expires or 0; dur = a.dur or 0; cnt = a.count or 0; icon = a.icon or pd.icon
        elseif CM and pHidden then
            local cr = CM:ReadTrackedBuff(pd.name)
            if cr and cr.tracked and cr.active then
                active = true
                if cr.startTime and cr.duration and cr.duration > 0 then
                    dur = cr.duration; exp = cr.startTime + cr.duration
                end
                cnt = cr.stacks or 0
                icon = cr.icon or pd.icon
            end
        end
        if active then
            state.activeProcs[pd.key] = { expires = exp, dur = dur, count = cnt, icon = icon, color = pd.color, label = pd.name }
            if not prevUp then
                -- Fresh proc edge! Trigger elemental surge + Run Report metric!
                local side = (pd.key == "FINGERS_OF_FROST" or pd.key == "ICE_BLOCK" or pd.key == "ICE_BARRIER") and "LEFT"
                    or (pd.key == "HOT_STREAK" or pd.key == "HEATING_UP" or pd.key == "COMBUSTION") and "RIGHT"
                    or "BOTH"
                TriggerElementalSurge(pd.color, side, pd.key == "HOT_STREAK" and 1.25 or 0.95)
                if pd.metric and HUD.RunReport then HUD.RunReport:RecordMetric(pd.metric, 1) end
            end
        else
            state.activeProcs[pd.key] = nil
        end
        state.prevProcs[pd.key] = active
    end

    -- 5. Target debuffs (Improved Scorch / Fire Vulnerability, Winter's Chill)
    if IsHostileTarget() then
        local tID, tName = ScanUnitAurasSafe("target", "HARMFUL")
        local fv = FindAura(tID, tName, {22959}, "Fire Vulnerability")
        if fv then
            state.scorchStacks = fv.count > 0 and fv.count or 1
            state.scorchExp = fv.expires or 0
        else
            state.scorchStacks = 0; state.scorchExp = 0
        end
        local wc = FindAura(tID, tName, {12579}, "Winter's Chill")
        if wc then
            state.wcStacks = wc.count > 0 and wc.count or 1
            state.wcExp = wc.expires or 0
        else
            state.wcStacks = 0; state.wcExp = 0
        end
    else
        state.scorchStacks = 0; state.scorchExp = 0
        state.wcStacks = 0; state.wcExp = 0
    end
end

-- =========================================================================
-- Multi-Mage Polymorph & Frost Nova CC Tracking (ZERO CLEU!)
-- =========================================================================
local function DropOtherCasterPolyBars(casterGUID, casterUnit, keepKey)
    if not casterGUID and not casterUnit then return end
    for k, bar in pairs(state.ccBars) do
        if bar.group and k ~= keepKey then
            local same = (casterGUID and bar.casterGUID and bar.casterGUID == casterGUID)
                or (casterUnit and bar.casterUnit and bar.casterUnit == casterUnit)
            if same then state.ccBars[k] = nil end
        end
    end
end

local function StartGroupPolymorph(unit, spellID)
    local db = GetDB()
    if not db.showGroupPoly then return end
    if not unit or (not unit:find("^party%d+$") and not unit:find("^raid%d+$")) then return end
    if UnitIsUnit and C.SafeBool(UnitIsUnit(unit, "player")) then return end
    local now = GetTime()
    local targetUnit = unit .. "target"
    local tGUID = C.GetUnitGUIDSafe(targetUnit)
    local cGUID = C.GetUnitGUIDSafe(unit)
    local tName = C.GetUnitNameSafe(targetUnit)
    local cName = C.GetUnitNameSafe(unit)
    local dur = POLY_DURATIONS[spellID] or 50
    local key = tGUID and ("POLY_GRP:" .. tGUID) or ("POLY_GRP:cast:" .. (cGUID or unit))
    state.ccBars[key] = {
        kind = "POLYMORPH", group = true,
        spellID = spellID, icon = C.GetSpellTexture(spellID) or FALLBACK_ICONS.POLYMORPH,
        casterGUID = cGUID, casterUnit = unit, casterName = cName,
        targetGUID = tGUID, targetName = tName,
        start = now, dur = dur, expires = now + dur, seenAura = false, missingSince = nil, warned = false,
    }
    DropOtherCasterPolyBars(cGUID, unit, key)
    HUD:WakeUpdate()
end

local function StartOwnCCBar(kind, spellID)
    local now = GetTime()
    local tGUID = C.GetUnitGUIDSafe("target")
    local tName = C.GetUnitNameSafe("target")
    local cName = C.GetUnitNameSafe("player")
    local dur = (kind == "POLYMORPH") and (POLY_DURATIONS[spellID] or 50) or 8
    local key = (kind == "POLYMORPH" and "POLY_OWN:" or "NOVA_OWN:") .. (tGUID or ("cast:" .. now))
    if kind == "POLYMORPH" then
        -- Own Polymorph replaces any prior own Polymorph bar
        for k, b in pairs(state.ccBars) do
            if not b.group and b.kind == "POLYMORPH" then state.ccBars[k] = nil end
        end
    end
    state.ccBars[key] = {
        kind = kind, group = false,
        spellID = spellID, icon = C.GetSpellTexture(spellID) or FALLBACK_ICONS[kind],
        casterName = cName, targetGUID = tGUID, targetName = tName,
        start = now, dur = dur, expires = now + dur, seenAura = false, missingSince = nil, warned = false,
    }
    HUD:WakeUpdate()
end

local function ScanGroupAndOwnCC()
    local now = GetTime()
    -- Clear expired bars
    for k, bar in pairs(state.ccBars) do
        if (bar.expires or 0) <= now then state.ccBars[k] = nil end
    end
    local db = GetDB()
    local units = { "target", "focus", "mouseover" }
    local inGroup = IsInGroup and C.SafeBool(IsInGroup())
    if inGroup and db.showGroupPoly then
        if IsInRaid and C.SafeBool(IsInRaid()) then
            local cnt = GetNumGroupMembers and C.SafeNumber(GetNumGroupMembers()) or 0
            for i = 1, math.min(40, cnt) do units[#units + 1] = "raid" .. i .. "target" end
        else
            for i = 1, 4 do units[#units + 1] = "party" .. i .. "target" end
        end
    end
    -- Only scan nameplates while any bar is running or in a group with Poly panel visible
    local hasBars = next(state.ccBars) ~= nil
    if hasBars or (inGroup and db.showPolyPanel and db.showGroupPoly) then
        for i = 1, 40 do units[#units + 1] = "nameplate" .. i end
    end

    local seenGUID = {}
    for _, u in ipairs(units) do
        if UnitExists and UnitExists(u) then
            local guid = C.GetUnitGUIDSafe(u)
            if guid and not seenGUID[guid] then
                seenGUID[guid] = true
                local dead = UnitIsDead and C.SafeBool(UnitIsDead(u))
                local byID, byName, hidden = ScanUnitAurasSafe(u, "HARMFUL")
                local tName = C.GetUnitNameSafe(u)
                local foundPoly = nil
                for id, a in pairs(byID) do
                    if IsPolymorphAura(id, a.name) then foundPoly = a; break end
                end
                if not foundPoly then
                    for nm, a in pairs(byName) do
                        if IsPolymorphAura(a.spellID, nm) then foundPoly = a; break end
                    end
                end
                if foundPoly then
                    local src = foundPoly.source
                    local isMine = src and UnitIsUnit and C.SafeBool(UnitIsUnit(src, "player"))
                    local key = isMine and ("POLY_OWN:" .. guid) or ("POLY_GRP:" .. guid)
                    if isMine or db.showGroupPoly then
                        local bar = state.ccBars[key]
                        local cGUID = src and C.GetUnitGUIDSafe(src) or nil
                        if not isMine and cGUID and state.ccBars["POLY_GRP:cast:" .. cGUID] then
                            bar = bar or state.ccBars["POLY_GRP:cast:" .. cGUID]
                            state.ccBars["POLY_GRP:cast:" .. cGUID] = nil
                        end
                        if not bar then
                            local dur = (foundPoly.dur and foundPoly.dur > 0) and foundPoly.dur or (POLY_DURATIONS[foundPoly.spellID] or 50)
                            bar = { kind = "POLYMORPH", group = not isMine, start = now, dur = dur, expires = now + dur, warned = false }
                            state.ccBars[key] = bar
                        end
                        bar.spellID = foundPoly.spellID or bar.spellID
                        bar.icon = foundPoly.icon or bar.icon or FALLBACK_ICONS.POLYMORPH
                        bar.targetGUID = guid
                        bar.targetName = tName or bar.targetName
                        bar.casterGUID = cGUID or bar.casterGUID
                        if src then
                            bar.casterUnit = src
                            bar.casterName = C.GetUnitNameSafe(src) or bar.casterName
                        end
                        bar.seenAura = true
                        bar.missingSince = nil
                        if foundPoly.expires and foundPoly.expires > now then
                            bar.expires = foundPoly.expires
                            if foundPoly.dur and foundPoly.dur > 0 then bar.dur = foundPoly.dur end
                            bar.start = bar.expires - bar.dur
                        end
                        if not isMine then DropOtherCasterPolyBars(bar.casterGUID, bar.casterUnit, key) end
                    end
                else
                    -- Close broken/dead Polymorph bars cleanly (grace 1.0s)
                    for _, prefix in ipairs({ "POLY_OWN:", "POLY_GRP:" }) do
                        local bar = state.ccBars[prefix .. guid]
                        if bar then
                            if dead then
                                state.ccBars[prefix .. guid] = nil
                            elseif bar.seenAura and not hidden and (now - (bar.start or now)) > 1.0 then
                                state.ccBars[prefix .. guid] = nil
                            elseif not bar.seenAura and not hidden then
                                bar.missingSince = bar.missingSince or now
                            end
                        end
                    end
                end
            end
        end
    end

    -- Optional sound warning when a Polymorph is about to break
    if db.polySound and db.showPolyPanel then
        local warnSec = db.ccWarnSec or 8
        for _, bar in pairs(state.ccBars) do
            if bar.kind == "POLYMORPH" and not bar.warned and bar.expires then
                local left = bar.expires - now
                if left > 0 and left <= warnSec and (bar.dur or 0) >= warnSec + 2 then
                    bar.warned = true
                    C.PlayAlertSound((SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959)
                end
            end
        end
    end
end

local function TargetIsFrozen()
    local guid = C.GetUnitGUIDSafe("target")
    if guid then
        local now = GetTime()
        for _, bar in pairs(state.ccBars) do
            if bar.kind == "FROST_NOVA" and bar.targetGUID == guid and (bar.expires or 0) > now then
                return true
            end
        end
    end
    local tID, tName = ScanUnitAurasSafe("target", "HARMFUL")
    return FindAura(tID, tName, SPELLS.FROST_NOVA.ids, "Frost Nova") ~= nil
end

-- =========================================================================
-- Spec Priority & Hardcore Survival Escape Logic (Display-Only!)
-- =========================================================================
local function BuildPriorityList()
    local db = GetDB()
    local list = {}
    local function Add(key, reason)
        if not IsKnown(key) then return end
        local sp = SPELLS[key]
        -- Escape Reserve check in combat
        if sp and sp.offensive and not sp.reserveExempt and HUD.inCombat and (not state.manaSecret) then
            local afterPct = ((state.manaCur - SpellCost(key)) / math.max(1, state.manaMax)) * 100
            if SpellCost(key) > 0 and afterPct < (db.resReserve or 0) then
                return
            end
        end
        list[#list + 1] = { key = key, reason = reason }
    end

    if C.HasPlayerDebuffType("Curse") then Add("REMOVE_LESSER_CURSE", "dispel") end
    local hostile = IsHostileTarget() or HUD.testMode
    if hostile then
        if db.interruptHint and TargetIsCasting() then Add("COUNTERSPELL", "interrupt") end
        if HUD.inCombat and (not state.manaSecret) and state.manaPct < (db.resLow or 20) and db.evocationHint then
            if IsSpellReady("EVOCATION") then Add("EVOCATION", "low mana") end
        end
        local close = db.closeRangeHint and TargetIsClose()
        if state.spec == "Frost" then
            if HUD.inCombat and not GetCastAura("iceBarrier") and IsSpellReady("ICE_BARRIER") then Add("ICE_BARRIER", "shield") end
            if state.activeProcs.FINGERS_OF_FROST or TargetIsFrozen() then Add("ICE_LANCE", "frozen") end
            if close then
                if IsSpellReady("FROST_NOVA") then Add("FROST_NOVA", "close") end
                if IsSpellReady("CONE_OF_COLD") then Add("CONE_OF_COLD", "close") end
            end
            Add("FROSTBOLT", nil)
            Add("FIRE_BLAST", "instant")
        elseif state.spec == "Fire" then
            if HUD.inCombat and IsSpellReady("COMBUSTION") then Add("COMBUSTION", "burst") end
            if state.activeProcs.HOT_STREAK then Add("PYROBLAST", "hot streak") end
            if not HUD.inCombat then Add("PYROBLAST", "opener") end
            if C.HasTalentByName("Improved Scorch") and (state.scorchStacks < 5 or (state.scorchExp - GetTime()) < 6) then
                Add("SCORCH", "vulnerability")
            end
            if close then
                if IsSpellReady("BLAST_WAVE") then Add("BLAST_WAVE", "close") end
                if IsSpellReady("FROST_NOVA") then Add("FROST_NOVA", "close") end
            end
            if IsSpellReady("FIRE_BLAST") then Add("FIRE_BLAST", "instant") end
            Add("FIREBALL", nil)
            Add("FROSTFIRE_BOLT", nil)
        else -- Arcane
            if HUD.inCombat then
                if IsSpellReady("ARCANE_POWER") then Add("ARCANE_POWER", "burst") end
                if IsSpellReady("PRESENCE_OF_MIND") then Add("PRESENCE_OF_MIND", "burst") end
            end
            if state.activeProcs.CLEARCASTING or state.activeProcs.MISSILE_BARRAGE then
                Add("ARCANE_MISSILES", "proc")
            end
            Add("ARCANE_BLAST", nil)
            if close and IsSpellReady("FROST_NOVA") then Add("FROST_NOVA", "close") end
            Add("ARCANE_MISSILES", nil)
            Add("FROSTBOLT", nil)
        end
    elseif not HUD.inCombat and db.buffReminders then
        if not GetCastAura("armor") then Add(GetPreferredArmor(), "") end
        if not GetCastAura("intellect") then Add("ARCANE_INTELLECT", "intellect") end
    end
    return list
end

local function GetSurvivalEscape()
    if state.survivalPreview then
        return "FROST_NOVA", "FROST NOVA + BLINK", FALLBACK_ICONS.FROST_NOVA
    end
    local db = GetDB()
    if not db.showSurvival or not HUD.inCombat then return nil end
    if not UnitHealth or not UnitHealthMax then return nil end
    local hp = C.SafeNumber(UnitHealth("player"))
    local hpMax = C.SafeNumber(UnitHealthMax("player"))
    if not hp or not hpMax or hpMax <= 0 then return nil end
    local pct = (hp / hpMax) * 100
    if pct > (db.escapeHpPct or 40) then return nil end

    for _, key in ipairs(ESCAPE_ORDER) do
        if IsSpellReady(key) then
            local skip = false
            if (key == "POLYMORPH" or key == "FROST_NOVA") and not IsHostileTarget() then skip = true end
            if key == "FROST_NOVA" and not TargetIsClose() then skip = true end
            if key == "ICE_BARRIER" and GetCastAura("iceBarrier") then skip = true end
            if key == "MANA_SHIELD" and GetCastAura("manaShield") then skip = true end
            if not skip then
                local label = SPELLS[key].name:upper()
                if key == "FROST_NOVA" and IsSpellReady("BLINK") then label = "FROST NOVA + BLINK"
                elseif key == "ICE_BLOCK" and IsSpellReady("COLD_SNAP") then label = "ICE BLOCK (+ COLD SNAP)" end
                return key, label, SpellIcon(key)
            end
        end
    end
    return nil
end

-- =========================================================================
-- UI Frame Helpers
-- =========================================================================
local function CreateCrystalTile(parent, size)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(size, size)

    local glow = f:CreateTexture(nil, "BACKGROUND")
    glow:SetTexture(HUD.MEDIA_PATH .. "SleekSpark")
    glow:SetBlendMode("ADD")
    glow:SetSize(size * 1.9, size * 1.9)
    glow:SetPoint("CENTER")
    glow:SetAlpha(0)
    f.glow = glow

    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", -2, 2)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.icon = icon

    local ring = f:CreateTexture(nil, "OVERLAY", nil, 2)
    ring:SetTexture(MAGE_RING)
    ring:SetPoint("TOPLEFT", -3, 3)
    ring:SetPoint("BOTTOMRIGHT", 3, -3)
    ring:SetVertexColor(THEME.arcane[1], THEME.arcane[2], THEME.arcane[3], 0.92)
    f.ring = ring

    local cd = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
    cd:SetPoint("TOPLEFT", 2, -2)
    cd:SetPoint("BOTTOMRIGHT", -2, 2)
    cd:SetDrawEdge(false)
    if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
    f.cd = cd

    local num = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    num:SetPoint("BOTTOMRIGHT", -2, 2)
    num:SetShadowOffset(1, -1)
    num:SetShadowColor(0, 0, 0, 1)
    f.num = num

    local keyText = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    keyText:SetPoint("TOPLEFT", 2, -2)
    keyText:SetTextColor(1, 0.94, 0.65)
    keyText:SetShadowOffset(1, -1)
    keyText:SetShadowColor(0, 0, 0, 1)
    f.keyText = keyText

    local tag = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    tag:SetPoint("TOP", f, "BOTTOM", 0, -2)
    tag:SetShadowOffset(1, -1)
    tag:SetShadowColor(0, 0, 0, 1)
    f.tag = tag
    if HUD.AttachIconTooltip then
        HUD:AttachIconTooltip(f, function(self) return self._tipInfo end)
    end

    return f
end

-- =========================================================================
-- Group Buffs Summary (OOC Clickable Secure Panel)
-- =========================================================================
local function GetGroupUnits()
    local units = { "player" }
    if IsInRaid and C.SafeBool(IsInRaid()) then
        units = {}
        local cnt = GetNumGroupMembers and C.SafeNumber(GetNumGroupMembers()) or 0
        for i = 1, math.min(40, cnt) do units[#units + 1] = "raid" .. i end
    elseif IsInGroup and C.SafeBool(IsInGroup()) then
        local cnt = GetNumGroupMembers and C.SafeNumber(GetNumGroupMembers()) or 0
        for i = 1, math.min(4, math.max(0, cnt - 1)) do units[#units + 1] = "party" .. i end
    end
    return units
end

local function BuildGroupBuffSummary()
    local now = GetTime()
    local map = {}
    for _, u in ipairs(GetGroupUnits()) do
        if UnitExists and UnitExists(u) then
            local conn = (UnitIsConnected and C.SafeBool(UnitIsConnected(u)))
            if conn ~= false then
                local _, cls = UnitClass(u)
                if type(cls) == "string" and not C.IsSecret(cls) then
                    local row = map[cls]
                    if not row then
                        row = { class = cls, count = 0, intMissing = 0, intMin = nil, magicCount = 0, magicMin = nil, firstUnit = u, firstNoInt = nil, firstNoMagic = nil }
                        map[cls] = row
                    end
                    row.count = row.count + 1
                    local bID, bName = ScanUnitAurasSafe(u, "HELPFUL")
                    local ia = FindAura(bID, bName, INTELLECT_IDS, "Arcane Intellect") or bName["Arcane Brilliance"]
                    if ia then
                        if ia.expires and ia.expires > now then
                            local l = ia.expires - now
                            if not row.intMin or l < row.intMin then row.intMin = l end
                        end
                    else
                        row.intMissing = row.intMissing + 1
                        row.firstNoInt = row.firstNoInt or u
                    end
                    local ma = FindAura(bID, bName, MAGIC_IDS, "Amplify Magic") or bName["Dampen Magic"]
                    if ma then
                        row.magicCount = row.magicCount + 1
                        if ma.expires and ma.expires > now then
                            local l = ma.expires - now
                            if not row.magicMin or l < row.magicMin then row.magicMin = l end
                        end
                    else
                        row.firstNoMagic = row.firstNoMagic or u
                    end
                end
            end
        end
    end
    local out = {}
    for _, cls in ipairs(CLASS_ORDER) do
        if map[cls] then out[#out + 1] = map[cls] end
    end
    return out
end

local function HighestKnownSpellName(ids, fallback)
    for i = #ids, 1, -1 do
        if C.IsSpellIDKnown(ids[i]) then
            return SpellNameByID(ids[i]) or fallback
        end
    end
    return SpellNameByID(ids[1]) or fallback
end

function M:RefreshGroupBuffsPanel()
    local panel = self.groupPanel
    if not panel then return end
    if InCombatLockdown() then return end -- Strictly OOC-only (auto-hidden via RegisterStateDriver!)
    local db = GetDB()
    local inGrp = IsInGroup and C.SafeBool(IsInGroup())
    local show = (db.showGroupBuffs ~= false) and (inGrp or state.groupPreview or state.editShown)
    if not show then
        for i = 1, 9 do panel.rows[i]:Hide() end
        panel:SetHeight(24)
        panel:Hide()
        return
    end
    panel:Show()

    local rows = (inGrp and BuildGroupBuffSummary()) or {
        { class = "WARRIOR", count = 2, intMissing = 0, firstUnit = "player" },
        { class = "PRIEST",  count = 1, intMissing = 1, magicCount = 1, magicMin = 420, firstUnit = "player", firstNoInt = "player" },
        { class = "MAGE",    count = 1, intMissing = 0, intMin = 1520, magicCount = 0, firstUnit = "player" },
    }
    local intName = SpellNameByID(1459) or "Arcane Intellect"
    local brilName = IsKnown("ARCANE_BRILLIANCE") and (SpellNameByID(23028) or "Arcane Brilliance") or intName
    local ampName = HighestKnownSpellName(AMPLIFY_IDS, "Amplify Magic")
    local dmpName = HighestKnownSpellName(DAMPEN_IDS, "Dampen Magic")

    local count = math.min(9, #rows)
    for i = 1, 9 do
        local rf = panel.rows[i]
        local d = rows[i]
        if d then
            local cc = (RAID_CLASS_COLORS and RAID_CLASS_COLORS[d.class]) or { r = 1, g = 1, b = 1 }
            local loc = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[d.class]) or d.class
            rf.cls:SetText(string.format("%s x%d", loc, d.count))
            rf.cls:SetTextColor(cc.r, cc.g, cc.b)
            if d.intMissing > 0 then
                rf.intBtn.txt:SetText(string.format("|cffff5555MISS %d|r", d.intMissing))
            elseif d.intMin then
                rf.intBtn.txt:SetText((d.intMin < 120 and "|cffffd040" or "|cff55ff88") .. FormatShortTime(d.intMin) .. "|r")
            else
                rf.intBtn.txt:SetText("|cff55ff88OK|r")
            end
            if (d.magicCount or 0) > 0 then
                rf.magBtn.txt:SetText(string.format("|cff9ecbff%d/%d|r", d.magicCount, d.count))
            else
                rf.magBtn.txt:SetText("|cff888888-|r")
            end
            local intU = d.firstNoInt or d.firstUnit or "player"
            local magU = d.firstNoMagic or d.firstUnit or "player"
            rf.intBtn:SetAttribute("type1", "macro")
            rf.intBtn:SetAttribute("type2", "macro")
            rf.intBtn:SetAttribute("macrotext1", string.format("/cast [@%s,help,nodead] %s", intU, intName))
            rf.intBtn:SetAttribute("macrotext2", string.format("/cast [@%s,help,nodead] %s", intU, brilName))
            rf.magBtn:SetAttribute("type1", "macro")
            rf.magBtn:SetAttribute("type2", "macro")
            rf.magBtn:SetAttribute("macrotext1", string.format("/cast [@%s,help,nodead] %s", magU, ampName))
            rf.magBtn:SetAttribute("macrotext2", string.format("/cast [@%s,help,nodead] %s", magU, dmpName))
            rf:Show()
        else
            rf:Hide()
        end
    end
    panel:SetHeight(24 + math.max(1, count) * 20 + 6)
end

-- =========================================================================
-- Init & Build UI
-- =========================================================================
function M:Init(parentAnchor)
    self.anchor = parentAnchor
    RefreshKnownSpells()
    RefreshReagents()
    state.spec = SD.GetEffectiveSpec()

    local root = CreateFrame("Frame", "JimJimHUDMageRoot", parentAnchor)
    root:SetAllPoints(parentAnchor)
    self.root = root

    -- 1. Bespoke Dual-Elemental Edge-Aligned Artwork (Frost Left / Fire Right + Additive Burst!)
    self.artLeft = root:CreateTexture(nil, "BACKGROUND", nil, -4)
    self.artLeft:SetTexture(HUD.MEDIA_PATH .. "Mage\\MageArcaneLeft")
    self.artRight = root:CreateTexture(nil, "BACKGROUND", nil, -4)
    self.artRight:SetTexture(HUD.MEDIA_PATH .. "Mage\\MageArcaneRight")
    self.burstLeft = root:CreateTexture(nil, "BACKGROUND", nil, -3)
    self.burstLeft:SetTexture(HUD.MEDIA_PATH .. "Mage\\MageBurstLeft")
    self.burstLeft:SetBlendMode("ADD")
    self.burstLeft:SetAlpha(0)
    self.burstRight = root:CreateTexture(nil, "BACKGROUND", nil, -3)
    self.burstRight:SetTexture(HUD.MEDIA_PATH .. "Mage\\MageBurstRight")
    self.burstRight:SetBlendMode("ADD")
    self.burstRight:SetAlpha(0)

    -- 2. Left Curved Mana Arc (Secret-Safe Native StatusBar + Threshold Ticks!)
    self.manaArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDMageManaArc",
        side = "LEFT",
        radius = 155,
        thickness = 15,
        segments = 64,
        trackColor = THEME.trackDark,
        trimColor = THEME.trimArcane,
        fillColor = THEME.manaNorm,
        fillColorEnd = THEME.manaHigh,
    })
    self.manaArc:EnableNativeStatusBar()
    -- Visual threshold notch ticks on Mana arc (Low / Reserve / Ready)
    self.manaTicks = {}
    for i = 1, 3 do
        local tk = self.manaArc:CreateTexture(nil, "OVERLAY", nil, 4)
        tk:SetColorTexture(1, 1, 1, 0.90)
        tk:SetSize(20, 2.2)
        self.manaTicks[i] = tk
    end

    -- 3. Right Curved Cast / Shield Arc + Thin Inner Racial Arc
    self.castArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDMageCastArc",
        side = "RIGHT",
        radius = 155,
        thickness = 15,
        segments = 64,
        trackColor = THEME.trackDark,
        trimColor = THEME.trimArcane,
        fillColor = THEME.arcane,
        fillColorEnd = THEME.frost,
    })
    self.racialArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDMageRacialArc",
        side = "RIGHT",
        radius = 136,
        thickness = 5,
        segments = 36,
        showBackdrop = false,
        showSpark = false,
        fillColor = THEME.arcaneGlow,
    })

    -- 4. Status Row (Armor / Int / Ice Barrier / Mana Gem / Evocation + Reagent alert)
    local statusFrame = CreateFrame("Frame", "JimJimHUDMageStatus", UIParent)
    statusFrame:SetSize(196, 36)
    statusFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -138)
    statusFrame.tiles = {}
    for i = 1, 5 do
        local tile = CreateCrystalTile(statusFrame, 32)
        tile:SetPoint("LEFT", (i - 1) * 38, 0)
        statusFrame.tiles[i] = tile
    end
    statusFrame.reagentText = statusFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    statusFrame.reagentText:SetPoint("LEFT", statusFrame.tiles[5], "RIGHT", 6, 0)
    self.statusFrame = statusFrame

    -- 5. Spec Priority Row (display-only, 4 icons)
    local prioFrame = CreateFrame("Frame", "JimJimHUDMagePriority", UIParent)
    prioFrame:SetSize(172, 48)
    prioFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 148)
    prioFrame.tiles = {}
    for i = 1, 4 do
        local sz = (i == 1) and 40 or 32
        local tile = CreateCrystalTile(prioFrame, sz)
        if i == 1 then
            tile:SetPoint("LEFT", 0, 0)
        else
            tile:SetPoint("LEFT", prioFrame.tiles[i - 1], "RIGHT", 6, 0)
        end
        prioFrame.tiles[i] = tile
    end
    self.prioFrame = prioFrame

    -- 6. Timed Procs & Target Debuffs Row (up to 6 icons)
    local procFrame = CreateFrame("Frame", "JimJimHUDMageProcs", UIParent)
    procFrame:SetSize(224, 42)
    procFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 96)
    procFrame.tiles = {}
    for i = 1, 6 do
        local tile = CreateCrystalTile(procFrame, 32)
        tile:SetPoint("LEFT", (i - 1) * 37, 0)
        tile:Hide()
        procFrame.tiles[i] = tile
    end
    self.procFrame = procFrame

    -- 7. Cooldown Row (up to 8 icons)
    local cdFrame = CreateFrame("Frame", "JimJimHUDMageCooldowns", UIParent)
    cdFrame:SetSize(268, 36)
    cdFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -182)
    cdFrame.tiles = {}
    for i = 1, 8 do
        local tile = CreateCrystalTile(cdFrame, 29)
        tile:SetPoint("LEFT", (i - 1) * 33, 0)
        tile:Hide()
        cdFrame.tiles[i] = tile
    end
    self.cdFrame = cdFrame

    -- 8. Hardcore Survival Escape Banner & Contextual Notice
    local survFrame = CreateFrame("Frame", "JimJimHUDMageSurvival", UIParent, C.BACKDROP_TEMPLATE)
    survFrame:SetSize(260, 32)
    survFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -96)
    if survFrame.SetBackdrop then
        survFrame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        survFrame:SetBackdropColor(0.14, 0.03, 0.06, 0.88)
        survFrame:SetBackdropBorderColor(0.96, 0.28, 0.24, 0.95)
    end
    survFrame.icon = survFrame:CreateTexture(nil, "ARTWORK")
    survFrame.icon:SetSize(22, 22)
    survFrame.icon:SetPoint("LEFT", 6, 0)
    survFrame.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    survFrame.text = survFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    survFrame.text:SetPoint("LEFT", survFrame.icon, "RIGHT", 6, 0)
    survFrame.text:SetPoint("RIGHT", -6, 0)
    survFrame.text:SetJustifyH("CENTER")
    survFrame:Hide()
    self.survFrame = survFrame

    -- 9. Multi-Mage Polymorph & Frost Nova Panel (zero secure buttons — runs in combat!)
    local polyPanel = CreateFrame("Frame", "JimJimHUDMagePolyPanel", UIParent, C.BACKDROP_TEMPLATE)
    polyPanel:SetSize(264, 48)
    polyPanel:SetPoint("CENTER", UIParent, "CENTER", -320, -140)
    polyPanel:SetClampedToScreen(true)
    if polyPanel.SetBackdrop then
        polyPanel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        polyPanel:SetBackdropColor(0.04, 0.03, 0.08, 0.82)
        polyPanel:SetBackdropBorderColor(0.68, 0.44, 0.92, 0.90)
    end
    polyPanel.title = polyPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    polyPanel.title:SetPoint("TOPLEFT", 8, -5)
    polyPanel.title:SetText("POLYMORPHS & CC")
    polyPanel.title:SetTextColor(THEME.poly[1], THEME.poly[2], THEME.poly[3])
    polyPanel.count = polyPanel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    polyPanel.count:SetPoint("TOPRIGHT", -8, -5)
    polyPanel.rows = {}
    for i = 1, 10 do
        local row = CreateFrame("Frame", nil, polyPanel)
        row:SetSize(252, 18)
        row:SetPoint("TOPLEFT", 6, -21 - (i - 1) * 19)
        row.bar = CreateFrame("StatusBar", nil, row)
        row.bar:SetAllPoints()
        row.bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        row.bar:SetMinMaxValues(0, 1)
        row.icon = row.bar:CreateTexture(nil, "OVERLAY")
        row.icon:SetSize(16, 16)
        row.icon:SetPoint("LEFT", 1, 0)
        row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        row.label = row.bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.label:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
        row.label:SetWidth(182)
        row.label:SetJustifyH("LEFT")
        row.label:SetWordWrap(false)
        row.time = row.bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.time:SetPoint("RIGHT", -3, 0)
        row:Hide()
        polyPanel.rows[i] = row
    end
    polyPanel:Hide()
    self.polyPanel = polyPanel

    -- 10. Clickable OOC Group Buffs Panel (SecureHandlerStateTemplate auto-hides in combat!)
    local grpPanel = CreateFrame("Frame", "JimJimHUDMageGroupBuffs", UIParent, "SecureHandlerStateTemplate," .. (C.BACKDROP_TEMPLATE or ""))
    grpPanel:SetSize(248, 24)
    grpPanel:SetPoint("CENTER", UIParent, "CENTER", -320, 40)
    grpPanel:SetClampedToScreen(true)
    if grpPanel.SetBackdrop then
        grpPanel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        grpPanel:SetBackdropColor(0.03, 0.03, 0.07, 0.84)
        grpPanel:SetBackdropBorderColor(0.50, 0.44, 0.86, 0.88)
    end
    if RegisterStateDriver then
        RegisterStateDriver(grpPanel, "visibility", "[combat] hide; show")
    end
    grpPanel.title = grpPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    grpPanel.title:SetPoint("TOPLEFT", 8, -5)
    grpPanel.title:SetText("GROUP BUFFS")
    grpPanel.title:SetTextColor(THEME.arcaneGlow[1], THEME.arcaneGlow[2], THEME.arcaneGlow[3])
    grpPanel.hInt = grpPanel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    grpPanel.hInt:SetPoint("TOPLEFT", 122, -5)
    grpPanel.hInt:SetText("INT")
    grpPanel.hMag = grpPanel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    grpPanel.hMag:SetPoint("TOPLEFT", 184, -5)
    grpPanel.hMag:SetText("MAGIC")
    grpPanel.rows = {}
    local btnTpl = "SecureActionButtonTemplate" .. (C.BACKDROP_TEMPLATE and ("," .. C.BACKDROP_TEMPLATE) or "")
    for i = 1, 9 do
        local rf = CreateFrame("Frame", nil, grpPanel)
        rf:SetSize(236, 18)
        rf:SetPoint("TOPLEFT", 6, -22 - (i - 1) * 20)
        rf.cls = rf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        rf.cls:SetPoint("LEFT", 2, 0)
        rf.cls:SetWidth(108)
        rf.cls:SetJustifyH("LEFT")
        rf.cls:SetWordWrap(false)

        local function MakeCell(xOff)
            local b = CreateFrame("Button", nil, rf, btnTpl)
            b:SetSize(56, 16)
            b:SetPoint("LEFT", xOff, 0)
            b:RegisterForClicks("AnyUp", "AnyDown")
            if b.SetBackdrop then
                b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
                b:SetBackdropColor(0.08, 0.06, 0.14, 0.90)
                b:SetBackdropBorderColor(0.42, 0.36, 0.62, 0.95)
            end
            b.txt = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            b.txt:SetPoint("CENTER")
            return b
        end
        rf.intBtn = MakeCell(114)
        rf.magBtn = MakeCell(176)
        rf:Hide()
        grpPanel.rows[i] = rf
    end
    self.groupPanel = grpPanel

    -- Register all movable elements in Edit Mode
    if EM then
        local function Reg(id, fr, lbl, dx, dy, tab)
            EM:RegisterElement(id, {
                frame = fr, label = lbl,
                getDefaultPos = function() return dx, dy end,
                settingsTab = tab,
                onEditToggle = function(active)
                    state.editShown = active
                    if active then fr:Show() end
                    M:RefreshGroupBuffsPanel()
                end,
            })
        end
        Reg("mage_status",     statusFrame, "Mage Status Row",          0,   -138, "mage_core")
        Reg("mage_priority",   prioFrame,   "Mage Priority Row",        0,    148, "mage_spec")
        Reg("mage_procs",      procFrame,   "Mage Procs & Debuffs",     0,     96, "mage_spec")
        Reg("mage_cooldowns",  cdFrame,     "Mage Cooldowns",           0,   -182, "mage_cd")
        Reg("mage_survival",   survFrame,   "Mage Survival / Notice",   0,    -96, "mage_core")
        Reg("mage_polypanel",  polyPanel,   "Polymorph & CC Panel",  -320,   -140, "mage_poly")
        Reg("mage_groupbuffs", grpPanel,    "Group Buffs Panel",     -320,     40, "mage_group")
    end

    -- Event Frame (ZERO CLEU!)
    local ev = CreateFrame("Frame")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_DELAYED", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_UPDATE", "player")
    ev:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
    ev:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
    ev:RegisterUnitEvent("UNIT_AURA", "player")
    ev:RegisterEvent("PLAYER_TARGET_CHANGED")
    ev:RegisterEvent("BAG_UPDATE_DELAYED")
    ev:RegisterEvent("GROUP_ROSTER_UPDATE")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_COMBAT", "player")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_COMBAT", "target")

    ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
        if event == "UNIT_COMBAT" then
            if arg1 == "player" and not C.IsSecret(arg2) and arg2 == "WOUND" then
                state.lastMeleeHit = GetTime()
            end
        elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_DELAYED" or event == "UNIT_SPELLCAST_CHANNEL_START" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
            local isCh = event:find("CHANNEL") ~= nil
            local fn = isCh and UnitChannelInfo or UnitCastingInfo
            if fn then
                local ok, nm, _, _, sMS, eMS = pcall(fn, "player")
                if ok and not C.IsSecret(sMS) and not C.IsSecret(eMS) then
                    local s = C.SafeNumber(sMS)
                    local e = C.SafeNumber(eMS)
                    if s and e and e > s then
                        state.casting = true
                        state.castIsChannel = isCh
                        state.castStart = s / 1000
                        state.castEnd = e / 1000
                        state.castName = C.SafeString(nm) or ""
                        local lname = state.castName:lower()
                        state.castSchool = (lname:find("frost") or lname:find("blizzard") or lname:find("cone")) and "frost"
                            or (lname:find("fire") or lname:find("pyro") or lname:find("scorch") or lname:find("flame")) and "fire"
                            or "arcane"
                        HUD:SetCasting(true)
                    end
                end
            end
        elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_CHANNEL_STOP" then
            state.casting = false
            HUD:SetCasting(false)
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            local sid = C.SafeNumber(arg3)
            local unit = C.SafeString(arg1)
            if unit and (unit:find("^party%d+$") or unit:find("^raid%d+$")) and sid then
                if POLY_IDS[sid] or IsPolymorphAura(sid, SpellNameByID(sid)) then
                    StartGroupPolymorph(unit, sid)
                end
                return
            end
            if unit ~= "player" or not sid then return end
            -- Own spell cast tracking (zero CLEU!)
            if POLY_IDS[sid] then
                StartOwnCCBar("POLYMORPH", sid)
                TriggerElementalSurge(THEME.poly, "BOTH", 0.95)
                if HUD.RunReport then HUD.RunReport:RecordMetric("polyCast", 1) end
            elseif NOVA_IDS[sid] then
                StartOwnCCBar("FROST_NOVA", sid)
                TriggerElementalSurge(THEME.frostBright, "LEFT", 1.0)
                if HUD.RunReport then HUD.RunReport:RecordMetric("novaCast", 1) end
            end
            for key, def in pairs(SPELLS) do
                local matched = false
                if def.ids then
                    for _, id in ipairs(def.ids) do if id == sid then matched = true; break end end
                end
                if matched then
                    if def.cd then state.castCooldowns[key] = GetTime() + def.cd end
                    if key == "MAGE_ARMOR" or key == "ICE_ARMOR" or key == "FROST_ARMOR" then RecordCastAura("armor", key)
                    elseif key == "ARCANE_INTELLECT" or key == "ARCANE_BRILLIANCE" then RecordCastAura("intellect", key)
                    elseif key == "ICE_BARRIER" then RecordCastAura("iceBarrier", key); TriggerElementalSurge(THEME.frost, "LEFT", 1.0)
                    elseif key == "MANA_SHIELD" then RecordCastAura("manaShield", key)
                    elseif key == "ICE_BLOCK" then RecordCastAura("iceBlock", key); TriggerElementalSurge(THEME.frostBright, "BOTH", 1.25)
                    elseif key == "COUNTERSPELL" then TriggerElementalSurge(THEME.arcane, "BOTH", 0.8); if HUD.RunReport then HUD.RunReport:RecordMetric("interrupts", 1) end
                    elseif key == "REMOVE_LESSER_CURSE" then if HUD.RunReport then HUD.RunReport:RecordMetric("decurseUsed", 1) end
                    elseif key == "EVOCATION" then if HUD.RunReport then HUD.RunReport:RecordMetric("evocationUsed", 1) end
                    elseif key == "COMBUSTION" then TriggerElementalSurge(THEME.fireHot, "RIGHT", 1.2)
                    elseif key == "ARCANE_POWER" or key == "PRESENCE_OF_MIND" then TriggerElementalSurge(THEME.arcaneGlow, "BOTH", 1.1) end
                    break
                end
            end
            for _, mi in ipairs(MANA_GEMS) do
                if sid == mi and HUD.RunReport then HUD.RunReport:RecordMetric("manaGemUsed", 1) end
            end
            HUD:WakeUpdate()
        elseif event == "BAG_UPDATE_DELAYED" then
            RefreshReagents()
        elseif event == "GROUP_ROSTER_UPDATE" then
            M:RefreshGroupBuffsPanel()
        elseif event == "UNIT_AURA" or event == "PLAYER_TARGET_CHANGED" or event == "UNIT_POWER_UPDATE" then
            HUD:WakeUpdate()
        end
    end)

    self:ApplyLayout()
    self:RefreshGroupBuffsPanel()
end

-- =========================================================================
-- Layout & Visual Application
-- =========================================================================
function M:ApplyLayout()
    if not self.root then return end
    local db = GetDB()
    local R = JimJimHUDDB.arcRadius or 155
    local sc = R / 155.0
    local off = 105 * sc

    -- Edge-aligned dual-elemental artwork
    local showArt = (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false)
    self.artLeft:SetShown(showArt)
    self.artRight:SetShown(showArt)
    self.burstLeft:SetShown(showArt)
    self.burstRight:SetShown(showArt)
    if showArt then
        self.artLeft:SetSize(256 * sc, 512 * sc); self.artLeft:ClearAllPoints(); self.artLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
        self.artRight:SetSize(256 * sc, 512 * sc); self.artRight:ClearAllPoints(); self.artRight:SetPoint("LEFT", self.root, "CENTER", off, 0)
        self.burstLeft:SetSize(256 * sc, 512 * sc); self.burstLeft:ClearAllPoints(); self.burstLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
        self.burstRight:SetSize(256 * sc, 512 * sc); self.burstRight:ClearAllPoints(); self.burstRight:SetPoint("LEFT", self.root, "CENTER", off, 0)
    end

    self.manaArc:SetGeometry(R, 15)
    self.manaArc:SetShown(db.showManaArc ~= false)
    self.castArc:SetGeometry(R, 15)
    self.castArc:SetShown(db.showCastArc ~= false)
    self.racialArc:SetGeometry(math.max(96, R - 19), 5)

    -- Position Mana threshold notch ticks (Low / Reserve / Ready)
    local marks = { { pct = (db.resLow or 20) / 100, c = THEME.danger }, { pct = (db.resReserve or 20) / 100, c = THEME.warn }, { pct = (db.resHigh or 60) / 100, c = THEME.frostBright } }
    for i, mk in ipairs(marks) do
        local tk = self.manaTicks[i]
        local rad = self.manaArc.AngleForT(math.max(0.03, math.min(0.97, mk.pct)))
        tk:ClearAllPoints()
        tk:SetPoint("CENTER", self.manaArc, "CENTER", R * math.cos(rad), R * math.sin(rad))
        tk:SetRotation(rad)
        tk:SetColorTexture(mk.c[1], mk.c[2], mk.c[3], 0.90)
        tk:SetShown(db.showManaArc ~= false)
    end

    self.statusFrame:SetShown(db.showStatusRow ~= false)
    self.prioFrame:SetShown(db.showPriority ~= false)
    self.procFrame:SetShown(db.showProcs ~= false)
    self.cdFrame:SetShown(db.showCooldowns ~= false)
    self:RefreshGroupBuffsPanel()
end

-- =========================================================================
-- Frame Update (Zero-Idle Friendly!)
-- =========================================================================
function M:IsIdle()
    if state.casting or state.editShown or state.polyPreview or state.survivalPreview or state.groupPreview then return false end
    if next(state.ccBars) ~= nil then return false end
    if (GetTime() - (state.surgeStart or 0)) < (state.surgeDur or 0) then return false end
    if next(state.activeProcs) ~= nil then return false end
    return true
end

function M:OnUpdate(elapsed)
    if not self.root then return end
    local db = GetDB()
    local now = GetTime()

    -- 1. Periodic aura, CC & group buff syncs
    SyncPlayerAndTargetAuras()
    state.polyScanTimer = state.polyScanTimer + elapsed
    if state.polyScanTimer >= 0.45 then
        state.polyScanTimer = 0
        ScanGroupAndOwnCC()
    end
    state.groupRefreshTimer = state.groupRefreshTimer + elapsed
    if state.groupRefreshTimer >= 1.8 then
        state.groupRefreshTimer = 0
        self:RefreshGroupBuffsPanel()
    end

    -- 2. Run Report uptimes in combat
    if HUD.inCombat and HUD.RunReport then
        if GetCastAura("armor") then HUD.RunReport:AddUptime("armorUp", elapsed) end
        if GetCastAura("intellect") then HUD.RunReport:AddUptime("intUp", elapsed) end
        if state.scorchStacks > 0 and state.scorchExp > now then HUD.RunReport:AddUptime("scorchUp", elapsed) end
        if state.wcStacks > 0 and state.wcExp > now then HUD.RunReport:AddUptime("wintersChillUp", elapsed) end
    end

    -- 3. Left Curved Mana Arc (Secret-Safe!)
    if db.showManaArc ~= false and UnitPower and UnitPowerMax then
        local rawCur = UnitPower("player", 0)
        local rawMax = UnitPowerMax("player", 0)
        if C.IsSecret(rawCur) or C.IsSecret(rawMax) then
            state.manaSecret = true
            self.manaArc:SetNativeSecretValue(rawCur, rawMax, THEME.manaNorm[1], THEME.manaNorm[2], THEME.manaNorm[3])
            pcall(self.manaArc.valueText.SetFormattedText, self.manaArc.valueText, "%d", rawCur)
            self.manaArc.labelText:SetText("MANA")
        else
            state.manaSecret = false
            local cur = C.SafeNumber(rawCur) or 0
            local mx = math.max(1, C.SafeNumber(rawMax) or 1)
            local pct = (cur / mx) * 100
            state.manaCur = cur; state.manaMax = mx; state.manaPct = pct
            local col = (pct < (db.resLow or 20)) and THEME.manaLow
                or (pct >= (db.resCap or 95)) and THEME.manaCap
                or (pct >= (db.resHigh or 60)) and THEME.manaHigh
                or THEME.manaNorm
            self.manaArc:SetColor(col[1], col[2], col[3])
            self.manaArc:SetValue(pct / 100)
            self.manaArc.valueText:SetText(string.format("%d%%", math.floor(pct + 0.5)))
            self.manaArc.labelText:SetText("MANA")
        end
    end

    -- 4. Right Curved Cast / Shield Arc + Thin Inner Racial Arc
    if db.showCastArc ~= false then
        if state.casting and state.castEnd > now then
            local dur = math.max(0.1, state.castEnd - state.castStart)
            local pct = state.castIsChannel and ((state.castEnd - now) / dur) or ((now - state.castStart) / dur)
            local sc = SchoolColor(state.castSchool)
            self.castArc:SetColor(sc[1], sc[2], sc[3])
            self.castArc:SetValue(pct)
            self.castArc.valueText:SetText(string.format("%.1f", math.max(0, state.castEnd - now)))
            self.castArc.labelText:SetText(state.castName:sub(1, 14):upper())
        else
            state.casting = false
            local barA = GetCastAura("iceBlock") or state.activeProcs.COMBUSTION or state.activeProcs.ARCANE_POWER or GetCastAura("iceBarrier") or GetCastAura("manaShield")
            if barA and barA.expires and barA.expires > now and barA.dur and barA.dur > 0 then
                local rem = barA.expires - now
                self.castArc:SetColor(THEME.frost[1], THEME.frost[2], THEME.frost[3])
                self.castArc:SetValue(rem / barA.dur)
                self.castArc.valueText:SetText(FormatShortTime(rem))
                self.castArc.labelText:SetText((barA.spellKey and SPELLS[barA.spellKey].name or barA.label or "SHIELD"):sub(1, 12):upper())
            else
                self.castArc:SetValue(0)
                self.castArc.valueText:SetText("")
                self.castArc.labelText:SetText("")
            end
        end
    end

    -- Thin Inner Racial Arc
    local rUp = false
    if state.racialByName then
        for rName, rDef in pairs(state.racialByName) do
            if C.HasAnyBuffName({ rName }) then
                self.racialArc:SetColor(rDef.color[1], rDef.color[2], rDef.color[3])
                self.racialArc:SetValue(0.65)
                rUp = true; break
            end
        end
    end
    if not rUp then self.racialArc:SetValue(0) end

    -- 5. Status Row (Armor / Int / Ice Barrier / Mana Gem / Evocation + Low Reagents)
    if db.showStatusRow ~= false then
        local t = self.statusFrame.tiles
        local armA = GetCastAura("armor")
        local armKey = (armA and armA.spellKey) or GetPreferredArmor()
        t[1].icon:SetTexture(SpellIcon(armKey))
        if armA then
            local rem = armA.expires > 0 and (armA.expires - now) or nil
            t[1].ring:SetVertexColor((rem and rem < 120) and THEME.warn[1] or THEME.good[1], (rem and rem < 120) and THEME.warn[2] or THEME.good[2], (rem and rem < 120) and THEME.warn[3] or THEME.good[3])
            t[1].num:SetText((rem and rem < 120) and FormatShortTime(rem) or "")
            t[1].icon:SetDesaturated(false)
        else
            t[1].ring:SetVertexColor(THEME.danger[1], THEME.danger[2], THEME.danger[3])
            t[1].num:SetText("!")
            t[1].icon:SetDesaturated(true)
        end

        local intA = GetCastAura("intellect")
        t[2].icon:SetTexture(SpellIcon("ARCANE_INTELLECT"))
        if intA then
            local rem = intA.expires > 0 and (intA.expires - now) or nil
            t[2].ring:SetVertexColor((rem and rem < 120) and THEME.warn[1] or THEME.good[1], (rem and rem < 120) and THEME.warn[2] or THEME.good[2], (rem and rem < 120) and THEME.warn[3] or THEME.good[3])
            t[2].num:SetText((rem and rem < 120) and FormatShortTime(rem) or "")
            t[2].icon:SetDesaturated(false)
        elseif IsKnown("ARCANE_INTELLECT") then
            t[2].ring:SetVertexColor(THEME.danger[1], THEME.danger[2], THEME.danger[3])
            t[2].num:SetText("!")
            t[2].icon:SetDesaturated(true)
        else
            t[2]:Hide()
        end

        if IsKnown("ICE_BARRIER") then
            local ibA = GetCastAura("iceBarrier")
            local ibCD = SpellCDRemaining("ICE_BARRIER")
            t[3].icon:SetTexture(SpellIcon("ICE_BARRIER"))
            if ibA then
                t[3].ring:SetVertexColor(THEME.frost[1], THEME.frost[2], THEME.frost[3])
                t[3].num:SetText(FormatShortTime(ibA.expires - now))
                t[3].icon:SetDesaturated(false)
            elseif ibCD > 0.1 then
                t[3].ring:SetVertexColor(0.5, 0.5, 0.6)
                t[3].num:SetText(FormatShortTime(ibCD))
                t[3].icon:SetDesaturated(true)
            else
                t[3].ring:SetVertexColor(THEME.frostBright[1], THEME.frostBright[2], THEME.frostBright[3])
                t[3].num:SetText("")
                t[3].icon:SetDesaturated(false)
            end
            t[3]:Show()
        else
            t[3]:Hide()
        end

        local gemID, gemCnt, gemCD = BestManaGem()
        if gemID then
            t[4].icon:SetTexture((C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(gemID)) or (GetItemIcon and GetItemIcon(gemID)) or 134104)
            t[4].ring:SetVertexColor(gemCD > 0 and 0.5 or THEME.manaHigh[1], gemCD > 0 and 0.5 or THEME.manaHigh[2], gemCD > 0 and 0.6 or THEME.manaHigh[3])
            t[4].num:SetText(gemCD > 0 and FormatShortTime(gemCD) or tostring(gemCnt))
            t[4].icon:SetDesaturated(gemCD > 0)
            t[4]:Show()
        else
            t[4]:Hide()
        end

        if IsKnown("EVOCATION") then
            local evCD = SpellCDRemaining("EVOCATION")
            t[5].icon:SetTexture(SpellIcon("EVOCATION"))
            t[5].ring:SetVertexColor(evCD > 0 and 0.5 or THEME.arcaneGlow[1], evCD > 0 and 0.5 or THEME.arcaneGlow[2], evCD > 0 and 0.6 or THEME.arcaneGlow[3])
            t[5].num:SetText(evCD > 0 and FormatShortTime(evCD) or "")
            t[5].icon:SetDesaturated(evCD > 0)
            t[5]:Show()
        else
            t[5]:Hide()
        end

        local lowReag = 0
        for _, r in ipairs(REAGENTS) do
            if (state.reagentCounts[r.id] or 0) < r.warnAt then lowReag = lowReag + 1 end
        end
        if lowReag > 0 and (HUD.inCombat or IsHostileTarget() or state.editShown) then
            self.statusFrame.reagentText:SetText("|cffffaa44+" .. lowReag .. " low|r")
        else
            self.statusFrame.reagentText:SetText("")
        end
    end

    -- 6. Spec Priority Row
    if db.showPriority ~= false then
        local prio = BuildPriorityList()
        for i = 1, 4 do
            local tile = self.prioFrame.tiles[i]
            local ent = prio[i]
            if ent then
                local col = SchoolColor(SPELLS[ent.key].school)
                tile.icon:SetTexture(SpellIcon(ent.key))
                tile.ring:SetVertexColor(col[1], col[2], col[3])
                tile.glow:SetVertexColor(col[1], col[2], col[3])
                tile.glow:SetAlpha((i == 1 and ent.reason) and (0.45 + 0.30 * math.sin(now * 6)) or 0)
                tile.keyText:SetText((db.showKeybinds ~= false) and C.FindSpellKeybind(SPELLS[ent.key].name) or "")
                tile.tag:SetText((i == 1 and ent.reason and ent.reason ~= "") and ent.reason:upper() or "")
                tile._tipInfo = { spellName = SPELLS[ent.key].name, title = SPELLS[ent.key].name, desc = (ent.reason and ent.reason ~= "") and ("Priority: " .. ent.reason) or "Next recommended cast" }
                tile:Show()
            else
                tile:Hide()
            end
        end
    end

    -- 7. Timed Procs & Target Stack Debuffs Row
    if db.showProcs ~= false then
        local idx = 0
        for _, pd in ipairs(PROCS_DEFS) do
            local ap = state.activeProcs[pd.key]
            if ap and idx < 6 then
                idx = idx + 1
                local tile = self.procFrame.tiles[idx]
                tile.icon:SetTexture(ap.icon)
                tile.ring:SetVertexColor(ap.color[1], ap.color[2], ap.color[3])
                tile.glow:SetVertexColor(ap.color[1], ap.color[2], ap.color[3])
                tile.glow:SetAlpha(0.42 + 0.25 * math.sin(now * 7))
                tile.num:SetText(ap.expires > now and FormatShortTime(ap.expires - now) or (ap.count > 0 and tostring(ap.count) or ""))
                tile.tag:SetText(ap.count > 1 and ("x" .. ap.count) or "")
                tile:Show()
            end
        end
        if state.scorchStacks > 0 and state.scorchExp > now and idx < 6 then
            idx = idx + 1
            local tile = self.procFrame.tiles[idx]
            tile.icon:SetTexture(SpellIcon("SCORCH"))
            tile.ring:SetVertexColor(THEME.fire[1], THEME.fire[2], THEME.fire[3])
            tile.glow:SetAlpha(0)
            tile.num:SetText(FormatShortTime(state.scorchExp - now))
            tile.tag:SetText("x" .. state.scorchStacks)
            tile:Show()
        end
        if state.wcStacks > 0 and state.wcExp > now and idx < 6 then
            idx = idx + 1
            local tile = self.procFrame.tiles[idx]
            tile.icon:SetTexture(FALLBACK_ICONS.FROSTBOLT)
            tile.ring:SetVertexColor(THEME.frost[1], THEME.frost[2], THEME.frost[3])
            tile.glow:SetAlpha(0)
            tile.num:SetText(FormatShortTime(state.wcExp - now))
            tile.tag:SetText("x" .. state.wcStacks)
            tile:Show()
        end
        for j = idx + 1, 6 do self.procFrame.tiles[j]:Hide() end
    end

    -- 8. Cooldown Row
    if db.showCooldowns ~= false then
        local idx = 0
        for _, def in ipairs(COOLDOWN_DEFS) do
            if IsKnown(def.key) and idx < 8 then
                idx = idx + 1
                local tile = self.cdFrame.tiles[idx]
                local rem = SpellCDRemaining(def.key)
                tile.icon:SetTexture(SpellIcon(def.key))
                local col = SchoolColor(SPELLS[def.key].school)
                tile.ring:SetVertexColor(rem > 0.1 and 0.45 or col[1], rem > 0.1 and 0.45 or col[2], rem > 0.1 and 0.55 or col[3])
                tile.icon:SetDesaturated(rem > 0.1)
                tile.num:SetText(rem > 0.1 and FormatShortTime(rem) or "")
                tile.keyText:SetText((db.showKeybinds ~= false) and C.FindSpellKeybind(SPELLS[def.key].name) or "")
                tile._tipInfo = { spellName = SPELLS[def.key].name, title = SPELLS[def.key].name, desc = (rem > 0.1) and "Cooldown active" or "Ready" }
                tile:Show()
            end
        end
        for j = idx + 1, 8 do self.cdFrame.tiles[j]:Hide() end
    end

    -- 9. Hardcore Survival Escape Banner & Contextual Notice
    local escKey, escText, escIcon = GetSurvivalEscape()
    if escKey then
        self.survFrame.icon:SetTexture(escIcon)
        self.survFrame.text:SetText("ESCAPE: " .. escText)
        self.survFrame.text:SetTextColor(1, 0.92, 0.90)
        if self.survFrame.SetBackdropBorderColor then
            local p = 0.65 + 0.35 * math.sin(now * 10)
            self.survFrame:SetBackdropBorderColor(1, 0.25 * p, 0.22 * p, 1)
        end
        self.survFrame:Show()
    elseif HUD.inCombat and (not state.manaSecret) and state.manaPct < (db.resLow or 20) and not HUD.testMode then
        local gemID, _, gemCD = BestManaGem()
        if gemID and gemCD <= 0 and db.gemHint then
            self.survFrame.icon:SetTexture((C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(gemID)) or 134104)
            self.survFrame.text:SetText("LOW MANA — USE MANA GEM")
            self.survFrame.text:SetTextColor(0.68, 0.86, 1)
            self.survFrame:Show()
        elseif db.evocationHint and IsSpellReady("EVOCATION") then
            self.survFrame.icon:SetTexture(SpellIcon("EVOCATION"))
            self.survFrame.text:SetText("LOW MANA — EVOCATION READY")
            self.survFrame.text:SetTextColor(0.76, 0.66, 1)
            self.survFrame:Show()
        else
            self.survFrame:Hide()
        end
    elseif (not HUD.inCombat) and (not state.manaSecret) and db.drinkHint and state.manaPct < (db.resLow or 20) and not HUD.testMode then
        self.survFrame.icon:SetTexture(132815)
        self.survFrame.text:SetText("LOW MANA — DRINK BEFORE PULL")
        self.survFrame.text:SetTextColor(0.58, 0.82, 1)
        self.survFrame:Show()
    elseif not state.editShown then
        self.survFrame:Hide()
    end

    -- 10. Multi-Mage Polymorph & Frost Nova Panel
    if db.showPolyPanel ~= false then
        local rows = {}
        for _, bar in pairs(state.ccBars) do
            if (bar.expires or 0) > now and (not bar.group or db.showGroupPoly) and (bar.group or bar.kind ~= "POLYMORPH" or db.showPolyMine ~= false) then
                rows[#rows + 1] = bar
            end
        end
        if #rows == 0 and (state.polyPreview or state.editShown) then
            rows = {
                { kind = "POLYMORPH", group = true,  casterName = "Frosty",  targetName = "Satyr",          icon = FALLBACK_ICONS.POLYMORPH, dur = 50, expires = now + 14, seenAura = true },
                { kind = "POLYMORPH", group = false, casterName = C.GetUnitNameSafe("player") or "You", targetName = "Defias Pillager", icon = FALLBACK_ICONS.POLYMORPH, dur = 50, expires = now + 32, seenAura = true },
                { kind = "FROST_NOVA",group = false, casterName = C.GetUnitNameSafe("player") or "You", targetName = "Ogre",            icon = FALLBACK_ICONS.FROST_NOVA, dur = 8,  expires = now + 5,  seenAura = false },
            }
        end
        table.sort(rows, function(a, b) return (a.expires or 0) < (b.expires or 0) end)
        if #rows > 0 then
            local shown = math.min(10, #rows)
            self.polyPanel.count:SetText(tostring(#rows))
            for i = 1, 10 do
                local rf = self.polyPanel.rows[i]
                local d = rows[i]
                if d then
                    local left = math.max(0, (d.expires or 0) - now)
                    local col = (d.kind == "FROST_NOVA") and THEME.frost or (d.group and THEME.polyGroup or THEME.poly)
                    rf.bar:SetStatusBarColor(col[1] * 0.58, col[2] * 0.58, col[3] * 0.58, 0.90)
                    rf.bar:SetValue((d.dur or 1) > 0 and math.min(1, left / d.dur) or 0)
                    rf.icon:SetTexture(d.icon or FALLBACK_ICONS.POLYMORPH)
                    rf.label:SetText(string.format("%s > %s", d.casterName or "?", d.targetName or "?"))
                    local tc = left <= 5 and "|cffff5555" or (left <= 10 and "|cffffd040" or "|cffffffff")
                    rf.time:SetText((d.seenAura and "" or "|cffaaaaaa~|r") .. tc .. FormatShortTime(left) .. "|r")
                    rf:Show()
                else
                    rf:Hide()
                end
            end
            self.polyPanel:SetHeight(24 + shown * 19 + 4)
            self.polyPanel:Show()
        else
            self.polyPanel:Hide()
        end
    else
        self.polyPanel:Hide()
    end

    -- 11. Living Dual-Elemental Frost / Fire Artwork & Additive Shatter Surges!
    if (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false) then
        local R = JimJimHUDDB.arcRadius or 155
        local sc = R / 155.0
        local off = 105 * sc
        local dAlpha = (JimJimHUDDB and JimJimHUDDB.designAlpha) or 0.90
        state.pulsePhase = state.pulsePhase + elapsed * 3.0
        local frostBreathe = 0.5 + 0.5 * math.sin(state.pulsePhase * 0.7)
        local fireFlicker  = 0.5 + 0.5 * math.sin(state.pulsePhase * 1.9 + 1.1)
        local baseA = (HUD.inCombat or HUD.testMode or state.editShown) and 0.90 or 0.42
        self.artLeft:SetAlpha(math.min(1, (baseA + 0.10 * frostBreathe) * dAlpha))
        self.artRight:SetAlpha(math.min(1, (baseA + 0.10 * fireFlicker) * dAlpha))

        local pAge = now - (state.surgeStart or 0)
        if state.surgeStart > 0 and pAge >= 0 and pAge < state.surgeDur then
            local p = pAge / state.surgeDur
            local exp = 1.0 + 0.14 * p
            local drift = 12 * p * sc
            local a = (1.0 - p) * 0.95 * dAlpha
            local pc = state.surgeColor
            if state.surgeSide == "LEFT" or state.surgeSide == "BOTH" then
                self.burstLeft:SetSize(256 * sc * exp, 512 * sc * exp)
                self.burstLeft:ClearAllPoints()
                self.burstLeft:SetPoint("RIGHT", self.root, "CENTER", -off - drift, 0)
                self.burstLeft:SetVertexColor(pc[1], pc[2], pc[3]); self.burstLeft:SetAlpha(a)
            else
                self.burstLeft:SetAlpha(0)
            end
            if state.surgeSide == "RIGHT" or state.surgeSide == "BOTH" then
                self.burstRight:SetSize(256 * sc * exp, 512 * sc * exp)
                self.burstRight:ClearAllPoints()
                self.burstRight:SetPoint("LEFT", self.root, "CENTER", off + drift, 0)
                self.burstRight:SetVertexColor(pc[1], pc[2], pc[3]); self.burstRight:SetAlpha(a)
            else
                self.burstRight:SetAlpha(0)
            end
        else
            self.burstLeft:SetAlpha(0)
            self.burstRight:SetAlpha(0)
        end
    end
end

function M:UpdateTestMode(t, elapsed)
    if (t % 2.8) < elapsed then
        local idx = (math.floor(t / 2.8) % 3) + 1
        local cols = { THEME.frostBright, THEME.fireHot, THEME.arcaneGlow }
        local sides = { "LEFT", "RIGHT", "BOTH" }
        TriggerElementalSurge(cols[idx], sides[idx], 1.1)
    end
    self:OnUpdate(elapsed)
end

-- =========================================================================
-- Module Contract Hooks
-- =========================================================================
function M:GetLevelingFallbackSpec()
    local best, bestCnt = nil, 0
    for specName, ids in pairs(SPEC_KEYS) do
        local cnt = 0
        for _, id in ipairs(ids) do
            if C.IsSpellIDKnown(id) then cnt = cnt + 1 end
        end
        if cnt > bestCnt then best = specName; bestCnt = cnt end
    end
    return best or "Frost"
end

function M:GetRequiredTrackedBuffs()
    local list = {
        { name = "Clearcasting", spellName = "Clearcasting" },
    }
    if state.spec == "Arcane" or C.HasTalentByName("Missile Barrage") then
        list[#list + 1] = { name = "Missile Barrage", spellName = "Missile Barrage" }
    end
    if state.spec == "Fire" or C.HasTalentByName("Heating Up") then
        list[#list + 1] = { name = "Heating Up", spellName = "Heating Up" }
        list[#list + 1] = { name = "Hot Streak", spellName = "Hot Streak" }
    end
    if state.spec == "Frost" or C.HasTalentByName("Fingers of Frost") then
        list[#list + 1] = { name = "Fingers of Frost", spellName = "Fingers of Frost" }
    end
    return list
end

function M:OnSpecChanged() state.spec = SD.GetEffectiveSpec(); RefreshKnownSpells(); self:ApplyLayout() end
function M:OnSpellsOrTalentsChanged() state.spec = SD.GetEffectiveSpec(); RefreshKnownSpells(); RefreshReagents(); self:ApplyLayout() end
function M:OnCombatChanged(inCombat) if not inCombat then self:RefreshGroupBuffsPanel() end end
function M:OnTestModeChanged(on) if not on then state.polyPreview = false; state.survivalPreview = false; state.groupPreview = false end end

function M:HandleSlashCommand(cmd, arg)
    arg = (arg or ""):lower()
    local db = GetDB()
    if cmd == "poly" then
        if arg == "on" then db.showPolyPanel = true
        elseif arg == "off" then db.showPolyPanel = false
        elseif arg == "test" then state.polyPreview = not state.polyPreview
        elseif arg == "list" then
            local cnt = 0
            for _, b in pairs(state.ccBars) do
                if b.kind == "POLYMORPH" then
                    cnt = cnt + 1
                    HUD:Print(string.format("%s > %s (%s)", b.casterName or "?", b.targetName or "?", FormatShortTime((b.expires or 0) - GetTime())))
                end
            end
            HUD:Print("Active Polymorphs: " .. cnt)
            return true
        else
            db.showPolyPanel = not db.showPolyPanel
        end
        HUD:WakeUpdate()
        return true
    elseif cmd == "group" then
        if arg == "on" then db.showGroupBuffs = true
        elseif arg == "off" then db.showGroupBuffs = false
        elseif arg == "test" then state.groupPreview = not state.groupPreview
        else db.showGroupBuffs = not db.showGroupBuffs end
        self:RefreshGroupBuffsPanel()
        return true
    elseif cmd == "armor" then
        local map = { auto = "AUTO", ice = "ICE_ARMOR", frost = "FROST_ARMOR", mage = "MAGE_ARMOR" }
        if map[arg] then
            GetCharDB().armorChoice = map[arg]
            HUD:Print("Mage armor preference: " .. arg)
        else
            HUD:Print("Usage: /jjh armor <auto|ice|frost|mage>")
        end
        return true
    elseif cmd == "gem" then
        local gid, cnt, cd = BestManaGem()
        HUD:Print(gid and string.format("Mana Gem: x%d (%s)", cnt, cd > 0 and FormatShortTime(cd) or "READY") or "No Mana Gem in bags.")
        return true
    end
    return false
end

function M:BuildRunReportRows(summary)
    local m = summary.metrics
    local ct = math.max(1, m.combatTime or 1)
    local armPct = math.min(100, math.floor((m.armorUp or 0) / ct * 100 + 0.5))
    local intPct = math.min(100, math.floor((m.intUp or 0) / ct * 100 + 0.5))
    local procs = (m.hotStreakProcs or 0) + (m.fofProcs or 0) + (m.clearcastProcs or 0) + (m.missileBarrageProcs or 0)
    return {
        { label = "Armor uptime",      pct = armPct, valueText = armPct .. "%", note = armPct >= 95 and "always armored" or "keep armor up" },
        { label = "Intellect uptime",  pct = intPct, valueText = intPct .. "%", note = intPct >= 95 and "solid buffs" or "re-buff Arcane Int" },
        { label = "Polymorphs & Nova", pct = math.min(100, ((m.polyCast or 0) + (m.novaCast or 0)) * 8), valueText = string.format("%d / %d", m.polyCast or 0, m.novaCast or 0), note = "CC casts" },
        { label = "Counterspells",     pct = (m.interrupts or 0) > 0 and 95 or 65, valueText = tostring(m.interrupts or 0), note = "casts interrupted" },
        { label = "Decurses",          pct = (m.decurseUsed or 0) > 0 and 95 or 70, valueText = tostring(m.decurseUsed or 0), note = "Remove Lesser Curse" },
        { label = "Key talent procs",  pct = math.min(100, procs * 4), valueText = tostring(procs), note = string.format("CC:%d MB:%d HS:%d FoF:%d", m.clearcastProcs or 0, m.missileBarrageProcs or 0, m.hotStreakProcs or 0, m.fofProcs or 0) },
        { label = "Mana recovery",     pct = math.min(100, ((m.evocationUsed or 0) + (m.manaGemUsed or 0)) * 20), valueText = string.format("Evo %d / Gem %d", m.evocationUsed or 0, m.manaGemUsed or 0), note = "" },
    }
end

-- =========================================================================
-- Dynamic Mage Sidebar Tabs (5 Dedicated Tabs!)
-- =========================================================================
function M:BuildSidebarTabs(O)
    local db = GetDB()
    O.AddTab("mage_core", "Mage HUD & Survival", "Interface\\Icons\\Spell_Frost_Frost", function(p)
        O.CreateSectionHeader(p, "Core Display & Living Artwork", 0, -4, 452)
        O.CreateToggle(p, "Left Mana Arc", "Secret-safe curved Mana gauge + ticks.", 0, -26, 214, function() return db.showManaArc end, function(v) db.showManaArc = v; M:ApplyLayout() end)
        O.CreateToggle(p, "Right Cast/Shield Arc", "Cast/channel bar & Ice Barrier timer.", 234, -26, 214, function() return db.showCastArc end, function(v) db.showCastArc = v; M:ApplyLayout() end)
        O.CreateToggle(p, "Frostfire Spire & Burst art", "Toggle Frostfire Spire art & elemental surges.", 0, -54, 214, function() return db.showClassArt end, function(v) db.showClassArt = v; M:ApplyLayout() end)
        O.CreateToggle(p, "Status row", "Armor, Int, Ice Barrier, Mana Gem & Evo.", 234, -54, 214, function() return db.showStatusRow end, function(v) db.showStatusRow = v; M:ApplyLayout() end)

        O.CreateSectionHeader(p, "Mana Thresholds & Hardcore Survival", 0, -92, 452)
        O.CreateStepper(p, "Low Mana %", "Low warning & Evocation/Gem prompt.", 0, -114, 214, 5, 50, 5, "%d%%", function() return db.resLow end, function(v) db.resLow = v; M:ApplyLayout() end)
        O.CreateStepper(p, "Escape Reserve %", "Keep Mana reserved for escapes.", 234, -114, 214, 0, 50, 5, "%d%%", function() return db.resReserve end, function(v) db.resReserve = v; M:ApplyLayout() end)
        O.CreateToggle(p, "Survival escape banner", "Names first ready escape below HP %.", 0, -146, 214, function() return db.showSurvival end, function(v) db.showSurvival = v end)
        O.CreateStepper(p, "Escape HP %", "Trigger threshold for survival banner.", 234, -146, 214, 15, 70, 5, "%d%%", function() return db.escapeHpPct end, function(v) db.escapeHpPct = v end)
        O.CreateActionButton(p, "Preview Survival", 0, -182, 140, 24, function() state.survivalPreview = not state.survivalPreview; HUD:WakeUpdate() end)
    end)

    O.AddTab("mage_spec", "Spec & Procs", "Interface\\Icons\\Ability_Mage_HotStreak", function(p)
        O.CreateSectionHeader(p, "Priorities, Armor & Forever Procs", 0, -4, 452)
        O.CreateToggle(p, "Priority row", "Display-only next spell suggestion.", 0, -26, 214, function() return db.showPriority end, function(v) db.showPriority = v; M:ApplyLayout() end)
        O.CreateToggle(p, "Timed procs & debuffs", "Hot Streak, FoF, Clearcasting, Scorch.", 234, -26, 214, function() return db.showProcs end, function(v) db.showProcs = v; M:ApplyLayout() end)
        O.CreateDropdown(p, "Armor choice", "Preferred Armor reminder.", 0, -56, 214,
            { { value = "AUTO", label = "Auto" }, { value = "ICE_ARMOR", label = "Ice Armor" }, { value = "FROST_ARMOR", label = "Frost Armor" }, { value = "MAGE_ARMOR", label = "Mage Armor" } },
            function() return GetCharDB().armorChoice or "AUTO" end, function(v) GetCharDB().armorChoice = v end)
        O.CreateToggle(p, "Counterspell prompt", "Suggest CS when target casts.", 234, -56, 214, function() return db.interruptHint end, function(v) db.interruptHint = v end)
        O.CreateToggle(p, "Close-range hints", "Frost Nova / Cone / Blast Wave.", 0, -86, 214, function() return db.closeRangeHint end, function(v) db.closeRangeHint = v end)
        O.CreateToggle(p, "Buff reminders", "OOC Armor & Arcane Intellect.", 234, -86, 214, function() return db.buffReminders end, function(v) db.buffReminders = v end)
        O.CreateActionButton(p, "Test Elemental Surge", 0, -122, 160, 24, function()
            TriggerElementalSurge(THEME.fireHot, "RIGHT", 1.15)
        end)
    end)

    O.AddTab("mage_poly", "Polymorph & CC", "Interface\\Icons\\Spell_Nature_Polymorph", function(p)
        O.CreateSectionHeader(p, "Multi-Mage Polymorph & Frost Nova Panel", 0, -4, 452)
        O.CreateToggle(p, "Show CC panel", "Works in combat (no secure buttons).", 0, -26, 214, function() return db.showPolyPanel end, function(v) db.showPolyPanel = v; HUD:WakeUpdate() end)
        O.CreateToggle(p, "Include my Polymorph", "Show your own sheep alongside group.", 234, -26, 214, function() return db.showPolyMine end, function(v) db.showPolyMine = v; HUD:WakeUpdate() end)
        O.CreateToggle(p, "Track group Mages", "Tracks party/raid Polymorph casts.", 0, -54, 214, function() return db.showGroupPoly end, function(v) db.showGroupPoly = v; HUD:WakeUpdate() end)
        O.CreateToggle(p, "Break-warning sound", "Alert before Polymorph ends.", 234, -54, 214, function() return db.polySound end, function(v) db.polySound = v end)
        O.CreateStepper(p, "Warning seconds", "Sound threshold before expiry.", 0, -84, 214, 3, 15, 1, "%ds", function() return db.ccWarnSec end, function(v) db.ccWarnSec = v end)
        O.CreateActionButton(p, "Preview CC Panel", 234, -84, 150, 24, function() state.polyPreview = not state.polyPreview; HUD:WakeUpdate() end)
    end)

    O.AddTab("mage_group", "Group Buffs & Bags", "Interface\\Icons\\Spell_Holy_ArcaneIntellect", function(p)
        O.CreateSectionHeader(p, "Clickable OOC Group Buffs Panel", 0, -4, 452)
        O.CreateToggle(p, "Show Group Buffs", "Auto-hides in combat for safety.", 0, -26, 214, function() return db.showGroupBuffs end, function(v) db.showGroupBuffs = v; M:RefreshGroupBuffsPanel() end)
        O.CreateActionButton(p, "Preview Group Panel", 234, -26, 150, 24, function() state.groupPreview = not state.groupPreview; M:RefreshGroupBuffsPanel() end)

        O.CreateSectionHeader(p, "Raid Buffs on You", 0, -68, 210)
        O.CreateSectionHeader(p, "Raid Bag & Reagents", 234, -68, 218)
        local bLines, rLines = {}, {}
        for i, rb in ipairs(RAID_BUFFS) do
            local fs = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            fs:SetPoint("TOPLEFT", 2, -90 - (i - 1) * 18)
            fs:SetWidth(210); fs:SetJustifyH("LEFT")
            bLines[i] = fs
        end
        for i, it in ipairs(RAID_BAG) do
            local fs = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            fs:SetPoint("TOPLEFT", 236, -90 - (i - 1) * 16)
            fs:SetWidth(216); fs:SetJustifyH("LEFT")
            rLines[i] = fs
        end
        p:HookScript("OnShow", function()
            local pID, pName = ScanUnitAurasSafe("player", "HELPFUL")
            for i, rb in ipairs(RAID_BUFFS) do
                local a = FindAura(pID, pName, rb.ids, rb.label)
                bLines[i]:SetText((a and "|cff44dd66ON|r  " or "|cffff5555MISS|r ") .. rb.label)
            end
            for i, it in ipairs(RAID_BAG) do
                local cnt = C.GetItemCountByID(it.id)
                local col = cnt > 0 and "|cff44dd66" or (it.reagent and "|cffff5555" or "|cff999999")
                rLines[i]:SetText(string.format("%s%d|r  %s", col, cnt, it.label))
            end
        end)
    end)

    O.AddTab("mage_cd", "Cooldowns & Visuals", "Interface\\Icons\\Spell_Arcane_Blink", function(p)
        O.CreateSectionHeader(p, "Cooldown Row & Keybinds", 0, -4, 452)
        O.CreateToggle(p, "Show Cooldown row", "Ice Block, Cold Snap, Evo, Blink, CS...", 0, -26, 214, function() return db.showCooldowns end, function(v) db.showCooldowns = v; M:ApplyLayout() end)
        O.CreateToggle(p, "Show keybinds", "Action bar & macro keybind text.", 234, -26, 214, function() return db.showKeybinds end, function(v) db.showKeybinds = v end)
        O.CreateToggle(p, "Mana Gem hints", "Suggest gem when Mana runs low.", 0, -54, 214, function() return db.gemHint end, function(v) db.gemHint = v end)
        O.CreateToggle(p, "Evocation & drink hints", "Prompt Evo in combat / drink OOC.", 234, -54, 214, function() return db.evocationHint end, function(v) db.evocationHint = v; db.drinkHint = v end)
    end)
end

function M:PrintDebug()
    local gid, gcnt = BestManaGem()
    local ccN = 0; for _ in pairs(state.ccBars) do ccN = ccN + 1 end
    HUD:Print(string.format("Mage v2: Spec=%s Mana=%.0f%%(secret=%s) Scorch=%d WC=%d Gem=%s(%d) CCBars=%d",
        tostring(state.spec), state.manaPct, tostring(state.manaSecret), state.scorchStacks, state.wcStacks,
        tostring(gid or "none"), gcnt, ccN))
end
