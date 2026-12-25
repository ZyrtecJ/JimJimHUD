-- JimJimHUD: Curved Character-Sized Arc Renderer & Pluggable Visual Style Registry
local ADDON_NAME, HUD = ...

HUD.MEDIA_PATH = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\"
HUD.Styles = {}
HUD.StyleOrder = {}

function HUD.RegisterStyle(id, meta)
    if not HUD.Styles[id] then
        table.insert(HUD.StyleOrder, id)
    end
    HUD.Styles[id] = meta
end

function HUD.GetStyle(id)
    id = id or (JimJimHUDDB and JimJimHUDDB.style) or "curved_arcs"
    return HUD.Styles[id] or HUD.Styles["curved_arcs"]
end

-- Register default style (extensible for future styles like "compact_bars" or "minimal_rings")
HUD.RegisterStyle("curved_arcs", {
    id = "curved_arcs",
    name = "Curved Character Arcs",
    description = "Graceful curved arcs hugging both sides of your character with circular clickable medallions.",
})

HUD.ArcEngine = {}
local AE = HUD.ArcEngine

local function Clamp01(v)
    if not v then return 0 end
    if v < 0 then return 0 end
    if v > 1 then return 1 end
    return v
end

local function Lerp(a, b, t)
    return a + (b - a) * t
end

-- Create a smooth curved arc built from tangent-aligned ArcSegment.tga capsules
-- + subtle rim trim + matching outer Gaussian glow bloom.
-- Guarantees pixel-perfect alignment at ANY radius, thickness, or scale!
function AE:CreateCurvedArc(parent, config)
    config = config or {}
    local side = (config.side == "RIGHT") and "RIGHT" or "LEFT"
    local numSegs = config.segments or 64
    local radius = config.radius or 155
    local thickness = config.thickness or 18
    local fillDir = config.fillDirection or "BOTTOM_TO_TOP"
    local showBackdrop = (config.showBackdrop ~= false)
    local showSpark = (config.showSpark ~= false)

    -- Default angle span: Left side runs 138 (top-left) .. 222 (bottom-left)
    -- Right side runs 42 (top-right) .. -42 (bottom-right)
    local topDeg, botDeg
    if side == "LEFT" then
        topDeg = config.topDeg or 138
        botDeg = config.botDeg or 222
    else
        topDeg = config.topDeg or 42
        botDeg = config.botDeg or -42
    end

    local arc = CreateFrame("Frame", config.name, parent)
    arc:SetAllPoints(parent)

    arc.side = side
    arc.radius = radius
    arc.thickness = thickness
    arc.topDeg = topDeg
    arc.botDeg = botDeg
    arc.numSegs = numSegs
    arc.fillDir = fillDir
    arc.showBackdrop = showBackdrop
    arc.showSpark = showSpark
    arc.value = 0
    arc.fillColor = config.fillColor or { 1.0, 0.82, 0.30 }
    arc.fillColorEnd = config.fillColorEnd or nil
    arc.trackColor = config.trackColor or { 0.06, 0.06, 0.09, 0.78 }
    arc.trimColor = config.trimColor or { 0.78, 0.65, 0.34, 0.55 }
    arc.pulseEnabled = false
    arc.pulseColor = { 1.0, 0.82, 0.30 }
    arc.pulsePhase = 0
    arc.alphaMult = 1.0

    -- Outer soft bloom texture (pre-rendered feathered arc glow, dynamically scaled to radius)
    local glowTex = arc:CreateTexture(nil, "BACKGROUND", nil, -2)
    glowTex:SetTexture(HUD.MEDIA_PATH .. (side == "LEFT" and "ArcGlowLeft" or "ArcGlowRight"))
    glowTex:SetBlendMode("ADD")
    glowTex:SetAlpha(0)
    arc.glowTex = glowTex

    -- Track base segments + rim trim segments + fill segments
    arc.trackSegs = {}
    arc.trimOuterSegs = {}
    arc.trimInnerSegs = {}
    arc.fillSegs = {}

    for i = 1, numSegs do
        if showBackdrop then
            local tSeg = arc:CreateTexture(nil, "BACKGROUND", nil, 0)
            tSeg:SetTexture(HUD.MEDIA_PATH .. "ArcSegment")
            tSeg:SetVertexColor(arc.trackColor[1], arc.trackColor[2], arc.trackColor[3], arc.trackColor[4] or 0.78)
            arc.trackSegs[i] = tSeg

            local oTrim = arc:CreateTexture(nil, "BORDER", nil, -1)
            oTrim:SetTexture(HUD.MEDIA_PATH .. "ArcSegment")
            oTrim:SetVertexColor(arc.trimColor[1], arc.trimColor[2], arc.trimColor[3], arc.trimColor[4] or 0.55)
            arc.trimOuterSegs[i] = oTrim

            local iTrim = arc:CreateTexture(nil, "BORDER", nil, -1)
            iTrim:SetTexture(HUD.MEDIA_PATH .. "ArcSegment")
            iTrim:SetVertexColor(arc.trimColor[1], arc.trimColor[2], arc.trimColor[3], (arc.trimColor[4] or 0.55) * 0.75)
            arc.trimInnerSegs[i] = iTrim
        end

        local fSeg = arc:CreateTexture(nil, "ARTWORK", nil, 1)
        fSeg:SetTexture(HUD.MEDIA_PATH .. "ArcSegment")
        fSeg:SetAlpha(0)
        arc.fillSegs[i] = fSeg
    end

    -- Leading edge spark
    if showSpark then
        local sp = arc:CreateTexture(nil, "OVERLAY", nil, 3)
        sp:SetTexture(HUD.MEDIA_PATH .. "SparkGlow")
        sp:SetBlendMode("ADD")
        sp:SetAlpha(0)
        arc.spark = sp
    end

    -- Optional value/label font strings
    local labelText = arc:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    labelText:SetTextColor(1.0, 0.94, 0.78, 0.95)
    labelText:SetShadowOffset(1, -1)
    labelText:SetShadowColor(0, 0, 0, 0.95)
    arc.labelText = labelText

    local valueText = arc:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    valueText:SetTextColor(1, 1, 1, 1)
    valueText:SetShadowOffset(1, -1)
    valueText:SetShadowColor(0, 0, 0, 0.95)
    arc.valueText = valueText

    -- Inner pip sockets list (optional, created via CreatePipArc)
    arc.pips = nil

    -- Helper: angle (radians) for normalized parameter t in [0..1] along fill direction
    local function AngleForT(t)
        local deg
        if fillDir == "TOP_TO_BOTTOM" then
            deg = Lerp(topDeg, botDeg, t)
        else
            deg = Lerp(botDeg, topDeg, t)
        end
        return math.rad(deg), deg
    end
    arc.AngleForT = AngleForT

    -- Taper curve so arcs have sleek cathedral-style pointed tips while staying wide across the body
    local function TaperForT(t)
        local distFromCenter = math.abs(t - 0.5) * 2.0 -- 0 at center, 1 at ends
        return 0.46 + 0.54 * math.pow(math.max(0, 1.0 - math.pow(distFromCenter, 2.6)), 0.45)
    end

    -- Position all textures cleanly for current radius & thickness
    function arc:SetGeometry(newRadius, newThickness)
        self.radius = newRadius or self.radius
        self.thickness = newThickness or self.thickness
        local R = self.radius
        local isThin = (not JimJimHUDDB or JimJimHUDDB.arcStyle ~= "thick")
        local th = (isThin and (self.thickness or 18) >= 10) and 6.5 or self.thickness
        local trackBaseA = isThin and 0.34 or (self.trackColor[4] or 0.78)
        local trimBaseA = isThin and 0.78 or (self.trimColor[4] or 0.55)
        local spanRad = math.abs(math.rad(self.topDeg - self.botDeg))
        local arcLen = R * spanRad
        local segLen = (arcLen / self.numSegs) * 3.45 -- generous overlap for seamless liquid-smooth curve

        -- Scale outer bloom texture to match current radius (256x512 authored at R=205/256 width)
        if self.glowTex then
            local scaleFactor = R / 205.0
            local gw = 256 * scaleFactor
            local gh = 512 * scaleFactor
            self.glowTex:SetSize(gw, gh)
            self.glowTex:ClearAllPoints()
            if self.side == "LEFT" then
                -- Arc center in ArcGlowLeft.tga is at x=262 (6px past right edge)
                self.glowTex:SetPoint("RIGHT", self, "CENTER", -6 * scaleFactor, 0)
            else
                self.glowTex:SetPoint("LEFT", self, "CENTER", 6 * scaleFactor, 0)
            end
        end

        for i = 1, self.numSegs do
            local t = (i - 1) / (self.numSegs - 1)
            local rad = AngleForT(t)
            local cosA = math.cos(rad)
            local sinA = math.sin(rad)
            local taper = TaperForT(t)
            local localTh = math.max(4, th * taper)

            if self.showBackdrop then
                local tSeg = self.trackSegs[i]
                tSeg:SetSize(localTh + (isThin and 3 or 6), segLen + 2)
                tSeg:ClearAllPoints()
                tSeg:SetPoint("CENTER", self, "CENTER", R * cosA, R * sinA)
                tSeg:SetRotation(rad)
                tSeg:SetVertexColor(self.trackColor[1], self.trackColor[2], self.trackColor[3], trackBaseA)

                local oR = R + (localTh + (isThin and 3 or 6)) * 0.44
                local oTrim = self.trimOuterSegs[i]
                oTrim:SetSize(isThin and 1.6 or 2.6, segLen + 1)
                oTrim:ClearAllPoints()
                oTrim:SetPoint("CENTER", self, "CENTER", oR * cosA, oR * sinA)
                oTrim:SetRotation(rad)
                oTrim:SetVertexColor(self.trimColor[1], self.trimColor[2], self.trimColor[3], trimBaseA)

                local iR = R - (localTh + (isThin and 3 or 6)) * 0.44
                local iTrim = self.trimInnerSegs[i]
                iTrim:SetSize(isThin and 1.4 or 2.0, segLen + 1)
                iTrim:ClearAllPoints()
                iTrim:SetPoint("CENTER", self, "CENTER", iR * cosA, iR * sinA)
                iTrim:SetRotation(rad)
                iTrim:SetVertexColor(self.trimColor[1], self.trimColor[2], self.trimColor[3], trimBaseA * 0.75)
            end

            local fSeg = self.fillSegs[i]
            fSeg:SetSize(localTh, segLen)
            fSeg:ClearAllPoints()
            fSeg:SetPoint("CENTER", self, "CENTER", R * cosA, R * sinA)
            fSeg:SetRotation(rad)
        end

        if self.spark then
            local spSize = math.max(22, th * 2.2)
            self.spark:SetSize(spSize, spSize)
        end

        -- Position default value/label readouts cleanly near bottom outer flank of the arc
        local sign = (self.side == "LEFT") and -1 or 1
        local botRad = math.rad(self.botDeg)
        self.valueText:ClearAllPoints()
        self.valueText:SetPoint("CENTER", self, "CENTER", (R + 12) * math.cos(botRad) + (sign * 10), (R + 12) * math.sin(botRad) - 18)

        self.labelText:ClearAllPoints()
        self.labelText:SetPoint("TOP", self.valueText, "BOTTOM", 0, -1)

        -- Reposition inner pips if present
        if self.pips then
            self:LayoutPips()
        end

        -- Reposition secret-safe native masked StatusBar if enabled
        if self.nativeBar then
            self:LayoutNativeBar()
        end

        -- Reapply current fill so spark tracks new geometry
        if not (self.nativeBar and self.nativeBar:IsShown()) then
            self:SetValue(self.value)
        end
    end

    -- Enable a C++ native vertical StatusBar clipped with an exact curved arc MaskTexture.
    -- Allows UnitPower / UnitHealth secret values in WoW Forever combat to render smoothly
    -- with ZERO Lua arithmetic or comparisons on protected numbers!
    function arc:EnableNativeStatusBar()
        if self.nativeBar then return self.nativeBar end
        local bar = CreateFrame("StatusBar", nil, self)
        bar:SetOrientation("VERTICAL")
        bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        bar:SetMinMaxValues(0, 100)
        bar:SetValue(0)
        bar:SetFrameLevel(self:GetFrameLevel() or 2)
        bar:Hide()

        local tex = bar:GetStatusBarTexture()
        local mask
        if bar.CreateMaskTexture and tex then
            local okM, m = pcall(bar.CreateMaskTexture, bar)
            if okM and m then
                m:SetTexture(HUD.MEDIA_PATH .. (self.side == "LEFT" and "ArcFillMaskLeft" or "ArcFillMaskRight"), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
                pcall(tex.AddMaskTexture, tex, m)
                mask = m
            end
        end

        self.nativeBar = bar
        self.nativeMask = mask
        self:LayoutNativeBar()
        return bar
    end

    function arc:LayoutNativeBar()
        if not self.nativeBar then return end
        local sc = self.radius / 155.0
        local offset = 105 * sc
        local spanH = 2 * self.radius * math.sin(math.rad(math.abs(self.topDeg - self.botDeg) * 0.5))
        self.nativeBar:SetSize(256 * sc, spanH)
        self.nativeBar:ClearAllPoints()
        if self.side == "LEFT" then
            self.nativeBar:SetPoint("RIGHT", self, "CENTER", -offset, 0)
        else
            self.nativeBar:SetPoint("LEFT", self, "CENTER", offset, 0)
        end
        if self.nativeMask then
            local useThin = (not JimJimHUDDB or JimJimHUDDB.arcStyle ~= "thick") and (self.thickness or 18) >= 10
            local maskName = (self.side == "LEFT")
                and (useThin and "ArcFillMaskThinLeft" or "ArcFillMaskLeft")
                or  (useThin and "ArcFillMaskThinRight" or "ArcFillMaskRight")
            self.nativeMask:SetTexture(HUD.MEDIA_PATH .. maskName, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            self.nativeMask:SetSize(256 * sc, 512 * sc)
            self.nativeMask:ClearAllPoints()
            if self.side == "LEFT" then
                self.nativeMask:SetPoint("RIGHT", self, "CENTER", -offset, 0)
            else
                self.nativeMask:SetPoint("LEFT", self, "CENTER", offset, 0)
            end
        end
    end

    function arc:SetNativeMode(enabled)
        if not self.nativeBar then return end
        if enabled then
            for i = 1, self.numSegs do
                self.fillSegs[i]:SetAlpha(0)
            end
            if self.spark then self.spark:SetAlpha(0) end
            self.nativeBar:Show()
        else
            self.nativeBar:Hide()
        end
    end

    function arc:SetNativeSecretValue(curVal, maxVal, r, g, b)
        if not self.nativeBar then self:EnableNativeStatusBar() end
        for i = 1, self.numSegs do
            self.fillSegs[i]:SetAlpha(0)
        end
        if self.spark then self.spark:SetAlpha(0) end
        self.nativeBar:SetStatusBarColor(r or self.fillColor[1], g or self.fillColor[2], b or self.fillColor[3], 0.96)
        pcall(self.nativeBar.SetMinMaxValues, self.nativeBar, 0, maxVal)
        pcall(self.nativeBar.SetValue, self.nativeBar, curVal)
        self.nativeBar:Show()
        -- Keep subtle ambient glow behind active secret-driven bar
        self.value = 0.5
    end

    function arc:SetColor(r, g, b, r2, g2, b2)
        self.fillColor = { r, g, b }
        if r2 and g2 and b2 then
            self.fillColorEnd = { r2, g2, b2 }
        else
            self.fillColorEnd = nil
        end
        self:SetValue(self.value)
    end

    function arc:SetTrackColor(r, g, b, a)
        self.trackColor = { r, g, b, a or 0.78 }
        for i = 1, self.numSegs do
            local tSeg = self.trackSegs[i]
            if tSeg then
                tSeg:SetVertexColor(r, g, b, a or 0.78)
            end
        end
    end

    function arc:SetTrimColor(r, g, b, a)
        self.trimColor = { r, g, b, a or 0.55 }
        for i = 1, self.numSegs do
            if self.trimOuterSegs[i] then
                self.trimOuterSegs[i]:SetVertexColor(r, g, b, a or 0.55)
            end
            if self.trimInnerSegs[i] then
                self.trimInnerSegs[i]:SetVertexColor(r, g, b, (a or 0.55) * 0.72)
            end
        end
    end

    function arc:SetValue(pct)
        if self.nativeBar and self.nativeBar:IsShown() then
            self.nativeBar:Hide()
        end
        pct = Clamp01(pct)
        self.value = pct

        local fc = self.fillColor
        local fe = self.fillColorEnd
        local exactIdx = pct * self.numSegs
        local fullCount = math.floor(exactIdx)
        local frac = exactIdx - fullCount

        for i = 1, self.numSegs do
            local fSeg = self.fillSegs[i]
            local segAlpha = 0
            if i <= fullCount then
                segAlpha = 0.96
            elseif i == fullCount + 1 and frac > 0.02 then
                segAlpha = frac * 0.96
            end

            if segAlpha > 0.005 then
                local t = (i - 1) / (self.numSegs - 1)
                local r, g, b = fc[1], fc[2], fc[3]
                if fe then
                    r = Lerp(fc[1], fe[1], t)
                    g = Lerp(fc[2], fe[2], t)
                    b = Lerp(fc[3], fe[3], t)
                end
                fSeg:SetVertexColor(r, g, b, 1)
                fSeg:SetAlpha(segAlpha * self.alphaMult)
            else
                fSeg:SetAlpha(0)
            end
        end

        if self.spark then
            if pct > 0.015 and pct < 0.995 then
                local rad = AngleForT(pct)
                self.spark:ClearAllPoints()
                self.spark:SetPoint("CENTER", self, "CENTER", self.radius * math.cos(rad), self.radius * math.sin(rad))
                local spR = fe and Lerp(fc[1], fe[1], pct) or fc[1]
                local spG = fe and Lerp(fc[2], fe[2], pct) or fc[2]
                local spB = fe and Lerp(fc[3], fe[3], pct) or fc[3]
                self.spark:SetVertexColor(math.min(1, spR + 0.35), math.min(1, spG + 0.35), math.min(1, spB + 0.35), 1)
                self.spark:SetAlpha(0.92 * self.alphaMult)
            else
                self.spark:SetAlpha(0)
            end
        end
    end

    function arc:SetPulse(enabled, r, g, b, intensity)
        self.pulseEnabled = enabled and true or false
        if r and g and b then
            self.pulseColor = { r, g, b }
        end
        self.pulseIntensity = intensity or 0.72
        if not self.pulseEnabled and self.glowTex then
            -- Keep a subtle soft ambient glow when arc has value
            if self.value > 0.02 then
                self.glowTex:SetVertexColor(self.fillColor[1], self.fillColor[2], self.fillColor[3])
                self.glowTex:SetAlpha(0.16 * self.alphaMult)
            else
                self.glowTex:SetAlpha(0)
            end
        end
    end

    function arc:UpdateAnimation(elapsed)
        if not self.glowTex then return end
        if self.pulseEnabled then
            self.pulsePhase = self.pulsePhase + elapsed * 5.2
            local wave = 0.5 + 0.5 * math.sin(self.pulsePhase)
            local a = (0.22 + 0.62 * wave) * (self.pulseIntensity or 0.72) * self.alphaMult
            self.glowTex:SetVertexColor(self.pulseColor[1], self.pulseColor[2], self.pulseColor[3])
            self.glowTex:SetAlpha(a)
        elseif self.value > 0.02 then
            self.glowTex:SetVertexColor(self.fillColor[1], self.fillColor[2], self.fillColor[3])
            self.glowTex:SetAlpha(0.16 * self.alphaMult)
        else
            self.glowTex:SetAlpha(0)
        end

        if self.pips then
            for _, pip in ipairs(self.pips.items) do
                if pip.pulsing then
                    pip.pulsePhase = pip.pulsePhase + elapsed * 6.5
                    local w = 0.5 + 0.5 * math.sin(pip.pulsePhase)
                    pip.glow:SetAlpha(0.45 + 0.55 * w)
                    pip.gem:SetSize(self.pips.gemSize * (1.0 + 0.14 * w), self.pips.gemSize * (1.0 + 0.14 * w))
                end
            end
        end
    end

    -- Optional concentric inner pip sockets (for Unsealed Wrath Echoes / Holy Shield Charges)
    function arc:CreatePipArc(maxCount, innerOffset, gemSize)
        if self.pips then
            for _, item in ipairs(self.pips.items) do
                item.frame:Hide()
            end
        end
        local holder = {
            count = maxCount,
            visibleCount = 0,
            enabled = true,
            innerOffset = innerOffset or 28,
            gemSize = gemSize or 20,
            items = {},
        }
        for i = 1, maxCount do
            local pf = CreateFrame("Frame", nil, self)
            pf:SetSize(holder.gemSize * 1.9, holder.gemSize * 1.9)
            pf:Hide()

            local bg = pf:CreateTexture(nil, "BACKGROUND", nil, 1)
            bg:SetTexture(HUD.MEDIA_PATH .. "GemPip")
            bg:SetSize(holder.gemSize + 4, holder.gemSize + 4)
            bg:SetPoint("CENTER")
            bg:SetVertexColor(0.08, 0.08, 0.10, 0.88)

            local glow = pf:CreateTexture(nil, "ARTWORK", nil, 0)
            glow:SetTexture(HUD.MEDIA_PATH .. "GemPipGlow")
            glow:SetBlendMode("ADD")
            glow:SetSize(holder.gemSize * 2.1, holder.gemSize * 2.1)
            glow:SetPoint("CENTER")
            glow:SetAlpha(0)

            local gem = pf:CreateTexture(nil, "ARTWORK", nil, 2)
            gem:SetTexture(HUD.MEDIA_PATH .. "GemPip")
            gem:SetSize(holder.gemSize, holder.gemSize)
            gem:SetPoint("CENTER")
            gem:SetVertexColor(0.22, 0.22, 0.26, 0.70)

            holder.items[i] = {
                frame = pf,
                bg = bg,
                glow = glow,
                gem = gem,
                active = false,
                pulsing = false,
                pulsePhase = 0,
            }
        end
        self.pips = holder
        self:LayoutPips()
        return holder
    end

    function arc:LayoutPips()
        if not self.pips then return end
        local n = (self.pips.visibleCount and self.pips.visibleCount > 0) and self.pips.visibleCount or self.pips.count
        local pipR = self.radius - self.pips.innerOffset
        -- Spread pips symmetrically along the middle 66% of the arc
        local tStart = (n == 1) and 0.5 or 0.22
        local tEnd = (n == 1) and 0.5 or 0.78
        for i = 1, n do
            local t = (n == 1) and 0.5 or Lerp(tStart, tEnd, (i - 1) / (n - 1))
            local rad = AngleForT(t)
            local pf = self.pips.items[i].frame
            pf:ClearAllPoints()
            pf:SetPoint("CENTER", self, "CENTER", pipR * math.cos(rad), pipR * math.sin(rad))
        end
    end

    local function ApplyPipVisibility(self)
        if not self.pips then return end
        local enabled = (self.pips.enabled ~= false)
        local vc = self.pips.visibleCount or 0
        for i, item in ipairs(self.pips.items) do
            if enabled and i <= vc then
                item.frame:Show()
            else
                item.frame:Hide()
            end
        end
    end

    function arc:SetPipCount(visibleCount)
        if not self.pips then return end
        if self.pips.visibleCount == visibleCount then
            ApplyPipVisibility(self)
            return
        end
        self.pips.visibleCount = visibleCount
        ApplyPipVisibility(self)
        -- Re-space cleanly based on visible count
        if visibleCount > 0 then
            self:LayoutPips()
        end
    end

    function arc:SetPipState(index, active, r, g, b, pulsing)
        if not self.pips then return end
        local item = self.pips.items[index]
        if not item then return end
        item.active = active and true or false
        item.pulsing = pulsing and true or false
        if active then
            r, g, b = r or 1.0, g or 0.82, b or 0.30
            item.gem:SetVertexColor(r, g, b, 1.0)
            item.glow:SetVertexColor(r, g, b, 1.0)
            if not pulsing then
                item.glow:SetAlpha(0.55)
                item.gem:SetSize(self.pips.gemSize, self.pips.gemSize)
            end
        else
            item.gem:SetVertexColor(0.20, 0.20, 0.24, 0.65)
            item.glow:SetAlpha(0)
            item.gem:SetSize(self.pips.gemSize * 0.90, self.pips.gemSize * 0.90)
        end
    end

    function arc:SetPipsShown(shown)
        if not self.pips then return end
        self.pips.enabled = shown and true or false
        ApplyPipVisibility(self)
    end

    arc:SetGeometry(radius, thickness)
    arc:SetValue(0)
    return arc
end

-- =========================================================================
-- v2.0 Sleek Luminous Energy Ribbon Arcs & 10-Color Customization Palette
-- =========================================================================
AE.COLOR_PALETTE = {
    { id = "gold",   name = "Gold",       r = 1.00, g = 0.82, b = 0.24 },
    { id = "orange", name = "Orange",     r = 1.00, g = 0.50, b = 0.14 },
    { id = "red",    name = "Red",        r = 0.96, g = 0.26, b = 0.22 },
    { id = "pink",   name = "Pink",       r = 0.96, g = 0.42, b = 0.72 },
    { id = "purple", name = "Purple",     r = 0.68, g = 0.36, b = 0.98 },
    { id = "blue",   name = "Blue",       r = 0.26, g = 0.58, b = 1.00 },
    { id = "cyan",   name = "Light Blue", r = 0.38, g = 0.84, b = 1.00 },
    { id = "teal",   name = "Teal",       r = 0.18, g = 0.86, b = 0.68 },
    { id = "green",  name = "Green",      r = 0.30, g = 0.88, b = 0.38 },
    { id = "white",  name = "White",      r = 0.96, g = 0.97, b = 1.00 },
}

function AE.ResolveColor(choiceId, defaultRGB)
    if choiceId and choiceId ~= "default" then
        for _, entry in ipairs(AE.COLOR_PALETTE) do
            if entry.id == choiceId then
                return entry.r, entry.g, entry.b, entry.name
            end
        end
    end
    defaultRGB = defaultRGB or { 1.00, 0.82, 0.24 }
    return defaultRGB[1], defaultRGB[2], defaultRGB[3], "Default"
end

-- Create a sleek, razor-thin glowing ribbon arc (PaladinSealHUD style) with:
--  * LEFT / RIGHT / TOP placement + optional ringOffset for concentric dual arcs
--  * Comet-head additive spark tracking the draining tip
--  * Framed square icon with configurable countdown mode (OFF/ABOVE/INSIDE/CLOCK/CLOCK_ABOVE/CLOCK_INSIDE)
--  * Optional square pip row under the icon (Unsealed Wrath echoes / Holy Shield charges)
--  * Independent Edit Mode drag container
function AE:CreateSleekArc(parent, config)
    config = config or {}
    local numSegs = config.segments or 68
    local baseRadius = config.radius or 148
    local baseThick = config.thickness or 15

    local frame = CreateFrame("Frame", config.name, parent)
    frame:SetSize(220, 260)
    frame:SetPoint("CENTER", parent, "CENTER", 0, 0)
    frame:SetClampedToScreen(true)

    -- Inner canvas centered on character origin (shifts smoothly when dragged independently!)
    frame.position = config.position or "LEFT"
    frame.ringOffset = config.ringOffset or 0
    frame.baseRadius = baseRadius
    frame.baseThick = baseThick
    frame.arcScale = 1.0
    frame.iconScale = 1.0
    frame.numScale = 1.0
    frame.alphaMult = 1.0
    frame.numSegs = numSegs
    frame.value = 0
    frame.color = config.color or { 1.00, 0.82, 0.24 }
    frame.showArc = true
    frame.showIcon = true
    frame.showNumber = true
    frame.countdownMode = "CLOCK_ABOVE"
    frame.lowFlash = false
    frame.flashPhase = 0
    frame.customOffsetX = 0
    frame.customOffsetY = 0
    frame.spanDeg = 88
    frame.startDeg = 224
    frame.endDeg = 136

    -- Faint dark backing ribbon + luminous fill ribbon segments
    frame.trackSegs = {}
    frame.fillSegs = {}
    for i = 1, numSegs do
        local tr = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
        tr:SetTexture(HUD.MEDIA_PATH .. "SleekArcSeg")
        tr:SetVertexColor(0.06, 0.06, 0.08, 0.36)
        frame.trackSegs[i] = tr

        local fl = frame:CreateTexture(nil, "ARTWORK", nil, 1)
        fl:SetTexture(HUD.MEDIA_PATH .. "SleekArcSeg")
        fl:SetBlendMode("ADD")
        fl:SetAlpha(0)
        frame.fillSegs[i] = fl
    end

    -- Blazing 4-point comet tip flare
    local spark = frame:CreateTexture(nil, "OVERLAY", nil, 4)
    spark:SetTexture(HUD.MEDIA_PATH .. "SleekSpark")
    spark:SetBlendMode("ADD")
    spark:SetAlpha(0)
    frame.spark = spark

    -- Sleek framed square spell icon (display-only!)
    local iconFrame = CreateFrame("Frame", nil, frame)
    iconFrame:SetSize(38, 38)
    iconFrame:SetFrameLevel(frame:GetFrameLevel() + 4)

    local iconBg = iconFrame:CreateTexture(nil, "BACKGROUND", nil, -1)
    iconBg:SetAllPoints()
    iconBg:SetColorTexture(0.04, 0.04, 0.06, 0.92)

    local iconTex = iconFrame:CreateTexture(nil, "ARTWORK", nil, 0)
    iconTex:SetPoint("TOPLEFT", 2, -2)
    iconTex:SetPoint("BOTTOMRIGHT", -2, 2)
    iconTex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    iconFrame.icon = iconTex

    -- Crisp 1px tinted border around square icon
    local bTop = iconFrame:CreateTexture(nil, "OVERLAY", nil, 1)
    bTop:SetPoint("TOPLEFT"); bTop:SetPoint("TOPRIGHT"); bTop:SetHeight(1.5)
    local bBot = iconFrame:CreateTexture(nil, "OVERLAY", nil, 1)
    bBot:SetPoint("BOTTOMLEFT"); bBot:SetPoint("BOTTOMRIGHT"); bBot:SetHeight(1.5)
    local bLeft = iconFrame:CreateTexture(nil, "OVERLAY", nil, 1)
    bLeft:SetPoint("TOPLEFT"); bLeft:SetPoint("BOTTOMLEFT"); bLeft:SetWidth(1.5)
    local bRight = iconFrame:CreateTexture(nil, "OVERLAY", nil, 1)
    bRight:SetPoint("TOPRIGHT"); bRight:SetPoint("BOTTOMRIGHT"); bRight:SetWidth(1.5)
    iconFrame.borders = { bTop, bBot, bLeft, bRight }

    -- Native Cooldown clock swipe overlay
    local cd = CreateFrame("Cooldown", nil, iconFrame, "CooldownFrameTemplate")
    cd:SetPoint("TOPLEFT", 2, -2)
    cd:SetPoint("BOTTOMRIGHT", -2, 2)
    cd:SetDrawEdge(true)
    cd:SetDrawBling(false)
    cd:SetSwipeColor(0, 0, 0, 0.68)
    cd:SetHideCountdownNumbers(true)
    iconFrame.cooldown = cd

    -- Soft glow behind icon for low-time flash
    local iGlow = iconFrame:CreateTexture(nil, "BACKGROUND", nil, -2)
    iGlow:SetTexture(HUD.MEDIA_PATH .. "RingGlow")
    iGlow:SetBlendMode("ADD")
    iGlow:SetPoint("CENTER")
    iGlow:SetSize(72, 72)
    iGlow:SetAlpha(0)
    iconFrame.glow = iGlow

    -- Countdown text (ABOVE or INSIDE icon)
    local numText = iconFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    numText:SetShadowOffset(1, -1)
    numText:SetShadowColor(0, 0, 0, 0.96)
    numText:SetTextColor(1, 1, 1, 1)
    iconFrame.numText = numText

    frame.iconFrame = iconFrame

    -- Optional extra status line below icon (e.g., Echo timer)
    local subText = iconFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    subText:SetPoint("TOP", iconFrame, "BOTTOM", 0, -14)
    subText:SetTextColor(0.56, 0.86, 1.0, 1)
    subText:SetText("")
    frame.subText = subText

    -- Square pip row under the icon
    frame.pips = nil

    local function UpdateBorderColor(r, g, b, a)
        for _, tx in ipairs(iconFrame.borders) do
            tx:SetColorTexture(r, g, b, a or 0.92)
        end
    end
    UpdateBorderColor(frame.color[1], frame.color[2], frame.color[3], 0.90)

    local function AngleForT(t)
        local deg = Lerp(frame.startDeg, frame.endDeg, t)
        return math.rad(deg), deg
    end

    local function TaperForT(t)
        local s = math.sin(math.max(0, math.min(1, t)) * math.pi)
        return 0.36 + 0.64 * math.pow(s, 0.55)
    end

    function frame:GetTipPoint(which)
        local t = (which == "BOTTOM") and 0.0 or 1.0
        local rad = AngleForT(t)
        local R = (self.baseRadius + self.ringOffset) * self.arcScale
        return self.arcCX + R * math.cos(rad), self.arcCY + R * math.sin(rad)
    end

    function frame:UpdateGeometry()
        local pos = self.position or "LEFT"
        local R = (self.baseRadius + self.ringOffset) * self.arcScale
        local th = self.baseThick * self.arcScale

        -- Arc center offset inside this bounded frame so the visible ribbon stays neatly framed
        if pos == "LEFT" then
            self.startDeg = 224
            self.endDeg = 136
            self.arcCX = R * 0.55
            self.arcCY = 0
            self:SetSize(math.max(96, R * 0.82), math.max(180, R * 1.65))
        elseif pos == "RIGHT" then
            self.startDeg = -44
            self.endDeg = 44
            self.arcCX = -R * 0.55
            self.arcCY = 0
            self:SetSize(math.max(96, R * 0.82), math.max(180, R * 1.65))
        else -- "TOP"
            self.startDeg = 132
            self.endDeg = 48
            self.arcCX = 0
            self.arcCY = -R * 0.58
            self:SetSize(math.max(180, R * 1.65), math.max(96, R * 0.78))
        end

        local spanRad = math.abs(math.rad(self.endDeg - self.startDeg))
        local segLen = (R * spanRad / self.numSegs) * 2.75

        for i = 1, self.numSegs do
            local t = (i - 1) / (self.numSegs - 1)
            local rad = AngleForT(t)
            local taper = TaperForT(t)
            local w = math.max(4, th * taper)
            local px = self.arcCX + R * math.cos(rad)
            local py = self.arcCY + R * math.sin(rad)

            local tr = self.trackSegs[i]
            tr:SetSize(w * 0.92, segLen)
            tr:ClearAllPoints()
            tr:SetPoint("CENTER", self, "CENTER", px, py)
            tr:SetRotation(rad)
            tr:SetShown(self.showArc)

            local fl = self.fillSegs[i]
            fl:SetSize(w * 1.15, segLen)
            fl:ClearAllPoints()
            fl:SetPoint("CENTER", self, "CENTER", px, py)
            fl:SetRotation(rad)
            fl:SetShown(self.showArc)
        end

        local spSize = math.max(26, th * 2.65)
        self.spark:SetSize(spSize, spSize)

        -- Position icon tucked elegantly beside the arc center
        local iSize = math.floor(38 * self.iconScale + 0.5)
        self.iconFrame:SetSize(iSize, iSize)
        self.iconFrame.glow:SetSize(iSize * 1.95, iSize * 1.95)
        self.iconFrame:ClearAllPoints()
        if pos == "LEFT" then
            self.iconFrame:SetPoint("CENTER", self, "CENTER", self.arcCX - R + (iSize * 0.88), self.arcCY)
        elseif pos == "RIGHT" then
            self.iconFrame:SetPoint("CENTER", self, "CENTER", self.arcCX + R - (iSize * 0.88), self.arcCY)
        else
            self.iconFrame:SetPoint("CENTER", self, "CENTER", self.arcCX, self.arcCY + R - (iSize * 0.82))
        end

        self:ApplyCountdownLayout()
        if self.pips then
            self:LayoutSquarePips()
        end
        self:SetValue(self.value)
    end

    function frame:ApplyDefaultAnchor(parentFrame)
        local pos = self.position or "LEFT"
        local R = (self.baseRadius + self.ringOffset) * self.arcScale
        self:ClearAllPoints()
        if pos == "LEFT" then
            self:SetPoint("CENTER", parentFrame, "CENTER", -R * 0.55 + self.customOffsetX, self.customOffsetY)
        elseif pos == "RIGHT" then
            self:SetPoint("CENTER", parentFrame, "CENTER", R * 0.55 + self.customOffsetX, self.customOffsetY)
        else
            self:SetPoint("CENTER", parentFrame, "CENTER", self.customOffsetX, R * 0.58 + self.customOffsetY)
        end
    end

    function frame:SetPosition(pos, ringOffset)
        self.position = pos or self.position
        self.ringOffset = ringOffset or 0
        self:UpdateGeometry()
    end

    function frame:SetPartsShown(showArc, showIcon, showNumber)
        self.showArc = (showArc ~= false)
        self.showIcon = (showIcon ~= false)
        self.showNumber = (showNumber ~= false)
        for i = 1, self.numSegs do
            self.trackSegs[i]:SetShown(self.showArc)
            self.fillSegs[i]:SetShown(self.showArc)
        end
        if not self.showArc then self.spark:SetAlpha(0) end
        self.iconFrame:SetShown(self.showIcon)
        self:ApplyCountdownLayout()
    end

    function frame:ApplyCountdownLayout()
        local mode = self.countdownMode or "CLOCK_ABOVE"
        local showClock = (mode == "CLOCK" or mode == "CLOCK_ABOVE" or mode == "CLOCK_INSIDE")
        local showPos = "NONE"
        if self.showNumber then
            if mode == "ABOVE" or mode == "CLOCK_ABOVE" then showPos = "ABOVE"
            elseif mode == "INSIDE" or mode == "CLOCK_INSIDE" then showPos = "INSIDE"
            end
        end
        self.iconFrame.cooldown:SetShown(showClock and self.showIcon)
        local fontObj = self.iconFrame.numText:GetFont()
        local fSize = math.max(10, math.floor((showPos == "INSIDE" and 18 or 16) * self.numScale + 0.5))
        if fontObj then
            self.iconFrame.numText:SetFont(fontObj, fSize, "OUTLINE")
        end
        self.iconFrame.numText:ClearAllPoints()
        if showPos == "ABOVE" then
            self.iconFrame.numText:SetPoint("BOTTOM", self.iconFrame, "TOP", 0, 3)
            self.iconFrame.numText:Show()
        elseif showPos == "INSIDE" then
            self.iconFrame.numText:SetPoint("CENTER", self.iconFrame, "CENTER", 0, 0)
            self.iconFrame.numText:Show()
        else
            self.iconFrame.numText:Hide()
        end
    end

    function frame:SetCountdownMode(mode)
        self.countdownMode = mode or "CLOCK_ABOVE"
        self:ApplyCountdownLayout()
    end

    function frame:SetSizes(arcScale, iconScale, numScale)
        self.arcScale = arcScale or self.arcScale
        self.iconScale = iconScale or self.iconScale
        self.numScale = numScale or self.numScale
        self:UpdateGeometry()
    end

    function frame:SetColor(r, g, b)
        self.color = { r, g, b }
        UpdateBorderColor(r, g, b, 0.90)
        self:SetValue(self.value)
    end

    function frame:SetValue(pct)
        pct = Clamp01(pct)
        self.value = pct
        local fc = self.color
        local exact = pct * self.numSegs
        local full = math.floor(exact)
        local frac = exact - full
        for i = 1, self.numSegs do
            local fl = self.fillSegs[i]
            if self.showArc and i <= full then
                fl:SetVertexColor(fc[1], fc[2], fc[3], 1)
                fl:SetAlpha(0.72 * self.alphaMult)
            elseif self.showArc and i == full + 1 and frac > 0.03 then
                fl:SetVertexColor(fc[1], fc[2], fc[3], 1)
                fl:SetAlpha(frac * 0.72 * self.alphaMult)
            else
                fl:SetAlpha(0)
            end
        end
        if self.showArc and pct > 0.02 and pct < 0.995 then
            local R = (self.baseRadius + self.ringOffset) * self.arcScale
            local rad = AngleForT(pct)
            self.spark:ClearAllPoints()
            self.spark:SetPoint("CENTER", self, "CENTER", self.arcCX + R * math.cos(rad), self.arcCY + R * math.sin(rad))
            self.spark:SetVertexColor(math.min(1, fc[1] + 0.35), math.min(1, fc[2] + 0.35), math.min(1, fc[3] + 0.35), 1)
            self.spark:SetAlpha(0.95 * self.alphaMult)
        else
            self.spark:SetAlpha(0)
        end
    end

    function frame:SetIcon(tex)
        if tex then
            self.iconFrame.icon:SetTexture(tex)
            self.iconFrame.icon:Show()
        end
    end

    function frame:SetNumberText(txt)
        self.iconFrame.numText:SetText(txt or "")
    end

    function frame:SetClock(startTime, duration, durationObj)
        local cd = self.iconFrame.cooldown
        if durationObj and cd.SetCooldownFromDurationObject then
            local ok = pcall(cd.SetCooldownFromDurationObject, cd, durationObj)
            if ok then return end
        end
        if startTime and duration and duration > 0 then
            cd:SetCooldown(startTime, duration)
        else
            cd:Clear()
        end
    end

    function frame:SetLowTimeFlash(active)
        self.lowFlash = active and true or false
        if not self.lowFlash then
            self.iconFrame.glow:SetAlpha(0)
        end
    end

    function frame:SetAlphaMult(a)
        self.alphaMult = a or 1.0
        self:SetAlpha(self.alphaMult)
    end

    function frame:UpdateAnimation(elapsed)
        if self.lowFlash then
            self.flashPhase = self.flashPhase + elapsed * 7.5
            local w = 0.5 + 0.5 * math.sin(self.flashPhase)
            self.iconFrame.glow:SetVertexColor(self.color[1], self.color[2], self.color[3])
            self.iconFrame.glow:SetAlpha(0.28 + 0.68 * w)
        end
    end

    -- Crisp square pip row under the icon (Unsealed Wrath Echoes / Holy Shield Charges)
    function frame:CreateSquarePips(maxCount, pipSize)
        if self.pips then
            for _, p in ipairs(self.pips.items) do p.bg:Hide() end
        end
        local holder = { maxCount = maxCount, pipSize = pipSize or 9, gap = 3, shown = true, items = {} }
        for i = 1, maxCount do
            local bg = CreateFrame("Frame", nil, self.iconFrame)
            bg:SetSize(holder.pipSize, holder.pipSize)
            local dark = bg:CreateTexture(nil, "BACKGROUND")
            dark:SetAllPoints()
            dark:SetColorTexture(0.05, 0.05, 0.07, 0.90)
            local border = bg:CreateTexture(nil, "BORDER")
            border:SetPoint("TOPLEFT", -1, 1)
            border:SetPoint("BOTTOMRIGHT", 1, -1)
            border:SetColorTexture(0.32, 0.30, 0.28, 0.85)
            local fill = bg:CreateTexture(nil, "ARTWORK")
            fill:SetPoint("TOPLEFT", 1, -1)
            fill:SetPoint("BOTTOMRIGHT", -1, 1)
            fill:SetColorTexture(1, 0.82, 0.24, 1)
            fill:Hide()
            holder.items[i] = { bg = bg, border = border, fill = fill }
        end
        self.pips = holder
        self:LayoutSquarePips()
        return holder
    end

    function frame:LayoutSquarePips()
        if not self.pips then return end
        local n = self.pips.maxCount
        local ps = math.max(7, math.floor(self.pips.pipSize * self.iconScale + 0.5))
        local gap = self.pips.gap
        local totalW = n * ps + (n - 1) * gap
        local startX = -totalW * 0.5 + ps * 0.5
        for i = 1, n do
            local it = self.pips.items[i]
            it.bg:SetSize(ps, ps)
            it.bg:ClearAllPoints()
            it.bg:SetPoint("TOP", self.iconFrame, "BOTTOM", startX + (i - 1) * (ps + gap), -4)
        end
    end

    function frame:SetSquarePipsShown(shown)
        if not self.pips then return end
        self.pips.shown = shown and true or false
        for _, it in ipairs(self.pips.items) do
            it.bg:SetShown(self.pips.shown)
        end
    end

    function frame:SetSquarePipsState(filledCount, r, g, b)
        if not self.pips then return end
        r, g, b = r or self.color[1], g or self.color[2], b or self.color[3]
        for i, it in ipairs(self.pips.items) do
            if i <= filledCount then
                it.fill:SetColorTexture(r, g, b, 1)
                it.fill:Show()
                it.border:SetColorTexture(math.min(1, r + 0.2), math.min(1, g + 0.2), math.min(1, b + 0.2), 0.95)
            else
                it.fill:Hide()
                it.border:SetColorTexture(0.32, 0.30, 0.28, 0.85)
            end
        end
    end

    frame:UpdateGeometry()
    frame:SetValue(0)
    return frame
end

-- =========================================================================
-- v2.1 Segmented Spec Arc + Ghost Arc + Concentric Inner Racial Arc (Warcry style!)
-- =========================================================================
function AE:CreateSegmentedArc(parent, config)
    config = config or {}
    local radius = config.radius or 146
    local thickness = config.thickness or 16
    local numSegs = 60

    local frame = CreateFrame("Frame", config.name, parent)
    frame:SetSize(124, 240)
    frame:SetClampedToScreen(true)
    frame.radius = radius
    frame.thickness = thickness
    frame.scale = 1.0
    frame.arcCX = radius * 0.56
    frame.arcCY = 0
    frame.startDeg = 220
    frame.endDeg = 140
    frame.numSegs = numSegs
    frame.pieces = 2
    frame.activePieces = 2
    frame.pct = 0
    frame.color = config.color or { 0.86, 0.88, 0.94 }
    frame.ghostMode = false
    frame.ghostPhase = 0
    frame.shatterStart = 0
    frame.racialActive = false
    frame.racialColor = { 0.46, 0.78, 1.00 }
    frame.racialPct = 0

    -- Main segmented pieces (backing + colored fill)
    frame.trackSegs = {}
    frame.fillSegs = {}
    for i = 1, numSegs do
        local tr = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
        tr:SetTexture(HUD.MEDIA_PATH .. "ArcSegment")
        tr:SetVertexColor(0.10, 0.10, 0.12, 0.78)
        frame.trackSegs[i] = tr

        local fl = frame:CreateTexture(nil, "ARTWORK", nil, 1)
        fl:SetTexture(HUD.MEDIA_PATH .. "ArcSegment")
        fl:SetAlpha(0)
        frame.fillSegs[i] = fl
    end

    -- Thin concentric inner racial arc (24 segments)
    frame.racialSegs = {}
    for i = 1, 24 do
        local rs = frame:CreateTexture(nil, "ARTWORK", nil, 2)
        rs:SetTexture(HUD.MEDIA_PATH .. "SleekArcSeg")
        rs:SetBlendMode("ADD")
        rs:SetAlpha(0)
        frame.racialSegs[i] = rs
    end

    -- Readouts
    local labelFS = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    labelFS:SetPoint("BOTTOM", frame, "BOTTOM", -6, 12)
    labelFS:SetShadowOffset(1, -1); labelFS:SetShadowColor(0, 0, 0, 0.95)
    frame.labelText = labelFS

    local racialNumFS = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    racialNumFS:SetPoint("LEFT", frame, "CENTER", 14, -42)
    racialNumFS:SetShadowOffset(1, -1); racialNumFS:SetShadowColor(0, 0, 0, 0.95)
    frame.racialNum = racialNumFS

    local racialNameFS = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    racialNameFS:SetPoint("TOPLEFT", racialNumFS, "BOTTOMLEFT", 0, -1)
    racialNameFS:SetShadowOffset(1, -1); racialNameFS:SetShadowColor(0, 0, 0, 0.95)
    frame.racialName = racialNameFS

    local function AngleForT(t)
        return math.rad(Lerp(frame.startDeg, frame.endDeg, t))
    end

    function frame:Layout()
        local R = self.radius * self.scale
        local th = self.thickness * self.scale
        self.arcCX = R * 0.56
        self:SetSize(math.max(96, R * 0.78), math.max(176, R * 1.60))
        local spanRad = math.abs(math.rad(self.endDeg - self.startDeg))
        local segLen = (R * spanRad / self.numSegs) * 2.15

        for i = 1, self.numSegs do
            local t = (i - 1) / (self.numSegs - 1)
            local rad = AngleForT(t)
            local px = self.arcCX + R * math.cos(rad)
            local py = self.arcCY + R * math.sin(rad)

            local tr = self.trackSegs[i]
            tr:SetSize(th, segLen)
            tr:ClearAllPoints(); tr:SetPoint("CENTER", self, "CENTER", px, py); tr:SetRotation(rad)

            local fl = self.fillSegs[i]
            fl:SetSize(th - 3, segLen)
            fl:ClearAllPoints(); fl:SetPoint("CENTER", self, "CENTER", px, py); fl:SetRotation(rad)
        end

        local rR = R - (th * 0.5) - 11
        local rLen = (rR * math.abs(math.rad(216 - 144)) / 24) * 2.65
        for i = 1, 24 do
            local t = (i - 1) / 23
            local rad = math.rad(Lerp(216, 144, t))
            local rs = self.racialSegs[i]
            rs:SetSize(8 * self.scale, rLen)
            rs:ClearAllPoints()
            rs:SetPoint("CENTER", self, "CENTER", self.arcCX + rR * math.cos(rad), self.arcCY + rR * math.sin(rad))
            rs:SetRotation(rad)
        end
    end

    function frame:SetScaleFactor(sc)
        self.scale = sc or 1.0
        self:Layout()
    end

    function frame:SetSpecMode(pieces, r, g, b)
        self.pieces = math.max(1, pieces or 1)
        self.color = { r or 0.86, g or 0.88, b or 0.94 }
    end

    function frame:SetState(active, pct, activePieces, labelStr)
        self.pct = Clamp01(pct)
        self.activePieces = math.max(0, activePieces or self.pieces)
        self.ghostMode = false
        local c = self.color
        local perPiece = self.numSegs / self.pieces
        local shatterAge = GetTime() - (self.shatterStart or 0)
        local shattering = (self.shatterStart > 0 and shatterAge < 0.45)

        for i = 1, self.numSegs do
            local pieceIdx = math.floor((i - 1) / perPiece) + 1
            local posInPiece = ((i - 1) % perPiece) / perPiece
            local isGap = (self.pieces > 1) and (pieceIdx > 1) and (posInPiece < 0.09)
            local t = (i - 1) / (self.numSegs - 1)
            local tr = self.trackSegs[i]
            local fl = self.fillSegs[i]
            if isGap then
                tr:SetAlpha(0); fl:SetAlpha(0)
            elseif not active then
                tr:SetAlpha(0); fl:SetAlpha(0)
            else
                tr:SetVertexColor(0.16, 0.16, 0.18, 0.85)
                tr:SetAlpha(0.85)
                if shattering then
                    fl:SetVertexColor(1, 0.35, 0.25, 1)
                    fl:SetAlpha((1 - shatterAge / 0.45) * 0.9)
                elseif pieceIdx <= self.activePieces and t <= self.pct then
                    fl:SetVertexColor(c[1], c[2], c[3], 1)
                    fl:SetAlpha(0.95)
                else
                    fl:SetVertexColor(0.32, 0.32, 0.36, 1)
                    fl:SetAlpha(0.55)
                end
            end
        end
        self.labelText:SetText(labelStr or "")
    end

    function frame:SetGhostMode(active, r, g, b, labelStr)
        self.ghostMode = active and true or false
        if not active then
            self.labelText:SetText("")
            return
        end
        self.color = { r or self.color[1], g or self.color[2], b or self.color[3] }
        self.labelText:SetText(labelStr or "")
    end

    function frame:TriggerShatter()
        self.shatterStart = GetTime()
    end

    function frame:SetRacialState(active, pct, remSec, nameStr, r, g, b)
        self.racialActive = active and true or false
        self.racialPct = Clamp01(pct)
        self.racialColor = { r or 0.46, g or 0.78, b or 1.00 }
        local full = math.floor(self.racialPct * 24 + 0.5)
        for i = 1, 24 do
            local rs = self.racialSegs[i]
            if active and i <= full then
                rs:SetVertexColor(self.racialColor[1], self.racialColor[2], self.racialColor[3], 1)
                rs:SetAlpha(0.90)
            else
                rs:SetAlpha(0)
            end
        end
        if active then
            self.racialNum:SetText(string.format("%d", math.ceil(remSec or 0)))
            self.racialNum:SetTextColor(self.racialColor[1], self.racialColor[2], self.racialColor[3])
            self.racialName:SetText(nameStr or "")
            self.racialName:SetTextColor(self.racialColor[1], self.racialColor[2], self.racialColor[3])
            self.racialNum:Show(); self.racialName:Show()
        else
            self.racialNum:Hide(); self.racialName:Hide()
        end
    end

    function frame:UpdateAnimation(elapsed)
        if self.ghostMode then
            self.ghostPhase = self.ghostPhase + elapsed * 3.0
            local w = 0.14 + 0.18 * (0.5 + 0.5 * math.sin(self.ghostPhase))
            local c = self.color
            local perPiece = self.numSegs / self.pieces
            for i = 1, self.numSegs do
                local pieceIdx = math.floor((i - 1) / perPiece) + 1
                local posInPiece = ((i - 1) % perPiece) / perPiece
                local isGap = (self.pieces > 1) and (pieceIdx > 1) and (posInPiece < 0.09)
                if isGap then
                    self.trackSegs[i]:SetAlpha(0); self.fillSegs[i]:SetAlpha(0)
                else
                    self.trackSegs[i]:SetVertexColor(c[1], c[2], c[3], w)
                    self.trackSegs[i]:SetAlpha(w)
                    self.fillSegs[i]:SetAlpha(0)
                end
            end
        end
    end

    frame:Layout()
    return frame
end
