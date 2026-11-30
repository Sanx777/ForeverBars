local _, NS = ...

local IsSecret = NS.IsSecret
local SafeBool = NS.SafeBool
local SafeString = NS.SafeString
local SafeNumber = NS.SafeNumber

-- =========================================================
-- Satisfying Floating Combat Text Engine (WoW Forever 16001)
-- Multi-layer 3D extruded arcade typography + custom OFL fonts!
-- =========================================================

local CRIT_BURST_TEX = NS.MEDIA_PATH .. "crit_burst.tga"
local CRIT_SOUND_ID = (SOUNDKIT and SOUNDKIT.IG_QUEST_LIST_COMPLETE) or 878

-- Universal Element & Damage-Type Palette (class-agnostic!)
-- Physical Auto-Attack: Crisp White
-- Physical Skill:       Custom Skill Color (Default: Gold-Yellow)
-- Physical Bleed DoT:   Soft Reddish-White (#FFAEAE)
-- Poison / Nature:      Vibrant Green (#3BE85A)
-- Magic (Frost/Arcane): Vivid Blue (#38B6FF / #5E9BFF)
-- Shadow / Warlock DoT: Neon Purple (#B95CFF)
-- Fire:                 Blazing Orange (#FF6B1A)
-- Holy:                 Radiant Pale-Gold (#FFF07A)
local SCHOOL_COLORS = {
    [1]  = { 0.95, 0.96, 0.98 }, -- Physical Auto-Attack (Crisp White)
    [2]  = { 1.00, 0.94, 0.48 }, -- Holy (Radiant Pale-Gold)
    [4]  = { 1.00, 0.44, 0.12 }, -- Fire (Blazing Orange)
    [8]  = { 0.24, 0.94, 0.38 }, -- Poison / Nature (Vibrant Green)
    [16] = { 0.24, 0.74, 1.00 }, -- Frost Magic (Bright Ice-Blue)
    [32] = { 0.74, 0.36, 1.00 }, -- Shadow / Warlock & Priest DoTs (Neon Purple)
    [64] = { 0.42, 0.66, 1.00 }, -- Arcane Magic (Sapphire Blue)
}

local BLEED_COLOR = { 1.00, 0.70, 0.70 } -- Leicht rötlich-weiß für physische Blutungs-DoTs

-- Known Bleed Debuff Keywords (DE + EN) for Physical DoT color detection
local BLEED_KEYWORDS = {
    "blutung", "rupture",
    "erdrosseln", "garrote",
    "verwunden", "rend",
    "tiefe wunden", "deep wounds",
    "krallenhieb", "rake",
    "zerfetzen", "rip",
    "anspringen", "pounce",
    "zerfleischen", "lacerate",
    "blutende", "bleed",
}

local function UnitHasBleedDebuff(unit)
    if not unit or IsSecret(unit) then
        return false
    end
    if C_Secrets and C_Secrets.ShouldAurasBeSecret then
        local ok, secret = pcall(C_Secrets.ShouldAurasBeSecret)
        if ok and SafeBool(secret) then
            return false
        end
    end
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        for i = 1, 40 do
            local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HARMFUL")
            if not ok or not aura or IsSecret(aura) then
                break
            end
            local name = SafeString(aura.name)
            if name then
                local low = string.lower(name)
                for _, kw in ipairs(BLEED_KEYWORDS) do
                    if string.find(low, kw, 1, true) then
                        return true
                    end
                end
            end
        end
    end
    return false
end

local function GetConfiguredSkillRGB()
    local key = (NS.db and NS.db.fctSkillColor) or "GOLD"
    if NS.FCT_SKILL_COLORS then
        for _, item in ipairs(NS.FCT_SKILL_COLORS) do
            if item.key == key and item.rgb then
                return item.rgb[1], item.rgb[2], item.rgb[3]
            end
        end
    end
    return 1.00, 0.84, 0.20
end

local MISS_LABELS = {
    DODGE   = "AUSGEWICHEN",
    PARRY   = "PARIERT",
    BLOCK   = "GEBLOCKT",
    MISS    = "VERFEHLT",
    IMMUNE  = "IMMUN",
    RESIST  = "WIDERSTAND",
    ABSORB  = "ABSORBIERT",
    EVADE   = "ENTKOMMEN",
    DEFLECT = "ABGELENKT",
    REFLECT = "REFLEKTIERT",
}

-- hitKind: "AUTO" | "SKILL" | "BLEED" | nil
local function ResolveSchoolColor(schoolMask, isHeal, isCrit, hitKind)
    if isHeal then
        if isCrit then
            return 0.48, 1.00, 0.65
        end
        return 0.28, 0.94, 0.45
    end
    local mask = SafeNumber(schoolMask) or 1

    -- Physical hit differentiation: Bleed DoT vs Physical Skill vs Auto-Attack
    if mask == 1 then
        if hitKind == "BLEED" then
            if isCrit then
                return 1.00, 0.78, 0.74
            end
            return BLEED_COLOR[1], BLEED_COLOR[2], BLEED_COLOR[3]
        elseif hitKind == "SKILL" then
            local sr, sg, sb = GetConfiguredSkillRGB()
            if isCrit then
                return math.min(1.0, sr * 0.65 + 0.40),
                       math.min(1.0, sg * 0.65 + 0.36),
                       math.min(1.0, sb * 0.45 + 0.14)
            end
            return sr, sg, sb
        else
            -- Normal physical Auto-Attack: Crisp White (bright gold-white on Crit)
            if isCrit then
                return 1.00, 0.96, 0.72
            end
            return SCHOOL_COLORS[1][1], SCHOOL_COLORS[1][2], SCHOOL_COLORS[1][3]
        end
    end

    -- Elemental / Magic Schools (100% deterministic via schoolMask!)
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
        return math.min(1.0, base[1] * 0.62 + 0.38),
               math.min(1.0, base[2] * 0.58 + 0.36),
               math.min(1.0, base[3] * 0.52 + 0.24)
    end
    return base[1], base[2], base[3]
end

local function GetActiveFontPath()
    local key = (NS.db and NS.db.fctFont) or "RUSSO"
    if NS.FCT_FONTS then
        for _, item in ipairs(NS.FCT_FONTS) do
            if item.key == key then
                return item.path
            end
        end
    end
    return NS.MEDIA_PATH .. "Fonts\\RussoOne.ttf"
end

local function SafeSetFont(fs, path, size, flags)
    local ok = fs:SetFont(path, size, flags)
    if not ok then
        fs:SetFont("Fonts\\ARIALN.TTF", size, flags)
    end
end

-- =========================================================
-- Pooled Multi-Layer Arcade Floating Number Objects
-- =========================================================

local activePopups = {}
local freePopups = {}
local sideFlip = 1

local function AcquirePopup()
    local p = table.remove(freePopups)
    if p then
        return p
    end

    p = CreateFrame("Frame", nil, UIParent)
    p:SetFrameStrata("HIGH")
    p:SetFrameLevel(30)
    p:EnableMouse(false)
    p:SetSize(420, 180)

    -- Layer 1: Radiant Starburst / Soft Glow behind the number
    local burst = p:CreateTexture(nil, "ARTWORK", nil, 1)
    burst:SetPoint("CENTER", p, "CENTER", 0, 0)
    burst:SetSize(84, 84)
    burst:SetBlendMode("ADD")
    pcall(burst.SetTexture, burst, CRIT_BURST_TEX, "CLAMP", "CLAMP", "LINEAR")
    burst:Hide()
    p.burst = burst

    -- Layer 2: Hard 3D Extruded Drop-Shadow FontString (arcade depth!)
    local shadow = p:CreateFontString(nil, "ARTWORK", nil, 3)
    shadow:SetPoint("CENTER", p, "CENTER", 3, -3)
    SafeSetFont(shadow, "Fonts\\ARIALN.TTF", 24, "THICKOUTLINE")
    shadow:SetTextColor(0.03, 0.02, 0.05, 0.92)
    p.shadowText = shadow

    -- Layer 3: Main Crisp Foreground Number
    local fs = p:CreateFontString(nil, "OVERLAY", nil, 5)
    fs:SetPoint("CENTER", p, "CENTER", 0, 0)
    SafeSetFont(fs, "Fonts\\ARIALN.TTF", 24, "THICKOUTLINE")
    p.text = fs

    -- Layer 4: Punchy "CRIT" Mini-Header floating right above Crit numbers
    local critTag = p:CreateFontString(nil, "OVERLAY", nil, 6)
    critTag:SetPoint("BOTTOM", fs, "TOP", 0, -2)
    SafeSetFont(critTag, "Fonts\\ARIALN.TTF", 12, "THICKOUTLINE")
    critTag:SetTextColor(1.00, 0.30, 0.16, 1.0)
    critTag:SetText("CRIT!")
    critTag:Hide()
    p.critTag = critTag

    p:Hide()
    return p
end

local BLIZZ_FCT_DAMAGE_CVARS = {
    "floatingCombatTextCombatDamage_v2",
    "floatingCombatTextCombatLogPeriodicSpells_v2",
    "floatingCombatTextPetMeleeDamage_v2",
    "floatingCombatTextPetSpellDamage_v2",
    "floatingCombatTextCombatDamage",
    "floatingCombatTextCombatLogPeriodicSpells",
    "floatingCombatTextPetMeleeDamage",
    "floatingCombatTextPetSpellDamage",
}

function NS:ApplyBlizzardFCTCVar()
    if not self.db then
        return
    end
    if InCombatLockdown and InCombatLockdown() then
        return
    end
    local val = (self.db.fctEnabled and self.db.fctHideBlizzard) and "0" or "1"
    local setter = (C_CVar and C_CVar.SetCVar) or SetCVar
    if not setter then
        return
    end
    for _, cvar in ipairs(BLIZZ_FCT_DAMAGE_CVARS) do
        pcall(setter, cvar, val)
    end
end

function NS:SpawnCombatNumber(cx, cy, rawAmount, isCrit, isHeal, schoolMask, labelOverride, hitKind)
    if not self.db or not self.db.fctEnabled then
        return
    end
    if not cx or not cy then
        return
    end

    local p = AcquirePopup()
    local fontPath = GetActiveFontPath()
    local userScale = math.max(0.60, math.min(4.0, self.db.fctScale or 1.1))

    local isAuto = (hitKind == "AUTO")
    local isBleed = (hitKind == "BLEED")
    local baseSize = isCrit and 36 or 23
    if isAuto and not isCrit and self.db.fctDimAutoAttacks ~= false then
        baseSize = 18 -- Subtle smaller size for white auto-attacks so Skills really POP!
    elseif isBleed and not isCrit then
        baseSize = 19
    end
    if labelOverride then
        baseSize = 15
    end

    local num = SafeNumber(rawAmount)
    local displayText = nil
    if labelOverride then
        displayText = labelOverride
    elseif num then
        if not isCrit and num >= 1000 then
            baseSize = baseSize + 2
        elseif isCrit and num >= 1500 then
            baseSize = baseSize + 5
        end
        local formatted = self:FormatNumber(num)
        if isCrit then
            displayText = formatted .. "!"
        elseif isHeal then
            displayText = "+" .. formatted
        else
            displayText = formatted
        end
    end

    local desiredPx = math.max(11, math.floor(baseSize * userScale + 0.5))
    -- Rasterize natively up to 72px for razor-sharp FreeType glyphs, then multiply frame scale smoothly beyond 72px!
    local finalFontSize = math.min(72, desiredPx)
    p.sizeMult = desiredPx / finalFontSize

    SafeSetFont(p.text, fontPath, finalFontSize, "THICKOUTLINE")
    SafeSetFont(p.shadowText, fontPath, finalFontSize, "THICKOUTLINE")

    -- Extra-deep 3D extrusion offset on Crits
    local shOff = isCrit and 4 or 3
    p.shadowText:ClearAllPoints()
    p.shadowText:SetPoint("CENTER", p, "CENTER", shOff, -shOff)

    if displayText then
        p.text:SetText(displayText)
        p.shadowText:SetText(displayText)
    elseif rawAmount ~= nil then
        local fmt = isCrit and "%s!" or (isHeal and "+%s" or "%s")
        local ok1 = pcall(p.text.SetFormattedText, p.text, fmt, rawAmount)
        pcall(p.shadowText.SetFormattedText, p.shadowText, fmt, rawAmount)
        if not ok1 then
            table.insert(freePopups, p)
            return
        end
    else
        table.insert(freePopups, p)
        return
    end

    local r, g, b
    if labelOverride then
        r, g, b = 0.78, 0.82, 0.90
    else
        r, g, b = ResolveSchoolColor(schoolMask, isHeal, isCrit, hitKind)
    end
    p.text:SetTextColor(r, g, b, 1.0)

    -- "CRIT!" header tag + radiant starburst halo
    if isCrit then
        local tagSize = math.max(10, math.floor(finalFontSize * 0.38))
        SafeSetFont(p.critTag, fontPath, tagSize, "THICKOUTLINE")
        p.critTag:Show()
    else
        p.critTag:Hide()
    end

    if isCrit and self.db.fctCritGlow then
        local burstSize = math.floor(finalFontSize * 2.85)
        p.burst:SetSize(burstSize, burstSize)
        p.burst:SetVertexColor(1.0, 0.74, 0.18, 0.95)
        p.burst:Show()
    elseif not labelOverride and self.db.fctCritGlow then
        -- Subtle soft school-colored glow behind normal hits for modern arcade feel
        local glowSize = math.floor(finalFontSize * 1.75)
        p.burst:SetSize(glowSize, glowSize)
        p.burst:SetVertexColor(r, g, b, 0.34)
        p.burst:Show()
    else
        p.burst:Hide()
    end

    if isCrit and self.db.fctCritSound then
        pcall(PlaySound, CRIT_SOUND_ID, "SFX")
    end

    -- Apply manual user X & Y offsets (default shifted nicely to the RIGHT!)
    local offX = (self.db.fctOffsetX ~= nil) and self.db.fctOffsetX or 60
    local offY = (self.db.fctOffsetY ~= nil) and self.db.fctOffsetY or 18

    sideFlip = -sideFlip
    local style = self.db.fctStyle or "FOUNTAIN"

    p.elapsed = 0
    p.isCrit = isCrit
    p.style = style
    p.baseX = cx + offX
    p.baseY = cy + offY
    p.x = 0
    p.y = 0
    p.drag = 0

    if style == "RISING" then
        -- Straight vertical elevator column (zero horizontal drift, zero gravity!)
        p.duration = isCrit and 1.35 or 1.05
        p.baseX = cx + offX + (sideFlip * 14)
        p.baseY = cy + offY
        p.vx = 0
        p.vy = isCrit and 115 or 100
        p.gravity = 0
        p.drag = 0
    elseif style == "EXPLODE" then
        -- True 360-degree radial arcade burst with snappy mid-air brake!
        p.duration = isCrit and 1.25 or 0.95
        local ang = math.rad(math.random(0, 359))
        local spd = isCrit and math.random(250, 330) or math.random(190, 290)
        p.vx = math.cos(ang) * spd
        p.vy = math.sin(ang) * spd
        p.gravity = 0
        p.drag = 4.2
    elseif style == "SLIDE_RIGHT" then
        -- Catapulted sharply sideways to the right with smooth friction brake!
        p.duration = isCrit and 1.25 or 0.92
        p.baseY = cy + offY + (sideFlip * math.random(6, 22))
        p.vx = isCrit and 340 or math.random(240, 310)
        p.vy = math.random(-20, 28)
        p.gravity = 0
        p.drag = 3.6
    else
        -- FOUNTAIN: High dramatic parabolic fountain arc (shoots WAY up & falls down!)
        p.duration = isCrit and 1.38 or 1.10
        local dir = sideFlip
        if isCrit then
            p.vx = dir * math.random(60, 95)
            p.vy = math.random(240, 285)
            p.gravity = 520
        else
            p.vx = dir * math.random(85, 140)
            p.vy = math.random(205, 255)
            p.gravity = 580
        end
    end

    local initScale = 0.52 * (p.sizeMult or 1.0)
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
                return bx * r, by * r
            end
        end
    end
    local sw = (UIParent and UIParent:GetWidth()) or 1280
    local sh = (UIParent and UIParent:GetHeight()) or 720
    return sw * 0.5, sh * 0.56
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
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:RegisterEvent("PLAYER_REGEN_ENABLED")
    f:RegisterEvent("UNIT_SPELLCAST_SENT")
    f:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")

    local lastPlayerActionAt = 0
    local pendingSkillUntil = 0
    local pendingSkillTokens = 0
    local lastCombatExitAt = 0
    local inPlayerCombat = false

    local function IsPlayerEngagedWithUnit(unit)
        local now = GetTime()
        local combatNow = inPlayerCombat or SafeBool(UnitAffectingCombat and UnitAffectingCombat("player"))
        local recentCast = (now - lastPlayerActionAt) <= 2.2
        local recentCombatExit = (now - lastCombatExitAt) <= 0.65

        -- Completely suppress numbers when you are out of combat and didn't just attack/finish a mob
        if not combatNow and not recentCast and not recentCombatExit then
            return false
        end

        -- Never show damage dealt by unrelated players on mobs tapped by someone else
        local okTap, tapDenied = pcall(UnitIsTapDenied, unit)
        if okTap and SafeBool(tapDenied) then
            return false
        end

        -- Your own active target passes when you are engaged
        if unit == "target" then
            if combatNow or recentCombatExit then
                return true
            end
            -- Out of combat with a recent cast: only if mob is not fighting someone else untouched by us
            local okThreat, threat = pcall(UnitThreatSituation, "player", unit)
            if okThreat and SafeNumber(threat) ~= nil then
                return true
            end
            local okMobC, mobCombat = pcall(UnitAffectingCombat, unit)
            return (not okMobC) or (not SafeBool(mobCombat)) or recentCast
        end

        -- For non-target nameplates (AoE/cleave/DoTs), require actual player threat or mob targeting player/pet
        local okThreat, threat = pcall(UnitThreatSituation, "player", unit)
        if okThreat and SafeNumber(threat) ~= nil then
            return true
        end
        local okTgt, targetsMe = pcall(UnitIsUnit, unit .. "target", "player")
        if okTgt and SafeBool(targetsMe) then
            return true
        end
        local okPet, targetsPet = pcall(UnitIsUnit, unit .. "target", "pet")
        if okPet and SafeBool(targetsPet) then
            return true
        end
        return false
    end

    f:SetScript("OnEvent", function(_, event, unit, action, flagText, amount, schoolMask)
        if event == "PLAYER_ENTERING_WORLD" then
            inPlayerCombat = SafeBool(UnitAffectingCombat and UnitAffectingCombat("player"))
            NS:ApplyBlizzardFCTCVar()
            return
        elseif event == "PLAYER_REGEN_DISABLED" then
            inPlayerCombat = true
            return
        elseif event == "PLAYER_REGEN_ENABLED" then
            inPlayerCombat = false
            lastCombatExitAt = GetTime()
            NS:ApplyBlizzardFCTCVar()
            return
        elseif event == "UNIT_SPELLCAST_SENT" or event == "UNIT_SPELLCAST_SUCCEEDED" then
            if unit == "player" then
                local now = GetTime()
                lastPlayerActionAt = now
                if event == "UNIT_SPELLCAST_SUCCEEDED" then
                    -- Arm a 1-hit Skill-Token for physical skill detection (tight window in melee, longer for ranged shots)
                    local inMelee = false
                    if CheckInteractDistance then
                        local okD, close = pcall(CheckInteractDistance, "target", 3)
                        inMelee = okD and SafeBool(close)
                    end
                    pendingSkillUntil = now + (inMelee and 0.18 or 0.55)
                    pendingSkillTokens = 1
                end
            end
            return
        end

        if event ~= "UNIT_COMBAT" or not NS.db or not NS.db.fctEnabled then
            return
        end
        if not unit or IsSecret(unit) or unit == "player" then
            return
        end

        if unit ~= "target" then
            local okSame, sameAsTarget = pcall(UnitIsUnit, unit, "target")
            if okSame and SafeBool(sameAsTarget) then
                return
            end
            if not string.find(unit, "^nameplate") then
                return
            end
        end

        local okEnemy, isEnemy = pcall(UnitIsEnemy, "player", unit)
        local okAttack, canAttack = pcall(UnitCanAttack, "player", unit)
        if not ((okEnemy and SafeBool(isEnemy)) or (okAttack and SafeBool(canAttack))) then
            return
        end

        if not IsPlayerEngagedWithUnit(unit) then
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
            local mask = SafeNumber(schoolMask) or 1
            local hitKind = "SKILL"

            if mask == 1 then
                local now = GetTime()
                if pendingSkillTokens > 0 and now <= pendingSkillUntil then
                    -- Consumed physical Skill-Token (e.g. Sinister Strike, Eviscerate, Mortal Strike, Aimed Shot)
                    pendingSkillTokens = pendingSkillTokens - 1
                    hitKind = "SKILL"
                else
                    -- Distinguish Physical Bleed DoT vs White Auto-Attack
                    local hasBleed = UnitHasBleedDebuff(unit)
                    if hasBleed then
                        local isOffTarget = (unit ~= "target")
                        local outOfMelee = false
                        if CheckInteractDistance then
                            local okD, close = pcall(CheckInteractDistance, unit, 3)
                            if okD and not SafeBool(close) then
                                outOfMelee = true
                            end
                        end
                        -- Definite Bleed if ticking off-target or outside melee range; otherwise white Auto-Attack
                        if isOffTarget or outOfMelee then
                            hitKind = "BLEED"
                        else
                            hitKind = "AUTO"
                        end
                    else
                        hitKind = "AUTO"
                    end
                end
            end

            NS:SpawnCombatNumber(cx, cy, amount, isCrit, false, schoolMask, nil, hitKind)
        elseif MISS_LABELS[act] then
            NS:SpawnCombatNumber(cx, cy, nil, false, false, 1, MISS_LABELS[act], "AUTO")
        end
    end)

    f:SetScript("OnUpdate", function(_, elapsed)
        for i = #activePopups, 1, -1 do
            local p = activePopups[i]
            p.elapsed = p.elapsed + elapsed
            if p.elapsed >= p.duration then
                p:Hide()
                p.burst:Hide()
                p.critTag:Hide()
                table.remove(activePopups, i)
                table.insert(freePopups, p)
            else
                local t = p.elapsed
                local dur = p.duration

                -- 1. Explosive Arcade Spring-Pop Scale
                local scale = 1.0
                if p.isCrit then
                    if t < 0.075 then
                        scale = 0.52 + (t / 0.075) * 1.48 -- 0.52 -> 2.00 punch!
                    elseif t < 0.19 then
                        scale = 2.00 - ((t - 0.075) / 0.115) * 0.78 -- settle to 1.22
                    elseif t < 0.28 then
                        scale = 1.22 + ((t - 0.19) / 0.09) * 0.08 -- spring rebound 1.30
                    else
                        scale = 1.30 - ((t - 0.28) / (dur - 0.28)) * 0.20
                    end
                else
                    if t < 0.065 then
                        scale = 0.58 + (t / 0.065) * 0.68
                    elseif t < 0.15 then
                        scale = 1.26 - ((t - 0.065) / 0.085) * 0.26
                    else
                        scale = 1.00 - ((t - 0.15) / (dur - 0.15)) * 0.08
                    end
                end
                local s = math.max(0.1, scale * (p.sizeMult or 1.0))
                p:SetScale(s)

                -- 2. Starburst halo / glow fade
                if p.burst:IsShown() then
                    if p.isCrit then
                        if t < 0.36 then
                            p.burst:SetAlpha((1.0 - (t / 0.36)) * 0.95)
                            pcall(p.burst.SetRotation, p.burst, t * 2.8)
                        else
                            p.burst:Hide()
                        end
                    else
                        if t < 0.24 then
                            p.burst:SetAlpha((1.0 - (t / 0.24)) * 0.34)
                        else
                            p.burst:Hide()
                        end
                    end
                end

                -- 3. Motion physics (gravity OR exponential air-drag brake depending on flight style!)
                local timeScale = (p.isCrit and p.style == "FOUNTAIN" and t > 0.28 and t < 0.58) and 0.30 or 1.0
                local dt = elapsed * timeScale
                if p.drag and p.drag > 0 then
                    local damp = math.max(0, 1.0 - (p.drag * dt))
                    p.vx = p.vx * damp
                    p.vy = p.vy * damp
                end
                p.vy = p.vy - (p.gravity * dt)
                p.x = p.x + (p.vx * dt)
                p.y = p.y + (p.vy * dt)

                local jx, jy = 0, 0
                if p.isCrit and t < 0.14 then
                    local jAmp = (1.0 - t / 0.14) * 4.2
                    jx = math.sin(t * 98.0) * jAmp
                    jy = math.cos(t * 82.0) * jAmp
                end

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
