-- JimJimHUD: Core Run Report — Quiet Background Pull Grader & Dungeon Report Card (All Classes!)
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local EM = HUD.EditMode

HUD.RunReport = {}
local RR = HUD.RunReport

local DEFAULT_RR_DB = {
    enabled = true,
    showPill = false,
    autoShowOnLeave = true,
    trackOpenWorld = false,
}

local function GetDB()
    if not JimJimHUDDB then return DEFAULT_RR_DB end
    if type(JimJimHUDDB.runReport) ~= "table" then
        JimJimHUDDB.runReport = {}
    end
    for k, v in pairs(DEFAULT_RR_DB) do
        if JimJimHUDDB.runReport[k] == nil then
            JimJimHUDDB.runReport[k] = v
        end
    end
    return JimJimHUDDB.runReport
end

local function NewMetrics()
    return {
        combatTime = 0,
        aggroHeld = 0,
        aggroTotal = 0,
        aggroLost = 0,
        tauntsUsed = 0,
        tauntsFailed = 0,
        interrupts = 0,
        shieldWall = 0,
        lastStand = 0,
        battleShoutUp = 0,
        revengeUsed = 0,
        overpowerUsed = 0,
        executeUsed = 0,
        rendUsed = 0,
        demoUp = 0,
        clapUp = 0,
        sunderPulls5 = 0,
        rageWastedSec = 0,
        shieldBlockCasts = 0,
        shieldBlockUp = 0,
        sealUp = 0,
        holyShieldCasts = 0,
        holyShieldUp = 0,
        uwSwaps = 0,
        howUsed = 0,
        vigilProcs = 0,
        infusionProcs = 0,
        wfProcs = 0,
        purgeUsed = 0,
        flameShockUp = 0,
        maelstrom5 = 0,
        shocksUsed = 0,
        totemsDropped = 0,
        riptideUsed = 0,
        armorUp = 0,
        intUp = 0,
        polyCast = 0,
        novaCast = 0,
        decurseUsed = 0,
        hotStreakProcs = 0,
        fofProcs = 0,
        clearcastProcs = 0,
        missileBarrageProcs = 0,
        evocationUsed = 0,
        manaGemUsed = 0,
        scorchUp = 0,
        wintersChillUp = 0,
        dotsCast = 0,
        nightfallProcs = 0,
        decimationProcs = 0,
        soulHarvestProcs = 0,
        shadowAndFlameProcs = 0,
        petHealthWarns = 0,
        summonsDone = 0,
        stonesCreated = 0,
        fearBanishCast = 0,
        corruptionUp = 0,
        immolateUp = 0,
        baneUp = 0,
        pwsCast = 0,
        penanceCast = 0,
        pomCast = 0,
        holyFireUp = 0,
        swpUp = 0,
        dpCast = 0,
        veUp = 0,
        swdCast = 0,
        piCast = 0,
        innerFocusCast = 0,
        spiritTapProcs = 0,
        holyPurposeProcs = 0,
        focusedCastingProcs = 0,
        blessedRecProcs = 0,
        shadowWeaving5 = 0,
        autoShots = 0,
        aimedMultiCast = 0,
        raptorWeaves = 0,
        stingUp = 0,
        markUp = 0,
        deadZoneSec = 0,
        rapidFireUsed = 0,
        bwUsed = 0,
        tranqUsed = 0,
        fdUsed = 0,
        mendPetUsed = 0,
        sndUp = 0,
        envenomUp = 0,
        ruptureUp = 0,
        garroteUp = 0,
        exposeUp = 0,
        riposteUsed = 0,
        ghostlyUsed = 0,
        kicksLanded = 0,
        finishers5CP = 0,
        cdBurstUsed = 0,
    }
end

RR.inRun = false
RR.runZone = ""
RR.runStart = 0
RR.pulls = {}
RR.currentPull = nil
RR.metrics = NewMetrics()
RR.lastCompleted = nil
RR.reportFrame = nil
RR.pillFrame = nil
RR.viewEachPull = false

local function ScoreToGrade(score)
    if score >= 95 then return "S"
    elseif score >= 90 then return "A+"
    elseif score >= 84 then return "A"
    elseif score >= 78 then return "B+"
    elseif score >= 72 then return "B"
    elseif score >= 65 then return "C+"
    elseif score >= 55 then return "C"
    else return "D"
    end
end

local function FormatDur(sec)
    sec = math.max(0, math.floor(sec or 0))
    return string.format("%d:%02d", math.floor(sec / 60), sec % 60)
end

local function ShouldTrackHere()
    local db = GetDB()
    if not db.enabled then return false end
    if IsInInstance then
        local inInst, instType = IsInInstance()
        if inInst and (instType == "party" or instType == "raid") then
            return true, GetInstanceInfo and (GetInstanceInfo()) or "Dungeon"
        end
    end
    if db.trackOpenWorld then
        return true, (GetZoneText and GetZoneText()) or "Open World"
    end
    return false, nil
end

function RR:RecordMetric(key, amount)
    if not self.inRun then return end
    amount = amount or 1
    self.metrics[key] = (self.metrics[key] or 0) + amount
    if self.currentPull then
        self.currentPull.metrics[key] = (self.currentPull.metrics[key] or 0) + amount
    end
end

function RR:AddUptime(key, dt)
    if not self.inRun or not dt or dt <= 0 then return end
    self.metrics[key] = (self.metrics[key] or 0) + dt
    if self.currentPull then
        self.currentPull.metrics[key] = (self.currentPull.metrics[key] or 0) + dt
    end
end

function RR:RecordAggroSample(held, total)
    if not self.inRun or total <= 0 then return end
    self.metrics.aggroHeld = (self.metrics.aggroHeld or 0) + held
    self.metrics.aggroTotal = (self.metrics.aggroTotal or 0) + total
end

function RR:BuildRows(summary)
    summary = summary or self:GetSummary()
    local ct = math.max(1, summary.metrics.combatTime or 1)
    local isTank = HUD.TankTools and HUD.TankTools:IsTankSpecActive() or false

    if HUD.activeModule and HUD.activeModule.BuildRunReportRows then
        local rows = HUD.activeModule:BuildRunReportRows(summary, isTank and "TANK" or "DPS")
        if rows and #rows > 0 then
            return rows, self:ComputeGrade(rows)
        end
    end

    -- Generic fallback rows
    local aggroPct = (summary.metrics.aggroTotal > 0) and math.floor(summary.metrics.aggroHeld / summary.metrics.aggroTotal * 100 + 0.5) or 100
    local rows = {
        { label = "Pulls completed", pct = math.min(100, summary.pullCount * 15), valueText = tostring(summary.pullCount), note = FormatDur(summary.duration) .. " total time" },
        { label = "Combat uptime",   pct = math.min(100, math.floor(ct / math.max(1, summary.duration) * 100 + 0.5)), valueText = FormatDur(ct), note = "active combat" },
        { label = "Interrupts",      pct = summary.metrics.interrupts > 0 and 90 or 60, valueText = tostring(summary.metrics.interrupts), note = "casts stopped" },
    }
    if isTank then
        table.insert(rows, 1, { label = "Holding aggro", pct = aggroPct, valueText = aggroPct .. "%", note = string.format("%d times a mob got loose", summary.metrics.aggroLost or 0) })
    end
    return rows, self:ComputeGrade(rows)
end

function RR:ComputeGrade(rows)
    if not rows or #rows == 0 then return "B" end
    local sum, count = 0, 0
    for _, r in ipairs(rows) do
        if r.pct and r.pct >= 0 then
            sum = sum + math.max(0, math.min(100, r.pct))
            count = count + 1
        end
    end
    return ScoreToGrade(count > 0 and (sum / count) or 75)
end

function RR:GetSummary()
    local now = GetTime()
    return {
        zone = self.runZone ~= "" and self.runZone or "Dungeon",
        duration = self.inRun and (now - self.runStart) or 0,
        pullCount = #self.pulls,
        pulls = self.pulls,
        metrics = self.metrics,
    }
end

function RR:UpdatePill()
    if not self.pillFrame then return end
    local db = GetDB()
    if not db.enabled or not db.showPill or (not self.inRun and not (EM and EM:IsActive())) then
        if not (EM and EM:IsActive()) then self.pillFrame:Hide() end
        return
    end
    if self.inRun then
        local _, grade = self:BuildRows(self:GetSummary())
        self.pillFrame.text:SetText(string.format("Run: %d pulls  •  %s", #self.pulls, grade))
    else
        self.pillFrame.text:SetText("Run: 7 pulls  •  B+")
    end
    self.pillFrame:Show()
end

function RR:Tick(elapsed)
    if not self.inRun or not HUD.inCombat then return end
    self:AddUptime("combatTime", elapsed)
end

function RR:StartRun(zoneName)
    self.inRun = true
    self.runZone = zoneName or "Dungeon"
    self.runStart = GetTime()
    self.pulls = {}
    self.metrics = NewMetrics()
    self.currentPull = nil
    self:UpdatePill()
end

function RR:EndRun(autoShow)
    if not self.inRun then return end
    if #self.pulls > 0 then
        self.lastCompleted = self:GetSummary()
        self.lastCompleted.duration = GetTime() - self.runStart
        if autoShow and GetDB().autoShowOnLeave then
            self:ShowReport(self.lastCompleted)
        end
    end
    self.inRun = false
    self.currentPull = nil
    self:UpdatePill()
end

function RR:ShowDemoReport()
    local demo = {
        zone = "The Stockade (Demo)",
        duration = 41 * 60 + 12,
        pullCount = 7,
        pulls = {
            { name = "Pull 1 • Defias Convict x3", duration = 24, grade = "A" },
            { name = "Pull 2 • Defias Inmate x4", duration = 31, grade = "B+" },
            { name = "Pull 3 • Targorr the Dread", duration = 48, grade = "A+" },
        },
        metrics = {
            combatTime = 16 * 60,
            aggroHeld = 93, aggroTotal = 100, aggroLost = 2,
            tauntsUsed = 9, tauntsFailed = 0,
            interrupts = 6, shieldWall = 1, lastStand = 0,
            battleShoutUp = 16 * 60, revengeUsed = 38,
            overpowerUsed = 22, executeUsed = 14, rendUsed = 18,
            demoUp = 14 * 60 + 30, clapUp = 11 * 60 + 50,
            sunderPulls5 = 6, rageWastedSec = 22,
            shieldBlockCasts = 31, shieldBlockUp = 7 * 60 + 20,
            sealUp = 15 * 60 + 20, holyShieldCasts = 28, holyShieldUp = 9 * 60,
            uwSwaps = 19, howUsed = 11, vigilProcs = 14, infusionProcs = 16,
            armorUp = 16 * 60, intUp = 16 * 60,
            polyCast = 8, novaCast = 11, decurseUsed = 5,
            hotStreakProcs = 14, fofProcs = 17, clearcastProcs = 21, missileBarrageProcs = 12,
            evocationUsed = 3, manaGemUsed = 4,
            scorchUp = 13 * 60 + 40, wintersChillUp = 14 * 60 + 10,
            dotsCast = 64, nightfallProcs = 14, decimationProcs = 9, soulHarvestProcs = 11, shadowAndFlameProcs = 13,
            petHealthWarns = 1, summonsDone = 4, stonesCreated = 6, fearBanishCast = 7,
            corruptionUp = 15 * 60, immolateUp = 12 * 60 + 20, baneUp = 14 * 60 + 30,
            pwsCast = 48, penanceCast = 26, pomCast = 31,
            holyFireUp = 11 * 60 + 20, swpUp = 14 * 60 + 40, dpCast = 19,
            veUp = 15 * 60, swdCast = 17, piCast = 5, innerFocusCast = 6,
            spiritTapProcs = 14, holyPurposeProcs = 11, focusedCastingProcs = 8, blessedRecProcs = 9,
            shadowWeaving5 = 12,
            autoShots = 186, aimedMultiCast = 44, raptorWeaves = 19,
            stingUp = 13 * 60 + 20, markUp = 15 * 60 + 10, deadZoneSec = 6,
            rapidFireUsed = 5, bwUsed = 7, tranqUsed = 3, fdUsed = 4, mendPetUsed = 8,
            sndUp = 15 * 60 + 10, envenomUp = 11 * 60 + 40, ruptureUp = 12 * 60,
            garroteUp = 4 * 60, exposeUp = 10 * 60,
            riposteUsed = 18, ghostlyUsed = 12, kicksLanded = 9, finishers5CP = 27, cdBurstUsed = 6,
        },
    }
    self:ShowReport(demo)
end

local function BuildReportFrame()
    if RR.reportFrame then return RR.reportFrame end

    local f = CreateFrame("Frame", "JimJimHUDRunReportFrame", UIParent, C.BACKDROP_TEMPLATE)
    f:SetSize(520, 460)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()
    table.insert(UISpecialFrames, "JimJimHUDRunReportFrame")
    if f.SetBackdrop then
        f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1.5 })
    end

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 18, -14)
    title:SetText("Run report")
    f.title = title

    local sub = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    sub:SetPoint("LEFT", title, "RIGHT", 12, -1)
    f.sub = sub

    local grade = f:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    grade:SetPoint("TOPRIGHT", -22, -12)
    f.grade = grade

    local sf = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 16, -48)
    sf:SetPoint("BOTTOMRIGHT", -32, 48)
    local sc = CreateFrame("Frame", nil, sf)
    sc:SetSize(460, 420)
    sf:SetScrollChild(sc)
    f.scrollChild = sc
    f.rows = {}

    local postBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    postBtn:SetSize(124, 24)
    postBtn:SetPoint("BOTTOMLEFT", 16, 14)
    postBtn:SetText("Post to party")
    postBtn:SetScript("OnClick", function() RR:PostCurrentToParty() end)

    local pullBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    pullBtn:SetSize(112, 24)
    pullBtn:SetPoint("LEFT", postBtn, "RIGHT", 8, 0)
    pullBtn:SetText("Each pull")
    pullBtn:SetScript("OnClick", function()
        RR.viewEachPull = not RR.viewEachPull
        pullBtn:SetText(RR.viewEachPull and "Summary" or "Each pull")
        RR:RenderReport(RR.activeData)
    end)
    f.pullBtn = pullBtn

    local closeBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    closeBtn:SetSize(92, 24)
    closeBtn:SetPoint("BOTTOMRIGHT", -16, 14)
    closeBtn:SetText("Close")
    closeBtn:SetScript("OnClick", function() f:Hide() end)

    RR.reportFrame = f
    return f
end

function RR:RenderReport(data)
    local f = BuildReportFrame()
    self.activeData = data
    local th = (HUD.Options and HUD.Options.GetTheme) and HUD.Options.GetTheme() or {
        bg = { 0.08, 0.06, 0.06, 0.96 }, border = { 0.86, 0.30, 0.24, 0.95 }, titleColor = { 1.00, 0.86, 0.42 },
    }
    f:SetBackdropColor(th.bg[1], th.bg[2], th.bg[3], th.bg[4] or 0.96)
    f:SetBackdropBorderColor(th.border[1], th.border[2], th.border[3], th.border[4] or 0.95)
    f.title:SetTextColor(th.titleColor[1], th.titleColor[2], th.titleColor[3])

    local rows, letter = self:BuildRows(data)
    f.sub:SetText(string.format("%s  •  %s  •  %d pulls", data.zone or "Dungeon", FormatDur(data.duration), data.pullCount or 0))
    f.grade:SetText(letter)
    f.grade:SetTextColor(th.titleColor[1], th.titleColor[2], th.titleColor[3])

    for _, r in ipairs(f.rows) do r:Hide() end
    local y = -6

    if self.viewEachPull then
        local plist = data.pulls or {}
        if #plist == 0 then
            plist = { { name = "No pulls recorded yet.", duration = 0, grade = "-" } }
        end
        for idx, p in ipairs(plist) do
            local row = f.rows[idx]
            if not row then
                row = CreateFrame("Frame", nil, f.scrollChild)
                row:SetSize(458, 28)
                row.lbl = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.lbl:SetPoint("LEFT", 6, 0)
                row.val = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                row.val:SetPoint("RIGHT", -6, 0)
                f.rows[idx] = row
            end
            row:ClearAllPoints(); row:SetPoint("TOPLEFT", 2, y)
            if row.barBg then row.barBg:Hide() end
            if row.note then row.note:Hide() end
            row.lbl:SetText(p.name or ("Pull " .. idx))
            row.val:SetText(string.format("%s   |cffffd24c%s|r", FormatDur(p.duration), p.grade or "B"))
            row:Show()
            y = y - 30
        end
    else
        for idx, item in ipairs(rows) do
            local row = f.rows[idx]
            if not row then
                row = CreateFrame("Frame", nil, f.scrollChild)
                row:SetSize(458, 34)
                row.lbl = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.lbl:SetPoint("TOPLEFT", 4, -4)
                row.lbl:SetWidth(134)
                row.lbl:SetJustifyH("LEFT")

                local bBg = row:CreateTexture(nil, "BACKGROUND")
                bBg:SetSize(142, 9); bBg:SetPoint("LEFT", 142, 4); bBg:SetColorTexture(0.06, 0.06, 0.08, 0.90)
                row.barBg = bBg

                local bFill = row:CreateTexture(nil, "ARTWORK")
                bFill:SetHeight(9); bFill:SetPoint("LEFT", bBg, "LEFT", 0, 0)
                row.barFill = bFill

                row.val = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.val:SetPoint("TOPLEFT", 296, -4)

                row.note = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
                row.note:SetPoint("TOPLEFT", row.val, "BOTTOMLEFT", 0, -2)
                f.rows[idx] = row
            end
            row:ClearAllPoints(); row:SetPoint("TOPLEFT", 2, y)
            row.lbl:SetText(item.label or "")
            local pct = math.max(0, math.min(100, item.pct or 0))
            if item.pct and item.pct >= 0 then
                row.barBg:Show(); row.barFill:Show()
                row.barFill:SetWidth(math.max(2, 142 * (pct / 100)))
                if pct >= 80 then row.barFill:SetColorTexture(0.32, 0.86, 0.44, 0.95)
                elseif pct >= 55 then row.barFill:SetColorTexture(0.96, 0.68, 0.22, 0.95)
                else row.barFill:SetColorTexture(0.94, 0.28, 0.24, 0.95)
                end
            else
                row.barBg:Hide(); row.barFill:Hide()
            end
            row.val:SetText(item.valueText or "")
            row.note:SetText(item.note or ""); row.note:Show()
            row:Show()
            y = y - 36
        end
    end
    f.scrollChild:SetHeight(math.max(360, math.abs(y) + 12))
end

function RR:ShowReport(data)
    data = data or (self.inRun and self:GetSummary()) or self.lastCompleted
    if not data then
        HUD:Print("No run recorded yet. Try /jjh run demo!")
        return
    end
    self.viewEachPull = false
    local f = BuildReportFrame()
    f.pullBtn:SetText("Each pull")
    self:RenderReport(data)
    f:Show()
end

function RR:PostCurrentToParty()
    local data = self.activeData or self:GetSummary()
    local rows, grade = self:BuildRows(data)
    local line1 = string.format("[JimJimHUD] %s (%d pulls, %s) — Grade: %s", data.zone or "Dungeon", data.pullCount or 0, FormatDur(data.duration), grade)
    local parts = {}
    for i = 1, math.min(4, #rows) do
        table.insert(parts, rows[i].label .. ": " .. (rows[i].valueText or ""))
    end
    local line2 = table.concat(parts, " | ")
    if IsInRaid and IsInRaid() then
        SendChatMessage(line1, "RAID"); SendChatMessage(line2, "RAID")
    elseif IsInGroup and IsInGroup() then
        SendChatMessage(line1, "PARTY"); SendChatMessage(line2, "PARTY")
    else
        HUD:Print(line1); HUD:Print(line2)
    end
end

function RR:Init()
    -- Tiny subtle dungeon pill (only thing shown mid-run!)
    local pill = CreateFrame("Button", "JimJimHUDRunPill", UIParent, C.BACKDROP_TEMPLATE)
    pill:SetSize(134, 22)
    pill:SetPoint("CENTER", UIParent, "CENTER", 148, -112)
    pill:SetFrameStrata("LOW")
    pill:Hide()
    if pill.SetBackdrop then
        pill:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        pill:SetBackdropColor(0.06, 0.06, 0.08, 0.86)
        pill:SetBackdropBorderColor(0.76, 0.62, 0.30, 0.78)
    end
    local pFS = pill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pFS:SetPoint("CENTER")
    pFS:SetText("Run: 0 pulls")
    pill.text = pFS
    pill:SetScript("OnClick", function() RR:ShowReport() end)
    self.pillFrame = pill

    if EM then
        EM:RegisterElement("runPill", {
            frame = pill,
            label = "Run report pill",
            group = nil,
            getDefaultPos = function() return 148, -112 end,
            settingsTab = "runreport",
            shouldShowInEdit = function() return GetDB().showPill == true end,
            onEditToggle = function(active)
                if active and GetDB().showPill == true then RR:UpdatePill(); pill:Show()
                else RR:UpdatePill() end
            end,
        })
    end

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    ev:RegisterEvent("PLAYER_REGEN_DISABLED")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
            local track, zName = ShouldTrackHere()
            if track and not RR.inRun then
                RR:StartRun(zName)
            elseif (not track) and RR.inRun then
                RR:EndRun(true)
            end
        elseif event == "PLAYER_REGEN_DISABLED" then
            if RR.inRun then
                local mob = C.GetUnitNameSafe("target") or "Trash"
                RR.currentPull = { name = "Pull " .. (#RR.pulls + 1) .. " • " .. mob, start = GetTime(), metrics = NewMetrics() }
            end
        elseif event == "PLAYER_REGEN_ENABLED" then
            if RR.inRun and RR.currentPull then
                local dur = GetTime() - RR.currentPull.start
                if dur >= 3.0 then
                    RR.currentPull.duration = dur
                    RR.currentPull.grade = ScoreToGrade(78 + math.min(18, RR.currentPull.metrics.interrupts * 6))
                    table.insert(RR.pulls, RR.currentPull)
                    RR:UpdatePill()
                end
                RR.currentPull = nil
            end
        end
    end)
    self.eventFrame = ev
end

function RR:GetDB()
    return GetDB()
end
