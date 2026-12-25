-- JimJimHUD: Tank-Spec-Only Aggro Warning & Party Callouts (Prot Warrior & Prot Paladin!)
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector
local EM = HUD.EditMode

HUD.TankTools = {}
local TT = HUD.TankTools

local DEFAULT_TANK_DB = {
    enabled = true,
    showAggroWarning = true,
    aggroSound = true,
    callFailedTaunt = true,
    callMajorCDs = true,
    callInterrupts = true,
    chatChannel = "AUTO", -- AUTO | SAY | LOCAL
}

local TAUNT_SPELLS = {
    ["Taunt"] = true,
    ["Mocking Blow"] = true,
    ["Challenging Shout"] = true,
    ["Righteous Defense"] = true,
    ["Hand of Reckoning"] = true,
    ["Growl"] = true,
    ["Challenging Roar"] = true,
}

local MAJOR_CDS = {
    ["Shield Wall"]       = "Shield Wall up for 10 sec!",
    ["Last Stand"]        = "Last Stand up!",
    ["Challenging Shout"] = "Challenging Shout!",
    ["Divine Shield"]     = "Divine Shield up!",
    ["Lay on Hands"]      = "Lay on Hands used!",
    ["Frenzied Regeneration"] = "Frenzied Regeneration up!",
    ["Barkskin"]          = "Barkskin up!",
    ["Challenging Roar"]  = "Challenging Roar!",
}

local INTERRUPT_SPELLS = {
    ["Pummel"] = true,
    ["Shield Bash"] = true,
    ["Hammer of Justice"] = true,
    ["Bash"] = true,
    ["Feral Charge"] = true,
}

TT.lastAlertGUID = {}
TT.lastTargetCast = nil
TT.lastTargetName = nil
TT.lastTargetCastTime = 0
TT.warnUntil = 0
TT.warnTitle = ""
TT.warnSub = ""
TT.preview = false
TT.lastScan = 0

local function GetDB()
    if not JimJimHUDDB then return DEFAULT_TANK_DB end
    if type(JimJimHUDDB.tankTools) ~= "table" then
        JimJimHUDDB.tankTools = {}
    end
    for k, v in pairs(DEFAULT_TANK_DB) do
        if JimJimHUDDB.tankTools[k] == nil then
            JimJimHUDDB.tankTools[k] = v
        end
    end
    return JimJimHUDDB.tankTools
end

function TT:IsTankSpecActive()
    local cls = SD.GetPlayerClass()
    local spec = SD.GetEffectiveSpec()
    if cls == "PALADIN" then
        return spec == "Protection"
    elseif cls == "WARRIOR" then
        if HUD.activeModule and HUD.activeModule.IsTankRole then
            return HUD.activeModule:IsTankRole()
        end
        return spec == "Protection"
    elseif cls == "DRUID" then
        if HUD.activeModule and HUD.activeModule.IsTankRole then
            return HUD.activeModule:IsTankRole()
        end
        return false
    end
    return false
end

local function Announce(msg)
    local db = GetDB()
    if not msg or msg == "" then return end
    if db.chatChannel == "LOCAL" then
        HUD:Print("|cffff944d[Tank]|r " .. msg)
        return
    end
    if db.chatChannel == "SAY" then
        if SendChatMessage then pcall(SendChatMessage, msg, "SAY") end
        return
    end
    -- AUTO: RAID > PARTY > silent (never spam open-world solo!)
    if IsInRaid and IsInRaid() then
        if SendChatMessage then pcall(SendChatMessage, msg, "RAID") end
    elseif IsInGroup and IsInGroup() then
        if SendChatMessage then pcall(SendChatMessage, msg, "PARTY") end
    end
end

local function TriggerAggroWarning(mobName, allyName)
    local db = GetDB()
    if not db.enabled or not db.showAggroWarning then return end
    TT.warnTitle = "TAUNT!"
    TT.warnSub = string.format("%s is on %s!", mobName or "Mob", allyName or "ally")
    TT.warnUntil = GetTime() + 2.8
    if db.aggroSound then
        C.PlayAlertSound()
    end
    if HUD.RunReport then
        HUD.RunReport:RecordMetric("aggroLost", 1)
    end
    HUD:WakeUpdate()
end

function TT:Init()
    local f = CreateFrame("Frame", "JimJimHUDTauntWarning", UIParent)
    f:SetSize(340, 64)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 152)
    f:SetFrameStrata("HIGH")
    f:Hide()

    local subFS = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    subFS:SetPoint("TOP", 0, -2)
    subFS:SetTextColor(1.0, 0.42, 0.24)
    subFS:SetShadowOffset(2, -2); subFS:SetShadowColor(0, 0, 0, 0.96)
    f.sub = subFS

    local titleFS = f:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    titleFS:SetPoint("TOP", subFS, "BOTTOM", 0, -2)
    titleFS:SetTextColor(1.0, 0.62, 0.16)
    titleFS:SetShadowOffset(2, -2); titleFS:SetShadowColor(0, 0, 0, 0.98)
    f.title = titleFS

    self.frame = f

    if EM then
        EM:RegisterElement("tankTauntWarn", {
            frame = f,
            label = "Taunt warning (Tank)",
            group = nil,
            getDefaultPos = function() return 0, 152 end,
            settingsTab = "tank",
            shouldShowInEdit = function() return TT:IsTankSpecActive() end,
            onEditToggle = function(active)
                if active and TT:IsTankSpecActive() then
                    f.sub:SetText("Defias Thug is on Healbot!")
                    f.title:SetText("TAUNT!")
                    f:Show()
                elseif not TT.preview then
                    f:Hide()
                end
            end,
        })
    end

    local ev = CreateFrame("Frame")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_START", "target")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "target")
    ev:RegisterEvent("PLAYER_REGEN_DISABLED")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
        if not TT:IsTankSpecActive() then return end
        local db = GetDB()
        if not db.enabled then return end

        if event == "PLAYER_REGEN_DISABLED" then
            wipe(TT.lastAlertGUID)
        elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
            if arg1 == "target" and UnitCastingInfo then
                local fn = (event == "UNIT_SPELLCAST_START") and UnitCastingInfo or UnitChannelInfo
                local ok, spName = pcall(fn, "target")
                spName = ok and C.SafeString(spName) or nil
                if spName then
                    TT.lastTargetCast = spName
                    TT.lastTargetName = C.GetUnitNameSafe("target") or "Enemy"
                    TT.lastTargetCastTime = GetTime()
                end
            end
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" and arg1 == "player" and arg3 then
            local name = C.GetSpellName(arg3) or C.knownByID[arg3]
            if not name then return end

            -- Major Cooldowns callout
            if db.callMajorCDs and MAJOR_CDS[name] then
                Announce(MAJOR_CDS[name])
                if HUD.RunReport then
                    if name == "Shield Wall" then HUD.RunReport:RecordMetric("shieldWall", 1) end
                    if name == "Last Stand" then
                        HUD.RunReport:RecordMetric("lastStand", 1)
                        C_Timer.After(20, function()
                            if TT:IsTankSpecActive() and GetDB().callMajorCDs then
                                Announce("Last Stand is over.")
                            end
                        end)
                    end
                end
            end

            -- Interrupt callout
            if INTERRUPT_SPELLS[name] and (GetTime() - TT.lastTargetCastTime) < 2.0 and TT.lastTargetCast then
                if db.callInterrupts then
                    Announce(string.format("Interrupted %s's %s!", TT.lastTargetName or "mob", TT.lastTargetCast))
                end
                if HUD.RunReport then HUD.RunReport:RecordMetric("interrupts", 1) end
                TT.lastTargetCast = nil
            end

            -- Taunt tracking + failed taunt check
            if TAUNT_SPELLS[name] then
                if HUD.RunReport then HUD.RunReport:RecordMetric("tauntsUsed", 1) end
                local tName = C.GetUnitNameSafe("target") or "target"
                local tGUID = C.GetUnitGUIDSafe("target")
                if tGUID and db.callFailedTaunt then
                    C_Timer.After(0.40, function()
                        if not UnitExists("target") then return end
                        if C.GetUnitGUIDSafe("target") ~= tGUID then return end
                        if not UnitCanAttack("player", "target") then return end
                        local ttName = C.GetUnitNameSafe("targettarget")
                        if ttName and ttName ~= C.GetUnitNameSafe("player") and not UnitIsUnit("targettarget", "player") then
                            Announce("Taunt FAILED on " .. tName .. "!")
                            if HUD.RunReport then HUD.RunReport:RecordMetric("tauntsFailed", 1) end
                        end
                    end)
                end
            end
        end
    end)
    self.eventFrame = ev
end

function TT:ScanAggro(elapsed)
    if not self.frame then return end
    local now = GetTime()

    if self.preview then
        self.frame.sub:SetText("Defias Thug is on Healbot!")
        self.frame.title:SetText("TAUNT!")
        self.frame:Show()
        return
    end

    if not self:IsTankSpecActive() or not GetDB().enabled or not HUD.inCombat then
        if now >= self.warnUntil and not (EM and EM:IsActive()) then
            self.frame:Hide()
        end
        return
    end

    if now < self.warnUntil then
        self.frame.sub:SetText(self.warnSub)
        self.frame.title:SetText(self.warnTitle)
        self.frame:Show()
    elseif not (EM and EM:IsActive()) then
        self.frame:Hide()
    end

    self.lastScan = self.lastScan + (elapsed or 0.05)
    if self.lastScan < 0.25 then return end
    self.lastScan = 0

    if not IsInGroup or not IsInGroup() then return end

    local totalChecks, heldChecks = 0, 0
    local myName = C.GetUnitNameSafe("player")

    local function CheckUnit(unit)
        if not UnitExists(unit) or not UnitCanAttack("player", unit) or UnitIsDeadOrGhost(unit) then return end
        local status = UnitThreatSituation and UnitThreatSituation("player", unit)
        if status == nil or C.IsSecret(status) then return end
        totalChecks = totalChecks + 1
        if status >= 2 then
            heldChecks = heldChecks + 1
            return
        end
        local tgt = unit .. "target"
        if UnitExists(tgt) and not UnitIsUnit(tgt, "player") and UnitIsFriend("player", tgt) then
            local mobGUID = C.GetUnitGUIDSafe(unit) or unit
            local last = self.lastAlertGUID[mobGUID] or 0
            if (now - last) > 6.0 then
                self.lastAlertGUID[mobGUID] = now
                local mobName = C.GetUnitNameSafe(unit) or "Mob"
                local allyName = C.GetUnitNameSafe(tgt) or "ally"
                if allyName ~= myName then
                    TriggerAggroWarning(mobName, allyName)
                end
            end
        end
    end

    CheckUnit("target")
    for i = 1, 16 do
        CheckUnit("nameplate" .. i)
    end
    for i = 1, 4 do
        CheckUnit("party" .. i .. "target")
    end

    if HUD.RunReport and totalChecks > 0 then
        HUD.RunReport:RecordAggroSample(heldChecks, totalChecks)
    end
end

function TT:SetPreview(enabled)
    self.preview = enabled and true or false
    if self.preview then
        self.frame.sub:SetText("Defias Thug is on Healbot!")
        self.frame.title:SetText("TAUNT!")
        self.frame:Show()
        HUD:WakeUpdate()
    else
        self.frame:Hide()
    end
end

function TT:GetDB()
    return GetDB()
end
