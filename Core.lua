local ADDON_NAME, NS = ...
_G.ForeverBars = NS

NS.VERSION = "1.14.0"
NS.MEDIA_PATH = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\"

-- =========================================================
-- Secret-Value Safe Helpers (WoW Forever 16001 / 12.0+)
-- =========================================================

local function IsSecret(val)
    return (issecretvalue ~= nil) and issecretvalue(val)
end
NS.IsSecret = IsSecret

local function SafeBool(val)
    if IsSecret(val) then
        return false
    end
    return val == true
end
NS.SafeBool = SafeBool

local function SafeString(val)
    if IsSecret(val) or type(val) ~= "string" or val == "" then
        return nil
    end
    return val
end
NS.SafeString = SafeString

local function SafeNumber(val)
    if IsSecret(val) or type(val) ~= "number" then
        return nil
    end
    return val
end
NS.SafeNumber = SafeNumber

-- =========================================================
-- Defaults & Choice Labels
-- =========================================================

local DEFAULTS = {
    showHealthText = true,
    textFormat = "BOTH",   -- "BOTH" | "CURRENT" | "CURMAX" | "PERCENT"
    fontSize = 9,

    tickMode = "AUTO",     -- "AUTO" | "PCT10" | "STEP100" | "STEP500" | "STEP1000" | "OFF"
    partyLightBlue = true,
    liquidWave = true,
    hideWaveAtFull = true, -- Bei 100% HP komplett deaktivieren
    waveOffsetX = 11,      -- Manuelle X-Position der Wellen-Animation (-24 .. +36)
    waveWidth = 32,        -- Manuelle Breite der Wellen-Animation (12 .. 64)
    armorShatter = true,
    critShake = true,
    deathShatter = true,   -- HP-Bar zerspringt beim Tod des Gegners

    -- Satisfying Floating Combat Text
    fctEnabled = true,
    fctAnchorMode = "MOB", -- "MOB" (3D am Gegner / Nameplate) | "CENTER" (Bildschirmmitte / Held)
    fctStyle = "FOUNTAIN", -- "FOUNTAIN" | "RISING" | "EXPLODE" | "SLIDE_RIGHT"
    fctFont = "RUSSO",     -- "RUSSO" | "ANTON" | "BANGERS" | "MORPHEUS" | "FRIZ" | "ARIAL" | "SKURRI"
    fctScale = 1.1,        -- 0.6 .. 4.0
    fctOffsetX = 0,        -- Manuelle X-Position relativ zum Gegner (-200 .. +250)
    fctOffsetY = 22,       -- Manuelle Y-Position relativ zum Gegner (-100 .. +180)
    fctSkillColor = "GOLD",-- Besondere Farbe für physische Skills ("GOLD" | "ORANGE" | "CYAN" | "CRIMSON")
    fctDimAutoAttacks = true, -- Normale Auto-Attacks dezent weiß & etwas kleiner als Skills
    fctPartyMode = "MINE_ONLY", -- "MINE_ONLY" | "SHOW_TAGGED" | "SHOW_ALL"
    fctCritGlow = true,    -- Goldener Starburst-Blitz hinter Crits
    fctCritSound = true,   -- Eigener Crit-Sound
    fctCritSoundStyle = "CUSTOM", -- "CUSTOM" | ...
    fctMuteBlizzardCrit = false,  -- Originalen WoW-Waffen-Crit-Sound stummschalten (MuteSoundFile)
    fctHideBlizzard = true,-- Blendet doppelte Standard-WoW-Schadenszahlen aus

    -- Hit / Miss / Parry Statistics Chat Window & Pie Chart
    hitStatsEnabled = true,
    hitStatsTabName = "Treffer %",
    pieShown = false,
    pieShowChatButton = true,
    pieMode = "SESSION", -- "SESSION" | "FIGHT"
    piePos = nil,
    pieBtnPos = nil,

    -- Player Portrait Out-of-Combat Transparency
    oocPortraitFade = true,      -- PlayerFrame außerhalb des Kampfes transparent machen
    oocPortraitAlpha = 30,       -- Sichtbarkeit außerhalb des Kampfes (0 = unsichtbar .. 100 = voll sichtbar)
    oocPortraitMouseover = true, -- Bei Mouseover über dem Portrait auf 100% aufblenden

    showMinimap = true,
    minimapAngle = 210,
}

NS.FCT_ANCHOR_MODES = {
    { key = "MOB",    label = "Direkt am Gegner (Nameplate / 3D)" },
    { key = "CENTER", label = "Bildschirmmitte (Am Helden)" },
}

NS.FCT_STYLES = {
    { key = "FOUNTAIN",    label = "Springbrunnen-Bogen (Hoch & Runter)" },
    { key = "RISING",      label = "Schnurgerade nach oben" },
    { key = "EXPLODE",     label = "360° Arcade-Explosion" },
    { key = "SLIDE_RIGHT", label = "Seitlich rauskatapultiert (->)" },
}

NS.FCT_FONTS = {
    { key = "RUSSO",    label = "Russo One (Modern Gaming)",  path = NS.MEDIA_PATH .. "Fonts\\RussoOne.ttf" },
    { key = "ANTON",    label = "Anton (Wuchtig / Lost Ark)", path = NS.MEDIA_PATH .. "Fonts\\Anton.ttf" },
    { key = "BANGERS",  label = "Bangers (Comic / Arcade)",   path = NS.MEDIA_PATH .. "Fonts\\Bangers.ttf" },
    { key = "MORPHEUS", label = "Morpheus (RPG)",             path = "Fonts\\MORPHEUS.TTF" },
    { key = "FRIZ",     label = "Friz Quadrata (WoW Klassisch)", path = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF" },
    { key = "ARIAL",    label = "Arial (Modern)",             path = "Fonts\\ARIALN.TTF" },
    { key = "SKURRI",   label = "Skurri (WoW Wuchtig)",       path = "Fonts\\skurri.ttf" },
}

NS.FCT_SKILL_COLORS = {
    { key = "GOLD",    label = "Gold-Gelb (Klassisch)", rgb = { 1.00, 0.84, 0.20 } },
    { key = "ORANGE",  label = "Glut-Orange",           rgb = { 1.00, 0.54, 0.16 } },
    { key = "CYAN",    label = "Energie-Türkis",        rgb = { 0.28, 0.94, 0.96 } },
    { key = "CRIMSON", label = "Blut-Karmesin",         rgb = { 1.00, 0.34, 0.36 } },
}

NS.FCT_PARTY_MODES = {
    { key = "MINE_ONLY",   label = "Nur eigene Zahlen (Mitspieler aus)" },
    { key = "SHOW_TAGGED", label = "Mitspieler markiert (Name & kleiner)" },
    { key = "SHOW_ALL",    label = "Alle Zahlen gleich anzeigen" },
}

NS.FCT_CRIT_SOUNDS = {
    { key = "CUSTOM",   label = "Custom Punch (Dein Sound)",       path = NS.MEDIA_PATH .. "Sounds\\crit_custom.ogg" },
    { key = "SLASH",    label = "Schwert-Hieb (Slash)",            path = NS.MEDIA_PATH .. "Sounds\\crit_slash.ogg" },
    { key = "SHATTER",  label = "Glas-Splitter (Shatter)",         path = NS.MEDIA_PATH .. "Sounds\\crit_shatter.ogg" },
    { key = "CLASH",    label = "Stahl-Aufprall (Clash)",          path = NS.MEDIA_PATH .. "Sounds\\crit_clash.ogg" },
    { key = "KATANA",   label = "Katana-Klang (Stahl)",            path = NS.MEDIA_PATH .. "Sounds\\crit_katana.ogg" },
    { key = "SLICE",    label = "Klingen-Schnitt (Slice)",         path = NS.MEDIA_PATH .. "Sounds\\crit_slice.ogg" },
    { key = "CHIME",    label = "Klingen-Glocke (Chime)",          path = NS.MEDIA_PATH .. "Sounds\\crit_chime.ogg" },
    { key = "DING",     label = "Metall-Ding (Glocke)",            path = NS.MEDIA_PATH .. "Sounds\\crit_ding.ogg" },
    { key = "WHIP",     label = "Peitschen-Hieb (Whip)",           path = NS.MEDIA_PATH .. "Sounds\\crit_whip.ogg" },
    { key = "THUD",     label = "Kurzer Punch (Thud)",             path = NS.MEDIA_PATH .. "Sounds\\crit_thud.ogg" },
    { key = "SMACK",    label = "Harter Schlag (Smack)",           path = NS.MEDIA_PATH .. "Sounds\\crit_smack.ogg" },
    { key = "SLAP",     label = "Knackiger Slap (Comic)",          path = NS.MEDIA_PATH .. "Sounds\\crit_slap.ogg" },
    { key = "BOING",    label = "Comic-Boing (Feder)",             path = NS.MEDIA_PATH .. "Sounds\\crit_boing.ogg" },
    { key = "HIT",      label = "Fighter-Treffer (Impact)",        path = NS.MEDIA_PATH .. "Sounds\\crit_hit.ogg" },
    { key = "BOOM",     label = "Schwere Explosion (Boom)",        path = NS.MEDIA_PATH .. "Sounds\\crit_boom.ogg" },
    { key = "BASSDROP", label = "Tiefer Bass-Drop (Kino)",         path = NS.MEDIA_PATH .. "Sounds\\crit_bassdrop.ogg" },
    { key = "IMPACT",   label = "Juicy Impact (Synth)",            path = NS.MEDIA_PATH .. "Sounds\\crit_impact.ogg" },
    { key = "BLADE",    label = "Klingen-Clang (Synth)",           path = NS.MEDIA_PATH .. "Sounds\\crit_blade.ogg" },
    { key = "ARCADE",   label = "Arcade-Pop (Synth)",              path = NS.MEDIA_PATH .. "Sounds\\crit_arcade.ogg" },
}

NS.TICK_MODES = {
    { key = "AUTO",     label = "Auto (Smart wie LoL)" },
    { key = "PCT10",    label = "10%-Schritte (immer 10 Segmente)" },
    { key = "STEP100",  label = "Alle 100 HP (Hauptstrich 500)" },
    { key = "STEP500",  label = "Alle 500 HP (Hauptstrich 2500)" },
    { key = "STEP1000", label = "Alle 1000 HP (Hauptstrich 5000)" },
    { key = "OFF",      label = "Aus (keine Striche)" },
}

NS.TEXT_FORMATS = {
    { key = "BOTH",    label = "Zahl + Prozent (1.420 • 78%)" },
    { key = "CURRENT", label = "Nur Zahl (1.420)" },
    { key = "CURMAX",  label = "Aktuell / Max (1.420 / 1.820)" },
    { key = "PERCENT", label = "Nur Prozent (78%)" },
}

NS.PARTY_COLOR = { 0.30, 0.78, 1.00 }

local function ApplyDefaults(target, defaults)
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(target[k]) ~= "table" then
                target[k] = {}
            end
            ApplyDefaults(target[k], v)
        elseif target[k] == nil then
            target[k] = v
        end
    end
end

function NS:Print(msg)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff44ccff[ForeverBars]|r " .. tostring(msg))
    end
end

-- =========================================================
-- Number & Health Formatting
-- =========================================================

function NS:FormatNumber(num)
    if not num then
        return ""
    end
    if num >= 1000000000 then
        return string.format("%.2fB", num / 1000000000)
    elseif num >= 1000000 then
        return string.format("%.2fM", num / 1000000)
    elseif num >= 100000 then
        return string.format("%.0fk", num / 1000)
    elseif num >= 10000 then
        return string.format("%.1fk", num / 1000)
    elseif num >= 1000 then
        local thousands = math.floor(num / 1000)
        local remainder = math.floor(num % 1000)
        return string.format("%d.%03d", thousands, remainder)
    end
    return tostring(math.floor(num + 0.5))
end

function NS:FormatHealthString(hp, maxHp)
    local fmt = (self.db and self.db.textFormat) or "BOTH"
    local pct = (maxHp and maxHp > 0) and math.floor((hp / maxHp) * 100 + 0.5) or 0

    if fmt == "PERCENT" then
        return string.format("%d%%", pct)
    elseif fmt == "CURRENT" then
        return self:FormatNumber(hp)
    elseif fmt == "CURMAX" then
        return self:FormatNumber(hp) .. " / " .. self:FormatNumber(maxHp)
    else
        return string.format("%s (%d%%)", self:FormatNumber(hp), pct)
    end
end

-- =========================================================
-- League-of-Legends Segment / Tick Calculation
-- Returns list of { ratio = 0..1, major = bool }
-- =========================================================

local MAX_TICKS = 24

function NS:ComputeTicks(maxHp)
    local mode = (self.db and self.db.tickMode) or "AUTO"
    if mode == "OFF" then
        return {}
    end

    local ticks = {}

    -- 10% mode (or automatic fallback when maxHp is a Secret Value)
    if mode == "PCT10" or not maxHp or maxHp <= 0 then
        for i = 1, 9 do
            table.insert(ticks, {
                ratio = i / 10,
                major = (i == 5),
            })
        end
        return ticks
    end

    local step = 100
    local majorEvery = 5

    if mode == "AUTO" then
        if maxHp <= 600 then
            step = 100; majorEvery = 5
        elseif maxHp <= 2500 then
            step = 250; majorEvery = 4 -- Major every 1000
        elseif maxHp <= 9000 then
            step = 500; majorEvery = 5 -- Major every 2500
        elseif maxHp <= 25000 then
            step = 1000; majorEvery = 5 -- Classic LoL 1k / 5k
        elseif maxHp <= 120000 then
            step = 5000; majorEvery = 5
        elseif maxHp <= 350000 then
            step = 25000; majorEvery = 4
        elseif maxHp <= 1200000 then
            step = 100000; majorEvery = 5
        elseif maxHp <= 6000000 then
            step = 500000; majorEvery = 5
        elseif maxHp <= 25000000 then
            step = 1000000; majorEvery = 5
        elseif maxHp <= 150000000 then
            step = 10000000; majorEvery = 5
        else
            step = 50000000; majorEvery = 5
        end
    elseif mode == "STEP100" then
        step = 100; majorEvery = 5
    elseif mode == "STEP500" then
        step = 500; majorEvery = 5
    elseif mode == "STEP1000" then
        step = 1000; majorEvery = 5
    end

    -- Prevent overcrowding on huge raid bosses: cleanly scale step up by 2x/5x
    while (maxHp / step) > (MAX_TICKS + 1) do
        if step == 100 then
            step = 250; majorEvery = 4
        elseif step == 250 then
            step = 500; majorEvery = 5
        elseif step == 500 then
            step = 1000; majorEvery = 5
        else
            step = step * 2
        end
    end

    local idx = 1
    local val = step
    while val < maxHp and #ticks < MAX_TICKS do
        table.insert(ticks, {
            ratio = val / maxHp,
            major = (idx % majorEvery == 0),
        })
        idx = idx + 1
        val = idx * step
    end

    return ticks
end

-- =========================================================
-- Armor-Shred Debuff Detection (Classic + WoW Forever DE/EN)
-- =========================================================

local ARMOR_SHRED_SPELL_IDS = {
    -- Sunder Armor / Rüstung zerreißen
    [7386] = true, [7405] = true, [8380] = true, [11596] = true, [11597] = true, [25225] = true,
    -- Expose Armor / Rüstung schwächen
    [8647] = true, [8649] = true, [8650] = true, [11197] = true, [11198] = true, [26866] = true,
    -- Faerie Fire & Feral / Feenfeuer
    [770] = true, [778] = true, [9749] = true, [9907] = true,
    [16857] = true, [17390] = true, [17391] = true, [17392] = true, [26993] = true, [27011] = true,
    -- Curse of Recklessness / Fluch der Tollkühnheit
    [704] = true, [7658] = true, [7659] = true, [11717] = true, [27226] = true,
    -- Annihilator / Melt Armor / Shatter / Corrosive / Sting
    [16928] = true, [19134] = true, [24391] = true, [35387] = true, [55749] = true,
}

local ARMOR_SHRED_KEYWORDS = {
    "sunder",
    "rüstung zerreißen",
    "expose armor",
    "rüstung schwächen",
    "faerie fire",
    "feenfeuer",
    "recklessness",
    "tollkühnheit",
    "shatter armor",
    "rüstungsbruch",
    "armor shred",
    "melt armor",
    "zerrissene rüstung",
    "geschwächte rüstung",
    "corrosive",
    "puncture armor",
}

local function MatchesArmorShredName(name)
    if not name then
        return false
    end
    local lower = string.lower(name)
    for _, kw in ipairs(ARMOR_SHRED_KEYWORDS) do
        if string.find(lower, kw, 1, true) then
            return true
        end
    end
    return false
end

function NS:HasArmorShred(unit)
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
            local spellId = SafeNumber(aura.spellId)
            if spellId and ARMOR_SHRED_SPELL_IDS[spellId] then
                return true
            end
            local auraName = SafeString(aura.name)
            if auraName and MatchesArmorShredName(auraName) then
                return true
            end
        end
    end
    return false
end

-- =========================================================
-- Player Portrait Out-of-Combat Transparency (Zero Taint)
-- =========================================================

function NS:InitPortraitFade()
    if self.portraitFrame then
        return
    end

    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:RegisterEvent("PLAYER_REGEN_ENABLED")

    local inCombat = SafeBool(UnitAffectingCombat and UnitAffectingCombat("player"))
    local currentAlpha = 1.0

    local function GetDesiredPortraitAlpha()
        if not NS.db or not NS.db.oocPortraitFade then
            return 1.0
        end
        if inCombat or SafeBool(UnitAffectingCombat and UnitAffectingCombat("player")) then
            return 1.0
        end
        if NS.db.oocPortraitMouseover ~= false and PlayerFrame and PlayerFrame.IsMouseOver then
            local okH, hovering = pcall(PlayerFrame.IsMouseOver, PlayerFrame)
            if okH and SafeBool(hovering) then
                return 1.0
            end
        end
        local pct = math.max(0, math.min(100, tonumber(NS.db.oocPortraitAlpha) or 30))
        return pct / 100.0
    end

    local function ApplyAlpha(alpha)
        if not PlayerFrame then
            return
        end
        if PlayerFrame.IsForbidden then
            local okF, forb = pcall(PlayerFrame.IsForbidden, PlayerFrame)
            if not okF or forb then
                return
            end
        end
        pcall(PlayerFrame.SetAlpha, PlayerFrame, alpha)
    end

    function NS:UpdatePortraitFade(instant)
        local target = GetDesiredPortraitAlpha()
        if instant then
            currentAlpha = target
            ApplyAlpha(currentAlpha)
        end
    end

    f:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            inCombat = true
        elseif event == "PLAYER_REGEN_ENABLED" then
            inCombat = false
        elseif event == "PLAYER_ENTERING_WORLD" then
            inCombat = SafeBool(UnitAffectingCombat and UnitAffectingCombat("player"))
            currentAlpha = GetDesiredPortraitAlpha()
            ApplyAlpha(currentAlpha)
        end
    end)

    f:SetScript("OnUpdate", function(_, elapsed)
        if not PlayerFrame or not NS.db then
            return
        end
        local target = GetDesiredPortraitAlpha()
        if math.abs(currentAlpha - target) > 0.004 then
            -- Fast snap-in when entering combat/hovering, smooth glide-out when leaving combat
            local speed = (target > currentAlpha) and 6.5 or 3.2
            if currentAlpha < target then
                currentAlpha = math.min(target, currentAlpha + elapsed * speed)
            else
                currentAlpha = math.max(target, currentAlpha - elapsed * speed)
            end
            ApplyAlpha(currentAlpha)
        elseif currentAlpha ~= target then
            currentAlpha = target
            ApplyAlpha(currentAlpha)
        end
    end)

    self.portraitFrame = f
    self:UpdatePortraitFade(true)
end

-- =========================================================
-- Initialization & Slash Commands
-- =========================================================

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("ADDON_LOADED")
initFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        if type(_G.ForeverBarsDB) ~= "table" then
            _G.ForeverBarsDB = {}
        end
        ApplyDefaults(_G.ForeverBarsDB, DEFAULTS)
        NS.db = _G.ForeverBarsDB

        if not NS.db.migratedFonts130 then
            local old = NS.db.fctFont
            if old == "SKURRI" or old == "FRIZ" or old == "ARIAL" or old == "MORPHEUS" then
                NS.db.fctFont = "RUSSO"
            end
            NS.db.migratedFonts130 = true
        end

        if not NS.db.migratedMobAnchor160 then
            NS.db.fctAnchorMode = "MOB"
            if NS.db.fctOffsetX == 60 then
                NS.db.fctOffsetX = 0
                NS.db.fctOffsetY = 22
            end
            NS.db.migratedMobAnchor160 = true
        end

        if not NS.db.migratedCustomCrit1100 then
            NS.db.fctCritSoundStyle = "CUSTOM"
            NS.db.fctCritSound = true
            NS.db.migratedCustomCrit1100 = true
        end

        if NS.InitNameplates then
            NS:InitNameplates()
        end
        if NS.InitCombatText then
            NS:InitCombatText()
        end
        if NS.InitHitStatsChat then
            NS:InitHitStatsChat()
        end
        if NS.InitHitStatsPieChart then
            NS:InitHitStatsPieChart()
        end
        if NS.InitPortraitFade then
            NS:InitPortraitFade()
        end
        if NS.InitConfigUI then
            NS:InitConfigUI()
        end
        if NS.InitBlizzardOptions then
            NS:InitBlizzardOptions()
        end
        if NS.InitMinimapButton then
            NS:InitMinimapButton()
        end

        NS:Print("geladen! Klicke auf das Minimap-Icon, nutze |cffffd100/fb|r oder |cffffd100ESC -> Optionen -> AddOns -> ForeverBars|r.")
    end
end)

SLASH_FOREVERBARS1 = "/fb"
SLASH_FOREVERBARS2 = "/foreverbars"
SlashCmdList["FOREVERBARS"] = function(msg)
    local cmd, rest = string.match(strtrim(msg or ""), "^(%S*)%s*(.-)$")
    cmd = string.lower(cmd or "")
    rest = string.lower(strtrim(rest or ""))

    if cmd == "" or cmd == "config" or cmd == "demo" then
        if NS.ToggleConfigUI then
            NS:ToggleConfigUI()
        end
    elseif cmd == "options" or cmd == "optionen" or cmd == "settings" then
        if NS.OpenBlizzardOptions then
            NS:OpenBlizzardOptions()
        end
    elseif cmd == "portrait" or cmd == "alpha" then
        local pct = tonumber(rest)
        if pct then
            pct = math.max(0, math.min(100, math.floor(pct + 0.5)))
            NS.db.oocPortraitFade = true
            NS.db.oocPortraitAlpha = pct
            if NS.UpdatePortraitFade then NS:UpdatePortraitFade(true) end
            if NS.SyncAllOptionControls then NS:SyncAllOptionControls() end
            NS:Print(string.format("Portrait-Sichtbarkeit außerhalb des Kampfes: |cff44ccff%d%%|r", pct))
        else
            NS:Print("Nutzung: |cffffd100/fb portrait 0|r bis |cffffd100100|r (z. B. 30 für 30% Sichtbarkeit).")
        end
    elseif cmd == "pie" or cmd == "kuchen" or cmd == "chart" then
        if NS.TogglePieChart then
            NS:TogglePieChart()
        end
    elseif cmd == "stats" or cmd == "treffer" then
        if rest == "reset" or rest == "clear" then
            if NS.ResetHitStats then NS:ResetHitStats() end
            NS:Print("Treffer-Statistik wurde zurückgesetzt.")
        else
            NS.db.hitStatsEnabled = true
            if NS.EnsureHitStatsChatWindow then
                local cf = NS:EnsureHitStatsChatWindow(true)
                if cf then
                    NS:RenderHitStatsChat(true)
                else
                    NS:Print("Im Kampf kann kein neues Chat-Fenster erstellt werden — bitte kurz außer Kampf versuchen.")
                end
            end
            if NS.SyncAllOptionControls then NS:SyncAllOptionControls() end
        end
    elseif cmd == "minimap" then
        NS.db.showMinimap = not NS.db.showMinimap
        if NS.UpdateMinimapVisibility then
            NS:UpdateMinimapVisibility()
        end
        if NS.SyncAllOptionControls then
            NS:SyncAllOptionControls()
        end
        NS:Print("Minimap-Icon: " .. (NS.db.showMinimap and "|cff55ff55AN|r" or "|cffff5555AUS|r"))
    elseif cmd == "mode" or cmd == "ticks" then
        local map = {
            auto = "AUTO", ["10%"] = "PCT10", pct10 = "PCT10",
            ["100"] = "STEP100", ["500"] = "STEP500", ["1000"] = "STEP1000", off = "OFF", aus = "OFF",
        }
        if map[rest] then
            NS.db.tickMode = map[rest]
            NS:RefreshAllNameplates()
            if NS.SyncAllOptionControls then NS:SyncAllOptionControls() end
            NS:Print("Staffelung gesetzt auf: " .. map[rest])
        else
            NS:Print("Nutzung: |cffffd100/fb mode auto|10%|100|500|1000|off|r")
        end
    elseif cmd == "text" then
        local map = { both = "BOTH", num = "CURRENT", curmax = "CURMAX", pct = "PERCENT" }
        if map[rest] then
            NS.db.textFormat = map[rest]
            NS:RefreshAllNameplates()
            if NS.SyncAllOptionControls then NS:SyncAllOptionControls() end
            NS:Print("HP-Text Format gesetzt auf: " .. map[rest])
        else
            NS:Print("Nutzung: |cffffd100/fb text both|num|curmax|pct|r")
        end
    else
        NS:Print("Befehle: |cffffd100/fb|r (Vorschau), |cffffd100/fb options|r (WoW-Optionen), |cffffd100/fb minimap|r, |cffffd100/fb mode auto|10%|100|500|1000|off|r, |cffffd100/fb text both|num|curmax|pct|r")
    end
end
