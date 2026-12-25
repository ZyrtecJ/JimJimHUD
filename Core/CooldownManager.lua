-- JimJimHUD: Blizzard Cooldown Manager (Tracked Buffs) In-Combat Reader
-- Allows live combat reading of secret-hidden stacks, charges & duration objects without guessing!
local ADDON_NAME, HUD = ...
local C = HUD.Compat

HUD.CooldownManager = {}
local CM = HUD.CooldownManager

CM.TRACKED_BUFF_CATEGORY = (Enum and Enum.CooldownViewerCategory and Enum.CooldownViewerCategory.TrackedBuff) or 2
CM.hideDuplicates = true
CM.hiddenChildren = {}
CM.hooksInstalled = false
CM.trackedCache = {}
CM.cacheDirty = true

local function GetViewer()
    return _G.BuffIconCooldownViewer
end

function CM:IsEnabled()
    if C_CVar and C_CVar.GetCVarBool then
        local ok, val = pcall(C_CVar.GetCVarBool, "cooldownViewerEnabled")
        if ok and not C.IsSecret(val) then return val and true or false end
    end
    if GetCVarBool then
        local ok, val = pcall(GetCVarBool, "cooldownViewerEnabled")
        if ok and not C.IsSecret(val) then return val and true or false end
    end
    return false
end

function CM:EnableCooldownManager()
    if C_CVar and C_CVar.SetCVar then
        local ok = pcall(C_CVar.SetCVar, "cooldownViewerEnabled", "1")
        if ok then return true end
    end
    if SetCVar then
        local ok = pcall(SetCVar, "cooldownViewerEnabled", "1")
        return ok and true or false
    end
    return false
end

function CM:IsBlizzardEditOrCDMOpen()
    local em = _G.EditModeManagerFrame
    if em and em.IsShown and em:IsShown() then return true end
    local cdm = _G.CooldownViewerSettings
    if cdm and cdm.IsShown and cdm:IsShown() then return true end
    return false
end

function CM:OpenCooldownManager()
    local cdm = _G.CooldownViewerSettings
    if cdm then
        if ShowUIPanel then
            local ok = pcall(ShowUIPanel, cdm)
            if not (ok and cdm:IsShown()) then pcall(cdm.Show, cdm) end
        else
            pcall(cdm.Show, cdm)
        end
        -- Backport from PaladinSealHUD: jump straight onto the Buffs tab ("auras")!
        if cdm.SetDisplayMode then
            pcall(cdm.SetDisplayMode, cdm, "auras")
        end
        return true
    end
    if Settings and Settings.OpenToCategory then
        pcall(Settings.OpenToCategory, "Cooldown Manager")
        return true
    end
    return false
end

function CM:OpenEditMode()
    local em = _G.EditModeManagerFrame
    if em and ShowUIPanel then
        local ok = pcall(ShowUIPanel, em)
        if ok then return true end
    elseif em then
        local ok = pcall(em.Show, em)
        if ok then return true end
    end
    return false
end

function CM:IsViewerVisibleInEditMode()
    local viewer = GetViewer()
    if not viewer then return false end
    -- When Blizzard hides the viewer in Edit Mode, IsShown() becomes false (unless we only alpha-hide it!)
    if viewer.IsShown and viewer:IsShown() then
        return true
    end
    -- Also check Edit Mode system setting if exposed
    if viewer.GetSettingValue and Enum and Enum.EditModeCooldownViewerSetting then
        local visEnum = Enum.EditModeCooldownViewerSetting.VisibleSetting
        if visEnum then
            local ok, val = pcall(viewer.GetSettingValue, viewer, visEnum)
            if ok and not C.IsSecret(val) then
                -- 0=Always, 1=InCombat, 2=Hidden (varies slightly across builds; treat ~= Hidden as visible)
                if Enum.CooldownViewerVisibleSetting and Enum.CooldownViewerVisibleSetting.Hidden then
                    return val ~= Enum.CooldownViewerVisibleSetting.Hidden
                end
                return val ~= 2
            end
        end
    end
    return false
end

local function ApplyViewerAlpha()
    local editing = CM:IsBlizzardEditOrCDMOpen()
    for child in pairs(CM.hiddenChildren) do
        if child and child.SetAlpha then
            if editing or not CM.hideDuplicates then
                pcall(child.SetAlpha, child, 1.0)
            else
                -- Backport from PaladinSealHUD: hide ONLY matched icons (leaves other tracked buffs visible!)
                pcall(child.SetAlpha, child, 0.0)
            end
        end
    end
end

function CM:HideChildIcon(child)
    if not child then return end
    self.hiddenChildren[child] = true
    if self.hideDuplicates and not self:IsBlizzardEditOrCDMOpen() then
        pcall(child.SetAlpha, child, 0.0)
    end
end

function CM:SetHideDuplicates(hide)
    self.hideDuplicates = hide and true or false
    ApplyViewerAlpha()
end

function CM:InstallHooks()
    if self.hooksInstalled then return end
    self.hooksInstalled = true
    local em = _G.EditModeManagerFrame
    if em and em.HookScript then
        pcall(em.HookScript, em, "OnShow", ApplyViewerAlpha)
        pcall(em.HookScript, em, "OnHide", ApplyViewerAlpha)
    end
    local cdm = _G.CooldownViewerSettings
    if cdm and cdm.HookScript then
        pcall(cdm.HookScript, cdm, "OnShow", ApplyViewerAlpha)
        pcall(cdm.HookScript, cdm, "OnHide", ApplyViewerAlpha)
    end
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    pcall(ev.RegisterEvent, ev, "COOLDOWN_VIEWER_TABLE_HOTFIXED")
    ev:SetScript("OnEvent", function()
        CM.cacheDirty = true
        ApplyViewerAlpha()
    end)
    self.eventFrame = ev
end

-- Build lookup table of Tracked Buff entries from C_CooldownViewer
function CM:GetTrackedBuffEntries()
    if not self.cacheDirty and next(self.trackedCache) ~= nil then
        return self.trackedCache
    end
    wipe(self.trackedCache)
    self.cacheDirty = false

    if C_CooldownViewer and C_CooldownViewer.GetCooldownViewerCategorySet and C_CooldownViewer.GetCooldownViewerCooldownInfo then
        local okSet, idList = pcall(C_CooldownViewer.GetCooldownViewerCategorySet, self.TRACKED_BUFF_CATEGORY)
        if okSet and type(idList) == "table" then
            for _, cid in ipairs(idList) do
                local okInfo, info = pcall(C_CooldownViewer.GetCooldownViewerCooldownInfo, cid)
                if okInfo and type(info) == "table" then
                    local ids = {}
                    if info.spellID and not C.IsSecret(info.spellID) then table.insert(ids, info.spellID) end
                    if info.overrideSpellID and not C.IsSecret(info.overrideSpellID) then table.insert(ids, info.overrideSpellID) end
                    if type(info.linkedSpellIDs) == "table" then
                        for _, lid in ipairs(info.linkedSpellIDs) do
                            if not C.IsSecret(lid) then table.insert(ids, lid) end
                        end
                    end
                    for _, sid in ipairs(ids) do
                        local nm = C.GetSpellName(sid)
                        local entry = { cooldownID = cid, spellID = sid, name = nm, info = info }
                        self.trackedCache[sid] = entry
                        if nm and nm ~= "" then
                            self.trackedCache[nm] = entry
                        end
                    end
                end
            end
        end
    end
    return self.trackedCache
end

local function ChildMatchesSpell(child, targetName, targetID)
    if not child then return false end
    local info = child.cooldownInfo
    if type(info) == "table" then
        local sid = C.SafeNumber(info.spellID)
        local oid = C.SafeNumber(info.overrideSpellID)
        if targetID and (sid == targetID or oid == targetID) then
            return true
        end
        if targetName then
            if sid and C.GetSpellName(sid) == targetName then return true end
            if oid and C.GetSpellName(oid) == targetName then return true end
        end
        if type(info.linkedSpellIDs) == "table" then
            for _, lid in ipairs(info.linkedSpellIDs) do
                local lnum = C.SafeNumber(lid)
                if lnum then
                    if targetID and lnum == targetID then return true end
                    if targetName and C.GetSpellName(lnum) == targetName then return true end
                end
            end
        end
    end
    if child.GetSpellID then
        local ok, sid = pcall(child.GetSpellID, child)
        sid = ok and C.SafeNumber(sid) or nil
        if sid then
            if targetID and sid == targetID then return true end
            if targetName and C.GetSpellName(sid) == targetName then return true end
        end
    end
    return false
end

local function ExtractChildStacks(child)
    local app = child.Applications
    if app then
        -- Blizzard CooldownViewer item commonly nests Applications FontString inside Applications frame
        local fs = (app.Applications and app.Applications.GetText) and app.Applications or (app.GetText and app or nil)
        if fs then
            local ok, raw = pcall(fs.GetText, fs)
            if ok and raw ~= nil then
                if C.IsSecret(raw) then
                    return nil, raw
                end
                local n = tonumber(raw)
                if n then return n, raw end
            end
        end
    end
    return nil, nil
end

local function ExtractChildTiming(child)
    local cd = child.Cooldown
    local startTime, duration, durObj
    if cd and cd.GetCooldownTimes then
        local ok, sMS, dMS = pcall(cd.GetCooldownTimes, cd)
        if ok and sMS ~= nil and dMS ~= nil and (not C.IsSecret(sMS)) and (not C.IsSecret(dMS)) then
            local s = C.SafeNumber(sMS)
            local d = C.SafeNumber(dMS)
            if s and d and d > 0 then
                startTime = s / 1000
                duration = d / 1000
            end
        end
    end
    if child.auraInstanceID and C_UnitAuras and C_UnitAuras.GetAuraDuration then
        local okD, obj = pcall(C_UnitAuras.GetAuraDuration, "player", child.auraInstanceID)
        if okD and obj then
            durObj = obj
        end
    end
    return startTime, duration, durObj
end

local function NormalizeBuffEntry(entry)
    if type(entry) == "string" then
        return entry, entry
    elseif type(entry) == "number" then
        return C.GetSpellName(entry) or tostring(entry), entry
    elseif type(entry) == "table" then
        local lookup = entry.spellID or entry.spellName or entry.name
        local label = entry.name or entry.spellName or (type(lookup) == "number" and C.GetSpellName(lookup)) or tostring(lookup or "")
        return label, lookup
    end
    return tostring(entry or ""), nil
end

function CM:IsSpellTracked(spellNameOrID)
    local _, lookup = NormalizeBuffEntry(spellNameOrID)
    spellNameOrID = lookup
    if not spellNameOrID then return false end
    local targetID = (type(spellNameOrID) == "number") and spellNameOrID or C.ResolveSpellID(spellNameOrID)
    local targetName = (type(spellNameOrID) == "string") and spellNameOrID or (targetID and C.GetSpellName(targetID))

    local entries = self:GetTrackedBuffEntries()
    if (targetID and entries[targetID]) or (targetName and entries[targetName]) then
        -- Also prefer confirming it appears inside BuffIconCooldownViewer if available
        local viewer = GetViewer()
        if viewer and viewer.GetChildren then
            local children = { viewer:GetChildren() }
            for _, child in ipairs(children) do
                if ChildMatchesSpell(child, targetName, targetID) then
                    return true
                end
            end
        end
        return true
    end

    local viewer = GetViewer()
    if viewer and viewer.GetChildren then
        local children = { viewer:GetChildren() }
        for _, child in ipairs(children) do
            if ChildMatchesSpell(child, targetName, targetID) then
                return true
            end
        end
    end
    return false
end

-- Live combat-safe read of a tracked buff from BuffIconCooldownViewer
-- Supports optional knownCooldownID (e.g. 200341 for Unsealed Wrath) + per-icon alpha hiding!
function CM:ReadTrackedBuff(spellNameOrID, knownCooldownID)
    local result = {
        tracked = false,
        active = false,
        stacks = nil,
        rawStacks = nil,
        startTime = nil,
        duration = nil,
        durationObj = nil,
        icon = nil,
    }
    if not spellNameOrID and not knownCooldownID then return result end
    local viewer = GetViewer()
    if not viewer or not viewer.GetChildren then
        result.tracked = self:IsSpellTracked(spellNameOrID)
        return result
    end

    local targetID = (type(spellNameOrID) == "number") and spellNameOrID or C.ResolveSpellID(spellNameOrID)
    local targetName = (type(spellNameOrID) == "string") and spellNameOrID or (targetID and C.GetSpellName(targetID))
    local children = { viewer:GetChildren() }

    for _, child in ipairs(children) do
        local idMatch = knownCooldownID and (C.SafeNumber(child.cooldownID) == knownCooldownID)
        if idMatch or ChildMatchesSpell(child, targetName, targetID) then
            result.tracked = true
            self:HideChildIcon(child)
            -- Backport from PaladinSealHUD: prefer child.isActive when readable
            local isAct = child.isActive
            if isAct ~= nil and not C.IsSecret(isAct) then
                result.active = (isAct == true)
            else
                result.active = (child.IsShown and child:IsShown() == true)
            end
            if child.Icon and child.Icon.GetTexture then
                local okT, tex = pcall(child.Icon.GetTexture, child.Icon)
                if okT and not C.IsSecret(tex) then
                    result.icon = tex
                end
            end
            if result.active then
                result.stacks, result.rawStacks = ExtractChildStacks(child)
                result.startTime, result.duration, result.durationObj = ExtractChildTiming(child)
            end
            return result
        end
    end
    return result
end

function CM:GetStatusSummary(requiredBuffs)
    local enabled = self:IsEnabled()
    local vis = self:IsViewerVisibleInEditMode()
    local missing = {}
    local trackedList = {}
    if type(requiredBuffs) == "table" then
        for _, entry in ipairs(requiredBuffs) do
            local label, lookup = NormalizeBuffEntry(entry)
            if lookup and self:IsSpellTracked(lookup) then
                table.insert(trackedList, label)
            else
                table.insert(missing, label)
            end
        end
    end
    return {
        enabled = enabled,
        visible = vis,
        tracked = trackedList,
        missing = missing,
        allGood = enabled and vis and (#missing == 0),
    }
end
