-- JimJimHUD: Core Ready Check Companion — Universal Raid & Dungeon Readiness (All Classes!)
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector
local EM = HUD.EditMode

HUD.ReadyCheck = {}
local RC = HUD.ReadyCheck

local DEFAULT_RC_DB = {
    enabled = true,
    autoOpenOnReadyCheck = true,
    autoCloseOnFinish = true,
    expiringMinutes = 5,
    groupBuffMode = "auto", -- "auto", "always", "never"
    required = {
        wellfed = true,
        flask = false,
        elixir = false,
        coating = false,
        int = true,
        fort = true,
        motw = true,
        spirit = false,
        kings = true,
        salv = false,
        battleShout = false,
        fishingRod = true,
        classEssentials = true,
    },
}

local STATUS = {
    ready         = { label = "READY",    color = { 0.30, 0.88, 0.48 }, order = 3 },
    missing       = { label = "MISSING",  color = { 0.98, 0.30, 0.26 }, order = 1 },
    expiring      = { label = "EXPIRING", color = { 1.00, 0.74, 0.22 }, order = 2 },
    unknown       = { label = "UNKNOWN",  color = { 0.70, 0.72, 0.78 }, order = 4 },
    optional      = { label = "OPT",      color = { 0.94, 0.74, 0.26 }, order = 5 },
    notApplicable = { label = "N/A",      color = { 0.48, 0.68, 0.84 }, order = 6 },
}

-- Classic + WoW Forever 1.60.1 Well Fed aura IDs (sourced from Warlock_Hud)
local WELL_FED_IDS = {
    [18125] = true, [18141] = true,
    [19705] = true, [19706] = true, [19708] = true, [19709] = true,
    [19710] = true, [19711] = true, [20875] = true, [23697] = true,
    [24799] = true, [24870] = true, [25037] = true, [25694] = true,
    [25722] = true, [25804] = true, [25941] = true,
    [33254] = true, [33256] = true, [33257] = true, [33259] = true,
    [33261] = true, [33263] = true, [33265] = true, [33268] = true,
    [33272] = true, [35272] = true, [40323] = true, [42293] = true,
    [1225771] = true, [1225772] = true, [1225774] = true, [1225769] = true,
    [1225779] = true, [1225780] = true, [1248406] = true, [1248420] = true,
    [1248421] = true, [1248422] = true, [1248688] = true, [1249520] = true,
    [1249521] = true, [1249907] = true,
}

local FLASK_DEFS = {
    ids = { [17628] = true, [17627] = true, [17626] = true, [17629] = true },
    names = { "Supreme Power", "Distilled Wisdom", "Flask of the Titans", "Chromatic Resistance", "Flask of" },
}

local ELIXIR_DEFS = {
    ids = {
        [1250971] = true, [439959] = true, [11390] = true, [16889] = true, -- Arcane / Spell Damage
        [11474] = true, [7844] = true, [26276] = true,                      -- Shadow / Fire Power
        [1250940] = true, [1250942] = true, [1250944] = true, [24363] = true, -- Owl / Mageblood
        [1250932] = true, [1250931] = true, [1250920] = true, [1250797] = true, -- Forever elixirs
        [17538] = true, [11405] = true,                                     -- Mongoose / Giants
    },
    names = { "Arcane Elixir", "Shadow Power", "Fire Power", "Greater Firepower", "Elixir of" },
}

local GROUP_BUFFS = {
    { key = "int",         label = "Arcane Intellect",      provider = "MAGE",    icon = 136090, ids = {1459,1460,1461,10156,10157,23028}, names = {"Arcane Intellect","Arcane Brilliance"} },
    { key = "fort",        label = "Power Word: Fortitude", provider = "PRIEST",  icon = 135987, ids = {1243,1244,1245,2791,10937,10938,21562,21564}, names = {"Power Word: Fortitude","Prayer of Fortitude"} },
    { key = "motw",        label = "Mark of the Wild",      provider = "DRUID",   icon = 136078, ids = {1126,5232,6756,5234,8907,9884,9885,21849,21850}, names = {"Mark of the Wild","Gift of the Wild"} },
    { key = "spirit",      label = "Divine Spirit",         provider = "PRIEST",  icon = 135898, ids = {14752,14818,14819,27841,27681}, names = {"Divine Spirit","Prayer of Spirit"} },
    { key = "kings",       label = "Blessing of Kings",     provider = "PALADIN", icon = 135993, ids = {20217,25898}, names = {"Blessing of Kings","Greater Blessing of Kings"} },
    { key = "salv",        label = "Blessing of Salvation", provider = "PALADIN", icon = "Interface\\Icons\\Spell_Holy_SealOfSalvation", ids = {1038,25895}, names = {"Blessing of Salvation","Greater Blessing of Salvation"} },
    { key = "battleShout", label = "Battle Shout",          provider = "WARRIOR", icon = "Interface\\Icons\\Ability_Warrior_BattleShout", ids = {6673,5242,6192,11549,11550,11551,25289}, names = {"Battle Shout"} },
}

local function GetDB()
    if not JimJimHUDDB then return DEFAULT_RC_DB end
    if type(JimJimHUDDB.readyCheck) ~= "table" then JimJimHUDDB.readyCheck = {} end
    local db = JimJimHUDDB.readyCheck
    for k, v in pairs(DEFAULT_RC_DB) do
        if type(v) == "table" then
            if type(db[k]) ~= "table" then db[k] = {} end
            for sk, sv in pairs(v) do
                if db[k][sk] == nil then db[k][sk] = sv end
            end
        elseif db[k] == nil then
            db[k] = v
        end
    end
    return db
end
RC.GetDB = GetDB

local function FormatDur(sec)
    if type(sec) ~= "number" or sec <= 0 then return "" end
    if sec >= 3600 then return string.format("%dh %dm", math.floor(sec / 3600), math.floor((sec % 3600) / 60)) end
    if sec >= 60 then return string.format("%dm", math.floor(sec / 60)) end
    return string.format("%ds", math.floor(sec))
end

local function ScanPlayerBuffs()
    local byID, byName = {}, {}
    local hidden = false
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        for i = 1, 40 do
            local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
            if not ok or not a then break end
            local sid = C.SafeNumber(a.spellId)
            local nm = C.SafeString(a.name)
            local exp = C.SafeNumber(a.expirationTime) or 0
            local dur = C.SafeNumber(a.duration) or 0
            local icon = (not C.IsSecret(a.icon)) and a.icon or nil
            if sid == nil and nm == nil then
                hidden = true
            else
                local entry = { spellID = sid, name = nm, expires = exp, dur = dur, icon = icon }
                if sid then byID[sid] = entry end
                if nm and not byName[nm] then byName[nm] = entry end
            end
        end
    end
    return byID, byName, hidden
end

local function HasGroupClass(targetClass)
    local _, pCls = UnitClass("player")
    if pCls == targetClass then return true end
    if IsInRaid and C.SafeBool(IsInRaid()) then
        local cnt = GetNumGroupMembers and C.SafeNumber(GetNumGroupMembers()) or 0
        for i = 1, math.min(40, cnt) do
            local _, cls = UnitClass("raid" .. i)
            if cls == targetClass then return true end
        end
    elseif IsInGroup and C.SafeBool(IsInGroup()) then
        local cnt = GetNumGroupMembers and C.SafeNumber(GetNumGroupMembers()) or 0
        for i = 1, math.min(4, math.max(0, cnt - 1)) do
            local _, cls = UnitClass("party" .. i)
            if cls == targetClass then return true end
        end
    end
    return false
end

local function MatchAnyBuff(byID, byName, ids, names)
    if ids then
        for idOrIdx, v in pairs(ids) do
            local id = (type(v) == "number") and v or (v == true and idOrIdx or nil)
            if id and byID[id] then return byID[id] end
        end
    end
    if names then
        for _, pat in ipairs(names) do
            if byName[pat] then return byName[pat] end
            for nm, ent in pairs(byName) do
                if nm:find(pat, 1, true) then return ent end
            end
        end
    end
    return nil
end

local function EvalAuraState(aura, hidden, required, expMin)
    if not required then
        return "optional", aura and (aura.name .. (aura.expires > 0 and (" • " .. FormatDur(aura.expires - GetTime())) or "")) or "Optional"
    end
    if hidden and not aura then return "unknown", "Protected in combat" end
    if not aura then return "missing", "Not active" end
    local rem = (aura.expires > 0) and (aura.expires - GetTime()) or nil
    if rem and rem > 0 and rem < (expMin * 60) then
        return "expiring", string.format("%s • %s", aura.name or "Active", FormatDur(rem))
    end
    return "ready", rem and rem > 0 and string.format("%s • %s", aura.name or "Active", FormatDur(rem)) or (aura.name or "Active")
end

local function IsFishingRodEquipped()
    if InCombatLockdown() or not GetInventoryItemID or not C_Item or not C_Item.GetItemInfoInstant then
        return nil
    end
    local ok, itemID = pcall(GetInventoryItemID, "player", _G.INVSLOT_MAINHAND or 16)
    if not ok or C.IsSecret(itemID) then return nil end
    if not itemID then return false end
    local okI, _, _, _, _, _, _, subclass = pcall(C_Item.GetItemInfoInstant, itemID)
    if not okI or C.IsSecret(subclass) then return nil end
    local fishingSubclass = (Enum and Enum.ItemWeaponSubclass and (Enum.ItemWeaponSubclass.Fishingpole or Enum.ItemWeaponSubclass.FishingPole)) or 20
    return subclass == fishingSubclass
end

RC.previewMode = false
RC.frame = nil

function RC:CollectRows()
    local db = GetDB()
    local req = db.required or {}
    local expMin = db.expiringMinutes or 5
    local byID, byName, hidden = ScanPlayerBuffs()
    local rows = {}

    local function Push(section, label, state, detail, icon, required)
        rows[#rows + 1] = { section = section, label = label, state = state, detail = detail or "", icon = icon or 134400, required = required }
    end

    if self.previewMode then
        Push("Consumables", "Well Fed",              "ready",         "Well Fed • 42m",            134062, true)
        Push("Consumables", "Flask",                 "expiring",      "Supreme Power • 3m",        134821, true)
        Push("Consumables", "Weapon Coating",        "missing",       "No oil/stone/imbue",        135990, true)
        Push("Buffs",       "Arcane Intellect",      "ready",         "Arcane Brilliance • 48m",   136090, true)
        Push("Buffs",       "Power Word: Fortitude", "ready",         "Prayer of Fortitude • 51m", 135987, true)
        Push("Buffs",       "Mark of the Wild",      "missing",       "Not active",                136078, true)
        Push("Buffs",       "Divine Spirit",         "notApplicable", "No Priest in group",        135898, false)
        Push("Essentials",  "Fishing Rod Check",     "ready",         "Combat weapon equipped",    132931, true)
        Push("Essentials",  "Class Essentials",      "unknown",       "Demo preview row",          134075, true)
        return rows
    end

    -- 1. Consumables
    local wf = MatchAnyBuff(byID, byName, WELL_FED_IDS, { "Well Fed", "Satt" })
    local st, dt = EvalAuraState(wf, hidden, req.wellfed, expMin)
    Push("Consumables", "Well Fed", st, dt, (wf and wf.icon) or 134062, req.wellfed)

    local fl = MatchAnyBuff(byID, byName, FLASK_DEFS.ids, FLASK_DEFS.names)
    st, dt = EvalAuraState(fl, hidden, req.flask, expMin)
    Push("Consumables", "Flask", st, dt, (fl and fl.icon) or 134821, req.flask)

    local el = MatchAnyBuff(byID, byName, ELIXIR_DEFS.ids, ELIXIR_DEFS.names)
    st, dt = EvalAuraState(el, hidden, req.elixir, expMin)
    Push("Consumables", "Elixir", st, dt, (el and el.icon) or 134829, req.elixir)

    if GetWeaponEnchantInfo then
        local ok, hasMH, mhExp = pcall(GetWeaponEnchantInfo)
        if ok and not C.IsSecret(hasMH) and not C.IsSecret(mhExp) then
            if hasMH then
                local remSec = (C.SafeNumber(mhExp) or 0) / 1000
                local cst = (req.coating and remSec > 0 and remSec < expMin * 60) and "expiring" or (req.coating and "ready" or "optional")
                Push("Consumables", "Weapon Coating", cst, "Main-hand • " .. FormatDur(remSec), 135990, req.coating)
            else
                Push("Consumables", "Weapon Coating", req.coating and "missing" or "optional", "No MH coating/imbue", 135990, req.coating)
            end
        else
            Push("Consumables", "Weapon Coating", req.coating and "unknown" or "optional", "Hidden in combat", 135990, req.coating)
        end
    end

    -- 2. Group & Raid Buffs
    for _, gb in ipairs(GROUP_BUFFS) do
        local isReq = req[gb.key] == true
        local applicable = true
        if db.groupBuffMode == "never" then
            applicable = false
        elseif db.groupBuffMode == "auto" then
            applicable = HasGroupClass(gb.provider)
        end
        if not applicable then
            Push("Buffs", gb.label, "notApplicable", "No " .. gb.provider:sub(1,1) .. gb.provider:sub(2):lower() .. " in group", gb.icon, false)
        else
            local a = MatchAnyBuff(byID, byName, gb.ids, gb.names)
            local bst, bdt = EvalAuraState(a, hidden, isReq, expMin)
            Push("Buffs", gb.label, bst, bdt, (a and a.icon) or gb.icon, isReq)
        end
    end

    -- 3. Universal Fishing Rod Equipment Check
    local rod = IsFishingRodEquipped()
    if rod == nil then
        Push("Essentials", "Fishing Rod Check", req.fishingRod and "unknown" or "optional", "Unavailable in combat", 132931, req.fishingRod)
    elseif rod == true then
        Push("Essentials", "Fishing Rod Check", req.fishingRod and "missing" or "optional", "Fishing rod equipped!", 132931, req.fishingRod)
    else
        Push("Essentials", "Fishing Rod Check", req.fishingRod and "ready" or "optional", "Combat weapon equipped", 132931, req.fishingRod)
    end

    -- 4. Class-Specific Essentials (delegated to active class module + safe built-ins)
    if req.classEssentials ~= false then
        if HUD.activeModule and HUD.activeModule.BuildReadyCheckRows then
            local extra = HUD.activeModule:BuildReadyCheckRows(byID, byName, hidden, expMin)
            if type(extra) == "table" then
                for _, r in ipairs(extra) do
                    Push("Essentials", r.label, r.state or "optional", r.detail or "", r.icon or 134400, r.required ~= false)
                end
            end
        else
            local cls = SD.GetPlayerClass()
            if cls == "PALADIN" then
                local aura = MatchAnyBuff(byID, byName, nil, { "Aura" })
                Push("Essentials", "Paladin Aura", aura and "ready" or "missing", aura and aura.name or "No Aura active", "Interface\\Icons\\Spell_Holy_DevotionAura", true)
            elseif cls == "SHAMAN" then
                local sh = MatchAnyBuff(byID, byName, nil, { "Lightning Shield", "Water Shield", "Earth Shield" })
                Push("Essentials", "Shaman Shield", sh and "ready" or "missing", sh and sh.name or "Missing Shield", "Interface\\Icons\\Spell_Nature_LightningShield", true)
                local ankh = C.GetItemCountByID(17030)
                Push("Essentials", "Ankh (Reincarnation)", ankh > 0 and "ready" or "missing", "x" .. ankh, "Interface\\Icons\\INV_Jewelry_Talisman_06", true)
            elseif cls == "MAGE" then
                local arm = MatchAnyBuff(byID, byName, nil, { "Ice Armor", "Frost Armor", "Mage Armor" })
                Push("Essentials", "Mage Armor", arm and "ready" or "missing", arm and arm.name or "Missing Armor", "Interface\\Icons\\Spell_MageArmor", true)
                local ap = C.GetItemCountByID(17020)
                Push("Essentials", "Arcane Powder", ap >= 5 and "ready" or "expiring", "x" .. ap, "Interface\\Icons\\INV_Misc_Dust_01", true)
            end
        end
    end

    return rows
end

local function BuildFrame()
    if RC.frame then return RC.frame end
    local f = CreateFrame("Frame", "JimJimHUDReadyCheckFrame", UIParent, C.BACKDROP_TEMPLATE)
    f:SetSize(356, 420)
    f:SetPoint("CENTER", UIParent, "CENTER", 320, 40)
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()
    table.insert(UISpecialFrames, "JimJimHUDReadyCheckFrame")
    if f.SetBackdrop then
        f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1.5 })
        f:SetBackdropColor(0.05, 0.05, 0.08, 0.95)
        f:SetBackdropBorderColor(0.68, 0.56, 0.30, 0.95)
    end

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText("Ready Check Companion")
    f.title = title

    local summary = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    summary:SetPoint("TOPLEFT", 12, -28)
    f.summary = summary

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -3, -3)
    close:SetScript("OnClick", function() RC.previewMode = false; f:Hide() end)

    local rowsContainer = CreateFrame("Frame", nil, f)
    rowsContainer:SetPoint("TOPLEFT", 10, -48)
    rowsContainer:SetPoint("BOTTOMRIGHT", -10, 38)
    f.rowFrames = {}
    for i = 1, 20 do
        local r = CreateFrame("Frame", nil, rowsContainer)
        r:SetSize(336, 19)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * 20)
        r.bg = r:CreateTexture(nil, "BACKGROUND")
        r.bg:SetAllPoints()
        r.bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.04 or 0.015)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(16, 16)
        r.icon:SetPoint("LEFT", 2, 0)
        r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.label = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.label:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
        r.label:SetWidth(134); r.label:SetJustifyH("LEFT"); r.label:SetWordWrap(false)
        r.detail = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        r.detail:SetPoint("LEFT", r.label, "RIGHT", 4, 0)
        r.detail:SetWidth(116); r.detail:SetJustifyH("LEFT"); r.detail:SetWordWrap(false)
        r.badge = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        r.badge:SetPoint("RIGHT", -4, 0)
        r:Hide()
        f.rowFrames[i] = r
    end

    local refBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    refBtn:SetSize(88, 22)
    refBtn:SetPoint("BOTTOMLEFT", 12, 10)
    refBtn:SetText("Refresh")
    refBtn:SetScript("OnClick", function() RC:Refresh() end)

    local prevBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    prevBtn:SetSize(96, 22)
    prevBtn:SetPoint("LEFT", refBtn, "RIGHT", 8, 0)
    prevBtn:SetText("Preview")
    prevBtn:SetScript("OnClick", function()
        RC.previewMode = not RC.previewMode
        RC:Refresh()
    end)

    local note = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("BOTTOMRIGHT", -12, 14)
    note:SetText("Info only")

    RC.frame = f
    if EM then
        EM:RegisterElement("readyCheck", {
            frame = f, label = "Ready Check Companion",
            getDefaultPos = function() return 320, 40 end,
            settingsTab = "readycheck",
            onEditToggle = function(active)
                if active then RC:Refresh(); f:Show() end
            end,
        })
    end
    return f
end

function RC:Refresh()
    local f = BuildFrame()
    local rows = self:CollectRows()
    local nReady, nMiss, nExp = 0, 0, 0
    for _, r in ipairs(rows) do
        if r.state == "ready" then nReady = nReady + 1
        elseif r.state == "missing" then nMiss = nMiss + 1
        elseif r.state == "expiring" then nExp = nExp + 1 end
    end
    table.sort(rows, function(a, b)
        local oa = (STATUS[a.state] and STATUS[a.state].order) or 9
        local ob = (STATUS[b.state] and STATUS[b.state].order) or 9
        if oa ~= ob then return oa < ob end
        return a.label < b.label
    end)

    f.summary:SetText(string.format("|cff4ade80%d Ready|r  •  |cffff5555%d Missing|r  •  |cffffc040%d Expiring|r%s",
        nReady, nMiss, nExp, self.previewMode and "  |cff99bbff(Preview)|r" or ""))

    local shown = math.min(#rows, 20)
    for i = 1, 20 do
        local rf = f.rowFrames[i]
        local d = rows[i]
        if d then
            local st = STATUS[d.state] or STATUS.unknown
            rf.icon:SetTexture(d.icon or 134400)
            rf.label:SetText(d.label)
            rf.detail:SetText(d.detail or "")
            rf.badge:SetText(st.label)
            rf.badge:SetTextColor(st.color[1], st.color[2], st.color[3])
            rf:Show()
        else
            rf:Hide()
        end
    end
    f:SetHeight(math.max(180, 96 + shown * 20))
end

function RC:Show(preview)
    if preview ~= nil then self.previewMode = preview and true or false end
    local f = BuildFrame()
    self:Refresh()
    f:Show()
end

function RC:Toggle()
    local f = BuildFrame()
    if f:IsShown() then
        self.previewMode = false
        f:Hide()
    else
        self:Show(false)
    end
end

function RC:Init()
    BuildFrame()
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("READY_CHECK")
    ev:RegisterEvent("READY_CHECK_FINISHED")
    ev:RegisterUnitEvent("UNIT_AURA", "player")
    ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    ev:RegisterEvent("BAG_UPDATE_DELAYED")
    ev:RegisterEvent("GROUP_ROSTER_UPDATE")
    ev:SetScript("OnEvent", function(_, event)
        local db = GetDB()
        if not db.enabled then return end
        if event == "READY_CHECK" then
            if db.autoOpenOnReadyCheck then
                RC.previewMode = false
                RC:Show(false)
            end
        elseif event == "READY_CHECK_FINISHED" then
            if db.autoCloseOnFinish and (not RC.previewMode) and RC.frame then
                RC.frame:Hide()
            end
        elseif RC.frame and RC.frame:IsShown() and (not RC.previewMode) then
            RC:Refresh()
        end
    end)
end
