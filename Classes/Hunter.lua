-- JimJimHUD: Hunter v2.0 Class Module (Nock Parity, Zero Ace3 + Wildwood Bow & Fletching Living Art!)
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector
local AE = HUD.ArcEngine
local CM = HUD.CooldownManager
local EM = HUD.EditMode

local H = {}
HUD:RegisterClassModule("HUNTER", H)

H.classToken = "HUNTER"
H.icon = "Interface\\Icons\\INV_Weapon_Bow_07"
H.isV2 = true
H.capabilities = { tankCapable = false, hasRunReport = true, usesSwingTimer = false, usesCooldownManager = true }

local HT_RING = HUD.MEDIA_PATH .. "Hunter\\HunterRingFrame"
local THEME = {
    emerald    = { 0.22, 0.84, 0.42 },
    amber      = { 0.96, 0.66, 0.14 },
    gold       = { 1.00, 0.86, 0.30 },
    manaBlue   = { 0.28, 0.58, 0.98 },
    deadRed    = { 0.98, 0.24, 0.22 },
    sweetCyan  = { 0.28, 0.90, 0.82 },
    trackDark  = { 0.04, 0.06, 0.04, 0.86 },
    trimForest = { 0.46, 0.78, 0.38, 0.70 },
}

-- =========================================================================
-- Exact WoW Forever (16001) Hunter Catalog (from Nock/Forever)
-- =========================================================================
local SPELL_AUTO_SHOT  = 75
local SPELL_WING_CLIP  = 2974
local SPELL_RAPTOR     = 2973
local SPELL_MARK       = 1130
local SPELL_RAPID_FIRE = 3045
local SPELL_FEIGN      = 5384
local SPELL_GROWL      = 2649
local SPELL_LONE_WOLF  = 415370
local SPELL_TRUESHOT   = 1299346

-- Combat-plain Forever range ladder items (pre-requested on login!)
local RANGE_ITEMS = {
    { key = "i8149",  id = 8149  }, -- ~7y melee fallback
    { key = "i9606",  id = 9606  }, -- ~10y weave sweet-spot outer edge
    { key = "i10645", id = 10645 }, -- ~20y
    { key = "i13289", id = 13289 }, -- ~25y
    { key = "i7734",  id = 7734  }, -- ~30y
    { key = "i18904", id = 18904 }, -- ~35y
    { key = "i4945",  id = 4945  }, -- ~40y
}

local ASPECT_NAMES = {
    "Aspect of the Hawk", "Aspect of the Monkey", "Aspect of the Cheetah",
    "Aspect of the Pack", "Aspect of the Beast", "Aspect of the Wild",
}
local STING_NAMES = { "Serpent Sting", "Viper Sting", "Scorpid Sting" }

local COOLDOWN_LIST = {
    { name = "Raptor Strike",       id = 2973,    melee = true, icon = 132223 },
    { name = "Arcane Shot",         id = 3044,    icon = 132218 },
    { name = "Summon Hawk",         id = 1293241, icon = 132158 },
    { name = "Hydra Shot",          id = 1293020, icon = 132215 },
    { name = "Multi-Shot",          id = 2643,    icon = 132330 },
    { name = "Aimed Shot",          id = 19434,   icon = 135130 },
    { name = "Rapid Fire",          id = 3045,    icon = 132208 },
    { name = "Bestial Wrath",       id = 19574,   icon = 132127 },
    { name = "Sniper Shot",         id = 1310687, icon = 132325 },
    { name = "Strider Kick",        id = 1317257, melee = true, icon = 132296 },
    { name = "Concussive Shot",     id = 5116,    icon = 135860 },
    { name = "Feign Death",         id = 5384,    icon = 132293 },
    { name = "Freezing Trap",       id = 1499,    icon = 135834 },
    { name = "Tranquilizing Shot",  id = 19801,   icon = 136020 },
    { name = "Deterrence",          id = 19263,   icon = 132369 },
    { name = "Intimidation",        id = 19577,   icon = 132111 },
    { name = "Scatter Shot",        id = 19503,   icon = 132153 },
}

local DEFAULT_HT_DB = {
    showClassArt       = true,
    showManaArc        = true,
    showAutoArc        = true,
    showSwingBars      = true,
    swingFillMode      = "CONVERGE", -- "CONVERGE" or "LTR"
    showRangeFinder    = true,
    deadZoneSound      = true,
    showPetBar         = true,
    showCooldowns      = true,
    showAuras          = true,
    showWarnings       = true,
    showKeybinds       = true,
    ammoThreshold      = 400,
    petMendHpPct       = 45,
    lowManaPct         = 20,
    warnGrowlInstance  = true,
    warnTranqFrenzy    = true,
    warnNoAspect       = true,
    warnTrueshot       = true,
    warnNotAttacking   = true,
    warnDeadZone       = true,
}

local function GetDB()
    return HUD:GetClassDB("HUNTER", DEFAULT_HT_DB)
end

local state = {
    spec = "Beast Mastery",
    manaPct = 100,
    manaSecret = false,
    -- Ranged & Melee swing timing (PLAYER_SWING driven!)
    rangedStart = 0,
    rangedEnd = 0,
    rangedDur = 2.8,
    rangedOn = false,
    meleeStart = 0,
    meleeEnd = 0,
    meleeDur = 2.6,
    meleeOn = false,
    -- Cast / Feign Death
    casting = false,
    castStart = 0,
    castEnd = 0,
    castName = "",
    feigning = false,
    feignEnd = 0,
    -- Range finder (ONLY probed inside OnUpdate, never inside PLAYER_TARGET_CHANGED!)
    rangeZone = nil, -- "MELEE", "CLOSE", "WEAVE", "RANGED", "LONG"
    rangeLabel = "",
    approxYards = nil,
    prevInDeadZone = false,
    rangeTimer = 0,
    deadZoneSince = nil,
    notAttackingSince = nil,
    petIdleSince = nil,
    -- Pet & Lone Wolf
    petAlive = false,
    petExists = false,
    petDead = false,
    petHpPct = 100,
    petHappiness = nil,
    loneWolf = false,
    growlAutocast = false,
    mendPetExp = 0,
    frenzyExp = 0,
    -- Ammo, buffs, target
    ammoCount = nil,
    ammoIcon = 132382,
    activeAspect = nil,
    trueshotUp = false,
    trueshotTalented = false,
    rapidFireExp = 0,
    quickShotsExp = 0,
    targetSting = nil,
    targetMark = false,
    targetFrenzied = false,
    -- Visual surge
    surgeStart = 0,
    surgeDur = 1.0,
    surgeColor = THEME.emerald,
    pulsePhase = 0,
    -- Modes
    editShown = false,
    swingPreview = false,
    rangePreview = false,
    racialByName = nil,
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

local function TriggerSurge(color, dur)
    state.surgeColor = color or THEME.emerald
    state.surgeStart = GetTime()
    state.surgeDur = dur or 0.95
    HUD:WakeUpdate()
end

local function PlainBool(v)
    if v == nil or C.IsSecret(v) then return nil end
    if type(v) == "boolean" then return v end
    if v == 1 then return true elseif v == 0 then return false end
    return nil
end

local function SpellInRangeSafe(idOrName, unit)
    unit = unit or "target"
    if C_Spell and C_Spell.IsSpellInRange then
        local ok, r = pcall(C_Spell.IsSpellInRange, idOrName, unit)
        if ok then return PlainBool(r) end
    end
    return nil
end

local function ItemInRangeSafe(id, unit)
    unit = unit or "target"
    if C_Item and C_Item.IsItemInRange then
        local ok, r = pcall(C_Item.IsItemInRange, id, unit)
        if ok then return PlainBool(r) end
    end
    return nil
end

local function IsHostileTarget()
    if not UnitExists or not UnitExists("target") then return false end
    local dead = UnitIsDeadOrGhost and PlainBool(UnitIsDeadOrGhost("target"))
    if dead then return false end
    return UnitCanAttack and PlainBool(UnitCanAttack("player", "target")) == true
end

local function RefreshKnownSpells()
    state.racialByName = select(2, C.GetPlayerRacialInfo())
    state.loneWolf = C.HasTalentByName("Lone Wolf") or C.IsSpellIDKnown(SPELL_LONE_WOLF)
    state.trueshotTalented = C.HasTalentByName("Trueshot Aura") or C.IsSpellIDKnown(SPELL_TRUESHOT)
    wipe(state.knownCDs)
    for _, def in ipairs(COOLDOWN_LIST) do
        if C.IsSpellKnownByName(def.name) or C.IsSpellIDKnown(def.id) then
            state.knownCDs[#state.knownCDs + 1] = def
        end
    end
end

local function CheckGrowlAutocast()
    if not state.petAlive or not GetPetActionInfo then return false end
    for i = 1, 10 do
        local ok, name, _, _, _, _, autoCastState = pcall(GetPetActionInfo, i)
        if ok and not C.IsSecret(name) and name == "Growl" then
            return PlainBool(autoCastState) == true
        end
    end
    return false
end

local function InDungeonOrRaid()
    if not IsInInstance then return false end
    local ok, inInst, iType = pcall(IsInInstance)
    return ok and inInst and (iType == "party" or iType == "raid")
end

-- Safe deferred Range Finder probe (runs ONLY inside OnUpdate on live hostile targets!)
local function ProbeRange()
    local db = GetDB()
    if state.rangePreview then
        local cycle = math.floor(GetTime() / 2.2) % 5
        if cycle == 0 then state.rangeZone = "MELEE"; state.rangeLabel = "MELEE 0-5y"; state.approxYards = 4
        elseif cycle == 1 then state.rangeZone = "CLOSE"; state.rangeLabel = "DEAD ZONE!"; state.approxYards = 6
        elseif cycle == 2 then state.rangeZone = "WEAVE"; state.rangeLabel = "WEAVE 8-10y"; state.approxYards = 9
        elseif cycle == 3 then state.rangeZone = "RANGED"; state.rangeLabel = "RANGED ~25y"; state.approxYards = 25
        else state.rangeZone = "LONG"; state.rangeLabel = "OUT OF RANGE!"; state.approxYards = 42 end
        return
    end
    if not IsHostileTarget() then
        state.rangeZone = nil; state.rangeLabel = ""; state.approxYards = nil
        state.prevInDeadZone = false
        return
    end

    local melee = SpellInRangeSafe(SPELL_WING_CLIP)
    if melee == nil then melee = ItemInRangeSafe(8149) end
    local shoot = SpellInRangeSafe(SPELL_AUTO_SHOT)
    local in10 = ItemInRangeSafe(9606)
    local in20 = ItemInRangeSafe(10645)
    local in25 = ItemInRangeSafe(13289)
    local in28 = CheckInteractDistance and PlainBool(CheckInteractDistance("target", 4)) or nil
    local in30 = ItemInRangeSafe(7734)
    local in35 = ItemInRangeSafe(18904)
    local in40 = ItemInRangeSafe(4945)

    local zone, label, yds
    if melee == true then
        zone, label, yds = "MELEE", "MELEE 0-5y", 5
    elseif shoot == true then
        if in10 == true then
            zone, label, yds = "WEAVE", "WEAVE 8-10y", 9
        else
            if in20 then yds = 20
            elseif in25 then yds = 25
            elseif in28 then yds = 28
            elseif in30 then yds = 30
            elseif in35 then yds = 35
            elseif in40 then yds = 40
            else yds = 35 end
            zone, label = "RANGED", string.format("RANGED ~%dy", yds)
        end
    else
        -- Cannot shoot and not in melee => either Dead Zone (5-8y) or Out of Range (>35y)
        if in10 == true or in20 == true then
            zone, label, yds = "CLOSE", "DEAD ZONE!", 6
        else
            zone, label, yds = "LONG", "OUT OF RANGE!", 42
        end
    end

    -- Dead Zone enter / leave sound cues + visual crimson flash
    local nowDZ = (zone == "CLOSE")
    if nowDZ and not state.prevInDeadZone then
        if db.deadZoneSound then C.PlayAlertSound((SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959) end
        TriggerSurge(THEME.deadRed, 0.85)
    elseif (not nowDZ) and state.prevInDeadZone and (zone == "WEAVE" or zone == "RANGED") then
        if db.deadZoneSound then C.PlayAlertSound((SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) or 856) end
    end
    state.prevInDeadZone = nowDZ
    state.rangeZone, state.rangeLabel, state.approxYards = zone, label, yds
end

local function SyncPlayerPetTarget()
    local now = GetTime()
    -- Ammo
    if GetInventoryItemCount then
        local ok, cnt = pcall(GetInventoryItemCount, "player", 0)
        if ok and not C.IsSecret(cnt) then state.ammoCount = C.SafeNumber(cnt) end
    end
    if GetInventoryItemTexture then
        local ok, tx = pcall(GetInventoryItemTexture, "player", 0)
        if ok and tx and not C.IsSecret(tx) then state.ammoIcon = tx end
    end

    -- Player buffs (Aspect, Trueshot Aura, Rapid Fire, Quick Shots, Feign Death)
    state.activeAspect = nil
    state.trueshotUp = false
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        local hidden = false
        for i = 1, 40 do
            local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
            if not ok or not a then break end
            local nm = C.SafeString(a.name)
            local exp = C.SafeNumber(a.expirationTime) or 0
            if not nm then
                hidden = true
            else
                for _, asp in ipairs(ASPECT_NAMES) do
                    if nm == asp then state.activeAspect = nm; break end
                end
                if nm == "Trueshot Aura" then state.trueshotUp = true
                elseif nm == "Rapid Fire" then state.rapidFireExp = exp
                elseif nm == "Quick Shots" then state.quickShotsExp = exp
                elseif nm == "Feign Death" then state.feigning = true; state.feignEnd = exp end
            end
        end
        if hidden and CM then
            local rf = CM:ReadTrackedBuff("Rapid Fire")
            if rf and rf.tracked and rf.active and rf.startTime and rf.duration then
                state.rapidFireExp = rf.startTime + rf.duration
            end
        end
    end

    -- Target debuffs (Sting, Hunter's Mark, Frenzy/Enrage for Tranq Shot!)
    state.targetSting = nil
    state.targetMark = false
    state.targetFrenzied = false
    if IsHostileTarget() and C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        for i = 1, 40 do
            local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, "target", i, "HARMFUL")
            if not ok or not a then break end
            local nm = C.SafeString(a.name)
            if nm then
                if nm == "Hunter's Mark" then state.targetMark = true end
                for _, st in ipairs(STING_NAMES) do
                    if nm == st then state.targetSting = nm; break end
                end
            end
        end
        for i = 1, 40 do
            local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, "target", i, "HELPFUL")
            if not ok or not a then break end
            local nm = C.SafeString(a.name)
            if nm and (nm:find("Frenzy") or nm:find("Enrage")) then
                state.targetFrenzied = true
                break
            end
        end
    end

    -- Pet state (existence, dead, health %, happiness, Growl autocast, Mend Pet, Frenzy)
    state.petExists = UnitExists and PlainBool(UnitExists("pet")) == true
    state.petDead = state.petExists and UnitIsDead and PlainBool(UnitIsDead("pet")) == true
    state.petAlive = state.petExists and not state.petDead
    if state.petAlive then
        if UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
            local ok, pct = pcall(UnitHealthPercent, "pet", false, CurveConstants.ScaleTo100)
            if ok and not C.IsSecret(pct) and type(pct) == "number" then state.petHpPct = pct end
        elseif UnitHealth and UnitHealthMax then
            local h, m = C.SafeNumber(UnitHealth("pet")), C.SafeNumber(UnitHealthMax("pet"))
            if h and m and m > 0 then state.petHpPct = (h / m) * 100 end
        end
        if C_PetInfo and C_PetInfo.GetPetHappiness then
            local ok, hap = pcall(C_PetInfo.GetPetHappiness)
            if ok and not C.IsSecret(hap) then state.petHappiness = C.SafeNumber(hap) end
        end
        state.growlAutocast = InDungeonOrRaid() and CheckGrowlAutocast() or false
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            for i = 1, 20 do
                local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, "pet", i, "HELPFUL")
                if not ok or not a then break end
                local nm = C.SafeString(a.name)
                local exp = C.SafeNumber(a.expirationTime) or 0
                if nm == "Mend Pet" then state.mendPetExp = exp
                elseif nm == "Frenzy" then state.frenzyExp = exp end
            end
        end
    else
        state.petHpPct = 0
        state.petHappiness = nil
        state.growlAutocast = false
    end
end

local function CreateCrosshairTile(parent, size)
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
    ring:SetTexture(HT_RING)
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

-- =========================================================================
-- Init
-- =========================================================================
function H:Init(parentAnchor)
    self.anchor = parentAnchor
    state.spec = SD.GetEffectiveSpec()
    RefreshKnownSpells()

    -- Pre-request Forever range ladder items so cold item cache never blanks range finder!
    if C_Item and C_Item.RequestLoadItemDataByID then
        for _, it in ipairs(RANGE_ITEMS) do pcall(C_Item.RequestLoadItemDataByID, it.id) end
    end

    local root = CreateFrame("Frame", "JimJimHUDHunterRoot", parentAnchor)
    root:SetAllPoints(parentAnchor)
    self.root = root

    -- 1. Bespoke Wildwood Bow & Fletching Artwork + Arrow-Flight Surge
    self.artLeft = root:CreateTexture(nil, "BACKGROUND", nil, -4)
    self.artLeft:SetTexture(HUD.MEDIA_PATH .. "Hunter\\HunterWildLeft")
    self.artRight = root:CreateTexture(nil, "BACKGROUND", nil, -4)
    self.artRight:SetTexture(HUD.MEDIA_PATH .. "Hunter\\HunterWildRight")
    self.surgeLeft = root:CreateTexture(nil, "BACKGROUND", nil, -3)
    self.surgeLeft:SetTexture(HUD.MEDIA_PATH .. "Hunter\\HunterSurgeLeft")
    self.surgeLeft:SetBlendMode("ADD"); self.surgeLeft:SetAlpha(0)
    self.surgeRight = root:CreateTexture(nil, "BACKGROUND", nil, -3)
    self.surgeRight:SetTexture(HUD.MEDIA_PATH .. "Hunter\\HunterSurgeRight")
    self.surgeRight:SetBlendMode("ADD"); self.surgeRight:SetAlpha(0)

    -- 2. Left Curved Mana Arc (Secret-Safe!)
    self.manaArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDHunterManaArc",
        side = "LEFT", radius = 155, thickness = 15, segments = 64,
        trackColor = THEME.trackDark, trimColor = THEME.trimForest,
        fillColor = THEME.manaBlue, fillColorEnd = { 0.45, 0.78, 1.0 },
    })
    self.manaArc:EnableNativeStatusBar()

    -- 3. Right Curved Auto Shot / Cast / Feign Death Arc + Inner Racial Arc
    self.autoArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDHunterAutoArc",
        side = "RIGHT", radius = 155, thickness = 15, segments = 64,
        trackColor = THEME.trackDark, trimColor = THEME.trimForest,
        fillColor = THEME.amber, fillColorEnd = THEME.gold,
    })
    self.racialArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDHunterRacialArc",
        side = "RIGHT", radius = 136, thickness = 5, segments = 36,
        showBackdrop = false, showSpark = false, fillColor = THEME.emerald,
    })

    -- 4. Dual Ranged Auto Shot (w/ 0.5s Clip Zone!) & Melee Weave Swing Timer Bar (ht_swing)
    local swFrame = CreateFrame("Frame", "JimJimHUDHunterSwing", UIParent, C.BACKDROP_TEMPLATE)
    swFrame:SetSize(256, 30)
    swFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -148)
    if swFrame.SetBackdrop then
        swFrame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        swFrame:SetBackdropColor(0.04, 0.05, 0.04, 0.88)
        swFrame:SetBackdropBorderColor(THEME.trimForest[1], THEME.trimForest[2], THEME.trimForest[3], 0.90)
    end
    -- Ranged lane (top 16px)
    local rBar = CreateFrame("StatusBar", nil, swFrame)
    rBar:SetPoint("TOPLEFT", 2, -2); rBar:SetPoint("TOPRIGHT", -2, -2); rBar:SetHeight(15)
    rBar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    rBar:SetStatusBarColor(THEME.amber[1], THEME.amber[2], THEME.amber[3], 0.95)
    rBar:SetMinMaxValues(0, 1)
    -- Red 0.5s Auto Shot Clip Zone overlay + Orange Multi-Shot clip line
    local clipZone = rBar:CreateTexture(nil, "OVERLAY")
    clipZone:SetColorTexture(0.95, 0.18, 0.16, 0.42)
    clipZone:SetHeight(15)
    rBar.clipZone = clipZone
    local clipLine = rBar:CreateTexture(nil, "OVERLAY", nil, 2)
    clipLine:SetColorTexture(1.0, 0.82, 0.25, 0.95)
    clipLine:SetSize(2, 15)
    rBar.clipLine = clipLine
    local rText = rBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    rText:SetPoint("CENTER")
    local rfnt = rText:GetFont(); if rfnt then rText:SetFont(rfnt, 10, "OUTLINE") end
    rBar.text = rText
    -- Melee weave lane (bottom 8px: emerald = Raptor ready, white = auto weave)
    local mBar = CreateFrame("StatusBar", nil, swFrame)
    mBar:SetPoint("BOTTOMLEFT", 2, 2); mBar:SetPoint("BOTTOMRIGHT", -2, 2); mBar:SetHeight(8)
    mBar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    mBar:SetMinMaxValues(0, 1)
    swFrame.rBar = rBar; swFrame.mBar = mBar
    self.swFrame = swFrame

    -- 5. Range Finder Proximity Bar w/ Dead Zone & Weave Sweet Spot (ht_range)
    local rf = CreateFrame("Frame", "JimJimHUDHunterRange", UIParent, C.BACKDROP_TEMPLATE)
    rf:SetSize(256, 20)
    rf:SetPoint("CENTER", UIParent, "CENTER", 0, -118)
    if rf.SetBackdrop then
        rf:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        rf:SetBackdropColor(0.04, 0.05, 0.04, 0.88)
        rf:SetBackdropBorderColor(0.42, 0.56, 0.36, 0.90)
    end
    local segSpecs = {
        { key = "MELEE",  w = 42, x = 2,   c = { 0.28, 0.86, 0.44 } },
        { key = "CLOSE",  w = 34, x = 45,  c = { 0.98, 0.24, 0.22 } },
        { key = "WEAVE",  w = 32, x = 80,  c = { 0.28, 0.90, 0.82 } },
        { key = "RANGED", w = 104,x = 113, c = { 0.96, 0.68, 0.14 } },
        { key = "LONG",   w = 36, x = 218, c = { 0.88, 0.22, 0.22 } },
    }
    rf.segs = {}
    for _, sp in ipairs(segSpecs) do
        local tex = rf:CreateTexture(nil, "ARTWORK")
        tex:SetSize(sp.w, 14); tex:SetPoint("LEFT", sp.x, 0)
        tex:SetColorTexture(sp.c[1], sp.c[2], sp.c[3], 0.18)
        rf.segs[sp.key] = { tex = tex, col = sp.c }
    end
    rf.label = rf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    rf.label:SetPoint("CENTER")
    local lfnt = rf.label:GetFont(); if lfnt then rf.label:SetFont(lfnt, 10, "OUTLINE") end
    rf.label:SetShadowOffset(1, -1); rf.label:SetShadowColor(0, 0, 0, 1)
    self.rangeFrame = rf

    -- 6. Pet Status & Happiness Bar (ht_pet — sleek full-width bar aligned below Swing!)
    local petFrame = CreateFrame("Frame", "JimJimHUDHunterPet", UIParent, C.BACKDROP_TEMPLATE)
    petFrame:SetSize(256, 18)
    petFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -172)
    if petFrame.SetBackdrop then
        petFrame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        petFrame:SetBackdropColor(0.04, 0.06, 0.04, 0.88)
        petFrame:SetBackdropBorderColor(0.36, 0.68, 0.36, 0.90)
    end
    petFrame.bar = CreateFrame("StatusBar", nil, petFrame)
    petFrame.bar:SetPoint("TOPLEFT", 2, -2); petFrame.bar:SetPoint("BOTTOMRIGHT", -2, 2)
    petFrame.bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    petFrame.bar:SetStatusBarColor(THEME.emerald[1], THEME.emerald[2], THEME.emerald[3], 0.90)
    petFrame.bar:SetMinMaxValues(0, 100)
    petFrame.text = petFrame.bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    petFrame.text:SetPoint("CENTER")
    local pfnt = petFrame.text:GetFont(); if pfnt then petFrame.text:SetFont(pfnt, 10, "OUTLINE") end
    self.petFrame = petFrame

    -- 7. Cooldown Grid (ht_cooldowns, up to 10 icons, centered clear of unit frames!)
    local cdFrame = CreateFrame("Frame", "JimJimHUDHunterCDs", UIParent)
    cdFrame:SetSize(336, 36)
    cdFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -206)
    cdFrame.tiles = {}
    for i = 1, 10 do
        local tile = CreateCrosshairTile(cdFrame, 30)
        tile:SetPoint("LEFT", (i - 1) * 34, 0)
        tile:Hide()
        cdFrame.tiles[i] = tile
    end
    self.cdFrame = cdFrame

    -- 8. Target Debuffs, Aspect, Trueshot & Ammo Row (ht_auras)
    local auraFrame = CreateFrame("Frame", "JimJimHUDHunterAuras", UIParent)
    auraFrame:SetSize(222, 36)
    auraFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 146)
    auraFrame.tiles = {}
    for i = 1, 6 do
        local tile = CreateCrosshairTile(auraFrame, 32)
        tile:SetPoint("LEFT", (i - 1) * 37, 0)
        tile:Hide()
        auraFrame.tiles[i] = tile
    end
    self.auraFrame = auraFrame

    -- 9. Alert Warning Squares Row (ht_warnings)
    local warnFrame = CreateFrame("Frame", "JimJimHUDHunterWarnings", UIParent)
    warnFrame:SetSize(260, 26)
    warnFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 104)
    warnFrame.text = warnFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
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
        Reg("ht_swing",     swFrame,    "Auto Shot & Melee Bars",  0, -142, "ht_core")
        Reg("ht_range",     rf,         "Range & Dead Zone Bar",   0, -116, "ht_range")
        Reg("ht_pet",       petFrame,   "Pet Health & Happiness",  0, -172, "ht_pet")
        Reg("ht_cooldowns", cdFrame,    "Hunter Cooldowns",        0, -206, "ht_cd")
        Reg("ht_auras",     auraFrame,  "Aspect / Sting / Ammo",   0,  148, "ht_auras")
        Reg("ht_warnings",  warnFrame,  "Hunter Warnings",         0,  104, "ht_pet")
    end

    -- Events (ZERO CLEU!)
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_SWING")
    ev:RegisterEvent("START_AUTOREPEAT_SPELL")
    ev:RegisterEvent("STOP_AUTOREPEAT_SPELL")
    ev:RegisterEvent("PLAYER_ENTER_COMBAT")
    ev:RegisterEvent("PLAYER_LEAVE_COMBAT")
    ev:RegisterEvent("PLAYER_TARGET_CHANGED")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    ev:RegisterUnitEvent("UNIT_AURA", "player")
    ev:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
    ev:RegisterUnitEvent("UNIT_COMBAT", "player")
    ev:RegisterEvent("UNIT_PET")
    ev:RegisterUnitEvent("UNIT_HEALTH", "pet")
    ev:RegisterEvent("BAG_UPDATE_DELAYED")
    ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
        local now = GetTime()
        if event == "PLAYER_SWING" then
            local rType = (Enum and Enum.PlayerSwingType and Enum.PlayerSwingType.Ranged) or 2
            local mhType = (Enum and Enum.PlayerSwingType and Enum.PlayerSwingType.MainHand) or 0
            local dur = C.SafeNumber(arg1)
            local stype = C.SafeNumber(arg2)
            if stype == rType then
                if dur and dur > 0.4 then state.rangedDur = dur end
                state.rangedStart = now; state.rangedEnd = now + state.rangedDur
                if HUD.RunReport then HUD.RunReport:RecordMetric("autoShots", 1) end
            elseif stype == mhType or stype == nil then
                if dur and dur > 0.4 then state.meleeDur = dur end
                state.meleeStart = now; state.meleeEnd = now + state.meleeDur
            end
            HUD:WakeUpdate()
        elseif event == "UNIT_COMBAT" and arg1 == "player" and not C.IsSecret(arg2) and arg2 == "PARRY" then
            if state.meleeEnd > now and state.meleeDur > 0.3 then
                local rem = state.meleeEnd - now
                local fl = state.meleeDur * 0.20
                if rem > fl then
                    state.meleeEnd = now + math.max(fl, rem - state.meleeDur * 0.40)
                    state.meleeStart = state.meleeEnd - state.meleeDur
                end
            end
        elseif event == "START_AUTOREPEAT_SPELL" then state.rangedOn = true; HUD:WakeUpdate()
        elseif event == "STOP_AUTOREPEAT_SPELL" then state.rangedOn = false
        elseif event == "PLAYER_ENTER_COMBAT" then state.meleeOn = true; HUD:WakeUpdate()
        elseif event == "PLAYER_LEAVE_COMBAT" then state.meleeOn = false
        elseif event == "PLAYER_TARGET_CHANGED" then
            -- Never probe range synchronously inside PLAYER_TARGET_CHANGED! Defer to next OnUpdate.
            state.rangeTimer = 1.0
            HUD:WakeUpdate()
        elseif event == "UNIT_SPELLCAST_START" then
            if UnitCastingInfo then
                local ok, nm, _, _, sMS, eMS = pcall(UnitCastingInfo, "player")
                if ok and not C.IsSecret(sMS) and not C.IsSecret(eMS) then
                    local s, e = C.SafeNumber(sMS), C.SafeNumber(eMS)
                    if s and e and e > s then
                        state.casting = true; state.castStart = s / 1000; state.castEnd = e / 1000
                        state.castName = C.SafeString(nm) or ""
                        HUD:SetCasting(true)
                    end
                end
            end
        elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED" then
            state.casting = false; HUD:SetCasting(false)
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            local sid = C.SafeNumber(arg3)
            if sid == SPELL_RAPID_FIRE then
                state.rapidFireExp = now + 15; TriggerSurge(THEME.gold, 1.15)
                if HUD.RunReport then HUD.RunReport:RecordMetric("rapidFireUsed", 1) end
            elseif sid == 19574 then TriggerSurge(THEME.amber, 1.15); if HUD.RunReport then HUD.RunReport:RecordMetric("bwUsed", 1) end
            elseif sid == 19801 then TriggerSurge(THEME.sweetCyan, 0.9); if HUD.RunReport then HUD.RunReport:RecordMetric("tranqUsed", 1) end
            elseif sid == SPELL_FEIGN then state.feigning = true; state.feignEnd = now + 360; if HUD.RunReport then HUD.RunReport:RecordMetric("fdUsed", 1) end
            elseif sid == 136 then if HUD.RunReport then HUD.RunReport:RecordMetric("mendPetUsed", 1) end
            elseif sid == SPELL_RAPTOR then TriggerSurge(THEME.emerald, 0.75); if HUD.RunReport then HUD.RunReport:RecordMetric("raptorWeaves", 1) end
            elseif sid == 2643 or sid == 19434 then TriggerSurge(THEME.amber, 0.8); if HUD.RunReport then HUD.RunReport:RecordMetric("aimedMultiCast", 1) end end
            HUD:WakeUpdate()
        else
            HUD:WakeUpdate()
        end
    end)

    self:ApplyLayout()
end

function H:ApplyLayout()
    if not self.root then return end
    local db = GetDB()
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
    self.manaArc:SetGeometry(R, 15); self.manaArc:SetShown(db.showManaArc ~= false)
    self.autoArc:SetGeometry(R, 15); self.autoArc:SetShown(db.showAutoArc ~= false)
    self.racialArc:SetGeometry(math.max(96, R - 19), 5)
    self.swFrame:SetShown(db.showSwingBars ~= false)
    self.rangeFrame:SetShown(db.showRangeFinder ~= false)
    self.petFrame:SetShown(db.showPetBar ~= false)
    self.cdFrame:SetShown(db.showCooldowns ~= false)
    self.auraFrame:SetShown(db.showAuras ~= false)
end

function H:IsIdle()
    if state.casting or state.feigning or state.editShown or state.swingPreview or state.rangePreview then return false end
    local now = GetTime()
    if state.rangedEnd > now or state.meleeEnd > now then return false end
    if (now - (state.surgeStart or 0)) < (state.surgeDur or 0) then return false end
    return true
end

function H:OnUpdate(elapsed)
    if not self.root then return end
    local db = GetDB()
    local now = GetTime()

    state.rangeTimer = state.rangeTimer + elapsed
    if state.rangeTimer >= 0.12 then
        state.rangeTimer = 0
        SyncPlayerPetTarget()
        if db.showRangeFinder ~= false then ProbeRange() end
    end

    if HUD.inCombat and HUD.RunReport then
        if state.targetSting then HUD.RunReport:AddUptime("stingUp", elapsed) end
        if state.targetMark then HUD.RunReport:AddUptime("markUp", elapsed) end
        if state.rangeZone == "CLOSE" then HUD.RunReport:AddUptime("deadZoneSec", elapsed) end
    end

    -- 1. Left Mana Arc (secret-safe!)
    if db.showManaArc ~= false and UnitPower and UnitPowerMax then
        local rawCur, rawMax = UnitPower("player", 0), UnitPowerMax("player", 0)
        if C.IsSecret(rawCur) or C.IsSecret(rawMax) then
            state.manaSecret = true
            self.manaArc:SetNativeSecretValue(rawCur, rawMax, THEME.manaBlue[1], THEME.manaBlue[2], THEME.manaBlue[3])
            pcall(self.manaArc.valueText.SetFormattedText, self.manaArc.valueText, "%d", rawCur)
            self.manaArc.labelText:SetText("MANA")
        else
            state.manaSecret = false
            local cur, mx = C.SafeNumber(rawCur) or 0, math.max(1, C.SafeNumber(rawMax) or 1)
            state.manaPct = (cur / mx) * 100
            self.manaArc:SetValue(cur / mx)
            self.manaArc.valueText:SetText(string.format("%d%%", math.floor(state.manaPct + 0.5)))
            self.manaArc.labelText:SetText("MANA")
        end
    end

    -- 2. Right Auto Shot / Cast / Feign Death Arc
    if db.showAutoArc ~= false then
        if state.feigning and state.feignEnd > now then
            local rem = state.feignEnd - now
            self.autoArc:SetColor(0.65, 0.72, 0.88)
            self.autoArc:SetValue(math.min(1, rem / 360))
            self.autoArc.valueText:SetText(FormatShort(rem))
            self.autoArc.labelText:SetText("FEIGN DEATH")
        elseif state.casting and state.castEnd > now then
            local pct = (now - state.castStart) / math.max(0.1, state.castEnd - state.castStart)
            self.autoArc:SetColor(THEME.gold[1], THEME.gold[2], THEME.gold[3])
            self.autoArc:SetValue(pct)
            self.autoArc.valueText:SetText(string.format("%.1f", math.max(0, state.castEnd - now)))
            self.autoArc.labelText:SetText(state.castName:sub(1, 12):upper())
        elseif state.rangedEnd > now then
            local pct = (now - state.rangedStart) / math.max(0.1, state.rangedEnd - state.rangedStart)
            self.autoArc:SetColor(THEME.amber[1], THEME.amber[2], THEME.amber[3])
            self.autoArc:SetValue(pct)
            self.autoArc.valueText:SetText(string.format("%.1f", state.rangedEnd - now))
            self.autoArc.labelText:SetText("AUTO SHOT")
        else
            self.autoArc:SetValue(0)
            self.autoArc.valueText:SetText("")
            self.autoArc.labelText:SetText("")
        end
    end

    -- 3. Dual Ranged Auto Shot (w/ 0.5s Clip Zone!) & Melee Weave Bar
    if db.showSwingBars ~= false then
        local rPct, rRem, rDur = 0, 0, state.rangedDur
        local mPct = 0
        if state.swingPreview then
            rDur = 2.8
            rPct = (now % rDur) / rDur
            rRem = rDur * (1 - rPct)
            mPct = (now % 2.4) / 2.4
        else
            if state.rangedEnd > now then
                rPct = math.max(0, math.min(1, (now - state.rangedStart) / math.max(0.1, state.rangedDur)))
                rRem = state.rangedEnd - now
            end
            if state.meleeEnd > now then
                mPct = math.max(0, math.min(1, (now - state.meleeStart) / math.max(0.1, state.meleeDur)))
            end
        end
        local bw = self.swFrame.rBar:GetWidth() or 252
        local clipFrac = math.min(0.48, 0.50 / math.max(0.8, rDur))
        self.swFrame.rBar:SetValue(rPct)
        self.swFrame.rBar.clipZone:SetWidth(bw * clipFrac)
        self.swFrame.rBar.clipZone:ClearAllPoints()
        self.swFrame.rBar.clipZone:SetPoint("RIGHT", self.swFrame.rBar, "RIGHT", 0, 0)
        self.swFrame.rBar.clipLine:ClearAllPoints()
        self.swFrame.rBar.clipLine:SetPoint("RIGHT", self.swFrame.rBar, "RIGHT", -bw * clipFrac, 0)
        self.swFrame.rBar.text:SetText((rRem > 0.05) and string.format("%.1fs", rRem) or (state.rangedOn and "READY" or ""))
        local raptorReady = not (select(1, C.ApplySpellCooldown(nil, nil, "Raptor Strike")))
        self.swFrame.mBar:SetStatusBarColor(raptorReady and THEME.emerald[1] or 0.92, raptorReady and THEME.emerald[2] or 0.92, raptorReady and THEME.emerald[3] or 0.96, 0.92)
        self.swFrame.mBar:SetValue(mPct)
    end

    -- 4. Range Finder Proximity Bar
    if db.showRangeFinder ~= false then
        for k, seg in pairs(self.rangeFrame.segs) do
            local active = (state.rangeZone == k)
            seg.tex:SetColorTexture(seg.col[1], seg.col[2], seg.col[3], active and 0.92 or 0.16)
        end
        if state.rangeZone then
            self.rangeFrame.label:SetText(state.rangeLabel)
            self.rangeFrame.label:SetTextColor(state.rangeZone == "CLOSE" and 1 or 1, state.rangeZone == "CLOSE" and 0.9 or 1, state.rangeZone == "CLOSE" and 0.9 or 1)
            self.rangeFrame:Show()
        elseif state.editShown then
            self.rangeFrame.label:SetText("RANGE FINDER")
            self.rangeFrame:Show()
        else
            self.rangeFrame:Hide()
        end
    end

    -- 5. Pet Health & Happiness Bar
    if db.showPetBar ~= false then
        if state.petAlive then
            local hc = (state.petHappiness == 1) and THEME.deadRed or (state.petHappiness == 2 and THEME.amber or THEME.emerald)
            self.petFrame.bar:SetStatusBarColor(hc[1], hc[2], hc[3], 0.85)
            self.petFrame.bar:SetValue(state.petHpPct)
            local hapTxt = (state.petHappiness == 1 and " • UNHAPPY!") or (state.petHappiness == 2 and " • Content") or ""
            self.petFrame.text:SetText(string.format("PET %d%%%s", math.floor(state.petHpPct + 0.5), hapTxt))
            self.petFrame:Show()
        elseif state.petDead then
            self.petFrame.bar:SetValue(0)
            self.petFrame.text:SetText("|cffff5555PET DEAD!|r")
            self.petFrame:Show()
        elseif state.loneWolf and not state.editShown then
            self.petFrame:Hide()
        elseif state.editShown then
            self.petFrame.bar:SetStatusBarColor(THEME.emerald[1], THEME.emerald[2], THEME.emerald[3], 0.88)
            self.petFrame.bar:SetValue(80); self.petFrame.text:SetText("PET 80%"); self.petFrame:Show()
        else
            self.petFrame.bar:SetStatusBarColor(THEME.amber[1], THEME.amber[2], THEME.amber[3], 0.82)
            self.petFrame.bar:SetValue(0); self.petFrame.text:SetText("|cffffaa44NO PET|r"); self.petFrame:Show()
        end
    end

    -- 6. Cooldown Grid (OOM blue + OOR red!)
    if db.showCooldowns ~= false then
        local idx = 0
        local liveTgt = IsHostileTarget()
        for _, def in ipairs(state.knownCDs) do
            if idx < 10 then
                idx = idx + 1
                local tile = self.cdFrame.tiles[idx]
                local onCD, rem = C.ApplySpellCooldown(nil, nil, def.name)
                local _, oom = C.IsSpellUsable(def.name)
                local outR = false
                if liveTgt then
                    local ir = def.melee and (state.rangeZone == "MELEE") or SpellInRangeSafe(def.id)
                    if ir == false then outR = true end
                end
                tile.icon:SetTexture(C.GetSpellTexture(def.id) or def.icon)
                if oom then
                    tile.icon:SetVertexColor(THEME.manaBlue[1], THEME.manaBlue[2], THEME.manaBlue[3])
                    tile.ring:SetVertexColor(THEME.manaBlue[1], THEME.manaBlue[2], THEME.manaBlue[3])
                elseif outR then
                    tile.icon:SetVertexColor(THEME.deadRed[1], THEME.deadRed[2], THEME.deadRed[3])
                    tile.ring:SetVertexColor(THEME.deadRed[1], THEME.deadRed[2], THEME.deadRed[3])
                else
                    tile.icon:SetVertexColor(1, 1, 1)
                    tile.ring:SetVertexColor(onCD and 0.45 or THEME.emerald[1], onCD and 0.45 or THEME.emerald[2], onCD and 0.55 or THEME.emerald[3])
                end
                tile.icon:SetDesaturated(onCD == true)
                tile.num:SetText((rem and rem > 0.1) and FormatShort(rem) or "")
                tile.keyText:SetText((db.showKeybinds ~= false) and C.FindSpellKeybind(def.name) or "")
                tile._tipInfo = { spellID = def.id, spellName = def.name, desc = onCD and "Cooldown active" or "Ready" }
                tile:Show()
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

    -- 7. Aspect / Trueshot / Sting / Mark / Ammo Row (dynamically centered, zero overlap!)
    if db.showAuras ~= false then
        local idx = 0
        local function PushTile(tex, col, txt, desat, tip)
            if idx >= 6 then return end
            idx = idx + 1
            local t = self.auraFrame.tiles[idx]
            t.icon:SetTexture(tex); t.ring:SetVertexColor(col[1], col[2], col[3])
            t.num:SetText(txt or ""); t.icon:SetDesaturated(desat == true)
            t._tipInfo = tip
            t:Show()
        end
        PushTile(state.activeAspect and (C.GetSpellTexture(state.activeAspect) or 136076) or 136076, state.activeAspect and THEME.emerald or THEME.deadRed, state.activeAspect and "" or "!", not state.activeAspect,
            { spellName = state.activeAspect, title = state.activeAspect or "No Aspect Active", desc = state.activeAspect and "Active Hunter Aspect" or "Activate an Aspect!" })
        if state.targetMark then PushTile(C.GetSpellTexture(SPELL_MARK) or 132212, THEME.gold, "MK", false, { spellID = SPELL_MARK, title = "Hunter's Mark", desc = "Active on your target" }) end
        if state.targetSting then PushTile(C.GetSpellTexture(state.targetSting) or 132204, THEME.emerald, "", false, { spellName = state.targetSting, title = state.targetSting, desc = "Active Sting on target" }) end
        if state.rapidFireExp > now then PushTile(C.GetSpellTexture(SPELL_RAPID_FIRE) or 132208, THEME.gold, FormatShort(state.rapidFireExp - now), false, { spellID = SPELL_RAPID_FIRE, title = "Rapid Fire", desc = "Attack speed burst active" }) end
        if state.ammoCount ~= nil then
            local low = state.ammoCount < (db.ammoThreshold or 400)
            PushTile(state.ammoIcon, low and THEME.deadRed or THEME.amber, tostring(state.ammoCount), false, { title = "Ammo Count", desc = low and ("Low ammo! Below " .. (db.ammoThreshold or 400)) or "Arrows / bullets remaining" })
        end
        for j = idx + 1, 6 do self.auraFrame.tiles[j]:Hide() end
        if idx > 0 then
            local tw = idx * 38 - 6
            for i = 1, idx do
                local t = self.auraFrame.tiles[i]
                t:ClearAllPoints()
                t:SetPoint("LEFT", self.auraFrame, "LEFT", (self.auraFrame:GetWidth() - tw) * 0.5 + (i - 1) * 38, 0)
            end
        end
    end

    -- 8. Alert Warnings Line
    if db.showWarnings then
        local warns = {}
        if db.warnDeadZone and state.rangeZone == "CLOSE" then warns[#warns + 1] = "DEAD ZONE!" end
        if db.warnTranqFrenzy and state.targetFrenzied then warns[#warns + 1] = "TRANQ SHOT!" end
        if db.warnGrowlInstance and state.growlAutocast then warns[#warns + 1] = "GROWL ON!" end
        if state.petDead then warns[#warns + 1] = "REVIVE PET"
        elseif state.petAlive and state.petHpPct <= (db.petMendHpPct or 45) then warns[#warns + 1] = "MEND PET"
        elseif state.petAlive and state.petHappiness == 1 then warns[#warns + 1] = "FEED PET"
        elseif (not state.petExists) and (not state.loneWolf) and HUD.inCombat then warns[#warns + 1] = "NO PET" end
        if db.warnNoAspect and not state.activeAspect then warns[#warns + 1] = "NO ASPECT" end
        if db.warnTrueshot and state.trueshotTalented and not state.trueshotUp then warns[#warns + 1] = "NO TRUESHOT" end
        if state.ammoCount ~= nil and state.ammoCount < (db.ammoThreshold or 400) then warns[#warns + 1] = "LOW AMMO (" .. state.ammoCount .. ")" end
        if #warns > 0 then
            self.warnFrame.text:SetText("|cffff6644" .. table.concat(warns, "  •  ") .. "|r")
            self.warnFrame:Show()
        elseif not state.editShown then
            self.warnFrame:Hide()
        end
    else
        self.warnFrame:Hide()
    end

    -- 9. Wildwood Bow & Fletching Living Artwork + Arrow-Flight Surges
    if (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false) then
        local R = JimJimHUDDB.arcRadius or 155
        local sc = R / 155.0
        local off = 105 * sc
        local dAlpha = (JimJimHUDDB and JimJimHUDDB.designAlpha) or 0.90
        state.pulsePhase = state.pulsePhase + elapsed * 2.5
        local breathe = 0.5 + 0.5 * math.sin(state.pulsePhase * 0.7)
        local baseA = (HUD.inCombat or HUD.testMode or state.editShown) and 0.90 or 0.42
        self.artLeft:SetAlpha(math.min(1, (baseA + 0.10 * breathe) * dAlpha))
        self.artRight:SetAlpha(math.min(1, (baseA + 0.10 * breathe) * dAlpha))
        local pAge = now - (state.surgeStart or 0)
        if state.surgeStart > 0 and pAge >= 0 and pAge < state.surgeDur then
            local p = pAge / state.surgeDur
            local exp = 1.0 + 0.14 * p
            local drift = 12 * p * sc
            local a = (1.0 - p) * 0.94 * dAlpha
            local pc = state.surgeColor
            self.surgeLeft:SetSize(256 * sc * exp, 512 * sc * exp); self.surgeLeft:ClearAllPoints(); self.surgeLeft:SetPoint("RIGHT", self.root, "CENTER", -off - drift, 0)
            self.surgeLeft:SetVertexColor(pc[1], pc[2], pc[3]); self.surgeLeft:SetAlpha(a)
            self.surgeRight:SetSize(256 * sc * exp, 512 * sc * exp); self.surgeRight:ClearAllPoints(); self.surgeRight:SetPoint("LEFT", self.root, "CENTER", off + drift, 0)
            self.surgeRight:SetVertexColor(pc[1], pc[2], pc[3]); self.surgeRight:SetAlpha(a)
        else
            self.surgeLeft:SetAlpha(0); self.surgeRight:SetAlpha(0)
        end
    end
end

function H:UpdateTestMode(t, elapsed)
    if (t % 2.8) < elapsed then TriggerSurge(THEME.gold, 1.0) end
    self:OnUpdate(elapsed)
end

-- =========================================================================
-- Module Contract Hooks
-- =========================================================================
function H:GetLevelingFallbackSpec() return "Beast Mastery" end
function H:GetRequiredTrackedBuffs()
    local list = {}
    if C.IsSpellKnownByName("Rapid Fire") then list[#list + 1] = "Rapid Fire" end
    if C.IsSpellKnownByName("Bestial Wrath") then list[#list + 1] = "Bestial Wrath" end
    if C.HasTalentByName("Improved Aspect of the Hawk") then list[#list + 1] = "Quick Shots" end
    return list
end

function H:BuildReadyCheckRows()
    local db = GetDB()
    local rows = {}
    if state.ammoCount ~= nil then
        local ok = state.ammoCount >= (db.ammoThreshold or 400)
        rows[#rows + 1] = { label = "Ammo", state = ok and "ready" or "missing", detail = "x" .. state.ammoCount, icon = state.ammoIcon, required = true }
    end
    rows[#rows + 1] = { label = "Aspect", state = state.activeAspect and "ready" or "missing", detail = state.activeAspect or "No Aspect", icon = 136076, required = true }
    if not state.loneWolf then
        rows[#rows + 1] = { label = "Pet & Happiness", state = (state.petAlive and state.petHappiness ~= 1) and "ready" or "missing",
            detail = state.petDead and "Dead!" or (not state.petAlive and "No pet" or (state.petHappiness == 1 and "Unhappy!" or "Ready")), icon = 132161, required = true }
        rows[#rows + 1] = { label = "Growl Autocast", state = state.growlAutocast and "missing" or "ready", detail = state.growlAutocast and "TURN OFF!" or "Off / Solo", icon = 132270, required = true }
    end
    if state.trueshotTalented then
        rows[#rows + 1] = { label = "Trueshot Aura", state = state.trueshotUp and "ready" or "missing", detail = state.trueshotUp and "Active" or "Cast TSA", icon = 132329, required = true }
    end
    return rows
end

function H:BuildRunReportRows(summary)
    local m = summary.metrics
    local ct = math.max(1, m.combatTime or 1)
    local sPct = math.min(100, math.floor((m.stingUp or 0) / ct * 100 + 0.5))
    local mPct = math.min(100, math.floor((m.markUp or 0) / ct * 100 + 0.5))
    return {
        { label = "Auto Shots fired",    pct = math.min(100, math.floor((m.autoShots or 0) / 1.8)), valueText = tostring(m.autoShots or 0), note = "" },
        { label = "Hunter's Mark up",    pct = mPct, valueText = mPct .. "%", note = "" },
        { label = "Sting uptime",        pct = sPct, valueText = sPct .. "%", note = "" },
        { label = "Aimed / Multi casts", pct = math.min(100, (m.aimedMultiCast or 0) * 3), valueText = tostring(m.aimedMultiCast or 0), note = "" },
        { label = "Raptor weaves",       pct = (m.raptorWeaves or 0) > 0 and 90 or 65, valueText = tostring(m.raptorWeaves or 0), note = "" },
        { label = "Time in Dead Zone",   pct = math.max(0, 100 - math.floor((m.deadZoneSec or 0) * 4)), valueText = string.format("%ds", math.floor(m.deadZoneSec or 0)), note = (m.deadZoneSec or 0) <= 5 and "great spacing" or "avoid 5-8y" },
        { label = "Cooldowns / Tranq",   pct = math.min(100, ((m.rapidFireUsed or 0) + (m.bwUsed or 0) + (m.tranqUsed or 0)) * 12), valueText = string.format("RF:%d BW:%d Tr:%d", m.rapidFireUsed or 0, m.bwUsed or 0, m.tranqUsed or 0), note = "" },
    }
end

function H:OnSpecChanged() state.spec = SD.GetEffectiveSpec(); RefreshKnownSpells(); self:ApplyLayout() end
function H:OnSpellsOrTalentsChanged() state.spec = SD.GetEffectiveSpec(); RefreshKnownSpells(); self:ApplyLayout() end
function H:OnTestModeChanged(on) if not on then state.swingPreview = false; state.rangePreview = false end end

function H:HandleSlashCommand(cmd, arg)
    arg = (arg or ""):lower()
    if cmd == "range" then
        if arg == "test" then state.rangePreview = not state.rangePreview else GetDB().showRangeFinder = not GetDB().showRangeFinder end
        self:ApplyLayout(); return true
    elseif cmd == "swing" and arg == "test" then
        state.swingPreview = not state.swingPreview; HUD:WakeUpdate(); return true
    elseif cmd == "ammo" then
        HUD:Print("Ammo count: " .. tostring(state.ammoCount or "unknown")); return true
    elseif cmd == "pet" then
        HUD:Print(string.format("Pet: alive=%s hp=%.0f%% happiness=%s growl=%s loneWolf=%s",
            tostring(state.petAlive), state.petHpPct, tostring(state.petHappiness or "?"), tostring(state.growlAutocast), tostring(state.loneWolf)))
        return true
    end
    return false
end

-- =========================================================================
-- 5 Dynamic Hunter Sidebar Tabs
-- =========================================================================
function H:BuildSidebarTabs(O)
    local db = GetDB()
    O.AddTab("ht_core", "Hunter HUD & Swing", "Interface\\Icons\\INV_Weapon_Bow_07", function(p)
        O.CreateSectionHeader(p, "Arcs, Artwork & Dual Swing Bars", 0, -4, 452)
        O.CreateToggle(p, "Left Mana Arc", "Secret-safe curved Mana gauge.", 0, -26, 214, function() return db.showManaArc end, function(v) db.showManaArc = v; H:ApplyLayout() end)
        O.CreateToggle(p, "Right Auto/Cast Arc", "Auto Shot, Casts & Feign Death.", 234, -26, 214, function() return db.showAutoArc end, function(v) db.showAutoArc = v; H:ApplyLayout() end)
        O.CreateToggle(p, "Stalker's Crest & Surge art", "Toggle Stalker's Crest bow art & shot surges.", 0, -54, 214, function() return db.showClassArt end, function(v) db.showClassArt = v; H:ApplyLayout() end)
        O.CreateToggle(p, "Dual swing timer bars", "Ranged Auto Shot (0.5s clip) + Melee.", 234, -54, 214, function() return db.showSwingBars end, function(v) db.showSwingBars = v; H:ApplyLayout() end)
        O.CreateActionButton(p, "Preview Swing Bars", 0, -90, 150, 24, function() state.swingPreview = not state.swingPreview; HUD:WakeUpdate() end)
        O.CreateActionButton(p, "Test Arrow Surge", 160, -90, 140, 24, function() TriggerSurge(THEME.gold, 1.05) end)
    end)

    O.AddTab("ht_range", "Range & Dead Zone", "Interface\\Icons\\Ability_Marksmanship", function(p)
        O.CreateSectionHeader(p, "Proximity Range Finder & Dead Zone Cues", 0, -4, 452)
        O.CreateToggle(p, "Enable Range Finder", "Melee | Dead Zone | Weave | Ranged | OOR.", 0, -26, 214, function() return db.showRangeFinder end, function(v) db.showRangeFinder = v; H:ApplyLayout() end)
        O.CreateToggle(p, "Dead Zone warning", "Flashes crimson & text warning in 5-8y.", 234, -26, 214, function() return db.warnDeadZone end, function(v) db.warnDeadZone = v end)
        O.CreateToggle(p, "Dead Zone sound cues", "Chime when entering/leaving 5-8y.", 0, -54, 214, function() return db.deadZoneSound end, function(v) db.deadZoneSound = v end)
        O.CreateActionButton(p, "Cycle Range Preview", 234, -54, 156, 24, function() state.rangePreview = not state.rangePreview; HUD:WakeUpdate() end)
    end)

    O.AddTab("ht_cd", "Cooldowns & Shots", "Interface\\Icons\\Ability_Hunter_AimedShot", function(p)
        O.CreateSectionHeader(p, "Cooldown Grid & Keybinds", 0, -4, 452)
        O.CreateToggle(p, "Show cooldown grid", "Shots, traps, spec CDs w/ OOM & OOR tints.", 0, -26, 214, function() return db.showCooldowns end, function(v) db.showCooldowns = v; H:ApplyLayout() end)
        O.CreateToggle(p, "Show keybinds", "Action bar & macro keybind text.", 234, -26, 214, function() return db.showKeybinds end, function(v) db.showKeybinds = v end)
    end)

    O.AddTab("ht_pet", "Pet & Warnings", "Interface\\Icons\\Ability_Hunter_MendPet", function(p)
        O.CreateSectionHeader(p, "Pet Bar & Toggleable Warnings", 0, -4, 452)
        O.CreateToggle(p, "Show Pet bar", "Health %, Happiness & Dead alert.", 0, -26, 214, function() return db.showPetBar end, function(v) db.showPetBar = v; H:ApplyLayout() end)
        O.CreateToggle(p, "Enable alert line", "Shows active Hunter warnings.", 234, -26, 214, function() return db.showWarnings end, function(v) db.showWarnings = v end)
        O.CreateStepper(p, "Mend Pet HP %", "Warn when pet drops below %.", 0, -58, 214, 20, 80, 5, "%d%%", function() return db.petMendHpPct end, function(v) db.petMendHpPct = v end)
        O.CreateToggle(p, "Warn Growl in groups", "Flags Growl autocast in dungeons/raids.", 234, -58, 214, function() return db.warnGrowlInstance end, function(v) db.warnGrowlInstance = v end)
        O.CreateToggle(p, "Warn Tranq Frenzy", "Alerts when target is Enraged/Frenzied.", 0, -90, 214, function() return db.warnTranqFrenzy end, function(v) db.warnTranqFrenzy = v end)
        O.CreateToggle(p, "Warn missing Aspect", "Reminder when no Aspect is active.", 234, -90, 214, function() return db.warnNoAspect end, function(v) db.warnNoAspect = v end)
    end)

    O.AddTab("ht_auras", "Buffs & Ammo", "Interface\\Icons\\INV_Ammo_Arrow_02", function(p)
        O.CreateSectionHeader(p, "Aspects, Target Debuffs & Ammo", 0, -4, 452)
        O.CreateToggle(p, "Show aura & ammo row", "Aspect, Mark, Sting, Rapid Fire & Ammo.", 0, -26, 214, function() return db.showAuras end, function(v) db.showAuras = v; H:ApplyLayout() end)
        O.CreateToggle(p, "Warn Trueshot Aura", "Flags if talented & missing.", 234, -26, 214, function() return db.warnTrueshot end, function(v) db.warnTrueshot = v end)
        O.CreateStepper(p, "Low Ammo threshold", "Alert below this arrow/bullet count.", 0, -58, 214, 50, 1000, 50, "%d", function() return db.ammoThreshold end, function(v) db.ammoThreshold = v end)
    end)
end

function H:PrintDebug()
    HUD:Print(string.format("Hunter v2: Spec=%s Zone=%s(%s) Ammo=%s Pet=%s(%.0f%% hap=%s growl=%s) LoneWolf=%s",
        tostring(state.spec), tostring(state.rangeZone), tostring(state.approxYards), tostring(state.ammoCount),
        tostring(state.petAlive), state.petHpPct, tostring(state.petHappiness), tostring(state.growlAutocast), tostring(state.loneWolf)))
end
