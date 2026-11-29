local _, NS = ...

local IsSecret = NS.IsSecret
local SafeBool = NS.SafeBool
local SafeString = NS.SafeString
local SafeNumber = NS.SafeNumber

-- =========================================================
-- Satisfying Floating Combat Text Engine (WoW Forever 16001)
-- Driven by UNIT_COMBAT (zero CLEU taint, 100% Secret-Safe!)
-- =========================================================

local CRIT_BURST_TEX = NS.MEDIA_PATH .. "crit_burst.tga"
local CRIT_SOUND_ID = (SOUNDKIT and SOUNDKIT.IG_QUEST_LIST_COMPLETE) or 878

-- Vivid Spell-School Colors (Normal + Extra-Radiant Crit Tint)
local SCHOOL_COLORS = {
    [1]  = { 1.00, 0.96, 0.84 }, -- Physical (Warm Ivory)
    [2]  = { 1.00, 0.90, 0.36 }, -- Holy (Radiant Gold)
    [4]  = { 1.00, 0.44, 0.14 }, -- Fire (Blazing Orange-Red)
    [8]  = { 0.34, 1.00, 0.46 }, -- Nature (Emerald)
    [16] = { 0.38, 0.88, 1.00 }, -- Frost (Electric Ice)
    [32] = { 0.78, 0.44, 1.00 }, -- Shadow (Neon Violet)
    [64] = { 1.00, 0.48, 0.92 }, -- Arcane (Bright Magenta)
}

local MISS_LABELS = {
    DODGE   = "Ausgewichen",
    PARRY   = "Pariert",
    BLOCK   = "Geblockt",
    MISS    = "Verfehlt",
    IMMUNE  = "Immun",
    RESIST  = "Widerstanden",
    ABSORB  = "Absorbiert",
    EVADE   = "Entkommen",
    DEFLECT = "Abgelenkt",
    REFLECT = "Reflektiert",
}

local function ResolveSchoolColor(schoolMask, isHeal, isCrit)
    if isHeal then
        if isCrit then
            return 0.45, 1.00, 0.62
        end
        return 0.28, 0.94, 0.45
    end
    local mask = SafeNumber(schoolMask) or 1
    -- Match highest/primary elemental school bit first
    local base = SCHOOL_COLORS[1]
    if mask >= 64 and bit and bit.band(mask, 64) > 0 then
        base = SCHOOL_COLORS[64]
    elseif mask >= 32 and bit and bit.band(mask, 32) > 0 then
        base = SCHOOL_COLORS[32]
    elseif mask >= 16 and bit and bit.band(mask, 16) > 0 then
        base = SCHOOL_COLORS[16]
    elseif mask >= 8 and bit and bit.band(mask, 8) > 0 then
        base = SCHOOL_COLORS[8]
    elseif mask >= 4 and bit and bit.band(mask, 4) > 0 then
        base = SCHOOL_COLORS[4]
    elseif mask >= 2 and bit and bit.band(mask, 2) > 0 then
        base = SCHOOL_COLORS[2]
    elseif SCHOOL_COLORS[mask] then
        base = SCHOOL_COLORS[mask]
    end

    if isCrit then
        -- Crits pop in fiery molten gold blended with the spell school
        return math.min(1.0, base[1] * 0.55 + 0.48),
               math.min(1.0, base[2] * 0.45 + 0.42),
               math.min(1.0, base[3] * 0.30 + 0.08)
    end
    return base[1], base[2], base[3]
end

local function GetActiveFontPath()
    local key = (NS.db and NS.db.fctFont) or "SKURRI"
    if NS.FCT_FONTS then
        for _, item in ipairs(NS.FCT_FONTS) do
            if item.key == key then
                return item.path
            end
        end
    end
    return "Fonts\\skurri.ttf"
end

-- =========================================================
-- Pooled Floating Number Objects (Zero GC Churn!)
-- =========================================================

local activePopups = {}
local freePopups = {}
local sideFlip = 1
local lastTargetStamp = 0

local function AcquirePopup()
    local p = table.remove(freePopups)
    if p then
        return p
    end

    p = CreateFrame("Frame", nil, UIParent)
    p:SetFrameStrata("HIGH")
    p:SetFrameLevel(30)
    p:EnableMouse(false)
    p:SetSize(160, 64)

    -- Starburst impact halo behind Crits
    local burst = p:CreateTexture(nil, "ARTWORK", nil, 1)
    burst:SetPoint("CENTER", p, "CENTER", 0, 0)
    burst:SetSize(74, 74)
    burst:SetBlendMode("ADD")
    pcall(burst.SetTexture, burst, CRIT_BURST_TEX, "CLAMP", "CLAMP", "LINEAR")
    burst:Hide()
    p.burst = burst

    -- Crisp heavy combat text with THICKOUTLINE + drop shadow
    local fs = p:CreateFontString(nil, "OVERLAY")
    fs:SetPoint("CENTER", p, "CENTER", 0, 0)
    fs:SetFont("Fonts\\skurri.ttf", 22, "THICKOUTLINE")
    fs:SetShadowColor(0, 0, 0, 0.92)
    fs:SetShadowOffset(2, -2)
    p.text = fs

    p:Hide()
    return p
end

function NS:ApplyBlizzardFCTCVar()
    if not self.db or not SetCVar then
        return
    end
    -- Only toggle Blizzard's default floating damage text cleanly outside combat lockdown
    if InCombatLockdown and InCombatLockdown() then
        return
    end
    if self.db.fctEnabled and self.db.fctHideBlizzard then
        pcall(SetCVar, "floatingCombatTextCombatDamage", "0")
    else
        pcall(SetCVar, "floatingCombatTextCombatDamage", "1")
    end
end

function NS:SpawnCombatNumber(cx, cy, rawAmount, isCrit, isHeal, schoolMask, labelOverride)
    if not self.db or not self.db.fctEnabled then
        return
    end
    if not cx or not cy then
        return
    end

    local p = AcquirePopup()
    local fontPath = GetActiveFontPath()
    local userScale = math.max(0.65, math.min(2.0, self.db.fctScale or 1.0))

    local baseSize = isCrit and 31 or 20
    if labelOverride then
        baseSize = 15
    end

    -- Format text safely (supports both normal numbers and Secret Values!)
    local num = SafeNumber(rawAmount)
    if labelOverride then
        p.text:SetText(labelOverride)
    elseif num then
        -- Slightly boost big hits even further for extra punch!
        if not isCrit and num >= 1000 then
            baseSize = baseSize + 2
        elseif isCrit and num >= 1500 then
            baseSize = baseSize + 4
        end
        local formatted = self:FormatNumber(num)
        if isCrit then
            p.text:SetText(formatted .. "!")
        elseif isHeal then
            p.text:SetText("+" .. formatted)
        else
            p.text:SetText(formatted)
        end
    elseif rawAmount ~= nil then
        local fmt = isCrit and "%s!" or (isHeal and "+%s" or "%s")
        local ok = pcall(p.text.SetFormattedText, p.text, fmt, rawAmount)
        if not ok then
            table.insert(freePopups, p)
            return
        end
    else
        table.insert(freePopups, p)
        return
    end

    local finalFontSize = math.max(11, math.min(54, math.floor(baseSize * userScale + 0.5)))
    p.text:SetFont(fontPath, finalFontSize, "THICKOUTLINE")

    local r, g, b
    if labelOverride then
        r, g, b = 0.78, 0.82, 0.88
    else
        r, g, b = ResolveSchoolColor(schoolMask, isHeal, isCrit)
    end
    p.text:SetTextColor(r, g, b, 1.0)

    -- Starburst halo for Crits!
    if isCrit and self.db.fctCritGlow then
        local burstSize = math.floor(finalFontSize * 2.55)
        p.burst:SetSize(burstSize, burstSize)
        p.burst:SetVertexColor(1.0, 0.78, 0.22, 0.95)
        p.burst:Show()
    else
        p.burst:Hide()
    end

    -- Optional crisp Crit audio punch
    if isCrit and self.db.fctCritSound then
        pcall(PlaySound, CRIT_SOUND_ID, "SFX")
    end

    -- Alternate left/right launch direction so rapid hits fan out cleanly without overlapping!
    sideFlip = -sideFlip
    local style = self.db.fctStyle or "FOUNTAIN"

    p.elapsed = 0
    p.isCrit = isCrit
    p.style = style
    p.baseX = cx + (math.random(-14, 14))
    p.baseY = cy + (isCrit and 20 or 10)
    p.x = 0
    p.y = 0

    if style == "RISING" then
        p.duration = isCrit and 1.25 or 0.95
        p.vx = sideFlip * (isCrit and 10 or (18 + math.random(0, 14)))
        p.vy = isCrit and 82 or 68
        p.gravity = 0
    elseif style == "EXPLODE" then
        p.duration = isCrit and 1.15 or 0.88
        local ang = math.rad(isCrit and (80 + math.random(-22, 22)) or (90 + sideFlip * math.random(25, 65)))
        local spd = isCrit and 145 or (105 + math.random(0, 40))
        p.vx = math.cos(ang) * spd
        p.vy = math.sin(ang) * spd
        p.gravity = 210
    else
        -- FOUNTAIN (Diablo / Lost Ark arc — Crits soar higher & linger!)
        p.duration = isCrit and 1.32 or 1.02
        if isCrit then
            p.vx = sideFlip * (24 + math.random(0, 18))
            p.vy = 150 + math.random(0, 22)
            p.gravity = 245
        else
            p.vx = sideFlip * (46 + math.random(0, 32))
            p.vy = 115 + math.random(0, 26)
            p.gravity = 275
        end
    end

    local initScale = 0.55
    p:SetFrameLevel(isCrit and 45 or 30)
    p:SetScale(initScale)
    p:SetAlpha(1.0)
    p:ClearAllPoints()
    p:SetPoint("CENTER", UIParent, "BOTTOMLEFT", p.baseX / initScale, p.baseY / initScale)
    p:Show()
    table.insert(activePopups, p)
end

-- =========================================================
-- Resolve Spawn Position on Enemy Nameplate (or Screen Fallback)
-- =========================================================

local function GetUnitSpawnPosition(unit)
    local uiScale = (UIParent and UIParent:GetEffectiveScale()) or 1
    if unit and not IsSecret(unit) and C_NamePlate and C_NamePlate.GetNamePlateForUnit then
        local okP, np = pcall(C_NamePlate.GetNamePlateForUnit, unit, false)
        if okP and np and (not np.IsForbidden or not np:IsForbidden()) then
            local okC, bx, by = pcall(np.GetCenter, np)
            local okS, bScale = pcall(np.GetEffectiveScale, np)
            bx = okC and SafeNumber(bx) or nil
            by = okC and SafeNumber(by) or nil
            bScale = okS and SafeNumber(bScale) or uiScale
            if bx and by and uiScale > 0 then
                local r = bScale / uiScale
                return bx * r, (by * r) + 14
            end
        end
    end
    -- Fallback slightly above screen center (e.g. huge boss whose nameplate is off-top)
    local sw = (UIParent and UIParent:GetWidth()) or 1280
    local sh = (UIParent and UIParent:GetHeight()) or 720
    return sw * 0.5, sh * 0.58
end

-- =========================================================
-- Event Listener & Smooth Spring-Pop Physics Loop
-- =========================================================

function NS:InitCombatText()
    if self.fctFrame then
        return
    end

    local f = CreateFrame("Frame")
    f:RegisterEvent("UNIT_COMBAT")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:RegisterEvent("PLAYER_REGEN_ENABLED")

    f:SetScript("OnEvent", function(_, event, unit, action, flagText, amount, schoolMask)
        if event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_REGEN_ENABLED" then
            NS:ApplyBlizzardFCTCVar()
            return
        end

        if event ~= "UNIT_COMBAT" or not NS.db or not NS.db.fctEnabled then
            return
        end
        if not unit or IsSecret(unit) then
            return
        end

        -- Focus on outgoing damage/actions on enemy targets & enemy nameplates (ignore self-damage spam on player)
        if unit == "player" then
            return
        end
        -- Avoid duplicate popup when both "target" and "nameplateN" fire for the exact same unit
        if unit ~= "target" then
            local okSame, sameAsTarget = pcall(UnitIsUnit, unit, "target")
            if okSame and SafeBool(sameAsTarget) then
                return
            end
            if not string.find(unit, "^nameplate") then
                return
            end
        else
            -- Tiny timestamp guard
            lastTargetStamp = GetTime()
        end

        local okEnemy, isEnemy = pcall(UnitIsEnemy, "player", unit)
        local okAttack, canAttack = pcall(UnitCanAttack, "player", unit)
        if not ((okEnemy and SafeBool(isEnemy)) or (okAttack and SafeBool(canAttack))) then
            return
        end

        local act = SafeString(action)
        local flag = SafeString(flagText) or ""
        if not act then
            return
        end

        local cx, cy = GetUnitSpawnPosition(unit)
        if act == "WOUND" then
            local isCrit = string.find(string.upper(flag), "CRIT", 1, true) ~= nil
            NS:SpawnCombatNumber(cx, cy, amount, isCrit, false, schoolMask, nil)
        elseif MISS_LABELS[act] then
            NS:SpawnCombatNumber(cx, cy, nil, false, false, 1, MISS_LABELS[act])
        end
    end)

    f:SetScript("OnUpdate", function(_, elapsed)
        for i = #activePopups, 1, -1 do
            local p = activePopups[i]
            p.elapsed = p.elapsed + elapsed
            if p.elapsed >= p.duration then
                p:Hide()
                p.burst:Hide()
                table.remove(activePopups, i)
                table.insert(freePopups, p)
            else
                local t = p.elapsed
                local dur = p.duration

                -- 1. Juicy Spring-Pop Overshoot Scale ("Punch-In" game feel!)
                local scale = 1.0
                if p.isCrit then
                    if t < 0.08 then
                        -- Explosive snap from 0.55 -> 1.85
                        scale = 0.55 + (t / 0.08) * 1.30
                    elseif t < 0.19 then
                        -- Elastic settle from 1.85 -> 1.18
                        scale = 1.85 - ((t - 0.08) / 0.11) * 0.67
                    elseif t < 0.28 then
                        -- Micro rebound 1.18 -> 1.24
                        scale = 1.18 + ((t - 0.19) / 0.09) * 0.06
                    else
                        -- Hold big & proud, gently settle to 1.08 at exit
                        scale = 1.24 - ((t - 0.28) / (dur - 0.28)) * 0.16
                    end
                else
                    if t < 0.07 then
                        scale = 0.60 + (t / 0.07) * 0.62
                    elseif t < 0.16 then
                        scale = 1.22 - ((t - 0.07) / 0.09) * 0.22
                    else
                        scale = 1.00 - ((t - 0.16) / (dur - 0.16)) * 0.08
                    end
                end
                local s = math.max(0.1, scale)
                p:SetScale(s)

                -- 2. Starburst halo spin & quick radiant fade behind Crits
                if p.isCrit and p.burst:IsShown() then
                    if t < 0.34 then
                        local bProg = t / 0.34
                        p.burst:SetAlpha((1.0 - bProg) * 0.92)
                        pcall(p.burst.SetRotation, p.burst, t * 2.6)
                    else
                        p.burst:Hide()
                    end
                end

                -- 3. Motion physics (Crits slow down near apex to linger visibly!)
                local timeScale = (p.isCrit and t > 0.22 and t < 0.62) and 0.28 or 1.0
                local dt = elapsed * timeScale
                p.vy = p.vy - (p.gravity * dt)
                p.x = p.x + (p.vx * dt)
                p.y = p.y + (p.vy * dt)

                -- Subtle micro-jitter on Crit impact during first 0.13s
                local jx, jy = 0, 0
                if p.isCrit and t < 0.13 then
                    local jAmp = (1.0 - t / 0.13) * 3.5
                    jx = math.sin(t * 95.0) * jAmp
                    jy = math.cos(t * 80.0) * jAmp
                end

                -- 4. Smooth fade-out in final 32% of lifetime
                local fadeStart = dur * 0.68
                if t > fadeStart then
                    p:SetAlpha(math.max(0, 1.0 - ((t - fadeStart) / (dur - fadeStart))))
                else
                    p:SetAlpha(1.0)
                end

                p:ClearAllPoints()
                p:SetPoint("CENTER", UIParent, "BOTTOMLEFT", (p.baseX + p.x + jx) / s, (p.baseY + p.y + jy) / s)
            end
        end
    end)

    self.fctFrame = f
    self:ApplyBlizzardFCTCVar()
end
