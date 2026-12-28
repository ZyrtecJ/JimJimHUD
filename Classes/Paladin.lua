-- JimJimHUD: Paladin v2.0 Class Module
-- Full PaladinSealHUD v1.7.6 feature parity on the sleek JimJimHUD v2.0 engine + Angel Wings & Celestial Proc-Flare animations!
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector
local AE = HUD.ArcEngine
local CM = HUD.CooldownManager
local EM = HUD.EditMode

local P = {}
HUD:RegisterClassModule("PALADIN", P)

P.classToken = "PALADIN"
P.icon = "Interface\\Icons\\Spell_Holy_AuraOfLight"
P.isV2 = true
P.capabilities = { tankCapable = true, hasRunReport = true, usesSwingTimer = true, usesCooldownManager = true }

-- =========================================================================
-- 8 WoW Forever Seals (matched dynamically by localized client spell name!)
-- =========================================================================
local SEALS = {
    { key = "Righteousness", name = "Seal of Righteousness", short = "RIGHTEOUSNESS", dur = 30, color = { 1.00, 0.82, 0.24 }, fallbackIcon = "Interface\\Icons\\Ability_ThunderBolt" },
    { key = "Command",       name = "Seal of Command",       short = "COMMAND",       dur = 30, color = { 1.00, 0.48, 0.16 }, fallbackIcon = "Interface\\Icons\\Ability_Warrior_InnerRage" },
    { key = "Crusader",      name = "Seal of the Crusader",  short = "CRUSADER",      dur = 30, color = { 1.00, 0.72, 0.50 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_HolySmite" },
    { key = "Light",         name = "Seal of Light",         short = "LIGHT",         dur = 30, color = { 1.00, 0.94, 0.54 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_HealingAura" },
    { key = "Wisdom",        name = "Seal of Wisdom",        short = "WISDOM",        dur = 30, color = { 0.34, 0.66, 1.00 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_RighteousnessAura" },
    { key = "Justice",       name = "Seal of Justice",       short = "JUSTICE",       dur = 30, color = { 0.78, 0.82, 0.90 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_SealOfWrath" },
    { key = "Fury",          name = "Seal of Fury",          short = "FURY",          dur = 30, color = { 0.98, 0.36, 0.22 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_SealOfFury" },
    { key = "Martyrdom",     name = "Seal of Martyrdom",     short = "MARTYRDOM",     dur = 30, color = { 0.74, 0.44, 0.98 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_SealOfBlood" },
}
local SEAL_BY_NAME = {}
local SEAL_BY_KEY = {}
for _, s in ipairs(SEALS) do
    SEAL_BY_NAME[s.name] = s
    SEAL_BY_KEY[s.key] = s
end

-- Weapon Speed Rotation Brackets for Unsealed Wrath (NAG sim guidance)
local UW_BRACKETS = {
    { id = "fast", label = "2.5 or faster", keep = "Righteousness", keepN = 3, swap = "Fury",          swapN = 1, example = "Blackfury" },
    { id = "mid",  label = "2.6 to 3.2",    keep = "Righteousness", keepN = 2, swap = "Command",       swapN = 1, example = "Hammer of the Grand Crusader" },
    { id = "slow", label = "3.3 or slower", keep = "Command",       keepN = 3, swap = "Righteousness", swapN = 1, example = "Arcanite Reaper" },
}

local BLESSING_LIST = {
    { value = "DEFAULT",              label = "Spec default" },
    { value = "Blessing of Kings",    label = "Blessing of Kings",     greater = "Greater Blessing of Kings",     fallbackIcon = "Interface\\Icons\\Spell_Magic_MageArmor" },
    { value = "Blessing of Might",    label = "Blessing of Might",     greater = "Greater Blessing of Might",     fallbackIcon = "Interface\\Icons\\Spell_Holy_FistOfJustice" },
    { value = "Blessing of Wisdom",   label = "Blessing of Wisdom",    greater = "Greater Blessing of Wisdom",    fallbackIcon = "Interface\\Icons\\Spell_Holy_SealOfWisdom" },
    { value = "Blessing of Salvation",label = "Blessing of Salvation", greater = "Greater Blessing of Salvation", fallbackIcon = "Interface\\Icons\\Spell_Holy_SealOfSalvation" },
    { value = "Blessing of Light",    label = "Blessing of Light",     greater = "Greater Blessing of Light",     fallbackIcon = "Interface\\Icons\\Spell_Holy_PrayerOfHealing02" },
    { value = "Blessing of Sanctuary",label = "Blessing of Sanctuary", greater = "Greater Blessing of Sanctuary", fallbackIcon = "Interface\\Icons\\Spell_Nature_LightningShield" },
}

local COUNTDOWN_MODES = {
    { value = "OFF",          label = "Off" },
    { value = "ABOVE",        label = "Number above" },
    { value = "INSIDE",       label = "Number inside" },
    { value = "CLOCK",        label = "Clock" },
    { value = "CLOCK_ABOVE",  label = "Clock + above" },
    { value = "CLOCK_INSIDE", label = "Clock + inside" },
}

local DEFAULT_CLASS_DB = {
    showClassArt = true,
    -- Seal Timer
    showSealTimer = true,
    showSealArc = true,
    showSealIcon = true,
    showSealNumber = true,
    onlyInCombat = false,
    sealPos = "LEFT", -- LEFT | RIGHT | TOP | BOTH
    iconCountdown = "CLOCK_ABOVE",
    numberShows = "SEAL", -- SEAL | ECHO | ECHO_ELSE_SEAL | BOTH
    lowTimeFlash = true,
    lowTimeSound = false,
    soundVolume = 100,
    timerSize = 100,
    iconSize = 100,
    numberSize = 100,
    hudOpacity = 100,
    sealColors = {},
    -- Unsealed Wrath Assistant
    uwEnabled = true,
    uwAutoDetect = true,
    uwManualOverride = false,
    uwShowStacks = true,
    uwShowEchoExp = true,
    uwShowEchoIcon = true,
    uwEchoPos = "HORIZONTAL", -- HORIZONTAL | VERTICAL
    uwSwitchStacks = 3,
    uwShowCall = true,
    uwShowWeaponLine = true,
    uwBracket = "AUTO", -- AUTO | fast | mid | slow
    uwTextSize = 100,
    -- Holy Shield (Protection)
    hsEnabled = true,
    hsAutoDetect = true,
    hsPos = "OPPOSITE", -- OPPOSITE | TOGETHER | LEFT | RIGHT
    hsShowArc = true,
    hsShowIcon = true,
    hsShowCharges = true,
    hsShowNumber = true,
    hsCountdown = "CLOCK_ABOVE",
    hsColor = "default",
    hsArcSize = 100,
    hsIconSize = 100,
    hsNumSize = 100,
    -- Hammer of Wrath Execute Icon
    howEnabled = true,
    howGlow = true,
    howHideOnCD = true,
    howPos = "ABOVE", -- ABOVE | BELOW
    howIconSize = 100,
    -- Holy Support
    hlEnabled = true,
    hlAutoDetect = true,
    hlShowInfusion = true,
    hlInfusionPos = "TOP",
    hlInfusionArc = true,
    hlInfusionIcon = true,
    hlInfusionNum = true,
    hlInfusionCD = "CLOCK_ABOVE",
    hlInfusionColor = "default",
    hlInfusionArcSize = 100,
    hlInfusionIconSize = 100,
    hlInfusionNumSize = 100,
    hlShowVigil = true,
    hlVigilPos = "RIGHT",
    hlVigilArc = true,
    hlVigilIcon = true,
    hlVigilNum = true,
    hlVigilCD = "CLOCK_ABOVE",
    hlVigilColor = "default",
    hlVigilArcSize = 100,
    hlVigilIconSize = 100,
    hlVigilNumSize = 100,
    hlShowDF = true,
    hlDFGlow = true,
    hlDFNum = true,
    -- Buff Reminders & Oath of Light
    brEnabled = true,
    brSpec = "AUTO", -- AUTO | Protection | Retribution | Holy
    brBlessing = "DEFAULT",
    brShowBlessing = true,
    brShowAura = true,
    brShowRF = true,
    brOathParty = true,
    brIconSize = 100,
    -- Learned OOC durations
    learnedDur = { HolyShield = 10, Vigil = 30, Infusion = 15, DivineFavor = 15 },
}

-- =========================================================================
-- Live Runtime State
-- =========================================================================
local state = {
    -- Active Seal
    activeSeal = nil,
    sealStart = 0,
    sealDur = 30,
    sealEnd = 0,
    sealInstanceID = nil,
    lowWarned = false,
    -- Unsealed Wrath Echo
    hasUWTalent = false,
    echoActive = false,
    echoSeal = nil,
    echoStacks = 0,
    echoRawStacks = nil,
    echoEnd = 0,
    echoReadable = true,
    lastKnownBaseSpeed = 2.0,
    -- Holy Shield
    hsKnown = false,
    hsActive = false,
    hsStart = 0,
    hsDur = 10,
    hsEnd = 0,
    hsCharges = 0,
    -- Holy buffs
    holyKnown = false,
    infActive = false,
    infStart = 0,
    infEnd = 0,
    vigilActive = false,
    vigilStart = 0,
    vigilEnd = 0,
    dfActive = false,
    dfEnd = 0,
    -- Hammer of Wrath
    howKnown = false,
    howActive = false,
    -- Buff reminders snapshot
    missingReminders = {},
    hasAnyBlessing = false,
    hasRetAura = false,
    hasRF = false,
    oathUnitsMissing = {},
    -- Angel Wings celestial burst animation
    wingFlareStart = 0,
    wingFlareDur = 0.90,
    wingFlareColor = { 1.00, 0.92, 0.56 },
    wingBreathPhase = 0,
    -- Individual preview toggles
    prevSeal = false,
    prevUW = false,
    prevHS = false,
    prevHW = false,
    prevHL = false,
    prevBR = false,
    editShown = false,
    -- Throttles
    lastCMScan = 0,
    lastOathScan = 0,
}

local function GetDB()
    return HUD:GetClassDB("PALADIN", DEFAULT_CLASS_DB)
end

local function GetSealColor(sealName)
    local db = GetDB()
    local def = SEAL_BY_NAME[sealName]
    local defaultRGB = (def and def.color) or { 1.00, 0.82, 0.24 }
    local pick = db.sealColors and db.sealColors[sealName]
    return AE.ResolveColor(pick, defaultRGB)
end

local function TriggerWingFlare(r, g, b, dur)
    state.wingFlareStart = GetTime()
    state.wingFlareDur = dur or 0.90
    state.wingFlareColor = { r or 1.00, g or 0.94, b or 0.62 }
    HUD:WakeUpdate()
end

local function GetActiveBracket()
    local db = GetDB()
    if db.uwBracket and db.uwBracket ~= "AUTO" then
        for _, b in ipairs(UW_BRACKETS) do
            if b.id == db.uwBracket then return b end
        end
    end
    local spd = state.lastKnownBaseSpeed or 2.0
    if spd <= 2.5 then return UW_BRACKETS[1]
    elseif spd <= 3.2 then return UW_BRACKETS[2]
    else return UW_BRACKETS[3]
    end
end

local function IsUWActive()
    local db = GetDB()
    if not db.uwEnabled then return false end
    if db.uwManualOverride then return true end
    return db.uwAutoDetect and state.hasUWTalent
end

local function IsHSTrackerActive()
    local db = GetDB()
    if not db.hsEnabled then return false end
    if not db.hsAutoDetect then return true end
    return state.hsKnown
end

local function IsHolyActive()
    local db = GetDB()
    if not db.hlEnabled then return false end
    if not db.hlAutoDetect then return true end
    return state.holyKnown
end

local function ResolveReminderSpec()
    local db = GetDB()
    if db.brSpec and db.brSpec ~= "AUTO" then return db.brSpec end
    if state.hsKnown then return "Protection" end
    if state.holyKnown then return "Holy" end
    return "Retribution"
end

-- Dynamic list of learned buffs required in Blizzard Cooldown Manager Tracked Buffs
function P:GetRequiredTrackedBuffs()
    local list = {}
    if IsUWActive() then table.insert(list, "Unsealed Wrath") end
    if state.hsKnown and IsHSTrackerActive() then table.insert(list, "Holy Shield") end
    if state.holyKnown and IsHolyActive() then
        if C.IsSpellKnownByName("Infusion of Light") then table.insert(list, "Infusion of Light") end
        if C.IsSpellKnownByName("Light's Vigil") then table.insert(list, "Light's Vigil") end
        if C.IsSpellKnownByName("Divine Favor") then table.insert(list, "Divine Favor") end
    end
    return list
end

-- =========================================================================
-- Spellbook / Talent / Weapon Speed Refresh
-- =========================================================================
local function RefreshKnown()
    state.hasUWTalent = C.HasTalentByName("Unsealed Wrath")
    state.hsKnown = C.IsSpellKnownByName("Holy Shield") ~= nil
    state.holyKnown = C.IsSpellKnownByName("Holy Shock") ~= nil
    state.howKnown = C.IsSpellKnownByName("Hammer of Wrath") ~= nil
    local baseSpd = C.GetBaseWeaponSpeed(16)
    if baseSpd then state.lastKnownBaseSpeed = baseSpd end
end

-- =========================================================================
-- OOC Aura Scan + In-Combat Cooldown Manager Reader (NO GUESSING!)
-- =========================================================================
local function ScanOutOfCombatBuffs()
    if InCombatLockdown() then return end
    local buffs, hadSecret = C.ScanUnitBuffs("player")
    if hadSecret then return end
    local now = GetTime()
    local db = GetDB()

    -- Active Seal
    local foundSeal
    for _, s in ipairs(SEALS) do
        local b = buffs[s.name]
        if b then
            foundSeal = b
            state.activeSeal = s.name
            if b.duration and b.duration > 0 and b.expirationTime and b.expirationTime > now then
                state.sealDur = b.duration
                state.sealEnd = b.expirationTime
                state.sealStart = b.expirationTime - b.duration
            end
            break
        end
    end
    if not foundSeal then
        state.activeSeal = nil
        state.sealEnd = 0
        state.lowWarned = false
    end

    -- Unsealed Wrath Echo buff ("Echo of Command", "Echo of Righteousness", etc.)
    local foundEcho = false
    for bName, bData in pairs(buffs) do
        if bName:find("Echo of ", 1, true) then
            foundEcho = true
            state.echoReadable = true
            state.echoActive = true
            local sKey = bName:gsub("Echo of ", "Seal of ")
            if not SEAL_BY_NAME[sKey] and bName:find("Crusader") then
                sKey = "Seal of the Crusader"
            end
            state.echoSeal = SEAL_BY_NAME[sKey] and sKey or state.activeSeal
            state.echoStacks = math.min(3, (bData.stacks and bData.stacks > 0) and bData.stacks or 1)
            state.echoEnd = (bData.expirationTime and bData.expirationTime > 0) and bData.expirationTime or 0
            break
        end
    end
    if not foundEcho then
        state.echoReadable = true
        state.echoActive = false
        state.echoStacks = 0
        state.echoSeal = nil
        state.echoEnd = 0
    end

    -- Holy Shield (also learns real duration when cast OOC!)
    local hs = buffs["Holy Shield"]
    if hs then
        state.hsActive = true
        if hs.duration and hs.duration > 1 then
            db.learnedDur.HolyShield = hs.duration
            state.hsDur = hs.duration
        end
        state.hsEnd = (hs.expirationTime and hs.expirationTime > 0) and hs.expirationTime or (now + state.hsDur)
        state.hsStart = state.hsEnd - state.hsDur
        state.hsCharges = (hs.stacks and hs.stacks > 0) and hs.stacks or 4
    else
        state.hsActive = false
        state.hsCharges = 0
    end

    -- Infusion of Light / Divine Favor / Light's Vigil
    local inf = buffs["Infusion of Light"]
    if inf then
        state.infActive = true
        if inf.duration and inf.duration > 1 then db.learnedDur.Infusion = inf.duration end
        state.infEnd = (inf.expirationTime and inf.expirationTime > 0) and inf.expirationTime or (now + (db.learnedDur.Infusion or 15))
        state.infStart = state.infEnd - (db.learnedDur.Infusion or 15)
    else
        state.infActive = false
    end

    local df = buffs["Divine Favor"]
    if df then
        state.dfActive = true
        state.dfEnd = (df.expirationTime and df.expirationTime > 0) and df.expirationTime or (now + 15)
    else
        state.dfActive = false
    end

    -- Buff Reminders check (recognizes Greater Blessings & another Paladin's aura!)
    local spec = ResolveReminderSpec()
    local targetBless = db.brBlessing
    if not targetBless or targetBless == "DEFAULT" then
        targetBless = (spec == "Protection") and "Blessing of Kings" or ((spec == "Holy") and "Blessing of Wisdom" or "Blessing of Might")
    end
    local blEntry
    for _, b in ipairs(BLESSING_LIST) do
        if b.value == targetBless then blEntry = b; break end
    end
    local checkNames = { targetBless }
    if blEntry and blEntry.greater then table.insert(checkNames, blEntry.greater) end
    state.hasAnyBlessing = C.HasAnyBuffName(buffs, checkNames) ~= nil

    local activeAura = C.GetActiveStanceAura()
    state.hasRetAura = (activeAura and activeAura.name == "Retribution Aura") or (buffs["Retribution Aura"] ~= nil)
    state.hasRF = buffs["Righteous Fury"] ~= nil
end

local function ReadCombatTrackedBuffs(now)
    local db = GetDB()
    -- Unsealed Wrath live combat reader (exact cooldownID 200341 from PaladinSealHUD — NO GUESSING!)
    if IsUWActive() then
        local info = CM:ReadTrackedBuff("Unsealed Wrath", 200341)
        if info.tracked then
            state.echoReadable = true
            state.echoActive = info.active
            state.echoRawStacks = info.active and info.rawStacks or nil
            if info.active then
                if info.stacks ~= nil then
                    state.echoStacks = math.min(3, info.stacks)
                elseif info.rawStacks == nil then
                    state.echoStacks = 1
                end
                if info.startTime and info.duration and info.duration > 0 then
                    state.echoEnd = info.startTime + info.duration
                end
                if not state.echoSeal then state.echoSeal = state.activeSeal end
            else
                state.echoStacks = 0
                state.echoSeal = nil
                state.echoEnd = 0
            end
        else
            -- Never guess in combat!
            state.echoReadable = false
            state.echoRawStacks = nil
        end
    end

    -- Holy Shield live combat reader
    if IsHSTrackerActive() then
        local info = CM:ReadTrackedBuff("Holy Shield")
        if info.tracked then
            state.hsActive = info.active
            if info.active then
                if info.stacks ~= nil then state.hsCharges = info.stacks end
                if info.startTime and info.duration and info.duration > 0 then
                    state.hsStart = info.startTime
                    state.hsDur = info.duration
                    state.hsEnd = info.startTime + info.duration
                end
            else
                state.hsCharges = 0
            end
        end
    end

    -- Holy buffs live combat reader
    if IsHolyActive() then
        local inf = CM:ReadTrackedBuff("Infusion of Light")
        if inf.tracked then
            state.infActive = inf.active
            if inf.active and inf.startTime and inf.duration and inf.duration > 0 then
                state.infStart = inf.startTime
                state.infEnd = inf.startTime + inf.duration
            end
        end
        local df = CM:ReadTrackedBuff("Divine Favor")
        if df.tracked then
            state.dfActive = df.active
            if df.active and df.startTime and df.duration and df.duration > 0 then
                state.dfEnd = df.startTime + df.duration
            end
        end
        local lv = CM:ReadTrackedBuff("Light's Vigil")
        if lv.tracked and lv.active and lv.startTime and lv.duration and lv.duration > 0 then
            state.vigilActive = true
            state.vigilStart = lv.startTime
            state.vigilEnd = lv.startTime + lv.duration
        elseif lv.tracked and not lv.active and state.vigilEnd < now then
            state.vigilActive = false
        end
    end
end

local function OnSpellSucceeded(spellID)
    local name = C.GetSpellName(spellID) or C.knownByID[spellID]
    if not name then return end
    local now = GetTime()
    local db = GetDB()

    local sealDef = SEAL_BY_NAME[name]
    if sealDef then
        local r, g, b = GetSealColor(name)
        state.activeSeal = name
        state.sealStart = now
        state.sealDur = sealDef.dur or 30
        state.sealEnd = now + state.sealDur
        state.lowWarned = false
        TriggerWingFlare(r, g, b, 0.78)
        HUD:WakeUpdate()
        return
    end

    if name == "Holy Shield" then
        local dur = db.learnedDur.HolyShield or 10
        state.hsActive = true
        state.hsStart = now
        state.hsDur = dur
        state.hsEnd = now + dur
        state.hsCharges = 4
        if HUD.RunReport then HUD.RunReport:RecordMetric("holyShieldCasts", 1) end
        TriggerWingFlare(0.46, 0.84, 1.0, 0.85)
        HUD:WakeUpdate()
    elseif name == "Light's Vigil" then
        local dur = db.learnedDur.Vigil or 30
        state.vigilActive = true
        state.vigilStart = now
        state.vigilEnd = now + dur
        if HUD.RunReport then HUD.RunReport:RecordMetric("vigilProcs", 1) end
        TriggerWingFlare(0.56, 0.88, 1.0, 0.90)
        HUD:WakeUpdate()
    elseif name == "Holy Shock" and state.vigilActive then
        state.vigilActive = false
        state.vigilEnd = 0
    elseif name == "Divine Favor" then
        state.dfActive = true
        state.dfEnd = now + (db.learnedDur.DivineFavor or 15)
        TriggerWingFlare(1.00, 0.96, 0.65, 1.0)
        HUD:WakeUpdate()
    elseif name == "Hammer of Wrath" then
        if HUD.RunReport then HUD.RunReport:RecordMetric("howUsed", 1) end
        TriggerWingFlare(1.00, 0.84, 0.24, 0.85)
    elseif name == "Righteous Fury" then
        state.hasRF = true
        P:UpdateReminders()
    end
end

-- =========================================================================
-- UI Construction
-- =========================================================================
function P:Init(anchor)
    self.anchor = anchor
    self.root = CreateFrame("Frame", "JimJimHUDPaladinFrame", anchor)
    self.root:SetAllPoints(anchor)

    -- 0. Edge-Aligned Soaring Avenging Wrath Wings + Additive Celestial Proc-Flare Layer
    local wingFlareL = self.root:CreateTexture(nil, "BACKGROUND", nil, -6)
    wingFlareL:SetTexture(HUD.MEDIA_PATH .. "Paladin\\PaladinWingFlareLeft")
    wingFlareL:SetBlendMode("ADD")
    wingFlareL:SetAlpha(0)
    self.wingFlareLeft = wingFlareL

    local wingFlareR = self.root:CreateTexture(nil, "BACKGROUND", nil, -6)
    wingFlareR:SetTexture(HUD.MEDIA_PATH .. "Paladin\\PaladinWingFlareRight")
    wingFlareR:SetBlendMode("ADD")
    wingFlareR:SetAlpha(0)
    self.wingFlareRight = wingFlareR

    local wingL = self.root:CreateTexture(nil, "BACKGROUND", nil, -4)
    wingL:SetTexture(HUD.MEDIA_PATH .. "Paladin\\PaladinWingLeft")
    wingL:SetVertexColor(1, 1, 1)
    wingL:SetAlpha(0)
    self.wingLeft = wingL

    local wingR = self.root:CreateTexture(nil, "BACKGROUND", nil, -4)
    wingR:SetTexture(HUD.MEDIA_PATH .. "Paladin\\PaladinWingRight")
    wingR:SetVertexColor(1, 1, 1)
    wingR:SetAlpha(0)
    self.wingRight = wingR

    -- 1. Sleek Seal Timer Arc (+ optional mirror for BOTH sides mode)
    self.sealArc = AE:CreateSleekArc(self.root, { name = "JJHPalSealArc", position = "LEFT", radius = 148, thickness = 15, color = { 1, 0.82, 0.24 } })
    self.sealArc:CreateSquarePips(3, 9)
    self.sealArc:Hide()
    if HUD.AttachIconTooltip and self.sealArc.iconFrame then
        HUD:AttachIconTooltip(self.sealArc.iconFrame, function()
            return { spellName = state.activeSeal, title = state.activeSeal or "Active Seal", desc = "Curved timer for your active Paladin Seal." }
        end)
    end

    self.sealArcMirror = AE:CreateSleekArc(self.root, { name = "JJHPalSealArcMirror", position = "RIGHT", radius = 148, thickness = 15, color = { 1, 0.82, 0.24 } })
    self.sealArcMirror:SetPartsShown(true, false, false)
    self.sealArcMirror:Hide()

    -- Optional Echo Icon (Horizontal beside Seal icon or Vertical above it)
    local echoF = CreateFrame("Frame", "JJHPalEchoIcon", self.sealArc.iconFrame)
    echoF:SetSize(36, 36)
    echoF:Hide()
    local eBg = echoF:CreateTexture(nil, "BACKGROUND"); eBg:SetAllPoints(); eBg:SetColorTexture(0.04, 0.04, 0.06, 0.92)
    local eIc = echoF:CreateTexture(nil, "ARTWORK"); eIc:SetPoint("TOPLEFT", 2, -2); eIc:SetPoint("BOTTOMRIGHT", -2, 2); eIc:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local eBdr = echoF:CreateTexture(nil, "OVERLAY"); eBdr:SetPoint("TOPLEFT"); eBdr:SetPoint("BOTTOMRIGHT"); eBdr:SetColorTexture(0, 0, 0, 0)
    local eCD = CreateFrame("Cooldown", nil, echoF, "CooldownFrameTemplate")
    eCD:SetPoint("TOPLEFT", 2, -2); eCD:SetPoint("BOTTOMRIGHT", -2, 2); eCD:SetSwipeColor(0, 0, 0, 0.66); eCD:SetHideCountdownNumbers(true)
    local eNum = echoF:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    eNum:SetPoint("CENTER"); eNum:SetShadowOffset(1, -1); eNum:SetShadowColor(0, 0, 0, 0.95)
    echoF.icon = eIc; echoF.cooldown = eCD; echoF.numText = eNum
    self.echoFrame = echoF

    -- Switch Seal Call + Weapon Speed Recommendation Line
    local callFrame = CreateFrame("Frame", nil, self.sealArc)
    callFrame:SetSize(220, 40)
    callFrame:SetPoint("BOTTOM", self.sealArc.iconFrame, "TOP", 0, 22)
    local callText = callFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    callText:SetPoint("BOTTOM", 0, 14)
    callText:SetShadowOffset(1, -1); callText:SetShadowColor(0, 0, 0, 0.95)
    local wepText = callFrame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    wepText:SetPoint("TOP", callText, "BOTTOM", 0, -2)
    wepText:SetShadowOffset(1, -1); wepText:SetShadowColor(0, 0, 0, 0.95)
    callFrame.callText = callText; callFrame.wepText = wepText
    callFrame:Hide()
    self.uwCallFrame = callFrame

    -- 2. Holy Shield Sleek Arc (Protection)
    self.hsArc = AE:CreateSleekArc(self.root, { name = "JJHPalHSArc", position = "RIGHT", radius = 148, thickness = 15, color = { 0.42, 0.84, 1.00 } })
    self.hsArc:CreateSquarePips(4, 8)
    self.hsArc:Hide()
    if HUD.AttachIconTooltip and self.hsArc.iconFrame then
        HUD:AttachIconTooltip(self.hsArc.iconFrame, function()
            return { spellName = "Holy Shield", title = "Holy Shield", desc = "Remaining time and block charges." }
        end)
    end

    -- 3. Holy Support Sleek Arcs (Infusion of Light & Light's Vigil)
    self.infArc = AE:CreateSleekArc(self.root, { name = "JJHPalInfArc", position = "TOP", radius = 148, thickness = 14, color = { 1.00, 0.90, 0.56 } })
    self.infArc:Hide()
    self.vigilArc = AE:CreateSleekArc(self.root, { name = "JJHPalVigilArc", position = "RIGHT", radius = 148, thickness = 14, color = { 0.42, 0.84, 1.00 } })
    self.vigilArc:Hide()

    -- Divine Favor proc icon
    local dfF = CreateFrame("Frame", "JJHPalDivineFavorIcon", self.root)
    dfF:SetSize(38, 38)
    dfF:Hide()
    local dfGlow = dfF:CreateTexture(nil, "BACKGROUND", nil, -1)
    dfGlow:SetTexture(HUD.MEDIA_PATH .. "RingGlow"); dfGlow:SetBlendMode("ADD"); dfGlow:SetPoint("CENTER"); dfGlow:SetSize(72, 72); dfGlow:SetVertexColor(1.0, 0.90, 0.36)
    local dfIc = dfF:CreateTexture(nil, "ARTWORK"); dfIc:SetAllPoints(); dfIc:SetTexture("Interface\\Icons\\Spell_Holy_Heal"); dfIc:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local dfNum = dfF:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); dfNum:SetPoint("CENTER"); dfNum:SetShadowOffset(1, -1)
    dfF.glow = dfGlow; dfF.icon = dfIc; dfF.numText = dfNum
    self.dfFrame = dfF

    -- 4. Hammer of Wrath Execute Icon
    local howF = CreateFrame("Frame", "JJHPalHoWIcon", self.root)
    howF:SetSize(38, 38)
    howF:Hide()
    local howGlow = howF:CreateTexture(nil, "BACKGROUND", nil, -1)
    howGlow:SetTexture(HUD.MEDIA_PATH .. "RingGlow"); howGlow:SetBlendMode("ADD"); howGlow:SetPoint("CENTER"); howGlow:SetSize(78, 78); howGlow:SetVertexColor(1.0, 0.82, 0.24)
    local howIc = howF:CreateTexture(nil, "ARTWORK"); howIc:SetAllPoints(); howIc:SetTexture("Interface\\Icons\\Ability_ThunderClap"); howIc:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local howCD = CreateFrame("Cooldown", nil, howF, "CooldownFrameTemplate"); howCD:SetAllPoints(); howCD:SetSwipeColor(0, 0, 0, 0.7); howCD:SetHideCountdownNumbers(false)
    howF.glow = howGlow; howF.icon = howIc; howF.cooldown = howCD
    self.howFrame = howF

    -- 5. Clean Out-of-Combat Clickable Buff Reminders (protected by [combat] hide; show!)
    local remRoot = CreateFrame("Frame", "JJHPalReminders", UIParent, "SecureHandlerStateTemplate")
    remRoot:SetSize(136, 44)
    remRoot:SetPoint("CENTER", UIParent, "CENTER", 0, 178)
    remRoot:SetFrameStrata("LOW")
    if RegisterStateDriver then
        RegisterStateDriver(remRoot, "visibility", "[combat] hide; show")
    end
    self.reminderRoot = remRoot
    self.reminderBtns = {}
    for i = 1, 3 do
        local b = CreateFrame("Button", "JJHPalRemBtn" .. i, remRoot, "SecureActionButtonTemplate")
        b:SetSize(38, 38)
        b:RegisterForClicks("LeftButtonUp")
        local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetPoint("TOPLEFT", -1, 1); bg:SetPoint("BOTTOMRIGHT", 1, -1); bg:SetColorTexture(1.0, 0.82, 0.30, 0.9)
        local ic = b:CreateTexture(nil, "ARTWORK"); ic:SetAllPoints(); ic:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b.icon = ic
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.buffTitle or "Buff Reminder", 1, 0.88, 0.42)
            GameTooltip:AddLine("Click to cast.", 0.85, 0.85, 0.85)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:Hide()
        self.reminderBtns[i] = b
    end

    -- Oath of Light party frame overlay pool (OOC clickable, combat-hidden via state driver)
    self.oathRoot = CreateFrame("Frame", "JJHPalOathRoot", UIParent, "SecureHandlerStateTemplate")
    self.oathRoot:SetAllPoints(UIParent)
    if RegisterStateDriver then
        RegisterStateDriver(self.oathRoot, "visibility", "[combat] hide; show")
    end
    self.oathBtns = {}

    -- Register Edit Mode Elements!
    EM:RegisterElement("seal", {
        frame = self.sealArc, label = "Seal timer", group = "seal", settingsTab = "seal",
        getDefaultPos = function()
            local db = GetDB()
            if db.sealPos == "RIGHT" then return 82, 0
            elseif db.sealPos == "TOP" then return 0, 86
            else return -82, 0 end
        end,
        onEditToggle = function(active) state.editShown = active; P:RefreshPreviewVisibility() end,
        onWheelScale = function(d) local db = GetDB(); db.timerSize = math.max(50, math.min(250, (db.timerSize or 100) + (d > 0 and 10 or -10))); P:ApplyLayout() end,
    })
    EM:RegisterElement("how", {
        frame = self.howFrame, label = "Hammer of Wrath", group = "seal", settingsTab = "how",
        getDefaultPos = function()
            local db = GetDB()
            return -108, (db.howPos == "BELOW") and -118 or 118
        end,
        onEditToggle = function(active) P:RefreshPreviewVisibility() end,
    })
    EM:RegisterElement("hs", {
        frame = self.hsArc, label = "Holy Shield", group = "hs", settingsTab = "hs",
        getDefaultPos = function() return 82, 0 end,
        onEditToggle = function(active) P:RefreshPreviewVisibility() end,
    })
    EM:RegisterElement("infusion", {
        frame = self.infArc, label = "Infusion of Light", group = "holy", settingsTab = "holy",
        getDefaultPos = function() return 0, 86 end,
        onEditToggle = function(active) P:RefreshPreviewVisibility() end,
    })
    EM:RegisterElement("vigil", {
        frame = self.vigilArc, label = "Light's Vigil", group = "holy", settingsTab = "holy",
        getDefaultPos = function() return 82, 0 end,
        onEditToggle = function(active) P:RefreshPreviewVisibility() end,
    })
    EM:RegisterElement("divineFavor", {
        frame = self.dfFrame, label = "Divine Favor", group = "holy", settingsTab = "holy",
        getDefaultPos = function() return 0, 126 end,
        onEditToggle = function(active) P:RefreshPreviewVisibility() end,
    })
    EM:RegisterElement("reminders", {
        frame = self.reminderRoot, label = "Buff Reminders", group = nil, settingsTab = "reminders",
        getDefaultPos = function() return 0, 178 end,
        onEditToggle = function(active) P:UpdateReminders() end,
    })

    -- Events (zero forbidden events!)
    local ev = CreateFrame("Frame")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    ev:RegisterUnitEvent("UNIT_AURA", "player")
    ev:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
    ev:RegisterEvent("PLAYER_TARGET_CHANGED")
    ev:RegisterUnitEvent("UNIT_HEALTH", "target")
    ev:RegisterEvent("GROUP_ROSTER_UPDATE")
    ev:RegisterEvent("PLAYER_MOUNT_DISPLAY_CHANGED")
    ev:RegisterEvent("PLAYER_ALIVE")
    ev:RegisterEvent("PLAYER_UNGHOST")
    -- Backport from PaladinSealHUD: correlate auraInstanceID in combat for instant Seal removal & native duration objects!
    ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
        if event == "UNIT_SPELLCAST_SUCCEEDED" and arg1 == "player" and arg3 then
            OnSpellSucceeded(arg3)
        elseif event == "UNIT_AURA" and arg1 == "player" then
            if not InCombatLockdown() then
                ScanOutOfCombatBuffs()
                P:UpdateReminders()
            elseif type(arg2) == "table" and not C.IsSecret(arg2) then
                local removed = arg2.removedAuraInstanceIDs
                if state.sealInstanceID and type(removed) == "table" and not C.IsSecret(removed) then
                    for _, rid in ipairs(removed) do
                        if C.SafeNumber(rid) == state.sealInstanceID then
                            state.sealInstanceID = nil
                            state.activeSeal = nil
                            state.sealEnd = 0
                            break
                        end
                    end
                end
                local added = arg2.addedAuras
                if type(added) == "table" and not C.IsSecret(added) then
                    for _, a in ipairs(added) do
                        if type(a) == "table" and not C.IsSecret(a) then
                            local nm = C.SafeString(a.name)
                            if nm and SEAL_BY_NAME[nm] then
                                state.sealInstanceID = C.SafeNumber(a.auraInstanceID)
                                state.activeSeal = nm
                                if C_UnitAuras and C_UnitAuras.GetAuraDuration and state.sealInstanceID then
                                    local okD, obj = pcall(C_UnitAuras.GetAuraDuration, "player", state.sealInstanceID)
                                    if okD and obj then P.sealDurationObj = obj end
                                end
                            end
                        end
                    end
                end
            end
            HUD:WakeUpdate()
        elseif event == "UPDATE_SHAPESHIFT_FORM" or event == "PLAYER_MOUNT_DISPLAY_CHANGED" or event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
            ScanOutOfCombatBuffs()
            P:UpdateReminders()
        elseif event == "PLAYER_TARGET_CHANGED" or event == "UNIT_HEALTH" then
            HUD:WakeUpdate()
        elseif event == "GROUP_ROSTER_UPDATE" then
            P:UpdateOathPartyIcons()
        end
    end)
    self.eventFrame = ev

    RefreshKnown()
    ScanOutOfCombatBuffs()
    self:ApplyLayout()
    self:UpdateReminders()
end

function P:RefreshPreviewVisibility()
    if state.editShown or HUD.testMode then
        HUD:WakeUpdate()
    end
    self:ApplyLayout()
end

function P:IsIdle()
    if HUD.testMode or state.editShown or state.prevSeal or state.prevUW or state.prevHS or state.prevHW or state.prevHL or state.prevBR then
        return false
    end
    local now = GetTime()
    if state.activeSeal and state.sealEnd > now then return false end
    if state.hsActive and state.hsEnd > now then return false end
    if state.infActive and state.infEnd > now then return false end
    if state.vigilActive and state.vigilEnd > now then return false end
    if state.dfActive and state.dfEnd > now then return false end
    if state.howActive then return false end
    if state.wingFlareStart > 0 and (now - state.wingFlareStart) < state.wingFlareDur then return false end
    return true
end

-- Place up to 2 arcs per side cleanly (second arc nests as concentric outer ring!)
function P:ApplyLayout()
    if not self.root then return end
    local db = GetDB()
    local alpha = (db.hudOpacity or 100) / 100

    local sideCounts = { LEFT = 0, RIGHT = 0, TOP = 0 }
    local function AssignArc(arc, pos, arcSize, iconSize, numSize, showA, showI, showN, cdMode)
        if not sideCounts[pos] then pos = "LEFT" end
        local idx = sideCounts[pos]
        if idx >= 2 then
            for _, alt in ipairs({ "LEFT", "RIGHT", "TOP" }) do
                if sideCounts[alt] < 2 then pos = alt; idx = sideCounts[alt]; break end
            end
        end
        sideCounts[pos] = idx + 1
        arc:SetPosition(pos, idx * 20)
        arc:SetSizes((arcSize or 100) / 100, (iconSize or 100) / 100, (numSize or 100) / 100)
        arc:SetPartsShown(showA, showI, showN)
        arc:SetCountdownMode(cdMode)
        arc:SetAlphaMult(alpha)
        return pos
    end

    local sealPos = (db.sealPos == "BOTH") and "LEFT" or (db.sealPos or "LEFT")
    AssignArc(self.sealArc, sealPos, db.timerSize, db.iconSize, db.numberSize, db.showSealArc, db.showSealIcon, db.showSealNumber, db.iconCountdown)
    if db.sealPos == "BOTH" then
        self.sealArcMirror:SetPosition("RIGHT", 0)
        self.sealArcMirror:SetSizes((db.timerSize or 100) / 100, 1, 1)
        self.sealArcMirror:SetPartsShown(db.showSealArc, false, false)
        self.sealArcMirror:SetAlphaMult(alpha)
    end
    EM:ApplyElementPosition("seal")

    -- Echo Icon horizontal/vertical anchor
    self.echoFrame:ClearAllPoints()
    if db.uwEchoPos == "VERTICAL" then
        self.echoFrame:SetPoint("BOTTOM", self.sealArc.iconFrame, "TOP", 0, 8)
    else
        self.echoFrame:SetPoint("LEFT", self.sealArc.iconFrame, "RIGHT", 6, 0)
    end
    local uwFontSz = math.max(10, math.floor(13 * ((db.uwTextSize or 100) / 100) + 0.5))
    local fnt = self.uwCallFrame.callText:GetFont()
    if fnt then self.uwCallFrame.callText:SetFont(fnt, uwFontSz, "OUTLINE") end
    local wfnt = self.uwCallFrame.wepText:GetFont()
    if wfnt then self.uwCallFrame.wepText:SetFont(wfnt, math.max(9, math.floor(10 * ((db.uwTextSize or 100) / 100) + 0.5)), "OUTLINE") end

    -- Holy Shield arc positioning
    local hsPos = db.hsPos or "OPPOSITE"
    if hsPos == "OPPOSITE" then
        hsPos = (sealPos == "LEFT") and "RIGHT" or "LEFT"
    elseif hsPos == "TOGETHER" then
        hsPos = sealPos
    end
    AssignArc(self.hsArc, hsPos, db.hsArcSize, db.hsIconSize, db.hsNumSize, db.hsShowArc, db.hsShowIcon, db.hsShowNumber, db.hsCountdown)
    EM:ApplyElementPosition("hs")

    -- Holy arcs
    AssignArc(self.infArc, db.hlInfusionPos or "TOP", db.hlInfusionArcSize, db.hlInfusionIconSize, db.hlInfusionNumSize, db.hlInfusionArc, db.hlInfusionIcon, db.hlInfusionNum, db.hlInfusionCD)
    AssignArc(self.vigilArc, db.hlVigilPos or "RIGHT", db.hlVigilArcSize, db.hlVigilIconSize, db.hlVigilNumSize, db.hlVigilArc, db.hlVigilIcon, db.hlVigilNum, db.hlVigilCD)
    EM:ApplyElementPosition("infusion")
    EM:ApplyElementPosition("vigil")
    EM:ApplyElementPosition("divineFavor")

    -- Hammer of Wrath size + icon
    local hwEntry = C.IsSpellKnownByName("Hammer of Wrath")
    if hwEntry and hwEntry.icon then self.howFrame.icon:SetTexture(hwEntry.icon) end
    local hwSz = math.floor(38 * ((db.howIconSize or 100) / 100) + 0.5)
    self.howFrame:SetSize(hwSz, hwSz)
    self.howFrame.glow:SetSize(hwSz * 2.0, hwSz * 2.0)
    EM:ApplyElementPosition("how")

    -- Soaring Avenging Wrath Wings geometry (framed cleanly outside 148px sleek arc)
    local artOn = (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false)
    if artOn then
        local sc = (148 * ((db.timerSize or 100) / 100)) / 155.0
        local aw, ah, off = 256 * 0.78 * sc, 512 * 0.78 * sc, 122 * sc
        self.wingLeft:SetSize(aw, ah); self.wingLeft:ClearAllPoints(); self.wingLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0); self.wingLeft:Show()
        self.wingRight:SetSize(aw, ah); self.wingRight:ClearAllPoints(); self.wingRight:SetPoint("LEFT", self.root, "CENTER", off, 0); self.wingRight:Show()
        self.wingFlareLeft:SetSize(aw, ah); self.wingFlareLeft:ClearAllPoints(); self.wingFlareLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0); self.wingFlareLeft:Show()
        self.wingFlareRight:SetSize(aw, ah); self.wingFlareRight:ClearAllPoints(); self.wingFlareRight:SetPoint("LEFT", self.root, "CENTER", off, 0); self.wingFlareRight:Show()
    else
        self.wingLeft:Hide(); self.wingRight:Hide()
        self.wingFlareLeft:Hide(); self.wingFlareRight:Hide()
    end

    self:UpdateReminders()
end

-- =========================================================================
-- Out-of-Combat Clickable Buff Reminders & Party Frame Oath of Light
-- =========================================================================
function P:UpdateReminders()
    if InCombatLockdown() then return end
    local db = GetDB()
    local showPreview = state.prevBR or state.editShown or HUD.testMode
    local hidden = (not db.brEnabled) or (not showPreview and C.IsMountedOrDeadOrTaxi())

    for i = 1, 3 do self.reminderBtns[i]:Hide() end
    if hidden then return end

    local queue = {}
    local spec = ResolveReminderSpec()

    if showPreview then
        table.insert(queue, { name = "Blessing of Kings", icon = "Interface\\Icons\\Spell_Magic_MageArmor" })
        table.insert(queue, { name = "Retribution Aura", icon = "Interface\\Icons\\Spell_Holy_AuraOfLight" })
        if spec == "Protection" then
            table.insert(queue, { name = "Righteous Fury", icon = "Interface\\Icons\\Spell_Holy_SealOfFury" })
        end
    else
        if db.brShowBlessing and not state.hasAnyBlessing then
            local targetBless = db.brBlessing
            if not targetBless or targetBless == "DEFAULT" then
                targetBless = (spec == "Protection") and "Blessing of Kings" or ((spec == "Holy") and "Blessing of Wisdom" or "Blessing of Might")
            end
            local known = C.IsSpellKnownByName(targetBless)
            if known then table.insert(queue, { name = known.name, icon = known.icon }) end
        end
        if db.brShowAura and not state.hasRetAura then
            local known = C.IsSpellKnownByName("Retribution Aura")
            if known then table.insert(queue, { name = known.name, icon = known.icon }) end
        end
        if db.brShowRF and spec == "Protection" and not state.hasRF then
            local known = C.IsSpellKnownByName("Righteous Fury")
            if known then table.insert(queue, { name = known.name, icon = known.icon }) end
        end
    end

    local sz = math.floor(38 * ((db.brIconSize or 100) / 100) + 0.5)
    local gap = 6
    local totalW = #queue * sz + math.max(0, #queue - 1) * gap
    self.reminderRoot:SetSize(math.max(44, totalW), sz + 4)
    for i, item in ipairs(queue) do
        local b = self.reminderBtns[i]
        b:SetSize(sz, sz)
        b:ClearAllPoints()
        b:SetPoint("LEFT", self.reminderRoot, "LEFT", (i - 1) * (sz + gap), 0)
        b.icon:SetTexture(item.icon or 134400)
        b.buffTitle = item.name
        b:SetAttribute("type1", "spell")
        b:SetAttribute("spell1", item.name)
        b:Show()
    end
end

local function FindPartyFrameForUnit(unit)
    local candidates = {
        "CompactPartyFrameMember", "CompactRaidFrame", "PartyMemberFrame",
        "ElvUF_PartyGroup1UnitButton", "CellPartyFrameMember", "Grid2LayoutHeader1UnitButton",
    }
    local idx = tonumber(unit:match("%d+"))
    if idx then
        for _, prefix in ipairs(candidates) do
            local f = _G[prefix .. idx]
            if f and f:IsShown() and f.unit == unit then return f end
        end
        local pf = _G["PartyMemberFrame" .. idx]
        if pf and pf:IsShown() then return pf end
    end
    return nil
end

function P:UpdateOathPartyIcons()
    if InCombatLockdown() then return end
    local db = GetDB()
    for _, b in ipairs(self.oathBtns) do b:Hide() end
    if not (db.brOathParty and (state.holyKnown or state.prevBR)) then return end
    if not IsInGroup or not IsInGroup() then return end
    if not C.IsSpellKnownByName("Oath of Light") and not state.prevBR then return end

    local prefix = IsInRaid() and "raid" or "party"
    local count = IsInRaid() and GetNumGroupMembers() or math.max(0, GetNumGroupMembers() - 1)
    local btnIdx = 0
    for i = 1, math.min(count, 20) do
        local unit = prefix .. i
        if UnitExists(unit) and not UnitIsDeadOrGhost(unit) then
            local missing = state.prevBR
            if not missing then
                local buffs, hadSecret = C.ScanUnitBuffs(unit)
                missing = (not hadSecret) and (buffs["Oath of Light"] == nil)
            end
            local frame = FindPartyFrameForUnit(unit)
            if missing and frame then
                btnIdx = btnIdx + 1
                local b = self.oathBtns[btnIdx]
                if not b then
                    b = CreateFrame("Button", "JJHPalOathBtn" .. btnIdx, self.oathRoot, "SecureActionButtonTemplate")
                    b:SetSize(20, 20)
                    b:RegisterForClicks("LeftButtonUp")
                    local ic = b:CreateTexture(nil, "ARTWORK"); ic:SetAllPoints()
                    ic:SetTexture("Interface\\Icons\\Spell_Holy_BlessedRecovery"); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                    b:SetScript("OnEnter", function(self)
                        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                        GameTooltip:SetText("Oath of Light", 1, 0.90, 0.40)
                        GameTooltip:AddLine((self.targetName or "Ally") .. " is missing your Oath. Click to cast.", 0.85, 0.85, 0.85)
                        GameTooltip:Show()
                    end)
                    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
                    self.oathBtns[btnIdx] = b
                end
                b:ClearAllPoints()
                b:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -2)
                b.targetName = C.SafeString(UnitName(unit)) or unit
                b:SetAttribute("type1", "macro")
                b:SetAttribute("macrotext1", "/cast [@" .. unit .. "] Oath of Light")
                b:Show()
            end
        end
    end
end

-- =========================================================================
-- Live Update Loop & Angel Wings Celestial Animations
-- =========================================================================
local function ComputeUWCall()
    local br = GetActiveBracket()
    local keepDef = SEAL_BY_KEY[br.keep]
    local swapDef = SEAL_BY_KEY[br.swap]
    if not keepDef or not swapDef then return nil, nil end
    local need = (GetDB().uwBracket == "AUTO") and br.keepN or (GetDB().uwSwitchStacks or 3)
    local wepStr = string.format("%.1f: %s x%d > %s x%d", state.lastKnownBaseSpeed or 2.0, br.keep, br.keepN, br.swap, br.swapN)
    if state.echoStacks >= need and state.echoSeal == keepDef.name then
        return "USE " .. swapDef.short, wepStr
    elseif state.echoActive and state.echoSeal and state.echoSeal ~= keepDef.name then
        return "USE " .. keepDef.short, wepStr
    elseif state.activeSeal ~= keepDef.name then
        return "USE " .. keepDef.short, wepStr
    end
    return nil, wepStr
end

function P:OnUpdate(elapsed)
    if not self.root then return end
    local db = GetDB()
    local now = GetTime()

    -- Poll Blizzard Cooldown Manager in combat (~10Hz) for rock-solid live stacks/charges!
    if HUD.inCombat then
        state.lastCMScan = state.lastCMScan + elapsed
        if state.lastCMScan >= 0.10 then
            state.lastCMScan = 0
            ReadCombatTrackedBuffs(now)
        end
    else
        state.lastOathScan = state.lastOathScan + elapsed
        if state.lastOathScan >= 1.5 then
            state.lastOathScan = 0
            self:UpdateOathPartyIcons()
        end
    end

    -- Track Paladin uptimes in Run Report during combat
    if HUD.inCombat and HUD.RunReport and HUD.RunReport.inRun then
        if state.activeSeal and state.sealEnd > now then HUD.RunReport:AddUptime("sealUp", elapsed) end
        if state.hsActive and state.hsEnd > now then HUD.RunReport:AddUptime("holyShieldUp", elapsed) end
    end

    local anyVisual = false

    -- 1. Seal Timer Arc (+ Mirror + Echo Icon + Switch Call)
    local showSealNow = db.showSealTimer and (state.prevSeal or state.editShown or ((not db.onlyInCombat or HUD.inCombat) and state.activeSeal ~= nil and state.sealEnd > now))
    if showSealNow then
        anyVisual = true
        local sName = state.activeSeal or "Seal of Righteousness"
        local def = SEAL_BY_NAME[sName] or SEALS[1]
        local r, g, b = GetSealColor(sName)
        local rem = (state.prevSeal or state.editShown) and 19 or math.max(0, state.sealEnd - now)
        local dur = (state.prevSeal or state.editShown) and 30 or math.max(0.1, state.sealDur)
        local pct = math.min(1, math.max(0, rem / dur))

        self.sealArc:SetColor(r, g, b)
        self.sealArc:SetIcon(def.fallbackIcon)
        local known = C.IsSpellKnownByName(sName)
        if known and known.icon then self.sealArc:SetIcon(known.icon) end
        self.sealArc:SetValue(pct)
        self.sealArc:SetClock(state.sealStart, dur, P.sealDurationObj)

        local echoRem = (state.echoActive and state.echoEnd > now) and (state.echoEnd - now) or 0
        if db.numberShows == "ECHO" then
            self.sealArc:SetNumberText(echoRem > 0 and tostring(math.ceil(echoRem)) or "")
        elseif db.numberShows == "ECHO_ELSE_SEAL" then
            self.sealArc:SetNumberText(tostring(math.ceil(echoRem > 0 and echoRem or rem)))
        else
            self.sealArc:SetNumberText(tostring(math.ceil(rem)))
        end
        self.sealArc.subText:SetText((db.numberShows == "BOTH" and echoRem > 0) and string.format("%.0f", echoRem) or "")

        local isLow = (not state.prevSeal and not state.editShown and rem > 0 and rem <= 5)
        self.sealArc:SetLowTimeFlash(db.lowTimeFlash and isLow)
        if isLow and db.lowTimeSound and not state.lowWarned then
            state.lowWarned = true
            C.PlayAlertSoundVolume(nil, db.soundVolume)
        end

        self.sealArc:Show()
        self.sealArc:UpdateAnimation(elapsed)

        if db.sealPos == "BOTH" then
            self.sealArcMirror:SetColor(r, g, b)
            self.sealArcMirror:SetValue(pct)
            self.sealArcMirror:Show()
        else
            self.sealArcMirror:Hide()
        end

        -- Unsealed Wrath Pips, Echo Icon & Switch Call
        local uwOn = IsUWActive() and (state.prevUW or state.echoReadable)
        if uwOn and db.uwShowStacks then
            local fillN = state.prevUW and 2 or state.echoStacks
            self.sealArc:SetSquarePipsShown((not db.uwShowEchoIcon) or fillN > 0)
            self.sealArc:SetSquarePipsState(fillN, r, g, b)
        else
            self.sealArc:SetSquarePipsShown(false)
        end

        if uwOn and db.uwShowEchoIcon and (state.echoActive or state.prevUW) then
            local eName = state.echoSeal or sName
            local eDef = SEAL_BY_NAME[eName] or def
            self.echoFrame.icon:SetTexture(eDef.fallbackIcon)
            if state.echoRawStacks and C.IsSecret(state.echoRawStacks) then
                -- Backport from PaladinSealHUD: mirror secret stack string directly without tonumber!
                pcall(self.echoFrame.numText.SetText, self.echoFrame.numText, state.echoRawStacks)
            else
                self.echoFrame.numText:SetText(echoRem > 0 and tostring(math.ceil(echoRem)) or (state.prevUW and "13" or ""))
            end
            self.echoFrame:Show()
        else
            self.echoFrame:Hide()
        end

        if uwOn and db.uwShowCall then
            local callStr, wepStr = ComputeUWCall()
            if state.prevUW then callStr = "USE RIGHTEOUSNESS" end
            if callStr then
                self.uwCallFrame.callText:SetText(callStr)
                self.uwCallFrame.wepText:SetText(db.uwShowWeaponLine and wepStr or "")
                self.uwCallFrame:Show()
            else
                self.uwCallFrame:Hide()
            end
        else
            self.uwCallFrame:Hide()
        end
    else
        self.sealArc:Hide()
        self.sealArcMirror:Hide()
    end

    -- 2. Holy Shield Arc (Protection)
    local showHS = IsHSTrackerActive() and (state.prevHS or state.editShown or (state.hsActive and state.hsEnd > now))
    if showHS then
        anyVisual = true
        local r, g, b = AE.ResolveColor(db.hsColor, { 0.48, 0.84, 1.00 })
        local rem = (state.prevHS or state.editShown) and 6 or math.max(0, state.hsEnd - now)
        local dur = (state.prevHS or state.editShown) and 10 or math.max(0.1, state.hsDur)
        local hsKnown = C.IsSpellKnownByName("Holy Shield")
        self.hsArc:SetColor(r, g, b)
        self.hsArc:SetIcon((hsKnown and hsKnown.icon) or "Interface\\Icons\\Spell_Holy_BlessingOfProtection")
        self.hsArc:SetValue(math.min(1, rem / dur))
        self.hsArc:SetNumberText(tostring(math.ceil(rem)))
        self.hsArc:SetSquarePipsShown(db.hsShowCharges)
        self.hsArc:SetSquarePipsState(state.prevHS and 3 or state.hsCharges, r, g, b)
        self.hsArc:Show()
        self.hsArc:UpdateAnimation(elapsed)
    else
        self.hsArc:Hide()
    end

    -- 3. Holy Arcs & Divine Favor
    local showInf = IsHolyActive() and db.hlShowInfusion and (state.prevHL or state.editShown or (state.infActive and state.infEnd > now))
    if showInf then
        anyVisual = true
        local r, g, b = AE.ResolveColor(db.hlInfusionColor, { 1.00, 0.90, 0.56 })
        local rem = (state.prevHL or state.editShown) and 9 or math.max(0, state.infEnd - now)
        local dur = (state.prevHL or state.editShown) and 15 or math.max(0.1, db.learnedDur.Infusion or 15)
        self.infArc:SetColor(r, g, b); self.infArc:SetIcon("Interface\\Icons\\Spell_Holy_FlashHeal")
        self.infArc:SetValue(math.min(1, rem / dur)); self.infArc:SetNumberText(tostring(math.ceil(rem)))
        self.infArc:Show()
    else
        self.infArc:Hide()
    end

    local showVigil = IsHolyActive() and db.hlShowVigil and (state.prevHL or state.editShown or (state.vigilActive and state.vigilEnd > now))
    if showVigil then
        anyVisual = true
        local r, g, b = AE.ResolveColor(db.hlVigilColor, { 0.42, 0.84, 1.00 })
        local rem = (state.prevHL or state.editShown) and 20 or math.max(0, state.vigilEnd - now)
        local dur = (state.prevHL or state.editShown) and 30 or math.max(0.1, db.learnedDur.Vigil or 30)
        self.vigilArc:SetColor(r, g, b); self.vigilArc:SetIcon("Interface\\Icons\\Spell_Holy_SearingLight")
        self.vigilArc:SetValue(math.min(1, rem / dur)); self.vigilArc:SetNumberText(tostring(math.ceil(rem)))
        self.vigilArc:Show()
    else
        self.vigilArc:Hide()
    end

    local showDF = IsHolyActive() and db.hlShowDF and (state.prevHL or state.editShown or (state.dfActive and state.dfEnd > now))
    if showDF then
        anyVisual = true
        local rem = (state.prevHL or state.editShown) and 12 or math.max(0, state.dfEnd - now)
        self.dfFrame.glow:SetShown(db.hlDFGlow)
        self.dfFrame.numText:SetText(db.hlDFNum and tostring(math.ceil(rem)) or "")
        self.dfFrame:Show()
    else
        self.dfFrame:Hide()
    end

    -- 4. Hammer of Wrath Execute Icon
    local hwShow = false
    if db.howEnabled and (state.howKnown or state.prevHW) then
        if state.prevHW or state.editShown then
            hwShow = true
            self.howFrame.icon:SetDesaturated(false); self.howFrame.icon:SetAlpha(1.0)
        else
            local hpPct = C.GetTargetHealthPct()
            local usable, noMana = C.IsSpellUsable("Hammer of Wrath")
            local inExec = (hpPct ~= nil and hpPct <= 20) or (hpPct == nil and HUD.inCombat and usable == true)
            if inExec then
                local onCD = C.ApplySpellCooldown(self.howFrame.cooldown, nil, "Hammer of Wrath")
                if onCD and db.howHideOnCD then
                    hwShow = false
                else
                    hwShow = true
                    local inRange = C.IsSpellInRange("Hammer of Wrath", "target")
                    local dim = (inRange == false) or (noMana == true)
                    self.howFrame.icon:SetDesaturated(dim)
                    self.howFrame.icon:SetAlpha(dim and 0.48 or 1.0)
                end
            end
        end
    end
    state.howActive = hwShow
    self.howFrame:SetShown(hwShow)
    self.howFrame.glow:SetShown(hwShow and db.howGlow)
    if hwShow then anyVisual = true end

    -- 5. Soaring Avenging Wrath Wings & 2-Layer Additive Proc-Flare Animations
    if self.wingLeft and self.wingRight and self.wingFlareLeft and self.wingFlareRight
        and (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false) then
        local sc = (148 * ((db.timerSize or 100) / 100)) / 155.0
        local aw, ah, off = 256 * 0.78 * sc, 512 * 0.78 * sc, 122 * sc
        local dAlpha = (JimJimHUDDB and JimJimHUDDB.designAlpha) or 0.90
        state.wingBreathPhase = state.wingBreathPhase + elapsed * 2.2
        local w = 0.5 + 0.5 * math.sin(state.wingBreathPhase)

        local baseA = (HUD.inCombat or HUD.testMode or state.editShown) and 0.90 or (anyVisual and 0.65 or 0.38)
        self.wingLeft:SetVertexColor(1, 1, 1)
        self.wingRight:SetVertexColor(1, 1, 1)
        self.wingLeft:SetAlpha(math.min(1, (baseA + 0.10 * w) * dAlpha))
        self.wingRight:SetAlpha(math.min(1, (baseA + 0.10 * w) * dAlpha))

        local fElapsed = now - (state.wingFlareStart or 0)
        if state.wingFlareStart > 0 and fElapsed >= 0 and fElapsed < state.wingFlareDur then
            local p = fElapsed / state.wingFlareDur
            local exp = 1.0 + 0.12 * p
            local drift = 10 * p * sc
            local burst = (1.0 - p) * 0.95 * dAlpha
            local fc = state.wingFlareColor
            self.wingFlareLeft:SetSize(aw * exp, ah * exp); self.wingFlareLeft:ClearAllPoints(); self.wingFlareLeft:SetPoint("RIGHT", self.root, "CENTER", -off - drift, 0)
            self.wingFlareRight:SetSize(aw * exp, ah * exp); self.wingFlareRight:ClearAllPoints(); self.wingFlareRight:SetPoint("LEFT", self.root, "CENTER", off + drift, 0)
            self.wingFlareLeft:SetVertexColor(fc[1], fc[2], fc[3])
            self.wingFlareRight:SetVertexColor(fc[1], fc[2], fc[3])
            self.wingFlareLeft:SetAlpha(burst)
            self.wingFlareRight:SetAlpha(burst)
        elseif HUD.inCombat or anyVisual or HUD.testMode then
            self.wingFlareLeft:SetSize(aw, ah); self.wingFlareLeft:ClearAllPoints(); self.wingFlareLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
            self.wingFlareRight:SetSize(aw, ah); self.wingFlareRight:ClearAllPoints(); self.wingFlareRight:SetPoint("LEFT", self.root, "CENTER", off, 0)
            self.wingFlareLeft:SetVertexColor(1.0, 0.88, 0.42)
            self.wingFlareRight:SetVertexColor(1.0, 0.88, 0.42)
            local glowA = (0.20 + 0.24 * w) * dAlpha
            self.wingFlareLeft:SetAlpha(glowA)
            self.wingFlareRight:SetAlpha(glowA)
        else
            self.wingFlareLeft:SetAlpha(0)
            self.wingFlareRight:SetAlpha(0)
        end
    end
end

function P:UpdateTestMode(t, elapsed)
    local demoIdx = (math.floor(t / 3.0) % #SEALS) + 1
    local demoSeal = SEALS[demoIdx]
    state.prevSeal = true
    state.prevUW = true
    state.prevHS = true
    state.prevHW = true
    state.prevHL = true
    state.activeSeal = demoSeal.name
    state.sealStart = t - 10
    state.sealDur = 30
    state.sealEnd = GetTime() + (30 - (t % 30))
    self:OnUpdate(elapsed)
end

function P:OnTestModeChanged(on)
    if not on then
        state.prevSeal = false
        state.prevUW = false
        state.prevHS = false
        state.prevHW = false
        state.prevHL = false
        ScanOutOfCombatBuffs()
    end
    self:ApplyLayout()
end

function P:OnCombatChanged(inCombat)
    if not inCombat then
        ScanOutOfCombatBuffs()
        self:UpdateReminders()
        self:UpdateOathPartyIcons()
    end
end

function P:OnSpellsOrTalentsChanged()
    RefreshKnown()
    self:ApplyLayout()
end

function P:OnSpecChanged()
    RefreshKnown()
    self:ApplyLayout()
end

-- =========================================================================
-- Slash Subcommands (full PaladinSealHUD command parity under /jjh!)
-- =========================================================================
function P:HandleSlashCommand(cmd, arg)
    arg = (arg or ""):lower()
    if cmd == "uw" then
        if arg == "test" then state.prevUW = not state.prevUW; state.prevSeal = state.prevUW; HUD:WakeUpdate(); HUD:Print("UW preview " .. (state.prevUW and "ON" or "OFF"))
        elseif arg == "gate" then
            local info = CM:ReadTrackedBuff("Unsealed Wrath")
            HUD:Print(string.format("UW Gate: tracked=%s active=%s stacks=%s", tostring(info.tracked), tostring(info.active), tostring(info.stacks)))
        else
            HUD:Print(string.format("Unsealed Wrath: talent=%s readable=%s stacks=%d baseSpeed=%.2f", tostring(state.hasUWTalent), tostring(state.echoReadable), state.echoStacks, state.lastKnownBaseSpeed))
        end
        return true
    elseif cmd == "hs" then
        if arg == "test" then state.prevHS = not state.prevHS; HUD:WakeUpdate(); HUD:Print("Holy Shield preview " .. (state.prevHS and "ON" or "OFF"))
        else HUD:Print(string.format("Holy Shield: known=%s active=%s charges=%d", tostring(state.hsKnown), tostring(state.hsActive), state.hsCharges)) end
        return true
    elseif cmd == "hw" then
        if arg == "test" then state.prevHW = not state.prevHW; HUD:WakeUpdate(); HUD:Print("Hammer of Wrath preview " .. (state.prevHW and "ON" or "OFF"))
        else HUD:Print(string.format("Hammer of Wrath: known=%s active=%s", tostring(state.howKnown), tostring(state.howActive))) end
        return true
    elseif cmd == "hl" then
        if arg == "test" then state.prevHL = not state.prevHL; HUD:WakeUpdate(); HUD:Print("Holy preview " .. (state.prevHL and "ON" or "OFF"))
        else HUD:Print(string.format("Holy: known=%s inf=%s vigil=%s df=%s", tostring(state.holyKnown), tostring(state.infActive), tostring(state.vigilActive), tostring(state.dfActive))) end
        return true
    elseif cmd == "br" then
        if arg == "test" then state.prevBR = not state.prevBR; self:UpdateReminders(); self:UpdateOathPartyIcons(); HUD:Print("Buff Reminder preview " .. (state.prevBR and "ON" or "OFF"))
        else HUD:Print(string.format("Buff Reminders: blessing=%s aura=%s rf=%s", tostring(state.hasAnyBlessing), tostring(state.hasRetAura), tostring(state.hasRF))) end
        return true
    end
    return false
end

function P:BuildRunReportRows(summary, role)
    local m = summary.metrics
    local ct = math.max(1, m.combatTime or 1)
    local sealPct = math.min(100, math.floor((m.sealUp or 0) / ct * 100 + 0.5))
    local rows = {
        { label = "Seal uptime", pct = sealPct, valueText = sealPct .. "%", note = sealPct >= 90 and "clean Seal uptime" or "refresh Seals sooner" },
    }
    if role == "TANK" then
        local aggPct = (m.aggroTotal > 0) and math.floor(m.aggroHeld / m.aggroTotal * 100 + 0.5) or 100
        local hsPct = math.min(100, math.floor((m.holyShieldUp or 0) / ct * 100 + 0.5))
        table.insert(rows, 1, { label = "Holding aggro", pct = aggPct, valueText = aggPct .. "%", note = string.format("%d times a mob got loose", m.aggroLost or 0) })
        table.insert(rows, { label = "Holy Shield", pct = hsPct, valueText = string.format("%d casts, %d%%", m.holyShieldCasts or 0, hsPct), note = "keep up on cooldown" })
        table.insert(rows, { label = "Taunts", pct = (m.tauntsFailed or 0) == 0 and 100 or 65, valueText = string.format("%d used, %d failed", m.tauntsUsed or 0, m.tauntsFailed or 0), note = "" })
        table.insert(rows, { label = "Interrupts", pct = (m.interrupts or 0) > 0 and 90 or 60, valueText = tostring(m.interrupts or 0), note = "Hammer of Justice stops" })
    else
        table.insert(rows, { label = "Hammer of Wrath", pct = (m.howUsed or 0) > 0 and 88 or 60, valueText = (m.howUsed or 0) .. " used", note = "execute finishes" })
        if state.holyKnown then
            table.insert(rows, { label = "Light's Vigil", pct = math.min(100, (m.vigilProcs or 0) * 10), valueText = (m.vigilProcs or 0) .. " casts", note = "AoE Holy Shock setup" })
        end
    end
    return rows
end

function P:PrintDebug()
    HUD:Print(string.format("Paladin v2: Seal=%s UW=%s(stacks=%d,spd=%.2f) HS=%s Holy=%s HoW=%s",
        tostring(state.activeSeal), tostring(state.hasUWTalent), state.echoStacks, state.lastKnownBaseSpeed,
        tostring(state.hsKnown), tostring(state.holyKnown), tostring(state.howKnown)))
end

-- =========================================================================
-- Dedicated Paladin Sidebar Tabs (matching PaladinSealHUD v1.7.6!)
-- =========================================================================
function P:BuildSidebarTabs(O)
    local db = GetDB()

    -- Tab 1: Seal Timer
    O.AddTab("seal", "Seal Timer", "Interface\\Icons\\Ability_ThunderBolt", function(p)
        O.CreateSectionHeader(p, "General", 0, -4, 452)
        O.CreateToggle(p, "Show the Seal timer", "Enable the sleek curved Seal timer arc.", 0, -26, 214, function() return db.showSealTimer end, function(v) db.showSealTimer = v; HUD:WakeUpdate() end)
        O.CreateDropdown(p, "Arc position", "Place Seal arc Left, Right, Top, or mirrored Both sides.", 234, -26, 214,
            { { value = "LEFT", label = "Left" }, { value = "RIGHT", label = "Right" }, { value = "TOP", label = "Top" }, { value = "BOTH", label = "Both sides" } },
            function() return db.sealPos end, function(v) db.sealPos = v; P:ApplyLayout() end)
        O.CreateToggle(p, "Show the arc", "Display the glowing curved arc.", 0, -54, 214, function() return db.showSealArc end, function(v) db.showSealArc = v; P:ApplyLayout() end)
        O.CreateToggle(p, "Show the Seal icon", "Display the framed Seal icon on the arc.", 234, -54, 214, function() return db.showSealIcon end, function(v) db.showSealIcon = v; P:ApplyLayout() end)
        O.CreateToggle(p, "Show countdown number", "Show numeric seconds left.", 0, -82, 214, function() return db.showSealNumber end, function(v) db.showSealNumber = v; P:ApplyLayout() end)
        O.CreateToggle(p, "Only show in combat", "Hide Seal timer outside combat.", 234, -82, 214, function() return db.onlyInCombat end, function(v) db.onlyInCombat = v end)

        O.CreateSectionHeader(p, "Countdown & Warnings", 0, -118, 452)
        O.CreateDropdown(p, "Icon countdown", "How the Seal icon shows remaining time.", 0, -140, 214, COUNTDOWN_MODES, function() return db.iconCountdown end, function(v) db.iconCountdown = v; P:ApplyLayout() end)
        O.CreateDropdown(p, "Number shows", "Track Seal time, Echo time, or both.", 234, -140, 214,
            { { value = "SEAL", label = "Seal" }, { value = "ECHO", label = "Echo" }, { value = "ECHO_ELSE_SEAL", label = "Echo, else Seal" }, { value = "BOTH", label = "Both" } },
            function() return db.numberShows end, function(v) db.numberShows = v end)
        O.CreateToggle(p, "Low-time flash (5s)", "Flash Seal icon in the last 5 seconds.", 0, -168, 214, function() return db.lowTimeFlash end, function(v) db.lowTimeFlash = v end)
        O.CreateToggle(p, "Low-time sound (5s)", "Play warning sound in the last 5 seconds.", 234, -168, 214, function() return db.lowTimeSound end, function(v) db.lowTimeSound = v end)

        O.CreateSectionHeader(p, "Seal Colors (8 Seals)", 0, -204, 452)
        for i, s in ipairs(SEALS) do
            local known = C.IsSpellKnownByName(s.name)
            O.CreateColorSwatches(p, s.name, (known and known.icon) or s.fallbackIcon, 0, -226 - (i - 1) * 33, 452, s.color,
                function() return db.sealColors[s.name] or "default" end,
                function(cid) db.sealColors[s.name] = cid; HUD:WakeUpdate() end)
        end

        O.CreateSectionHeader(p, "Size, Opacity & Wings", 0, -500, 452)
        O.CreateStepper(p, "Timer size", "Scale Seal arc size.", 0, -522, 214, 50, 250, 10, "%d%%", function() return db.timerSize end, function(v) db.timerSize = v; P:ApplyLayout() end)
        O.CreateStepper(p, "Icon size", "Scale Seal icon size.", 234, -522, 214, 50, 250, 10, "%d%%", function() return db.iconSize end, function(v) db.iconSize = v; P:ApplyLayout() end)
        O.CreateStepper(p, "Number size", "Scale countdown text size.", 0, -550, 214, 50, 250, 10, "%d%%", function() return db.numberSize end, function(v) db.numberSize = v; P:ApplyLayout() end)
        O.CreateStepper(p, "HUD Opacity", "Opacity of Paladin arcs & icons.", 234, -550, 214, 10, 100, 5, "%d%%", function() return db.hudOpacity end, function(v) db.hudOpacity = v; P:ApplyLayout() end)
        O.CreateToggle(p, "Angel Wings & Proc Flare", "Keep the glowing edge-aligned angel wings animation.", 0, -578, 250, function() return db.showClassArt end, function(v) db.showClassArt = v; P:ApplyLayout() end)
    end)

    -- Tab 2: Unsealed Wrath
    O.AddTab("uw", "Unsealed Wrath", "Interface\\Icons\\Ability_Warrior_InnerRage", function(p)
        O.CreateSectionHeader(p, "Assistant", 0, -4, 452)
        O.CreateToggle(p, "Enable Assistant", "Track stored Seal Echoes and swap calls.", 0, -26, 214, function() return db.uwEnabled end, function(v) db.uwEnabled = v end)
        O.CreateToggle(p, "Automatic Talent Detection", "Auto-enable when Unsealed Wrath is talented.", 234, -26, 214, function() return db.uwAutoDetect end, function(v) db.uwAutoDetect = v end)
        O.CreateToggle(p, "Manual Override", "Force assistant on even without talent.", 0, -54, 214, function() return db.uwManualOverride end, function(v) db.uwManualOverride = v end)
        O.CreateToggle(p, "Show Stack Counter", "Display 3 square Echo pips.", 234, -54, 214, function() return db.uwShowStacks end, function(v) db.uwShowStacks = v end)
        O.CreateToggle(p, "Show Echo Icon", "Show a second icon for stored Echo Seal.", 0, -82, 214, function() return db.uwShowEchoIcon end, function(v) db.uwShowEchoIcon = v end)
        O.CreateDropdown(p, "Echo Icon Position", "Horizontal beside Seal or Vertical above it.", 234, -82, 214,
            { { value = "HORIZONTAL", label = "Horizontal" }, { value = "VERTICAL", label = "Vertical" } },
            function() return db.uwEchoPos end, function(v) db.uwEchoPos = v; P:ApplyLayout() end)
        O.CreateDropdown(p, "Switch Seal at", "Manual stack threshold when bracket is not Auto.", 0, -110, 214,
            { { value = 2, label = "2 stacks" }, { value = 3, label = "3 stacks" } },
            function() return db.uwSwitchStacks end, function(v) db.uwSwitchStacks = v end)
        O.CreateStepper(p, "Text size", "Size of Switch Seal call & weapon line.", 234, -110, 214, 50, 250, 10, "%d%%", function() return db.uwTextSize end, function(v) db.uwTextSize = v; P:ApplyLayout() end)

        O.CreateSectionHeader(p, "Weapon Speed Bracket", 0, -150, 452)
        O.CreateToggle(p, "Switch Seal Indicator", "Show USE RIGHTEOUSNESS / COMMAND / FURY.", 0, -172, 214, function() return db.uwShowCall end, function(v) db.uwShowCall = v end)
        O.CreateToggle(p, "Show weapon line", "Show recommended pair under the call.", 234, -172, 214, function() return db.uwShowWeaponLine end, function(v) db.uwShowWeaponLine = v end)
        O.CreateDropdown(p, "Bracket", "Auto reads un-hasted MH tooltip speed.", 0, -200, 240,
            { { value = "AUTO", label = "Automatic" }, { value = "fast", label = "2.5 or faster" }, { value = "mid", label = "2.6 to 3.2" }, { value = "slow", label = "3.3 or slower" } },
            function() return db.uwBracket end, function(v) db.uwBracket = v end)
        local curB = GetActiveBracket()
        for i, br in ipairs(UW_BRACKETS) do
            local row = p:CreateFontString(nil, "OVERLAY", (br.id == curB.id) and "GameFontNormalSmall" or "GameFontDisableSmall")
            row:SetPoint("TOPLEFT", 4, -238 - (i - 1) * 20)
            row:SetText(string.format("%s — Keep %s x%d, swap to %s x%d (%s)", br.label, br.keep, br.keepN, br.swap, br.swapN, br.example))
        end
        O.CreateActionButton(p, "Preview UW", 0, -312, 140, 24, function() state.prevUW = not state.prevUW; state.prevSeal = state.prevUW; HUD:WakeUpdate() end)
    end)

    -- Tab 3: Holy Shield
    O.AddTab("hs", "Holy Shield", "Interface\\Icons\\Spell_Holy_BlessingOfProtection", function(p)
        O.CreateSectionHeader(p, "Tracker", 0, -4, 452)
        O.CreateToggle(p, "Enable Holy Shield tracker", "Own arc with time left & charge pips.", 0, -26, 214, function() return db.hsEnabled end, function(v) db.hsEnabled = v end)
        O.CreateToggle(p, "Automatic detection", "Auto-enable when Holy Shield is known.", 234, -26, 214, function() return db.hsAutoDetect end, function(v) db.hsAutoDetect = v end)
        O.CreateDropdown(p, "Arc position", "Position relative to the Seal arc.", 0, -54, 214,
            { { value = "OPPOSITE", label = "Opposite Seal" }, { value = "TOGETHER", label = "Together" }, { value = "LEFT", label = "Left" }, { value = "RIGHT", label = "Right" } },
            function() return db.hsPos end, function(v) db.hsPos = v; P:ApplyLayout() end)
        O.CreateToggle(p, "Show charges", "Show 4 charge pips under the icon.", 234, -54, 214, function() return db.hsShowCharges end, function(v) db.hsShowCharges = v end)
        O.CreateToggle(p, "Show arc", "Show curved duration arc.", 0, -82, 214, function() return db.hsShowArc end, function(v) db.hsShowArc = v; P:ApplyLayout() end)
        O.CreateToggle(p, "Show icon", "Show Holy Shield icon.", 234, -82, 214, function() return db.hsShowIcon end, function(v) db.hsShowIcon = v; P:ApplyLayout() end)
        O.CreateToggle(p, "Show number", "Show countdown seconds.", 0, -110, 214, function() return db.hsShowNumber end, function(v) db.hsShowNumber = v; P:ApplyLayout() end)
        O.CreateDropdown(p, "Icon countdown", "Countdown display mode.", 234, -110, 214, COUNTDOWN_MODES, function() return db.hsCountdown end, function(v) db.hsCountdown = v; P:ApplyLayout() end)
        O.CreateColorSwatches(p, "Holy Shield", "Interface\\Icons\\Spell_Holy_BlessingOfProtection", 0, -148, 452, { 0.48, 0.84, 1.00 }, function() return db.hsColor end, function(cid) db.hsColor = cid; HUD:WakeUpdate() end)
        O.CreateStepper(p, "Arc size", "Scale Holy Shield arc.", 0, -194, 214, 50, 250, 10, "%d%%", function() return db.hsArcSize end, function(v) db.hsArcSize = v; P:ApplyLayout() end)
        O.CreateStepper(p, "Icon size", "Scale Holy Shield icon.", 234, -194, 214, 50, 250, 10, "%d%%", function() return db.hsIconSize end, function(v) db.hsIconSize = v; P:ApplyLayout() end)
        O.CreateActionButton(p, "Preview Holy Shield", 0, -234, 160, 24, function() state.prevHS = not state.prevHS; HUD:WakeUpdate() end)
    end)

    -- Tab 4: Hammer of Wrath
    O.AddTab("how", "Hammer of Wrath", "Interface\\Icons\\Ability_ThunderClap", function(p)
        O.CreateSectionHeader(p, "Execute Icon (<=20% Target HP)", 0, -4, 452)
        O.CreateToggle(p, "Enable Hammer of Wrath icon", "Show while target is at or below 20% HP.", 0, -26, 230, function() return db.howEnabled end, function(v) db.howEnabled = v end)
        O.CreateToggle(p, "Gold glow", "Soft pulsing gold glow around the icon.", 244, -26, 204, function() return db.howGlow end, function(v) db.howGlow = v end)
        O.CreateToggle(p, "Hide while on cooldown", "Hide after casting until ready again.", 0, -54, 230, function() return db.howHideOnCD end, function(v) db.howHideOnCD = v end)
        O.CreateDropdown(p, "Position", "Default tip of Seal arc.", 0, -86, 214, { { value = "ABOVE", label = "Above" }, { value = "BELOW", label = "Below" } }, function() return db.howPos end, function(v) db.howPos = v; P:ApplyLayout() end)
        O.CreateStepper(p, "Icon size", "Scale Hammer of Wrath icon.", 234, -86, 214, 50, 250, 10, "%d%%", function() return db.howIconSize end, function(v) db.howIconSize = v; P:ApplyLayout() end)
        O.CreateActionButton(p, "Preview Hammer", 0, -126, 150, 24, function() state.prevHW = not state.prevHW; HUD:WakeUpdate() end)
    end)

    -- Tab 5: Holy
    O.AddTab("holy", "Holy", "Interface\\Icons\\Spell_Holy_SearingLight", function(p)
        O.CreateSectionHeader(p, "Three Arcs & Procs", 0, -4, 452)
        O.CreateToggle(p, "Enable Holy tracking", "Track Infusion of Light, Light's Vigil & Divine Favor.", 0, -26, 230, function() return db.hlEnabled end, function(v) db.hlEnabled = v end)
        O.CreateToggle(p, "Automatic detection", "Auto-enable when Holy Shock is known.", 244, -26, 204, function() return db.hlAutoDetect end, function(v) db.hlAutoDetect = v end)
        O.CreateToggle(p, "Show Infusion of Light", "Arc while Infusion of Light is up.", 0, -54, 214, function() return db.hlShowInfusion end, function(v) db.hlShowInfusion = v end)
        O.CreateDropdown(p, "Infusion position", "Left, Right, or Top (max 2/side).", 234, -54, 214, { { value = "LEFT", label = "Left" }, { value = "TOP", label = "Top" }, { value = "RIGHT", label = "Right" } }, function() return db.hlInfusionPos end, function(v) db.hlInfusionPos = v; P:ApplyLayout() end)
        O.CreateToggle(p, "Show Light's Vigil", "Arc while Light's Vigil is active.", 0, -82, 214, function() return db.hlShowVigil end, function(v) db.hlShowVigil = v end)
        O.CreateDropdown(p, "Vigil position", "Left, Right, or Top (max 2/side).", 234, -82, 214, { { value = "LEFT", label = "Left" }, { value = "TOP", label = "Top" }, { value = "RIGHT", label = "Right" } }, function() return db.hlVigilPos end, function(v) db.hlVigilPos = v; P:ApplyLayout() end)
        O.CreateToggle(p, "Divine Favor icon", "Show icon while Divine Favor is up.", 0, -110, 214, function() return db.hlShowDF end, function(v) db.hlShowDF = v end)
        O.CreateToggle(p, "Divine Favor glow", "Gold glow around Divine Favor.", 234, -110, 214, function() return db.hlDFGlow end, function(v) db.hlDFGlow = v end)
        O.CreateColorSwatches(p, "Infusion of Light", "Interface\\Icons\\Spell_Holy_FlashHeal", 0, -148, 452, { 1.00, 0.90, 0.56 }, function() return db.hlInfusionColor end, function(cid) db.hlInfusionColor = cid; HUD:WakeUpdate() end)
        O.CreateColorSwatches(p, "Light's Vigil", "Interface\\Icons\\Spell_Holy_SearingLight", 0, -184, 452, { 0.42, 0.84, 1.00 }, function() return db.hlVigilColor end, function(cid) db.hlVigilColor = cid; HUD:WakeUpdate() end)
        O.CreateActionButton(p, "Preview Holy Arcs", 0, -228, 150, 24, function() state.prevHL = not state.prevHL; HUD:WakeUpdate() end)
    end)

    -- Tab 6: Buff Reminders
    O.AddTab("reminders", "Buff Reminders", "Interface\\Icons\\Spell_Magic_MageArmor", function(p)
        O.CreateSectionHeader(p, "Out-of-Combat Clickable Reminders", 0, -4, 452)
        O.CreateToggle(p, "Enable buff reminders", "Pop up only when missing out of combat.", 0, -26, 214, function() return db.brEnabled end, function(v) db.brEnabled = v; P:UpdateReminders() end)
        O.CreateDropdown(p, "Spec", "Auto-pick default Blessing & Aura by spec.", 234, -26, 214,
            { { value = "AUTO", label = "Automatic" }, { value = "Protection", label = "Protection" }, { value = "Retribution", label = "Retribution" }, { value = "Holy", label = "Holy" } },
            function() return db.brSpec end, function(v) db.brSpec = v; P:UpdateReminders() end)
        O.CreateToggle(p, "Blessing reminder", "Remind if self Blessing (or Greater) is missing.", 0, -54, 214, function() return db.brShowBlessing end, function(v) db.brShowBlessing = v; P:UpdateReminders() end)
        O.CreateDropdown(p, "Which Blessing", "Choose spec default or a specific Blessing.", 234, -54, 214, BLESSING_LIST, function() return db.brBlessing end, function(v) db.brBlessing = v; P:UpdateReminders() end)
        O.CreateToggle(p, "Retribution Aura", "Remind when Retribution Aura is missing.", 0, -82, 214, function() return db.brShowAura end, function(v) db.brShowAura = v; P:UpdateReminders() end)
        O.CreateToggle(p, "Righteous Fury (Prot)", "Remind when Righteous Fury is missing.", 234, -82, 214, function() return db.brShowRF end, function(v) db.brShowRF = v; P:UpdateReminders() end)
        O.CreateToggle(p, "Oath of Light on party frames", "One-click Oath icon on group frames missing it.", 0, -110, 240, function() return db.brOathParty end, function(v) db.brOathParty = v; P:UpdateOathPartyIcons() end)
        O.CreateStepper(p, "Icon size", "Scale reminder icons.", 234, -110, 214, 50, 250, 10, "%d%%", function() return db.brIconSize end, function(v) db.brIconSize = v; P:UpdateReminders() end)
        O.CreateActionButton(p, "Preview Reminders", 0, -150, 150, 24, function() state.prevBR = not state.prevBR; P:UpdateReminders(); P:UpdateOathPartyIcons() end)
    end)
end
