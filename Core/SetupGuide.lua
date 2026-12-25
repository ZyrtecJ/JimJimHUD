-- JimJimHUD: 4-Step Guided Setup Window for In-Combat Cooldown Manager Tracking
local ADDON_NAME, HUD = ...
local C = HUD.Compat
local CM = HUD.CooldownManager

HUD.SetupGuide = {}
local SG = HUD.SetupGuide

local guideFrame
local reopenPending = false

local function GetTheme()
    if HUD.Options and HUD.Options.GetTheme then
        return HUD.Options.GetTheme()
    end
    return {
        bg = { 0.07, 0.07, 0.09, 0.96 },
        cardBg = { 0.11, 0.11, 0.13, 0.94 },
        border = { 0.82, 0.68, 0.34, 0.95 },
        accent = { 1.00, 0.82, 0.32 },
        titleColor = { 1.00, 0.86, 0.38 },
    }
end

local function CreateStepCard(parent, y, titleStr, bodyStr, btnText, onBtnClick)
    local card = CreateFrame("Frame", nil, parent, C.BACKDROP_TEMPLATE)
    card:SetSize(512, 72)
    card:SetPoint("TOPLEFT", 20, y)
    if card.SetBackdrop then
        card:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
    end

    local statusFS = card:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    statusFS:SetPoint("LEFT", 14, 0)
    statusFS:SetWidth(24)
    statusFS:SetJustifyH("CENTER")
    card.status = statusFS

    local tFS = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    tFS:SetPoint("TOPLEFT", 46, -12)
    tFS:SetText(titleStr)
    card.title = tFS

    local bFS = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    bFS:SetPoint("TOPLEFT", 46, -30)
    bFS:SetPoint("RIGHT", -166, 0)
    bFS:SetJustifyH("LEFT")
    bFS:SetWordWrap(true)
    bFS:SetText(bodyStr)
    card.body = bFS

    local btn = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
    btn:SetSize(148, 26)
    btn:SetPoint("RIGHT", -12, 0)
    btn:SetText(btnText)
    btn:SetScript("OnClick", onBtnClick)
    card.btn = btn

    return card
end

local function InstallReopenHooks()
    if SG.hooksInstalled then return end
    SG.hooksInstalled = true
    local function TryReopen()
        if not reopenPending then return end
        C_Timer.After(0.2, function()
            if CM:IsBlizzardEditOrCDMOpen() then return end
            reopenPending = false
            local req = (HUD.activeModule and HUD.activeModule.GetRequiredTrackedBuffs) and HUD.activeModule:GetRequiredTrackedBuffs() or {}
            local sum = CM:GetStatusSummary(req)
            if not sum.allGood then
                SG:Show()
            end
        end)
    end
    if _G.EditModeManagerFrame and _G.EditModeManagerFrame.HookScript then
        pcall(_G.EditModeManagerFrame.HookScript, _G.EditModeManagerFrame, "OnHide", TryReopen)
    end
    if _G.CooldownViewerSettings and _G.CooldownViewerSettings.HookScript then
        pcall(_G.CooldownViewerSettings.HookScript, _G.CooldownViewerSettings, "OnHide", TryReopen)
    end
end

local function BuildGuide()
    if guideFrame then return guideFrame end

    local f = CreateFrame("Frame", "JimJimHUDSetupGuide", UIParent, C.BACKDROP_TEMPLATE)
    f:SetSize(552, 470)
    f:SetPoint("CENTER")
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()
    table.insert(UISpecialFrames, "JimJimHUDSetupGuide")

    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetSize(38, 38)
    icon:SetPoint("TOPLEFT", 20, -18)
    icon:SetTexture((HUD.activeModule and HUD.activeModule.icon) or "Interface\\Icons\\Spell_Holy_AuraOfLight")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 68, -20)
    title:SetText("JimJimHUD: one-time setup")
    f.title = title

    local sub = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", 68, -40)
    sub:SetPoint("RIGHT", -46, 0)
    sub:SetJustifyH("LEFT")
    sub:SetWordWrap(true)
    sub:SetText("In combat the game hides spec buffs & stacks from addons. Do these steps once so combat tracking works cleanly.")

    local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", -6, -6)

    local note = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", 22, -76)
    note:SetText("Out of combat everything already works. These steps turn on accurate in-combat tracking.")

    f.step1 = CreateStepCard(f, -100, "1. Turn on the Cooldown Manager",
        "JimJimHUD reads your stacks and charges from the game's Cooldown Manager in combat.",
        "Enable", function()
            CM:EnableCooldownManager()
            SG:Refresh()
        end)

    f.step2 = CreateStepCard(f, -180, "2. Add your spec's buffs to Tracked Buffs",
        "On the Buffs tab, move your learned buffs into \"Tracked Buffs\" (NOT \"Tracked Bars\").",
        "Open Cooldown Mgr", function()
            reopenPending = true
            f:Hide()
            CM:OpenCooldownManager()
        end)

    f.step3 = CreateStepCard(f, -260, "3. Set Tracked Buffs Visibility in Edit Mode",
        "Select Tracked Buffs and set Visibility to \"Always Visible\" (not \"Hidden\"). JimJimHUD hides duplicates for you.",
        "Open Edit Mode", function()
            reopenPending = true
            f:Hide()
            CM:OpenEditMode()
        end)

    f.step4 = CreateStepCard(f, -340, "4. Reload your interface",
        "Reload once after the steps above so everything is picked up.",
        "Reload UI", function()
            if CM:IsBlizzardEditOrCDMOpen() then
                HUD:Print("Close Edit Mode and Cooldown Manager settings first so your changes are saved!")
                return
            end
            ReloadUI()
        end)

    local footHint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    footHint:SetPoint("BOTTOMLEFT", 22, 22)
    footHint:SetText("Open again any time: /jjh setup")

    local laterBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    laterBtn:SetSize(148, 26)
    laterBtn:SetPoint("BOTTOMRIGHT", -186, 16)
    laterBtn:SetText("Remind me next login")
    laterBtn:SetScript("OnClick", function() f:Hide() end)

    local doneBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    doneBtn:SetSize(162, 26)
    doneBtn:SetPoint("BOTTOMRIGHT", -18, 16)
    doneBtn:SetText("Done, don't show again")
    doneBtn:SetScript("OnClick", function()
        if JimJimHUDCharDB then JimJimHUDCharDB.setupDismissed = true end
        f:Hide()
    end)

    guideFrame = f
    InstallReopenHooks()
    return f
end

function SG:Refresh()
    if not guideFrame then return end
    local th = GetTheme()
    if guideFrame.SetBackdrop then
        guideFrame:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1.5,
        })
        guideFrame:SetBackdropColor(th.bg[1], th.bg[2], th.bg[3], th.bg[4] or 0.96)
        guideFrame:SetBackdropBorderColor(th.border[1], th.border[2], th.border[3], th.border[4] or 0.95)
    end
    guideFrame.title:SetTextColor(th.titleColor[1], th.titleColor[2], th.titleColor[3])

    local req = (HUD.activeModule and HUD.activeModule.GetRequiredTrackedBuffs) and HUD.activeModule:GetRequiredTrackedBuffs() or {}
    local sum = CM:GetStatusSummary(req)

    local function StyleCard(card, okState)
        card:SetBackdropColor(th.cardBg[1], th.cardBg[2], th.cardBg[3], th.cardBg[4] or 0.94)
        card:SetBackdropBorderColor(th.border[1] * 0.55, th.border[2] * 0.55, th.border[3] * 0.55, 0.72)
        if okState == true then
            card.status:SetText("|cff4ade80OK|r")
            card.status:SetFontObject("GameFontNormalSmall")
        elseif okState == false then
            card.status:SetText("|cffff5555X|r")
            card.status:SetFontObject("GameFontNormalLarge")
        else
            card.status:SetText("|cffffd24c?|r")
            card.status:SetFontObject("GameFontNormalLarge")
        end
    end

    StyleCard(guideFrame.step1, sum.enabled)
    guideFrame.step1.btn:SetText(sum.enabled and "Enabled" or "Enable")
    guideFrame.step1.btn:SetEnabled(not sum.enabled)

    if #req == 0 then
        StyleCard(guideFrame.step2, true)
        guideFrame.step2.body:SetText("No special combat buffs learned yet for your current spec.")
    elseif #sum.missing == 0 then
        StyleCard(guideFrame.step2, true)
        guideFrame.step2.body:SetText("All required buffs are tracked: " .. table.concat(sum.tracked, ", "))
    else
        StyleCard(guideFrame.step2, nil)
        guideFrame.step2.body:SetText("Add to \"Tracked Buffs\" (not Tracked Bars): |cffffd24c" .. table.concat(sum.missing, ", ") .. "|r")
    end

    StyleCard(guideFrame.step3, sum.visible and true or false)
    StyleCard(guideFrame.step4, sum.allGood and true or nil)
end

function SG:Show()
    BuildGuide()
    self:Refresh()
    guideFrame:Show()
end

function SG:Hide()
    if guideFrame then guideFrame:Hide() end
end

function SG:Toggle()
    if guideFrame and guideFrame:IsShown() then
        self:Hide()
    else
        self:Show()
    end
end

function SG:MaybeAutoShowOnLogin()
    if not (HUD.activeModule and HUD.activeModule.isV2) then return end
    if JimJimHUDCharDB and JimJimHUDCharDB.setupDismissed then return end
    local req = HUD.activeModule.GetRequiredTrackedBuffs and HUD.activeModule:GetRequiredTrackedBuffs() or {}
    if #req == 0 then return end
    local sum = CM:GetStatusSummary(req)
    if not sum.allGood then
        C_Timer.After(1.6, function()
            if not InCombatLockdown() then
                SG:Show()
            end
        end)
    end
end
