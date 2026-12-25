-- JimJimHUD: Blizzard-Styled Tabbed Settings Panel
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector

HUD.Options = {}
local O = HUD.Options

local optFrame
local tabs = {}
local panels = {}
local activeTab = 1
local widgets = {}
local classPanelBuilt = false

-- Compact reusable UI builders
function O.CreateCheck(parent, label, x, y, getFn, setFn)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    cb:SetPoint("TOPLEFT", x, y)
    local fs = cb.Text or cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    if not cb.Text then
        fs:SetPoint("LEFT", cb, "RIGHT", 4, 0)
        cb.Text = fs
    end
    fs:SetFontObject("GameFontHighlightSmall")
    fs:SetText(label)
    cb:SetScript("OnClick", function(self)
        local val = self:GetChecked() and true or false
        setFn(val)
    end)
    cb.Refresh = function(self)
        self:SetChecked(getFn() and true or false)
    end
    return cb
end

function O.CreateSlider(parent, label, x, y, width, minVal, maxVal, step, fmt, getFn, setFn)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(width, 40)
    holder:SetPoint("TOPLEFT", x, y)

    local lbl = holder:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    lbl:SetPoint("TOPLEFT", 0, 0)
    lbl:SetText(label)

    local valFS = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    valFS:SetPoint("TOPRIGHT", 0, 0)

    local slider = CreateFrame("Slider", nil, holder, "OptionsSliderTemplate")
    slider:SetSize(width, 16)
    slider:SetPoint("TOPLEFT", 0, -16)
    slider:SetMinMaxValues(minVal, maxVal)
    slider:SetValueStep(step)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    if slider.Low then slider.Low:SetText("") end
    if slider.High then slider.High:SetText("") end
    if slider.Text then slider.Text:SetText("") end

    local updating = false
    slider:SetScript("OnValueChanged", function(_, v)
        if updating then return end
        local rounded = math.floor((v / step) + 0.5) * step
        valFS:SetText(string.format(fmt or "%.2f", rounded))
        setFn(rounded)
    end)

    holder.Refresh = function()
        updating = true
        local v = getFn() or minVal
        slider:SetValue(v)
        valFS:SetText(string.format(fmt or "%.2f", v))
        updating = false
    end
    return holder
end

function O.CreateActionButton(parent, label, x, y, width, height, onClick)
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(width, height or 24)
    btn:SetPoint("TOPLEFT", x, y)
    btn:SetText(label)
    btn:SetScript("OnClick", onClick)
    return btn
end

function O.CreateSectionHeader(parent, text, x, y, width)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetText(text)
    fs:SetTextColor(1.0, 0.84, 0.36)

    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetSize(width or 480, 1)
    line:SetPoint("TOPLEFT", x, y - 16)
    line:SetColorTexture(0.82, 0.68, 0.34, 0.42)
    return fs
end

local function SelectTab(idx)
    activeTab = idx
    for i, panel in ipairs(panels) do
        if i == idx then
            panel:Show()
        else
            panel:Hide()
        end
    end
    for i, tab in ipairs(tabs) do
        if i == idx then
            tab.bg:SetColorTexture(0.86, 0.68, 0.24, 0.32)
            tab.border:SetColorTexture(1.0, 0.84, 0.36, 0.95)
            tab.text:SetTextColor(1.0, 0.94, 0.72)
        else
            tab.bg:SetColorTexture(0.12, 0.12, 0.15, 0.65)
            tab.border:SetColorTexture(0.45, 0.40, 0.28, 0.55)
            tab.text:SetTextColor(0.76, 0.74, 0.68)
        end
    end
    if idx == 3 and not classPanelBuilt and HUD.activeModule and HUD.activeModule.BuildOptionsPanel then
        classPanelBuilt = true
        HUD.activeModule:BuildOptionsPanel(panels[3], O)
    end
    O:Refresh()
end

local function BuildOptionsFrame()
    if optFrame then return optFrame end

    optFrame = CreateFrame("Frame", "JimJimHUDOptionsFrame", UIParent, C.BACKDROP_TEMPLATE)
    optFrame:SetSize(548, 500)
    optFrame:SetPoint("CENTER")
    optFrame:SetFrameStrata("DIALOG")
    optFrame:SetMovable(true)
    optFrame:EnableMouse(true)
    optFrame:SetClampedToScreen(true)
    optFrame:RegisterForDrag("LeftButton")
    optFrame:SetScript("OnDragStart", optFrame.StartMoving)
    optFrame:SetScript("OnDragStop", optFrame.StopMovingOrSizing)
    optFrame:Hide()
    table.insert(UISpecialFrames, "JimJimHUDOptionsFrame")
    C.ApplyBlizzardBackdrop(optFrame, 0.96, { 0.88, 0.72, 0.34, 1.0 }, true)

    -- Header
    local title = optFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 18, -16)
    title:SetText("|cfff48cbaJimJim|r|cffffd24cHUD|r")

    local ver = optFrame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    ver:SetPoint("LEFT", title, "RIGHT", 8, -1)
    ver:SetText("v" .. HUD.version .. "  •  WoW Forever")

    local specBadge = optFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    specBadge:SetPoint("TOPRIGHT", -46, -20)
    optFrame.specBadge = specBadge

    local closeBtn = CreateFrame("Button", nil, optFrame, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", -6, -6)

    -- Tabs bar
    local _, locClass = SD.GetPlayerClass()
    local tabNames = { "General & Layout", "Spec & Bars", locClass or "Class" }
    for i, tName in ipairs(tabNames) do
        local tb = CreateFrame("Button", nil, optFrame)
        tb:SetSize(166, 26)
        tb:SetPoint("TOPLEFT", 18 + (i - 1) * 172, -46)

        local bg = tb:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        tb.bg = bg

        local bdr = tb:CreateTexture(nil, "BORDER")
        bdr:SetPoint("BOTTOMLEFT")
        bdr:SetPoint("BOTTOMRIGHT")
        bdr:SetHeight(2)
        tb.border = bdr

        local fs = tb:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        fs:SetPoint("CENTER")
        fs:SetText(tName)
        tb.text = fs

        tb:SetScript("OnClick", function() SelectTab(i) end)
        tabs[i] = tb

        local panel = CreateFrame("Frame", nil, optFrame)
        panel:SetPoint("TOPLEFT", 20, -82)
        panel:SetPoint("BOTTOMRIGHT", -20, 18)
        panel:Hide()
        panels[i] = panel
    end

    -- =========================================================
    -- TAB 1: General & Layout
    -- =========================================================
    local p1 = panels[1]
    O.CreateSectionHeader(p1, "Core Controls", 0, -4, 500)

    widgets.enable = O.CreateCheck(p1, "Enable JimJimHUD", 0, -28,
        function() return JimJimHUDDB.enabled end,
        function(v) JimJimHUDDB.enabled = v; HUD:ApplyLayout() end)

    widgets.hideOOC = O.CreateCheck(p1, "Hide Out of Combat", 220, -28,
        function() return JimJimHUDDB.hideOOC end,
        function(v) JimJimHUDDB.hideOOC = v; HUD:UpdateVisibilityAndAlpha() end)

    widgets.minimap = O.CreateCheck(p1, "Show Minimap Button", 0, -54,
        function() return JimJimHUDDB.showMinimap ~= false end,
        function(v) JimJimHUDDB.showMinimap = v; HUD:UpdateMinimapVisibility() end)

    widgets.sound = O.CreateCheck(p1, "Enable Alert Sounds", 220, -54,
        function() return JimJimHUDDB.soundEnabled ~= false end,
        function(v) JimJimHUDDB.soundEnabled = v end)

    widgets.lockBtn = O.CreateActionButton(p1, "Unlock Position", 0, -90, 152, 26, function()
        HUD:SetLocked(not JimJimHUDDB.locked)
    end)

    widgets.testBtn = O.CreateActionButton(p1, "Start Test Mode", 162, -90, 152, 26, function()
        HUD:SetTestMode(not HUD.testMode)
    end)

    O.CreateActionButton(p1, "Reset Position", 324, -90, 152, 26, function()
        HUD:ResetPosition()
    end)

    O.CreateSectionHeader(p1, "Visual Style & Class Design", 0, -124, 500)
    local styleBox = CreateFrame("Frame", nil, p1, C.BACKDROP_TEMPLATE)
    styleBox:SetSize(486, 36)
    styleBox:SetPoint("TOPLEFT", 0, -146)
    C.ApplyBlizzardBackdrop(styleBox, 0.65, { 0.72, 0.62, 0.36, 0.8 }, false)
    local styleLbl = styleBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    styleLbl:SetPoint("LEFT", 12, 0)
    styleLbl:SetText("Active Style:  |cffffd24cCurved Character Arcs|r   |cff9ca3af(toggle/tune class artwork below)|r")

    widgets.showClassDesign = O.CreateCheck(p1, "Show Class Artwork Design", 0, -192,
        function() return JimJimHUDDB.showClassDesign ~= false end,
        function(v) JimJimHUDDB.showClassDesign = v; HUD:ApplyLayout() end)

    widgets.designAlpha = O.CreateSlider(p1, "Class Design Opacity", 252, -188, 230, 0.10, 1.00, 0.05, "%.2f",
        function() return JimJimHUDDB.designAlpha or 0.90 end,
        function(v) JimJimHUDDB.designAlpha = v; HUD:ApplyLayout() end)

    O.CreateSectionHeader(p1, "Sizing, Spread & Opacity", 0, -238, 500)

    widgets.scale = O.CreateSlider(p1, "HUD Scale", 0, -264, 230, 0.60, 1.50, 0.05, "%.2fx",
        function() return JimJimHUDDB.scale or 1.0 end,
        function(v) JimJimHUDDB.scale = v; HUD:ApplyLayout() end)

    widgets.radius = O.CreateSlider(p1, "Arc Radius / Spread", 252, -264, 230, 125, 220, 2, "%d px",
        function() return JimJimHUDDB.arcRadius or 155 end,
        function(v) JimJimHUDDB.arcRadius = v; HUD:ApplyLayout() end)

    widgets.alphaCombat = O.CreateSlider(p1, "Combat Opacity", 0, -320, 230, 0.25, 1.0, 0.05, "%.2f",
        function() return JimJimHUDDB.alphaCombat or 1.0 end,
        function(v) JimJimHUDDB.alphaCombat = v; HUD:UpdateVisibilityAndAlpha() end)

    widgets.alphaOOC = O.CreateSlider(p1, "Out-of-Combat Opacity", 252, -320, 230, 0.00, 1.0, 0.05, "%.2f",
        function() return JimJimHUDDB.alphaOOC or 0.25 end,
        function(v) JimJimHUDDB.alphaOOC = v; HUD:UpdateVisibilityAndAlpha() end)

    -- =========================================================
    -- TAB 2: Spec & Bars
    -- =========================================================
    local p2 = panels[2]
    O.CreateSectionHeader(p2, "Automatic Specialization Detection", 0, -4, 500)

    local specBox = CreateFrame("Frame", nil, p2, C.BACKDROP_TEMPLATE)
    specBox:SetSize(486, 86)
    specBox:SetPoint("TOPLEFT", 0, -28)
    C.ApplyBlizzardBackdrop(specBox, 0.72, { 0.80, 0.68, 0.36, 0.9 }, false)

    local sbClass = specBox:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    sbClass:SetPoint("TOPLEFT", 14, -12)
    widgets.sbClass = sbClass

    local sbDetected = specBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sbDetected:SetPoint("TOPLEFT", 14, -34)
    widgets.sbDetected = sbDetected

    local sbPoints = specBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    sbPoints:SetPoint("TOPLEFT", 14, -56)
    sbPoints:SetTextColor(0.82, 0.88, 0.98)
    widgets.sbPoints = sbPoints

    local ovrLbl = p2:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    ovrLbl:SetPoint("TOPLEFT", 0, -128)
    ovrLbl:SetText("Specialization Override (use Auto, or force a spec if auto-detection guesses wrong):")

    widgets.specButtons = {}
    local choices = { { key = "AUTO", label = "Auto-Detect" } }
    for _, s in ipairs(SD.GetClassSpecs()) do
        table.insert(choices, { key = s, label = s })
    end
    for i, ch in ipairs(choices) do
        local b = O.CreateActionButton(p2, ch.label, (i - 1) * 120, -150, 114, 26, function()
            SD.SetSpecOverride(ch.key)
        end)
        b.specKey = ch.key
        table.insert(widgets.specButtons, b)
    end

    O.CreateSectionHeader(p2, "Optional Health & Mana Curved Bars", 0, -206, 500)

    local barNote = p2:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    barNote:SetPoint("TOPLEFT", 0, -230)
    barNote:SetWidth(486)
    barNote:SetJustifyH("LEFT")
    barNote:SetText("Adds sleek outer curved Health (left) and Mana/Power (right) arcs flanking your class HUD. Disabled by default so your existing unit frames stay clutter-free.")

    widgets.showResourceArcs = O.CreateCheck(p2, "Enable Outer Curved Health & Mana Arcs", 0, -268,
        function() return JimJimHUDDB.showResourceArcs == true end,
        function(v) JimJimHUDDB.showResourceArcs = v; HUD:ApplyLayout() end)

    widgets.showResourceText = O.CreateCheck(p2, "Show Percentage Readouts on Health & Mana Arcs", 0, -296,
        function() return JimJimHUDDB.showResourceText ~= false end,
        function(v) JimJimHUDDB.showResourceText = v; HUD:ApplyLayout() end)

    local testTip = p2:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    testTip:SetPoint("TOPLEFT", 0, -342)
    testTip:SetWidth(486)
    testTip:SetJustifyH("LEFT")
    testTip:SetText("Tip: Switch specs with the buttons above and enable Test Mode (/jjh test) to preview how every specialization layout looks in live combat.")

    SelectTab(1)
    return optFrame
end

function O:Refresh()
    if not optFrame then return end

    local eff, isOvr, det, isFB, pts, specs = SD.GetEffectiveSpec()
    local _, locClass = SD.GetPlayerClass()
    optFrame.specBadge:SetText(string.format("%s  •  |cffffd24c%s|r%s", locClass, eff, isOvr and " *" or ""))

    if widgets.enable then widgets.enable:Refresh() end
    if widgets.hideOOC then widgets.hideOOC:Refresh() end
    if widgets.minimap then widgets.minimap:Refresh() end
    if widgets.sound then widgets.sound:Refresh() end
    if widgets.showClassDesign then widgets.showClassDesign:Refresh() end
    if widgets.designAlpha then widgets.designAlpha:Refresh() end
    if widgets.scale then widgets.scale:Refresh() end
    if widgets.radius then widgets.radius:Refresh() end
    if widgets.alphaCombat then widgets.alphaCombat:Refresh() end
    if widgets.alphaOOC then widgets.alphaOOC:Refresh() end
    if widgets.showResourceArcs then widgets.showResourceArcs:Refresh() end
    if widgets.showResourceText then widgets.showResourceText:Refresh() end

    if widgets.lockBtn then
        widgets.lockBtn:SetText(JimJimHUDDB.locked and "Unlock Position" or "Lock Position")
    end
    if widgets.testBtn then
        widgets.testBtn:SetText(HUD.testMode and "Stop Test Mode" or "Start Test Mode")
    end

    if widgets.sbClass then
        widgets.sbClass:SetText(string.format("Active: |cffffd24c%s — %s|r%s", locClass, eff, isOvr and "  |cff60a5fa(Manual Override)|r" or "  |cff4ade80(Auto-Detected)|r"))
    end
    if widgets.sbDetected then
        widgets.sbDetected:SetText(string.format("Detected Talent Spec: %s%s", det, isFB and " (Leveling Fallback — no points spent yet)" or ""))
    end
    if widgets.sbPoints then
        if pts and specs and #specs >= 3 then
            widgets.sbPoints:SetText(string.format("Talent Points:   %s: %d    |    %s: %d    |    %s: %d",
                specs[1], pts[1] or 0, specs[2], pts[2] or 0, specs[3], pts[3] or 0))
        else
            widgets.sbPoints:SetText("Talent Points: Unavailable")
        end
    end

    if widgets.specButtons then
        local currentOvr = (JimJimHUDCharDB and JimJimHUDCharDB.specOverride) or "AUTO"
        for _, b in ipairs(widgets.specButtons) do
            if b.specKey == currentOvr then
                b:Disable()
            else
                b:Enable()
            end
        end
    end

    if classPanelBuilt and HUD.activeModule and HUD.activeModule.RefreshOptions then
        HUD.activeModule:RefreshOptions()
    end
end

function O:Open(tabIdx)
    BuildOptionsFrame()
    optFrame:Show()
    if tabIdx then
        SelectTab(tabIdx)
    else
        self:Refresh()
    end
end

function O:Toggle()
    BuildOptionsFrame()
    if optFrame:IsShown() then
        optFrame:Hide()
    else
        optFrame:Show()
        self:Refresh()
    end
end
