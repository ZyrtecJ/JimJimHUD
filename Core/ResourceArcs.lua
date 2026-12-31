-- JimJimHUD: Optional Outer Curved Health & Mana/Power Arcs (Disabled by Default)
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local AE = HUD.ArcEngine

HUD.ResourceArcs = {}
local RA = HUD.ResourceArcs

local POWER_COLORS = {
    [0] = { 0.24, 0.56, 1.00 }, -- Mana
    [1] = { 0.90, 0.22, 0.22 }, -- Rage
    [2] = { 0.95, 0.55, 0.20 }, -- Focus
    [3] = { 0.98, 0.85, 0.22 }, -- Energy
    [6] = { 0.25, 0.82, 0.95 }, -- Runic Power
}

local BUILTIN_MANA_CLASSES = {
    MAGE = true, WARLOCK = true, PRIEST = true, SHAMAN = true, HUNTER = true, DRUID = true,
}

function RA:ShouldHidePowerArc()
    local pType = UnitPowerType and UnitPowerType("player") or 0
    if C.IsSecret(pType) then pType = 0 end
    if pType ~= 0 then return false end
    local m = HUD.activeModule
    if m then
        if m.manaArc and m.manaArc.IsShown then
            return m.manaArc:IsShown() == true
        end
        if m.resArc and m.resArc.IsShown then
            return m.resArc:IsShown() == true
        end
        return false
    end
    local _, cls = UnitClass("player")
    return BUILTIN_MANA_CLASSES[cls] == true
end

function RA:SyncPowerArcVisibility()
    if not self.powerArc then return false end
    local hide = self:ShouldHidePowerArc()
    self.powerArc:SetShown(not hide)
    return not hide
end

function RA:Init(anchor)
    self.anchor = anchor
    self.container = CreateFrame("Frame", "JimJimHUDResourceArcs", anchor)
    self.container:SetAllPoints(anchor)

    local radius = (JimJimHUDDB and JimJimHUDDB.arcRadius or 155) + 27

    -- Left outer arc: Health (green -> amber -> crimson)
    self.healthArc = AE:CreateCurvedArc(self.container, {
        name = "JimJimHUDHealthArc",
        side = "LEFT",
        radius = radius,
        thickness = 9,
        topDeg = 141,
        botDeg = 219,
        segments = 44,
        fillDirection = "BOTTOM_TO_TOP",
        fillColor = { 0.22, 0.84, 0.38 },
        trackColor = { 0.05, 0.05, 0.07, 0.68 },
        trimColor = { 0.52, 0.56, 0.58, 0.42 },
        showSpark = true,
    })
    self.healthArc:EnableNativeStatusBar()

    -- Right outer arc: Power (Mana / Rage / Energy)
    self.powerArc = AE:CreateCurvedArc(self.container, {
        name = "JimJimHUDPowerArc",
        side = "RIGHT",
        radius = radius,
        thickness = 9,
        topDeg = 39,
        botDeg = -39,
        segments = 44,
        fillDirection = "BOTTOM_TO_TOP",
        fillColor = { 0.24, 0.56, 1.00 },
        trackColor = { 0.05, 0.05, 0.07, 0.68 },
        trimColor = { 0.52, 0.56, 0.58, 0.42 },
        showSpark = true,
    })
    self.powerArc:EnableNativeStatusBar()

    self.lastHPPct = 1.0
    self.lastPowerPct = 1.0
    self.secretHP = false
    self.secretPower = false

    -- Event watcher for instant player HP/power updates
    local ev = CreateFrame("Frame")
    ev:RegisterUnitEvent("UNIT_HEALTH", "player")
    ev:RegisterUnitEvent("UNIT_MAXHEALTH", "player")
    ev:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
    ev:RegisterUnitEvent("UNIT_MAXPOWER", "player")
    ev:RegisterUnitEvent("UNIT_DISPLAYPOWER", "player")
    ev:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
    ev:SetScript("OnEvent", function()
        RA:Refresh()
    end)
    self.eventFrame = ev

    self:ApplyLayout()
    self:Refresh()
end

function RA:ApplyLayout()
    if not self.container then return end
    local enabled = JimJimHUDDB and JimJimHUDDB.showResourceArcs == true
    if not enabled then
        self.container:Hide()
        return
    end
    self.container:Show()

    local radius = (JimJimHUDDB and JimJimHUDDB.arcRadius or 155) + 27
    self.healthArc:SetGeometry(radius, 9)
    self.powerArc:SetGeometry(radius, 9)

    local showText = (JimJimHUDDB and JimJimHUDDB.showResourceText ~= false)
    if showText then
        self.healthArc.valueText:Show()
        self.powerArc.valueText:Show()
    else
        self.healthArc.valueText:Hide()
        self.powerArc.valueText:Hide()
    end
    self.healthArc.labelText:SetText("")
    self.powerArc.labelText:SetText("")
    self:SyncPowerArcVisibility()
end

function RA:UpdateTestMode(t)
    if not self.container or not self.container:IsShown() then return end
    local hp = 0.58 + 0.32 * (0.5 + 0.5 * math.sin(t * 0.9))
    local mp = 0.42 + 0.44 * (0.5 + 0.5 * math.cos(t * 0.7))

    local hr, hg, hb = 0.22, 0.84, 0.38
    if hp < 0.35 then
        hr, hg, hb = 0.95, 0.24, 0.22
    elseif hp < 0.65 then
        hr, hg, hb = 0.95, 0.74, 0.20
    end
    self.healthArc:SetNativeMode(false)
    self.healthArc:SetColor(hr, hg, hb)
    self.healthArc:SetValue(hp)
    self.healthArc.valueText:SetText(string.format("%d%%", math.floor(hp * 100 + 0.5)))

    if self:SyncPowerArcVisibility() then
        self.powerArc:SetNativeMode(false)
        self.powerArc:SetColor(0.24, 0.56, 1.00)
        self.powerArc:SetValue(mp)
        self.powerArc.valueText:SetText(string.format("%d%%", math.floor(mp * 100 + 0.5)))
    end
end

function RA:Refresh()
    if not self.container or not self.container:IsShown() then return end
    if HUD.testMode then return end

    -- Health (secret-value safe via native masked StatusBar passthrough!)
    local curHP = UnitHealth and UnitHealth("player") or 0
    local maxHP = UnitHealthMax and UnitHealthMax("player") or 1
    if C.IsSecret(curHP) or C.IsSecret(maxHP) then
        self.secretHP = true
        self.healthArc:SetNativeSecretValue(curHP, maxHP, 0.22, 0.84, 0.38)
        self.healthArc:SetPulse(false)
        if JimJimHUDDB and JimJimHUDDB.showResourceText ~= false then
            local ok = pcall(self.healthArc.valueText.SetFormattedText, self.healthArc.valueText, "%d", curHP)
            if not ok then pcall(self.healthArc.valueText.SetText, self.healthArc.valueText, curHP) end
        end
    else
        self.secretHP = false
        self.healthArc:SetNativeMode(false)
        curHP = C.SafeNumber(curHP) or 0
        maxHP = C.SafeNumber(maxHP) or 1
        local hp = (maxHP > 0) and (curHP / maxHP) or 0
        self.lastHPPct = hp
        local hr, hg, hb = 0.22, 0.84, 0.38
        if hp <= 0.30 then
            hr, hg, hb = 0.96, 0.22, 0.22
            self.healthArc:SetPulse(true, 0.96, 0.20, 0.20, 0.65)
        elseif hp <= 0.60 then
            hr, hg, hb = 0.96, 0.76, 0.18
            self.healthArc:SetPulse(false)
        else
            self.healthArc:SetPulse(false)
        end
        self.healthArc:SetColor(hr, hg, hb)
        self.healthArc:SetValue(hp)
        if JimJimHUDDB and JimJimHUDDB.showResourceText ~= false then
            self.healthArc.valueText:SetText(string.format("%d%%", math.floor(hp * 100 + 0.5)))
        end
    end

    -- Power (secret-value safe via native masked StatusBar passthrough!)
    if not self:SyncPowerArcVisibility() then return end
    local pType = UnitPowerType and UnitPowerType("player") or 0
    if C.IsSecret(pType) then pType = 0 end
    local pc = POWER_COLORS[pType] or POWER_COLORS[0]

    local curP = UnitPower and UnitPower("player", pType) or 0
    local maxP = UnitPowerMax and UnitPowerMax("player", pType) or 1
    if C.IsSecret(curP) or C.IsSecret(maxP) then
        self.secretPower = true
        self.powerArc:SetNativeSecretValue(curP, maxP, pc[1], pc[2], pc[3])
        if JimJimHUDDB and JimJimHUDDB.showResourceText ~= false then
            local ok = pcall(self.powerArc.valueText.SetFormattedText, self.powerArc.valueText, "%d", curP)
            if not ok then pcall(self.powerArc.valueText.SetText, self.powerArc.valueText, curP) end
        end
    else
        self.secretPower = false
        self.powerArc:SetNativeMode(false)
        self.powerArc:SetColor(pc[1], pc[2], pc[3])
        curP = C.SafeNumber(curP) or 0
        maxP = C.SafeNumber(maxP) or 1
        local pct = (maxP > 0) and (curP / maxP) or 0
        self.lastPowerPct = pct
        self.powerArc:SetValue(pct)
        if JimJimHUDDB and JimJimHUDDB.showResourceText ~= false then
            self.powerArc.valueText:SetText(string.format("%d%%", math.floor(pct * 100 + 0.5)))
        end
    end
end

function RA:UpdateAnimation(elapsed)
    if not self.container or not self.container:IsShown() then return end
    self.healthArc:UpdateAnimation(elapsed)
    if self:SyncPowerArcVisibility() then
        self.powerArc:UpdateAnimation(elapsed)
    end
end
