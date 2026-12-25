-- JimJimHUD: Core Lifecycle, SavedVariables, Class Module Registry, Anchor, Minimap & Slash Commands
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector

HUD.version = "1.3.0"
HUD.classModules = {}
HUD.activeModule = nil
HUD.testMode = false
HUD.testTime = 0
HUD.inCombat = false
HUD.isCasting = false

local DEFAULT_DB = {
    enabled = true,
    locked = true,
    scale = 1.0,
    arcRadius = 155,
    style = "curved_arcs",
    showClassDesign = true,
    designAlpha = 0.90,
    alphaCombat = 1.0,
    alphaOOC = 0.25,
    hideOOC = false,
    showResourceArcs = false, -- Disabled by default per user choice
    showResourceText = true,
    showMinimap = true,
    minimapAngle = 215,
    soundEnabled = true,
    anchorPoint = { "CENTER", "UIParent", "CENTER", 0, -10 },
    classes = {},
}

local DEFAULT_CHAR_DB = {
    specOverride = "AUTO",
    paladin = {
        preferredSeal = nil,
        twistSeal = nil,
        preferredAura = nil,
        preferredBlessing = nil,
    },
    warrior = {
        preferredDump = nil,
    },
    shaman = {
        preferredShield = nil,
        preferredImbue = nil,
        preferredUtility = nil,
        fireTotem = nil,
        earthTotem = nil,
        waterTotem = nil,
        airTotem = nil,
    },
}

local function ApplyDefaults(target, defaults)
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(target[k]) ~= "table" then
                target[k] = {}
            end
            ApplyDefaults(target[k], v)
        elseif target[k] == nil then
            target[k] = v
        end
    end
end

function HUD:Print(msg)
    print("|cfff48cbaJimJim|r|cffffd24cHUD|r: " .. tostring(msg))
end

function HUD:RegisterClassModule(classToken, mod)
    self.classModules[classToken] = mod
end

function HUD:GetClassDB(classToken, defaults)
    classToken = classToken or SD.GetPlayerClass()
    if not JimJimHUDDB.classes then JimJimHUDDB.classes = {} end
    if type(JimJimHUDDB.classes[classToken]) ~= "table" then
        JimJimHUDDB.classes[classToken] = {}
    end
    if defaults then
        ApplyDefaults(JimJimHUDDB.classes[classToken], defaults)
    end
    return JimJimHUDDB.classes[classToken]
end

-- Main draggable anchor frame (holds active class HUD + optional resource arcs)
local function CreateAnchor()
    local anchor = CreateFrame("Frame", "JimJimHUDAnchor", UIParent)
    anchor:SetSize(520, 380)
    anchor:SetFrameStrata("LOW")
    anchor:SetClampedToScreen(true)
    anchor:SetMovable(true)
    anchor:EnableMouse(false)
    anchor:RegisterForDrag("LeftButton")

    -- Unlocked guide overlay (subtle crosshair + gold drag handle pill)
    local guide = CreateFrame("Frame", nil, anchor, C.BACKDROP_TEMPLATE)
    guide:SetAllPoints(anchor)
    guide:Hide()
    if guide.SetBackdrop then
        guide:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        guide:SetBackdropColor(0.05, 0.05, 0.08, 0.25)
        guide:SetBackdropBorderColor(1.0, 0.82, 0.30, 0.75)
    end

    local vLine = guide:CreateTexture(nil, "ARTWORK")
    vLine:SetSize(1, 360)
    vLine:SetPoint("CENTER")
    vLine:SetColorTexture(1.0, 0.84, 0.35, 0.35)

    local hLine = guide:CreateTexture(nil, "ARTWORK")
    hLine:SetSize(480, 1)
    hLine:SetPoint("CENTER")
    hLine:SetColorTexture(1.0, 0.84, 0.35, 0.35)

    local handle = CreateFrame("Frame", nil, guide, C.BACKDROP_TEMPLATE)
    handle:SetSize(230, 26)
    handle:SetPoint("TOP", guide, "TOP", 0, 14)
    C.ApplyBlizzardBackdrop(handle, 0.94, { 1.0, 0.82, 0.30, 1.0 }, false)
    local hText = handle:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hText:SetPoint("CENTER")
    hText:SetText("JimJimHUD — Drag to Move  (/jjh lock)")
    hText:SetTextColor(1.0, 0.88, 0.45)

    anchor.guide = guide

    anchor:SetScript("OnDragStart", function(self)
        if not JimJimHUDDB.locked and not InCombatLockdown() then
            self:StartMoving()
        end
    end)

    anchor:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint(1)
        if point then
            JimJimHUDDB.anchorPoint = { point, "UIParent", relPoint or point, math.floor(x + 0.5), math.floor(y + 0.5) }
        end
    end)

    HUD.anchor = anchor
    return anchor
end

function HUD:RestoreAnchorPosition()
    if not self.anchor then return end
    local pt = (JimJimHUDDB and JimJimHUDDB.anchorPoint) or DEFAULT_DB.anchorPoint
    self.anchor:ClearAllPoints()
    self.anchor:SetPoint(pt[1] or "CENTER", UIParent, pt[3] or "CENTER", pt[4] or 0, pt[5] or -10)
end

function HUD:ResetPosition()
    JimJimHUDDB.anchorPoint = { "CENTER", "UIParent", "CENTER", 0, -10 }
    self:RestoreAnchorPosition()
    self:Print("Position reset to screen center.")
end

function HUD:SetLocked(locked)
    JimJimHUDDB.locked = locked and true or false
    if not self.anchor then return end
    if JimJimHUDDB.locked then
        self.anchor:EnableMouse(false)
        self.anchor.guide:Hide()
    else
        self.anchor:EnableMouse(true)
        self.anchor.guide:Show()
    end
    if HUD.Options and HUD.Options.Refresh then
        HUD.Options:Refresh()
    end
end

function HUD:SetTestMode(enabled)
    self.testMode = enabled and true or false
    self.testTime = 0
    self:UpdateVisibilityAndAlpha()
    if self.activeModule and self.activeModule.OnTestModeChanged then
        self.activeModule:OnTestModeChanged(self.testMode)
    end
    if self.ResourceArcs then
        self.ResourceArcs:Refresh()
    end
    if HUD.Options and HUD.Options.Refresh then
        HUD.Options:Refresh()
    end
    self:Print("Test/Preview mode " .. (self.testMode and "|cff4ade80ON|r" or "|cffff7b7bOFF|r") .. ".")
end

function HUD:ApplyLayout()
    if not self.anchor then return end
    self.anchor:SetScale(JimJimHUDDB.scale or 1.0)
    self:RestoreAnchorPosition()
    if self.ResourceArcs then
        self.ResourceArcs:ApplyLayout()
    end
    if self.activeModule and self.activeModule.ApplyLayout then
        self.activeModule:ApplyLayout()
    end
    self:UpdateVisibilityAndAlpha()
end

function HUD:SetCasting(active)
    active = active and true or false
    if self.isCasting == active then return end
    self.isCasting = active
    self:UpdateVisibilityAndAlpha()
end

function HUD:UpdateVisibilityAndAlpha()
    if not self.anchor then return end
    if not JimJimHUDDB.enabled then
        self.anchor:Hide()
        return
    end
    if not self.activeModule then
        self.anchor:Hide()
        return
    end
    if JimJimHUDDB.hideOOC and (not self.inCombat) and (not self.isCasting) and (not self.testMode) and JimJimHUDDB.locked then
        self.anchor:Hide()
        return
    end
    self.anchor:Show()
    local targetAlpha = (self.inCombat or self.isCasting or self.testMode or not JimJimHUDDB.locked)
        and (JimJimHUDDB.alphaCombat or 1.0)
        or (JimJimHUDDB.alphaOOC or 0.25)
    self.anchor:SetAlpha(targetAlpha)
end

function HUD:NotifySpecChanged()
    if self.activeModule and self.activeModule.OnSpecChanged then
        self.activeModule:OnSpecChanged()
    end
    if HUD.Options and HUD.Options.Refresh then
        HUD.Options:Refresh()
    end
end

-- Draggable minimap button
local function UpdateMinimapButtonPosition(btn)
    local angle = math.rad((JimJimHUDDB and JimJimHUDDB.minimapAngle) or 215)
    local r = (Minimap and Minimap:GetWidth() and (Minimap:GetWidth() * 0.5 + 8)) or 80
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", Minimap, "CENTER", r * math.cos(angle), r * math.sin(angle))
end

local function CreateMinimapButton()
    if not Minimap then return end
    local btn = CreateFrame("Button", "JimJimHUDMinimapButton", Minimap)
    btn:SetSize(31, 31)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:SetMovable(true)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")

    local icon = btn:CreateTexture(nil, "BACKGROUND")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", 0, 1)
    local modIcon = (HUD.activeModule and HUD.activeModule.icon) or "Interface\\Icons\\Spell_Holy_AuraOfLight"
    icon:SetTexture(modIcon)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    btn.icon = icon

    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetSize(24, 24)
    hl:SetPoint("CENTER", 0, 1)
    hl:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    hl:SetBlendMode("ADD")

    btn:SetScript("OnDragStart", function(self)
        self.dragging = true
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = UIParent:GetEffectiveScale()
            cx, cy = cx / scale, cy / scale
            local deg = math.deg(math.atan2(cy - my, cx - mx))
            JimJimHUDDB.minimapAngle = deg
            UpdateMinimapButtonPosition(self)
        end)
    end)

    btn:SetScript("OnDragStop", function(self)
        self.dragging = false
        self:SetScript("OnUpdate", nil)
    end)

    btn:SetScript("OnClick", function(_, button)
        if IsShiftKeyDown() then
            HUD:SetTestMode(not HUD.testMode)
        elseif button == "RightButton" then
            HUD:SetLocked(not JimJimHUDDB.locked)
            HUD:Print(JimJimHUDDB.locked and "HUD locked." or "HUD unlocked — drag to reposition.")
        else
            if HUD.Options then
                HUD.Options:Toggle()
            end
        end
    end)

    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("|cfff48cbaJimJim|r|cffffd24cHUD|r v" .. HUD.version)
        local spec, isOvr = SD.GetEffectiveSpec()
        local _, locClass = SD.GetPlayerClass()
        GameTooltip:AddLine(string.format("%s — %s%s", locClass, spec, isOvr and " (Override)" or ""), 1, 0.88, 0.48)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Left-Click: Open Options", 0.85, 0.85, 0.85)
        GameTooltip:AddLine("Right-Click: Lock / Unlock", 0.85, 0.85, 0.85)
        GameTooltip:AddLine("Shift-Click: Toggle Test Mode", 0.85, 0.85, 0.85)
        GameTooltip:AddLine("Drag: Move Button", 0.65, 0.65, 0.65)
        GameTooltip:Show()
    end)

    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    UpdateMinimapButtonPosition(btn)
    HUD.minimapBtn = btn
    HUD:UpdateMinimapVisibility()
end

function HUD:UpdateMinimapVisibility()
    if not self.minimapBtn then return end
    if JimJimHUDDB.showMinimap ~= false then
        self.minimapBtn:Show()
    else
        self.minimapBtn:Hide()
    end
end

-- Slash commands
local function RegisterSlashCommands()
    SLASH_JIMJIMHUD1 = "/jjh"
    SLASH_JIMJIMHUD2 = "/jimjimhud"
    SlashCmdList["JIMJIMHUD"] = function(msg)
        msg = (msg or ""):match("^%s*(.-)%s*$")
        local cmd, arg = msg:match("^(%S+)%s*(.*)$")
        cmd = (cmd or ""):lower()
        arg = (arg or ""):match("^%s*(.-)%s*$")

        if cmd == "" or cmd == "config" or cmd == "options" or cmd == "opt" then
            if HUD.Options then HUD.Options:Toggle() end
        elseif cmd == "lock" then
            HUD:SetLocked(true)
            HUD:Print("HUD locked.")
        elseif cmd == "unlock" then
            HUD:SetLocked(false)
            HUD:Print("HUD unlocked — drag the frame to reposition.")
        elseif cmd == "test" or cmd == "preview" then
            HUD:SetTestMode(not HUD.testMode)
        elseif cmd == "bars" or cmd == "hp" then
            JimJimHUDDB.showResourceArcs = not JimJimHUDDB.showResourceArcs
            HUD:ApplyLayout()
            HUD:Print("Health & Mana curved arcs " .. (JimJimHUDDB.showResourceArcs and "|cff4ade80ENABLED|r" or "|cffff7b7bDISABLED|r") .. ".")
        elseif cmd == "spec" then
            if arg == "" then
                local eff, isOvr, det, isFB, pts, specs = SD.GetEffectiveSpec()
                HUD:Print(string.format("Active Spec: %s%s (Detected: %s%s)", eff, isOvr and " [Manual]" or "", det, isFB and " [Fallback]" or ""))
                if pts and specs and #specs >= 3 then
                    HUD:Print(string.format("Talents: %s %d | %s %d | %s %d", specs[1], pts[1] or 0, specs[2], pts[2] or 0, specs[3], pts[3] or 0))
                end
            else
                if SD.SetSpecOverride(arg) then
                    local eff, isOvr = SD.GetEffectiveSpec()
                    HUD:Print("Spec set to " .. eff .. (isOvr and " (manual override)." or " (auto-detected)."))
                else
                    HUD:Print("Unknown spec '" .. arg .. "'. Use auto or one of: " .. table.concat(SD.GetClassSpecs(), ", "))
                end
            end
        elseif cmd == "reset" then
            HUD:ResetPosition()
        elseif cmd == "debug" then
            local classToken = SD.GetPlayerClass()
            local eff, isOvr, det, isFB, pts, specs = SD.GetEffectiveSpec()
            local knownCount = 0
            for _ in pairs(C.knownByName) do knownCount = knownCount + 1 end
            local talCount = 0
            for _ in pairs(C.talentsByName) do talCount = talCount + 1 end
            HUD:Print(string.format("Class=%s Spec=%s (override=%s, det=%s, fallback=%s) Spells=%d Talents=%d Combat=%s",
                tostring(classToken), tostring(eff), tostring(isOvr), tostring(det), tostring(isFB),
                knownCount, talCount, tostring(HUD.inCombat)))
            if pts and specs and #specs >= 3 then
                HUD:Print(string.format("Trees: %s=%d  %s=%d  %s=%d", specs[1], pts[1] or 0, specs[2], pts[2] or 0, specs[3], pts[3] or 0))
            end
            if HUD.activeModule and HUD.activeModule.PrintDebug then
                HUD.activeModule:PrintDebug()
            end
        else
            HUD:Print("Commands: /jjh [options | lock | unlock | test | bars | spec <name|auto> | reset | debug]")
        end
    end
end

-- Master event & update loop
local bootFrame = CreateFrame("Frame")
bootFrame:RegisterEvent("PLAYER_LOGIN")
bootFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
bootFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
bootFrame:RegisterEvent("SPELLS_CHANGED")
bootFrame:RegisterEvent("TRAIT_CONFIG_UPDATED")
bootFrame:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
bootFrame:RegisterEvent("PLAYER_TALENT_UPDATE")
bootFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")

local rescanPending = false
local function ScheduleRescan()
    if rescanPending then return end
    rescanPending = true
    C_Timer.After(0.25, function()
        rescanPending = false
        C.ScanPlayerSpellbook()
        C.ScanPlayerTalents()
        if HUD.activeModule and HUD.activeModule.OnSpellsOrTalentsChanged then
            HUD.activeModule:OnSpellsOrTalentsChanged()
        end
        if HUD.Options and HUD.Options.Refresh then
            HUD.Options:Refresh()
        end
    end)
end

bootFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        if type(JimJimHUDDB) ~= "table" then JimJimHUDDB = {} end
        if type(JimJimHUDCharDB) ~= "table" then JimJimHUDCharDB = {} end
        ApplyDefaults(JimJimHUDDB, DEFAULT_DB)
        ApplyDefaults(JimJimHUDCharDB, DEFAULT_CHAR_DB)

        -- One-time migration: lower legacy 0.72 default OOC opacity to 0.25
        if not JimJimHUDDB.migratedOOC25 then
            if JimJimHUDDB.alphaOOC == 0.72 then
                JimJimHUDDB.alphaOOC = 0.25
            end
            JimJimHUDDB.migratedOOC25 = true
        end

        HUD.inCombat = InCombatLockdown() and true or false
        C.ScanPlayerSpellbook()
        C.ScanPlayerTalents()

        local anchor = CreateAnchor()
        HUD:RestoreAnchorPosition()
        HUD.ResourceArcs:Init(anchor)

        local classToken, locClass = SD.GetPlayerClass()
        local mod = HUD.classModules[classToken]
        if mod then
            HUD.activeModule = mod
            mod:Init(anchor)
            HUD:Print(string.format("%s module loaded (%s). Type /jjh for options.", locClass, SD.GetEffectiveSpec()))
        else
            HUD:Print(string.format("No class module installed yet for %s. More classes coming soon!", locClass))
        end

        CreateMinimapButton()
        RegisterSlashCommands()
        HUD:SetLocked(JimJimHUDDB.locked)
        HUD:ApplyLayout()

        -- Smooth frame-rate update loop driving arcs, animations, swing timers & test mode
        local animAccum = 0
        anchor:SetScript("OnUpdate", function(_, elapsed)
            if not JimJimHUDDB or not JimJimHUDDB.enabled then return end
            if HUD.testMode then
                HUD.testTime = HUD.testTime + elapsed
                if HUD.ResourceArcs then
                    HUD.ResourceArcs:UpdateTestMode(HUD.testTime)
                end
                if HUD.activeModule and HUD.activeModule.UpdateTestMode then
                    HUD.activeModule:UpdateTestMode(HUD.testTime, elapsed)
                end
            else
                animAccum = animAccum + elapsed
                if HUD.activeModule and HUD.activeModule.OnUpdate then
                    HUD.activeModule:OnUpdate(elapsed)
                end
                if animAccum >= 0.03 then
                    animAccum = 0
                    if HUD.ResourceArcs then
                        HUD.ResourceArcs:UpdateAnimation(0.03)
                    end
                end
            end
        end)
    elseif event == "PLAYER_REGEN_DISABLED" then
        HUD.inCombat = true
        if HUD.activeModule and HUD.activeModule.OnCombatChanged then
            HUD.activeModule:OnCombatChanged(true)
        end
        HUD:UpdateVisibilityAndAlpha()
    elseif event == "PLAYER_REGEN_ENABLED" then
        HUD.inCombat = false
        if HUD.activeModule and HUD.activeModule.OnCombatChanged then
            HUD.activeModule:OnCombatChanged(false)
        end
        HUD:UpdateVisibilityAndAlpha()
    elseif event == "SPELLS_CHANGED" or event == "TRAIT_CONFIG_UPDATED" or event == "ACTIVE_TALENT_GROUP_CHANGED" or event == "PLAYER_TALENT_UPDATE" or event == "PLAYER_EQUIPMENT_CHANGED" then
        ScheduleRescan()
    end
end)
