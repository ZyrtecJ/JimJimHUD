-- JimJimHUD: Warrior v2.0 Class Module (Warcry 1.6.0 Parity + Signature Shockwave & High-Rage Simmer!)
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector
local AE = HUD.ArcEngine
local CM = HUD.CooldownManager
local EM = HUD.EditMode

local W = {}
HUD:RegisterClassModule("WARRIOR", W)

W.classToken = "WARRIOR"
W.icon = "Interface\\Icons\\Ability_Warrior_OffensiveStance"
W.isV2 = true
W.capabilities = { tankCapable = true, hasRunReport = true, usesSwingTimer = true, usesCooldownManager = true }

-- Border styles (8 presets) x 7 colors
local BORDER_COLORS = {
    { value = "crimson", label = "Crimson", r = 0.90, g = 0.22, b = 0.18 },
    { value = "steel",   label = "Steel",   r = 0.72, g = 0.76, b = 0.82 },
    { value = "gold",    label = "Gold",    r = 0.96, g = 0.78, b = 0.26 },
    { value = "amber",   label = "Amber",   r = 1.00, g = 0.52, b = 0.14 },
    { value = "cobalt",  label = "Blue",    r = 0.30, g = 0.64, b = 0.98 },
    { value = "emerald", label = "Green",   r = 0.30, g = 0.86, b = 0.44 },
    { value = "black",   label = "Dark",    r = 0.24, g = 0.24, b = 0.28 },
}

local BORDER_STYLES = {
    { value = "crisp",   label = "Crisp 1px" },
    { value = "heavy",   label = "Heavy 2px" },
    { value = "tooltip", label = "Tooltip" },
    { value = "dialog",  label = "Iron frame" },
    { value = "glow",    label = "Ember rim" },
    { value = "bevel",   label = "Beveled" },
    { value = "minimal", label = "Minimal" },
    { value = "none",    label = "Borderless" },
}

local WARCRY_SPELLS = {
    ["Battle Shout"]       = { 1.00, 0.76, 0.22 },
    ["Demoralizing Shout"] = { 0.96, 0.24, 0.16 },
    ["Challenging Shout"]  = { 1.00, 0.30, 0.10 },
    ["Intimidating Shout"] = { 0.96, 0.14, 0.24 },
    ["Bloodrage"]          = { 0.96, 0.12, 0.12 },
    ["Berserker Rage"]     = { 1.00, 0.22, 0.12 },
    ["Death Wish"]         = { 1.00, 0.14, 0.10 },
    ["Shield Wall"]        = { 0.90, 0.84, 0.64 },
}

local PROC_DEFS = {
    { name = "Revenge",      reqStance = "Defensive Stance", cue = "Def!",    color = { 0.96, 0.78, 0.26 }, icon = "Interface\\Icons\\Ability_Warrior_Revenge" },
    { name = "Shield Slam",  reqStance = nil,                cue = nil,       color = { 0.42, 0.78, 1.00 }, icon = "Interface\\Icons\\INV_Shield_05" },
    { name = "Overpower",    reqStance = "Battle Stance",    cue = "Battle!", color = { 1.00, 0.64, 0.18 }, icon = "Interface\\Icons\\Ability_MeleeDamage" },
    { name = "Execute",      reqStance = nil,                cue = "Swap!",   badStance = "Defensive Stance", color = { 0.96, 0.26, 0.22 }, icon = "Interface\\Icons\\INV_Sword_48" },
    { name = "Victory Rush", reqStance = nil,                cue = nil,       color = { 0.32, 0.90, 0.46 }, icon = "Interface\\Icons\\Ability_Warrior_Devastate" },
    { name = "Slam",         reqStance = nil,                cue = nil,       color = { 0.92, 0.76, 0.38 }, icon = "Interface\\Icons\\Ability_Warrior_DecisiveStrike" },
}

local DEBUFF_DEFS = {
    { name = "Sunder Armor",       dur = 30, color = { 0.96, 0.64, 0.22 }, maxStacks = 5, icon = "Interface\\Icons\\Ability_Warrior_Sunder" },
    { name = "Demoralizing Shout", dur = 30, color = { 0.86, 0.48, 0.18 }, icon = "Interface\\Icons\\Ability_Warrior_WarCry" },
    { name = "Thunder Clap",       dur = 30, color = { 0.34, 0.72, 1.00 }, maxMobs = 4, icon = "Interface\\Icons\\Spell_Nature_ThunderClap" },
    { name = "Rend",               dur = 21, color = { 0.96, 0.28, 0.22 }, icon = "Interface\\Icons\\Ability_Gouge" },
    { name = "Hamstring",          dur = 15, color = { 0.86, 0.74, 0.34 }, icon = "Interface\\Icons\\Ability_ShockWave" },
    { name = "Piercing Howl",      dur = 6,  color = { 0.74, 0.56, 0.98 }, icon = "Interface\\Icons\\Spell_Shadow_DeathScream" },
    { name = "Disarm",             dur = 10, color = { 0.82, 0.86, 0.92 }, icon = "Interface\\Icons\\Ability_Warrior_Disarm" },
}

local UP_NOW_DEFS = {
    { name = "Shield Wall",       dur = 10, icon = "Interface\\Icons\\Ability_Warrior_ShieldWall" },
    { name = "Last Stand",        dur = 20, icon = "Interface\\Icons\\Spell_Holy_AshesToAshes" },
    { name = "Death Wish",        dur = 30, icon = "Interface\\Icons\\Spell_Shadow_DeathPact" },
    { name = "Recklessness",      dur = 15, icon = "Interface\\Icons\\Ability_CriticalStrike" },
    { name = "Retaliation",       dur = 15, icon = "Interface\\Icons\\Ability_Warrior_Challange" },
    { name = "Bloodrage",         dur = 10, icon = "Interface\\Icons\\Ability_Racial_BloodRage" },
    { name = "Berserker Rage",    dur = 10, icon = "Interface\\Icons\\Spell_Nature_AncestralGuardian" },
    { name = "Challenging Shout", dur = 6,  icon = "Interface\\Icons\\Ability_BullRush" },
}

local STANCE_BARS = {
    ["Battle Stance"]    = { "Charge", "Overpower", "Thunder Clap", "Rend", "Sweeping Strikes", "Retaliation", "Mocking Blow" },
    ["Defensive Stance"] = { "Taunt", "Shield Block", "Shield Slam", "Revenge", "Disarm", "Shield Wall", "Last Stand" },
    ["Berserker Stance"] = { "Intercept", "Whirlwind", "Pummel", "Berserker Rage", "Death Wish", "Recklessness", "Bloodthirst" },
}

local DEFAULT_CLASS_DB = {
    role = "AUTO", -- AUTO | TANK | DPS
    animations = "FULL", -- FULL | REDUCED | OFF
    showClassArt = true,
    showSpecArc = true,
    showGhostArcs = true,
    showRacialArc = true,
    showShout = true,
    shoutWarnSec = 15,
    showPartyMissingShout = true,
    showProcs = true,
    showKeybinds = true,
    showDebuffs = true,
    showUpNow = true,
    showRageBar = true,
    showStanceBar = true,
    showConsumables = true,
    showSwapBtn = true,
    showNoShieldWarn = true,
    showTrainerWarn = true,
    rageDumpAt = 60,
    borderStyle = "crisp",
    borderColor = "crimson",
    arcScale = 100,
    -- Saved Weapon Swap sets
    tankMH = nil, tankOH = nil,
    twoMH = nil, twoOH = nil,
}

-- =========================================================================
-- Live Runtime State
-- =========================================================================
local state = {
    spec = "Arms",
    hasShield = false,
    activeStance = "Battle Stance",
    -- Rage (secret-safe!)
    rage = 0, maxRage = 100, rawRage = 0, rawMaxRage = 100, rageSecret = false,
    -- Battle Shout
    shoutActive = false, shoutStart = 0, shoutEnd = 0, shoutMissingNames = {},
    -- Left Spec Arc (Shield Block 7s/2 blocks | Sweeping Strikes 5 | Enrage/Death Wish)
    sbActive = false, sbStart = 0, sbEnd = 0, sbCharges = 2, sbPrevCharges = 2,
    ssActive = false, ssStart = 0, ssEnd = 0, ssCharges = 5,
    enrageActive = false, enrageStart = 0, enrageEnd = 0,
    dwActive = false, dwStart = 0, dwEnd = 0,
    -- Racial
    racialDef = nil, racialByName = nil,
    racialActive = false, racialName = nil, racialEnd = 0, racialDur = 10, racialColor = { 0.46, 0.78, 1 },
    -- Up Now active buff timers
    upNowEnd = {},
    -- Per-mob Debuff Tracker: mobTimers[guid][debuffName] = { endTime, dur, stacks, mobName }
    mobTimers = {},
    pendingDebuffs = {}, -- Backport from ForeverWarriorHUD: UNIT_COMBAT miss cancellation!
    clapMobOrder = {}, -- WoW Forever 4-mob cap tracker
    -- Shockwave / High-Rage Simmer animation state (KEPT!)
    roarStart = 0, roarDur = 1.25, roarColor = { 1, 0.24, 0.12 }, roarPhase = 0,
    -- Trainer level-up reminder
    trainerText = nil, trainerUntil = 0,
    -- Previews & throttles
    editShown = false, lastCMScan = 0, lastPartyScan = 0, lastBagScan = 0,
    potionInfo = nil, hsInfo = nil,
}

local function GetDB()
    return HUD:GetClassDB("WARRIOR", DEFAULT_CLASS_DB)
end

local function BorderRGB()
    local c = GetDB().borderColor or "crimson"
    for _, e in ipairs(BORDER_COLORS) do if e.value == c then return e.r, e.g, e.b end end
    return 0.90, 0.22, 0.18
end

local function ApplyFrameBorder(f)
    if not f or not f.SetBackdrop then return end
    local style = GetDB().borderStyle or "crisp"
    local r, g, b = BorderRGB()
    if style == "none" then
        f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
        f:SetBackdropColor(0.06, 0.04, 0.04, 0.80)
    elseif style == "heavy" then
        f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
        f:SetBackdropColor(0.06, 0.04, 0.04, 0.88); f:SetBackdropBorderColor(r, g, b, 0.95)
    elseif style == "tooltip" or style == "dialog" then
        f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        f:SetBackdropColor(0.06, 0.04, 0.04, 0.88); f:SetBackdropBorderColor(r, g, b, 0.95)
    else
        f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        f:SetBackdropColor(0.06, 0.04, 0.04, 0.86); f:SetBackdropBorderColor(r, g, b, style == "minimal" and 0.45 or 0.90)
    end
end

local function RefreshShield()
    state.hasShield = false
    local itemID = GetInventoryItemID and GetInventoryItemID("player", 17)
    if not itemID or C.IsSecret(itemID) then
        -- Backport from ForeverWarriorHUD: OffhandHasWeapon fallback when itemID is hidden in combat
        if OffhandHasWeapon then
            local ok, hasW = pcall(OffhandHasWeapon)
            if ok and hasW and not C.IsSecret(hasW) then state.hasShield = false end
        end
        return
    end
    local _, _, _, _, _, classID, subClassID
    if C_Item and C_Item.GetItemInfoInstant then
        _, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(itemID)
    elseif GetItemInfoInstant then
        _, _, _, _, _, classID, subClassID = GetItemInfoInstant(itemID)
    end
    state.hasShield = (classID == 4 and subClassID == 6)
end

function W:IsTankRole()
    local role = GetDB().role or "AUTO"
    if role == "TANK" then return true end
    if role == "DPS" then return false end
    RefreshShield()
    return state.hasShield or (state.spec == "Protection")
end

function W:GetLevelingFallbackSpec()
    RefreshShield()
    return state.hasShield and "Protection" or "Arms"
end

function W:GetRequiredTrackedBuffs()
    local list = {}
    if C.IsSpellKnownByName("Battle Shout") then table.insert(list, "Battle Shout") end
    if C.IsSpellKnownByName("Shield Block") then table.insert(list, "Shield Block") end
    if C.IsSpellKnownByName("Sweeping Strikes") then table.insert(list, "Sweeping Strikes") end
    if C.HasTalentByName("Enrage") then table.insert(list, "Enrage") end
    if C.IsSpellKnownByName("Death Wish") then table.insert(list, "Death Wish") end
    return list
end

local function TriggerWarcryPulse(r, g, b, dur)
    if GetDB().animations == "OFF" then return end
    state.roarStart = GetTime()
    state.roarDur = dur or 1.25
    state.roarColor = { r or 1.0, g or 0.24, b or 0.12 }
    HUD:WakeUpdate()
end

-- =========================================================================
-- Weapon Swap (one-key, works mid-fight!)
-- =========================================================================
function W:SaveWeaponSet(setName)
    local mh = GetInventoryItemID and GetInventoryItemID("player", 16)
    local oh = GetInventoryItemID and GetInventoryItemID("player", 17)
    local db = GetDB()
    if setName == "tank" then
        db.tankMH, db.tankOH = mh, oh
        HUD:Print("Saved Tank weapon set.")
    else
        db.twoMH, db.twoOH = mh, oh
        HUD:Print("Saved 2H/DPS weapon set.")
    end
end

function W:ToggleWeaponSwap()
    local db = GetDB()
    local curMH = GetInventoryItemID and GetInventoryItemID("player", 16)
    local useTank = (curMH ~= db.tankMH) and db.tankMH ~= nil
    local mh = useTank and db.tankMH or db.twoMH
    local oh = useTank and db.tankOH or db.twoOH
    if not mh then
        HUD:Print("Save sets first: /jjh swap tank  and  /jjh swap two")
        return
    end
    local eqFn = (C_Item and C_Item.EquipItemByName) or EquipItemByName
    if eqFn then
        pcall(eqFn, mh, 16)
        if oh then pcall(eqFn, oh, 17) end
    end
end

-- =========================================================================
-- Rage / Stance / Buff / Debuff / Bag Sync
-- =========================================================================
local function SyncRage()
    local cur = UnitPower and UnitPower("player", 1) or 0
    local mx = UnitPowerMax and UnitPowerMax("player", 1) or 100
    state.rawRage = cur; state.rawMaxRage = mx
    if C.IsSecret(cur) or C.IsSecret(mx) then
        state.rageSecret = true
        return
    end
    state.rageSecret = false
    state.rage = C.SafeNumber(cur) or 0
    state.maxRage = math.max(1, C.SafeNumber(mx) or 100)
end

local function SyncStance()
    local act = C.GetActiveStanceAura()
    state.activeStance = (act and act.name) or "Battle Stance"
end

local function ScanBags()
    state.potionInfo = C.FindBagItemCount({ "healing potion", "rage potion", "mighty rage" })
    state.hsInfo = C.FindBagItemCount({ "healthstone" })
end

local function ScanPartyShout()
    wipe(state.shoutMissingNames)
    if InCombatLockdown() or not GetDB().showPartyMissingShout then return end
    if not IsInGroup or not IsInGroup() then return end
    local prefix = IsInRaid() and "raid" or "party"
    local count = IsInRaid() and GetNumGroupMembers() or math.max(0, GetNumGroupMembers() - 1)
    for i = 1, math.min(count, 10) do
        local u = prefix .. i
        if UnitExists(u) and not UnitIsDeadOrGhost(u) then
            local buffs, sec = C.ScanUnitBuffs(u)
            if not sec and not buffs["Battle Shout"] then
                local nm = C.GetUnitNameSafe(u)
                if nm then table.insert(state.shoutMissingNames, nm) end
            end
        end
    end
end

local function SyncOOCBuffs()
    if InCombatLockdown() then return end
    local buffs, sec = C.ScanUnitBuffs("player")
    if sec then return end
    local now = GetTime()

    local bs = buffs["Battle Shout"]
    if bs then
        state.shoutActive = true
        state.shoutEnd = (bs.expirationTime and bs.expirationTime > now) and bs.expirationTime or (now + 120)
    else
        state.shoutActive = false; state.shoutEnd = 0
    end

    local sb = buffs["Shield Block"]
    if sb then
        state.sbActive = true
        state.sbEnd = (sb.expirationTime and sb.expirationTime > now) and sb.expirationTime or (now + 7)
        state.sbStart = state.sbEnd - 7
        state.sbCharges = (sb.stacks and sb.stacks > 0) and sb.stacks or 2
    else
        state.sbActive = false; state.sbCharges = 0
    end

    local ss = buffs["Sweeping Strikes"]
    if ss then
        state.ssActive = true
        state.ssEnd = (ss.expirationTime and ss.expirationTime > now) and ss.expirationTime or (now + 20)
        state.ssCharges = (ss.stacks and ss.stacks > 0) and ss.stacks or 5
    else
        state.ssActive = false; state.ssCharges = 0
    end

    local enr = buffs["Enrage"]
    state.enrageActive = enr ~= nil
    if enr then state.enrageEnd = (enr.expirationTime and enr.expirationTime > now) and enr.expirationTime or (now + 12) end

    local dw = buffs["Death Wish"]
    state.dwActive = dw ~= nil
    if dw then state.dwEnd = (dw.expirationTime and dw.expirationTime > now) and dw.expirationTime or (now + 30) end

    if state.racialByName then
        state.racialActive = false
        for rName, rDef in pairs(state.racialByName) do
            local rb = buffs[rName]
            if rb then
                state.racialActive = true
                state.racialName = rName
                state.racialDur = rDef.dur
                state.racialColor = rDef.color
                state.racialEnd = (rb.expirationTime and rb.expirationTime > now) and rb.expirationTime or (now + rDef.dur)
                break
            end
        end
    end
end

local function SyncCombatTracked(now)
    local sb = CM:ReadTrackedBuff("Shield Block")
    if sb.tracked then
        state.sbActive = sb.active
        if sb.active then
            local ch = (sb.stacks ~= nil) and sb.stacks or state.sbCharges
            if ch < state.sbPrevCharges and ch == 0 and (state.sbEnd - now) > 2.5 then
                W.specArc:TriggerShatter()
            end
            state.sbPrevCharges = ch
            state.sbCharges = ch
            if sb.startTime and sb.duration and sb.duration > 0 then
                state.sbStart = sb.startTime; state.sbEnd = sb.startTime + sb.duration
            end
        end
    end
    local ss = CM:ReadTrackedBuff("Sweeping Strikes")
    if ss.tracked then
        state.ssActive = ss.active
        if ss.active and ss.stacks ~= nil then state.ssCharges = ss.stacks end
    end
    local bs = CM:ReadTrackedBuff("Battle Shout")
    if bs.tracked then
        state.shoutActive = bs.active
        if bs.active and bs.startTime and bs.duration and bs.duration > 0 then
            state.shoutEnd = bs.startTime + bs.duration
        end
    end
    local enr = CM:ReadTrackedBuff("Enrage")
    if enr.tracked then state.enrageActive = enr.active end
end

local function RecordMobDebuff(debuffName, mobGUID, mobName, dur, stacks)
    if not mobGUID then return end
    local now = GetTime()
    if not state.mobTimers[mobGUID] then state.mobTimers[mobGUID] = {} end
    local prev = state.mobTimers[mobGUID][debuffName]
    state.pendingDebuffs[debuffName] = { guid = mobGUID, prev = prev, time = now }
    local st = stacks or ((prev and prev.endTime > now) and (prev.stacks or 1) or 1)
    if debuffName == "Sunder Armor" then
        st = math.min(5, (prev and prev.endTime > now) and ((prev.stacks or 0) + 1) or 1)
        if st == 5 and HUD.RunReport then HUD.RunReport:RecordMetric("sunderPulls5", 1) end
    end
    state.mobTimers[mobGUID][debuffName] = { endTime = now + dur, dur = dur, stacks = st, mobName = mobName or "Mob" }
end

local function OnSpellSucceeded(spellID)
    local name = C.GetSpellName(spellID) or C.knownByID[spellID]
    if not name then return end
    local now = GetTime()

    if WARCRY_SPELLS[name] then
        local c = WARCRY_SPELLS[name]
        TriggerWarcryPulse(c[1], c[2], c[3], 1.25)
    end

    -- Racial cast tracking
    if state.racialByName and state.racialByName[name] then
        local rd = state.racialByName[name]
        state.racialActive = true
        state.racialName = name
        state.racialDur = rd.dur
        state.racialColor = rd.color
        state.racialEnd = now + rd.dur
        TriggerWarcryPulse(rd.color[1], rd.color[2], rd.color[3], 0.90)
    end

    -- Up Now big cooldowns
    for _, u in ipairs(UP_NOW_DEFS) do
        if name == u.name then
            state.upNowEnd[name] = now + u.dur
            break
        end
    end

    -- Core timers & Run Report metrics
    if name == "Battle Shout" then
        state.shoutActive = true; state.shoutStart = now; state.shoutEnd = now + 120
    elseif name == "Shield Block" then
        state.sbActive = true; state.sbStart = now; state.sbEnd = now + 7; state.sbCharges = 2; state.sbPrevCharges = 2
        if HUD.RunReport then HUD.RunReport:RecordMetric("shieldBlockCasts", 1) end
    elseif name == "Sweeping Strikes" then
        state.ssActive = true; state.ssStart = now; state.ssEnd = now + 20; state.ssCharges = 5
    elseif name == "Death Wish" then
        state.dwActive = true; state.dwStart = now; state.dwEnd = now + 30
    elseif name == "Revenge" and HUD.RunReport then HUD.RunReport:RecordMetric("revengeUsed", 1)
    elseif name == "Overpower" and HUD.RunReport then HUD.RunReport:RecordMetric("overpowerUsed", 1)
    elseif name == "Execute" and HUD.RunReport then HUD.RunReport:RecordMetric("executeUsed", 1)
    elseif name == "Rend" and HUD.RunReport then HUD.RunReport:RecordMetric("rendUsed", 1)
    end

    -- Debuffs tracked per mob GUID (Thunder Clap respects Forever's 4-mob cap!)
    local tGUID = C.GetUnitGUIDSafe("target")
    local tName = C.GetUnitNameSafe("target")
    for _, d in ipairs(DEBUFF_DEFS) do
        if name == d.name then
            if d.name == "Thunder Clap" then
                local targets = {}
                if tGUID then table.insert(targets, { g = tGUID, n = tName }) end
                for i = 1, 8 do
                    local ug = C.GetUnitGUIDSafe("nameplate" .. i)
                    if ug and ug ~= tGUID and #targets < 4 then
                        table.insert(targets, { g = ug, n = C.GetUnitNameSafe("nameplate" .. i) })
                    end
                end
                for _, mob in ipairs(targets) do
                    RecordMobDebuff(d.name, mob.g, mob.n, d.dur, 1)
                end
            elseif tGUID then
                RecordMobDebuff(d.name, tGUID, tName, d.dur)
            end
            break
        end
    end
    HUD:WakeUpdate()
end

-- =========================================================================
-- UI Construction (Warcry layout + Edge-Aligned Horn/Shockwave Animations!)
-- =========================================================================
function W:Init(anchor)
    self.anchor = anchor
    self.root = CreateFrame("Frame", "JimJimHUDWarriorFrame", anchor)
    self.root:SetAllPoints(anchor)

    -- 0. Edge-Aligned Spiked Iron Collar & Expanding Warcry Shockwaves (KEPT!)
    local roarL = self.root:CreateTexture(nil, "BACKGROUND", nil, -6)
    roarL:SetTexture(HUD.MEDIA_PATH .. "Warrior\\WarriorShockwaveLeft"); roarL:SetBlendMode("ADD"); roarL:SetAlpha(0)
    self.roarLeft = roarL
    local roarR = self.root:CreateTexture(nil, "BACKGROUND", nil, -6)
    roarR:SetTexture(HUD.MEDIA_PATH .. "Warrior\\WarriorShockwaveRight"); roarR:SetBlendMode("ADD"); roarR:SetAlpha(0)
    self.roarRight = roarR
    local hornL = self.root:CreateTexture(nil, "BACKGROUND", nil, -4)
    hornL:SetTexture(HUD.MEDIA_PATH .. "Warrior\\WarriorHornLeft"); hornL:SetAlpha(0)
    self.hornLeft = hornL
    local hornR = self.root:CreateTexture(nil, "BACKGROUND", nil, -4)
    hornR:SetTexture(HUD.MEDIA_PATH .. "Warrior\\WarriorHornRight"); hornR:SetAlpha(0)
    self.hornRight = hornR

    -- 1. Left Segmented Spec Arc + Ghost Arc + Inner Racial Arc
    self.specArc = AE:CreateSegmentedArc(self.root, { name = "JJHWarSpecArc", radius = 148, thickness = 16 })
    self.specArc:SetPoint("CENTER", UIParent, "CENTER", -112, 0)

    -- 2. Battle Shout Centerpiece
    local shoutF = CreateFrame("Frame", "JJHWarShoutFrame", self.root, C.BACKDROP_TEMPLATE)
    shoutF:SetSize(48, 48)
    shoutF:SetPoint("CENTER", UIParent, "CENTER", 0, 128)
    local sIc = shoutF:CreateTexture(nil, "ARTWORK"); sIc:SetPoint("TOPLEFT", 2, -2); sIc:SetPoint("BOTTOMRIGHT", -2, 2)
    sIc:SetTexture("Interface\\Icons\\Ability_Warrior_BattleShout"); sIc:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local sKB = shoutF:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); sKB:SetPoint("BOTTOMRIGHT", -2, 2); sKB:SetShadowOffset(1, -1)
    local sTime = shoutF:CreateFontString(nil, "OVERLAY", "GameFontNormal"); sTime:SetPoint("TOP", shoutF, "BOTTOM", 0, -3); sTime:SetShadowOffset(1, -1)
    local sMiss = shoutF:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); sMiss:SetPoint("TOP", sTime, "BOTTOM", 0, -2); sMiss:SetTextColor(1, 0.45, 0.35)
    shoutF.icon = sIc; shoutF.kb = sKB; shoutF.timer = sTime; shoutF.missing = sMiss
    if HUD.AttachIconTooltip then
        HUD:AttachIconTooltip(shoutF, function()
            return { spellName = "Battle Shout", title = "Battle Shout", desc = "Attack Power shout timer & reminder." }
        end)
    end
    self.shoutFrame = shoutF

    -- 3. Reactive Proc Row (with live keybinds + wrong-stance cues!)
    local procRoot = CreateFrame("Frame", "JJHWarProcRoot", self.root)
    procRoot:SetSize(228, 56)
    procRoot:SetPoint("CENTER", UIParent, "CENTER", 148, 52)
    self.procRoot = procRoot
    self.procIcons = {}
    for i, pd in ipairs(PROC_DEFS) do
        local pf = CreateFrame("Frame", nil, procRoot, C.BACKDROP_TEMPLATE)
        pf:SetSize(38, 38)
        pf:SetPoint("LEFT", (i - 1) * 44, 0)
        local ic = pf:CreateTexture(nil, "ARTWORK"); ic:SetPoint("TOPLEFT", 2, -2); ic:SetPoint("BOTTOMRIGHT", -2, 2)
        ic:SetTexture(pd.icon); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local kb = pf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); kb:SetPoint("BOTTOMRIGHT", -2, 2); kb:SetShadowOffset(1, -1)
        local cue = pf:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); cue:SetPoint("TOP", pf, "BOTTOM", 0, -2); cue:SetShadowOffset(1, -1)
        pf.icon = ic; pf.kb = kb; pf.cue = cue; pf.def = pd
        if HUD.AttachIconTooltip then
            HUD:AttachIconTooltip(pf, function(self)
                return { spellName = self.def and self.def.name, title = self.def and self.def.name or "Proc", desc = "Reactive Warrior proc." }
            end)
        end
        pf:Hide()
        self.procIcons[i] = pf
    end

    -- 4. Per-Mob Debuff Timer Bars (gliding, pulsing tenths < 3s!)
    local debRoot = CreateFrame("Frame", "JJHWarDebuffRoot", self.root)
    debRoot:SetSize(188, 120)
    debRoot:SetPoint("CENTER", UIParent, "CENTER", 168, -26)
    local dHdr = debRoot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); dHdr:SetPoint("TOPLEFT", 2, 0); dHdr:SetTextColor(0.96, 0.88, 0.72)
    debRoot.header = dHdr
    self.debuffRoot = debRoot
    self.debuffBars = {}
    for i = 1, 5 do
        local bar = CreateFrame("StatusBar", nil, debRoot, C.BACKDROP_TEMPLATE)
        bar:SetSize(184, 16)
        bar:SetPoint("TOPLEFT", 0, -16 - (i - 1) * 19)
        bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        bar:SetMinMaxValues(0, 1)
        local ic = bar:CreateTexture(nil, "ARTWORK"); ic:SetSize(14, 14); ic:SetPoint("LEFT", 1, 0); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local nm = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); nm:SetPoint("LEFT", ic, "RIGHT", 4, 0); nm:SetShadowOffset(1, -1)
        local tm = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); tm:SetPoint("RIGHT", -4, 0); tm:SetShadowOffset(1, -1)
        bar.icon = ic; bar.name = nm; bar.time = tm
        bar:Hide()
        self.debuffBars[i] = bar
    end

    -- 5. "Up Now" Active Cooldown Row
    local upRoot = CreateFrame("Frame", "JJHWarUpNowRoot", self.root)
    upRoot:SetSize(180, 36)
    upRoot:SetPoint("CENTER", UIParent, "CENTER", 0, -112)
    self.upRoot = upRoot
    self.upIcons = {}
    for i = 1, 4 do
        local uf = CreateFrame("Frame", nil, upRoot, C.BACKDROP_TEMPLATE)
        uf:SetSize(30, 30)
        uf:SetPoint("LEFT", (i - 1) * 34, 0)
        local ic = uf:CreateTexture(nil, "ARTWORK"); ic:SetPoint("TOPLEFT", 2, -2); ic:SetPoint("BOTTOMRIGHT", -2, 2); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local tm = uf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); tm:SetPoint("CENTER"); tm:SetShadowOffset(1, -1)
        uf.icon = ic; uf.time = tm; uf:Hide()
        if HUD.AttachIconTooltip then
            HUD:AttachIconTooltip(uf, function(self) return self._tipInfo end)
        end
        self.upIcons[i] = uf
    end

    -- 6. Compact Secret-Safe Rage Bar + Stance-Swapping Cooldown Bar + Trinkets + Potions + Healthstone
    local barRoot = CreateFrame("Frame", "JJHWarBarRoot", self.root)
    barRoot:SetSize(360, 62)
    barRoot:SetPoint("CENTER", UIParent, "CENTER", 0, -162)
    self.barRoot = barRoot

    local rageBar = CreateFrame("StatusBar", nil, barRoot, C.BACKDROP_TEMPLATE)
    rageBar:SetSize(316, 13)
    rageBar:SetPoint("TOP", 0, 0)
    rageBar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    rageBar:SetStatusBarColor(0.86, 0.16, 0.14, 0.96)
    rageBar:SetMinMaxValues(0, 100)
    local rTxt = rageBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); rTxt:SetPoint("CENTER"); rTxt:SetShadowOffset(1, -1)
    local dumpTxt = rageBar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); dumpTxt:SetPoint("RIGHT", -6, 0); dumpTxt:SetTextColor(1, 0.78, 0.24)
    rageBar.text = rTxt; rageBar.dump = dumpTxt
    self.rageBar = rageBar

    self.barSlots = {}
    for i = 1, 10 do
        local sf = CreateFrame("Frame", nil, barRoot, C.BACKDROP_TEMPLATE)
        sf:SetSize(30, 30)
        sf:SetPoint("TOPLEFT", 6 + (i - 1) * 34, -18)
        local ic = sf:CreateTexture(nil, "ARTWORK"); ic:SetPoint("TOPLEFT", 2, -2); ic:SetPoint("BOTTOMRIGHT", -2, 2); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local cd = CreateFrame("Cooldown", nil, sf, "CooldownFrameTemplate"); cd:SetAllPoints(); cd:SetHideCountdownNumbers(true)
        local cdFS = sf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); cdFS:SetPoint("CENTER"); cdFS:SetShadowOffset(1, -1)
        local kbFS = sf:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); kbFS:SetPoint("BOTTOMRIGHT", -1, 1); kbFS:SetShadowOffset(1, -1)
        local cntFS = sf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); cntFS:SetPoint("TOPRIGHT", -1, -1); cntFS:SetShadowOffset(1, -1)
        sf.icon = ic; sf.cooldown = cd; sf.cdText = cdFS; sf.kb = kbFS; sf.count = cntFS
        sf:Hide()
        self.barSlots[i] = sf
    end

    local stLbl = barRoot:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    stLbl:SetPoint("TOP", barRoot, "BOTTOM", 0, 2)
    self.stanceLabel = stLbl

    -- 7. One-Key Weapon Swap Button (works mid-fight!)
    local swapBtn = CreateFrame("Button", "JJHWarSwapBtn", self.root, C.BACKDROP_TEMPLATE)
    swapBtn:SetSize(40, 28)
    swapBtn:SetPoint("CENTER", UIParent, "CENTER", 96, -112)
    local swFS = swapBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); swFS:SetPoint("CENTER"); swFS:SetText("1H<>2H")
    swapBtn:SetScript("OnClick", function() W:ToggleWeaponSwap() end)
    swapBtn.text = swFS
    self.swapBtn = swapBtn

    -- NO SHIELD! + Trainer Reminder Banners
    local warnFS = self.root:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    warnFS:SetPoint("TOP", shoutF, "BOTTOM", 0, -24)
    warnFS:SetTextColor(1.0, 0.24, 0.20)
    warnFS:SetShadowOffset(2, -2); warnFS:SetShadowColor(0, 0, 0, 0.96)
    self.warnText = warnFS

    -- Register all movable elements in Edit Mode (arrow-key nudgeable!)
    EM:RegisterElement("warArc", { frame = self.specArc, label = "Warrior Spec Arc", group = "war", settingsTab = "war_arcs", getDefaultPos = function() return -112, 0 end, onEditToggle = function(a) state.editShown = a; HUD:WakeUpdate() end, onWheelScale = function(d) local db = GetDB(); db.arcScale = math.max(50, math.min(200, (db.arcScale or 100) + (d > 0 and 10 or -10))); W:ApplyLayout() end })
    EM:RegisterElement("warShout", { frame = self.shoutFrame, label = "Battle Shout", group = "war", settingsTab = "war_procs", getDefaultPos = function() return 0, 128 end })
    EM:RegisterElement("warProcs", { frame = self.procRoot, label = "Procs", group = "war", settingsTab = "war_procs", getDefaultPos = function() return 148, 52 end })
    EM:RegisterElement("warDebuffs", { frame = self.debuffRoot, label = "Mob Debuffs", group = "war", settingsTab = "war_debuffs", getDefaultPos = function() return 168, -26 end })
    EM:RegisterElement("warUpNow", { frame = self.upRoot, label = "Up Now Bar", group = "war", settingsTab = "war_bars", getDefaultPos = function() return 0, -112 end })
    EM:RegisterElement("warBar", { frame = self.barRoot, label = "Rage & Stance Bar", group = "war", settingsTab = "war_bars", getDefaultPos = function() return 0, -162 end })
    EM:RegisterElement("warSwap", { frame = self.swapBtn, label = "Weapon Swap", group = "war", settingsTab = "war_bars", getDefaultPos = function() return 96, -112 end })

    -- Events (zero forbidden events!)
    local ev = CreateFrame("Frame")
    ev:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_POWER_FREQUENT", "player")
    ev:RegisterUnitEvent("UNIT_MAXPOWER", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    ev:RegisterUnitEvent("UNIT_AURA", "player")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_COMBAT", "target")
    ev:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
    ev:RegisterEvent("BAG_UPDATE_DELAYED")
    ev:RegisterEvent("PLAYER_LEVEL_UP")
    ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
        if event == "UNIT_POWER_UPDATE" or event == "UNIT_POWER_FREQUENT" or event == "UNIT_MAXPOWER" then
            if arg1 == "player" then SyncRage(); HUD:WakeUpdate() end
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" and arg1 == "player" and arg3 then
            OnSpellSucceeded(arg3)
        elseif event == "UNIT_COMBAT" and arg1 == "target" and not C.IsSecret(arg2) then
            -- Backport from ForeverWarriorHUD: cancel debuff timers on DODGE/PARRY/MISS/RESIST/IMMUNE!
            if arg2 == "DODGE" or arg2 == "PARRY" or arg2 == "MISS" or arg2 == "RESIST" or arg2 == "IMMUNE" or arg2 == "EVADE" or arg2 == "DEFLECT" or arg2 == "REFLECT" then
                local now = GetTime()
                for dName, pend in pairs(state.pendingDebuffs) do
                    if (now - pend.time) <= 0.35 then
                        if state.mobTimers[pend.guid] then
                            state.mobTimers[pend.guid][dName] = pend.prev
                        end
                        state.pendingDebuffs[dName] = nil
                    end
                end
            end
        elseif event == "UNIT_AURA" and arg1 == "player" then
            if not InCombatLockdown() then SyncOOCBuffs() end
        elseif event == "UPDATE_SHAPESHIFT_FORM" then
            SyncStance(); HUD:WakeUpdate()
        elseif event == "BAG_UPDATE_DELAYED" then
            ScanBags()
        elseif event == "PLAYER_EQUIPMENT_CHANGED" then
            RefreshShield()
        elseif event == "PLAYER_LEVEL_UP" and GetDB().showTrainerWarn then
            state.trainerText = "New Warrior skills at Trainer!"
            state.trainerUntil = GetTime() + 14
            HUD:WakeUpdate()
        end
    end)
    self.eventFrame = ev

    state.spec = SD.GetEffectiveSpec()
    state.racialDef, state.racialByName = C.GetPlayerRacialInfo()
    RefreshShield(); SyncStance(); SyncRage(); SyncOOCBuffs(); ScanBags(); ScanPartyShout()
    self:ApplyLayout()
end

function W:ApplyLayout()
    if not self.root then return end
    local db = GetDB()
    self.specArc:SetScaleFactor((db.arcScale or 100) / 100)
    ApplyFrameBorder(self.shoutFrame)
    ApplyFrameBorder(self.rageBar)
    ApplyFrameBorder(self.swapBtn)
    for _, pf in ipairs(self.procIcons) do ApplyFrameBorder(pf) end
    for _, b in ipairs(self.debuffBars) do ApplyFrameBorder(b) end
    for _, uf in ipairs(self.upIcons) do ApplyFrameBorder(uf) end
    for _, sf in ipairs(self.barSlots) do ApplyFrameBorder(sf) end

    -- Edge-aligned spikes & shockwave layers (no top crest!)
    local artOn = (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false) and (db.animations ~= "OFF")
    if artOn then
        local sc = (JimJimHUDDB.arcRadius or 155) / 155.0
        local aw, ah, off = 256 * sc, 512 * sc, 105 * sc
        self.hornLeft:SetSize(aw, ah); self.hornLeft:ClearAllPoints(); self.hornLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0); self.hornLeft:Show()
        self.hornRight:SetSize(aw, ah); self.hornRight:ClearAllPoints(); self.hornRight:SetPoint("LEFT", self.root, "CENTER", off, 0); self.hornRight:Show()
        self.roarLeft:SetSize(aw, ah); self.roarLeft:ClearAllPoints(); self.roarLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0); self.roarLeft:Show()
        self.roarRight:SetSize(aw, ah); self.roarRight:ClearAllPoints(); self.roarRight:SetPoint("LEFT", self.root, "CENTER", off, 0); self.roarRight:Show()
    else
        self.hornLeft:Hide(); self.hornRight:Hide(); self.roarLeft:Hide(); self.roarRight:Hide()
    end

    self.swapBtn:SetShown(db.showSwapBtn ~= false)
end

function W:IsIdle()
    if HUD.testMode or state.editShown then return false end
    if state.roarStart > 0 and (GetTime() - state.roarStart) < state.roarDur then return false end
    if state.sbActive or state.ssActive or state.racialActive then return false end
    return true
end

function W:OnUpdate(elapsed)
    if not self.root then return end
    local db = GetDB()
    local now = GetTime()
    SyncRage()

    if HUD.inCombat then
        state.lastCMScan = state.lastCMScan + elapsed
        if state.lastCMScan >= 0.12 then state.lastCMScan = 0; SyncCombatTracked(now) end
    else
        state.lastPartyScan = state.lastPartyScan + elapsed
        if state.lastPartyScan >= 3.0 then state.lastPartyScan = 0; ScanPartyShout() end
    end

    -- 1. Left Spec Arc + Ghost Arc + Thin Inner Racial Arc
    if db.showSpecArc then
        local roleTank = self:IsTankRole()
        if HUD.testMode or state.editShown then
            if roleTank then
                self.specArc:SetSpecMode(2, 0.86, 0.88, 0.94)
                self.specArc:SetState(true, 0.72, 1, "1 block")
            elseif state.spec == "Arms" then
                self.specArc:SetSpecMode(5, 1.00, 0.82, 0.24)
                self.specArc:SetState(true, 0.80, 4, "4 strikes")
            else
                self.specArc:SetSpecMode(1, 0.92, 0.22, 0.18)
                self.specArc:SetState(true, 0.65, 1, "Enrage")
            end
            if db.showRacialArc and state.racialDef then
                self.specArc:SetRacialState(true, 0.65, math.ceil(state.racialDef.dur * 0.65), state.racialDef.name, state.racialDef.color[1], state.racialDef.color[2], state.racialDef.color[3])
            end
            self.specArc:Show()
        elseif roleTank and state.sbActive and state.sbEnd > now then
            self.specArc:SetSpecMode(2, 0.86, 0.88, 0.94)
            self.specArc:SetState(true, (state.sbEnd - now) / 7, state.sbCharges, state.sbCharges .. (state.sbCharges == 1 and " block" or " blocks"))
            self.specArc:Show()
            if HUD.inCombat and HUD.RunReport then HUD.RunReport:AddUptime("shieldBlockUp", elapsed) end
        elseif state.spec == "Arms" and state.ssActive and state.ssEnd > now then
            self.specArc:SetSpecMode(5, 1.00, 0.82, 0.24)
            self.specArc:SetState(true, (state.ssEnd - now) / 20, state.ssCharges, state.ssCharges .. " left")
            self.specArc:Show()
        elseif state.spec == "Fury" and ((state.dwActive and state.dwEnd > now) or (state.enrageActive and state.enrageEnd > now)) then
            local eEnd = state.dwActive and state.dwEnd or state.enrageEnd
            local eDur = state.dwActive and 30 or 12
            self.specArc:SetSpecMode(1, 0.94, 0.24, 0.20)
            self.specArc:SetState(true, (eEnd - now) / eDur, 1, state.dwActive and "Death Wish" or "Enrage")
            self.specArc:Show()
        elseif db.showGhostArcs and HUD.inCombat then
            local gSpell = roleTank and "Shield Block" or (state.spec == "Arms" and "Sweeping Strikes" or "Death Wish")
            local known = C.IsSpellKnownByName(gSpell)
            local onCD = known and C.ApplySpellCooldown(nil, nil, known.spellID)
            if known and not onCD then
                local gr, gg, gb = roleTank and 0.86 or 1.0, roleTank and 0.88 or 0.78, roleTank and 0.94 or 0.24
                self.specArc:SetSpecMode(roleTank and 2 or (state.spec == "Arms" and 5 or 1), gr, gg, gb)
                self.specArc:SetGhostMode(true, gr, gg, gb, "ready")
                self.specArc:Show()
            else
                self.specArc:Hide()
            end
        else
            self.specArc:Hide()
        end

        if not (HUD.testMode or state.editShown) then
            if db.showRacialArc and state.racialActive and state.racialEnd > now then
                self.specArc:SetRacialState(true, (state.racialEnd - now) / state.racialDur, state.racialEnd - now, state.racialName, state.racialColor[1], state.racialColor[2], state.racialColor[3])
                self.specArc:Show()
            else
                self.specArc:SetRacialState(false)
            end
        end
        self.specArc:UpdateAnimation(elapsed)
    else
        self.specArc:Hide()
    end

    -- 2. Battle Shout Centerpiece
    if db.showShout then
        local rem = state.shoutActive and math.max(0, state.shoutEnd - now) or 0
        if rem > 0 or HUD.testMode or state.editShown then
            if rem > 0 and HUD.inCombat and HUD.RunReport then HUD.RunReport:AddUptime("battleShoutUp", elapsed) end
            local rShow = (HUD.testMode or state.editShown) and 112 or rem
            self.shoutFrame.icon:SetDesaturated(false)
            self.shoutFrame.timer:SetText(string.format("%d:%02d", math.floor(rShow / 60), math.floor(rShow % 60)))
            self.shoutFrame.timer:SetTextColor(rShow <= (db.shoutWarnSec or 15) and 1 or 0.34, rShow <= (db.shoutWarnSec or 15) and 0.34 or 0.92, rShow <= (db.shoutWarnSec or 15) and 0.24 or 0.44)
        else
            self.shoutFrame.icon:SetDesaturated(true)
            self.shoutFrame.timer:SetText(HUD.inCombat and "SHOUT!" or "")
            self.shoutFrame.timer:SetTextColor(1, 0.30, 0.22)
        end
        self.shoutFrame.kb:SetText(db.showKeybinds and C.FindSpellKeybind("Battle Shout") or "")
        if #state.shoutMissingNames > 0 and not HUD.inCombat then
            self.shoutFrame.missing:SetText("Missing: " .. table.concat(state.shoutMissingNames, ", "))
        else
            self.shoutFrame.missing:SetText("")
        end
        self.shoutFrame:Show()
    else
        self.shoutFrame:Hide()
    end

    -- 3. Reactive Procs with keybinds & wrong-stance cues
    if db.showProcs then
        local xIdx = 0
        for _, pf in ipairs(self.procIcons) do
            local pd = pf.def
            local showIt = false
            local cueTxt = ""
            if HUD.testMode or state.editShown then
                showIt = (xIdx < 3)
                cueTxt = (pd.name == "Overpower") and "Battle!" or pd.name
            else
                local known = C.IsSpellKnownByName(pd.name)
                if known then
                    local onCD = C.ApplySpellCooldown(nil, nil, known.spellID)
                    local usable = C.IsSpellUsable(known.spellID)
                    if usable and not onCD then
                        showIt = true
                        if pd.reqStance and state.activeStance ~= pd.reqStance then
                            cueTxt = "|cffffd24c" .. (pd.cue or "") .. "|r"
                        elseif pd.badStance and state.activeStance == pd.badStance then
                            cueTxt = "|cffff6655" .. (pd.cue or "") .. "|r"
                        else
                            cueTxt = pd.name
                        end
                    end
                end
            end
            if showIt then
                pf:ClearAllPoints(); pf:SetPoint("LEFT", self.procRoot, "LEFT", xIdx * 44, 0)
                pf.kb:SetText(db.showKeybinds and C.FindSpellKeybind(pd.name) or "")
                pf.cue:SetText(cueTxt)
                pf:Show()
                xIdx = xIdx + 1
            else
                pf:Hide()
            end
        end
        self.procRoot:Show()
    else
        self.procRoot:Hide()
    end

    -- 4. Per-Mob Debuff Timer Bars (tenths & pulse under 3s!)
    if db.showDebuffs then
        for _, b in ipairs(self.debuffBars) do b:Hide() end
        local tGUID = C.GetUnitGUIDSafe("target")
        local mobMap = (tGUID and state.mobTimers[tGUID]) or nil
        if HUD.testMode or state.editShown then
            self.debuffRoot.header:SetText("Defias Taskmaster")
            local demos = { { n = "Sunder Armor x5", r = 24, d = 30, c = DEBUFF_DEFS[1] }, { n = "Demoralizing Shout", r = 31, d = 45, c = DEBUFF_DEFS[2] }, { n = "Thunder Clap", r = 2.4, d = 30, c = DEBUFF_DEFS[3] } }
            for i, dm in ipairs(demos) do
                local b = self.debuffBars[i]
                b:SetStatusBarColor(dm.c.color[1], dm.c.color[2], dm.c.color[3], 0.92)
                b:SetValue(dm.r / dm.d); b.icon:SetTexture(dm.c.icon); b.name:SetText(dm.n)
                b.time:SetText(dm.r < 3 and string.format("%.1f", dm.r) or tostring(math.ceil(dm.r)))
                b:Show()
            end
            self.debuffRoot:Show()
        elseif mobMap then
            local idx = 0
            self.debuffRoot.header:SetText(C.GetUnitNameSafe("target") or "")
            for _, d in ipairs(DEBUFF_DEFS) do
                local info = mobMap[d.name]
                if info and info.endTime > now and idx < 5 then
                    idx = idx + 1
                    local rem = info.endTime - now
                    local b = self.debuffBars[idx]
                    b:SetStatusBarColor(d.color[1], d.color[2], d.color[3], rem < 3 and (0.55 + 0.45 * math.abs(math.sin(now * 9))) or 0.92)
                    b:SetValue(rem / info.dur); b.icon:SetTexture(d.icon)
                    b.name:SetText(d.name == "Sunder Armor" and (d.name .. " x" .. (info.stacks or 1)) or d.name)
                    b.time:SetText(rem < 3 and string.format("%.1f", rem) or tostring(math.ceil(rem)))
                    b:Show()
                    if HUD.inCombat and HUD.RunReport then
                        if d.name == "Demoralizing Shout" then HUD.RunReport:AddUptime("demoUp", elapsed)
                        elseif d.name == "Thunder Clap" then HUD.RunReport:AddUptime("clapUp", elapsed) end
                    end
                end
            end
            self.debuffRoot:SetShown(idx > 0)
        else
            self.debuffRoot:Hide()
        end
    else
        self.debuffRoot:Hide()
    end

    -- 5. Up Now Active Buff Row
    if db.showUpNow then
        local idx = 0
        for _, u in ipairs(UP_NOW_DEFS) do
            local endT = state.upNowEnd[u.name]
            local active = (endT and endT > now) or ((HUD.testMode or state.editShown) and idx < 2)
            if active and idx < 4 then
                idx = idx + 1
                local uf = self.upIcons[idx]
                uf.icon:SetTexture(u.icon)
                uf.time:SetText(tostring(math.ceil((endT and endT > now) and (endT - now) or (u.dur * 0.6))))
                uf:Show()
            end
        end
        for j = idx + 1, 4 do self.upIcons[j]:Hide() end
        self.upRoot:SetShown(idx > 0)
    else
        self.upRoot:Hide()
    end

    -- 6. Compact Secret-Safe Rage Bar + Stance-Swapping Cooldown Bar + Trinkets/Potions/Healthstone
    local highRage = false
    if db.showRageBar then
        if state.rageSecret then
            self.rageBar:SetMinMaxValues(0, state.rawMaxRage)
            pcall(self.rageBar.SetValue, self.rageBar, state.rawRage)
            pcall(self.rageBar.text.SetFormattedText, self.rageBar.text, "%d", state.rawRage)
            for _, sName in ipairs({ "Mortal Strike", "Bloodthirst", "Shield Slam", "Whirlwind", "Heroic Strike" }) do
                if C.IsSpellKnownByName(sName) and C.IsSpellUsable(sName) then highRage = true; break end
            end
            self.rageBar.dump:SetText(highRage and "DUMP!" or "")
        else
            local rVal = (HUD.testMode or state.editShown) and 65 or state.rage
            self.rageBar:SetMinMaxValues(0, state.maxRage)
            self.rageBar:SetValue(rVal)
            self.rageBar.text:SetText(tostring(rVal))
            highRage = rVal >= (db.rageDumpAt or 60)
            self.rageBar.dump:SetText(highRage and "HS!" or "")
            if rVal >= 100 and HUD.inCombat and HUD.RunReport then
                HUD.RunReport:AddUptime("rageWastedSec", elapsed)
            end
        end
        self.rageBar:Show()
    else
        self.rageBar:Hide()
    end

    if db.showStanceBar then
        local spList = STANCE_BARS[state.activeStance] or STANCE_BARS["Battle Stance"]
        local slotIdx = 0
        for _, spName in ipairs(spList) do
            local known = C.IsSpellKnownByName(spName)
            if known and slotIdx < 7 then
                slotIdx = slotIdx + 1
                local sf = self.barSlots[slotIdx]
                sf.icon:SetTexture(known.icon)
                local onCD = C.ApplySpellCooldown(sf.cooldown, sf.cdText, known.spellID)
                sf.icon:SetDesaturated(onCD and true or false)
                sf.kb:SetText(db.showKeybinds and C.FindSpellKeybind(spName) or "")
                sf.count:SetText("")
                sf:Show()
            end
        end
        if db.showConsumables then
            state.lastBagScan = state.lastBagScan + elapsed
            if state.lastBagScan >= 1.5 then state.lastBagScan = 0; ScanBags() end
            for _, tSlot in ipairs({ 13, 14 }) do
                local tex = GetInventoryItemTexture and GetInventoryItemTexture("player", tSlot)
                if tex and not C.IsSecret(tex) and slotIdx < 10 then
                    slotIdx = slotIdx + 1
                    local sf = self.barSlots[slotIdx]
                    sf.icon:SetTexture(tex); sf.kb:SetText(""); sf.count:SetText(""); sf.cdText:SetText(""); sf:Show()
                end
            end
            if state.potionInfo and slotIdx < 10 then
                slotIdx = slotIdx + 1
                local sf = self.barSlots[slotIdx]
                sf.icon:SetTexture(state.potionInfo.icon); sf.count:SetText(tostring(state.potionInfo.count)); sf.kb:SetText(""); sf.cdText:SetText(""); sf:Show()
            end
            if state.hsInfo and slotIdx < 10 then
                slotIdx = slotIdx + 1
                local sf = self.barSlots[slotIdx]
                sf.icon:SetTexture(state.hsInfo.icon); sf.count:SetText(tostring(state.hsInfo.count)); sf.kb:SetText(""); sf.cdText:SetText(""); sf:Show()
            end
        end
        for j = slotIdx + 1, 10 do self.barSlots[j]:Hide() end
        self.stanceLabel:SetText(state.activeStance)
        self.barRoot:Show()
    else
        self.barRoot:Hide()
    end

    -- NO SHIELD! & Level-Up Trainer warning
    if db.showNoShieldWarn and self:IsTankRole() and state.activeStance == "Defensive Stance" and not state.hasShield then
        self.warnText:SetText("NO SHIELD!")
    elseif state.trainerText and now < state.trainerUntil then
        self.warnText:SetText(state.trainerText)
    else
        self.warnText:SetText("")
    end

    -- 7. Signature Warcry Shockwave & High-Rage Crimson Simmer Animations (KEPT!)
    if self.hornLeft and self.roarLeft and (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false) and (db.animations ~= "OFF") then
        local R = JimJimHUDDB.arcRadius or 155
        local sc = R / 155.0
        local off = 105 * sc
        local dAlpha = (JimJimHUDDB and JimJimHUDDB.designAlpha) or 0.90
        local animScale = (db.animations == "REDUCED") and 0.55 or 1.0
        state.roarPhase = state.roarPhase + elapsed * 4.6
        local baseA = (HUD.inCombat or HUD.testMode or state.editShown) and 0.92 or 0.42
        self.hornLeft:SetAlpha(math.min(1, baseA * dAlpha * animScale))
        self.hornRight:SetAlpha(math.min(1, baseA * dAlpha * animScale))

        local rAge = now - (state.roarStart or 0)
        if state.roarStart > 0 and rAge >= 0 and rAge < state.roarDur then
            local p = rAge / state.roarDur
            local exp = 1.0 + 0.18 * p
            local drift = 18 * p * sc
            local a = (1.0 - p) * 0.95 * dAlpha * animScale
            local rc = state.roarColor
            self.roarLeft:SetSize(256 * sc * exp, 512 * sc * exp); self.roarLeft:ClearAllPoints(); self.roarLeft:SetPoint("RIGHT", self.root, "CENTER", -off - drift, 0)
            self.roarLeft:SetVertexColor(rc[1], rc[2], rc[3]); self.roarLeft:SetAlpha(a)
            self.roarRight:SetSize(256 * sc * exp, 512 * sc * exp); self.roarRight:ClearAllPoints(); self.roarRight:SetPoint("LEFT", self.root, "CENTER", off + drift, 0)
            self.roarRight:SetVertexColor(rc[1], rc[2], rc[3]); self.roarRight:SetAlpha(a)
        elseif HUD.inCombat and highRage then
            local w = 0.5 + 0.5 * math.sin(state.roarPhase)
            local breath = 1.0 + 0.05 * w
            local a = (0.38 + 0.44 * w) * dAlpha * animScale
            self.roarLeft:SetSize(256 * sc * breath, 512 * sc * breath); self.roarLeft:ClearAllPoints(); self.roarLeft:SetPoint("RIGHT", self.root, "CENTER", -off, 0)
            self.roarLeft:SetVertexColor(1.0, 0.16, 0.08); self.roarLeft:SetAlpha(a)
            self.roarRight:SetSize(256 * sc * breath, 512 * sc * breath); self.roarRight:ClearAllPoints(); self.roarRight:SetPoint("LEFT", self.root, "CENTER", off, 0)
            self.roarRight:SetVertexColor(1.0, 0.16, 0.08); self.roarRight:SetAlpha(a)
        else
            self.roarLeft:SetAlpha(0); self.roarRight:SetAlpha(0)
        end
    end
end

function W:UpdateTestMode(t, elapsed)
    if (t % 3.5) < elapsed then TriggerWarcryPulse(1.0, 0.30, 0.12, 1.25) end
    self:OnUpdate(elapsed)
end

function W:OnSpecChanged() state.spec = SD.GetEffectiveSpec(); self:ApplyLayout() end
function W:OnSpellsOrTalentsChanged() state.spec = SD.GetEffectiveSpec(); RefreshShield(); self:ApplyLayout() end
function W:OnCombatChanged(inCombat) if not inCombat then SyncOOCBuffs(); ScanPartyShout() end end
function W:OnTestModeChanged() self:ApplyLayout() end

function W:HandleSlashCommand(cmd, arg)
    if cmd == "swap" then
        arg = (arg or ""):lower()
        if arg == "tank" or arg == "two" then self:SaveWeaponSet(arg)
        else self:ToggleWeaponSwap() end
        return true
    end
    return false
end

function W:BuildRunReportRows(summary, role)
    local m = summary.metrics
    local ct = math.max(1, m.combatTime or 1)
    local shoutPct = math.min(100, math.floor((m.battleShoutUp or 0) / ct * 100 + 0.5))
    if role == "TANK" then
        local aggPct = (m.aggroTotal > 0) and math.floor(m.aggroHeld / m.aggroTotal * 100 + 0.5) or 100
        local demoPct = math.min(100, math.floor((m.demoUp or 0) / ct * 100 + 0.5))
        local clapPct = math.min(100, math.floor((m.clapUp or 0) / ct * 100 + 0.5))
        local sbPct = math.min(100, math.floor((m.shieldBlockUp or 0) / ct * 100 + 0.5))
        local waste = math.floor(m.rageWastedSec or 0)
        return {
            { label = "Holding aggro",       pct = aggPct,   valueText = aggPct .. "% of the time", note = string.format("%d times a mob got loose", m.aggroLost or 0) },
            { label = "Battle Shout uptime", pct = shoutPct, valueText = shoutPct .. "%", note = shoutPct >= 95 and "never dropped" or "refresh before drop" },
            { label = "Revenge",             pct = (m.revengeUsed or 0) > 0 and 86 or 50, valueText = (m.revengeUsed or 0) .. " used", note = "great threat per rage" },
            { label = "Sunder Armor",        pct = summary.pullCount > 0 and math.min(100, math.floor((m.sunderPulls5 or 0) / summary.pullCount * 100)) or 80, valueText = string.format("5 stacks in %d/%d pulls", m.sunderPulls5 or 0, summary.pullCount or 0), note = "" },
            { label = "Demo Shout uptime",   pct = demoPct,  valueText = demoPct .. "%", note = "" },
            { label = "Thunder Clap uptime", pct = clapPct,  valueText = clapPct .. "%", note = clapPct < 80 and "re-clap sooner on big pulls" or "" },
            { label = "Rage wasted",         pct = math.max(10, 100 - waste * 2), valueText = waste .. " seconds at 100", note = waste > 10 and "Heroic Strike more when capped" or "clean rage spending" },
            { label = "Taunts",              pct = (m.tauntsFailed or 0) == 0 and 100 or 65, valueText = string.format("%d used, %d resisted", m.tauntsUsed or 0, m.tauntsFailed or 0), note = "" },
            { label = "Shield Block",        pct = sbPct,    valueText = string.format("%d casts (%d%% up)", m.shieldBlockCasts or 0, sbPct), note = "" },
            { label = "Big buttons",         pct = 90,       valueText = string.format("%d interrupts, Shield Wall x%d", m.interrupts or 0, m.shieldWall or 0), note = "" },
        }
    else
        return {
            { label = "Battle Shout uptime", pct = shoutPct, valueText = shoutPct .. "%", note = shoutPct >= 95 and "never dropped" or "keep it rolling" },
            { label = "Overpower",           pct = (m.overpowerUsed or 0) > 0 and 88 or 55, valueText = (m.overpowerUsed or 0) .. " used", note = "free high-crit swings" },
            { label = "Execute",             pct = (m.executeUsed or 0) > 0 and 90 or 60, valueText = (m.executeUsed or 0) .. " used", note = "sub-20% finishers" },
            { label = "Rend",                pct = (m.rendUsed or 0) > 0 and 82 or 55, valueText = (m.rendUsed or 0) .. " used", note = "" },
            { label = "Interrupts",          pct = (m.interrupts or 0) > 0 and 92 or 65, valueText = tostring(m.interrupts or 0), note = "Pummel / Shield Bash" },
        }
    end
end

function W:BuildSidebarTabs(O)
    local db = GetDB()
    O.AddTab("war_arcs", "Warrior Arcs", "Interface\\Icons\\Ability_Defend", function(p)
        O.CreateSectionHeader(p, "Role & Spec Arc", 0, -4, 452)
        O.CreateDropdown(p, "Role", "AUTO reads your shield & talents.", 0, -26, 214,
            { { value = "AUTO", label = "Auto (Shield)" }, { value = "TANK", label = "Tank" }, { value = "DPS", label = "DPS" } },
            function() return db.role end, function(v) db.role = v; W:ApplyLayout() end)
        O.CreateDropdown(p, "Animations", "Warcry shout shockwaves & rage simmer.", 234, -26, 214,
            { { value = "FULL", label = "Full" }, { value = "REDUCED", label = "Reduced" }, { value = "OFF", label = "Off" } },
            function() return db.animations end, function(v) db.animations = v; W:ApplyLayout() end)
        O.CreateToggle(p, "Show Spec Arc", "Prot: Shield Block (2), Arms: Sweeping Strikes (5), Fury: Enrage/DW.", 0, -54, 214, function() return db.showSpecArc end, function(v) db.showSpecArc = v end)
        O.CreateToggle(p, "Ghost arcs", "Breathing outline when ability is ready & off CD.", 234, -54, 214, function() return db.showGhostArcs end, function(v) db.showGhostArcs = v end)
        O.CreateToggle(p, "Inner racial arc", "Countdown active racial inside the left arc.", 0, -82, 214, function() return db.showRacialArc end, function(v) db.showRacialArc = v end)
        O.CreateToggle(p, "Forged Plate & Shockwave art", "Toggle forged plate armor crest & shout glow.", 234, -82, 214, function() return db.showClassArt end, function(v) db.showClassArt = v; W:ApplyLayout() end)
        O.CreateStepper(p, "Arc scale", "Scale the segmented spec arc.", 0, -114, 214, 50, 200, 10, "%d%%", function() return db.arcScale end, function(v) db.arcScale = v; W:ApplyLayout() end)
        O.CreateSectionHeader(p, "Border Style & Color", 0, -154, 452)
        O.CreateDropdown(p, "Border style", "8 border presets.", 0, -176, 214, BORDER_STYLES, function() return db.borderStyle end, function(v) db.borderStyle = v; W:ApplyLayout() end)
        O.CreateDropdown(p, "Border color", "7 border colors.", 234, -176, 214, BORDER_COLORS, function() return db.borderColor end, function(v) db.borderColor = v; W:ApplyLayout() end)
    end)

    O.AddTab("war_procs", "Shout & Procs", "Interface\\Icons\\Ability_Warrior_BattleShout", function(p)
        O.CreateSectionHeader(p, "Battle Shout", 0, -4, 452)
        O.CreateToggle(p, "Show Battle Shout", "Centerpiece timer & missing warning.", 0, -26, 214, function() return db.showShout end, function(v) db.showShout = v end)
        O.CreateToggle(p, "Missing in party list", "List allies missing Battle Shout OOC.", 234, -26, 214, function() return db.showPartyMissingShout end, function(v) db.showPartyMissingShout = v end)
        O.CreateStepper(p, "Low warning (sec)", "Warn before Battle Shout drops.", 0, -56, 214, 5, 40, 5, "%ds", function() return db.shoutWarnSec end, function(v) db.shoutWarnSec = v end)
        O.CreateSectionHeader(p, "Procs", 0, -96, 452)
        O.CreateToggle(p, "Show reactive procs", "Revenge, Shield Slam, Overpower, Execute, VR, Slam.", 0, -118, 240, function() return db.showProcs end, function(v) db.showProcs = v end)
        O.CreateToggle(p, "Show keybinds on icons", "Reads direct spells and macros.", 254, -118, 196, function() return db.showKeybinds end, function(v) db.showKeybinds = v end)
    end)

    O.AddTab("war_debuffs", "Mob Debuffs", "Interface\\Icons\\Ability_Warrior_Sunder", function(p)
        O.CreateSectionHeader(p, "Per-Mob Debuff Tracking", 0, -4, 452)
        O.CreateToggle(p, "Show debuff timer bars", "Sunder, Demo, Thunder Clap (4-mob cap), Rend, Hamstring, Disarm.", 0, -26, 360, function() return db.showDebuffs end, function(v) db.showDebuffs = v end)
        local note = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        note:SetPoint("TOPLEFT", 0, -60); note:SetText("Timers track per mob GUID — tabbing between mobs swaps live timers instantly.")
    end)

    O.AddTab("war_bars", "Bars & Swap", "Interface\\Icons\\INV_Sword_04", function(p)
        O.CreateSectionHeader(p, "Rage, Stance Bar & Up Now", 0, -4, 452)
        O.CreateToggle(p, "Show Rage bar", "Compact secret-safe horizontal Rage bar.", 0, -26, 214, function() return db.showRageBar end, function(v) db.showRageBar = v end)
        O.CreateStepper(p, "Rage dump hint", "Show HS! above this Rage.", 234, -26, 214, 40, 95, 5, "%d", function() return db.rageDumpAt end, function(v) db.rageDumpAt = v end)
        O.CreateToggle(p, "Show stance CD bar", "Swaps automatically per stance.", 0, -56, 214, function() return db.showStanceBar end, function(v) db.showStanceBar = v end)
        O.CreateToggle(p, "Trinkets, pots & HS", "Healthstone shown only while carried.", 234, -56, 214, function() return db.showConsumables end, function(v) db.showConsumables = v end)
        O.CreateToggle(p, "Show Up Now row", "Counts down active Shield Wall / Last Stand / Death Wish / etc.", 0, -84, 300, function() return db.showUpNow end, function(v) db.showUpNow = v end)
        O.CreateSectionHeader(p, "Weapon Swap & Reminders", 0, -120, 452)
        O.CreateToggle(p, "Weapon swap button", "1H/Shield <-> 2H mid-fight.", 0, -142, 214, function() return db.showSwapBtn end, function(v) db.showSwapBtn = v; W:ApplyLayout() end)
        O.CreateToggle(p, "NO SHIELD! warning", "Alerts in Defensive Stance without a shield.", 234, -142, 214, function() return db.showNoShieldWarn end, function(v) db.showNoShieldWarn = v end)
        O.CreateToggle(p, "Trainer reminder", "Reminds on level-up.", 0, -170, 214, function() return db.showTrainerWarn end, function(v) db.showTrainerWarn = v end)
        O.CreateActionButton(p, "Save Tank Set", 0, -208, 130, 24, function() W:SaveWeaponSet("tank") end)
        O.CreateActionButton(p, "Save 2H Set", 140, -208, 130, 24, function() W:SaveWeaponSet("two") end)
    end)
end

function W:PrintDebug()
    HUD:Print(string.format("Warrior v2: Spec=%s TankRole=%s Shield=%s Stance=%s Rage=%d(sec=%s) Racial=%s",
        tostring(state.spec), tostring(self:IsTankRole()), tostring(state.hasShield), tostring(state.activeStance),
        state.rage, tostring(state.rageSecret), tostring(state.racialDef and state.racialDef.name)))
end
