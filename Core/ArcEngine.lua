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
        local th = self.thickness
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
                tSeg:SetSize(localTh + 6, segLen + 2)
                tSeg:ClearAllPoints()
                tSeg:SetPoint("CENTER", self, "CENTER", R * cosA, R * sinA)
                tSeg:SetRotation(rad)

                local oR = R + (localTh + 6) * 0.44
                local oTrim = self.trimOuterSegs[i]
                oTrim:SetSize(2.6, segLen + 1)
                oTrim:ClearAllPoints()
                oTrim:SetPoint("CENTER", self, "CENTER", oR * cosA, oR * sinA)
                oTrim:SetRotation(rad)

                local iR = R - (localTh + 6) * 0.44
                local iTrim = self.trimInnerSegs[i]
                iTrim:SetSize(2.0, segLen + 1)
                iTrim:ClearAllPoints()
                iTrim:SetPoint("CENTER", self, "CENTER", iR * cosA, iR * sinA)
                iTrim:SetRotation(rad)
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
