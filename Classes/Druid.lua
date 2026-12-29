-- JimJimHUD: Druid v2.0 Class Module (Max Druid Suite Forever + All-Form Hybrid + Living Nature Art!)
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector
local AE = HUD.ArcEngine
local CM = HUD.CooldownManager
local EM = HUD.EditMode
local SB = HUD.SecureButtons

local DR = {}
HUD:RegisterClassModule("DRUID", DR)

DR.classToken = "DRUID"
DR.icon = "Interface\\Icons\\Ability_Druid_CatForm"
DR.isV2 = true
DR.capabilities = { tankCapable = true, hasRunReport = true, usesSwingTimer = false, usesCooldownManager = true }

local DR_RING = HUD.MEDIA_PATH .. "Druid\\DruidRingFrame"

-- =========================================================================
-- Form Themes & Power Mapping
-- =========================================================================
local FORM_IDS = {
    [1] = "cat", [2] = "tree", [3] = "travel", [4] = "aquatic",
    [5] = "bear", [8] = "bear", [27] = "flight", [29] = "flight", [31] = "moonkin",
}
local FORM_AURAS = {
    { form = "bear",    ids = { 5487, 9634 } },
    { form = "cat",     ids = { 768 } },
    { form = "moonkin", ids = { 24858 } },
    { form = "travel",  ids = { 783 } },
    { form = "aquatic", ids = { 1066 } },
}
local FORM_THEMES = {
    caster  = { label = "CASTER",  power = 0, pLabel = "MANA",   art = { 0.36, 0.96, 0.56 }, fill = { 0.20, 0.52, 1.00 }, fillEnd = { 0.42, 0.80, 1.00 }, accent = { 0.36, 0.96, 0.56 } },
    tree    = { label = "TREE",    power = 0, pLabel = "MANA",   art = { 0.36, 0.96, 0.56 }, fill = { 0.22, 0.86, 0.52 }, fillEnd = { 0.56, 0.98, 0.72 }, accent = { 0.44, 0.96, 0.62 } },
    moonkin = { label = "MOONKIN", power = 0, pLabel = "MANA",   art = { 0.54, 0.78, 1.00 }, fill = { 0.34, 0.62, 1.00 }, fillEnd = { 0.72, 0.88, 1.00 }, accent = { 0.60, 0.84, 1.00 } },
    cat     = { label = "CAT",     power = 3, pLabel = "ENERGY", art = { 1.00, 0.80, 0.24 }, fill = { 1.00, 0.84, 0.16 }, fillEnd = { 1.00, 0.94, 0.52 }, accent = { 1.00, 0.82, 0.26 } },
    bear    = { label = "BEAR",    power = 1, pLabel = "RAGE",   art = { 0.98, 0.36, 0.24 }, fill = { 0.94, 0.20, 0.14 }, fillEnd = { 1.00, 0.46, 0.20 }, accent = { 0.98, 0.38, 0.24 } },
    travel  = { label = "TRAVEL",  power = 0, pLabel = "MANA",   art = { 0.26, 0.88, 0.90 }, fill = { 0.22, 0.60, 0.96 }, fillEnd = { 0.42, 0.90, 0.92 }, accent = { 0.30, 0.90, 0.92 } },
    aquatic = { label = "AQUATIC", power = 0, pLabel = "MANA",   art = { 0.26, 0.88, 0.90 }, fill = { 0.22, 0.60, 0.96 }, fillEnd = { 0.42, 0.90, 0.92 }, accent = { 0.30, 0.90, 0.92 } },
    flight  = { label = "FLIGHT",  power = 0, pLabel = "MANA",   art = { 0.26, 0.88, 0.90 }, fill = { 0.22, 0.60, 0.96 }, fillEnd = { 0.42, 0.90, 0.92 }, accent = { 0.30, 0.90, 0.92 } },
}

local FORM_ART_FILES = {
    caster  = { l = "Druid\\DruidNatureLeft",  r = "Druid\\DruidNatureRight",  sl = "Druid\\DruidSurgeLeft",        sr = "Druid\\DruidSurgeRight" },
    tree    = { l = "Druid\\DruidNatureLeft",  r = "Druid\\DruidNatureRight",  sl = "Druid\\DruidSurgeLeft",        sr = "Druid\\DruidSurgeRight" },
    cat     = { l = "Druid\\DruidCatLeft",     r = "Druid\\DruidCatRight",     sl = "Druid\\DruidCatSurgeLeft",     sr = "Druid\\DruidCatSurgeRight" },
    bear    = { l = "Druid\\DruidBearLeft",    r = "Druid\\DruidBearRight",    sl = "Druid\\DruidBearSurgeLeft",    sr = "Druid\\DruidBearSurgeRight" },
    moonkin = { l = "Druid\\DruidMoonkinLeft", r = "Druid\\DruidMoonkinRight", sl = "Druid\\DruidMoonkinSurgeLeft", sr = "Druid\\DruidMoonkinSurgeRight" },
    travel  = { l = "Druid\\DruidTravelLeft",  r = "Druid\\DruidTravelRight",  sl = "Druid\\DruidTravelSurgeLeft",  sr = "Druid\\DruidTravelSurgeRight" },
    flight  = { l = "Druid\\DruidTravelLeft",  r = "Druid\\DruidTravelRight",  sl = "Druid\\DruidTravelSurgeLeft",  sr = "Druid\\DruidTravelSurgeRight" },
    aquatic = { l = "Druid\\DruidAquaticLeft", r = "Druid\\DruidAquaticRight", sl = "Druid\\DruidAquaticSurgeLeft", sr = "Druid\\DruidAquaticSurgeRight" },
}
local TEST_FORM_CYCLE = { "caster", "cat", "bear", "moonkin", "travel", "aquatic" }

-- =========================================================================
-- Verified WoW Forever & Classic Druid Constants
-- =========================================================================
local CP_TYPE = (Enum and Enum.PowerType and Enum.PowerType.ComboPoints) or 4
local LACERATE_ID        = 1235827
local PRIMAL_BITE_ID     = 407995
local SHIFTING_POWER_ID  = 1322605
local ECLIPSE_ID         = 408248
local CLEARCAST_ID       = 16870
local NATURES_GRACE_ID   = 16886
local NATURES_SWIFT_ID   = 17116
local OMEN_ID            = 16864
local PROWL_AURAS        = { 5215, 6783, 9913 }
local FERAL_INSTINCT_IDS = { 16947, 16948, 16949 } -- 3 ranks
local SEE_STEALTH_AURAS  = { 20600, 12608, 19885, 19480 }
local HOT_DURATIONS      = { ["Rejuvenation"] = 12, ["Regrowth"] = 21, ["Wild Growth"] = 7 }
local HOT_ICONS          = { ["Rejuvenation"] = 136081, ["Regrowth"] = 136085, ["Wild Growth"] = 236153 }
local HOT_COLORS         = {
    ["Rejuvenation"] = { 0.86, 0.38, 0.96 },
    ["Regrowth"]     = { 0.32, 0.92, 0.46 },
    ["Wild Growth"]  = { 0.28, 0.86, 0.72 },
}

local CC_SPELLS = {
    roots     = { name = "Entangling Roots", icon = 136100, color = { 0.35, 0.84, 0.28 }, breaks = true },
    hibernate = { name = "Hibernate",        icon = 136090, color = { 0.55, 0.72, 0.96 }, breaks = true },
    bash      = { name = "Bash",             icon = 132114, color = { 0.95, 0.55, 0.16 } },
    pounce    = { name = "Pounce",           icon = 132142, color = { 0.95, 0.82, 0.20 } },
    charge    = { name = "Feral Charge",     icon = 132183, color = { 0.84, 0.42, 0.22 } },
}
local CC_BY_NAME = {}
for k, def in pairs(CC_SPELLS) do CC_BY_NAME[def.name] = k end

local CAST_BUFF_DURS = {
    ["Tiger's Fury"]          = { key = "tf",      dur = 6,  icon = 132242, col = { 1.00, 0.72, 0.20 } },
    ["Frenzied Regeneration"] = { key = "frenzy",  dur = 10, icon = 132091, col = { 0.94, 0.28, 0.22 } },
    ["Barkskin"]              = { key = "bark",    dur = 15, icon = 136097, col = { 0.80, 0.58, 0.28 } },
    ["Innervate"]             = { key = "innerv",  dur = 20, icon = 136048, col = { 0.38, 0.82, 1.00 } },
    ["Dash"]                  = { key = "dash",    dur = 15, icon = 132120, col = { 1.00, 0.86, 0.32 } },
    ["Enrage"]                = { key = "enrage",  dur = 10, icon = 132126, col = { 0.96, 0.32, 0.18 } },
    ["Nature's Grasp"]        = { key = "grasp",   dur = 45, icon = 136063, col = { 0.40, 0.92, 0.44 } },
    ["Nature's Swiftness"]    = { key = "ns",      dur = 20, icon = 136076, col = { 0.36, 0.96, 0.68 } },
}

local ABILITY_BY_KEY = {
    ravage    = { names = { "Ravage" },                   icon = 132141 },
    pounce    = { names = { "Pounce" },                   icon = 132142 },
    tf        = { names = { "Tiger's Fury" },             icon = 132242 },
    shifpow   = { names = { "Shifting Power" },           icon = 136048 },
    fff       = { names = { "Faerie Fire (Feral)" },      icon = 136033 },
    rake      = { names = { "Rake" },                     icon = 132122, debuff = true },
    rip       = { names = { "Rip" },                      icon = 132152, debuff = true },
    fb        = { names = { "Ferocious Bite" },           icon = 132127 },
    claw      = { names = { "Claw" },                     icon = 132140 },
    shred     = { names = { "Shred" },                    icon = 136231 },
    dash      = { names = { "Dash" },                     icon = 132120 },
    charge    = { names = { "Feral Charge" },             icon = 132183 },
    growl     = { names = { "Growl" },                    icon = 132270 },
    bash      = { names = { "Bash" },                     icon = 132114 },
    pbite     = { names = { "Primal Bite" },              icon = 132140 },
    lacerate  = { names = { "Lacerate" },                 icon = 132131, debuff = true },
    maul      = { names = { "Maul" },                     icon = 132136 },
    demo      = { names = { "Demoralizing Roar" },        icon = 132121, debuff = true },
    swipe     = { names = { "Swipe" },                    icon = 134296 },
    enrage    = { names = { "Enrage" },                   icon = 132126 },
    frenzy    = { names = { "Frenzied Regeneration" },    icon = 132091 },
    moonkin   = { names = { "Moonkin Form" },             icon = 136036 },
    ff        = { names = { "Faerie Fire" },              icon = 136033, debuff = true },
    moonfire  = { names = { "Moonfire" },                 icon = 136096, debuff = true },
    insect    = { names = { "Insect Swarm" },             icon = 136045, debuff = true },
    starfire  = { names = { "Starfire" },                 icon = 135753 },
    wrath     = { names = { "Wrath" },                    icon = 136006 },
    innerv    = { names = { "Innervate" },                icon = 136048 },
    bark      = { names = { "Barkskin" },                 icon = 136097 },
    hurricane = { names = { "Hurricane" },                icon = 136018 },
    swiftmend = { names = { "Swiftmend" },                icon = 134914 },
    wildgrow  = { names = { "Wild Growth" },              icon = 236153 },
    rejuv     = { names = { "Rejuvenation" },             icon = 136081 },
    regrowth  = { names = { "Regrowth" },                 icon = 136085 },
    ht        = { names = { "Healing Touch" },            icon = 136041 },
    ns        = { names = { "Nature's Swiftness" },       icon = 136076 },
    decurse   = { names = { "Remove Curse" },             icon = 135952 },
    poison    = { names = { "Abolish Poison", "Cure Poison" }, icon = 136068 },
}

local FORM_PRIORITY = {
    cat_stealth = { "ravage", "pounce", "tf", "fff", "rake", "claw", "shred", "dash", "charge" },
    cat         = { "tf", "shifpow", "fff", "rake", "rip", "fb", "claw", "shred", "charge" },
    bear        = { "growl", "bash", "pbite", "lacerate", "maul", "demo", "fff", "swipe", "enrage", "frenzy" },
    balance     = { "moonkin", "ff", "moonfire", "insect", "starfire", "wrath", "innerv", "bark", "hurricane" },
    resto       = { "swiftmend", "wildgrow", "rejuv", "regrowth", "ht", "ns", "innerv", "decurse", "poison" },
}

local COOLDOWN_NAMES = {
    "Barkskin", "Innervate", "Rebirth", "Nature's Swiftness", "Tranquility",
    "Swiftmend", "Dash", "Enrage", "Frenzied Regeneration", "Bash",
    "Feral Charge", "Nature's Grasp", "Tiger's Fury", "Shifting Power",
}

local ESCAPE_DEFS = {
    { key = "frenzy",   name = "Frenzied Regeneration", icon = 132091, form = "bear", short = "FRENZY" },
    { key = "bark",     name = "Barkskin",              icon = 136097, form = "any",  short = "BARKSKIN" },
    { key = "ns",       name = "Nature's Swiftness",    icon = 136076, form = "any",  short = "NS + HT" },
    { key = "dash",     name = "Dash",                  icon = 132120, form = "cat",  short = "DASH" },
    { key = "roots",    name = "Entangling Roots",      icon = 136100, form = "any",  short = "ROOTS + TRAVEL" },
    { key = "hib",      name = "Hibernate",             icon = 136090, form = "any",  short = "HIBERNATE", beastOnly = true },
    { key = "grasp",    name = "Nature's Grasp",        icon = 136063, form = "any",  short = "GRASP" },
    { key = "regrowth", name = "Regrowth",              icon = 136085, form = "any",  short = "REGROWTH" },
    { key = "ht",       name = "Healing Touch",         icon = 136041, form = "any",  short = "HEAL TOUCH" },
}

local REBIRTH_SEEDS = { "Ironwood Seed", "Hornbeam Seed", "Ashwood Seed", "Stranglethorn Seed", "Maple Seed" }
local GIFT_REAGENTS = { "Wild Thornroot", "Wild Berries" }

local DEFAULT_DR_DB = {
    showClassArt    = true,
    artFormOverride = "auto",
    showResArc      = true,
    showBuffArc     = true,
    showManaReserve = true,
    showOvercap     = true,
    overcapAt       = 90,
    rageReserve     = 15,
    finisherCP      = 5,
    tankMode        = "auto", -- "auto" (Bear form), "always", "off"
    showAbilities   = true,
    showCombo       = true,
    showLacerate    = true,
    showSwing       = true,
    showHoTs        = true,
    showCC          = true,
    ccSound         = true,
    showStealthEye  = true,
    showBashAlert   = true,
    showLowHealth   = true,
    lowHealthAt     = 35,
    showProcs       = true,
    procSound       = true,
    showCooldowns   = true,
    cdMode          = "always",
    showForms       = true,
    showBuffBtns    = true,
    thornsReminder  = false,
    showKeybinds    = true,
    rangeTint       = true,
}

local function GetDB()
    return HUD:GetClassDB("DRUID", DEFAULT_DR_DB)
end

local function GetCharDB()
    if not JimJimHUDCharDB then JimJimHUDCharDB = {} end
    if type(JimJimHUDCharDB.druid) ~= "table" then JimJimHUDCharDB.druid = {} end
    return JimJimHUDCharDB.druid
end

local state = {
    spec = "Feral",
    form = "caster",
    prevForm = "caster",
    powerType = 0,
    powerPct = 100,
    powerSecret = false,
    manaPct = 100,
    manaSecret = false,
    cpKnown = 0,
    cpSecret = false,
    lacerateStacks = 0,
    lacerateRem = 0,
    mhStart = 0, mhEnd = 0, mhDur = 2.0,
    maulQueued = false,
    activeBuffs = {},
    targetDebuffs = {},
    targetHoTs = {},
    hotCasts = {}, -- guid -> { hotName = { endT, dur } }
    castTimers = {},
    ccActive = {},
    ccWarned = {},
    eclipseUp = false,
    clearcastUp = false,
    ngUp = false,
    nsUp = false,
    prevProcKey = nil,
    lastTargetCast = nil,
    lastBashSoundAt = 0,
    lastBashAlertID = nil,
    stealthLevel = "HIDDEN",
    stealthLabel = "",
    lastStealthScan = 0,
    knownCDs = {},
    knownForms = {},
    racialByName = nil,
    surgeStart = 0, surgeDur = 1.0, surgeColor = FORM_THEMES.caster.art,
    activeArtForm = nil,
    testArtForm = nil,
    pulsePhase = 0,
    editShown = false,
    stealthPreview = false,
    bashPreview = false,
    lowHpPreview = false,
    eclipsePreview = false,
    capCurve = nil, capCurveAt = nil,
    lowHpCurve = nil, lowHpCurveAt = nil,
    lastBuffSig = "",
}

-- =========================================================================
-- Safe Helpers
-- =========================================================================
local function FormatShort(sec)
    if not sec or sec <= 0 then return "" end
    if sec >= 60 then return string.format("%dm", math.ceil(sec / 60)) end
    if sec >= 10 then return string.format("%d", math.ceil(sec)) end
    return string.format("%.1f", sec)
end

local function Theme()
    return FORM_THEMES[state.form] or FORM_THEMES.caster
end

local function TriggerSurge(color, dur)
    state.surgeColor = color or Theme().art
    state.surgeStart = GetTime()
    state.surgeDur = dur or 0.95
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

local function ResolveFirstKnown(names)
    for _, nm in ipairs(names) do
        local ent = C.IsSpellKnownByName(nm)
        if ent then return nm, ent end
    end
    return nil, nil
end

local function KnowsAnyID(ids)
    for _, id in ipairs(ids) do
        if C.IsSpellIDKnown(id) then return true end
    end
    return false
end

local function ReadFormAndPower()
    local pt = UnitPowerType and C.SafeNumber(UnitPowerType("player"))
    local form = nil
    local readable = false
    if GetShapeshiftFormID then
        local ok, raw = pcall(GetShapeshiftFormID)
        if ok then
            if raw == nil then
                readable = true
            elseif not C.IsSecret(raw) then
                readable = true
                form = FORM_IDS[C.SafeNumber(raw) or -1]
            end
        end
    end
    if not form then
        if pt == 3 then form = "cat"
        elseif pt == 1 then form = "bear"
        elseif readable then form = "caster"
        elseif C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
            for _, entry in ipairs(FORM_AURAS) do
                for _, id in ipairs(entry.ids) do
                    local ok, a = pcall(C_UnitAuras.GetPlayerAuraBySpellID, id)
                    if ok and a ~= nil and not C.IsSecret(a) then form = entry.form; break end
                end
                if form then break end
            end
        end
    end
    form = form or "caster"
    if not pt or (pt ~= 0 and pt ~= 1 and pt ~= 3) then
        pt = (form == "cat" and 3) or (form == "bear" and 1) or 0
    end
    return form, pt
end

local function IsProwlingNow()
    if state.form ~= "cat" then return false end
    if IsStealthed then
        local ok, v = pcall(IsStealthed)
        if ok and C.SafeBool(v) == true then return true end
    end
    if C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
        for _, id in ipairs(PROWL_AURAS) do
            local ok, a = pcall(C_UnitAuras.GetPlayerAuraBySpellID, id)
            if ok and a ~= nil and not C.IsSecret(a) then return true end
        end
    end
    return false
end

local function IsHostileTarget()
    if not (UnitExists and UnitExists("target")) then return false end
    if UnitIsDeadOrGhost and C.SafeBool(UnitIsDeadOrGhost("target")) == true then return false end
    return UnitCanAttack and C.SafeBool(UnitCanAttack("player", "target")) == true
end

local function IsFriendlyTarget()
    if not (UnitExists and UnitExists("target")) then return false end
    if UnitIsDeadOrGhost and C.SafeBool(UnitIsDeadOrGhost("target")) == true then return false end
    if UnitIsUnit and C.SafeBool(UnitIsUnit("target", "player")) == true then return false end
    return UnitCanAssist and C.SafeBool(UnitCanAssist("player", "target")) == true
end

local function TargetOnOtherAlly()
    if not IsHostileTarget() or not (UnitExists and UnitExists("targettarget")) then return false end
    if UnitIsUnit and C.SafeBool(UnitIsUnit("targettarget", "player")) == true then return false end
    return UnitCanAssist and C.SafeBool(UnitCanAssist("player", "targettarget")) == true
end

local function TargetCanHibernate()
    if not IsHostileTarget() or not UnitCreatureType then return false end
    local ok, nm, cid = pcall(UnitCreatureType, "target")
    if not ok then return false end
    local id = C.SafeNumber(cid)
    if id == 1 or id == 2 then return true end
    local s = C.SafeString(nm)
    return s == "Beast" or s == "Dragonkin"
end

local function RefreshKnownSpells()
    state.racialByName = select(2, C.GetPlayerRacialInfo())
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

    wipe(state.knownForms)
    local bearNm, bearEnt = ResolveFirstKnown({ "Dire Bear Form", "Bear Form" })
    if bearNm then state.knownForms[#state.knownForms + 1] = { form = "bear", name = bearNm, id = bearEnt.spellID, icon = bearEnt.icon or 132276 } end
    local catNm, catEnt = ResolveFirstKnown({ "Cat Form" })
    if catNm then state.knownForms[#state.knownForms + 1] = { form = "cat", name = catNm, id = catEnt.spellID, icon = catEnt.icon or 132115 } end
    local trvNm, trvEnt = ResolveFirstKnown({ "Travel Form" })
    if trvNm then state.knownForms[#state.knownForms + 1] = { form = "travel", name = trvNm, id = trvEnt.spellID, icon = trvEnt.icon or 132144 } end
    local mkNm, mkEnt = ResolveFirstKnown({ "Moonkin Form" })
    if mkNm then state.knownForms[#state.knownForms + 1] = { form = "moonkin", name = mkNm, id = mkEnt.spellID, icon = mkEnt.icon or 136036 } end
    local aqNm, aqEnt = ResolveFirstKnown({ "Aquatic Form" })
    if aqNm then state.knownForms[#state.knownForms + 1] = { form = "aquatic", name = aqNm, id = aqEnt.spellID, icon = aqEnt.icon or 132112 } end
end

local function ScanAurasSafe(unit, filter)
    local byName, hidden = {}, false
    if not (UnitExists and UnitExists(unit)) then return byName, false end
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        for i = 1, 40 do
            local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
            if not ok or not a then break end
            local nm = C.SafeString(a.name)
            if not nm then
                hidden = true
            else
                byName[nm] = {
                    expires = C.SafeNumber(a.expirationTime) or 0,
                    dur = C.SafeNumber(a.duration) or 0,
                    icon = (not C.IsSecret(a.icon)) and a.icon or nil,
                    stacks = C.SafeNumber(a.applications) or 0,
                    spellId = C.SafeNumber(a.spellId),
                    debuffType = C.SafeString(a.dispelName),
                }
            end
        end
    end
    return byName, hidden
end

local function GetActiveTimer(auraName, castKey)
    local now = GetTime()
    local a = auraName and state.activeBuffs[auraName]
    if a and a.expires and a.expires > now and a.dur and a.dur > 0 then
        return a.expires - now, a.dur, a.icon
    end
    local ct = castKey and state.castTimers[castKey]
    if ct and ct.endT > now and ct.dur > 0 then
        return ct.endT - now, ct.dur, ct.icon
    end
    return 0, 0, nil
end

local function HasHealUnitDebuffType(wanted)
    local unit = IsFriendlyTarget() and "target" or "player"
    local map = ScanAurasSafe(unit, "HARMFUL")
    for _, a in pairs(map) do
        if a.debuffType == wanted then return true end
    end
    return false
end

local function GetHoTRemaining(hotName, unit)
    local now = GetTime()
    unit = unit or (IsFriendlyTarget() and "target" or "player")
    if unit == "player" then
        local a = state.activeBuffs[hotName]
        if a and a.expires and a.expires > now and a.dur and a.dur > 0 then
            return a.expires - now, a.dur
        end
    else
        local a = state.targetHoTs[hotName]
        if a and a.expires and a.expires > now and a.dur and a.dur > 0 then
            return a.expires - now, a.dur
        end
    end
    local guid = C.GetUnitGUIDSafe(unit)
    local cEntry = guid and state.hotCasts[guid] and state.hotCasts[guid][hotName]
    if cEntry and cEntry.endT > now then
        return cEntry.endT - now, cEntry.dur
    end
    return 0, 0
end

local function GetEffectiveStealthLevel()
    local lvl = (UnitLevel and C.SafeNumber(UnitLevel("player"))) or 1
    local bonus = 0
    for r = #FERAL_INSTINCT_IDS, 1, -1 do
        if C.IsSpellIDKnown(FERAL_INSTINCT_IDS[r]) then bonus = bonus + r; break end
    end
    if UnitRace then
        local ok, _, race = pcall(UnitRace, "player")
        if ok and race == "NightElf" then bonus = bonus + 1 end
    end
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

local function EstimateYards(unit)
    if C.IsSpellInRange("Claw", unit) == true or C.IsSpellInRange("Maul", unit) == true then return 5 end
    if CheckInteractDistance then
        local ok3, c3 = pcall(CheckInteractDistance, unit, 3)
        if ok3 and C.SafeBool(c3) == true then return 9.9 end
        local ok2, c2 = pcall(CheckInteractDistance, unit, 2)
        if ok2 and C.SafeBool(c2) == true then return 11.1 end
        local ok4, c4 = pcall(CheckInteractDistance, unit, 4)
        if ok4 and C.SafeBool(c4) == true then return 28 end
    end
    if C.IsSpellInRange("Entangling Roots", unit) == true then return 30 end
    return 40
end

local function ScanStealthThreat()
    local now = GetTime()
    if state.stealthPreview then
        state.stealthLevel = "YELLOW"
        state.stealthLabel = "PROWL CLOSE (~9yd)"
        return
    end
    if (not GetDB().showStealthEye) or HUD.inCombat or (not IsProwlingNow()) then
        state.stealthLevel = "HIDDEN"
        state.stealthLabel = ""
        return
    end
    if (now - state.lastStealthScan) < 0.25 then return end
    state.lastStealthScan = now

    local eff = GetEffectiveStealthLevel()
    local worst = "SAFE"
    local bestLabel = "PROWL SAFE"
    local function CheckUnit(unit)
        if not (UnitExists and UnitExists(unit) and UnitCanAttack and C.SafeBool(UnitCanAttack("player", unit)) == true) then return end
        if UnitIsDeadOrGhost and C.SafeBool(UnitIsDeadOrGhost(unit)) == true then return end
        if UnitHasSeeStealth(unit) then worst = "DANGER"; bestLabel = "CAN SEE YOU!"; return end
        local ml = (UnitLevel and C.SafeNumber(UnitLevel(unit))) or 0
        if ml <= 0 then ml = eff + 3 end
        local detRange = math.max(3, 9 + (ml - eff))
        local dist = EstimateYards(unit)
        if dist <= detRange + 0.5 then
            worst = "DANGER"; bestLabel = string.format("DANGER (~%dyd)", math.floor(dist + 0.5))
        elseif dist <= detRange + 5 and worst ~= "DANGER" then
            worst = "YELLOW"; bestLabel = string.format("CLOSE (~%dyd)", math.floor(dist + 0.5))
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

local function SyncCC(now)
    local tGuid = C.GetUnitGUIDSafe("target")
    local tHostile = IsHostileTarget()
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
        local rem = cc.endT - now
        if rem <= 0 then
            state.ccWarned[cc.key .. tostring(cc.guid)] = nil
            table.remove(state.ccActive, i)
        else
            if CC_SPELLS[cc.key] and CC_SPELLS[cc.key].breaks and rem <= 3.0 then
                local wk = cc.key .. tostring(cc.guid)
                if not state.ccWarned[wk] and GetDB().ccSound then
                    state.ccWarned[wk] = true
                    C.PlayAlertSound((SOUNDKIT and SOUNDKIT.ALARM_CLOCK_WARNING_3) or 12867)
                end
            end
            if not HUD.inCombat then
                local u = (tHostile and tGuid == cc.guid and "target") or platesByGuid[cc.guid]
                if u then
                    local map, hid = ScanAurasSafe(u, "HARMFUL|PLAYER")
                    if not hid then
                        local a = map[cc.name]
                        if a and a.expires > now then
                            cc.endT = a.expires
                            if a.dur and a.dur > 0 then cc.dur = a.dur end
                        elseif (now - (cc.castAt or 0)) > 0.6 then
                            table.remove(state.ccActive, i)
                        end
                    end
                end
            end
        end
    end
end

local function SyncAll()
    local now = GetTime()
    local newForm, newPT = ReadFormAndPower()
    if newForm ~= state.form then
        state.prevForm = state.form
        state.form = newForm
        state.powerType = newPT
        TriggerSurge(Theme().art, 0.9)
        if HUD.RunReport then HUD.RunReport:RecordMetric("shifts", 1) end
        DR:ApplyLayout()
    else
        state.powerType = newPT
    end

    -- Player buffs & procs
    local pMap, pHidden = ScanAurasSafe("player", "HELPFUL")
    if not pHidden then
        wipe(state.activeBuffs)
        for nm, v in pairs(pMap) do state.activeBuffs[nm] = v end
    else
        for nm, v in pairs(pMap) do state.activeBuffs[nm] = v end
        if CM then
            for _, nm in ipairs({ "Eclipse", "Clearcasting", "Nature's Grace", "Tiger's Fury", "Frenzied Regeneration", "Barkskin", "Innervate", "Rejuvenation", "Regrowth", "Wild Growth" }) do
                local cr = CM:ReadTrackedBuff(nm)
                if cr and cr.tracked and cr.active then
                    local exp = (cr.startTime and cr.duration and cr.duration > 0) and (cr.startTime + cr.duration) or 0
                    state.activeBuffs[nm] = { expires = exp, dur = cr.duration or 0, icon = cr.icon }
                end
            end
        end
    end
    for k, ct in pairs(state.castTimers) do
        if ct.endT <= now then state.castTimers[k] = nil end
    end

    state.eclipseUp   = state.eclipsePreview or (state.activeBuffs["Eclipse"] ~= nil)
    state.clearcastUp = (state.activeBuffs["Clearcasting"] ~= nil)
    state.ngUp        = (state.activeBuffs["Nature's Grace"] ~= nil)
    state.nsUp        = (state.activeBuffs["Nature's Swiftness"] ~= nil) or (state.castTimers["ns"] ~= nil)

    local procKey = (state.eclipseUp and "eclipse") or (state.clearcastUp and "clearcast") or (state.ngUp and "ng") or (state.nsUp and "ns") or nil
    if procKey and procKey ~= state.prevProcKey then
        local col = (procKey == "eclipse" and { 0.56, 0.80, 1.00 }) or (procKey == "clearcast" and { 0.42, 0.96, 0.56 }) or { 0.96, 0.86, 0.34 }
        TriggerSurge(col, 0.95)
        if GetDB().procSound and not HUD.testMode then
            C.PlayAlertSound((SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959)
        end
        if HUD.RunReport then HUD.RunReport:RecordMetric("procsTriggered", 1) end
    end
    state.prevProcKey = procKey

    -- Shift-back Mana readout
    if UnitPower and UnitPowerMax then
        local mCur, mMax = C.SafeNumber(UnitPower("player", 0)), C.SafeNumber(UnitPowerMax("player", 0))
        if mCur and mMax and mMax > 0 then
            state.manaPct = (mCur / mMax) * 100
            state.manaSecret = false
        else
            state.manaSecret = true
        end
    end

    -- Target debuffs (Lacerate, Rip, Rake, Demo, Moonfire, Insect Swarm, Faerie Fire)
    wipe(state.targetDebuffs)
    state.lacerateStacks = 0; state.lacerateRem = 0
    if IsHostileTarget() then
        local tMap = ScanAurasSafe("target", "HARMFUL|PLAYER")
        for nm, v in pairs(tMap) do
            state.targetDebuffs[nm] = v
            if nm == "Lacerate" or v.spellId == LACERATE_ID then
                state.lacerateStacks = v.stacks > 0 and v.stacks or 1
                state.lacerateRem = (v.expires and v.expires > now) and (v.expires - now) or 0
            end
        end
    end

    -- Friendly target HoTs
    wipe(state.targetHoTs)
    if IsFriendlyTarget() then
        local hMap = ScanAurasSafe("target", "HELPFUL|PLAYER")
        for nm, v in pairs(hMap) do state.targetHoTs[nm] = v end
    end

    -- Bear Maul queued state
    state.maulQueued = (state.form == "bear") and (C.IsCurrentSpell and C.IsCurrentSpell("Maul") == true) or false

    SyncCC(now)
    ScanStealthThreat()
end

-- =========================================================================
-- Tile Factory
-- =========================================================================
local function CreateNatureTile(parent, size)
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
    ring:SetTexture(DR_RING)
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

function DR:RefreshSecureButtons(force)
    if not self.formBtns or InCombatLockdown() then return end
    local db = GetDB()
    local showF = (db.showForms ~= false)
    local fx = 0
    for i = 1, 5 do
        local b = self.formBtns[i]
        local def = state.knownForms[i]
        if showF and def then
            b:SetIcon(def.icon)
            b:SetSpellAction(def.name, def.id, nil)
            b.tooltipTitle = def.name
            b.tooltipHint = "Click to shift into " .. def.name .. "."
            b.formKey = def.form
            b:ClearAllPoints()
            b:SetPoint("LEFT", self.formsFrame, "LEFT", fx, 0)
            fx = fx + 40
            b:Show()
        else
            b.formKey = nil
            b:Hide()
        end
    end
    self.formsFrame:SetSize(math.max(40, fx - 6), 36)

    -- OOC Buff Reminder Medallions (Mark/Gift of the Wild + Thorns)
    local showB = (db.showBuffBtns ~= false) and (not HUD.inCombat)
    local bx = 0
    local markName, markEnt = ResolveFirstKnown({ "Mark of the Wild", "Gift of the Wild" })
    local thornsName, thornsEnt = ResolveFirstKnown({ "Thorns" })
    local bDefs = {}
    if showB and markName then
        local a = state.activeBuffs["Mark of the Wild"] or state.activeBuffs["Gift of the Wild"]
        local miss = (not a) or (a.expires and a.expires > 0 and (a.expires - GetTime()) < 120)
        if miss or state.editShown or HUD.testMode then
            bDefs[#bDefs + 1] = { name = markName, id = markEnt.spellID, icon = markEnt.icon or 136078, warn = miss }
        end
    end
    if showB and db.thornsReminder and thornsName then
        local a = state.activeBuffs["Thorns"]
        local miss = (not a) or (a.expires and a.expires > 0 and (a.expires - GetTime()) < 60)
        if miss or state.editShown or HUD.testMode then
            bDefs[#bDefs + 1] = { name = thornsName, id = thornsEnt.spellID, icon = thornsEnt.icon or 136104, warn = miss }
        end
    end
    for i = 1, 2 do
        local b = self.buffBtns[i]
        local d = bDefs[i]
        if d then
            b:SetIcon(d.icon)
            b:SetSpellAction(d.name, d.id, nil)
            b.tooltipTitle = d.name
            b.tooltipHint = "Click to buff " .. d.name .. "."
            b:SetPulse(d.warn, 0.36, 0.96, 0.56)
            b:ClearAllPoints()
            b:SetPoint("LEFT", self.buffBtnsFrame, "LEFT", bx, 0)
            bx = bx + 40
            b:Show()
        else
            b:Hide()
        end
    end
    self.buffBtnsFrame:SetSize(math.max(40, bx - 6), 34)
end

-- =========================================================================
-- Init
-- =========================================================================
function DR:Init(parentAnchor)
    self.anchor = parentAnchor
    state.spec = SD.GetEffectiveSpec()
    state.form, state.powerType = ReadFormAndPower()
    RefreshKnownSpells()

    local root = CreateFrame("Frame", "JimJimHUDDruidRoot", parentAnchor)
    root:SetAllPoints(parentAnchor)
    self.root = root

    -- 1. Bespoke Living Vines, Stag Antlers & Crescent Moon Artwork + Nature Surges
    self.artLeft = root:CreateTexture(nil, "BACKGROUND", nil, -4)
    self.artLeft:SetTexture(HUD.MEDIA_PATH .. "Druid\\DruidNatureLeft")
    self.artRight = root:CreateTexture(nil, "BACKGROUND", nil, -4)
    self.artRight:SetTexture(HUD.MEDIA_PATH .. "Druid\\DruidNatureRight")
    self.surgeLeft = root:CreateTexture(nil, "BACKGROUND", nil, -3)
    self.surgeLeft:SetTexture(HUD.MEDIA_PATH .. "Druid\\DruidSurgeLeft")
    self.surgeLeft:SetBlendMode("ADD"); self.surgeLeft:SetAlpha(0)
    self.surgeRight = root:CreateTexture(nil, "BACKGROUND", nil, -3)
    self.surgeRight:SetTexture(HUD.MEDIA_PATH .. "Druid\\DruidSurgeRight")
    self.surgeRight:SetBlendMode("ADD"); self.surgeRight:SetAlpha(0)

    -- Pre-warm all 6 form textures into GPU memory for zero-lag instant shapeshift swaps
    self._preloadTex = {}
    for _, fk in ipairs(TEST_FORM_CYCLE) do
        local af = FORM_ART_FILES[fk]
        for _, p in ipairs({ af.l, af.r, af.sl, af.sr }) do
            local t = root:CreateTexture(nil, "BACKGROUND", nil, -8)
            t:SetSize(1, 1); t:SetPoint("CENTER"); t:SetAlpha(0)
            t:SetTexture(HUD.MEDIA_PATH .. p)
            self._preloadTex[#self._preloadTex + 1] = t
        end
    end

    -- 2. Left Curved Form-Reactive Resource Arc (Secret-Safe!) + Cat Energy Overcap Host
    local th = Theme()
    self.resArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDDruidResourceArc",
        side = "LEFT", radius = 155, thickness = 15, segments = 64,
        trackColor = { 0.04, 0.06, 0.05, 0.86 }, trimColor = th.art,
        fillColor = th.fill, fillColorEnd = th.fillEnd,
    })
    self.resArc:EnableNativeStatusBar()

    local ocHost = CreateFrame("Frame", nil, root)
    ocHost:SetSize(256, 512)
    ocHost:SetPoint("RIGHT", root, "CENTER", -105, 0)
    ocHost:SetAlpha(0)
    local ocGlow = ocHost:CreateTexture(nil, "BACKGROUND", nil, -2)
    ocGlow:SetAllPoints()
    ocGlow:SetTexture(HUD.MEDIA_PATH .. "Druid\\DruidCatSurgeLeft")
    ocGlow:SetBlendMode("ADD")
    ocGlow:SetVertexColor(1.0, 0.84, 0.18, 0.85)
    local ocAnim = ocGlow:CreateAnimationGroup()
    ocAnim:SetLooping("BOUNCE")
    local ocA = ocAnim:CreateAnimation("Alpha")
    ocA:SetFromAlpha(0.22); ocA:SetToAlpha(0.95); ocA:SetDuration(0.32); ocA:SetSmoothing("IN_OUT")
    ocAnim:Play()
    self.overcapHost = ocHost

    -- 3. Right Curved Buff / Proc / HoT Arc + Thin Inner Racial Arc
    self.buffArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDDruidBuffArc",
        side = "RIGHT", radius = 155, thickness = 15, segments = 64,
        trackColor = { 0.04, 0.06, 0.05, 0.86 }, trimColor = th.art,
        fillColor = th.accent, fillColorEnd = th.art,
    })
    self.racialArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDDruidRacialArc",
        side = "RIGHT", radius = 136, thickness = 5, segments = 36,
        showBackdrop = false, showSpark = false, fillColor = th.accent,
    })

    -- 4. Shift-Back Mana Reserve Pill (shown in Cat & Bear Form)
    local manaPill = CreateFrame("Frame", "JimJimHUDDruidManaReserve", UIParent, C.BACKDROP_TEMPLATE)
    manaPill:SetSize(96, 18)
    manaPill:SetPoint("CENTER", UIParent, "CENTER", 0, -104)
    if manaPill.SetBackdrop then
        manaPill:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        manaPill:SetBackdropColor(0.03, 0.06, 0.14, 0.88)
        manaPill:SetBackdropBorderColor(0.24, 0.56, 0.96, 0.95)
    end
    manaPill.icon = manaPill:CreateTexture(nil, "OVERLAY")
    manaPill.icon:SetSize(13, 13); manaPill.icon:SetPoint("LEFT", 3, 0)
    manaPill.icon:SetTexture("Interface\\Icons\\INV_Potion_76"); manaPill.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    manaPill.text = manaPill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    manaPill.text:SetPoint("CENTER", 6, 0)
    manaPill:Hide()
    self.manaPill = manaPill

    -- 5. Secret-Safe Cat Combo Points Bar (dr_combo)
    local cpFrame = CreateFrame("Frame", "JimJimHUDDruidCombo", UIParent)
    cpFrame:SetSize(256, 14)
    cpFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -124)
    cpFrame.segs = {}
    for i = 1, 5 do
        local sb = CreateFrame("StatusBar", nil, cpFrame)
        sb:SetSize(48, 12); sb:SetPoint("LEFT", (i - 1) * 52, 0)
        sb:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        sb:SetMinMaxValues(i - 1, i); sb:SetValue(0)
        local bg = sb:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.06, 0.05, 0.04, 0.88)
        cpFrame.segs[i] = sb
    end
    cpFrame:Hide()
    self.cpFrame = cpFrame

    -- 6. Bear Lacerate 5-Pip Bar (dr_lacerate — shares 0, -124 cleanly with Cat CP bar!)
    local lacFrame = CreateFrame("Frame", "JimJimHUDDruidLacerate", UIParent)
    lacFrame:SetSize(256, 14)
    lacFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -124)
    lacFrame.pips = {}
    for i = 1, 5 do
        local bg = lacFrame:CreateTexture(nil, "BACKGROUND")
        bg:SetSize(42, 11); bg:SetPoint("LEFT", (i - 1) * 44, 0)
        bg:SetColorTexture(0.10, 0.04, 0.04, 0.88)
        local fill = lacFrame:CreateTexture(nil, "ARTWORK")
        fill:SetPoint("TOPLEFT", bg, "TOPLEFT", 1, -1); fill:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT", -1, 1)
        fill:SetColorTexture(0.94, 0.22, 0.14, 0.96); fill:Hide()
        lacFrame.pips[i] = fill
    end
    lacFrame.timeText = lacFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lacFrame.timeText:SetPoint("RIGHT", 0, 0)
    lacFrame:Hide()
    self.lacFrame = lacFrame

    -- 7. Feral Swing Timer + Bear Maul Queue (dr_swing)
    local swFrame = CreateFrame("Frame", "JimJimHUDDruidSwing", UIParent, C.BACKDROP_TEMPLATE)
    swFrame:SetSize(256, 16)
    swFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -144)
    if swFrame.SetBackdrop then
        swFrame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        swFrame:SetBackdropColor(0.05, 0.04, 0.04, 0.88)
        swFrame:SetBackdropBorderColor(0.24, 0.20, 0.16, 0.95)
    end
    local sb = CreateFrame("StatusBar", nil, swFrame)
    sb:SetPoint("TOPLEFT", 2, -2); sb:SetPoint("BOTTOMRIGHT", -2, 2)
    sb:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8"); sb:SetMinMaxValues(0, 1)
    swFrame.bar = sb
    swFrame.label = sb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    swFrame.label:SetPoint("CENTER")
    swFrame:Hide()
    self.swFrame = swFrame

    -- 8. Form- & Spec-Adaptive Priority Ability Row (dr_abilities)
    local abFrame = CreateFrame("Frame", "JimJimHUDDruidAbilities", UIParent)
    abFrame:SetSize(336, 40)
    abFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 146)
    abFrame.tiles = {}
    for i = 1, 9 do
        local t = CreateNatureTile(abFrame, 34)
        t:SetPoint("LEFT", (i - 1) * 38, 0); t:Hide()
        abFrame.tiles[i] = t
    end
    self.abFrame = abFrame

    -- 9. Target / Self HoT Bars (dr_hots)
    local hotFrame = CreateFrame("Frame", "JimJimHUDDruidHoTs", UIParent)
    hotFrame:SetSize(220, 50)
    hotFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -78)
    hotFrame.bars = {}
    for i = 1, 3 do
        local b = CreateFrame("StatusBar", nil, hotFrame)
        b:SetSize(220, 14); b:SetPoint("TOPLEFT", 0, -(i - 1) * 17)
        b:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8"); b:SetMinMaxValues(0, 1)
        local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.04, 0.08, 0.05, 0.86)
        b.icon = b:CreateTexture(nil, "OVERLAY"); b.icon:SetSize(14, 14); b.icon:SetPoint("LEFT", 0, 0); b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.label:SetPoint("LEFT", b.icon, "RIGHT", 4, 0)
        b.time = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.time:SetPoint("RIGHT", -3, 0)
        b:Hide()
        hotFrame.bars[i] = b
    end
    self.hotFrame = hotFrame

    -- 10. CC Control Bars (dr_cc: Roots, Hibernate, Bash, Pounce, Feral Charge)
    local ccFrame = CreateFrame("Frame", "JimJimHUDDruidCC", UIParent)
    ccFrame:SetSize(190, 66)
    ccFrame:SetPoint("CENTER", UIParent, "CENTER", 230, -60)
    ccFrame.bars = {}
    for i = 1, 4 do
        local b = CreateFrame("StatusBar", nil, ccFrame)
        b:SetSize(190, 14); b:SetPoint("TOPLEFT", 0, -(i - 1) * 17)
        b:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8"); b:SetMinMaxValues(0, 1)
        local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.04, 0.06, 0.05, 0.88)
        b.icon = b:CreateTexture(nil, "OVERLAY"); b.icon:SetSize(14, 14); b.icon:SetPoint("LEFT", 0, 0); b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.label:SetPoint("LEFT", b.icon, "RIGHT", 4, 0)
        b.time = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.time:SetPoint("RIGHT", -3, 0)
        b:Hide()
        ccFrame.bars[i] = b
    end
    self.ccFrame = ccFrame

    -- 11. Prowl Stealth Detection Eye (dr_stealth)
    local stealthFrame = CreateFrame("Frame", "JimJimHUDDruidStealthEye", UIParent)
    stealthFrame:SetSize(44, 44)
    stealthFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 22)
    stealthFrame:Hide()
    local stTile = CreateNatureTile(stealthFrame, 38)
    stTile:SetPoint("CENTER"); stTile.icon:SetTexture(132089)
    local stText = stealthFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    stText:SetPoint("TOP", stealthFrame, "BOTTOM", 0, -2)
    stealthFrame.tile = stTile; stealthFrame.text = stText
    self.stealthFrame = stealthFrame

    -- 12. Bear Interrupt Alert (dr_kick: BASH! / CHARGE!)
    local bashFrame = CreateFrame("Frame", "JimJimHUDDruidBashAlert", UIParent)
    bashFrame:SetSize(50, 50)
    bashFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 68)
    bashFrame:SetFrameStrata("HIGH"); bashFrame:Hide()
    local bt = CreateNatureTile(bashFrame, 48)
    bt:SetPoint("CENTER"); bt.icon:SetTexture(132114); bt.ring:SetVertexColor(1, 0.25, 0.18)
    local bLbl = bashFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    bLbl:SetPoint("TOP", bashFrame, "BOTTOM", 0, -2); bLbl:SetTextColor(1, 0.28, 0.2); bLbl:SetText("BASH!")
    local bSpell = bashFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bSpell:SetPoint("BOTTOM", bashFrame, "TOP", 0, 2)
    bashFrame.tile = bt; bashFrame.lbl = bLbl; bashFrame.spellText = bSpell
    self.bashFrame = bashFrame

    -- 13. Mirrored Proc Alerts (Eclipse / Clearcasting / Nature's Grace / Nature's Swiftness)
    local procL = CreateNatureTile(root, 48); procL:SetPoint("RIGHT", root, "CENTER", -196, 0); procL:Hide()
    local procR = CreateNatureTile(root, 48); procR:SetPoint("LEFT", root, "CENTER", 196, 0); procR:Hide()
    procR.icon:SetTexCoord(0.92, 0.08, 0.08, 0.92)
    self.procL = procL; self.procR = procR

    -- 14. Secret-Safe Low Health & Form-Aware Survival Escapes (dr_lowhp)
    local lowHpHost = CreateFrame("Frame", "JimJimHUDDruidLowHP", UIParent)
    lowHpHost:SetSize(306, 60)
    lowHpHost:SetPoint("CENTER", UIParent, "CENTER", 0, -22)
    lowHpHost:SetFrameStrata("HIGH"); lowHpHost:Hide()
    local lowHpInner = CreateFrame("Frame", nil, lowHpHost)
    lowHpInner:SetAllPoints()
    local lhTxt = lowHpInner:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    lhTxt:SetPoint("TOP", 0, 0); lhTxt:SetTextColor(1, 0.24, 0.18); lhTxt:SetText("LOW HEALTH")
    lowHpHost.title = lhTxt
    lowHpHost.escapes = {}
    for i, eDef in ipairs(ESCAPE_DEFS) do
        local et = CreateNatureTile(lowHpInner, 28)
        et:SetPoint("TOPLEFT", 12 + (i - 1) * 32, -24)
        et.icon:SetTexture(eDef.icon)
        lowHpHost.escapes[i] = et
    end
    local lhAnim = lowHpInner:CreateAnimationGroup()
    lhAnim:SetLooping("BOUNCE")
    local lha = lhAnim:CreateAnimation("Alpha")
    lha:SetFromAlpha(1); lha:SetToAlpha(0.45); lha:SetDuration(0.45); lha:SetSmoothing("IN_OUT")
    lhAnim:Play()
    self.lowHpHost = lowHpHost

    -- 15. Movable Cooldown Row (dr_cooldowns — centered clear of unit frames!)
    local cdFrame = CreateFrame("Frame", "JimJimHUDDruidCDs", UIParent)
    cdFrame:SetSize(336, 36)
    cdFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -208)
    cdFrame.tiles = {}
    for i = 1, 10 do
        local t = CreateNatureTile(cdFrame, 30)
        t:SetPoint("LEFT", (i - 1) * 34, 0); t:Hide()
        cdFrame.tiles[i] = t
    end
    self.cdFrame = cdFrame

    -- 16. Interactive Secure Shapeshift Bar (dr_forms — ZERO raw :SetAttribute!)
    local formsFrame = CreateFrame("Frame", "JimJimHUDDruidForms", UIParent)
    formsFrame:SetSize(196, 36)
    formsFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -172)
    self.formsFrame = formsFrame
    self.formBtns = {}
    for i = 1, 5 do
        self.formBtns[i] = SB:CreateMedallion(formsFrame, "JimJimHUDDruidForm" .. i, 34, th.accent, DR_RING)
    end

    -- 17. Interactive Secure OOC Buff Reminder Medallions (dr_buffs)
    local buffBtnsFrame = CreateFrame("Frame", "JimJimHUDDruidBuffBtns", UIParent)
    buffBtnsFrame:SetSize(78, 34)
    buffBtnsFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 106)
    self.buffBtnsFrame = buffBtnsFrame
    self.buffBtns = {
        SB:CreateMedallion(buffBtnsFrame, "JimJimHUDDruidBuff1", 32, { 0.36, 0.96, 0.56 }, DR_RING),
        SB:CreateMedallion(buffBtnsFrame, "JimJimHUDDruidBuff2", 32, { 0.36, 0.96, 0.56 }, DR_RING),
    }

    -- Edit Mode Registration
    if EM then
        local function Reg(id, fr, lbl, dx, dy, tab)
            EM:RegisterElement(id, {
                frame = fr, label = lbl,
                getDefaultPos = function() return dx, dy end,
                settingsTab = tab,
                onEditToggle = function(active)
                    state.editShown = active
                    if active then fr:Show(); fr:SetAlpha(1) end
                    self:RefreshSecureButtons(true)
                end,
            })
        end
        Reg("dr_mana",      manaPill,      "Shift-Back Mana Reserve",   0, -104, "dr_core")
        Reg("dr_combo",     cpFrame,       "Cat Combo Points",          0, -124, "dr_feral")
        Reg("dr_lacerate",  lacFrame,      "Bear Lacerate Pips",        0, -124, "dr_feral")
        Reg("dr_swing",     swFrame,       "Feral Swing / Maul Queue",  0, -144, "dr_feral")
        Reg("dr_abilities", abFrame,       "Druid Priority Row",        0,  146, "dr_cd")
        Reg("dr_hots",      hotFrame,      "Target / Self HoTs",        0,  -78, "dr_caster")
        Reg("dr_cc",        ccFrame,       "CC Bars (Roots/Hib/...)", 230,  -60, "dr_alerts")
        Reg("dr_stealth",   stealthFrame,  "Prowl Stealth Eye",         0,   22, "dr_alerts")
        Reg("dr_kick",      bashFrame,     "Bear Bash Interrupt",       0,   68, "dr_alerts")
        Reg("dr_lowhp",     lowHpHost,     "Survival Escape Advisor",   0,  -22, "dr_alerts")
        Reg("dr_cooldowns", cdFrame,       "Druid Cooldowns",           0, -208, "dr_cd")
        Reg("dr_forms",     formsFrame,    "Shapeshift Form Bar",       0, -172, "dr_util")
        Reg("dr_buffs",     buffBtnsFrame, "OOC Buff Reminders",        0,  106, "dr_util")
    end

    -- Events (ZERO CLEU!)
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
    ev:RegisterEvent("PLAYER_SWING")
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
    ev:RegisterEvent("PLAYER_TARGET_CHANGED")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
        local now = GetTime()
        if event == "PLAYER_SWING" then
            local dur = C.SafeNumber(arg1)
            if dur and dur > 0.3 then state.mhDur = dur end
            state.mhStart = now; state.mhEnd = now + state.mhDur
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            local sid = C.SafeNumber(arg3)
            local nm = sid and C.GetSpellName(sid) or nil
            if nm then
                local cb = CAST_BUFF_DURS[nm]
                if cb then
                    state.castTimers[cb.key] = { name = nm, icon = cb.icon, endT = now + cb.dur, dur = cb.dur, col = cb.col }
                    TriggerSurge(cb.col, 0.95)
                end
                if HOT_DURATIONS[nm] then
                    local unit = IsFriendlyTarget() and "target" or "player"
                    local g = C.GetUnitGUIDSafe(unit) or unit
                    state.hotCasts[g] = state.hotCasts[g] or {}
                    state.hotCasts[g][nm] = { endT = now + HOT_DURATIONS[nm], dur = HOT_DURATIONS[nm] }
                elseif nm == "Swiftmend" then
                    if HUD.RunReport then HUD.RunReport:RecordMetric("swiftmendCast", 1) end
                    TriggerSurge({ 0.32, 0.96, 0.56 }, 0.95)
                elseif nm == "Remove Curse" or nm == "Abolish Poison" or nm == "Cure Poison" then
                    if HUD.RunReport then HUD.RunReport:RecordMetric("dispelsDone", 1) end
                elseif nm == "Maul" or nm == "Primal Bite" then
                    if HUD.RunReport then HUD.RunReport:RecordMetric("tankHits", 1) end
                elseif nm == "Bash" then
                    if HUD.RunReport then HUD.RunReport:RecordMetric("interrupts", 1) end
                elseif nm == "Frenzied Regeneration" or nm == "Barkskin" then
                    if HUD.RunReport then HUD.RunReport:RecordMetric("defCDs", 1) end
                elseif nm == "Innervate" or nm == "Nature's Swiftness" then
                    if HUD.RunReport then HUD.RunReport:RecordMetric("cdBurstUsed", 1) end
                elseif nm == "Starfire" or nm == "Wrath" then
                    if HUD.RunReport then HUD.RunReport:RecordMetric("nukesCast", 1) end
                elseif nm == "Ferocious Bite" or nm == "Rip" then
                    if (not state.cpSecret) and state.cpKnown >= (GetDB().finisherCP or 5) then
                        if HUD.RunReport then HUD.RunReport:RecordMetric("finishers5CP", 1) end
                        TriggerSurge({ 1.00, 0.56, 0.18 }, 0.95)
                    end
                end
                local ccKey = CC_BY_NAME[nm]
                if ccKey then
                    local tGuid = C.GetUnitGUIDSafe("target")
                    local tName = C.GetUnitNameSafe("target") or "Target"
                    local dur = 4
                    if ccKey == "roots" then
                        dur = (sid == 339 and 12) or (sid == 1062 and 15) or (sid == 5195 and 18) or (sid == 5196 and 21) or (sid == 9852 and 24) or 27
                    elseif ccKey == "hibernate" then
                        dur = (sid == 2637 and 20) or (sid == 18657 and 30) or 40
                    elseif ccKey == "bash" then
                        dur = (sid == 5211 and 2) or (sid == 6798 and 3) or 4
                    elseif ccKey == "pounce" then dur = 2 end
                    for i = #state.ccActive, 1, -1 do
                        if state.ccActive[i].key == ccKey and state.ccActive[i].guid == tGuid then table.remove(state.ccActive, i) end
                    end
                    state.ccActive[#state.ccActive + 1] = {
                        key = ccKey, guid = tGuid, name = CC_SPELLS[ccKey].name,
                        who = tName, icon = CC_SPELLS[ccKey].icon, color = CC_SPELLS[ccKey].color,
                        endT = now + dur, dur = dur, castAt = now,
                    }
                end
            end
        elseif event == "PLAYER_REGEN_ENABLED" then
            self:RefreshSecureButtons(false)
        end
        HUD:WakeUpdate()
    end)

    self:ApplyLayout()
    self:RefreshSecureButtons(true)
end

local function ResolveArtForm()
    local ov = GetDB().artFormOverride or "auto"
    if ov ~= "auto" and FORM_ART_FILES[ov] then return ov end
    if HUD.testMode and state.testArtForm and FORM_ART_FILES[state.testArtForm] then
        return state.testArtForm
    end
    return FORM_ART_FILES[state.form] and state.form or "caster"
end

function DR:SyncArtTextures(force)
    if not self.artLeft then return end
    local fk = ResolveArtForm()
    if force or fk ~= state.activeArtForm then
        local prev = state.activeArtForm
        state.activeArtForm = fk
        local af = FORM_ART_FILES[fk] or FORM_ART_FILES.caster
        self.artLeft:SetTexture(HUD.MEDIA_PATH .. af.l)
        self.artRight:SetTexture(HUD.MEDIA_PATH .. af.r)
        self.surgeLeft:SetTexture(HUD.MEDIA_PATH .. af.sl)
        self.surgeRight:SetTexture(HUD.MEDIA_PATH .. af.sr)
        if prev ~= nil and prev ~= fk then
            local ft = FORM_THEMES[fk] or Theme()
            TriggerSurge(ft.art, 0.78)
        end
    end
end

function DR:ApplyLayout()
    if not self.root then return end
    local db = GetDB()
    local th = Theme()
    local R = JimJimHUDDB.arcRadius or 155
    local sc = R / 155.0
    local off = 105 * sc
    local showArt = (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false)
    self.artLeft:SetShown(showArt); self.artRight:SetShown(showArt)
    self.surgeLeft:SetShown(showArt); self.surgeRight:SetShown(showArt)
    if showArt then
        self:SyncArtTextures(true)
        self.artLeft:SetSize(256 * sc, 512 * sc); self.artLeft:ClearAllPoints(); self.artLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
        self.artRight:SetSize(256 * sc, 512 * sc); self.artRight:ClearAllPoints(); self.artRight:SetPoint("LEFT", self.root, "CENTER", off, 0)
        self.surgeLeft:SetSize(256 * sc, 512 * sc); self.surgeLeft:ClearAllPoints(); self.surgeLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
        self.surgeRight:SetSize(256 * sc, 512 * sc); self.surgeRight:ClearAllPoints(); self.surgeRight:SetPoint("LEFT", self.root, "CENTER", off, 0)
        self.artLeft:SetVertexColor(1, 1, 1)
        self.artRight:SetVertexColor(1, 1, 1)
    end
    self.overcapHost:SetSize(256 * sc, 512 * sc)
    self.overcapHost:ClearAllPoints(); self.overcapHost:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
    self.resArc:SetGeometry(R, 15); self.resArc:SetShown(db.showResArc ~= false)
    self.resArc:SetTrimColor(th.art[1], th.art[2], th.art[3], 0.78)
    self.buffArc:SetGeometry(R, 15); self.buffArc:SetShown(db.showBuffArc ~= false)
    self.buffArc:SetTrimColor(th.art[1], th.art[2], th.art[3], 0.78)
    self.racialArc:SetGeometry(math.max(96, R - 19), 5)
    self.abFrame:SetShown(db.showAbilities ~= false)
    self.cdFrame:SetShown(db.showCooldowns ~= false)
    self.hotFrame:SetShown(db.showHoTs ~= false)
    self.ccFrame:SetShown(db.showCC ~= false)
    if not InCombatLockdown() then
        self.formsFrame:SetShown(db.showForms ~= false)
        self.buffBtnsFrame:SetShown(db.showBuffBtns ~= false)
    end
    self:RefreshSecureButtons(true)
end

function DR:IsIdle()
    if state.editShown or state.stealthPreview or state.bashPreview or state.lowHpPreview or state.eclipsePreview then
        return false
    end
    local now = GetTime()
    if state.mhEnd > now or (now - (state.surgeStart or 0)) < (state.surgeDur or 0) then return false end
    if state.eclipseUp or state.clearcastUp or state.ngUp or state.nsUp or state.maulQueued then return false end
    if next(state.castTimers) ~= nil or #state.ccActive > 0 or state.stealthLevel ~= "HIDDEN" then return false end
    return true
end

function DR:OnUpdate(elapsed)
    if not self.root then return end
    local db = GetDB()
    local th = Theme()
    local now = GetTime()
    SyncAll()

    local tfRem, tfDur = GetActiveTimer("Tiger's Fury", "tf")
    local frRem, frDur = GetActiveTimer("Frenzied Regeneration", "frenzy")
    local bkRem, bkDur = GetActiveTimer("Barkskin", "bark")
    local inRem, inDur = GetActiveTimer("Innervate", "innerv")
    local daRem, daDur = GetActiveTimer("Dash", "dash")
    local enRem, enDur = GetActiveTimer("Enrage", "enrage")
    local healUnit = IsFriendlyTarget() and "target" or "player"
    local rjRem, rjDur = GetHoTRemaining("Rejuvenation", healUnit)
    local rgRem, rgDur = GetHoTRemaining("Regrowth", healUnit)
    local wgRem, wgDur = GetHoTRemaining("Wild Growth", healUnit)

    -- Run Report uptimes
    if HUD.inCombat and HUD.RunReport then
        if state.lacerateStacks > 0 or state.targetDebuffs["Demoralizing Roar"] then HUD.RunReport:AddUptime("tankDebuffUp", elapsed) end
        if state.targetDebuffs["Rip"] or state.targetDebuffs["Rake"] or state.targetDebuffs["Moonfire"] or state.targetDebuffs["Insect Swarm"] then HUD.RunReport:AddUptime("dotUp", elapsed) end
        if rjRem > 0 or rgRem > 0 or wgRem > 0 then HUD.RunReport:AddUptime("hotUp", elapsed) end
    end

    -- 1. Left Form-Reactive Resource Arc + Cat Energy Overcap Pulse
    local rageVal = 0
    if db.showResArc ~= false and UnitPower and UnitPowerMax then
        local rawCur, rawMax = UnitPower("player", state.powerType), UnitPowerMax("player", state.powerType)
        if C.IsSecret(rawCur) or C.IsSecret(rawMax) then
            state.powerSecret = true
            self.resArc:SetNativeSecretValue(rawCur, rawMax, th.fill[1], th.fill[2], th.fill[3])
            pcall(self.resArc.valueText.SetFormattedText, self.resArc.valueText, "%d", rawCur)
            self.resArc.labelText:SetText(th.pLabel)
            if state.form == "cat" and db.showOvercap and HUD.inCombat and UnitPowerPercent then
                local at = db.overcapAt or 90
                if state.capCurveAt ~= at then state.capCurveAt = at; state.capCurve = BuildStepCurve(0, 0, at / 100, 1, 1, 1) end
                if state.capCurve then
                    local ok, v = pcall(UnitPowerPercent, "player", 3, false, state.capCurve)
                    if ok and v ~= nil then self.overcapHost:Show(); pcall(self.overcapHost.SetAlpha, self.overcapHost, v) else self.overcapHost:SetAlpha(0) end
                end
            else
                self.overcapHost:SetAlpha(0)
            end
        else
            state.powerSecret = false
            local cur, mx = C.SafeNumber(rawCur) or 0, math.max(1, C.SafeNumber(rawMax) or 100)
            state.powerPct = (cur / mx) * 100
            if state.form == "bear" then rageVal = cur end
            local overcap = (state.form == "cat") and db.showOvercap and HUD.inCombat and (state.powerPct >= (db.overcapAt or 90))
            if overcap then
                self.resArc:SetColor(1.00, 0.86, 0.16, 1.00, 0.42, 0.18)
                self.overcapHost:Show(); self.overcapHost:SetAlpha(0.9)
            else
                self.resArc:SetColor(th.fill[1], th.fill[2], th.fill[3], th.fillEnd[1], th.fillEnd[2], th.fillEnd[3])
                self.overcapHost:SetAlpha(0)
            end
            self.resArc:SetValue(cur / mx)
            self.resArc.valueText:SetText(tostring(math.floor(cur + 0.5)))
            self.resArc.labelText:SetText(overcap and "SPEND!" or th.pLabel)
        end
    else
        self.overcapHost:SetAlpha(0)
    end

    -- 2. Shift-Back Mana Reserve Pill (Cat / Bear only)
    if (db.showManaReserve ~= false and (state.form == "cat" or state.form == "bear")) or state.editShown then
        self.manaPill:Show()
        local mp = math.floor(state.manaPct + 0.5)
        self.manaPill.text:SetText(state.manaSecret and "MANA ?" or string.format("%d%% MANA", mp))
        self.manaPill.text:SetTextColor(mp < 20 and 1.0 or 0.72, mp < 20 and 0.36 or 0.88, mp < 20 and 0.28 or 1.0)
    else
        self.manaPill:Hide()
    end

    -- 3. Right Buff / Proc / HoT Arc
    if db.showBuffArc ~= false then
        local ec = state.activeBuffs["Eclipse"]
        local cc = state.activeBuffs["Clearcasting"]
        local ng = state.activeBuffs["Nature's Grace"]
        if state.eclipsePreview or (ec and ec.expires > now and ec.dur > 0) then
            local rem = ec and (ec.expires - now) or 10; local dur = (ec and ec.dur > 0) and ec.dur or 15
            self.buffArc:SetColor(0.54, 0.78, 1.00); self.buffArc:SetValue(rem / dur); self.buffArc.valueText:SetText(FormatShort(rem)); self.buffArc.labelText:SetText("ECLIPSE")
        elseif cc and cc.expires > now and cc.dur > 0 then
            self.buffArc:SetColor(0.42, 0.96, 0.56); self.buffArc:SetValue((cc.expires - now) / cc.dur); self.buffArc.valueText:SetText(FormatShort(cc.expires - now)); self.buffArc.labelText:SetText("CLEARCAST")
        elseif ng and ng.expires > now and ng.dur > 0 then
            self.buffArc:SetColor(0.96, 0.86, 0.34); self.buffArc:SetValue((ng.expires - now) / ng.dur); self.buffArc.valueText:SetText(FormatShort(ng.expires - now)); self.buffArc.labelText:SetText("N. GRACE")
        elseif frRem > 0 then
            self.buffArc:SetColor(0.94, 0.28, 0.22); self.buffArc:SetValue(frRem / frDur); self.buffArc.valueText:SetText(FormatShort(frRem)); self.buffArc.labelText:SetText("FRENZIED")
        elseif bkRem > 0 then
            self.buffArc:SetColor(0.80, 0.58, 0.28); self.buffArc:SetValue(bkRem / bkDur); self.buffArc.valueText:SetText(FormatShort(bkRem)); self.buffArc.labelText:SetText("BARKSKIN")
        elseif inRem > 0 then
            self.buffArc:SetColor(0.38, 0.82, 1.00); self.buffArc:SetValue(inRem / inDur); self.buffArc.valueText:SetText(FormatShort(inRem)); self.buffArc.labelText:SetText("INNERVATE")
        elseif tfRem > 0 then
            self.buffArc:SetColor(1.00, 0.72, 0.20); self.buffArc:SetValue(tfRem / tfDur); self.buffArc.valueText:SetText(FormatShort(tfRem)); self.buffArc.labelText:SetText("TIGER FURY")
        elseif daRem > 0 then
            self.buffArc:SetColor(1.00, 0.86, 0.32); self.buffArc:SetValue(daRem / daDur); self.buffArc.valueText:SetText(FormatShort(daRem)); self.buffArc.labelText:SetText("DASH")
        elseif enRem > 0 then
            self.buffArc:SetColor(0.96, 0.32, 0.18); self.buffArc:SetValue(enRem / enDur); self.buffArc.valueText:SetText(FormatShort(enRem)); self.buffArc.labelText:SetText("ENRAGE")
        elseif state.form == "bear" and state.lacerateStacks > 0 and state.lacerateRem > 0 then
            self.buffArc:SetColor(0.94, 0.22, 0.14); self.buffArc:SetValue(math.min(1, state.lacerateRem / 15)); self.buffArc.valueText:SetText(FormatShort(state.lacerateRem)); self.buffArc.labelText:SetText("LACERATE x" .. state.lacerateStacks)
        elseif state.form == "cat" and state.targetDebuffs["Rip"] and state.targetDebuffs["Rip"].expires > now then
            local rd = state.targetDebuffs["Rip"]; local rem = rd.expires - now
            self.buffArc:SetColor(0.96, 0.42, 0.20); self.buffArc:SetValue(math.min(1, rem / math.max(1, rd.dur))); self.buffArc.valueText:SetText(FormatShort(rem)); self.buffArc.labelText:SetText("RIP")
        elseif wgRem > 0 then
            self.buffArc:SetColor(0.28, 0.86, 0.72); self.buffArc:SetValue(wgRem / wgDur); self.buffArc.valueText:SetText(FormatShort(wgRem)); self.buffArc.labelText:SetText("WILD GROWTH")
        elseif rjRem > 0 then
            self.buffArc:SetColor(0.86, 0.38, 0.96); self.buffArc:SetValue(rjRem / rjDur); self.buffArc.valueText:SetText(FormatShort(rjRem)); self.buffArc.labelText:SetText("REJUV")
        elseif rgRem > 0 then
            self.buffArc:SetColor(0.32, 0.92, 0.46); self.buffArc:SetValue(rgRem / rgDur); self.buffArc.valueText:SetText(FormatShort(rgRem)); self.buffArc.labelText:SetText("REGROWTH")
        else
            self.buffArc:SetValue(0); self.buffArc.valueText:SetText(""); self.buffArc.labelText:SetText("")
        end
    end

    -- 4. Cat Combo Points Bar (only Cat Form or Edit/Test)
    local showCP = (db.showCombo ~= false and (state.form == "cat" or HUD.testMode)) or state.editShown
    self.cpFrame:SetShown(showCP)
    if showCP then
        local rawCP = (UnitPower and UnitPower("player", CP_TYPE)) or (GetComboPoints and GetComboPoints("player", "target")) or 0
        if C.IsSecret(rawCP) then
            state.cpSecret = true
            for i = 1, 5 do local s = self.cpFrame.segs[i]; s:SetStatusBarColor(1.0, 0.82, 0.16, 0.96); pcall(s.SetValue, s, rawCP) end
        else
            state.cpSecret = false
            local cp = HUD.testMode and (math.floor(now * 1.2) % 6) or (C.SafeNumber(rawCP) or 0)
            state.cpKnown = cp
            local full = (cp >= (db.finisherCP or 5))
            for i = 1, 5 do
                local s = self.cpFrame.segs[i]
                s:SetStatusBarColor(full and 0.96 or 1.0, full and 0.24 or 0.82, full and 0.20 or 0.16, 0.96)
                s:SetValue(cp)
            end
        end
    end

    -- 5. Bear Lacerate 5-Pip Bar (only Bear Form or Edit)
    local showLac = (db.showLacerate ~= false and state.form == "bear" and (state.lacerateStacks > 0 or IsHostileTarget())) or state.editShown
    self.lacFrame:SetShown(showLac)
    if showLac then
        local st = state.editShown and 3 or state.lacerateStacks
        for i = 1, 5 do self.lacFrame.pips[i]:SetShown(i <= st) end
        self.lacFrame.timeText:SetText(state.lacerateRem > 0 and FormatShort(state.lacerateRem) or "")
    end

    -- 6. Feral Swing Timer + Maul Queue
    local showSw = (db.showSwing ~= false and (state.form == "bear" or state.form == "cat") and (state.mhEnd > now or state.maulQueued)) or state.editShown
    self.swFrame:SetShown(showSw)
    if showSw then
        local pct = (state.mhEnd > now) and math.min(1, math.max(0, (now - state.mhStart) / math.max(0.1, state.mhDur))) or 0
        self.swFrame.bar:SetStatusBarColor(state.maulQueued and 1.0 or th.art[1], state.maulQueued and 0.34 or th.art[2], state.maulQueued and 0.18 or th.art[3], 0.95)
        self.swFrame.bar:SetValue(pct)
        self.swFrame.label:SetText(state.maulQueued and "MAUL QUEUED!" or (state.mhEnd > now and FormatShort(state.mhEnd - now) or ""))
    end

    -- 7. Form- & Spec-Adaptive Priority Ability Row
    if db.showAbilities ~= false then
        local modeKey = (state.form == "cat" and (IsProwlingNow() and "cat_stealth" or "cat"))
            or (state.form == "bear" and "bear")
            or (state.spec == "Balance" and "balance")
            or (state.spec == "Restoration" and "resto")
            or (state.form == "moonkin" and "balance")
            or "resto"
        local order = FORM_PRIORITY[modeKey] or FORM_PRIORITY.resto
        local hasHoTOnHeal = (rjRem > 0 or rgRem > 0)
        local hasCurse = (modeKey == "resto") and HasHealUnitDebuffType("Curse")
        local hasPoison = (modeKey == "resto") and HasHealUnitDebuffType("Poison")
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
                local onCD, rem = C.ApplySpellCooldown(nil, nil, dispName)
                local dRem = (def.debuff and state.targetDebuffs[dispName] and state.targetDebuffs[dispName].expires > now) and (state.targetDebuffs[dispName].expires - now) or 0
                local glowOn, gCol = false, th.accent
                if key == "growl" and TargetOnOtherAlly() then glowOn = true; gCol = { 1.0, 0.22, 0.18 }
                elseif key == "maul" and (state.maulQueued or (not state.powerSecret and rageVal >= (db.rageReserve or 15) + 15)) then glowOn = true; gCol = { 1.0, 0.42, 0.20 }
                elseif key == "fb" and (not state.cpSecret) and state.cpKnown >= (db.finisherCP or 5) then glowOn = true; gCol = { 1.0, 0.34, 0.20 }
                elseif key == "shifpow" and (not state.powerSecret) and state.powerPct < 35 and (onCD ~= true) then glowOn = true; gCol = { 0.36, 0.88, 1.0 }
                elseif key == "starfire" and (state.eclipseUp or state.ngUp or state.clearcastUp) then glowOn = true; gCol = { 0.56, 0.82, 1.0 }
                elseif key == "moonkin" and state.spec == "Balance" and state.form ~= "moonkin" then glowOn = true; gCol = { 0.56, 0.82, 1.0 }
                elseif key == "innerv" and (not state.manaSecret) and state.manaPct < 25 and (onCD ~= true) then glowOn = true; gCol = { 0.38, 0.82, 1.0 }
                elseif key == "swiftmend" and hasHoTOnHeal and (onCD ~= true) then glowOn = true; gCol = { 0.32, 0.96, 0.56 }
                elseif key == "decurse" and hasCurse then glowOn = true; gCol = { 0.78, 0.44, 1.0 }
                elseif key == "poison" and hasPoison then glowOn = true; gCol = { 0.34, 0.96, 0.44 }
                end
                local inRange = (db.rangeTint and IsHostileTarget() and C.IsSpellInRange) and C.IsSpellInRange(dispName, "target") or nil
                if inRange == false then
                    tile.icon:SetVertexColor(1.0, 0.28, 0.26); tile.ring:SetVertexColor(1.0, 0.28, 0.26)
                else
                    tile.icon:SetVertexColor(1, 1, 1); tile.ring:SetVertexColor(glowOn and gCol[1] or th.accent[1], glowOn and gCol[2] or th.accent[2], glowOn and gCol[3] or th.accent[3])
                end
                tile.glow:SetVertexColor(gCol[1], gCol[2], gCol[3])
                tile.glow:SetAlpha(glowOn and (0.55 + 0.35 * math.sin(now * 9)) or 0)
                tile.icon:SetDesaturated((onCD == true) and dRem <= 0 and not glowOn)
                tile.num:SetText((dRem > 0.1) and FormatShort(dRem) or ((rem and rem > 0.1) and FormatShort(rem) or ""))
                tile.keyText:SetText((db.showKeybinds ~= false) and C.FindSpellKeybind(dispName) or "")
                tile:Show()
            end
        end
        for j = idx + 1, 9 do self.abFrame.tiles[j]:Hide() end
    end

    -- 8. Target / Self HoT Bars
    if db.showHoTs ~= false then
        local list = {}
        local uName = IsFriendlyTarget() and (C.GetUnitNameSafe("target") or "Target") or "Self"
        if wgRem > 0 then list[#list + 1] = { name = "Wild Growth • " .. uName, icon = HOT_ICONS["Wild Growth"], rem = wgRem, dur = wgDur, col = HOT_COLORS["Wild Growth"] } end
        if rjRem > 0 then list[#list + 1] = { name = "Rejuvenation • " .. uName, icon = HOT_ICONS["Rejuvenation"], rem = rjRem, dur = rjDur, col = HOT_COLORS["Rejuvenation"] } end
        if rgRem > 0 then list[#list + 1] = { name = "Regrowth • " .. uName, icon = HOT_ICONS["Regrowth"], rem = rgRem, dur = rgDur, col = HOT_COLORS["Regrowth"] } end
        for i = 1, 3 do
            local b = self.hotFrame.bars[i]; local d = list[i]
            if d then
                b:SetStatusBarColor(d.col[1], d.col[2], d.col[3], 0.92)
                b:SetValue(math.min(1, d.rem / math.max(0.1, d.dur)))
                b.icon:SetTexture(d.icon); b.label:SetText(d.name); b.time:SetText(FormatShort(d.rem)); b:Show()
            else b:Hide() end
        end
    end

    -- 9. CC Control Bars
    if db.showCC ~= false then
        for i = 1, 4 do
            local b = self.ccFrame.bars[i]; local cc = state.ccActive[i]
            if cc and cc.endT > now then
                local rem = cc.endT - now
                b:SetStatusBarColor(cc.color[1], cc.color[2], cc.color[3], 0.92)
                b:SetValue(math.min(1, rem / math.max(0.1, cc.dur)))
                b.icon:SetTexture(cc.icon); b.label:SetText(cc.who or cc.name); b.time:SetText(FormatShort(rem)); b:Show()
            else b:Hide() end
        end
    end

    -- 10. Prowl Stealth Detection Eye
    if state.stealthLevel ~= "HIDDEN" or state.editShown then
        self.stealthFrame:Show()
        local sc = (state.stealthLevel == "DANGER" and { 1.0, 0.24, 0.20 })
            or (state.stealthLevel == "YELLOW" and { 1.0, 0.82, 0.18 })
            or { 0.30, 0.96, 0.38 }
        self.stealthFrame.tile.ring:SetVertexColor(sc[1], sc[2], sc[3])
        self.stealthFrame.tile.glow:SetVertexColor(sc[1], sc[2], sc[3])
        self.stealthFrame.tile.glow:SetAlpha(state.stealthLevel == "DANGER" and (0.55 + 0.4 * math.sin(now * 10)) or 0.28)
        self.stealthFrame.text:SetText(state.stealthLabel ~= "" and state.stealthLabel or "PROWL EYE")
        self.stealthFrame.text:SetTextColor(sc[1], sc[2], sc[3])
    else
        self.stealthFrame:Hide()
    end

    -- 11. Bear Interrupt Alert (BASH! / CHARGE!)
    local showBash, bashTxt, bashSpell, bashTex = false, "BASH!", "", 132114
    if state.bashPreview then
        showBash, bashSpell = true, "Frostbolt"
    elseif db.showBashAlert and state.form == "bear" and IsHostileTarget() then
        local bashCD = select(1, C.ApplySpellCooldown(nil, nil, "Bash"))
        local chgCD = select(1, C.ApplySpellCooldown(nil, nil, "Feral Charge"))
        local ready = (C.IsSpellKnownByName("Bash") and bashCD ~= true)
        if not ready and C.IsSpellKnownByName("Feral Charge") and chgCD ~= true then
            ready = true; bashTxt = "CHARGE!"; bashTex = 132183
        end
        if ready then
            local ok, cname, _, _, _, _, _, _, notInt = pcall(UnitCastingInfo, "target")
            local casting = ok and (cname ~= nil)
            if not casting then
                local ok2, chname, _, _, _, _, _, chNotInt = pcall(UnitChannelInfo, "target")
                if ok2 and chname ~= nil then cname, notInt, casting = chname, chNotInt, true end
            end
            if casting and C.SafeBool(notInt) ~= true then
                showBash = true; bashSpell = C.SafeString(cname) or "Casting..."
                if C.SafeBool(notInt) == false and state.lastBashAlertID ~= bashSpell and (now - state.lastBashSoundAt) > 1.0 then
                    state.lastBashAlertID = bashSpell; state.lastBashSoundAt = now
                    if db.procSound then C.PlayAlertSound((SOUNDKIT and SOUNDKIT.ALARM_CLOCK_WARNING_3) or 12867) end
                end
            else
                state.lastBashAlertID = nil
            end
        end
    end
    if showBash or state.editShown then
        self.bashFrame:Show()
        self.bashFrame.tile.icon:SetTexture(bashTex)
        self.bashFrame.lbl:SetText(bashTxt)
        self.bashFrame.spellText:SetText(bashSpell)
        self.bashFrame:SetAlpha(0.76 + 0.24 * math.sin(now * 10))
    else
        self.bashFrame:Hide()
    end

    -- 12. Mirrored Proc Alerts (Eclipse / Clearcasting / Nature's Grace / Nature's Swiftness)
    local procTex = (db.showProcs and (state.eclipseUp and 135753 or (state.clearcastUp and 136170) or (state.ngUp and 136062) or (state.nsUp and 136076))) or nil
    if procTex then
        local pulse = 0.72 + 0.28 * math.sin(now * 9)
        self.procL.icon:SetTexture(procTex); self.procL.ring:SetVertexColor(th.art[1], th.art[2], th.art[3]); self.procL:SetAlpha(pulse); self.procL:Show()
        self.procR.icon:SetTexture(procTex); self.procR.ring:SetVertexColor(th.art[1], th.art[2], th.art[3]); self.procR:SetAlpha(pulse); self.procR:Show()
    else
        self.procL:Hide(); self.procR:Hide()
    end

    -- 13. Secret-Safe Low Health & Form-Aware Survival Escape Advisor
    local showLH, lhSecretAlpha = false, nil
    if state.lowHpPreview then
        showLH = true
    elseif db.showLowHealth and HUD.inCombat and UnitHealth and UnitHealthMax then
        local h, m = C.SafeNumber(UnitHealth("player")), C.SafeNumber(UnitHealthMax("player"))
        local thresh = db.lowHealthAt or 35
        if h and m and m > 0 then
            showLH = ((h / m) * 100) < thresh
        elseif UnitHealthPercent then
            if state.lowHpCurveAt ~= thresh then state.lowHpCurveAt = thresh; state.lowHpCurve = BuildStepCurve(0, 1, thresh / 100, 0, 1, 0) end
            if state.lowHpCurve then
                local ok, v = pcall(UnitHealthPercent, "player", true, state.lowHpCurve)
                if ok and v ~= nil then showLH = true; lhSecretAlpha = v end
            end
        end
    end
    if showLH or state.editShown then
        self.lowHpHost:Show()
        if lhSecretAlpha ~= nil then pcall(self.lowHpHost.SetAlpha, self.lowHpHost, lhSecretAlpha) else self.lowHpHost:SetAlpha(1) end
        local bestEsc = nil
        local isBeast = TargetCanHibernate()
        for i, eDef in ipairs(ESCAPE_DEFS) do
            local et = self.lowHpHost.escapes[i]
            local known = C.IsSpellKnownByName(eDef.name) ~= nil
            local formOK = (eDef.form == "any") or (eDef.form == state.form)
            local beastOK = (not eDef.beastOnly) or isBeast
            if known or state.lowHpPreview or state.editShown then
                local onCD, rem = C.ApplySpellCooldown(nil, nil, eDef.name)
                local ready = (onCD ~= true) and formOK and beastOK
                if ready and not bestEsc then bestEsc = eDef.short end
                et.icon:SetDesaturated(not ready)
                et.ring:SetVertexColor(ready and 0.36 or 0.35, ready and 0.96 or 0.35, ready and 0.56 or 0.35)
                et.num:SetText((rem and rem > 0.1) and FormatShort(rem) or "")
                et:Show()
            else
                et:Hide()
            end
        end
        self.lowHpHost.title:SetText(bestEsc and ("LOW HP • " .. bestEsc) or "LOW HEALTH")
    else
        self.lowHpHost:Hide()
    end

    -- 14. Movable Cooldown Row (skip unequipped trinkets + dynamically center!)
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
                    tile.ring:SetVertexColor(onCD and 0.45 or th.accent[1], onCD and 0.45 or th.accent[2], onCD and 0.55 or th.accent[3])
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

    -- 15. Highlight active Shapeshift Form medallion + pulse OOC buffs
    for i = 1, 5 do
        local b = self.formBtns[i]
        if b:IsShown() then
            local active = (b.formKey == state.form)
            b:SetPulse(active, th.art[1], th.art[2], th.art[3])
            b:SetRingColor(active and th.art[1] or 0.45, active and th.art[2] or 0.55, active and th.art[3] or 0.50)
            b:UpdateAnimation(elapsed)
        end
    end
    for i = 1, 2 do
        local b = self.buffBtns[i]
        if b:IsShown() then b:UpdateAnimation(elapsed) end
    end
    local bSig = tostring(HUD.inCombat) .. ":" .. tostring(state.activeBuffs["Mark of the Wild"] ~= nil) .. ":" .. tostring(state.activeBuffs["Thorns"] ~= nil)
    if bSig ~= state.lastBuffSig and not InCombatLockdown() then
        state.lastBuffSig = bSig
        self:RefreshSecureButtons(false)
    end

    -- 16. Living Form-Adaptive Art + Surges + Bear High-Rage Simmer
    if (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false) then
        self:SyncArtTextures(false)
        local R = JimJimHUDDB.arcRadius or 155
        local sc = R / 155.0
        local off = 105 * sc
        local dAlpha = (JimJimHUDDB and JimJimHUDDB.designAlpha) or 0.90
        state.pulsePhase = state.pulsePhase + elapsed * 2.4
        local breathe = 0.5 + 0.5 * math.sin(state.pulsePhase * 0.7)
        local baseA = (HUD.inCombat or HUD.testMode or state.editShown) and 0.90 or 0.40
        self.artLeft:SetVertexColor(1, 1, 1)
        self.artRight:SetVertexColor(1, 1, 1)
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
        elseif state.form == "bear" and (not state.powerSecret) and rageVal >= 75 then
            self.surgeLeft:SetSize(256 * sc, 512 * sc); self.surgeLeft:ClearAllPoints(); self.surgeLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
            self.surgeRight:SetSize(256 * sc, 512 * sc); self.surgeRight:ClearAllPoints(); self.surgeRight:SetPoint("LEFT", self.root, "CENTER", off, 0)
            local f = 0.32 + 0.28 * math.abs(math.sin(now * 6))
            self.surgeLeft:SetVertexColor(0.98, 0.22, 0.14); self.surgeLeft:SetAlpha(f * dAlpha)
            self.surgeRight:SetVertexColor(0.98, 0.22, 0.14); self.surgeRight:SetAlpha(f * dAlpha)
        elseif state.eclipseUp then
            self.surgeLeft:SetSize(256 * sc, 512 * sc); self.surgeLeft:ClearAllPoints(); self.surgeLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
            self.surgeRight:SetSize(256 * sc, 512 * sc); self.surgeRight:ClearAllPoints(); self.surgeRight:SetPoint("LEFT", self.root, "CENTER", off, 0)
            local f = 0.30 + 0.24 * math.abs(math.sin(now * 4.5))
            self.surgeLeft:SetVertexColor(0.54, 0.78, 1.00); self.surgeLeft:SetAlpha(f * dAlpha)
            self.surgeRight:SetVertexColor(0.54, 0.78, 1.00); self.surgeRight:SetAlpha(f * dAlpha)
        elseif state.form == "cat" and (not state.cpSecret) and state.cpKnown >= (db.finisherCP or 5) then
            self.surgeLeft:SetSize(256 * sc, 512 * sc); self.surgeLeft:ClearAllPoints(); self.surgeLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
            self.surgeRight:SetSize(256 * sc, 512 * sc); self.surgeRight:ClearAllPoints(); self.surgeRight:SetPoint("LEFT", self.root, "CENTER", off, 0)
            local f = 0.28 + 0.24 * math.abs(math.sin(now * 6))
            self.surgeLeft:SetVertexColor(1.00, 0.34, 0.20); self.surgeLeft:SetAlpha(f * dAlpha)
            self.surgeRight:SetVertexColor(1.00, 0.34, 0.20); self.surgeRight:SetAlpha(f * dAlpha)
        else
            self.surgeLeft:SetAlpha(0); self.surgeRight:SetAlpha(0)
        end
    end
end

function DR:UpdateTestMode(t, elapsed)
    if (t % 2.8) < elapsed then
        state.testArtForm = TEST_FORM_CYCLE[(math.floor(t / 2.8) % #TEST_FORM_CYCLE) + 1]
        TriggerSurge((FORM_THEMES[state.testArtForm] or Theme()).art, 1.0)
    end
    self:OnUpdate(elapsed)
end

-- =========================================================================
-- Module Contract Hooks
-- =========================================================================
function DR:IsTankRole()
    local mode = GetDB().tankMode or "auto"
    if mode == "off" then return false end
    if mode == "always" then return true end
    return state.form == "bear"
end

function DR:GetLevelingFallbackSpec() return "Feral" end

function DR:GetRequiredTrackedBuffs()
    local list = {}
    local candidates = { "Tiger's Fury", "Frenzied Regeneration", "Barkskin", "Innervate", "Rejuvenation", "Regrowth", "Wild Growth" }
    for _, nm in ipairs(candidates) do
        if C.IsSpellKnownByName(nm) then list[#list + 1] = nm end
    end
    if C.HasTalentByName("Eclipse") or C.IsSpellIDKnown(ECLIPSE_ID) then list[#list + 1] = "Eclipse" end
    if C.HasTalentByName("Omen of Clarity") or C.IsSpellIDKnown(OMEN_ID) then list[#list + 1] = "Clearcasting" end
    if C.HasTalentByName("Nature's Grace") then list[#list + 1] = "Nature's Grace" end
    return list
end

function DR:BuildReadyCheckRows()
    local mark = state.activeBuffs["Mark of the Wild"] or state.activeBuffs["Gift of the Wild"]
    local markRem = (mark and mark.expires and mark.expires > GetTime()) and (mark.expires - GetTime()) or 0
    local seeds = C.FindBagItemCount(REBIRTH_SEEDS) or 0
    local gift = C.FindBagItemCount(GIFT_REAGENTS) or 0
    return {
        { label = "Mark / Gift of the Wild", state = mark and (markRem > 0 and markRem < 300 and "expiring" or "ready") or "missing", detail = mark and FormatShort(markRem) or "Buff missing", icon = 136078, required = true },
        { label = "Thorns",                  state = state.activeBuffs["Thorns"] and "ready" or "optional", detail = state.activeBuffs["Thorns"] and "Active" or "Optional", icon = 136104, required = false },
        { label = "Rebirth Seeds",           state = seeds > 0 and "ready" or "missing", detail = seeds .. " in bags", icon = 136080, required = true },
        { label = "Gift Reagents",           state = gift > 0 and "ready" or "optional", detail = gift .. " in bags", icon = 134186, required = false },
    }
end

function DR:BuildRunReportRows(summary, role)
    local m = summary.metrics
    local ct = math.max(1, m.combatTime or 1)
    if role == "TANK" then
        local aPct = (m.aggroTotal and m.aggroTotal > 0) and math.floor((m.aggroHeld or 0) / m.aggroTotal * 100 + 0.5) or 100
        local dPct = math.min(100, math.floor((m.tankDebuffUp or 0) / ct * 100 + 0.5))
        return {
            { label = "Holding aggro",         pct = aPct, valueText = aPct .. "%", note = string.format("%d loose", m.aggroLost or 0) },
            { label = "Lacerate / Demo up",    pct = dPct, valueText = dPct .. "%", note = "tank debuffs" },
            { label = "Defensive CDs",         pct = math.min(100, (m.defCDs or 0) * 25), valueText = tostring(m.defCDs or 0), note = "Frenzied / Barkskin" },
            { label = "Bash interrupts",       pct = (m.interrupts or 0) > 0 and 95 or 65, valueText = tostring(m.interrupts or 0), note = "" },
            { label = "Maul / Primal Bite",    pct = math.min(100, (m.tankHits or 0) * 4), valueText = tostring(m.tankHits or 0), note = "" },
        }
    elseif state.spec == "Restoration" then
        local hPct = math.min(100, math.floor((m.hotUp or 0) / ct * 100 + 0.5))
        return {
            { label = "HoT uptime",            pct = hPct, valueText = hPct .. "%", note = "Rejuv/Regrowth/WG" },
            { label = "Swiftmend casts",       pct = math.min(100, (m.swiftmendCast or 0) * 20), valueText = tostring(m.swiftmendCast or 0), note = "" },
            { label = "Dispels",               pct = math.min(100, (m.dispelsDone or 0) * 25), valueText = tostring(m.dispelsDone or 0), note = "Curse / Poison" },
            { label = "Innervate / NS",        pct = math.min(100, (m.cdBurstUsed or 0) * 35), valueText = tostring(m.cdBurstUsed or 0), note = "" },
        }
    else
        local dPct = math.min(100, math.floor((m.dotUp or 0) / ct * 100 + 0.5))
        return {
            { label = "DoT / Bleed uptime",    pct = dPct, valueText = dPct .. "%", note = "Rip/Rake/MF/IS" },
            { label = "Procs triggered",       pct = math.min(100, (m.procsTriggered or 0) * 12), valueText = tostring(m.procsTriggered or 0), note = "Eclipse/Clearcast/NG" },
            { label = "Finishers / Nukes",     pct = math.min(100, ((m.finishers5CP or 0) + (m.nukesCast or 0)) * 5), valueText = string.format("%d / %d", m.finishers5CP or 0, m.nukesCast or 0), note = "" },
            { label = "Form shifts / Innerv",  pct = math.min(100, ((m.shifts or 0) + (m.cdBurstUsed or 0)) * 10), valueText = string.format("%d / %d", m.shifts or 0, m.cdBurstUsed or 0), note = "" },
        }
    end
end

function DR:OnSpecChanged() state.spec = SD.GetEffectiveSpec(); RefreshKnownSpells(); self:ApplyLayout() end
function DR:OnSpellsOrTalentsChanged() state.spec = SD.GetEffectiveSpec(); RefreshKnownSpells(); self:ApplyLayout() end
function DR:OnTestModeChanged(on)
    if not on then
        state.stealthPreview = false; state.bashPreview = false; state.lowHpPreview = false; state.eclipsePreview = false
        state.testArtForm = nil
        self:SyncArtTextures(true)
    end
    self:RefreshSecureButtons(true)
end

function DR:HandleSlashCommand(cmd, arg)
    arg = (arg or ""):lower()
    if cmd == "form" then
        HUD:Print(string.format("Druid Form: %s (PowerType=%d, Spec=%s, TankRole=%s)", state.form, state.powerType, tostring(state.spec), tostring(self:IsTankRole()))); return true
    elseif cmd == "finisher" and (arg == "3" or arg == "4" or arg == "5") then
        GetDB().finisherCP = tonumber(arg); HUD:Print("Druid finisher CP set to " .. arg); return true
    elseif cmd == "stealth" and arg == "test" then
        state.stealthPreview = not state.stealthPreview; HUD:WakeUpdate(); return true
    elseif cmd == "bash" and arg == "test" then
        state.bashPreview = not state.bashPreview; HUD:WakeUpdate(); return true
    elseif cmd == "lowhp" and arg == "test" then
        state.lowHpPreview = not state.lowHpPreview; HUD:WakeUpdate(); return true
    elseif cmd == "eclipse" and arg == "test" then
        state.eclipsePreview = not state.eclipsePreview; HUD:WakeUpdate(); return true
    end
    return false
end

-- =========================================================================
-- 6 Dynamic Druid Sidebar Tabs
-- =========================================================================
function DR:BuildSidebarTabs(O)
    local db = GetDB()
    O.AddTab("dr_core", "Druid HUD & Forms", "Interface\\Icons\\Ability_Druid_TravelForm", function(p)
        O.CreateSectionHeader(p, "Form-Reactive Arcs & Hand-Painted Art", 0, -4, 452)
        O.CreateToggle(p, "Form-Adaptive HUD art", "Hand-painted art per form: Caster, Cat, Bear, Moonkin, Travel, Aquatic.", 0, -26, 214, function() return db.showClassArt end, function(v) db.showClassArt = v; DR:ApplyLayout() end)
        O.CreateToggle(p, "Left Resource Arc", "Mana, Rage, or Energy by form.", 234, -26, 214, function() return db.showResArc end, function(v) db.showResArc = v; DR:ApplyLayout() end)
        O.CreateToggle(p, "Right Buff / Proc Arc", "Eclipse, Clearcast, HoTs, Lacerate...", 0, -54, 214, function() return db.showBuffArc end, function(v) db.showBuffArc = v; DR:ApplyLayout() end)
        O.CreateToggle(p, "Shift-Back Mana pill", "Shows Mana left in Cat & Bear forms.", 234, -54, 214, function() return db.showManaReserve end, function(v) db.showManaReserve = v end)
        O.CreateDropdown(p, "Artwork form", "Auto-switches per shapeshift form or pin your favorite.", 0, -86, 214,
            {
                { value = "auto",    label = "Auto (Follow Form)" },
                { value = "caster",  label = "Caster (Nature)" },
                { value = "cat",     label = "Cat (Feral)" },
                { value = "bear",    label = "Bear (Guardian)" },
                { value = "moonkin", label = "Moonkin (Balance)" },
                { value = "travel",  label = "Travel (Stag)" },
                { value = "aquatic", label = "Aquatic (Orca)" },
            },
            function() return db.artFormOverride or "auto" end, function(v) db.artFormOverride = v; DR:ApplyLayout(); HUD:WakeUpdate() end)
        O.CreateActionButton(p, "Test Nature Surge", 234, -86, 152, 24, function()
            TriggerSurge((FORM_THEMES[state.activeArtForm or state.form] or Theme()).art, 1.05)
        end)
    end)

    O.AddTab("dr_feral", "Cat & Bear", "Interface\\Icons\\Ability_Druid_CatForm", function(p)
        O.CreateSectionHeader(p, "Cat Form (Energy / CP) & Bear Form (Rage / Tank)", 0, -4, 452)
        O.CreateToggle(p, "Cat Combo Points bar", "Secret-safe 5-segment CP bar.", 0, -26, 214, function() return db.showCombo end, function(v) db.showCombo = v end)
        O.CreateDropdown(p, "Finisher CP target", "Glows Bite/Surge at chosen CP.", 234, -26, 214,
            { { value = 3, label = "3 Combo Points" }, { value = 4, label = "4 Combo Points" }, { value = 5, label = "5 Combo Points" } },
            function() return db.finisherCP or 5 end, function(v) db.finisherCP = v end)
        O.CreateToggle(p, "Bear Lacerate pips", "5-stack bleed bar in Bear Form.", 0, -56, 214, function() return db.showLacerate end, function(v) db.showLacerate = v end)
        O.CreateToggle(p, "Feral Swing / Maul", "Shows swing bar & Maul queued.", 234, -56, 214, function() return db.showSwing end, function(v) db.showSwing = v end)
        O.CreateToggle(p, "Cat Energy Overcap", "Pulses gold when Energy nears full.", 0, -84, 214, function() return db.showOvercap end, function(v) db.showOvercap = v end)
        O.CreateSlider(p, "Overcap %", 234, -82, 214, 75, 98, 1, "%d%%", function() return db.overcapAt or 90 end, function(v) db.overcapAt = v; state.capCurveAt = nil end)
        O.CreateDropdown(p, "Tank Tools mode", "Auto activates in Bear Form.", 0, -126, 214,
            { { value = "auto", label = "Auto (Bear Form)" }, { value = "always", label = "Always On" }, { value = "off", label = "Off" } },
            function() return db.tankMode or "auto" end, function(v) db.tankMode = v end)
        O.CreateSlider(p, "Bear Rage reserve", 234, -124, 214, 0, 50, 5, "%d", function() return db.rageReserve or 15 end, function(v) db.rageReserve = v end)
    end)

    O.AddTab("dr_caster", "Balance & Resto", "Interface\\Icons\\Spell_Nature_StarFall", function(p)
        O.CreateSectionHeader(p, "Balance Eclipse & Restoration HoTs", 0, -4, 452)
        O.CreateToggle(p, "Target / Self HoT bars", "Rejuv, Regrowth & Wild Growth.", 0, -26, 214, function() return db.showHoTs end, function(v) db.showHoTs = v; DR:ApplyLayout() end)
        O.CreateToggle(p, "Mirrored proc alerts", "Eclipse, Clearcasting, NG & NS.", 234, -26, 214, function() return db.showProcs end, function(v) db.showProcs = v end)
        O.CreateToggle(p, "Proc alert sound", "Audio cue on proc trigger.", 0, -54, 214, function() return db.procSound end, function(v) db.procSound = v end)
        O.CreateActionButton(p, "Preview Eclipse", 234, -54, 152, 24, function() state.eclipsePreview = not state.eclipsePreview; HUD:WakeUpdate() end)
    end)

    O.AddTab("dr_alerts", "Survival, CC & Eye", "Interface\\Icons\\Spell_Nature_StoneClawTotem", function(p)
        O.CreateSectionHeader(p, "Escapes, CC Bars, Bash & Prowl Eye", 0, -4, 452)
        O.CreateToggle(p, "CC control bars", "Roots, Hibernate, Bash, Pounce, Charge.", 0, -26, 214, function() return db.showCC end, function(v) db.showCC = v; DR:ApplyLayout() end)
        O.CreateToggle(p, "CC expiring sound", "Warns 3s before Roots/Hib ends.", 234, -26, 214, function() return db.ccSound end, function(v) db.ccSound = v end)
        O.CreateToggle(p, "Prowl stealth eye", "Safe/Close/Danger eye while prowling.", 0, -54, 214, function() return db.showStealthEye end, function(v) db.showStealthEye = v end)
        O.CreateToggle(p, "Bear Bash interrupt", "Alerts BASH! / CHARGE! on casts.", 234, -54, 214, function() return db.showBashAlert end, function(v) db.showBashAlert = v end)
        O.CreateToggle(p, "Survival escape bar", "Names first ready escape on low HP.", 0, -82, 214, function() return db.showLowHealth end, function(v) db.showLowHealth = v end)
        O.CreateSlider(p, "Low Health %", 234, -80, 214, 15, 60, 5, "%d%%", function() return db.lowHealthAt or 35 end, function(v) db.lowHealthAt = v; state.lowHpCurveAt = nil end)
        O.CreateActionButton(p, "Preview Eye", 0, -126, 128, 24, function() state.stealthPreview = not state.stealthPreview; HUD:WakeUpdate() end)
        O.CreateActionButton(p, "Preview Bash", 136, -126, 128, 24, function() state.bashPreview = not state.bashPreview; HUD:WakeUpdate() end)
        O.CreateActionButton(p, "Preview Low HP", 272, -126, 128, 24, function() state.lowHpPreview = not state.lowHpPreview; HUD:WakeUpdate() end)
    end)

    O.AddTab("dr_cd", "Abilities & CDs", "Interface\\Icons\\Ability_Druid_Maul", function(p)
        O.CreateSectionHeader(p, "Adaptive Priority Row & Cooldowns", 0, -4, 452)
        O.CreateToggle(p, "Priority Ability Row", "Adapts to Cat, Prowl, Bear, Bal, Resto.", 0, -26, 214, function() return db.showAbilities end, function(v) db.showAbilities = v; DR:ApplyLayout() end)
        O.CreateToggle(p, "Show Cooldown row", "Includes Racials & Trinkets 13/14.", 234, -26, 214, function() return db.showCooldowns end, function(v) db.showCooldowns = v; DR:ApplyLayout() end)
        O.CreateDropdown(p, "CD display mode", "Always, only on CD, or only ready.", 0, -56, 214,
            { { value = "always", label = "Always" }, { value = "oncd", label = "On CD" }, { value = "ready", label = "Ready" } },
            function() return db.cdMode end, function(v) db.cdMode = v end)
        O.CreateToggle(p, "Red out-of-range tint", "Tints spells out of reach.", 234, -56, 214, function() return db.rangeTint end, function(v) db.rangeTint = v end)
        O.CreateToggle(p, "Show keybinds", "Action bar & macro keybind text.", 0, -86, 214, function() return db.showKeybinds end, function(v) db.showKeybinds = v end)
    end)

    O.AddTab("dr_util", "Shapeshift & Buffs", "Interface\\Icons\\Spell_Nature_Regeneration", function(p)
        O.CreateSectionHeader(p, "Interactive Form Bar & OOC Buffs", 0, -4, 452)
        O.CreateToggle(p, "Shapeshift Form bar", "Clickable Bear, Cat, Travel, Moonkin.", 0, -26, 214, function() return db.showForms end, function(v) db.showForms = v; DR:ApplyLayout() end)
        O.CreateToggle(p, "OOC buff reminders", "Clickable Mark/Gift of the Wild.", 234, -26, 214, function() return db.showBuffBtns end, function(v) db.showBuffBtns = v; DR:ApplyLayout() end)
        O.CreateToggle(p, "Include Thorns reminder", "Also remind Thorns when missing.", 0, -54, 240, function() return db.thornsReminder end, function(v) db.thornsReminder = v; DR:RefreshSecureButtons(true) end)
    end)
end

function DR:PrintDebug()
    HUD:Print(string.format("Druid v2.8.0: Spec=%s Form=%s PT=%d Tank=%s CP=%d Lac=%d CC=%d Eye=%s",
        tostring(state.spec), tostring(state.form), state.powerType, tostring(self:IsTankRole()),
        state.cpKnown, state.lacerateStacks, #state.ccActive, tostring(state.stealthLevel)))
end
