-- JimJimHUD: Auto Class & Specialization Detection (WoW Forever C_Traits + Classic Fallback) + Manual Override
local ADDON_NAME, HUD = ...
local C = HUD.Compat

HUD.SpecDetector = {}
local SD = HUD.SpecDetector

-- Standard 3-tree Classic / WoW Forever spec ordering per class
SD.CLASS_SPECS = {
    WARRIOR = { "Arms", "Fury", "Protection" },
    PALADIN = { "Holy", "Protection", "Retribution" },
    HUNTER  = { "Beast Mastery", "Marksmanship", "Survival" },
    ROGUE   = { "Assassination", "Combat", "Subtlety" },
    PRIEST  = { "Discipline", "Holy", "Shadow" },
    SHAMAN  = { "Elemental", "Enhancement", "Restoration" },
    MAGE    = { "Arcane", "Fire", "Frost" },
    WARLOCK = { "Affliction", "Demonology", "Destruction" },
    DRUID   = { "Balance", "Feral", "Restoration" },
}

-- Optional alias keywords to match tree/subtree names reliably
local function MatchSpecIndex(classToken, rawName)
    local specs = SD.CLASS_SPECS[classToken]
    local name = C.SafeString(rawName)
    if not specs or not name or name == "" then return nil end
    local lower = name:lower()
    for i, specName in ipairs(specs) do
        local sLower = specName:lower()
        if lower == sLower or lower:find(sLower, 1, true) then
            return i
        end
    end
    return nil
end

function SD.GetPlayerClass()
    local locClass, classToken = UnitClass("player")
    return classToken or "UNKNOWN", locClass or "Unknown"
end

function SD.GetClassSpecs(classToken)
    classToken = classToken or SD.GetPlayerClass()
    return SD.CLASS_SPECS[classToken] or {}
end

-- Returns (ptsTable {n1, n2, n3}, specsTable {s1, s2, s3})
function SD.GetTalentTreePoints(classToken)
    classToken = classToken or SD.GetPlayerClass()
    local specs = SD.CLASS_SPECS[classToken]
    if not specs then return nil, nil end

    -- 1) Classic GetTalentTabInfo (if exposed and returning 3 trees)
    if _G.GetNumTalentTabs and _G.GetTalentTabInfo then
        local okN, numTabs = pcall(_G.GetNumTalentTabs)
        numTabs = okN and C.SafeNumber(numTabs) or 0
        if numTabs and numTabs >= 3 then
            local pts = { 0, 0, 0 }
            local valid = false
            for i = 1, 3 do
                local okT, a1, a2, a3, _, a5 = pcall(_G.GetTalentTabInfo, i)
                if okT then
                    local n5 = C.SafeNumber(a5)
                    local n3 = C.SafeNumber(a3)
                    if type(n5) == "number" then
                        local idx = MatchSpecIndex(classToken, a2) or i
                        pts[idx] = n5
                        valid = true
                    elseif type(n3) == "number" then
                        local idx = MatchSpecIndex(classToken, a1) or i
                        pts[idx] = n3
                        valid = true
                    end
                end
            end
            if valid then
                return pts, specs
            end
        end
    end

    -- 2) Modern C_Traits / C_ClassTalents API (WoW Forever runs on Mainline UI engine)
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
            if treeIDs and #treeIDs >= 3 then
                -- 2A) Each of the 3 talent trees has its own treeID
                local pts = { 0, 0, 0 }
                for idx = 1, 3 do
                    local treeID = treeIDs[idx]
                    local targetIdx = idx
                    if C_Traits.GetTreeInfo then
                        local okTI, treeInfo = pcall(C_Traits.GetTreeInfo, configID, treeID)
                        local matched = okTI and treeInfo and MatchSpecIndex(classToken, treeInfo.name)
                        if matched then targetIdx = matched end
                    end
                    local okNodes, treeNodes = pcall(C_Traits.GetTreeNodes, treeID)
                    if okNodes and treeNodes then
                        local sum = 0
                        for _, nodeID in ipairs(treeNodes) do
                            local okNode, nodeInfo = pcall(C_Traits.GetNodeInfo, configID, nodeID)
                            if okNode and nodeInfo then
                                local r = C.SafeNumber(nodeInfo.ranksPurchased or nodeInfo.currentRank or nodeInfo.activeRank) or 0
                                sum = sum + r
                            end
                        end
                        pts[targetIdx] = sum
                    end
                end
                return pts, specs
            elseif treeIDs and #treeIDs >= 1 then
                -- 2B) Shared treeID(s) separated by subTreeID or horizontal posX
                local nodes = {}
                local subTreePoints = {}
                local subTreeMinX = {}
                local subTreeOrder = {}
                local subTreeSeen = {}

                for _, treeID in ipairs(treeIDs) do
                    local okNodes, treeNodes = pcall(C_Traits.GetTreeNodes, treeID)
                    if okNodes and treeNodes then
                        for _, nodeID in ipairs(treeNodes) do
                            local okNode, nodeInfo = pcall(C_Traits.GetNodeInfo, configID, nodeID)
                            if okNode and nodeInfo then
                                local ranks = C.SafeNumber(nodeInfo.ranksPurchased or nodeInfo.currentRank or nodeInfo.activeRank) or 0
                                local st = C.SafeNumber(nodeInfo.subTreeID)
                                local posX = C.SafeNumber(nodeInfo.posX)
                                if st and st ~= 0 then
                                    if not subTreeSeen[st] then
                                        subTreeSeen[st] = true
                                        table.insert(subTreeOrder, st)
                                    end
                                    subTreePoints[st] = (subTreePoints[st] or 0) + ranks
                                    if posX and ((not subTreeMinX[st]) or posX < subTreeMinX[st]) then
                                        subTreeMinX[st] = posX
                                    end
                                end
                                if posX then
                                    table.insert(nodes, { posX = posX, ranks = ranks })
                                end
                            end
                        end
                    end
                end

                -- 2B-i) Prefer subTreeID grouping when 3 sub-trees exist
                if #subTreeOrder >= 3 then
                    table.sort(subTreeOrder, function(a, b)
                        return (subTreeMinX[a] or a) < (subTreeMinX[b] or b)
                    end)
                    local pts = { 0, 0, 0 }
                    for i = 1, 3 do
                        local st = subTreeOrder[i]
                        local targetIdx = i
                        if C_Traits.GetSubTreeInfo then
                            local okST, stInfo = pcall(C_Traits.GetSubTreeInfo, configID, st)
                            local matched = okST and stInfo and MatchSpecIndex(classToken, stInfo.name)
                            if matched then targetIdx = matched end
                        end
                        pts[targetIdx] = subTreePoints[st] or 0
                    end
                    return pts, specs
                end

                -- 2B-ii) Fallback: partition nodes left-to-right via posX gap detection or thirds
                if #nodes >= 3 then
                    local uniqueXMap = {}
                    local uniqueX = {}
                    for _, n in ipairs(nodes) do
                        if not uniqueXMap[n.posX] then
                            uniqueXMap[n.posX] = true
                            table.insert(uniqueX, n.posX)
                        end
                    end
                    table.sort(uniqueX)
                    if #uniqueX >= 3 then
                        local minX = uniqueX[1]
                        local maxX = uniqueX[#uniqueX]
                        local split1, split2
                        local gaps = {}
                        local minGap = nil
                        for k = 1, #uniqueX - 1 do
                            local g = uniqueX[k + 1] - uniqueX[k]
                            if g > 0 then
                                table.insert(gaps, { gap = g, mid = (uniqueX[k] + uniqueX[k + 1]) / 2 })
                                if (not minGap) or g < minGap then minGap = g end
                            end
                        end
                        if #gaps >= 2 and minGap then
                            table.sort(gaps, function(a, b) return a.gap > b.gap end)
                            if gaps[2].gap > minGap * 1.25 then
                                split1 = math.min(gaps[1].mid, gaps[2].mid)
                                split2 = math.max(gaps[1].mid, gaps[2].mid)
                            end
                        end
                        if not split1 then
                            local span = maxX - minX
                            split1 = minX + (span / 3)
                            split2 = minX + (2 * span / 3)
                        end
                        local pts = { 0, 0, 0 }
                        for _, n in ipairs(nodes) do
                            if n.ranks > 0 then
                                if n.posX < split1 then
                                    pts[1] = pts[1] + n.ranks
                                elseif n.posX < split2 then
                                    pts[2] = pts[2] + n.ranks
                                else
                                    pts[3] = pts[3] + n.ranks
                                end
                            end
                        end
                        return pts, specs
                    end
                end
            end
        end
    end

    return nil, specs
end

-- Returns: detectedSpec, isFallback, ptsTable, specsTable
function SD.DetectSpec()
    local classToken = SD.GetPlayerClass()
    local pts, specs = SD.GetTalentTreePoints(classToken)
    if pts and specs then
        local highestSpec = nil
        local highestPts = 0
        for i = 1, #specs do
            local p = pts[i] or 0
            if p > highestPts then
                highestPts = p
                highestSpec = specs[i]
            end
        end
        if highestSpec then
            return highestSpec, false, pts, specs
        end
    end

    -- No talent points spent yet (levels 1-9 or freshly reset)
    local activeMod = HUD.activeModule
    if activeMod and activeMod.GetLevelingFallbackSpec then
        local fb = activeMod:GetLevelingFallbackSpec()
        if fb then
            return fb, true, pts or { 0, 0, 0 }, specs or {}
        end
    end

    local defaultSpec = (specs and specs[1]) or "Unknown"
    return defaultSpec, true, pts or { 0, 0, 0 }, specs or {}
end

function SD.IsValidSpec(specName)
    if not specName then return false end
    local specs = SD.GetClassSpecs()
    for _, s in ipairs(specs) do
        if s == specName then return true end
    end
    return false
end

-- Returns: effectiveSpec, isOverride, detectedSpec, isFallback, ptsTable, specsTable
function SD.GetEffectiveSpec()
    local detected, isFallback, pts, specs = SD.DetectSpec()
    local override = JimJimHUDCharDB and JimJimHUDCharDB.specOverride
    if override and override ~= "AUTO" and SD.IsValidSpec(override) then
        return override, true, detected, isFallback, pts, specs
    end
    return detected, false, detected, isFallback, pts, specs
end

function SD.SetSpecOverride(specKeyOrAuto)
    if not JimJimHUDCharDB then JimJimHUDCharDB = {} end
    if (not specKeyOrAuto) or specKeyOrAuto:upper() == "AUTO" then
        JimJimHUDCharDB.specOverride = "AUTO"
    else
        -- Case-insensitive match against class spec list
        local matched = nil
        for _, s in ipairs(SD.GetClassSpecs()) do
            if s:lower() == specKeyOrAuto:lower() or s:lower():sub(1, 3) == specKeyOrAuto:lower():sub(1, 3) then
                matched = s
                break
            end
        end
        if matched then
            JimJimHUDCharDB.specOverride = matched
        else
            return false
        end
    end
    if HUD.NotifySpecChanged then
        HUD:NotifySpecChanged()
    end
    return true
end
