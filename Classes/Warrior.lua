-- JimJimHUD: Warrior Class Module (Forged Bloodsteel & Molten Rage Aesthetic)
-- Inspired by Forever Warrior Hud, Ultimate Warrior, Max Warrior Suite, Warcry & WeaponSwingTimer-Queuing
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector
local AE = HUD.ArcEngine
local SB = HUD.SecureButtons

local W = {}
HUD:RegisterClassModule("WARRIOR", W)

W.classToken = "WARRIOR"
W.icon = "Interface\\Icons\\Ability_Warrior_OffensiveStance"

-- Blood-Red Molten Rage, Spiked Iron & Warcry Shockwaves Theme
local WAR_RING = HUD.MEDIA_PATH .. "Warrior\\WarriorRingFrame"
local THEME = {
    steel     = { 0.82, 0.16, 0.14 },
    trimSteel = { 0.86, 0.14, 0.12, 0.78 },
    obsidian  = { 0.08, 0.02, 0.02, 0.88 },
    crimson   = { 0.72, 0.06, 0.06 },
    bloodHot  = { 1.00, 0.16, 0.10 },
    molten    = { 0.98, 0.36, 0.12 },
    forge     = { 1.00, 0.46, 0.06 },
    forgeHot  = { 1.00, 0.90, 0.42 },
    swingHot  = { 1.00, 0.46, 0.34 },
    cobalt    = { 0.24, 0.62, 0.98 },
    bronze    = { 0.96, 0.68, 0.22 },
    offhand   = { 0.82, 0.30, 0.26 },
    procGold  = { 1.00, 0.80, 0.26 },
}

local WARCRY_SPELLS = {
    ["Battle Shout"]       = { 1.00, 0.42, 0.12 },
    ["Demoralizing Shout"] = { 0.95, 0.22, 0.16 },
    ["Challenging Shout"]  = { 1.00, 0.26, 0.10 },
    ["Intimidating Shout"] = { 0.96, 0.14, 0.22 },
    ["Bloodrage"]          = { 0.94, 0.10, 0.10 },
    ["Berserker Rage"]     = { 1.00, 0.18, 0.12 },
    ["Death Wish"]         = { 1.00, 0.12, 0.08 },
}

-- =========================================================================
-- WoW Forever Warrior Spell Definitions (matched dynamically by name!)
-- =========================================================================
local STANCES = {
    { name = "Battle Stance",    short = "BAT", color = THEME.bronze,  fallbackIcon = "Interface\\Icons\\Ability_Warrior_OffensiveStance" },
    { name = "Defensive Stance", short = "DEF", color = THEME.cobalt,  fallbackIcon = "Interface\\Icons\\Ability_Warrior_DefensiveStance" },
    { name = "Berserker Stance", short = "ZER", color = THEME.crimson, fallbackIcon = "Interface\\Icons\\Ability_Racial_Avatar" },
}

local DUMP_SPELLS = {
    { name = "Heroic Strike", short = "HS",     color = THEME.forge,  fallbackIcon = "Interface\\Icons\\Ability_Rogue_Ambush" },
    { name = "Cleave",        short = "CLEAVE", color = THEME.molten, fallbackIcon = "Interface\\Icons\\Ability_Warrior_Cleave" },
}

local REACTIVE_SPELLS = {
    { name = "Overpower",    short = "OP",    reqStance = "Battle Stance",    stanceHint = "BATTLE", color = THEME.bronze,   fallbackIcon = "Interface\\Icons\\Ability_MeleeDamage" },
    { name = "Revenge",      short = "REV",   reqStance = "Defensive Stance", stanceHint = "DEF",    color = THEME.cobalt,   fallbackIcon = "Interface\\Icons\\Ability_Warrior_Revenge" },
    { name = "Execute",      short = "EXEC",  reqStance = nil,                stanceHint = nil,      color = THEME.crimson,  fallbackIcon = "Interface\\Icons\\INV_Sword_48" },
    { name = "Victory Rush", short = "VRUSH", reqStance = nil,                stanceHint = nil,      color = { 0.30, 0.88, 0.46 }, fallbackIcon = "Interface\\Icons\\Ability_Warrior_Devastate" },
}

-- Spec-ordered bottom crescent cooldown rows (unknown spells are automatically hidden!)
local CD_LISTS = {
    Arms       = { "Mortal Strike", "Whirlwind", "Sweeping Strikes", "Spearing Strike", "Slam", "Thunder Clap", "Rend", "Charge", "Bloodrage", "Retaliation" },
    Fury       = { "Bloodthirst", "Whirlwind", "Death Wish", "Reckless Swings", "Berserker Rage", "Bloodrage", "Intercept", "Charge", "Rend" },
    Protection = { "Shield Slam", "Shield Block", "Taunt", "Thunder Clap", "Sunder Armor", "Demoralizing Shout", "Last Stand", "Shield Wall", "Bloodrage" },
}

local DEFAULT_CLASS_DB = {
    showClassArt = true,
    showRageArc = true,
    showSwingArc = true,
    showOffhandArc = true,
    showCastBar = true,
    showQueueHighlight = true,
    showReactiveRow = true,
    showStanceDock = true,
    showCooldownRow = true,
    alertMissingShout = true,
    alertProcs = true,
    alertHighRage = true,
    rageDumpThreshold = 60,
}

-- =========================================================================
-- Live Runtime State
-- =========================================================================
local state = {
    spec = "Arms",
    -- Rage tracking (supports WoW Forever combat secret values via native StatusBar passthrough!)
    rage = 0,
    maxRage = 100,
    rawRage = 0,
    rawMaxRage = 100,
    rageIsSecret = false,
    lastReactiveReady = {},
    -- Stance tracking (live in combat via stance bar!)
    activeStance = nil,
    -- Dual-wield / shield check
    hasOffhandWeapon = false,
    hasShield = false,
    -- Swing tracking (server-authoritative PLAYER_SWING)
    inMeleeSwing = false,
    swingStart = 0,
    swingDuration = 3.0,
    swingLastEnd = 0,
    ohSwingStart = 0,
    ohSwingDuration = 2.0,
    ohSwingLastEnd = 0,
    -- Queued next-melee strike (Heroic Strike / Cleave)
    queuedSpell = nil,
    -- Cast / Channel bar (doubles on right curved arc)
    castActive = false,
    castIsChannel = false,
    castName = nil,
    castIcon = nil,
    castStart = 0,
    castEnd = 0,
    -- Shouts & buffs (hybrid OOC Aura sync + combat spellcast tracking)
    hasBattleShout = false,
    shoutExpires = 0,
    shieldBlockActive = false,
    shieldBlockExpires = 0,
    shieldBlockCharges = 0,
    shieldBlockMaxCharges = 1,
    flurryCharges = 0,
    hasFlurry = false,
    -- Alert & warcry shockwave state
    lastAlertKey = nil,
    lastSoundTime = 0,
    roarStart = 0,
    roarDuration = 1.25,
    roarColor = { 1.00, 0.26, 0.12 },
    roarPhase = 0,
    lastTestRoar = -1,
    -- Dynamic known spell lists
    knownStances = {},
    knownDumps = {},
    knownReactives = {},
    battleShout = nil,
    rageGenSpell = nil,
    cdSpells = {},
}

local function GetDB()
    return HUD:GetClassDB("WARRIOR", DEFAULT_CLASS_DB)
end

local function GetCharDB()
    if not JimJimHUDCharDB then JimJimHUDCharDB = {} end
    if type(JimJimHUDCharDB.warrior) ~= "table" then JimJimHUDCharDB.warrior = {} end
    return JimJimHUDCharDB.warrior
end

-- Inspect off-hand slot (17): distinguish Shield vs Weapon vs Empty
local function RefreshOffhandStatus()
    state.hasShield = false
    state.hasOffhandWeapon = false
    local itemID = GetInventoryItemID and GetInventoryItemID("player", 17)
    if not itemID or C.IsSecret(itemID) then return end
    local _, _, _, _, _, classID, subClassID
    if C_Item and C_Item.GetItemInfoInstant then
        _, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(itemID)
    elseif GetItemInfoInstant then
        _, _, _, _, _, classID, subClassID = GetItemInfoInstant(itemID)
    end
    if classID == 4 and subClassID == 6 then
        state.hasShield = true
    elseif classID == 2 then
        state.hasOffhandWeapon = true
    end
end

function W:GetLevelingFallbackSpec()
    RefreshOffhandStatus()
    if state.hasShield then
        return "Protection"
    elseif state.hasOffhandWeapon then
        return "Fury"
    end
    return "Arms"
end

-- =========================================================================
-- Dynamic Spellbook & Talent Discovery (hides unknown spells automatically!)
-- =========================================================================
local function RefreshKnownSpells()
    RefreshOffhandStatus()

    state.knownStances = {}
    for _, def in ipairs(STANCES) do
        local known = C.IsSpellKnownByName(def.name)
        if known then
            table.insert(state.knownStances, {
                name = def.name,
                short = def.short,
                color = def.color,
                spellID = known.spellID,
                icon = known.icon or def.fallbackIcon,
            })
        end
    end

    state.knownDumps = {}
    for _, def in ipairs(DUMP_SPELLS) do
        local known = C.IsSpellKnownByName(def.name)
        if known then
            table.insert(state.knownDumps, {
                name = def.name,
                short = def.short,
                color = def.color,
                spellID = known.spellID,
                icon = known.icon or def.fallbackIcon,
            })
        end
    end

    state.knownReactives = {}
    for _, def in ipairs(REACTIVE_SPELLS) do
        local known = C.IsSpellKnownByName(def.name)
        if known then
            table.insert(state.knownReactives, {
                name = def.name,
                short = def.short,
                reqStance = def.reqStance,
                stanceHint = def.stanceHint,
                color = def.color,
                spellID = known.spellID,
                icon = known.icon or def.fallbackIcon,
            })
        end
    end

    state.battleShout = C.IsSpellKnownByName("Battle Shout")
    state.rageGenSpell = C.IsSpellKnownByName("Berserker Rage") or C.IsSpellKnownByName("Bloodrage")

    -- Key talent checks for left-arc inner gem sockets
    state.hasFlurry = C.HasTalentByName("Flurry")
    local impSB = C.GetTalentRank("Improved Shield Block")
    state.shieldBlockMaxCharges = (impSB and impSB > 0) and 2 or 1

    -- Ensure preferred dump spell is valid
    local cdb = GetCharDB()
    local dumpValid = false
    if cdb.preferredDump then
        for _, d in ipairs(state.knownDumps) do
            if d.name == cdb.preferredDump then dumpValid = true; break end
        end
    end
    if not dumpValid then
        cdb.preferredDump = state.knownDumps[1] and state.knownDumps[1].name or nil
    end

    -- Spec-ordered cooldown crescent (avoid duplicating rageGenSpell mounted on top dock)
    state.cdSpells = {}
    local rawList = CD_LISTS[state.spec] or CD_LISTS.Arms
    local dockRageGenName = state.rageGenSpell and state.rageGenSpell.name or nil
    for _, spellName in ipairs(rawList) do
        if dockRageGenName and spellName == dockRageGenName then
            -- Already shown in the top-center dock
        else
            local known = C.IsSpellKnownByName(spellName)
            if known and #state.cdSpells < 7 then
                table.insert(state.cdSpells, known)
            end
        end
    end
end

local function FindEntry(list, name)
    if not name then return nil end
    for _, item in ipairs(list) do
        if item.name == name then return item end
    end
    return nil
end

-- =========================================================================
-- Hybrid Buff / Stance / Rage / Cast / Swing Sync
-- =========================================================================
local function SyncStanceFromBar()
    state.activeStance = C.GetActiveStanceAura()
end

local function SyncRage()
    local cur = UnitPower and UnitPower("player", 1) or 0
    local mx = UnitPowerMax and UnitPowerMax("player", 1) or 100
    state.rawRage = cur
    state.rawMaxRage = mx
    if C.IsSecret(cur) or C.IsSecret(mx) then
        state.rageIsSecret = true
        return
    end
    state.rageIsSecret = false
    state.rage = C.SafeNumber(cur) or 0
    state.maxRage = math.max(1, C.SafeNumber(mx) or 100)
end

local function SyncBuffsOutOfCombat()
    if InCombatLockdown() then return end
    local buffs, hadSecret = C.ScanUnitBuffs("player")
    if hadSecret then return end

    local now = GetTime()

    local bs = buffs["Battle Shout"]
    if bs then
        state.hasBattleShout = true
        state.shoutExpires = (bs.expirationTime and bs.expirationTime > 0) and bs.expirationTime or (now + 120)
    else
        state.hasBattleShout = false
        state.shoutExpires = 0
    end

    local sb = buffs["Shield Block"]
    if sb then
        state.shieldBlockActive = true
        state.shieldBlockExpires = (sb.expirationTime and sb.expirationTime > 0) and sb.expirationTime or (now + 5)
        state.shieldBlockCharges = (sb.stacks and sb.stacks > 0) and sb.stacks or state.shieldBlockMaxCharges
    else
        state.shieldBlockActive = false
        state.shieldBlockCharges = 0
    end

    local fl = buffs["Flurry"]
    if fl then
        state.flurryCharges = (fl.stacks and fl.stacks > 0) and fl.stacks or 3
    else
        state.flurryCharges = 0
    end

    SyncStanceFromBar()
end

local function RefreshWeaponSpeed()
    if UnitAttackSpeed then
        local ok, mainSpeed, offSpeed = pcall(UnitAttackSpeed, "player")
        mainSpeed = ok and C.SafeNumber(mainSpeed) or nil
        offSpeed = ok and C.SafeNumber(offSpeed) or nil
        if mainSpeed and mainSpeed > 0.4 then
            state.swingDuration = mainSpeed
        end
        if offSpeed and offSpeed > 0.4 then
            state.ohSwingDuration = offSpeed
        end
    end
end

local function SyncPlayerCast(isChannel)
    local name, texture, startMS, endMS
    local channelFlag = false

    local function TryRead(fn, flag)
        if not fn then return false end
        local ok, n, _, tex, sMS, eMS = pcall(fn, "player")
        if not ok or n == nil or C.IsSecret(n) or C.IsSecret(sMS) or C.IsSecret(eMS) then
            return false
        end
        local s = C.SafeNumber(sMS)
        local e = C.SafeNumber(eMS)
        if s and e and e > s then
            name = C.SafeString(n)
            texture = (not C.IsSecret(tex)) and tex or nil
            startMS = s
            endMS = e
            channelFlag = flag
            return true
        end
        return false
    end

    local found = false
    if isChannel == true then
        found = TryRead(UnitChannelInfo, true)
    elseif isChannel == false then
        found = TryRead(UnitCastingInfo, false)
    else
        found = TryRead(UnitCastingInfo, false) or TryRead(UnitChannelInfo, true)
    end

    if found then
        state.castActive = true
        state.castIsChannel = channelFlag
        state.castName = name
        state.castIcon = texture
        state.castStart = startMS / 1000
        state.castEnd = endMS / 1000
        HUD:SetCasting(true)
    else
        local wasActive = state.castActive
        state.castActive = false
        state.castIsChannel = false
        state.castName = nil
        state.castIcon = nil
        state.castStart = 0
        state.castEnd = 0
        HUD:SetCasting(false)
        if wasActive then
            state.swingLastEnd = 0
        end
    end
end

local function TriggerWarcryPulse(r, g, b, duration)
    state.roarStart = GetTime()
    state.roarDuration = duration or 1.25
    state.roarColor = { r or 1.0, g or 0.24, b or 0.12 }
end

local function OnPlayerSpellSucceeded(spellID)
    local name = C.GetSpellName(spellID) or C.knownByID[spellID]
    if not name then return end
    local now = GetTime()

    local warcryCol = WARCRY_SPELLS[name]
    if warcryCol then
        TriggerWarcryPulse(warcryCol[1], warcryCol[2], warcryCol[3], 1.25)
    end

    if name == "Battle Shout" then
        state.hasBattleShout = true
        state.shoutExpires = now + 120
    elseif name == "Shield Block" then
        state.shieldBlockActive = true
        state.shieldBlockExpires = now + 5
        state.shieldBlockCharges = state.shieldBlockMaxCharges
    elseif name == "Heroic Strike" or name == "Cleave" then
        state.queuedSpell = nil
    end
end

-- =========================================================================
-- UI Construction
-- =========================================================================
function W:Init(anchor)
    self.anchor = anchor
    self.root = CreateFrame("Frame", "JimJimHUDWarriorFrame", anchor)
    self.root:SetAllPoints(anchor)

    local radius = JimJimHUDDB.arcRadius or 155

    -- 0. Edge-Aligned Spiked Iron Collar & Warcry Shockwaves Art Layer (no top crest!)
    local roarL = self.root:CreateTexture(nil, "BACKGROUND", nil, -6)
    roarL:SetTexture(HUD.MEDIA_PATH .. "Warrior\\WarriorShockwaveLeft")
    roarL:SetBlendMode("ADD")
    roarL:SetAlpha(0)
    self.roarLeft = roarL

    local roarR = self.root:CreateTexture(nil, "BACKGROUND", nil, -6)
    roarR:SetTexture(HUD.MEDIA_PATH .. "Warrior\\WarriorShockwaveRight")
    roarR:SetBlendMode("ADD")
    roarR:SetAlpha(0)
    self.roarRight = roarR

    local hornL = self.root:CreateTexture(nil, "BACKGROUND", nil, -4)
    hornL:SetTexture(HUD.MEDIA_PATH .. "Warrior\\WarriorHornLeft")
    hornL:SetAlpha(0.90)
    self.hornLeft = hornL

    local hornR = self.root:CreateTexture(nil, "BACKGROUND", nil, -4)
    hornR:SetTexture(HUD.MEDIA_PATH .. "Warrior\\WarriorHornRight")
    hornR:SetAlpha(0.90)
    self.hornRight = hornR

    -- 1. Left Primary Curved Arc: Live Rage Gauge (0..100)
    self.rageArc = AE:CreateCurvedArc(self.root, {
        name = "JJHWarRageArc",
        side = "LEFT",
        radius = radius,
        thickness = 18,
        topDeg = 138,
        botDeg = 222,
        segments = 64,
        fillDirection = "BOTTOM_TO_TOP",
        fillColor = THEME.crimson,
        fillColorEnd = THEME.bloodHot,
        trackColor = THEME.obsidian,
        trimColor = THEME.trimSteel,
        showSpark = true,
    })
    -- Up to 3 inner gem sockets (Fury: 3 Flurry gems, Prot: 1-2 Shield Block gems)
    self.rageArc:CreatePipArc(3, 29, 18)
    -- Enable C++ native masked curved StatusBar for secret-safe live Rage in combat!
    self.rageArc:EnableNativeStatusBar()

    -- 2. Right Primary Curved Arc: Server-Authoritative PLAYER_SWING + Cast/Channel Bar
    self.swingArc = AE:CreateCurvedArc(self.root, {
        name = "JJHWarSwingArc",
        side = "RIGHT",
        radius = radius,
        thickness = 18,
        topDeg = 42,
        botDeg = -42,
        segments = 64,
        fillDirection = "BOTTOM_TO_TOP",
        fillColor = THEME.steel,
        fillColorEnd = THEME.swingHot,
        trackColor = THEME.obsidian,
        trimColor = THEME.trimSteel,
        showSpark = true,
    })

    -- 2b. Concentric Inner Off-Hand Dual-Wield Swing Arc (hidden unless DW weapon equipped!)
    self.offhandArc = AE:CreateCurvedArc(self.root, {
        name = "JJHWarOHArc",
        side = "RIGHT",
        radius = math.max(95, radius - 21),
        thickness = 7,
        topDeg = 38,
        botDeg = -38,
        segments = 44,
        fillDirection = "BOTTOM_TO_TOP",
        fillColor = THEME.offhand,
        trackColor = { 0.05, 0.05, 0.06, 0.55 },
        trimColor = { 0.45, 0.50, 0.56, 0.35 },
        showSpark = false,
    })
    self.offhandArc.valueText:SetText("")
    self.offhandArc.labelText:SetText("")
    self.offhandArc:Hide()

    -- 3. Actionable Alert Banner (below Top-Center Stance & Shout Dock; no top spec pill!)
    local alert = CreateFrame("Frame", "JJHWarAlertBanner", self.root, C.BACKDROP_TEMPLATE)
    alert:SetSize(250, 26)
    alert:SetPoint("TOP", self.root, "TOP", 0, -66)
    C.ApplyBlizzardBackdrop(alert, 0.92, THEME.crimson, false)
    local alertFS = alert:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    alertFS:SetPoint("CENTER")
    alertFS:SetTextColor(1.0, 0.94, 0.80)
    alert.text = alertFS
    alert:Hide()
    self.alertBanner = alert

    -- 4. Interactive Clickable Medallions
    self.flyout = SB:CreatePickerFlyout("JJHWarFlyout")

    -- Arc Caps (Riveted Spiked Iron Rings)
    self.dumpBtn = SB:CreateMedallion(self.root, "JJHWarDumpBtn", 42, THEME.bloodHot, WAR_RING)
    self.rightCapBtn = SB:CreateMedallion(self.root, "JJHWarRightCapBtn", 42, THEME.steel, WAR_RING)

    -- Top-Center Stance & Battle Shout Crown (Battle Shout is enlarged centerpiece!)
    self.stanceButtons = {}
    for i = 1, 3 do
        local b = SB:CreateMedallion(self.root, "JJHWarStanceBtn" .. i, 30, THEME.steel, WAR_RING)
        b:Hide()
        self.stanceButtons[i] = b
    end
    self.shoutBtn = SB:CreateMedallion(self.root, "JJHWarShoutBtn", 38, THEME.forge, WAR_RING)
    self.rageGenBtn = SB:CreateMedallion(self.root, "JJHWarRageGenBtn", 32, THEME.bloodHot, WAR_RING)

    -- Reactive Proc Row (Overpower / Revenge / Execute / Victory Rush — combat-safe dim/pop!)
    self.reactiveButtons = {}
    for i = 1, 4 do
        local b = SB:CreateMedallion(self.root, "JJHWarReactiveBtn" .. i, 34, THEME.procGold, WAR_RING)
        b:Hide()
        self.reactiveButtons[i] = b
    end

    -- Bottom Curved Cooldown Crescent (up to 7 known spells)
    self.cdButtons = {}
    for i = 1, 7 do
        local b = SB:CreateMedallion(self.root, "JJHWarCDBtn" .. i, 34, THEME.steel, WAR_RING)
        b:Hide()
        self.cdButtons[i] = b
    end

    -- 5. Event Frame (zero forbidden events; unit-scoped where applicable)
    local ev = CreateFrame("Frame")
    ev:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_POWER_FREQUENT", "player")
    ev:RegisterUnitEvent("UNIT_MAXPOWER", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_DELAYED", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_UPDATE", "player")
    ev:RegisterUnitEvent("UNIT_ATTACK_SPEED", "player")
    ev:RegisterUnitEvent("UNIT_AURA", "player")
    ev:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
    ev:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
    ev:RegisterEvent("PLAYER_ENTER_COMBAT")
    ev:RegisterEvent("PLAYER_LEAVE_COMBAT")
    ev:RegisterEvent("PLAYER_SWING")

    ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
        if event == "UNIT_POWER_UPDATE" or event == "UNIT_POWER_FREQUENT" or event == "UNIT_MAXPOWER" then
            if arg1 == "player" then SyncRage() end
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            if arg1 == "player" and arg3 then
                OnPlayerSpellSucceeded(arg3)
            end
        elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_DELAYED" then
            if arg1 == "player" then SyncPlayerCast(false) end
        elseif event == "UNIT_SPELLCAST_CHANNEL_START" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
            if arg1 == "player" then SyncPlayerCast(true) end
        elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_CHANNEL_STOP" then
            if arg1 == "player" then SyncPlayerCast(nil) end
        elseif event == "UNIT_AURA" then
            if arg1 == "player" and not InCombatLockdown() then
                SyncBuffsOutOfCombat()
            end
        elseif event == "UPDATE_SHAPESHIFT_FORM" or event == "UPDATE_SHAPESHIFT_FORMS" then
            SyncStanceFromBar()
        elseif event == "UNIT_ATTACK_SPEED" then
            RefreshWeaponSpeed()
        elseif event == "PLAYER_SWING" then
            local swingDuration, swingType = arg1, arg2
            local mhType = (Enum and Enum.PlayerSwingType and Enum.PlayerSwingType.MainHand) or 0
            local ohType = (Enum and Enum.PlayerSwingType and Enum.PlayerSwingType.OffHand) or 1
            if not C.IsSecret(swingType) then
                local dur = C.SafeNumber(swingDuration)
                local now = GetTime()
                if swingType == nil or swingType == mhType then
                    if dur and dur > 0 then
                        state.swingDuration = dur
                    else
                        RefreshWeaponSpeed()
                    end
                    state.swingStart = now
                    state.swingLastEnd = now + state.swingDuration
                    state.queuedSpell = nil
                elseif swingType == ohType then
                    if dur and dur > 0 then
                        state.ohSwingDuration = dur
                    else
                        RefreshWeaponSpeed()
                    end
                    state.ohSwingStart = now
                    state.ohSwingLastEnd = now + state.ohSwingDuration
                end
            end
        elseif event == "PLAYER_ENTER_COMBAT" then
            state.inMeleeSwing = true
            RefreshWeaponSpeed()
        elseif event == "PLAYER_LEAVE_COMBAT" then
            state.inMeleeSwing = false
            state.queuedSpell = nil
        end
    end)
    self.eventFrame = ev

    state.spec = SD.GetEffectiveSpec()
    RefreshKnownSpells()
    RefreshWeaponSpeed()
    SyncRage()
    SyncBuffsOutOfCombat()
    self:BindInteractiveButtons()
    self:ApplyLayout()
end

function W:ApplyLayout()
    if not self.root then return end
    local db = GetDB()
    local R = JimJimHUDDB.arcRadius or 155

    -- Position & scale edge-aligned iron spikes & warcry shockwaves (1:1 exact match to arc outer rim!)
    if self.hornLeft and self.hornRight and self.roarLeft and self.roarRight then
        local artOn = (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false)
        if artOn then
            local sc = R / 155.0
            local aw = 256 * sc
            local ah = 512 * sc
            local offset = 105 * sc
            self.hornLeft:SetSize(aw, ah)
            self.hornLeft:ClearAllPoints()
            self.hornLeft:SetPoint("RIGHT", self.root, "CENTER", -offset, 0)
            self.hornLeft:Show()

            self.hornRight:SetSize(aw, ah)
            self.hornRight:ClearAllPoints()
            self.hornRight:SetPoint("LEFT", self.root, "CENTER", offset, 0)
            self.hornRight:Show()

            self.roarLeft:SetSize(aw, ah)
            self.roarLeft:ClearAllPoints()
            self.roarLeft:SetPoint("RIGHT", self.root, "CENTER", -offset, 0)
            self.roarLeft:Show()

            self.roarRight:SetSize(aw, ah)
            self.roarRight:ClearAllPoints()
            self.roarRight:SetPoint("LEFT", self.root, "CENTER", offset, 0)
            self.roarRight:Show()
        else
            self.hornLeft:Hide()
            self.hornRight:Hide()
            self.roarLeft:Hide()
            self.roarRight:Hide()
        end
    end

    if db.showRageArc then
        self.rageArc:Show()
        self.rageArc:SetGeometry(R, 18)
        if state.spec == "Protection" and C.IsSpellKnownByName("Shield Block") then
            self.rageArc:SetPipCount(state.shieldBlockMaxCharges)
            self.rageArc:SetPipsShown(true)
        elseif state.spec == "Fury" and (state.hasFlurry or HUD.testMode) then
            self.rageArc:SetPipCount(3)
            self.rageArc:SetPipsShown(true)
        else
            self.rageArc:SetPipCount(0)
            self.rageArc:SetPipsShown(false)
        end
    else
        self.rageArc:Hide()
    end

    if db.showSwingArc then
        self.swingArc:Show()
        self.swingArc:SetGeometry(R, 18)
    else
        self.swingArc:Hide()
    end

    if db.showSwingArc and db.showOffhandArc and (state.hasOffhandWeapon or (HUD.testMode and state.spec == "Fury")) then
        self.offhandArc:Show()
        self.offhandArc:SetGeometry(math.max(95, R - 21), 7)
    else
        self.offhandArc:Hide()
    end

    -- Guard secure button show/hide/reposition during combat lockdown
    if InCombatLockdown() then
        self.pendingLayout = true
        return
    end
    self.pendingLayout = false

    -- Arc cap medallions
    local topL = math.rad(134)
    self.dumpBtn:ClearAllPoints()
    self.dumpBtn:SetPoint("CENTER", self.root, "CENTER", (R + 2) * math.cos(topL), (R + 2) * math.sin(topL) + 12)
    if db.showRageArc and #state.knownDumps > 0 then self.dumpBtn:Show() else self.dumpBtn:Hide() end

    local topR = math.rad(46)
    self.rightCapBtn:ClearAllPoints()
    self.rightCapBtn:SetPoint("CENTER", self.root, "CENTER", (R + 2) * math.cos(topR), (R + 2) * math.sin(topR) + 12)
    if db.showSwingArc then self.rightCapBtn:Show() else self.rightCapBtn:Hide() end

    -- Top-Center Stance & Battle Shout Crown (Battle Shout centerpiece flanked by Stances + Rage Gen!)
    if db.showStanceDock ~= false then
        if state.battleShout then
            self.shoutBtn:ClearAllPoints()
            self.shoutBtn:SetPoint("TOP", self.root, "TOP", 0, -21)
            self.shoutBtn:Show()
        else
            self.shoutBtn:Hide()
        end

        local stanceCount = #state.knownStances
        for i = 1, 3 do
            local sbBtn = self.stanceButtons[i]
            if i <= stanceCount then
                sbBtn:ClearAllPoints()
                sbBtn:SetPoint("TOP", self.root, "TOP", -42 - ((stanceCount - i) * 34), -25)
                sbBtn:Show()
            else
                sbBtn:Hide()
            end
        end

        if state.rageGenSpell then
            self.rageGenBtn:ClearAllPoints()
            self.rageGenBtn:SetPoint("TOP", self.root, "TOP", 42, -25)
            self.rageGenBtn:Show()
        else
            self.rageGenBtn:Hide()
        end
    else
        for i = 1, 3 do self.stanceButtons[i]:Hide() end
        self.shoutBtn:Hide()
        self.rageGenBtn:Hide()
    end

    -- Reactive Proc Row (docked safely below center, above bottom cooldown crescent)
    local numReact = (db.showReactiveRow ~= false) and #state.knownReactives or 0
    local rSpacing = 40
    local rStartX = -((numReact - 1) * rSpacing) * 0.5
    local cdRadius = math.max(115, R - 6)
    for i = 1, 4 do
        local btn = self.reactiveButtons[i]
        if i <= numReact then
            btn:ClearAllPoints()
            btn:SetPoint("CENTER", self.root, "CENTER", rStartX + (i - 1) * rSpacing, -(cdRadius - 18))
            btn:Show()
        else
            btn:Hide()
        end
    end

    -- Bottom curved cooldown crescent (only known spells!)
    local numCD = (db.showCooldownRow ~= false) and #state.cdSpells or 0
    for i = 1, 7 do
        local btn = self.cdButtons[i]
        if i <= numCD then
            local sp = state.cdSpells[i]
            local spanDeg = math.min(72, (numCD - 1) * 14)
            local t = (numCD == 1) and 0.5 or (i - 1) / (numCD - 1)
            local deg = -90 - (spanDeg * 0.5) + spanDeg * t
            local rad = math.rad(deg)
            btn:ClearAllPoints()
            btn:SetPoint("CENTER", self.root, "CENTER", cdRadius * math.cos(rad), cdRadius * math.sin(rad) - 24)
            btn:SetIcon(sp.icon)
            btn:SetSpellAction(sp.name, sp.spellID, nil)
            btn.tooltipTitle = sp.name
            btn.tooltipHint = "Left-click: Cast " .. sp.name
            btn:Show()
        else
            btn:Hide()
        end
    end
end

function W:BindInteractiveButtons()
    local cdb = GetCharDB()

    -- Top-left cap: Primary Rage Dump (Heroic Strike / Cleave)
    local dumpSpell = FindEntry(state.knownDumps, cdb.preferredDump)
    if dumpSpell then
        self.dumpBtn:SetIcon(dumpSpell.icon)
        self.dumpBtn:SetSpellAction(dumpSpell.name, dumpSpell.spellID, function(anchorBtn)
            self.flyout:Open(anchorBtn, "Select Rage Dump", state.knownDumps, cdb.preferredDump, function(item)
                cdb.preferredDump = item.name
                self:BindInteractiveButtons()
                if HUD.Options then HUD.Options:Refresh() end
            end)
        end)
        self.dumpBtn.tooltipTitle = dumpSpell.name
        self.dumpBtn.tooltipHint = "Left-click: Queue  |  Right-click: Switch HS / Cleave"
    else
        self.dumpBtn:SetSpellAction(nil, nil, nil)
    end

    -- Top-right cap: Equipped Main-Hand weapon icon (swaps to cast icon while casting)
    local mhTex = GetInventoryItemTexture and GetInventoryItemTexture("player", 16)
    self.rightCapDefaultIcon = (mhTex and not C.IsSecret(mhTex)) and mhTex or "Interface\\Icons\\INV_Sword_04"
    self.rightCapBtn:SetIcon(self.rightCapDefaultIcon)
    self.rightCapBtn:SetSpellAction(nil, nil, nil)
    self.rightCapBtn.tooltipTitle = "Swing Timer & Cast Bar"
    self.rightCapBtn.tooltipHint = "Synced to PLAYER_SWING. Highlights orange when HS/Cleave is queued."

    -- Top-Center Stance buttons
    for i = 1, 3 do
        local st = state.knownStances[i]
        local btn = self.stanceButtons[i]
        if st then
            btn:SetIcon(st.icon)
            btn:SetSpellAction(st.name, st.spellID, nil)
            btn.tooltipTitle = st.name
            btn.tooltipHint = "Left-click: Shift to " .. st.name
        else
            btn:SetSpellAction(nil, nil, nil)
        end
    end

    -- Battle Shout button
    if state.battleShout then
        self.shoutBtn:SetIcon(state.battleShout.icon)
        self.shoutBtn:SetSpellAction(state.battleShout.name, state.battleShout.spellID, nil)
        self.shoutBtn.tooltipTitle = "Battle Shout"
        self.shoutBtn.tooltipHint = "Left-click: Cast Battle Shout"
    else
        self.shoutBtn:SetSpellAction(nil, nil, nil)
    end

    -- Bloodrage / Berserker Rage quick button
    if state.rageGenSpell then
        self.rageGenBtn:SetIcon(state.rageGenSpell.icon)
        self.rageGenBtn:SetSpellAction(state.rageGenSpell.name, state.rageGenSpell.spellID, nil)
        self.rageGenBtn.tooltipTitle = state.rageGenSpell.name
        self.rageGenBtn.tooltipHint = "Left-click: Cast " .. state.rageGenSpell.name
    else
        self.rageGenBtn:SetSpellAction(nil, nil, nil)
    end

    -- Reactive proc buttons
    for i = 1, 4 do
        local rDef = state.knownReactives[i]
        local btn = self.reactiveButtons[i]
        if rDef then
            btn:SetIcon(rDef.icon)
            btn:SetSpellAction(rDef.name, rDef.spellID, nil)
            btn:SetRingColor(rDef.color[1], rDef.color[2], rDef.color[3], 1.0)
            btn.tooltipTitle = rDef.name
            btn.tooltipHint = rDef.reqStance and ("Requires " .. rDef.reqStance) or ("Left-click: Cast " .. rDef.name)
        else
            btn:SetSpellAction(nil, nil, nil)
        end
    end
end

-- =========================================================================
-- Callbacks from Core
-- =========================================================================
function W:OnSpecChanged()
    state.spec = SD.GetEffectiveSpec()
    RefreshKnownSpells()
    self:BindInteractiveButtons()
    self:ApplyLayout()
end

function W:OnSpellsOrTalentsChanged()
    state.spec = SD.GetEffectiveSpec()
    RefreshKnownSpells()
    self:BindInteractiveButtons()
    self:ApplyLayout()
end

function W:OnCombatChanged(inCombat)
    if not inCombat then
        state.inMeleeSwing = false
        state.queuedSpell = nil
        if self.pendingLayout then
            self:ApplyLayout()
        end
        SyncBuffsOutOfCombat()
    else
        RefreshWeaponSpeed()
        SyncRage()
    end
end

function W:OnTestModeChanged()
    self:ApplyLayout()
    if not HUD.testMode then
        self.alertBanner:Hide()
        self.dumpBtn:SetPulse(false)
        self.rightCapBtn:SetPulse(false)
        self.shoutBtn:SetPulse(false)
        for i = 1, 4 do self.reactiveButtons[i]:SetPulse(false) end
        SyncBuffsOutOfCombat()
    end
end

local function SetAlert(self, key, text, r, g, b, withSound)
    if not key or not text then
        self.alertBanner:Hide()
        state.lastAlertKey = nil
        return
    end
    self.alertBanner.text:SetText(text)
    if self.alertBanner.SetBackdropBorderColor then
        self.alertBanner:SetBackdropBorderColor(r, g, b, 0.95)
    end
    self.alertBanner:Show()
    if withSound and key ~= state.lastAlertKey then
        local now = GetTime()
        if (now - state.lastSoundTime) > 4.0 then
            state.lastSoundTime = now
            C.PlayAlertSound()
        end
    end
    state.lastAlertKey = key
end

-- =========================================================================
-- Live Update Loop
-- =========================================================================
function W:OnUpdate(elapsed)
    if not self.root then return end
    local db = GetDB()
    local now = GetTime()

    -- Expire timed states cleanly
    if state.hasBattleShout and state.shoutExpires > 0 and now >= state.shoutExpires then
        state.hasBattleShout = false
    end
    if state.shieldBlockActive and state.shieldBlockExpires > 0 and now >= state.shieldBlockExpires then
        state.shieldBlockActive = false
        state.shieldBlockCharges = 0
    end
    if state.castActive and state.castEnd > 0 and now >= state.castEnd then
        state.castActive = false
        state.castIsChannel = false
        state.castName = nil
        state.castIcon = nil
        HUD:SetCasting(false)
    end

    -- Detect queued next-melee swing (Heroic Strike / Cleave)
    if db.showQueueHighlight ~= false then
        if C.IsCurrentSpell("Heroic Strike") then
            state.queuedSpell = "Heroic Strike"
        elseif C.IsCurrentSpell("Cleave") then
            state.queuedSpell = "Cleave"
        else
            state.queuedSpell = nil
        end
    else
        state.queuedSpell = nil
    end

    local alertKey, alertText, ar, ag, ab, alertSound
    local rageThreshold = db.rageDumpThreshold or 60
    -- Refresh Rage every frame so combat secret values stay fluid
    SyncRage()
    local ragePct = state.rageIsSecret and 0.65 or math.min(1, math.max(0, state.rage / state.maxRage))
    local highRageSignal = false

    -- 1. Left Arc: Live Rage Gauge (uses native C++ masked StatusBar when secret in combat!)
    if db.showRageArc then
        if state.rageIsSecret then
            -- Combat-safe proxy: light up simmering red glow if any Rage spender is usable right now
            for _, sName in ipairs({ "Mortal Strike", "Bloodthirst", "Shield Slam", "Whirlwind", "Cleave", "Heroic Strike" }) do
                if C.IsSpellKnownByName(sName) and C.IsSpellUsable(sName) then
                    highRageSignal = true
                    break
                end
            end
            local rr, rg, rb = THEME.bloodHot[1], THEME.bloodHot[2], THEME.bloodHot[3]
            if highRageSignal and HUD.inCombat then
                rr, rg, rb = THEME.molten[1], THEME.molten[2], THEME.molten[3]
            end
            self.rageArc:SetNativeSecretValue(state.rawRage, state.rawMaxRage, rr, rg, rb)
            self.rageArc:SetPulse(HUD.inCombat and highRageSignal, THEME.bloodHot[1], THEME.bloodHot[2], THEME.bloodHot[3], 0.85)
            local okFmt = pcall(self.rageArc.valueText.SetFormattedText, self.rageArc.valueText, "%d", state.rawRage)
            if not okFmt then pcall(self.rageArc.valueText.SetText, self.rageArc.valueText, state.rawRage) end
            self.rageArc.labelText:SetText("RAGE")
        else
            self.rageArc:SetNativeMode(false)
            self.rageArc:SetValue(ragePct)
            if state.rage >= rageThreshold then
                highRageSignal = true
                self.rageArc:SetColor(THEME.molten[1], THEME.molten[2], THEME.molten[3], THEME.forge[1], THEME.forge[2], THEME.forge[3])
                self.rageArc:SetPulse(HUD.inCombat, THEME.forge[1], THEME.forge[2], THEME.forge[3], 0.85)
                self.rageArc.valueText:SetText(string.format("%d", state.rage))
                self.rageArc.labelText:SetText(HUD.inCombat and "DUMP!" or "")
                if HUD.inCombat and db.alertHighRage and not alertKey then
                    alertKey, alertText, ar, ag, ab = "high_rage", string.format("HIGH RAGE (%d) — DUMP!", state.rage), 1.0, 0.56, 0.14
                end
            elseif state.rage > 0 then
                self.rageArc:SetColor(THEME.crimson[1], THEME.crimson[2], THEME.crimson[3], THEME.bloodHot[1], THEME.bloodHot[2], THEME.bloodHot[3])
                self.rageArc:SetPulse(false)
                self.rageArc.valueText:SetText(string.format("%d", state.rage))
                self.rageArc.labelText:SetText("RAGE")
            else
                self.rageArc:SetPulse(false)
                self.rageArc.valueText:SetText("")
                self.rageArc.labelText:SetText("")
            end
        end

        -- Inner pips: Shield Block (Prot) / Flurry (Fury)
        if state.spec == "Protection" and C.IsSpellKnownByName("Shield Block") then
            for i = 1, state.shieldBlockMaxCharges do
                local active = state.shieldBlockActive and (i <= state.shieldBlockCharges)
                self.rageArc:SetPipState(i, active, THEME.cobalt[1], THEME.cobalt[2], THEME.cobalt[3], active and state.shieldBlockCharges == 1)
            end
        elseif state.spec == "Fury" and state.hasFlurry then
            for i = 1, 3 do
                self.rageArc:SetPipState(i, i <= state.flurryCharges, THEME.crimson[1], THEME.crimson[2], THEME.crimson[3], false)
            end
        end

        -- Top-left dump medallion visual state
        local cdb = GetCharDB()
        if state.queuedSpell then
            self.dumpBtn:SetPulse(true, THEME.forge[1], THEME.forge[2], THEME.forge[3])
            self.dumpBtn:SetRingColor(THEME.forge[1], THEME.forge[2], THEME.forge[3], 1.0)
            self.dumpBtn:SetDesaturated(false, 1.0)
            self.dumpBtn.labelText:SetText("|cffff9024QUEUE|r")
        elseif cdb.preferredDump and highRageSignal and HUD.inCombat then
            self.dumpBtn:SetPulse(true, THEME.molten[1], THEME.molten[2], THEME.molten[3])
            self.dumpBtn:ResetRingColor()
            self.dumpBtn:SetDesaturated(false, 1.0)
            self.dumpBtn.labelText:SetText("")
        else
            self.dumpBtn:SetPulse(false)
            self.dumpBtn:ResetRingColor()
            local usable = cdb.preferredDump and C.IsSpellUsable(cdb.preferredDump) or false
            self.dumpBtn:SetDesaturated(not usable, usable and 1.0 or 0.62)
            self.dumpBtn.labelText:SetText("")
        end
        self.rageArc:UpdateAnimation(elapsed)
    end

    -- 2. Right Arc: Cast/Channel Bar OR Server-Authoritative PLAYER_SWING
    if db.showSwingArc then
        if db.showCastBar ~= false and state.castActive and state.castEnd > state.castStart then
            local dur = state.castEnd - state.castStart
            local rem = math.max(0, state.castEnd - now)
            local pct = state.castIsChannel and (rem / dur) or math.min(1, (now - state.castStart) / dur)
            if state.castIsChannel then
                self.swingArc:SetColor(0.48, 0.84, 1.00, 0.82, 0.94, 1.00)
            else
                self.swingArc:SetColor(THEME.forge[1], THEME.forge[2], THEME.forge[3], THEME.forgeHot[1], THEME.forgeHot[2], THEME.forgeHot[3])
            end
            self.swingArc:SetValue(pct)
            self.swingArc:SetPulse(false)
            self.swingArc.valueText:SetText(string.format("%.1fs", rem))
            self.swingArc.labelText:SetText(state.castName and state.castName:sub(1, 10) or "CAST")
            if state.castIcon then self.rightCapBtn:SetIcon(state.castIcon) end
            self.rightCapBtn:SetDesaturated(false, 1.0)
            self.rightCapBtn:SetPulse(true, THEME.forge[1], THEME.forge[2], THEME.forge[3])
        else
            if self.rightCapDefaultIcon then
                self.rightCapBtn:SetIcon(self.rightCapDefaultIcon)
            end
            if state.swingLastEnd > now and (state.swingLastEnd - state.swingStart) > 0.05 then
                local totalDur = state.swingLastEnd - state.swingStart
                local swRem = math.max(0, state.swingLastEnd - now)
                local swPct = math.min(1, math.max(0, (now - state.swingStart) / totalDur))
                if state.queuedSpell then
                    self.swingArc:SetColor(THEME.forge[1], THEME.forge[2], THEME.forge[3], THEME.forgeHot[1], THEME.forgeHot[2], THEME.forgeHot[3])
                    self.swingArc:SetPulse(true, THEME.forge[1], THEME.forge[2], THEME.forge[3], 0.72)
                    self.swingArc.labelText:SetText(state.queuedSpell == "Cleave" and "CLEAVE" or "HS QUEUED")
                    self.rightCapBtn:SetPulse(true, THEME.forge[1], THEME.forge[2], THEME.forge[3])
                else
                    self.swingArc:SetColor(THEME.steel[1], THEME.steel[2], THEME.steel[3], THEME.swingHot[1], THEME.swingHot[2], THEME.swingHot[3])
                    self.swingArc:SetPulse(false)
                    self.swingArc.labelText:SetText("SWING")
                    self.rightCapBtn:SetPulse(false)
                end
                self.swingArc:SetValue(swPct)
                self.swingArc.valueText:SetText(string.format("%.1fs", swRem))
                self.rightCapBtn:SetDesaturated(false, 1.0)
            else
                self.swingArc:SetValue(0)
                self.swingArc:SetPulse(false)
                self.swingArc.valueText:SetText("")
                self.swingArc.labelText:SetText("")
                self.rightCapBtn:SetDesaturated(false, 0.78)
                self.rightCapBtn:SetPulse(false)
            end
        end
        self.swingArc:UpdateAnimation(elapsed)
    end

    -- 2b. Concentric Inner Off-Hand Dual-Wield Swing Arc
    if self.offhandArc:IsShown() then
        if state.ohSwingLastEnd > now and (state.ohSwingLastEnd - state.ohSwingStart) > 0.05 then
            local ohDur = state.ohSwingLastEnd - state.ohSwingStart
            local ohPct = math.min(1, math.max(0, (now - state.ohSwingStart) / ohDur))
            self.offhandArc:SetValue(ohPct)
        else
            self.offhandArc:SetValue(0)
        end
    end

    -- 3. Top-Center Stance Dock (live via stance bar!)
    local activeStanceName = state.activeStance and state.activeStance.name or nil
    for i = 1, #state.knownStances do
        local st = state.knownStances[i]
        local btn = self.stanceButtons[i]
        if btn and btn:IsShown() then
            if activeStanceName == st.name then
                btn:SetDesaturated(false, 1.0)
                btn:SetRingColor(st.color[1], st.color[2], st.color[3], 1.0)
                btn:SetPulse(false)
            else
                btn:SetDesaturated(true, 0.52)
                btn:SetRingColor(0.38, 0.40, 0.44, 0.85)
                btn:SetPulse(false)
            end
        end
    end

    -- 4. Battle Shout Status Medallion
    if state.battleShout and self.shoutBtn:IsShown() then
        if state.hasBattleShout then
            local sRem = math.max(0, state.shoutExpires - now)
            self.shoutBtn:SetDesaturated(false, 1.0)
            self.shoutBtn:ResetRingColor()
            self.shoutBtn:SetPulse(sRem > 0 and sRem <= 15, THEME.bronze[1], THEME.bronze[2], THEME.bronze[3])
            self.shoutBtn.labelText:SetText((sRem > 0 and sRem <= 30) and string.format("%ds", math.ceil(sRem)) or "")
        else
            self.shoutBtn:SetDesaturated(true, 0.55)
            if db.alertMissingShout and HUD.inCombat then
                self.shoutBtn:SetRingColor(THEME.crimson[1], THEME.crimson[2], THEME.crimson[3], 1.0)
                self.shoutBtn:SetPulse(true, THEME.crimson[1], THEME.crimson[2], THEME.crimson[3])
                self.shoutBtn.labelText:SetText("SHOUT")
                if not alertKey then
                    alertKey, alertText, ar, ag, ab = "no_shout", "BATTLE SHOUT MISSING!", 1.0, 0.34, 0.24
                    alertSound = true
                end
            else
                self.shoutBtn:ResetRingColor()
                self.shoutBtn:SetPulse(false)
                self.shoutBtn.labelText:SetText("")
            end
        end
    end

    -- Rage Generator quick button
    if state.rageGenSpell and self.rageGenBtn:IsShown() then
        local onCD = C.ApplySpellCooldown(self.rageGenBtn.cooldown, self.rageGenBtn.cdText, state.rageGenSpell.spellID or state.rageGenSpell.name)
        self.rageGenBtn:SetDesaturated(onCD and true or false, onCD and 0.58 or 1.0)
    end

    -- 5. Reactive Proc Row (Overpower / Revenge / Execute / Victory Rush)
    if db.showReactiveRow ~= false then
        for i = 1, #state.knownReactives do
            local rDef = state.knownReactives[i]
            local btn = self.reactiveButtons[i]
            if btn and btn:IsShown() then
                local onCD = C.ApplySpellCooldown(btn.cooldown, btn.cdText, rDef.spellID or rDef.name)
                local usable = C.IsSpellUsable(rDef.spellID or rDef.name)
                local ready = (usable == true) and (not onCD)
                local wasReady = state.lastReactiveReady[rDef.name]
                state.lastReactiveReady[rDef.name] = ready
                if ready then
                    if not wasReady and HUD.inCombat then
                        TriggerWarcryPulse(rDef.color[1], rDef.color[2], rDef.color[3], 0.75)
                    end
                    btn:SetAlpha(1.0)
                    btn:SetDesaturated(false, 1.0)
                    btn:SetPulse(true, rDef.color[1], rDef.color[2], rDef.color[3])
                    if rDef.reqStance and activeStanceName and activeStanceName ~= rDef.reqStance then
                        btn.labelText:SetText("|cffffd24c" .. rDef.stanceHint .. "|r")
                    else
                        btn.labelText:SetText("READY")
                    end
                    if db.alertProcs and not alertKey then
                        alertKey = "proc_" .. rDef.short
                        alertText = rDef.name:upper() .. " READY!"
                        ar, ag, ab = rDef.color[1], rDef.color[2], rDef.color[3]
                        alertSound = true
                    end
                else
                    btn:SetAlpha(0.32)
                    btn:SetDesaturated(true, 0.72)
                    btn:SetPulse(false)
                    btn.labelText:SetText("")
                end
                btn:UpdateAnimation(elapsed)
            end
        end
    end

    -- 6. Bottom Cooldown Crescent
    for i = 1, #state.cdSpells do
        local btn = self.cdButtons[i]
        local sp = state.cdSpells[i]
        if btn and btn:IsShown() and sp then
            local onCD = C.ApplySpellCooldown(btn.cooldown, btn.cdText, sp.spellID or sp.name)
            local usable, noRage = C.IsSpellUsable(sp.spellID or sp.name)
            if onCD then
                btn:SetDesaturated(true, 0.60)
                btn:SetPulse(false)
            elseif noRage then
                btn:SetDesaturated(false, 0.68)
                btn.icon:SetVertexColor(0.92, 0.44, 0.44)
                btn:SetPulse(false)
            elseif usable then
                btn:SetDesaturated(false, 1.0)
                btn.icon:SetVertexColor(1, 1, 1)
                btn:SetPulse(false)
            else
                btn:SetDesaturated(true, 0.55)
                btn.icon:SetVertexColor(1, 1, 1)
                btn:SetPulse(false)
            end
            btn:UpdateAnimation(elapsed)
        end
    end

    -- Dynamic Rage spike glow & expanding Warcry Shockwave shout animation (respects Design Opacity slider!)
    if self.hornLeft and self.hornRight and self.roarLeft and self.roarRight and (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false) then
        local R = JimJimHUDDB.arcRadius or 155
        local sc = R / 155.0
        local offset = 105 * sc
        local dAlpha = (JimJimHUDDB and JimJimHUDDB.designAlpha) or 0.90
        state.roarPhase = (state.roarPhase or 0) + elapsed * 4.5
        local rHeat = 0.65 + 0.35 * ragePct
        local hornAlpha = math.min(1.0, ((HUD.inCombat and 0.90 or 0.78) + 0.12 * ragePct) * dAlpha)
        self.hornLeft:SetVertexColor(1.0, 0.88 - 0.16 * ragePct, 0.86 - 0.20 * ragePct)
        self.hornRight:SetVertexColor(1.0, 0.88 - 0.16 * ragePct, 0.86 - 0.20 * ragePct)
        self.hornLeft:SetAlpha(hornAlpha)
        self.hornRight:SetAlpha(hornAlpha)

        local roarElapsed = now - (state.roarStart or 0)
        if state.roarStart > 0 and roarElapsed >= 0 and roarElapsed < (state.roarDuration or 1.25) then
            local p = roarElapsed / (state.roarDuration or 1.25)
            local expand = 1.0 + 0.18 * p
            local drift = 18 * p * sc
            local a = (1.0 - p) * 0.95 * dAlpha
            local rc = state.roarColor
            self.roarLeft:SetSize(256 * sc * expand, 512 * sc * expand)
            self.roarLeft:ClearAllPoints()
            self.roarLeft:SetPoint("RIGHT", self.root, "CENTER", -offset - drift, 0)
            self.roarLeft:SetVertexColor(rc[1], rc[2], rc[3])
            self.roarLeft:SetAlpha(a)

            self.roarRight:SetSize(256 * sc * expand, 512 * sc * expand)
            self.roarRight:ClearAllPoints()
            self.roarRight:SetPoint("LEFT", self.root, "CENTER", offset + drift, 0)
            self.roarRight:SetVertexColor(rc[1], rc[2], rc[3])
            self.roarRight:SetAlpha(a)
        elseif HUD.inCombat and highRageSignal then
            local w = 0.5 + 0.5 * math.sin(state.roarPhase)
            local breath = 1.0 + 0.05 * w
            local a = (0.38 + 0.44 * w) * dAlpha
            self.roarLeft:SetSize(256 * sc * breath, 512 * sc * breath)
            self.roarLeft:ClearAllPoints()
            self.roarLeft:SetPoint("RIGHT", self.root, "CENTER", -offset, 0)
            self.roarLeft:SetVertexColor(1.0, 0.16, 0.08)
            self.roarLeft:SetAlpha(a)

            self.roarRight:SetSize(256 * sc * breath, 512 * sc * breath)
            self.roarRight:ClearAllPoints()
            self.roarRight:SetPoint("LEFT", self.root, "CENTER", offset, 0)
            self.roarRight:SetVertexColor(1.0, 0.16, 0.08)
            self.roarRight:SetAlpha(a)
        else
            self.roarLeft:SetAlpha(0)
            self.roarRight:SetAlpha(0)
        end
    end

    self.dumpBtn:UpdateAnimation(elapsed)
    self.rightCapBtn:UpdateAnimation(elapsed)
    self.shoutBtn:UpdateAnimation(elapsed)
    SetAlert(self, alertKey, alertText, ar or 1, ag or 0.3, ab or 0.2, alertSound)
end

-- =========================================================================
-- Live Test / Preview Mode
-- =========================================================================
function W:UpdateTestMode(t, elapsed)
    local db = GetDB()
    local spec = state.spec
    local demoRage = math.floor(15 + 78 * (0.5 + 0.5 * math.sin(t * 0.85)))
    local overDump = demoRage >= (db.rageDumpThreshold or 60)

    if db.showRageArc then
        self.rageArc:SetNativeMode(false)
        self.rageArc:SetValue(demoRage / 100)
        if overDump then
            self.rageArc:SetColor(THEME.molten[1], THEME.molten[2], THEME.molten[3], THEME.forge[1], THEME.forge[2], THEME.forge[3])
            self.rageArc:SetPulse(true, THEME.forge[1], THEME.forge[2], THEME.forge[3], 0.78)
            self.rageArc.labelText:SetText("DUMP!")
            self.dumpBtn:SetPulse(true, THEME.forge[1], THEME.forge[2], THEME.forge[3])
        else
            self.rageArc:SetColor(THEME.crimson[1], THEME.crimson[2], THEME.crimson[3], THEME.molten[1], THEME.molten[2], THEME.molten[3])
            self.rageArc:SetPulse(false)
            self.rageArc.labelText:SetText("RAGE")
            self.dumpBtn:SetPulse(false)
        end
        self.rageArc.valueText:SetText(tostring(demoRage))
        self.rageArc:UpdateAnimation(elapsed)
    end

    if db.showSwingArc then
        local swPct = (t % 3.2) / 3.2
        if overDump and db.showQueueHighlight ~= false then
            self.swingArc:SetColor(THEME.forge[1], THEME.forge[2], THEME.forge[3], THEME.forgeHot[1], THEME.forgeHot[2], THEME.forgeHot[3])
            self.swingArc:SetPulse(true, THEME.forge[1], THEME.forge[2], THEME.forge[3], 0.72)
            self.swingArc.labelText:SetText("HS QUEUED")
        else
            self.swingArc:SetColor(THEME.steel[1], THEME.steel[2], THEME.steel[3], THEME.swingHot[1], THEME.swingHot[2], THEME.swingHot[3])
            self.swingArc:SetPulse(false)
            self.swingArc.labelText:SetText("SWING")
        end
        self.swingArc:SetValue(swPct)
        self.swingArc.valueText:SetText(string.format("%.1fs", 3.2 * (1 - swPct)))
        self.swingArc:UpdateAnimation(elapsed)
    end

    if self.offhandArc:IsShown() then
        self.offhandArc:SetValue((t % 2.1) / 2.1)
    end

    if spec == "Protection" then
        for i = 1, state.shieldBlockMaxCharges do
            self.rageArc:SetPipState(i, true, THEME.cobalt[1], THEME.cobalt[2], THEME.cobalt[3], false)
        end
        SetAlert(self, "test_prot", "REVENGE READY!  (Preview)", THEME.cobalt[1], THEME.cobalt[2], THEME.cobalt[3], false)
    elseif spec == "Fury" then
        local fl = (math.floor(t) % 3) + 1
        for i = 1, 3 do
            self.rageArc:SetPipState(i, i <= fl, THEME.crimson[1], THEME.crimson[2], THEME.crimson[3], false)
        end
        SetAlert(self, "test_fury", "EXECUTE READY!  (Preview)", THEME.crimson[1], THEME.crimson[2], THEME.crimson[3], false)
    else
        SetAlert(self, "test_arms", "OVERPOWER READY!  (Preview)", THEME.bronze[1], THEME.bronze[2], THEME.bronze[3], false)
    end

    -- Fire a roaring Warcry shockwave pulse every 3.5s in Test Mode!
    if self.roarLeft and self.roarRight and (JimJimHUDDB.showClassDesign ~= false) and (db.showClassArt ~= false) then
        local R = JimJimHUDDB.arcRadius or 155
        local sc = R / 155.0
        local offset = 105 * sc
        local dAlpha = (JimJimHUDDB and JimJimHUDDB.designAlpha) or 0.90
        local p = (t % 3.5) / 1.35
        if p <= 1.0 then
            local expand = 1.0 + 0.18 * p
            local drift = 18 * p * sc
            local a = (1.0 - p) * 0.95 * dAlpha
            self.roarLeft:SetSize(256 * sc * expand, 512 * sc * expand)
            self.roarLeft:ClearAllPoints()
            self.roarLeft:SetPoint("RIGHT", self.root, "CENTER", -offset - drift, 0)
            self.roarLeft:SetVertexColor(1.0, 0.26, 0.12)
            self.roarLeft:SetAlpha(a)

            self.roarRight:SetSize(256 * sc * expand, 512 * sc * expand)
            self.roarRight:ClearAllPoints()
            self.roarRight:SetPoint("LEFT", self.root, "CENTER", offset + drift, 0)
            self.roarRight:SetVertexColor(1.0, 0.26, 0.12)
            self.roarRight:SetAlpha(a)
        else
            self.roarLeft:SetAlpha(0)
            self.roarRight:SetAlpha(0)
        end
        self.hornLeft:SetAlpha(0.95 * dAlpha)
        self.hornRight:SetAlpha(0.95 * dAlpha)
    end

    self.shoutBtn:SetDesaturated(false, 1.0)
    self.shoutBtn:SetPulse(false)
    self.dumpBtn:UpdateAnimation(elapsed)
    self.rightCapBtn:UpdateAnimation(elapsed)
end

-- =========================================================================
-- Warrior Options Tab (plugged into Options.lua Tab 3!)
-- =========================================================================
local optWidgets = {}

local function CycleDump()
    if #state.knownDumps == 0 then return end
    local cdb = GetCharDB()
    local cur = cdb.preferredDump
    local nextIdx = 1
    for i, item in ipairs(state.knownDumps) do
        if item.name == cur then
            nextIdx = (i % #state.knownDumps) + 1
            break
        end
    end
    cdb.preferredDump = state.knownDumps[nextIdx].name
    W:BindInteractiveButtons()
    W:RefreshOptions()
end

function W:BuildOptionsPanel(panel, O)
    local db = GetDB()
    O.CreateSectionHeader(panel, "Rage & Swing Arcs", 0, -4, 500)

    optWidgets.showRageArc = O.CreateCheck(panel, "Left Rage Gauge Arc", 0, -28,
        function() return db.showRageArc end,
        function(v) db.showRageArc = v; W:ApplyLayout() end)

    optWidgets.showSwingArc = O.CreateCheck(panel, "Right Swing Timer Arc (PLAYER_SWING)", 220, -28,
        function() return db.showSwingArc end,
        function(v) db.showSwingArc = v; W:ApplyLayout() end)

    optWidgets.showOH = O.CreateCheck(panel, "Dual-Wield Off-Hand Inner Arc", 0, -54,
        function() return db.showOffhandArc end,
        function(v) db.showOffhandArc = v; W:ApplyLayout() end)

    optWidgets.showCast = O.CreateCheck(panel, "Right Arc Cast / Channel Bar", 220, -54,
        function() return db.showCastBar ~= false end,
        function(v) db.showCastBar = v end)

    optWidgets.showQueue = O.CreateCheck(panel, "Highlight Heroic Strike / Cleave Queue", 0, -80,
        function() return db.showQueueHighlight ~= false end,
        function(v) db.showQueueHighlight = v end)

    O.CreateSectionHeader(panel, "Stances, Procs & Cooldowns", 0, -112, 500)

    optWidgets.showDock = O.CreateCheck(panel, "Top Stance, Shout & Bloodrage Dock", 0, -134,
        function() return db.showStanceDock ~= false end,
        function(v) db.showStanceDock = v; W:ApplyLayout() end)

    optWidgets.showReact = O.CreateCheck(panel, "Reactive Proc Row (OP / Rev / Exec / VR)", 240, -134,
        function() return db.showReactiveRow ~= false end,
        function(v) db.showReactiveRow = v; W:ApplyLayout() end)

    optWidgets.showCD = O.CreateCheck(panel, "Bottom Cooldown Crescent", 0, -160,
        function() return db.showCooldownRow ~= false end,
        function(v) db.showCooldownRow = v; W:ApplyLayout() end)

    optWidgets.showClassArt = O.CreateCheck(panel, "Show Rage Horns & Warcry Waves", 240, -160,
        function() return db.showClassArt ~= false end,
        function(v) db.showClassArt = v; W:ApplyLayout() end)

    O.CreateSectionHeader(panel, "Alerts & Thresholds", 0, -196, 500)

    optWidgets.alShout = O.CreateCheck(panel, "Missing Battle Shout Alert (Combat)", 0, -220,
        function() return db.alertMissingShout end,
        function(v) db.alertMissingShout = v end)

    optWidgets.alProcs = O.CreateCheck(panel, "Reactive Proc Callouts & Sound", 240, -220,
        function() return db.alertProcs end,
        function(v) db.alertProcs = v end)

    optWidgets.alRage = O.CreateCheck(panel, "High Rage Dump Alert", 0, -246,
        function() return db.alertHighRage end,
        function(v) db.alertHighRage = v end)

    optWidgets.rageSlider = O.CreateSlider(panel, "Rage Dump Threshold", 246, -246, 224, 40, 90, 5, "%d Rage",
        function() return db.rageDumpThreshold or 60 end,
        function(v) db.rageDumpThreshold = v end)

    O.CreateSectionHeader(panel, "Primary Rage Dump Button", 0, -304, 500)
    local note = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("TOPLEFT", 0, -324)
    note:SetText("Tip: Right-click the top-left medallion on the HUD out of combat to switch Heroic Strike / Cleave.")

    optWidgets.prefDumpBtn = O.CreateActionButton(panel, "Rage Dump", 0, -346, 232, 26, CycleDump)
    self:RefreshOptions()
end

function W:RefreshOptions()
    for _, w in pairs(optWidgets) do
        if w.Refresh then w:Refresh() end
    end
    local cdb = GetCharDB()
    if optWidgets.prefDumpBtn then
        optWidgets.prefDumpBtn:SetText("Rage Dump: " .. (cdb.preferredDump or "None"))
    end
end

function W:PrintDebug()
    HUD:Print(string.format("Warrior: Spec=%s Rage=%d/%d (Secret=%s) Stance=%s DW=%s Shield=%s Stances=%d Reactives=%d CDs=%d Queued=%s",
        tostring(state.spec), state.rage, state.maxRage, tostring(state.rageIsSecret),
        tostring(state.activeStance and state.activeStance.name),
        tostring(state.hasOffhandWeapon), tostring(state.hasShield),
        #state.knownStances, #state.knownReactives, #state.cdSpells,
        tostring(state.queuedSpell)))
end
