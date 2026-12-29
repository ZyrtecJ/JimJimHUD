-- JimJimHUD: Rogue v2.7.1 Class Module (Nightman's Rogue UI + RogueCraft Forever + Full Combat Spec!)
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector
local AE = HUD.ArcEngine
local CM = HUD.CooldownManager
local EM = HUD.EditMode
local SB = HUD.SecureButtons

local RG = {}
HUD:RegisterClassModule("ROGUE", RG)

RG.classToken = "ROGUE"
RG.icon = "Interface\\Icons\\Ability_Stealth"
RG.isV2 = true
RG.capabilities = { tankCapable = false, hasRunReport = true, usesSwingTimer = false, usesCooldownManager = true }

local RG_RING = HUD.MEDIA_PATH .. "Rogue\\RogueRingFrame"

local SCHEMES = {
    nightman = {
        label = "Nightman Purple",
        energy = { 0.61, 0.30, 1.00 }, energyEnd = { 0.82, 0.56, 1.00 },
        combo = { 0.61, 0.30, 1.00 }, comboFull = { 0.86, 0.14, 0.24 },
        swing = { 0.96, 1.00, 0.98 }, offhand = { 0.68, 0.44, 0.98 },
        glow = { 0.66, 0.36, 1.00 }, accent = { 0.78, 0.54, 1.00 },
    },
    gold = {
        label = "Rogue Gold",
        energy = { 1.00, 0.84, 0.18 }, energyEnd = { 1.00, 0.95, 0.58 },
        combo = { 1.00, 0.82, 0.14 }, comboFull = { 0.98, 0.26, 0.20 },
        swing = { 0.92, 0.94, 0.98 }, offhand = { 0.42, 0.72, 1.00 },
        glow = { 1.00, 0.84, 0.28 }, accent = { 1.00, 0.90, 0.44 },
    },
    venom = {
        label = "Venom Emerald",
        energy = { 0.20, 0.88, 0.42 }, energyEnd = { 0.56, 0.98, 0.68 },
        combo = { 0.22, 0.88, 0.44 }, comboFull = { 0.98, 0.24, 0.24 },
        swing = { 0.90, 1.00, 0.92 }, offhand = { 0.28, 0.78, 0.62 },
        glow = { 0.26, 0.94, 0.48 }, accent = { 0.56, 0.98, 0.68 },
    },
}

-- =========================================================================
-- Verified WoW Forever & Classic Constants (RogueCraft Forever)
-- =========================================================================
local SHANK_IDS          = { 1329549, 1329283 } -- Rank 2, Rank 1
local POISED_PASSIVE     = 1328825
local POISED_BUFF        = 1328826
local VENOM_TALENT       = 1329328
local BOOT_KNIFE_TALENT  = 1329286
local BOOT_KNIFE_BUFF    = 1329285
local GS_OPENER_AURA     = 1329326
local COLD_BLOOD_ID      = 14177
local REMORSE_TALENT     = { 14144, 14148 }
local REMORSE_BUFF       = { 14143, 14149 }
local QUICK_GETAWAY_ID   = 1310728
local STEALTHBLADE_ID    = 10625
local MOD_TALENT_IDS     = { 13958, 13970, 13971, 13972, 13973 }
local STEALTH_AURAS      = { 1784, 1785, 1786, 1787, 11327, 11329, 1856, 1857 }
local VANISH_AURAS       = { 11327, 11329, 1856, 1857 }
local SEE_STEALTH_AURAS  = { 20600, 12608, 19885, 19480 } -- Perception, Catseye, Track Hidden, Paranoia
local DEADLY_AURAS       = { 2818, 2819, 11353, 11354, 25349 }
local DEADLY_SET         = {}
for _, id in ipairs(DEADLY_AURAS) do DEADLY_SET[id] = true end

local POISON_GROUPS = {
    { key = "instant",     name = "Instant Poison",      ids = { 8928, 8927, 8926, 6950, 6949, 6947 }, color = { 0.30, 0.90, 0.36 } },
    { key = "deadly",      name = "Deadly Poison",       ids = { 20844, 8985, 8984, 2893, 2892 },      color = { 0.24, 0.78, 0.26 } },
    { key = "crippling",   name = "Crippling Poison",    ids = { 3776, 3775 },                         color = { 0.62, 0.88, 0.28 } },
    { key = "mindnumbing", name = "Mind-numbing Poison", ids = { 9186, 6951, 5237 },                   color = { 0.56, 0.52, 0.98 } },
    { key = "wound",       name = "Wound Poison",        ids = { 10922, 10921, 10920, 10918 },         color = { 0.94, 0.42, 0.26 } },
}

local THISTLE_TEA_ID = 7676
local HEAL_POTIONS = { 13446, 3928, 1710, 929, 858, 118 }
local HEALTHSTONES = { 19013, 19012, 9421, 19011, 19010, 5510, 19009, 19008, 5509, 19007, 19006, 5511, 19005, 19004, 5512 }

local ESCAPE_DEFS = {
    { key = "vanish",  name = "Vanish",  icon = 132331 },
    { key = "evasion", name = "Evasion", icon = 136205 },
    { key = "gouge",   name = "Gouge",   icon = 132155 },
    { key = "sprint",  name = "Sprint",  icon = 132307 },
    { key = "blind",   name = "Blind",   icon = 136175 },
}

local IMMUNITY_EFFECTS = {
    { id = 642,     name = "Divine Shield",          what = "everything" },
    { id = 1022,    name = "Blessing of Protection", what = "physical" },
    { id = 498,     name = "Divine Protection",      what = "everything" },
    { id = 11958,   name = "Ice Block",              what = "everything" },
    { id = 6615,    name = "Free Action",            what = "stuns" },
    { id = 24364,   name = "Living Action",          what = "stuns" },
    { id = 18499,   name = "Berserker Rage",         what = "Sap, Gouge" },
    { id = 20594,   name = "Stoneform",              what = "bleeds, poisons" },
    { id = 1292602, name = "Anvilmar's Curse",       what = "bleeds, poisons" },
}

local CC_SPELLS = {
    sap    = { name = "Sap",         icon = 132310, color = { 0.42, 0.50, 0.92 }, brokeWarn = true },
    blind  = { name = "Blind",       icon = 136175, color = { 0.62, 0.64, 0.72 }, brokeWarn = true },
    gouge  = { name = "Gouge",       icon = 132155, color = { 0.86, 0.36, 0.28 } },
    cheap  = { name = "Cheap Shot",  icon = 132092, color = { 0.94, 0.70, 0.20 } },
    kidney = { name = "Kidney Shot", icon = 132298, color = { 0.86, 0.26, 0.44 } },
}
local CC_BY_NAME = {}
for k, def in pairs(CC_SPELLS) do CC_BY_NAME[def.name] = k end

local FINISHERS = {
    ["Slice and Dice"] = true, ["Rupture"] = true, ["Eviscerate"] = true,
    ["Envenom"] = true, ["Expose Armor"] = true, ["Kidney Shot"] = true,
    ["Death Mark"] = true,
}
local CB_CONSUMERS = {
    ["Sinister Strike"] = true, ["Backstab"] = true, ["Ambush"] = true,
    ["Eviscerate"] = true, ["Mutilate"] = true,
}
local BEHIND_SPELLS = { ["Backstab"] = true, ["Ambush"] = true, ["Garrote"] = true }
local STONE_WORDS = { "sharpen", "weight", "whetstone" }

-- Ability catalog (spec-adaptive ordering below!)
local ABILITY_BY_KEY = {
    riposte   = { key = "riposte",   names = { "Riposte" },                   icon = 132336, mode = "usable" },
    shank     = { key = "shank",     names = { "Shank" },                     icon = 132320, mode = "always" },
    flurry    = { key = "flurry",    names = { "Blade Flurry" },              icon = 132350, mode = "aura",   buff = true, dur = 15, col = { 0.96, 0.34, 0.24 } },
    adren     = { key = "adren",     names = { "Adrenaline Rush" },           icon = 136206, mode = "aura",   buff = true, dur = 15, col = { 1.00, 0.88, 0.24 } },
    snd       = { key = "snd",       names = { "Slice and Dice" },            icon = 132306, mode = "aura",   buff = true },
    ss        = { key = "ss",        names = { "Sinister Strike" },           icon = 136189, mode = "always" },
    evisc     = { key = "evisc",     names = { "Eviscerate" },                icon = 132292, mode = "always" },
    expose    = { key = "expose",    names = { "Expose Armor" },              icon = 132354, mode = "debuff" },
    rupture   = { key = "rupture",   names = { "Rupture" },                   icon = 132302, mode = "debuff" },
    gouge     = { key = "gouge",     names = { "Gouge" },                     icon = 132155, mode = "debuff" },
    mutilate  = { key = "mutilate",  names = { "Mutilate" },                  icon = 132304, mode = "always" },
    envenom   = { key = "envenom",   names = { "Envenom" },                   icon = 132287, mode = "aura",   buff = true },
    garrote   = { key = "garrote",   names = { "Garrote" },                   icon = 132297, mode = "debuff", gsGlow = true },
    deathmark = { key = "deathmark", names = { "Death Mark" },                icon = 136149, mode = "debuff" },
    stun      = { key = "stun",      names = { "Kidney Shot", "Cheap Shot" }, icon = 132298, mode = "debuff" },
    ghostly   = { key = "ghostly",   names = { "Ghostly Strike" },            icon = 136136, mode = "aura",   buff = true, dur = 7 },
    ambush    = { key = "ambush",    names = { "Ambush" },                    icon = 132282, mode = "opener", gsGlow = true },
    premed    = { key = "premed",    names = { "Premeditation" },             icon = 136183, mode = "aura",   buff = true, dur = 20 },
}

local SPEC_ABILITY_ORDER = {
    Combat        = { "riposte", "shank", "flurry", "adren", "snd", "ss", "evisc", "expose", "rupture", "gouge" },
    Assassination = { "mutilate", "shank", "envenom", "snd", "rupture", "garrote", "deathmark", "expose", "stun", "riposte" },
    Subtlety      = { "ghostly", "shank", "ambush", "garrote", "snd", "rupture", "premed", "stun", "expose", "riposte" },
}

local COOLDOWN_NAMES = {
    "Shank", "Feint", "Distract", "Blind", "Adrenaline Rush", "Blade Flurry",
    "Cold Blood", "Premeditation", "Shadowstep", "Gouge", "Kick",
    "Vanish", "Sprint", "Evasion", "Preparation",
}

local DEFAULT_RG_DB = {
    showClassArt    = true,
    showEnergyArc   = true,
    showOvercap     = true,
    overcapAt       = 90,
    showBuffArc     = true,
    showBurstArc    = true,
    showAbilities   = true,
    showBadges      = true,
    showCooldowns   = true,
    cdMode          = "always", -- "always", "oncd", "ready"
    showCombo       = true,
    showSwing       = true,
    showOffhand     = true,
    hideBlizzSwing  = true,
    showAuraBars    = true,
    showCC          = true,
    showProcs       = true,
    procSound       = true,
    rangeTint       = true,
    showKick        = true,
    announceKick    = false,
    showFeint       = true,
    feintAt         = 85,
    showLowHealth   = true,
    lowHealthAt     = 35,
    showCues        = true,
    showStealthEye  = true,
    showPoisons     = true,
    showPoisonBtns  = true,
    poisonAdvice    = true,
    showConsumables = true,
    showKeybinds    = true,
    hideOOC         = false,
}

local function GetDB()
    return HUD:GetClassDB("ROGUE", DEFAULT_RG_DB)
end

local function GetCharDB()
    if not JimJimHUDCharDB then JimJimHUDCharDB = {} end
    if type(JimJimHUDCharDB.rogue) ~= "table" then
        JimJimHUDCharDB.rogue = { scheme = "gold", venomDur = 6.0, migratedGold = true }
    elseif not JimJimHUDCharDB.rogue.migratedGold then
        if JimJimHUDCharDB.rogue.scheme == "nightman" then
            JimJimHUDCharDB.rogue.scheme = "gold"
        end
        JimJimHUDCharDB.rogue.migratedGold = true
    end
    return JimJimHUDCharDB.rogue
end

local function GetImmuneStore()
    if not JimJimHUDDB then JimJimHUDDB = {} end
    if type(JimJimHUDDB.rogueLearnedImmune) ~= "table" then JimJimHUDDB.rogueLearnedImmune = {} end
    return JimJimHUDDB.rogueLearnedImmune
end

local function Pal()
    local k = GetCharDB().scheme or "gold"
    return SCHEMES[k] or SCHEMES.gold
end

local CP_TYPE = (Enum and Enum.PowerType and Enum.PowerType.ComboPoints) or 4
local EN_TYPE = (Enum and Enum.PowerType and Enum.PowerType.Energy) or 3

local state = {
    spec = "Combat",
    energyPct = 100,
    energySecret = false,
    cpKnown = 0,
    cpSecret = false,
    mhStart = 0, mhEnd = 0, mhDur = 2.6,
    ohStart = 0, ohEnd = 0, ohDur = 1.8,
    hasOffhand = false,
    autoAttacking = false,
    gsWindowEnd = 0,
    riposteUp = false,
    prevRiposte = false,
    prevGS = false,
    poisedUp = false,
    coldBloodUp = false,
    remorseEnd = 0,
    mhPoison = false, mhPoisonSec = 0, mhCharges = 0, mhStone = false,
    ohPoison = false, ohPoisonSec = 0, ohCharges = 0, ohStone = false,
    deadlyStacks = 0, deadlyRem = 0,
    castTimers = {},      -- key -> { name, icon, endT, dur, col }
    activeBuffs = {},     -- name -> { expires, dur, icon }
    targetDebuffs = {},   -- name -> { expires, dur, icon, stacks }
    ccActive = {},        -- list of { key, guid, name, icon, endT, dur, color }
    lastCastName = nil, lastCastAt = 0, lastCastTarget = nil, lastCastNPC = nil,
    exposeAt = 0, exposeGuid = nil,
    behindUntil = 0,
    cueText = nil, cueColor = { 1, 0.45, 0.2 }, cueUntil = 0,
    lastTargetCast = nil, lastKickAlertID = nil, lastKickSoundAt = 0,
    lastPoisonSig = "",
    surgeStart = 0, surgeDur = 1.0, surgeColor = SCHEMES.nightman.glow,
    pulsePhase = 0,
    editShown = false,
    gsPreview = false,
    ripostePreview = false,
    kickPreview = false,
    lowHpPreview = false,
    feintPreview = false,
    stealthPreview = false,
    knownCDs = {},
    racialByName = nil,
    knowsVenom = false,
    knowsBootKnife = false,
    knowsPoised = false,
    knowsColdBlood = false,
    knowsRemorse = false,
    knowsQuickGetaway = false,
    knowsKick = false,
    capCurve = nil, capCurveAt = nil,
    lowHpCurve = nil, lowHpCurveAt = nil,
    feintCurve = nil, feintCurveAt = nil,
    lastTipScan = 0,
    lastStealthScan = 0,
    stealthLevel = "SAFE",
    stealthLabel = "",
    nativeBound = false,
    nativeSeen = 0,
    nativeActive = { mh = false, oh = false },
    nativeFrames = {},
    nativeExtra = {},
    hidBlizzSwing = false,
}

-- =========================================================================
-- Safe Helpers & Curve Builders
-- =========================================================================
local function FormatShort(sec)
    if not sec or sec <= 0 then return "" end
    if sec >= 60 then return string.format("%dm", math.ceil(sec / 60)) end
    if sec >= 10 then return string.format("%d", math.ceil(sec)) end
    return string.format("%.1f", sec)
end

local function TriggerSlashSurge(color, dur)
    state.surgeColor = color or Pal().glow
    state.surgeStart = GetTime()
    state.surgeDur = dur or 0.9
    HUD:WakeUpdate()
end

local function SetTimedCue(text, r, g, b, dur, playSound)
    state.cueText = text
    state.cueColor = { r or 1, g or 0.45, b or 0.2 }
    state.cueUntil = GetTime() + (dur or 2.5)
    if playSound and GetDB().procSound then
        C.PlayAlertSound((SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959)
    end
    HUD:WakeUpdate()
end

local function BuildStepCurve(x0, y0, x1, y1, x2, y2)
    if not (C_CurveUtil and C_CurveUtil.CreateCurve) then return nil end
    local ok, c = pcall(C_CurveUtil.CreateCurve)
    if not ok or not c or not c.AddPoint then return nil end
    if c.SetType and Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step then
        pcall(c.SetType, c, Enum.LuaCurveType.Step)
    end
    local ok1 = pcall(c.AddPoint, c, x0, y0)
    local ok2 = pcall(c.AddPoint, c, x1, y1)
    local ok3 = (x2 == nil) or pcall(c.AddPoint, c, x2, y2)
    if ok1 and ok2 and ok3 then return c end
    return nil
end

local function KnowsAnyID(ids)
    for _, id in ipairs(ids) do
        if C.IsSpellIDKnown(id) then return true end
    end
    return false
end

local function GetNpcID(unit)
    local g = C.GetUnitGUIDSafe(unit)
    if not g then return nil end
    local id = g:match("Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)")
    return id and tonumber(id) or nil
end

local function GetItemNameSafe(itemID)
    if C_Item and C_Item.GetItemNameByID then
        local ok, n = pcall(C_Item.GetItemNameByID, itemID)
        if ok then
            local s = C.SafeString(n)
            if s and s ~= "" then return s end
        end
    end
    if GetItemInfo then
        local ok, n = pcall(GetItemInfo, itemID)
        if ok then
            local s = C.SafeString(n)
            if s and s ~= "" then return s end
        end
    end
    return nil
end

local function GetItemIconSafe(itemID)
    if C_Item and C_Item.GetItemIconByID then
        local ok, t = pcall(C_Item.GetItemIconByID, itemID)
        if ok and not C.IsSecret(t) and t then return t end
    end
    if GetItemIcon then
        local ok, t = pcall(GetItemIcon, itemID)
        if ok and not C.IsSecret(t) and t then return t end
    end
    return 134400
end

local function GetBestCarried(idList)
    for _, id in ipairs(idList) do
        local cnt = C.GetItemCountByID(id)
        if cnt and cnt > 0 then return id, cnt end
    end
    return nil, 0
end

local function GetItemCooldownSafe(itemID)
    local fn = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
    if not fn or not itemID then return false, 0, 0, 0 end
    local ok, st, dr = pcall(fn, itemID)
    if not ok or C.IsSecret(st) or C.IsSecret(dr) then return false, 0, 0, 0 end
    st, dr = C.SafeNumber(st) or 0, C.SafeNumber(dr) or 0
    if st > 0 and dr > 1.5 then
        local rem = math.max(0, (st + dr) - GetTime())
        return rem > 0.1, rem, st, dr
    end
    return false, 0, 0, 0
end

local function ResolveFirstKnown(names)
    for _, nm in ipairs(names) do
        local ent = C.IsSpellKnownByName(nm)
        if ent then return nm, ent end
    end
    return nil, nil
end

local function GetPoisonAdvice()
    if state.knowsVenom then
        return "Instant Poison", "Deadly Poison", "Venom build"
    end
    return "Deadly Poison", "Instant Poison", "standard build"
end

local function GetDefaultPoisonForHand(hand)
    local mhAdv, ohAdv = GetPoisonAdvice()
    local wanted = (hand == "OH") and ohAdv or mhAdv
    for _, grp in ipairs(POISON_GROUPS) do
        if grp.name == wanted then
            local id, cnt = GetBestCarried(grp.ids)
            if id then return id, cnt, grp.name end
        end
    end
    for _, grp in ipairs(POISON_GROUPS) do
        local id, cnt = GetBestCarried(grp.ids)
        if id then return id, cnt, grp.name end
    end
    return nil, 0, nil
end

local function DetectOffhandWeapon()
    if not GetInventoryItemID then return state.hasOffhand end
    local okID, id = pcall(GetInventoryItemID, "player", 17)
    if not okID or C.IsSecret(id) then return state.hasOffhand end
    if id == nil then return false end

    if UnitAttackSpeed then
        local okS, mh, oh = pcall(UnitAttackSpeed, "player")
        if okS then
            local mhN = C.SafeNumber(mh)
            local ohN = C.SafeNumber(oh)
            if mhN and mhN > 0.3 then state.mhDur = mhN end
            if ohN ~= nil then
                if ohN > 0.3 then state.ohDur = ohN end
                return ohN > 0
            elseif not C.IsSecret(oh) then
                local infoFn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
                if infoFn then
                    local okI, _, _, _, _, _, classID, subClassID = pcall(infoFn, id)
                    if okI and not C.IsSecret(classID) then
                        return (classID == 2 and subClassID ~= 6)
                    end
                end
            end
        end
    end

    local infoFn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if infoFn then
        local okI, _, _, _, _, _, classID, subClassID = pcall(infoFn, id)
        if okI and not C.IsSecret(classID) then
            return (classID == 2 and subClassID ~= 6)
        end
    end
    return state.hasOffhand
end

local nativeHooked = setmetatable({}, { __mode = "k" })

local function NativeSwingCVarOff()
    if not (C_CVar and C_CVar.GetCVar) then return false end
    local ok, v = pcall(C_CVar.GetCVar, "showSwingTimer")
    return (ok and v == "0") or false
end

local function UsingNativeSwing()
    if not state.nativeBound or not RG.swFrame then return false end
    local now = GetTime()
    if state.nativeSeen > 0 and (now - state.nativeSeen) <= 4.0 then return true end
    if NativeSwingCVarOff() then return false end
    return true
end

local function ApplyNativeSwingVisibility()
    local db = GetDB()
    local hide = (db.showSwing ~= false) and (db.hideBlizzSwing ~= false)
    local all = {}
    for _, f in pairs(state.nativeFrames) do all[#all + 1] = f end
    for _, f in pairs(state.nativeExtra) do all[#all + 1] = f end
    for _, f in ipairs(all) do
        if hide then
            pcall(f.SetAlpha, f, 0)
            state.hidBlizzSwing = true
        elseif state.hidBlizzSwing then
            pcall(f.SetAlpha, f, 1)
        end
    end
    if not hide then state.hidBlizzSwing = false end
    if RG.swFrame and not UsingNativeSwing() then
        pcall(RG.swFrame.mh.SetMinMaxValues, RG.swFrame.mh, 0, 1)
        pcall(RG.swFrame.oh.SetMinMaxValues, RG.swFrame.oh, 0, 1)
    end
end

local function EnsureNativeSwingCVar()
    if GetDB().showSwing == false or not state.nativeBound then return end
    if not (C_CVar and C_CVar.GetCVar and C_CVar.SetCVar) then return end
    local ok, v = pcall(C_CVar.GetCVar, "showSwingTimer")
    if ok and v == "1" then return end
    if InCombatLockdown and InCombatLockdown() then return end
    pcall(C_CVar.SetCVar, "showSwingTimer", "1")
end

local function BindNativeSwingTimer()
    local h = hooksecurefunc
    if not h or not RG.swFrame then return end
    local map = { mh = "SwingTimerMainHandFrame", oh = "SwingTimerOffHandFrame" }
    local foundAny = false
    for hand, fname in pairs(map) do
        local f = _G[fname]
        if f and f.GetStatusBar and f.ResetSwingTimer then
            foundAny = true
            state.nativeFrames[hand] = f
            if not nativeHooked[f] then
                nativeHooked[f] = true
                local sb = f:GetStatusBar()
                if sb then
                    h(sb, "SetValue", function(_, v)
                        state.nativeSeen = GetTime()
                        if not RG.swFrame or GetDB().showSwing == false then return end
                        local target = (hand == "mh") and RG.swFrame.mh or RG.swFrame.oh
                        if target then pcall(target.SetValue, target, v) end
                    end)
                end
                h(f, "ResetSwingTimer", function()
                    state.nativeActive[hand] = true
                    state.nativeSeen = GetTime()
                    local d = f.swingDuration
                    local dn = C.SafeNumber(d)
                    if dn and dn > 0.3 then
                        if hand == "mh" then state.mhDur = dn else state.ohDur = dn end
                    end
                    local sbf = f:GetStatusBar()
                    local target = RG.swFrame and ((hand == "mh") and RG.swFrame.mh or RG.swFrame.oh) or nil
                    if sbf and target then
                        local okM, mn, mx = pcall(sbf.GetMinMaxValues, sbf)
                        if okM and mn ~= nil and mx ~= nil then
                            pcall(target.SetMinMaxValues, target, mn, mx)
                        end
                    end
                end)
                if f.ClearSwingTimer then
                    h(f, "ClearSwingTimer", function()
                        state.nativeActive[hand] = false
                        local target = RG.swFrame and ((hand == "mh") and RG.swFrame.mh or RG.swFrame.oh) or nil
                        if target then
                            pcall(target.SetMinMaxValues, target, 0, 1)
                            pcall(target.SetValue, target, 0)
                        end
                    end)
                end
                if f.UpdateSystemSettingOpacity then
                    h(f, "UpdateSystemSettingOpacity", function() ApplyNativeSwingVisibility() end)
                end
            end
        end
    end
    local rng = _G["SwingTimerRangedFrame"]
    if rng and rng.SetAlpha and not state.nativeExtra["SwingTimerRangedFrame"] then
        state.nativeExtra["SwingTimerRangedFrame"] = rng
        if rng.UpdateSystemSettingOpacity then
            h(rng, "UpdateSystemSettingOpacity", function() ApplyNativeSwingVisibility() end)
        end
    end
    if foundAny then
        state.nativeBound = true
        EnsureNativeSwingCVar()
        ApplyNativeSwingVisibility()
    end
end

local function RefreshKnownSpells()
    state.racialByName = select(2, C.GetPlayerRacialInfo())
    state.hasOffhand = DetectOffhandWeapon()
    state.knowsVenom = C.IsSpellIDKnown(VENOM_TALENT) or C.HasTalentByName("Venom")
    state.knowsBootKnife = C.IsSpellIDKnown(BOOT_KNIFE_TALENT) or C.HasTalentByName("Boot Knife")
    state.knowsPoised = C.IsSpellIDKnown(POISED_PASSIVE) or (C.IsSpellKnownByName("Poised") ~= nil)
    state.knowsColdBlood = C.IsSpellIDKnown(COLD_BLOOD_ID) or C.HasTalentByName("Cold Blood")
    state.knowsRemorse = KnowsAnyID(REMORSE_TALENT) or C.HasTalentByName("Remorseless Attacks")
    state.knowsQuickGetaway = C.IsSpellIDKnown(QUICK_GETAWAY_ID) or C.HasTalentByName("Quick Getaway")
    state.knowsKick = (C.IsSpellKnownByName("Kick") ~= nil)

    wipe(state.knownCDs)
    for _, nm in ipairs(COOLDOWN_NAMES) do
        local ent = C.IsSpellKnownByName(nm)
        if ent then state.knownCDs[#state.knownCDs + 1] = { kind = "spell", name = nm, icon = ent.icon } end
    end
    if state.racialByName then
        for rName, rDef in pairs(state.racialByName) do
            if C.IsSpellKnownByName(rName) then
                state.knownCDs[#state.knownCDs + 1] = { kind = "spell", name = rName, icon = rDef.icon }
            end
        end
    end
    state.knownCDs[#state.knownCDs + 1] = { kind = "slot", slot = 13, name = "Trinket 1" }
    state.knownCDs[#state.knownCDs + 1] = { kind = "slot", slot = 14, name = "Trinket 2" }
end

local function SetCastTimer(key, name, icon, dur, col)
    if not dur or dur <= 0 then return end
    state.castTimers[key] = {
        name = name, icon = icon or 134400,
        endT = GetTime() + dur, dur = dur,
        col = col or Pal().accent,
    }
end

local function GetActiveTimer(auraName, castKey)
    local now = GetTime()
    local a = auraName and state.activeBuffs[auraName]
    if a and a.expires and a.expires > now and a.dur and a.dur > 0 then
        return a.expires - now, a.dur, a.icon, false
    end
    local ct = castKey and state.castTimers[castKey]
    if ct and ct.endT > now and ct.dur > 0 then
        return ct.endT - now, ct.dur, ct.icon, true
    end
    return 0, 0, nil, false
end

local function GetTargetTimer(debuffName, castKey)
    local now = GetTime()
    local d = debuffName and state.targetDebuffs[debuffName]
    if d and d.expires and d.expires > now and d.dur and d.dur > 0 then
        return d.expires - now, d.dur, d.icon, false
    end
    local ct = castKey and state.castTimers[castKey]
    if ct and ct.endT > now and ct.dur > 0 then
        return ct.endT - now, ct.dur, ct.icon, true
    end
    return 0, 0, nil, false
end

-- =========================================================================
-- Safe Aura, Poison, Stone, CC & Stealth Scanners
-- =========================================================================
local function ScanAurasSafe(unit, filter)
    local byName, hidden = {}, false
    if not UnitExists or not UnitExists(unit) then return byName, false end
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        for i = 1, 40 do
            local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
            if not ok or not a then break end
            local nm = C.SafeString(a.name)
            if not nm then
                hidden = true
            else
                local stacks = C.SafeNumber(a.applications) or 0
                local sid = C.SafeNumber(a.spellId)
                byName[nm] = {
                    expires = C.SafeNumber(a.expirationTime) or 0,
                    dur = C.SafeNumber(a.duration) or 0,
                    icon = (not C.IsSecret(a.icon)) and a.icon or nil,
                    stacks = stacks,
                    spellId = sid,
                }
            end
        end
    end
    return byName, hidden
end

local function ScanWeaponTooltip(slot)
    local hasStone, hasPoison = false, false
    if not (C_TooltipInfo and C_TooltipInfo.GetInventoryItem) then return false, false end
    local ok, data = pcall(C_TooltipInfo.GetInventoryItem, "player", slot)
    if not ok or C.IsSecret(data) or type(data) ~= "table" or type(data.lines) ~= "table" then
        return false, false
    end
    for _, line in ipairs(data.lines) do
        local txt = type(line) == "table" and C.SafeString(line.leftText) or nil
        if txt then
            local low = txt:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):lower()
            if not low:find("^equip:") and not low:find("^use:") and not low:find("^chance on hit:") and not low:find("^set:") then
                if low:find("poison") then hasPoison = true end
                for _, w in ipairs(STONE_WORDS) do
                    if low:find(w) then hasStone = true; break end
                end
            end
        end
    end
    return hasStone, hasPoison
end

local function IsStealthedNow()
    if IsStealthed then
        local ok, v = pcall(IsStealthed)
        if ok and C.SafeBool(v) == true then return true end
    end
    if C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
        for _, id in ipairs(STEALTH_AURAS) do
            local ok, a = pcall(C_UnitAuras.GetPlayerAuraBySpellID, id)
            if ok and a ~= nil and not C.IsSecret(a) then return true end
        end
    end
    if GetShapeshiftForm then
        local ok, f = pcall(GetShapeshiftForm)
        local fn = ok and C.SafeNumber(f) or 0
        if fn and fn > 0 then return true end
    end
    return false
end

local function IsVanishedNow()
    if C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
        for _, id in ipairs(VANISH_AURAS) do
            local ok, a = pcall(C_UnitAuras.GetPlayerAuraBySpellID, id)
            if ok and a ~= nil and not C.IsSecret(a) then return true end
        end
    end
    return false
end

local function GetEffectiveStealthLevel()
    local lvl = (UnitLevel and C.SafeNumber(UnitLevel("player"))) or 1
    local bonus = 0
    for r = #MOD_TALENT_IDS, 1, -1 do
        if C.IsSpellIDKnown(MOD_TALENT_IDS[r]) then bonus = bonus + math.min(r, 3); break end
    end
    if UnitRace then
        local ok, _, race = pcall(UnitRace, "player")
        if ok and race == "NightElf" then bonus = bonus + 1 end
    end
    if GetInventoryItemID then
        local ok, mh = pcall(GetInventoryItemID, "player", 16)
        if ok and C.SafeNumber(mh) == STEALTHBLADE_ID then bonus = bonus + 2 end
    end
    if IsVanishedNow() then bonus = bonus + 12 end
    return lvl + bonus
end

local function UnitHasSeeStealth(unit)
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName) then return false end
    for _, id in ipairs(SEE_STEALTH_AURAS) do
        local nm = C.GetSpellName(id)
        if nm then
            local ok, a = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, nm, "HELPFUL")
            if ok and a ~= nil and not C.IsSecret(a) then return true end
        end
    end
    return false
end

local function EstimateUnitYards(unit)
    if C.IsSpellInRange("Sinister Strike", unit) == true or C.IsSpellInRange("Gouge", unit) == true then return 5 end
    if CheckInteractDistance then
        local ok3, c3 = pcall(CheckInteractDistance, unit, 3)
        if ok3 and C.SafeBool(c3) == true then return 9.9 end
        local ok2, c2 = pcall(CheckInteractDistance, unit, 2)
        if ok2 and C.SafeBool(c2) == true then return 11.1 end
    end
    if C.IsSpellInRange("Blind", unit) == true then return 10 end
    if CheckInteractDistance then
        local ok4, c4 = pcall(CheckInteractDistance, unit, 4)
        if ok4 and C.SafeBool(c4) == true then return 28 end
    end
    if C.IsSpellInRange("Distract", unit) == true then return 30 end
    return 40
end

local function ScanStealthThreat()
    local now = GetTime()
    if state.stealthPreview then
        state.stealthLevel = "YELLOW"
        state.stealthLabel = "DETECTION: CLOSE (9yd)"
        return
    end
    if (not GetDB().showStealthEye) or HUD.inCombat or (not IsStealthedNow()) then
        state.stealthLevel = "HIDDEN"
        state.stealthLabel = ""
        return
    end
    if (now - state.lastStealthScan) < 0.25 then return end
    state.lastStealthScan = now

    local eff = GetEffectiveStealthLevel()
    local worst = "SAFE"
    local bestLabel = "STEALTH SAFE"
    local function CheckUnit(unit)
        if not (UnitExists and UnitExists(unit)) then return end
        if not (UnitCanAttack and C.SafeBool(UnitCanAttack("player", unit)) == true) then return end
        if UnitIsDeadOrGhost and C.SafeBool(UnitIsDeadOrGhost(unit)) == true then return end
        if UnitHasSeeStealth(unit) then
            worst = "DANGER"
            bestLabel = "CAN SEE YOU!"
            return
        end
        local ml = (UnitLevel and C.SafeNumber(UnitLevel(unit))) or 0
        if ml <= 0 then ml = eff + 3 end
        local dMap = ScanAurasSafe(unit, "HARMFUL")
        local mod = dMap["Distract"] and 1 or 0
        local detRange = math.max(3, 9 + (ml - eff) - mod)
        local dist = EstimateUnitYards(unit)
        if dist <= detRange + 0.5 then
            worst = "DANGER"
            bestLabel = string.format("DANGER (~%dyd)", math.floor(dist + 0.5))
        elseif dist <= detRange + 5 and worst ~= "DANGER" then
            worst = "YELLOW"
            bestLabel = string.format("CLOSE (~%dyd)", math.floor(dist + 0.5))
        end
    end
    CheckUnit("target")
    if C_NamePlate and C_NamePlate.GetNamePlates and worst ~= "DANGER" then
        local ok, plates = pcall(C_NamePlate.GetNamePlates)
        if ok and type(plates) == "table" then
            for _, pl in ipairs(plates) do
                local u = pl and pl.namePlateUnitToken
                if u then CheckUnit(u) end
                if worst == "DANGER" then break end
            end
        end
    end
    state.stealthLevel = worst
    state.stealthLabel = bestLabel
end

local function SyncCCAndBreaks(now)
    local tGuid = C.GetUnitGUIDSafe("target")
    local tHostile = UnitExists and UnitExists("target") and UnitCanAttack and C.SafeBool(UnitCanAttack("player", "target")) == true
    local platesByGuid = {}
    if C_NamePlate and C_NamePlate.GetNamePlates then
        local ok, plates = pcall(C_NamePlate.GetNamePlates)
        if ok and type(plates) == "table" then
            for _, pl in ipairs(plates) do
                local u = pl and pl.namePlateUnitToken
                local g = u and C.GetUnitGUIDSafe(u)
                if g then platesByGuid[g] = u end
            end
        end
    end

    for i = #state.ccActive, 1, -1 do
        local cc = state.ccActive[i]
        if cc.endT <= now then
            table.remove(state.ccActive, i)
        elseif not HUD.inCombat then
            local checkUnit = (tHostile and tGuid == cc.guid and "target") or platesByGuid[cc.guid]
            if checkUnit then
                local map, hid = ScanAurasSafe(checkUnit, "HARMFUL|PLAYER")
                if not hid then
                    local a = map[cc.name]
                    if a and a.expires > now then
                        cc.endT = a.expires
                        if a.dur and a.dur > 0 then cc.dur = a.dur end
                    elseif (now - (cc.castAt or 0)) > 0.6 then
                        if CC_SPELLS[cc.key] and CC_SPELLS[cc.key].brokeWarn and GetDB().showCues then
                            SetTimedCue(cc.name:upper() .. " BROKE!", 1.0, 0.35, 0.25, 2.5, true)
                        end
                        table.remove(state.ccActive, i)
                    end
                end
            end
        end
    end
end

local function GetTargetImmunity()
    if not (UnitExists and UnitExists("target") and UnitCanAttack and C.SafeBool(UnitCanAttack("player", "target")) == true) then
        return nil
    end
    if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
        for _, eff in ipairs(IMMUNITY_EFFECTS) do
            local nm = C.GetSpellName(eff.id) or eff.name
            local ok, a = pcall(C_UnitAuras.GetAuraDataBySpellName, "target", nm, "HELPFUL")
            if ok and a ~= nil and not C.IsSecret(a) then return eff.what end
        end
    end
    local npc = GetNpcID("target")
    local store = GetImmuneStore()
    if npc and store[npc] then
        local list = {}
        for sp in pairs(store[npc]) do list[#list + 1] = sp end
        if #list > 0 then table.sort(list); return table.concat(list, ", ") end
    end
    return nil
end

local function SyncAurasAndPoisons()
    local now = GetTime()
    local pMap, pHidden = ScanAurasSafe("player", "HELPFUL")
    if not pHidden then
        wipe(state.activeBuffs)
        for nm, v in pairs(pMap) do state.activeBuffs[nm] = v end
        -- Learn real Venom duration out of combat
        local v = state.activeBuffs["Venom"]
        if v and v.dur and v.dur > 0.5 and v.dur < 30 then
            GetCharDB().venomDur = v.dur
        end
        -- Sync Poised / Cold Blood / Remorseless / GS exact opener aura
        state.poisedUp = (pMap["Poised"] ~= nil)
        state.coldBloodUp = (pMap["Cold Blood"] ~= nil)
        if pMap["Remorseless Attacks"] and pMap["Remorseless Attacks"].expires > now then
            state.remorseEnd = pMap["Remorseless Attacks"].expires
        elseif not state.remorseEnd or state.remorseEnd <= now then
            state.remorseEnd = 0
        end
        if C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
            local ok, gsA = pcall(C_UnitAuras.GetPlayerAuraBySpellID, GS_OPENER_AURA)
            if ok and gsA and not C.IsSecret(gsA) then
                local exp = C.SafeNumber(gsA.expirationTime)
                if exp and exp > now then state.gsWindowEnd = exp end
            end
        end
    else
        for nm, v in pairs(pMap) do state.activeBuffs[nm] = v end
        if CM then
            for _, nm in ipairs({ "Slice and Dice", "Envenom", "Ghostly Strike", "Blade Flurry", "Adrenaline Rush", "Venom" }) do
                local cr = CM:ReadTrackedBuff(nm)
                if cr and cr.tracked and cr.active then
                    local exp = (cr.startTime and cr.duration and cr.duration > 0) and (cr.startTime + cr.duration) or 0
                    state.activeBuffs[nm] = { expires = exp, dur = cr.duration or 0, icon = cr.icon }
                end
            end
        end
    end

    -- Clear expired cast-duration fallbacks
    for k, ct in pairs(state.castTimers) do
        if ct.endT <= now then state.castTimers[k] = nil end
    end

    wipe(state.targetDebuffs)
    state.deadlyStacks = 0; state.deadlyRem = 0
    if UnitExists and UnitExists("target") and UnitCanAttack and C.SafeBool(UnitCanAttack("player", "target")) == true then
        local tMap, tHid = ScanAurasSafe("target", "HARMFUL|PLAYER")
        for nm, v in pairs(tMap) do
            state.targetDebuffs[nm] = v
            if (nm == "Deadly Poison" or (v.spellId and DEADLY_SET[v.spellId])) then
                state.deadlyStacks = v.stacks or 1
                state.deadlyRem = (v.expires and v.expires > now) and (v.expires - now) or 0
            end
        end
        -- Check Expose Armor overwritten by Sunder Armor
        if not tHid and state.exposeAt > 0 and (now - state.exposeAt) > 1.0 and (now - state.exposeAt) < 30 then
            if C.GetUnitGUIDSafe("target") == state.exposeGuid and not state.targetDebuffs["Expose Armor"] then
                local allT = ScanAurasSafe("target", "HARMFUL")
                if allT["Sunder Armor"] and GetDB().showCues then
                    SetTimedCue("EXPOSE ARMOR OVERWRITTEN! (Sunder)", 1.0, 0.45, 0.2, 3.0, true)
                end
                state.exposeAt = 0
            end
        end
    end

    -- Weapon poisons + charges + Forever sharpening stone separation
    if GetWeaponEnchantInfo then
        local ok, hMH, mhMs, mhCh, _, hOH, ohMs, ohCh = pcall(GetWeaponEnchantInfo)
        if ok and not C.IsSecret(hMH) then
            local mhOn = (hMH == true)
            local ohOn = (hOH == true)
            state.mhPoisonSec = mhOn and ((C.SafeNumber(mhMs) or 0) / 1000) or 0
            state.mhCharges   = mhOn and (C.SafeNumber(mhCh) or 0) or 0
            state.ohPoisonSec = ohOn and ((C.SafeNumber(ohMs) or 0) / 1000) or 0
            state.ohCharges   = ohOn and (C.SafeNumber(ohCh) or 0) or 0
            if (not HUD.inCombat) and (now - state.lastTipScan) > 1.5 then
                state.lastTipScan = now
                local mhSt, mhPo = ScanWeaponTooltip(16)
                local ohSt, ohPo = ScanWeaponTooltip(17)
                state.mhStone = mhSt
                state.ohStone = ohSt
                state.mhPoison = mhOn and (not (mhSt and not mhPo))
                state.ohPoison = ohOn and (not (ohSt and not ohPo))
            else
                state.mhPoison = mhOn and (not (state.mhStone and state.mhPoison == false))
                state.ohPoison = ohOn and (not (state.ohStone and state.ohPoison == false))
            end
        end
    end
    state.hasOffhand = DetectOffhandWeapon()

    -- Riposte usable check + Ghostly Strike 7s window
    local ripKnown = C.IsSpellKnownByName("Riposte") ~= nil
    if ripKnown then
        local usable = C.IsSpellUsable("Riposte")
        local onCD = select(1, C.ApplySpellCooldown(nil, nil, "Riposte"))
        state.riposteUp = (usable == true) and (onCD ~= true)
    else
        state.riposteUp = false
    end
    if state.ripostePreview then state.riposteUp = true end
    local gsUp = (state.gsWindowEnd > now) or state.gsPreview
    if state.riposteUp and not state.prevRiposte then
        if GetDB().procSound then C.PlayAlertSound((SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959) end
        TriggerSlashSurge(Pal().glow, 0.95)
    end
    if gsUp and not state.prevGS then
        TriggerSlashSurge(Pal().accent, 1.0)
    end
    state.prevRiposte = state.riposteUp
    state.prevGS = gsUp

    SyncCCAndBreaks(now)
    ScanStealthThreat()
end

-- =========================================================================
-- UI Tile Factory & Poison Flyout
-- =========================================================================
local function CreateDaggerTile(parent, size)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(size, size)

    local glow = f:CreateTexture(nil, "BACKGROUND")
    glow:SetTexture(HUD.MEDIA_PATH .. "SleekSpark")
    glow:SetBlendMode("ADD")
    glow:SetSize(size * 1.9, size * 1.9); glow:SetPoint("CENTER"); glow:SetAlpha(0)
    f.glow = glow

    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 2, -2); icon:SetPoint("BOTTOMRIGHT", -2, 2)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.icon = icon

    local ring = f:CreateTexture(nil, "OVERLAY", nil, 2)
    ring:SetTexture(RG_RING)
    ring:SetPoint("TOPLEFT", -3, 3); ring:SetPoint("BOTTOMRIGHT", 3, -3)
    f.ring = ring

    local num = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    num:SetPoint("BOTTOMRIGHT", -1, 1); num:SetShadowOffset(1, -1); num:SetShadowColor(0, 0, 0, 1)
    f.num = num

    local keyText = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    keyText:SetPoint("TOPLEFT", 2, -1); keyText:SetTextColor(1, 0.94, 0.65)
    keyText:SetShadowOffset(1, -1); keyText:SetShadowColor(0, 0, 0, 1)
    f.keyText = keyText
    if HUD.AttachIconTooltip then
        HUD:AttachIconTooltip(f, function(self) return self._tipInfo end)
    end

    return f
end

local function OpenPoisonPicker(btn, hand)
    if not RG.poisonFlyout then return end
    local entries = {}
    local ch = GetCharDB()
    local activeID = (hand == "OH") and ch.ohPoisonID or ch.mhPoisonID
    local activeName = nil
    for _, grp in ipairs(POISON_GROUPS) do
        for _, id in ipairs(grp.ids) do
            local cnt = C.GetItemCountByID(id)
            if cnt and cnt > 0 then
                local nm = GetItemNameSafe(id) or grp.name
                if id == activeID then activeName = nm .. " (" .. cnt .. ")" end
                entries[#entries + 1] = {
                    id = id,
                    name = nm .. " (" .. cnt .. ")",
                    icon = GetItemIconSafe(id),
                    color = grp.color,
                }
            end
        end
    end
    local mhAdv, ohAdv, why = GetPoisonAdvice()
    local header = string.format("%s Poison (rec: %s - %s)", hand, hand == "OH" and ohAdv or mhAdv, why)
    RG.poisonFlyout:Open(btn, header, entries, activeName, function(item)
        if hand == "OH" then ch.ohPoisonID = item.id else ch.mhPoisonID = item.id end
        state.lastPoisonSig = ""
        HUD:WakeUpdate()
    end)
end

function RG:RefreshUtilityButtons(force)
    if not self.utilFrame then return end
    local db = GetDB()
    local ch = GetCharDB()
    local showP = (db.showPoisonBtns ~= false)
    local showC = (db.showConsumables ~= false)
    local testing = HUD.testMode or state.editShown

    local mhID, mhCnt, mhName = nil, 0, nil
    if ch.mhPoisonID and C.GetItemCountByID(ch.mhPoisonID) > 0 then
        mhID, mhCnt = ch.mhPoisonID, C.GetItemCountByID(ch.mhPoisonID)
        mhName = GetItemNameSafe(mhID) or "Poison"
    else
        mhID, mhCnt, mhName = GetDefaultPoisonForHand("MH")
    end

    local ohID, ohCnt, ohName = nil, 0, nil
    if ch.ohPoisonID and C.GetItemCountByID(ch.ohPoisonID) > 0 then
        ohID, ohCnt = ch.ohPoisonID, C.GetItemCountByID(ch.ohPoisonID)
        ohName = GetItemNameSafe(ohID) or "Poison"
    else
        ohID, ohCnt, ohName = GetDefaultPoisonForHand("OH")
    end

    local teaCnt = C.GetItemCountByID(THISTLE_TEA_ID) or 0
    local potID, potCnt = GetBestCarried(HEAL_POTIONS)
    local hsID, hsCnt = GetBestCarried(HEALTHSTONES)

    local sig = table.concat({
        tostring(mhID), tostring(mhCnt), tostring(ohID), tostring(ohCnt),
        tostring(teaCnt), tostring(potID), tostring(potCnt), tostring(hsID), tostring(hsCnt),
        tostring(state.hasOffhand), tostring(showP), tostring(showC), tostring(testing),
    }, ":")
    if (not force) and sig == state.lastPoisonSig then return end
    state.lastPoisonSig = sig

    local slotX = 0
    local function PlaceBtn(btn, visible)
        if visible then
            btn:ClearAllPoints()
            btn:SetPoint("LEFT", self.utilFrame, "LEFT", slotX, 0)
            slotX = slotX + 40
            if not InCombatLockdown() then btn:Show() end
        else
            if not InCombatLockdown() then btn:Hide() end
        end
    end

    -- MH Poison Secure Medallion
    local mhBtn = self.utilBtns.mhPoison
    if showP and (mhID or testing or not HUD.inCombat) then
        mhBtn:SetIcon(mhID and GetItemIconSafe(mhID) or 132273)
        mhBtn.tooltipTitle = (mhName or "Main-Hand Poison") .. (state.mhStone and " (+Stone)" or "")
        mhBtn.tooltipHint = "Left-click: Apply to Main Hand\nRight-click: Choose poison"
        if mhID then
            mhBtn:SetMacroAction("/use item:" .. mhID .. "\n/use 16", mhName, nil, function(b) OpenPoisonPicker(b, "MH") end)
        else
            mhBtn:SetMacroAction("", "Main-Hand Poison", nil, function(b) OpenPoisonPicker(b, "MH") end)
        end
        mhBtn.badgeText:SetText(mhCnt > 0 and tostring(mhCnt) or (state.mhStone and "S" or ""))
        PlaceBtn(mhBtn, true)
    else
        PlaceBtn(mhBtn, false)
    end

    -- OH Poison Secure Medallion
    local ohBtn = self.utilBtns.ohPoison
    if showP and (state.hasOffhand or testing) then
        ohBtn:SetIcon(ohID and GetItemIconSafe(ohID) or 132273)
        ohBtn.tooltipTitle = (ohName or "Off-Hand Poison") .. (state.ohStone and " (+Stone)" or "")
        ohBtn.tooltipHint = "Left-click: Apply to Off Hand\nRight-click: Choose poison"
        if ohID then
            ohBtn:SetMacroAction("/use item:" .. ohID .. "\n/use 17", ohName, nil, function(b) OpenPoisonPicker(b, "OH") end)
        else
            ohBtn:SetMacroAction("", "Off-Hand Poison", nil, function(b) OpenPoisonPicker(b, "OH") end)
        end
        ohBtn.badgeText:SetText(ohCnt > 0 and tostring(ohCnt) or (state.ohStone and "S" or ""))
        PlaceBtn(ohBtn, true)
    else
        PlaceBtn(ohBtn, false)
    end

    -- Thistle Tea
    local teaBtn = self.utilBtns.tea
    if showC and (teaCnt > 0 or testing) then
        teaBtn:SetIcon(GetItemIconSafe(THISTLE_TEA_ID))
        teaBtn.tooltipTitle = "Thistle Tea"
        teaBtn.tooltipHint = "Restores 100 Energy."
        teaBtn:SetMacroAction("/use item:" .. THISTLE_TEA_ID, "Thistle Tea", nil, nil)
        teaBtn.badgeText:SetText(teaCnt > 0 and tostring(teaCnt) or "")
        PlaceBtn(teaBtn, true)
    else
        PlaceBtn(teaBtn, false)
    end

    -- Best Healing Potion
    local potBtn = self.utilBtns.potion
    if showC and (potID or testing) then
        local useID = potID or 13446
        potBtn:SetIcon(GetItemIconSafe(useID))
        potBtn.tooltipTitle = GetItemNameSafe(useID) or "Healing Potion"
        potBtn.tooltipHint = "Click to drink best healing potion."
        potBtn:SetMacroAction(potID and ("/use item:" .. potID) or "", potBtn.tooltipTitle, nil, nil)
        potBtn.badgeText:SetText(potCnt > 0 and tostring(potCnt) or "")
        PlaceBtn(potBtn, true)
    else
        PlaceBtn(potBtn, false)
    end

    -- Best Healthstone
    local hsBtn = self.utilBtns.healthstone
    if showC and (hsID or testing) then
        local useID = hsID or 5512
        hsBtn:SetIcon(GetItemIconSafe(useID))
        hsBtn.tooltipTitle = GetItemNameSafe(useID) or "Healthstone"
        hsBtn.tooltipHint = "Click to use Healthstone."
        hsBtn:SetMacroAction(hsID and ("/use item:" .. hsID) or "", hsBtn.tooltipTitle, nil, nil)
        hsBtn.badgeText:SetText(hsCnt > 0 and tostring(hsCnt) or "")
        PlaceBtn(hsBtn, true)
    else
        PlaceBtn(hsBtn, false)
    end

    if not InCombatLockdown() then
        self.utilFrame:SetSize(math.max(40, slotX - 6), 36)
    end
end

-- =========================================================================
-- Init
-- =========================================================================
function RG:Init(parentAnchor)
    self.anchor = parentAnchor
    state.spec = SD.GetEffectiveSpec()
    RefreshKnownSpells()

    local root = CreateFrame("Frame", "JimJimHUDRogueRoot", parentAnchor)
    root:SetAllPoints(parentAnchor)
    self.root = root

    -- 1. Bespoke Shadowsteel Daggers Artwork + Slash Arc Surges
    self.artLeft = root:CreateTexture(nil, "BACKGROUND", nil, -4)
    self.artLeft:SetTexture(HUD.MEDIA_PATH .. "Rogue\\RogueBladeLeft")
    self.artRight = root:CreateTexture(nil, "BACKGROUND", nil, -4)
    self.artRight:SetTexture(HUD.MEDIA_PATH .. "Rogue\\RogueBladeRight")
    self.surgeLeft = root:CreateTexture(nil, "BACKGROUND", nil, -3)
    self.surgeLeft:SetTexture(HUD.MEDIA_PATH .. "Rogue\\RogueSurgeLeft")
    self.surgeLeft:SetBlendMode("ADD"); self.surgeLeft:SetAlpha(0)
    self.surgeRight = root:CreateTexture(nil, "BACKGROUND", nil, -3)
    self.surgeRight:SetTexture(HUD.MEDIA_PATH .. "Rogue\\RogueSurgeRight")
    self.surgeRight:SetBlendMode("ADD"); self.surgeRight:SetAlpha(0)

    -- 2. Left Curved Energy Arc (Secret-Safe!) + Overcap Pulse Host
    local pal = Pal()
    self.energyArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDRogueEnergyArc",
        side = "LEFT", radius = 155, thickness = 15, segments = 64,
        trackColor = { 0.05, 0.03, 0.09, 0.86 }, trimColor = pal.glow,
        fillColor = pal.energy, fillColorEnd = pal.energyEnd,
    })
    self.energyArc:EnableNativeStatusBar()

    local ocHost = CreateFrame("Frame", nil, root)
    ocHost:SetSize(256, 512)
    ocHost:SetPoint("RIGHT", root, "CENTER", -105, 0)
    ocHost:SetAlpha(0)
    local ocGlow = ocHost:CreateTexture(nil, "BACKGROUND", nil, -2)
    ocGlow:SetAllPoints()
    ocGlow:SetTexture(HUD.MEDIA_PATH .. "Rogue\\RogueSurgeLeft")
    ocGlow:SetBlendMode("ADD")
    ocGlow:SetVertexColor(1.0, 0.84, 0.18, 0.85)
    local ocAnim = ocGlow:CreateAnimationGroup()
    ocAnim:SetLooping("BOUNCE")
    local ocA = ocAnim:CreateAnimation("Alpha")
    ocA:SetFromAlpha(0.25); ocA:SetToAlpha(0.95); ocA:SetDuration(0.32); ocA:SetSmoothing("IN_OUT")
    ocAnim:Play()
    self.overcapHost = ocHost

    -- 3. Dual Right Curved Arcs (Outer: Core Upkeep • Inner: Spec Burst / Window)
    self.buffArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDRogueBuffArc",
        side = "RIGHT", radius = 155, thickness = 15, segments = 64,
        trackColor = { 0.05, 0.03, 0.09, 0.86 }, trimColor = pal.glow,
        fillColor = pal.combo, fillColorEnd = pal.accent,
    })
    self.burstArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDRogueBurstArc",
        side = "RIGHT", radius = 142, thickness = 5, segments = 52,
        showBackdrop = true, showSpark = true,
        trackColor = { 0.05, 0.03, 0.09, 0.34 }, trimColor = pal.glow,
        fillColor = pal.accent,
    })

    -- 4. Secret-Safe 5-Segment Combo Points Bar (rg_combo)
    local cpFrame = CreateFrame("Frame", "JimJimHUDRogueCombo", UIParent)
    cpFrame:SetSize(256, 14)
    cpFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -124)
    cpFrame.segs = {}
    for i = 1, 5 do
        local sb = CreateFrame("StatusBar", nil, cpFrame)
        sb:SetSize(48, 12)
        sb:SetPoint("LEFT", (i - 1) * 52, 0)
        sb:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        sb:SetMinMaxValues(i - 1, i)
        sb:SetValue(0)
        local bg = sb:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(); bg:SetColorTexture(0.06, 0.04, 0.10, 0.88)
        cpFrame.segs[i] = sb
    end
    self.cpFrame = cpFrame

    -- 5. Dual Main-Hand + Off-Hand Swing Timer (rg_swing)
    local swFrame = CreateFrame("Frame", "JimJimHUDRogueSwing", UIParent, C.BACKDROP_TEMPLATE)
    swFrame:SetSize(256, 22)
    swFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -144)
    if swFrame.SetBackdrop then
        swFrame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        swFrame:SetBackdropColor(0.04, 0.03, 0.07, 0.88)
        swFrame:SetBackdropBorderColor(0.16, 0.14, 0.22, 0.95)
    end
    local mh = CreateFrame("StatusBar", nil, swFrame)
    mh:SetPoint("TOPLEFT", 2, -2); mh:SetPoint("TOPRIGHT", -2, -2); mh:SetHeight(9)
    mh:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8"); mh:SetMinMaxValues(0, 1)
    local oh = CreateFrame("StatusBar", nil, swFrame)
    oh:SetPoint("BOTTOMLEFT", 2, 2); oh:SetPoint("BOTTOMRIGHT", -2, 2); oh:SetHeight(7)
    oh:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8"); oh:SetMinMaxValues(0, 1)
    swFrame.mh = mh; swFrame.oh = oh
    self.swFrame = swFrame

    -- 6. Spec-Adaptive Ability Row (rg_abilities)
    local abFrame = CreateFrame("Frame", "JimJimHUDRogueAbilities", UIParent)
    abFrame:SetSize(336, 40)
    abFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 146)
    abFrame.tiles = {}
    for i = 1, 9 do
        local tile = CreateDaggerTile(abFrame, 34)
        tile:SetPoint("LEFT", (i - 1) * 38, 0)
        tile:Hide()
        abFrame.tiles[i] = tile
    end
    self.abFrame = abFrame

    -- 7. Forever Passive & Proc Badges Row (rg_badges: Poised, Cold Blood, Remorseless, Deadly Stacks)
    local badgeFrame = CreateFrame("Frame", "JimJimHUDRogueBadges", UIParent)
    badgeFrame:SetSize(140, 28)
    badgeFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 114)
    badgeFrame.tiles = {}
    for i = 1, 4 do
        local t = CreateDaggerTile(badgeFrame, 26)
        t:SetPoint("LEFT", (i - 1) * 34, 0)
        t:Hide()
        badgeFrame.tiles[i] = t
    end
    self.badgeFrame = badgeFrame

    -- 8. Cooldown Row (rg_cooldowns)
    local cdFrame = CreateFrame("Frame", "JimJimHUDRogueCDs", UIParent)
    cdFrame:SetSize(336, 36)
    cdFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -176)
    cdFrame.tiles = {}
    for i = 1, 10 do
        local tile = CreateDaggerTile(cdFrame, 30)
        tile:SetPoint("LEFT", (i - 1) * 34, 0)
        tile:Hide()
        cdFrame.tiles[i] = tile
    end
    self.cdFrame = cdFrame

    -- 9. Expanded 5-Row Buff Timer Bars (rg_aurabars: AR, BF, GS, Venom, Boot Knife, SnD, Envenom, Premed, Evasion, Sprint)
    local auraFrame = CreateFrame("Frame", "JimJimHUDRogueAuraBars", UIParent)
    auraFrame:SetSize(256, 80)
    auraFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -78)
    auraFrame.bars = {}
    for i = 1, 5 do
        local b = CreateFrame("StatusBar", nil, auraFrame)
        b:SetSize(256, 13)
        b:SetPoint("TOPLEFT", 0, -(i - 1) * 16)
        b:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        b:SetMinMaxValues(0, 1)
        local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.05, 0.03, 0.09, 0.85)
        b.icon = b:CreateTexture(nil, "OVERLAY"); b.icon:SetSize(13, 13); b.icon:SetPoint("LEFT", 0, 0); b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.label:SetPoint("LEFT", b.icon, "RIGHT", 4, 0)
        b.time = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.time:SetPoint("RIGHT", -3, 0)
        b:Hide()
        auraFrame.bars[i] = b
    end
    self.auraFrame = auraFrame

    -- 10. CC Timers (rg_cc: Sap, Blind, Gouge, Cheap Shot, Kidney Shot)
    local ccFrame = CreateFrame("Frame", "JimJimHUDRogueCC", UIParent)
    ccFrame:SetSize(190, 66)
    ccFrame:SetPoint("CENTER", UIParent, "CENTER", 230, -60)
    ccFrame.bars = {}
    for i = 1, 4 do
        local b = CreateFrame("StatusBar", nil, ccFrame)
        b:SetSize(190, 14)
        b:SetPoint("TOPLEFT", 0, -(i - 1) * 17)
        b:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        b:SetMinMaxValues(0, 1)
        local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.05, 0.04, 0.10, 0.88)
        b.icon = b:CreateTexture(nil, "OVERLAY"); b.icon:SetSize(14, 14); b.icon:SetPoint("LEFT", 0, 0); b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.label:SetPoint("LEFT", b.icon, "RIGHT", 4, 0)
        b.time = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.time:SetPoint("RIGHT", -3, 0)
        b:Hide()
        ccFrame.bars[i] = b
    end
    self.ccFrame = ccFrame

    -- 11. Mirrored Riposte / Ghostly Strike Proc Alerts
    local procL = CreateDaggerTile(root, 48); procL:SetPoint("RIGHT", root, "CENTER", -196, 0); procL:Hide()
    local procR = CreateDaggerTile(root, 48); procR:SetPoint("LEFT", root, "CENTER", 196, 0); procR:Hide()
    procR.icon:SetTexCoord(0.92, 0.08, 0.08, 0.92)
    self.procL = procL; self.procR = procR

    -- 12. Kick Interrupt Alert (rg_kick)
    local kickFrame = CreateFrame("Frame", "JimJimHUDRogueKick", UIParent)
    kickFrame:SetSize(50, 50)
    kickFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 68)
    kickFrame:SetFrameStrata("HIGH")
    kickFrame:Hide()
    local kt = CreateDaggerTile(kickFrame, 48)
    kt:SetPoint("CENTER"); kt.icon:SetTexture(132219); kt.ring:SetVertexColor(1, 0.25, 0.18)
    local kLbl = kickFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    kLbl:SetPoint("TOP", kickFrame, "BOTTOM", 0, -2); kLbl:SetTextColor(1, 0.28, 0.2); kLbl:SetText("KICK!")
    local kSpell = kickFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    kSpell:SetPoint("BOTTOM", kickFrame, "TOP", 0, 2)
    kickFrame.tile = kt; kickFrame.lbl = kLbl; kickFrame.spellText = kSpell
    self.kickFrame = kickFrame

    -- 13. Feint / Vanish Threat Prompt (rg_feint)
    local feintHost = CreateFrame("Frame", "JimJimHUDRogueFeint", UIParent)
    feintHost:SetSize(46, 46)
    feintHost:SetPoint("CENTER", UIParent, "CENTER", -228, -56)
    feintHost:SetFrameStrata("HIGH")
    feintHost:Hide()
    local ft = CreateDaggerTile(feintHost, 44)
    ft:SetPoint("CENTER"); ft.icon:SetTexture(132294)
    local fLbl = feintHost:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fLbl:SetPoint("TOP", feintHost, "BOTTOM", 0, -2)
    local fPct = feintHost:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fPct:SetPoint("BOTTOM", feintHost, "TOP", 0, 2)
    feintHost.tile = ft; feintHost.lbl = fLbl; feintHost.pctText = fPct
    self.feintHost = feintHost

    -- 14. Secret-Safe Low Health Alert + 5-Escape Bar (rg_lowhp)
    local lowHpHost = CreateFrame("Frame", "JimJimHUDRogueLowHP", UIParent)
    lowHpHost:SetSize(220, 58)
    lowHpHost:SetPoint("CENTER", UIParent, "CENTER", 0, -22)
    lowHpHost:SetFrameStrata("HIGH")
    lowHpHost:Hide()
    local lowHpInner = CreateFrame("Frame", nil, lowHpHost)
    lowHpInner:SetAllPoints()
    local lhTxt = lowHpInner:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    lhTxt:SetPoint("TOP", 0, 0); lhTxt:SetTextColor(1, 0.18, 0.14); lhTxt:SetText("BAIL OUT!")
    lowHpHost.escapes = {}
    for i, eDef in ipairs(ESCAPE_DEFS) do
        local et = CreateDaggerTile(lowHpInner, 30)
        et:SetPoint("TOPLEFT", 28 + (i - 1) * 34, -22)
        et.icon:SetTexture(eDef.icon)
        lowHpHost.escapes[i] = et
    end
    local lhAnim = lowHpInner:CreateAnimationGroup()
    lhAnim:SetLooping("BOUNCE")
    local lha = lhAnim:CreateAnimation("Alpha")
    lha:SetFromAlpha(1); lha:SetToAlpha(0.45); lha:SetDuration(0.45); lha:SetSmoothing("IN_OUT")
    lhAnim:Play()
    self.lowHpHost = lowHpHost

    -- 15. Combat Cues Banner (rg_cues)
    local cueFrame = CreateFrame("Frame", "JimJimHUDRogueCues", UIParent)
    cueFrame:SetSize(280, 22)
    cueFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 194)
    local cueText = cueFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    cueText:SetPoint("CENTER")
    cueFrame.text = cueText
    self.cueFrame = cueFrame

    -- 16. Stealth Detection Eye (rg_stealth)
    local stealthFrame = CreateFrame("Frame", "JimJimHUDRogueStealthEye", UIParent)
    stealthFrame:SetSize(44, 44)
    stealthFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 22)
    stealthFrame:Hide()
    local stTile = CreateDaggerTile(stealthFrame, 38)
    stTile:SetPoint("CENTER"); stTile.icon:SetTexture(132320)
    local stText = stealthFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    stText:SetPoint("TOP", stealthFrame, "BOTTOM", 0, -2)
    stealthFrame.tile = stTile; stealthFrame.text = stText
    self.stealthFrame = stealthFrame

    -- 17. Interactive Secure Poison & Consumables Bar (rg_utility — ZERO raw :SetAttribute!)
    self.poisonFlyout = SB:CreatePickerFlyout("JimJimHUDRoguePoisonFlyout")
    local utilFrame = CreateFrame("Frame", "JimJimHUDRogueUtility", UIParent)
    utilFrame:SetSize(196, 36)
    utilFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -214)
    self.utilFrame = utilFrame
    self.utilBtns = {
        mhPoison    = SB:CreateMedallion(utilFrame, "JimJimHUDRogueMHPoison",    34, pal.accent, RG_RING),
        ohPoison    = SB:CreateMedallion(utilFrame, "JimJimHUDRogueOHPoison",    34, pal.accent, RG_RING),
        tea         = SB:CreateMedallion(utilFrame, "JimJimHUDRogueThistleTea",  34, { 0.34, 0.90, 0.44 }, RG_RING),
        potion      = SB:CreateMedallion(utilFrame, "JimJimHUDRogueHealPotion",  34, { 0.96, 0.30, 0.28 }, RG_RING),
        healthstone = SB:CreateMedallion(utilFrame, "JimJimHUDRogueHealthstone", 34, { 0.28, 0.92, 0.50 }, RG_RING),
    }

    -- 18. OOC Poison Reminder Text
    local poisonText = root:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    poisonText:SetPoint("CENTER", UIParent, "CENTER", 0, 92)
    self.poisonText = poisonText

    -- Edit Mode Registration
    if EM then
        local function Reg(id, fr, lbl, dx, dy, tab)
            EM:RegisterElement(id, {
                frame = fr, label = lbl,
                getDefaultPos = function() return dx, dy end,
                settingsTab = tab,
                onEditToggle = function(active)
                    state.editShown = active
                    if active then
                        fr:Show()
                        fr:SetAlpha(1)
                    end
                    self:RefreshUtilityButtons(true)
                end,
            })
        end
        Reg("rg_combo",     cpFrame,      "Rogue Combo Points",        0, -124, "rg_bars")
        Reg("rg_swing",     swFrame,      "Rogue MH/OH Swing",         0, -144, "rg_bars")
        Reg("rg_abilities", abFrame,      "Rogue Ability Row",         0,  146, "rg_ab")
        Reg("rg_badges",    badgeFrame,   "Rogue Passives & Deadly",   0,  114, "rg_ab")
        Reg("rg_cooldowns", cdFrame,      "Rogue Cooldowns",           0, -176, "rg_cd")
        Reg("rg_aurabars",  auraFrame,    "Buff Timer Bars (5)",       0,  -78, "rg_bars")
        Reg("rg_cc",        ccFrame,      "CC Timers (Sap/Blind/...)", 230, -60, "rg_bars")
        Reg("rg_kick",      kickFrame,    "Kick Interrupt Alert",      0,   68, "rg_alerts")
        Reg("rg_feint",     feintHost,    "Feint / Vanish Prompt",   -228, -56, "rg_alerts")
        Reg("rg_lowhp",     lowHpHost,    "BAIL OUT! (Escapes)",       0,  -22, "rg_alerts")
        Reg("rg_cues",      cueFrame,     "Combat Cues Banner",        0,  194, "rg_alerts")
        Reg("rg_stealth",   stealthFrame, "Stealth Detection Eye",     0,   22, "rg_alerts")
        Reg("rg_utility",   utilFrame,    "Poisons & Consumables",     0, -214, "rg_util")
    end

    -- Events (ZERO CLEU!)
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("ADDON_LOADED")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("PLAYER_SWING")
    ev:RegisterEvent("PLAYER_ENTER_COMBAT")
    ev:RegisterEvent("PLAYER_LEAVE_COMBAT")
    ev:RegisterUnitEvent("UNIT_COMBAT", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    ev:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
    ev:RegisterUnitEvent("UNIT_AURA", "player")
    ev:RegisterEvent("UNIT_HEALTH")
    ev:RegisterEvent("UNIT_SPELLCAST_START")
    ev:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
    ev:RegisterEvent("UNIT_SPELLCAST_STOP")
    ev:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
    ev:RegisterEvent("UNIT_SPELLCAST_INTERRUPTIBLE")
    ev:RegisterEvent("UNIT_SPELLCAST_NOT_INTERRUPTIBLE")
    ev:RegisterEvent("UI_ERROR_MESSAGE")
    ev:RegisterEvent("BAG_UPDATE_DELAYED")
    ev:RegisterEvent("PLAYER_TARGET_CHANGED")
    ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
        local now = GetTime()
        if event == "ADDON_LOADED" and arg1 == "Blizzard_SwingTimer" then
            BindNativeSwingTimer()
        elseif event == "PLAYER_ENTERING_WORLD" then
            BindNativeSwingTimer()
            RefreshKnownSpells()
        elseif event == "PLAYER_ENTER_COMBAT" then
            state.autoAttacking = true
        elseif event == "PLAYER_LEAVE_COMBAT" then
            state.autoAttacking = false
        elseif event == "PLAYER_SWING" then
            local dur = C.SafeNumber(arg1)
            local stype = C.SafeNumber(arg2)
            local ohType = (Enum and Enum.PlayerSwingType and Enum.PlayerSwingType.OffHand) or 1
            if stype == ohType then
                if dur and dur > 0.3 then state.ohDur = dur end
                state.ohStart = now; state.ohEnd = now + state.ohDur
            else
                if dur and dur > 0.3 then state.mhDur = dur end
                state.mhStart = now; state.mhEnd = now + state.mhDur
            end
        elseif event == "UNIT_COMBAT" and arg1 == "player" and not C.IsSecret(arg2) and arg2 == "PARRY" then
            if state.mhEnd > now and state.mhDur > 0.3 then
                local rem = state.mhEnd - now
                local fl = state.mhDur * 0.20
                if rem > fl then
                    state.mhEnd = now + math.max(fl, rem - state.mhDur * 0.40)
                    state.mhStart = state.mhEnd - state.mhDur
                end
            end
        elseif event == "UI_ERROR_MESSAGE" then
            local msg = C.SafeString(arg2)
            if msg then
                local low = msg:lower()
                if (SPELL_FAILED_NOT_BEHIND and msg == SPELL_FAILED_NOT_BEHIND) or low:find("must be behind") then
                    if GetDB().showCues then SetTimedCue("GET BEHIND!", 1.0, 0.72, 0.16, 1.8, false) end
                elseif (SPELL_FAILED_AURA_BOUNCED and msg == SPELL_FAILED_AURA_BOUNCED) and (now - state.exposeAt) < 1.2 then
                    if GetDB().showCues then SetTimedCue("EXPOSE ARMOR OVERWRITTEN!", 1.0, 0.45, 0.2, 3.0, true) end
                    state.exposeAt = 0
                elseif low:find("immune") and state.lastCastName and state.lastCastNPC and (now - state.lastCastAt) < 1.0 then
                    local st = GetImmuneStore()
                    st[state.lastCastNPC] = st[state.lastCastNPC] or {}
                    st[state.lastCastNPC][state.lastCastName] = true
                    if GetDB().showCues then SetTimedCue("IMMUNE: " .. state.lastCastName, 1.0, 0.82, 0.25, 2.5, false) end
                end
            end
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            local sid = C.SafeNumber(arg3)
            local nm = sid and C.GetSpellName(sid) or nil
            if nm then
                state.lastCastName = nm
                state.lastCastAt = now
                state.lastCastTarget = C.GetUnitNameSafe("target")
                state.lastCastNPC = GetNpcID("target")

                if nm == "Ghostly Strike" then
                    state.gsWindowEnd = now + 7.0
                    SetCastTimer("ghostly", "Ghostly Strike", 136136, 7.0, Pal().accent)
                    if HUD.RunReport then HUD.RunReport:RecordMetric("ghostlyUsed", 1) end
                    TriggerSlashSurge(Pal().accent, 1.0)
                elseif nm == "Ambush" or nm == "Garrote" then
                    state.gsWindowEnd = 0
                    state.castTimers["ghostly"] = nil
                    TriggerSlashSurge(Pal().comboFull, 0.9)
                elseif nm == "Blade Flurry" then
                    SetCastTimer("flurry", "Blade Flurry", 132350, 15.0, { 0.96, 0.34, 0.24 })
                    if HUD.RunReport then HUD.RunReport:RecordMetric("cdBurstUsed", 1) end
                    TriggerSlashSurge({ 0.96, 0.34, 0.24 }, 1.15)
                elseif nm == "Adrenaline Rush" then
                    SetCastTimer("adren", "Adrenaline Rush", 136206, 15.0, { 1.00, 0.88, 0.24 })
                    if HUD.RunReport then HUD.RunReport:RecordMetric("cdBurstUsed", 1) end
                    TriggerSlashSurge({ 1.00, 0.88, 0.24 }, 1.2)
                elseif nm == "Evasion" then
                    SetCastTimer("evasion", "Evasion", 136205, 15.0, { 0.44, 0.78, 0.98 })
                elseif nm == "Sprint" then
                    SetCastTimer("sprint", "Sprint", 132307, 15.0, { 0.96, 0.72, 0.24 })
                elseif nm == "Premeditation" then
                    SetCastTimer("premed", "Premeditation", 136183, 20.0, { 0.25, 0.80, 0.75 })
                elseif nm == "Cold Blood" then
                    state.coldBloodUp = true
                    if HUD.RunReport then HUD.RunReport:RecordMetric("cdBurstUsed", 1) end
                    TriggerSlashSurge({ 0.36, 0.86, 1.00 }, 1.0)
                elseif nm == "Shadowstep" then
                    if HUD.RunReport then HUD.RunReport:RecordMetric("cdBurstUsed", 1) end
                    TriggerSlashSurge(Pal().glow, 1.0)
                elseif nm == "Shank" then
                    if state.knowsVenom then
                        SetCastTimer("venom", "Venom", 132287, GetCharDB().venomDur or 6.0, { 0.36, 0.90, 0.24 })
                    end
                    if state.knowsBootKnife then
                        SetCastTimer("bootknife", "Boot Knife", 132320, 10.0, { 0.78, 0.80, 0.88 })
                    end
                    TriggerSlashSurge({ 0.36, 0.90, 0.24 }, 0.75)
                elseif nm == "Riposte" then
                    if HUD.RunReport then HUD.RunReport:RecordMetric("riposteUsed", 1) end
                    TriggerSlashSurge(Pal().glow, 0.85)
                elseif nm == "Kick" then
                    if HUD.RunReport then HUD.RunReport:RecordMetric("kicksLanded", 1) end
                    if GetDB().announceKick and state.lastTargetCast and (IsInGroup and IsInGroup()) then
                        local ch = (IsInGroup and Enum and Enum.ChatType and IsInGroup(2) and "INSTANCE_CHAT") or (IsInRaid and IsInRaid() and "RAID") or "PARTY"
                        local tn = C.GetUnitNameSafe("target") or "target"
                        if SendChatMessage then
                            pcall(SendChatMessage, string.format("Interrupted %s's %s!", tn, state.lastTargetCast), ch)
                        end
                    end
                elseif nm == "Expose Armor" then
                    state.exposeAt = now
                    state.exposeGuid = C.GetUnitGUIDSafe("target")
                elseif nm == "Slice and Dice" then
                    local cp = (not state.cpSecret and state.cpKnown > 0) and math.min(5, state.cpKnown) or 3
                    SetCastTimer("snd", "Slice and Dice", 132306, 9 + 3 * cp, Pal().combo)
                elseif nm == "Envenom" then
                    local cp = (not state.cpSecret and state.cpKnown > 0) and math.min(5, state.cpKnown) or 5
                    SetCastTimer("envenom", "Envenom", 132287, cp + 1, { 0.24, 0.90, 0.44 })
                elseif nm == "Death Mark" or nm == "Marked for Death" then
                    SetCastTimer("deathmark", "Death Mark", 136149, 6.0, { 0.72, 0.28, 0.96 })
                    if HUD.RunReport then HUD.RunReport:RecordMetric("cdBurstUsed", 1) end
                    TriggerSlashSurge({ 0.72, 0.28, 0.96 }, 1.0)
                elseif nm == "Hemorrhage" then
                    SetCastTimer("hemo", "Hemorrhage", 136168, 15.0, { 0.88, 0.30, 0.20 })
                elseif state.racialByName and state.racialByName[nm] then
                    local rDef = state.racialByName[nm]
                    if rDef.dur and rDef.dur > 0 then
                        SetCastTimer("racial", nm, rDef.icon, rDef.dur, rDef.color or Pal().accent)
                    end
                end

                if FINISHERS[nm] then
                    state.castTimers["bootknife"] = nil
                    state.castTimers["premed"] = nil
                    if (not state.cpSecret) and state.cpKnown >= 5 then
                        if HUD.RunReport then HUD.RunReport:RecordMetric("finishers5CP", 1) end
                        TriggerSlashSurge(Pal().comboFull, 1.0)
                    end
                end
                if CB_CONSUMERS[nm] then
                    state.coldBloodUp = false
                    state.poisedUp = false
                end

                -- Record CC Timer
                local ccKey = CC_BY_NAME[nm]
                if ccKey then
                    local tGuid = C.GetUnitGUIDSafe("target")
                    local tName = C.GetUnitNameSafe("target") or "Target"
                    local dur = 4
                    if ccKey == "sap" then
                        dur = (sid == 6770 and 25) or (sid == 2070 and 35) or 45
                        local cap = state.knowsQuickGetaway and 2 or 1
                        local nSap = 0
                        for i = #state.ccActive, 1, -1 do
                            if state.ccActive[i].key == "sap" then
                                nSap = nSap + 1
                                if nSap >= cap then table.remove(state.ccActive, i) end
                            end
                        end
                    elseif ccKey == "blind" then
                        dur = 10
                    elseif ccKey == "kidney" then
                        local cp = (not state.cpSecret and state.cpKnown > 0) and math.min(5, state.cpKnown) or 5
                        dur = cp + ((sid == 8643) and 1 or 0)
                    end
                    for i = #state.ccActive, 1, -1 do
                        if state.ccActive[i].key == ccKey and state.ccActive[i].guid == tGuid then
                            table.remove(state.ccActive, i)
                        end
                    end
                    state.ccActive[#state.ccActive + 1] = {
                        key = ccKey, guid = tGuid, name = CC_SPELLS[ccKey].name,
                        who = tName, icon = CC_SPELLS[ccKey].icon,
                        color = CC_SPELLS[ccKey].color, endT = now + dur, dur = dur, castAt = now,
                    }
                end
            end
        elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED" or event == "PLAYER_REGEN_ENABLED" then
            if event == "PLAYER_EQUIPMENT_CHANGED" then RefreshKnownSpells() end
            state.lastTipScan = 0
            self:RefreshUtilityButtons(false)
        end
        HUD:WakeUpdate()
    end)

    self:ApplyLayout()
    self:RefreshUtilityButtons(true)
    BindNativeSwingTimer()
end

function RG:ApplyLayout()
    if not self.root then return end
    local db = GetDB()
    local pal = Pal()
    local R = JimJimHUDDB.arcRadius or 155
    local sc = R / 155.0
    local off = 105 * sc
    local showArt = (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false)
    self.artLeft:SetShown(showArt); self.artRight:SetShown(showArt)
    self.surgeLeft:SetShown(showArt); self.surgeRight:SetShown(showArt)
    if showArt then
        self.artLeft:SetSize(256 * sc, 512 * sc); self.artLeft:ClearAllPoints(); self.artLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
        self.artRight:SetSize(256 * sc, 512 * sc); self.artRight:ClearAllPoints(); self.artRight:SetPoint("LEFT", self.root, "CENTER", off, 0)
        self.surgeLeft:SetSize(256 * sc, 512 * sc); self.surgeLeft:ClearAllPoints(); self.surgeLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
        self.surgeRight:SetSize(256 * sc, 512 * sc); self.surgeRight:ClearAllPoints(); self.surgeRight:SetPoint("LEFT", self.root, "CENTER", off, 0)
    end
    self.overcapHost:SetSize(256 * sc, 512 * sc)
    self.overcapHost:ClearAllPoints(); self.overcapHost:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
    self.energyArc:SetGeometry(R, 15); self.energyArc:SetShown(db.showEnergyArc ~= false)
    self.energyArc:SetTrimColor(pal.glow[1], pal.glow[2], pal.glow[3], 0.72)
    self.buffArc:SetGeometry(R, 15); self.buffArc:SetShown(db.showBuffArc ~= false)
    self.buffArc:SetTrimColor(pal.glow[1], pal.glow[2], pal.glow[3], 0.72)
    local isThin = (not JimJimHUDDB or JimJimHUDDB.arcStyle ~= "thick")
    local innerR = math.max(96, R - (isThin and 13 or 22))
    local innerTh = isThin and 5.0 or 7.0
    self.burstArc:SetGeometry(innerR, innerTh)
    self.burstArc:SetTrimColor(pal.glow[1], pal.glow[2], pal.glow[3], 0.48)
    self.burstArc:SetShown((db.showBuffArc ~= false) and (db.showBurstArc ~= false))
    local topRad = math.rad(self.burstArc.topDeg or 42)
    self.burstArc.valueText:ClearAllPoints()
    self.burstArc.valueText:SetPoint("CENTER", self.burstArc, "CENTER", (innerR + 14) * math.cos(topRad) + 18, (innerR + 14) * math.sin(topRad) + 8)
    self.burstArc.labelText:ClearAllPoints()
    self.burstArc.labelText:SetPoint("TOP", self.burstArc.valueText, "BOTTOM", 0, -1)
    self.cpFrame:SetShown(db.showCombo ~= false)
    self.swFrame:SetShown(db.showSwing ~= false)
    self.abFrame:SetShown(db.showAbilities ~= false)
    self.badgeFrame:SetShown(db.showBadges ~= false)
    self.cdFrame:SetShown(db.showCooldowns ~= false)
    self.auraFrame:SetShown(db.showAuraBars ~= false)
    self.ccFrame:SetShown(db.showCC ~= false)
    self.cueFrame:SetShown(db.showCues ~= false)
    if not InCombatLockdown() then
        self.utilFrame:SetShown((db.showPoisonBtns ~= false) or (db.showConsumables ~= false))
    end
    self:RefreshUtilityButtons(true)
end

function RG:IsIdle()
    if state.editShown or state.gsPreview or state.ripostePreview or state.kickPreview
        or state.lowHpPreview or state.feintPreview or state.stealthPreview then
        return false
    end
    local now = GetTime()
    if state.mhEnd > now or state.ohEnd > now or state.nativeActive.mh or state.nativeActive.oh or state.gsWindowEnd > now or state.cueUntil > now then return false end
    if (now - (state.surgeStart or 0)) < (state.surgeDur or 0) then return false end
    if state.riposteUp or state.poisedUp or state.coldBloodUp or state.remorseEnd > now then return false end
    if next(state.castTimers) ~= nil or #state.ccActive > 0 or next(state.activeBuffs) ~= nil then return false end
    if state.stealthLevel ~= "HIDDEN" then return false end
    return true
end

function RG:OnUpdate(elapsed)
    if not self.root then return end
    local db = GetDB()
    local pal = Pal()
    local now = GetTime()
    SyncAurasAndPoisons()

    -- Active buff durations (real aura / CDM first, cast-duration fallback second)
    local arRem, arDur = GetActiveTimer("Adrenaline Rush", "adren")
    local bfRem, bfDur = GetActiveTimer("Blade Flurry", "flurry")
    local gsAuraRem, gsAuraDur = GetActiveTimer("Ghostly Strike", "ghostly")
    local gsRem = state.gsPreview and 5.2 or math.max(gsAuraRem, math.max(0, state.gsWindowEnd - now))
    local venRem, venDur = GetActiveTimer("Venom", "venom")
    local bkRem, bkDur = GetActiveTimer("Boot Knife", "bootknife")
    local sndRem, sndDur = GetActiveTimer("Slice and Dice", "snd")
    local envRem, envDur = GetActiveTimer("Envenom", "envenom")
    local dmRem, dmDur = GetTargetTimer("Death Mark", "deathmark")
    local hemoRem, hemoDur = GetTargetTimer("Hemorrhage", "hemo")
    local remRem = math.max(0, (state.remorseEnd or 0) - now)
    local racTimer = state.castTimers["racial"]
    local racRem = (racTimer and racTimer.endT > now) and (racTimer.endT - now) or 0
    local prRem, prDur = GetActiveTimer("Premeditation", "premed")
    local evRem, evDur = GetActiveTimer("Evasion", "evasion")
    local spRem, spDur = GetActiveTimer("Sprint", "sprint")

    -- Run Report uptimes
    if HUD.inCombat and HUD.RunReport then
        if sndRem > 0 then HUD.RunReport:AddUptime("sndUp", elapsed) end
        if bfRem > 0 or arRem > 0 then HUD.RunReport:AddUptime("burstUp", elapsed) end
        if envRem > 0 then HUD.RunReport:AddUptime("envenomUp", elapsed) end
        if state.targetDebuffs["Rupture"] then HUD.RunReport:AddUptime("ruptureUp", elapsed) end
        if state.targetDebuffs["Garrote"] then HUD.RunReport:AddUptime("garroteUp", elapsed) end
        if state.targetDebuffs["Expose Armor"] then HUD.RunReport:AddUptime("exposeUp", elapsed) end
    end

    -- 1. Left Energy Arc (Secret-Safe!) + Energy Overcap Pulse
    if db.showEnergyArc ~= false and UnitPower and UnitPowerMax then
        local rawCur, rawMax = UnitPower("player", EN_TYPE), UnitPowerMax("player", EN_TYPE)
        if C.IsSecret(rawCur) or C.IsSecret(rawMax) then
            state.energySecret = true
            self.energyArc:SetNativeSecretValue(rawCur, rawMax, pal.energy[1], pal.energy[2], pal.energy[3])
            pcall(self.energyArc.valueText.SetFormattedText, self.energyArc.valueText, "%d", rawCur)
            self.energyArc.labelText:SetText("ENERGY")
            if db.showOvercap and HUD.inCombat and UnitPowerPercent then
                local at = db.overcapAt or 90
                if state.capCurveAt ~= at then
                    state.capCurveAt = at
                    state.capCurve = BuildStepCurve(0, 0, at / 100, 1, 1, 1)
                end
                if state.capCurve then
                    local ok, v = pcall(UnitPowerPercent, "player", EN_TYPE, false, state.capCurve)
                    if ok and v ~= nil then
                        self.overcapHost:Show()
                        pcall(self.overcapHost.SetAlpha, self.overcapHost, v)
                    else
                        self.overcapHost:SetAlpha(0)
                    end
                else
                    self.overcapHost:SetAlpha(0)
                end
            else
                self.overcapHost:SetAlpha(0)
            end
        else
            state.energySecret = false
            local cur, mx = C.SafeNumber(rawCur) or 0, math.max(1, C.SafeNumber(rawMax) or 100)
            state.energyPct = (cur / mx) * 100
            local overcap = db.showOvercap and HUD.inCombat and (state.energyPct >= (db.overcapAt or 90))
            if overcap then
                self.energyArc:SetColor(1.00, 0.86, 0.16, 1.00, 0.42, 0.18)
                self.overcapHost:Show(); self.overcapHost:SetAlpha(0.9)
            else
                self.energyArc:SetColor(pal.energy[1], pal.energy[2], pal.energy[3], pal.energyEnd[1], pal.energyEnd[2], pal.energyEnd[3])
                self.overcapHost:SetAlpha(0)
            end
            self.energyArc:SetValue(cur / mx)
            self.energyArc.valueText:SetText(tostring(math.floor(cur + 0.5)))
            self.energyArc.labelText:SetText(overcap and "SPEND!" or "ENERGY")
        end
    else
        self.overcapHost:SetAlpha(0)
    end

    -- 2. Dual Right Arcs (Outer: Core Upkeep • Inner: Spec Burst / Window)
    if db.showBuffArc ~= false then
        local outerShows = nil
        if HUD.testMode then
            local simRem = 18 - (now % 18)
            local warn = (simRem < 3.0)
            if warn then
                self.buffArc:SetColor(1.00, 0.68, 0.14)
            else
                self.buffArc:SetColor(pal.combo[1], pal.combo[2], pal.combo[3])
            end
            self.buffArc:SetValue(math.min(1, simRem / 18.0))
            self.buffArc.valueText:SetText(FormatShort(simRem))
            self.buffArc.labelText:SetText(warn and "REFRESH SnD" or "SLICE & DICE")
            outerShows = "snd"
        elseif sndRem > 0 then
            local warn = (sndRem < 3.0)
            if warn then
                self.buffArc:SetColor(1.00, 0.68, 0.14)
            else
                self.buffArc:SetColor(pal.combo[1], pal.combo[2], pal.combo[3])
            end
            self.buffArc:SetValue(math.min(1, sndRem / math.max(0.1, sndDur)))
            self.buffArc.valueText:SetText(FormatShort(sndRem))
            self.buffArc.labelText:SetText(warn and "REFRESH SnD" or "SLICE & DICE")
            outerShows = "snd"
        elseif state.spec == "Assassination" and envRem > 0 then
            self.buffArc:SetColor(0.24, 0.90, 0.44)
            self.buffArc:SetValue(math.min(1, envRem / math.max(0.1, envDur)))
            self.buffArc.valueText:SetText(FormatShort(envRem))
            self.buffArc.labelText:SetText("ENVENOM")
            outerShows = "envenom"
        elseif state.spec == "Subtlety" and hemoRem > 0 then
            self.buffArc:SetColor(0.88, 0.30, 0.20)
            self.buffArc:SetValue(math.min(1, hemoRem / math.max(0.1, hemoDur)))
            self.buffArc.valueText:SetText(FormatShort(hemoRem))
            self.buffArc.labelText:SetText("HEMORRHAGE")
            outerShows = "hemo"
        elseif state.spec == "Subtlety" and prRem > 0 then
            self.buffArc:SetColor(0.25, 0.80, 0.75)
            self.buffArc:SetValue(math.min(1, prRem / math.max(0.1, prDur)))
            self.buffArc.valueText:SetText(FormatShort(prRem))
            self.buffArc.labelText:SetText("PREMED")
            outerShows = "premed"
        else
            self.buffArc:SetValue(0); self.buffArc.valueText:SetText(""); self.buffArc.labelText:SetText("")
        end

        if db.showBurstArc ~= false then
            local function SetBurst(pct, r, g, b, valTxt, lblTxt)
                self.burstArc:SetColor(r, g, b)
                self.burstArc:SetValue(pct)
                self.burstArc.valueText:SetText(valTxt)
                self.burstArc.labelText:SetText(lblTxt)
            end

            if HUD.testMode then
                if state.spec == "Assassination" then
                    local sim = 6.0 - (now % 6.0)
                    SetBurst(sim / 6.0, 0.36, 0.90, 0.24, FormatShort(sim), "VENOM")
                elseif state.spec == "Subtlety" then
                    local sim = 6.0 - (now % 6.0)
                    SetBurst(sim / 6.0, 0.72, 0.28, 0.96, FormatShort(sim), "DEATH MARK")
                else
                    local sim = 15.0 - (now % 15.0)
                    if (math.floor(now / 15.0) % 2) == 0 then
                        SetBurst(sim / 15.0, 0.96, 0.34, 0.24, FormatShort(sim), "BLADE FLURRY")
                    else
                        SetBurst(sim / 15.0, 1.00, 0.88, 0.24, FormatShort(sim), "ADRENALINE")
                    end
                end
            elseif state.spec == "Assassination" then
                if venRem > 0 then
                    SetBurst(math.min(1, venRem / math.max(0.1, venDur)), 0.36, 0.90, 0.24, FormatShort(venRem), "VENOM")
                elseif envRem > 0 and outerShows ~= "envenom" then
                    SetBurst(math.min(1, envRem / math.max(0.1, envDur)), 0.24, 0.90, 0.44, FormatShort(envRem), "ENVENOM")
                elseif state.coldBloodUp then
                    SetBurst(1.0, 0.36, 0.88, 1.00, "CRIT", "COLD BLOOD")
                elseif remRem > 0 then
                    SetBurst(math.min(1, remRem / 20.0), 1.00, 0.62, 0.20, FormatShort(remRem), "REMORSELESS")
                elseif arRem > 0 then
                    SetBurst(math.min(1, arRem / math.max(0.1, arDur)), 1.00, 0.88, 0.24, FormatShort(arRem), "ADRENALINE")
                elseif bfRem > 0 then
                    SetBurst(math.min(1, bfRem / math.max(0.1, bfDur)), 0.96, 0.34, 0.24, FormatShort(bfRem), "BLADE FLURRY")
                elseif gsRem > 0 then
                    SetBurst(math.min(1, gsRem / 7.0), pal.accent[1], pal.accent[2], pal.accent[3], FormatShort(gsRem), "GS WINDOW")
                elseif evRem > 0 then
                    SetBurst(math.min(1, evRem / math.max(0.1, evDur)), 0.44, 0.78, 0.98, FormatShort(evRem), "EVASION")
                elseif spRem > 0 then
                    SetBurst(math.min(1, spRem / math.max(0.1, spDur)), 0.96, 0.72, 0.24, FormatShort(spRem), "SPRINT")
                elseif racRem > 0 then
                    local rc = racTimer.col or pal.accent
                    SetBurst(math.min(1, racRem / math.max(0.1, racTimer.dur)), rc[1], rc[2], rc[3], FormatShort(racRem), racTimer.name:upper())
                else
                    self.burstArc:SetValue(0); self.burstArc.valueText:SetText(""); self.burstArc.labelText:SetText("")
                end
            elseif state.spec == "Subtlety" then
                if dmRem > 0 then
                    SetBurst(math.min(1, dmRem / math.max(0.1, dmDur)), 0.72, 0.28, 0.96, FormatShort(dmRem), "DEATH MARK")
                elseif gsRem > 0 then
                    SetBurst(math.min(1, gsRem / 7.0), pal.accent[1], pal.accent[2], pal.accent[3], FormatShort(gsRem), "GS WINDOW")
                elseif bkRem > 0 then
                    SetBurst(math.min(1, bkRem / math.max(0.1, bkDur)), 0.78, 0.80, 0.88, FormatShort(bkRem), "BOOT KNIFE")
                elseif prRem > 0 and outerShows ~= "premed" then
                    SetBurst(math.min(1, prRem / math.max(0.1, prDur)), 0.25, 0.80, 0.75, FormatShort(prRem), "PREMED")
                elseif arRem > 0 then
                    SetBurst(math.min(1, arRem / math.max(0.1, arDur)), 1.00, 0.88, 0.24, FormatShort(arRem), "ADRENALINE")
                elseif bfRem > 0 then
                    SetBurst(math.min(1, bfRem / math.max(0.1, bfDur)), 0.96, 0.34, 0.24, FormatShort(bfRem), "BLADE FLURRY")
                elseif state.coldBloodUp then
                    SetBurst(1.0, 0.36, 0.88, 1.00, "CRIT", "COLD BLOOD")
                elseif venRem > 0 then
                    SetBurst(math.min(1, venRem / math.max(0.1, venDur)), 0.36, 0.90, 0.24, FormatShort(venRem), "VENOM")
                elseif evRem > 0 then
                    SetBurst(math.min(1, evRem / math.max(0.1, evDur)), 0.44, 0.78, 0.98, FormatShort(evRem), "EVASION")
                elseif spRem > 0 then
                    SetBurst(math.min(1, spRem / math.max(0.1, spDur)), 0.96, 0.72, 0.24, FormatShort(spRem), "SPRINT")
                elseif racRem > 0 then
                    local rc = racTimer.col or pal.accent
                    SetBurst(math.min(1, racRem / math.max(0.1, racTimer.dur)), rc[1], rc[2], rc[3], FormatShort(racRem), racTimer.name:upper())
                else
                    self.burstArc:SetValue(0); self.burstArc.valueText:SetText(""); self.burstArc.labelText:SetText("")
                end
            else
                -- Combat (default)
                if arRem > 0 and bfRem > 0 then
                    local minRem = math.min(arRem, bfRem)
                    local minDur = (arRem <= bfRem) and arDur or bfDur
                    SetBurst(math.min(1, minRem / math.max(0.1, minDur)), 1.00, 0.68, 0.20, FormatShort(minRem), "AR + BF")
                elseif arRem > 0 then
                    SetBurst(math.min(1, arRem / math.max(0.1, arDur)), 1.00, 0.88, 0.24, FormatShort(arRem), "ADRENALINE")
                elseif bfRem > 0 then
                    SetBurst(math.min(1, bfRem / math.max(0.1, bfDur)), 0.96, 0.34, 0.24, FormatShort(bfRem), "BLADE FLURRY")
                elseif gsRem > 0 then
                    SetBurst(math.min(1, gsRem / 7.0), pal.accent[1], pal.accent[2], pal.accent[3], FormatShort(gsRem), "GS WINDOW")
                elseif venRem > 0 then
                    SetBurst(math.min(1, venRem / math.max(0.1, venDur)), 0.36, 0.90, 0.24, FormatShort(venRem), "VENOM")
                elseif dmRem > 0 then
                    SetBurst(math.min(1, dmRem / math.max(0.1, dmDur)), 0.72, 0.28, 0.96, FormatShort(dmRem), "DEATH MARK")
                elseif state.coldBloodUp then
                    SetBurst(1.0, 0.36, 0.88, 1.00, "CRIT", "COLD BLOOD")
                elseif evRem > 0 then
                    SetBurst(math.min(1, evRem / math.max(0.1, evDur)), 0.44, 0.78, 0.98, FormatShort(evRem), "EVASION")
                elseif spRem > 0 then
                    SetBurst(math.min(1, spRem / math.max(0.1, spDur)), 0.96, 0.72, 0.24, FormatShort(spRem), "SPRINT")
                elseif racRem > 0 then
                    local rc = racTimer.col or pal.accent
                    SetBurst(math.min(1, racRem / math.max(0.1, racTimer.dur)), rc[1], rc[2], rc[3], FormatShort(racRem), racTimer.name:upper())
                else
                    self.burstArc:SetValue(0); self.burstArc.valueText:SetText(""); self.burstArc.labelText:SetText("")
                end
            end
        end
    end

    -- 3. Secret-Safe 5-Segment Combo Points Bar
    if db.showCombo ~= false then
        local rawCP = UnitPower and UnitPower("player", CP_TYPE) or (GetComboPoints and GetComboPoints("player", "target")) or 0
        if C.IsSecret(rawCP) then
            state.cpSecret = true
            for i = 1, 5 do
                local s = self.cpFrame.segs[i]
                s:SetStatusBarColor(pal.combo[1], pal.combo[2], pal.combo[3], 0.96)
                pcall(s.SetValue, s, rawCP)
            end
        else
            state.cpSecret = false
            local cp = HUD.testMode and (math.floor(now * 1.2) % 6) or (C.SafeNumber(rawCP) or 0)
            state.cpKnown = cp
            local col = (cp >= 5) and pal.comboFull or pal.combo
            for i = 1, 5 do
                local s = self.cpFrame.segs[i]
                s:SetStatusBarColor(col[1], col[2], col[3], 0.96)
                s:SetValue(cp)
            end
        end
    end

    -- 4. Dual MH / OH Swing Timer (mirrors Blizzard_SwingTimer in Forever; falls back to PLAYER_SWING!)
    if db.showSwing ~= false then
        self.swFrame.mh:SetStatusBarColor(pal.swing[1], pal.swing[2], pal.swing[3], 0.95)
        local showOH = (db.showOffhand ~= false) and state.hasOffhand
        self.swFrame.oh:SetShown(showOH)
        if showOH then
            self.swFrame.oh:SetStatusBarColor(pal.offhand[1], pal.offhand[2], pal.offhand[3], 0.92)
            self.swFrame:SetHeight(22)
            self.swFrame.mh:SetHeight(9)
        else
            self.swFrame:SetHeight(14)
            self.swFrame.mh:SetHeight(10)
        end
        if not UsingNativeSwing() then
            local mhPct = (state.mhEnd > now) and math.min(1, math.max(0, (now - state.mhStart) / math.max(0.1, state.mhDur))) or 0
            local ohPct = (state.ohEnd > now) and math.min(1, math.max(0, (now - state.ohStart) / math.max(0.1, state.ohDur))) or 0
            self.swFrame.mh:SetMinMaxValues(0, 1)
            self.swFrame.mh:SetValue(mhPct)
            if showOH then
                self.swFrame.oh:SetMinMaxValues(0, 1)
                self.swFrame.oh:SetValue(ohPct)
            end
        end
    end

    -- 5. Spec-Adaptive Ability Row
    if db.showAbilities ~= false then
        local order = SPEC_ABILITY_ORDER[state.spec] or SPEC_ABILITY_ORDER.Combat
        local gsActive = (gsRem > 0)
        local idx = 0
        for _, key in ipairs(order) do
            local def = ABILITY_BY_KEY[key]
            local nm, ent = nil, nil
            if def then nm, ent = ResolveFirstKnown(def.names) end
            if def and (nm or HUD.testMode or state.editShown) and idx < 9 then
                idx = idx + 1
                local tile = self.abFrame.tiles[idx]
                local dispName = nm or def.names[1]
                tile.icon:SetTexture((ent and ent.icon) or def.icon)

                local auraRem = 0
                if key == "flurry" then auraRem = bfRem
                elseif key == "adren" then auraRem = arRem
                elseif key == "snd" then auraRem = sndRem
                elseif key == "envenom" then auraRem = envRem
                elseif key == "ghostly" then auraRem = gsRem
                elseif key == "premed" then auraRem = prRem
                elseif not def.buff then
                    local d = state.targetDebuffs[dispName]
                    if d and d.expires > now then auraRem = d.expires - now end
                end

                local onCD, rem = C.ApplySpellCooldown(nil, nil, dispName)
                local glowOn = false
                local glowCol = pal.glow
                if def.gsGlow and gsActive then glowOn = true; glowCol = pal.accent
                elseif key == "riposte" and state.riposteUp then glowOn = true; glowCol = pal.glow
                elseif (key == "flurry" and bfRem > 0) then glowOn = true; glowCol = def.col
                elseif (key == "adren" and arRem > 0) then glowOn = true; glowCol = def.col
                elseif key == "snd" and HUD.inCombat and (sndRem <= 0 or sndRem < 3.0) and ((not state.cpSecret and state.cpKnown >= 1) or state.cpSecret) then
                    glowOn = true; glowCol = { 1.0, 0.72, 0.14 }
                elseif key == "shank" and HUD.inCombat and (onCD ~= true) then
                    glowOn = true; glowCol = { 0.36, 0.90, 0.24 }
                elseif key == "evisc" and (not state.cpSecret) and state.cpKnown >= 5 then
                    glowOn = true; glowCol = pal.comboFull
                end

                local tHostile = UnitExists and UnitExists("target") and UnitCanAttack and C.SafeBool(UnitCanAttack("player", "target")) == true
                local inRange = (db.rangeTint and tHostile and C.IsSpellInRange) and C.IsSpellInRange(dispName, "target") or nil
                if inRange == false then
                    tile.icon:SetVertexColor(1.0, 0.28, 0.26); tile.ring:SetVertexColor(1.0, 0.28, 0.26)
                else
                    tile.icon:SetVertexColor(1, 1, 1)
                    local rc = glowOn and glowCol or pal.accent
                    tile.ring:SetVertexColor(rc[1], rc[2], rc[3])
                end
                tile.glow:SetVertexColor(glowCol[1], glowCol[2], glowCol[3])
                tile.glow:SetAlpha(glowOn and (0.52 + 0.36 * math.sin(now * 9)) or 0)
                tile.icon:SetDesaturated((onCD == true) and auraRem <= 0 and not glowOn)
                tile.num:SetText((auraRem > 0.1) and FormatShort(auraRem) or ((rem and rem > 0.1) and FormatShort(rem) or ""))
                tile.keyText:SetText((db.showKeybinds ~= false) and C.FindSpellKeybind(dispName) or "")
                tile:Show()
            end
        end
        for j = idx + 1, 9 do self.abFrame.tiles[j]:Hide() end
    end

    -- 6. Forever Passives & Deadly Poison Stacks Badge Row
    if db.showBadges ~= false then
        local bList = {}
        if state.poisedUp then bList[#bList + 1] = { icon = 132320, col = { 1.0, 0.84, 0.32 }, text = "!" } end
        if state.coldBloodUp then bList[#bList + 1] = { icon = 135988, col = { 0.36, 0.88, 1.0 }, text = "CB" } end
        if state.remorseEnd > now then bList[#bList + 1] = { icon = 132270, col = { 1.0, 0.62, 0.20 }, text = FormatShort(state.remorseEnd - now) } end
        if state.deadlyStacks > 0 then bList[#bList + 1] = { icon = 132290, col = { 0.24, 0.92, 0.34 }, text = "x" .. state.deadlyStacks } end
        for i = 1, 4 do
            local t = self.badgeFrame.tiles[i]; local d = bList[i]
            if d then
                t.icon:SetTexture(d.icon)
                t.ring:SetVertexColor(d.col[1], d.col[2], d.col[3])
                t.glow:SetVertexColor(d.col[1], d.col[2], d.col[3])
                t.glow:SetAlpha(0.45 + 0.25 * math.sin(now * 6))
                t.num:SetText(d.text); t.keyText:SetText("")
                t:Show()
            else
                t:Hide()
            end
        end
    end

    -- 7. Cooldown Row (skip unequipped trinkets + dynamically center!)
    if db.showCooldowns ~= false then
        local idx = 0
        for _, def in ipairs(state.knownCDs) do
            if idx < 10 then
                local skip = false
                local onCD, rem, tex = false, 0, def.icon
                if def.kind == "slot" then
                    local itemID = GetInventoryItemID and GetInventoryItemID("player", def.slot)
                    if not itemID or C.IsSecret(itemID) then
                        skip = true
                    else
                        if GetInventoryItemTexture then tex = GetInventoryItemTexture("player", def.slot) or 134400 end
                        if GetInventoryItemCooldown then
                            local ok, st, dr = pcall(GetInventoryItemCooldown, "player", def.slot)
                            if ok and not C.IsSecret(st) and not C.IsSecret(dr) then
                                st, dr = C.SafeNumber(st) or 0, C.SafeNumber(dr) or 0
                                if st > 0 and dr > 1.5 then onCD = true; rem = math.max(0, (st + dr) - now) end
                            end
                        end
                    end
                else
                    onCD, rem = C.ApplySpellCooldown(nil, nil, def.name)
                end
                local show = (not skip) and ((db.cdMode == "always") or (db.cdMode == "oncd" and onCD) or (db.cdMode == "ready" and not onCD))
                if show then
                    idx = idx + 1
                    local tile = self.cdFrame.tiles[idx]
                    tile.icon:SetTexture(tex or 134400)
                    tile.ring:SetVertexColor(onCD and 0.45 or pal.accent[1], onCD and 0.45 or pal.accent[2], onCD and 0.55 or pal.accent[3])
                    tile.icon:SetDesaturated(onCD == true)
                    tile.num:SetText((rem and rem > 0.1) and FormatShort(rem) or "")
                    tile.keyText:SetText((def.kind == "spell" and db.showKeybinds ~= false) and C.FindSpellKeybind(def.name) or "")
                    tile._tipInfo = { spellName = (def.kind == "spell") and def.name or nil, title = def.name, desc = onCD and "Cooldown active" or "Ready" }
                    tile:Show()
                end
            end
        end
        for j = idx + 1, 10 do self.cdFrame.tiles[j]:Hide() end
        if idx > 0 then
            local tw = idx * 34 - 4
            for i = 1, idx do
                local t = self.cdFrame.tiles[i]
                t:ClearAllPoints()
                t:SetPoint("LEFT", self.cdFrame, "LEFT", (self.cdFrame:GetWidth() - tw) * 0.5 + (i - 1) * 34, 0)
            end
        end
    end

    -- 8. Expanded 5-Row Buff Timer Bars
    if db.showAuraBars ~= false then
        local entries = {}
        local function PushBar(nm, icon, rem, dur, col)
            if rem > 0 and dur > 0 then entries[#entries + 1] = { name = nm, icon = icon, rem = rem, dur = dur, col = col } end
        end
        PushBar("Adrenaline Rush", 136206, arRem, arDur, { 1.00, 0.88, 0.24 })
        PushBar("Blade Flurry",    132350, bfRem, bfDur, { 0.96, 0.34, 0.24 })
        PushBar("Death Mark",      136149, dmRem, dmDur, { 0.72, 0.28, 0.96 })
        PushBar("Hemorrhage",      136168, hemoRem, hemoDur, { 0.88, 0.30, 0.20 })
        PushBar("Ghostly Strike",  136136, gsRem, 7.0,   pal.accent)
        PushBar("Venom",           132287, venRem, venDur, { 0.36, 0.90, 0.24 })
        PushBar("Boot Knife",      132320, bkRem, bkDur, { 0.78, 0.80, 0.88 })
        PushBar("Slice and Dice",  132306, sndRem, sndDur, pal.combo)
        PushBar("Envenom",         132287, envRem, envDur, { 0.24, 0.90, 0.44 })
        PushBar("Premeditation",   136183, prRem, prDur, { 0.25, 0.80, 0.75 })
        PushBar("Evasion",         136205, evRem, evDur, { 0.44, 0.78, 0.98 })
        PushBar("Sprint",          132307, spRem, spDur, { 0.96, 0.72, 0.24 })
        for i = 1, 5 do
            local b = self.auraFrame.bars[i]; local d = entries[i]
            if d then
                b:SetStatusBarColor(d.col[1], d.col[2], d.col[3], 0.92)
                b:SetValue(math.min(1, d.rem / math.max(0.1, d.dur)))
                b.icon:SetTexture(d.icon); b.label:SetText(d.name); b.time:SetText(FormatShort(d.rem))
                b:Show()
            else
                b:Hide()
            end
        end
    end

    -- 9. CC Timer Bars (Sap, Blind, Gouge, Cheap Shot, Kidney Shot)
    if db.showCC ~= false then
        for i = 1, 4 do
            local b = self.ccFrame.bars[i]; local cc = state.ccActive[i]
            if cc and cc.endT > now then
                local rem = cc.endT - now
                b:SetStatusBarColor(cc.color[1], cc.color[2], cc.color[3], 0.92)
                b:SetValue(math.min(1, rem / math.max(0.1, cc.dur)))
                b.icon:SetTexture(cc.icon)
                b.label:SetText(cc.who or cc.name)
                b.time:SetText(FormatShort(rem))
                b:Show()
            else
                b:Hide()
            end
        end
    end

    -- 10. Kick Interrupt Alert
    local showKick, kickSpell, kickSecret = false, "", false
    if state.kickPreview then
        showKick, kickSpell = true, "Fireball"
    elseif db.showKick and state.knowsKick and UnitExists and UnitExists("target") and UnitCanAttack and C.SafeBool(UnitCanAttack("player", "target")) == true then
        local kickOnCD = select(1, C.ApplySpellCooldown(nil, nil, "Kick"))
        if kickOnCD ~= true then
            local ok, cname, _, _, _, _, _, _, notInt = pcall(UnitCastingInfo, "target")
            local casting = ok and (cname ~= nil)
            if not casting then
                local ok2, chname, _, _, _, _, _, chNotInt = pcall(UnitChannelInfo, "target")
                if ok2 and chname ~= nil then cname, notInt, casting = chname, chNotInt, true end
            end
            if casting then
                local sName = C.SafeString(cname)
                local ni = C.SafeBool(notInt)
                if ni == false then
                    showKick = true; kickSpell = sName or "Casting..."
                    state.lastTargetCast = kickSpell
                    if state.lastKickAlertID ~= kickSpell and (now - state.lastKickSoundAt) > 1.0 then
                        state.lastKickAlertID = kickSpell; state.lastKickSoundAt = now
                        if db.procSound then C.PlayAlertSound((SOUNDKIT and SOUNDKIT.ALARM_CLOCK_WARNING_3) or 12867) end
                    end
                elseif ni == nil then
                    showKick = true; kickSecret = true; kickSpell = sName or ""
                end
            else
                state.lastKickAlertID = nil
            end
        end
    end
    if showKick or state.editShown then
        self.kickFrame:Show()
        self.kickFrame:SetAlpha(kickSecret and 0.72 or (0.78 + 0.22 * math.sin(now * 11)))
        self.kickFrame.spellText:SetText(kickSpell)
    else
        self.kickFrame:Hide()
    end

    -- 11. Feint / Vanish Threat Prompt
    local showFeint, fLbl, fCol, fPct = false, "FEINT", { 1, 0.82, 0.2 }, ""
    local fTex = 132294
    if state.feintPreview then
        showFeint, fLbl, fPct = true, "FEINT", "91%"
    elseif db.showFeint and HUD.inCombat and ((IsInGroup and IsInGroup()) or (IsInRaid and IsInRaid()))
        and UnitDetailedThreatSituation and UnitExists and UnitExists("target") and UnitCanAttack and C.SafeBool(UnitCanAttack("player", "target")) == true then
        local ok, tanking, _, scaled = pcall(UnitDetailedThreatSituation, "player", "target")
        if ok then
            local t = C.SafeBool(tanking)
            local s = C.SafeNumber(scaled)
            if t == true then
                showFeint = true; fLbl = "AGGRO!"; fCol = { 1, 0.24, 0.2 }; fPct = "100%"
                local fCD = select(1, C.ApplySpellCooldown(nil, nil, "Feint"))
                if fCD == true and C.IsSpellKnownByName("Vanish") then fLbl = "VANISH!"; fTex = 132331 end
            elseif s and s >= (db.feintAt or 85) then
                showFeint = true; fPct = string.format("%d%%", math.floor(s + 0.5))
                local fCD = select(1, C.ApplySpellCooldown(nil, nil, "Feint"))
                if s >= 95 and fCD == true and C.IsSpellKnownByName("Vanish") then fLbl = "VANISH"; fTex = 132331; fCol = { 1, 0.42, 0.2 } end
            end
        end
    end
    if showFeint or state.editShown then
        self.feintHost:Show()
        self.feintHost.tile.icon:SetTexture(fTex)
        self.feintHost.tile.ring:SetVertexColor(fCol[1], fCol[2], fCol[3])
        self.feintHost.lbl:SetText(fLbl); self.feintHost.lbl:SetTextColor(fCol[1], fCol[2], fCol[3])
        self.feintHost.pctText:SetText(fPct)
    else
        self.feintHost:Hide()
    end

    -- 12. Secret-Safe Low Health Alert + Escape Bar
    local showLH, lhSecretAlpha = false, nil
    if state.lowHpPreview then
        showLH = true
    elseif db.showLowHealth and HUD.inCombat and UnitHealth and UnitHealthMax then
        local h, m = C.SafeNumber(UnitHealth("player")), C.SafeNumber(UnitHealthMax("player"))
        local thresh = db.lowHealthAt or 35
        if h and m and m > 0 then
            showLH = ((h / m) * 100) < thresh
        elseif UnitHealthPercent then
            if state.lowHpCurveAt ~= thresh then
                state.lowHpCurveAt = thresh
                state.lowHpCurve = BuildStepCurve(0, 1, thresh / 100, 0, 1, 0)
            end
            if state.lowHpCurve then
                local ok, v = pcall(UnitHealthPercent, "player", true, state.lowHpCurve)
                if ok and v ~= nil then showLH = true; lhSecretAlpha = v end
            end
        end
    end
    if showLH or state.editShown then
        self.lowHpHost:Show()
        if lhSecretAlpha ~= nil then
            pcall(self.lowHpHost.SetAlpha, self.lowHpHost, lhSecretAlpha)
        else
            self.lowHpHost:SetAlpha(1)
        end
        for i, eDef in ipairs(ESCAPE_DEFS) do
            local et = self.lowHpHost.escapes[i]
            local known = C.IsSpellKnownByName(eDef.name) ~= nil
            if known or state.lowHpPreview or state.editShown then
                local onCD, rem = C.ApplySpellCooldown(nil, nil, eDef.name)
                et.icon:SetDesaturated(onCD == true)
                et.ring:SetVertexColor(onCD and 0.35 or 1.0, onCD and 0.35 or 0.78, onCD and 0.35 or 0.24)
                et.num:SetText((rem and rem > 0.1) and FormatShort(rem) or "")
                et:Show()
            else
                et:Hide()
            end
        end
    else
        self.lowHpHost:Hide()
    end

    -- 13. Combat Cues Banner
    if db.showCues ~= false then
        if state.cueUntil > now and state.cueText then
            self.cueFrame.text:SetText(state.cueText)
            self.cueFrame.text:SetTextColor(state.cueColor[1], state.cueColor[2], state.cueColor[3])
            self.cueFrame:Show()
        else
            local imm = GetTargetImmunity()
            if imm then
                self.cueFrame.text:SetText("IMMUNE: " .. imm)
                self.cueFrame.text:SetTextColor(1.0, 0.85, 0.28)
                self.cueFrame:Show()
            elseif state.autoAttacking and UnitExists and UnitExists("target") and UnitCanAttack and C.SafeBool(UnitCanAttack("player", "target")) == true
                and C.IsSpellInRange("Sinister Strike", "target") == false then
                self.cueFrame.text:SetText("OUT OF MELEE RANGE")
                self.cueFrame.text:SetTextColor(1.0, 0.36, 0.24)
                self.cueFrame:Show()
            else
                self.cueFrame.text:SetText("")
                if not state.editShown then self.cueFrame:Hide() end
            end
        end
    end

    -- 14. Stealth Detection Eye
    if state.stealthLevel ~= "HIDDEN" or state.editShown then
        self.stealthFrame:Show()
        local sc = (state.stealthLevel == "DANGER" and { 1.0, 0.24, 0.20 })
            or (state.stealthLevel == "YELLOW" and { 1.0, 0.82, 0.18 })
            or { 0.30, 0.96, 0.38 }
        self.stealthFrame.tile.ring:SetVertexColor(sc[1], sc[2], sc[3])
        self.stealthFrame.tile.glow:SetVertexColor(sc[1], sc[2], sc[3])
        self.stealthFrame.tile.glow:SetAlpha(state.stealthLevel == "DANGER" and (0.55 + 0.4 * math.sin(now * 10)) or 0.28)
        self.stealthFrame.text:SetText(state.stealthLabel ~= "" and state.stealthLabel or "STEALTH EYE")
        self.stealthFrame.text:SetTextColor(sc[1], sc[2], sc[3])
    else
        self.stealthFrame:Hide()
    end

    -- 15. Mirrored Riposte / Proc Alerts
    local procTex = (db.showProcs and state.riposteUp and 132336) or (db.showProcs and (gsRem > 0) and 136136) or nil
    if procTex then
        local pulse = 0.72 + 0.28 * math.sin(now * 9)
        self.procL.icon:SetTexture(procTex); self.procL.ring:SetVertexColor(pal.glow[1], pal.glow[2], pal.glow[3]); self.procL:SetAlpha(pulse); self.procL:Show()
        self.procR.icon:SetTexture(procTex); self.procR.ring:SetVertexColor(pal.glow[1], pal.glow[2], pal.glow[3]); self.procR:SetAlpha(pulse); self.procR:Show()
    else
        self.procL:Hide(); self.procR:Hide()
    end

    -- 16. Update Secure Poison & Consumable Cooldowns / Pulses
    if self.utilBtns then
        local mhWarn = (not HUD.inCombat) and ((not state.mhPoison) or state.mhPoisonSec < 300)
        local ohWarn = (not HUD.inCombat) and state.hasOffhand and ((not state.ohPoison) or state.ohPoisonSec < 300)
        self.utilBtns.mhPoison:SetPulse(mhWarn, 0.28, 0.94, 0.40)
        self.utilBtns.mhPoison:UpdateAnimation(elapsed)
        self.utilBtns.mhPoison.labelText:SetText(state.mhPoison and (state.mhCharges > 0 and string.format("%s (%d)", FormatShort(state.mhPoisonSec), state.mhCharges) or FormatShort(state.mhPoisonSec)) or (not HUD.inCombat and "MH!" or ""))
        self.utilBtns.ohPoison:SetPulse(ohWarn, 0.28, 0.94, 0.40)
        self.utilBtns.ohPoison:UpdateAnimation(elapsed)
        self.utilBtns.ohPoison.labelText:SetText(state.ohPoison and (state.ohCharges > 0 and string.format("%s (%d)", FormatShort(state.ohPoisonSec), state.ohCharges) or FormatShort(state.ohPoisonSec)) or (state.hasOffhand and not HUD.inCombat and "OH!" or ""))

        local function SyncItemCD(btn, itemID)
            local onCD, rem, st, dr = GetItemCooldownSafe(itemID)
            if onCD and st > 0 then
                btn.cooldown:SetCooldown(st, dr)
                btn.cdText:SetText(FormatShort(rem))
                btn:SetDesaturated(true, 0.6)
            else
                btn.cooldown:Clear()
                btn.cdText:SetText("")
                btn:SetDesaturated(false, 1.0)
            end
        end
        SyncItemCD(self.utilBtns.tea, THISTLE_TEA_ID)
        SyncItemCD(self.utilBtns.potion, (GetBestCarried(HEAL_POTIONS)))
        SyncItemCD(self.utilBtns.healthstone, (GetBestCarried(HEALTHSTONES)))
    end

    -- 17. Poison Reminder Text OOC
    if db.showPoisons and (not HUD.inCombat) then
        local miss = {}
        if not state.mhPoison then miss[#miss + 1] = "MH Poison" end
        if state.hasOffhand and not state.ohPoison then miss[#miss + 1] = "OH Poison" end
        self.poisonText:SetText(#miss > 0 and ("|cff4ade80MISSING: " .. table.concat(miss, " • ") .. "|r") or "")
    else
        self.poisonText:SetText("")
    end

    -- 18. Living Shadowsteel Daggers Artwork + Slash Surge
    if (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false) then
        local R = JimJimHUDDB.arcRadius or 155
        local sc = R / 155.0
        local off = 105 * sc
        local dAlpha = (JimJimHUDDB and JimJimHUDDB.designAlpha) or 0.90
        state.pulsePhase = state.pulsePhase + elapsed * 2.6
        local breathe = 0.5 + 0.5 * math.sin(state.pulsePhase * 0.7)
        local baseA = (HUD.inCombat or HUD.testMode or state.editShown) and 0.90 or 0.42
        self.artLeft:SetAlpha(math.min(1, (baseA + 0.10 * breathe) * dAlpha))
        self.artRight:SetAlpha(math.min(1, (baseA + 0.10 * breathe) * dAlpha))
        local pAge = now - (state.surgeStart or 0)
        if state.surgeStart > 0 and pAge >= 0 and pAge < state.surgeDur then
            local p = pAge / state.surgeDur
            local exp = 1.0 + 0.14 * p
            local drift = 12 * p * sc
            local a = (1.0 - p) * 0.95 * dAlpha
            local pc = state.surgeColor
            self.surgeLeft:SetSize(256 * sc * exp, 512 * sc * exp); self.surgeLeft:ClearAllPoints(); self.surgeLeft:SetPoint("RIGHT", self.root, "CENTER", -off - drift, 0)
            self.surgeLeft:SetVertexColor(pc[1], pc[2], pc[3]); self.surgeLeft:SetAlpha(a)
            self.surgeRight:SetSize(256 * sc * exp, 512 * sc * exp); self.surgeRight:ClearAllPoints(); self.surgeRight:SetPoint("LEFT", self.root, "CENTER", off + drift, 0)
            self.surgeRight:SetVertexColor(pc[1], pc[2], pc[3]); self.surgeRight:SetAlpha(a)
        elseif bfRem > 0 or arRem > 0 then
            local f = 0.32 + 0.28 * math.abs(math.sin(now * 6))
            local bc = (arRem > 0) and { 1.0, 0.88, 0.24 } or { 0.96, 0.34, 0.24 }
            self.surgeLeft:SetVertexColor(bc[1], bc[2], bc[3]); self.surgeLeft:SetAlpha(f * dAlpha)
            self.surgeRight:SetVertexColor(bc[1], bc[2], bc[3]); self.surgeRight:SetAlpha(f * dAlpha)
        elseif (not state.cpSecret) and state.cpKnown >= 5 then
            local f = 0.30 + 0.25 * math.abs(math.sin(now * 6))
            self.surgeLeft:SetVertexColor(pal.comboFull[1], pal.comboFull[2], pal.comboFull[3]); self.surgeLeft:SetAlpha(f * dAlpha)
            self.surgeRight:SetVertexColor(pal.comboFull[1], pal.comboFull[2], pal.comboFull[3]); self.surgeRight:SetAlpha(f * dAlpha)
        else
            self.surgeLeft:SetAlpha(0); self.surgeRight:SetAlpha(0)
        end
    end
end

function RG:UpdateTestMode(t, elapsed)
    if (t % 2.8) < elapsed then TriggerSlashSurge(Pal().glow, 1.0) end
    self:OnUpdate(elapsed)
end

-- =========================================================================
-- Module Contract Hooks
-- =========================================================================
function RG:GetLevelingFallbackSpec() return "Combat" end
function RG:GetRequiredTrackedBuffs()
    local list = {}
    local candidates = { "Slice and Dice", "Blade Flurry", "Adrenaline Rush", "Ghostly Strike", "Envenom" }
    for _, nm in ipairs(candidates) do
        if C.IsSpellKnownByName(nm) then list[#list + 1] = nm end
    end
    if state.knowsVenom then list[#list + 1] = "Venom" end
    return list
end

function RG:BuildReadyCheckRows()
    local mhAdv, ohAdv = GetPoisonAdvice()
    local mhDetail = state.mhPoison and (FormatShort(state.mhPoisonSec) .. (state.mhCharges > 0 and (" / " .. state.mhCharges .. "ch") or "")) or ("Apply " .. mhAdv)
    local rows = {
        { label = "Main-Hand Poison", state = state.mhPoison and (state.mhPoisonSec < 300 and "expiring" or "ready") or "missing", detail = mhDetail, icon = 132273, required = true },
    }
    if state.hasOffhand then
        local ohDetail = state.ohPoison and (FormatShort(state.ohPoisonSec) .. (state.ohCharges > 0 and (" / " .. state.ohCharges .. "ch") or "")) or ("Apply " .. ohAdv)
        rows[#rows + 1] = { label = "Off-Hand Poison", state = state.ohPoison and (state.ohPoisonSec < 300 and "expiring" or "ready") or "missing", detail = ohDetail, icon = 132273, required = true }
    end
    local teaCnt = C.GetItemCountByID(THISTLE_TEA_ID) or 0
    rows[#rows + 1] = { label = "Thistle Tea", state = teaCnt > 0 and "ready" or "optional", detail = teaCnt > 0 and (teaCnt .. " carried") or "None carried", icon = GetItemIconSafe(THISTLE_TEA_ID), required = false }
    return rows
end

function RG:BuildRunReportRows(summary)
    local m = summary.metrics
    local ct = math.max(1, m.combatTime or 1)
    local sPct = math.min(100, math.floor((m.sndUp or 0) / ct * 100 + 0.5))
    local bPct = math.min(100, math.floor((m.burstUp or 0) / ct * 100 + 0.5))
    local rPct = math.min(100, math.floor((m.ruptureUp or 0) / ct * 100 + 0.5))
    return {
        { label = "Slice and Dice up",   pct = sPct, valueText = sPct .. "%", note = sPct >= 80 and "great uptime" or "keep SnD rolling" },
        { label = "Burst CDs (BF/AR)",   pct = math.min(100, math.max(bPct, (m.cdBurstUsed or 0) * 18)), valueText = string.format("%d (%d%%)", m.cdBurstUsed or 0, bPct), note = "casts & uptime" },
        { label = "Rupture uptime",      pct = rPct, valueText = rPct .. "%", note = "" },
        { label = "5-CP Finishers",      pct = math.min(100, (m.finishers5CP or 0) * 4), valueText = tostring(m.finishers5CP or 0), note = "" },
        { label = "Riposte / Ghostly",   pct = math.min(100, ((m.riposteUsed or 0) + (m.ghostlyUsed or 0)) * 5), valueText = string.format("%d / %d", m.riposteUsed or 0, m.ghostlyUsed or 0), note = "" },
        { label = "Kicks landed",        pct = (m.kicksLanded or 0) > 0 and 95 or 65, valueText = tostring(m.kicksLanded or 0), note = "interrupts" },
    }
end

function RG:OnSpecChanged() state.spec = SD.GetEffectiveSpec(); RefreshKnownSpells(); self:ApplyLayout() end
function RG:OnSpellsOrTalentsChanged() state.spec = SD.GetEffectiveSpec(); RefreshKnownSpells(); self:ApplyLayout() end
function RG:OnTestModeChanged(on)
    if not on then
        state.gsPreview = false; state.ripostePreview = false
        state.kickPreview = false; state.lowHpPreview = false
        state.feintPreview = false; state.stealthPreview = false
    end
    self:RefreshUtilityButtons(true)
end

function RG:HandleSlashCommand(cmd, arg)
    arg = (arg or ""):lower()
    if cmd == "scheme" and SCHEMES[arg] then
        GetCharDB().scheme = arg; self:ApplyLayout(); HUD:Print("Rogue scheme: " .. SCHEMES[arg].label); return true
    elseif cmd == "gs" and arg == "test" then
        state.gsPreview = not state.gsPreview; HUD:WakeUpdate(); return true
    elseif cmd == "riposte" and arg == "test" then
        state.ripostePreview = not state.ripostePreview; HUD:WakeUpdate(); return true
    elseif cmd == "kick" and arg == "test" then
        state.kickPreview = not state.kickPreview; HUD:WakeUpdate(); return true
    elseif cmd == "lowhp" and arg == "test" then
        state.lowHpPreview = not state.lowHpPreview; HUD:WakeUpdate(); return true
    elseif cmd == "feint" and arg == "test" then
        state.feintPreview = not state.feintPreview; HUD:WakeUpdate(); return true
    elseif cmd == "stealth" and arg == "test" then
        state.stealthPreview = not state.stealthPreview; HUD:WakeUpdate(); return true
    elseif cmd == "poisons" then
        HUD:Print(string.format("Poisons: MH=%s(%ds,%dch,stone=%s) OH=%s(%ds,%dch,stone=%s)",
            tostring(state.mhPoison), math.floor(state.mhPoisonSec), state.mhCharges, tostring(state.mhStone),
            tostring(state.ohPoison), math.floor(state.ohPoisonSec), state.ohCharges, tostring(state.ohStone)))
        return true
    end
    return false
end

-- =========================================================================
-- 6 Dynamic Rogue Sidebar Tabs
-- =========================================================================
function RG:BuildSidebarTabs(O)
    local db = GetDB(); local ch = GetCharDB()
    O.AddTab("rg_core", "Rogue HUD & Scheme", "Interface\\Icons\\Ability_Stealth", function(p)
        O.CreateSectionHeader(p, "Color Scheme, Living Art & Energy Arc", 0, -4, 452)
        O.CreateDropdown(p, "Color scheme", "Nightman Purple, Rogue Gold, or Venom.", 0, -26, 224,
            { { value = "nightman", label = "Nightman Purple" }, { value = "gold", label = "Rogue Gold" }, { value = "venom", label = "Venom Emerald" } },
            function() return ch.scheme or "nightman" end, function(v) ch.scheme = v; RG:ApplyLayout() end)
        O.CreateToggle(p, "Twin Daggers & Surge art", "Purple shadow dagger (left) & green venom dagger (right).", 234, -26, 214, function() return db.showClassArt end, function(v) db.showClassArt = v; RG:ApplyLayout() end)
        O.CreateToggle(p, "Left Energy Arc", "Secret-safe curved Energy gauge.", 0, -56, 214, function() return db.showEnergyArc end, function(v) db.showEnergyArc = v; RG:ApplyLayout() end)
        O.CreateToggle(p, "Right Buff Arc", "Outer right arc: SnD / spec upkeep.", 234, -56, 214, function() return db.showBuffArc end, function(v) db.showBuffArc = v; RG:ApplyLayout() end)
        O.CreateToggle(p, "Inner Burst / Spec Arc", "Inner right arc: BF/AR, Venom/Envenom, DM/GS.", 0, -84, 240, function() return db.showBurstArc ~= false end, function(v) db.showBurstArc = v; RG:ApplyLayout() end)
        O.CreateToggle(p, "Energy Overcap pulse", "Pulses gold when Energy nears full.", 0, -114, 214, function() return db.showOvercap end, function(v) db.showOvercap = v end)
        O.CreateSlider(p, "Overcap threshold %", 234, -112, 214, 75, 98, 1, "%d%%", function() return db.overcapAt or 90 end, function(v) db.overcapAt = v; state.capCurveAt = nil end)
        O.CreateActionButton(p, "Test Slash Surge", 0, -160, 148, 24, function() TriggerSlashSurge(Pal().glow, 1.05) end)
    end)

    O.AddTab("rg_ab", "Abilities & Badges", "Interface\\Icons\\INV_Sword_36", function(p)
        O.CreateSectionHeader(p, "Spec-Adaptive Ability Row & Passives", 0, -4, 452)
        O.CreateToggle(p, "Show Ability Row", "Prioritizes Combat / Assa / Sub buttons.", 0, -26, 214, function() return db.showAbilities end, function(v) db.showAbilities = v; RG:ApplyLayout() end)
        O.CreateToggle(p, "Forever passive badges", "Poised, Cold Blood, Remorseless, Deadly.", 234, -26, 214, function() return db.showBadges end, function(v) db.showBadges = v; RG:ApplyLayout() end)
        O.CreateToggle(p, "Red out-of-range tint", "Highlight melee spells out of reach.", 0, -54, 214, function() return db.rangeTint end, function(v) db.rangeTint = v end)
        O.CreateToggle(p, "Show keybinds", "Action bar & macro keybind text.", 234, -54, 214, function() return db.showKeybinds end, function(v) db.showKeybinds = v end)
        O.CreateActionButton(p, "Preview GS 7s Window", 0, -92, 160, 24, function() state.gsPreview = not state.gsPreview; HUD:WakeUpdate() end)
        O.CreateActionButton(p, "Preview Riposte Proc", 170, -92, 160, 24, function() state.ripostePreview = not state.ripostePreview; HUD:WakeUpdate() end)
    end)

    O.AddTab("rg_bars", "Bars & CC Timers", "Interface\\Icons\\Ability_Rogue_Eviscerate", function(p)
        O.CreateSectionHeader(p, "Combo Points, Dual Swing, Buff & CC Bars", 0, -4, 452)
        O.CreateToggle(p, "Combo Points bar", "Secret-safe 5-segment CP bar.", 0, -26, 214, function() return db.showCombo end, function(v) db.showCombo = v; RG:ApplyLayout() end)
        O.CreateToggle(p, "Dual swing timer", "Main-hand + 40% parry haste.", 234, -26, 214, function() return db.showSwing end, function(v) db.showSwing = v; RG:ApplyLayout() end)
        O.CreateToggle(p, "Include off-hand", "Shown while dual-wielding.", 0, -54, 214, function() return db.showOffhand ~= false end, function(v) db.showOffhand = v end)
        O.CreateToggle(p, "Hide Blizzard swing bars", "Makes default swing bars transparent.", 234, -54, 214, function() return db.hideBlizzSwing ~= false end, function(v) db.hideBlizzSwing = v; ApplyNativeSwingVisibility() end)
        O.CreateToggle(p, "Buff timer bars (5)", "AR, BF, GS, Venom, BK, SnD, Evasion...", 0, -82, 214, function() return db.showAuraBars end, function(v) db.showAuraBars = v; RG:ApplyLayout() end)
        O.CreateToggle(p, "CC timer bars", "Sap, Blind, Gouge, Cheap/Kidney Shot.", 234, -82, 214, function() return db.showCC end, function(v) db.showCC = v; RG:ApplyLayout() end)
    end)

    O.AddTab("rg_alerts", "Alerts & Stealth Eye", "Interface\\Icons\\Ability_Kick", function(p)
        O.CreateSectionHeader(p, "Kick, Feint, Low HP, Cues & Stealth Eye", 0, -4, 452)
        O.CreateToggle(p, "Kick interrupt alert", "Pops up on interruptible target casts.", 0, -26, 214, function() return db.showKick end, function(v) db.showKick = v end)
        O.CreateToggle(p, "Announce Kick in group", "Posts interrupted spell to party/raid.", 234, -26, 214, function() return db.announceKick end, function(v) db.announceKick = v end)
        O.CreateToggle(p, "Feint / Vanish prompt", "Warns before pulling threat off tank.", 0, -54, 214, function() return db.showFeint end, function(v) db.showFeint = v end)
        O.CreateToggle(p, "Stealth detection eye", "Safe/Close/Danger eye while stealthed.", 234, -54, 214, function() return db.showStealthEye end, function(v) db.showStealthEye = v end)
        O.CreateToggle(p, "BAIL OUT! escape bar", "Shows Vanish/Evasion/Gouge/Sprint/Blind.", 0, -82, 214, function() return db.showLowHealth end, function(v) db.showLowHealth = v end)
        O.CreateSlider(p, "BAIL OUT! HP %", 234, -80, 214, 15, 60, 5, "%d%%", function() return db.lowHealthAt or 35 end, function(v) db.lowHealthAt = v; state.lowHpCurveAt = nil end)
        O.CreateToggle(p, "Combat cues banner", "Behind, range, Expose, Sap broke, Immune.", 0, -120, 260, function() return db.showCues end, function(v) db.showCues = v; RG:ApplyLayout() end)
        O.CreateActionButton(p, "Preview Kick", 0, -158, 106, 24, function() state.kickPreview = not state.kickPreview; HUD:WakeUpdate() end)
        O.CreateActionButton(p, "Preview Bail Out", 112, -158, 106, 24, function() state.lowHpPreview = not state.lowHpPreview; HUD:WakeUpdate() end)
        O.CreateActionButton(p, "Preview Feint", 224, -158, 106, 24, function() state.feintPreview = not state.feintPreview; HUD:WakeUpdate() end)
        O.CreateActionButton(p, "Preview Eye", 336, -158, 106, 24, function() state.stealthPreview = not state.stealthPreview; HUD:WakeUpdate() end)
    end)

    O.AddTab("rg_cd", "Cooldowns & Procs", "Interface\\Icons\\Ability_Rogue_Sprint", function(p)
        O.CreateSectionHeader(p, "Cooldown Row & Mirrored Proc Alerts", 0, -4, 452)
        O.CreateToggle(p, "Show Cooldown row", "Includes Trinkets 13/14 & Racials.", 0, -26, 214, function() return db.showCooldowns end, function(v) db.showCooldowns = v; RG:ApplyLayout() end)
        O.CreateDropdown(p, "CD display mode", "Always, only on CD, or only ready.", 234, -26, 214,
            { { value = "always", label = "Always" }, { value = "oncd", label = "On CD" }, { value = "ready", label = "Ready" } },
            function() return db.cdMode end, function(v) db.cdMode = v end)
        O.CreateToggle(p, "Mirrored proc alerts", "Side bouncing icons for Riposte/GS.", 0, -56, 214, function() return db.showProcs end, function(v) db.showProcs = v end)
        O.CreateToggle(p, "Proc alert sound", "Play sound on Riposte/Kick/Break.", 234, -56, 214, function() return db.procSound end, function(v) db.procSound = v end)
    end)

    O.AddTab("rg_util", "Poisons & Consumables", "Interface\\Icons\\Ability_Poisons", function(p)
        O.CreateSectionHeader(p, "Interactive Poison Medallions & Consumables", 0, -4, 452)
        O.CreateToggle(p, "Clickable poison buttons", "Left-click apply, right-click pick.", 0, -26, 214, function() return db.showPoisonBtns end, function(v) db.showPoisonBtns = v; RG:ApplyLayout() end)
        O.CreateToggle(p, "OOC poison text alert", "Flags missing MH / OH poisons.", 234, -26, 214, function() return db.showPoisons end, function(v) db.showPoisons = v end)
        O.CreateToggle(p, "Thistle Tea / Pot / HS", "Clickable consumables beside poisons.", 0, -54, 240, function() return db.showConsumables end, function(v) db.showConsumables = v; RG:ApplyLayout() end)
        local mhAdv, ohAdv, why = GetPoisonAdvice()
        O.CreateSectionHeader(p, string.format("Build Advice (%s): MH %s • OH %s", why, mhAdv, ohAdv), 0, -90, 452)
    end)
end

function RG:PrintDebug()
    HUD:Print(string.format("Rogue v2.9.8: Spec=%s Scheme=%s CP=%d(secret=%s) MH=%s(%dch) OH=%s(%dch) CC=%d Eye=%s",
        tostring(state.spec), tostring(GetCharDB().scheme), state.cpKnown, tostring(state.cpSecret),
        tostring(state.mhPoison), state.mhCharges, tostring(state.ohPoison), state.ohCharges,
        #state.ccActive, tostring(state.stealthLevel)))
end
