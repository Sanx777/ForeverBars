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
local SHARD_TEXTURES = {
    NS.MEDIA_PATH .. "shard_1.tga",
    NS.MEDIA_PATH .. "shard_2.tga",
    NS.MEDIA_PATH .. "shard_3.tga",
}
NS.SHATTER_TEX = SHATTER_TEX
NS.SHATTER_ICON = SHATTER_ICON
NS.SHARD_TEXTURES = SHARD_TEXTURES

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

local function ApplyWaveAnchor(ov)
    if not ov or not ov.waveTex then
        return
    end
    local offsetX = (NS.db and NS.db.waveOffsetX) or 11
    local anchorTarget = ov.fillTex or ov
    ov.waveTex:ClearAllPoints()
    ov.waveTex:SetPoint("TOPRIGHT", anchorTarget, "TOPRIGHT", offsetX, 0)
    ov.waveTex:SetPoint("BOTTOMRIGHT", anchorTarget, "BOTTOMRIGHT", offsetX, 0)
end

-- =========================================================
-- Standalone Death-Shatter Particle Pool (Lives on UIParent!)
-- =========================================================

local activeShatterBursts = {}
local freeShatterBursts = {}
local SHARD_COUNT = 12
local SHATTER_DURATION = 0.68

local function GetOrCreateShatterBurst()
    local burst = table.remove(freeShatterBursts)
    if burst then
        return burst
    end

    burst = CreateFrame("Frame", nil, UIParent)
    burst:SetFrameStrata("HIGH")
    burst:SetFrameLevel(20)
    burst:EnableMouse(false)
    burst:SetSize(200, 120)

    local flash = burst:CreateTexture(nil, "OVERLAY", nil, 5)
    flash:SetPoint("CENTER", burst, "CENTER", 0, 0)
    flash:SetColorTexture(1.0, 0.94, 0.72, 0.95)
    burst.flash = flash

    burst.shards = {}
    for i = 1, SHARD_COUNT do
        local tex = burst:CreateTexture(nil, "OVERLAY", nil, 3)
        SetCrispTexture(tex, SHARD_TEXTURES[((i - 1) % #SHARD_TEXTURES) + 1])
        burst.shards[i] = {
            tex = tex,
            x = 0, y = 0,
            vx = 0, vy = 0,
            rot = 0, vrot = 0,
            size = 10,
        }
    end

    burst:Hide()
    return burst
end

function NS:SpawnBarShatterEffect(cx, cy, barW, barH, r, g, b, isPreview)
    if not self.db or not self.db.deathShatter then
        return
    end
    if not cx or not cy or not barW or barW < 10 then
        return
    end

    local burst = GetOrCreateShatterBurst()
    burst:SetFrameStrata(isPreview and "TOOLTIP" or "HIGH")
    burst.elapsed = 0
    burst.duration = SHATTER_DURATION
    burst.barW = barW
    burst.barH = math.max(8, barH or 12)

    burst:ClearAllPoints()
    burst:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx, cy)
    burst:SetSize(barW + 120, burst.barH + 140)

    burst.flash:SetSize(barW + 8, burst.barH + 6)
    burst.flash:SetColorTexture(1.0, 0.95, 0.78, 0.95)
    burst.flash:Show()

    local cr, cg, cb = r or 0.95, g or 0.20, b or 0.18
    for i = 1, SHARD_COUNT do
        local s = burst.shards[i]
        local frac = ((i - 0.5) / SHARD_COUNT) - 0.5 -- -0.5 .. +0.5 along the bar
        s.x = frac * barW
        s.y = (math.random() - 0.5) * (burst.barH * 0.6)
        -- Fan outward horizontally from bar center + burst upward with random spread
        s.vx = (frac * 175) + (math.random() - 0.5) * 95
        s.vy = 65 + math.random() * 115
        s.rot = math.random() * 6.28
        s.vrot = (math.random() - 0.5) * 14.0
        s.size = math.max(7, math.min(18, (burst.barH * 0.72) + math.random() * 5))

        s.tex:SetSize(s.size, s.size)
        -- Slight per-shard brightness variance so pieces pop like shattered glass
        local tint = 0.85 + math.random() * 0.30
        s.tex:SetVertexColor(math.min(1, cr * tint), math.min(1, cg * tint), math.min(1, cb * tint), 1.0)
        pcall(s.tex.SetRotation, s.tex, s.rot)
        s.tex:ClearAllPoints()
        s.tex:SetPoint("CENTER", burst, "CENTER", s.x, s.y)
        s.tex:Show()
    end

    burst:Show()
    table.insert(activeShatterBursts, burst)
end

local function CaptureBarScreenRect(ov)
    if not ov or not ov.healthBar or IsObjForbidden(ov.healthBar) then
        return nil
    end
    local okC, bx, by = pcall(ov.healthBar.GetCenter, ov.healthBar)
    local okW, bw = pcall(ov.healthBar.GetWidth, ov.healthBar)
    local okH, bh = pcall(ov.healthBar.GetHeight, ov.healthBar)
    local okS, bScale = pcall(ov.healthBar.GetEffectiveScale, ov.healthBar)
    local uiScale = UIParent and UIParent:GetEffectiveScale() or 1

    bx = okC and SafeNumber(bx) or nil
    by = okC and SafeNumber(by) or nil
    bw = okW and SafeNumber(bw) or nil
    bh = okH and SafeNumber(bh) or nil
    bScale = okS and SafeNumber(bScale) or uiScale

    if bx and by and bw and bh and bw > 8 and uiScale > 0 then
        local ratio = bScale / uiScale
        ov.lastScreenX = bx * ratio
        ov.lastScreenY = by * ratio
        ov.lastBarW = bw * ratio
        ov.lastBarH = bh * ratio
        return ov.lastScreenX, ov.lastScreenY, ov.lastBarW, ov.lastBarH
    end
    return ov.lastScreenX, ov.lastScreenY, ov.lastBarW, ov.lastBarH
end

function NS:TriggerDeathShatterForOverlay(ov)
    if not ov or ov.deathShattered or not self.db or not self.db.deathShatter then
        return
    end
    ov.deathShattered = true
    local cx, cy, bw, bh = CaptureBarScreenRect(ov)
    if cx and cy and bw then
        self:SpawnBarShatterEffect(cx, cy, bw, bh, ov.lastColorR, ov.lastColorG, ov.lastColorB)
    end
end

local function GetVisualFillRatio(ov)
    if not ov or not ov.healthBar or IsObjForbidden(ov.healthBar) then
        return nil
    end
    local okW, barW = pcall(ov.healthBar.GetWidth, ov.healthBar)
    barW = okW and SafeNumber(barW) or nil
    if not barW or barW <= 4 then
        return nil
    end
    if ov.fillTex and not IsObjForbidden(ov.fillTex) then
        local okFW, fillW = pcall(ov.fillTex.GetWidth, ov.fillTex)
        fillW = okFW and SafeNumber(fillW) or nil
        if fillW then
            return math.max(0, math.min(1, fillW / barW))
        end
    end
    return nil
end

local function ShouldShowWave(ov)
    if not NS.db or not NS.db.liquidWave then
        return false
    end
    if ov.wasAlive == false and ov.deathShattered then
        return false
    end
    local ratio = ov.curRatio
    if ratio == nil then
        ratio = GetVisualFillRatio(ov)
    end
    if ratio ~= nil then
        if ratio <= 0.005 then
            return false
        end
        if (NS.db.hideWaveAtFull ~= false) and ratio >= 0.992 then
            return false
        end
        return true
    end
    -- Fallback when both UnitHealth and fillTex width are restricted: hide out of combat, show in combat
    if NS.db.hideWaveAtFull ~= false and ov.unit and not IsSecret(ov.unit) then
        local okC, inCombat = pcall(UnitAffectingCombat, ov.unit)
        if okC and not SafeBool(inCombat) then
            return false
        end
    end
    return true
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
    ov.lastColorR, ov.lastColorG, ov.lastColorB = wr, wg, wb
    ov.trailBar:SetColorTexture(tr, tg, tb, 0.58)
    ApplyWaveAnchor(ov)

    -- Check death transition for Death-Shatter explosion!
    local okDead, isDead = pcall(UnitIsDeadOrGhost, unit)
    local deadNow = (okDead and SafeBool(isDead)) or (hp ~= nil and hp <= 0)
    if deadNow then
        if ov.wasAlive and not ov.deathShattered then
            self:TriggerDeathShatterForOverlay(ov)
        end
        ov.wasAlive = false
    else
        ov.wasAlive = true
        ov.deathShattered = false
        CaptureBarScreenRect(ov)
    end

    if ShouldShowWave(ov) and not deadNow then
        ov.waveTex:SetVertexColor(wr, wg, wb, 0.95)
        ov.waveTex:Show()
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
    ov.attachSeq = (ov.attachSeq or 0) + 1
    ov.unit = unit
    ov.curRatio = nil
    ov.lastVisualRatio = nil
    ov.trailRatio = nil
    ov.trailHold = 0
    ov.shakeTime = 0
    ov.wasAlive = false
    ov.deathShattered = false
    ov.lastScreenX, ov.lastScreenY, ov.lastBarW, ov.lastBarH = nil, nil, nil, nil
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
        -- Catch mobs that died in the exact frame Blizzard removed their nameplate
        if ov.wasAlive and not ov.deathShattered then
            local okDead, isDead = pcall(UnitIsDeadOrGhost, unit)
            local okHp, rawHp = pcall(UnitHealth, unit)
            local hpVal = okHp and SafeNumber(rawHp) or nil
            if (okDead and SafeBool(isDead)) or (hpVal ~= nil and hpVal <= 0) then
                self:TriggerDeathShatterForOverlay(ov)
            end
        end
        ov.unit = nil
        ov.shakeTime = 0
        ov.wasAlive = false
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

function NS:GetAnchorForUnit(unit)
    if not unit or IsSecret(unit) then
        return nil
    end

    -- 1. Direct active overlay match (e.g. "nameplate1", "nameplate2")
    local ov = activeOverlays[unit]
    if ov and ov:IsShown() and not IsObjForbidden(ov) then
        return ov
    end

    -- 2. For "target", match against our active nameplate overlays first (works reliably in WoW 12.0+/Forever!)
    if unit == "target" then
        for npUnit, npOv in pairs(activeOverlays) do
            if npOv and npOv:IsShown() and not IsObjForbidden(npOv) then
                local okSame, same = pcall(UnitIsUnit, npUnit, "target")
                if okSame and SafeBool(same) then
                    return npOv
                end
            end
        end
    end

    -- 3. Fallback via Blizzard's C_NamePlate API (non-forbidden only)
    if C_NamePlate and C_NamePlate.GetNamePlateForUnit then
        local okP, np = pcall(C_NamePlate.GetNamePlateForUnit, unit, false)
        if okP and not IsObjForbidden(np) then
            local hb = FindBlizzardHealthBar(np)
            if hb and plateOverlays[hb] and not IsObjForbidden(plateOverlays[hb]) then
                return plateOverlays[hb]
            end
            if hb then
                return hb
            end
            if np.UnitFrame and not IsObjForbidden(np.UnitFrame) then
                return np.UnitFrame
            end
            return np
        end
    end

    return nil
end

-- =========================================================
-- Single Shared OnUpdate Driver (Smooth Wave, Trail & Shake)
-- =========================================================

local function TickOverlayAnimations(ov, elapsed)
    local liveRatio = ov.curRatio or GetVisualFillRatio(ov)

    -- Track trailing damage even if UnitHealth was secret by reading Blizzard's visual fill ratio
    if liveRatio ~= nil and ov.curRatio == nil then
        if ov.lastVisualRatio and liveRatio < ov.lastVisualRatio - 0.004 then
            ov.trailRatio = math.max(ov.trailRatio or ov.lastVisualRatio, ov.lastVisualRatio)
            ov.trailHold = 0.18
        elseif not ov.trailRatio or liveRatio >= ov.trailRatio then
            ov.trailRatio = liveRatio
            ov.trailHold = 0
        end
        ov.lastVisualRatio = liveRatio
    end

    -- 1. Stretched Liquid Wave Edge animation (live visibility check handles 100% -> <100% transitions even with Secret Values!)
    if ShouldShowWave(ov) then
        if not ov.waveTex:IsShown() then
            ov.waveTex:SetVertexColor(ov.lastColorR or 1, ov.lastColorG or 0.2, ov.lastColorB or 0.2, 0.95)
            ov.waveTex:Show()
        end
        ov.waveClock = (ov.waveClock or 0) + elapsed
        local idx = (math.floor(ov.waveClock / 0.08) % #WAVE_FRAMES) + 1
        if ov.lastWaveIdx ~= idx then
            ov.lastWaveIdx = idx
            SetCrispTexture(ov.waveTex, WAVE_FRAMES[idx])
        end
        local desiredW = (NS.db and NS.db.waveWidth) or 32
        local baseW = desiredW
        if liveRatio and ov.healthBar then
            local fillPx = (ov.healthBar:GetWidth() or 120) * liveRatio
            baseW = math.max(10, math.min(desiredW, fillPx * 0.72))
        end
        local breathe = baseW + math.sin(ov.waveClock * 5.0) * math.min(4.0, baseW * 0.14)
        ov.waveTex:SetWidth(math.max(8, breathe))
    elseif ov.waveTex:IsShown() then
        ov.waveTex:Hide()
    end

    -- 2. Stretched Smooth Trailing Damage Bar (brief impact pause + smooth gradual drain)
    if NS.db and NS.db.liquidWave and liveRatio and ov.trailRatio and ov.trailRatio > liveRatio + 0.003 then
        if ov.trailHold and ov.trailHold > 0 then
            ov.trailHold = ov.trailHold - elapsed
        else
            local diff = ov.trailRatio - liveRatio
            local drainSpeed = math.max(0.18, diff * 1.45)
            ov.trailRatio = math.max(liveRatio, ov.trailRatio - elapsed * drainSpeed)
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

        -- Update active Death-Shatter shard bursts (physics + gravity + spin + fade)
        for i = #activeShatterBursts, 1, -1 do
            local burst = activeShatterBursts[i]
            burst.elapsed = burst.elapsed + elapsed
            if burst.elapsed >= burst.duration then
                burst:Hide()
                table.remove(activeShatterBursts, i)
                table.insert(freeShatterBursts, burst)
            else
                local t = burst.elapsed
                -- Quick white-gold shatter flash over first 0.14s
                if t < 0.14 then
                    burst.flash:SetAlpha(1.0 - (t / 0.14))
                    burst.flash:Show()
                else
                    burst.flash:Hide()
                end

                local fadeAlpha = 1.0
                if t > (burst.duration - 0.28) then
                    fadeAlpha = math.max(0, (burst.duration - t) / 0.28)
                end

                for _, s in ipairs(burst.shards) do
                    s.vy = s.vy - (460.0 * elapsed)
                    s.x = s.x + (s.vx * elapsed)
                    s.y = s.y + (s.vy * elapsed)
                    s.rot = s.rot + (s.vrot * elapsed)

                    s.tex:ClearAllPoints()
                    s.tex:SetPoint("CENTER", burst, "CENTER", s.x, s.y)
                    pcall(s.tex.SetRotation, s.tex, s.rot)
                    s.tex:SetAlpha(fadeAlpha)
                end
            end
        end
    end)

    self.npFrame = f
end
