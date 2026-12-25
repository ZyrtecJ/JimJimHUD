-- JimJimHUD: Interactive Clickable Circular Secure Medallions & Flyout Pickers
local ADDON_NAME, HUD = ...
local C = HUD.Compat

HUD.SecureButtons = {}
local SB = HUD.SecureButtons

-- Queue secure attribute updates made during combat and flush automatically on PLAYER_REGEN_ENABLED
local pendingUpdates = {}
local regenFrame = CreateFrame("Frame")
regenFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
regenFrame:SetScript("OnEvent", function()
    for btn, spec in pairs(pendingUpdates) do
        pendingUpdates[btn] = nil
        if spec.kind == "spell" then
            btn:SetAttribute("type1", "spell")
            btn:SetAttribute("spell1", spec.value)
            btn:SetAttribute("macrotext1", nil)
        elseif spec.kind == "macro" then
            btn:SetAttribute("type1", "macro")
            btn:SetAttribute("macrotext1", spec.value)
            btn:SetAttribute("spell1", nil)
        elseif spec.kind == "clear" then
            btn:SetAttribute("type1", nil)
            btn:SetAttribute("spell1", nil)
            btn:SetAttribute("macrotext1", nil)
        end
    end
end)

local function QueueOrApplySecure(btn, kind, value)
    if InCombatLockdown() then
        pendingUpdates[btn] = { kind = kind, value = value }
        return false
    end
    pendingUpdates[btn] = nil
    if kind == "spell" then
        btn:SetAttribute("type1", "spell")
        btn:SetAttribute("spell1", value)
        btn:SetAttribute("macrotext1", nil)
    elseif kind == "macro" then
        btn:SetAttribute("type1", "macro")
        btn:SetAttribute("macrotext1", value)
        btn:SetAttribute("spell1", nil)
    else
        btn:SetAttribute("type1", nil)
        btn:SetAttribute("spell1", nil)
        btn:SetAttribute("macrotext1", nil)
    end
    return true
end

-- Respect WoW Forever's ActionButtonUseKeyDown CVar so clicks fire reliably
local function ConfigureClickRegistration(btn)
    local useDown = false
    if GetCVarBool then
        local ok, val = pcall(GetCVarBool, "ActionButtonUseKeyDown")
        if ok and val then useDown = true end
    end
    if useDown then
        btn:RegisterForClicks("LeftButtonDown", "RightButtonUp")
    else
        btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    end
end

-- Create a sleek circular clickable medallion with bevel ring, icon mask, glow, cooldown swipe, badge, and label
-- Optional ringTexture lets each class supply its own ornate bezel (e.g. Paladin sunburst, Warrior spiked iron)
function SB:CreateMedallion(parent, name, size, ringColor, ringTexture)
    size = size or 38
    ringColor = ringColor or { 0.92, 0.76, 0.34 }

    local btn = CreateFrame("Button", name, parent, "SecureActionButtonTemplate")
    btn:SetSize(size, size)
    btn:SetFrameLevel((parent:GetFrameLevel() or 2) + 5)
    ConfigureClickRegistration(btn)

    -- Soft radial halo behind medallion (for active / proc / warning pulse)
    local glow = btn:CreateTexture(nil, "BACKGROUND", nil, -1)
    glow:SetTexture(HUD.MEDIA_PATH .. "RingGlow")
    glow:SetBlendMode("ADD")
    glow:SetPoint("CENTER")
    glow:SetSize(size * 1.56, size * 1.56)
    glow:SetAlpha(0)
    btn.glow = glow

    -- Dark circular backing disc
    local bg = btn:CreateTexture(nil, "BACKGROUND", nil, 0)
    bg:SetTexture(HUD.MEDIA_PATH .. "GemPip")
    bg:SetPoint("CENTER")
    bg:SetSize(size * 0.92, size * 0.92)
    bg:SetVertexColor(0.06, 0.06, 0.08, 0.95)
    btn.bg = bg

    -- Spell icon cropped into a circle via portrait alpha mask (with graceful fallback)
    local icon = btn:CreateTexture(nil, "ARTWORK", nil, 0)
    icon:SetPoint("CENTER")
    icon:SetSize(size * 0.80, size * 0.80)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    if btn.CreateMaskTexture then
        local okM, mask = pcall(btn.CreateMaskTexture, btn)
        if okM and mask then
            mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            mask:SetPoint("CENTER")
            mask:SetSize(size * 0.78, size * 0.78)
            icon:AddMaskTexture(mask)
            btn.iconMask = mask
        end
    end
    btn.icon = icon

    -- Native Cooldown swipe frame
    local cd = CreateFrame("Cooldown", name and (name .. "CD") or nil, btn, "CooldownFrameTemplate")
    cd:SetPoint("CENTER")
    cd:SetSize(size * 0.78, size * 0.78)
    cd:SetDrawEdge(false)
    cd:SetDrawBling(false)
    if cd.SetSwipeTexture then
        pcall(cd.SetSwipeTexture, cd, "Interface\\CharacterFrame\\TempPortraitAlphaMask")
    end
    cd:SetSwipeColor(0, 0, 0, 0.72)
    cd:SetHideCountdownNumbers(true) -- we draw our own sharp centered text
    btn.cooldown = cd

    -- Metallic circular frame ring tinted to class theme color
    local ring = btn:CreateTexture(nil, "OVERLAY", nil, 2)
    ring:SetTexture(ringTexture or (HUD.MEDIA_PATH .. "RingFrame"))
    ring:SetPoint("CENTER")
    local ringScale = ringTexture and 1.18 or 1.06
    ring:SetSize(size * ringScale, size * ringScale)
    ring:SetVertexColor(ringColor[1], ringColor[2], ringColor[3], 1.0)
    btn.ring = ring
    btn.defaultRingColor = { ringColor[1], ringColor[2], ringColor[3] }

    -- Hover highlight ring
    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(HUD.MEDIA_PATH .. "RingGlow")
    hl:SetBlendMode("ADD")
    hl:SetPoint("CENTER")
    hl:SetSize(size * 1.24, size * 1.24)
    hl:SetVertexColor(1.0, 0.96, 0.80, 0.55)

    -- Centered cooldown countdown text
    local cdText = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cdText:SetPoint("CENTER", 0, 0)
    cdText:SetFont(cdText:GetFont(), math.max(10, math.floor(size * 0.30)), "OUTLINE")
    cdText:SetTextColor(1, 1, 1, 1)
    btn.cdText = cdText

    -- Top-right badge / stack count (e.g., stacks or "!")
    local badgeText = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    badgeText:SetPoint("TOPRIGHT", 3, 3)
    badgeText:SetFont(badgeText:GetFont(), math.max(9, math.floor(size * 0.26)), "OUTLINE")
    badgeText:SetTextColor(1.0, 0.90, 0.45, 1)
    btn.badgeText = badgeText

    -- Bottom label (e.g., timer, target name, "TAUNT")
    local labelText = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    labelText:SetPoint("TOP", btn, "BOTTOM", 0, -2)
    labelText:SetFont(labelText:GetFont(), math.max(9, math.floor(size * 0.23)), "OUTLINE")
    labelText:SetTextColor(1.0, 0.95, 0.82, 0.95)
    btn.labelText = labelText

    -- State fields
    btn.spellName = nil
    btn.spellID = nil
    btn.tooltipTitle = nil
    btn.tooltipHint = nil
    btn.rightClickCallback = nil
    btn.pulseEnabled = false
    btn.pulseColor = { ringColor[1], ringColor[2], ringColor[3] }
    btn.pulsePhase = 0

    function btn:SetIcon(tex)
        local target = tex or 134400
        if self.currentIcon == target then return end
        self.currentIcon = target
        self.icon:SetTexture(target)
        self.icon:Show()
    end

    function btn:SetDesaturated(desat, alpha)
        self.icon:SetDesaturated(desat and true or false)
        self.icon:SetAlpha(alpha or (desat and 0.48 or 1.0))
    end

    function btn:SetRingColor(r, g, b, a)
        self.ring:SetVertexColor(r, g, b, a or 1.0)
    end

    function btn:ResetRingColor()
        local c = self.defaultRingColor
        self.ring:SetVertexColor(c[1], c[2], c[3], 1.0)
    end

    function btn:SetPulse(enabled, r, g, b)
        self.pulseEnabled = enabled and true or false
        if r and g and b then
            self.pulseColor = { r, g, b }
        end
        if not self.pulseEnabled then
            self.glow:SetAlpha(0)
        end
    end

    function btn:UpdateAnimation(elapsed)
        if not self.pulseEnabled then return end
        self.pulsePhase = self.pulsePhase + elapsed * 5.8
        local w = 0.5 + 0.5 * math.sin(self.pulsePhase)
        self.glow:SetVertexColor(self.pulseColor[1], self.pulseColor[2], self.pulseColor[3])
        self.glow:SetAlpha(0.32 + 0.62 * w)
    end

    function btn:SetSpellAction(spellName, spellID, rightClickCallback)
        self.rightClickCallback = rightClickCallback
        if self.spellName == spellName and self.spellID == spellID then
            return
        end
        self.spellName = spellName
        self.spellID = spellID
        if spellName and spellName ~= "" then
            QueueOrApplySecure(self, "spell", spellName)
        else
            QueueOrApplySecure(self, "clear", nil)
        end
    end

    function btn:SetMacroAction(macroText, displayName, spellID, rightClickCallback)
        self.rightClickCallback = rightClickCallback
        self.spellName = displayName
        self.spellID = spellID
        if macroText and macroText ~= "" then
            QueueOrApplySecure(self, "macro", macroText)
        else
            QueueOrApplySecure(self, "clear", nil)
        end
    end

    -- Safe right-click picker flyout via PostClick (never taints left-click secure spell cast)
    btn:SetScript("PostClick", function(self, button)
        if button == "RightButton" and self.rightClickCallback then
            if InCombatLockdown() then
                HUD:Print("Spell picker is disabled in combat.")
                return
            end
            self.rightClickCallback(self)
        end
    end)

    btn:SetScript("OnEnter", function(self)
        if JimJimHUDDB and JimJimHUDDB.showIconTooltips == false then return end
        if HUD.EditMode and HUD.EditMode:IsActive() then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local shown = false
        if self.spellID then
            local ok = pcall(GameTooltip.SetSpellByID, GameTooltip, self.spellID)
            if ok and GameTooltip:NumLines() > 0 then
                shown = true
            end
        end
        if not shown then
            GameTooltip:SetText(self.tooltipTitle or self.spellName or "Unassigned", 1, 0.85, 0.35)
        end
        if self.tooltipHint then
            GameTooltip:AddLine(self.tooltipHint, 0.72, 0.78, 0.88, true)
        end
        GameTooltip:Show()
    end)

    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    return btn
end

-- Reusable Blizzard-styled picker flyout (for choosing known Seals / Auras / Blessings)
function SB:CreatePickerFlyout(name)
    local flyout = CreateFrame("Frame", name, UIParent, C.BACKDROP_TEMPLATE)
    flyout:SetFrameStrata("DIALOG")
    flyout:SetClampedToScreen(true)
    flyout:Hide()
    table.insert(UISpecialFrames, name)
    C.ApplyBlizzardBackdrop(flyout, 0.96, { 0.88, 0.72, 0.34, 1.0 }, false)

    local title = flyout:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetTextColor(1.0, 0.86, 0.42)
    flyout.title = title

    local divider = flyout:CreateTexture(nil, "ARTWORK")
    divider:SetPoint("TOPLEFT", 10, -25)
    divider:SetPoint("TOPRIGHT", -10, -25)
    divider:SetHeight(1)
    divider:SetColorTexture(0.75, 0.62, 0.32, 0.45)

    flyout.rows = {}

    function flyout:Open(anchorBtn, headerText, entries, activeName, onSelect)
        if self:IsShown() and self.anchorBtn == anchorBtn and self.activeHeader == headerText then
            self:Hide()
            return
        end
        self.anchorBtn = anchorBtn
        self.activeHeader = headerText
        self.title:SetText(headerText)

        for _, row in ipairs(self.rows) do
            row:Hide()
        end

        local rowH = 24
        local width = 224
        local y = -30

        if #entries == 0 then
            local row = self.rows[1]
            if not row then
                row = CreateFrame("Button", nil, self)
                row.icon = row:CreateTexture(nil, "ARTWORK")
                row.icon:SetSize(18, 18)
                row.icon:SetPoint("LEFT", 4, 0)
                row.label = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
                row.label:SetPoint("LEFT", 6, 0)
                row.sel = row:CreateTexture(nil, "BACKGROUND")
                row.sel:SetAllPoints()
                row.hl = row:CreateTexture(nil, "HIGHLIGHT")
                row.hl:SetAllPoints()
                row.hl:SetColorTexture(1, 0.85, 0.4, 0.14)
                self.rows[1] = row
            end
            row:SetSize(width - 16, rowH)
            row:SetPoint("TOPLEFT", 8, y)
            row.icon:Hide()
            row.sel:Hide()
            row.label:SetText("No known spells in this group yet.")
            row:SetScript("OnClick", nil)
            row:Show()
            y = y - rowH
        else
            for idx, item in ipairs(entries) do
                local row = self.rows[idx]
                if not row then
                    row = CreateFrame("Button", nil, self)
                    row.sel = row:CreateTexture(nil, "BACKGROUND")
                    row.sel:SetAllPoints()
                    row.sel:SetColorTexture(1.0, 0.82, 0.30, 0.18)

                    row.hl = row:CreateTexture(nil, "HIGHLIGHT")
                    row.hl:SetAllPoints()
                    row.hl:SetColorTexture(1.0, 0.88, 0.50, 0.16)

                    row.icon = row:CreateTexture(nil, "ARTWORK")
                    row.icon:SetSize(18, 18)
                    row.icon:SetPoint("LEFT", 4, 0)
                    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

                    row.swatch = row:CreateTexture(nil, "OVERLAY")
                    row.swatch:SetSize(4, 16)
                    row.swatch:SetPoint("LEFT", 0, 0)

                    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    row.label:SetPoint("LEFT", row.icon, "RIGHT", 7, 0)
                    row.label:SetJustifyH("LEFT")

                    row.check = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                    row.check:SetPoint("RIGHT", -6, 0)
                    row.check:SetTextColor(1.0, 0.86, 0.32)

                    self.rows[idx] = row
                end

                row:SetSize(width - 16, rowH)
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", 8, y)
                row.icon:Show()
                row.icon:SetTexture(item.icon or 134400)
                if item.color then
                    row.swatch:SetColorTexture(item.color[1], item.color[2], item.color[3], 1)
                    row.swatch:Show()
                else
                    row.swatch:Hide()
                end
                row.label:SetText(item.name)
                if activeName and activeName == item.name then
                    row.sel:Show()
                    row.check:SetText("Active")
                else
                    row.sel:Hide()
                    row.check:SetText("")
                end
                row:SetScript("OnClick", function()
                    if onSelect then
                        onSelect(item)
                    end
                    self:Hide()
                end)
                row:Show()
                y = y - rowH
            end
        end

        self:SetSize(width, math.abs(y) + 10)
        self:ClearAllPoints()
        self:SetPoint("BOTTOMLEFT", anchorBtn, "TOPLEFT", 0, 6)
        self:Show()
    end

    return flyout
end
