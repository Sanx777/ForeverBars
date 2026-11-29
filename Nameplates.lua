local _, NS = ...

local IsSecret = NS.IsSecret
local SafeBool = NS.SafeBool
local SafeString = NS.SafeString
local SafeNumber = NS.SafeNumber

local WAVE_FRAMES = {
    NS.MEDIA_PATH .. "wave_edge_1.tga",
    NS.MEDIA_PATH .. "wave_edge_2.tga",
    NS.MEDIA_PATH .. "wave_edge_3.tga",
    NS.MEDIA_PATH .. "wave_edge_4.tga",
    NS.MEDIA_PATH .. "wave_edge_5.tga",
    NS.MEDIA_PATH .. "wave_edge_6.tga",
}
NS.WAVE_FRAMES = WAVE_FRAMES

local SHATTER_TEX = NS.MEDIA_PATH .. "armor_shatter.tga"
local SHATTER_ICON = NS.MEDIA_PATH .. "shatter_icon.tga"
NS.SHATTER_TEX = SHATTER_TEX
NS.SHATTER_ICON = SHATTER_ICON

local MAX_POOL_TICKS = 26

-- Maps Blizzard's healthBar frame -> our insecure overlay frame (recycled cleanly!)
local plateOverlays = {}
-- Maps active unitToken ("nameplate1", ...) -> overlay
local activeOverlays = {}

local function IsObjForbidden(obj)
    if not obj then
        return true
    end
    if obj.IsForbidden then
        local ok, forb = pcall(obj.IsForbidden, obj)
        if not ok or forb then
            return true
        end
    end
    return false
end

local function FindBlizzardHealthBar(nameplate)
    if IsObjForbidden(nameplate) then
        return nil
    end
    local uf = nameplate.UnitFrame
    if IsObjForbidden(uf) then
        return nil
    end
    local hb = nil
    if uf.HealthBarsContainer and not IsObjForbidden(uf.HealthBarsContainer) and uf.HealthBarsContainer.healthBar then
        hb = uf.HealthBarsContainer.healthBar
    elseif uf.healthBar then
        hb = uf.healthBar
    end
    if IsObjForbidden(hb) then
        return nil
    end
    return hb
end

local function SetCrispTexture(tex, path)
    local ok = pcall(tex.SetTexture, tex, path, "CLAMP", "CLAMP", "LINEAR")
    if not ok then
        tex:SetTexture(path)
    end
end

local function SetPixelTexture(tex, path)
    local ok = pcall(tex.SetTexture, tex, path, "CLAMP", "CLAMP", "NEAREST")
    if not ok then
        tex:SetTexture(path)
    end
end

local function IsPartyOrRaidMember(unit)
    if not unit or IsSecret(unit) then
        return false
    end
    local okSelf, isSelf = pcall(UnitIsUnit, unit, "player")
    if okSelf and SafeBool(isSelf) then
        return false
    end
    local okFriend, isFriend = pcall(UnitIsFriend, "player", unit)
    if not okFriend or not SafeBool(isFriend) then
        return false
    end
    local okParty, inParty = pcall(UnitInParty, unit)
    if okParty and SafeBool(inParty) then
        return true
    end
    local okRaid, inRaid = pcall(UnitInRaid, unit)
    if okRaid and SafeBool(inRaid) then
        return true
    end
    return false
end

-- =========================================================
-- Overlay Creation & Reusable Visual Layers (Zero Taint)
-- =========================================================

local function GetOrCreateOverlay(healthBar)
    local ov = plateOverlays[healthBar]
    if ov then
        return ov
    end

    ov = CreateFrame("Frame", nil, healthBar)
    ov:SetAllPoints(healthBar)
    ov:EnableMouse(false)
    ov:SetFrameLevel(healthBar:GetFrameLevel() + 3)
    ov.healthBar = healthBar

    local fillTex = healthBar.GetStatusBarTexture and healthBar:GetStatusBarTexture() or nil
    if IsObjForbidden(fillTex) then
        fillTex = nil
    end
    ov.fillTex = fillTex

    -- 1. Trailing damage lag bar (glides smoothly behind HP drops)
    local trailBar = ov:CreateTexture(nil, "ARTWORK", nil, 0)
    trailBar:SetPoint("TOPLEFT", ov, "TOPLEFT", 0, 0)
    trailBar:SetPoint("BOTTOMLEFT", ov, "BOTTOMLEFT", 0, 0)
    trailBar:SetWidth(1)
    trailBar:SetColorTexture(1.0, 0.42, 0.25, 0.58)
    trailBar:Hide()
    ov.trailBar = trailBar

    -- 2. Sky-Blue Party Member Fill Overlay (anchored to Blizzard's fill texture -> zero taint, works with secrets!)
    local partyFill = ov:CreateTexture(nil, "ARTWORK", nil, 1)
    if fillTex then
        partyFill:SetAllPoints(fillTex)
    else
        partyFill:SetAllPoints(ov)
    end
    partyFill:SetColorTexture(NS.PARTY_COLOR[1], NS.PARTY_COLOR[2], NS.PARTY_COLOR[3], 1.0)
    partyFill:Hide()
    ov.partyFill = partyFill

    -- 3. Stretched Swimming Liquid Wave Edge (anchored to right edge of Blizzard's fill texture!)
    local waveTex = ov:CreateTexture(nil, "ARTWORK", nil, 3)
    if fillTex then
        waveTex:SetPoint("TOPRIGHT", fillTex, "TOPRIGHT", 11, 0)
        waveTex:SetPoint("BOTTOMRIGHT", fillTex, "BOTTOMRIGHT", 11, 0)
    else
        waveTex:SetPoint("TOPRIGHT", ov, "TOPRIGHT", 11, 0)
        waveTex:SetPoint("BOTTOMRIGHT", ov, "BOTTOMRIGHT", 11, 0)
    end
    waveTex:SetWidth(32)
    SetCrispTexture(waveTex, WAVE_FRAMES[1])
    waveTex:Hide()
    ov.waveTex = waveTex

    -- 4. League-of-Legends Segment Tick Pool
    ov.ticks = {}
    for i = 1, MAX_POOL_TICKS do
        local t = ov:CreateTexture(nil, "ARTWORK", nil, 4)
        t:SetColorTexture(0, 0, 0, 0.75)
        t:Hide()
        ov.ticks[i] = t
    end

    -- 5. Armor-Shredded Cracked & Torn Overlay + Broken Shield Icon
    local shatterTex = ov:CreateTexture(nil, "OVERLAY", nil, 2)
    shatterTex:SetAllPoints(ov)
    SetCrispTexture(shatterTex, SHATTER_TEX)
    shatterTex:Hide()
    ov.shatterTex = shatterTex

    local shatterIcon = ov:CreateTexture(nil, "OVERLAY", nil, 4)
    shatterIcon:SetSize(16, 16)
    shatterIcon:SetPoint("RIGHT", ov, "LEFT", -3, 0)
    SetPixelTexture(shatterIcon, SHATTER_ICON)
    shatterIcon:Hide()
    ov.shatterIcon = shatterIcon

    -- 6. Crit Impact Golden Flash Border
    local critFlash = ov:CreateTexture(nil, "OVERLAY", nil, 5)
    critFlash:SetPoint("TOPLEFT", -2, 2)
    critFlash:SetPoint("BOTTOMRIGHT", 2, -2)
    critFlash:SetColorTexture(1.0, 0.88, 0.35, 0.0)
    critFlash:Hide()
    ov.critFlash = critFlash

    -- 7. Centered HP Text inside the Nameplate Health Bar
    local hpText = ov:CreateFontString(nil, "OVERLAY")
    hpText:SetPoint("CENTER", ov, "CENTER", 0, 0)
    hpText:SetFont("Fonts\\FRIZQT__.TTF", (NS.db and NS.db.fontSize) or 10, "OUTLINE")
    hpText:SetTextColor(1.0, 1.0, 1.0, 1.0)
    hpText:SetJustifyH("CENTER")
    ov.hpText = hpText

    -- Animation state
    ov.waveClock = math.random() * 4.0
    ov.shakeTime = 0
    ov.shakeDuration = 0.34
    ov.trailRatio = nil
    ov.curRatio = nil
    ov.lastMaxHp = nil
    ov.lastWidth = nil
    ov.isParty = false

    plateOverlays[healthBar] = ov
    return ov
end

-- =========================================================
-- Updating Ticks, Text, Party Color, Armor Shred & Wave
-- =========================================================

function NS:LayoutTicks(ov, maxHp, barWidth, barHeight)
    if not ov or not ov.ticks then
        return
    end
    local w = barWidth or (ov.healthBar and ov.healthBar:GetWidth()) or 0
    local h = barHeight or (ov.healthBar and ov.healthBar:GetHeight()) or 0
    if w < 12 or h < 4 then
        return
    end

    local tickList = self:ComputeTicks(maxHp)
    for i = 1, MAX_POOL_TICKS do
        local tex = ov.ticks[i]
        local spec = tickList[i]
        if spec then
            local xOff = math.floor(w * spec.ratio + 0.5)
            tex:ClearAllPoints()
            if spec.major then
                tex:SetWidth(2)
                tex:SetColorTexture(0, 0, 0, 0.92)
                tex:SetPoint("TOPLEFT", ov, "TOPLEFT", xOff - 1, 0)
                tex:SetPoint("BOTTOMLEFT", ov, "BOTTOMLEFT", xOff - 1, 0)
            else
                tex:SetWidth(1)
                tex:SetColorTexture(0, 0, 0, 0.72)
                tex:SetPoint("TOPLEFT", ov, "TOPLEFT", xOff, 0)
                tex:SetHeight(math.max(3, math.floor(h * 0.65)))
            end
            tex:Show()
        else
            tex:Hide()
        end
    end
    ov.lastMaxHp = maxHp
    ov.lastWidth = w
    ov.lastTickMode = self.db and self.db.tickMode or "AUTO"
end

local function GetUnitWaveAndTrailColors(unit, isParty, healthBar)
    if isParty then
        return 0.40, 0.85, 1.00, 0.55, 0.90, 1.00
    end

    if unit and not IsSecret(unit) then
        local okTap, tapped = pcall(UnitIsTapDenied, unit)
        if okTap and SafeBool(tapped) then
            return 0.65, 0.65, 0.65, 0.75, 0.75, 0.75
        end

        local okReact, reaction = pcall(UnitReaction, "player", unit)
        reaction = okReact and SafeNumber(reaction) or nil
        if reaction then
            if reaction == 4 then
                -- Neutral mob: bright Yellow / Gold!
                return 1.00, 0.88, 0.15, 1.00, 0.94, 0.45
            elseif reaction >= 5 then
                -- Friendly NPC / Player: Green
                return 0.22, 0.92, 0.32, 0.45, 1.00, 0.55
            else
                -- Hostile enemy: Crimson Red
                return 1.00, 0.20, 0.18, 1.00, 0.45, 0.28
            end
        end
    end

    -- Fallback: read Blizzard's actual bar fill color if readable
    if healthBar and not IsObjForbidden(healthBar) and healthBar.GetStatusBarColor then
        local okCol, r, g, b = pcall(healthBar.GetStatusBarColor, healthBar)
        r = okCol and SafeNumber(r) or nil
        g = okCol and SafeNumber(g) or nil
        b = okCol and SafeNumber(b) or nil
        if r and g and b then
            return math.min(1, r + 0.12), math.min(1, g + 0.12), math.min(1, b + 0.12),
                   math.min(1, r + 0.22), math.min(1, g + 0.22), math.min(1, b + 0.22)
        end
    end

    return 1.00, 0.20, 0.18, 1.00, 0.45, 0.28
end

function NS:UpdateOverlayHealth(ov, unit)
    if not ov or not unit or not self.db then
        return
    end

    -- Party light-blue overlay
    local isParty = self.db.partyLightBlue and IsPartyOrRaidMember(unit)
    ov.isParty = isParty
    if isParty then
        ov.partyFill:Show()
    else
        ov.partyFill:Hide()
    end

    -- Health numbers & ratio (Secret-Value safe!)
    local okHp, rawHp = pcall(UnitHealth, unit)
    local okMax, rawMax = pcall(UnitHealthMax, unit)
    local hp = okHp and SafeNumber(rawHp) or nil
    local maxHp = okMax and SafeNumber(rawMax) or nil

    -- Update HP FontString
    if self.db.showHealthText then
        ov.hpText:SetFont("Fonts\\FRIZQT__.TTF", self.db.fontSize or 10, "OUTLINE")
        if hp and maxHp and maxHp > 0 then
            ov.hpText:SetText(self:FormatHealthString(hp, maxHp))
            ov.hpText:Show()
        elseif okHp and rawHp ~= nil then
            -- Secret Value fallback: try passing directly into C++ FontString formatter
            local okSet = pcall(ov.hpText.SetFormattedText, ov.hpText, "%s", rawHp)
            if okSet then
                ov.hpText:Show()
            else
                ov.hpText:Hide()
            end
        else
            ov.hpText:Hide()
        end
    else
        ov.hpText:Hide()
    end

    -- Track trailing damage bar when readable (with short impact hold for stretched smooth drain!)
    if hp and maxHp and maxHp > 0 then
        local ratio = math.max(0, math.min(1, hp / maxHp))
        if ov.curRatio and ratio < ov.curRatio then
            ov.trailRatio = math.max(ov.trailRatio or ov.curRatio, ov.curRatio)
            ov.trailHold = 0.18
        elseif not ov.trailRatio or ratio >= ov.trailRatio then
            ov.trailRatio = ratio
            ov.trailHold = 0
        end
        ov.curRatio = ratio
    else
        ov.curRatio = nil
        ov.trailRatio = nil
        ov.trailHold = 0
        ov.trailBar:Hide()
    end

    -- Update LoL segment ticks if maxHp, width, or mode changed
    local curWidth = ov.healthBar and ov.healthBar:GetWidth() or 0
    if ov.lastMaxHp ~= maxHp or ov.lastWidth ~= curWidth or ov.lastTickMode ~= self.db.tickMode then
        self:LayoutTicks(ov, maxHp, curWidth, ov.healthBar and ov.healthBar:GetHeight() or 0)
    end

    -- Update swimming wave & trailing damage bar color to match unit reaction (Red / Yellow / Sky-Blue / Green / Grey)
    local wr, wg, wb, tr, tg, tb = GetUnitWaveAndTrailColors(unit, isParty, ov.healthBar)
    ov.trailBar:SetColorTexture(tr, tg, tb, 0.58)

    if self.db.liquidWave then
        local hideAtZeroOrFull = (ov.curRatio ~= nil) and (ov.curRatio <= 0.01 or ov.curRatio >= 0.995)
        if hideAtZeroOrFull then
            ov.waveTex:Hide()
        else
            ov.waveTex:SetVertexColor(wr, wg, wb, 0.95)
            ov.waveTex:Show()
        end
    else
        ov.waveTex:Hide()
    end
end

function NS:UpdateOverlayAuras(ov, unit)
    if not ov or not self.db then
        return
    end
    if self.db.armorShatter and unit and self:HasArmorShred(unit) then
        ov.shatterTex:Show()
        ov.shatterIcon:Show()
    else
        ov.shatterTex:Hide()
        ov.shatterIcon:Hide()
    end
end

function NS:TriggerCritShake(ov)
    if not ov or not self.db or not self.db.critShake then
        return
    end
    ov.shakeTime = ov.shakeDuration or 0.34
    ov.critFlash:Show()
end

function NS:AttachToNameplate(unit)
    if not unit or IsSecret(unit) then
        return
    end
    -- Pass false to exclude forbidden/protected Blizzard plates (e.g. friendly plates in instances)
    local okPlate, nameplate = pcall(C_NamePlate.GetNamePlateForUnit, unit, false)
    if not okPlate or IsObjForbidden(nameplate) then
        return
    end
    local healthBar = FindBlizzardHealthBar(nameplate)
    if not healthBar then
        return
    end

    local ov = GetOrCreateOverlay(healthBar)
    ov.unit = unit
    ov.curRatio = nil
    ov.trailRatio = nil
    ov.shakeTime = 0
    ov:ClearAllPoints()
    ov:SetAllPoints(healthBar)
    ov:Show()

    activeOverlays[unit] = ov

    self:UpdateOverlayHealth(ov, unit)
    self:UpdateOverlayAuras(ov, unit)
end

function NS:DetachFromNameplate(unit)
    if not unit or IsSecret(unit) then
        return
    end
    local ov = activeOverlays[unit]
    if ov then
        ov.unit = nil
        ov.shakeTime = 0
        ov:Hide()
        activeOverlays[unit] = nil
    end
end

function NS:RefreshAllNameplates()
    for unit, ov in pairs(activeOverlays) do
        self:UpdateOverlayHealth(ov, unit)
        self:UpdateOverlayAuras(ov, unit)
    end
    if self.RefreshPreviewBar then
        self:RefreshPreviewBar()
    end
end

-- =========================================================
-- Single Shared OnUpdate Driver (Smooth Wave, Trail & Shake)
-- =========================================================

local function TickOverlayAnimations(ov, elapsed)
    -- 1. Stretched Liquid Wave Edge animation (6 silky frames + gentle breathing stretch)
    if NS.db and NS.db.liquidWave and ov.waveTex:IsShown() then
        ov.waveClock = (ov.waveClock or 0) + elapsed
        local idx = (math.floor(ov.waveClock / 0.08) % #WAVE_FRAMES) + 1
        if ov.lastWaveIdx ~= idx then
            ov.lastWaveIdx = idx
            SetCrispTexture(ov.waveTex, WAVE_FRAMES[idx])
        end
        local baseW = 32
        if ov.curRatio and ov.healthBar then
            local fillPx = (ov.healthBar:GetWidth() or 120) * ov.curRatio
            baseW = math.max(12, math.min(34, fillPx * 0.65))
        end
        local breathe = baseW + math.sin(ov.waveClock * 5.0) * 4.0
        ov.waveTex:SetWidth(math.max(10, breathe))
    end

    -- 2. Stretched Smooth Trailing Damage Bar (brief impact pause + smooth gradual drain)
    if NS.db and NS.db.liquidWave and ov.curRatio and ov.trailRatio and ov.trailRatio > ov.curRatio + 0.003 then
        if ov.trailHold and ov.trailHold > 0 then
            ov.trailHold = ov.trailHold - elapsed
        else
            local diff = ov.trailRatio - ov.curRatio
            local drainSpeed = math.max(0.18, diff * 1.45)
            ov.trailRatio = math.max(ov.curRatio, ov.trailRatio - elapsed * drainSpeed)
        end
        local w = ov.healthBar and ov.healthBar:GetWidth() or 0
        if w > 0 then
            ov.trailBar:SetWidth(math.max(1, w * ov.trailRatio))
            ov.trailBar:Show()
        end
    else
        ov.trailBar:Hide()
    end

    -- 3. Crit Impact Shake & Golden Flash
    if ov.shakeTime and ov.shakeTime > 0 then
        ov.shakeTime = ov.shakeTime - elapsed
        if ov.shakeTime <= 0 then
            ov.shakeTime = 0
            ov.critFlash:Hide()
            ov:ClearAllPoints()
            ov:SetAllPoints(ov.healthBar)
        else
            local progress = ov.shakeTime / (ov.shakeDuration or 0.34)
            local amp = 4.5 * progress
            local ox = math.sin(ov.shakeTime * 75.0) * amp
            local oy = math.cos(ov.shakeTime * 55.0) * (amp * 0.5)
            ov:ClearAllPoints()
            ov:SetPoint("TOPLEFT", ov.healthBar, "TOPLEFT", ox, oy)
            ov:SetPoint("BOTTOMRIGHT", ov.healthBar, "BOTTOMRIGHT", ox, oy)
            ov.critFlash:SetColorTexture(1.0, 0.85, 0.28, 0.42 * progress)
            ov.critFlash:Show()
        end
    end
end

-- =========================================================
-- Event Registration & Crit Detection
-- =========================================================

function NS:InitNameplates()
    if self.npFrame then
        return
    end

    local f = CreateFrame("Frame")
    f:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    f:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
    f:RegisterEvent("UNIT_HEALTH")
    f:RegisterEvent("UNIT_MAXHEALTH")
    f:RegisterEvent("UNIT_AURA")
    f:RegisterEvent("UNIT_FACTION")
    f:RegisterEvent("UNIT_COMBAT")
    f:RegisterEvent("GROUP_ROSTER_UPDATE")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")

    f:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
        if event == "NAME_PLATE_UNIT_ADDED" then
            NS:AttachToNameplate(arg1)
        elseif event == "NAME_PLATE_UNIT_REMOVED" then
            NS:DetachFromNameplate(arg1)
        elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" or event == "UNIT_FACTION" then
            if arg1 and not IsSecret(arg1) then
                local ov = activeOverlays[arg1]
                if ov then
                    NS:UpdateOverlayHealth(ov, arg1)
                end
            end
        elseif event == "UNIT_AURA" then
            if arg1 and not IsSecret(arg1) then
                local ov = activeOverlays[arg1]
                if ov then
                    NS:UpdateOverlayAuras(ov, arg1)
                end
            end
        elseif event == "UNIT_COMBAT" then
            -- arg1 = unit, arg2 = action ("WOUND"), arg3 = descriptor ("CRITICAL")
            if arg1 and not IsSecret(arg1) then
                local action = SafeString(arg2)
                local desc = SafeString(arg3)
                if action == "WOUND" and desc and string.find(string.upper(desc), "CRIT", 1, true) then
                    local ov = activeOverlays[arg1]
                    if not ov and arg1 == "target" then
                        local okPlate, np = pcall(C_NamePlate.GetNamePlateForUnit, "target", false)
                        if okPlate and not IsObjForbidden(np) then
                            local hb = FindBlizzardHealthBar(np)
                            ov = hb and plateOverlays[hb] or nil
                        end
                    end
                    if ov then
                        NS:TriggerCritShake(ov)
                    end
                end
            end
        elseif event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
            -- Re-scan existing visible non-forbidden nameplates cleanly
            if C_NamePlate and C_NamePlate.GetNamePlates then
                local ok, plates = pcall(C_NamePlate.GetNamePlates, false)
                if ok and type(plates) == "table" then
                    for _, plate in ipairs(plates) do
                        if not IsObjForbidden(plate) then
                            local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
                            if unit and not IsSecret(unit) then
                                NS:AttachToNameplate(unit)
                            end
                        end
                    end
                end
            end
            NS:RefreshAllNameplates()
        end
    end)

    f:SetScript("OnUpdate", function(_, elapsed)
        for _, ov in pairs(activeOverlays) do
            if ov:IsShown() then
                TickOverlayAnimations(ov, elapsed)
            end
        end
    end)

    self.npFrame = f
end
