-- JimJimHUD: WoW Forever (Interface 16001) Safe Compatibility & Spellbook Layer
local ADDON_NAME, HUD = ...

HUD.Compat = {}
local C = HUD.Compat

-- Backdrop template helper for modern Mainline / Forever clients
C.BACKDROP_TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil

-- Secret-value guards (modern 12.0+ / WoW Forever combat restriction safety)
function C.IsSecret(val)
    if issecretvalue then
        local ok, secret = pcall(issecretvalue, val)
        return ok and secret == true
    end
    return false
end

function C.SafeString(val)
    if val == nil or C.IsSecret(val) then
        return nil
    end
    local ok, str = pcall(tostring, val)
    if ok and not C.IsSecret(str) then
        return str
    end
    return nil
end

function C.SafeNumber(val)
    if val == nil or C.IsSecret(val) then
        return nil
    end
    local ok, num = pcall(tonumber, val)
    if ok and type(num) == "number" and not C.IsSecret(num) then
        return num
    end
    return nil
end

function C.SafeBool(val)
    if val == nil or C.IsSecret(val) then
        return nil
    end
    return val and true or false
end

-- Safe GetSpellName / GetSpellTexture wrappers
function C.GetSpellName(spellID)
    if not spellID or C.IsSecret(spellID) then return nil end
    if C_Spell and C_Spell.GetSpellName then
        local ok, name = pcall(C_Spell.GetSpellName, spellID)
        if ok then
            local s = C.SafeString(name)
            if s and s ~= "" then return s end
        end
    end
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, spellID)
        if ok and info and info.name then
            local s = C.SafeString(info.name)
            if s and s ~= "" then return s end
        end
    end
    if GetSpellInfo then
        local ok, name = pcall(GetSpellInfo, spellID)
        if ok then
            local s = C.SafeString(name)
            if s and s ~= "" then return s end
        end
    end
    return nil
end

function C.GetSpellTexture(spellIDOrName)
    if not spellIDOrName or C.IsSecret(spellIDOrName) then return nil end
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, tex = pcall(C_Spell.GetSpellTexture, spellIDOrName)
        if ok and tex and not C.IsSecret(tex) then return tex end
    end
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, spellIDOrName)
        if ok and info and info.iconID and not C.IsSecret(info.iconID) then
            return info.iconID
        end
    end
    if GetSpellTexture then
        local ok, tex = pcall(GetSpellTexture, spellIDOrName)
        if ok and tex and not C.IsSecret(tex) then return tex end
    end
    if GetSpellInfo then
        local ok, _, _, icon = pcall(GetSpellInfo, spellIDOrName)
        if ok and icon and not C.IsSecret(icon) then return icon end
    end
    return nil
end

function C.IsSpellIDKnown(spellID)
    if not spellID or C.IsSecret(spellID) then return false end
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        local ok, known = pcall(C_SpellBook.IsSpellKnown, spellID)
        if ok and known and not C.IsSecret(known) then return true end
    end
    if IsPlayerSpell then
        local ok, known = pcall(IsPlayerSpell, spellID)
        if ok and known and not C.IsSecret(known) then return true end
    end
    if IsSpellKnown then
        local ok, known = pcall(IsSpellKnown, spellID)
        if ok and known and not C.IsSecret(known) then return true end
    end
    return false
end

-- Extract numeric rank from rank text like "Rank 5"
local function ParseRankNumber(rankStr)
    local s = C.SafeString(rankStr)
    if not s or s == "" then return 0 end
    local num = s:match("(%d+)")
    return num and tonumber(num) or 0
end

-- Dynamic Spellbook & Talent caches (keyed by exact spell name for WoW Forever rank/ID immunity)
C.knownByName = {}
C.knownByID = {}
C.talentsByName = {}

local function RecordSpell(name, spellID, icon, rankNum, isPassive)
    name = C.SafeString(name)
    if not name or name == "" then return end
    spellID = C.SafeNumber(spellID)
    rankNum = C.SafeNumber(rankNum) or 0
    local existing = C.knownByName[name]
    if (not existing) or (rankNum > (existing.rank or 0)) or (rankNum == (existing.rank or 0) and (spellID or 0) > (existing.spellID or 0)) then
        C.knownByName[name] = {
            name = name,
            spellID = spellID or (existing and existing.spellID),
            icon = (icon and not C.IsSecret(icon)) and icon or (existing and existing.icon) or C.GetSpellTexture(spellID or name),
            rank = rankNum,
            isPassive = isPassive and true or false,
        }
    end
    if spellID then
        C.knownByID[spellID] = name
    end
end

function C.ScanPlayerSpellbook()
    wipe(C.knownByName)
    wipe(C.knownByID)

    local bank = (Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0
    local spellTypeSpell = (Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell) or 1
    local scannedModern = false

    -- 1) Modern C_SpellBook API (WoW Forever / Mainline 16001)
    if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and C_SpellBook.GetSpellBookSkillLineInfo and C_SpellBook.GetSpellBookItemInfo then
        local okNum, numLines = pcall(C_SpellBook.GetNumSpellBookSkillLines)
        if okNum and type(numLines) == "number" and numLines > 0 then
            scannedModern = true
            for lineIdx = 1, numLines do
                local okLine, lineInfo = pcall(C_SpellBook.GetSpellBookSkillLineInfo, lineIdx)
                if okLine and lineInfo and lineInfo.itemIndexOffset and lineInfo.numSpellBookItems then
                    local offset = lineInfo.itemIndexOffset
                    local count = lineInfo.numSpellBookItems
                    -- Skip off-spec lines if present
                    local isOffSpec = lineInfo.offSpecID and lineInfo.offSpecID ~= 0
                    if not isOffSpec then
                        for i = 1, count do
                            local slot = offset + i
                            local okItem, item = pcall(C_SpellBook.GetSpellBookItemInfo, slot, bank)
                            if okItem and item and not item.isOffSpec then
                                local itype = item.itemType
                                if itype == spellTypeSpell or itype == "SPELL" or itype == nil then
                                    local name = C.SafeString(item.name)
                                    local subName = C.SafeString(item.subName)
                                    local sid = C.SafeNumber(item.spellID or item.actionID)
                                    local icon = (item.iconID and not C.IsSecret(item.iconID)) and item.iconID or nil
                                    local isPassive = item.isPassive and true or false
                                    if name and sid then
                                        RecordSpell(name, sid, icon, ParseRankNumber(subName), isPassive)
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    -- 2) Classic legacy SpellBook fallback
    if (not scannedModern) and GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName then
        local bookType = BOOKTYPE_SPELL or "spell"
        local numTabs = GetNumSpellTabs() or 0
        for tab = 1, numTabs do
            local _, _, offset, numSpells = GetSpellTabInfo(tab)
            if offset and numSpells then
                for i = 1, numSpells do
                    local slot = offset + i
                    local okN, name, subName = pcall(GetSpellBookItemName, slot, bookType)
                    if okN and name then
                        local sid
                        if GetSpellBookItemInfo then
                            local _, id = GetSpellBookItemInfo(slot, bookType)
                            sid = C.SafeNumber(id)
                        end
                        local icon = GetSpellBookItemTexture and GetSpellBookItemTexture(slot, bookType) or nil
                        local isPassive = IsPassiveSpell and IsPassiveSpell(slot, bookType) or false
                        RecordSpell(name, sid, icon, ParseRankNumber(subName), isPassive)
                    end
                end
            end
        end
    end

    return C.knownByName
end

function C.ScanPlayerTalents()
    wipe(C.talentsByName)
    local scannedModern = false

    -- 1) Modern C_Traits API (WoW Forever runs on Mainline UI engine)
    if C_Traits and C_Traits.GetConfigInfo and C_Traits.GetTreeNodes and C_Traits.GetNodeInfo then
        local configID = C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_ClassTalents.GetActiveConfigID()
        if (not configID) and C_Traits.GetConfigsByType and Enum and Enum.TraitConfigType and Enum.TraitConfigType.Combat then
            local okCfg, configs = pcall(C_Traits.GetConfigsByType, Enum.TraitConfigType.Combat)
            if okCfg and configs then
                configID = configs[1]
            end
        end
        if configID then
            local okInfo, configInfo = pcall(C_Traits.GetConfigInfo, configID)
            local treeIDs = okInfo and configInfo and configInfo.treeIDs
            if treeIDs and #treeIDs > 0 then
                scannedModern = true
                for _, treeID in ipairs(treeIDs) do
                    local okNodes, treeNodes = pcall(C_Traits.GetTreeNodes, treeID)
                    if okNodes and treeNodes then
                        for _, nodeID in ipairs(treeNodes) do
                            local okN, nodeInfo = pcall(C_Traits.GetNodeInfo, configID, nodeID)
                            if okN and nodeInfo then
                                local rank = C.SafeNumber(nodeInfo.ranksPurchased or nodeInfo.currentRank or nodeInfo.activeRank) or 0
                                if rank > 0 then
                                    local entryID = nodeInfo.activeEntry and nodeInfo.activeEntry.entryID
                                    if (not entryID) and nodeInfo.entryIDs and nodeInfo.entryIDs[1] then
                                        entryID = nodeInfo.entryIDs[1]
                                    end
                                    if entryID and C_Traits.GetEntryInfo and C_Traits.GetDefinitionInfo then
                                        local okE, entryInfo = pcall(C_Traits.GetEntryInfo, configID, entryID)
                                        if okE and entryInfo and entryInfo.definitionID then
                                            local okD, defInfo = pcall(C_Traits.GetDefinitionInfo, entryInfo.definitionID)
                                            if okD and defInfo then
                                                local tName = C.SafeString(defInfo.overrideName)
                                                if (not tName or tName == "") and defInfo.spellID then
                                                    tName = C.GetSpellName(defInfo.spellID)
                                                end
                                                if tName and tName ~= "" then
                                                    local prev = C.talentsByName[tName] or 0
                                                    if rank > prev then
                                                        C.talentsByName[tName] = rank
                                                    end
                                                end
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    -- 2) Legacy Classic Talent API fallback
    if (not scannedModern) and GetNumTalentTabs and GetNumTalents and GetTalentInfo then
        local numTabs = GetNumTalentTabs() or 0
        for tab = 1, numTabs do
            local numTalents = GetNumTalents(tab) or 0
            for idx = 1, numTalents do
                local okT, name, _, _, _, curRank = pcall(GetTalentInfo, tab, idx)
                name = okT and C.SafeString(name) or nil
                curRank = okT and C.SafeNumber(curRank) or 0
                if name and curRank and curRank > 0 then
                    C.talentsByName[name] = curRank
                end
            end
        end
    end

    return C.talentsByName
end

-- Returns spellbook entry { name, spellID, icon, rank, isPassive } if known, else nil
function C.IsSpellKnownByName(name)
    if not name or name == "" then return nil end
    local entry = C.knownByName[name]
    if entry then return entry end

    -- Fallback: ask C_Spell directly (handles newly learned spells before rescan or unranked spells)
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, name)
        if ok and info and info.spellID and not C.IsSecret(info.spellID) then
            if C.IsSpellIDKnown(info.spellID) then
                local created = {
                    name = C.SafeString(info.name) or name,
                    spellID = C.SafeNumber(info.spellID),
                    icon = (info.iconID and not C.IsSecret(info.iconID)) and info.iconID or nil,
                    rank = 0,
                    isPassive = false,
                }
                C.knownByName[name] = created
                return created
            end
        end
    end
    return nil
end

function C.FindKnownSpellContaining(substring)
    if not substring or substring == "" then return nil end
    local lowerSub = substring:lower()
    for name, entry in pairs(C.knownByName) do
        if name:lower():find(lowerSub, 1, true) then
            return entry
        end
    end
    return nil
end

function C.GetTalentRank(name)
    if not name or name == "" then return 0 end
    local r = C.talentsByName[name]
    if r and r > 0 then return r end
    -- Some WoW Forever talents also register as passive spells in the spellbook
    if C.knownByName[name] then
        return 1
    end
    return 0
end

function C.HasTalentByName(name)
    return C.GetTalentRank(name) > 0
end

-- Resolve a spell name or ID to its live spellID
function C.ResolveSpellID(spellIDOrName)
    if type(spellIDOrName) == "number" then
        return spellIDOrName
    elseif type(spellIDOrName) == "string" then
        local entry = C.knownByName[spellIDOrName]
        if entry and entry.spellID then
            return entry.spellID
        end
        if C_Spell and C_Spell.GetSpellInfo then
            local ok, info = pcall(C_Spell.GetSpellInfo, spellIDOrName)
            if ok and info and info.spellID and not C.IsSecret(info.spellID) then
                return info.spellID
            end
        end
    end
    return nil
end

-- Combat-safe cooldown display helper.
-- Returns: onCD (bool or nil if secret), remaining (number or nil), duration (number or nil)
function C.ApplySpellCooldown(cooldownFrame, textFS, spellIDOrName)
    if not spellIDOrName then
        if cooldownFrame then cooldownFrame:Clear() end
        if textFS then textFS:SetText("") end
        return false, 0, 0
    end

    local spellID = C.ResolveSpellID(spellIDOrName)
    local target = spellID or spellIDOrName

    -- Prefer duration-object conduit when available (secret-safe in combat!)
    local usedDurationObj = false
    if cooldownFrame and cooldownFrame.SetCooldownFromDurationObject and C_Spell and C_Spell.GetSpellCooldownDuration then
        local okObj, durObj = pcall(C_Spell.GetSpellCooldownDuration, target)
        if okObj and durObj then
            local okSet = pcall(cooldownFrame.SetCooldownFromDurationObject, cooldownFrame, durObj)
            if okSet then
                usedDurationObj = true
            end
        end
    end

    local start, duration, enabled
    if C_Spell and C_Spell.GetSpellCooldown then
        local ok, info = pcall(C_Spell.GetSpellCooldown, target)
        if ok and info then
            start = info.startTime
            duration = info.duration
            enabled = info.isEnabled
        end
    elseif GetSpellCooldown then
        local ok, s, d, e = pcall(GetSpellCooldown, target)
        if ok then
            start, duration, enabled = s, d, e
        end
    end

    if C.IsSecret(start) or C.IsSecret(duration) then
        -- Leave native cooldown swipe from duration object alone; don't run math on secret numbers
        if textFS then textFS:SetText("") end
        return nil, nil, nil
    end

    start = C.SafeNumber(start) or 0
    duration = C.SafeNumber(duration) or 0
    local isEnabled = (enabled == nil) or (enabled == true) or (enabled == 1)

    if not usedDurationObj and cooldownFrame then
        if isEnabled and start > 0 and duration > 0 then
            cooldownFrame:SetCooldown(start, duration)
        else
            cooldownFrame:Clear()
        end
    end

    if isEnabled and start > 0 and duration > 1.5 then
        local rem = (start + duration) - GetTime()
        if rem > 0 then
            if textFS then
                if rem >= 60 then
                    textFS:SetText(string.format("%dm", math.ceil(rem / 60)))
                elseif rem >= 10 then
                    textFS:SetText(string.format("%d", math.ceil(rem)))
                else
                    textFS:SetText(string.format("%.1f", rem))
                end
            end
            return true, rem, duration
        end
    end

    if textFS then textFS:SetText("") end
    return false, 0, duration
end

-- Returns (isUsable, notEnoughMana); safe if combat returns secret values
function C.IsSpellUsable(spellIDOrName)
    if not spellIDOrName then return false, false end
    local target = C.ResolveSpellID(spellIDOrName) or spellIDOrName
    if C_Spell and C_Spell.IsSpellUsable then
        local ok, usable, oom = pcall(C_Spell.IsSpellUsable, target)
        if ok then
            if C.IsSecret(usable) or C.IsSecret(oom) then
                return true, false
            end
            return usable and true or false, oom and true or false
        end
    elseif IsUsableSpell then
        local ok, usable, oom = pcall(IsUsableSpell, target)
        if ok then
            if C.IsSecret(usable) or C.IsSecret(oom) then
                return true, false
            end
            return usable and true or false, oom and true or false
        end
    end
    return true, false
end

-- Returns true if the given spell is currently queued / active (e.g., Heroic Strike / Cleave next-melee swing)
function C.IsCurrentSpell(spellIDOrName)
    if not spellIDOrName then return false end
    local target = C.ResolveSpellID(spellIDOrName) or spellIDOrName
    if C_Spell and C_Spell.IsCurrentSpell then
        local ok, cur = pcall(C_Spell.IsCurrentSpell, target)
        if ok and not C.IsSecret(cur) then
            return cur and true or false
        end
    elseif IsCurrentSpell then
        local ok, cur = pcall(IsCurrentSpell, target)
        if ok and not C.IsSecret(cur) then
            return cur and true or false
        end
    end
    return false
end

-- Returns true only if the given spell costs Mana (power type 0, cost > 0).
-- Returns false for 0-mana abilities like Paladin Auras or secret values.
function C.SpellCostsMana(spellIDOrName)
    if not spellIDOrName then return false end
    local target = C.ResolveSpellID(spellIDOrName) or spellIDOrName
    local costs
    if C_Spell and C_Spell.GetSpellPowerCost then
        local ok, res = pcall(C_Spell.GetSpellPowerCost, target)
        if ok and not C.IsSecret(res) then
            costs = res
        end
    elseif GetSpellPowerCost then
        local ok, res = pcall(GetSpellPowerCost, target)
        if ok and not C.IsSecret(res) then
            costs = res
        end
    end
    if type(costs) ~= "table" then
        return false
    end
    for _, entry in ipairs(costs) do
        if type(entry) == "table" and not C.IsSecret(entry.type) and not C.IsSecret(entry.cost) then
            local pType = C.SafeNumber(entry.type)
            local pCost = C.SafeNumber(entry.cost)
            if pType == 0 and pCost and pCost > 0 then
                return true
            end
        end
    end
    return false
end

-- Safe Aura Scanner (used primarily out of combat to sync exact durations/stacks)
function C.ScanUnitBuffs(unit)
    local buffs = {}
    local hadSecret = false
    unit = unit or "player"

    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        for i = 1, 60 do
            local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HELPFUL")
            if (not ok) or (not aura) then
                break
            end
            local name = aura.name
            if C.IsSecret(name) then
                hadSecret = true
            else
                name = C.SafeString(name)
                if name and name ~= "" then
                    local dur = C.SafeNumber(aura.duration)
                    local exp = C.SafeNumber(aura.expirationTime)
                    local stacks = C.SafeNumber(aura.applications or aura.charges) or 0
                    local sid = C.SafeNumber(aura.spellId)
                    local icon = (not C.IsSecret(aura.icon)) and aura.icon or nil
                    if C.IsSecret(aura.duration) or C.IsSecret(aura.expirationTime) then
                        hadSecret = true
                    end
                    buffs[name] = {
                        name = name,
                        spellID = sid,
                        icon = icon,
                        duration = dur,
                        expirationTime = exp,
                        stacks = stacks,
                    }
                end
            end
        end
    elseif UnitBuff then
        for i = 1, 60 do
            local ok, name, icon, count, _, duration, expirationTime, _, _, _, spellId = pcall(UnitBuff, unit, i)
            if (not ok) or (not name) then
                break
            end
            if C.IsSecret(name) then
                hadSecret = true
            else
                name = C.SafeString(name)
                if name and name ~= "" then
                    buffs[name] = {
                        name = name,
                        spellID = C.SafeNumber(spellId),
                        icon = (not C.IsSecret(icon)) and icon or nil,
                        duration = C.SafeNumber(duration),
                        expirationTime = C.SafeNumber(expirationTime),
                        stacks = C.SafeNumber(count) or 0,
                    }
                end
            end
        end
    end

    return buffs, hadSecret
end

-- Active Aura / Stance bar reader (works cleanly in combat for Paladin Auras!)
function C.GetActiveStanceAura()
    if not GetNumShapeshiftForms or not GetShapeshiftFormInfo then
        return nil
    end
    local okN, num = pcall(GetNumShapeshiftForms)
    num = okN and C.SafeNumber(num) or 0
    for i = 1, num do
        local ok, icon, active, castable, spellID = pcall(GetShapeshiftFormInfo, i)
        if ok and active and not C.IsSecret(active) then
            local sid = C.SafeNumber(spellID)
            local name = sid and C.GetSpellName(sid) or nil
            if (not name) and sid then
                name = C.knownByID[sid]
            end
            return {
                index = i,
                name = name,
                icon = (not C.IsSecret(icon)) and icon or (sid and C.GetSpellTexture(sid)) or nil,
                spellID = sid,
                castable = C.SafeBool(castable),
            }
        end
    end
    return nil
end

-- Weapon Enchant Parsing (handles both 8-return modern and 6-return legacy signatures, secret-safe)
function C.GetWeaponEnchantState()
    if not GetWeaponEnchantInfo then
        return {
            mh = { has = false, expirationMs = 0, charges = 0, enchantID = nil },
            oh = { has = false, expirationMs = 0, charges = 0, enchantID = nil },
        }
    end
    local ok, r1, r2, r3, r4, r5, r6, r7, r8 = pcall(GetWeaponEnchantInfo)
    if not ok then
        return {
            mh = { has = false, expirationMs = 0, charges = 0, enchantID = nil },
            oh = { has = false, expirationMs = 0, charges = 0, enchantID = nil },
        }
    end
    local r5Secret = C.IsSecret(r5)
    local isModern = ((not r5Secret) and type(r5) == "boolean")
        or (r7 ~= nil)
        or (r8 ~= nil)
        or ((not C.IsSecret(r4)) and type(r4) == "number" and r4 > 1)
    if isModern then
        return {
            mh = {
                has = C.SafeBool(r1) == true,
                expirationMs = C.SafeNumber(r2) or 0,
                charges = C.SafeNumber(r3) or 0,
                enchantID = C.SafeNumber(r4),
            },
            oh = {
                has = C.SafeBool(r5) == true,
                expirationMs = C.SafeNumber(r6) or 0,
                charges = C.SafeNumber(r7) or 0,
                enchantID = C.SafeNumber(r8),
            },
        }
    else
        return {
            mh = {
                has = C.SafeBool(r1) == true,
                expirationMs = C.SafeNumber(r2) or 0,
                charges = C.SafeNumber(r3) or 0,
                enchantID = nil,
            },
            oh = {
                has = C.SafeBool(r4) == true,
                expirationMs = C.SafeNumber(r5) or 0,
                charges = C.SafeNumber(r6) or 0,
                enchantID = nil,
            },
        }
    end
end

-- Safe Shaman Totem slot info reader (slot 1=Fire, 2=Earth, 3=Water, 4=Air)
function C.GetTotemSlotInfo(slot)
    if not GetTotemInfo then
        return { haveTotem = false, name = nil, startTime = 0, duration = 0, icon = nil, isSecret = false }
    end
    local ok, haveTotem, name, startTime, duration, icon = pcall(GetTotemInfo, slot)
    if not ok then
        return { haveTotem = false, name = nil, startTime = 0, duration = 0, icon = nil, isSecret = false }
    end
    local isSecret = C.IsSecret(haveTotem) or C.IsSecret(startTime) or C.IsSecret(duration)
    return {
        haveTotem = (C.SafeBool(haveTotem) == true),
        name = C.SafeString(name),
        startTime = C.SafeNumber(startTime) or 0,
        duration = C.SafeNumber(duration) or 0,
        icon = (not C.IsSecret(icon)) and icon or nil,
        isSecret = isSecret,
    }
end

-- Safe tooltip scanner for un-hasted BASE weapon speed (e.g., 3.60 for Arcanite Reaper)
local scanSpeedTip
local function GetSpeedScanTooltip()
    if not scanSpeedTip then
        scanSpeedTip = CreateFrame("GameTooltip", "JimJimHUDSpeedScanTip", UIParent, "GameTooltipTemplate")
        scanSpeedTip:SetOwner(UIParent, "ANCHOR_NONE")
    end
    return scanSpeedTip
end

local function ParseSpeedFromText(text)
    local s = C.SafeString(text)
    if not s or s == "" then return nil end
    -- Matches "Speed 3.60", "Velocidad 3,60", "Vitesse 3.60", etc.
    local numStr = s:match("(%d+[.,]%d%d)") or s:match("(%d+[.,]%d)")
    if numStr then
        numStr = numStr:gsub(",", ".")
        local val = tonumber(numStr)
        if val and val >= 0.8 and val <= 5.5 then
            return val
        end
    end
    return nil
end

function C.GetBaseWeaponSpeed(slotID)
    slotID = slotID or 16
    -- 1) Modern C_TooltipInfo.GetInventoryItem
    if C_TooltipInfo and C_TooltipInfo.GetInventoryItem then
        local ok, data = pcall(C_TooltipInfo.GetInventoryItem, "player", slotID)
        if ok and data and data.lines then
            for _, line in ipairs(data.lines) do
                if line.rightText then
                    local spd = ParseSpeedFromText(line.rightText)
                    if spd then return spd end
                end
            end
        end
    end
    -- 2) Private scanning GameTooltip fallback
    local tip = GetSpeedScanTooltip()
    tip:ClearLines()
    local okSet = pcall(tip.SetInventoryItem, tip, "player", slotID)
    if okSet then
        local nLines = tip:NumLines() or 0
        for i = 2, nLines do
            local fs = _G["JimJimHUDSpeedScanTipTextRight" .. i]
            if fs then
                local spd = ParseSpeedFromText(fs:GetText())
                if spd then return spd end
            end
        end
    end
    -- 3) Fallback to UnitAttackSpeed (includes haste if tooltip unreadable)
    if UnitAttackSpeed then
        local okA, mainSpeed = pcall(UnitAttackSpeed, "player")
        local ms = okA and C.SafeNumber(mainSpeed) or nil
        if ms and ms > 0.4 then return ms end
    end
    return nil
end

-- True when player is mounted, flying a taxi, or dead/ghost
function C.IsMountedOrDeadOrTaxi()
    if IsMounted then
        local ok, m = pcall(IsMounted)
        if ok and m and not C.IsSecret(m) then return true end
    end
    if UnitOnTaxi then
        local ok, t = pcall(UnitOnTaxi, "player")
        if ok and t and not C.IsSecret(t) then return true end
    end
    if UnitIsDeadOrGhost then
        local ok, d = pcall(UnitIsDeadOrGhost, "player")
        if ok and d and not C.IsSecret(d) then return true end
    end
    return false
end

-- Secret-value-safe target HP% (returns 0..100 or nil if unavailable/secret)
function C.GetTargetHealthPct()
    if not UnitExists or not UnitExists("target") then return nil end
    if UnitIsDeadOrGhost and UnitIsDeadOrGhost("target") then return nil end
    if UnitCanAttack and not UnitCanAttack("player", "target") then return nil end
    local cur = UnitHealth and UnitHealth("target")
    local mx = UnitHealthMax and UnitHealthMax("target")
    if cur == nil or mx == nil or C.IsSecret(cur) or C.IsSecret(mx) then
        return nil
    end
    cur = C.SafeNumber(cur)
    mx = C.SafeNumber(mx)
    if not cur or not mx or mx <= 0 then return nil end
    return (cur / mx) * 100
end

-- Secret-safe spell range check: true (in range), false (out of range), nil (unknown/secret)
function C.IsSpellInRange(spellNameOrID, unit)
    if not spellNameOrID then return nil end
    unit = unit or "target"
    local target = C.ResolveSpellID(spellNameOrID) or spellNameOrID
    if C_Spell and C_Spell.IsSpellInRange then
        local ok, inR = pcall(C_Spell.IsSpellInRange, target, unit)
        if ok and not C.IsSecret(inR) then
            if inR == true or inR == 1 then return true end
            if inR == false or inR == 0 then return false end
        end
    elseif IsSpellInRange then
        local ok, inR = pcall(IsSpellInRange, spellNameOrID, unit)
        if ok and not C.IsSecret(inR) then
            if inR == 1 or inR == true then return true end
            if inR == 0 or inR == false then return false end
        end
    end
    return nil
end

-- Returns true if any buff name in namesTable is present in scanned buffsTable
function C.HasAnyBuffName(buffsTable, namesTable)
    if not buffsTable or not namesTable then return nil end
    for _, nm in ipairs(namesTable) do
        if buffsTable[nm] then
            return buffsTable[nm]
        end
    end
    return nil
end

-- =========================================================================
-- v2.1 Shared Utilities: Keybinds, Racials, Bag Items & Safe Unit Identifiers
-- =========================================================================
local keybindCache = {}
local keybindDirty = true

local function FormatKeybind(raw)
    if not raw or raw == "" then return nil end
    local s = raw:upper()
    s = s:gsub("SHIFT%-", "S")
    s = s:gsub("CTRL%-", "C")
    s = s:gsub("ALT%-", "A")
    s = s:gsub("BUTTON", "M")
    s = s:gsub("MOUSEWHEELUP", "MU")
    s = s:gsub("MOUSEWHEELDOWN", "MD")
    s = s:gsub("NUMPAD", "N")
    s = s:gsub("SPACE", "SP")
    return s
end

local function BindingNameForSlot(slot)
    if slot >= 1 and slot <= 12 then return "ACTIONBUTTON" .. slot
    elseif slot >= 25 and slot <= 36 then return "MULTIACTIONBAR3BUTTON" .. (slot - 24)
    elseif slot >= 37 and slot <= 48 then return "MULTIACTIONBAR4BUTTON" .. (slot - 36)
    elseif slot >= 49 and slot <= 60 then return "MULTIACTIONBAR2BUTTON" .. (slot - 48)
    elseif slot >= 61 and slot <= 72 then return "MULTIACTIONBAR1BUTTON" .. (slot - 60)
    elseif slot >= 73 and slot <= 120 then return "ACTIONBUTTON" .. (((slot - 1) % 12) + 1)
    end
    return nil
end

function C.InvalidateKeybindCache()
    keybindDirty = true
end

function C.RebuildKeybindCache()
    wipe(keybindCache)
    keybindDirty = false
    if not GetActionInfo or not GetBindingKey then return end
    for slot = 1, 120 do
        local bName = BindingNameForSlot(slot)
        local rawKey = bName and GetBindingKey(bName) or nil
        if rawKey and not C.IsSecret(rawKey) then
            local shortKey = FormatKeybind(rawKey)
            if shortKey then
                local ok, aType, id = pcall(GetActionInfo, slot)
                if ok and not C.IsSecret(aType) and not C.IsSecret(id) then
                    if aType == "spell" and id then
                        local nm = C.GetSpellName(id)
                        if nm and not keybindCache[nm] then keybindCache[nm] = shortKey end
                    elseif aType == "macro" and id and GetMacroBody then
                        local okM, body = pcall(GetMacroBody, id)
                        if okM and body and not C.IsSecret(body) then
                            -- Match /cast or /use lines quickly via cache lookup later
                            table.insert(keybindCache, { macroBody = body:lower(), key = shortKey })
                        end
                    end
                end
            end
        end
    end
end

function C.FindSpellKeybind(spellName)
    if not spellName or spellName == "" then return "" end
    if keybindDirty then C.RebuildKeybindCache() end
    if keybindCache[spellName] then return keybindCache[spellName] end
    local lowerName = spellName:lower()
    for _, entry in ipairs(keybindCache) do
        if type(entry) == "table" and entry.macroBody and entry.macroBody:find(lowerName, 1, true) then
            keybindCache[spellName] = entry.key
            return entry.key
        end
    end
    return ""
end

local kbEv = CreateFrame("Frame")
kbEv:RegisterEvent("UPDATE_BINDINGS")
kbEv:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
kbEv:SetScript("OnEvent", function() keybindDirty = true end)

-- Active player racial info for Warcry-style thin inner racial arc
local RACIAL_DEFS = {
    Dwarf    = { { name = "Stoneform",             dur = 8,  color = { 0.84, 0.88, 0.94 }, icon = "Interface\\Icons\\Spell_Shadow_UnholyStrength" } },
    NightElf = { { name = "Elune's Light",         dur = 15, color = { 0.46, 0.78, 1.00 }, icon = "Interface\\Icons\\Spell_Nature_StarFall" },
                 { name = "Shadowmeld",            dur = 10, color = { 0.50, 0.44, 0.96 }, icon = "Interface\\Icons\\Ability_Ambush" } },
    Orc      = { { name = "Blood Fury",            dur = 15, color = { 1.00, 0.52, 0.16 }, icon = "Interface\\Icons\\Racial_Orc_BerserkerStrength" } },
    Troll    = { { name = "Berserking",            dur = 10, color = { 0.98, 0.42, 0.74 }, icon = "Interface\\Icons\\Racial_Troll_Berserk" },
                 { name = "Rapid Regeneration",    dur = 15, color = { 0.34, 0.90, 0.56 }, icon = "Interface\\Icons\\Spell_Nature_Regenerate" } },
    Gnome    = { { name = "Eureka!",               dur = 8,  color = { 0.28, 0.92, 0.72 }, icon = "Interface\\Icons\\INV_Misc_Gear_08" },
                 { name = "Escape Artist",         dur = 1,  color = { 0.30, 0.88, 0.76 }, icon = "Interface\\Icons\\Ability_Rogue_Trip" } },
    Human    = { { name = "Perception",            dur = 20, color = { 0.74, 0.56, 0.98 }, icon = "Interface\\Icons\\Spell_Nature_Sleep" } },
    Scourge  = { { name = "Cannibalize",           dur = 10, color = { 0.56, 0.92, 0.34 }, icon = "Interface\\Icons\\Ability_Racial_Cannibalize" },
                 { name = "Will of the Forsaken",  dur = 5,  color = { 0.68, 0.44, 0.96 }, icon = "Interface\\Icons\\Spell_Shadow_RaiseDead" },
                 { name = "Shatter Curse",         dur = 10, color = { 0.64, 0.46, 0.98 }, icon = "Interface\\Icons\\Spell_Shadow_RemoveCurse" } },
    Tauren   = { { name = "War Stomp",             dur = 2,  color = { 0.98, 0.78, 0.42 }, icon = "Interface\\Icons\\Ability_WarStomp" },
                 { name = "Skysight",              dur = 15, color = { 0.58, 0.86, 1.00 }, icon = "Interface\\Icons\\Spell_Nature_Farsight" },
                 { name = "Walk on Air",           dur = 10, color = { 0.68, 0.94, 1.00 }, icon = "Interface\\Icons\\Spell_Nature_FeatherFall" } },
}

function C.GetPlayerRacialInfo()
    local _, raceFile = UnitRace("player")
    local list = raceFile and RACIAL_DEFS[raceFile]
    if not list then return nil, nil end
    local byName = {}
    for _, r in ipairs(list) do
        byName[r.name] = r
    end
    return list[1], byName
end

-- Bag item scanner for Healthstones & Health/Rage Potions (returns best match + total count)
function C.FindBagItemCount(patterns)
    local total = 0
    local bestID, bestName, bestIcon
    for bag = 0, 4 do
        local numSlots = (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerNumSlots(bag))
            or (GetContainerNumSlots and GetContainerNumSlots(bag)) or 0
        for slot = 1, numSlots do
            local itemID = (C_Container and C_Container.GetContainerItemID and C_Container.GetContainerItemID(bag, slot))
                or (GetContainerItemID and GetContainerItemID(bag, slot))
            if itemID and not C.IsSecret(itemID) then
                local iName
                if C_Item and C_Item.GetItemNameByID then
                    iName = C.SafeString(C_Item.GetItemNameByID(itemID))
                elseif GetItemInfo then
                    local ok, nm = pcall(GetItemInfo, itemID)
                    if ok then iName = C.SafeString(nm) end
                end
                if iName then
                    local lower = iName:lower()
                    for _, pat in ipairs(patterns) do
                        if lower:find(pat, 1, true) then
                            local cnt = 1
                            if C_Container and C_Container.GetContainerItemInfo then
                                local info = C_Container.GetContainerItemInfo(bag, slot)
                                cnt = (info and C.SafeNumber(info.stackCount)) or 1
                            elseif GetContainerItemInfo then
                                local _, sc = GetContainerItemInfo(bag, slot)
                                cnt = C.SafeNumber(sc) or 1
                            end
                            total = total + cnt
                            if not bestID or itemID > bestID then
                                bestID = itemID
                                bestName = iName
                                bestIcon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemID))
                                    or (GetItemIcon and GetItemIcon(itemID)) or 134400
                            end
                            break
                        end
                    end
                end
            end
        end
    end
    if total > 0 then
        return { itemID = bestID, name = bestName, icon = bestIcon, count = total }
    end
    return nil
end

function C.GetUnitGUIDSafe(unit)
    if not UnitGUID then return nil end
    local ok, g = pcall(UnitGUID, unit)
    if ok and g and not C.IsSecret(g) then return C.SafeString(g) end
    return nil
end

function C.GetUnitNameSafe(unit)
    if not UnitName then return nil end
    local ok, n = pcall(UnitName, unit)
    if ok and n and not C.IsSecret(n) then return C.SafeString(n) end
    return nil
end

-- Secret-safe item count by itemID (for reagents: Ankh 17030, Shiny Fish Scales 17057, Fish Oil 17058)
function C.GetItemCountByID(itemID)
    if not itemID then return 0 end
    if C_Item and C_Item.GetItemCount then
        local ok, cnt = pcall(C_Item.GetItemCount, itemID, false, false)
        if ok and not C.IsSecret(cnt) then return C.SafeNumber(cnt) or 0 end
    elseif GetItemCount then
        local ok, cnt = pcall(GetItemCount, itemID, false)
        if ok and not C.IsSecret(cnt) then return C.SafeNumber(cnt) or 0 end
    end
    return 0
end

-- Secret-safe Purgeable Magic buff scanner on hostile target (with optional max duration filter)
function C.HasPurgeableMagicBuff(unit, maxDurSec)
    unit = unit or "target"
    if not UnitExists or not UnitExists(unit) then return false, nil end
    if UnitCanAttack and not UnitCanAttack("player", unit) then return false, nil end
    if UnitIsDeadOrGhost and UnitIsDeadOrGhost(unit) then return false, nil end

    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        for i = 1, 40 do
            local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HELPFUL")
            if not ok or not aura then break end
            if not C.IsSecret(aura.dispelName) and aura.dispelName == "Magic" then
                local dur = C.SafeNumber(aura.duration)
                if (not maxDurSec) or maxDurSec <= 0 or (dur and dur > 0 and dur <= maxDurSec) then
                    local icon = (not C.IsSecret(aura.icon)) and aura.icon or nil
                    local name = C.SafeString(aura.name)
                    return true, icon, name
                end
            end
        end
    end
    return false, nil, nil
end

-- Secret-safe player debuff type check (e.g., "Curse" for Remove Lesser Curse)
function C.HasPlayerDebuffType(wantedType)
    if not wantedType or wantedType == "" then return false end
    if C_UnitAuras and C_UnitAuras.GetDebuffDataByIndex then
        for i = 1, 40 do
            local ok, aura = pcall(C_UnitAuras.GetDebuffDataByIndex, "player", i)
            if not ok or not aura then break end
            local dt = C.SafeString(aura.dispelName)
            if dt == wantedType then
                return true, C.SafeString(aura.name), (not C.IsSecret(aura.icon)) and aura.icon or nil
            end
        end
    elseif UnitDebuff then
        for i = 1, 40 do
            local ok, name, icon, _, dispelType = pcall(UnitDebuff, "player", i)
            if not ok or not name then break end
            local dt = C.SafeString(dispelType)
            if dt == wantedType then
                return true, C.SafeString(name), (not C.IsSecret(icon)) and icon or nil
            end
        end
    end
    return false
end

-- Returns true if the player's breath mirror timer is actively draining underwater
function C.IsUnderwaterBreathing()
    if not GetMirrorTimerInfo then return false, 0 end
    for i = 1, 3 do
        local ok, timer, val, maxVal = pcall(GetMirrorTimerInfo, i)
        if ok and not C.IsSecret(timer) and timer == "BREATH" then
            local v = C.SafeNumber(val) or 0
            local m = C.SafeNumber(maxVal) or 1
            return (v > 0 and m > 0), (v / 1000)
        end
    end
    return false, 0
end

function C.PlayAlertSoundVolume(soundKitID, volumePct)
    if not (JimJimHUDDB and JimJimHUDDB.soundEnabled) then return end
    if PlaySound then
        local kit = soundKitID or (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959
        -- WoW PlaySound uses Master/SFX channel; volumePct is stored for future custom audio / user pref
        pcall(PlaySound, kit, "Master")
    end
end

function C.PlayAlertSound(soundKitID)
    if not (JimJimHUDDB and JimJimHUDDB.soundEnabled) then return end
    if PlaySound then
        local kit = soundKitID or (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959
        pcall(PlaySound, kit, "Master")
    end
end

-- Blizzard-styled backdrop matching JimJim & Venomcraft
function C.ApplyBlizzardBackdrop(frame, bgAlpha, borderColor, useDialogBorder)
    if not frame or not frame.SetBackdrop then return end
    if useDialogBorder then
        frame:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true,
            tileSize = 32,
            edgeSize = 24,
            insets = { left = 6, right = 6, top = 6, bottom = 6 },
        })
    else
        frame:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true,
            tileSize = 16,
            edgeSize = 14,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
    end
    frame:SetBackdropColor(0.06, 0.06, 0.08, bgAlpha or 0.92)
    if borderColor then
        frame:SetBackdropBorderColor(borderColor[1], borderColor[2], borderColor[3], borderColor[4] or 1.0)
    else
        frame:SetBackdropBorderColor(0.78, 0.68, 0.42, 1.0)
    end
end
