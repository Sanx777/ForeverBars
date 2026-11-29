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

local function CycleKey(list, currentKey)
    for i, item in ipairs(list) do
        if item.key == currentKey then
            local nextItem = list[(i % #list) + 1]
            return nextItem.key, nextItem.label
        end
    end
    return list[1].key, list[1].label
end

function NS:SyncAllOptionControls()
    for _, fn in ipairs(syncedControls) do
        pcall(fn)
    end
end

-- =========================================================
-- Quick Settings & Interactive Live Preview Panel (/fb)
-- =========================================================

function NS:InitConfigUI()
    if self.configFrame then
        return
    end

    local panel = CreateFrame("Frame", "ForeverBarsConfigFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    panel:SetSize(446, 592)
    panel:SetPoint("CENTER", UIParent, "CENTER", 0, 30)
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
    title:SetText("|cff44ccffForeverBars|r — Nameplate HP-Balken")

    local closeBtn = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", -2, -2)

    -- Live Interactive Preview Bar
    local prevBox = CreateFrame("Frame", nil, panel, BackdropTemplateMixin and "BackdropTemplate" or nil)
    prevBox:SetSize(414, 134)
    prevBox:SetPoint("TOPLEFT", 16, -40)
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
    prevHeader:SetText("Live-Vorschau (teste alle Effekte direkt hier!):")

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
    demo.previewKind = "hostile" -- "hostile" | "neutral" | "party"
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
    demo.wave:SetPoint("TOPRIGHT", demo.fill, "TOPRIGHT", 13, 0)
    demo.wave:SetPoint("BOTTOMRIGHT", demo.fill, "BOTTOMRIGHT", 13, 0)
    demo.wave:SetWidth(38)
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

        -- Live wave manual X-offset & width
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

    local hitBtn = CreateBtn(prevBox, "Treffer -15%", 78, 22, function()
        if not demo:IsShown() then demo:Show() end
        demo.trailRatio = math.max(demo.trailRatio, demo.hp / demo.maxHp)
        demo.trailHold = 0.18
        demo.hp = math.max(120, demo.hp - math.floor(demo.maxHp * 0.15))
        NS:RefreshPreviewBar()
    end)
    hitBtn:SetPoint("BOTTOMLEFT", 8, 34)

    local critBtn = CreateBtn(prevBox, "CRIT!", 58, 22, function()
        if not demo:IsShown() then demo:Show() end
        demo.trailRatio = math.max(demo.trailRatio, demo.hp / demo.maxHp)
        demo.trailHold = 0.18
        demo.hp = math.max(120, demo.hp - math.floor(demo.maxHp * 0.28))
        if NS.db.critShake then
            demo.shakeTime = demo.shakeDuration
        end
        NS:RefreshPreviewBar()
    end)
    critBtn:SetPoint("LEFT", hitBtn, "RIGHT", 4, 0)

    local shredBtn = CreateBtn(prevBox, "Armor", 62, 22, function()
        if not demo:IsShown() then demo:Show() end
        demo.shattered = not demo.shattered
        NS:RefreshPreviewBar()
    end)
    shredBtn:SetPoint("LEFT", critBtn, "RIGHT", 4, 0)

    local killBtn = CreateBtn(prevBox, "Tod! (Zerspringt)", 112, 22, function()
        local bx, by = barAnchor:GetCenter()
        local bw, bh = barAnchor:GetWidth(), barAnchor:GetHeight()
        local bScale = barAnchor:GetEffectiveScale()
        local uiScale = UIParent:GetEffectiveScale()
        if bx and by and uiScale > 0 and NS.SpawnBarShatterEffect then
            local r = bScale / uiScale
            NS:SpawnBarShatterEffect(bx * r, by * r, bw * r, bh * r, demo.lastColorR, demo.lastColorG, demo.lastColorB)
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

    local resetBtn = CreateBtn(prevBox, "Reset", 68, 22, function()
        demo.hp = demo.maxHp
        demo.trailRatio = 1.0
        demo.shattered = false
        demo:Show()
        NS:RefreshPreviewBar()
    end)
    resetBtn:SetPoint("LEFT", killBtn, "RIGHT", 4, 0)

    local partyBtn = CreateBtn(prevBox, "Wechseln: Gegner (Rot) / Neutral (Gelb) / Gruppe (Hellblau)", 398, 20, function()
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

    -- Shared Settings Builder for both /fb panel and Blizzard Options
    local function BuildSettingsControls(container, startY)
        local tickLabel = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        tickLabel:SetPoint("TOPLEFT", 18, startY)
        tickLabel:SetText("LoL-Staffelung:")

        local tickBtn = CreateBtn(container, "", 275, 22, function()
            local nextKey = CycleKey(NS.TICK_MODES, NS.db.tickMode or "AUTO")
            NS.db.tickMode = nextKey
            NS:RefreshAllNameplates()
            NS:SyncAllOptionControls()
        end)
        tickBtn:SetPoint("LEFT", tickLabel, "RIGHT", 12, 0)
        table.insert(syncedControls, function()
            tickBtn:SetText(FindLabel(NS.TICK_MODES, NS.db.tickMode or "AUTO"))
        end)

        local textLabel = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        textLabel:SetPoint("TOPLEFT", 18, startY - 30)
        textLabel:SetText("HP-Anzeige:")

        local textBtn = CreateBtn(container, "", 275, 22, function()
            local nextKey = CycleKey(NS.TEXT_FORMATS, NS.db.textFormat or "BOTH")
            NS.db.textFormat = nextKey
            NS:RefreshAllNameplates()
            NS:SyncAllOptionControls()
        end)
        textBtn:SetPoint("LEFT", textLabel, "RIGHT", 25, 0)
        table.insert(syncedControls, function()
            textBtn:SetText(FindLabel(NS.TEXT_FORMATS, NS.db.textFormat or "BOTH"))
        end)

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

        -- Manual Wave X-Position & Width controls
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
            local v = NS.db.waveOffsetX or 11
            posVal:SetText(string.format("%+d px", v))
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
    self._BuildSettingsControls = BuildSettingsControls

    BuildSettingsControls(panel, -190)

    local hint = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("BOTTOMLEFT", 16, 12)
    hint:SetPoint("BOTTOMRIGHT", -16, 12)
    hint:SetJustifyH("LEFT")
    hint:SetText("Tipps: Gegner-Balken [V], Gruppen-Balken [Shift+V]. Auch unter ESC -> Optionen -> AddOns.")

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
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("|cff44ccffForeverBars|r v" .. (NS.VERSION or "1.0.0"))

    local desc = opt:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    desc:SetText("LoL-gestaffelte Nameplate-HP-Balken, HP-Zahlen, Hellblau für Gruppe, Wellen-Kante, Armor-Shred & Crit-Shake.")

    if self._BuildSettingsControls then
        self._BuildSettingsControls(opt, -74)
    end

    local openDemoBtn = CreateBtn(opt, "Live-Vorschau-Fenster öffnen (/fb)", 240, 26, function()
        NS:ToggleConfigUI()
    end)
    openDemoBtn:SetPoint("TOPLEFT", 18, -420)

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
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")

    -- Dark circular background
    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(20, 20)
    bg:SetPoint("CENTER", 0, 1)
    bg:SetColorTexture(0.06, 0.08, 0.12, 0.92)

    -- ForeverBars Icon inside Minimap rim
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

    -- Classic Blizzard circular Minimap border & hover highlight
    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT", 0, 0)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(btn)
    hl:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    hl:SetBlendMode("ADD")

    btn:SetScript("OnClick", function(_, mouseBtn)
        if mouseBtn == "RightButton" then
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
        GameTooltip:AddLine("|cff44ccffForeverBars|r v" .. (NS.VERSION or "1.0.0"))
        GameTooltip:AddLine("Staffelung: " .. FindLabel(NS.TICK_MODES, (NS.db and NS.db.tickMode) or "AUTO"), 0.9, 0.9, 0.9)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Linksklick: Live-Vorschau & Schnellmenü", 0.55, 0.90, 1.0)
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
