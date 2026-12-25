-- JimJimHUD: Paladin Class Module (Cathedral Gold & Radiant Light Aesthetic)
-- Feature parity target: PaladinSealHUD + Lightbringer + Pally HUD combined for WoW Forever (16001)
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local SD = HUD.SpecDetector
local AE = HUD.ArcEngine
local SB = HUD.SecureButtons

local P = {}
HUD:RegisterClassModule("PALADIN", P)

P.classToken = "PALADIN"
P.icon = "Interface\\Icons\\Spell_Holy_AuraOfLight"

-- Holy Yellow-Gold, Radiant Light & Angelic Wings Theme
local PAL_RING = HUD.MEDIA_PATH .. "Paladin\\PaladinRingFrame"
local THEME = {
    gold      = { 1.00, 0.86, 0.24 },
    goldDeep  = { 1.00, 0.78, 0.14 },
    light     = { 1.00, 0.97, 0.72 },
    rose      = { 0.96, 0.55, 0.73 },
    crimson   = { 0.96, 0.28, 0.26 },
    guardian  = { 0.22, 0.74, 0.98 },
    holy      = { 1.00, 0.92, 0.34 },
    obsidian  = { 0.10, 0.08, 0.02, 0.74 },
    trimGold  = { 1.00, 0.86, 0.34, 0.82 },
}

-- =========================================================================
-- WoW Forever Paladin Spell Definitions (matched dynamically by name!)
-- =========================================================================
local SEALS = {
    { name = "Seal of Righteousness", short = "SoR",  dur = 30, color = { 1.00, 0.82, 0.30 }, fallbackIcon = "Interface\\Icons\\Ability_ThunderBolt" },
    { name = "Seal of Command",       short = "SoC",  dur = 30, color = { 1.00, 0.42, 0.21 }, fallbackIcon = "Interface\\Icons\\Ability_Warrior_InnerRage" },
    { name = "Seal of Fury",          short = "SoF",  dur = 30, color = { 0.22, 0.74, 0.98 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_SealOfFury" },
    { name = "Seal of the Crusader",  short = "SotC", dur = 30, color = { 0.96, 0.62, 0.04 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_HolySmite" },
    { name = "Seal of Justice",       short = "SoJ",  dur = 30, color = { 0.75, 0.52, 0.99 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_SealOfWrath" },
    { name = "Seal of Light",         short = "SoL",  dur = 30, color = { 0.29, 0.87, 0.50 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_HealingAura" },
    { name = "Seal of Wisdom",        short = "SoW",  dur = 30, color = { 0.38, 0.65, 0.98 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_RighteousnessAura" },
}
local SEAL_BY_NAME = {}
for _, s in ipairs(SEALS) do SEAL_BY_NAME[s.name] = s end

local AURAS = {
    { name = "Devotion Aura",          short = "Devo",   color = { 0.85, 0.88, 0.96 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_DevotionAura" },
    { name = "Retribution Aura",       short = "Ret",    color = { 1.00, 0.50, 0.24 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_AuraOfLight" },
    { name = "Concentration Aura",     short = "Conc",   color = { 0.38, 0.72, 1.00 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_MindSooth" },
    { name = "Shadow Resistance Aura", short = "Shadow", color = { 0.68, 0.38, 0.96 }, fallbackIcon = "Interface\\Icons\\Spell_Shadow_SealOfKings" },
    { name = "Frost Resistance Aura",  short = "Frost",  color = { 0.42, 0.84, 1.00 }, fallbackIcon = "Interface\\Icons\\Spell_Frost_WizardMark" },
    { name = "Fire Resistance Aura",   short = "Fire",   color = { 1.00, 0.42, 0.20 }, fallbackIcon = "Interface\\Icons\\Spell_Fire_SealOfFire" },
    { name = "Sanctity Aura",          short = "Sanc",   color = { 1.00, 0.86, 0.36 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_MindVision" },
    { name = "Resistance Aura",        short = "Resist", color = { 0.55, 0.82, 0.96 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_Resilience" },
}

local BLESSINGS = {
    { name = "Blessing of Kings",      short = "Kings",  color = { 0.96, 0.55, 0.73 }, fallbackIcon = "Interface\\Icons\\Spell_Magic_MageArmor" },
    { name = "Blessing of Might",      short = "Might",  color = { 1.00, 0.52, 0.28 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_FistOfJustice" },
    { name = "Blessing of Wisdom",     short = "Wisdom", color = { 0.36, 0.68, 1.00 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_SealOfWisdom" },
    { name = "Blessing of Sanctuary",  short = "Sanc",   color = { 0.42, 0.86, 0.64 }, fallbackIcon = "Interface\\Icons\\Spell_Nature_LightningShield" },
    { name = "Blessing of Protection", short = "BoP",    color = { 1.00, 0.92, 0.52 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_SealOfProtection" },
    { name = "Blessing of Freedom",    short = "Free",   color = { 0.98, 0.82, 0.32 }, fallbackIcon = "Interface\\Icons\\Spell_Holy_SealOfValor" },
}

-- Spec-ordered bottom crescent cooldown rows (unknown spells are automatically hidden!)
local CD_LISTS = {
    Retribution = { "Judgement", "Holy Strike", "Consecration", "Exorcism", "Hammer of Wrath", "Divine Shield", "Lay on Hands" },
    Protection  = { "Holy Shield", "Judgement", "Holy Strike", "Consecration", "Hammer of Wrath", "Divine Shield", "Lay on Hands" },
    Holy        = { "Holy Shock", "Light's Vigil", "Divine Favor", "Judgement", "Cleanse", "Purify", "Divine Shield", "Lay on Hands" },
}

local DEFAULT_CLASS_DB = {
    showClassArt = true,
    showSealArc = true,
    showRightArc = true,
    showPips = true,
    showCooldownRow = true,
    showButtons = true,
    showCastBar = true,
    showHolyFSR = false,
    estimateEchoes = true,
    alertMissingAura = true,
    alertMissingSeal = true,
    alertExpiringSeal = true,
    expiringThreshold = 5,
    alertMissingRF = true,
    alertMissingBlessing = true,
    alertEchoSwap = true,
    alertHolyProcs = true,
}

-- =========================================================================
-- Live Runtime State (hybrid OOC Aura sync + combat-safe event tracking)
-- =========================================================================
local state = {
    spec = "Retribution",
    -- Seal tracking
    activeSeal = nil,
    sealStart = 0,
    sealDuration = 30,
    sealExpires = 0,
    sealCacheDur = {},
    -- Aura tracking (from stance bar — 100% live in combat!)
    activeAura = nil,
    -- Blessing tracking
    hasSelfBlessing = false,
    activeBlessing = nil,
    -- Retribution: Unsealed Wrath Echoes + Vengeance + Melee Swing Timer
    hasUnsealedWrath = false,
    echoCount = 0,
    echoSeal = nil,
    echoExpires = 0,
    vengeanceStacks = 0,
    vengeanceExpires = 0,
    inMeleeSwing = false,
    swingStart = 0,
    swingDuration = 3.2,
    swingLastEnd = 0,
    -- Protection: Righteous Fury + Holy Shield + Redoubt + Shieldsworn
    hasRighteousFury = false,
    rfExpires = 0,
    hsActive = false,
    hsStart = 0,
    hsDuration = 10,
    hsExpires = 0,
    hsCharges = 0,
    redoubtActive = false,
    redoubtExpires = 0,
    redoubtCharges = 0,
    hasShieldsworn = false,
    -- Holy: Light's Vigil + Oath of Light + Infusion of Light + Divine Favor + 5s rule
    vigilActive = false,
    vigilStart = 0,
    vigilExpires = 0,
    infusionActive = false,
    infusionStart = 0,
    infusionExpires = 0,
    oathActive = false,
    oathTarget = nil,
    divineFavorActive = false,
    lastManaCast = 0,
    -- Spell cast / channel bar (doubles on right curved arc)
    castActive = false,
    castIsChannel = false,
    castName = nil,
    castIcon = nil,
    castStart = 0,
    castEnd = 0,
    -- Alert debounce
    lastAlertKey = nil,
    lastSoundTime = 0,
    alertPhase = 0,
    -- Cached dynamic spell lists
    knownSeals = {},
    knownAuras = {},
    knownBlessings = {},
    cdSpells = {},
}

local function GetDB()
    return HUD:GetClassDB("PALADIN", DEFAULT_CLASS_DB)
end

local function GetCharDB()
    if not JimJimHUDCharDB then JimJimHUDCharDB = {} end
    if type(JimJimHUDCharDB.paladin) ~= "table" then JimJimHUDCharDB.paladin = {} end
    return JimJimHUDCharDB.paladin
end

-- Check if a shield is equipped (for leveling Protection fallback when 0 talents spent)
local function HasShieldEquipped()
    local itemID = GetInventoryItemID and GetInventoryItemID("player", 17)
    if not itemID or C.IsSecret(itemID) then return false end
    local _, _, _, _, _, classID, subClassID
    if C_Item and C_Item.GetItemInfoInstant then
        _, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(itemID)
    elseif GetItemInfoInstant then
        _, _, _, _, _, classID, subClassID = GetItemInfoInstant(itemID)
    end
    -- Armor (4), Shield (6)
    return (classID == 4 and subClassID == 6)
end

function P:GetLevelingFallbackSpec()
    if state.hasRighteousFury or HasShieldEquipped() then
        return "Protection"
    end
    return "Retribution"
end

-- =========================================================================
-- Dynamic Spellbook & Talent Discovery (hides unknown spells automatically!)
-- =========================================================================
local function RefreshKnownSpells()
    state.knownSeals = {}
    for _, def in ipairs(SEALS) do
        local known = C.IsSpellKnownByName(def.name)
        if known then
            table.insert(state.knownSeals, {
                name = def.name,
                short = def.short,
                dur = def.dur,
                color = def.color,
                spellID = known.spellID,
                icon = known.icon or def.fallbackIcon,
            })
        end
    end

    state.knownAuras = {}
    for _, def in ipairs(AURAS) do
        local known = C.IsSpellKnownByName(def.name)
        if known then
            table.insert(state.knownAuras, {
                name = def.name,
                short = def.short,
                color = def.color,
                spellID = known.spellID,
                icon = known.icon or def.fallbackIcon,
            })
        end
    end
    -- Also capture any WoW Forever renamed/merged Resistance Aura not explicitly listed
    if #state.knownAuras > 0 then
        local seen = {}
        for _, a in ipairs(state.knownAuras) do seen[a.name] = true end
        for name, entry in pairs(C.knownByName) do
            if (not seen[name]) and (not entry.isPassive) and name:find("Aura") and not name:find("Mastery") then
                table.insert(state.knownAuras, {
                    name = name,
                    short = name:gsub(" Aura", ""):sub(1, 6),
                    color = THEME.gold,
                    spellID = entry.spellID,
                    icon = entry.icon or 134400,
                })
                seen[name] = true
            end
        end
    end

    state.knownBlessings = {}
    for _, def in ipairs(BLESSINGS) do
        local known = C.IsSpellKnownByName(def.name)
        if known then
            table.insert(state.knownBlessings, {
                name = def.name,
                short = def.short,
                color = def.color,
                spellID = known.spellID,
                icon = known.icon or def.fallbackIcon,
            })
        end
    end

    -- Detect key WoW Forever talents
    state.hasUnsealedWrath = C.HasTalentByName("Unsealed Wrath")
    state.hasShieldsworn = C.HasTalentByName("Shieldsworn")

    -- Auto-pick sensible defaults for preferred spells if unset or no longer known
    local cdb = GetCharDB()
    local function EnsureValidPref(key, list, preferOrder)
        local cur = cdb[key]
        if cur then
            for _, item in ipairs(list) do
                if item.name == cur then return item.name end
            end
        end
        if preferOrder then
            for _, pname in ipairs(preferOrder) do
                for _, item in ipairs(list) do
                    if item.name == pname then
                        cdb[key] = item.name
                        return item.name
                    end
                end
            end
        end
        if list[1] then
            cdb[key] = list[1].name
            return list[1].name
        end
        cdb[key] = nil
        return nil
    end

    local sealPref = (state.spec == "Protection") and { "Seal of Fury", "Seal of Righteousness" }
        or (state.spec == "Holy") and { "Seal of Wisdom", "Seal of Light", "Seal of Righteousness" }
        or { "Seal of Command", "Seal of Righteousness" }
    EnsureValidPref("preferredSeal", state.knownSeals, sealPref)

    -- Pick a different twist seal automatically if Unsealed Wrath / 2+ seals known
    local curTwist = cdb.twistSeal
    local twistValid = false
    if curTwist and curTwist ~= cdb.preferredSeal then
        for _, s in ipairs(state.knownSeals) do
            if s.name == curTwist then twistValid = true; break end
        end
    end
    if not twistValid then
        cdb.twistSeal = nil
        for _, s in ipairs(state.knownSeals) do
            if s.name ~= cdb.preferredSeal then
                cdb.twistSeal = s.name
                break
            end
        end
    end

    local auraPref = (state.spec == "Holy") and { "Concentration Aura", "Devotion Aura" }
        or (state.spec == "Protection") and { "Devotion Aura", "Retribution Aura" }
        or { "Retribution Aura", "Sanctity Aura", "Devotion Aura" }
    EnsureValidPref("preferredAura", state.knownAuras, auraPref)

    local blessPref = (state.spec == "Holy") and { "Blessing of Wisdom", "Blessing of Kings" }
        or (state.spec == "Protection") and { "Blessing of Sanctuary", "Blessing of Kings", "Blessing of Might" }
        or { "Blessing of Might", "Blessing of Kings" }
    EnsureValidPref("preferredBlessing", state.knownBlessings, blessPref)

    -- Build spec-ordered known cooldown spells (up to 7 slots, avoiding Cleanse+Purify duplicate
    -- and skipping the spell already mounted on the top-right spec cap medallion!)
    state.cdSpells = {}
    state.rightCapSpellName = nil
    if state.spec == "Protection" then
        if C.IsSpellKnownByName("Holy Shield") then
            state.rightCapSpellName = "Holy Shield"
        end
    elseif state.spec == "Holy" then
        if C.IsSpellKnownByName("Light's Vigil") then
            state.rightCapSpellName = "Light's Vigil"
        elseif C.IsSpellKnownByName("Holy Shock") then
            state.rightCapSpellName = "Holy Shock"
        end
    end

    local rawList = CD_LISTS[state.spec] or CD_LISTS.Retribution
    local hasCleanse = C.IsSpellKnownByName("Cleanse") ~= nil
    for _, spellName in ipairs(rawList) do
        if (spellName == "Purify" and hasCleanse) or (state.rightCapSpellName and spellName == state.rightCapSpellName) then
            -- Skip Purify when Cleanse supersedes it, and don't duplicate the top-right cap spell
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
-- Hybrid Buff / Aura / Spellcast Sync
-- =========================================================================
local function SyncAuraFromStanceBar()
    local active = C.GetActiveStanceAura()
    state.activeAura = active
end

local function SyncBuffsOutOfCombat()
    if InCombatLockdown() then return end
    local buffs, hadSecret = C.ScanUnitBuffs("player")
    if hadSecret then return end

    local now = GetTime()

    -- Seals
    local foundSeal = nil
    for _, s in ipairs(SEALS) do
        local b = buffs[s.name]
        if b then
            foundSeal = s.name
            local dur = (b.duration and b.duration > 0) and b.duration or state.sealCacheDur[s.name] or s.dur
            state.sealCacheDur[s.name] = dur
            state.activeSeal = s.name
            state.sealDuration = dur
            if b.expirationTime and b.expirationTime > 0 then
                state.sealExpires = b.expirationTime
                state.sealStart = b.expirationTime - dur
            else
                state.sealStart = now
                state.sealExpires = now + dur
            end
            break
        end
    end
    if not foundSeal then
        state.activeSeal = nil
        state.sealExpires = 0
    end

    -- Self Blessing
    state.hasSelfBlessing = false
    state.activeBlessing = nil
    for _, bl in ipairs(BLESSINGS) do
        if buffs[bl.name] or buffs["Greater " .. bl.name] then
            state.hasSelfBlessing = true
            state.activeBlessing = bl.name
            break
        end
    end

    -- Righteous Fury
    local rf = buffs["Righteous Fury"]
    if rf then
        state.hasRighteousFury = true
        state.rfExpires = (rf.expirationTime and rf.expirationTime > 0) and rf.expirationTime or (now + 1800)
    else
        state.hasRighteousFury = false
        state.rfExpires = 0
    end

    -- Holy Shield
    local hs = buffs["Holy Shield"]
    if hs then
        state.hsActive = true
        state.hsDuration = (hs.duration and hs.duration > 0) and hs.duration or 10
        state.hsExpires = (hs.expirationTime and hs.expirationTime > 0) and hs.expirationTime or (now + state.hsDuration)
        state.hsStart = state.hsExpires - state.hsDuration
        state.hsCharges = (hs.stacks and hs.stacks > 0) and hs.stacks or 4
    else
        state.hsActive = false
        state.hsCharges = 0
    end

    -- Redoubt
    local rd = buffs["Redoubt"]
    if rd then
        state.redoubtActive = true
        state.redoubtExpires = (rd.expirationTime and rd.expirationTime > 0) and rd.expirationTime or (now + 10)
        state.redoubtCharges = (rd.stacks and rd.stacks > 0) and rd.stacks or 5
    else
        state.redoubtActive = false
        state.redoubtCharges = 0
    end

    -- Vengeance
    local vg = buffs["Vengeance"]
    if vg then
        state.vengeanceStacks = (vg.stacks and vg.stacks > 0) and vg.stacks or 1
        state.vengeanceExpires = (vg.expirationTime and vg.expirationTime > 0) and vg.expirationTime or (now + 30)
    else
        state.vengeanceStacks = 0
        state.vengeanceExpires = 0
    end

    -- Infusion of Light
    local iof = buffs["Infusion of Light"]
    if iof then
        state.infusionActive = true
        state.infusionExpires = (iof.expirationTime and iof.expirationTime > 0) and iof.expirationTime or (now + 15)
        state.infusionStart = state.infusionExpires - 15
    else
        state.infusionActive = false
    end

    -- Divine Favor
    state.divineFavorActive = buffs["Divine Favor"] ~= nil

    -- Check Echo buffs directly out of combat (Unsealed Wrath: "Echo of Command", etc.)
    local foundEcho = false
    for bName, bData in pairs(buffs) do
        if bName:find("Echo of ", 1, true) then
            foundEcho = true
            local sPart = bName:gsub("Echo of ", "Seal of ")
            if not SEAL_BY_NAME[sPart] then
                if bName:find("Crusader") then sPart = "Seal of the Crusader" end
            end
            state.echoSeal = SEAL_BY_NAME[sPart] and sPart or state.activeSeal
            state.echoCount = (bData.stacks and bData.stacks > 0) and bData.stacks or 1
            state.echoExpires = (bData.expirationTime and bData.expirationTime > 0) and bData.expirationTime or (now + 15)
            break
        end
    end
    if not foundEcho and state.echoExpires < now then
        state.echoCount = 0
        state.echoSeal = nil
    end

    SyncAuraFromStanceBar()
end

local function RefreshWeaponSpeed()
    if UnitAttackSpeed then
        local ok, mainSpeed = pcall(UnitAttackSpeed, "player")
        mainSpeed = ok and C.SafeNumber(mainSpeed) or nil
        if mainSpeed and mainSpeed > 0.4 then
            state.swingDuration = mainSpeed
        end
    end
end

-- Secret-value safe player cast/channel bar sync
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
        -- In Classic/Forever finishing or stopping a cast clears swing until next real PLAYER_SWING
        if wasActive then
            state.swingLastEnd = 0
        end
    end
end

local function OnPlayerSpellSucceeded(spellID)
    local name = C.GetSpellName(spellID) or C.knownByID[spellID]
    if not name then return end
    local now = GetTime()

    -- Track mana spend for Holy 5-second rule rhythm ONLY when the spell actually costs mana
    -- (0-mana toggles like Paladin Auras never trigger FSR or any timer!)
    if C.SpellCostsMana(spellID) then
        state.lastManaCast = now
    end

    -- Seal cast / swap!
    local sealDef = SEAL_BY_NAME[name]
    if sealDef then
        -- Unsealed Wrath: switching to a DIFFERENT seal clears/unleashes stored Echoes on next swing
        if state.activeSeal and state.activeSeal ~= name and state.echoCount > 0 then
            state.echoCount = 0
            state.echoSeal = nil
            state.echoExpires = 0
        end
        local dur = state.sealCacheDur[name] or sealDef.dur or 30
        state.activeSeal = name
        state.sealStart = now
        state.sealDuration = dur
        state.sealExpires = now + dur
        return
    end

    -- Righteous Fury
    if name == "Righteous Fury" then
        state.hasRighteousFury = true
        state.rfExpires = now + 1800
        return
    end

    -- Holy Shield
    if name == "Holy Shield" then
        state.hsActive = true
        state.hsStart = now
        state.hsDuration = 10
        state.hsExpires = now + 10
        state.hsCharges = 4
        return
    end

    -- Blessings (if self-cast or no target)
    for _, bl in ipairs(BLESSINGS) do
        if name == bl.name then
            if (not UnitExists("target")) or UnitIsUnit("target", "player") then
                state.hasSelfBlessing = true
                state.activeBlessing = name
            end
            return
        end
    end

    -- Holy: Light's Vigil & Oath of Light & Divine Favor
    if name == "Light's Vigil" then
        state.vigilActive = true
        state.vigilStart = now
        state.vigilExpires = now + 30
        return
    end

    if name == "Holy Shock" and state.vigilActive then
        -- Consumes Light's Vigil if cast on the Vigil target (approximate cleanly)
        state.vigilActive = false
        state.vigilExpires = 0
        return
    end

    if name == "Oath of Light" then
        state.oathActive = true
        local tName = UnitExists("target") and UnitName("target") or nil
        if tName and not C.IsSecret(tName) then
            state.oathTarget = C.SafeString(tName)
        else
            state.oathTarget = "Ally"
        end
        return
    end

    if name == "Divine Favor" then
        state.divineFavorActive = true
        return
    end

    if state.divineFavorActive and (name == "Holy Light" or name == "Flash of Light" or name == "Holy Shock") then
        state.divineFavorActive = false
    end

    if state.infusionActive and name == "Holy Light" then
        state.infusionActive = false
    end
end

-- Record a real white melee swing from server-authoritative PLAYER_SWING
-- (resets swing timer + builds Unsealed Wrath Echoes!)
local function OnWhiteSwingHit(didLand, exactDuration)
    local now = GetTime()
    if exactDuration and exactDuration > 0 then
        state.swingDuration = exactDuration
    else
        RefreshWeaponSpeed()
    end
    state.swingStart = now
    state.swingLastEnd = now + state.swingDuration

    local db = GetDB()
    if didLand and state.hasUnsealedWrath and db.estimateEchoes and state.activeSeal then
        if state.echoSeal == state.activeSeal and state.echoExpires > now then
            state.echoCount = math.min(3, state.echoCount + 1)
        else
            state.echoSeal = state.activeSeal
            state.echoCount = 1
        end
        state.echoExpires = now + 15
    end
end

-- =========================================================================
-- UI Construction
-- =========================================================================
function P:Init(anchor)
    self.anchor = anchor
    self.root = CreateFrame("Frame", "JimJimHUDPaladinFrame", anchor)
    self.root:SetAllPoints(anchor)

    local radius = JimJimHUDDB.arcRadius or 155

    -- 0. Angelic Wings & Celestial Halo Art Layer (behind arcs & top Buff Dock)
    local wingL = self.root:CreateTexture(nil, "BACKGROUND", nil, -5)
    wingL:SetTexture(HUD.MEDIA_PATH .. "Paladin\\PaladinWingLeft")
    wingL:SetAlpha(0.62)
    self.wingLeft = wingL

    local wingR = self.root:CreateTexture(nil, "BACKGROUND", nil, -5)
    wingR:SetTexture(HUD.MEDIA_PATH .. "Paladin\\PaladinWingRight")
    wingR:SetAlpha(0.62)
    self.wingRight = wingR

    local haloTop = self.root:CreateTexture(nil, "BACKGROUND", nil, -4)
    haloTop:SetTexture(HUD.MEDIA_PATH .. "Paladin\\PaladinHaloTop")
    haloTop:SetAlpha(0.76)
    self.haloTop = haloTop
    self.wingPhase = 0

    -- 1. Left Primary Curved Arc: Active Seal Duration Timer
    self.sealArc = AE:CreateCurvedArc(self.root, {
        name = "JJHPallySealArc",
        side = "LEFT",
        radius = radius,
        thickness = 18,
        topDeg = 138,
        botDeg = 222,
        segments = 64,
        fillDirection = "BOTTOM_TO_TOP",
        fillColor = THEME.goldDeep,
        fillColorEnd = THEME.light,
        trackColor = THEME.obsidian,
        trimColor = THEME.trimGold,
        showSpark = true,
    })

    -- 2. Right Primary Curved Arc: Spec-Adaptive (Swing / Holy Shield / Holy Proc & 5s Rule)
    self.rightArc = AE:CreateCurvedArc(self.root, {
        name = "JJHPallyRightArc",
        side = "RIGHT",
        radius = radius,
        thickness = 18,
        topDeg = 42,
        botDeg = -42,
        segments = 64,
        fillDirection = "BOTTOM_TO_TOP",
        fillColor = THEME.goldDeep,
        fillColorEnd = THEME.light,
        trackColor = THEME.obsidian,
        trimColor = THEME.trimGold,
        showSpark = true,
    })
    -- Up to 4 inner gem sockets (shows 3 for Ret Unsealed Wrath Echoes, 4 for Prot Holy Shield Charges!)
    self.rightArc:CreatePipArc(4, 29, 20)

    -- 3. Actionable Alert Banner (below the Buff & Aura Dock; top spec pill removed)
    local alert = CreateFrame("Frame", "JJHPallyAlertBanner", self.root, C.BACKDROP_TEMPLATE)
    alert:SetSize(250, 26)
    alert:SetPoint("TOP", self.root, "TOP", 0, -66)
    C.ApplyBlizzardBackdrop(alert, 0.92, THEME.crimson, false)
    local alertFS = alert:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    alertFS:SetPoint("CENTER")
    alertFS:SetTextColor(1.0, 0.95, 0.82)
    alert.text = alertFS
    alert:Hide()
    self.alertBanner = alert

    -- 4. Clickable Interactive Medallions
    -- Arc Caps: Seal (+ Ret Twist Seal) on left, Spec Mechanic (Swing/Holy Shield/Vigil) on right
    -- Top-Center Buff & Aura Dock: static status/toggle buttons (Aura, Blessing, Spec Utility)
    self.flyout = SB:CreatePickerFlyout("JJHPallyFlyout")

    self.sealBtn = SB:CreateMedallion(self.root, "JJHPallySealBtn", 42, THEME.gold, PAL_RING)
    self.twistBtn = SB:CreateMedallion(self.root, "JJHPallyTwistBtn", 30, THEME.light, PAL_RING)
    self.rightCapBtn = SB:CreateMedallion(self.root, "JJHPallyRightCapBtn", 42, THEME.gold, PAL_RING)
    self.auraBtn = SB:CreateMedallion(self.root, "JJHPallyAuraBtn", 32, THEME.gold, PAL_RING)
    self.blessBtn = SB:CreateMedallion(self.root, "JJHPallyBlessBtn", 32, THEME.light, PAL_RING)
    self.utilBtn = SB:CreateMedallion(self.root, "JJHPallyUtilBtn", 32, THEME.holy, PAL_RING)

    -- 6. Bottom Curved Cooldown Crescent (up to 7 clickable known-spell medallions)
    self.cdButtons = {}
    for i = 1, 7 do
        local b = SB:CreateMedallion(self.root, "JJHPallyCDBtn" .. i, 34, THEME.gold, PAL_RING)
        b:Hide()
        self.cdButtons[i] = b
    end

    -- 7. Event Frame
    local ev = CreateFrame("Frame")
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
    ev:RegisterEvent("PLAYER_TARGET_CHANGED")

    ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
        if event == "UNIT_SPELLCAST_SUCCEEDED" then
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
            SyncAuraFromStanceBar()
        elseif event == "UNIT_ATTACK_SPEED" then
            RefreshWeaponSpeed()
        elseif event == "PLAYER_SWING" then
            local swingDuration, swingType = arg1, arg2
            local mainHandType = (Enum and Enum.PlayerSwingType and Enum.PlayerSwingType.MainHand) or 0
            if (not C.IsSecret(swingType)) and (swingType == nil or swingType == mainHandType) then
                local dur = C.SafeNumber(swingDuration)
                OnWhiteSwingHit(true, dur)
            end
        elseif event == "PLAYER_ENTER_COMBAT" then
            state.inMeleeSwing = true
            RefreshWeaponSpeed()
            -- Do NOT start swingStart/swingLastEnd here; wait for server PLAYER_SWING in melee range!
        elseif event == "PLAYER_LEAVE_COMBAT" then
            state.inMeleeSwing = false
        end
    end)
    self.eventFrame = ev

    -- Initial scan & setup
    state.spec = SD.GetEffectiveSpec()
    RefreshKnownSpells()
    RefreshWeaponSpeed()
    SyncBuffsOutOfCombat()
    self:BindInteractiveButtons()
    self:ApplyLayout()
end

-- Position medallions symmetrically along the curved arc caps + bottom crescent
function P:ApplyLayout()
    if not self.root then return end
    local db = GetDB()
    local R = JimJimHUDDB.arcRadius or 155

    -- Position & scale angelic wings + celestial halo symmetrically around the arcs
    if self.wingLeft and self.wingRight and self.haloTop then
        if db.showClassArt ~= false then
            local sc = R / 155.0
            local ww = 210 * sc
            local wh = 420 * sc
            local gap = R * 0.44
            self.wingLeft:SetSize(ww, wh)
            self.wingLeft:ClearAllPoints()
            self.wingLeft:SetPoint("RIGHT", self.root, "CENTER", -gap, 8 * sc)
            self.wingLeft:Show()

            self.wingRight:SetSize(ww, wh)
            self.wingRight:ClearAllPoints()
            self.wingRight:SetPoint("LEFT", self.root, "CENTER", gap, 8 * sc)
            self.wingRight:Show()

            self.haloTop:SetSize(216 * sc, 108 * sc)
            self.haloTop:ClearAllPoints()
            self.haloTop:SetPoint("TOP", self.root, "TOP", 0, 14)
            self.haloTop:Show()
        else
            self.wingLeft:Hide()
            self.wingRight:Hide()
            self.haloTop:Hide()
        end
    end

    if db.showSealArc then
        self.sealArc:Show()
        self.sealArc:SetGeometry(R, 18)
    else
        self.sealArc:Hide()
    end

    if db.showRightArc then
        self.rightArc:Show()
        self.rightArc:SetGeometry(R, 18)
        self.rightArc:SetPipsShown(db.showPips ~= false)
        if state.spec == "Retribution" and (state.hasUnsealedWrath or HUD.testMode) then
            self.rightArc:SetPipCount(3)
        elseif state.spec == "Protection" and (C.IsSpellKnownByName("Holy Shield") or HUD.testMode) then
            self.rightArc:SetPipCount(4)
        else
            self.rightArc:SetPipCount(0)
        end
    else
        self.rightArc:Hide()
    end

    -- Guard secure button show/hide/reposition during combat lockdown
    if InCombatLockdown() then
        self.pendingLayout = true
        return
    end
    self.pendingLayout = false

    -- Top-left cap: Seal + optional Twist Seal
    local topL = math.rad(134)
    self.sealBtn:ClearAllPoints()
    self.sealBtn:SetPoint("CENTER", self.root, "CENTER", (R + 2) * math.cos(topL), (R + 2) * math.sin(topL) + 12)

    self.twistBtn:ClearAllPoints()
    self.twistBtn:SetPoint("RIGHT", self.sealBtn, "LEFT", -8, -4)

    -- Top-right cap: Spec-matched combat mechanic (Ret weapon swing / Prot Holy Shield / Holy Vigil or Shock)
    local topR = math.rad(46)
    self.rightCapBtn:ClearAllPoints()
    self.rightCapBtn:SetPoint("CENTER", self.root, "CENTER", (R + 2) * math.cos(topR), (R + 2) * math.sin(topR) + 12)

    -- Top-Center Buff & Aura Status Dock (separates persistent toggle buffs from timed combat arcs!)
    local dockItems = {}
    if db.showButtons ~= false then
        table.insert(dockItems, self.auraBtn)
        if #state.knownBlessings > 0 then
            table.insert(dockItems, self.blessBtn)
        else
            self.blessBtn:Hide()
        end
        if self.utilBtn.spellName then
            table.insert(dockItems, self.utilBtn)
        else
            self.utilBtn:Hide()
        end
        local spacing = 38
        local startX = -((#dockItems - 1) * spacing) * 0.5
        for idx, b in ipairs(dockItems) do
            b:ClearAllPoints()
            b:SetPoint("TOP", self.root, "TOP", startX + (idx - 1) * spacing, -24)
            b:Show()
        end
    else
        self.auraBtn:Hide()
        self.blessBtn:Hide()
        self.utilBtn:Hide()
    end

    -- Show/hide arc cap buttons
    if db.showButtons ~= false then
        self.sealBtn:Show()
        local showTwist = (#state.knownSeals >= 2) and (state.spec == "Retribution") and (state.hasUnsealedWrath or HUD.testMode)
        if showTwist then self.twistBtn:Show() else self.twistBtn:Hide() end
        if db.showRightArc then
            self.rightCapBtn:Show()
        else
            self.rightCapBtn:Hide()
        end
    else
        self.sealBtn:Hide()
        self.twistBtn:Hide()
        self.rightCapBtn:Hide()
    end

    -- Bottom curved cooldown crescent (only known spells!)
    local numCD = (db.showCooldownRow ~= false) and #state.cdSpells or 0
    local cdRadius = math.max(115, R - 6)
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

-- Configure secure clickable actions & right-click picker flyouts
function P:BindInteractiveButtons()
    local cdb = GetCharDB()

    -- Active Seal button
    local prefSeal = FindEntry(state.knownSeals, cdb.preferredSeal)
    if prefSeal then
        self.sealBtn:SetIcon(prefSeal.icon)
        self.sealBtn:SetSpellAction(prefSeal.name, prefSeal.spellID, function(anchorBtn)
            self.flyout:Open(anchorBtn, "Select Primary Seal", state.knownSeals, cdb.preferredSeal, function(item)
                cdb.preferredSeal = item.name
                self:BindInteractiveButtons()
                if HUD.Options then HUD.Options:Refresh() end
            end)
        end)
        self.sealBtn.tooltipTitle = prefSeal.name
        self.sealBtn.tooltipHint = "Left-click: Cast  |  Right-click: Choose Seal"
    else
        self.sealBtn:SetIcon("Interface\\Icons\\Ability_ThunderBolt")
        self.sealBtn:SetSpellAction(nil, nil, nil)
    end

    -- Twist Seal button (Retribution Unsealed Wrath swap!)
    local twistSeal = FindEntry(state.knownSeals, cdb.twistSeal)
    if twistSeal then
        self.twistBtn:SetIcon(twistSeal.icon)
        self.twistBtn:SetSpellAction(twistSeal.name, twistSeal.spellID, function(anchorBtn)
            self.flyout:Open(anchorBtn, "Select Twist Seal", state.knownSeals, cdb.twistSeal, function(item)
                cdb.twistSeal = item.name
                self:BindInteractiveButtons()
                if HUD.Options then HUD.Options:Refresh() end
            end)
        end)
        self.twistBtn.tooltipTitle = "Twist: " .. twistSeal.name
        self.twistBtn.tooltipHint = "Left-click: Swap Seal  |  Right-click: Choose Twist Seal"
    else
        self.twistBtn:SetSpellAction(nil, nil, nil)
    end

    -- Active Aura button
    local prefAura = FindEntry(state.knownAuras, cdb.preferredAura)
    if prefAura then
        self.auraBtn:SetIcon(prefAura.icon)
        self.auraBtn:SetSpellAction(prefAura.name, prefAura.spellID, function(anchorBtn)
            self.flyout:Open(anchorBtn, "Select Primary Aura", state.knownAuras, cdb.preferredAura, function(item)
                cdb.preferredAura = item.name
                self:BindInteractiveButtons()
                if HUD.Options then HUD.Options:Refresh() end
            end)
        end)
        self.auraBtn.tooltipTitle = prefAura.name
        self.auraBtn.tooltipHint = "Left-click: Activate Aura  |  Right-click: Choose Aura"
    else
        self.auraBtn:SetIcon("Interface\\Icons\\Spell_Holy_DevotionAura")
        self.auraBtn:SetSpellAction(nil, nil, nil)
    end

    -- Self-Blessing button (macro casts on player directly!)
    local prefBless = FindEntry(state.knownBlessings, cdb.preferredBlessing)
    if prefBless then
        self.blessBtn:SetIcon(prefBless.icon)
        self.blessBtn:SetMacroAction("/cast [@player] " .. prefBless.name, prefBless.name, prefBless.spellID, function(anchorBtn)
            self.flyout:Open(anchorBtn, "Select Self-Blessing", state.knownBlessings, cdb.preferredBlessing, function(item)
                cdb.preferredBlessing = item.name
                self:BindInteractiveButtons()
                if HUD.Options then HUD.Options:Refresh() end
            end)
        end)
        self.blessBtn.tooltipTitle = prefBless.name
        self.blessBtn.tooltipHint = "Left-click: Self-Cast  |  Right-click: Choose Blessing"
    else
        self.blessBtn:SetSpellAction(nil, nil, nil)
    end

    -- Spec Utility button (bottom-right flank)
    local utilSpell
    local utilHint = "Left-click: Cast"
    if state.spec == "Protection" then
        utilSpell = C.IsSpellKnownByName("Righteous Fury")
        utilHint = "Left-click: Toggle Righteous Fury"
    elseif state.spec == "Holy" then
        utilSpell = C.IsSpellKnownByName("Oath of Light") or C.IsSpellKnownByName("Divine Favor")
        utilHint = utilSpell and ("Left-click: Cast " .. utilSpell.name) or nil
    else
        utilSpell = C.IsSpellKnownByName("Blessing of Freedom") or C.IsSpellKnownByName("Exorcism")
        utilHint = utilSpell and ("Left-click: Cast " .. utilSpell.name) or nil
    end

    if utilSpell then
        self.utilBtn:SetIcon(utilSpell.icon)
        self.utilBtn:SetSpellAction(utilSpell.name, utilSpell.spellID, nil)
        self.utilBtn.tooltipTitle = utilSpell.name
        self.utilBtn.tooltipHint = utilHint
        self.utilBtn:SetDesaturated(false, 1.0)
    else
        self.utilBtn:SetSpellAction(nil, nil, nil)
    end

    -- Top-right spec cap medallion (mirrors the Seal medallion on the left!)
    if self.rightCapBtn then
        self.rightCapBtn.badgeText:SetText("")
        self.rightCapBtn.cdText:SetText("")
        self.rightCapBtn.cooldown:Clear()
        self.rightCapBtn:ResetRingColor()
        if state.spec == "Protection" then
            local hsSpell = state.rightCapSpellName and C.IsSpellKnownByName(state.rightCapSpellName) or nil
            if hsSpell then
                self.rightCapDefaultIcon = hsSpell.icon
                self.rightCapBtn:SetIcon(hsSpell.icon)
                self.rightCapBtn:SetSpellAction(hsSpell.name, hsSpell.spellID, nil)
                self.rightCapBtn.tooltipTitle = hsSpell.name
                self.rightCapBtn.tooltipHint = "Left-click: Cast " .. hsSpell.name
                self.rightCapBtn:SetRingColor(THEME.guardian[1], THEME.guardian[2], THEME.guardian[3], 1.0)
            else
                local shieldTex = GetInventoryItemTexture and GetInventoryItemTexture("player", 17)
                local icon = (shieldTex and not C.IsSecret(shieldTex)) and shieldTex or "Interface\\Icons\\INV_Shield_06"
                self.rightCapDefaultIcon = icon
                self.rightCapBtn:SetIcon(icon)
                self.rightCapBtn:SetSpellAction(nil, nil, nil)
                self.rightCapBtn.tooltipTitle = "Protection Shield Arc"
                self.rightCapBtn.tooltipHint = "Tracks Holy Shield duration, block charges & spell casts."
            end
        elseif state.spec == "Holy" then
            local holySpell = state.rightCapSpellName and C.IsSpellKnownByName(state.rightCapSpellName) or nil
            if holySpell then
                self.rightCapDefaultIcon = holySpell.icon
                self.rightCapBtn:SetIcon(holySpell.icon)
                self.rightCapBtn:SetSpellAction(holySpell.name, holySpell.spellID, nil)
                self.rightCapBtn.tooltipTitle = holySpell.name
                self.rightCapBtn.tooltipHint = "Left-click: Cast " .. holySpell.name
                self.rightCapBtn:SetRingColor(THEME.holy[1], THEME.holy[2], THEME.holy[3], 1.0)
            else
                self.rightCapDefaultIcon = "Interface\\Icons\\Spell_Holy_HolyBolt"
                self.rightCapBtn:SetIcon(self.rightCapDefaultIcon)
                self.rightCapBtn:SetSpellAction(nil, nil, nil)
                self.rightCapBtn.tooltipTitle = "Holy Proc Arc"
                self.rightCapBtn.tooltipHint = "Tracks Light's Vigil, Infusion of Light & spell casts."
            end
        else -- Retribution: Equipped main-hand weapon swing indicator + Vengeance stacks
            local mhTex = GetInventoryItemTexture and GetInventoryItemTexture("player", 16)
            local icon = (mhTex and not C.IsSecret(mhTex)) and mhTex or "Interface\\Icons\\INV_Sword_04"
            self.rightCapDefaultIcon = icon
            self.rightCapBtn:SetIcon(icon)
            self.rightCapBtn:SetSpellAction(nil, nil, nil)
            self.rightCapBtn.tooltipTitle = "Swing Timer & Cast Bar"
            self.rightCapBtn.tooltipHint = "Tracks main-hand swing cadence, Echo stacks, Vengeance & spell casts."
        end
    end
end

-- =========================================================================
-- Callbacks from Core
-- =========================================================================
function P:OnSpecChanged()
    state.spec = SD.GetEffectiveSpec()
    RefreshKnownSpells()
    self:BindInteractiveButtons()
    self:ApplyLayout()
end

function P:OnSpellsOrTalentsChanged()
    state.spec = SD.GetEffectiveSpec()
    RefreshKnownSpells()
    self:BindInteractiveButtons()
    self:ApplyLayout()
end

function P:OnCombatChanged(inCombat)
    if not inCombat then
        state.inMeleeSwing = false
        if self.pendingLayout then
            self:ApplyLayout()
        end
        SyncBuffsOutOfCombat()
    else
        RefreshWeaponSpeed()
    end
end

function P:OnTestModeChanged()
    self:ApplyLayout()
    if not HUD.testMode then
        self.alertBanner:Hide()
        self.sealBtn:SetPulse(false)
        self.twistBtn:SetPulse(false)
        self.rightCapBtn:SetPulse(false)
        self.auraBtn:SetPulse(false)
        self.blessBtn:SetPulse(false)
        self.utilBtn:SetPulse(false)
        SyncBuffsOutOfCombat()
    end
end

-- =========================================================================
-- Alert Banner Helper
-- =========================================================================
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
function P:OnUpdate(elapsed)
    if not self.root then return end
    local db = GetDB()
    local now = GetTime()

    -- Expire timers gracefully
    if state.activeSeal and state.sealExpires > 0 and now >= state.sealExpires then
        state.activeSeal = nil
    end
    if state.echoCount > 0 and state.echoExpires > 0 and now >= state.echoExpires then
        state.echoCount = 0
        state.echoSeal = nil
    end
    if state.vengeanceStacks > 0 and state.vengeanceExpires > 0 and now >= state.vengeanceExpires then
        state.vengeanceStacks = 0
    end
    if state.hsActive and state.hsExpires > 0 and now >= state.hsExpires then
        state.hsActive = false
        state.hsCharges = 0
    end
    if state.redoubtActive and state.redoubtExpires > 0 and now >= state.redoubtExpires then
        state.redoubtActive = false
        state.redoubtCharges = 0
    end
    if state.vigilActive and state.vigilExpires > 0 and now >= state.vigilExpires then
        state.vigilActive = false
    end
    if state.infusionActive and state.infusionExpires > 0 and now >= state.infusionExpires then
        state.infusionActive = false
    end
    if state.castActive and state.castEnd > 0 and now >= state.castEnd then
        state.castActive = false
        state.castIsChannel = false
        state.castName = nil
        state.castIcon = nil
        HUD:SetCasting(false)
    end

    local alertKey, alertText, ar, ag, ab, alertSound

    -- 1. Left Arc: Active Seal Timer
    local sealDef = state.activeSeal and SEAL_BY_NAME[state.activeSeal] or nil
    local sealRem = 0
    if db.showSealArc then
        if sealDef and state.sealDuration > 0 then
            sealRem = math.max(0, state.sealExpires - now)
            local pct = sealRem / state.sealDuration
            local c = sealDef.color
            self.sealArc:SetColor(c[1], c[2], c[3])
            self.sealArc:SetValue(pct)
            self.sealArc.valueText:SetText(string.format("%.1fs", sealRem))
            self.sealArc.labelText:SetText(sealDef.short)

            local threshold = db.expiringThreshold or 5
            if db.alertExpiringSeal and sealRem <= threshold and sealRem > 0 then
                self.sealArc:SetPulse(true, THEME.crimson[1], THEME.crimson[2], THEME.crimson[3], 0.85)
                self.sealBtn:SetPulse(true, THEME.crimson[1], THEME.crimson[2], THEME.crimson[3])
                if not alertKey then
                    alertKey, alertText, ar, ag, ab = "seal_exp", string.format("SEAL EXPIRING  (%.1fs)", sealRem), 1.0, 0.36, 0.28
                    alertSound = true
                end
            else
                self.sealArc:SetPulse(false)
                self.sealBtn:SetPulse(false)
            end
        else
            self.sealArc:SetValue(0)
            if HUD.inCombat and db.alertMissingSeal and #state.knownSeals > 0 then
                self.sealArc.valueText:SetText("")
                self.sealArc.labelText:SetText("NO SEAL")
                self.sealArc:SetPulse(true, THEME.crimson[1], THEME.crimson[2], THEME.crimson[3], 0.85)
                self.sealBtn:SetPulse(true, THEME.crimson[1], THEME.crimson[2], THEME.crimson[3])
                alertKey, alertText, ar, ag, ab = "no_seal", "NO SEAL ACTIVE", 1.0, 0.30, 0.26
                alertSound = true
            else
                -- Clean quiet idle arc out of combat (like PaladinSealHUD & Lightbringer)
                self.sealArc.valueText:SetText("")
                self.sealArc.labelText:SetText("")
                self.sealArc:SetPulse(false)
                self.sealBtn:SetPulse(false)
            end
        end
        self.sealArc:UpdateAnimation(elapsed)
    end

    -- 2. Right Arc: Cast/Channel Bar (takes priority while casting) OR Spec-Adaptive
    if db.showRightArc then
        if db.showCastBar ~= false and state.castActive and state.castEnd > state.castStart then
            local dur = state.castEnd - state.castStart
            local rem = math.max(0, state.castEnd - now)
            local pct = state.castIsChannel and (rem / dur) or math.min(1, (now - state.castStart) / dur)
            if state.castIsChannel then
                self.rightArc:SetColor(0.48, 0.84, 1.00, 0.82, 0.94, 1.00)
            else
                self.rightArc:SetColor(1.00, 0.88, 0.36, 1.00, 0.98, 0.82)
            end
            self.rightArc:SetValue(pct)
            self.rightArc:SetPulse(false)
            self.rightArc.valueText:SetText(string.format("%.1fs", rem))
            self.rightArc.labelText:SetText(state.castName and state.castName:sub(1, 10) or "CAST")
            if self.rightCapBtn then
                if state.castIcon then
                    self.rightCapBtn:SetIcon(state.castIcon)
                end
                self.rightCapBtn:SetDesaturated(false, 1.0)
                if state.castIsChannel then
                    self.rightCapBtn:SetPulse(true, 0.48, 0.84, 1.00)
                else
                    self.rightCapBtn:SetPulse(true, 1.00, 0.90, 0.45)
                end
                self.rightCapBtn.badgeText:SetText("")
                self.rightCapBtn.labelText:SetText("")
            end
        elseif state.spec == "Retribution" then
            if self.rightCapBtn and self.rightCapDefaultIcon then
                self.rightCapBtn:SetIcon(self.rightCapDefaultIcon)
            end
            -- Melee swing timer arc (driven strictly by server-authoritative PLAYER_SWING)
            if state.swingLastEnd > now and (state.swingLastEnd - state.swingStart) > 0.05 then
                local totalDur = state.swingLastEnd - state.swingStart
                local swRem = math.max(0, state.swingLastEnd - now)
                local swPct = math.min(1, math.max(0, (now - state.swingStart) / totalDur))
                -- Highlight twist window (top 18% of swing)
                if state.echoCount >= 3 and swPct >= 0.80 then
                    self.rightArc:SetColor(1.0, 0.42, 0.21)
                    self.rightArc:SetPulse(true, 1.0, 0.42, 0.21, 0.85)
                else
                    self.rightArc:SetColor(1.0, 0.86, 0.46)
                    self.rightArc:SetPulse(false)
                end
                self.rightArc:SetValue(swPct)
                self.rightArc.valueText:SetText(string.format("%.1fs", swRem))
                if state.vengeanceStacks > 0 then
                    self.rightArc.labelText:SetText(string.format("VEN x%d", state.vengeanceStacks))
                else
                    self.rightArc.labelText:SetText("SWING")
                end
            else
                self.rightArc:SetValue(0)
                self.rightArc:SetPulse(false)
                self.rightArc.valueText:SetText("")
                self.rightArc.labelText:SetText(state.vengeanceStacks > 0 and ("VEN x" .. state.vengeanceStacks) or "")
            end

            -- Update Ret right cap weapon icon + Vengeance stack badge
            if self.rightCapBtn then
                self.rightCapBtn:SetDesaturated(false, state.inMeleeSwing and 1.0 or 0.78)
                self.rightCapBtn:SetPulse(state.echoCount >= 3, 1.0, 0.42, 0.21)
                self.rightCapBtn.badgeText:SetText(state.vengeanceStacks > 0 and ("x" .. state.vengeanceStacks) or "")
                self.rightCapBtn.labelText:SetText("")
            end

            -- Unsealed Wrath Echo Gems (3)
            if db.showPips ~= false and state.hasUnsealedWrath then
                self.rightArc:SetPipCount(3)
                local eSeal = state.echoSeal and SEAL_BY_NAME[state.echoSeal] or nil
                local ec = (eSeal and eSeal.color) or THEME.gold
                for i = 1, 3 do
                    local active = (i <= state.echoCount)
                    local pulsing = active and (state.echoCount >= 3)
                    self.rightArc:SetPipState(i, active, ec[1], ec[2], ec[3], pulsing)
                end
                if state.echoCount >= 3 and db.alertEchoSwap then
                    self.twistBtn:SetPulse(true, ec[1], ec[2], ec[3])
                    alertKey, alertText, ar, ag, ab = "echo3", "3 ECHOES — SWAP SEAL!", ec[1], ec[2], ec[3]
                    alertSound = true
                else
                    self.twistBtn:SetPulse(false)
                end
            else
                self.rightArc:SetPipCount(0)
                self.twistBtn:SetPulse(false)
            end

        elseif state.spec == "Protection" then
            if self.rightCapBtn and self.rightCapDefaultIcon then
                self.rightCapBtn:SetIcon(self.rightCapDefaultIcon)
            end
            local hasHS = C.IsSpellKnownByName("Holy Shield") ~= nil
            if hasHS then
                -- Holy Shield Duration Arc + 4 Charge Gems
                self.rightArc:SetPipCount(db.showPips ~= false and 4 or 0)
                if state.hsActive and state.hsDuration > 0 then
                    local hsRem = math.max(0, state.hsExpires - now)
                    local hsPct = hsRem / state.hsDuration
                    self.rightArc:SetColor(THEME.guardian[1], THEME.guardian[2], THEME.guardian[3])
                    self.rightArc:SetValue(hsPct)
                    self.rightArc:SetPulse(state.redoubtActive, 1.0, 0.82, 0.30, 0.72)
                    self.rightArc.valueText:SetText(string.format("%.1fs", hsRem))
                    self.rightArc.labelText:SetText(state.redoubtActive and "REDOUBT!" or (state.hasShieldsworn and "SHLDSWRN" or "H-SHIELD"))
                    for i = 1, 4 do
                        self.rightArc:SetPipState(i, i <= state.hsCharges, THEME.guardian[1], THEME.guardian[2], THEME.guardian[3], state.hsCharges == 1)
                    end
                else
                    self.rightArc:SetValue(0)
                    self.rightArc:SetPulse(false)
                    self.rightArc.valueText:SetText("")
                    self.rightArc.labelText:SetText(state.redoubtActive and "REDOUBT!" or (HUD.inCombat and "READY" or ""))
                    for i = 1, 4 do
                        self.rightArc:SetPipState(i, false)
                    end
                end
            else
                -- Low-level Protection before Holy Shield: hide unused sockets & show exact PLAYER_SWING timer!
                self.rightArc:SetPipCount(0)
                if state.swingLastEnd > now and (state.swingLastEnd - state.swingStart) > 0.05 then
                    local totalDur = state.swingLastEnd - state.swingStart
                    local swRem = math.max(0, state.swingLastEnd - now)
                    local swPct = math.min(1, math.max(0, (now - state.swingStart) / totalDur))
                    self.rightArc:SetColor(1.0, 0.86, 0.46)
                    self.rightArc:SetValue(swPct)
                    self.rightArc:SetPulse(false)
                    self.rightArc.valueText:SetText(string.format("%.1fs", swRem))
                    self.rightArc.labelText:SetText("SWING")
                else
                    self.rightArc:SetValue(0)
                    self.rightArc:SetPulse(false)
                    self.rightArc.valueText:SetText("")
                    self.rightArc.labelText:SetText("")
                end
            end

            -- Update Prot right cap Holy Shield medallion
            if self.rightCapBtn then
                if state.rightCapSpellName then
                    local hsCD = C.ApplySpellCooldown(self.rightCapBtn.cooldown, self.rightCapBtn.cdText, state.rightCapSpellName)
                    self.rightCapBtn:SetDesaturated(hsCD and true or false, hsCD and 0.62 or 1.0)
                    self.rightCapBtn:SetPulse((not state.hsActive) and (not hsCD) and HUD.inCombat, THEME.guardian[1], THEME.guardian[2], THEME.guardian[3])
                end
                self.rightCapBtn.badgeText:SetText(state.hsActive and tostring(state.hsCharges) or "")
                self.rightCapBtn.labelText:SetText("")
            end

            -- Righteous Fury missing warning in Prot!
            if db.alertMissingRF and not state.hasRighteousFury and C.IsSpellKnownByName("Righteous Fury") then
                self.utilBtn:SetPulse(true, THEME.crimson[1], THEME.crimson[2], THEME.crimson[3])
                self.utilBtn:SetDesaturated(true, 0.65)
                if not alertKey then
                    alertKey, alertText, ar, ag, ab = "no_rf", "RIGHTEOUS FURY MISSING!", 1.0, 0.30, 0.26
                    alertSound = HUD.inCombat
                end
            else
                self.utilBtn:SetPulse(false)
                self.utilBtn:SetDesaturated(false, 1.0)
            end

        else -- Holy
            if self.rightCapBtn and self.rightCapDefaultIcon then
                self.rightCapBtn:SetIcon(self.rightCapDefaultIcon)
            end
            self.rightArc:SetPipCount(0)
            if state.vigilActive then
                local vRem = math.max(0, state.vigilExpires - now)
                self.rightArc:SetColor(1.0, 0.90, 0.42)
                self.rightArc:SetValue(vRem / 30)
                self.rightArc:SetPulse(true, 1.0, 0.90, 0.42, 0.85)
                self.rightArc.valueText:SetText(string.format("%.1fs", vRem))
                self.rightArc.labelText:SetText("VIGIL!")
                if db.alertHolyProcs and not alertKey then
                    alertKey, alertText, ar, ag, ab = "vigil", "LIGHT'S VIGIL — AOE HOLY SHOCK!", 1.0, 0.88, 0.36
                    alertSound = true
                end
            elseif state.infusionActive then
                local iRem = math.max(0, state.infusionExpires - now)
                self.rightArc:SetColor(1.0, 0.95, 0.72)
                self.rightArc:SetValue(iRem / 15)
                self.rightArc:SetPulse(true, 1.0, 0.95, 0.72, 0.78)
                self.rightArc.valueText:SetText(string.format("%.1fs", iRem))
                self.rightArc.labelText:SetText("INFUSION")
                if db.alertHolyProcs and not alertKey then
                    alertKey, alertText, ar, ag, ab = "infusion", "INFUSION OF LIGHT READY!", 1.0, 0.92, 0.56
                end
            else
                -- Opt-in 5-second mana regen rule ticker (disabled by default; only triggered by real mana-cost spells!)
                if db.showHolyFSR and state.lastManaCast > 0 and (now - state.lastManaCast) < 5.0 then
                    local elapsed5 = now - state.lastManaCast
                    local pct = 1.0 - (elapsed5 / 5.0)
                    self.rightArc:SetColor(0.36, 0.68, 1.0)
                    self.rightArc:SetValue(pct)
                    self.rightArc:SetPulse(false)
                    self.rightArc.valueText:SetText(string.format("%.1fs", 5.0 - elapsed5))
                    self.rightArc.labelText:SetText("FSR")
                else
                    self.rightArc:SetValue(0)
                    self.rightArc:SetPulse(false)
                    self.rightArc.valueText:SetText("")
                    self.rightArc.labelText:SetText(state.oathTarget and ("OATH: " .. state.oathTarget:sub(1, 6)) or "")
                end
            end

            -- Update Holy right cap medallion (Light's Vigil / Holy Shock)
            if self.rightCapBtn then
                if state.rightCapSpellName then
                    local hCD = C.ApplySpellCooldown(self.rightCapBtn.cooldown, self.rightCapBtn.cdText, state.rightCapSpellName)
                    self.rightCapBtn:SetDesaturated(hCD and true or false, hCD and 0.62 or 1.0)
                    self.rightCapBtn:SetPulse(state.vigilActive or state.infusionActive, 1.0, 0.90, 0.42)
                end
                self.rightCapBtn.badgeText:SetText("")
                self.rightCapBtn.labelText:SetText(state.vigilActive and "|cffffe57fAOE|r" or "")
            end
        end
        self.rightArc:UpdateAnimation(elapsed)
    end

    -- 3. Aura Status Medallion (100% live in combat via stance bar!)
    if state.activeAura then
        if state.activeAura.icon then
            self.auraBtn:SetIcon(state.activeAura.icon)
        end
        self.auraBtn:SetDesaturated(false, 1.0)
        self.auraBtn:ResetRingColor()
        self.auraBtn:SetPulse(false)
        self.auraBtn.labelText:SetText("")
    else
        self.auraBtn:SetDesaturated(true, 0.55)
        if db.alertMissingAura and #state.knownAuras > 0 then
            self.auraBtn:SetRingColor(THEME.crimson[1], THEME.crimson[2], THEME.crimson[3], 1.0)
            self.auraBtn:SetPulse(true, THEME.crimson[1], THEME.crimson[2], THEME.crimson[3])
            self.auraBtn.labelText:SetText("NO AURA")
            if not alertKey then
                alertKey, alertText, ar, ag, ab = "no_aura", "NO AURA ACTIVE", 1.0, 0.30, 0.26
                alertSound = HUD.inCombat
            end
        else
            self.auraBtn:SetPulse(false)
            self.auraBtn.labelText:SetText("")
        end
    end

    -- 4. Self-Blessing Medallion
    if self.blessBtn:IsShown() then
        if state.hasSelfBlessing then
            self.blessBtn:SetDesaturated(false, 1.0)
            self.blessBtn:SetPulse(false)
            self.blessBtn.labelText:SetText("")
        else
            self.blessBtn:SetDesaturated(true, 0.62)
            if db.alertMissingBlessing and not HUD.inCombat then
                self.blessBtn:SetPulse(true, THEME.rose[1], THEME.rose[2], THEME.rose[3])
                self.blessBtn.labelText:SetText("BUFF")
            else
                self.blessBtn:SetPulse(false)
                self.blessBtn.labelText:SetText("")
            end
        end
    end

    -- 5. Active Seal Medallion visual state
    if state.activeSeal and sealDef then
        local known = C.IsSpellKnownByName(state.activeSeal)
        self.sealBtn:SetIcon((known and known.icon) or sealDef.fallbackIcon)
        self.sealBtn:SetDesaturated(false, 1.0)
        self.sealBtn:SetRingColor(sealDef.color[1], sealDef.color[2], sealDef.color[3], 1.0)
    else
        self.sealBtn:SetDesaturated(true, 0.62)
        self.sealBtn:ResetRingColor()
    end

    -- 6. Bottom Cooldown Crescent updates
    local isSoFActive = (state.activeSeal == "Seal of Fury")
    for i = 1, #state.cdSpells do
        local btn = self.cdButtons[i]
        local sp = state.cdSpells[i]
        if btn and btn:IsShown() and sp then
            local onCD = C.ApplySpellCooldown(btn.cooldown, btn.cdText, sp.spellID or sp.name)
            local usable, oom = C.IsSpellUsable(sp.spellID or sp.name)
            if onCD then
                btn:SetDesaturated(true, 0.62)
                btn:SetPulse(false)
            elseif oom then
                btn:SetDesaturated(false, 0.72)
                btn.icon:SetVertexColor(0.45, 0.62, 1.0)
                btn:SetPulse(false)
            elseif usable then
                btn:SetDesaturated(false, 1.0)
                btn.icon:SetVertexColor(1, 1, 1)
                if sp.name == "Holy Shock" and state.vigilActive then
                    btn:SetPulse(true, 1.0, 0.90, 0.36)
                elseif sp.name == "Holy Shield" and state.spec == "Protection" and not state.hsActive then
                    btn:SetPulse(true, THEME.guardian[1], THEME.guardian[2], THEME.guardian[3])
                else
                    btn:SetPulse(false)
                end
            else
                btn:SetDesaturated(true, 0.55)
                btn.icon:SetVertexColor(1, 1, 1)
                btn:SetPulse(false)
            end

            -- Special tactical micro-labels
            if sp.name == "Judgement" and isSoFActive then
                btn.labelText:SetText("|cff38bdf8TAUNT|r")
            elseif sp.name == "Holy Shock" and state.vigilActive then
                btn.labelText:SetText("|cffffe57fAOE|r")
            else
                btn.labelText:SetText("")
            end
            btn:UpdateAnimation(elapsed)
        end
    end

    -- Pulse animations on outer medallions
    self.sealBtn:UpdateAnimation(elapsed)
    self.twistBtn:UpdateAnimation(elapsed)
    self.rightCapBtn:UpdateAnimation(elapsed)
    self.auraBtn:UpdateAnimation(elapsed)
    self.blessBtn:UpdateAnimation(elapsed)
    self.utilBtn:UpdateAnimation(elapsed)

    -- Celestial Angel Wing breathing / proc flare animation
    if db.showClassArt ~= false and self.wingLeft and self.wingRight and self.haloTop then
        self.wingPhase = (self.wingPhase or 0) + elapsed * 2.2
        local breath = 0.5 + 0.5 * math.sin(self.wingPhase)
        local flare = state.vigilActive or state.infusionActive or state.castActive or (state.echoCount >= 3) or state.hsActive
        local wAlpha, hAlpha
        if flare then
            wAlpha = 0.86 + 0.14 * breath
            hAlpha = 0.92 + 0.08 * breath
            self.wingLeft:SetVertexColor(1.0, 0.98, 0.82)
            self.wingRight:SetVertexColor(1.0, 0.98, 0.82)
        elseif HUD.inCombat or state.activeSeal then
            wAlpha = 0.70 + 0.14 * breath
            hAlpha = 0.80 + 0.12 * breath
            self.wingLeft:SetVertexColor(1.0, 0.92, 0.56)
            self.wingRight:SetVertexColor(1.0, 0.92, 0.56)
        else
            wAlpha = 0.48 + 0.10 * breath
            hAlpha = 0.62 + 0.10 * breath
            self.wingLeft:SetVertexColor(1.0, 0.88, 0.42)
            self.wingRight:SetVertexColor(1.0, 0.88, 0.42)
        end
        self.wingLeft:SetAlpha(wAlpha)
        self.wingRight:SetAlpha(wAlpha)
        self.haloTop:SetAlpha(hAlpha)
    end

    -- Show or hide actionable alert banner
    SetAlert(self, alertKey, alertText, ar or 1, ag or 0.3, ab or 0.25, alertSound)
end

-- =========================================================================
-- Live Test / Preview Mode (simulates realistic combat per active spec!)
-- =========================================================================
function P:UpdateTestMode(t, elapsed)
    local db = GetDB()
    local spec = state.spec

    -- Animated Seal countdown loop (30s compressed to 12s loop)
    local sealPct = 1.0 - ((t % 12.0) / 12.0)
    local sealRem = sealPct * 30.0
    local demoSeal = (spec == "Protection") and SEAL_BY_NAME["Seal of Fury"]
        or (spec == "Holy") and SEAL_BY_NAME["Seal of Wisdom"]
        or SEAL_BY_NAME["Seal of Command"]

    if db.showSealArc and demoSeal then
        local c = demoSeal.color
        self.sealArc:SetColor(c[1], c[2], c[3])
        self.sealArc:SetValue(sealPct)
        self.sealArc.valueText:SetText(string.format("%.1fs", sealRem))
        self.sealArc.labelText:SetText(demoSeal.short)
        local expiring = (sealRem <= (db.expiringThreshold or 5))
        self.sealArc:SetPulse(expiring, THEME.crimson[1], THEME.crimson[2], THEME.crimson[3], 0.85)
        self.sealArc:UpdateAnimation(elapsed)
        self.sealBtn:SetDesaturated(false, 1.0)
        self.sealBtn:SetRingColor(c[1], c[2], c[3], 1.0)
        self.sealBtn:SetIcon(demoSeal.fallbackIcon)
    end

    if db.showRightArc then
        if spec == "Retribution" then
            local swPct = (t % 3.2) / 3.2
            local echoes = (math.floor(t / 1.6) % 4)
            self.rightArc:SetColor(echoes == 3 and 1.0 or 1.0, echoes == 3 and 0.42 or 0.86, echoes == 3 and 0.21 or 0.46)
            self.rightArc:SetValue(swPct)
            self.rightArc:SetPulse(echoes == 3, 1.0, 0.42, 0.21, 0.85)
            self.rightArc.valueText:SetText(string.format("%.1fs", 3.2 * (1 - swPct)))
            self.rightArc.labelText:SetText("VEN x4")
            self.rightArc:SetPipCount(db.showPips ~= false and 3 or 0)
            for i = 1, 3 do
                self.rightArc:SetPipState(i, i <= echoes, 1.0, 0.42, 0.21, echoes == 3 and i <= echoes)
            end
            if echoes == 3 then
                self.twistBtn:SetPulse(true, 1.0, 0.42, 0.21)
                SetAlert(self, "test_echo", "3 ECHOES — SWAP SEAL!  (Preview)", 1.0, 0.42, 0.21, false)
            else
                self.twistBtn:SetPulse(false)
                SetAlert(self, "test_ret", "PREVIEW MODE  •  RETRIBUTION", 1.0, 0.82, 0.30, false)
            end
        elseif spec == "Protection" then
            local hsPct = 1.0 - ((t % 10.0) / 10.0)
            local charges = math.max(1, 4 - (math.floor(t / 2.2) % 4))
            self.rightArc:SetColor(THEME.guardian[1], THEME.guardian[2], THEME.guardian[3])
            self.rightArc:SetValue(hsPct)
            self.rightArc:SetPulse(true, 1.0, 0.82, 0.30, 0.50)
            self.rightArc.valueText:SetText(string.format("%.1fs", hsPct * 10.0))
            self.rightArc.labelText:SetText("H-SHIELD")
            self.rightArc:SetPipCount(db.showPips ~= false and 4 or 0)
            for i = 1, 4 do
                self.rightArc:SetPipState(i, i <= charges, THEME.guardian[1], THEME.guardian[2], THEME.guardian[3], charges == 1)
            end
            SetAlert(self, "test_prot", "PREVIEW MODE  •  PROTECTION", 0.22, 0.74, 0.98, false)
        else
            local vPct = 1.0 - ((t % 8.0) / 8.0)
            self.rightArc:SetColor(1.0, 0.90, 0.42)
            self.rightArc:SetValue(vPct)
            self.rightArc:SetPulse(true, 1.0, 0.90, 0.42, 0.75)
            self.rightArc.valueText:SetText(string.format("%.1fs", vPct * 30.0))
            self.rightArc.labelText:SetText("VIGIL!")
            self.rightArc:SetPipCount(0)
            SetAlert(self, "test_holy", "LIGHT'S VIGIL — AOE HOLY SHOCK!  (Preview)", 1.0, 0.88, 0.36, false)
        end
        self.rightArc:UpdateAnimation(elapsed)
    end

    if db.showClassArt ~= false and self.wingLeft and self.wingRight and self.haloTop then
        local breath = 0.5 + 0.5 * math.sin(t * 3.0)
        self.wingLeft:SetVertexColor(1.0, 0.96, 0.72)
        self.wingRight:SetVertexColor(1.0, 0.96, 0.72)
        self.wingLeft:SetAlpha(0.76 + 0.22 * breath)
        self.wingRight:SetAlpha(0.76 + 0.22 * breath)
        self.haloTop:SetAlpha(0.84 + 0.14 * breath)
    end

    self.auraBtn:SetDesaturated(false, 1.0)
    self.auraBtn:ResetRingColor()
    self.auraBtn:SetPulse(false)
    self.auraBtn.labelText:SetText("")
    self.rightCapBtn:UpdateAnimation(elapsed)
    self.twistBtn:UpdateAnimation(elapsed)
    self.sealBtn:UpdateAnimation(elapsed)
end

-- =========================================================================
-- Paladin Options Tab (plugged into Options.lua Tab 3!)
-- =========================================================================
local optWidgets = {}

local function CyclePreference(key, list)
    if #list == 0 then return end
    local cdb = GetCharDB()
    local cur = cdb[key]
    local nextIdx = 1
    for i, item in ipairs(list) do
        if item.name == cur then
            nextIdx = (i % #list) + 1
            break
        end
    end
    cdb[key] = list[nextIdx].name
    P:BindInteractiveButtons()
    P:RefreshOptions()
end

function P:BuildOptionsPanel(panel, O)
    local db = GetDB()
    O.CreateSectionHeader(panel, "Seal & Spec Arcs", 0, -4, 500)

    optWidgets.showSealArc = O.CreateCheck(panel, "Left Seal Timer Arc", 0, -28,
        function() return db.showSealArc end,
        function(v) db.showSealArc = v; P:ApplyLayout() end)

    optWidgets.showRightArc = O.CreateCheck(panel, "Right Spec Arc (Swing / Holy Shield / Vigil)", 220, -28,
        function() return db.showRightArc end,
        function(v) db.showRightArc = v; P:ApplyLayout() end)

    optWidgets.showPips = O.CreateCheck(panel, "Echo & Holy Shield Charge Gems", 0, -54,
        function() return db.showPips ~= false end,
        function(v) db.showPips = v; P:ApplyLayout() end)

    optWidgets.estEchoes = O.CreateCheck(panel, "Combat-Safe Echo Estimation (Ret)", 220, -54,
        function() return db.estimateEchoes ~= false end,
        function(v) db.estimateEchoes = v end)

    optWidgets.showHolyFSR = O.CreateCheck(panel, "5-Second Mana Rule Ticker (Holy)", 0, -80,
        function() return db.showHolyFSR == true end,
        function(v) db.showHolyFSR = v end)

    optWidgets.showCastBar = O.CreateCheck(panel, "Right Arc Cast / Channel Bar", 220, -80,
        function() return db.showCastBar ~= false end,
        function(v) db.showCastBar = v end)

    O.CreateSectionHeader(panel, "Buff & Aura Dock / Cooldown Crescent", 0, -112, 500)

    optWidgets.showButtons = O.CreateCheck(panel, "Interactive Seal, Aura & Buff Dock Buttons", 0, -134,
        function() return db.showButtons ~= false end,
        function(v) db.showButtons = v; P:ApplyLayout() end)

    optWidgets.showCD = O.CreateCheck(panel, "Bottom Cooldown Crescent", 252, -134,
        function() return db.showCooldownRow ~= false end,
        function(v) db.showCooldownRow = v; P:ApplyLayout() end)

    optWidgets.showClassArt = O.CreateCheck(panel, "Angelic Wings & Celestial Halo Art", 0, -158,
        function() return db.showClassArt ~= false end,
        function(v) db.showClassArt = v; P:ApplyLayout() end)

    O.CreateSectionHeader(panel, "Alerts & Reminders", 0, -188, 500)

    optWidgets.alAura = O.CreateCheck(panel, "Missing Aura Alert", 0, -210,
        function() return db.alertMissingAura end,
        function(v) db.alertMissingAura = v end)

    optWidgets.alSeal = O.CreateCheck(panel, "Missing Seal Alert (Combat)", 220, -210,
        function() return db.alertMissingSeal end,
        function(v) db.alertMissingSeal = v end)

    optWidgets.alExp = O.CreateCheck(panel, "Expiring Seal Warning", 0, -234,
        function() return db.alertExpiringSeal end,
        function(v) db.alertExpiringSeal = v end)

    optWidgets.alRF = O.CreateCheck(panel, "Missing Righteous Fury (Prot)", 220, -234,
        function() return db.alertMissingRF end,
        function(v) db.alertMissingRF = v end)

    optWidgets.alBless = O.CreateCheck(panel, "Missing Self-Blessing (OOC)", 0, -258,
        function() return db.alertMissingBlessing end,
        function(v) db.alertMissingBlessing = v end)

    optWidgets.alEcho = O.CreateCheck(panel, "3-Echo Swap Callout (Ret)", 220, -258,
        function() return db.alertEchoSwap end,
        function(v) db.alertEchoSwap = v end)

    optWidgets.alHoly = O.CreateCheck(panel, "Vigil & Infusion Callouts (Holy)", 0, -282,
        function() return db.alertHolyProcs end,
        function(v) db.alertHolyProcs = v end)

    optWidgets.expSlider = O.CreateSlider(panel, "Expiring Seal Threshold", 252, -280, 224, 3, 10, 1, "%d sec",
        function() return db.expiringThreshold or 5 end,
        function(v) db.expiringThreshold = v end)

    O.CreateSectionHeader(panel, "Button Defaults (Known Spells Only)", 0, -326, 500)

    local note = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("TOPLEFT", 0, -344)
    note:SetText("Tip: Right-click any Seal, Aura, or Blessing medallion on the HUD out of combat to switch.")

    optWidgets.prefSealBtn = O.CreateActionButton(panel, "Primary Seal", 0, -360, 232, 24, function()
        CyclePreference("preferredSeal", state.knownSeals)
    end)
    optWidgets.twistSealBtn = O.CreateActionButton(panel, "Twist Seal", 246, -360, 232, 24, function()
        CyclePreference("twistSeal", state.knownSeals)
    end)
    optWidgets.prefAuraBtn = O.CreateActionButton(panel, "Primary Aura", 0, -388, 232, 24, function()
        CyclePreference("preferredAura", state.knownAuras)
    end)
    optWidgets.prefBlessBtn = O.CreateActionButton(panel, "Self-Blessing", 246, -388, 232, 24, function()
        CyclePreference("preferredBlessing", state.knownBlessings)
    end)

    self:RefreshOptions()
end

function P:RefreshOptions()
    for k, w in pairs(optWidgets) do
        if w.Refresh then w:Refresh() end
    end
    local cdb = GetCharDB()
    if optWidgets.prefSealBtn then
        optWidgets.prefSealBtn:SetText("Seal: " .. (cdb.preferredSeal or "None"))
    end
    if optWidgets.twistSealBtn then
        optWidgets.twistSealBtn:SetText("Twist: " .. (cdb.twistSeal or "None"))
    end
    if optWidgets.prefAuraBtn then
        optWidgets.prefAuraBtn:SetText("Aura: " .. (cdb.preferredAura or "None"))
    end
    if optWidgets.prefBlessBtn then
        optWidgets.prefBlessBtn:SetText("Bless: " .. (cdb.preferredBlessing or "None"))
    end
end

function P:PrintDebug()
    HUD:Print(string.format("Paladin: Spec=%s Seals=%d Auras=%d Blessings=%d CDs=%d UnsealedWrath=%s Shieldsworn=%s",
        tostring(state.spec), #state.knownSeals, #state.knownAuras, #state.knownBlessings, #state.cdSpells,
        tostring(state.hasUnsealedWrath), tostring(state.hasShieldsworn)))
    HUD:Print(string.format("State: Seal=%s Aura=%s RF=%s HS=%s(%d) Echo=%d(%s)",
        tostring(state.activeSeal), tostring(state.activeAura and state.activeAura.name),
        tostring(state.hasRighteousFury), tostring(state.hsActive), state.hsCharges,
        state.echoCount, tostring(state.echoSeal)))
end
