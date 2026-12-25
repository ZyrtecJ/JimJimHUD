-- JimJimHUD: Standalone 10-Style Main-Hand Swing Timer Bar (Haste-Aware via PLAYER_SWING)
local ADDON_NAME, HUD = ...
local C = HUD.Compat

HUD.SwingTimer = {}
local ST = HUD.SwingTimer

ST.STYLES = {
    { id = "classic",   name = "Classic",   bar = { 0.90, 0.72, 0.24 }, spark = { 1.00, 0.94, 0.72 }, bg = 0.76, h = 14, border = { 0.56, 0.48, 0.30, 0.85 } },
    { id = "thin",      name = "Thin line", bar = { 0.92, 0.94, 0.98 }, spark = { 1.00, 1.00, 1.00 }, bg = 0.62, h = 5,  border = { 0.35, 0.36, 0.40, 0.55 } },
    { id = "holy",      name = "Holy light",bar = { 1.00, 0.88, 0.38 }, spark = { 1.00, 0.98, 0.84 }, bg = 0.70, h = 11, border = { 0.92, 0.76, 0.28, 0.82 } },
    { id = "ember",     name = "Ember",     bar = { 0.98, 0.40, 0.14 }, spark = { 1.00, 0.86, 0.46 }, bg = 0.78, h = 12, border = { 0.82, 0.28, 0.12, 0.85 } },
    { id = "frost",     name = "Frost",     bar = { 0.34, 0.76, 1.00 }, spark = { 0.86, 0.97, 1.00 }, bg = 0.74, h = 12, border = { 0.28, 0.62, 0.92, 0.82 } },
    { id = "arcane",    name = "Arcane",    bar = { 0.70, 0.38, 0.98 }, spark = { 0.95, 0.82, 1.00 }, bg = 0.76, h = 12, border = { 0.62, 0.32, 0.90, 0.85 } },
    { id = "chunky",    name = "Chunky",    bar = { 1.00, 0.78, 0.18 }, spark = { 1.00, 0.95, 0.70 }, bg = 0.84, h = 18, border = { 0.20, 0.18, 0.14, 0.95 } },
    { id = "slim_gold", name = "Slim gold", bar = { 0.96, 0.80, 0.30 }, spark = { 1.00, 0.96, 0.76 }, bg = 0.70, h = 7,  border = { 0.78, 0.64, 0.24, 0.78 } },
    { id = "fel",       name = "Fel",       bar = { 0.32, 0.92, 0.28 }, spark = { 0.86, 1.00, 0.78 }, bg = 0.78, h = 11, border = { 0.24, 0.70, 0.22, 0.85 } },
    { id = "shadow",    name = "Shadow",    bar = { 0.56, 0.30, 0.78 }, spark = { 0.86, 0.72, 1.00 }, bg = 0.86, h = 11, border = { 0.28, 0.18, 0.38, 0.90 } },
}

local function GetStyleDef(id)
    for _, s in ipairs(ST.STYLES) do
        if s.id == id then return s end
    end
    return ST.STYLES[3] -- Holy light default
end

local function GetDB()
    if not JimJimHUDDB then return {} end
    if type(JimJimHUDDB.swingTimer) ~= "table" then
        JimJimHUDDB.swingTimer = {
            enabled = true,
            style = "holy",
            direction = "HORIZONTAL",
            showTime = true,
            onlyInCombat = false,
            lengthPct = 100,
            thicknessPct = 100,
        }
    end
    return JimJimHUDDB.swingTimer
end

ST.swingStart = 0
ST.swingEnd = 0
ST.swingDur = 2.6
ST.lastSwingTime = 0
ST.preview = false
ST.editShown = false

function ST:Init()
    local f = CreateFrame("Frame", "JimJimHUDSwingTimer", UIParent, C.BACKDROP_TEMPLATE)
    f:SetSize(210, 14)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, -185)
    f:SetFrameStrata("LOW")
    f:SetClampedToScreen(true)
    f:Hide()

    local bar = CreateFrame("StatusBar", nil, f)
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("BOTTOMRIGHT", -1, 1)
    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    f.bar = bar

    local spark = bar:CreateTexture(nil, "OVERLAY")
    spark:SetTexture(HUD.MEDIA_PATH .. "SleekSpark")
    spark:SetBlendMode("ADD")
    spark:SetSize(22, 26)
    f.spark = spark

    local timeText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    timeText:SetPoint("CENTER", f, "CENTER", 0, 0)
    timeText:SetShadowOffset(1, -1)
    timeText:SetShadowColor(0, 0, 0, 0.95)
    f.timeText = timeText

    self.frame = f

    -- Event listener driven strictly by server-authoritative PLAYER_SWING + 40% parry haste
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_SWING")
    ev:RegisterUnitEvent("UNIT_ATTACK_SPEED", "player")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_COMBAT", "player")
    ev:SetScript("OnEvent", function(_, event, arg1, arg2)
        if event == "UNIT_COMBAT" then
            -- Backport from ForeverWarriorHUD: Classic/Forever 40% parry haste (clamped to 20% remaining)
            if arg1 == "player" and not C.IsSecret(arg2) and arg2 == "PARRY" then
                local now = GetTime()
                if ST.swingEnd > now and ST.swingDur > 0.25 then
                    local rem = ST.swingEnd - now
                    local floorRem = ST.swingDur * 0.20
                    if rem > floorRem then
                        local newRem = math.max(floorRem, rem - ST.swingDur * 0.40)
                        ST.swingEnd = now + newRem
                        ST.swingStart = ST.swingEnd - ST.swingDur
                    end
                end
            end
        elseif event == "UNIT_ATTACK_SPEED" then
            if UnitAttackSpeed then
                local ok, spd = pcall(UnitAttackSpeed, "player")
                spd = ok and C.SafeNumber(spd) or nil
                if spd and spd > 0.35 then ST.swingDur = spd end
            end
        elseif event == "PLAYER_SWING" then
            local mhType = (Enum and Enum.PlayerSwingType and Enum.PlayerSwingType.MainHand) or 0
            if not C.IsSecret(arg2) and (arg2 == nil or arg2 == mhType) then
                local dur = C.SafeNumber(arg1)
                if dur and dur > 0.25 then
                    ST.swingDur = dur
                elseif UnitAttackSpeed then
                    local ok, spd = pcall(UnitAttackSpeed, "player")
                    spd = ok and C.SafeNumber(spd) or nil
                    if spd and spd > 0.35 then ST.swingDur = spd end
                end
                local now = GetTime()
                ST.swingStart = now
                ST.swingEnd = now + ST.swingDur
                ST.lastSwingTime = now
                HUD:WakeUpdate()
            end
        end
    end)
    self.eventFrame = ev

    self:ApplyStyle()
    if HUD.EditMode then
        HUD.EditMode:RegisterElement("swingTimer", {
            frame = f,
            label = "Swing timer",
            group = nil,
            getDefaultPos = function() return 0, -185 end,
            settingsTab = "swing",
            shouldShowInEdit = function()
                return not (HUD.activeModule and HUD.activeModule.capabilities and HUD.activeModule.capabilities.usesSwingTimer == false)
            end,
            onEditToggle = function(active)
                ST.editShown = active
                if active then
                    ST:ApplyStyle()
                    f:Show()
                else
                    ST:RefreshVisibility()
                end
            end,
            onWheelScale = function(delta)
                local db = GetDB()
                db.lengthPct = math.max(50, math.min(250, (db.lengthPct or 100) + (delta > 0 and 10 or -10)))
                ST:ApplyStyle()
            end,
        })
    end
end

function ST:ApplyStyle()
    if not self.frame then return end
    local db = GetDB()
    local st = GetStyleDef(db.style)
    local isVert = (db.direction == "VERTICAL")
    local len = math.floor(210 * ((db.lengthPct or 100) / 100) + 0.5)
    local thick = math.max(4, math.floor(st.h * ((db.thicknessPct or 100) / 100) + 0.5))

    if isVert then
        self.frame:SetSize(thick + 2, len + 2)
        self.frame.bar:SetOrientation("VERTICAL")
        self.frame.spark:SetSize(thick * 2.4, 18)
    else
        self.frame:SetSize(len + 2, thick + 2)
        self.frame.bar:SetOrientation("HORIZONTAL")
        self.frame.spark:SetSize(18, thick * 2.4)
    end

    if self.frame.SetBackdrop then
        self.frame:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        self.frame:SetBackdropColor(0.04, 0.04, 0.06, st.bg)
        self.frame:SetBackdropBorderColor(st.border[1], st.border[2], st.border[3], st.border[4])
    end

    self.frame.bar:SetStatusBarColor(st.bar[1], st.bar[2], st.bar[3], 0.96)
    self.frame.spark:SetVertexColor(st.spark[1], st.spark[2], st.spark[3], 0.95)
    self.frame.timeText:SetShown(db.showTime ~= false)
    self.frame.timeText:ClearAllPoints()
    if thick >= 11 and not isVert then
        self.frame.timeText:SetPoint("RIGHT", self.frame, "RIGHT", -5, 0)
    else
        self.frame.timeText:SetPoint("TOP", self.frame, "BOTTOM", 0, -2)
    end

    self:RefreshVisibility()
end

local function ClassUsesSwing()
    return not (HUD.activeModule and HUD.activeModule.capabilities and HUD.activeModule.capabilities.usesSwingTimer == false)
end

function ST:IsEnabled()
    local db = GetDB()
    return db.enabled == true and ClassUsesSwing()
end

function ST:IsActive()
    if not self.frame then return false end
    if self.preview or self.editShown then return true end
    if not self:IsEnabled() then return false end
    local now = GetTime()
    return (self.swingEnd > now) or (self.lastSwingTime > 0 and (now - self.lastSwingTime) < 1.5)
end

function ST:SetPreview(enabled)
    self.preview = enabled and true or false
    if self.preview then
        self:ApplyStyle()
        self.frame:Show()
        HUD:WakeUpdate()
    else
        self:RefreshVisibility()
        HUD:CheckIdleState()
    end
end

function ST:RefreshVisibility()
    if not self.frame then return end
    local db = GetDB()
    if self.preview or self.editShown then
        self.frame:Show()
        return
    end
    if not db.enabled or not ClassUsesSwing() then
        self.frame:Hide()
        return
    end
    if db.onlyInCombat and not HUD.inCombat then
        self.frame:Hide()
        return
    end
    if not self:IsActive() then
        self.frame:Hide()
    end
end

function ST:Update(now)
    if not self.frame then return end
    local db = GetDB()
    if self.preview then
        local dur = 2.6
        local pct = (now % dur) / dur
        self.frame:Show()
        self.frame.bar:SetValue(pct)
        self.frame.timeText:SetText(string.format("%.1f", dur * (1 - pct)))
        self:PositionSpark(pct, db.direction == "VERTICAL")
        return
    end

    if self.editShown then
        self.frame:Show()
        self.frame.bar:SetValue(0.62)
        self.frame.timeText:SetText("1.0")
        self:PositionSpark(0.62, db.direction == "VERTICAL")
        return
    end

    if not db.enabled or not ClassUsesSwing() or (db.onlyInCombat and not HUD.inCombat) then
        self.frame:Hide()
        return
    end

    if self.swingEnd > now and self.swingDur > 0.05 then
        local pct = math.min(1, math.max(0, (now - self.swingStart) / self.swingDur))
        local rem = math.max(0, self.swingEnd - now)
        self.frame:Show()
        self.frame.bar:SetValue(pct)
        if db.showTime ~= false then
            self.frame.timeText:SetText(string.format("%.1f", rem))
        end
        self:PositionSpark(pct, db.direction == "VERTICAL")
    elseif self.lastSwingTime > 0 and (now - self.lastSwingTime) < 1.5 then
        self.frame:Show()
        self.frame.bar:SetValue(1.0)
        if db.showTime ~= false then
            self.frame.timeText:SetText("")
        end
        self.frame.spark:Hide()
    else
        self.frame:Hide()
    end
end

function ST:PositionSpark(pct, isVert)
    local bar = self.frame.bar
    self.frame.spark:ClearAllPoints()
    if isVert then
        local h = bar:GetHeight() or 200
        self.frame.spark:SetPoint("CENTER", bar, "BOTTOM", 0, h * pct)
    else
        local w = bar:GetWidth() or 200
        self.frame.spark:SetPoint("CENTER", bar, "LEFT", w * pct, 0)
    end
    self.frame.spark:SetShown(pct > 0.02 and pct < 0.99)
end

function ST:PrintStatus()
    local db = GetDB()
    HUD:Print(string.format("Swing Timer: Enabled=%s Style=%s Dir=%s Preview=%s Dur=%.2fs",
        tostring(db.enabled), tostring(db.style), tostring(db.direction), tostring(self.preview), self.swingDur))
end
