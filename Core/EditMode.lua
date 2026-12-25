-- JimJimHUD: Per-Element Snap-to-Grid Edit Mode
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector

HUD.EditMode = {}
local EM = HUD.EditMode

EM.active = false
EM.selectedId = nil
EM.elements = {} -- id -> { frame, label, group, getDefaultPos, onMoved, onReset, onWheelScale, settingsTab, box }
EM.gridFrame = nil
EM.toolbar = nil

local GRID_SIZE = 16

local function ClassPosDB()
    if not JimJimHUDDB then return {} end
    if type(JimJimHUDDB.positions) ~= "table" then JimJimHUDDB.positions = {} end
    local cls = SD.GetPlayerClass()
    if type(JimJimHUDDB.positions[cls]) ~= "table" then JimJimHUDDB.positions[cls] = {} end
    return JimJimHUDDB.positions[cls]
end

local function SnapValue(val, step)
    if not (JimJimHUDDB and JimJimHUDDB.editModeSnap ~= false) then return val end
    if IsShiftKeyDown and IsShiftKeyDown() then return val end
    if math.abs(val) <= 10 then return 0 end -- strong snap to center crosshair!
    return math.floor((val / step) + 0.5) * step
end

function EM:IsActive()
    return self.active == true
end

function EM:GetSavedPosition(id)
    local pdb = ClassPosDB()
    return pdb[id]
end

function EM:SavePosition(id, x, y)
    local pdb = ClassPosDB()
    pdb[id] = { x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
end

function EM:ClearSavedPosition(id)
    local pdb = ClassPosDB()
    pdb[id] = nil
end

function EM:ApplyElementPosition(id)
    local meta = self.elements[id]
    if not meta or not meta.frame then return end
    if InCombatLockdown() and meta.frame.IsProtected and meta.frame:IsProtected() then
        return
    end
    local saved = self:GetSavedPosition(id)
    if saved and saved.x ~= nil and saved.y ~= nil then
        meta.frame:ClearAllPoints()
        meta.frame:SetPoint("CENTER", UIParent, "CENTER", saved.x, saved.y)
    elseif meta.getDefaultPos then
        local dx, dy = meta.getDefaultPos()
        meta.frame:ClearAllPoints()
        meta.frame:SetPoint("CENTER", UIParent, "CENTER", dx or 0, dy or 0)
    end
end

function EM:GetFrameCenterOffset(frame)
    local cx, cy = frame:GetCenter()
    local ux, uy = UIParent:GetCenter()
    if not cx or not ux then return 0, 0 end
    return cx - ux, cy - uy
end

local function EnsureOverlayUI()
    if EM.gridFrame then return end

    local grid = CreateFrame("Frame", "JimJimHUDEditGrid", UIParent)
    grid:SetAllPoints(UIParent)
    grid:SetFrameStrata("MEDIUM")
    grid:SetFrameLevel(1)
    grid:Hide()

    -- Draw subtle translucent 64px major grid lines + gold screen center crosshairs
    local sw, sh = UIParent:GetWidth() or 1920, UIParent:GetHeight() or 1080
    local step = 64
    local halfW, halfH = math.ceil(sw * 0.5 / step), math.ceil(sh * 0.5 / step)
    for i = -halfW, halfW do
        local ln = grid:CreateTexture(nil, "BACKGROUND")
        ln:SetWidth(i == 0 and 1.5 or 1)
        ln:SetPoint("TOP", grid, "TOP", i * step, 0)
        ln:SetPoint("BOTTOM", grid, "BOTTOM", i * step, 0)
        if i == 0 then
            ln:SetColorTexture(1.0, 0.84, 0.30, 0.65)
        else
            ln:SetColorTexture(1.0, 1.0, 1.0, 0.08)
        end
    end
    for j = -halfH, halfH do
        local ln = grid:CreateTexture(nil, "BACKGROUND")
        ln:SetHeight(j == 0 and 1.5 or 1)
        ln:SetPoint("LEFT", grid, "LEFT", 0, j * step)
        ln:SetPoint("RIGHT", grid, "RIGHT", 0, j * step)
        if j == 0 then
            ln:SetColorTexture(1.0, 0.84, 0.30, 0.65)
        else
            ln:SetColorTexture(1.0, 1.0, 1.0, 0.08)
        end
    end
    EM.gridFrame = grid

    -- Top floating toolbar
    local tb = CreateFrame("Frame", "JimJimHUDEditToolbar", UIParent, C.BACKDROP_TEMPLATE)
    tb:SetSize(560, 74)
    tb:SetPoint("TOP", UIParent, "TOP", 0, -28)
    tb:SetFrameStrata("FULLSCREEN_DIALOG")
    tb:EnableMouse(true)
    tb:SetMovable(true)
    tb:RegisterForDrag("LeftButton")
    tb:SetScript("OnDragStart", tb.StartMoving)
    tb:SetScript("OnDragStop", tb.StopMovingOrSizing)
    tb:Hide()
    C.ApplyBlizzardBackdrop(tb, 0.96, { 0.92, 0.76, 0.32, 1.0 }, false)

    local tTitle = tb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    tTitle:SetPoint("TOPLEFT", 14, -10)
    tTitle:SetText("|cfff48cbaJimJim|r|cffffd24cHUD|r: Edit mode")

    local tHint = tb:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    tHint:SetPoint("TOPLEFT", 14, -26)
    tHint:SetText("Drag or click + Arrow keys (Shift = 8px). Right-click = reset. Gear = settings. Wheel = resize.")

    local snapBtn = CreateFrame("Button", nil, tb, "UIPanelButtonTemplate")
    snapBtn:SetSize(124, 24)
    snapBtn:SetPoint("BOTTOMLEFT", 14, 10)
    snapBtn:SetScript("OnClick", function()
        JimJimHUDDB.editModeSnap = not (JimJimHUDDB.editModeSnap ~= false)
        EM:RefreshToolbar()
    end)
    tb.snapBtn = snapBtn

    local grpBtn = CreateFrame("Button", nil, tb, "UIPanelButtonTemplate")
    grpBtn:SetSize(166, 24)
    grpBtn:SetPoint("LEFT", snapBtn, "RIGHT", 8, 0)
    grpBtn:SetScript("OnClick", function()
        JimJimHUDDB.editModeGroup = not (JimJimHUDDB.editModeGroup ~= false)
        EM:RefreshToolbar()
    end)
    tb.grpBtn = grpBtn

    local rstBtn = CreateFrame("Button", nil, tb, "UIPanelButtonTemplate")
    rstBtn:SetSize(134, 24)
    rstBtn:SetPoint("LEFT", grpBtn, "RIGHT", 8, 0)
    rstBtn:SetText("Reset all positions")
    rstBtn:SetScript("OnClick", function()
        EM:ResetAllPositions()
    end)

    local doneBtn = CreateFrame("Button", nil, tb, "UIPanelButtonTemplate")
    doneBtn:SetSize(82, 24)
    doneBtn:SetPoint("BOTTOMRIGHT", -14, 10)
    doneBtn:SetText("Done")
    doneBtn:SetScript("OnClick", function()
        EM:SetActive(false)
    end)

    EM.toolbar = tb
end

function EM:RefreshToolbar()
    if not self.toolbar then return end
    local snapOn = (JimJimHUDDB and JimJimHUDDB.editModeSnap ~= false)
    local grpOn = (JimJimHUDDB and JimJimHUDDB.editModeGroup ~= false)
    self.toolbar.snapBtn:SetText("Snap to grid: " .. (snapOn and "|cff4ade80on|r" or "|cffff7b7boff|r"))
    self.toolbar.grpBtn:SetText("Move groups together: " .. (grpOn and "|cff4ade80on|r" or "|cffff7b7boff|r"))
end

local function CreateElementBox(id, meta)
    local box = CreateFrame("Frame", nil, UIParent, C.BACKDROP_TEMPLATE)
    box:SetFrameStrata("FULLSCREEN")
    box:EnableMouse(true)
    box:EnableMouseWheel(true)
    box:SetMovable(true)
    box:RegisterForDrag("LeftButton")
    box:Hide()
    if box.SetBackdrop then
        box:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        box:SetBackdropColor(1.0, 0.82, 0.30, 0.14)
        box:SetBackdropBorderColor(1.0, 0.84, 0.36, 0.88)
    end

    local lbl = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("BOTTOMLEFT", box, "TOPLEFT", 2, 2)
    lbl:SetText(meta.label or id)
    lbl:SetTextColor(1.0, 0.90, 0.56)
    box.label = lbl

    -- Gear button opens this element's settings tab while keeping Edit mode open!
    if meta.settingsTab then
        local gear = CreateFrame("Button", nil, box)
        gear:SetSize(16, 16)
        gear:SetPoint("TOPRIGHT", -2, -2)
        local gTex = gear:CreateTexture(nil, "OVERLAY")
        gTex:SetAllPoints()
        gTex:SetTexture("Interface\\Buttons\\UI-OptionsButton")
        gear:SetScript("OnClick", function()
            if HUD.Options and HUD.Options.OpenToTab then
                HUD.Options:OpenToTab(meta.settingsTab)
            end
        end)
        gear:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText("Open " .. (meta.label or id) .. " settings")
            GameTooltip:Show()
        end)
        gear:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end

    local dragStartX, dragStartY
    local groupOrigins = {}

    box:SetScript("OnMouseDown", function(_, button)
        if button == "RightButton" then
            EM:ResetElement(id)
        else
            EM:SelectElement(id)
        end
    end)

    box:SetScript("OnDragStart", function(self)
        if InCombatLockdown() then return end
        local cx, cy = GetCursorPosition()
        local sc = UIParent:GetEffectiveScale()
        dragStartX, dragStartY = cx / sc, cy / sc
        wipe(groupOrigins)
        local ox, oy = EM:GetFrameCenterOffset(meta.frame)
        groupOrigins[id] = { x = ox, y = oy }
        if (JimJimHUDDB and JimJimHUDDB.editModeGroup ~= false) and meta.group then
            for oid, ometa in pairs(EM.elements) do
                if oid ~= id and ometa.group == meta.group and ometa.frame then
                    local gx, gy = EM:GetFrameCenterOffset(ometa.frame)
                    groupOrigins[oid] = { x = gx, y = gy }
                end
            end
        end
        self:SetScript("OnUpdate", function()
            local mx, my = GetCursorPosition()
            local esc = UIParent:GetEffectiveScale()
            local dx = (mx / esc) - dragStartX
            local dy = (my / esc) - dragStartY
            local base = groupOrigins[id]
            local newX = SnapValue(base.x + dx, GRID_SIZE)
            local newY = SnapValue(base.y + dy, GRID_SIZE)
            local appliedDX = newX - base.x
            local appliedDY = newY - base.y
            for oid, orig in pairs(groupOrigins) do
                local ometa = EM.elements[oid]
                if ometa and ometa.frame then
                    local tx = orig.x + appliedDX
                    local ty = orig.y + appliedDY
                    ometa.frame:ClearAllPoints()
                    ometa.frame:SetPoint("CENTER", UIParent, "CENTER", tx, ty)
                    EM:SavePosition(oid, tx, ty)
                    EM:SyncBoxToFrame(oid)
                    if ometa.onMoved then ometa.onMoved(tx, ty) end
                end
            end
        end)
    end)

    box:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
    end)

    box:SetScript("OnMouseWheel", function(_, delta)
        if meta.onWheelScale then
            meta.onWheelScale(delta)
            EM:SyncBoxToFrame(id)
        end
    end)

    return box
end

function EM:SyncBoxToFrame(id)
    local meta = self.elements[id]
    if not meta or not meta.box or not meta.frame then return end
    local w = math.max(36, (meta.frame:GetWidth() or 40) + 8)
    local h = math.max(36, (meta.frame:GetHeight() or 40) + 8)
    meta.box:SetSize(w, h)
    meta.box:ClearAllPoints()
    meta.box:SetPoint("CENTER", meta.frame, "CENTER", 0, 0)
end

function EM:RegisterElement(id, opts)
    opts = opts or {}
    if not opts.frame then return end
    local existing = self.elements[id]
    if existing and existing.box then
        existing.box:Hide()
    end
    local meta = {
        id = id,
        frame = opts.frame,
        label = opts.label or id,
        group = opts.group,
        getDefaultPos = opts.getDefaultPos,
        onMoved = opts.onMoved,
        onReset = opts.onReset,
        onWheelScale = opts.onWheelScale,
        settingsTab = opts.settingsTab,
        onEditToggle = opts.onEditToggle,
        shouldShowInEdit = opts.shouldShowInEdit,
        ignoreGlobalAlpha = opts.ignoreGlobalAlpha,
    }
    meta.box = CreateElementBox(id, meta)
    self.elements[id] = meta
    self:ApplyElementPosition(id)
end

function EM:UnregisterAll()
    for id, meta in pairs(self.elements) do
        if meta.box then meta.box:Hide() end
    end
    wipe(self.elements)
end

function EM:ResetElement(id)
    local meta = self.elements[id]
    if not meta then return end
    self:ClearSavedPosition(id)
    if meta.onReset then
        meta.onReset()
    end
    self:ApplyElementPosition(id)
    self:SyncBoxToFrame(id)
    HUD:Print((meta.label or id) .. " position reset.")
end

function EM:ResetAllPositions()
    local pdb = ClassPosDB()
    wipe(pdb)
    for id, meta in pairs(self.elements) do
        if meta.onReset then meta.onReset() end
        self:ApplyElementPosition(id)
        self:SyncBoxToFrame(id)
    end
    HUD:Print("All element positions reset.")
end

function EM:SelectElement(id)
    self.selectedId = id
    for oid, ometa in pairs(self.elements) do
        if ometa.box and ometa.box.SetBackdropBorderColor then
            if oid == id then
                ometa.box:SetBackdropBorderColor(1.0, 0.96, 0.72, 1.0)
                ometa.box:SetBackdropColor(1.0, 0.86, 0.34, 0.24)
            else
                ometa.box:SetBackdropBorderColor(1.0, 0.84, 0.36, 0.88)
                ometa.box:SetBackdropColor(1.0, 0.82, 0.30, 0.14)
            end
        end
    end
end

function EM:NudgeSelected(dx, dy)
    local id = self.selectedId
    if not id or not self.elements[id] or InCombatLockdown() then return end
    local meta = self.elements[id]
    local targets = { id }
    if (JimJimHUDDB and JimJimHUDDB.editModeGroup ~= false) and meta.group then
        for oid, ometa in pairs(self.elements) do
            if oid ~= id and ometa.group == meta.group then
                table.insert(targets, oid)
            end
        end
    end
    for _, tid in ipairs(targets) do
        local tmeta = self.elements[tid]
        if tmeta and tmeta.frame then
            local ox, oy = self:GetFrameCenterOffset(tmeta.frame)
            local nx, ny = ox + dx, oy + dy
            tmeta.frame:ClearAllPoints()
            tmeta.frame:SetPoint("CENTER", UIParent, "CENTER", nx, ny)
            self:SavePosition(tid, nx, ny)
            self:SyncBoxToFrame(tid)
            if tmeta.onMoved then tmeta.onMoved(nx, ny) end
        end
    end
end

function EM:ApplyGlobalAlpha(alpha, hideOOC)
    if self.active then return end
    for _, meta in pairs(self.elements) do
        if meta.frame and not meta.ignoreGlobalAlpha then
            local fr = meta.frame
            if hideOOC then
                fr:SetAlpha(0)
            else
                fr:SetAlpha(alpha)
            end
        end
    end
end

function EM:SetActive(active)
    if active and InCombatLockdown() then
        HUD:Print("Edit mode cannot be opened in combat.")
        return
    end
    EnsureOverlayUI()
    self.active = active and true or false
    if self.active then
        self.gridFrame:Show()
        self.toolbar:Show()
        self.toolbar:EnableKeyboard(true)
        if self.toolbar.SetPropagateKeyboardInput then
            pcall(self.toolbar.SetPropagateKeyboardInput, self.toolbar, true)
        end
        self.toolbar:SetScript("OnKeyDown", function(_, key)
            local step = (IsShiftKeyDown and IsShiftKeyDown()) and 8 or 1
            if key == "UP" then EM:NudgeSelected(0, step)
            elseif key == "DOWN" then EM:NudgeSelected(0, -step)
            elseif key == "LEFT" then EM:NudgeSelected(-step, 0)
            elseif key == "RIGHT" then EM:NudgeSelected(step, 0)
            end
        end)
        self:RefreshToolbar()
        for id, meta in pairs(self.elements) do
            local showEl = (not meta.shouldShowInEdit) or (meta.shouldShowInEdit() == true)
            if showEl then
                if meta.frame then meta.frame:SetAlpha(1.0) end
                if meta.onEditToggle then meta.onEditToggle(true) end
                self:SyncBoxToFrame(id)
                meta.box:Show()
            else
                meta.box:Hide()
            end
        end
        HUD:WakeUpdate()
        HUD:UpdateVisibilityAndAlpha()
    else
        self.selectedId = nil
        self.gridFrame:Hide()
        self.toolbar:EnableKeyboard(false)
        self.toolbar:Hide()
        for _, meta in pairs(self.elements) do
            meta.box:Hide()
            if meta.onEditToggle then meta.onEditToggle(false) end
        end
        HUD:UpdateVisibilityAndAlpha()
        HUD:CheckIdleState()
    end
end

function EM:Toggle()
    self:SetActive(not self.active)
end

-- Auto-close Edit mode if combat begins
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:SetScript("OnEvent", function()
    if EM.active then
        EM:SetActive(false)
        HUD:Print("Edit mode closed (entered combat).")
    end
end)
