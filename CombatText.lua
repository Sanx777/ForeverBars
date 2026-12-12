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

-- Exact Blizzard Weapon Critical Hit FileDataIDs (743 verified IDs from wow-listfile, excluding parry)
local BLIZZ_CRIT_SOUND_RANGES = {
    567619, 567625, 567628, 567630, 567637, 567640, 567642, {567647,567648},
    567653, 567658, {567662,567663}, 567668, 567689, {567693,567694}, {567696,567697}, 567702,
    567706, 567724, 567732, 567739, {567745,567746}, 567749, 567751, 567757,
    {567762,567763}, 567766, 567770, {567777,567778}, 567782, 567787, 567789, 567792,
    567796, 567802, 567806, 567809, 567814, 567818, 567821, 567827,
    567829, 567869, 567872, 567874, {567878,567879}, 567886, 567890, 567894,
    {567903,567904}, {567910,567912}, 567914, {567925,567926}, {567932,567933}, 567940, 567944, 1099809,
    1099814, 1099819, 1099828, {1240622,1240626}, {1247389,1247398}, {1247404,1247418}, {1247424,1247428}, {1247509,1247533},
    {1247539,1247548}, {1260338,1260345}, {1260355,1260360}, {1260395,1260400}, {1260411,1260415}, {1260426,1260430}, {1260441,1260446}, {1260457,1260461},
    {1260502,1260506}, {1260516,1260520}, {1260531,1260535}, {1260546,1260550}, {1260561,1260565}, {1282078,1282082}, {1324750,1324754}, {1324765,1324769},
    {1324799,1324803}, {1324814,1324818}, {1324829,1324833}, {1324843,1324847}, {1324858,1324862}, {1331278,1331282}, {1331293,1331297}, {1331308,1331312},
    {1331323,1331327}, {1331358,1331362}, {1331373,1331377}, {1341123,1341127}, {1341138,1341142}, {1341154,1341158}, {1341169,1341181}, {1341193,1341198},
    {1341209,1341214}, {1341225,1341234}, {1353849,1353853}, {1353864,1353868}, {1353880,1353889}, {1357073,1357082}, {1357094,1357103}, {1357114,1357122},
    {1357135,1357141}, {1357149,1357157}, {1357168,1357179}, {1357192,1357199}, {1357217,1357226}, {1357238,1357247}, {1357258,1357269}, {1357285,1357289},
    {1357291,1357292}, {1357300,1357308}, {1357319,1357330}, {1357343,1357350}, {1380884,1380886}, {1380894,1380896}, {1380918,1380920}, {1380928,1380930},
    {1380938,1380940}, {1380947,1380949}, {1380957,1380959}, {1393077,1393081}, {1393680,1393700}, {1393763,1393783}, {1393846,1393866}, {1393928,1393948},
    {1394014,1394028}, {1394043,1394045}, {1394053,1394055}, {1394098,1394118}, {1394179,1394199}, {1396150,1396184}, {1413888,1413892}, {1415002,1415004},
    {1415012,1415014}, {1415022,1415024}, {1415032,1415034}, {1415042,1415044}, {1415052,1415055}, {1415083,1415085}, {1415092,1415115}, {1415181,1415183},
}

local blizzCritMutedState = false

function NS:ApplyBlizzardCritMute()
    if not self.db then
        return
    end
    local wantMute = (self.db.fctMuteBlizzardCrit == true)
    if wantMute == blizzCritMutedState then
        return
    end
    local fn = wantMute and MuteSoundFile or UnmuteSoundFile
    if not fn then
        return
    end
    for _, entry in ipairs(BLIZZ_CRIT_SOUND_RANGES) do
        if type(entry) == "table" then
            for id = entry[1], entry[2] do
                pcall(fn, id)
            end
        else
            pcall(fn, entry)
        end
    end
    blizzCritMutedState = wantMute
end

function NS:PlayCritSound()
    local key = (self.db and self.db.fctCritSoundStyle) or "CUSTOM"
    local soundPath = NS.MEDIA_PATH .. "Sounds\\crit_custom.ogg"
    if NS.FCT_CRIT_SOUNDS then
        for _, item in ipairs(NS.FCT_CRIT_SOUNDS) do
            if item.key == key and item.path then
                soundPath = item.path
                break
            end
        end
    end
    if PlaySoundFile then
        local ok, willPlay = pcall(PlaySoundFile, soundPath, "SFX")
        if ok and willPlay then
            return
        end
    end
    if PlaySound then
        pcall(PlaySound, (SOUNDKIT and SOUNDKIT.IG_QUEST_LIST_COMPLETE) or 878, "SFX")
    end
end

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
    "hauen", "thrash",
    "anspringen", "pounce",
    "zerfleischen", "lacerate",
    "blutseuche", "blood plague",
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

    -- Layer 5: Optional Class-Colored Source Tag underneath Party Members' numbers ([Name])
    local sourceTag = p:CreateFontString(nil, "OVERLAY", nil, 6)
    sourceTag:SetPoint("TOP", fs, "BOTTOM", 0, 2)
    SafeSetFont(sourceTag, "Fonts\\ARIALN.TTF", 10, "OUTLINE")
    sourceTag:SetTextColor(0.45, 0.85, 1.00, 0.95)
    sourceTag:Hide()
    p.sourceTag = sourceTag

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

local function GetClassColorRGB(classFile)
    if classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile] then
        local c = RAID_CLASS_COLORS[classFile]
        return c.r or 0.45, c.g or 0.85, c.b or 1.00
    end
    return 0.45, 0.85, 1.00
end

function NS:SpawnCombatNumber(cx, cy, rawAmount, isCrit, isHeal, schoolMask, labelOverride, hitKind, anchorFrame, isPreview, partyMeta)
    if not self.db or not self.db.fctEnabled then
        return
    end
    if not anchorFrame and (not cx or not cy) then
        return
    end

    local p = AcquirePopup()
    local fontPath = GetActiveFontPath()
    local userScale = math.max(0.60, math.min(4.0, self.db.fctScale or 1.1))
    local isPartyTagged = (partyMeta ~= nil and partyMeta.isParty == true)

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
    if isPartyTagged then
        -- Visually subordinate: party members' numbers render noticeably smaller than your own!
        baseSize = math.max(12, math.floor(baseSize * 0.68 + 0.5))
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
    if isPartyTagged then
        -- Slightly soften party numbers so YOUR damage pops in the foreground
        r = r * 0.82 + 0.12
        g = g * 0.82 + 0.12
        b = b * 0.82 + 0.14
    end
    p.text:SetTextColor(r, g, b, 1.0)

    -- "CRIT!" header tag + radiant starburst halo
    if isCrit and not isPartyTagged then
        local tagSize = math.max(10, math.floor(finalFontSize * 0.38))
        SafeSetFont(p.critTag, fontPath, tagSize, "THICKOUTLINE")
        p.critTag:Show()
    else
        p.critTag:Hide()
    end

    -- Class-colored party member label ([Name] or [Gruppe]) underneath party numbers
    if isPartyTagged and p.sourceTag then
        local srcName = (partyMeta.name and partyMeta.name ~= "") and partyMeta.name or "Gruppe"
        if string.len(srcName) > 12 then
            srcName = string.sub(srcName, 1, 11) .. "."
        end
        local cr, cg, cb = GetClassColorRGB(partyMeta.classFile)
        local tagPx = math.max(9, math.min(16, math.floor(finalFontSize * 0.48)))
        SafeSetFont(p.sourceTag, "Fonts\\ARIALN.TTF", tagPx, "OUTLINE")
        p.sourceTag:SetTextColor(cr, cg, cb, 0.96)
        p.sourceTag:SetText("[" .. srcName .. "]")
        p.sourceTag:Show()
    elseif p.sourceTag then
        p.sourceTag:Hide()
    end

    if isCrit and self.db.fctCritGlow and not isPartyTagged then
        local burstSize = math.floor(finalFontSize * 2.85)
        p.burst:SetSize(burstSize, burstSize)
        p.burst:SetVertexColor(1.0, 0.74, 0.18, 0.95)
        p.burst:Show()
    elseif not labelOverride and self.db.fctCritGlow then
        -- Subtle soft school-colored glow behind normal hits for modern arcade feel
        local glowSize = math.floor(finalFontSize * (isPartyTagged and 1.35 or 1.75))
        p.burst:SetSize(glowSize, glowSize)
        p.burst:SetVertexColor(r, g, b, isPartyTagged and 0.20 or 0.34)
        p.burst:Show()
    else
        p.burst:Hide()
    end

    if isCrit and self.db.fctCritSound and not isPartyTagged then
        self:PlayCritSound()
    end

    -- Apply manual user X & Y offsets (default centered nicely above the mob's nameplate!)
    local offX = (self.db.fctOffsetX ~= nil) and self.db.fctOffsetX or 0
    local offY = (self.db.fctOffsetY ~= nil) and self.db.fctOffsetY or 22
    if isPartyTagged then
        -- Offset party numbers slightly left so they don't stack on top of your own hits
        offX = offX - 28
    end

    sideFlip = -sideFlip
    local style = self.db.fctStyle or "FOUNTAIN"

    local extraX = 0
    local extraY = 0
    if style == "RISING" then
        extraX = sideFlip * 14
    elseif style == "SLIDE_RIGHT" then
        extraY = sideFlip * math.random(6, 22)
    end

    p.elapsed = 0
    p.isCrit = isCrit and (not isPartyTagged)
    p.maxAlpha = isPartyTagged and 0.78 or 1.0
    p.style = style
    p.offX = offX + extraX
    p.offY = offY + extraY
    p.baseX = (cx or 0) + p.offX
    p.baseY = (cy or 0) + p.offY
    p.hasCachedPos = (cx ~= nil and cy ~= nil)
    p.x = 0
    p.y = 0
    p.drag = 0

    local useMobAnchor = (anchorFrame ~= nil) and (self.db.fctAnchorMode ~= "CENTER")
    if useMobAnchor then
        p.anchorFrame = anchorFrame
        p.anchorSeq = anchorFrame.attachSeq
    else
        p.anchorFrame = nil
        p.anchorSeq = nil
    end

    if style == "RISING" then
        -- Straight vertical elevator column (zero horizontal drift, zero gravity!)
        p.duration = isCrit and 1.35 or 1.05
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
    p:SetFrameStrata(isPreview and "TOOLTIP" or "HIGH")
    p:SetFrameLevel(isCrit and 45 or (isPartyTagged and 22 or 30))
    p:SetScale(initScale)
    p:SetAlpha(p.maxAlpha or 1.0)
    p:ClearAllPoints()
    if p.anchorFrame then
        local okSet = pcall(p.SetPoint, p, "CENTER", p.anchorFrame, "CENTER", p.offX / initScale, p.offY / initScale)
        if not okSet then
            p.anchorFrame = nil
            p.anchorSeq = nil
            p:SetPoint("CENTER", UIParent, "BOTTOMLEFT", p.baseX / initScale, p.baseY / initScale)
        end
    else
        p:SetPoint("CENTER", UIParent, "BOTTOMLEFT", p.baseX / initScale, p.baseY / initScale)
    end
    p:Show()
    table.insert(activePopups, p)
end

-- =========================================================
-- Resolve Live 3D Mob Nameplate Anchor + Fallback Screen Pos
-- =========================================================

local function GetUnitSpawnTarget(unit)
    local uiScale = (UIParent and UIParent:GetEffectiveScale()) or 1
    local sw = (UIParent and UIParent:GetWidth()) or 1280
    local sh = (UIParent and UIParent:GetHeight()) or 720
    local fallbackX, fallbackY = sw * 0.5, sh * 0.56

    if NS.db and NS.db.fctAnchorMode == "CENTER" then
        return fallbackX, fallbackY, nil
    end

    local anchor = NS.GetAnchorForUnit and NS:GetAnchorForUnit(unit) or nil
    if anchor then
        local okC, bx, by = pcall(anchor.GetCenter, anchor)
        local okS, bScale = pcall(anchor.GetEffectiveScale, anchor)
        bx = okC and SafeNumber(bx) or nil
        by = okC and SafeNumber(by) or nil
        bScale = okS and SafeNumber(bScale) or uiScale
        if bx and by and uiScale > 0 then
            local r = bScale / uiScale
            return bx * r, by * r, anchor
        end
        if anchor.lastScreenX and anchor.lastScreenY then
            return anchor.lastScreenX, anchor.lastScreenY, anchor
        end
        -- Even when GetCenter() returns Secret Values in combat, direct SetPoint to anchor works natively in C++!
        return fallbackX, fallbackY, anchor
    end

    return fallbackX, fallbackY, nil
end

-- =========================================================
-- Event Listener & Smooth Spring-Pop Physics Loop
-- =========================================================

local CLASS_SCHOOLS = {
    WARRIOR     = 1,                  -- Physical
    ROGUE       = 1 + 8,              -- Physical + Poison/Nature
    MAGE        = 4 + 16 + 64,        -- Fire + Frost + Arcane
    WARLOCK     = 4 + 32,             -- Fire + Shadow
    PRIEST      = 2 + 32,             -- Holy + Shadow
    PALADIN     = 1 + 2,              -- Physical + Holy
    HUNTER      = 1 + 4 + 8 + 64,     -- Physical + Fire + Nature + Arcane
    SHAMAN      = 1 + 4 + 8 + 16,     -- Physical + Fire + Nature + Frost
    DRUID       = 1 + 8 + 64,         -- Physical + Nature + Arcane
    DEATHKNIGHT = 1 + 16 + 32,        -- Physical + Frost + Shadow (Retail)
    MONK        = 1 + 8,              -- Physical + Nature (Retail)
    DEMONHUNTER = 1 + 4 + 32 + 64,    -- Physical + Fire + Shadow + Arcane/Chaos (Retail)
    EVOKER      = 4 + 8 + 16 + 64,    -- Fire + Nature + Frost + Arcane (Retail)
}

local function CanUseOpenWorldRangeCheck()
    if IsInInstance then
        local ok, inInst = pcall(IsInInstance)
        if ok and SafeBool(inInst) then
            return false
        end
    end
    return CheckInteractDistance ~= nil
end

local function MaskMatchesClass(mask, classFile)
    if not mask or not classFile then
        return true
    end
    local allowed = CLASS_SCHOOLS[classFile]
    if not allowed then
        return true
    end
    if bit and bit.band then
        return bit.band(mask, allowed) > 0
    end
    return mask == allowed
end

local function IsGroupUnitToken(u)
    if not u or IsSecret(u) then
        return false
    end
    if string.find(u, "^party%d+$") or string.find(u, "^raid%d+$") then
        local okSelf, isSelf = pcall(UnitIsUnit, u, "player")
        return not (okSelf and SafeBool(isSelf))
    end
    return false
end

local function IterateGroupMembers(cb)
    if IsInRaid and SafeBool(IsInRaid()) then
        local n = (GetNumGroupMembers and SafeNumber(GetNumGroupMembers())) or 0
        for i = 1, n do
            local u = "raid" .. i
            local okSelf, isSelf = pcall(UnitIsUnit, u, "player")
            if not (okSelf and SafeBool(isSelf)) then
                if cb(u) then return end
            end
        end
    else
        for i = 1, 4 do
            local u = "party" .. i
            if UnitExists and SafeBool(UnitExists(u)) then
                if cb(u) then return end
            end
        end
    end
end

local function FindDebuffOwnersOnUnit(unit)
    local playerHasDebuff = false
    local partyUnit, partyName, partyClass = nil, nil, nil
    if not unit or IsSecret(unit) then
        return false, nil, nil, nil
    end
    if C_Secrets and C_Secrets.ShouldAurasBeSecret then
        local ok, secret = pcall(C_Secrets.ShouldAurasBeSecret)
        if ok and SafeBool(secret) then
            return false, nil, nil, nil
        end
    end
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        for i = 1, 40 do
            local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HARMFUL")
            if not ok or not aura or IsSecret(aura) then
                break
            end
            local src = SafeString(aura.sourceUnit)
            if src == "player" or src == "pet" then
                playerHasDebuff = true
            elseif src and IsGroupUnitToken(src) and not partyUnit then
                partyUnit = src
                partyName = SafeString(UnitName and UnitName(src))
                if UnitClass then
                    local _, cf = UnitClass(src)
                    partyClass = SafeString(cf)
                end
            end
        end
    end
    return playerHasDebuff, partyUnit, partyName, partyClass
end

function NS:InitCombatText()
    if self.fctFrame then
        return
    end

    local f = CreateFrame("Frame")
    f:RegisterEvent("UNIT_COMBAT")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:RegisterEvent("PLAYER_REGEN_ENABLED")
    f:RegisterEvent("PLAYER_ENTER_COMBAT")
    f:RegisterEvent("PLAYER_LEAVE_COMBAT")
    f:RegisterEvent("UNIT_SPELLCAST_SENT")
    f:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
    f:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
    f:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")

    local playerClass = nil
    if UnitClass then
        local _, cf = UnitClass("player")
        playerClass = SafeString(cf)
    end

    local lastPlayerActionAt = 0
    local playerCastWindowUntil = 0
    local pendingSkillUntil = 0
    local pendingSkillTokens = 0
    local lastCombatExitAt = 0
    local inPlayerCombat = false
    local playerAutoAttacking = false
    local playerChanneling = false
    local recentPlayerSwings = {}
    local partyCasts = {}
    local partyChanneling = {}

    local function FindPartySourceForHit(unit, mask, now)
        -- 1. Check recent unused casts from party/raid members whose class matches the hit's school
        for i = #partyCasts, 1, -1 do
            local c = partyCasts[i]
            if now > c.expires then
                table.remove(partyCasts, i)
            elseif not c.used and MaskMatchesClass(mask, c.classFile) then
                c.used = true
                return c.name or "Gruppe", c.classFile
            end
        end

        -- 2. Check actively channeling party/raid members whose class matches the hit's school
        for pUnit, info in pairs(partyChanneling) do
            if info and now <= info.expires and MaskMatchesClass(mask, info.classFile) then
                return info.name or "Gruppe", info.classFile
            end
        end

        -- 3. Check party debuff owner on this target (catches party DoTs like Corruption / SW:Pain / Bleeds!)
        local _, _, debuffName, debuffClass = FindDebuffOwnersOnUnit(unit)
        if debuffName and MaskMatchesClass(mask, debuffClass) then
            return debuffName, debuffClass
        end

        -- 4. Check party/raid member currently targeting this exact mob whose class matches the school
        local tgtName, tgtClass = nil, nil
        IterateGroupMembers(function(u)
            local okT, same = pcall(UnitIsUnit, u .. "target", unit)
            if okT and SafeBool(same) then
                local _, cf = UnitClass(u)
                cf = SafeString(cf)
                if MaskMatchesClass(mask, cf) then
                    tgtName = SafeString(UnitName(u)) or "Gruppe"
                    tgtClass = cf
                    return true
                end
            end
        end)
        if tgtName then
            return tgtName, tgtClass
        end

        -- 5. Fallback: any group member whose class owns this school
        local anyName, anyClass = nil, nil
        IterateGroupMembers(function(u)
            local _, cf = UnitClass(u)
            cf = SafeString(cf)
            if MaskMatchesClass(mask, cf) then
                anyName = SafeString(UnitName(u)) or "Gruppe"
                anyClass = cf
                return true
            end
        end)
        if anyName then
            return anyName, anyClass
        end

        return "Gruppe", nil
    end

    local function HasMeleePartyMemberOnUnit(unit)
        local foundName, foundClass = nil, nil
        IterateGroupMembers(function(u)
            local _, cf = UnitClass(u)
            cf = SafeString(cf)
            if cf and MaskMatchesClass(1, cf) then
                local okT, same = pcall(UnitIsUnit, u .. "target", unit)
                if okT and SafeBool(same) then
                    foundName = SafeString(UnitName(u)) or "Gruppe"
                    foundClass = cf
                    return true
                end
            end
        end)
        return foundName, foundClass
    end

    -- Classifies whether a UNIT_COMBAT hit belongs to "PLAYER" or "PARTY" (+ source name & class!)
    local function ClassifyHitOwner(unit, act, mask, hasPlayerSkillToken)
        local now = GetTime()
        local inGroup = (IsInGroup and SafeBool(IsInGroup())) or ((GetNumGroupMembers and (SafeNumber(GetNumGroupMembers()) or 0)) > 1)
        local matchesMine = MaskMatchesClass(mask, playerClass)
        local recentlyCast = (now <= playerCastWindowUntil) or playerChanneling

        -- Solo fast-path: only flag clear open-world passerby magic hits that don't match our class
        if not inGroup then
            if mask ~= 1 and not matchesMine and not recentlyCast then
                return "PARTY", "Mitspieler", nil
            end
            return "PLAYER", nil, nil
        end

        -- 1. If we just consumed our own physical Skill-Token -> definitely OURS
        if hasPlayerSkillToken then
            return "PLAYER", nil, nil
        end

        -- 2. Damage school does NOT belong to our class (e.g. Mage Frostbolt/Fireball while you are a Rogue/Warrior)
        if not matchesMine and not recentlyCast then
            local pName, pClass = FindPartySourceForHit(unit, mask, now)
            return "PARTY", pName, pClass
        end

        -- 3. Physical hit while we are NOT in melee range and NOT a Hunter (open-world safe; CheckInteractDistance is restricted in Retail instances!)
        if mask == 1 and playerClass ~= "HUNTER" and not recentlyCast and CanUseOpenWorldRangeCheck() then
            local okD, close = pcall(CheckInteractDistance, unit, 3)
            if okD and not SafeBool(close) then
                local pName, pClass = FindPartySourceForHit(unit, 1, now)
                return "PARTY", pName, pClass
            end
        end

        -- 4. Player is completely idle (not auto-attacking, not channeling, didn't cast in last 1.25s)
        if not playerAutoAttacking and not playerChanneling and (now - lastPlayerActionAt) > 1.25 then
            local playerHasDot = FindDebuffOwnersOnUnit(unit)
            if not playerHasDot then
                local pName, pClass = FindPartySourceForHit(unit, mask, now)
                return "PARTY", pName, pClass
            end
        end

        -- 5. Active party cast window match (e.g. 2 casters or 2 melee in the same group)
        if (now - lastPlayerActionAt) > 0.25 and not playerChanneling then
            for i = #partyCasts, 1, -1 do
                local c = partyCasts[i]
                if now > c.expires then
                    table.remove(partyCasts, i)
                elseif not c.used and MaskMatchesClass(mask, c.classFile) then
                    -- For physical hits, only attribute to party cast if we aren't mid-cast ourselves
                    if mask ~= 1 or not playerAutoAttacking or (now - c.at) <= 0.22 then
                        c.used = true
                        return "PARTY", c.name or "Gruppe", c.classFile
                    end
                end
            end
        end

        -- 6. Melee white swing-budget guard (catches extra melee swings from a Warrior/Rogue teammate!)
        if mask == 1 and playerAutoAttacking and UnitAttackSpeed then
            local okSpd, mainSpd, offSpd = pcall(UnitAttackSpeed, "player")
            mainSpd = okSpd and SafeNumber(mainSpd) or nil
            offSpd = okSpd and SafeNumber(offSpd) or nil
            if mainSpd and mainSpd > 0.4 then
                local isDW = (offSpd ~= nil and offSpd > 0.4)
                local minSpd = isDW and math.min(mainSpd, offSpd) or mainSpd
                local window = minSpd * 0.52
                local cap = isDW and 2 or 1

                for i = #recentPlayerSwings, 1, -1 do
                    if (now - recentPlayerSwings[i]) > window then
                        table.remove(recentPlayerSwings, i)
                    end
                end

                if #recentPlayerSwings >= cap then
                    local mName, mClass = HasMeleePartyMemberOnUnit(unit)
                    if mName then
                        return "PARTY", mName, mClass
                    end
                else
                    table.insert(recentPlayerSwings, now)
                end
            end
        end

        return "PLAYER", nil, nil
    end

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
            if UnitClass then
                local _, cf = UnitClass("player")
                playerClass = SafeString(cf) or playerClass
            end
            NS:ApplyBlizzardFCTCVar()
            NS:ApplyBlizzardCritMute()
            if NS.db and NS.db.hitStatsEnabled ~= false and C_Timer and C_Timer.After then
                C_Timer.After(1.2, function()
                    if NS.db and NS.db.hitStatsEnabled ~= false and NS.EnsureHitStatsChatWindow then
                        NS:EnsureHitStatsChatWindow(false)
                        NS:RenderHitStatsChat(true)
                    end
                end)
            end
            return
        elseif event == "PLAYER_REGEN_DISABLED" then
            inPlayerCombat = true
            recentPlayerSwings = {}
            if NS.BeginHitStatsFight then
                NS:BeginHitStatsFight()
            end
            return
        elseif event == "PLAYER_REGEN_ENABLED" then
            inPlayerCombat = false
            playerAutoAttacking = false
            playerChanneling = false
            lastCombatExitAt = GetTime()
            NS:ApplyBlizzardFCTCVar()
            NS:ApplyBlizzardCritMute()
            if NS.RenderHitStatsChat then
                NS:RenderHitStatsChat(true)
            end
            return
        elseif event == "PLAYER_ENTER_COMBAT" then
            playerAutoAttacking = true
            return
        elseif event == "PLAYER_LEAVE_COMBAT" then
            playerAutoAttacking = false
            return
        elseif event == "UNIT_SPELLCAST_CHANNEL_START" then
            if unit == "player" then
                playerChanneling = true
                lastPlayerActionAt = GetTime()
            elseif IsGroupUnitToken(unit) then
                local _, cf = UnitClass(unit)
                partyChanneling[unit] = {
                    name = SafeString(UnitName(unit)) or "Gruppe",
                    classFile = SafeString(cf),
                    expires = GetTime() + 8.0,
                }
            end
            return
        elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then
            if unit == "player" then
                playerChanneling = false
            elseif unit and partyChanneling[unit] then
                partyChanneling[unit] = nil
            end
            return
        elseif event == "UNIT_SPELLCAST_SENT" or event == "UNIT_SPELLCAST_SUCCEEDED" then
            local now = GetTime()
            if unit == "player" or unit == "pet" then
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
                    playerCastWindowUntil = now + (inMelee and 0.45 or 1.20)
                end
            elseif event == "UNIT_SPELLCAST_SUCCEEDED" and IsGroupUnitToken(unit) then
                local pName = SafeString(UnitName and UnitName(unit)) or "Gruppe"
                local _, cf = UnitClass(unit)
                cf = SafeString(cf)
                table.insert(partyCasts, {
                    unit = unit,
                    name = pName,
                    classFile = cf,
                    at = now,
                    expires = now + 1.15,
                    used = false,
                })
                while #partyCasts > 14 do
                    table.remove(partyCasts, 1)
                end
            end
            return
        end

        if event ~= "UNIT_COMBAT" or not NS.db then
            return
        end
        if not NS.db.fctEnabled and NS.db.hitStatsEnabled == false then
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

        local partyMode = NS.db.fctPartyMode or "MINE_ONLY"
        local cx, cy, anchorFrame = GetUnitSpawnTarget(unit)

        if act == "WOUND" then
            local isCrit = string.find(string.upper(flag), "CRIT", 1, true) ~= nil
            local mask = SafeNumber(schoolMask) or 1
            local hitKind = "SKILL"
            local consumedPlayerSkill = false

            if mask == 1 then
                local now = GetTime()
                if pendingSkillTokens > 0 and now <= pendingSkillUntil then
                    -- Consumed physical Skill-Token (e.g. Sinister Strike, Eviscerate, Mortal Strike, Aimed Shot)
                    pendingSkillTokens = pendingSkillTokens - 1
                    hitKind = "SKILL"
                    consumedPlayerSkill = true
                else
                    -- Distinguish Physical Bleed DoT vs White Auto-Attack
                    local hasBleed = UnitHasBleedDebuff(unit)
                    if hasBleed then
                        local isOffTarget = (unit ~= "target")
                        local outOfMelee = false
                        if CanUseOpenWorldRangeCheck() then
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

            local owner, srcName, srcClass = ClassifyHitOwner(unit, act, mask, consumedPlayerSkill)
            if owner == "PLAYER" then
                if NS.RecordCombatOutcome then
                    NS:RecordCombatOutcome("WOUND", amount, isCrit, hitKind, schoolMask)
                end
                if NS.db.fctEnabled then
                    NS:SpawnCombatNumber(cx, cy, amount, isCrit, false, schoolMask, nil, hitKind, anchorFrame, false, nil)
                end
            else
                -- Party / Other player's damage: never pollute YOUR personal Hit/Miss/Parry stats!
                if NS.db.fctEnabled then
                    if partyMode == "SHOW_TAGGED" then
                        NS:SpawnCombatNumber(cx, cy, amount, isCrit, false, schoolMask, nil, hitKind, anchorFrame, false, {
                            isParty = true,
                            name = srcName,
                            classFile = srcClass,
                        })
                    elseif partyMode == "SHOW_ALL" then
                        NS:SpawnCombatNumber(cx, cy, amount, isCrit, false, schoolMask, nil, hitKind, anchorFrame, false, nil)
                    end
                    -- MINE_ONLY: cleanly suppressed!
                end
            end
        elseif MISS_LABELS[act] then
            local owner, srcName, srcClass = ClassifyHitOwner(unit, act, 1, false)
            if owner == "PLAYER" then
                if NS.RecordCombatOutcome then
                    NS:RecordCombatOutcome(act, nil, false, "AUTO", 1)
                end
                if NS.db.fctEnabled then
                    NS:SpawnCombatNumber(cx, cy, nil, false, false, 1, MISS_LABELS[act], "AUTO", anchorFrame, false, nil)
                end
            elseif NS.db.fctEnabled then
                if partyMode == "SHOW_TAGGED" then
                    NS:SpawnCombatNumber(cx, cy, nil, false, false, 1, MISS_LABELS[act], "AUTO", anchorFrame, false, {
                        isParty = true,
                        name = srcName,
                        classFile = srcClass,
                    })
                elseif partyMode == "SHOW_ALL" then
                    NS:SpawnCombatNumber(cx, cy, nil, false, false, 1, MISS_LABELS[act], "AUTO", anchorFrame, false, nil)
                end
            end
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
                if p.sourceTag then p.sourceTag:Hide() end
                p.anchorFrame = nil
                p.anchorSeq = nil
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

                local maxA = p.maxAlpha or 1.0
                local fadeStart = dur * 0.68
                if t > fadeStart then
                    p:SetAlpha(math.max(0, (1.0 - ((t - fadeStart) / (dur - fadeStart))) * maxA))
                else
                    p:SetAlpha(maxA)
                end

                -- 4. Position glued directly onto the mob's Nameplate in 3D space (with safe recycle/death handoff!)
                local positioned = false
                if p.anchorFrame then
                    local recycled = (p.anchorSeq ~= nil and p.anchorFrame.attachSeq ~= p.anchorSeq)
                    local okVis, vis = pcall(p.anchorFrame.IsVisible, p.anchorFrame)
                    local isVis = okVis and SafeBool(vis)

                    if not recycled and isVis then
                        -- Opportunistically cache live screen coords if non-secret for smooth death handoff
                        local okC, ax, ay = pcall(p.anchorFrame.GetCenter, p.anchorFrame)
                        local okS, aScale = pcall(p.anchorFrame.GetEffectiveScale, p.anchorFrame)
                        local uiScale = (UIParent and UIParent:GetEffectiveScale()) or 1
                        ax = okC and SafeNumber(ax) or nil
                        ay = okC and SafeNumber(ay) or nil
                        aScale = okS and SafeNumber(aScale) or uiScale
                        if ax and ay and uiScale > 0 then
                            local r = aScale / uiScale
                            p.baseX = (ax * r) + p.offX
                            p.baseY = (ay * r) + p.offY
                            p.hasCachedPos = true
                        end
                    end

                    if recycled then
                        p.anchorFrame = nil
                        p.anchorSeq = nil
                        if not p.hasCachedPos then
                            p:Hide()
                            p.burst:Hide()
                            p.critTag:Hide()
                            if p.sourceTag then p.sourceTag:Hide() end
                            table.remove(activePopups, i)
                            table.insert(freePopups, p)
                            positioned = true
                        end
                    elseif not isVis and p.hasCachedPos then
                        -- Mob died or nameplate hid: seamlessly detach to frozen last screen position!
                        p.anchorFrame = nil
                        p.anchorSeq = nil
                    else
                        p:ClearAllPoints()
                        local okSet = pcall(p.SetPoint, p, "CENTER", p.anchorFrame, "CENTER", (p.offX + p.x + jx) / s, (p.offY + p.y + jy) / s)
                        if okSet then
                            positioned = true
                        else
                            p.anchorFrame = nil
                            p.anchorSeq = nil
                        end
                    end
                end

                if not positioned then
                    p:ClearAllPoints()
                    p:SetPoint("CENTER", UIParent, "BOTTOMLEFT", (p.baseX + p.x + jx) / s, (p.baseY + p.y + jy) / s)
                end
            end
        end
    end)

    self.fctFrame = f
    self:ApplyBlizzardFCTCVar()
    self:ApplyBlizzardCritMute()
end

-- =========================================================
-- Dedicated Hit / Miss / Parry Percentage Chat Window
-- Creates a clean native WoW Chat Tab ("Treffer %")!
-- =========================================================

local function NewStatBucket()
    return {
        total = 0,
        hits = 0,
        crits = 0,
        misses = 0,
        parries = 0,
        dodges = 0,
        blocks = 0,
        other = 0,
    }
end

local hitStats = {
    session = NewStatBucket(),
    fight = NewStatBucket(),
    recent = {},
    dirty = false,
    renderScheduled = false,
    notifiedCreated = false,
}

local function Pct(part, total)
    if not total or total <= 0 then
        return 0
    end
    return (part / total) * 100.0
end

local function FindStatsChatFrame(tabName)
    local maxWin = NUM_CHAT_WINDOWS or 10
    for i = 1, maxWin do
        local ok, name, _, _, _, _, _, shown, _, docked = pcall(GetChatWindowInfo, i)
        if ok and name == tabName then
            local cf = _G["ChatFrame" .. i]
            if cf and (shown or docked) then
                return cf, i
            end
        end
    end
    return nil, nil
end

function NS:EnsureHitStatsChatWindow(focusTab)
    local tabName = (self.db and self.db.hitStatsTabName) or "Treffer %"
    local cf = FindStatsChatFrame(tabName)

    if not cf then
        if InCombatLockdown and InCombatLockdown() then
            return nil
        end
        if not FCF_OpenNewWindow then
            return nil
        end
        local ok, created = pcall(FCF_OpenNewWindow, tabName, true)
        if ok and created then
            cf = created
        else
            cf = FindStatsChatFrame(tabName)
        end
        if not cf then
            return nil
        end
        if ChatFrame_RemoveAllMessageGroups then
            pcall(ChatFrame_RemoveAllMessageGroups, cf)
        end
        if ChatFrame_RemoveAllChannels then
            pcall(ChatFrame_RemoveAllChannels, cf)
        end
        if not focusTab and FCF_SelectDockFrame and ChatFrame1 then
            pcall(FCF_SelectDockFrame, ChatFrame1)
        end
        if not hitStats.notifiedCreated then
            hitStats.notifiedCreated = true
            self:Print("Neuer Chat-Tab |cff44ccff[" .. tabName .. "]|r erstellt! Tipp: Du kannst den Tab auch aus dem Chat herausziehen.")
        end
    elseif focusTab and FCF_SelectDockFrame and not (InCombatLockdown and InCombatLockdown()) then
        pcall(FCF_SelectDockFrame, cf)
    end

    if cf.SetFading then
        pcall(cf.SetFading, cf, false)
    end
    if cf.SetMaxLines then
        pcall(cf.SetMaxLines, cf, 60)
    end
    return cf
end

function NS:GetHitStatsSummary()
    return hitStats.session, hitStats.fight
end

function NS:BeginHitStatsFight()
    hitStats.fight = NewStatBucket()
end

function NS:ResetHitStats()
    hitStats.session = NewStatBucket()
    hitStats.fight = NewStatBucket()
    hitStats.recent = {}
    self:RenderHitStatsChat(true)
    if self.SyncAllOptionControls then
        self:SyncAllOptionControls()
    end
end

function NS:RenderHitStatsChat(force)
    if self.UpdatePieChart then
        self:UpdatePieChart()
    end
    if not self.db or self.db.hitStatsEnabled == false then
        return
    end
    local tabName = self.db.hitStatsTabName or "Treffer %"
    local cf = FindStatsChatFrame(tabName)
    if not cf then
        if force then
            cf = self:EnsureHitStatsChatWindow(false)
        end
        if not cf then
            return
        end
    end

    local s = hitStats.session
    local fg = hitStats.fight

    pcall(cf.Clear, cf)

    -- Top lines: last 4 live combat outcomes (scrolls off gracefully if chat box is short)
    if #hitStats.recent > 0 then
        pcall(cf.AddMessage, cf, "|cff778899Letzte Ereignisse:|r")
        for _, line in ipairs(hitStats.recent) do
            pcall(cf.AddMessage, cf, line)
        end
    end

    -- Bottom lines: ALWAYS visible in a WoW ChatFrame (bottom-aligned)!
    pcall(cf.AddMessage, cf, "|cff44ccff════════ ForeverBars Treffer-Statistik ════════|r")
    if s.total == 0 then
        pcall(cf.AddMessage, cf, "|cffccccccNoch keine Angriffe in dieser Session aufgezeichnet.|r")
        pcall(cf.AddMessage, cf, "|cff8899aaGreife einen Gegner an — Treffer, Verfehlt & Pariert werden live berechnet!|r")
        pcall(cf.AddMessage, cf, "|cff778899Befehle: /fb stats reset  •  Tab herausziehbar als 2. Fenster|r")
    else
        local otherTotal = s.blocks + s.other
        pcall(cf.AddMessage, cf, string.format(
            "|cffffffffSession gesamt: |cff44ccff%d|r Angriffe",
            s.total
        ))
        pcall(cf.AddMessage, cf, string.format(
            "  |cff55ff55• Treffer (Hit):|r     %d  (|cff55ff55%.1f%%|r)   |cffffd100[Crit: %d • %.1f%%]|r",
            s.hits, Pct(s.hits, s.total), s.crits, Pct(s.crits, s.total)
        ))
        pcall(cf.AddMessage, cf, string.format(
            "  |cffff5555• Verfehlt (Miss):|r   %d  (|cffff5555%.1f%%|r)",
            s.misses, Pct(s.misses, s.total)
        ))
        pcall(cf.AddMessage, cf, string.format(
            "  |cffffaa33• Pariert (Parry):|r   %d  (|cffffaa33%.1f%%|r)",
            s.parries, Pct(s.parries, s.total)
        ))
        pcall(cf.AddMessage, cf, string.format(
            "  |cff66ccff• Ausgewichen:|r       %d  (|cff66ccff%.1f%%|r)",
            s.dodges, Pct(s.dodges, s.total)
        ))
        if otherTotal > 0 then
            pcall(cf.AddMessage, cf, string.format(
                "  |cffbbbbbb• Geblockt / Sonst.:|r %d  (|cffbbbbbb%.1f%%|r)",
                otherTotal, Pct(otherTotal, s.total)
            ))
        end
        if fg.total > 0 then
            pcall(cf.AddMessage, cf, string.format(
                "|cff99aabbLetzter Kampf (%d):|r |cff55ff55Hit %.1f%%|r | |cffff5555Miss %.1f%%|r | |cffffaa33Parry %.1f%%|r | |cff66ccffDodge %.1f%%|r",
                fg.total, Pct(fg.hits, fg.total), Pct(fg.misses, fg.total), Pct(fg.parries, fg.total), Pct(fg.dodges, fg.total)
            ))
        end
        pcall(cf.AddMessage, cf, "|cff667788Reset: /fb stats reset  •  Optionen: /fb -> Treffer-Chat|r")
    end

    if cf.ScrollToBottom then
        pcall(cf.ScrollToBottom, cf)
    end
end

-- =========================================================
-- Interactive Live Pie / Donut Chart (Kuchendiagramm)
-- 180 radial GPU lines + circular alpha masks (works with /reload!)
-- =========================================================

local PIE_SEGMENTS = 180
local PIE_R_INNER = 25
local PIE_R_OUTER = 62

local function UpdatePieToggleButtonVisual(btn)
    if not btn or not btn.dot then
        return
    end
    local open = NS.pieFrame and NS.pieFrame:IsShown()
    if open then
        btn.dot:SetColorTexture(0.28, 0.94, 0.46, 1.0)
        btn.label:SetText("|cff66ff88% Kuchen|r")
    else
        btn.dot:SetColorTexture(0.32, 0.78, 1.00, 0.85)
        btn.label:SetText("|cffaad8ff% Kuchen|r")
    end
end

function NS:UpdatePieChatButtonVisibility()
    if not self.pieToggleBtn then
        return
    end
    if self.db and self.db.pieShowChatButton == false then
        self.pieToggleBtn:Hide()
    else
        self.pieToggleBtn:Show()
        UpdatePieToggleButtonVisual(self.pieToggleBtn)
    end
end

function NS:UpdatePieChart()
    local f = self.pieFrame
    if not f or not f:IsShown() then
        return
    end

    local mode = (self.db and self.db.pieMode) or "SESSION"
    local b = (mode == "FIGHT") and hitStats.fight or hitStats.session
    local total = (b and b.total) or 0

    if f.modeBtn then
        f.modeBtn:SetText(mode == "FIGHT" and "Modus: Letzter Kampf" or "Modus: Session")
    end

    if total <= 0 then
        for i = 1, PIE_SEGMENTS do
            if f.segments[i] then
                f.segments[i]:SetVertexColor(0.16, 0.19, 0.25, 0.92)
            end
        end
        f.centerPct:SetText("|cff8899aa0%|r")
        f.centerSub:SetText("0 Angriffe")
        f.legendHit:SetText("Treffer: |cff55ff550.0%|r (0)")
        f.legendCrit:SetText("davon Crit: |cffffd1000.0%|r (0)")
        f.legendMiss:SetText("Verfehlt: |cffff55550.0%|r (0)")
        f.legendParry:SetText("Pariert: |cffffaa330.0%|r (0)")
        f.legendDodge:SetText("Ausgew.: |cff66ccff0.0%|r (0)")
        f.legendOther:SetText("Sonst.: |cffbbbbbb0.0%|r (0)")
        return
    end

    local normalHits = math.max(0, b.hits - b.crits)
    local otherTotal = (b.blocks or 0) + (b.other or 0)

    local slices = {
        { count = normalHits, r = 0.24, g = 0.92, b = 0.42 }, -- Treffer normal (Grün)
        { count = b.crits,    r = 1.00, g = 0.84, b = 0.20 }, -- Crit (Gold)
        { count = b.misses,   r = 1.00, g = 0.30, b = 0.30 }, -- Verfehlt (Rot)
        { count = b.parries,  r = 1.00, g = 0.62, b = 0.16 }, -- Pariert (Orange)
        { count = b.dodges,   r = 0.32, g = 0.78, b = 1.00 }, -- Ausgewichen (Blau)
        { count = otherTotal, r = 0.68, g = 0.72, b = 0.78 }, -- Geblockt/Sonst. (Grau)
    }

    local acc = 0
    local curIdx = 1
    local lastR, lastG, lastB = 0.24, 0.92, 0.42
    for _, sl in ipairs(slices) do
        if sl.count > 0 then
            acc = acc + sl.count
            local targetIdx = math.floor((acc / total) * PIE_SEGMENTS + 0.5)
            if targetIdx < curIdx then
                targetIdx = curIdx
            end
            if targetIdx > PIE_SEGMENTS then
                targetIdx = PIE_SEGMENTS
            end
            for i = curIdx, targetIdx do
                if f.segments[i] then
                    f.segments[i]:SetVertexColor(sl.r, sl.g, sl.b, 1.0)
                end
            end
            lastR, lastG, lastB = sl.r, sl.g, sl.b
            curIdx = targetIdx + 1
        end
    end
    while curIdx <= PIE_SEGMENTS do
        if f.segments[curIdx] then
            f.segments[curIdx]:SetVertexColor(lastR, lastG, lastB, 1.0)
        end
        curIdx = curIdx + 1
    end

    local hitPct = Pct(b.hits, total)
    local hitCol = (hitPct >= 80) and "|cff55ff55" or ((hitPct >= 65) and "|cffffd100" or "|cffff6655")
    f.centerPct:SetText(string.format("%s%.1f%%|r", hitCol, hitPct))
    f.centerSub:SetText(string.format("%d Angr.", total))

    f.legendHit:SetText(string.format("Treffer: |cff55ff55%.1f%%|r (%d)", hitPct, b.hits))
    f.legendCrit:SetText(string.format("Crit: |cffffd100%.1f%%|r (%d)", Pct(b.crits, total), b.crits))
    f.legendMiss:SetText(string.format("Verfehlt: |cffff5555%.1f%%|r (%d)", Pct(b.misses, total), b.misses))
    f.legendParry:SetText(string.format("Pariert: |cffffaa33%.1f%%|r (%d)", Pct(b.parries, total), b.parries))
    f.legendDodge:SetText(string.format("Ausgew.: |cff66ccff%.1f%%|r (%d)", Pct(b.dodges, total), b.dodges))
    f.legendOther:SetText(string.format("Sonst.: |cffbbbbbb%.1f%%|r (%d)", Pct(otherTotal, total), otherTotal))
end

function NS:TogglePieChart(forceState)
    if not self.pieFrame then
        self:InitHitStatsPieChart()
    end
    if not self.pieFrame then
        return
    end
    local show
    if forceState ~= nil then
        show = forceState and true or false
    else
        show = not self.pieFrame:IsShown()
    end
    if self.db then
        self.db.pieShown = show
    end
    if show then
        self.pieFrame:Show()
        self:UpdatePieChart()
    else
        self.pieFrame:Hide()
    end
    UpdatePieToggleButtonVisual(self.pieToggleBtn)
    if self.SyncAllOptionControls then
        self:SyncAllOptionControls()
    end
end

function NS:InitHitStatsPieChart()
    if self.pieFrame then
        return
    end

    local f = CreateFrame("Frame", "ForeverBarsPieChartFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(288, 198)
    f:SetFrameStrata("MEDIUM")
    f:SetFrameLevel(18)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint(1)
        if NS.db and point and relPoint then
            NS.db.piePos = { point = point, relPoint = relPoint, x = x, y = y }
        end
    end)

    if self.db and type(self.db.piePos) == "table" and self.db.piePos.point then
        f:SetPoint(self.db.piePos.point, UIParent, self.db.piePos.relPoint or self.db.piePos.point, self.db.piePos.x or 0, self.db.piePos.y or 0)
    elseif ChatFrame1 then
        f:SetPoint("BOTTOMLEFT", ChatFrame1, "BOTTOMRIGHT", 14, 0)
    else
        f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 460, 120)
    end

    if f.SetBackdrop then
        f:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1.5,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        f:SetBackdropColor(0.06, 0.07, 0.10, 0.94)
        f:SetBackdropBorderColor(0.28, 0.72, 0.96, 0.90)
    end

    -- Header bar
    local headerBg = f:CreateTexture(nil, "BACKGROUND")
    headerBg:SetPoint("TOPLEFT", 2, -2)
    headerBg:SetPoint("TOPRIGHT", -2, -2)
    headerBg:SetHeight(24)
    headerBg:SetColorTexture(0.10, 0.13, 0.19, 0.96)

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    title:SetPoint("LEFT", headerBg, "LEFT", 8, 0)
    title:SetText("|cff44ccffTreffer-Kuchendiagramm|r")

    local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    closeBtn:SetSize(22, 22)
    closeBtn:SetPoint("TOPRIGHT", -1, -1)
    closeBtn:SetScript("OnClick", function()
        NS:TogglePieChart(false)
    end)

    local resetMini = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    resetMini:SetSize(42, 18)
    resetMini:SetPoint("RIGHT", closeBtn, "LEFT", -2, 0)
    resetMini:SetText("Reset")
    resetMini:SetScript("OnClick", function()
        NS:ResetHitStats()
    end)

    -- Left: 128x128 Crisp Donut-Pie Canvas
    local pie = CreateFrame("Frame", nil, f)
    pie:SetSize(128, 128)
    pie:SetPoint("TOPLEFT", 12, -34)

    -- Subtle outer glow/rim ring
    local rimMask = pie.CreateMaskTexture and pie:CreateMaskTexture() or nil
    if rimMask then
        rimMask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        rimMask:SetSize(124, 124)
        rimMask:SetPoint("CENTER", pie, "CENTER", 0, 0)
    end

    local pieBg = pie:CreateTexture(nil, "BACKGROUND")
    pieBg:SetSize(124, 124)
    pieBg:SetPoint("CENTER", pie, "CENTER", 0, 0)
    pieBg:SetColorTexture(0.12, 0.14, 0.19, 1.0)
    if rimMask and pieBg.AddMaskTexture then
        pcall(pieBg.AddMaskTexture, pieBg, rimMask)
    end

    -- 180 radial GPU line wedges (clockwise from 12 o'clock)
    f.segments = {}
    if pie.CreateLine then
        local step = (2 * math.pi) / PIE_SEGMENTS
        for i = 1, PIE_SEGMENTS do
            local cw = (i - 0.5) * step
            local sx = math.sin(cw)
            local cy = math.cos(cw)
            local line = pie:CreateLine(nil, "ARTWORK")
            line:SetThickness(3.0)
            line:SetColorTexture(1, 1, 1, 1)
            line:SetVertexColor(0.16, 0.19, 0.25, 0.92)
            line:SetStartPoint("CENTER", pie, sx * PIE_R_INNER, cy * PIE_R_INNER)
            line:SetEndPoint("CENTER", pie, sx * PIE_R_OUTER, cy * PIE_R_OUTER)
            if rimMask and line.AddMaskTexture then
                pcall(line.AddMaskTexture, line, rimMask)
            end
            f.segments[i] = line
        end
    end

    -- Inner circular cutout disc (turns radial fan into a razor-sharp Donut-Pie!)
    local innerMask = pie.CreateMaskTexture and pie:CreateMaskTexture() or nil
    if innerMask then
        innerMask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        innerMask:SetSize(62, 62)
        innerMask:SetPoint("CENTER", pie, "CENTER", 0, 0)
    end
    local innerHole = pie:CreateTexture(nil, "OVERLAY", nil, 1)
    innerHole:SetSize(62, 62)
    innerHole:SetPoint("CENTER", pie, "CENTER", 0, 0)
    innerHole:SetColorTexture(0.06, 0.07, 0.10, 1.0)
    if innerMask and innerHole.AddMaskTexture then
        pcall(innerHole.AddMaskTexture, innerHole, innerMask)
    end

    local centerPct = pie:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    centerPct:SetPoint("CENTER", pie, "CENTER", 0, 6)
    centerPct:SetText("|cff8899aa0%|r")
    f.centerPct = centerPct

    local centerSub = pie:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    centerSub:SetPoint("TOP", centerPct, "BOTTOM", 0, -1)
    centerSub:SetText("0 Angriffe")
    f.centerSub = centerSub

    -- Right: Color-coded Legend Rows
    local function CreateLegendRow(yOff, r, g, b)
        local dot = f:CreateTexture(nil, "OVERLAY")
        dot:SetSize(8, 8)
        dot:SetPoint("TOPLEFT", pie, "TOPRIGHT", 10, yOff - 2)
        dot:SetColorTexture(r, g, b, 1.0)

        local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetPoint("LEFT", dot, "RIGHT", 6, 0)
        fs:SetJustifyH("LEFT")
        return fs
    end

    f.legendHit   = CreateLegendRow(-8,   0.24, 0.92, 0.42)
    f.legendCrit  = CreateLegendRow(-28,  1.00, 0.84, 0.20)
    f.legendMiss  = CreateLegendRow(-48,  1.00, 0.30, 0.30)
    f.legendParry = CreateLegendRow(-68,  1.00, 0.62, 0.16)
    f.legendDodge = CreateLegendRow(-88,  0.32, 0.78, 1.00)
    f.legendOther = CreateLegendRow(-108, 0.68, 0.72, 0.78)

    -- Bottom mode switch (Session vs. Letzter Kampf)
    local modeBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    modeBtn:SetSize(150, 20)
    modeBtn:SetPoint("BOTTOMLEFT", 12, 8)
    modeBtn:SetText("Modus: Session")
    modeBtn:SetScript("OnClick", function()
        if not NS.db then return end
        NS.db.pieMode = (NS.db.pieMode == "FIGHT") and "SESSION" or "FIGHT"
        NS:UpdatePieChart()
    end)
    f.modeBtn = modeBtn

    local dragHint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    dragHint:SetPoint("LEFT", modeBtn, "RIGHT", 8, 0)
    dragHint:SetText("Ziehbar")

    f:Hide()
    self.pieFrame = f

    -- Sleek Draggable 1-Click Toggle Pill Button (default placed cleanly right beside the Chat Header!)
    local toggleBtn = CreateFrame("Button", "ForeverBarsPieToggleBtn", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    toggleBtn:SetSize(74, 18)
    toggleBtn:SetFrameStrata("MEDIUM")
    toggleBtn:SetFrameLevel(15)
    toggleBtn:SetClampedToScreen(true)
    toggleBtn:SetMovable(true)
    toggleBtn:EnableMouse(true)
    toggleBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    toggleBtn:RegisterForDrag("LeftButton")
    toggleBtn:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    toggleBtn:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint(1)
        if NS.db and point and relPoint then
            NS.db.pieBtnPos = { point = point, relPoint = relPoint, x = x, y = y }
        end
    end)

    if self.db and type(self.db.pieBtnPos) == "table" and self.db.pieBtnPos.point then
        toggleBtn:SetPoint(self.db.pieBtnPos.point, UIParent, self.db.pieBtnPos.relPoint or self.db.pieBtnPos.point, self.db.pieBtnPos.x or 0, self.db.pieBtnPos.y or 0)
    elseif ChatFrame1 then
        toggleBtn:SetPoint("BOTTOMLEFT", ChatFrame1, "TOPRIGHT", 6, 3)
    else
        toggleBtn:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 440, 180)
    end
    if toggleBtn.SetBackdrop then
        toggleBtn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        toggleBtn:SetBackdropColor(0.06, 0.08, 0.12, 0.85)
        toggleBtn:SetBackdropBorderColor(0.28, 0.68, 0.92, 0.75)
    end

    local dot = toggleBtn:CreateTexture(nil, "OVERLAY")
    dot:SetSize(7, 7)
    dot:SetPoint("LEFT", 6, 0)
    dot:SetColorTexture(0.32, 0.78, 1.00, 0.85)
    toggleBtn.dot = dot

    local lbl = toggleBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("LEFT", dot, "RIGHT", 4, 0)
    lbl:SetText("|cffaad8ff% Kuchen|r")
    toggleBtn.label = lbl

    toggleBtn:SetAlpha(0.75)
    toggleBtn:SetScript("OnEnter", function(self)
        self:SetAlpha(1.0)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("|cff44ccffForeverBars Kuchendiagramm|r")
        GameTooltip:AddLine("Linksklick: Kuchendiagramm ein-/ausblenden", 0.9, 0.9, 0.9)
        GameTooltip:AddLine("Rechtsklick: Treffer-Statistik zurücksetzen", 0.7, 0.85, 1.0)
        GameTooltip:AddLine("Ziehen: Button frei verschieben", 0.65, 0.65, 0.65)
        GameTooltip:Show()
    end)
    toggleBtn:SetScript("OnLeave", function(self)
        self:SetAlpha(0.75)
        GameTooltip:Hide()
    end)
    toggleBtn:SetScript("OnClick", function(_, mouseBtn)
        if mouseBtn == "RightButton" then
            NS:ResetHitStats()
            NS:Print("Treffer-Statistik wurde zurückgesetzt.")
        else
            NS:TogglePieChart()
        end
    end)

    self.pieToggleBtn = toggleBtn
    self:UpdatePieChatButtonVisibility()

    if self.db and self.db.pieShown then
        self:TogglePieChart(true)
    end
end

local function AddBucketOutcome(bucket, act, isCrit)
    bucket.total = bucket.total + 1
    if act == "WOUND" then
        bucket.hits = bucket.hits + 1
        if isCrit then
            bucket.crits = bucket.crits + 1
        end
    elseif act == "MISS" then
        bucket.misses = bucket.misses + 1
    elseif act == "PARRY" then
        bucket.parries = bucket.parries + 1
    elseif act == "DODGE" then
        bucket.dodges = bucket.dodges + 1
    elseif act == "BLOCK" then
        bucket.blocks = bucket.blocks + 1
    else
        bucket.other = bucket.other + 1
    end
end

function NS:RecordCombatOutcome(act, rawAmount, isCrit, hitKind)
    if not self.db or self.db.hitStatsEnabled == false then
        return
    end
    if not act then
        return
    end

    AddBucketOutcome(hitStats.session, act, isCrit)
    AddBucketOutcome(hitStats.fight, act, isCrit)

    local ts = date and date("%H:%M:%S") or ""
    local num = SafeNumber(rawAmount)
    local line
    if act == "WOUND" then
        local kindLbl = (hitKind == "AUTO") and "Auto" or ((hitKind == "BLEED") and "Blutung" or "Skill")
        local dmgStr = num and (" — " .. self:FormatNumber(num)) or ""
        if isCrit then
            line = string.format("|cff667788[%s]|r |cffffd100CRIT!|r (%s)%s!", ts, kindLbl, dmgStr)
        else
            line = string.format("|cff667788[%s]|r |cff55ff55Treffer|r (%s)%s", ts, kindLbl, dmgStr)
        end
    elseif act == "MISS" then
        line = string.format("|cff667788[%s]|r |cffff5555VERFEHLT|r (Miss)", ts)
    elseif act == "PARRY" then
        line = string.format("|cff667788[%s]|r |cffffaa33PARIERT|r (Parry)", ts)
    elseif act == "DODGE" then
        line = string.format("|cff667788[%s]|r |cff66ccffAUSGEWICHEN|r (Dodge)", ts)
    elseif act == "BLOCK" then
        line = string.format("|cff667788[%s]|r |cffbbbbbbGEBLOCKT|r (Block)", ts)
    else
        line = string.format("|cff667788[%s]|r |cffbbbbbb%s|r", ts, MISS_LABELS[act] or act)
    end

    table.insert(hitStats.recent, line)
    while #hitStats.recent > 4 do
        table.remove(hitStats.recent, 1)
    end

    hitStats.dirty = true
    if not hitStats.renderScheduled then
        hitStats.renderScheduled = true
        if C_Timer and C_Timer.After then
            C_Timer.After(0.25, function()
                hitStats.renderScheduled = false
                if hitStats.dirty then
                    hitStats.dirty = false
                    NS:RenderHitStatsChat(false)
                    if NS.SyncAllOptionControls and NS.configFrame and NS.configFrame:IsShown() then
                        NS:SyncAllOptionControls()
                    end
                end
            end)
        else
            hitStats.renderScheduled = false
            hitStats.dirty = false
            self:RenderHitStatsChat(false)
        end
    end
end

function NS:InitHitStatsChat()
    -- Actual ChatFrame creation runs 1.2s after PLAYER_ENTERING_WORLD when Blizzard's Chat Dock is ready
end
