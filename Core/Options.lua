-- JimJimHUD: Modern Resizable Sidebar Settings Panel (8 Themes + Live Search + Swatches)
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector
local AE = HUD.ArcEngine

HUD.Options = {}
local O = HUD.Options

-- 8 Appearance Themes for Settings Window & Setup Guide
O.THEMES = {
    { id = "default",    name = "Default",    bg = { 0.08, 0.08, 0.10, 0.96 }, sidebar = { 0.05, 0.05, 0.07, 0.98 }, cardBg = { 0.12, 0.12, 0.14, 0.92 }, border = { 0.78, 0.64, 0.30, 0.95 }, accent = { 1.00, 0.82, 0.30 }, titleColor = { 1.00, 0.86, 0.38 } },
    { id = "midnight",   name = "Midnight",   bg = { 0.05, 0.07, 0.13, 0.96 }, sidebar = { 0.03, 0.05, 0.09, 0.98 }, cardBg = { 0.09, 0.12, 0.20, 0.92 }, border = { 0.30, 0.50, 0.88, 0.95 }, accent = { 0.42, 0.68, 1.00 }, titleColor = { 0.66, 0.82, 1.00 } },
    { id = "crimson",    name = "Crimson",    bg = { 0.11, 0.05, 0.06, 0.96 }, sidebar = { 0.07, 0.03, 0.04, 0.98 }, cardBg = { 0.16, 0.08, 0.09, 0.92 }, border = { 0.86, 0.26, 0.24, 0.95 }, accent = { 1.00, 0.34, 0.28 }, titleColor = { 1.00, 0.56, 0.50 } },
    { id = "emerald",    name = "Emerald",    bg = { 0.05, 0.10, 0.08, 0.96 }, sidebar = { 0.03, 0.06, 0.05, 0.98 }, cardBg = { 0.08, 0.15, 0.12, 0.92 }, border = { 0.24, 0.78, 0.52, 0.95 }, accent = { 0.30, 0.90, 0.58 }, titleColor = { 0.56, 0.96, 0.74 } },
    { id = "arcane",     name = "Arcane",     bg = { 0.09, 0.06, 0.13, 0.96 }, sidebar = { 0.06, 0.04, 0.09, 0.98 }, cardBg = { 0.14, 0.10, 0.20, 0.92 }, border = { 0.68, 0.40, 0.94, 0.95 }, accent = { 0.80, 0.54, 1.00 }, titleColor = { 0.88, 0.70, 1.00 } },
    { id = "holy",       name = "Holy",       bg = { 0.11, 0.09, 0.05, 0.96 }, sidebar = { 0.08, 0.06, 0.03, 0.98 }, cardBg = { 0.16, 0.13, 0.07, 0.92 }, border = { 1.00, 0.84, 0.32, 0.95 }, accent = { 1.00, 0.88, 0.36 }, titleColor = { 1.00, 0.94, 0.62 } },
    { id = "pure_black", name = "Pure black", bg = { 0.02, 0.02, 0.02, 0.98 }, sidebar = { 0.01, 0.01, 0.01, 0.99 }, cardBg = { 0.06, 0.06, 0.07, 0.94 }, border = { 0.42, 0.42, 0.46, 0.90 }, accent = { 0.92, 0.92, 0.96 }, titleColor = { 0.96, 0.96, 0.98 } },
    { id = "frost",      name = "Frost",      bg = { 0.06, 0.09, 0.12, 0.96 }, sidebar = { 0.04, 0.06, 0.09, 0.98 }, cardBg = { 0.10, 0.14, 0.19, 0.92 }, border = { 0.38, 0.78, 0.96, 0.95 }, accent = { 0.52, 0.88, 1.00 }, titleColor = { 0.76, 0.95, 1.00 } },
}

function O.GetTheme(id)
    id = id or (JimJimHUDDB and JimJimHUDDB.optTheme) or "default"
    for _, th in ipairs(O.THEMES) do
        if th.id == id then return th end
    end
    return O.THEMES[1]
end

local optFrame
local tabList = {}     -- { id, title, icon, panel, scrollChild, btn }
local activeTabId = nil
local searchRegistry = {} -- { tabId, tabTitle, label }
local allRefreshers = {}
local searchResultsPanel
local searchRows = {}
local legacyWidgets = {}

local function AttachTooltip(widget, title, text)
    if not text or text == "" then return end
    widget:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title or "", 1, 0.88, 0.45)
        GameTooltip:AddLine(text, 0.86, 0.88, 0.92, true)
        GameTooltip:Show()
    end)
    widget:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

local function AddHelpIcon(parent, anchorWidget, title, tooltip)
    if not tooltip or tooltip == "" then return end
    local q = CreateFrame("Button", nil, parent)
    q:SetSize(14, 14)
    q:SetPoint("LEFT", anchorWidget, "RIGHT", 5, 0)
    local fs = q:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    fs:SetPoint("CENTER")
    fs:SetText("?")
    AttachTooltip(q, title, tooltip)
    return q
end

local function RegisterSearch(tabId, label)
    if label and label ~= "" then
        table.insert(searchRegistry, { tabId = tabId, label = label })
    end
end

-- =========================================================================
-- Modern Reusable Widget Builders (all register into live search & refresh)
-- =========================================================================
function O.CreateSectionHeader(parent, text, x, y, width)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetText(text:upper())
    local th = O.GetTheme()
    fs:SetTextColor(th.accent[1], th.accent[2], th.accent[3])

    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetSize(width or 452, 1)
    line:SetPoint("TOPLEFT", x, y - 14)
    line:SetColorTexture(th.border[1], th.border[2], th.border[3], 0.36)
    return fs
end

function O.CreateToggle(parent, label, tooltip, x, y, width, getFn, setFn)
    if type(width) == "function" then
        -- Shorthand without width arg
        setFn = getFn
        getFn = width
        width = 216
    end
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(width or 216, 24)
    holder:SetPoint("TOPLEFT", x, y)

    local lbl = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("LEFT", 0, 0)
    lbl:SetText(label)
    if tooltip then AddHelpIcon(holder, lbl, label, tooltip) end

    local sw = CreateFrame("Button", nil, holder)
    sw:SetSize(36, 16)
    sw:SetPoint("RIGHT", 0, 0)

    local bg = sw:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.22, 0.22, 0.26, 1)

    local bdr = sw:CreateTexture(nil, "BORDER")
    bdr:SetPoint("TOPLEFT", -1, 1)
    bdr:SetPoint("BOTTOMRIGHT", 1, -1)
    bdr:SetColorTexture(0.42, 0.40, 0.38, 0.9)

    local knob = sw:CreateTexture(nil, "ARTWORK")
    knob:SetSize(14, 12)
    knob:SetColorTexture(0.95, 0.95, 0.95, 1)

    local function UpdateVisual(val)
        local th = O.GetTheme()
        knob:ClearAllPoints()
        if val then
            bg:SetColorTexture(th.accent[1] * 0.85, th.accent[2] * 0.85, th.accent[3] * 0.85, 0.95)
            bdr:SetColorTexture(th.accent[1], th.accent[2], th.accent[3], 1)
            knob:SetPoint("RIGHT", sw, "RIGHT", -2, 0)
            knob:SetColorTexture(1, 1, 1, 1)
        else
            bg:SetColorTexture(0.16, 0.16, 0.19, 1)
            bdr:SetColorTexture(0.38, 0.38, 0.42, 0.85)
            knob:SetPoint("LEFT", sw, "LEFT", 2, 0)
            knob:SetColorTexture(0.68, 0.68, 0.72, 1)
        end
    end

    sw:SetScript("OnClick", function()
        local newVal = not (getFn() and true or false)
        setFn(newVal)
        UpdateVisual(newVal)
    end)
    if tooltip then AttachTooltip(sw, label, tooltip) end

    holder.Refresh = function() UpdateVisual(getFn() and true or false) end
    holder:Refresh()
    table.insert(allRefreshers, holder)
    if parent.tabId then RegisterSearch(parent.tabId, label) end
    return holder
end

function O.CreateDropdown(parent, label, tooltip, x, y, width, choices, getFn, setFn)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(width or 216, 24)
    holder:SetPoint("TOPLEFT", x, y)

    local lbl = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("LEFT", 0, 0)
    lbl:SetText(label)
    if tooltip then AddHelpIcon(holder, lbl, label, tooltip) end

    local ddBtn = CreateFrame("Button", nil, holder, C.BACKDROP_TEMPLATE)
    ddBtn:SetSize(112, 20)
    ddBtn:SetPoint("RIGHT", 0, 0)
    if ddBtn.SetBackdrop then
        ddBtn:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        ddBtn:SetBackdropColor(0.08, 0.08, 0.10, 0.96)
        ddBtn:SetBackdropBorderColor(0.55, 0.48, 0.34, 0.9)
    end

    local valText = ddBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    valText:SetPoint("LEFT", 7, 0)
    valText:SetPoint("RIGHT", -16, 0)
    valText:SetJustifyH("LEFT")

    local arrow = ddBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    arrow:SetPoint("RIGHT", -5, 0)
    arrow:SetText("v")

    local menu
    local function EnsureMenu()
        if menu then return menu end
        menu = CreateFrame("Frame", nil, UIParent, C.BACKDROP_TEMPLATE)
        menu:SetFrameStrata("FULLSCREEN_DIALOG")
        menu:SetClampedToScreen(true)
        menu:Hide()
        if menu.SetBackdrop then
            menu:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
            menu:SetBackdropColor(0.07, 0.07, 0.09, 0.98)
            menu:SetBackdropBorderColor(0.76, 0.64, 0.34, 0.95)
        end
        menu.rows = {}
        return menu
    end

    local function UpdateLabel()
        local cur = getFn()
        local disp = tostring(cur or "")
        for _, ch in ipairs(choices) do
            if ch.value == cur then disp = ch.label; break end
        end
        valText:SetText(disp)
    end

    ddBtn:SetScript("OnClick", function(self)
        local m = EnsureMenu()
        if m:IsShown() and m.owner == self then
            m:Hide()
            return
        end
        m.owner = self
        for _, r in ipairs(m.rows) do r:Hide() end
        local mw = math.max(126, self:GetWidth())
        local yOff = -4
        for idx, ch in ipairs(choices) do
            local r = m.rows[idx]
            if not r then
                r = CreateFrame("Button", nil, m)
                r.hl = r:CreateTexture(nil, "HIGHLIGHT")
                r.hl:SetAllPoints()
                r.hl:SetColorTexture(1, 0.85, 0.35, 0.16)
                r.txt = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                r.txt:SetPoint("LEFT", 8, 0)
                m.rows[idx] = r
            end
            r:SetSize(mw - 8, 20)
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 4, yOff)
            local disabled = ch.isEnabled and (not ch.isEnabled())
            r.txt:SetText(ch.label)
            if disabled then
                r.txt:SetTextColor(0.45, 0.45, 0.48)
                r:SetScript("OnClick", nil)
            else
                r.txt:SetTextColor(ch.value == getFn() and 1.0 or 0.88, ch.value == getFn() and 0.86 or 0.88, ch.value == getFn() and 0.36 or 0.90)
                r:SetScript("OnClick", function()
                    setFn(ch.value)
                    UpdateLabel()
                    m:Hide()
                end)
            end
            r:Show()
            yOff = yOff - 20
        end
        m:SetSize(mw, math.abs(yOff) + 4)
        m:ClearAllPoints()
        m:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -2)
        m:Show()
    end)

    holder.Refresh = UpdateLabel
    UpdateLabel()
    table.insert(allRefreshers, holder)
    if parent.tabId then RegisterSearch(parent.tabId, label) end
    return holder
end

function O.CreateStepper(parent, label, tooltip, x, y, width, minVal, maxVal, step, fmt, getFn, setFn)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(width or 216, 24)
    holder:SetPoint("TOPLEFT", x, y)

    local lbl = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("LEFT", 0, 0)
    lbl:SetText(label)
    if tooltip then AddHelpIcon(holder, lbl, label, tooltip) end

    local plus = CreateFrame("Button", nil, holder, C.BACKDROP_TEMPLATE)
    plus:SetSize(18, 18)
    plus:SetPoint("RIGHT", 0, 0)
    if plus.SetBackdrop then
        plus:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        plus:SetBackdropColor(0.14, 0.14, 0.17, 0.95)
        plus:SetBackdropBorderColor(0.45, 0.42, 0.36, 0.9)
    end
    local pFS = plus:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pFS:SetPoint("CENTER"); pFS:SetText("+")

    local valBox = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    valBox:SetPoint("RIGHT", plus, "LEFT", -6, 0)
    valBox:SetWidth(42)
    valBox:SetJustifyH("CENTER")

    local minus = CreateFrame("Button", nil, holder, C.BACKDROP_TEMPLATE)
    minus:SetSize(18, 18)
    minus:SetPoint("RIGHT", valBox, "LEFT", -6, 0)
    if minus.SetBackdrop then
        minus:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        minus:SetBackdropColor(0.14, 0.14, 0.17, 0.95)
        minus:SetBackdropBorderColor(0.45, 0.42, 0.36, 0.9)
    end
    local mFS = minus:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    mFS:SetPoint("CENTER"); mFS:SetText("-")

    local function Update()
        local v = getFn() or minVal
        valBox:SetText(string.format(fmt or "%d%%", v))
    end
    minus:SetScript("OnClick", function()
        local v = math.max(minVal, (getFn() or minVal) - step)
        setFn(v); Update()
    end)
    plus:SetScript("OnClick", function()
        local v = math.min(maxVal, (getFn() or minVal) + step)
        setFn(v); Update()
    end)

    holder.Refresh = Update
    Update()
    table.insert(allRefreshers, holder)
    if parent.tabId then RegisterSearch(parent.tabId, label) end
    return holder
end

-- 10-color mini arc piece swatch row (Default + 10 palette colors!)
function O.CreateColorSwatches(parent, label, iconTex, x, y, width, defaultRGB, getFn, setFn)
    local holder = CreateFrame("Frame", nil, parent, C.BACKDROP_TEMPLATE)
    holder:SetSize(width or 452, 30)
    holder:SetPoint("TOPLEFT", x, y)
    if holder.SetBackdrop then
        holder:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        holder:SetBackdropColor(0.08, 0.08, 0.10, 0.55)
        holder:SetBackdropBorderColor(0.32, 0.30, 0.28, 0.45)
    end

    local icon = holder:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("LEFT", 6, 0)
    icon:SetTexture(iconTex or 134400)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local lbl = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("LEFT", icon, "RIGHT", 6, 4)
    lbl:SetText(label)

    local sub = holder:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    sub:SetPoint("TOPLEFT", lbl, "BOTTOMLEFT", 0, -1)

    local allChoices = { { id = "default", name = "Default", r = defaultRGB[1], g = defaultRGB[2], b = defaultRGB[3] } }
    for _, entry in ipairs(AE.COLOR_PALETTE) do
        table.insert(allChoices, entry)
    end

    local btns = {}
    local swSize = 22
    local startX = (width or 452) - (#allChoices * (swSize + 2)) - 6
    for i, ch in ipairs(allChoices) do
        local b = CreateFrame("Button", nil, holder, C.BACKDROP_TEMPLATE)
        b:SetSize(swSize, 18)
        b:SetPoint("LEFT", startX + (i - 1) * (swSize + 2), 0)
        if b.SetBackdrop then
            b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
            b:SetBackdropColor(0.06, 0.06, 0.08, 0.95)
            b:SetBackdropBorderColor(0.30, 0.30, 0.34, 0.85)
        end
        local tx = b:CreateTexture(nil, "ARTWORK")
        tx:SetTexture(HUD.MEDIA_PATH .. "ArcSwatch")
        tx:SetPoint("CENTER", 0, 0)
        tx:SetSize(20, 12)
        tx:SetVertexColor(ch.r, ch.g, ch.b, 1.0)

        b:SetScript("OnClick", function()
            setFn(ch.id)
            holder.Refresh()
        end)
        AttachTooltip(b, label, ch.name .. (ch.id == "default" and " (Class Color)" or ""))
        btns[i] = { btn = b, id = ch.id, name = ch.name }
    end

    holder.Refresh = function()
        local cur = getFn() or "default"
        local curName = "Default"
        for _, item in ipairs(btns) do
            if item.id == cur then
                curName = item.name
                item.btn:SetBackdropBorderColor(1.0, 0.90, 0.42, 1.0)
            else
                item.btn:SetBackdropBorderColor(0.28, 0.28, 0.32, 0.78)
            end
        end
        sub:SetText(curName)
    end
    holder:Refresh()
    table.insert(allRefreshers, holder)
    if parent.tabId then RegisterSearch(parent.tabId, label .. " color") end
    return holder
end

-- Legacy compatible builders (used by Warrior.lua & Shaman.lua tabs)
function O.CreateCheck(parent, label, x, y, getFn, setFn)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(22, 22)
    cb:SetPoint("TOPLEFT", x, y)
    local fs = cb.Text or cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    if not cb.Text then
        fs:SetPoint("LEFT", cb, "RIGHT", 4, 0)
        cb.Text = fs
    end
    fs:SetFontObject("GameFontHighlightSmall")
    fs:SetText(label)
    cb:SetScript("OnClick", function(self) setFn(self:GetChecked() and true or false) end)
    cb.Refresh = function(self) self:SetChecked(getFn() and true or false) end
    if parent.tabId then RegisterSearch(parent.tabId, label) end
    return cb
end

function O.CreateSlider(parent, label, x, y, width, minVal, maxVal, step, fmt, getFn, setFn)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(width, 38)
    holder:SetPoint("TOPLEFT", x, y)
    local lbl = holder:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    lbl:SetPoint("TOPLEFT", 0, 0); lbl:SetText(label)
    local valFS = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    valFS:SetPoint("TOPRIGHT", 0, 0)
    local slider = CreateFrame("Slider", nil, holder, "OptionsSliderTemplate")
    slider:SetSize(width, 16); slider:SetPoint("TOPLEFT", 0, -15)
    slider:SetMinMaxValues(minVal, maxVal); slider:SetValueStep(step)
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
    if parent.tabId then RegisterSearch(parent.tabId, label) end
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

-- =========================================================================
-- Shared Built-in Tabs (Swing Timer, General & Spec, Appearance, Setup Help)
-- =========================================================================
local function BuildSwingTab(panel)
    local stDB = JimJimHUDDB.swingTimer
    O.CreateSectionHeader(panel, "Swing Timer", 0, -4, 452)
    O.CreateToggle(panel, "Show the swing timer", "Haste-aware main-hand swing bar driven by PLAYER_SWING.", 0, -26, 214,
        function() return stDB.enabled == true end,
        function(v) stDB.enabled = v; HUD.SwingTimer:ApplyStyle() end)
    O.CreateDropdown(panel, "Direction", "Horizontal fills left-to-right; Vertical fills bottom-up.", 234, -26, 214,
        { { value = "HORIZONTAL", label = "Horizontal" }, { value = "VERTICAL", label = "Vertical" } },
        function() return stDB.direction or "HORIZONTAL" end,
        function(v) stDB.direction = v; HUD.SwingTimer:ApplyStyle() end)
    O.CreateToggle(panel, "Show time left", "Display remaining seconds until next main-hand swing.", 0, -54, 214,
        function() return stDB.showTime ~= false end,
        function(v) stDB.showTime = v; HUD.SwingTimer:ApplyStyle() end)
    O.CreateToggle(panel, "Only show in combat", "Hide the swing timer outside of combat.", 234, -54, 214,
        function() return stDB.onlyInCombat == true end,
        function(v) stDB.onlyInCombat = v; HUD.SwingTimer:ApplyStyle() end)

    O.CreateSectionHeader(panel, "Style (10 Presets)", 0, -90, 452)
    local cards = {}
    local cols = 5
    local cw, ch = 84, 44
    for idx, st in ipairs(HUD.SwingTimer.STYLES) do
        local col = (idx - 1) % cols
        local row = math.floor((idx - 1) / cols)
        local card = CreateFrame("Button", nil, panel, C.BACKDROP_TEMPLATE)
        card:SetSize(cw, ch)
        card:SetPoint("TOPLEFT", col * (cw + 8), -114 - row * (ch + 8))
        if card.SetBackdrop then
            card:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
            card:SetBackdropColor(0.08, 0.08, 0.10, 0.92)
            card:SetBackdropBorderColor(0.35, 0.35, 0.38, 0.85)
        end
        local barBg = card:CreateTexture(nil, "BACKGROUND", nil, 1)
        barBg:SetSize(cw - 16, math.max(4, math.min(12, st.h * 0.72)))
        barBg:SetPoint("TOP", 0, -14)
        barBg:SetColorTexture(0.03, 0.03, 0.04, 0.95)
        local barFill = card:CreateTexture(nil, "ARTWORK")
        barFill:SetSize((cw - 18) * 0.65, math.max(2, math.min(10, st.h * 0.72 - 2)))
        barFill:SetPoint("LEFT", barBg, "LEFT", 1, 0)
        barFill:SetColorTexture(st.bar[1], st.bar[2], st.bar[3], 1)
        local lbl = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        lbl:SetPoint("BOTTOM", 0, 5)
        lbl:SetText(st.name)
        card.id = st.id
        card:SetScript("OnClick", function()
            stDB.style = st.id
            HUD.SwingTimer:ApplyStyle()
            O:Refresh()
        end)
        cards[idx] = card
    end
    panel.Refresh = function()
        local cur = stDB.style or "holy"
        for _, card in ipairs(cards) do
            if card.id == cur then
                card:SetBackdropBorderColor(1.0, 0.84, 0.30, 1.0)
            else
                card:SetBackdropBorderColor(0.32, 0.32, 0.36, 0.80)
            end
        end
    end
    table.insert(allRefreshers, panel)

    O.CreateSectionHeader(panel, "Size", 0, -226, 452)
    O.CreateStepper(panel, "Length", "Bar length percentage (50% - 250%).", 0, -250, 214, 50, 250, 10, "%d%%",
        function() return stDB.lengthPct or 100 end,
        function(v) stDB.lengthPct = v; HUD.SwingTimer:ApplyStyle() end)
    O.CreateStepper(panel, "Thickness", "Bar thickness percentage (50% - 250%).", 234, -250, 214, 50, 250, 10, "%d%%",
        function() return stDB.thicknessPct or 100 end,
        function(v) stDB.thicknessPct = v; HUD.SwingTimer:ApplyStyle() end)

    O.CreateActionButton(panel, "Toggle Swing Preview", 0, -296, 176, 26, function()
        HUD.SwingTimer:SetPreview(not HUD.SwingTimer.preview)
    end)
end

local function BuildTankToolsTab(panel)
    local ttDB = HUD.TankTools:GetDB()
    O.CreateSectionHeader(panel, "Tank Aggro Warning (Prot Warrior / Prot Paladin)", 0, -4, 452)
    O.CreateToggle(panel, "Enable Tank Tools", "Active only in Protection / Tank role.", 0, -26, 214, function() return ttDB.enabled end, function(v) ttDB.enabled = v end)
    O.CreateToggle(panel, "Aggro loss warning", "Flashes TAUNT! when a mob leaves you for an ally.", 234, -26, 214, function() return ttDB.showAggroWarning end, function(v) ttDB.showAggroWarning = v end)
    O.CreateToggle(panel, "Warning sound", "Play alert sound when aggro is lost.", 0, -54, 214, function() return ttDB.aggroSound end, function(v) ttDB.aggroSound = v end)

    O.CreateSectionHeader(panel, "Party Callouts", 0, -90, 452)
    O.CreateToggle(panel, "Failed taunts", "Announce when a taunt fails to pull the mob.", 0, -112, 214, function() return ttDB.callFailedTaunt end, function(v) ttDB.callFailedTaunt = v end)
    O.CreateToggle(panel, "Major cooldowns", "Announce Shield Wall, Last Stand, Divine Shield, Lay on Hands.", 234, -112, 214, function() return ttDB.callMajorCDs end, function(v) ttDB.callMajorCDs = v end)
    O.CreateToggle(panel, "Interrupts", "Announce \"Interrupted <Mob>'s <Spell>!\"", 0, -140, 214, function() return ttDB.callInterrupts end, function(v) ttDB.callInterrupts = v end)
    O.CreateDropdown(panel, "Channel", "AUTO uses Raid/Party only (silent solo).", 234, -140, 214,
        { { value = "AUTO", label = "Auto (Party/Raid)" }, { value = "SAY", label = "Say" }, { value = "LOCAL", label = "Local only" } },
        function() return ttDB.chatChannel end, function(v) ttDB.chatChannel = v end)

    O.CreateActionButton(panel, "Preview TAUNT! Warning", 0, -184, 180, 26, function()
        HUD.TankTools:SetPreview(not HUD.TankTools.preview)
    end)
end

local function BuildRunReportTab(panel)
    local rrDB = HUD.RunReport:GetDB()
    O.CreateSectionHeader(panel, "Run Report (Dungeons & Raids)", 0, -4, 452)
    O.CreateToggle(panel, "Enable Run Report", "Grades every pull quietly in the background.", 0, -26, 214, function() return rrDB.enabled end, function(v) rrDB.enabled = v; HUD.RunReport:UpdatePill() end)
    O.CreateToggle(panel, "Show pull pill in dungeon", "Compact \"Run: N pulls • B+\" pill mid-run.", 234, -26, 214, function() return rrDB.showPill end, function(v) rrDB.showPill = v; HUD.RunReport:UpdatePill() end)
    O.CreateToggle(panel, "Auto-show when leaving", "Pop open the Report Card when you exit a dungeon.", 0, -54, 214, function() return rrDB.autoShowOnLeave end, function(v) rrDB.autoShowOnLeave = v end)
    O.CreateToggle(panel, "Track open world too", "Optional: also record open-world pulls.", 234, -54, 214, function() return rrDB.trackOpenWorld end, function(v) rrDB.trackOpenWorld = v end)

    O.CreateActionButton(panel, "Open Current / Last", 0, -98, 160, 26, function() HUD.RunReport:ShowReport() end)
    O.CreateActionButton(panel, "Show Demo Report", 170, -98, 160, 26, function() HUD.RunReport:ShowDemoReport() end)
end

local function BuildProfilesBox(parent, y)
    O.CreateSectionHeader(parent, "Profiles & Share Codes", 0, y, 452)
    local nameBox = CreateFrame("EditBox", nil, parent, C.BACKDROP_TEMPLATE)
    nameBox:SetSize(160, 22)
    nameBox:SetPoint("TOPLEFT", 0, y - 24)
    nameBox:SetAutoFocus(false)
    nameBox:SetFontObject("GameFontHighlightSmall")
    nameBox:SetTextInsets(6, 6, 0, 0)
    if nameBox.SetBackdrop then
        nameBox:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        nameBox:SetBackdropColor(0.05, 0.05, 0.07, 0.95)
        nameBox:SetBackdropBorderColor(0.42, 0.38, 0.32, 0.9)
    end
    nameBox:SetText("default")

    O.CreateActionButton(parent, "Save", 168, y - 24, 62, 22, function()
        HUD:SaveProfile(nameBox:GetText())
    end)
    O.CreateActionButton(parent, "Load", 236, y - 24, 62, 22, function()
        HUD:LoadProfile(nameBox:GetText())
        O:Refresh()
    end)
    O.CreateActionButton(parent, "Export", 304, y - 24, 70, 22, function()
        HUD:OpenShareDialog("EXPORT")
    end)
    O.CreateActionButton(parent, "Import", 380, y - 24, 70, 22, function()
        HUD:OpenShareDialog("IMPORT")
    end)
end

local function BuildGeneralSpecTab(panel)
    O.CreateSectionHeader(panel, "Core Controls", 0, -4, 452)
    O.CreateToggle(panel, "Enable JimJimHUD", "Master switch for JimJimHUD.", 0, -26, 214,
        function() return JimJimHUDDB.enabled end,
        function(v) JimJimHUDDB.enabled = v; HUD:ApplyLayout() end)
    O.CreateToggle(panel, "Show Minimap Button", "Toggle the minimap quick-access icon.", 234, -26, 214,
        function() return JimJimHUDDB.showMinimap ~= false end,
        function(v) JimJimHUDDB.showMinimap = v; HUD:UpdateMinimapVisibility() end)
    O.CreateToggle(panel, "Enable Alert Sounds", "Play subtle audio warnings for expiring timers & procs.", 0, -54, 214,
        function() return JimJimHUDDB.soundEnabled ~= false end,
        function(v) JimJimHUDDB.soundEnabled = v end)
    O.CreateToggle(panel, "Show Class Artwork Design", "Toggle custom edge-aligned class wings/spikes/runes.", 234, -54, 214,
        function() return JimJimHUDDB.showClassDesign ~= false end,
        function(v) JimJimHUDDB.showClassDesign = v; HUD:ApplyLayout() end)

    O.CreateStepper(panel, "Class Design Opacity", "Opacity of wings/spikes/runes artwork.", 0, -84, 214, 10, 100, 5, "%d%%",
        function() return math.floor(((JimJimHUDDB.designAlpha or 0.90) * 100) + 0.5) end,
        function(v) JimJimHUDDB.designAlpha = v / 100; HUD:ApplyLayout() end)
    O.CreateStepper(panel, "HUD Scale", "Global scale multiplier for the whole HUD.", 234, -84, 214, 60, 150, 5, "%d%%",
        function() return math.floor(((JimJimHUDDB.scale or 1.0) * 100) + 0.5) end,
        function(v) JimJimHUDDB.scale = v / 100; HUD:ApplyLayout() end)

    O.CreateStepper(panel, "Combat Opacity", "Opacity while in combat.", 0, -114, 214, 20, 100, 5, "%d%%",
        function() return math.floor(((JimJimHUDDB.alphaCombat or 1.0) * 100) + 0.5) end,
        function(v) JimJimHUDDB.alphaCombat = v / 100; HUD:UpdateVisibilityAndAlpha() end)
    O.CreateStepper(panel, "Out-of-Combat Opacity", "Opacity outside combat.", 234, -114, 214, 0, 100, 5, "%d%%",
        function() return math.floor(((JimJimHUDDB.alphaOOC or 0.25) * 100) + 0.5) end,
        function(v) JimJimHUDDB.alphaOOC = v / 100; HUD:UpdateVisibilityAndAlpha() end)

    O.CreateToggle(panel, "Hide HUD Out of Combat", "Completely hide HUD when idle out of combat.", 0, -142, 214,
        function() return JimJimHUDDB.hideOOC == true end,
        function(v) JimJimHUDDB.hideOOC = v; HUD:UpdateVisibilityAndAlpha() end)
    O.CreateToggle(panel, "Show OOC on Enemy Target", "Stay full opacity when targeting an enemy.", 234, -142, 214,
        function() return JimJimHUDDB.oocShowOnTarget ~= false end,
        function(v) JimJimHUDDB.oocShowOnTarget = v; HUD:UpdateVisibilityAndAlpha() end)

    O.CreateDropdown(panel, "Arc Style", "Sleek Thin (recommended) or Classic Thick arcs.", 0, -170, 214,
        { { value = "thin", label = "Sleek Thin (Default)" }, { value = "thick", label = "Classic Thick" } },
        function() return JimJimHUDDB.arcStyle or "thin" end,
        function(v) JimJimHUDDB.arcStyle = v; HUD:ApplyLayout() end)
    O.CreateToggle(panel, "Icon Hover Tooltips", "Show spell & purpose tooltips on HUD icons.", 234, -170, 214,
        function() return JimJimHUDDB.showIconTooltips ~= false end,
        function(v) JimJimHUDDB.showIconTooltips = v end)

    O.CreateSectionHeader(panel, "Optional Outer Health & Mana Arcs", 0, -204, 452)
    O.CreateToggle(panel, "Show Health & Mana Arcs", "Off by default. Outer curved HP/Power bars (auto-hides right Mana bar if your class already shows Mana).", 0, -226, 214,
        function() return JimJimHUDDB.showResourceArcs == true end,
        function(v) JimJimHUDDB.showResourceArcs = v; HUD:ApplyLayout() end)
    O.CreateToggle(panel, "Show Resource % Text", "Show percentage/value text on outer bars.", 234, -226, 214,
        function() return JimJimHUDDB.showResourceText ~= false end,
        function(v) JimJimHUDDB.showResourceText = v; HUD:ApplyLayout() end)

    O.CreateSectionHeader(panel, "Specialization Detection", 0, -260, 452)
    local infoFS = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    infoFS:SetPoint("TOPLEFT", 0, -282)
    local choices = { { value = "AUTO", label = "Auto-Detect" } }
    for _, sp in ipairs(SD.GetClassSpecs()) do
        table.insert(choices, { value = sp, label = sp })
    end
    O.CreateDropdown(panel, "Spec Override", "Use Auto-Detect, or force a specialization if detection misses.", 0, -304, 232, choices,
        function() return (JimJimHUDCharDB and JimJimHUDCharDB.specOverride) or "AUTO" end,
        function(v) SD.SetSpecOverride(v); O:Refresh() end)

    O.CreateActionButton(panel, "Toggle Test Mode", 0, -346, 144, 26, function()
        HUD:SetTestMode(not HUD.testMode)
    end)
    O.CreateActionButton(panel, "Reset Position", 154, -346, 144, 26, function()
        HUD:ResetPosition()
    end)
    O.CreateActionButton(panel, "Open Edit Mode", 308, -346, 144, 26, function()
        HUD.EditMode:Toggle()
    end)

    O.CreateToggle(panel, "Hide UI Error Spam", "Suppress \"There is nothing to attack.\" and similar spam.", 0, -380, 280,
        function() return JimJimHUDDB.suppressErrorSpam ~= false end,
        function(v) JimJimHUDDB.suppressErrorSpam = v end)

    BuildProfilesBox(panel, -414)

    legacyWidgets.specInfo = infoFS
    panel.Refresh = function()
        local eff, isOvr, det, _, pts, specs = SD.GetEffectiveSpec()
        local txt = string.format("Active: |cffffd24c%s|r%s  (Detected: %s)", eff or "?", isOvr and " [Manual]" or "", det or "?")
        if pts and specs and #specs >= 3 then
            txt = txt .. string.format("   |cff9ca3af%s %d / %s %d / %s %d|r", specs[1], pts[1] or 0, specs[2], pts[2] or 0, specs[3], pts[3] or 0)
        end
        infoFS:SetText(txt)
    end
    table.insert(allRefreshers, panel)
end

local function BuildAppearanceTab(panel)
    O.CreateSectionHeader(panel, "Settings Window Theme (8 Looks)", 0, -4, 452)
    local cards = {}
    local cols, cw, ch = 4, 106, 56
    for idx, th in ipairs(O.THEMES) do
        local col = (idx - 1) % cols
        local row = math.floor((idx - 1) / cols)
        local card = CreateFrame("Button", nil, panel, C.BACKDROP_TEMPLATE)
        card:SetSize(cw, ch)
        card:SetPoint("TOPLEFT", col * (cw + 10), -28 - row * (ch + 10))
        if card.SetBackdrop then
            card:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1.5 })
            card:SetBackdropColor(th.bg[1], th.bg[2], th.bg[3], 1)
            card:SetBackdropBorderColor(th.border[1], th.border[2], th.border[3], 0.85)
        end
        local side = card:CreateTexture(nil, "ARTWORK")
        side:SetSize(24, ch - 6)
        side:SetPoint("LEFT", 3, 0)
        side:SetColorTexture(th.sidebar[1], th.sidebar[2], th.sidebar[3], 1)
        local bar = card:CreateTexture(nil, "OVERLAY")
        bar:SetSize(cw - 36, 4)
        bar:SetPoint("TOPLEFT", side, "TOPRIGHT", 4, -8)
        bar:SetColorTexture(th.accent[1], th.accent[2], th.accent[3], 1)
        local lbl = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        lbl:SetPoint("BOTTOMLEFT", side, "BOTTOMRIGHT", 5, 6)
        lbl:SetText(th.name)
        lbl:SetTextColor(th.titleColor[1], th.titleColor[2], th.titleColor[3])
        card.id = th.id
        card:SetScript("OnClick", function()
            JimJimHUDDB.optTheme = th.id
            O:ApplyTheme()
            O:Refresh()
        end)
        cards[idx] = card
    end
    panel.Refresh = function()
        local cur = JimJimHUDDB.optTheme or "default"
        for _, c in ipairs(cards) do
            if c.id == cur then
                c:SetBackdropBorderColor(1.0, 0.90, 0.42, 1.0)
            else
                local th = O.GetTheme(c.id)
                c:SetBackdropBorderColor(th.border[1] * 0.65, th.border[2] * 0.65, th.border[3] * 0.65, 0.72)
            end
        end
    end
    table.insert(allRefreshers, panel)
end

local function BuildSetupHelpTab(panel)
    O.CreateSectionHeader(panel, "In-Combat Tracking Setup", 0, -4, 452)
    local desc = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    desc:SetPoint("TOPLEFT", 0, -28)
    desc:SetWidth(448)
    desc:SetJustifyH("LEFT")
    desc:SetText("On WoW Forever (16001), combat aura values are hidden from addons. JimJimHUD reads live stacks, charges, and timers directly from Blizzard's Cooldown Manager (Tracked Buffs) so combat tracking never has to guess.")

    O.CreateActionButton(panel, "Open Guided Setup", 0, -78, 176, 26, function()
        HUD.SetupGuide:Show()
    end)
    O.CreateActionButton(panel, "Measure CPU (10s)", 188, -78, 176, 26, function()
        HUD:MeasureCPU(10)
    end)

    local statusFS = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    statusFS:SetPoint("TOPLEFT", 0, -120)
    statusFS:SetWidth(448)
    statusFS:SetJustifyH("LEFT")
    panel.Refresh = function()
        local req = (HUD.activeModule and HUD.activeModule.GetRequiredTrackedBuffs) and HUD.activeModule:GetRequiredTrackedBuffs() or {}
        local sum = HUD.CooldownManager:GetStatusSummary(req)
        local txt = string.format("Cooldown Manager: %s\nTracked Buffs Visible: %s\nRequired Buffs: %s",
            sum.enabled and "|cff4ade80ON|r" or "|cffff5555OFF|r",
            sum.visible and "|cff4ade80Always Visible|r" or "|cffff5555Hidden|r",
            (#req == 0) and "None required yet" or ((#sum.missing == 0) and "|cff4ade80All tracked|r" or ("|cffffd24cMissing: " .. table.concat(sum.missing, ", ") .. "|r")))
        statusFS:SetText(txt)
    end
    table.insert(allRefreshers, panel)
end

-- =========================================================================
-- Tab Management & Search
-- =========================================================================
function O.AddTab(id, title, iconTex, builderFn)
    local panel = CreateFrame("ScrollFrame", nil, optFrame.content, "UIPanelScrollFrameTemplate")
    panel:SetPoint("TOPLEFT", 4, -4)
    panel:SetPoint("BOTTOMRIGHT", -24, 4)
    panel:Hide()

    local child = CreateFrame("Frame", nil, panel)
    child:SetSize(460, 620)
    child.tabId = id
    panel:SetScrollChild(child)

    local btn = CreateFrame("Button", nil, optFrame.sidebar)
    btn:SetSize(156, 26)
    btn:SetPoint("TOPLEFT", 8, -118 - (#tabList) * 28)

    local selBg = btn:CreateTexture(nil, "BACKGROUND")
    selBg:SetAllPoints()
    selBg:SetColorTexture(1, 0.84, 0.30, 0.14)
    selBg:Hide()
    btn.selBg = selBg

    local bar = btn:CreateTexture(nil, "OVERLAY")
    bar:SetSize(3, 20)
    bar:SetPoint("LEFT", 0, 0)
    bar:SetColorTexture(1, 0.84, 0.30, 1)
    bar:Hide()
    btn.bar = bar

    local ic = btn:CreateTexture(nil, "ARTWORK")
    ic:SetSize(16, 16)
    ic:SetPoint("LEFT", 8, 0)
    ic:SetTexture(iconTex or "Interface\\Icons\\INV_Misc_Gear_01")
    ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local txt = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    txt:SetPoint("LEFT", ic, "RIGHT", 7, 0)
    txt:SetText(title)
    btn.txt = txt

    btn:SetScript("OnClick", function() O:OpenToTab(id) end)

    local entry = { id = id, title = title, panel = panel, child = child, btn = btn }
    table.insert(tabList, entry)
    if builderFn then
        builderFn(child, O)
    end
    return entry
end

function O:OpenToTab(id, silent)
    if not optFrame then BuildFrame() end
    if searchResultsPanel then searchResultsPanel:Hide() end
    activeTabId = id
    local th = O.GetTheme()
    for _, t in ipairs(tabList) do
        local isSel = (t.id == id)
        t.panel:SetShown(isSel)
        t.btn.selBg:SetShown(isSel)
        t.btn.bar:SetShown(isSel)
        t.btn.selBg:SetColorTexture(th.accent[1], th.accent[2], th.accent[3], 0.18)
        t.btn.bar:SetColorTexture(th.accent[1], th.accent[2], th.accent[3], 1.0)
        if isSel then
            t.btn.txt:SetTextColor(th.titleColor[1], th.titleColor[2], th.titleColor[3])
            optFrame.pageTitle:SetText(t.title)
        else
            t.btn.txt:SetTextColor(0.80, 0.80, 0.84)
        end
    end
    if not silent then optFrame:Show() end
    self:Refresh()
end

local function RunSearch(query)
    if not searchResultsPanel then return end
    query = (query or ""):lower():match("^%s*(.-)%s*$")
    if query == "" then
        searchResultsPanel:Hide()
        if activeTabId then O:OpenToTab(activeTabId) end
        return
    end
    for _, t in ipairs(tabList) do t.panel:Hide() end
    optFrame.pageTitle:SetText("Search: \"" .. query .. "\"")
    for _, r in ipairs(searchRows) do r:Hide() end
    local y = -8
    local found = 0
    for _, item in ipairs(searchRegistry) do
        if item.label:lower():find(query, 1, true) then
            found = found + 1
            if found > 16 then break end
            local row = searchRows[found]
            if not row then
                row = CreateFrame("Button", nil, searchResultsPanel)
                row:SetSize(440, 22)
                local hl = row:CreateTexture(nil, "HIGHLIGHT")
                hl:SetAllPoints(); hl:SetColorTexture(1, 0.84, 0.30, 0.14)
                local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                fs:SetPoint("LEFT", 6, 0)
                row.fs = fs
                local tabFS = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
                tabFS:SetPoint("RIGHT", -6, 0)
                row.tabFS = tabFS
                searchRows[found] = row
            end
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 6, y)
            row.fs:SetText(item.label)
            local tabTitle = item.tabId
            for _, t in ipairs(tabList) do if t.id == item.tabId then tabTitle = t.title; break end end
            row.tabFS:SetText("-> " .. tabTitle)
            row:SetScript("OnClick", function()
                optFrame.searchBox:SetText("")
                O:OpenToTab(item.tabId)
            end)
            row:Show()
            y = y - 23
        end
    end
    if found == 0 then
        local row = searchRows[1] or CreateFrame("Button", nil, searchResultsPanel)
        row:SetPoint("TOPLEFT", 8, -10)
        if row.fs then row.fs:SetText("No matching settings found."); row.tabFS:SetText("") end
        row:Show()
        searchRows[1] = row
    end
    searchResultsPanel:Show()
end

function O:ApplyTheme()
    if not optFrame then return end
    local th = O.GetTheme()
    optFrame:SetBackdropColor(th.bg[1], th.bg[2], th.bg[3], th.bg[4] or 0.96)
    optFrame:SetBackdropBorderColor(th.border[1], th.border[2], th.border[3], th.border[4] or 0.95)
    optFrame.sidebarBg:SetColorTexture(th.sidebar[1], th.sidebar[2], th.sidebar[3], th.sidebar[4] or 0.98)
    optFrame.pageTitle:SetTextColor(th.titleColor[1], th.titleColor[2], th.titleColor[3])
    optFrame.brandTitle:SetTextColor(th.titleColor[1], th.titleColor[2], th.titleColor[3])
    if HUD.SetupGuide and HUD.SetupGuide.Refresh then
        HUD.SetupGuide:Refresh()
    end
end

local function BuildReadyCheckTab(p)
    local rc = HUD.ReadyCheck
    if not rc then return end
    local db = rc.GetDB()
    local req = db.required
    O.CreateSectionHeader(p, "Ready Check Companion (All Classes)", 0, -4, 452)
    O.CreateToggle(p, "Enable Ready Check", "Sidecar window on Blizzard Ready Check.", 0, -26, 214, function() return db.enabled end, function(v) db.enabled = v end)
    O.CreateToggle(p, "Auto-open on pull check", "Opens on READY_CHECK (never auto-answers).", 234, -26, 214, function() return db.autoOpenOnReadyCheck end, function(v) db.autoOpenOnReadyCheck = v end)
    O.CreateToggle(p, "Auto-close when done", "Closes window when check finishes.", 0, -54, 214, function() return db.autoCloseOnFinish end, function(v) db.autoCloseOnFinish = v end)
    O.CreateDropdown(p, "Group buffs", "Require when provider class is present.", 234, -54, 214,
        { { value = "auto", label = "Auto" }, { value = "always", label = "Always" }, { value = "never", label = "Never" } },
        function() return db.groupBuffMode end, function(v) db.groupBuffMode = v end)
    O.CreateStepper(p, "Expiring threshold", "Flag buffs under N minutes.", 0, -86, 214, 1, 15, 1, "%dm", function() return db.expiringMinutes end, function(v) db.expiringMinutes = v end)
    O.CreateActionButton(p, "Preview Ready Check", 234, -86, 156, 24, function() rc:Show(true) end)

    O.CreateSectionHeader(p, "Required Checks", 0, -124, 452)
    O.CreateToggle(p, "Well Fed", "Any recognized food buff.", 0, -146, 214, function() return req.wellfed end, function(v) req.wellfed = v end)
    O.CreateToggle(p, "Flask", "Require an active flask.", 234, -146, 214, function() return req.flask end, function(v) req.flask = v end)
    O.CreateToggle(p, "Elixir", "Require an active Forever elixir.", 0, -174, 214, function() return req.elixir end, function(v) req.elixir = v end)
    O.CreateToggle(p, "Weapon Coating", "Oil, stone, Firestone, Spellstone or imbue.", 234, -174, 214, function() return req.coating end, function(v) req.coating = v end)
    O.CreateToggle(p, "Arcane Intellect", "Mage buff.", 0, -202, 214, function() return req.int end, function(v) req.int = v end)
    O.CreateToggle(p, "Fortitude", "Priest stamina buff.", 234, -202, 214, function() return req.fort end, function(v) req.fort = v end)
    O.CreateToggle(p, "Mark of the Wild", "Druid buff.", 0, -230, 214, function() return req.motw end, function(v) req.motw = v end)
    O.CreateToggle(p, "Divine Spirit", "Priest spirit buff.", 234, -230, 214, function() return req.spirit end, function(v) req.spirit = v end)
    O.CreateToggle(p, "Blessing of Kings", "Paladin Kings.", 0, -258, 214, function() return req.kings end, function(v) req.kings = v end)
    O.CreateToggle(p, "Blessing of Salvation", "Paladin threat blessing.", 234, -258, 214, function() return req.salv end, function(v) req.salv = v end)
    O.CreateToggle(p, "Battle Shout", "Warrior AP shout.", 0, -286, 214, function() return req.battleShout end, function(v) req.battleShout = v end)
    O.CreateToggle(p, "Fishing Rod Check", "Warn if fishing pole equipped!", 234, -286, 214, function() return req.fishingRod end, function(v) req.fishingRod = v end)
    O.CreateToggle(p, "Class Essentials", "Armor, shards, pet, stones, reagents.", 0, -314, 214, function() return req.classEssentials end, function(v) req.classEssentials = v end)
end

function BuildFrame()
    if optFrame then return optFrame end

    local savedSize = (JimJimHUDDB and JimJimHUDDB.optSize) or { 680, 520 }
    optFrame = CreateFrame("Frame", "JimJimHUDOptionsFrame", UIParent, C.BACKDROP_TEMPLATE)
    optFrame:SetSize(savedSize[1] or 680, savedSize[2] or 520)
    optFrame:SetPoint("CENTER")
    optFrame:SetFrameStrata("DIALOG")
    optFrame:SetMovable(true)
    optFrame:SetResizable(true)
    optFrame:EnableMouse(true)
    optFrame:SetClampedToScreen(true)
    if optFrame.SetResizeBounds then
        optFrame:SetResizeBounds(620, 460, 920, 740)
    elseif optFrame.SetMinResize then
        optFrame:SetMinResize(620, 460)
        optFrame:SetMaxResize(920, 740)
    end
    optFrame:RegisterForDrag("LeftButton")
    optFrame:SetScript("OnDragStart", optFrame.StartMoving)
    optFrame:SetScript("OnDragStop", optFrame.StopMovingOrSizing)
    optFrame:Hide()
    table.insert(UISpecialFrames, "JimJimHUDOptionsFrame")
    if optFrame.SetBackdrop then
        optFrame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1.5 })
    end

    -- Left Sidebar
    local sidebar = CreateFrame("Frame", nil, optFrame)
    sidebar:SetWidth(172)
    sidebar:SetPoint("TOPLEFT", 1, -1)
    sidebar:SetPoint("BOTTOMLEFT", 1, 1)
    local sBg = sidebar:CreateTexture(nil, "BACKGROUND")
    sBg:SetAllPoints()
    optFrame.sidebar = sidebar
    optFrame.sidebarBg = sBg

    local logo = sidebar:CreateTexture(nil, "ARTWORK")
    logo:SetSize(28, 28)
    logo:SetPoint("TOPLEFT", 12, -12)
    logo:SetTexture((HUD.activeModule and HUD.activeModule.icon) or "Interface\\Icons\\Spell_Holy_AuraOfLight")
    logo:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local brand = sidebar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    brand:SetPoint("TOPLEFT", logo, "TOPRIGHT", 8, -1)
    brand:SetText("JimJimHUD")
    optFrame.brandTitle = brand

    local brandSub = sidebar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    brandSub:SetPoint("TOPLEFT", brand, "BOTTOMLEFT", 0, -1)
    brandSub:SetText("SETTINGS")

    -- Quick buttons: Setup guide + Edit mode
    local sgBtn = CreateFrame("Button", nil, sidebar, "UIPanelButtonTemplate")
    sgBtn:SetSize(156, 22)
    sgBtn:SetPoint("TOPLEFT", 8, -46)
    sgBtn:SetText("Setup guide")
    sgBtn:SetScript("OnClick", function() HUD.SetupGuide:Show() end)

    local emBtn = CreateFrame("Button", nil, sidebar, "UIPanelButtonTemplate")
    emBtn:SetSize(156, 22)
    emBtn:SetPoint("TOPLEFT", 8, -70)
    emBtn:SetText("Edit mode")
    emBtn:SetScript("OnClick", function() HUD.EditMode:Toggle() end)

    -- Search box
    local searchBox = CreateFrame("EditBox", nil, sidebar, C.BACKDROP_TEMPLATE)
    searchBox:SetSize(156, 20)
    searchBox:SetPoint("TOPLEFT", 8, -94)
    searchBox:SetAutoFocus(false)
    searchBox:SetFontObject("GameFontHighlightSmall")
    searchBox:SetTextInsets(6, 6, 0, 0)
    if searchBox.SetBackdrop then
        searchBox:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        searchBox:SetBackdropColor(0.04, 0.04, 0.06, 0.95)
        searchBox:SetBackdropBorderColor(0.38, 0.36, 0.34, 0.9)
    end
    local ph = searchBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    ph:SetPoint("LEFT", 6, 0)
    ph:SetText("Search settings...")
    searchBox:SetScript("OnTextChanged", function(self)
        local txt = self:GetText() or ""
        ph:SetShown(txt == "")
        RunSearch(txt)
    end)
    searchBox:SetScript("OnEscapePressed", function(self)
        self:SetText(""); self:ClearFocus()
    end)
    optFrame.searchBox = searchBox

    -- Version footer
    local verFS = sidebar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    verFS:SetPoint("BOTTOMLEFT", 12, 12)
    verFS:SetText("v" .. HUD.version .. "  •  /jjh")

    -- Content Area
    local pageTitle = optFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    pageTitle:SetPoint("TOPLEFT", 190, -16)
    optFrame.pageTitle = pageTitle

    local closeBtn = CreateFrame("Button", nil, optFrame, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", -6, -6)

    local content = CreateFrame("Frame", nil, optFrame)
    content:SetPoint("TOPLEFT", 188, -46)
    content:SetPoint("BOTTOMRIGHT", -12, 42)
    optFrame.content = content

    searchResultsPanel = CreateFrame("Frame", nil, content)
    searchResultsPanel:SetAllPoints()
    searchResultsPanel:Hide()

    -- Bottom action bar
    local closeB = CreateFrame("Button", nil, optFrame, "UIPanelButtonTemplate")
    closeB:SetSize(88, 24)
    closeB:SetPoint("BOTTOMRIGHT", -22, 10)
    closeB:SetText("Close")
    closeB:SetScript("OnClick", function() optFrame:Hide() end)

    local testB = CreateFrame("Button", nil, optFrame, "UIPanelButtonTemplate")
    testB:SetSize(96, 24)
    testB:SetPoint("BOTTOMLEFT", 188, 10)
    testB:SetText("Test Mode")
    testB:SetScript("OnClick", function() HUD:SetTestMode(not HUD.testMode) end)

    -- Bottom-right resize grip
    local grip = CreateFrame("Button", nil, optFrame)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -2, 2)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetScript("OnMouseDown", function() optFrame:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", function()
        optFrame:StopMovingOrSizing()
        JimJimHUDDB.optSize = { math.floor(optFrame:GetWidth() + 0.5), math.floor(optFrame:GetHeight() + 0.5) }
    end)

    -- Dynamically mount tabs based on active HUD's capabilities!
    local showSwing = not (HUD.activeModule and HUD.activeModule.capabilities and HUD.activeModule.capabilities.usesSwingTimer == false)
    if HUD.activeModule and HUD.activeModule.BuildSidebarTabs then
        HUD.activeModule:BuildSidebarTabs(O)
        if HUD.TankTools and HUD.TankTools:IsTankSpecActive() then
            O.AddTab("tank", "Tank Tools", "Interface\\Icons\\Ability_Warrior_DefensiveStance", BuildTankToolsTab)
        end
        if HUD.ReadyCheck then
            O.AddTab("readycheck", "Ready Check", "Interface\\Icons\\Spell_Holy_BlessedRecovery", BuildReadyCheckTab)
        end
        if HUD.RunReport then
            O.AddTab("runreport", "Run Report", "Interface\\Icons\\INV_Misc_Note_01", BuildRunReportTab)
        end
        if showSwing then
            O.AddTab("swing", "Swing Timer", "Interface\\Icons\\INV_Sword_04", BuildSwingTab)
        end
        O.AddTab("general", "General & Spec", "Interface\\Icons\\INV_Misc_Gear_01", BuildGeneralSpecTab)
    else
        O.AddTab("general", "General & Spec", "Interface\\Icons\\INV_Misc_Gear_01", BuildGeneralSpecTab)
        if HUD.ReadyCheck then
            O.AddTab("readycheck", "Ready Check", "Interface\\Icons\\Spell_Holy_BlessedRecovery", BuildReadyCheckTab)
        end
        if HUD.RunReport then
            O.AddTab("runreport", "Run Report", "Interface\\Icons\\INV_Misc_Note_01", BuildRunReportTab)
        end
        if showSwing then
            O.AddTab("swing", "Swing Timer", "Interface\\Icons\\INV_Sword_04", BuildSwingTab)
        end
        if HUD.activeModule and HUD.activeModule.BuildOptionsPanel then
            local _, locClass = SD.GetPlayerClass()
            O.AddTab("class", locClass or "Class", HUD.activeModule.icon, function(p)
                HUD.activeModule:BuildOptionsPanel(p, O)
            end)
        end
    end
    O.AddTab("appearance", "Appearance", "Interface\\Icons\\INV_Misc_Gem_Variety_02", BuildAppearanceTab)
    O.AddTab("setup", "Setup Help", "Interface\\Icons\\INV_Misc_QuestionMark", BuildSetupHelpTab)

    O:ApplyTheme()
    if tabList[1] then
        O:OpenToTab(tabList[1].id, true)
    end
    return optFrame
end

function O:Refresh()
    for _, w in ipairs(allRefreshers) do
        if w.Refresh then w:Refresh() end
    end
    if HUD.activeModule and HUD.activeModule.RefreshOptions then
        HUD.activeModule:RefreshOptions()
    end
end

function O:Toggle()
    BuildFrame()
    if optFrame:IsShown() then
        optFrame:Hide()
    else
        O:Refresh()
        optFrame:Show()
    end
end
