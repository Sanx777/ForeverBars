local _, NS = ...

-- =========================================================
-- Shared UI Control Helpers
-- =========================================================

local syncedControls = {}

local function CreateCheckbox(parent, label, x, y, getVal, setVal)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    cb:SetPoint("TOPLEFT", x, y)
    cb.text = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cb.text:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    cb.text:SetText(label)

    local function sync()
        cb:SetChecked(getVal() and true or false)
    end
    cb:SetScript("OnShow", sync)
    cb:SetScript("OnClick", function(self)
        setVal(self:GetChecked() and true or false)
        NS:RefreshAllNameplates()
        NS:SyncAllOptionControls()
    end)
    table.insert(syncedControls, sync)
    sync()
    return cb
end

local function CreateBtn(parent, text, w, h, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w, h)
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
end

local function FindLabel(list, key)
    for _, item in ipairs(list) do
        if item.key == key then
            return item.label
        end
    end
    return list[1].label
end

-- =========================================================
-- Sleek Taint-Free Custom Dropdown Menu (Works in /fb & Options)
-- =========================================================

local dropdownBlocker = nil
local dropdownMenu = nil
local dropdownOwner = nil

local function CloseActiveDropdown()
    if dropdownMenu then
        dropdownMenu:Hide()
    end
    if dropdownBlocker then
        dropdownBlocker:Hide()
    end
    dropdownOwner = nil
end

local function EnsureDropdownPopup()
    if dropdownMenu then
        return dropdownMenu
    end

    dropdownBlocker = CreateFrame("Button", "ForeverBarsDropdownBlocker", UIParent)
    dropdownBlocker:SetAllPoints(UIParent)
    dropdownBlocker:SetFrameStrata("TOOLTIP")
    dropdownBlocker:SetFrameLevel(90)
    dropdownBlocker:EnableMouse(true)
    dropdownBlocker:RegisterForClicks("LeftButtonDown", "RightButtonDown")
    dropdownBlocker:SetScript("OnClick", CloseActiveDropdown)
    dropdownBlocker:Hide()

    local menu = CreateFrame("Frame", "ForeverBarsDropdownMenu", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    menu:SetFrameStrata("TOOLTIP")
    menu:SetFrameLevel(100)
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    if menu.SetBackdrop then
        menu:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1.5,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        menu:SetBackdropColor(0.06, 0.08, 0.12, 0.98)
        menu:SetBackdropBorderColor(0.30, 0.72, 0.96, 1.0)
    end
    menu.rows = {}
    menu:Hide()

    dropdownMenu = menu
    return menu
end

local function CreateDropdown(parent, w, h, list, getKey, onSelect)
    local btn = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    btn:SetSize(w, h)
    if btn.SetBackdrop then
        btn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        btn:SetBackdropColor(0.10, 0.12, 0.17, 0.96)
        btn:SetBackdropBorderColor(0.28, 0.44, 0.62, 0.95)
    end

    local label = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", btn, "LEFT", 8, 0)
    label:SetPoint("RIGHT", btn, "RIGHT", -22, 0)
    label:SetJustifyH("LEFT")
    if label.SetWordWrap then
        label:SetWordWrap(false)
    end
    btn.label = label

    local arrow = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    arrow:SetPoint("RIGHT", btn, "RIGHT", -7, 0)
    arrow:SetText("|cff44ccffv|r")
    btn.arrow = arrow

    btn:SetScript("OnEnter", function(self)
        if self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(0.40, 0.80, 1.00, 1.0)
        end
    end)
    btn:SetScript("OnLeave", function(self)
        if self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(0.28, 0.44, 0.62, 0.95)
        end
    end)
    btn:SetScript("OnHide", function(self)
        if dropdownOwner == self then
            CloseActiveDropdown()
        end
    end)

    local function sync()
        btn.label:SetText(FindLabel(list, getKey()))
    end
    table.insert(syncedControls, sync)
    sync()

    btn:SetScript("OnClick", function(self)
        if dropdownOwner == self and dropdownMenu and dropdownMenu:IsShown() then
            CloseActiveDropdown()
            return
        end

        local menu = EnsureDropdownPopup()
        local rowH = 22
        local pad = 4
        local cols = (#list > 10) and 2 or 1
        local rowsPerCol = math.ceil(#list / cols)
        local colGap = (cols > 1) and 6 or 0
        local colW = (cols > 1) and math.max(205, math.floor(w * 0.92)) or math.max(w, 190)
        local menuW = (colW * cols) + (colGap * (cols - 1)) + (pad * 2)
        local menuH = (rowsPerCol * rowH) + (pad * 2)
        menu:SetSize(menuW, menuH)

        local activeKey = getKey()
        for i, item in ipairs(list) do
            local row = menu.rows[i]
            if not row then
                row = CreateFrame("Button", nil, menu)
                row:SetHeight(rowH)
                local hl = row:CreateTexture(nil, "BACKGROUND")
                hl:SetAllPoints(row)
                hl:SetColorTexture(0.24, 0.58, 0.88, 0.36)
                hl:Hide()
                row.hl = hl

                local txt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                txt:SetPoint("LEFT", row, "LEFT", 8, 0)
                txt:SetPoint("RIGHT", row, "RIGHT", -8, 0)
                txt:SetJustifyH("LEFT")
                if txt.SetWordWrap then
                    txt:SetWordWrap(false)
                end
                row.txt = txt

                row:SetScript("OnEnter", function(r) r.hl:Show() end)
                row:SetScript("OnLeave", function(r) r.hl:Hide() end)
                menu.rows[i] = row
            end

            local colIdx = math.floor((i - 1) / rowsPerCol)
            local rowIdx = (i - 1) % rowsPerCol
            local xOff = pad + (colIdx * (colW + colGap))
            local yOff = -pad - (rowIdx * rowH)

            row:ClearAllPoints()
            row:SetSize(colW, rowH)
            row:SetPoint("TOPLEFT", menu, "TOPLEFT", xOff, yOff)
            row.hl:Hide()

            if item.key == activeKey then
                row.txt:SetText("|cff44ccff> " .. item.label .. "|r")
            else
                row.txt:SetText("|cffe2e8f0  " .. item.label .. "|r")
            end

            row:SetScript("OnClick", function()
                CloseActiveDropdown()
                onSelect(item.key, item)
                NS:SyncAllOptionControls()
            end)
            row:Show()
        end

        for i = #list + 1, #menu.rows do
            menu.rows[i]:Hide()
        end

        -- Open downward by default, or upward if too close to bottom of screen
        menu:ClearAllPoints()
        local btnBottom = self:GetBottom() or 300
        if btnBottom < (menuH + 16) then
            menu:SetPoint("BOTTOMLEFT", self, "TOPLEFT", 0, 2)
        else
            menu:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -2)
        end

        dropdownOwner = self
        dropdownBlocker:Show()
        menu:Show()
    end)

    return btn
end

function NS:SyncAllOptionControls()
    for _, fn in ipairs(syncedControls) do
        pcall(fn)
    end
end

-- =========================================================
-- Reusable Section Builders (Shared between /fb & Options)
-- =========================================================

local function BuildBarSettingsControls(container, startY)
    local tickLabel = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    tickLabel:SetPoint("TOPLEFT", 18, startY)
    tickLabel:SetText("LoL-Staffelung:")

    local tickBtn = CreateDropdown(container, 275, 22, NS.TICK_MODES,
        function() return NS.db.tickMode or "AUTO" end,
        function(key)
            NS.db.tickMode = key
            NS:RefreshAllNameplates()
        end
    )
    tickBtn:SetPoint("LEFT", tickLabel, "RIGHT", 12, 0)

    local textLabel = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    textLabel:SetPoint("TOPLEFT", 18, startY - 30)
    textLabel:SetText("HP-Anzeige:")

    local textBtn = CreateDropdown(container, 275, 22, NS.TEXT_FORMATS,
        function() return NS.db.textFormat or "BOTH" end,
        function(key)
            NS.db.textFormat = key
            NS:RefreshAllNameplates()
        end
    )
    textBtn:SetPoint("LEFT", textLabel, "RIGHT", 25, 0)

    local fontLabel = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fontLabel:SetPoint("TOPLEFT", 18, startY - 60)
    fontLabel:SetText("Schriftgröße:")

    local fMinus = CreateBtn(container, "-", 28, 22, function()
        NS.db.fontSize = math.max(7, (NS.db.fontSize or 9) - 1)
        NS:RefreshAllNameplates()
        NS:SyncAllOptionControls()
    end)
    fMinus:SetPoint("LEFT", fontLabel, "RIGHT", 20, 0)

    local fontVal = container:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fontVal:SetSize(48, 20)
    fontVal:SetPoint("LEFT", fMinus, "RIGHT", 4, 0)
    fontVal:SetJustifyH("CENTER")
    table.insert(syncedControls, function()
        fontVal:SetText((NS.db.fontSize or 9) .. " px")
    end)

    local fPlus = CreateBtn(container, "+", 28, 22, function()
        NS.db.fontSize = math.min(18, (NS.db.fontSize or 9) + 1)
        NS:RefreshAllNameplates()
        NS:SyncAllOptionControls()
    end)
    fPlus:SetPoint("LEFT", fontVal, "RIGHT", 4, 0)

    local posLabel = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    posLabel:SetPoint("TOPLEFT", 18, startY - 90)
    posLabel:SetText("Welle Pos (X):")

    local posLeft = CreateBtn(container, "<-", 30, 22, function()
        NS.db.waveOffsetX = math.max(-24, (NS.db.waveOffsetX or 11) - 2)
        NS:RefreshAllNameplates()
        NS:SyncAllOptionControls()
    end)
    posLeft:SetPoint("LEFT", posLabel, "RIGHT", 14, 0)

    local posVal = container:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    posVal:SetSize(46, 20)
    posVal:SetPoint("LEFT", posLeft, "RIGHT", 2, 0)
    posVal:SetJustifyH("CENTER")
    table.insert(syncedControls, function()
        posVal:SetText(string.format("%+d px", NS.db.waveOffsetX or 11))
    end)

    local posRight = CreateBtn(container, "->", 30, 22, function()
        NS.db.waveOffsetX = math.min(36, (NS.db.waveOffsetX or 11) + 2)
        NS:RefreshAllNameplates()
        NS:SyncAllOptionControls()
    end)
    posRight:SetPoint("LEFT", posVal, "RIGHT", 2, 0)

    local widthLabel = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    widthLabel:SetPoint("LEFT", posRight, "RIGHT", 12, 0)
    widthLabel:SetText("Breite:")

    local wMinus = CreateBtn(container, "-", 24, 22, function()
        NS.db.waveWidth = math.max(12, (NS.db.waveWidth or 32) - 4)
        NS:RefreshAllNameplates()
        NS:SyncAllOptionControls()
    end)
    wMinus:SetPoint("LEFT", widthLabel, "RIGHT", 6, 0)

    local wVal = container:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    wVal:SetSize(40, 20)
    wVal:SetPoint("LEFT", wMinus, "RIGHT", 2, 0)
    wVal:SetJustifyH("CENTER")
    table.insert(syncedControls, function()
        wVal:SetText((NS.db.waveWidth or 32) .. "px")
    end)

    local wPlus = CreateBtn(container, "+", 24, 22, function()
        NS.db.waveWidth = math.min(64, (NS.db.waveWidth or 32) + 4)
        NS:RefreshAllNameplates()
        NS:SyncAllOptionControls()
    end)
    wPlus:SetPoint("LEFT", wVal, "RIGHT", 2, 0)

    CreateCheckbox(container, "HP-Zahlen auf Namensplaketten anzeigen", 14, startY - 122,
        function() return NS.db.showHealthText end,
        function(v) NS.db.showHealthText = v end
    )
    CreateCheckbox(container, "Gruppenmitglieder-HP-Bar in Hellblau färben (Shift+V)", 14, startY - 148,
        function() return NS.db.partyLightBlue end,
        function(v) NS.db.partyLightBlue = v end
    )
    CreateCheckbox(container, "Schwimmendes Balken-Ende + Schadens-Nachlauf", 14, startY - 174,
        function() return NS.db.liquidWave end,
        function(v) NS.db.liquidWave = v end
    )
    CreateCheckbox(container, "Wellen-Animation bei 100% HP deaktivieren", 32, startY - 200,
        function() return NS.db.hideWaveAtFull ~= false end,
        function(v) NS.db.hideWaveAtFull = v end
    )
    CreateCheckbox(container, "Zerrissene Bar + Riss-Schild bei Armor-Shred", 14, startY - 226,
        function() return NS.db.armorShatter end,
        function(v) NS.db.armorShatter = v end
    )
    CreateCheckbox(container, "HP-Bar wackelt & blitzt auf bei kritischen Treffern (Crit)", 14, startY - 252,
        function() return NS.db.critShake end,
        function(v) NS.db.critShake = v end
    )
    CreateCheckbox(container, "HP-Bar zerspringt in Splitter beim Tod des Gegners", 14, startY - 278,
        function() return NS.db.deathShatter ~= false end,
        function(v) NS.db.deathShatter = v end
    )
    CreateCheckbox(container, "Minimap-Icon oben rechts an der Karte anzeigen", 14, startY - 304,
        function() return NS.db.showMinimap end,
        function(v)
            NS.db.showMinimap = v
            if NS.UpdateMinimapVisibility then
                NS:UpdateMinimapVisibility()
            end
        end
    )
end

local function BuildCombatTextControls(container, startY)
    CreateCheckbox(container, "Satisfying Combat-Text aktivieren (Schadenszahlen)", 14, startY,
        function() return NS.db.fctEnabled ~= false end,
        function(v)
            NS.db.fctEnabled = v
            if NS.ApplyBlizzardFCTCVar then NS:ApplyBlizzardFCTCVar() end
        end
    )

    local anchorLabel = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    anchorLabel:SetPoint("TOPLEFT", 18, startY - 30)
    anchorLabel:SetText("Anker-Position:")

    local anchorBtn = CreateDropdown(container, 265, 22, NS.FCT_ANCHOR_MODES,
        function() return NS.db.fctAnchorMode or "MOB" end,
        function(key)
            NS.db.fctAnchorMode = key
        end
    )
    anchorBtn:SetPoint("LEFT", anchorLabel, "RIGHT", 10, 0)

    local styleLabel = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    styleLabel:SetPoint("TOPLEFT", 18, startY - 56)
    styleLabel:SetText("Flug-Animation:")

    local styleBtn = CreateDropdown(container, 265, 22, NS.FCT_STYLES,
        function() return NS.db.fctStyle or "FOUNTAIN" end,
        function(key)
            NS.db.fctStyle = key
            if NS.FirePreviewBurst then NS:FirePreviewBurst() end
        end
    )
    styleBtn:SetPoint("LEFT", styleLabel, "RIGHT", 10, 0)

    local fontLabel = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fontLabel:SetPoint("TOPLEFT", 18, startY - 82)
    fontLabel:SetText("Schriftart:")

    local fontBtn = CreateDropdown(container, 265, 22, NS.FCT_FONTS,
        function() return NS.db.fctFont or "RUSSO" end,
        function(key)
            NS.db.fctFont = key
            if NS.FirePreviewBurst then NS:FirePreviewBurst() end
        end
    )
    fontBtn:SetPoint("LEFT", fontLabel, "RIGHT", 36, 0)

    local scaleLabel = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    scaleLabel:SetPoint("TOPLEFT", 18, startY - 108)
    scaleLabel:SetText("Zahlen-Größe:")

    local sMinus = CreateBtn(container, "-", 28, 22, function()
        NS.db.fctScale = math.max(0.6, math.floor(((NS.db.fctScale or 1.1) - 0.2) * 10 + 0.5) / 10)
        NS:SyncAllOptionControls()
        if NS.FirePreviewBurst then NS:FirePreviewBurst() end
    end)
    sMinus:SetPoint("LEFT", scaleLabel, "RIGHT", 16, 0)

    local scaleVal = container:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    scaleVal:SetSize(56, 20)
    scaleVal:SetPoint("LEFT", sMinus, "RIGHT", 4, 0)
    scaleVal:SetJustifyH("CENTER")
    table.insert(syncedControls, function()
        scaleVal:SetText(string.format("%d%%", math.floor(((NS.db.fctScale or 1.1) * 100) + 0.5)))
    end)

    local sPlus = CreateBtn(container, "+", 28, 22, function()
        NS.db.fctScale = math.min(4.0, math.floor(((NS.db.fctScale or 1.1) + 0.2) * 10 + 0.5) / 10)
        NS:SyncAllOptionControls()
        if NS.FirePreviewBurst then NS:FirePreviewBurst() end
    end)
    sPlus:SetPoint("LEFT", scaleVal, "RIGHT", 4, 0)

    -- Manual Combat-Text X & Y Position Controls
    local posXLabel = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    posXLabel:SetPoint("TOPLEFT", 18, startY - 134)
    posXLabel:SetText("Position X:")

    local xLeft = CreateBtn(container, "<-", 26, 22, function()
        NS.db.fctOffsetX = math.max(-200, (NS.db.fctOffsetX or 0) - 10)
        NS:SyncAllOptionControls()
    end)
    xLeft:SetPoint("LEFT", posXLabel, "RIGHT", 10, 0)

    local xVal = container:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    xVal:SetSize(48, 20)
    xVal:SetPoint("LEFT", xLeft, "RIGHT", 2, 0)
    xVal:SetJustifyH("CENTER")
    table.insert(syncedControls, function()
        xVal:SetText(string.format("%+d px", NS.db.fctOffsetX or 0))
    end)

    local xRight = CreateBtn(container, "->", 26, 22, function()
        NS.db.fctOffsetX = math.min(250, (NS.db.fctOffsetX or 0) + 10)
        NS:SyncAllOptionControls()
    end)
    xRight:SetPoint("LEFT", xVal, "RIGHT", 2, 0)

    local posYLabel = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    posYLabel:SetPoint("LEFT", xRight, "RIGHT", 10, 0)
    posYLabel:SetText("Y:")

    local yDown = CreateBtn(container, "-", 22, 22, function()
        NS.db.fctOffsetY = math.max(-100, (NS.db.fctOffsetY or 22) - 10)
        NS:SyncAllOptionControls()
    end)
    yDown:SetPoint("LEFT", posYLabel, "RIGHT", 4, 0)

    local yVal = container:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    yVal:SetSize(40, 20)
    yVal:SetPoint("LEFT", yDown, "RIGHT", 2, 0)
    yVal:SetJustifyH("CENTER")
    table.insert(syncedControls, function()
        yVal:SetText(string.format("%+d", NS.db.fctOffsetY or 22))
    end)

    local yUp = CreateBtn(container, "+", 22, 22, function()
        NS.db.fctOffsetY = math.min(180, (NS.db.fctOffsetY or 22) + 10)
        NS:SyncAllOptionControls()
    end)
    yUp:SetPoint("LEFT", yVal, "RIGHT", 2, 0)

    local posReset = CreateBtn(container, "Mitte", 46, 22, function()
        NS.db.fctOffsetX = 0
        NS.db.fctOffsetY = 22
        NS:SyncAllOptionControls()
    end)
    posReset:SetPoint("LEFT", yUp, "RIGHT", 6, 0)

    local skillColLabel = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    skillColLabel:SetPoint("TOPLEFT", 18, startY - 160)
    skillColLabel:SetText("Skill-Farbe:")

    local skillColBtn = CreateDropdown(container, 265, 22, NS.FCT_SKILL_COLORS,
        function() return NS.db.fctSkillColor or "GOLD" end,
        function(key)
            NS.db.fctSkillColor = key
            if NS.FirePreviewBurst then NS:FirePreviewBurst() end
        end
    )
    skillColBtn:SetPoint("LEFT", skillColLabel, "RIGHT", 28, 0)

    local partyModeLabel = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    partyModeLabel:SetPoint("TOPLEFT", 18, startY - 186)
    partyModeLabel:SetText("Mitspieler:")

    local partyModeBtn = CreateDropdown(container, 265, 22, NS.FCT_PARTY_MODES,
        function() return NS.db.fctPartyMode or "MINE_ONLY" end,
        function(key)
            NS.db.fctPartyMode = key
            if NS.FirePreviewBurst then NS:FirePreviewBurst() end
        end
    )
    partyModeBtn:SetPoint("LEFT", partyModeLabel, "RIGHT", 28, 0)

    CreateCheckbox(container, "Auto-Attacks dezent weiß & kleiner als Skills anzeigen", 14, startY - 214,
        function() return NS.db.fctDimAutoAttacks ~= false end,
        function(v) NS.db.fctDimAutoAttacks = v end
    )
    CreateCheckbox(container, "Goldener Starburst-Lichtblitz hinter kritischen Treffern", 14, startY - 236,
        function() return NS.db.fctCritGlow ~= false end,
        function(v) NS.db.fctCritGlow = v end
    )
    local critSndCb = CreateCheckbox(container, "Crit-Sound:", 14, startY - 258,
        function() return NS.db.fctCritSound == true end,
        function(v)
            NS.db.fctCritSound = v
            if v and NS.PlayCritSound then NS:PlayCritSound() end
        end
    )

    local critSndBtn = CreateDropdown(container, 226, 22, NS.FCT_CRIT_SOUNDS,
        function() return NS.db.fctCritSoundStyle or "CUSTOM" end,
        function(key)
            NS.db.fctCritSoundStyle = key
            NS.db.fctCritSound = true
            if NS.PlayCritSound then NS:PlayCritSound() end
        end
    )
    critSndBtn:SetPoint("LEFT", critSndCb, "RIGHT", 76, 0)

    local critSndTest = CreateBtn(container, "Hören", 54, 22, function()
        if NS.PlayCritSound then NS:PlayCritSound() end
    end)
    critSndTest:SetPoint("LEFT", critSndBtn, "RIGHT", 6, 0)

    CreateCheckbox(container, "Originalen WoW-Crit-Sound stummschalten (MuteSoundFile)", 32, startY - 282,
        function() return NS.db.fctMuteBlizzardCrit == true end,
        function(v)
            NS.db.fctMuteBlizzardCrit = v
            if NS.ApplyBlizzardCritMute then NS:ApplyBlizzardCritMute() end
        end
    )
    CreateCheckbox(container, "Standard-WoW-Schadenszahlen ausblenden (keine Doppel-Zahlen)", 14, startY - 306,
        function() return NS.db.fctHideBlizzard ~= false end,
        function(v)
            NS.db.fctHideBlizzard = v
            if NS.ApplyBlizzardFCTCVar then NS:ApplyBlizzardFCTCVar() end
        end
    )

    local note = container:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("TOPLEFT", 18, startY - 334)
    note:SetPoint("RIGHT", -16, 0)
    note:SetJustifyH("LEFT")
    note:SetText("Hinweis: Mitspieler-Zahlen werden automatisch ausgeblendet oder kleiner mit [Name] in Klassenfarbe markiert (und zählen nie in deine Treffer-%). Für 3D-Zahlen am Mob [V] aktivieren.")
end

local function BuildHitStatsControls(container, startY)
    CreateCheckbox(container, "Treffer-Statistik Chat-Tab (\"Treffer %\") automatisch pflegen", 14, startY,
        function() return NS.db.hitStatsEnabled ~= false end,
        function(v)
            NS.db.hitStatsEnabled = v
            if v and NS.EnsureHitStatsChatWindow then
                NS:EnsureHitStatsChatWindow(false)
                NS:RenderHitStatsChat(true)
            end
        end
    )

    CreateCheckbox(container, "1-Klick \"% Kuchen\"-Button oben rechts am Chat anzeigen", 14, startY - 26,
        function() return NS.db.pieShowChatButton ~= false end,
        function(v)
            NS.db.pieShowChatButton = v
            if NS.UpdatePieChatButtonVisibility then NS:UpdatePieChatButtonVisibility() end
        end
    )

    local pieBtn = CreateBtn(container, "Kuchendiagramm anzeigen", 180, 24, function()
        if NS.TogglePieChart then
            NS:TogglePieChart()
        end
    end)
    pieBtn:SetPoint("TOPLEFT", 18, startY - 58)
    table.insert(syncedControls, function()
        local shown = NS.pieFrame and NS.pieFrame:IsShown()
        pieBtn:SetText(shown and "Kuchendiagramm ausblenden" or "Kuchendiagramm anzeigen")
    end)

    local openBtn = CreateBtn(container, "Chat-Tab öffnen", 118, 24, function()
        NS.db.hitStatsEnabled = true
        if NS.EnsureHitStatsChatWindow then
            local cf = NS:EnsureHitStatsChatWindow(true)
            if cf then
                NS:RenderHitStatsChat(true)
            else
                NS:Print("Im Kampf kann kein neues Chat-Fenster erstellt werden — bitte kurz außer Kampf klicken.")
            end
        end
        NS:SyncAllOptionControls()
    end)
    openBtn:SetPoint("LEFT", pieBtn, "RIGHT", 6, 0)

    local resetBtn = CreateBtn(container, "Reset (0)", 88, 24, function()
        if NS.ResetHitStats then
            NS:ResetHitStats()
        end
        NS:Print("Treffer-Statistik wurde zurückgesetzt.")
    end)
    resetBtn:SetPoint("LEFT", openBtn, "RIGHT", 6, 0)

    local box = CreateFrame("Frame", nil, container, BackdropTemplateMixin and "BackdropTemplate" or nil)
    box:SetSize(410, 146)
    box:SetPoint("TOPLEFT", 18, startY - 92)
    if box.SetBackdrop then
        box:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        box:SetBackdropColor(0.05, 0.06, 0.09, 0.94)
        box:SetBackdropBorderColor(0.24, 0.34, 0.46, 1.0)
    end

    local summaryText = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    summaryText:SetPoint("TOPLEFT", 12, -10)
    summaryText:SetPoint("BOTTOMRIGHT", -12, 10)
    summaryText:SetJustifyH("LEFT")
    summaryText:SetJustifyV("TOP")

    table.insert(syncedControls, function()
        if not NS.GetHitStatsSummary then
            return
        end
        local s, fg = NS:GetHitStatsSummary()
        local function p(part, tot)
            return (tot and tot > 0) and ((part / tot) * 100.0) or 0
        end
        if not s or s.total == 0 then
            summaryText:SetText(
                "|cff44ccffLive-Übersicht (Session):|r\n\n" ..
                "Noch keine Angriffe aufgezeichnet.\n" ..
                "Sobald du Gegner angreifst, aktualisieren sich der Chat-Tab\n" ..
                "|cff44ccff[Treffer %]|r und das |cff66ff88Kuchendiagramm|r live!"
            )
        else
            local otherTotal = (s.blocks or 0) + (s.other or 0)
            local txt = string.format(
                "|cff44ccffSession gesamt (%d Angriffe):|r\n" ..
                "  |cff55ff55• Treffer (Hit):|r     %d  (%.1f%%)   |cffffd100[Crit: %d • %.1f%%]|r\n" ..
                "  |cffff5555• Verfehlt (Miss):|r   %d  (%.1f%%)\n" ..
                "  |cffffaa33• Pariert (Parry):|r   %d  (%.1f%%)\n" ..
                "  |cff66ccff• Ausgewichen:|r       %d  (%.1f%%)\n" ..
                "  |cffbbbbbb• Geblockt/Sonst.:|r   %d  (%.1f%%)",
                s.total,
                s.hits, p(s.hits, s.total), s.crits, p(s.crits, s.total),
                s.misses, p(s.misses, s.total),
                s.parries, p(s.parries, s.total),
                s.dodges, p(s.dodges, s.total),
                otherTotal, p(otherTotal, s.total)
            )
            if fg and fg.total > 0 then
                txt = txt .. string.format(
                    "\n\n|cff99aabbLetzter Kampf (%d):|r Hit %.1f%% | Miss %.1f%% | Parry %.1f%%",
                    fg.total, p(fg.hits, fg.total), p(fg.misses, fg.total), p(fg.parries, fg.total)
                )
            end
            summaryText:SetText(txt)
        end
    end)

    local tip = container:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    tip:SetPoint("TOPLEFT", 18, startY - 248)
    tip:SetPoint("RIGHT", -16, 0)
    tip:SetJustifyH("LEFT")
    tip:SetText("Tipp: Klicke oben rechts am Chat auf \"% Kuchen\" (oder tippe /fb pie), um das Kuchendiagramm jederzeit mit einem Klick an- und auszuschalten! Rechtsklick auf den Button setzt die Statistik zurück.")
end

local function BuildPortraitControls(container, startY)
    CreateCheckbox(container, "Eigenes Portrait (PlayerFrame) außerhalb des Kampfes ausblenden", 14, startY,
        function() return NS.db.oocPortraitFade ~= false end,
        function(v)
            NS.db.oocPortraitFade = v
            if NS.UpdatePortraitFade then NS:UpdatePortraitFade(false) end
        end
    )

    local alphaLabel = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    alphaLabel:SetPoint("TOPLEFT", 18, startY - 38)
    alphaLabel:SetText("Sichtbarkeit außer Kampf (0–100%):")

    local alphaVal = container:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    alphaVal:SetPoint("LEFT", alphaLabel, "RIGHT", 10, 0)
    table.insert(syncedControls, function()
        local pct = math.max(0, math.min(100, tonumber(NS.db.oocPortraitAlpha) or 30))
        if pct == 0 then
            alphaVal:SetText("|cffff88660% (Unsichtbar)|r")
        elseif pct == 100 then
            alphaVal:SetText("|cff66ff88100% (Voll sichtbar)|r")
        else
            alphaVal:SetText(string.format("|cff44ccff%d%%|r", pct))
        end
    end)

    -- Smooth 0..100% Slider
    local slider = CreateFrame("Slider", nil, container, BackdropTemplateMixin and "BackdropTemplate" or nil)
    slider:SetOrientation("HORIZONTAL")
    slider:SetSize(320, 16)
    slider:SetPoint("TOPLEFT", 20, startY - 64)
    slider:SetMinMaxValues(0, 100)
    slider:SetValueStep(5)
    slider:SetObeyStepOnDrag(true)
    if slider.SetBackdrop then
        slider:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        slider:SetBackdropColor(0.10, 0.12, 0.16, 0.95)
        slider:SetBackdropBorderColor(0.32, 0.42, 0.56, 1.0)
    end
    local thumb = slider:CreateTexture(nil, "OVERLAY")
    thumb:SetSize(14, 18)
    thumb:SetColorTexture(0.32, 0.78, 1.00, 1.0)
    slider:SetThumbTexture(thumb)

    local lowLbl = slider:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    lowLbl:SetPoint("TOPLEFT", slider, "BOTTOMLEFT", 0, -2)
    lowLbl:SetText("0% (Unsichtbar)")

    local highLbl = slider:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    highLbl:SetPoint("TOPRIGHT", slider, "BOTTOMRIGHT", 0, -2)
    highLbl:SetText("100% (Voll)")

    local updatingSlider = false
    slider:SetScript("OnValueChanged", function(_, value)
        if updatingSlider then return end
        local pct = math.max(0, math.min(100, math.floor(value + 0.5)))
        NS.db.oocPortraitAlpha = pct
        NS.db.oocPortraitFade = true
        if NS.UpdatePortraitFade then NS:UpdatePortraitFade(true) end
        NS:SyncAllOptionControls()
    end)
    table.insert(syncedControls, function()
        updatingSlider = true
        slider:SetValue(math.max(0, math.min(100, tonumber(NS.db.oocPortraitAlpha) or 30)))
        updatingSlider = false
    end)

    -- Quick Presets (0%, 20%, 40%, 60%, 100%)
    local presets = { 0, 20, 40, 60, 100 }
    local prevBtn = nil
    for _, pct in ipairs(presets) do
        local b = CreateBtn(container, pct .. "%", 58, 22, function()
            NS.db.oocPortraitAlpha = pct
            NS.db.oocPortraitFade = true
            if NS.UpdatePortraitFade then NS:UpdatePortraitFade(true) end
            NS:SyncAllOptionControls()
        end)
        if not prevBtn then
            b:SetPoint("TOPLEFT", 20, startY - 102)
        else
            b:SetPoint("LEFT", prevBtn, "RIGHT", 6, 0)
        end
        prevBtn = b
    end

    CreateCheckbox(container, "Bei Mauszeiger über dem Portrait auf 100% aufblenden", 14, startY - 138,
        function() return NS.db.oocPortraitMouseover ~= false end,
        function(v)
            NS.db.oocPortraitMouseover = v
            if NS.UpdatePortraitFade then NS:UpdatePortraitFade(false) end
        end
    )

    local pNote = container:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    pNote:SetPoint("TOPLEFT", 18, startY - 174)
    pNote:SetPoint("RIGHT", -16, 0)
    pNote:SetJustifyH("LEFT")
    pNote:SetText("Sobald du einen Kampf startest, blendet dein Portrait sofort wieder auf 100% ein. Änderungen am Regler siehst du direkt live an deinem Portrait!")
end

-- =========================================================
-- Quick Settings & Interactive Live Preview Panel (/fb)
-- =========================================================

local DEMO_SCHOOLS = { 1, 4, 16, 32, 2, 8, 64 }

function NS:InitConfigUI()
    if self.configFrame then
        return
    end

    local panel = CreateFrame("Frame", "ForeverBarsConfigFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    panel:SetSize(454, 622)
    panel:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)

    if panel.SetBackdrop then
        panel:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 2,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        panel:SetBackdropColor(0.07, 0.08, 0.11, 0.96)
        panel:SetBackdropBorderColor(0.28, 0.72, 0.96, 1.0)
    end

    if UISpecialFrames then
        table.insert(UISpecialFrames, "ForeverBarsConfigFrame")
    end

    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 14, -12)
    title:SetText("|cff44ccffForeverBars|r v" .. (NS.VERSION or "1.2.0"))

    local closeBtn = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", -2, -2)

    -- Live Interactive Preview Box
    local prevBox = CreateFrame("Frame", nil, panel, BackdropTemplateMixin and "BackdropTemplate" or nil)
    prevBox:SetSize(422, 134)
    prevBox:SetPoint("TOPLEFT", 16, -38)
    if prevBox.SetBackdrop then
        prevBox:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        prevBox:SetBackdropColor(0.04, 0.05, 0.07, 0.95)
        prevBox:SetBackdropBorderColor(0.22, 0.28, 0.38, 1.0)
    end

    local prevHeader = prevBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    prevHeader:SetPoint("TOPLEFT", 10, -8)
    prevHeader:SetText("Live-Vorschau (HP-Balken + Satisfying Combat-Text testen!):")

    local barAnchor = CreateFrame("Frame", nil, prevBox, BackdropTemplateMixin and "BackdropTemplate" or nil)
    barAnchor:SetSize(250, 22)
    barAnchor:SetPoint("TOP", prevBox, "TOP", 0, -34)
    if barAnchor.SetBackdrop then
        barAnchor:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        barAnchor:SetBackdropColor(0.10, 0.04, 0.04, 0.95)
        barAnchor:SetBackdropBorderColor(0, 0, 0, 1)
    end

    local demo = CreateFrame("Frame", nil, barAnchor)
    demo:SetAllPoints(barAnchor)
    demo.maxHp = 2400
    demo.hp = 1850
    demo.trailRatio = 1850 / 2400
    demo.trailHold = 0
    demo.shattered = false
    demo.previewKind = "hostile"
    demo.shakeTime = 0
    demo.shakeDuration = 0.34
    demo.waveClock = 0

    demo.trail = demo:CreateTexture(nil, "ARTWORK", nil, 0)
    demo.trail:SetPoint("TOPLEFT", 1, -1)
    demo.trail:SetPoint("BOTTOMLEFT", 1, 1)
    demo.trail:SetColorTexture(1.0, 0.42, 0.25, 0.60)

    demo.fill = demo:CreateTexture(nil, "ARTWORK", nil, 1)
    demo.fill:SetPoint("TOPLEFT", 1, -1)
    demo.fill:SetPoint("BOTTOMLEFT", 1, 1)
    demo.fill:SetColorTexture(0.84, 0.14, 0.16, 1.0)

    demo.wave = demo:CreateTexture(nil, "ARTWORK", nil, 3)
    demo.wave:SetPoint("TOPRIGHT", demo.fill, "TOPRIGHT", 11, 0)
    demo.wave:SetPoint("BOTTOMRIGHT", demo.fill, "BOTTOMRIGHT", 11, 0)
    demo.wave:SetWidth(32)
    demo.wave:SetTexture(NS.WAVE_FRAMES[1])

    demo.ticks = {}
    for i = 1, 26 do
        local t = demo:CreateTexture(nil, "ARTWORK", nil, 4)
        t:SetColorTexture(0, 0, 0, 0.78)
        t:Hide()
        demo.ticks[i] = t
    end

    demo.shatter = demo:CreateTexture(nil, "OVERLAY", nil, 2)
    demo.shatter:SetAllPoints(demo)
    demo.shatter:SetTexture(NS.SHATTER_TEX)
    demo.shatter:Hide()

    demo.shatterIcon = demo:CreateTexture(nil, "OVERLAY", nil, 4)
    demo.shatterIcon:SetSize(20, 20)
    demo.shatterIcon:SetPoint("RIGHT", demo, "LEFT", -4, 0)
    pcall(demo.shatterIcon.SetTexture, demo.shatterIcon, NS.SHATTER_ICON, "CLAMP", "CLAMP", "NEAREST")
    demo.shatterIcon:Hide()

    demo.critFlash = demo:CreateTexture(nil, "OVERLAY", nil, 5)
    demo.critFlash:SetPoint("TOPLEFT", -2, 2)
    demo.critFlash:SetPoint("BOTTOMRIGHT", 2, -2)
    demo.critFlash:SetColorTexture(1.0, 0.85, 0.30, 0)
    demo.critFlash:Hide()

    demo.text = demo:CreateFontString(nil, "OVERLAY")
    demo.text:SetPoint("CENTER", 0, 0)
    demo.text:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    demo.text:SetTextColor(1, 1, 1, 1)

    panel.demo = demo
    panel.barAnchor = barAnchor

    local function GetDemoScreenCenter()
        local bx, by = barAnchor:GetCenter()
        local bScale = barAnchor:GetEffectiveScale()
        local uiScale = UIParent:GetEffectiveScale()
        if bx and by and uiScale > 0 then
            local r = bScale / uiScale
            return bx * r, by * r, barAnchor:GetWidth() * r, barAnchor:GetHeight() * r
        end
        return nil
    end

    function NS:RefreshPreviewBar()
        if not panel.demo or not self.db then
            return
        end
        local d = panel.demo
        local ratio = math.max(0.01, math.min(1.0, d.hp / d.maxHp))
        local w = barAnchor:GetWidth() - 2
        local h = barAnchor:GetHeight() - 2

        d.fill:SetWidth(math.max(1, w * ratio))
        local wr, wg, wb
        if d.previewKind == "party" and self.db.partyLightBlue then
            wr, wg, wb = 0.40, 0.85, 1.00
            d.fill:SetColorTexture(NS.PARTY_COLOR[1], NS.PARTY_COLOR[2], NS.PARTY_COLOR[3], 1.0)
            d.wave:SetVertexColor(wr, wg, wb, 0.95)
            d.trail:SetColorTexture(0.55, 0.90, 1.00, 0.58)
        elseif d.previewKind == "neutral" then
            wr, wg, wb = 1.00, 0.90, 0.18
            d.fill:SetColorTexture(0.92, 0.78, 0.12, 1.0)
            d.wave:SetVertexColor(wr, wg, wb, 0.95)
            d.trail:SetColorTexture(1.00, 0.94, 0.45, 0.58)
        else
            wr, wg, wb = 1.00, 0.22, 0.20
            d.fill:SetColorTexture(0.84, 0.14, 0.16, 1.0)
            d.wave:SetVertexColor(wr, wg, wb, 0.95)
            d.trail:SetColorTexture(1.00, 0.45, 0.28, 0.58)
        end
        d.lastColorR, d.lastColorG, d.lastColorB = wr, wg, wb

        local offsetX = (self.db.waveOffsetX or 11)
        d.wave:ClearAllPoints()
        d.wave:SetPoint("TOPRIGHT", d.fill, "TOPRIGHT", offsetX, 0)
        d.wave:SetPoint("BOTTOMRIGHT", d.fill, "BOTTOMRIGHT", offsetX, 0)

        local isFull = (d.hp >= d.maxHp) or (ratio >= 0.999)
        local isZero = (d.hp <= 0)
        if self.db.liquidWave and not isZero and not (self.db.hideWaveAtFull ~= false and isFull) then
            d.wave:Show()
        else
            d.wave:Hide()
        end

        local tickList = self:ComputeTicks(d.maxHp)
        for i = 1, 26 do
            local tex = d.ticks[i]
            local spec = tickList[i]
            if spec then
                local xOff = math.floor(w * spec.ratio + 0.5)
                tex:ClearAllPoints()
                if spec.major then
                    tex:SetWidth(2)
                    tex:SetColorTexture(0, 0, 0, 0.94)
                    tex:SetPoint("TOPLEFT", d, "TOPLEFT", xOff, -1)
                    tex:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", xOff, 1)
                else
                    tex:SetWidth(1)
                    tex:SetColorTexture(0, 0, 0, 0.72)
                    tex:SetPoint("TOPLEFT", d, "TOPLEFT", xOff + 1, -1)
                    tex:SetHeight(math.floor(h * 0.65))
                end
                tex:Show()
            else
                tex:Hide()
            end
        end

        local showShatter = self.db.armorShatter and d.shattered
        d.shatter:SetShown(showShatter)
        d.shatterIcon:SetShown(showShatter)

        if self.db.showHealthText then
            d.text:SetFont("Fonts\\FRIZQT__.TTF", (self.db.fontSize or 9) + 1, "OUTLINE")
            d.text:SetText(self:FormatHealthString(d.hp, d.maxHp))
            d.text:Show()
        else
            d.text:Hide()
        end
    end

    demo:SetScript("OnUpdate", function(self, elapsed)
        if not panel:IsShown() then
            return
        end
        if NS.db and NS.db.liquidWave and self.wave:IsShown() then
            self.waveClock = self.waveClock + elapsed
            local idx = (math.floor(self.waveClock / 0.08) % #NS.WAVE_FRAMES) + 1
            self.wave:SetTexture(NS.WAVE_FRAMES[idx])
            local baseW = (NS.db.waveWidth or 32)
            self.wave:SetWidth(math.max(8, baseW + math.sin(self.waveClock * 5.0) * math.min(4.5, baseW * 0.14)))
        end

        local curRatio = self.hp / self.maxHp
        if NS.db and NS.db.liquidWave and self.trailRatio > curRatio + 0.003 then
            if self.trailHold and self.trailHold > 0 then
                self.trailHold = self.trailHold - elapsed
            else
                local diff = self.trailRatio - curRatio
                local drainSpeed = math.max(0.18, diff * 1.45)
                self.trailRatio = math.max(curRatio, self.trailRatio - elapsed * drainSpeed)
            end
            local w = barAnchor:GetWidth() - 2
            self.trail:SetWidth(math.max(1, w * self.trailRatio))
            self.trail:Show()
        else
            self.trail:Hide()
        end

        if self.shakeTime > 0 then
            self.shakeTime = self.shakeTime - elapsed
            if self.shakeTime <= 0 then
                self.shakeTime = 0
                self.critFlash:Hide()
                self:ClearAllPoints()
                self:SetAllPoints(barAnchor)
            else
                local p = self.shakeTime / self.shakeDuration
                local amp = 5.0 * p
                local ox = math.sin(self.shakeTime * 75.0) * amp
                local oy = math.cos(self.shakeTime * 55.0) * (amp * 0.5)
                self:ClearAllPoints()
                self:SetPoint("TOPLEFT", barAnchor, "TOPLEFT", ox, oy)
                self:SetPoint("BOTTOMRIGHT", barAnchor, "BOTTOMRIGHT", ox, oy)
                self.critFlash:SetColorTexture(1.0, 0.85, 0.28, 0.45 * p)
                self.critFlash:Show()
            end
        end
    end)

    local function TriggerDemoHit(isCrit, school, hitKind, partyMeta)
        if not demo:IsShown() then demo:Show() end
        local dmg = isCrit and math.random(920, 1890) or (hitKind == "AUTO" and math.random(120, 230) or math.random(320, 640))
        demo.trailRatio = math.max(demo.trailRatio, demo.hp / demo.maxHp)
        demo.trailHold = 0.18
        demo.hp = math.max(120, demo.hp - math.floor(demo.maxHp * (isCrit and 0.22 or 0.10)))
        if isCrit and not partyMeta and NS.db.critShake then
            demo.shakeTime = demo.shakeDuration
        end
        NS:RefreshPreviewBar()

        local cx, cy = GetDemoScreenCenter()
        if cx and cy and NS.SpawnCombatNumber then
            NS:SpawnCombatNumber(cx, cy + 12, dmg, isCrit, false, school or DEMO_SCHOOLS[math.random(#DEMO_SCHOOLS)], nil, hitKind or "SKILL", nil, true, partyMeta)
        end
    end

    function NS:FirePreviewBurst()
        if not panel:IsShown() then
            return
        end
        local seq = {
            { school = 1,  kind = "AUTO",  crit = false },
            { school = 1,  kind = "SKILL", crit = false },
            { school = 8,  kind = "SKILL", crit = false },
            { school = 32, kind = "SKILL", crit = true  },
        }
        if NS.db and NS.db.fctPartyMode == "SHOW_TAGGED" then
            table.insert(seq, 3, {
                school = 16,
                kind = "SKILL",
                crit = false,
                partyMeta = { isParty = true, name = "Kael", classFile = "MAGE" },
            })
        end
        for i, item in ipairs(seq) do
            C_Timer.After((i - 1) * 0.14, function()
                if panel:IsShown() then
                    TriggerDemoHit(item.crit, item.school, item.kind, item.partyMeta)
                end
            end)
        end
    end

    local hitBtn = CreateBtn(prevBox, "Treffer", 64, 22, function()
        TriggerDemoHit(false)
    end)
    hitBtn:SetPoint("BOTTOMLEFT", 8, 34)

    local critBtn = CreateBtn(prevBox, "CRIT!", 56, 22, function()
        TriggerDemoHit(true, 4)
    end)
    critBtn:SetPoint("LEFT", hitBtn, "RIGHT", 4, 0)

    local comboBtn = CreateBtn(prevBox, "Kombo x5", 74, 22, function()
        demo.hp = demo.maxHp
        demo.trailRatio = 1.0
        demo:Show()
        NS:RefreshPreviewBar()
        local seq = {
            { school = 1,  kind = "AUTO",  crit = false }, -- Auto-Attack (Weiß)
            { school = 1,  kind = "BLEED", crit = false }, -- Blutung (Rötlich-Weiß)
            { school = 8,  kind = "SKILL", crit = false }, -- Gift/Natur (Grün)
            { school = 16, kind = "SKILL", crit = false }, -- Magie (Blau)
            { school = 1,  kind = "SKILL", crit = true  }, -- Physischer Skill-CRIT! (Skill-Farbe)
        }
        for i, item in ipairs(seq) do
            C_Timer.After((i - 1) * 0.17, function()
                if panel:IsShown() then
                    TriggerDemoHit(item.crit, item.school, item.kind)
                end
            end)
        end
    end)
    comboBtn:SetPoint("LEFT", critBtn, "RIGHT", 4, 0)

    local shredBtn = CreateBtn(prevBox, "Armor", 56, 22, function()
        if not demo:IsShown() then demo:Show() end
        demo.shattered = not demo.shattered
        NS:RefreshPreviewBar()
    end)
    shredBtn:SetPoint("LEFT", comboBtn, "RIGHT", 4, 0)

    local killBtn = CreateBtn(prevBox, "Tod!", 54, 22, function()
        local cx, cy, bw, bh = GetDemoScreenCenter()
        if cx and cy and NS.SpawnBarShatterEffect then
            NS:SpawnBarShatterEffect(cx, cy, bw, bh, demo.lastColorR, demo.lastColorG, demo.lastColorB, true)
        end
        demo:Hide()
        C_Timer.After(0.75, function()
            if panel:IsShown() then
                demo.hp = demo.maxHp
                demo.trailRatio = 1.0
                demo.shattered = false
                demo:Show()
                NS:RefreshPreviewBar()
            end
        end)
    end)
    killBtn:SetPoint("LEFT", shredBtn, "RIGHT", 4, 0)

    local resetBtn = CreateBtn(prevBox, "Reset", 62, 22, function()
        demo.hp = demo.maxHp
        demo.trailRatio = 1.0
        demo.shattered = false
        demo:Show()
        NS:RefreshPreviewBar()
    end)
    resetBtn:SetPoint("LEFT", killBtn, "RIGHT", 4, 0)

    local partyBtn = CreateBtn(prevBox, "Farbe wechseln: Gegner (Rot) / Neutral (Gelb) / Gruppe (Hellblau)", 406, 20, function()
        if not demo:IsShown() then demo:Show() end
        if demo.previewKind == "hostile" then
            demo.previewKind = "neutral"
        elseif demo.previewKind == "neutral" then
            demo.previewKind = "party"
        else
            demo.previewKind = "hostile"
        end
        NS:RefreshPreviewBar()
    end)
    partyBtn:SetPoint("BOTTOMLEFT", 8, 8)

    -- =========================================================
    -- 4 Clean Tabs: [HP-Balken] | [Combat-Text] | [Portrait] | [Treffer-Chat]
    -- =========================================================
    local tabBars = CreateFrame("Frame", nil, panel)
    tabBars:SetPoint("TOPLEFT", 0, -210)
    tabBars:SetPoint("BOTTOMRIGHT", 0, 26)
    BuildBarSettingsControls(tabBars, -4)

    local tabFCT = CreateFrame("Frame", nil, panel)
    tabFCT:SetPoint("TOPLEFT", 0, -210)
    tabFCT:SetPoint("BOTTOMRIGHT", 0, 26)
    BuildCombatTextControls(tabFCT, -4)
    tabFCT:Hide()

    local tabPortrait = CreateFrame("Frame", nil, panel)
    tabPortrait:SetPoint("TOPLEFT", 0, -210)
    tabPortrait:SetPoint("BOTTOMRIGHT", 0, 26)
    BuildPortraitControls(tabPortrait, -4)
    tabPortrait:Hide()

    local tabStats = CreateFrame("Frame", nil, panel)
    tabStats:SetPoint("TOPLEFT", 0, -210)
    tabStats:SetPoint("BOTTOMRIGHT", 0, 26)
    BuildHitStatsControls(tabStats, -4)
    tabStats:Hide()

    local tabBtnBars, tabBtnFCT, tabBtnPortrait, tabBtnStats
    local function SelectTab(which)
        tabBars:SetShown(which == "BARS")
        tabFCT:SetShown(which == "FCT")
        tabPortrait:SetShown(which == "PORTRAIT")
        tabStats:SetShown(which == "STATS")
        if which == "BARS" then tabBtnBars:Disable() else tabBtnBars:Enable() end
        if which == "FCT" then tabBtnFCT:Disable() else tabBtnFCT:Enable() end
        if which == "PORTRAIT" then tabBtnPortrait:Disable() else tabBtnPortrait:Enable() end
        if which == "STATS" then tabBtnStats:Disable() else tabBtnStats:Enable() end
    end

    tabBtnBars = CreateBtn(panel, "HP-Balken", 101, 24, function()
        SelectTab("BARS")
    end)
    tabBtnBars:SetPoint("TOPLEFT", 16, -180)

    tabBtnFCT = CreateBtn(panel, "Combat-Text", 101, 24, function()
        SelectTab("FCT")
    end)
    tabBtnFCT:SetPoint("LEFT", tabBtnBars, "RIGHT", 6, 0)

    tabBtnPortrait = CreateBtn(panel, "Portrait", 101, 24, function()
        SelectTab("PORTRAIT")
    end)
    tabBtnPortrait:SetPoint("LEFT", tabBtnFCT, "RIGHT", 6, 0)

    tabBtnStats = CreateBtn(panel, "Treffer-Chat", 101, 24, function()
        SelectTab("STATS")
        NS:SyncAllOptionControls()
    end)
    tabBtnStats:SetPoint("LEFT", tabBtnPortrait, "RIGHT", 6, 0)
    SelectTab("BARS")

    local hint = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("BOTTOMLEFT", 16, 10)
    hint:SetPoint("BOTTOMRIGHT", -16, 10)
    hint:SetJustifyH("LEFT")
    hint:SetText("Tipps: Gegner [V], Gruppe [Shift+V]. Auch unter ESC -> Optionen -> AddOns -> ForeverBars.")

    panel:SetScript("OnShow", function()
        NS:SyncAllOptionControls()
        NS:RefreshPreviewBar()
    end)

    panel:Hide()
    self.configFrame = panel
end

function NS:ToggleConfigUI()
    if not self.configFrame then
        self:InitConfigUI()
    end
    if self.configFrame:IsShown() then
        self.configFrame:Hide()
    else
        self.configFrame:Show()
    end
end

-- =========================================================
-- Native WoW Options Integration (ESC -> Optionen -> AddOns)
-- =========================================================

function NS:InitBlizzardOptions()
    if self.blizzOptionsFrame then
        return
    end

    local opt = CreateFrame("Frame", "ForeverBarsBlizzOptionsPanel", UIParent)
    opt.name = "ForeverBars"

    local title = opt:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -14)
    title:SetText("|cff44ccffForeverBars|r v" .. (NS.VERSION or "1.2.0"))

    local desc = opt:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    desc:SetText("LoL-gestaffelte Nameplates, Wellen-Kante, Armor-Shred, Tod-Zerspringen & wuchtiger Combat-Text.")

    -- Sub-tabs inside Blizzard Options so everything fits cleanly without clipping!
    local optBars = CreateFrame("Frame", nil, opt)
    optBars:SetPoint("TOPLEFT", 0, -86)
    optBars:SetPoint("BOTTOMRIGHT", 0, 0)
    BuildBarSettingsControls(optBars, -4)

    local optFCT = CreateFrame("Frame", nil, opt)
    optFCT:SetPoint("TOPLEFT", 0, -86)
    optFCT:SetPoint("BOTTOMRIGHT", 0, 0)
    BuildCombatTextControls(optFCT, -4)
    optFCT:Hide()

    local optPortrait = CreateFrame("Frame", nil, opt)
    optPortrait:SetPoint("TOPLEFT", 0, -86)
    optPortrait:SetPoint("BOTTOMRIGHT", 0, 0)
    BuildPortraitControls(optPortrait, -4)
    optPortrait:Hide()

    local optStats = CreateFrame("Frame", nil, opt)
    optStats:SetPoint("TOPLEFT", 0, -86)
    optStats:SetPoint("BOTTOMRIGHT", 0, 0)
    BuildHitStatsControls(optStats, -4)
    optStats:Hide()

    local obBars, obFCT, obPortrait, obStats
    local function SwitchOptTab(which)
        optBars:SetShown(which == "BARS")
        optFCT:SetShown(which == "FCT")
        optPortrait:SetShown(which == "PORTRAIT")
        optStats:SetShown(which == "STATS")
        if which == "BARS" then obBars:Disable() else obBars:Enable() end
        if which == "FCT" then obFCT:Disable() else obFCT:Enable() end
        if which == "PORTRAIT" then obPortrait:Disable() else obPortrait:Enable() end
        if which == "STATS" then obStats:Disable() else obStats:Enable() end
    end

    obBars = CreateBtn(opt, "HP-Balken", 96, 24, function() SwitchOptTab("BARS") end)
    obBars:SetPoint("TOPLEFT", 16, -54)

    obFCT = CreateBtn(opt, "Combat-Text", 96, 24, function() SwitchOptTab("FCT") end)
    obFCT:SetPoint("LEFT", obBars, "RIGHT", 5, 0)

    obPortrait = CreateBtn(opt, "Portrait", 82, 24, function() SwitchOptTab("PORTRAIT") end)
    obPortrait:SetPoint("LEFT", obFCT, "RIGHT", 5, 0)

    obStats = CreateBtn(opt, "Treffer-Chat", 96, 24, function()
        SwitchOptTab("STATS")
        NS:SyncAllOptionControls()
    end)
    obStats:SetPoint("LEFT", obPortrait, "RIGHT", 5, 0)

    local openDemoBtn = CreateBtn(opt, "Live-Vorschau (/fb)", 135, 24, function()
        NS:ToggleConfigUI()
    end)
    openDemoBtn:SetPoint("LEFT", obStats, "RIGHT", 10, 0)
    SwitchOptTab("BARS")

    opt:SetScript("OnShow", function()
        NS:SyncAllOptionControls()
    end)

    self.blizzOptionsFrame = opt

    if Settings and Settings.RegisterCanvasLayoutCategory then
        local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, opt, "ForeverBars", "ForeverBars")
        if ok and category then
            category.ID = "ForeverBars"
            pcall(Settings.RegisterAddOnCategory, category)
            self.settingsCategory = category
        end
    elseif InterfaceOptions_AddCategory then
        pcall(InterfaceOptions_AddCategory, opt)
    end
end

function NS:OpenBlizzardOptions()
    if InCombatLockdown and InCombatLockdown() then
        self:Print("Im Kampf können die Blizzard-Optionen nicht geöffnet werden — öffne stattdessen /fb.")
        self:ToggleConfigUI()
        return
    end
    if Settings and Settings.OpenToCategory and self.settingsCategory then
        local id = (self.settingsCategory.GetID and self.settingsCategory:GetID()) or self.settingsCategory.ID
        if id then
            pcall(Settings.OpenToCategory, id)
            return
        end
    elseif InterfaceOptionsFrame_OpenToCategory and self.blizzOptionsFrame then
        pcall(InterfaceOptionsFrame_OpenToCategory, self.blizzOptionsFrame)
        pcall(InterfaceOptionsFrame_OpenToCategory, self.blizzOptionsFrame)
        return
    end
    self:ToggleConfigUI()
end

-- =========================================================
-- Draggable Minimap Icon (Top-Right Map Rim)
-- =========================================================

local function UpdateMinimapButtonPosition(btn)
    if not btn or not Minimap then
        return
    end
    local deg = (NS.db and NS.db.minimapAngle) or 210
    local rad = math.rad(deg)
    local radius = ((Minimap:GetWidth() or 140) / 2) + 5
    local x = math.cos(rad) * radius
    local y = math.sin(rad) * radius
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

function NS:UpdateMinimapVisibility()
    if not self.minimapButton then
        return
    end
    if self.db and self.db.showMinimap == false then
        self.minimapButton:Hide()
    else
        UpdateMinimapButtonPosition(self.minimapButton)
        self.minimapButton:Show()
    end
end

function NS:InitMinimapButton()
    if self.minimapButton or not Minimap then
        return
    end

    local btn = CreateFrame("Button", "ForeverBarsMinimapButton", Minimap)
    btn:SetSize(31, 31)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:SetMovable(true)
    btn:EnableMouse(true)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
    btn:RegisterForDrag("LeftButton")

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(20, 20)
    bg:SetPoint("CENTER", 0, 1)
    bg:SetColorTexture(0.06, 0.08, 0.12, 0.92)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("CENTER", 0, 1)
    pcall(icon.SetTexture, icon, NS.MEDIA_PATH .. "icon.png", "CLAMP", "CLAMP", "NEAREST")
    if btn.CreateMaskTexture and icon.AddMaskTexture then
        local mask = btn:CreateMaskTexture()
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(icon)
        icon:AddMaskTexture(mask)
    end
    btn.icon = icon

    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT", 0, 0)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(btn)
    hl:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    hl:SetBlendMode("ADD")

    btn:SetScript("OnClick", function(_, mouseBtn)
        if mouseBtn == "MiddleButton" or (mouseBtn == "LeftButton" and IsShiftKeyDown and IsShiftKeyDown()) then
            if NS.TogglePieChart then NS:TogglePieChart() end
        elseif mouseBtn == "RightButton" then
            NS:OpenBlizzardOptions()
        else
            NS:ToggleConfigUI()
        end
    end)

    btn:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local scale = Minimap:GetEffectiveScale()
            local cx, cy = GetCursorPosition()
            cx, cy = cx / scale, cy / scale
            local mx, my = Minimap:GetCenter()
            if mx and my then
                local deg = math.deg(math.atan2(cy - my, cx - mx))
                NS.db.minimapAngle = deg
                UpdateMinimapButtonPosition(self)
            end
        end)
    end)

    btn:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
    end)

    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("|cff44ccffForeverBars|r v" .. (NS.VERSION or "1.2.0"))
        GameTooltip:AddLine("Staffelung: " .. FindLabel(NS.TICK_MODES, (NS.db and NS.db.tickMode) or "AUTO"), 0.9, 0.9, 0.9)
        GameTooltip:AddLine("Combat-Text: " .. ((NS.db and NS.db.fctEnabled ~= false) and "|cff55ff55AN|r" or "|cffff5555AUS|r"), 0.9, 0.9, 0.9)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Linksklick: Live-Vorschau & Schnellmenü", 0.55, 0.90, 1.0)
        GameTooltip:AddLine("Shift+Klick / Mittelklick: Kuchendiagramm", 0.55, 0.96, 0.72)
        GameTooltip:AddLine("Rechtsklick: WoW-Optionen öffnen", 0.55, 0.90, 1.0)
        GameTooltip:AddLine("Ziehen: Position an der Minimap ändern", 0.65, 0.65, 0.65)
        GameTooltip:Show()
    end)

    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    self.minimapButton = btn
    self:UpdateMinimapVisibility()
end
