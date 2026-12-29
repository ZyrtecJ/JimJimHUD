-- JimJimHUD: Priest v2.0 Class Module (PriestHUD Parity + Celestial Light / Shadowform Cathedral Art!)
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector
local AE = HUD.ArcEngine
local CM = HUD.CooldownManager
local EM = HUD.EditMode

local PR = {}
HUD:RegisterClassModule("PRIEST", PR)

PR.classToken = "PRIEST"
PR.icon = "Interface\\Icons\\Spell_Holy_PowerWordShield"
PR.isV2 = true
PR.capabilities = { tankCapable = false, hasRunReport = true, usesSwingTimer = false, usesCooldownManager = true }

local PR_RING = HUD.MEDIA_PATH .. "Priest\\PriestRingFrame"
local THEME = {
    holy       = { 1.00, 0.86, 0.44 },
    holyBright = { 1.00, 0.96, 0.72 },
    disc       = { 0.74, 0.88, 1.00 },
    discBright = { 0.92, 0.97, 1.00 },
    shadow     = { 0.65, 0.36, 0.98 },
    shadowGlow = { 0.86, 0.62, 1.00 },
    oomBlue    = { 0.32, 0.56, 1.00 },
    oorRed     = { 1.00, 0.28, 0.26 },
    good       = { 0.30, 0.88, 0.48 },
    warn       = { 1.00, 0.78, 0.24 },
    trackDark  = { 0.04, 0.04, 0.09, 0.84 },
}

-- =========================================================================
-- Exact WoW Forever (16001) Priest Catalog (from PriestHUD)
-- =========================================================================
local SPELL_META = {
    ["Power Word: Shield"]        = { id = 17,      icon = 135940, short = "Shield",      kind = "cd",       cd = 4 },
    ["Holy Fire"]                 = { id = 14914,   icon = 135972, short = "Holy Fire",   kind = "debuff",   dur = 10 },
    ["Penance"]                   = { id = 402174,  icon = 237545, short = "Penance",     kind = "cd",       cd = 12 },
    ["Prayer of Mending"]         = { id = 401859,  icon = 135944, short = "Mending",     kind = "cd",       cd = 10 },
    ["Mind Blast"]                = { id = 8092,    icon = 136224, short = "Mind Blast",  kind = "cd",       cd = 8 },
    ["Shadow Word: Pain"]         = { id = 589,     icon = 136207, short = "SW: Pain",    kind = "debuff",   dur = 18 },
    ["Devouring Plague"]          = { id = 2944,    icon = 252997, short = "Plague",      kind = "debuffcd", dur = 24, cd = 24 },
    ["Vampiric Embrace"]          = { id = 15286,   icon = 136230, short = "Embrace",     kind = "debuffcd", dur = 30, cd = 30 },
    ["Shadow Weaving"]            = { id = 15258,   icon = 136123, short = "Weaving",     kind = "debuff",   dur = 15, needTalent = "Shadow Weaving", maxStacks = 5 },
    ["Shadow Word: Death"]        = { id = 401955,  icon = 136149, short = "SW: Death",   kind = "cd",       cd = 18, execute = true },
    ["Silence"]                   = { id = 15487,   icon = 136164, short = "Silence",     kind = "cd",       cd = 45 },
    ["Psychic Scream"]            = { id = 8122,    icon = 136184, short = "Scream",      kind = "cd",       cd = 30 },
    ["Fade"]                      = { id = 586,     icon = 135994, short = "Fade",        kind = "cd",       cd = 30 },
    ["Fear Ward"]                 = { id = 6346,    icon = 135902, short = "Fear Ward",   kind = "active",   cd = 180, dur = 180 },
    ["Inner Focus"]               = { id = 14751,   icon = 135863, short = "Focus",       kind = "active",   cd = 180 },
    ["Power Infusion"]            = { id = 10060,   icon = 135939, short = "Infusion",    kind = "active",   cd = 180, dur = 15, allyTrack = true },
    ["Shadowform"]                = { id = 15473,   icon = 136200, short = "Shadowform",  kind = "buff",     warn = true },
    ["Power Word: Fortitude"]     = { id = 1243,    icon = 135987, short = "Fort",        kind = "buff",     warn = true, alt = { "Prayer of Fortitude" } },
    ["Inner Fire"]                = { id = 588,     icon = 135926, short = "Inner Fire",  kind = "buff",     warn = true, charges = true },
    ["Divine Spirit"]             = { id = 14752,   icon = 135898, short = "Spirit",      kind = "buff",     warn = false, alt = { "Prayer of Spirit" } },
    ["Shadow Protection"]         = { id = 976,     icon = 136121, short = "Shadow Prot", kind = "buff",     warn = true, alt = { "Prayer of Shadow Protection" } },
    ["Touch of Weakness"]         = { id = 2652,    icon = 136143, short = "Touch",       kind = "buff",     racial = true },
    ["Dark Sacrifice"]            = { id = 1277324, icon = 5852175,short = "Sacrifice",   kind = "active",   cd = 600, dur = 15, racial = true },
}

local SPEC_PRIMARY = {
    Discipline = { "Power Word: Shield", "Holy Fire", "Penance" },
    Holy       = { "Power Word: Shield", "Holy Fire", "Prayer of Mending" },
    Shadow     = { "Power Word: Shield", "Mind Blast", "Shadow Word: Pain", "Devouring Plague", "Vampiric Embrace", "Shadow Weaving" },
}

local SPEC_PROCS = {
    Discipline = {
        { key = "focused",  name = "Focused Casting",  buffID = 27828,   icon = 136107, dur = 6,  metric = "focusedCastingProcs" },
        { key = "focus",    name = "Inner Focus",      buffID = 14751,   icon = 135863, dur = 0 },
        { key = "infusion", name = "Power Infusion",   buffID = 10060,   icon = 135939, dur = 15, allyTrack = true },
    },
    Holy = {
        { key = "purpose",  name = "Holy Purpose",     buffID = 1284536, icon = 135922, dur = 10, metric = "holyPurposeProcs" },
        { key = "focus",    name = "Inner Focus",      buffID = 14751,   icon = 135863, dur = 0 },
        { key = "recovery", name = "Blessed Recovery", buffID = 27813,   icon = 135877, dur = 6,  metric = "blessedRecProcs" },
    },
    Shadow = {
        { key = "tap",      name = "Spirit Tap",       buffID = 15271,   icon = 136188, dur = 15, metric = "spiritTapProcs" },
        { key = "infusion", name = "Power Infusion",   buffID = 10060,   icon = 135939, dur = 15, allyTrack = true },
        { key = "focus",    name = "Inner Focus",      buffID = 14751,   icon = 135863, dur = 0 },
    },
}

local CROSS_SPEC_CHOICES = {
    "Holy Fire", "Penance", "Prayer of Mending", "Power Infusion", "Mind Blast", "Shadow Word: Pain", "Devouring Plague", "Vampiric Embrace",
}

local UTILITY_COMMON = { "Psychic Scream", "Fade", "Fear Ward" }
local UTILITY_SHADOW = { "Shadow Word: Death", "Silence" }
local BUFF_ROW_NAMES = { "Power Word: Fortitude", "Inner Fire", "Divine Spirit", "Shadow Protection" }
local MANA_POTIONS   = { 13444, 13443, 6149, 3827, 3385, 2455 } -- Major down to Minor

local DEFAULT_PR_DB = {
    showClassArt    = true,
    showManaArc     = true,
    showCastArc     = true,
    showPrimaryRow  = true,
    showProcsRow    = true,
    showUtilityRow  = true,
    showBuffRow     = true,
    showWarnings    = true,
    showManaPotion  = true,
    showRacials     = true,
    showKeybinds    = true,
    tintOOM         = true,
    tintOOR         = true,
}

local function GetDB()
    return HUD:GetClassDB("PRIEST", DEFAULT_PR_DB)
end

local function GetCharDB()
    if not JimJimHUDCharDB then JimJimHUDCharDB = {} end
    if type(JimJimHUDCharDB.priest) ~= "table" then JimJimHUDCharDB.priest = { extraSpells = {} } end
    if type(JimJimHUDCharDB.priest.extraSpells) ~= "table" then JimJimHUDCharDB.priest.extraSpells = {} end
    return JimJimHUDCharDB.priest
end

local state = {
    spec = "Shadow",
    inShadowform = false,
    manaPct = 100,
    manaSecret = false,
    casting = false,
    castStart = 0,
    castEnd = 0,
    castName = "",
    castIsChannel = false,
    castSchool = "holy",
    activeBuffs = {},    -- name -> { expires, dur, count, icon }
    targetDebuffs = {},  -- name -> { expires, dur, count, icon }
    activeProcs = {},    -- key -> { name, icon, expires, dur, allyName }
    prevProcs = {},
    piAllyName = nil,
    piAllyExp = 0,
    sw5Triggered = false,
    surgeStart = 0,
    surgeDur = 1.0,
    surgeColor = THEME.holyBright,
    pulsePhase = 0,
    editShown = false,
    piPreview = false,
    racialDef = nil,
    racialByName = nil,
    castCDs = {},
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

local function ActivePalette()
    if state.inShadowform or state.spec == "Shadow" then
        return THEME.shadow, THEME.shadowGlow
    elseif state.spec == "Discipline" then
        return THEME.disc, THEME.discBright
    else
        return THEME.holy, THEME.holyBright
    end
end

local function TriggerHaloSurge(color, dur)
    state.surgeColor = color or (select(2, ActivePalette()))
    state.surgeStart = GetTime()
    state.surgeDur = dur or 1.05
    HUD:WakeUpdate()
end

local function SpellIcon(name)
    local meta = SPELL_META[name]
    local ent = C.IsSpellKnownByName(name)
    if ent and ent.icon then return ent.icon end
    return (meta and (C.GetSpellTexture(meta.id) or meta.icon)) or 134400
end

local function BestManaPotion()
    local total = 0
    local bestID, bestCD = nil, 0
    for _, id in ipairs(MANA_POTIONS) do
        local cnt = C.GetItemCountByID(id)
        if cnt > 0 then
            total = total + cnt
            if not bestID then
                bestID = id
                if C_Item and C_Item.GetItemCooldown then
                    local ok, st, dr = pcall(C_Item.GetItemCooldown, id)
                    if ok and not C.IsSecret(st) and not C.IsSecret(dr) then
                        st = C.SafeNumber(st) or 0; dr = C.SafeNumber(dr) or 0
                        if st > 0 and dr > 1.5 then bestCD = math.max(0, (st + dr) - GetTime()) end
                    end
                end
            end
        end
    end
    return bestID, total, bestCD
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
            local cnt = C.SafeNumber(a.applications) or 0
            local icon = (not C.IsSecret(a.icon)) and a.icon or nil
            if sid == nil and nm == nil then
                hidden = true
            else
                local ent = { spellID = sid, name = nm, expires = exp, dur = dur, count = cnt, icon = icon }
                if sid then byID[sid] = ent end
                if nm and not byName[nm] then byName[nm] = ent end
            end
        end
    end
    return byID, byName, hidden
end

local function SyncAurasAndProcs()
    local now = GetTime()
    local pID, pName, pHidden = ScanUnitAurasSafe("player", "HELPFUL")

    -- Self-buffs (always keep last known when hidden in combat)
    if not pHidden then
        wipe(state.activeBuffs)
        for nm, ent in pairs(pName) do state.activeBuffs[nm] = ent end
        state.inShadowform = (pName["Shadowform"] ~= nil)
    else
        for nm, ent in pairs(pName) do state.activeBuffs[nm] = ent end
        if pName["Shadowform"] then state.inShadowform = true end
    end

    -- Spec talent procs (direct aura + Cooldown Manager fallback!)
    local procList = SPEC_PROCS[state.spec] or SPEC_PROCS.Shadow
    local seenKeys = {}
    for _, pd in ipairs(procList) do
        seenKeys[pd.key] = true
        local prevUp = state.prevProcs[pd.key] == true
        local active, exp, dur, ally = false, 0, pd.dur or 0, nil
        local a = (pd.buffID and pID[pd.buffID]) or pName[pd.name]
        if a then
            active = true; exp = a.expires; dur = (a.dur > 0) and a.dur or dur
        elseif CM and pHidden then
            local cr = CM:ReadTrackedBuff(pd.name)
            if cr and cr.tracked and cr.active then
                active = true
                if cr.startTime and cr.duration and cr.duration > 0 then
                    dur = cr.duration; exp = cr.startTime + cr.duration
                end
            end
        end
        -- Power Infusion ally cast-tracker override
        if pd.allyTrack and ((state.piAllyExp > now) or state.piPreview) then
            active = true
            exp = state.piPreview and (now + 11) or state.piAllyExp
            dur = 15
            ally = state.piPreview and "Arthas" or state.piAllyName
        end
        if active then
            state.activeProcs[pd.key] = { name = pd.name, icon = pd.icon, expires = exp, dur = dur, allyName = ally }
            if not prevUp then
                TriggerHaloSurge(select(2, ActivePalette()), 1.05)
                if pd.metric and HUD.RunReport then HUD.RunReport:RecordMetric(pd.metric, 1) end
            end
        else
            state.activeProcs[pd.key] = nil
        end
        state.prevProcs[pd.key] = active
    end
    for k in pairs(state.activeProcs) do
        if not seenKeys[k] then state.activeProcs[k] = nil end
    end

    -- Target debuffs (Holy Fire, SW: Pain, Devouring Plague, Vampiric Embrace, Shadow Weaving)
    wipe(state.targetDebuffs)
    if UnitExists and UnitExists("target") and UnitCanAttack and C.SafeBool(UnitCanAttack("player", "target")) then
        local tID, tName = ScanUnitAurasSafe("target", "HARMFUL|PLAYER")
        for nm, ent in pairs(tName) do state.targetDebuffs[nm] = ent end
        if tID[15258] then state.targetDebuffs["Shadow Weaving"] = tID[15258] end
        local sw = state.targetDebuffs["Shadow Weaving"]
        if sw and sw.count >= 5 then
            if not state.sw5Triggered then
                state.sw5Triggered = true
                TriggerHaloSurge(THEME.shadowGlow, 1.05)
                if HUD.RunReport then HUD.RunReport:RecordMetric("shadowWeaving5", 1) end
            end
        else
            state.sw5Triggered = false
        end
    end
end

local function CreateHaloTile(parent, size)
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
    icon:SetPoint("TOPLEFT", 2, -2); icon:SetPoint("BOTTOMRIGHT", -2, 2)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.icon = icon

    local ring = f:CreateTexture(nil, "OVERLAY", nil, 2)
    ring:SetTexture(PR_RING)
    ring:SetPoint("TOPLEFT", -3, 3); ring:SetPoint("BOTTOMRIGHT", 3, -3)
    f.ring = ring

    local num = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    num:SetPoint("BOTTOMRIGHT", -1, 1)
    num:SetShadowOffset(1, -1); num:SetShadowColor(0, 0, 0, 1)
    f.num = num

    local topText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    topText:SetPoint("BOTTOM", f, "TOP", 0, 2)
    topText:SetShadowOffset(1, -1); topText:SetShadowColor(0, 0, 0, 1)
    f.topText = topText

    local keyText = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    keyText:SetPoint("TOPLEFT", 2, -1)
    keyText:SetTextColor(1, 0.94, 0.65)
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
function PR:Init(parentAnchor)
    self.anchor = parentAnchor
    state.spec = SD.GetEffectiveSpec()
    state.racialDef, state.racialByName = C.GetPlayerRacialInfo()

    local root = CreateFrame("Frame", "JimJimHUDPriestRoot", parentAnchor)
    root:SetAllPoints(parentAnchor)
    self.root = root

    -- 1. Bespoke Celestial Cathedral Filigree & Seraphic Halo Artwork
    self.artLeft = root:CreateTexture(nil, "BACKGROUND", nil, -4)
    self.artLeft:SetTexture(HUD.MEDIA_PATH .. "Priest\\PriestLightLeft")
    self.artRight = root:CreateTexture(nil, "BACKGROUND", nil, -4)
    self.artRight:SetTexture(HUD.MEDIA_PATH .. "Priest\\PriestLightRight")
    self.surgeLeft = root:CreateTexture(nil, "BACKGROUND", nil, -3)
    self.surgeLeft:SetTexture(HUD.MEDIA_PATH .. "Priest\\PriestSurgeLeft")
    self.surgeLeft:SetBlendMode("ADD"); self.surgeLeft:SetAlpha(0)
    self.surgeRight = root:CreateTexture(nil, "BACKGROUND", nil, -3)
    self.surgeRight:SetTexture(HUD.MEDIA_PATH .. "Priest\\PriestSurgeRight")
    self.surgeRight:SetBlendMode("ADD"); self.surgeRight:SetAlpha(0)

    -- 2. Left Mana Arc (Secret-Safe!)
    self.manaArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDPriestManaArc",
        side = "LEFT", radius = 155, thickness = 15, segments = 64,
        trackColor = THEME.trackDark, trimColor = THEME.holy,
        fillColor = THEME.holy, fillColorEnd = THEME.holyBright,
    })
    self.manaArc:EnableNativeStatusBar()

    -- 3. Right Cast / Channel Arc + Thin Inner Racial Arc
    self.castArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDPriestCastArc",
        side = "RIGHT", radius = 155, thickness = 15, segments = 64,
        trackColor = THEME.trackDark, trimColor = THEME.holy,
        fillColor = THEME.holy, fillColorEnd = THEME.holyBright,
    })
    self.racialArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDPriestRacialArc",
        side = "RIGHT", radius = 136, thickness = 5, segments = 36,
        showBackdrop = false, showSpark = false, fillColor = THEME.holyBright,
    })

    -- 4. Spec Primary Row (pr_primary, up to 8 slots incl. cross-spec!)
    local primFrame = CreateFrame("Frame", "JimJimHUDPriestPrimary", UIParent)
    primFrame:SetSize(298, 42)
    primFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 146)
    primFrame.tiles = {}
    for i = 1, 8 do
        local tile = CreateHaloTile(primFrame, 34)
        tile:SetPoint("LEFT", (i - 1) * 38, 0)
        tile:Hide()
        primFrame.tiles[i] = tile
    end
    self.primFrame = primFrame

    -- 5. Procs Row (pr_procs)
    local procFrame = CreateFrame("Frame", "JimJimHUDPriestProcs", UIParent)
    procFrame:SetSize(150, 42)
    procFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 96)
    procFrame.tiles = {}
    for i = 1, 4 do
        local tile = CreateHaloTile(procFrame, 32)
        tile:SetPoint("LEFT", (i - 1) * 38, 0)
        tile:Hide()
        procFrame.tiles[i] = tile
    end
    self.procFrame = procFrame

    -- 6. Utility & Racials Row (pr_utility)
    local utilFrame = CreateFrame("Frame", "JimJimHUDPriestUtility", UIParent)
    utilFrame:SetSize(264, 34)
    utilFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -172)
    utilFrame.tiles = {}
    for i = 1, 8 do
        local tile = CreateHaloTile(utilFrame, 29)
        tile:SetPoint("LEFT", (i - 1) * 33, 0)
        tile:Hide()
        utilFrame.tiles[i] = tile
    end
    self.utilFrame = utilFrame

    -- 7. Buffs, Inner Fire Charges & Mana Potion Row (pr_buffs)
    local buffFrame = CreateFrame("Frame", "JimJimHUDPriestBuffs", UIParent)
    buffFrame:SetSize(222, 34)
    buffFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -134)
    buffFrame.tiles = {}
    for i = 1, 6 do
        local tile = CreateHaloTile(buffFrame, 31)
        tile:SetPoint("LEFT", (i - 1) * 36, 0)
        tile:Hide()
        buffFrame.tiles[i] = tile
    end
    self.buffFrame = buffFrame

    -- 8. Missing Buff Reminder Strip (pr_warn)
    local warnFrame = CreateFrame("Frame", "JimJimHUDPriestWarn", UIParent)
    warnFrame:SetSize(320, 20)
    warnFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -104)
    warnFrame.text = warnFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    warnFrame.text:SetPoint("CENTER")
    warnFrame:Hide()
    self.warnFrame = warnFrame

    -- Edit Mode Registration
    if EM then
        local function Reg(id, fr, lbl, dx, dy, tab)
            EM:RegisterElement(id, {
                frame = fr, label = lbl,
                getDefaultPos = function() return dx, dy end,
                settingsTab = tab,
                onEditToggle = function(active) state.editShown = active; if active then fr:Show() end end,
            })
        end
        Reg("pr_primary", primFrame, "Priest Primary Row",   0,  146, "pr_spec")
        Reg("pr_procs",   procFrame, "Priest Procs Row",     0,   96, "pr_spec")
        Reg("pr_buffs",   buffFrame, "Priest Buffs & Pot",   0, -134, "pr_buffs")
        Reg("pr_utility", utilFrame, "Priest Utility Row",   0, -172, "pr_buffs")
        Reg("pr_warn",    warnFrame, "Missing Buff Alert",   0, -104, "pr_buffs")
    end

    -- Events (ZERO CLEU!)
    local ev = CreateFrame("Frame")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    ev:RegisterUnitEvent("UNIT_AURA", "player")
    ev:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
    ev:RegisterEvent("PLAYER_TARGET_CHANGED")
    ev:RegisterEvent("BAG_UPDATE_DELAYED")
    ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
        if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
            local isCh = event:find("CHANNEL") ~= nil
            local fn = isCh and UnitChannelInfo or UnitCastingInfo
            if fn then
                local ok, nm, _, _, sMS, eMS = pcall(fn, "player")
                if ok and not C.IsSecret(sMS) and not C.IsSecret(eMS) then
                    local s, e = C.SafeNumber(sMS), C.SafeNumber(eMS)
                    if s and e and e > s then
                        state.casting = true; state.castIsChannel = isCh
                        state.castStart = s / 1000; state.castEnd = e / 1000
                        state.castName = C.SafeString(nm) or ""
                        local ln = state.castName:lower()
                        state.castSchool = (ln:find("shadow") or ln:find("mind") or ln:find("plague") or ln:find("vampiric")) and "shadow" or "holy"
                        HUD:SetCasting(true)
                    end
                end
            end
        elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_CHANNEL_STOP" then
            state.casting = false; HUD:SetCasting(false)
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            local sid = C.SafeNumber(arg3)
            if sid then
                if sid == 10060 then -- Power Infusion ally timer
                    local ally = C.GetUnitNameSafe("target")
                    if UnitExists and UnitExists("target") and UnitCanAssist and C.SafeBool(UnitCanAssist("player", "target")) and not C.SafeBool(UnitIsUnit("target", "player")) then
                        state.piAllyName = ally or "Ally"
                        state.piAllyExp = GetTime() + 15
                    end
                    TriggerHaloSurge(THEME.discBright, 1.2)
                    if HUD.RunReport then HUD.RunReport:RecordMetric("piCast", 1) end
                elseif sid == 17 then if HUD.RunReport then HUD.RunReport:RecordMetric("pwsCast", 1) end
                elseif sid == 402174 then if HUD.RunReport then HUD.RunReport:RecordMetric("penanceCast", 1) end; TriggerHaloSurge(THEME.discBright, 0.9)
                elseif sid == 401859 then if HUD.RunReport then HUD.RunReport:RecordMetric("pomCast", 1) end; TriggerHaloSurge(THEME.holyBright, 0.9)
                elseif sid == 2944 then if HUD.RunReport then HUD.RunReport:RecordMetric("dpCast", 1) end; TriggerHaloSurge(THEME.shadowGlow, 1.0)
                elseif sid == 401955 then if HUD.RunReport then HUD.RunReport:RecordMetric("swdCast", 1) end; TriggerHaloSurge(THEME.shadowGlow, 0.9)
                elseif sid == 14751 then if HUD.RunReport then HUD.RunReport:RecordMetric("innerFocusCast", 1) end; TriggerHaloSurge(THEME.holyBright, 1.0)
                elseif sid == 15473 then TriggerHaloSurge(THEME.shadowGlow, 1.15) end
            end
            HUD:WakeUpdate()
        else
            HUD:WakeUpdate()
        end
    end)

    self:ApplyLayout()
end

function PR:ApplyLayout()
    if not self.root then return end
    local db = GetDB()
    local R = JimJimHUDDB.arcRadius or 155
    local sc = R / 155.0
    local off = 105 * sc
    local showArt = (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false)
    self.artLeft:SetShown(showArt); self.artRight:SetShown(showArt)
    self.surgeLeft:SetShown(showArt); self.surgeRight:SetShown(showArt)
    if showArt then
        if state.spec == "Shadow" then
            self.artLeft:SetTexture(HUD.MEDIA_PATH .. "Priest\\PriestShadowLeft")
            self.artRight:SetTexture(HUD.MEDIA_PATH .. "Priest\\PriestShadowRight")
            self.surgeLeft:SetTexture(HUD.MEDIA_PATH .. "Priest\\PriestShadowSurgeLeft")
            self.surgeRight:SetTexture(HUD.MEDIA_PATH .. "Priest\\PriestShadowSurgeRight")
        else
            self.artLeft:SetTexture(HUD.MEDIA_PATH .. "Priest\\PriestLightLeft")
            self.artRight:SetTexture(HUD.MEDIA_PATH .. "Priest\\PriestLightRight")
            self.surgeLeft:SetTexture(HUD.MEDIA_PATH .. "Priest\\PriestSurgeLeft")
            self.surgeRight:SetTexture(HUD.MEDIA_PATH .. "Priest\\PriestSurgeRight")
        end
        self.artLeft:SetSize(256 * sc, 512 * sc); self.artLeft:ClearAllPoints(); self.artLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
        self.artRight:SetSize(256 * sc, 512 * sc); self.artRight:ClearAllPoints(); self.artRight:SetPoint("LEFT", self.root, "CENTER", off, 0)
        self.surgeLeft:SetSize(256 * sc, 512 * sc); self.surgeLeft:ClearAllPoints(); self.surgeLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
        self.surgeRight:SetSize(256 * sc, 512 * sc); self.surgeRight:ClearAllPoints(); self.surgeRight:SetPoint("LEFT", self.root, "CENTER", off, 0)
    end
    self.manaArc:SetGeometry(R, 15); self.manaArc:SetShown(db.showManaArc ~= false)
    self.castArc:SetGeometry(R, 15); self.castArc:SetShown(db.showCastArc ~= false)
    self.racialArc:SetGeometry(math.max(96, R - 19), 5)
    self.primFrame:SetShown(db.showPrimaryRow ~= false)
    self.procFrame:SetShown(db.showProcsRow ~= false)
    self.utilFrame:SetShown(db.showUtilityRow ~= false)
    self.buffFrame:SetShown(db.showBuffRow ~= false)
end

function PR:IsIdle()
    if state.casting or state.editShown or state.piPreview then return false end
    if next(state.activeProcs) ~= nil or next(state.targetDebuffs) ~= nil then return false end
    if (GetTime() - (state.surgeStart or 0)) < (state.surgeDur or 0) then return false end
    return true
end

function PR:OnUpdate(elapsed)
    if not self.root then return end
    local db = GetDB()
    local now = GetTime()
    SyncAurasAndProcs()

    local pCol, pBright = ActivePalette()

    -- Run Report uptimes
    if HUD.inCombat and HUD.RunReport then
        if state.targetDebuffs["Holy Fire"] then HUD.RunReport:AddUptime("holyFireUp", elapsed) end
        if state.targetDebuffs["Shadow Word: Pain"] then HUD.RunReport:AddUptime("swpUp", elapsed) end
        if state.targetDebuffs["Vampiric Embrace"] then HUD.RunReport:AddUptime("veUp", elapsed) end
    end

    -- 1. Left Mana Arc (secret-safe!)
    if db.showManaArc ~= false and UnitPower and UnitPowerMax then
        local rawCur, rawMax = UnitPower("player", 0), UnitPowerMax("player", 0)
        if C.IsSecret(rawCur) or C.IsSecret(rawMax) then
            state.manaSecret = true
            self.manaArc:SetNativeSecretValue(rawCur, rawMax, pCol[1], pCol[2], pCol[3])
            pcall(self.manaArc.valueText.SetFormattedText, self.manaArc.valueText, "%d", rawCur)
            self.manaArc.labelText:SetText("MANA")
        else
            state.manaSecret = false
            local cur = C.SafeNumber(rawCur) or 0
            local mx = math.max(1, C.SafeNumber(rawMax) or 1)
            state.manaPct = (cur / mx) * 100
            self.manaArc:SetColor(pCol[1], pCol[2], pCol[3], pBright[1], pBright[2], pBright[3])
            self.manaArc:SetValue(cur / mx)
            self.manaArc.valueText:SetText(string.format("%d%%", math.floor(state.manaPct + 0.5)))
            self.manaArc.labelText:SetText("MANA")
        end
    end

    -- 2. Right Cast / Channel Arc
    if db.showCastArc ~= false then
        if state.casting and state.castEnd > now then
            local dur = math.max(0.1, state.castEnd - state.castStart)
            local pct = state.castIsChannel and ((state.castEnd - now) / dur) or ((now - state.castStart) / dur)
            local cc = (state.castSchool == "shadow") and THEME.shadow or pCol
            self.castArc:SetColor(cc[1], cc[2], cc[3])
            self.castArc:SetValue(pct)
            self.castArc.valueText:SetText(string.format("%.1f", math.max(0, state.castEnd - now)))
            self.castArc.labelText:SetText(state.castName:sub(1, 14):upper())
        else
            state.casting = false
            self.castArc:SetValue(0)
            self.castArc.valueText:SetText("")
            self.castArc.labelText:SetText("")
        end
    end

    -- 3. Primary Spec Row (+ cross-spec additions!)
    if db.showPrimaryRow ~= false then
        local list = {}
        local seen = {}
        for _, nm in ipairs(SPEC_PRIMARY[state.spec] or SPEC_PRIMARY.Shadow) do
            list[#list + 1] = nm; seen[nm] = true
        end
        for nm, on in pairs(GetCharDB().extraSpells or {}) do
            if on and not seen[nm] and #list < 8 then list[#list + 1] = nm; seen[nm] = true end
        end
        local idx = 0
        for _, nm in ipairs(list) do
            local meta = SPELL_META[nm]
            local allowed = (C.IsSpellKnownByName(nm) ~= nil) or (meta and meta.needTalent and C.HasTalentByName(meta.needTalent)) or HUD.testMode or state.editShown
            if allowed and meta and idx < 8 then
                idx = idx + 1
                local tile = self.primFrame.tiles[idx]
                tile.icon:SetTexture(SpellIcon(nm))
                local deb = state.targetDebuffs[nm]
                local onCD, rem = C.ApplySpellCooldown(nil, nil, nm)
                local _, oom = C.IsSpellUsable(nm)
                local inRange = (C.IsSpellInRange and UnitExists and UnitExists("target") and UnitCanAttack and C.SafeBool(UnitCanAttack("player", "target"))) and C.IsSpellInRange(nm, "target") or nil

                if db.tintOOM and oom then
                    tile.icon:SetVertexColor(THEME.oomBlue[1], THEME.oomBlue[2], THEME.oomBlue[3])
                    tile.ring:SetVertexColor(THEME.oomBlue[1], THEME.oomBlue[2], THEME.oomBlue[3])
                elseif db.tintOOR and inRange == false then
                    tile.icon:SetVertexColor(THEME.oorRed[1], THEME.oorRed[2], THEME.oorRed[3])
                    tile.ring:SetVertexColor(THEME.oorRed[1], THEME.oorRed[2], THEME.oorRed[3])
                else
                    tile.icon:SetVertexColor(1, 1, 1)
                    tile.ring:SetVertexColor(deb and pBright[1] or pCol[1], deb and pBright[2] or pCol[2], deb and pBright[3] or pCol[3])
                end
                tile.icon:SetDesaturated((onCD == true) and not deb)
                if deb then
                    tile.num:SetText(deb.expires > now and FormatShort(deb.expires - now) or "")
                    tile.topText:SetText((deb.count and deb.count > 1) and ("x" .. deb.count) or "")
                else
                    tile.num:SetText((rem and rem > 0.1) and FormatShort(rem) or "")
                    tile.topText:SetText("")
                end
                tile.keyText:SetText((db.showKeybinds ~= false) and C.FindSpellKeybind(nm) or "")
                tile:Show()
            end
        end
        for j = idx + 1, 8 do self.primFrame.tiles[j]:Hide() end
    end

    -- 4. Procs Row (shows ally name over Power Infusion!)
    if db.showProcsRow ~= false then
        local idx = 0
        for _, ap in pairs(state.activeProcs) do
            if idx < 4 then
                idx = idx + 1
                local tile = self.procFrame.tiles[idx]
                tile.icon:SetTexture(ap.icon)
                tile.ring:SetVertexColor(pBright[1], pBright[2], pBright[3])
                tile.glow:SetVertexColor(pBright[1], pBright[2], pBright[3])
                tile.glow:SetAlpha(0.45 + 0.25 * math.sin(now * 7))
                tile.num:SetText(ap.expires > now and FormatShort(ap.expires - now) or "")
                tile.topText:SetText(ap.allyName or "")
                tile:Show()
            end
        end
        for j = idx + 1, 4 do self.procFrame.tiles[j]:Hide() end
    end

    -- 5. Utility & Racials Row
    if db.showUtilityRow ~= false then
        local list = {}
        for _, nm in ipairs(UTILITY_COMMON) do list[#list + 1] = nm end
        if state.spec == "Shadow" then
            for _, nm in ipairs(UTILITY_SHADOW) do list[#list + 1] = nm end
        end
        if db.showRacials then
            for _, nm in ipairs({ "Touch of Weakness", "Dark Sacrifice" }) do
                if C.IsSpellKnownByName(nm) then list[#list + 1] = nm end
            end
            if state.racialByName then
                for rName in pairs(state.racialByName) do
                    if C.IsSpellKnownByName(rName) then list[#list + 1] = rName end
                end
            end
        end
        local idx = 0
        for _, nm in ipairs(list) do
            if (C.IsSpellKnownByName(nm) or HUD.testMode or state.editShown) and idx < 8 then
                idx = idx + 1
                local tile = self.utilFrame.tiles[idx]
                local meta = SPELL_META[nm]
                tile.icon:SetTexture((meta and SpellIcon(nm)) or (state.racialByName and state.racialByName[nm] and state.racialByName[nm].icon) or 134400)
                local onCD, rem = C.ApplySpellCooldown(nil, nil, nm)
                local tgtPct = C.GetTargetHealthPct and C.GetTargetHealthPct() or nil
                local execGlow = (meta and meta.execute and tgtPct and tgtPct <= 20 and not onCD)
                tile.ring:SetVertexColor(execGlow and THEME.shadowGlow[1] or pCol[1], execGlow and THEME.shadowGlow[2] or pCol[2], execGlow and THEME.shadowGlow[3] or pCol[3])
                tile.glow:SetVertexColor(THEME.shadowGlow[1], THEME.shadowGlow[2], THEME.shadowGlow[3])
                tile.glow:SetAlpha(execGlow and (0.55 + 0.35 * math.sin(now * 9)) or 0)
                tile.icon:SetDesaturated(onCD == true)
                tile.num:SetText((rem and rem > 0.1) and FormatShort(rem) or "")
                tile.keyText:SetText((db.showKeybinds ~= false) and C.FindSpellKeybind(nm) or "")
                tile._tipInfo = { spellName = nm, title = nm, desc = onCD and "Cooldown active" or "Ready" }
                tile:Show()
            end
        end
        for j = idx + 1, 8 do self.utilFrame.tiles[j]:Hide() end
        if idx > 0 then
            local tw = idx * 33 - 4
            for i = 1, idx do
                local t = self.utilFrame.tiles[i]
                t:ClearAllPoints()
                t:SetPoint("LEFT", self.utilFrame, "LEFT", (self.utilFrame:GetWidth() - tw) * 0.5 + (i - 1) * 33, 0)
            end
        end
    end

    -- 6. Buffs, Inner Fire Charges & Mana Potion Row
    local missingList = {}
    if db.showBuffRow ~= false then
        local idx = 0
        local checks = {}
        for _, nm in ipairs(BUFF_ROW_NAMES) do checks[#checks + 1] = nm end
        if state.spec == "Shadow" then checks[#checks + 1] = "Shadowform" end
        for _, nm in ipairs(checks) do
            local meta = SPELL_META[nm]
            if (C.IsSpellKnownByName(nm) or HUD.testMode or state.editShown) and idx < 5 then
                idx = idx + 1
                local tile = self.buffFrame.tiles[idx]
                local up = state.activeBuffs[nm]
                if (not up) and meta and meta.alt then
                    for _, an in ipairs(meta.alt) do if state.activeBuffs[an] then up = state.activeBuffs[an]; break end end
                end
                tile.icon:SetTexture(SpellIcon(nm))
                if up then
                    tile.icon:SetDesaturated(false)
                    tile.ring:SetVertexColor(THEME.good[1], THEME.good[2], THEME.good[3])
                    tile.num:SetText((meta and meta.charges and up.count and up.count > 0) and tostring(up.count) or (up.expires > now and FormatShort(up.expires - now) or ""))
                else
                    tile.icon:SetDesaturated(true)
                    tile.ring:SetVertexColor((meta and meta.warn) and THEME.oorRed[1] or 0.5, (meta and meta.warn) and THEME.oorRed[2] or 0.5, (meta and meta.warn) and THEME.oorRed[3] or 0.5)
                    tile.num:SetText("")
                    if meta and meta.warn and not HUD.inCombat then missingList[#missingList + 1] = meta.short end
                end
                tile._tipInfo = { spellName = nm, title = nm, desc = up and "Buff active" or "Buff missing!" }
                tile:Show()
            end
        end
        if db.showManaPotion then
            local potID, potCnt, potCD = BestManaPotion()
            if potID and idx < 6 then
                idx = idx + 1
                local tile = self.buffFrame.tiles[idx]
                tile.icon:SetTexture((C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(potID)) or 134851)
                tile.icon:SetDesaturated(potCD > 0)
                tile.ring:SetVertexColor(potCD > 0 and 0.5 or THEME.oomBlue[1], potCD > 0 and 0.5 or THEME.oomBlue[2], potCD > 0 and 0.6 or THEME.oomBlue[3])
                tile.num:SetText(potCD > 0 and FormatShort(potCD) or tostring(potCnt))
                tile._tipInfo = { itemID = potID, title = "Mana Potion", desc = potCnt .. " in bags" }
                tile:Show()
            end
        end
        for j = idx + 1, 6 do self.buffFrame.tiles[j]:Hide() end
        if idx > 0 then
            local tw = idx * 36 - 5
            for i = 1, idx do
                local t = self.buffFrame.tiles[i]
                t:ClearAllPoints()
                t:SetPoint("LEFT", self.buffFrame, "LEFT", (self.buffFrame:GetWidth() - tw) * 0.5 + (i - 1) * 36, 0)
            end
        end
    end

    -- 7. Missing Buff Alert Strip (OOC)
    if db.showWarnings and #missingList > 0 then
        self.warnFrame.text:SetText("|cffff6655MISSING: " .. table.concat(missingList, "  •  ") .. "|r")
        self.warnFrame:Show()
    elseif not state.editShown then
        self.warnFrame:Hide()
    end

    -- 8. Dynamic Light / Shadowform Cathedral Filigree Artwork
    if (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false) then
        local R = JimJimHUDDB.arcRadius or 155
        local sc = R / 155.0
        local off = 105 * sc
        local dAlpha = (JimJimHUDDB and JimJimHUDDB.designAlpha) or 0.90
        state.pulsePhase = state.pulsePhase + elapsed * 2.4
        local breathe = 0.5 + 0.5 * math.sin(state.pulsePhase * 0.7)
        local baseA = (HUD.inCombat or HUD.testMode or state.editShown) and 0.90 or 0.42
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
            local scCol = state.surgeColor
            self.surgeLeft:SetSize(256 * sc * exp, 512 * sc * exp); self.surgeLeft:ClearAllPoints(); self.surgeLeft:SetPoint("RIGHT", self.root, "CENTER", -off - drift, 0)
            self.surgeLeft:SetVertexColor(scCol[1], scCol[2], scCol[3]); self.surgeLeft:SetAlpha(a)
            self.surgeRight:SetSize(256 * sc * exp, 512 * sc * exp); self.surgeRight:ClearAllPoints(); self.surgeRight:SetPoint("LEFT", self.root, "CENTER", off + drift, 0)
            self.surgeRight:SetVertexColor(scCol[1], scCol[2], scCol[3]); self.surgeRight:SetAlpha(a)
        else
            self.surgeLeft:SetAlpha(0); self.surgeRight:SetAlpha(0)
        end
    end
end

function PR:UpdateTestMode(t, elapsed)
    if (t % 2.8) < elapsed then
        TriggerHaloSurge(select(2, ActivePalette()), 1.05)
    end
    self:OnUpdate(elapsed)
end

-- =========================================================================
-- Module Contract Hooks
-- =========================================================================
function PR:GetLevelingFallbackSpec() return "Shadow" end

function PR:GetRequiredTrackedBuffs()
    if state.spec == "Discipline" then return { { name = "Focused Casting", spellName = "Focused Casting" }, { name = "Power Infusion", spellName = "Power Infusion" } }
    elseif state.spec == "Holy" then return { { name = "Holy Purpose", spellName = "Holy Purpose" }, { name = "Blessed Recovery", spellName = "Blessed Recovery" } }
    else return { { name = "Spirit Tap", spellName = "Spirit Tap" } } end
end

function PR:BuildReadyCheckRows(byID, byName, hidden)
    local rows = {}
    local inf = state.activeBuffs["Inner Fire"]
    rows[#rows + 1] = {
        label = "Inner Fire",
        state = inf and "ready" or (hidden and "unknown" or "missing"),
        detail = inf and (inf.count > 0 and (inf.count .. " charges") or "Active") or "Cast Inner Fire",
        icon = 135926, required = true,
    }
    local sp = state.activeBuffs["Shadow Protection"] or state.activeBuffs["Prayer of Shadow Protection"]
    rows[#rows + 1] = {
        label = "Shadow Protection",
        state = sp and "ready" or (hidden and "unknown" or "missing"),
        detail = sp and "Active" or "Missing buff",
        icon = 136121, required = false,
    }
    if state.spec == "Shadow" then
        rows[#rows + 1] = {
            label = "Shadowform",
            state = state.inShadowform and "ready" or "missing",
            detail = state.inShadowform and "Active" or "Enter Shadowform",
            icon = 136200, required = true,
        }
    end
    return rows
end

function PR:BuildRunReportRows(summary)
    local m = summary.metrics
    local ct = math.max(1, m.combatTime or 1)
    if state.spec == "Shadow" then
        local swp = math.min(100, math.floor((m.swpUp or 0) / ct * 100 + 0.5))
        local ve  = math.min(100, math.floor((m.veUp or 0) / ct * 100 + 0.5))
        return {
            { label = "SW: Pain uptime",      pct = swp, valueText = swp .. "%", note = "" },
            { label = "Vampiric Embrace up",  pct = ve,  valueText = ve .. "%",  note = "" },
            { label = "Devouring Plague",     pct = math.min(100, (m.dpCast or 0) * 6), valueText = tostring(m.dpCast or 0), note = "casts" },
            { label = "Shadow Word: Death",   pct = math.min(100, (m.swdCast or 0) * 6), valueText = tostring(m.swdCast or 0), note = "casts" },
            { label = "Spirit Tap procs",     pct = (m.spiritTapProcs or 0) > 0 and 92 or 60, valueText = tostring(m.spiritTapProcs or 0), note = "" },
            { label = "Shadow Weaving x5",    pct = (m.shadowWeaving5 or 0) > 0 and 95 or 65, valueText = tostring(m.shadowWeaving5 or 0), note = "times reached" },
        }
    else
        local hf = math.min(100, math.floor((m.holyFireUp or 0) / ct * 100 + 0.5))
        return {
            { label = "PW: Shield casts",     pct = math.min(100, (m.pwsCast or 0) * 3), valueText = tostring(m.pwsCast or 0), note = "" },
            { label = "Penance / PoM casts",  pct = math.min(100, ((m.penanceCast or 0) + (m.pomCast or 0)) * 4), valueText = string.format("%d / %d", m.penanceCast or 0, m.pomCast or 0), note = "" },
            { label = "Holy Fire uptime",     pct = hf, valueText = hf .. "%", note = "" },
            { label = "Power Infusion",       pct = (m.piCast or 0) > 0 and 95 or 65, valueText = tostring(m.piCast or 0), note = "casts" },
            { label = "Inner Focus",          pct = (m.innerFocusCast or 0) > 0 and 95 or 65, valueText = tostring(m.innerFocusCast or 0), note = "casts" },
        }
    end
end

function PR:OnSpecChanged() state.spec = SD.GetEffectiveSpec(); self:ApplyLayout() end
function PR:OnSpellsOrTalentsChanged() state.spec = SD.GetEffectiveSpec(); state.racialDef, state.racialByName = C.GetPlayerRacialInfo(); self:ApplyLayout() end

function PR:HandleSlashCommand(cmd, arg)
    arg = (arg or ""):lower()
    local db = GetDB()
    if cmd == "util" then
        db.showUtilityRow = (arg == "on") or (arg ~= "off" and not db.showUtilityRow)
        self:ApplyLayout(); return true
    elseif cmd == "pi" and arg == "test" then
        state.piPreview = not state.piPreview; HUD:WakeUpdate(); return true
    end
    return false
end

-- =========================================================================
-- 5 Dynamic Priest Sidebar Tabs
-- =========================================================================
function PR:BuildSidebarTabs(O)
    local db = GetDB()
    local ch = GetCharDB()

    O.AddTab("pr_core", "Priest HUD", "Interface\\Icons\\Spell_Holy_PowerWordShield", function(p)
        O.CreateSectionHeader(p, "Arcs & Dynamic Cathedral Artwork", 0, -4, 452)
        O.CreateToggle(p, "Left Mana Arc", "Secret-safe curved Mana gauge.", 0, -26, 214, function() return db.showManaArc end, function(v) db.showManaArc = v; PR:ApplyLayout() end)
        O.CreateToggle(p, "Right Cast/Channel Arc", "Tints Holy / Disc / Shadow.", 234, -26, 214, function() return db.showCastArc end, function(v) db.showCastArc = v; PR:ApplyLayout() end)
        O.CreateToggle(p, "Cathedral Halo / Eclipse art", "Holy & Disc: Cathedral Halo • Shadow: Twilight Eclipse.", 0, -54, 224, function() return db.showClassArt end, function(v) db.showClassArt = v; PR:ApplyLayout() end)
        O.CreateToggle(p, "Show keybinds", "Action bar / macro keybind text.", 234, -54, 214, function() return db.showKeybinds end, function(v) db.showKeybinds = v end)
        O.CreateActionButton(p, "Test Halo Surge", 0, -90, 140, 24, function() TriggerHaloSurge(select(2, ActivePalette()), 1.15) end)
    end)

    O.AddTab("pr_spec", "Spec & Procs", "Interface\\Icons\\Spell_Holy_PrayerOfMendingtga", function(p)
        O.CreateSectionHeader(p, "Primary Row, Procs & Range/Mana Tints", 0, -4, 452)
        O.CreateToggle(p, "Show primary row", "Spec cooldowns, DoTs & Shadow Weaving.", 0, -26, 214, function() return db.showPrimaryRow end, function(v) db.showPrimaryRow = v; PR:ApplyLayout() end)
        O.CreateToggle(p, "Show procs row", "Focused Casting, Holy Purpose, Spirit Tap, PI.", 234, -26, 214, function() return db.showProcsRow end, function(v) db.showProcsRow = v; PR:ApplyLayout() end)
        O.CreateToggle(p, "Blue tint when OOM", "Highlight icons lacking mana.", 0, -54, 214, function() return db.tintOOM end, function(v) db.tintOOM = v end)
        O.CreateToggle(p, "Red tint out of range", "Highlight icons out of target range.", 234, -54, 214, function() return db.tintOOR end, function(v) db.tintOOR = v end)
        O.CreateActionButton(p, "Preview PI Ally Timer", 0, -90, 160, 24, function() state.piPreview = not state.piPreview; HUD:WakeUpdate() end)
    end)

    O.AddTab("pr_buffs", "Buffs & Utility", "Interface\\Icons\\Spell_Holy_InnerFire", function(p)
        O.CreateSectionHeader(p, "Buffs, Reminders & Utility Row", 0, -4, 452)
        O.CreateToggle(p, "Show buff row", "Fort, Inner Fire (charges!), Spirit, SP, Form.", 0, -26, 214, function() return db.showBuffRow end, function(v) db.showBuffRow = v; PR:ApplyLayout() end)
        O.CreateToggle(p, "Missing buff strip", "OOC reminder line for missing buffs.", 234, -26, 214, function() return db.showWarnings end, function(v) db.showWarnings = v end)
        O.CreateToggle(p, "Show utility row", "Scream, Fade, Fear Ward + Shadow SW:D/Silence.", 0, -54, 214, function() return db.showUtilityRow end, function(v) db.showUtilityRow = v; PR:ApplyLayout() end)
    end)

    O.AddTab("pr_extra", "Add Other Specs", "Interface\\Icons\\Spell_Holy_PowerInfusion", function(p)
        O.CreateSectionHeader(p, "Track Spells From Other Specs", 0, -4, 452)
        for i, nm in ipairs(CROSS_SPEC_CHOICES) do
            local col = (i % 2 == 1) and 0 or 234
            local rowY = -26 - math.floor((i - 1) / 2) * 28
            O.CreateToggle(p, nm, "Show in your current spec's primary row.", col, rowY, 214,
                function() return ch.extraSpells[nm] == true end,
                function(v) ch.extraSpells[nm] = v; HUD:WakeUpdate() end)
        end
    end)

    O.AddTab("pr_misc", "Potions & Racials", "Interface\\Icons\\INV_Potion_76", function(p)
        O.CreateSectionHeader(p, "Consumables & Racials", 0, -4, 452)
        O.CreateToggle(p, "Show Mana Potions", "Shows best carried potion + count.", 0, -26, 214, function() return db.showManaPotion end, function(v) db.showManaPotion = v end)
        O.CreateToggle(p, "Show Racials", "Includes Touch of Weakness & Dark Sacrifice.", 234, -26, 214, function() return db.showRacials end, function(v) db.showRacials = v end)
    end)
end

function PR:PrintDebug()
    local _, potCnt = BestManaPotion()
    HUD:Print(string.format("Priest v2: Spec=%s Shadowform=%s Mana=%.0f%%(secret=%s) ManaPots=%d",
        tostring(state.spec), tostring(state.inShadowform), state.manaPct, tostring(state.manaSecret), potCnt))
end
