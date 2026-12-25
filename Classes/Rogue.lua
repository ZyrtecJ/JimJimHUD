-- JimJimHUD: Rogue v2.0 Class Module (Nightman's Rogue UI Parity + Shadowsteel Daggers & Stealth Living Art!)
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector
local AE = HUD.ArcEngine
local CM = HUD.CooldownManager
local EM = HUD.EditMode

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

local ABILITY_DEFS = {
    { key = "riposte",   names = { "Riposte" },                     icon = 132336, mode = "usable" },
    { key = "ghostly",   names = { "Ghostly Strike" },              icon = 136136, mode = "aura",  buff = true, dur = 7 },
    { key = "garrote",   names = { "Garrote" },                     icon = 132297, mode = "debuff", gsGlow = true },
    { key = "ambush",    names = { "Ambush" },                      icon = 132282, mode = "opener", gsGlow = true },
    { key = "envenom",   names = { "Envenom" },                     icon = 132287, mode = "aura",  buff = true },
    { key = "snd",       names = { "Slice and Dice" },              icon = 132306, mode = "aura",  buff = true },
    { key = "expose",    names = { "Expose Armor" },                icon = 132354, mode = "debuff" },
    { key = "rupture",   names = { "Rupture" },                     icon = 132302, mode = "debuff" },
    { key = "deathmark", names = { "Death Mark" },                  icon = 136149, mode = "debuff" },
    { key = "stun",      names = { "Kidney Shot", "Cheap Shot" },   icon = 132298, mode = "debuff" },
    { key = "mutilate",  names = { "Mutilate" },                    icon = 132304, mode = "always" },
}

local COOLDOWN_NAMES = {
    "Shank", "Feint", "Distract", "Blind", "Adrenaline Rush", "Blade Flurry",
    "Cold Blood", "Premeditation", "Shadowstep", "Gouge", "Kick",
    "Vanish", "Sprint", "Evasion", "Preparation",
}

local DEFAULT_RG_DB = {
    showClassArt    = true,
    showEnergyArc   = true,
    showBuffArc     = true,
    showAbilities   = true,
    showCooldowns   = true,
    cdMode          = "always", -- "always", "oncd", "ready"
    showCombo       = true,
    showSwing       = true,
    showOffhand     = true,
    showAuraBars    = true,
    showProcs       = true,
    procSound       = true,
    rangeTint       = true,
    showPoisons     = true,
    showKeybinds    = true,
    hideOOC         = false,
}

local function GetDB()
    return HUD:GetClassDB("ROGUE", DEFAULT_RG_DB)
end

local function GetCharDB()
    if not JimJimHUDCharDB then JimJimHUDCharDB = {} end
    if type(JimJimHUDCharDB.rogue) ~= "table" then JimJimHUDCharDB.rogue = { scheme = "nightman" } end
    return JimJimHUDCharDB.rogue
end

local function Pal()
    local k = GetCharDB().scheme or "nightman"
    return SCHEMES[k] or SCHEMES.nightman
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
    gsWindowEnd = 0,     -- Ghostly Strike 7s no-Stealth window!
    riposteUp = false,
    prevRiposte = false,
    prevGS = false,
    mhPoison = false, mhPoisonSec = 0,
    ohPoison = false, ohPoisonSec = 0,
    activeBuffs = {},    -- name -> { expires, dur, icon }
    targetDebuffs = {},  -- name -> { expires, dur, icon }
    surgeStart = 0, surgeDur = 1.0, surgeColor = SCHEMES.nightman.glow,
    pulsePhase = 0,
    editShown = false,
    gsPreview = false,
    ripostePreview = false,
    knownCDs = {},
    racialByName = nil,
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

local function TriggerSlashSurge(color, dur)
    state.surgeColor = color or Pal().glow
    state.surgeStart = GetTime()
    state.surgeDur = dur or 0.9
    HUD:WakeUpdate()
end

local function ResolveFirstKnown(names)
    for _, nm in ipairs(names) do
        local ent = C.IsSpellKnownByName(nm)
        if ent then return nm, ent end
    end
    return nil, nil
end

local function RefreshKnownSpells()
    state.racialByName = select(2, C.GetPlayerRacialInfo())
    state.hasOffhand = (OffhandHasWeapon and OffhandHasWeapon() == true)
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
                byName[nm] = {
                    expires = C.SafeNumber(a.expirationTime) or 0,
                    dur = C.SafeNumber(a.duration) or 0,
                    icon = (not C.IsSecret(a.icon)) and a.icon or nil,
                }
            end
        end
    end
    return byName, hidden
end

local function SyncAurasAndPoisons()
    local now = GetTime()
    local pMap, pHidden = ScanAurasSafe("player", "HELPFUL")
    if not pHidden then
        wipe(state.activeBuffs)
        for nm, v in pairs(pMap) do state.activeBuffs[nm] = v end
    else
        for nm, v in pairs(pMap) do state.activeBuffs[nm] = v end
        if CM then
            for _, nm in ipairs({ "Slice and Dice", "Envenom", "Ghostly Strike", "Blade Flurry", "Adrenaline Rush" }) do
                local cr = CM:ReadTrackedBuff(nm)
                if cr and cr.tracked and cr.active then
                    local exp = (cr.startTime and cr.duration and cr.duration > 0) and (cr.startTime + cr.duration) or 0
                    state.activeBuffs[nm] = { expires = exp, dur = cr.duration or 0, icon = cr.icon }
                end
            end
        end
    end

    wipe(state.targetDebuffs)
    if UnitExists and UnitExists("target") and UnitCanAttack and C.SafeBool(UnitCanAttack("player", "target")) then
        local tMap = ScanAurasSafe("target", "HARMFUL|PLAYER")
        for nm, v in pairs(tMap) do state.targetDebuffs[nm] = v end
    end

    if GetWeaponEnchantInfo then
        local ok, hMH, mhMs, _, _, hOH, ohMs = pcall(GetWeaponEnchantInfo)
        if ok and not C.IsSecret(hMH) then
            state.mhPoison = (hMH == true)
            state.mhPoisonSec = (C.SafeNumber(mhMs) or 0) / 1000
            state.ohPoison = (hOH == true)
            state.ohPoisonSec = (C.SafeNumber(ohMs) or 0) / 1000
        end
    end
    state.hasOffhand = (OffhandHasWeapon and OffhandHasWeapon() == true)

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
end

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

    return f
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

    -- 2. Left Curved Energy Arc (Secret-Safe!)
    local pal = Pal()
    self.energyArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDRogueEnergyArc",
        side = "LEFT", radius = 155, thickness = 15, segments = 64,
        trackColor = { 0.05, 0.03, 0.09, 0.86 }, trimColor = pal.glow,
        fillColor = pal.energy, fillColorEnd = pal.energyEnd,
    })
    self.energyArc:EnableNativeStatusBar()

    -- 3. Right Curved Slice & Dice / Envenom / Burst Arc + Thin Inner Racial Arc
    self.buffArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDRogueBuffArc",
        side = "RIGHT", radius = 155, thickness = 15, segments = 64,
        trackColor = { 0.05, 0.03, 0.09, 0.86 }, trimColor = pal.glow,
        fillColor = pal.combo, fillColorEnd = pal.accent,
    })
    self.racialArc = AE:CreateCurvedArc(root, {
        name = "JimJimHUDRogueRacialArc",
        side = "RIGHT", radius = 136, thickness = 5, segments = 36,
        showBackdrop = false, showSpark = false, fillColor = pal.accent,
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
    swFrame:SetSize(256, 18)
    swFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -144)
    if swFrame.SetBackdrop then
        swFrame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        swFrame:SetBackdropColor(0.04, 0.03, 0.07, 0.88)
        swFrame:SetBackdropBorderColor(0.16, 0.14, 0.22, 0.95)
    end
    local mh = CreateFrame("StatusBar", nil, swFrame)
    mh:SetPoint("TOPLEFT", 2, -2); mh:SetPoint("TOPRIGHT", -2, -2); mh:SetHeight(7)
    mh:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8"); mh:SetMinMaxValues(0, 1)
    local oh = CreateFrame("StatusBar", nil, swFrame)
    oh:SetPoint("BOTTOMLEFT", 2, 2); oh:SetPoint("BOTTOMRIGHT", -2, 2); oh:SetHeight(5)
    oh:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8"); oh:SetMinMaxValues(0, 1)
    swFrame.mh = mh; swFrame.oh = oh
    self.swFrame = swFrame

    -- 6. Ability Row (rg_abilities: Riposte, GS, Garrote, Ambush, Envenom, SnD, Expose, Rupture, Death Mark, Stun, Mutilate)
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

    -- 7. Cooldown Row (rg_cooldowns: Abilities + Racials + Trinkets 13/14)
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

    -- 8. Buff Timer Bars (rg_aurabars: Slice and Dice, Envenom, Ghostly Strike 7s)
    local auraFrame = CreateFrame("Frame", "JimJimHUDRogueAuraBars", UIParent)
    auraFrame:SetSize(256, 48)
    auraFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -96)
    auraFrame.bars = {}
    for i = 1, 3 do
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

    -- 9. Mirrored Riposte / Ghostly Strike Proc Alerts (rg_procs)
    local procL = CreateDaggerTile(root, 48); procL:SetPoint("RIGHT", root, "CENTER", -196, 0); procL:Hide()
    local procR = CreateDaggerTile(root, 48); procR:SetPoint("LEFT", root, "CENTER", 196, 0); procR:Hide()
    procR.icon:SetTexCoord(0.92, 0.08, 0.08, 0.92)
    self.procL = procL; self.procR = procR

    -- 10. OOC Poison Reminder Badge
    local poisonText = root:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    poisonText:SetPoint("CENTER", UIParent, "CENTER", 0, 102)
    self.poisonText = poisonText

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
        Reg("rg_combo",     cpFrame,   "Rogue Combo Points",      0, -124, "rg_bars")
        Reg("rg_swing",     swFrame,   "Rogue MH/OH Swing",       0, -144, "rg_bars")
        Reg("rg_abilities", abFrame,   "Rogue Ability Row",       0,  146, "rg_ab")
        Reg("rg_cooldowns", cdFrame,   "Rogue Cooldowns",         0, -176, "rg_cd")
        Reg("rg_aurabars",  auraFrame, "SnD / Envenom / GS Bars", 0,  -96, "rg_bars")
    end

    -- Events (ZERO CLEU!)
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_SWING")
    ev:RegisterUnitEvent("UNIT_COMBAT", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    ev:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
    ev:RegisterUnitEvent("UNIT_AURA", "player")
    ev:RegisterEvent("PLAYER_TARGET_CHANGED")
    ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
        local now = GetTime()
        if event == "PLAYER_SWING" then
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
            HUD:WakeUpdate()
        elseif event == "UNIT_COMBAT" and arg1 == "player" and not C.IsSecret(arg2) and arg2 == "PARRY" then
            if state.mhEnd > now and state.mhDur > 0.3 then
                local rem = state.mhEnd - now
                local fl = state.mhDur * 0.20
                if rem > fl then
                    state.mhEnd = now + math.max(fl, rem - state.mhDur * 0.40)
                    state.mhStart = state.mhEnd - state.mhDur
                end
            end
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            local sid = C.SafeNumber(arg3)
            local nm = sid and C.GetSpellName(sid) or nil
            if nm == "Ghostly Strike" then
                state.gsWindowEnd = now + 7.0
                if HUD.RunReport then HUD.RunReport:RecordMetric("ghostlyUsed", 1) end
                TriggerSlashSurge(Pal().accent, 1.0)
            elseif nm == "Ambush" or nm == "Garrote" then
                -- Consumes Ghostly Strike's 7s no-Stealth window early!
                state.gsWindowEnd = 0
                TriggerSlashSurge(Pal().comboFull, 0.9)
            elseif nm == "Riposte" then
                if HUD.RunReport then HUD.RunReport:RecordMetric("riposteUsed", 1) end
                TriggerSlashSurge(Pal().glow, 0.85)
            elseif nm == "Kick" then
                if HUD.RunReport then HUD.RunReport:RecordMetric("kicksLanded", 1) end
            elseif nm == "Adrenaline Rush" or nm == "Blade Flurry" or nm == "Cold Blood" or nm == "Shadowstep" then
                if HUD.RunReport then HUD.RunReport:RecordMetric("cdBurstUsed", 1) end
                TriggerSlashSurge(Pal().glow, 1.15)
            elseif (nm == "Eviscerate" or nm == "Envenom" or nm == "Rupture" or nm == "Expose Armor" or nm == "Slice and Dice") and (not state.cpSecret) and state.cpKnown >= 5 then
                if HUD.RunReport then HUD.RunReport:RecordMetric("finishers5CP", 1) end
                TriggerSlashSurge(Pal().comboFull, 1.0)
            end
            HUD:WakeUpdate()
        elseif event == "PLAYER_EQUIPMENT_CHANGED" then
            RefreshKnownSpells()
            HUD:WakeUpdate()
        else
            HUD:WakeUpdate()
        end
    end)

    self:ApplyLayout()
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
    self.energyArc:SetGeometry(R, 15); self.energyArc:SetShown(db.showEnergyArc ~= false)
    self.energyArc:SetTrimColor(pal.glow[1], pal.glow[2], pal.glow[3], 0.72)
    self.buffArc:SetGeometry(R, 15); self.buffArc:SetShown(db.showBuffArc ~= false)
    self.buffArc:SetTrimColor(pal.glow[1], pal.glow[2], pal.glow[3], 0.72)
    self.racialArc:SetGeometry(math.max(96, R - 19), 5)
    self.cpFrame:SetShown(db.showCombo ~= false)
    self.swFrame:SetShown(db.showSwing ~= false)
    self.abFrame:SetShown(db.showAbilities ~= false)
    self.cdFrame:SetShown(db.showCooldowns ~= false)
    self.auraFrame:SetShown(db.showAuraBars ~= false)
end

function RG:IsIdle()
    if state.editShown or state.gsPreview or state.ripostePreview then return false end
    local now = GetTime()
    if state.mhEnd > now or state.ohEnd > now or state.gsWindowEnd > now then return false end
    if (now - (state.surgeStart or 0)) < (state.surgeDur or 0) then return false end
    if state.riposteUp or next(state.activeBuffs) ~= nil then return false end
    return true
end

function RG:OnUpdate(elapsed)
    if not self.root then return end
    local db = GetDB()
    local pal = Pal()
    local now = GetTime()
    SyncAurasAndPoisons()

    -- Run Report uptimes
    if HUD.inCombat and HUD.RunReport then
        if state.activeBuffs["Slice and Dice"] then HUD.RunReport:AddUptime("sndUp", elapsed) end
        if state.activeBuffs["Envenom"] then HUD.RunReport:AddUptime("envenomUp", elapsed) end
        if state.targetDebuffs["Rupture"] then HUD.RunReport:AddUptime("ruptureUp", elapsed) end
        if state.targetDebuffs["Garrote"] then HUD.RunReport:AddUptime("garroteUp", elapsed) end
        if state.targetDebuffs["Expose Armor"] then HUD.RunReport:AddUptime("exposeUp", elapsed) end
    end

    -- 1. Left Energy Arc (Secret-Safe!)
    if db.showEnergyArc ~= false and UnitPower and UnitPowerMax then
        local rawCur, rawMax = UnitPower("player", EN_TYPE), UnitPowerMax("player", EN_TYPE)
        if C.IsSecret(rawCur) or C.IsSecret(rawMax) then
            state.energySecret = true
            self.energyArc:SetNativeSecretValue(rawCur, rawMax, pal.energy[1], pal.energy[2], pal.energy[3])
            pcall(self.energyArc.valueText.SetFormattedText, self.energyArc.valueText, "%d", rawCur)
            self.energyArc.labelText:SetText("ENERGY")
        else
            state.energySecret = false
            local cur, mx = C.SafeNumber(rawCur) or 0, math.max(1, C.SafeNumber(rawMax) or 100)
            state.energyPct = (cur / mx) * 100
            self.energyArc:SetColor(pal.energy[1], pal.energy[2], pal.energy[3], pal.energyEnd[1], pal.energyEnd[2], pal.energyEnd[3])
            self.energyArc:SetValue(cur / mx)
            self.energyArc.valueText:SetText(tostring(math.floor(cur + 0.5)))
            self.energyArc.labelText:SetText("ENERGY")
        end
    end

    -- 2. Right Buff Arc (Slice and Dice / Envenom / Ghostly Strike 7s)
    if db.showBuffArc ~= false then
        local gsRem = state.gsPreview and 5.2 or math.max(0, state.gsWindowEnd - now)
        local snd = state.activeBuffs["Slice and Dice"]
        local env = state.activeBuffs["Envenom"]
        if gsRem > 0 then
            self.buffArc:SetColor(pal.accent[1], pal.accent[2], pal.accent[3])
            self.buffArc:SetValue(math.min(1, gsRem / 7.0))
            self.buffArc.valueText:SetText(FormatShort(gsRem))
            self.buffArc.labelText:SetText("GS WINDOW")
        elseif env and env.expires > now and env.dur > 0 then
            local rem = env.expires - now
            self.buffArc:SetColor(0.24, 0.90, 0.44)
            self.buffArc:SetValue(rem / env.dur)
            self.buffArc.valueText:SetText(FormatShort(rem))
            self.buffArc.labelText:SetText("ENVENOM")
        elseif snd and snd.expires > now and snd.dur > 0 then
            local rem = snd.expires - now
            self.buffArc:SetColor(pal.combo[1], pal.combo[2], pal.combo[3])
            self.buffArc:SetValue(rem / snd.dur)
            self.buffArc.valueText:SetText(FormatShort(rem))
            self.buffArc.labelText:SetText("SLICE & DICE")
        else
            self.buffArc:SetValue(0); self.buffArc.valueText:SetText(""); self.buffArc.labelText:SetText("")
        end
    end

    -- 3. Secret-Safe 5-Segment Combo Points Bar (direct C++ SetValue passthrough!)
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

    -- 4. Dual MH / OH Swing Timer
    if db.showSwing ~= false then
        local mhPct = (state.mhEnd > now) and math.min(1, math.max(0, (now - state.mhStart) / math.max(0.1, state.mhDur))) or 0
        local ohPct = (state.ohEnd > now) and math.min(1, math.max(0, (now - state.ohStart) / math.max(0.1, state.ohDur))) or 0
        self.swFrame.mh:SetStatusBarColor(pal.swing[1], pal.swing[2], pal.swing[3], 0.95)
        self.swFrame.mh:SetValue(mhPct)
        local showOH = db.showOffhand and state.hasOffhand
        self.swFrame.oh:SetShown(showOH)
        if showOH then
            self.swFrame.oh:SetStatusBarColor(pal.offhand[1], pal.offhand[2], pal.offhand[3], 0.92)
            self.swFrame.oh:SetValue(ohPct)
        end
    end

    -- 5. Ability Row (w/ Ghostly Strike 7s glow on Garrote & Ambush!)
    if db.showAbilities ~= false then
        local gsActive = (state.gsWindowEnd > now) or state.gsPreview
        local idx = 0
        for _, def in ipairs(ABILITY_DEFS) do
            local nm, ent = ResolveFirstKnown(def.names)
            if (nm or HUD.testMode or state.editShown) and idx < 9 then
                idx = idx + 1
                local tile = self.abFrame.tiles[idx]
                local dispName = nm or def.names[1]
                tile.icon:SetTexture((ent and ent.icon) or def.icon)
                local aura = def.buff and state.activeBuffs[dispName] or state.targetDebuffs[dispName]
                local onCD, rem = C.ApplySpellCooldown(nil, nil, dispName)
                local glowOn = (def.gsGlow and gsActive) or (def.key == "riposte" and state.riposteUp)
                local inRange = (db.rangeTint and UnitExists and UnitExists("target") and UnitCanAttack and C.SafeBool(UnitCanAttack("player", "target"))) and (C.IsSpellInRange and C.IsSpellInRange(dispName, "target")) or nil
                if inRange == false then
                    tile.icon:SetVertexColor(1.0, 0.28, 0.26); tile.ring:SetVertexColor(1.0, 0.28, 0.26)
                else
                    tile.icon:SetVertexColor(1, 1, 1)
                    local rc = glowOn and pal.glow or pal.accent
                    tile.ring:SetVertexColor(rc[1], rc[2], rc[3])
                end
                tile.glow:SetVertexColor(pal.glow[1], pal.glow[2], pal.glow[3])
                tile.glow:SetAlpha(glowOn and (0.55 + 0.35 * math.sin(now * 9)) or 0)
                tile.icon:SetDesaturated((onCD == true) and not aura and not glowOn)
                tile.num:SetText((aura and aura.expires > now) and FormatShort(aura.expires - now) or ((rem and rem > 0.1) and FormatShort(rem) or ""))
                tile.keyText:SetText((db.showKeybinds ~= false) and C.FindSpellKeybind(dispName) or "")
                tile:Show()
            end
        end
        for j = idx + 1, 9 do self.abFrame.tiles[j]:Hide() end
    end

    -- 6. Cooldown Row (Abilities + Racials + Trinkets 13/14)
    if db.showCooldowns ~= false then
        local idx = 0
        for _, def in ipairs(state.knownCDs) do
            if idx < 10 then
                local onCD, rem, tex = false, 0, def.icon
                if def.kind == "slot" then
                    if GetInventoryItemTexture then tex = GetInventoryItemTexture("player", def.slot) or 134400 end
                    if GetInventoryItemCooldown then
                        local ok, st, dr = pcall(GetInventoryItemCooldown, "player", def.slot)
                        if ok and not C.IsSecret(st) and not C.IsSecret(dr) then
                            st, dr = C.SafeNumber(st) or 0, C.SafeNumber(dr) or 0
                            if st > 0 and dr > 1.5 then onCD = true; rem = math.max(0, (st + dr) - now) end
                        end
                    end
                else
                    onCD, rem = C.ApplySpellCooldown(nil, nil, def.name)
                end
                local show = (db.cdMode == "always") or (db.cdMode == "oncd" and onCD) or (db.cdMode == "ready" and not onCD)
                if show then
                    idx = idx + 1
                    local tile = self.cdFrame.tiles[idx]
                    tile.icon:SetTexture(tex or 134400)
                    tile.ring:SetVertexColor(onCD and 0.45 or pal.accent[1], onCD and 0.45 or pal.accent[2], onCD and 0.55 or pal.accent[3])
                    tile.icon:SetDesaturated(onCD == true)
                    tile.num:SetText((rem and rem > 0.1) and FormatShort(rem) or "")
                    tile.keyText:SetText((def.kind == "spell" and db.showKeybinds ~= false) and C.FindSpellKeybind(def.name) or "")
                    tile:Show()
                end
            end
        end
        for j = idx + 1, 10 do self.cdFrame.tiles[j]:Hide() end
    end

    -- 7. Buff Timer Bars (SnD, Envenom, Ghostly Strike 7s)
    if db.showAuraBars ~= false then
        local entries = {}
        local gsRem = state.gsPreview and 5.2 or math.max(0, state.gsWindowEnd - now)
        if gsRem > 0 then entries[#entries + 1] = { name = "Ghostly Strike", icon = 136136, rem = gsRem, dur = 7, col = pal.accent } end
        local snd = state.activeBuffs["Slice and Dice"]
        if snd and snd.expires > now and snd.dur > 0 then entries[#entries + 1] = { name = "Slice and Dice", icon = 132306, rem = snd.expires - now, dur = snd.dur, col = pal.combo } end
        local env = state.activeBuffs["Envenom"]
        if env and env.expires > now and env.dur > 0 then entries[#entries + 1] = { name = "Envenom", icon = 132287, rem = env.expires - now, dur = env.dur, col = { 0.24, 0.90, 0.44 } } end
        for i = 1, 3 do
            local b = self.auraFrame.bars[i]; local d = entries[i]
            if d then
                b:SetStatusBarColor(d.col[1], d.col[2], d.col[3], 0.90)
                b:SetValue(math.min(1, d.rem / math.max(0.1, d.dur)))
                b.icon:SetTexture(d.icon); b.label:SetText(d.name); b.time:SetText(FormatShort(d.rem))
                b:Show()
            else b:Hide() end
        end
    end

    -- 8. Mirrored Riposte / Proc Alerts
    local procTex = (db.showProcs and state.riposteUp and 132336) or (db.showProcs and ((state.gsWindowEnd > now) or state.gsPreview) and 136136) or nil
    if procTex then
        local pulse = 0.72 + 0.28 * math.sin(now * 9)
        self.procL.icon:SetTexture(procTex); self.procL.ring:SetVertexColor(pal.glow[1], pal.glow[2], pal.glow[3]); self.procL:SetAlpha(pulse); self.procL:Show()
        self.procR.icon:SetTexture(procTex); self.procR.ring:SetVertexColor(pal.glow[1], pal.glow[2], pal.glow[3]); self.procR:SetAlpha(pulse); self.procR:Show()
    else
        self.procL:Hide(); self.procR:Hide()
    end

    -- 9. Poison Reminder OOC
    if db.showPoisons and (not HUD.inCombat) then
        local miss = {}
        if not state.mhPoison then miss[#miss + 1] = "MH Poison" end
        if state.hasOffhand and not state.ohPoison then miss[#miss + 1] = "OH Poison" end
        self.poisonText:SetText(#miss > 0 and ("|cff4ade80MISSING: " .. table.concat(miss, " • ") .. "|r") or "")
    else
        self.poisonText:SetText("")
    end

    -- 10. Living Shadowsteel Daggers Artwork + Slash Surge
    if (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false) then
        local R = JimJimHUDDB.arcRadius or 155
        local sc = R / 155.0
        local off = 105 * sc
        local dAlpha = (JimJimHUDDB and JimJimHUDDB.designAlpha) or 0.90
        state.pulsePhase = state.pulsePhase + elapsed * 2.6
        local breathe = 0.5 + 0.5 * math.sin(state.pulsePhase * 0.7)
        local baseA = HUD.inCombat and 0.88 or 0.36
        self.artLeft:SetAlpha(math.min(1, (baseA + 0.12 * breathe) * dAlpha))
        self.artRight:SetAlpha(math.min(1, (baseA + 0.12 * breathe) * dAlpha))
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
    return {
        { name = "Slice and Dice", spellName = "Slice and Dice" },
        { name = "Ghostly Strike", spellName = "Ghostly Strike" },
        { name = "Envenom",        spellName = "Envenom" },
        { name = "Blade Flurry",   spellName = "Blade Flurry" },
        { name = "Adrenaline Rush",spellName = "Adrenaline Rush" },
    }
end

function RG:BuildReadyCheckRows()
    local rows = {
        { label = "Main-Hand Poison", state = state.mhPoison and (state.mhPoisonSec < 300 and "expiring" or "ready") or "missing", detail = state.mhPoison and FormatShort(state.mhPoisonSec) or "Apply poison", icon = 132273, required = true },
    }
    if state.hasOffhand then
        rows[#rows + 1] = { label = "Off-Hand Poison", state = state.ohPoison and (state.ohPoisonSec < 300 and "expiring" or "ready") or "missing", detail = state.ohPoison and FormatShort(state.ohPoisonSec) or "Apply poison", icon = 132273, required = true }
    end
    return rows
end

function RG:BuildRunReportRows(summary)
    local m = summary.metrics
    local ct = math.max(1, m.combatTime or 1)
    local sPct = math.min(100, math.floor((m.sndUp or 0) / ct * 100 + 0.5))
    local rPct = math.min(100, math.floor((m.ruptureUp or 0) / ct * 100 + 0.5))
    return {
        { label = "Slice and Dice up",   pct = sPct, valueText = sPct .. "%", note = sPct >= 80 and "great uptime" or "keep SnD rolling" },
        { label = "Rupture uptime",      pct = rPct, valueText = rPct .. "%", note = "" },
        { label = "5-CP Finishers",      pct = math.min(100, (m.finishers5CP or 0) * 4), valueText = tostring(m.finishers5CP or 0), note = "" },
        { label = "Riposte / Ghostly",   pct = math.min(100, ((m.riposteUsed or 0) + (m.ghostlyUsed or 0)) * 5), valueText = string.format("%d / %d", m.riposteUsed or 0, m.ghostlyUsed or 0), note = "" },
        { label = "Kicks landed",        pct = (m.kicksLanded or 0) > 0 and 95 or 65, valueText = tostring(m.kicksLanded or 0), note = "interrupts" },
    }
end

function RG:OnSpecChanged() state.spec = SD.GetEffectiveSpec(); RefreshKnownSpells(); self:ApplyLayout() end
function RG:OnSpellsOrTalentsChanged() state.spec = SD.GetEffectiveSpec(); RefreshKnownSpells(); self:ApplyLayout() end
function RG:OnTestModeChanged(on) if not on then state.gsPreview = false; state.ripostePreview = false end end

function RG:HandleSlashCommand(cmd, arg)
    arg = (arg or ""):lower()
    if cmd == "scheme" and SCHEMES[arg] then
        GetCharDB().scheme = arg; self:ApplyLayout(); HUD:Print("Rogue scheme: " .. SCHEMES[arg].label); return true
    elseif cmd == "gs" and arg == "test" then
        state.gsPreview = not state.gsPreview; HUD:WakeUpdate(); return true
    elseif cmd == "riposte" and arg == "test" then
        state.ripostePreview = not state.ripostePreview; HUD:WakeUpdate(); return true
    elseif cmd == "poisons" then
        HUD:Print(string.format("Poisons: MH=%s(%ds) OH=%s(%ds)", tostring(state.mhPoison), math.floor(state.mhPoisonSec), tostring(state.ohPoison), math.floor(state.ohPoisonSec))); return true
    end
    return false
end

-- =========================================================================
-- 5 Dynamic Rogue Sidebar Tabs
-- =========================================================================
function RG:BuildSidebarTabs(O)
    local db = GetDB(); local ch = GetCharDB()
    O.AddTab("rg_core", "Rogue HUD & Scheme", "Interface\\Icons\\Ability_Stealth", function(p)
        O.CreateSectionHeader(p, "Color Scheme & Living Artwork", 0, -4, 452)
        O.CreateDropdown(p, "Color scheme", "Nightman Purple, Rogue Gold, or Venom.", 0, -26, 224,
            { { value = "nightman", label = "Nightman Purple" }, { value = "gold", label = "Rogue Gold" }, { value = "venom", label = "Venom Emerald" } },
            function() return ch.scheme or "nightman" end, function(v) ch.scheme = v; RG:ApplyLayout() end)
        O.CreateToggle(p, "Shadowsteel Daggers", "Edge-aligned daggers & slash surges.", 234, -26, 214, function() return db.showClassArt end, function(v) db.showClassArt = v; RG:ApplyLayout() end)
        O.CreateToggle(p, "Left Energy Arc", "Secret-safe curved Energy gauge.", 0, -56, 214, function() return db.showEnergyArc end, function(v) db.showEnergyArc = v; RG:ApplyLayout() end)
        O.CreateToggle(p, "Right SnD/GS Arc", "Tracks SnD, Envenom & GS 7s window.", 234, -56, 214, function() return db.showBuffArc end, function(v) db.showBuffArc = v; RG:ApplyLayout() end)
        O.CreateActionButton(p, "Test Slash Surge", 0, -92, 148, 24, function() TriggerSlashSurge(Pal().glow, 1.05) end)
    end)

    O.AddTab("rg_ab", "Abilities & Ghostly", "Interface\\Icons\\INV_Sword_36", function(p)
        O.CreateSectionHeader(p, "Ability Row & Ghostly Strike 7s Window", 0, -4, 452)
        O.CreateToggle(p, "Show Ability Row", "Riposte, GS, Garrote, Ambush, SnD, Rupture...", 0, -26, 214, function() return db.showAbilities end, function(v) db.showAbilities = v; RG:ApplyLayout() end)
        O.CreateToggle(p, "Red out-of-range tint", "Highlight melee spells out of reach.", 234, -26, 214, function() return db.rangeTint end, function(v) db.rangeTint = v end)
        O.CreateToggle(p, "Show keybinds", "Action bar & macro keybind text.", 0, -54, 214, function() return db.showKeybinds end, function(v) db.showKeybinds = v end)
        O.CreateActionButton(p, "Preview GS 7s Window", 234, -54, 160, 24, function() state.gsPreview = not state.gsPreview; HUD:WakeUpdate() end)
    end)

    O.AddTab("rg_bars", "Combo & Swing Bars", "Interface\\Icons\\Ability_Rogue_Eviscerate", function(p)
        O.CreateSectionHeader(p, "Combo Points, Dual Swing & Buff Bars", 0, -4, 452)
        O.CreateToggle(p, "Combo Points bar", "Secret-safe 5-segment CP bar.", 0, -26, 214, function() return db.showCombo end, function(v) db.showCombo = v; RG:ApplyLayout() end)
        O.CreateToggle(p, "Dual swing timer", "Main-hand + 40% parry haste.", 234, -26, 214, function() return db.showSwing end, function(v) db.showSwing = v; RG:ApplyLayout() end)
        O.CreateToggle(p, "Include off-hand", "Shown while dual-wielding.", 0, -54, 214, function() return db.showOffhand end, function(v) db.showOffhand = v end)
        O.CreateToggle(p, "Buff timer bars", "SnD, Envenom & GS 7s horizontal bars.", 234, -54, 214, function() return db.showAuraBars end, function(v) db.showAuraBars = v; RG:ApplyLayout() end)
    end)

    O.AddTab("rg_cd", "Cooldowns & Procs", "Interface\\Icons\\Ability_Rogue_Sprint", function(p)
        O.CreateSectionHeader(p, "Cooldown Row & Mirrored Proc Alerts", 0, -4, 452)
        O.CreateToggle(p, "Show Cooldown row", "Includes Trinkets 13/14 & Racials.", 0, -26, 214, function() return db.showCooldowns end, function(v) db.showCooldowns = v; RG:ApplyLayout() end)
        O.CreateDropdown(p, "CD display mode", "Always, only on CD, or only ready.", 234, -26, 214,
            { { value = "always", label = "Always" }, { value = "oncd", label = "On CD" }, { value = "ready", label = "Ready" } },
            function() return db.cdMode end, function(v) db.cdMode = v end)
        O.CreateToggle(p, "Mirrored proc alerts", "Side bouncing icons for Riposte/GS.", 0, -56, 214, function() return db.showProcs end, function(v) db.showProcs = v end)
        O.CreateToggle(p, "Proc alert sound", "Play sound on Riposte proc.", 234, -56, 214, function() return db.procSound end, function(v) db.procSound = v end)
        O.CreateActionButton(p, "Preview Riposte Proc", 0, -92, 160, 24, function() state.ripostePreview = not state.ripostePreview; HUD:WakeUpdate() end)
    end)

    O.AddTab("rg_misc", "Poisons & Visuals", "Interface\\Icons\\Ability_Poisons", function(p)
        O.CreateSectionHeader(p, "Weapon Poisons", 0, -4, 452)
        O.CreateToggle(p, "OOC poison reminders", "Flags missing MH / OH poisons.", 0, -26, 240, function() return db.showPoisons end, function(v) db.showPoisons = v end)
    end)
end

function RG:PrintDebug()
    HUD:Print(string.format("Rogue v2: Spec=%s Scheme=%s CP=%d(secret=%s) MH=%s OH=%s GS=%.1fs",
        tostring(state.spec), tostring(GetCharDB().scheme), state.cpKnown, tostring(state.cpSecret),
        tostring(state.mhPoison), tostring(state.ohPoison), math.max(0, state.gsWindowEnd - GetTime())))
end
