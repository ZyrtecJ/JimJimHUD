-- JimJimHUD: Warlock v2.0 Class Module (Warlock_Hud Parity + Demonic Horns & Fel Soulfire Living Art!)
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector
local AE = HUD.ArcEngine
local CM = HUD.CooldownManager
local EM = HUD.EditMode

local WL = {}
HUD:RegisterClassModule("WARLOCK", WL)

WL.classToken = "WARLOCK"
WL.icon = "Interface\\Icons\\Spell_Shadow_Possession"
WL.isV2 = true
WL.capabilities = { tankCapable = false, hasRunReport = true, usesSwingTimer = false, usesCooldownManager = true }

local WL_RING = HUD.MEDIA_PATH .. "Warlock\\WarlockRingFrame"
local THEME = {
    fel        = { 0.16, 0.84, 0.38 },
    felBright  = { 0.54, 0.96, 0.62 },
    shadow     = { 0.60, 0.30, 0.96 },
    shadowGlow = { 0.82, 0.58, 1.00 },
    fire       = { 1.00, 0.44, 0.12 },
    gold       = { 1.00, 0.82, 0.26 },
    good       = { 0.30, 0.88, 0.48 },
    warn       = { 1.00, 0.74, 0.22 },
    danger     = { 0.98, 0.28, 0.24 },
    trackDark  = { 0.04, 0.03, 0.08, 0.84 },
    trimVoid   = { 0.62, 0.36, 0.92, 0.72 },
}

-- =========================================================================
-- Exact WoW Forever (16001) Warlock Catalog (from Warlock_Hud)
-- =========================================================================
local SOUL_SHARD_ID = 6265
local HEALTHSTONE_IDS = { 9421, 19012, 19013, 5510, 19010, 19011, 5509, 19008, 19009, 5511, 19006, 19007, 5512, 19004, 19005 }
local SOULSTONE_IDS   = { 16896, 16895, 16893, 16892, 5232 }
local ADDON_PREFIX    = "JJH_WL"

local EFFECTS = {
    { key = "corruption", name = "Corruption",            dur = 18,  group = "CORRUPTION", ids = { 172, 6222, 6223, 7648, 11671, 11672, 25311 }, estDps = 75,  color = THEME.shadow,     icon = "Interface\\Icons\\Spell_Shadow_AbominationExplosion" },
    { key = "immolate",   name = "Immolate",              dur = 15,  group = "IMMOLATE",   ids = { 348, 707, 1094, 2941, 11665, 11667, 11668, 25309 }, estDps = 62, color = THEME.fire, icon = "Interface\\Icons\\Spell_Fire_Immolation" },
    { key = "siphonlife", name = "Siphon Life",           dur = 30,  group = "SIPHON",     ids = { 18265, 18879, 18880, 18881 }, estDps = 35, color = THEME.fel, icon = "Interface\\Icons\\Spell_Shadow_Requiem" },
    { key = "agony",      name = "Bane of Agony",         dur = 24,  group = "BANE",       ids = { 980, 1014, 6217, 11711, 11712, 11713 }, estDps = 60, color = THEME.shadowGlow, icon = "Interface\\Icons\\Spell_Shadow_CurseOfSargeras" },
    { key = "doom",       name = "Bane of Doom",          dur = 60,  group = "BANE",       ids = { 603 }, estDps = 95, color = THEME.danger, icon = "Interface\\Icons\\Spell_Shadow_AuraOfDarkness" },
    { key = "havoc",      name = "Bane of Havoc",         dur = 300, group = "BANE",       ids = { 1225228, 1243339 }, estDps = 0, color = THEME.felBright, icon = "Interface\\Icons\\Ability_Warlock_BaneofHavoc" },
    { key = "elements",   name = "Curse of the Elements", dur = 300, group = "CURSE",      ids = { 440892, 440982, 1311676, 1311677, 1311680, 1490, 11721, 11722 }, color = THEME.fire, icon = "Interface\\Icons\\Spell_Shadow_ChillTouch" },
    { key = "weakness",   name = "Curse of Weakness",     dur = 120, group = "CURSE",      ids = { 702, 1108, 6205, 7646, 11707, 11708 }, color = THEME.warn, icon = "Interface\\Icons\\Spell_Shadow_CurseOfMannoroth" },
    { key = "reckless",   name = "Curse of Recklessness", dur = 120, group = "CURSE",      ids = { 704, 7658, 7659, 11717 }, color = THEME.gold, icon = "Interface\\Icons\\Spell_Shadow_UnholyStrength" },
    { key = "tongues",    name = "Curse of Tongues",      dur = 30,  group = "CURSE",      ids = { 1714, 11719 }, color = THEME.shadow, icon = "Interface\\Icons\\Spell_Shadow_CurseOfTounges" },
    { key = "exhaustion", name = "Curse of Exhaustion",   dur = 12,  group = "CURSE",      ids = { 18223 }, color = THEME.shadowGlow, icon = "Interface\\Icons\\Spell_Shadow_GrimWard" },
    { key = "brand",      name = "Demonic Brand",         dur = 20,  group = "BRAND",      ids = { 1293696 }, color = THEME.felBright, icon = "Interface\\Icons\\Spell_Shadow_SoulGem" },
    { key = "isb",        name = "Shadow Vulnerability",  dur = 12,  group = "ISB",        ids = { 17794, 17795, 17796, 17797, 17798, 17799 }, color = THEME.shadowGlow, icon = "Interface\\Icons\\Spell_Shadow_ShadowBolt" },
    { key = "fear",       name = "Fear",                  dur = 20,  group = "CC",         ids = { 5782, 6213, 6215 }, color = THEME.shadowGlow, icon = "Interface\\Icons\\Spell_Shadow_Possession" },
    { key = "banish",     name = "Banish",                dur = 30,  group = "CC",         ids = { 710, 18647 }, color = THEME.fel, icon = "Interface\\Icons\\Spell_Shadow_Cripple" },
}

local DOT_SLOTS = { "CORRUPTION", "IMMOLATE", "SIPHON", "BANE", "CURSE", "BRAND", "ISB" }
local EFFECT_BY_ID = {}
for _, ef in ipairs(EFFECTS) do
    for _, id in ipairs(ef.ids) do EFFECT_BY_ID[id] = ef end
end

local PROCS_DEFS = {
    { key = "nightfall",       name = "Shadow Trance",  ids = { 17941 },         color = THEME.shadowGlow, icon = "Interface\\Icons\\Spell_Shadow_Twilight",      metric = "nightfallProcs" },
    { key = "decimation",      name = "Decimation",     ids = { 440873 },        color = THEME.fire,       icon = "Interface\\Icons\\Spell_Fire_Fireball02",      metric = "decimationProcs" },
    { key = "soulharvest",     name = "Soul Harvest",   ids = { 1242853 },       color = THEME.felBright,  icon = "Interface\\Icons\\Spell_Shadow_SoulLeech_3",   metric = "soulHarvestProcs" },
    { key = "saf_shadow",      name = "Shadow",         ids = { 1293816 },       color = THEME.shadow,     icon = "Interface\\Icons\\Spell_Shadow_ShadowBolt",    metric = "shadowAndFlameProcs" },
    { key = "saf_flame",       name = "Flame",          ids = { 426311 },        color = THEME.fire,       icon = "Interface\\Icons\\Spell_Fire_SoulBurn",        metric = "shadowAndFlameProcs" },
    { key = "powerinfusion",   name = "Power Infusion", ids = { 10060 },         color = THEME.gold,       icon = "Interface\\Icons\\Spell_Holy_PowerInfusion" },
}

local SACRIFICE_BUFFS = {
    { key = "burningshadow", name = "Burning Shadow", ids = { 18789 }, icon = "Interface\\Icons\\Spell_Shadow_PsychicScream" },
    { key = "felstamina",    name = "Fel Stamina",    ids = { 18790 }, icon = "Interface\\Icons\\Spell_Shadow_AntiShadow" },
    { key = "touchoffire",   name = "Touch of Fire",  ids = { 18791 }, icon = "Interface\\Icons\\Spell_Fire_Fire" },
    { key = "felenergy",     name = "Fel Energy",     ids = { 18792 }, icon = "Interface\\Icons\\Spell_Shadow_ShadowPact" },
}
local ARMOR_IDS = { 687, 696, 706, 1086, 11733, 11734, 11735 }
local SOUL_LINK_IDS = { 25228, 19028 }

local CHANNEL_TICKS = {
    ["Drain Soul"]   = { 0.2, 0.4, 0.6, 0.8 },
    ["Drain Life"]   = { 0.2, 0.4, 0.6, 0.8 },
    ["Drain Mana"]   = { 0.2, 0.4, 0.6, 0.8 },
    ["Wrack"]        = { 0.2, 0.4, 0.6, 0.8 },
    ["Rain of Fire"] = { 0.25, 0.5, 0.75, 1.0 },
}
local CHANNEL_IDS = {
    [1120] = "Drain Soul", [8288] = "Drain Soul", [8289] = "Drain Soul", [11675] = "Drain Soul",
    [689] = "Drain Life", [699] = "Drain Life", [709] = "Drain Life", [7651] = "Drain Life", [11699] = "Drain Life", [11700] = "Drain Life",
    [5138] = "Drain Mana", [6226] = "Drain Mana", [11703] = "Drain Mana", [11704] = "Drain Mana",
    [1316697] = "Wrack",
    [5740] = "Rain of Fire", [6219] = "Rain of Fire", [11677] = "Rain of Fire", [11678] = "Rain of Fire", [27212] = "Rain of Fire",
}

local COOLDOWN_DEFS = {
    { name = "Conflagrate",    icon = "Interface\\Icons\\Spell_Fire_Fireball",           color = THEME.fire },
    { name = "Shadowburn",     icon = "Interface\\Icons\\Spell_Shadow_ScourgeBuild",     color = THEME.shadow },
    { name = "Death Coil",     icon = "Interface\\Icons\\Spell_Shadow_DeathCoil",        color = THEME.fel },
    { name = "Shadow Ward",    icon = "Interface\\Icons\\Spell_Shadow_AntiShadow",       color = THEME.shadowGlow },
    { name = "Soul Fire",      icon = "Interface\\Icons\\Spell_Fire_Fireball02",         color = THEME.fire },
    { name = "Fel Domination", icon = "Interface\\Icons\\Spell_Nature_RemoveCurse",      color = THEME.felBright },
    { name = "Amplify Curse",  icon = "Interface\\Icons\\Spell_Shadow_Contagion",        color = THEME.shadow },
    { name = "Howl of Terror", icon = "Interface\\Icons\\Spell_Shadow_DeathScream",      color = THEME.shadowGlow },
}
local PET_CD_NAMES = { "Torment", "Suffering", "Phase Shift", "Lash of Pain", "Soothing Kiss", "Devour Magic", "Spell Lock" }

local DEFAULT_WL_DB = {
    showClassArt       = true,
    artStyle           = "nemesis", -- "nemesis" | "succubus" | "auto"
    showManaArc        = true,
    showCastArc        = true,
    showDotsRow        = true,
    showProcsRow       = true,
    showCooldowns      = true,
    cdOnlyOnCooldown   = false,
    showShards         = true,
    shardLow           = 5,
    shardHigh          = 24,
    shardMinKeep       = 10,
    shardWarnOverflow  = true,
    showPetWarn        = true,
    petWarnHpPct       = 35,
    showMultiDot       = true,
    multiDotMarkers    = true,
    multiDotThreat     = true,
    multiDotShowDmg    = true,
    showSummonQueue    = true,
    summonAutoRemove   = true,
    summonKeywords     = "123,summ,summon",
    showAssignments    = false,
    showKeybinds       = true,
    showExecute        = true,
    execSpell          = "AUTO",   -- "AUTO" | "Drain Soul" | "Shadowburn" | "Soul Fire"
    execHpPct          = 20,
    execDecimation     = true,
    execGlow           = true,
    execSound          = true,
    execHideOnCD       = false,
    execScale          = 100,
}

local function GetDB()
    return HUD:GetClassDB("WARLOCK", DEFAULT_WL_DB)
end

local function GetCharDB()
    if not JimJimHUDCharDB then JimJimHUDCharDB = {} end
    if type(JimJimHUDCharDB.warlock) ~= "table" then
        JimJimHUDCharDB.warlock = { assignCurse = "NONE", assignCC = "NONE", assignSS = "" }
    end
    return JimJimHUDCharDB.warlock
end

local state = {
    spec = "Affliction",
    manaPct = 100,
    manaSecret = false,
    shardCount = 0,
    shardOverflow = false,
    armorUp = false,
    sacrificeActive = false,
    sacrificeName = nil,
    soulLinkUp = false,
    petAlive = false,
    petHpPct = 100,
    petWarned = false,
    hasHS = 0,
    hasSS = 0,
    ssReady = false,
    activeProcs = {},
    prevProcs = {},
    targetDots = {},   -- group -> { name, icon, color, expires, dur, assignedMismatch }
    multiTargets = {}, -- guid -> { guid, name, hp, hpMax, marker, threat, dots={group->{icon,expires,dur,estDps}}, lastSeen }
    summonQueue = {},  -- ordered list of { guid, name, unit, requestedAt, pending }
    summonByGUID = {},
    casting = false,
    castStart = 0,
    castEnd = 0,
    castName = "",
    castIsChannel = false,
    castSchool = "shadow",
    castTicks = nil,
    surgeStart = 0,
    surgeDur = 1.0,
    surgeSide = "BOTH",
    surgeColor = THEME.shadowGlow,
    pulsePhase = 0,
    scanTimer = 0,
    editShown = false,
    multiPreview = false,
    summonPreview = false,
    assignPreview = false,
    execActive = false,
    prevExec = false,
    execPreview = false,
    execCurve = nil,
    execCurveAt = nil,
    activeArtStyle = nil,
    racialByName = nil,
    racialDef = nil,
    knownCDs = {},
}

-- =========================================================================
-- Helpers
-- =========================================================================
local function FormatShort(sec)
    if not sec or sec <= 0 then return "" end
    if sec >= 60 then return string.format("%dm", math.ceil(sec / 60)) end
    if sec >= 10 then return string.format("%d", math.ceil(sec)) end
    return string.format("%.1f", sec)
end

local function TriggerFelSurge(color, side, dur)
    state.surgeColor = color or THEME.fel
    state.surgeSide = side or "BOTH"
    state.surgeStart = GetTime()
    state.surgeDur = dur or 1.05
    HUD:WakeUpdate()
end

local function IsSuccubusActive()
    if not state.petAlive then return false end
    if UnitCreatureFamily then
        local ok, fam = pcall(UnitCreatureFamily, "pet")
        local s = ok and C.SafeString(fam) or nil
        if s and (s == "Succubus" or s == "Sayaad") then return true end
    end
    if IsSpellKnown then
        local ok, k = pcall(IsSpellKnown, 6358, true) -- Seduction (pet)
        if ok and k and not C.IsSecret(k) then return true end
    end
    return false
end

local function ResolveArtStyle()
    local s = GetDB().artStyle or "nemesis"
    if s == "succubus" then return "succubus" end
    if s == "auto" then return IsSuccubusActive() and "succubus" or "nemesis" end
    return "nemesis"
end

local function GetArtGeometry(style, R)
    local sc = (R or 155) / 155.0
    if style == "succubus" then
        return 256 * 0.84 * sc, 512 * 0.84 * sc, 114 * sc, sc
    end
    return 256 * sc, 512 * sc, 105 * sc, sc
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

local EXEC_ICONS = {
    ["Drain Soul"] = "Interface\\Icons\\Spell_Shadow_Haunting",
    ["Shadowburn"] = "Interface\\Icons\\Spell_Shadow_ScourgeBuild",
    ["Soul Fire"]  = "Interface\\Icons\\Spell_Fire_Fireball02",
}

local function ResolveExecuteSpell(db, decimationProc)
    if decimationProc and db.execDecimation ~= false and C.IsSpellKnownByName("Soul Fire") then
        return "Soul Fire", "SOUL FIRE!", THEME.fire, true
    end
    local pref = db.execSpell or "AUTO"
    if pref == "Shadowburn" and C.IsSpellKnownByName("Shadowburn") then
        return "Shadowburn", "SHADOWBURN", THEME.shadowGlow, false
    end
    if pref == "Drain Soul" and C.IsSpellKnownByName("Drain Soul") then
        return "Drain Soul", "DRAIN SOUL", THEME.felBright, false
    end
    if pref == "Soul Fire" and C.IsSpellKnownByName("Soul Fire") then
        return "Soul Fire", "SOUL FIRE", THEME.fire, false
    end
    -- AUTO priority: ready Shadowburn (with shard) -> Drain Soul -> Shadowburn
    if C.IsSpellKnownByName("Shadowburn") and state.shardCount > 0 then
        local sbCD = C.ApplySpellCooldown(nil, nil, "Shadowburn")
        if sbCD == false then
            return "Shadowburn", "SHADOWBURN", THEME.shadowGlow, false
        end
    end
    if C.IsSpellKnownByName("Drain Soul") then
        return "Drain Soul", "DRAIN SOUL", THEME.felBright, false
    end
    if C.IsSpellKnownByName("Shadowburn") then
        return "Shadowburn", "SHADOWBURN", THEME.shadowGlow, false
    end
    return nil
end

local function IsSoulShardBag(bag)
    if bag == 0 then return false end
    if not C_Container or not C_Container.GetContainerNumFreeSlots then return false end
    local ok, _, family = pcall(C_Container.GetContainerNumFreeSlots, bag)
    if not ok or C.IsSecret(family) or type(family) ~= "number" then return false end
    return math.floor(family / 4) % 2 == 1
end

local function RefreshShardsAndStones()
    state.shardCount = C.GetItemCountByID(SOUL_SHARD_ID)
    local soulBagCap, regularShard = 0, false
    if C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemID then
        for bag = 0, (NUM_BAG_SLOTS or 4) do
            local ok, slots = pcall(C_Container.GetContainerNumSlots, bag)
            if ok and not C.IsSecret(slots) and type(slots) == "number" and slots > 0 then
                local isSB = IsSoulShardBag(bag)
                if isSB then soulBagCap = soulBagCap + slots end
                for slot = 1, slots do
                    local okI, id = pcall(C_Container.GetContainerItemID, bag, slot)
                    if okI and not C.IsSecret(id) and id == SOUL_SHARD_ID and not isSB then
                        regularShard = true
                    end
                end
            end
        end
    end
    state.shardOverflow = (soulBagCap > 0 and regularShard)

    local hs = 0
    for _, id in ipairs(HEALTHSTONE_IDS) do hs = hs + C.GetItemCountByID(id) end
    state.hasHS = hs

    local ss, ready = 0, false
    for _, id in ipairs(SOULSTONE_IDS) do
        local c = C.GetItemCountByID(id)
        if c > 0 then
            ss = ss + c
            if C_Item and C_Item.GetItemCooldown then
                local ok, st, dr = pcall(C_Item.GetItemCooldown, id)
                if ok and not C.IsSecret(st) and not C.IsSecret(dr) then
                    st = C.SafeNumber(st) or 0; dr = C.SafeNumber(dr) or 0
                    ready = (dr <= 0 or (st + dr) <= GetTime())
                end
            end
        end
    end
    state.hasSS = ss
    state.ssReady = ready
end

-- Safe OOC excess shard cleaner respecting shardMinKeep!
function WL:CleanExcessShards()
    if InCombatLockdown() then
        HUD:Print("Cannot delete Soul Shards in combat.")
        return
    end
    local keep = GetDB().shardMinKeep or 10
    local total = C.GetItemCountByID(SOUL_SHARD_ID)
    local toDelete = total - keep
    if toDelete <= 0 then
        HUD:Print(string.format("Soul Shards (%d) are already at or below reserve (%d).", total, keep))
        return
    end
    local deleted = 0
    if C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemID and C_Container.PickupContainerItem and DeleteCursorItem then
        for bag = 0, (NUM_BAG_SLOTS or 4) do
            if deleted >= toDelete then break end
            local ok, slots = pcall(C_Container.GetContainerNumSlots, bag)
            if ok and not C.IsSecret(slots) and type(slots) == "number" then
                for slot = slots, 1, -1 do
                    if deleted >= toDelete then break end
                    local okI, id = pcall(C_Container.GetContainerItemID, bag, slot)
                    if okI and not C.IsSecret(id) and id == SOUL_SHARD_ID then
                        pcall(C_Container.PickupContainerItem, bag, slot)
                        pcall(DeleteCursorItem)
                        deleted = deleted + 1
                    end
                end
            end
        end
    end
    HUD:Print(string.format("Deleted %d excess Soul Shard(s); keeping %d.", deleted, math.max(0, total - deleted)))
    RefreshShardsAndStones()
end

local function RefreshKnownSpells()
    state.racialDef, state.racialByName = C.GetPlayerRacialInfo()
    wipe(state.knownCDs)
    for _, def in ipairs(COOLDOWN_DEFS) do
        if C.IsSpellKnownByName(def.name) then
            state.knownCDs[#state.knownCDs + 1] = def
        end
    end
end

local function ScanUnitAurasSafe(unit, filter)
    local byID, byName, hidden = {}, {}, false
    if not UnitExists or not UnitExists(unit) then return byID, byName, false end
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        for i = 1, 40 do
            local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
            if not ok or not a then break end
            local sid = C.SafeNumber(a.spellId)
            local nm = C.SafeString(a.name)
            local exp = C.SafeNumber(a.expirationTime) or 0
            local dur = C.SafeNumber(a.duration) or 0
            local icon = (not C.IsSecret(a.icon)) and a.icon or nil
            if sid == nil and nm == nil then
                hidden = true
            else
                local ent = { spellID = sid, name = nm, expires = exp, dur = dur, icon = icon }
                if sid then byID[sid] = ent end
                if nm and not byName[nm] then byName[nm] = ent end
            end
        end
    end
    return byID, byName, hidden
end

local function HasAnyID(byID, ids)
    for _, id in ipairs(ids) do if byID[id] then return byID[id] end end
    return nil
end

local function SyncPlayerAndPet()
    local pID, pName, pHidden = ScanUnitAurasSafe("player", "HELPFUL")
    local arm = HasAnyID(pID, ARMOR_IDS) or pName["Demon Armor"] or pName["Demon Skin"]
    if arm then state.armorUp = true elseif not pHidden then state.armorUp = false end

    local sl = HasAnyID(pID, SOUL_LINK_IDS) or pName["Soul Link"]
    if sl then state.soulLinkUp = true elseif not pHidden then state.soulLinkUp = false end

    local sacName = nil
    for _, sb in ipairs(SACRIFICE_BUFFS) do
        if HasAnyID(pID, sb.ids) or pName[sb.name] then sacName = sb.name; break end
    end
    if sacName then state.sacrificeActive = true; state.sacrificeName = sacName
    elseif not pHidden then state.sacrificeActive = false; state.sacrificeName = nil end

    for _, pd in ipairs(PROCS_DEFS) do
        local prevUp = state.prevProcs[pd.key] == true
        local active, exp, dur, icon = false, 0, 0, pd.icon
        local a = HasAnyID(pID, pd.ids) or pName[pd.name]
        if a then
            active = true; exp = a.expires; dur = a.dur; icon = a.icon or pd.icon
        elseif CM and pHidden then
            local cr = CM:ReadTrackedBuff(pd.name)
            if cr and cr.tracked and cr.active then
                active = true
                if cr.startTime and cr.duration and cr.duration > 0 then
                    dur = cr.duration; exp = cr.startTime + cr.duration
                end
                icon = cr.icon or pd.icon
            end
        end
        if active then
            state.activeProcs[pd.key] = { expires = exp, dur = dur, icon = icon, color = pd.color, label = pd.name }
            if not prevUp then
                local side = (pd.key == "decimation" or pd.key == "saf_flame") and "RIGHT" or "LEFT"
                TriggerFelSurge(pd.color, side, 1.1)
                if pd.metric and HUD.RunReport then HUD.RunReport:RecordMetric(pd.metric, 1) end
            end
        else
            state.activeProcs[pd.key] = nil
        end
        state.prevProcs[pd.key] = active
    end

    -- Pet state (secret-safe using UnitHealthPercent curve API when available)
    local exists = UnitExists and C.SafeBool(UnitExists("pet"))
    local dead = exists and UnitIsDeadOrGhost and C.SafeBool(UnitIsDeadOrGhost("pet"))
    state.petAlive = (exists == true and dead ~= true)
    if state.petAlive then
        if UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
            local ok, pct = pcall(UnitHealthPercent, "pet", false, CurveConstants.ScaleTo100)
            if ok and not C.IsSecret(pct) and type(pct) == "number" then state.petHpPct = pct end
        elseif UnitHealth and UnitHealthMax then
            local h = C.SafeNumber(UnitHealth("pet"))
            local m = C.SafeNumber(UnitHealthMax("pet"))
            if h and m and m > 0 then state.petHpPct = (h / m) * 100 end
        end
    else
        state.petHpPct = 0
    end
end

-- Multi-Target DoT Scanner (target, focus, mouseover, party/raid targets, nameplates 1..40 — ZERO CLEU!)
local function ScanMultiTargets()
    local now = GetTime()
    local units = { "target", "focus", "mouseover" }
    for i = 1, 4 do units[#units + 1] = "party" .. i .. "target" end
    if IsInRaid and C.SafeBool(IsInRaid()) then
        local cnt = GetNumGroupMembers and C.SafeNumber(GetNumGroupMembers()) or 0
        for i = 1, math.min(40, cnt) do units[#units + 1] = "raid" .. i .. "target" end
    end
    for i = 1, 40 do units[#units + 1] = "nameplate" .. i end

    local assignCurse = GetCharDB().assignCurse
    wipe(state.targetDots)

    local seen = {}
    for _, u in ipairs(units) do
        if UnitExists and UnitExists(u) and UnitCanAttack and C.SafeBool(UnitCanAttack("player", u)) then
            local dead = UnitIsDeadOrGhost and C.SafeBool(UnitIsDeadOrGhost(u))
            local guid = C.GetUnitGUIDSafe(u)
            if (not dead) and guid and (not seen[guid]) then
                seen[guid] = true
                local dID, dName = ScanUnitAurasSafe(u, "HARMFUL|PLAYER")
                local foundDots = {}
                local hasAny = false
                for _, ef in ipairs(EFFECTS) do
                    local a = HasAnyID(dID, ef.ids) or dName[ef.name]
                    if a then
                        hasAny = true
                        local entry = { name = ef.name, icon = a.icon or ef.icon, color = ef.color, expires = a.expires or 0, dur = a.dur or ef.dur, estDps = ef.estDps or 0 }
                        foundDots[ef.group] = entry
                        if u == "target" then
                            if ef.group == "CURSE" and assignCurse and assignCurse ~= "NONE" and ef.name ~= assignCurse then
                                entry.assignedMismatch = true
                            end
                            state.targetDots[ef.group] = entry
                        end
                    end
                end
                if hasAny or u == "target" then
                    local rec = state.multiTargets[guid] or { guid = guid, dots = {} }
                    rec.name = C.GetUnitNameSafe(u) or rec.name or "Enemy"
                    local hp = C.SafeNumber(UnitHealth and UnitHealth(u))
                    local mx = C.SafeNumber(UnitHealthMax and UnitHealthMax(u))
                    if hp and mx and mx > 0 then rec.hp = hp; rec.hpMax = mx end
                    local mk = GetRaidTargetIndex and C.SafeNumber(GetRaidTargetIndex(u)) or nil
                    rec.marker = (mk and mk >= 1 and mk <= 8) and mk or nil
                    if UnitThreatSituation then
                        local okT, ts = pcall(UnitThreatSituation, "player", u)
                        if okT and not C.IsSecret(ts) then rec.threat = C.SafeNumber(ts) or 0 end
                    end
                    rec.dots = foundDots
                    rec.lastSeen = now
                    state.multiTargets[guid] = rec
                end
            end
        end
    end

    -- Retain last-seen enemies only while DoTs have time left (max 15s grace)
    for guid, rec in pairs(state.multiTargets) do
        local keep = false
        for _, d in pairs(rec.dots) do
            if d.expires > now then keep = true; break end
        end
        if not keep and (now - (rec.lastSeen or 0)) > 6 then
            state.multiTargets[guid] = nil
        end
    end
end

-- =========================================================================
-- Summon Request Queue (Chat Listeners + Auto-Remove Nearby + OOC Secure)
-- =========================================================================
local function KeywordMatch(msg)
    msg = (msg or ""):lower()
    local raw = GetDB().summonKeywords or "123,summ,summon"
    for kw in raw:gmatch("[^,]+") do
        kw = kw:match("^%s*(.-)%s*$"):lower()
        if kw ~= "" and msg:find(kw, 1, true) then return true end
    end
    return false
end

local function FindGroupMemberBySender(sender)
    if not sender or sender == "" then return nil end
    local short = sender:match("^([^%-]+)") or sender
    local units = {}
    if IsInRaid and C.SafeBool(IsInRaid()) then
        local cnt = GetNumGroupMembers and C.SafeNumber(GetNumGroupMembers()) or 0
        for i = 1, math.min(40, cnt) do units[#units + 1] = "raid" .. i end
    elseif IsInGroup and C.SafeBool(IsInGroup()) then
        local cnt = GetNumGroupMembers and C.SafeNumber(GetNumGroupMembers()) or 0
        for i = 1, math.min(4, math.max(0, cnt - 1)) do units[#units + 1] = "party" .. i end
    end
    for _, u in ipairs(units) do
        if UnitExists and UnitExists(u) then
            local nm = C.GetUnitNameSafe(u)
            if nm and (nm == sender or nm == short) then
                return { guid = C.GetUnitGUIDSafe(u) or nm, name = nm, unit = u }
            end
        end
    end
    return nil
end

function WL:RefreshSummonPanel()
    local panel = self.summonPanel
    if not panel or InCombatLockdown() then return end -- Strictly OOC!
    local db = GetDB()
    local now = GetTime()

    -- Auto-remove players who arrived nearby
    if db.summonAutoRemove then
        for i = #state.summonQueue, 1, -1 do
            local ent = state.summonQueue[i]
            if ent.unit and UnitExists and UnitExists(ent.unit) then
                local near = false
                if UnitDistanceSquared then
                    local ok, sq, chk = pcall(UnitDistanceSquared, ent.unit)
                    if ok and not C.IsSecret(sq) and not C.IsSecret(chk) and chk and sq and sq <= 1600 then
                        near = true
                    end
                elseif CheckInteractDistance then
                    local ok, ir = pcall(CheckInteractDistance, ent.unit, 4)
                    if ok and not C.IsSecret(ir) and ir then near = true end
                end
                if near then
                    state.summonByGUID[ent.guid] = nil
                    table.remove(state.summonQueue, i)
                end
            end
        end
    end

    local list = (#state.summonQueue > 0) and state.summonQueue or (state.summonPreview or state.editShown) and {
        { name = "Arthas", unit = "player", requestedAt = now - 42, pending = true },
        { name = "Jaina",  unit = "player", requestedAt = now - 18, pending = false },
    } or {}

    local show = db.showSummonQueue and (#list > 0)
    if state.summonMinimized and (#list > 0) and (not state.editShown) then
        panel:Hide()
        if self.summonPill then
            self.summonPill.text:SetText(string.format("Summons (%d)", #list))
            self.summonPill:Show()
        end
        return
    end
    if self.summonPill then self.summonPill:Hide() end
    if (not show) or state.summonHidden then
        for i = 1, 6 do panel.rows[i]:Hide() end
        panel:SetHeight(24)
        panel:Hide()
        return
    end
    panel:Show()

    local count = math.min(6, #list)
    for i = 1, 6 do
        local rf = panel.rows[i]
        local d = list[i]
        if d then
            local wait = math.max(0, math.floor(now - (d.requestedAt or now)))
            rf.name:SetText(string.format("%s  (%ds)%s", d.name or "?", wait, d.pending and " |cff4ade80[SUM]|r" or ""))
            rf.btn:SetAttribute("type", "macro")
            rf.btn:SetAttribute("macrotext", string.format("/targetexact %s\n/cast Ritual of Summoning", d.name or ""))
            rf:Show()
        else
            rf:Hide()
        end
    end
    panel:SetHeight(24 + count * 20 + 6)
end

-- =========================================================================
-- UI Frame Helpers
-- =========================================================================
local function CreateFelTile(parent, size)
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
    ring:SetTexture(WL_RING)
    ring:SetPoint("TOPLEFT", -3, 3)
    ring:SetPoint("BOTTOMRIGHT", 3, -3)
    ring:SetVertexColor(THEME.shadow[1], THEME.shadow[2], THEME.shadow[3], 0.94)
    f.ring = ring

    local num = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    num:SetPoint("BOTTOMRIGHT", -1, 1)
    num:SetShadowOffset(1, -1); num:SetShadowColor(0, 0, 0, 1)
    f.num = num

    local keyText = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    keyText:SetPoint("TOPLEFT", 2, -1)
    keyText:SetTextColor(1, 0.92, 0.60)
    keyText:SetShadowOffset(1, -1); keyText:SetShadowColor(0, 0, 0, 1)
    f.keyText = keyText
    if HUD.AttachIconTooltip then
        HUD:AttachIconTooltip(f, function(self) return self._tipInfo end)
    end

    return f
end

-- =========================================================================
-- Init
-- =========================================================================
function WL:Init(parentAnchor)
    self.anchor = parentAnchor
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
        pcall(C_ChatInfo.RegisterAddonMessagePrefix, ADDON_PREFIX)
    end
    RefreshKnownSpells()
    RefreshShardsAndStones()
    state.spec = SD.GetEffectiveSpec()

    local root = CreateFrame("Frame", "JimJimHUDWarlockRoot", parentAnchor)
    root:SetAllPoints(parentAnchor)
    self.root = root

    -- 1. Bespoke Demonic Horns & Fel Soulfire Artwork + Additive Surge Layers
    self.artLeft = root:CreateTexture(nil, "BACKGROUND", nil, -4)
    self.artLeft:SetTexture(HUD.MEDIA_PATH .. "Warlock\\WarlockFelLeft")
    self.artRight = root:CreateTexture(nil, "BACKGROUND", nil, -4)
    self.artRight:SetTexture(HUD.MEDIA_PATH .. "Warlock\\WarlockFelRight")
    self.surgeLeft = root:CreateTexture(nil, "BACKGROUND", nil, -3)
    self.surgeLeft:SetTexture(HUD.MEDIA_PATH .. "Warlock\\WarlockSurgeLeft")
    self.surgeLeft:SetBlendMode("ADD"); self.surgeLeft:SetAlpha(0)
    self.surgeRight = root:CreateTexture(nil, "BACKGROUND", nil, -3)
    self.surgeRight:SetTexture(HUD.MEDIA_PATH .. "Warlock\\WarlockSurgeRight")
    self.surgeRight:SetBlendMode("ADD"); self.surgeRight:SetAlpha(0)

    -- 2. Left Curved Mana Arc (Secret-Safe!)
    self.manaArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDWarlockManaArc",
        side = "LEFT", radius = 155, thickness = 15, segments = 64,
        trackColor = THEME.trackDark, trimColor = THEME.trimVoid,
        fillColor = THEME.shadow, fillColorEnd = THEME.shadowGlow,
    })
    self.manaArc:EnableNativeStatusBar()

    -- 3. Right Curved Cast/Channel Arc + 4 Tick Notches + Thin Inner Racial Arc
    self.castArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDWarlockCastArc",
        side = "RIGHT", radius = 155, thickness = 15, segments = 64,
        trackColor = THEME.trackDark, trimColor = THEME.trimVoid,
        fillColor = THEME.fel, fillColorEnd = THEME.felBright,
    })
    self.channelTicks = {}
    for i = 1, 4 do
        local tk = self.castArc:CreateTexture(nil, "OVERLAY", nil, 4)
        tk:SetColorTexture(1.0, 0.84, 0.28, 0.96)
        tk:SetSize(20, 2.4)
        tk:Hide()
        self.channelTicks[i] = tk
    end
    self.racialArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDWarlockRacialArc",
        side = "RIGHT", radius = 136, thickness = 5, segments = 36,
        showBackdrop = false, showSpark = false, fillColor = THEME.felBright,
    })

    -- 4. Soul Shard Pill (wl_shards)
    local shardFrame = CreateFrame("Frame", "JimJimHUDWarlockShards", UIParent, C.BACKDROP_TEMPLATE)
    shardFrame:SetSize(74, 24)
    shardFrame:SetPoint("CENTER", UIParent, "CENTER", -148, -118)
    if shardFrame.SetBackdrop then
        shardFrame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        shardFrame:SetBackdropColor(0.08, 0.04, 0.14, 0.90)
        shardFrame:SetBackdropBorderColor(THEME.shadow[1], THEME.shadow[2], THEME.shadow[3], 0.95)
    end
    shardFrame.icon = shardFrame:CreateTexture(nil, "ARTWORK")
    shardFrame.icon:SetSize(16, 16); shardFrame.icon:SetPoint("LEFT", 5, 0)
    shardFrame.icon:SetTexture(134075); shardFrame.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    shardFrame.text = shardFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    shardFrame.text:SetPoint("LEFT", shardFrame.icon, "RIGHT", 6, 0)
    self.shardFrame = shardFrame

    -- 5. Target DoTs Row (wl_dots)
    local dotsFrame = CreateFrame("Frame", "JimJimHUDWarlockDots", UIParent)
    dotsFrame:SetSize(262, 42)
    dotsFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 146)
    dotsFrame.tiles = {}
    for i = 1, #DOT_SLOTS do
        local tile = CreateFelTile(dotsFrame, 33)
        tile:SetPoint("LEFT", (i - 1) * 38, 0)
        dotsFrame.tiles[i] = tile
    end
    self.dotsFrame = dotsFrame

    -- 6. Procs & Self-Buffs Row (wl_procs)
    local procFrame = CreateFrame("Frame", "JimJimHUDWarlockProcs", UIParent)
    procFrame:SetSize(222, 38)
    procFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 96)
    procFrame.tiles = {}
    for i = 1, 6 do
        local tile = CreateFelTile(procFrame, 32)
        tile:SetPoint("LEFT", (i - 1) * 37, 0)
        tile:Hide()
        procFrame.tiles[i] = tile
    end
    self.procFrame = procFrame

    -- 7. Cooldowns Row (wl_cooldowns)
    local cdFrame = CreateFrame("Frame", "JimJimHUDWarlockCDs", UIParent)
    cdFrame:SetSize(268, 34)
    cdFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -172)
    cdFrame.tiles = {}
    for i = 1, 8 do
        local tile = CreateFelTile(cdFrame, 29)
        tile:SetPoint("LEFT", (i - 1) * 33, 0)
        tile:Hide()
        cdFrame.tiles[i] = tile
    end
    self.cdFrame = cdFrame

    -- 8. Pet Health & Missing Demon Warning Banner (wl_pet)
    local petWarn = CreateFrame("Frame", "JimJimHUDWarlockPetWarn", UIParent, C.BACKDROP_TEMPLATE)
    petWarn:SetSize(230, 26)
    petWarn:SetPoint("CENTER", UIParent, "CENTER", 0, -110)
    if petWarn.SetBackdrop then
        petWarn:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        petWarn:SetBackdropColor(0.18, 0.03, 0.05, 0.90)
        petWarn:SetBackdropBorderColor(0.98, 0.28, 0.24, 0.95)
    end
    petWarn.text = petWarn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    petWarn.text:SetPoint("CENTER")
    petWarn:Hide()
    self.petWarn = petWarn

    -- 9. Multi-Target DoTs Window (wl_multidot, view-only, works in combat!)
    local multi = CreateFrame("Frame", "JimJimHUDWarlockMultiDot", UIParent, C.BACKDROP_TEMPLATE)
    multi:SetSize(276, 48)
    multi:SetPoint("CENTER", UIParent, "CENTER", 320, -100)
    multi:SetClampedToScreen(true)
    if multi.SetBackdrop then
        multi:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        multi:SetBackdropColor(0.04, 0.03, 0.08, 0.84)
        multi:SetBackdropBorderColor(0.56, 0.34, 0.88, 0.90)
    end
    multi.title = multi:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    multi.title:SetPoint("TOPLEFT", 8, -5)
    multi.title:SetText("MULTI-TARGET DoTs")
    multi.title:SetTextColor(THEME.shadowGlow[1], THEME.shadowGlow[2], THEME.shadowGlow[3])
    multi.count = multi:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    multi.count:SetPoint("TOPRIGHT", -8, -5)
    multi.rows = {}
    for i = 1, 16 do
        local r = CreateFrame("Frame", nil, multi)
        r:SetSize(264, 20)
        r:SetPoint("TOPLEFT", 6, -21 - (i - 1) * 21)
        r.bar = CreateFrame("StatusBar", nil, r)
        r.bar:SetSize(134, 16)
        r.bar:SetPoint("LEFT", 18, 0)
        r.bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        r.bar:SetMinMaxValues(0, 1)
        r.barBg = r.bar:CreateTexture(nil, "BACKGROUND")
        r.barBg:SetAllPoints(); r.barBg:SetColorTexture(0, 0, 0, 0.45)
        -- 20% & 35% execute tick markers
        local t20 = r.bar:CreateTexture(nil, "OVERLAY"); t20:SetSize(1, 16); t20:SetPoint("LEFT", r.bar, "LEFT", 134 * 0.20, 0); t20:SetColorTexture(1, 0.8, 0.2, 0.65)
        local t35 = r.bar:CreateTexture(nil, "OVERLAY"); t35:SetSize(1, 16); t35:SetPoint("LEFT", r.bar, "LEFT", 134 * 0.35, 0); t35:SetColorTexture(1, 0.35, 0.2, 0.55)
        r.mk = r:CreateTexture(nil, "OVERLAY"); r.mk:SetSize(14, 14); r.mk:SetPoint("LEFT", 1, 0)
        r.mk:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
        r.name = r.bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.name:SetPoint("LEFT", 3, 0); r.name:SetWidth(94); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
        r.thr = r.bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        r.thr:SetPoint("RIGHT", -2, 0)
        r.dots = {}
        for d = 1, 4 do
            local ic = r:CreateTexture(nil, "ARTWORK")
            ic:SetSize(15, 15); ic:SetPoint("LEFT", 156 + (d - 1) * 17, 0)
            ic:SetTexCoord(0.08, 0.92, 0.08, 0.92); ic:Hide()
            r.dots[d] = ic
        end
        r.dmg = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        r.dmg:SetPoint("RIGHT", -2, 0)
        r:Hide()
        multi.rows[i] = r
    end
    multi:Hide()
    self.multiPanel = multi

    -- 10. Summon Request Queue Panel (wl_summon — OOC SecureHandlerStateTemplate!)
    local sumPanel = CreateFrame("Frame", "JimJimHUDWarlockSummons", UIParent, "SecureHandlerStateTemplate," .. (C.BACKDROP_TEMPLATE or ""))
    sumPanel:SetSize(242, 24)
    sumPanel:SetPoint("CENTER", UIParent, "CENTER", -320, 120)
    sumPanel:SetClampedToScreen(true)
    if sumPanel.SetBackdrop then
        sumPanel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        sumPanel:SetBackdropColor(0.04, 0.03, 0.08, 0.86)
        sumPanel:SetBackdropBorderColor(THEME.fel[1], THEME.fel[2], THEME.fel[3], 0.90)
    end
    if RegisterStateDriver then
        RegisterStateDriver(sumPanel, "visibility", "[combat] hide; show")
    end
    sumPanel.title = sumPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    sumPanel.title:SetPoint("TOPLEFT", 8, -5)
    sumPanel.title:SetText("SUMMON QUEUE")
    sumPanel.title:SetTextColor(THEME.felBright[1], THEME.felBright[2], THEME.felBright[3])

    local closeBtn = CreateFrame("Button", nil, sumPanel)
    closeBtn:SetSize(16, 16); closeBtn:SetPoint("TOPRIGHT", -3, -3)
    local cTxt = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cTxt:SetPoint("CENTER"); cTxt:SetText("x"); cTxt:SetTextColor(1, 0.45, 0.45)
    closeBtn:SetScript("OnClick", function()
        if InCombatLockdown() then return end
        state.summonHidden = true
        WL:RefreshSummonPanel()
    end)

    local minBtn = CreateFrame("Button", nil, sumPanel)
    minBtn:SetSize(16, 16); minBtn:SetPoint("RIGHT", closeBtn, "LEFT", -2, 0)
    local mTxt = minBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    mTxt:SetPoint("CENTER"); mTxt:SetText("_"); mTxt:SetTextColor(0.85, 0.92, 0.85)
    minBtn:SetScript("OnClick", function()
        if InCombatLockdown() then return end
        state.summonMinimized = true
        WL:RefreshSummonPanel()
    end)

    local sumPill = CreateFrame("Button", "JimJimHUDWarlockSummonPill", UIParent, C.BACKDROP_TEMPLATE)
    sumPill:SetSize(112, 22); sumPill:SetPoint("CENTER", UIParent, "CENTER", -320, 120)
    if sumPill.SetBackdrop then
        sumPill:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        sumPill:SetBackdropColor(0.05, 0.08, 0.06, 0.92)
        sumPill:SetBackdropBorderColor(THEME.fel[1], THEME.fel[2], THEME.fel[3], 0.95)
    end
    sumPill.text = sumPill:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    sumPill.text:SetPoint("CENTER"); sumPill.text:SetText("Summons (0)")
    sumPill.text:SetTextColor(THEME.felBright[1], THEME.felBright[2], THEME.felBright[3])
    sumPill:SetScript("OnClick", function()
        if InCombatLockdown() then return end
        state.summonMinimized = false; state.summonHidden = false
        WL:RefreshSummonPanel()
    end)
    sumPill:Hide()
    self.summonPill = sumPill
    sumPanel:Hide()
    sumPanel.rows = {}
    local btnTpl = "SecureActionButtonTemplate" .. (C.BACKDROP_TEMPLATE and ("," .. C.BACKDROP_TEMPLATE) or "")
    for i = 1, 6 do
        local rf = CreateFrame("Frame", nil, sumPanel)
        rf:SetSize(230, 18)
        rf:SetPoint("TOPLEFT", 6, -22 - (i - 1) * 20)
        rf.name = rf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        rf.name:SetPoint("LEFT", 2, 0); rf.name:SetWidth(156); rf.name:SetJustifyH("LEFT"); rf.name:SetWordWrap(false)
        local b = CreateFrame("Button", nil, rf, btnTpl)
        b:SetSize(64, 16); b:SetPoint("RIGHT", 0, 0)
        b:RegisterForClicks("AnyUp", "AnyDown")
        if b.SetBackdrop then
            b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
            b:SetBackdropColor(0.08, 0.16, 0.10, 0.92)
            b:SetBackdropBorderColor(THEME.fel[1], THEME.fel[2], THEME.fel[3], 0.95)
        end
        b.txt = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.txt:SetPoint("CENTER"); b.txt:SetText("Summon")
        rf.btn = b
        rf:Hide()
        sumPanel.rows[i] = rf
    end
    self.summonPanel = sumPanel

    -- 11. Raid Assignments Summary Pill (wl_assign)
    local assign = CreateFrame("Frame", "JimJimHUDWarlockAssign", UIParent, C.BACKDROP_TEMPLATE)
    assign:SetSize(218, 52)
    assign:SetPoint("CENTER", UIParent, "CENTER", -320, -40)
    if assign.SetBackdrop then
        assign:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        assign:SetBackdropColor(0.05, 0.03, 0.09, 0.85)
        assign:SetBackdropBorderColor(0.72, 0.42, 0.96, 0.90)
    end
    assign.text = assign:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    assign.text:SetPoint("TOPLEFT", 8, -8); assign.text:SetJustifyH("LEFT")
    assign:Hide()
    self.assignPanel = assign

    -- 12. Execute Popup Icon (wl_exec — Drain Soul / Shadowburn / Decimation -> Soul Fire)
    local execFrame = CreateFrame("Frame", "JimJimHUDWarlockExecute", UIParent)
    execFrame:SetSize(54, 66)
    execFrame:SetPoint("CENTER", UIParent, "CENTER", 156, 116)

    local eBox = CreateFrame("Frame", nil, execFrame)
    eBox:SetSize(44, 44)
    eBox:SetPoint("TOP", execFrame, "TOP", 0, -2)
    execFrame.box = eBox

    execFrame.glow = eBox:CreateTexture(nil, "BACKGROUND")
    execFrame.glow:SetTexture(HUD.MEDIA_PATH .. "SleekSpark")
    execFrame.glow:SetBlendMode("ADD")
    execFrame.glow:SetSize(84, 84)
    execFrame.glow:SetPoint("CENTER", eBox, "CENTER", 0, 0)
    execFrame.glow:SetAlpha(0)

    execFrame.icon = eBox:CreateTexture(nil, "ARTWORK")
    execFrame.icon:SetPoint("TOPLEFT", 2, -2)
    execFrame.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    execFrame.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    execFrame.icon:SetTexture(EXEC_ICONS["Drain Soul"])

    execFrame.cooldown = CreateFrame("Cooldown", nil, eBox, "CooldownFrameTemplate")
    execFrame.cooldown:SetPoint("TOPLEFT", 2, -2)
    execFrame.cooldown:SetPoint("BOTTOMRIGHT", -2, 2)
    if execFrame.cooldown.SetDrawEdge then execFrame.cooldown:SetDrawEdge(false) end

    execFrame.ring = eBox:CreateTexture(nil, "OVERLAY", nil, 2)
    execFrame.ring:SetTexture(WL_RING)
    execFrame.ring:SetPoint("TOPLEFT", -4, 4)
    execFrame.ring:SetPoint("BOTTOMRIGHT", 4, -4)
    execFrame.ring:SetVertexColor(THEME.felBright[1], THEME.felBright[2], THEME.felBright[3], 0.96)

    execFrame.keyText = eBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    execFrame.keyText:SetPoint("TOPLEFT", 3, -2)
    execFrame.keyText:SetTextColor(1, 0.92, 0.60)
    execFrame.keyText:SetShadowOffset(1, -1); execFrame.keyText:SetShadowColor(0, 0, 0, 1)

    execFrame.num = eBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    execFrame.num:SetPoint("BOTTOMRIGHT", -2, 2)
    execFrame.num:SetShadowOffset(1, -1); execFrame.num:SetShadowColor(0, 0, 0, 1)

    execFrame.label = execFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    execFrame.label:SetPoint("TOP", eBox, "BOTTOM", 0, -3)
    execFrame.label:SetShadowOffset(1, -1); execFrame.label:SetShadowColor(0, 0, 0, 1)
    execFrame.label:SetText("DRAIN SOUL")

    if HUD.AttachIconTooltip then
        HUD:AttachIconTooltip(execFrame, function(self) return self._tipInfo end)
    end
    execFrame:Hide()
    self.execFrame = execFrame

    -- Edit Mode Registration
    if EM then
        local function Reg(id, fr, lbl, dx, dy, tab)
            EM:RegisterElement(id, {
                frame = fr, label = lbl,
                getDefaultPos = function() return dx, dy end,
                settingsTab = tab,
                onEditToggle = function(active)
                    state.editShown = active
                    if active then fr:Show() end
                    WL:RefreshSummonPanel()
                end,
            })
        end
        Reg("wl_shards",    shardFrame, "Soul Shards",          -148, -118, "wl_shards")
        Reg("wl_dots",      dotsFrame,  "Warlock Target DoTs",     0,  146, "wl_dots")
        Reg("wl_procs",     procFrame,  "Warlock Procs",           0,   96, "wl_dots")
        Reg("wl_exec",      execFrame,  "Execute Alert",         156,  116, "wl_dots")
        Reg("wl_cooldowns", cdFrame,    "Warlock Cooldowns",       0, -172, "wl_core")
        Reg("wl_pet",       petWarn,    "Pet Warning",             0, -110, "wl_shards")
        Reg("wl_multidot",  multi,      "Multi-Target DoTs",     320, -100, "wl_multi")
        Reg("wl_summon",    sumPanel,   "Summon Queue",         -320,  120, "wl_summon")
        Reg("wl_assign",    assign,     "Raid Assignments",     -320,  -40, "wl_summon")
    end

    -- Events (ZERO CLEU!)
    local ev = CreateFrame("Frame")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_UPDATE", "player")
    ev:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
    ev:RegisterUnitEvent("UNIT_AURA", "player")
    ev:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
    ev:RegisterUnitEvent("UNIT_HEALTH", "pet")
    ev:RegisterUnitEvent("UNIT_HEALTH", "target")
    ev:RegisterEvent("UNIT_PET")
    ev:RegisterEvent("BAG_UPDATE_DELAYED")
    ev:RegisterEvent("PLAYER_TARGET_CHANGED")
    ev:RegisterEvent("CHAT_MSG_PARTY")
    ev:RegisterEvent("CHAT_MSG_PARTY_LEADER")
    ev:RegisterEvent("CHAT_MSG_RAID")
    ev:RegisterEvent("CHAT_MSG_RAID_LEADER")
    ev:RegisterEvent("CHAT_MSG_INSTANCE_CHAT")
    ev:RegisterEvent("CHAT_MSG_INSTANCE_CHAT_LEADER")
    ev:RegisterEvent("CHAT_MSG_WHISPER")
    ev:RegisterEvent("CHAT_MSG_ADDON")

    ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
        if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
            local isCh = event:find("CHANNEL") ~= nil
            local fn = isCh and UnitChannelInfo or UnitCastingInfo
            if fn then
                local ok, nm, _, _, sMS, eMS = pcall(fn, "player")
                if ok and not C.IsSecret(sMS) and not C.IsSecret(eMS) then
                    local s = C.SafeNumber(sMS); local e = C.SafeNumber(eMS)
                    if s and e and e > s then
                        state.casting = true; state.castIsChannel = isCh
                        state.castStart = s / 1000; state.castEnd = e / 1000
                        state.castName = C.SafeString(nm) or ""
                        local ln = state.castName:lower()
                        state.castSchool = (ln:find("immolate") or ln:find("rain") or ln:find("soul fire") or ln:find("searing") or ln:find("conflag")) and "fire" or "shadow"
                        state.castTicks = isCh and (CHANNEL_TICKS[state.castName] or (C.SafeNumber(arg3) and CHANNEL_TICKS[CHANNEL_IDS[C.SafeNumber(arg3)] or ""])) or nil
                        HUD:SetCasting(true)
                    end
                end
            end
        elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_CHANNEL_STOP" then
            state.casting = false; state.castTicks = nil
            HUD:SetCasting(false)
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" and arg1 == "player" then
            local sid = C.SafeNumber(arg3)
            if sid then
                local ef = EFFECT_BY_ID[sid]
                if ef then
                    if ef.group == "CC" then
                        TriggerFelSurge(ef.color, "BOTH", 0.9)
                        if HUD.RunReport then HUD.RunReport:RecordMetric("fearBanishCast", 1) end
                    else
                        if HUD.RunReport then HUD.RunReport:RecordMetric("dotsCast", 1) end
                    end
                elseif sid == 6201 or sid == 6202 or sid == 5699 or sid == 11729 or sid == 11730 or sid == 693 or sid == 20752 or sid == 20755 or sid == 20756 or sid == 20757 then
                    if HUD.RunReport then HUD.RunReport:RecordMetric("stonesCreated", 1) end
                    TriggerFelSurge(THEME.fel, "BOTH", 1.0)
                elseif sid == 698 then
                    if HUD.RunReport then HUD.RunReport:RecordMetric("summonsDone", 1) end
                end
            end
            HUD:WakeUpdate()
        elseif event == "BAG_UPDATE_DELAYED" then
            RefreshShardsAndStones()
        elseif event == "CHAT_MSG_ADDON" then
            if C.SafeString(arg1) == ADDON_PREFIX then
                local payload = C.SafeString(arg2)
                if payload then
                    local curse, cc, ss = payload:match("^ASSIGN|([^|]*)|([^|]*)|([^|]*)$")
                    if curse then
                        local ch = GetCharDB()
                        ch.assignCurse = curse ~= "" and curse or "NONE"
                        ch.assignCC = cc ~= "" and cc or "NONE"
                        ch.assignSS = ss or ""
                        HUD:WakeUpdate()
                    end
                end
            end
        elseif event:find("^CHAT_MSG_") then
            local db = GetDB()
            if db.showSummonQueue and KeywordMatch(C.SafeString(arg1)) then
                local sender = C.SafeString(arg2)
                local mem = FindGroupMemberBySender(sender)
                if mem and not state.summonByGUID[mem.guid] then
                    local ent = { guid = mem.guid, name = mem.name, unit = mem.unit, requestedAt = GetTime(), pending = false }
                    state.summonByGUID[mem.guid] = ent
                    state.summonQueue[#state.summonQueue + 1] = ent
                    WL:RefreshSummonPanel()
                end
            end
        else
            HUD:WakeUpdate()
        end
    end)

    self:ApplyLayout()
    self:RefreshSummonPanel()
end

-- =========================================================================
-- Layout & Update Loop
-- =========================================================================
function WL:SyncArtTextures(force)
    if not self.artLeft or not self.root then return end
    local style = ResolveArtStyle()
    if force or style ~= state.activeArtStyle then
        state.activeArtStyle = style
        if style == "succubus" then
            self.artLeft:SetTexture(HUD.MEDIA_PATH .. "Warlock\\WarlockSuccubusLeft")
            self.artRight:SetTexture(HUD.MEDIA_PATH .. "Warlock\\WarlockSuccubusRight")
            self.surgeLeft:SetTexture(HUD.MEDIA_PATH .. "Warlock\\WarlockSuccubusSurgeLeft")
            self.surgeRight:SetTexture(HUD.MEDIA_PATH .. "Warlock\\WarlockSuccubusSurgeRight")
        else
            self.artLeft:SetTexture(HUD.MEDIA_PATH .. "Warlock\\WarlockFelLeft")
            self.artRight:SetTexture(HUD.MEDIA_PATH .. "Warlock\\WarlockFelRight")
            self.surgeLeft:SetTexture(HUD.MEDIA_PATH .. "Warlock\\WarlockSurgeLeft")
            self.surgeRight:SetTexture(HUD.MEDIA_PATH .. "Warlock\\WarlockSurgeRight")
        end
        local aw, ah, off = GetArtGeometry(style, JimJimHUDDB.arcRadius or 155)
        self.artLeft:SetSize(aw, ah); self.artLeft:ClearAllPoints(); self.artLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
        self.artRight:SetSize(aw, ah); self.artRight:ClearAllPoints(); self.artRight:SetPoint("LEFT", self.root, "CENTER", off, 0)
        self.surgeLeft:SetSize(aw, ah); self.surgeLeft:ClearAllPoints(); self.surgeLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
        self.surgeRight:SetSize(aw, ah); self.surgeRight:ClearAllPoints(); self.surgeRight:SetPoint("LEFT", self.root, "CENTER", off, 0)
    end
end

function WL:ApplyLayout()
    if not self.root then return end
    local db = GetDB()
    local R = JimJimHUDDB.arcRadius or 155
    local showArt = (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false)
    self.artLeft:SetShown(showArt); self.artRight:SetShown(showArt)
    self.surgeLeft:SetShown(showArt); self.surgeRight:SetShown(showArt)
    if showArt then
        self:SyncArtTextures(true)
    end
    self.manaArc:SetGeometry(R, 15); self.manaArc:SetShown(db.showManaArc ~= false)
    self.castArc:SetGeometry(R, 15); self.castArc:SetShown(db.showCastArc ~= false)
    self.racialArc:SetGeometry(math.max(96, R - 19), 5)
    self.shardFrame:SetShown(db.showShards ~= false)
    self.dotsFrame:SetShown(db.showDotsRow ~= false)
    self.procFrame:SetShown(db.showProcsRow ~= false)
    self.cdFrame:SetShown(db.showCooldowns ~= false)
    if self.execFrame then
        self.execFrame:SetScale((db.execScale or 100) / 100)
        if db.showExecute == false and not state.editShown then
            self.execFrame:Hide()
        end
    end
    self:RefreshSummonPanel()
end

function WL:IsIdle()
    if state.casting or state.editShown or state.multiPreview or state.summonPreview or state.assignPreview or state.execPreview or state.execActive then return false end
    if next(state.activeProcs) ~= nil or next(state.multiTargets) ~= nil then return false end
    if (GetTime() - (state.surgeStart or 0)) < (state.surgeDur or 0) then return false end
    return true
end

function WL:OnUpdate(elapsed)
    if not self.root then return end
    local db = GetDB()
    local now = GetTime()

    SyncPlayerAndPet()
    state.scanTimer = state.scanTimer + elapsed
    if state.scanTimer >= 0.35 then
        state.scanTimer = 0
        ScanMultiTargets()
        self:RefreshSummonPanel()
    end

    -- Run Report uptimes
    if HUD.inCombat and HUD.RunReport then
        if state.targetDots.CORRUPTION then HUD.RunReport:AddUptime("corruptionUp", elapsed) end
        if state.targetDots.IMMOLATE then HUD.RunReport:AddUptime("immolateUp", elapsed) end
        if state.targetDots.BANE then HUD.RunReport:AddUptime("baneUp", elapsed) end
    end

    -- 1. Left Mana Arc (secret-safe!)
    if db.showManaArc ~= false and UnitPower and UnitPowerMax then
        local rawCur, rawMax = UnitPower("player", 0), UnitPowerMax("player", 0)
        if C.IsSecret(rawCur) or C.IsSecret(rawMax) then
            state.manaSecret = true
            self.manaArc:SetNativeSecretValue(rawCur, rawMax, THEME.shadow[1], THEME.shadow[2], THEME.shadow[3])
            pcall(self.manaArc.valueText.SetFormattedText, self.manaArc.valueText, "%d", rawCur)
            self.manaArc.labelText:SetText("MANA")
        else
            state.manaSecret = false
            local cur = C.SafeNumber(rawCur) or 0
            local mx = math.max(1, C.SafeNumber(rawMax) or 1)
            state.manaPct = (cur / mx) * 100
            self.manaArc:SetValue(cur / mx)
            self.manaArc.valueText:SetText(string.format("%d%%", math.floor(state.manaPct + 0.5)))
            self.manaArc.labelText:SetText("MANA")
        end
    end

    -- 2. Right Cast / Channel Bar + Tick Markers
    if db.showCastArc ~= false then
        if state.casting and state.castEnd > now then
            local dur = math.max(0.1, state.castEnd - state.castStart)
            local pct = state.castIsChannel and ((state.castEnd - now) / dur) or ((now - state.castStart) / dur)
            local col = (state.castSchool == "fire") and THEME.fire or THEME.fel
            self.castArc:SetColor(col[1], col[2], col[3])
            self.castArc:SetValue(pct)
            self.castArc.valueText:SetText(string.format("%.1f", math.max(0, state.castEnd - now)))
            self.castArc.labelText:SetText(state.castName:sub(1, 14):upper())
            local R = JimJimHUDDB.arcRadius or 155
            for i = 1, 4 do
                local tk = self.channelTicks[i]
                local pos = state.castTicks and state.castTicks[i]
                if pos then
                    local rad = self.castArc.AngleForT(pos)
                    tk:ClearAllPoints()
                    tk:SetPoint("CENTER", self.castArc, "CENTER", R * math.cos(rad), R * math.sin(rad))
                    tk:SetRotation(rad)
                    tk:Show()
                else
                    tk:Hide()
                end
            end
        else
            state.casting = false
            self.castArc:SetValue(0)
            self.castArc.valueText:SetText("")
            self.castArc.labelText:SetText("")
            for i = 1, 4 do self.channelTicks[i]:Hide() end
        end
    end

    -- 3. Soul Shard Counter Pill
    if db.showShards ~= false then
        local c = state.shardCount
        local low = c <= (db.shardLow or 5)
        local high = (c >= (db.shardHigh or 24)) or (db.shardWarnOverflow and state.shardOverflow)
        self.shardFrame.text:SetText(high and ("|cffffcc33" .. c .. "!|r") or (low and ("|cffff5555" .. c .. "|r") or tostring(c)))
        if self.shardFrame.SetBackdropBorderColor then
            local bc = low and THEME.danger or (high and THEME.warn or THEME.shadow)
            self.shardFrame:SetBackdropBorderColor(bc[1], bc[2], bc[3], 0.95)
        end
    end

    -- 4. Target DoTs Row
    if db.showDotsRow ~= false then
        for i, grp in ipairs(DOT_SLOTS) do
            local tile = self.dotsFrame.tiles[i]
            local d = state.targetDots[grp]
            if d then
                tile.icon:SetTexture(d.icon)
                local col = d.assignedMismatch and THEME.danger or d.color
                tile.ring:SetVertexColor(col[1], col[2], col[3])
                tile.glow:SetVertexColor(col[1], col[2], col[3])
                tile.glow:SetAlpha(d.assignedMismatch and (0.55 + 0.35 * math.sin(now * 9)) or 0)
                tile.num:SetText(d.expires > now and FormatShort(d.expires - now) or "")
                tile.icon:SetDesaturated(false)
                tile._tipInfo = { spellName = d.name, title = d.name or grp, desc = d.assignedMismatch and "Wrong Curse/Bane vs raid assignment!" or "Active DoT on target" }
                tile:Show()
            else
                tile:Hide()
            end
        end
    end

    -- 5. Procs Row
    if db.showProcsRow ~= false then
        local idx = 0
        for _, pd in ipairs(PROCS_DEFS) do
            local ap = state.activeProcs[pd.key]
            if ap and idx < 6 then
                idx = idx + 1
                local tile = self.procFrame.tiles[idx]
                tile.icon:SetTexture(ap.icon)
                tile.ring:SetVertexColor(ap.color[1], ap.color[2], ap.color[3])
                tile.glow:SetVertexColor(ap.color[1], ap.color[2], ap.color[3])
                tile.glow:SetAlpha(0.45 + 0.25 * math.sin(now * 7))
                tile.num:SetText(ap.expires > now and FormatShort(ap.expires - now) or "")
                tile:Show()
            end
        end
        for j = idx + 1, 6 do self.procFrame.tiles[j]:Hide() end
    end

    -- 6. Cooldowns Row
    if db.showCooldowns ~= false then
        local idx = 0
        for _, def in ipairs(state.knownCDs) do
            if idx < 8 then
                local onCD, rem = C.ApplySpellCooldown(nil, nil, def.name)
                local show = (not db.cdOnlyOnCooldown) or (onCD == true)
                if show then
                    idx = idx + 1
                    local tile = self.cdFrame.tiles[idx]
                    tile.icon:SetTexture(def.icon)
                    tile.ring:SetVertexColor(onCD and 0.45 or def.color[1], onCD and 0.45 or def.color[2], onCD and 0.55 or def.color[3])
                    tile.icon:SetDesaturated(onCD == true)
                    tile.num:SetText((rem and rem > 0.1) and FormatShort(rem) or "")
                    tile.keyText:SetText((db.showKeybinds ~= false) and C.FindSpellKeybind(def.name) or "")
                    tile:Show()
                end
            end
        end
        for j = idx + 1, 8 do self.cdFrame.tiles[j]:Hide() end
    end

    -- 7. Pet Health / Missing Demon Warning
    if db.showPetWarn then
        if state.petAlive and state.petHpPct <= (db.petWarnHpPct or 35) then
            self.petWarn.text:SetText(string.format("|cffff5555PET LOW: %d%%!|r", math.floor(state.petHpPct + 0.5)))
            self.petWarn:Show()
            if not state.petWarned then
                state.petWarned = true
                if HUD.RunReport then HUD.RunReport:RecordMetric("petHealthWarns", 1) end
            end
        elseif (not state.petAlive) and (not state.sacrificeActive) and HUD.inCombat then
            self.petWarn.text:SetText("|cffff9944DEMON MISSING!|r")
            self.petWarn:Show()
        else
            state.petWarned = false
            if not state.editShown then self.petWarn:Hide() end
        end
    else
        self.petWarn:Hide()
    end

    -- 8. Multi-Target DoTs Window
    if db.showMultiDot then
        local rows = {}
        for _, rec in pairs(state.multiTargets) do rows[#rows + 1] = rec end
        if #rows == 0 and (state.multiPreview or state.editShown) then
            rows = {
                { name = "Felguard Captain", hp = 4200, hpMax = 10000, marker = 8, threat = 2, dots = { CORRUPTION = { icon = EFFECTS[1].icon, expires = now + 12, estDps = 75 }, IMMOLATE = { icon = EFFECTS[2].icon, expires = now + 8, estDps = 62 } } },
                { name = "Shadow Cultist",   hp = 900,  hpMax = 5000,  marker = 7, threat = 0, dots = { CORRUPTION = { icon = EFFECTS[1].icon, expires = now + 15, estDps = 75 } } },
            }
        end
        if #rows > 0 then
            table.sort(rows, function(a, b) return (a.name or "") < (b.name or "") end)
            local shown = math.min(16, #rows)
            self.multiPanel.count:SetText(tostring(#rows))
            for i = 1, 16 do
                local rf = self.multiPanel.rows[i]
                local d = rows[i]
                if d then
                    local pct = (d.hp and d.hpMax and d.hpMax > 0) and (d.hp / d.hpMax) or 1
                    rf.bar:SetValue(pct)
                    rf.bar:SetStatusBarColor(pct <= 0.20 and 0.95 or 0.62, pct <= 0.20 and 0.24 or 0.26, pct <= 0.20 and 0.24 or 0.85, 0.88)
                    if db.multiDotMarkers and d.marker then
                        SetRaidTargetIconTexture(rf.mk, d.marker); rf.mk:Show()
                    else
                        rf.mk:Hide()
                    end
                    rf.name:SetText(d.name or "?")
                    if db.multiDotThreat and d.threat then
                        rf.thr:SetText(d.threat >= 3 and "|cffff4444HI|r" or (d.threat >= 1 and "|cffffcc44MD|r" or "|cff44dd66LO|r"))
                    else
                        rf.thr:SetText("")
                    end
                    local di = 0; local estTotal = 0
                    for _, dt in pairs(d.dots or {}) do
                        if dt.expires > now then
                            di = di + 1
                            if di <= 4 then rf.dots[di]:SetTexture(dt.icon); rf.dots[di]:Show() end
                            estTotal = estTotal + ((dt.estDps or 0) * (dt.expires - now))
                        end
                    end
                    for k = di + 1, 4 do rf.dots[k]:Hide() end
                    if db.multiDotShowDmg and estTotal > 0 then
                        local kill = (d.hp and d.hp > 0 and estTotal >= d.hp)
                        rf.dmg:SetText(kill and "|cff4ade80KILL|r" or string.format("%.0f", estTotal))
                    else
                        rf.dmg:SetText("")
                    end
                    rf:Show()
                else
                    rf:Hide()
                end
            end
            self.multiPanel:SetHeight(24 + shown * 21 + 4)
            self.multiPanel:Show()
        else
            self.multiPanel:Hide()
        end
    else
        self.multiPanel:Hide()
    end

    -- 9. Raid Assignments Pill
    if db.showAssignments or state.assignPreview or state.editShown then
        local ch = GetCharDB()
        self.assignPanel.text:SetText(string.format("|cffc084fcCurse:|r %s\n|cff4ade80CC:|r %s  |cffffd24cSS:|r %s",
            ch.assignCurse or "NONE", ch.assignCC or "NONE", (ch.assignSS ~= "" and ch.assignSS) or "-"))
        self.assignPanel:Show()
    else
        self.assignPanel:Hide()
    end

    -- 9b. Execute Popup (Drain Soul / Shadowburn / Decimation -> Soul Fire, secret-safe in combat)
    if self.execFrame then
        local decProc = state.activeProcs["decimation"]
        local previewing = state.execPreview or state.editShown or HUD.testMode
        if db.showExecute == false and not state.editShown then
            self.execFrame:Hide()
            self.execFrame:SetAlpha(1)
            state.execActive = false
            state.prevExec = false
        else
            local spName, spLabel, spCol, forcedByProc = ResolveExecuteSpell(db, decProc)
            if previewing and not spName then
                spName, spLabel, spCol, forcedByProc = "Drain Soul", "DRAIN SOUL", THEME.felBright, false
            end

            local showExec, secretAlpha, plainInExec = false, nil, false
            if previewing then
                showExec = true
            elseif spName then
                local hasTarget = UnitExists and UnitExists("target")
                    and UnitCanAttack and C.SafeBool(UnitCanAttack("player", "target")) == true
                    and not (UnitIsDeadOrGhost and C.SafeBool(UnitIsDeadOrGhost("target")) == true)
                if forcedByProc and (hasTarget or HUD.inCombat) then
                    showExec = true
                    plainInExec = true
                elseif hasTarget then
                    local thresh = db.execHpPct or 20
                    local hpPct = C.GetTargetHealthPct()
                    if hpPct ~= nil then
                        plainInExec = (hpPct <= thresh)
                        showExec = plainInExec
                    elseif UnitHealthPercent then
                        if state.execCurveAt ~= thresh then
                            state.execCurveAt = thresh
                            state.execCurve = BuildStepCurve(0, 1, thresh / 100, 0, 1, 0)
                        end
                        if state.execCurve then
                            local okE, val = pcall(UnitHealthPercent, "target", true, state.execCurve)
                            if okE and val ~= nil then
                                showExec = true
                                secretAlpha = val
                            end
                        end
                    end
                end
            end

            if showExec and spName then
                local onCD, rem = C.ApplySpellCooldown(self.execFrame.cooldown, nil, spName)
                if (not previewing) and (not forcedByProc) and db.execHideOnCD and onCD == true then
                    showExec = false
                else
                    local kInfo = C.IsSpellKnownByName(spName)
                    local tex = (kInfo and kInfo.icon) or EXEC_ICONS[spName] or EXEC_ICONS["Drain Soul"]
                    self.execFrame.icon:SetTexture(tex)
                    self.execFrame.ring:SetVertexColor(spCol[1], spCol[2], spCol[3], 0.96)
                    self.execFrame.label:SetText(spLabel)
                    self.execFrame.label:SetTextColor(spCol[1], spCol[2], spCol[3])
                    self.execFrame.keyText:SetText((db.showKeybinds ~= false) and C.FindSpellKeybind(spName) or "")
                    if forcedByProc and decProc and decProc.expires > now then
                        self.execFrame.num:SetText(FormatShort(decProc.expires - now))
                    elseif rem and rem > 0.1 then
                        self.execFrame.num:SetText(FormatShort(rem))
                    else
                        self.execFrame.num:SetText("")
                    end

                    local inRange = true
                    if not previewing then
                        inRange = C.IsSpellInRange(spName, "target")
                    end
                    local _, noMana = C.IsSpellUsable(spName)
                    local dim = (not previewing) and ((inRange == false) or (noMana == true))
                    self.execFrame.icon:SetDesaturated(dim)
                    self.execFrame.icon:SetAlpha(dim and 0.48 or 1.0)

                    if db.execGlow ~= false and not dim then
                        self.execFrame.glow:SetVertexColor(spCol[1], spCol[2], spCol[3])
                        self.execFrame.glow:SetAlpha(0.55 + 0.35 * math.sin(now * 8.5))
                    else
                        self.execFrame.glow:SetAlpha(0)
                    end

                    self.execFrame._tipInfo = {
                        spellName = spName,
                        title = spLabel,
                        desc = forcedByProc and "Decimation active! Cast Soul Fire."
                            or string.format("Target <= %d%% HP — Execute!", db.execHpPct or 20),
                    }

                    self.execFrame:Show()
                    if secretAlpha ~= nil then
                        pcall(self.execFrame.SetAlpha, self.execFrame, secretAlpha)
                    else
                        self.execFrame:SetAlpha(1)
                    end

                    if plainInExec and not state.prevExec and not previewing then
                        TriggerFelSurge(spCol, "RIGHT", 0.95)
                        if db.execSound then
                            C.PlayAlertSound((SOUNDKIT and SOUNDKIT.ALARM_CLOCK_WARNING_3) or 8959)
                        end
                    end
                end
            end

            if not showExec then
                self.execFrame:Hide()
                self.execFrame:SetAlpha(1)
            end
            state.execActive = (showExec == true)
            state.prevExec = (plainInExec == true)
        end
    end

    -- 10. Living Nemesis Horns / Mirrored Succubus Artwork + Additive Surge!
    if (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false) then
        self:SyncArtTextures(false)
        local aw, ah, off, sc = GetArtGeometry(state.activeArtStyle or "nemesis", JimJimHUDDB.arcRadius or 155)
        local dAlpha = (JimJimHUDDB and JimJimHUDDB.designAlpha) or 0.90
        state.pulsePhase = state.pulsePhase + elapsed * 2.8
        local breathe = 0.5 + 0.5 * math.sin(state.pulsePhase * 0.75)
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
            local a = (1.0 - p) * 0.94 * dAlpha
            local pc = state.surgeColor
            if state.surgeSide == "LEFT" or state.surgeSide == "BOTH" then
                self.surgeLeft:SetSize(aw * exp, ah * exp); self.surgeLeft:ClearAllPoints(); self.surgeLeft:SetPoint("RIGHT", self.root, "CENTER", -off - drift, 0)
                self.surgeLeft:SetVertexColor(pc[1], pc[2], pc[3]); self.surgeLeft:SetAlpha(a)
            else self.surgeLeft:SetAlpha(0) end
            if state.surgeSide == "RIGHT" or state.surgeSide == "BOTH" then
                self.surgeRight:SetSize(aw * exp, ah * exp); self.surgeRight:ClearAllPoints(); self.surgeRight:SetPoint("LEFT", self.root, "CENTER", off + drift, 0)
                self.surgeRight:SetVertexColor(pc[1], pc[2], pc[3]); self.surgeRight:SetAlpha(a)
            else self.surgeRight:SetAlpha(0) end
        else
            self.surgeLeft:SetAlpha(0); self.surgeRight:SetAlpha(0)
        end
    end
end

function WL:UpdateTestMode(t, elapsed)
    if (t % 2.8) < elapsed then
        local cols = (state.activeArtStyle == "succubus")
            and { { 0.88, 0.27, 0.58 }, THEME.shadowGlow, THEME.fel }
            or { THEME.fel, THEME.shadowGlow, THEME.fire }
        TriggerFelSurge(cols[(math.floor(t / 2.8) % 3) + 1], "BOTH", 1.05)
    end
    self:OnUpdate(elapsed)
end

-- =========================================================================
-- Module Contract Hooks
-- =========================================================================
function WL:GetLevelingFallbackSpec() return "Affliction" end

function WL:GetRequiredTrackedBuffs()
    local req = {}
    if C.HasTalentByName("Nightfall") then req[#req + 1] = "Shadow Trance" end
    if C.HasTalentByName("Decimation") or C.IsSpellIDKnown(440870) then req[#req + 1] = "Decimation" end
    if C.HasTalentByName("Soul Harvest") then req[#req + 1] = "Soul Harvest" end
    return req
end

function WL:BuildReadyCheckRows(byID, byName, hidden, expMin)
    local db = GetDB()
    local rows = {}
    -- Demon Armor / Skin
    rows[#rows + 1] = {
        label = "Demon Armor / Skin",
        state = state.armorUp and "ready" or (hidden and "unknown" or "missing"),
        detail = state.armorUp and "Active" or "Cast Demon Armor",
        icon = 136147, required = true,
    }
    -- Soul Shards
    local lowSh = state.shardCount <= (db.shardLow or 5)
    rows[#rows + 1] = {
        label = "Soul Shards",
        state = lowSh and "missing" or "ready",
        detail = string.format("x%d (reserve %d)", state.shardCount, db.shardLow or 5),
        icon = 134075, required = true,
    }
    -- Active Demon or Demonic Sacrifice
    local demonOK = state.petAlive or state.sacrificeActive
    rows[#rows + 1] = {
        label = "Demon / Sacrifice",
        state = demonOK and "ready" or "missing",
        detail = state.sacrificeActive and (state.sacrificeName or "Sacrifice active") or (state.petAlive and "Demon active" or "Summon or Sacrifice"),
        icon = 136172, required = true,
    }
    -- Pet Health
    if state.petAlive then
        rows[#rows + 1] = {
            label = "Pet Health",
            state = state.petHpPct > 35 and "ready" or "missing",
            detail = string.format("%d%%", math.floor(state.petHpPct + 0.5)),
            icon = 132886, required = true,
        }
    end
    -- Healthstone & Soulstone
    rows[#rows + 1] = {
        label = "Healthstone",
        state = state.hasHS > 0 and "ready" or "missing",
        detail = state.hasHS > 0 and ("x" .. state.hasHS) or "Create Healthstone",
        icon = "Interface\\Icons\\INV_Stone_04", required = true,
    }
    rows[#rows + 1] = {
        label = "Soulstone",
        state = (state.hasSS > 0 and state.ssReady) and "ready" or (state.hasSS > 0 and "expiring" or "missing"),
        detail = state.hasSS > 0 and (state.ssReady and "Ready" or "On cooldown") or "Create Soulstone",
        icon = 136210, required = true,
    }
    return rows
end

function WL:BuildRunReportRows(summary)
    local m = summary.metrics
    local ct = math.max(1, m.combatTime or 1)
    local cPct = math.min(100, math.floor((m.corruptionUp or 0) / ct * 100 + 0.5))
    local iPct = math.min(100, math.floor((m.immolateUp or 0) / ct * 100 + 0.5))
    local bPct = math.min(100, math.floor((m.baneUp or 0) / ct * 100 + 0.5))
    local procs = (m.nightfallProcs or 0) + (m.decimationProcs or 0) + (m.soulHarvestProcs or 0) + (m.shadowAndFlameProcs or 0)
    return {
        { label = "Corruption uptime",  pct = cPct, valueText = cPct .. "%", note = "" },
        { label = "Immolate uptime",    pct = iPct, valueText = iPct .. "%", note = "" },
        { label = "Bane uptime",        pct = bPct, valueText = bPct .. "%", note = "" },
        { label = "DoTs cast",          pct = math.min(100, (m.dotsCast or 0) * 2), valueText = tostring(m.dotsCast or 0), note = "" },
        { label = "Key talent procs",   pct = math.min(100, procs * 3), valueText = tostring(procs), note = string.format("NF:%d Dec:%d SH:%d S&F:%d", m.nightfallProcs or 0, m.decimationProcs or 0, m.soulHarvestProcs or 0, m.shadowAndFlameProcs or 0) },
        { label = "Stones & Summons",   pct = math.min(100, ((m.stonesCreated or 0) + (m.summonsDone or 0)) * 12), valueText = string.format("%d / %d", m.stonesCreated or 0, m.summonsDone or 0), note = "Created / Summoned" },
    }
end

function WL:OnSpecChanged() state.spec = SD.GetEffectiveSpec(); RefreshKnownSpells(); self:ApplyLayout() end
function WL:OnSpellsOrTalentsChanged() state.spec = SD.GetEffectiveSpec(); RefreshKnownSpells(); RefreshShardsAndStones(); self:ApplyLayout() end
function WL:OnCombatChanged(inCombat) if not inCombat then self:RefreshSummonPanel() end end
function WL:OnTestModeChanged(on) if not on then state.multiPreview = false; state.summonPreview = false; state.assignPreview = false; state.execPreview = false end end

function WL:HandleSlashCommand(cmd, arg)
    arg = (arg or ""):lower()
    local db = GetDB()
    if cmd == "shards" then
        if arg == "clean" then self:CleanExcessShards() else HUD:Print(string.format("Soul Shards: %d (overflow=%s)", state.shardCount, tostring(state.shardOverflow))) end
        return true
    elseif cmd == "multi" then
        if arg == "test" then state.multiPreview = not state.multiPreview else db.showMultiDot = not db.showMultiDot end
        HUD:WakeUpdate(); return true
    elseif cmd == "summon" then
        if arg == "test" then state.summonPreview = not state.summonPreview
        elseif arg == "clear" then wipe(state.summonQueue); wipe(state.summonByGUID) end
        self:RefreshSummonPanel(); return true
    elseif cmd == "assign" then
        if arg == "test" then state.assignPreview = not state.assignPreview else db.showAssignments = not db.showAssignments end
        HUD:WakeUpdate(); return true
    elseif cmd == "exec" or cmd == "execute" then
        if arg == "test" then state.execPreview = not state.execPreview else db.showExecute = not db.showExecute; self:ApplyLayout() end
        HUD:WakeUpdate(); return true
    end
    return false
end

function WL:AnnounceAssignments()
    local ch = GetCharDB()
    local msg = string.format("JimJimHUD Warlock: Curse=%s | CC=%s | Soulstone=%s", ch.assignCurse or "NONE", ch.assignCC or "NONE", (ch.assignSS ~= "" and ch.assignSS) or "-")
    local chan = (IsInRaid and C.SafeBool(IsInRaid())) and "RAID" or (IsInGroup and C.SafeBool(IsInGroup())) and "PARTY" or nil
    if chan then
        if SendChatMessage then pcall(SendChatMessage, msg, chan) end
        if C_ChatInfo and C_ChatInfo.SendAddonMessage then
            pcall(C_ChatInfo.SendAddonMessage, ADDON_PREFIX, string.format("ASSIGN|%s|%s|%s", ch.assignCurse or "", ch.assignCC or "", ch.assignSS or ""), chan)
        end
    else
        HUD:Print(msg)
    end
end

-- =========================================================================
-- 5 Dynamic Warlock Sidebar Tabs
-- =========================================================================
function WL:BuildSidebarTabs(O)
    local db = GetDB()
    local ch = GetCharDB()

    O.AddTab("wl_core", "Warlock HUD", "Interface\\Icons\\Spell_Shadow_Possession", function(p)
        O.CreateSectionHeader(p, "Arcs, Artwork & Cooldowns", 0, -4, 452)
        O.CreateToggle(p, "Left Mana Arc", "Secret-safe curved Mana gauge.", 0, -26, 214, function() return db.showManaArc end, function(v) db.showManaArc = v; WL:ApplyLayout() end)
        O.CreateToggle(p, "Right Cast/Channel Arc", "With gold Drain/Wrack/RoF tick marks.", 234, -26, 214, function() return db.showCastArc end, function(v) db.showCastArc = v; WL:ApplyLayout() end)
        O.CreateToggle(p, "Nemesis & Succubus art", "Hand-painted T2 Nemesis horns or Succubus.", 0, -54, 214, function() return db.showClassArt end, function(v) db.showClassArt = v; WL:ApplyLayout() end)
        O.CreateToggle(p, "Cooldown row", "Warlock CDs with live keybinds.", 234, -54, 214, function() return db.showCooldowns end, function(v) db.showCooldowns = v; WL:ApplyLayout() end)
        O.CreateToggle(p, "Only on cooldown", "Hide ready cooldown tiles.", 0, -82, 214, function() return db.cdOnlyOnCooldown end, function(v) db.cdOnlyOnCooldown = v end)
        O.CreateToggle(p, "Show keybinds", "Action bar / macro keybind text.", 234, -82, 214, function() return db.showKeybinds end, function(v) db.showKeybinds = v end)
        O.CreateDropdown(p, "Artwork style", "Pick T2 Nemesis Horns, Mirrored Succubus, or Auto.", 0, -114, 214,
            { { value = "nemesis", label = "Nemesis Horns (T2)" }, { value = "succubus", label = "Mirrored Succubus" }, { value = "auto", label = "Auto (Succubus pet)" } },
            function() return db.artStyle or "nemesis" end, function(v) db.artStyle = v; WL:ApplyLayout(); HUD:WakeUpdate() end)
        O.CreateActionButton(p, "Test Fel Surge", 234, -114, 140, 24, function()
            local col = (state.activeArtStyle == "succubus") and { 0.88, 0.27, 0.58 } or THEME.felBright
            TriggerFelSurge(col, "BOTH", 1.15)
        end)
    end)

    O.AddTab("wl_dots", "DoTs & Procs", "Interface\\Icons\\Spell_Shadow_AbominationExplosion", function(p)
        O.CreateSectionHeader(p, "Target DoTs & Forever Procs", 0, -4, 452)
        O.CreateToggle(p, "Show target DoTs", "Corruption, Immolate, Siphon, Bane, Curse.", 0, -26, 214, function() return db.showDotsRow end, function(v) db.showDotsRow = v; WL:ApplyLayout() end)
        O.CreateToggle(p, "Show Forever procs", "Nightfall, Decimation, Soul Harvest, S&F.", 234, -26, 214, function() return db.showProcsRow end, function(v) db.showProcsRow = v; WL:ApplyLayout() end)

        O.CreateSectionHeader(p, "Execute Popup (Drain Soul / Shadowburn / Decimation)", 0, -68, 452)
        O.CreateToggle(p, "Enable Execute popup", "Pops up on low-HP targets (secret-safe in combat).", 0, -90, 214, function() return db.showExecute end, function(v) db.showExecute = v; WL:ApplyLayout(); HUD:WakeUpdate() end)
        O.CreateToggle(p, "Decimation -> Soul Fire", "Pops up Soul Fire whenever Decimation procs.", 234, -90, 214, function() return db.execDecimation end, function(v) db.execDecimation = v; HUD:WakeUpdate() end)
        O.CreateDropdown(p, "Execute spell", "Auto picks Shadowburn (if ready) else Drain Soul.", 0, -122, 214,
            { { value = "AUTO", label = "Auto (Best)" }, { value = "Drain Soul", label = "Drain Soul" }, { value = "Shadowburn", label = "Shadowburn" }, { value = "Soul Fire", label = "Soul Fire" } },
            function() return db.execSpell or "AUTO" end, function(v) db.execSpell = v; HUD:WakeUpdate() end)
        O.CreateStepper(p, "Execute HP %", "Target HP threshold for Execute alert.", 234, -122, 214, 10, 40, 5, "%d%%", function() return db.execHpPct or 20 end, function(v) db.execHpPct = v; state.execCurveAt = nil; HUD:WakeUpdate() end)
        O.CreateToggle(p, "Pulsing glow", "Animated additive glow around execute icon.", 0, -154, 214, function() return db.execGlow end, function(v) db.execGlow = v end)
        O.CreateToggle(p, "Alert sound", "Plays alert chime when entering execute range.", 234, -154, 214, function() return db.execSound end, function(v) db.execSound = v end)
        O.CreateToggle(p, "Hide on cooldown", "Hide Shadowburn/execute while cooling down.", 0, -182, 214, function() return db.execHideOnCD end, function(v) db.execHideOnCD = v end)
        O.CreateStepper(p, "Icon scale", "Resize the Execute popup icon.", 234, -182, 214, 70, 180, 10, "%d%%", function() return db.execScale or 100 end, function(v) db.execScale = v; WL:ApplyLayout() end)
        O.CreateActionButton(p, "Preview Execute", 0, -218, 156, 24, function() state.execPreview = not state.execPreview; HUD:WakeUpdate() end)
    end)

    O.AddTab("wl_multi", "Multi-Target DoTs", "Interface\\Icons\\Spell_Shadow_AuraOfDarkness", function(p)
        O.CreateSectionHeader(p, "Multi-Target DoTs (Up to 16 Enemies)", 0, -4, 452)
        O.CreateToggle(p, "Enable Multi-Target", "View-only enemy DoT tracker.", 0, -26, 214, function() return db.showMultiDot end, function(v) db.showMultiDot = v; HUD:WakeUpdate() end)
        O.CreateToggle(p, "Raid markers", "Show skull/cross/etc icons.", 234, -26, 214, function() return db.multiDotMarkers end, function(v) db.multiDotMarkers = v end)
        O.CreateToggle(p, "Threat indicator", "LOW / MED / HIGH threat tag.", 0, -54, 214, function() return db.multiDotThreat end, function(v) db.multiDotThreat = v end)
        O.CreateToggle(p, "Estimated DoT dmg", "Shows remaining dmg & KILL flag.", 234, -54, 214, function() return db.multiDotShowDmg end, function(v) db.multiDotShowDmg = v end)
        O.CreateActionButton(p, "Preview Multi-Target", 0, -90, 156, 24, function() state.multiPreview = not state.multiPreview; HUD:WakeUpdate() end)
    end)

    O.AddTab("wl_shards", "Shards & Pet", "Interface\\Icons\\INV_Misc_Gem_Amethyst_02", function(p)
        O.CreateSectionHeader(p, "Soul Shards & Demon Health", 0, -4, 452)
        O.CreateToggle(p, "Soul Shard counter", "Shows live shard count & alerts.", 0, -26, 214, function() return db.showShards end, function(v) db.showShards = v; WL:ApplyLayout() end)
        O.CreateToggle(p, "Warn bag overflow", "Flags shards outside your Soul Bag.", 234, -26, 214, function() return db.shardWarnOverflow end, function(v) db.shardWarnOverflow = v end)
        O.CreateStepper(p, "Low shard alert", "Red warning at or below count.", 0, -58, 214, 1, 20, 1, "%d", function() return db.shardLow end, function(v) db.shardLow = v end)
        O.CreateStepper(p, "Keep reserve", "Minimum kept when cleaning shards.", 234, -58, 214, 1, 32, 1, "%d", function() return db.shardMinKeep end, function(v) db.shardMinKeep = v end)
        O.CreateToggle(p, "Pet health warning", "Crimson alert at <= HP% or missing.", 0, -90, 214, function() return db.showPetWarn end, function(v) db.showPetWarn = v end)
        O.CreateStepper(p, "Pet HP threshold", "Warn below this health percent.", 234, -90, 214, 15, 60, 5, "%d%%", function() return db.petWarnHpPct end, function(v) db.petWarnHpPct = v end)
        O.CreateActionButton(p, "Clean Excess Shards", 0, -126, 156, 24, function() WL:CleanExcessShards() end)
    end)

    O.AddTab("wl_summon", "Summons & Assign", "Interface\\Icons\\Spell_Shadow_Twilight", function(p)
        O.CreateSectionHeader(p, "Summon Request Queue", 0, -4, 452)
        O.CreateToggle(p, "Enable Summon Queue", "Collects 123/summ/summon (OOC secure).", 0, -26, 214, function() return db.showSummonQueue end, function(v) db.showSummonQueue = v; WL:RefreshSummonPanel() end)
        O.CreateToggle(p, "Auto-remove nearby", "Drops players within ~40 yards.", 234, -26, 214, function() return db.summonAutoRemove end, function(v) db.summonAutoRemove = v end)
        O.CreateActionButton(p, "Preview Queue", 0, -58, 128, 24, function() state.summonPreview = not state.summonPreview; WL:RefreshSummonPanel() end)
        O.CreateActionButton(p, "Clear Queue", 136, -58, 112, 24, function() wipe(state.summonQueue); wipe(state.summonByGUID); WL:RefreshSummonPanel() end)

        O.CreateSectionHeader(p, "Raid Assignments", 0, -100, 452)
        O.CreateToggle(p, "Show assignments pill", "Displays Curse, CC & SS duties.", 0, -122, 214, function() return db.showAssignments end, function(v) db.showAssignments = v; HUD:WakeUpdate() end)
        O.CreateDropdown(p, "Curse duty", "Flags mismatched target curses.", 234, -122, 214,
            { { value = "NONE", label = "None" }, { value = "Curse of the Elements", label = "Elements" }, { value = "Curse of Recklessness", label = "Recklessness" }, { value = "Curse of Weakness", label = "Weakness" }, { value = "Curse of Tongues", label = "Tongues" } },
            function() return ch.assignCurse end, function(v) ch.assignCurse = v end)
        O.CreateDropdown(p, "CC duty", "Fear / Banish assignment.", 0, -154, 214,
            { { value = "NONE", label = "None" }, { value = "Banish Star", label = "Banish Star" }, { value = "Banish Circle", label = "Banish Circle" }, { value = "Fear Moon", label = "Fear Moon" } },
            function() return ch.assignCC end, function(v) ch.assignCC = v end)
        O.CreateActionButton(p, "Announce & Sync", 234, -154, 140, 24, function() WL:AnnounceAssignments() end)
    end)
end

function WL:PrintDebug()
    local mt = 0; for _ in pairs(state.multiTargets) do mt = mt + 1 end
    HUD:Print(string.format("Warlock v2: Spec=%s Shards=%d(overflow=%s) Pet=%s(%.0f%%) Sac=%s Multi=%d Queue=%d",
        tostring(state.spec), state.shardCount, tostring(state.shardOverflow), tostring(state.petAlive), state.petHpPct,
        tostring(state.sacrificeName or "none"), mt, #state.summonQueue))
end
