-- JimJimHUD: Core Lifecycle, Zero-Idle CPU Loop, SavedVariables, Registry, Anchor, Minimap & Slash Commands
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector

HUD.version = "2.9.1"
HUD.classModules = {}
HUD.activeModule = nil
HUD.testMode = false
HUD.testTime = 0
HUD.inCombat = false
HUD.isCasting = false
HUD.updateActive = false

local DEFAULT_DB = {
    enabled = true,
    locked = true,
    scale = 1.0,
    arcRadius = 155,
    arcStyle = "thin", -- "thin" (Sleek Thin, default) | "thick" (Classic Thick)
    style = "sleek_arcs",
    showClassDesign = true,
    designAlpha = 0.90,
    alphaCombat = 1.0,
    alphaOOC = 0.25,
    hideOOC = false,
    oocShowOnTarget = true,
    showIconTooltips = true,
    migratedV290 = false,
    showResourceArcs = false, -- Disabled by default per user choice
    showResourceText = true,
    showMinimap = true,
    minimapAngle = 215,
    soundEnabled = true,
    optTheme = "default",
    optSize = { 680, 520 },
    editModeSnap = true,
    editModeGroup = true,
    suppressErrorSpam = true,
    profiles = {},
    tankTools = {},
    runReport = {},
    readyCheck = {},
    positions = {},
    swingTimer = {
        enabled = true,
        style = "holy",
        direction = "HORIZONTAL",
        showTime = true,
        onlyInCombat = false,
        lengthPct = 100,
        thicknessPct = 100,
    },
    anchorPoint = { "CENTER", "UIParent", "CENTER", 0, -10 },
    classes = {},
}

local DEFAULT_CHAR_DB = {
    specOverride = "AUTO",
    setupDismissed = false,
    paladin = {},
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
    mage = {
        armorChoice = "AUTO",
    },
    warlock = {
        assignCurse = "NONE",
        assignCC = "NONE",
        assignSS = "",
    },
    priest = {
        extraSpells = {},
    },
    hunter = {},
    rogue = {
        scheme = "nightman",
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

-- Shared hover tooltip helper for all class HUD icons (respects showIconTooltips & Edit Mode)
function HUD:AttachIconTooltip(frame, infoFn)
    if not frame or frame._jjhTipAttached then return end
    frame._jjhTipAttached = true
    frame:EnableMouse(true)
    frame:HookScript("OnEnter", function(self)
        if JimJimHUDDB and JimJimHUDDB.showIconTooltips == false then return end
        if HUD.EditMode and HUD.EditMode:IsActive() then return end
        local info = infoFn and infoFn(self)
        if not info then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local shown = false
        local sid = info.spellID
        if not sid and info.spellName and C and C.ResolveSpellID then
            sid = C.ResolveSpellID(info.spellName)
        end
        if sid and GameTooltip.SetSpellByID then
            local ok = pcall(GameTooltip.SetSpellByID, GameTooltip, sid)
            if ok and GameTooltip:NumLines() > 0 then shown = true end
        end
        if not shown and info.itemID and GameTooltip.SetItemByID then
            local ok = pcall(GameTooltip.SetItemByID, GameTooltip, info.itemID)
            if ok and GameTooltip:NumLines() > 0 then shown = true end
        end
        if not shown then
            GameTooltip:SetText(info.title or info.spellName or "HUD Icon", 1, 0.86, 0.38)
        end
        if info.desc and info.desc ~= "" then
            GameTooltip:AddLine(info.desc, 0.72, 0.84, 0.96, true)
        end
        GameTooltip:Show()
    end)
    frame:HookScript("OnLeave", function()
        GameTooltip:Hide()
    end)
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

-- Main anchor frame (holds active class HUD + optional resource arcs)
local function CreateAnchor()
    local anchor = CreateFrame("Frame", "JimJimHUDAnchor", UIParent)
    anchor:SetSize(520, 380)
    anchor:SetFrameStrata("LOW")
    anchor:SetClampedToScreen(true)
    anchor:SetMovable(true)
    anchor:EnableMouse(false)
    anchor:RegisterForDrag("LeftButton")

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
    vLine:SetSize(1, 360); vLine:SetPoint("CENTER"); vLine:SetColorTexture(1.0, 0.84, 0.35, 0.35)
    local hLine = guide:CreateTexture(nil, "ARTWORK")
    hLine:SetSize(480, 1); hLine:SetPoint("CENTER"); hLine:SetColorTexture(1.0, 0.84, 0.35, 0.35)

    local handle = CreateFrame("Frame", nil, guide, C.BACKDROP_TEMPLATE)
    handle:SetSize(230, 26); handle:SetPoint("TOP", guide, "TOP", 0, 14)
    C.ApplyBlizzardBackdrop(handle, 0.94, { 1.0, 0.82, 0.30, 1.0 }, false)
    local hText = handle:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hText:SetPoint("CENTER"); hText:SetText("JimJimHUD — Drag to Move  (/jjh lock)")
    hText:SetTextColor(1.0, 0.88, 0.45)

    anchor.guide = guide
    anchor:SetScript("OnDragStart", function(self)
        if not JimJimHUDDB.locked and not InCombatLockdown() then self:StartMoving() end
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
    if HUD.EditMode then
        HUD.EditMode:ResetAllPositions()
    end
    self:Print("Position reset to screen center.")
end

function HUD:SetLocked(locked)
    JimJimHUDDB.locked = locked and true or false
    if not self.anchor then return end
    if self.activeModule and self.activeModule.isV2 then
        -- v2.0 classes use per-element Edit Mode!
        self.anchor:EnableMouse(false)
        self.anchor.guide:Hide()
        return
    end
    if JimJimHUDDB.locked then
        self.anchor:EnableMouse(false)
        self.anchor.guide:Hide()
    else
        self.anchor:EnableMouse(true)
        self.anchor.guide:Show()
    end
    if HUD.Options and HUD.Options.Refresh then HUD.Options:Refresh() end
end

function HUD:SetTestMode(enabled)
    self.testMode = enabled and true or false
    self.testTime = 0
    if self.testMode then self:WakeUpdate() end
    self:UpdateVisibilityAndAlpha()
    if self.activeModule and self.activeModule.OnTestModeChanged then
        self.activeModule:OnTestModeChanged(self.testMode)
    end
    if self.ResourceArcs then self.ResourceArcs:Refresh() end
    if HUD.Options and HUD.Options.Refresh then HUD.Options:Refresh() end
    self:CheckIdleState()
    self:Print("Test/Preview mode " .. (self.testMode and "|cff4ade80ON|r" or "|cffff7b7bOFF|r") .. ".")
end

function HUD:ApplyLayout()
    if not self.anchor then return end
    self.anchor:SetScale(JimJimHUDDB.scale or 1.0)
    self:RestoreAnchorPosition()
    if self.ResourceArcs then self.ResourceArcs:ApplyLayout() end
    if self.SwingTimer then self.SwingTimer:ApplyStyle() end
    if self.activeModule and self.activeModule.ApplyLayout then
        self.activeModule:ApplyLayout()
    end
    self:UpdateVisibilityAndAlpha()
    self:WakeUpdate()
end

function HUD:SetCasting(active)
    active = active and true or false
    if self.isCasting == active then return end
    self.isCasting = active
    if active then self:WakeUpdate() end
    self:UpdateVisibilityAndAlpha()
end

function HUD:UpdateVisibilityAndAlpha()
    if not self.anchor then return end
    if not JimJimHUDDB.enabled or not self.activeModule then
        self.anchor:Hide()
        if HUD.EditMode then HUD.EditMode:ApplyGlobalAlpha(0, true) end
        return
    end
    local hasEnemyTarget = (JimJimHUDDB.oocShowOnTarget ~= false)
        and UnitExists and UnitExists("target")
        and UnitCanAttack and C.SafeBool(UnitCanAttack("player", "target")) == true
    local inActive = self.inCombat or self.isCasting or self.testMode or hasEnemyTarget
        or (HUD.EditMode and HUD.EditMode:IsActive()) or (not JimJimHUDDB.locked)
    if JimJimHUDDB.hideOOC and (not inActive) then
        self.anchor:Hide()
        if HUD.EditMode then HUD.EditMode:ApplyGlobalAlpha(0, true) end
        return
    end
    self.anchor:Show()
    local targetAlpha = inActive and (JimJimHUDDB.alphaCombat or 1.0) or (JimJimHUDDB.alphaOOC or 0.25)
    self.anchor:SetAlpha(targetAlpha)
    if HUD.EditMode then HUD.EditMode:ApplyGlobalAlpha(targetAlpha, false) end
end

function HUD:NotifySpecChanged()
    if self.activeModule and self.activeModule.OnSpecChanged then
        self.activeModule:OnSpecChanged()
    end
    if HUD.Options and HUD.Options.Refresh then
        HUD.Options:Refresh()
    end
    self:WakeUpdate()
end

-- =========================================================================
-- Zero-Idle CPU OnUpdate Loop
-- =========================================================================
local animAccum = 0
local function MasterOnUpdate(_, elapsed)
    if not JimJimHUDDB or not JimJimHUDDB.enabled then
        HUD:CheckIdleState()
        return
    end
    local now = GetTime()
    if HUD.SwingTimer then
        HUD.SwingTimer:Update(now)
    end
    if HUD.TankTools then
        HUD.TankTools:ScanAggro(elapsed)
    end
    if HUD.RunReport then
        HUD.RunReport:Tick(elapsed)
    end
    if HUD.testMode then
        HUD.testTime = HUD.testTime + elapsed
        if HUD.ResourceArcs then HUD.ResourceArcs:UpdateTestMode(HUD.testTime) end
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
            if HUD.ResourceArcs then HUD.ResourceArcs:UpdateAnimation(0.03) end
        end
    end
    -- Periodically check if everything is idle so CPU drops to 0.00%!
    if animAccum == 0 then
        HUD:CheckIdleState()
    end
end

function HUD:WakeUpdate()
    if not self.anchor then return end
    if not self.updateActive then
        self.updateActive = true
        self.anchor:SetScript("OnUpdate", MasterOnUpdate)
    end
end

function HUD:CheckIdleState()
    if not self.anchor or not self.updateActive then return end
    if self.testMode or self.inCombat or self.isCasting then return end
    if self.EditMode and self.EditMode:IsActive() then return end
    if self.SwingTimer and self.SwingTimer:IsActive() then return end
    if self.TankTools and self.TankTools.preview then return end
    if self.ResourceArcs and self.ResourceArcs.container and self.ResourceArcs.container:IsShown() then return end
    if self.activeModule and self.activeModule.IsIdle then
        if self.activeModule:IsIdle() then
            self.updateActive = false
            self.anchor:SetScript("OnUpdate", nil)
        end
    end
end

-- =========================================================================
-- Profiles & Share Codes (compact printable JJH1: serialization!)
-- =========================================================================
local function DeepCopy(orig)
    if type(orig) ~= "table" then return orig end
    local copy = {}
    for k, v in pairs(orig) do
        copy[DeepCopy(k)] = DeepCopy(v)
    end
    return copy
end

local function SerializeLua(val)
    local t = type(val)
    if t == "number" or t == "boolean" then return tostring(val)
    elseif t == "string" then return string.format("%q", val)
    elseif t == "table" then
        local out = { "{" }
        for k, v in pairs(val) do
            local ks = (type(k) == "string") and ("[" .. string.format("%q", k) .. "]") or ("[" .. tostring(k) .. "]")
            table.insert(out, ks .. "=" .. SerializeLua(v) .. ",")
        end
        table.insert(out, "}")
        return table.concat(out)
    end
    return "nil"
end

function HUD:SaveProfile(name)
    name = (name or ""):match("^%s*(.-)%s*$")
    if name == "" then HUD:Print("Provide a profile name."); return end
    if not JimJimHUDDB.profiles then JimJimHUDDB.profiles = {} end
    JimJimHUDDB.profiles[name] = {
        scale = JimJimHUDDB.scale,
        optTheme = JimJimHUDDB.optTheme,
        showClassDesign = JimJimHUDDB.showClassDesign,
        designAlpha = JimJimHUDDB.designAlpha,
        positions = DeepCopy(JimJimHUDDB.positions),
        swingTimer = DeepCopy(JimJimHUDDB.swingTimer),
        tankTools = DeepCopy(JimJimHUDDB.tankTools),
        runReport = DeepCopy(JimJimHUDDB.runReport),
        classes = DeepCopy(JimJimHUDDB.classes),
    }
    HUD:Print("Saved profile '" .. name .. "'.")
end

function HUD:LoadProfile(name)
    name = (name or ""):match("^%s*(.-)%s*$")
    local p = JimJimHUDDB.profiles and JimJimHUDDB.profiles[name]
    if not p then HUD:Print("Profile '" .. name .. "' not found."); return end
    for k, v in pairs(p) do
        JimJimHUDDB[k] = DeepCopy(v)
    end
    HUD:ApplyLayout()
    if HUD.Options and HUD.Options.ApplyTheme then HUD.Options:ApplyTheme() end
    HUD:Print("Loaded profile '" .. name .. "'.")
end

local shareDialog
function HUD:OpenShareDialog(mode)
    if not shareDialog then
        local f = CreateFrame("Frame", "JimJimHUDShareDialog", UIParent, C.BACKDROP_TEMPLATE)
        f:SetSize(440, 220); f:SetPoint("CENTER"); f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
        table.insert(UISpecialFrames, "JimJimHUDShareDialog")
        C.ApplyBlizzardBackdrop(f, 0.96, { 0.88, 0.72, 0.34, 1.0 }, false)
        local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormal"); t:SetPoint("TOPLEFT", 14, -12); f.title = t
        local sf = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 14, -36); sf:SetPoint("BOTTOMRIGHT", -32, 46)
        local eb = CreateFrame("EditBox", nil, sf); eb:SetMultiLine(true); eb:SetWidth(380); eb:SetFontObject("GameFontHighlightSmall")
        eb:SetAutoFocus(false); sf:SetScrollChild(eb); f.eb = eb
        local act = CreateFrame("Button", nil, f, "UIPanelButtonTemplate"); act:SetSize(110, 24); act:SetPoint("BOTTOMLEFT", 14, 12); f.actBtn = act
        local cl = CreateFrame("Button", nil, f, "UIPanelButtonTemplate"); cl:SetSize(80, 24); cl:SetPoint("BOTTOMRIGHT", -14, 12); cl:SetText("Close"); cl:SetScript("OnClick", function() f:Hide() end)
        shareDialog = f
    end
    if mode == "EXPORT" then
        local payload = {
            scale = JimJimHUDDB.scale,
            optTheme = JimJimHUDDB.optTheme,
            positions = JimJimHUDDB.positions,
            swingTimer = JimJimHUDDB.swingTimer,
            classes = JimJimHUDDB.classes,
        }
        shareDialog.title:SetText("Export Share Code (Ctrl+C to copy)")
        shareDialog.eb:SetText("JJH1:" .. SerializeLua(payload))
        shareDialog.eb:HighlightText()
        shareDialog.actBtn:SetText("Select All")
        shareDialog.actBtn:SetScript("OnClick", function() shareDialog.eb:SetFocus(); shareDialog.eb:HighlightText() end)
    else
        shareDialog.title:SetText("Import Share Code (paste JJH1:...)")
        shareDialog.eb:SetText("")
        shareDialog.actBtn:SetText("Apply Import")
        shareDialog.actBtn:SetScript("OnClick", function()
            local raw = shareDialog.eb:GetText() or ""
            if not raw:find("^JJH1:{") then HUD:Print("Invalid share code."); return end
            local fn = loadstring and loadstring("return " .. raw:sub(6))
            if not fn then HUD:Print("Could not parse share code."); return end
            if setfenv then setfenv(fn, {}) end
            local ok, tbl = pcall(fn)
            if ok and type(tbl) == "table" then
                for k, v in pairs(tbl) do JimJimHUDDB[k] = DeepCopy(v) end
                HUD:ApplyLayout()
                if HUD.Options then HUD.Options:ApplyTheme(); HUD.Options:Refresh() end
                HUD:Print("Imported HUD share code!")
                shareDialog:Hide()
            else
                HUD:Print("Import failed.")
            end
        end)
    end
    shareDialog:Show()
end

-- Built-in CPU Profiler (/jjh cpu [secs])
function HUD:MeasureCPU(secs)
    secs = math.max(3, math.min(60, tonumber(secs) or 10))
    if not GetAddOnCPUUsage or not UpdateAddOnCPUUsage then
        self:Print("CPU profiling API unavailable on this client.")
        return
    end
    UpdateAddOnCPUUsage()
    local startCPU = GetAddOnCPUUsage(ADDON_NAME) or 0
    local startTime = GetTime()
    self:Print(string.format("Measuring CPU for %ds...", secs))
    C_Timer.After(secs, function()
        UpdateAddOnCPUUsage()
        local dt = math.max(0.1, GetTime() - startTime)
        local usedMS = (GetAddOnCPUUsage(ADDON_NAME) or 0) - startCPU
        local msPerSec = usedMS / dt
        local pct60 = (msPerSec / 1000) * 100
        HUD:Print(string.format("CPU over %.1fs: %.2f ms/s  (%.3f%% of a core)", dt, msPerSec, pct60))
    end)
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
    icon:SetSize(20, 20); icon:SetPoint("CENTER", 0, 1)
    icon:SetTexture((HUD.activeModule and HUD.activeModule.icon) or "Interface\\Icons\\Spell_Holy_AuraOfLight")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    btn.icon = icon

    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53); border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetSize(24, 24); hl:SetPoint("CENTER", 0, 1)
    hl:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    hl:SetBlendMode("ADD")

    btn:SetScript("OnDragStart", function(self)
        self.dragging = true
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local sc = UIParent:GetEffectiveScale()
            JimJimHUDDB.minimapAngle = math.deg(math.atan2((cy / sc) - my, (cx / sc) - mx))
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
            JimJimHUDDB.enabled = not JimJimHUDDB.enabled
            HUD:ApplyLayout()
            HUD:Print("HUD " .. (JimJimHUDDB.enabled and "|cff4ade80ENABLED|r" or "|cffff7b7bDISABLED|r") .. ".")
        else
            if HUD.Options then HUD.Options:Toggle() end
        end
    end)
    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("|cfff48cbaJimJim|r|cffffd24cHUD|r v" .. HUD.version)
        local spec, isOvr = SD.GetEffectiveSpec()
        local _, locClass = SD.GetPlayerClass()
        GameTooltip:AddLine(string.format("%s — %s%s", locClass, spec, isOvr and " (Override)" or ""), 1, 0.88, 0.48)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Left-Click: Open Settings", 0.85, 0.85, 0.85)
        GameTooltip:AddLine("Right-Click: Show / Hide HUD", 0.85, 0.85, 0.85)
        GameTooltip:AddLine("Shift-Click: Toggle Test Mode", 0.85, 0.85, 0.85)
        GameTooltip:AddLine("Drag: Move Button", 0.65, 0.65, 0.65)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    UpdateMinimapButtonPosition(btn)
    HUD.minimapBtn = btn
    HUD:UpdateMinimapVisibility()
end

function HUD:UpdateMinimapVisibility()
    if not self.minimapBtn then return end
    self.minimapBtn:SetShown(JimJimHUDDB.showMinimap ~= false)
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
        elseif cmd == "on" then
            JimJimHUDDB.enabled = true; HUD:ApplyLayout(); HUD:Print("HUD enabled.")
        elseif cmd == "off" then
            JimJimHUDDB.enabled = false; HUD:ApplyLayout(); HUD:Print("HUD disabled.")
        elseif cmd == "setup" then
            if HUD.SetupGuide then HUD.SetupGuide:Toggle() end
        elseif cmd == "edit" or cmd == "unlock" then
            if HUD.EditMode then HUD.EditMode:Toggle() end
        elseif cmd == "lock" then
            if HUD.EditMode and HUD.EditMode:IsActive() then HUD.EditMode:SetActive(false) end
            HUD:SetLocked(true)
            HUD:Print("HUD locked.")
        elseif cmd == "scale" then
            local n = tonumber(arg)
            if n and n >= 0.5 and n <= 2.5 then
                JimJimHUDDB.scale = n
                HUD:ApplyLayout()
                HUD:Print(string.format("HUD scale set to %.2f", n))
            else
                HUD:Print("Usage: /jjh scale <0.5 - 2.5>")
            end
        elseif cmd == "test" or cmd == "preview" then
            HUD:SetTestMode(not HUD.testMode)
        elseif cmd == "sw" or cmd == "swing" then
            if arg:lower() == "test" then
                HUD.SwingTimer:SetPreview(not HUD.SwingTimer.preview)
            else
                HUD.SwingTimer:PrintStatus()
            end
        elseif cmd == "cpu" then
            HUD:MeasureCPU(arg)
        elseif cmd == "run" then
            local sub = arg:lower()
            if sub == "demo" then HUD.RunReport:ShowDemoReport()
            elseif sub == "reset" then HUD.RunReport:StartRun("Manual"); HUD:Print("Run report reset.")
            else HUD.RunReport:ShowReport() end
        elseif cmd == "rc" or cmd == "readycheck" then
            local sub = (arg or ""):lower()
            if sub == "preview" or sub == "test" then
                if HUD.ReadyCheck then HUD.ReadyCheck:Show(true) end
            elseif HUD.ReadyCheck then
                HUD.ReadyCheck:Toggle()
            end
        elseif cmd == "tank" then
            if arg:lower() == "test" then
                HUD.TankTools:SetPreview(not HUD.TankTools.preview)
            else
                HUD:Print("Tank tools active: " .. tostring(HUD.TankTools:IsTankSpecActive()))
            end
        elseif cmd == "profile" then
            local sub, pName = arg:match("^(%S+)%s*(.*)$")
            sub = (sub or ""):lower()
            if sub == "save" then HUD:SaveProfile(pName)
            elseif sub == "load" then HUD:LoadProfile(pName)
            elseif sub == "list" then
                local names = {}
                for k in pairs(JimJimHUDDB.profiles or {}) do table.insert(names, k) end
                HUD:Print("Profiles: " .. (#names > 0 and table.concat(names, ", ") or "none"))
            else
                HUD:Print("Usage: /jjh profile <save|load|list> [name]")
            end
        elseif cmd == "new" then
            HUD:Print("v2.7.0: Rogue v2.0 (Nightman's Rogue UI parity: secret-safe 5-segment Combo Points, Energy arc, MH/OH swing timer w/ 40% parry haste, Ghostly Strike 7s window lighting Garrote & Ambush, Riposte mirrored alerts, SnD/Envenom/Rupture/Expose/Death Mark/Mutilate, Trinkets/Racials, Poisons, Shadowsteel Daggers living art, Ready Check & Run Report)!")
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
        elseif cmd == "debug" or cmd == "status" then
            local classToken = SD.GetPlayerClass()
            local eff, isOvr, det, isFB, pts, specs = SD.GetEffectiveSpec()
            local knownCount, talCount = 0, 0
            for _ in pairs(C.knownByName) do knownCount = knownCount + 1 end
            for _ in pairs(C.talentsByName) do talCount = talCount + 1 end
            HUD:Print(string.format("v%s Class=%s Spec=%s (ovr=%s, det=%s, fb=%s) Spells=%d Talents=%d Combat=%s Idle=%s",
                HUD.version, tostring(classToken), tostring(eff), tostring(isOvr), tostring(det), tostring(isFB),
                knownCount, talCount, tostring(HUD.inCombat), tostring(not HUD.updateActive)))
            if pts and specs and #specs >= 3 then
                HUD:Print(string.format("Trees: %s=%d  %s=%d  %s=%d", specs[1], pts[1] or 0, specs[2], pts[2] or 0, specs[3], pts[3] or 0))
            end
            if HUD.activeModule and HUD.activeModule.PrintDebug then HUD.activeModule:PrintDebug() end
        elseif HUD.activeModule and HUD.activeModule.HandleSlashCommand and HUD.activeModule:HandleSlashCommand(cmd, arg) then
            -- Handled by active class module
        else
            HUD:Print("Commands: /jjh [setup | edit | test | sw test | bars | scale <n> | spec <name|auto> | cpu [s] | reset | status]")
        end
    end
end

-- Master event & login bootstrap
local bootFrame = CreateFrame("Frame")
bootFrame:RegisterEvent("PLAYER_LOGIN")
bootFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
bootFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
bootFrame:RegisterEvent("SPELLS_CHANGED")
bootFrame:RegisterEvent("TRAIT_CONFIG_UPDATED")
bootFrame:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
bootFrame:RegisterEvent("PLAYER_TALENT_UPDATE")
bootFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
bootFrame:RegisterEvent("PLAYER_TARGET_CHANGED")

local rescanPending = false
local function ScheduleRescan()
    if rescanPending then return end
    rescanPending = true
    C_Timer.After(0.25, function()
        rescanPending = false
        C.ScanPlayerSpellbook()
        C.ScanPlayerTalents()
        if HUD.CooldownManager then HUD.CooldownManager.cacheDirty = true end
        if HUD.activeModule and HUD.activeModule.OnSpellsOrTalentsChanged then
            HUD.activeModule:OnSpellsOrTalentsChanged()
        end
        if HUD.Options and HUD.Options.Refresh then HUD.Options:Refresh() end
        HUD:WakeUpdate()
    end)
end

bootFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        if type(JimJimHUDDB) ~= "table" then JimJimHUDDB = {} end
        if type(JimJimHUDCharDB) ~= "table" then JimJimHUDCharDB = {} end
        ApplyDefaults(JimJimHUDDB, DEFAULT_DB)
        ApplyDefaults(JimJimHUDCharDB, DEFAULT_CHAR_DB)

        if not JimJimHUDDB.migratedOOC25 then
            if JimJimHUDDB.alphaOOC == 0.72 then JimJimHUDDB.alphaOOC = 0.25 end
            JimJimHUDDB.migratedOOC25 = true
        end
        if not JimJimHUDDB.migratedV290 then
            JimJimHUDDB.arcStyle = "thin"
            JimJimHUDDB.showIconTooltips = true
            JimJimHUDDB.oocShowOnTarget = true
            if type(JimJimHUDDB.runReport) ~= "table" then JimJimHUDDB.runReport = {} end
            JimJimHUDDB.runReport.showPill = false
            JimJimHUDDB.migratedV290 = true
        end

        HUD.inCombat = InCombatLockdown() and true or false
        C.ScanPlayerSpellbook()
        C.ScanPlayerTalents()

        local anchor = CreateAnchor()
        HUD:RestoreAnchorPosition()
        HUD.ResourceArcs:Init(anchor)
        HUD.SwingTimer:Init()
        if HUD.TankTools then HUD.TankTools:Init() end
        if HUD.RunReport then HUD.RunReport:Init() end
        if HUD.ReadyCheck then HUD.ReadyCheck:Init() end

        -- Quiet repetitive UI combat error spam when enabled
        if UIErrorsFrame and UIErrorsFrame.AddMessage then
            local SPAM_MSGS = {
                ["There is nothing to attack."] = true,
                ["Not enough rage"] = true,
                ["Ability is not ready yet."] = true,
                ["Spell is not ready yet."] = true,
                ["Out of range."] = true,
                ["You are too far away!"] = true,
            }
            local origAdd = UIErrorsFrame.AddMessage
            UIErrorsFrame.AddMessage = function(self, msg, ...)
                if JimJimHUDDB and JimJimHUDDB.suppressErrorSpam and HUD.activeModule and HUD.activeModule.isV2 and type(msg) == "string" and SPAM_MSGS[msg] then
                    return
                end
                return origAdd(self, msg, ...)
            end
        end

        if HUD.CooldownManager then HUD.CooldownManager:InstallHooks() end

        local classToken, locClass = SD.GetPlayerClass()
        local mod = HUD.classModules[classToken]
        if mod then
            HUD.activeModule = mod
            -- Default standalone swing timer OFF for legacy v1.x modules (Warrior/Shaman have built-in swing arcs!)
            if not mod.isV2 and JimJimHUDDB.migratedSwingV2 == nil then
                JimJimHUDDB.swingTimer.enabled = false
                JimJimHUDDB.migratedSwingV2 = true
            end
            mod:Init(anchor)
            HUD:Print(string.format("%s module v%s loaded (%s). Type /jjh for settings.", locClass, HUD.version, SD.GetEffectiveSpec()))
            if HUD.CooldownManager and mod.isV2 then
                HUD.CooldownManager:SetHideDuplicates(true)
            end
            if HUD.SetupGuide then
                HUD.SetupGuide:MaybeAutoShowOnLogin()
            end
        else
            HUD:Print(string.format("No class module installed yet for %s. More classes coming soon!", locClass))
        end

        CreateMinimapButton()
        RegisterSlashCommands()
        HUD:SetLocked(JimJimHUDDB.locked)
        HUD:ApplyLayout()
    elseif event == "PLAYER_REGEN_DISABLED" then
        HUD.inCombat = true
        HUD:WakeUpdate()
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
        HUD:CheckIdleState()
    elseif event == "PLAYER_TARGET_CHANGED" then
        HUD:UpdateVisibilityAndAlpha()
    elseif event == "SPELLS_CHANGED" or event == "TRAIT_CONFIG_UPDATED" or event == "ACTIVE_TALENT_GROUP_CHANGED" or event == "PLAYER_TALENT_UPDATE" or event == "PLAYER_EQUIPMENT_CHANGED" then
        ScheduleRescan()
    end
end)
