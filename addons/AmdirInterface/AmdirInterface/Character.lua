-- Amdir Interface: вікно персонажа (клавіша C): речі, вихованці, репутація, навички, валюта.
-- Лише оформлення: кнопки, порядок і дії лишаються ігрові.
local _, A = ...
local C = A.C

local L, R = 21, 342 -- межі вмісту в координатах вікна
local f

local function Off(...) for i = 1, select("#", ...) do local t = select(i, ...); if t then t:SetAlpha(0) end end end
local function Blank(b, keep)
    for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do
        local t = b[get] and b[get](b)
        if t and not (keep and get == "GetNormalTexture") then t:SetTexture(nil); t:SetAlpha(0) end
    end
end

-- Картка під вмістом
local function Bed(parent, x1, y1, x2, y2)
    local p = CreateFrame("Frame", nil, parent)
    p:SetFrameLevel(parent:GetFrameLevel())
    p:SetPoint("TOPLEFT", f, x1, y1); p:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", x2, y2)
    A.Fill(p, "BACKGROUND", C.panel, 0.55):SetAllPoints()
    A.Edge(p, C.line, 1, 0)
    return p
end

-- Стрілка: наш квадрат зі знаком
local function Arrow(b, sign)
    if not b or b.amdirSkin then return end
    b.amdirSkin = true
    Blank(b)
    local box = CreateFrame("Frame", nil, b)
    box:SetWidth(20); box:SetHeight(20); box:SetPoint("CENTER")
    A.Fill(box, "BACKGROUND", C.raised):SetAllPoints()
    A.Edge(box)
    local t = A.Text(box, 12, C.text, "CENTER"); t:SetPoint("CENTER"); t:SetText(sign)
    b:HookScript("OnEnter", function() box:SetEdge(C.brass) end)
    b:HookScript("OnLeave", function() box:SetEdge(C.line) end)
    local function Live() box:SetAlpha(b:IsEnabled() == 1 and 1 or 0.35) end
    b:HookScript("OnEnable", Live); b:HookScript("OnDisable", Live); b:HookScript("OnShow", Live)
    Live()
end

-- «+» чи «-» на місці червоного квадратика: картинку гра ставить щоразу наново, тож читаємо її й ховаємо
local function Fold(b, x)
    if not b.amdirSign then
        b.amdirSign = A.Text(b, 13, C.brass, "CENTER"); b.amdirSign:SetPoint("CENTER", b, "LEFT", x, 0)
        local h = b:GetHighlightTexture(); if h then h:SetTexture(nil); h:SetAlpha(0) end
    end
    local t = b:GetNormalTexture()
    local path = t and t:GetTexture()
    if t then t:SetAlpha(0) end
    b.amdirSign:SetText(type(path) == "string" and path:lower():find("plus", 1, true) and "+" or "-")
end

local function Strip(b)
    if not b.amdirStrip then b.amdirStrip = A.Fill(b, "BACKGROUND", C.raised, 0.75); b.amdirStrip:SetPoint("TOPLEFT", 0, -1); b.amdirStrip:SetPoint("BOTTOMRIGHT", 0, 1) end
    return b.amdirStrip
end

---------------------------------------------------------------------------------------------------
-- Речі

local SLOTS = { "Head", "Neck", "Shoulder", "Back", "Chest", "Shirt", "Tabard", "Wrist", "Hands", "Waist", "Legs", "Feet", "Finger0", "Finger1", "Trinket0", "Trinket1", "MainHand", "SecondaryHand", "Ranged", "Ammo" }

local function Quality(b)
    if not b.amdirSlot then return end
    local id = b:GetID()
    local q = GetInventoryItemTexture("player", id) and GetInventoryItemQuality("player", id)
    if q and q > 1 then b:SetEdge(GetItemQualityColor(q)) else b:SetEdge(C.line) end
end

local function Slot(b)
    local name = b:GetName()
    local icon, normal = _G[name .. "IconTexture"], _G[name .. "NormalTexture"]
    b.amdirSlot = true
    if name == "CharacterAmmoSlot" then for _, r in ipairs({ b:GetRegions() }) do if r:IsObjectType("Texture") and r ~= icon then r:SetAlpha(0) end end end
    if normal then normal:SetAlpha(0) end
    A.Fill(b, "BACKGROUND", C.panel):SetAllPoints()
    A.Edge(b, C.line, 1, 0, "OVERLAY")
    icon:ClearAllPoints(); icon:SetPoint("TOPLEFT", 1, -1); icon:SetPoint("BOTTOMRIGHT", -1, 1); A.Crop(icon)
    b:SetHighlightTexture(A.WHITE); b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.16)
    Quality(b)
end

-- Чи характеристики досі на ігровому місці. Деякі аддони переносять їх убік від моделі ще до нас: повернувши назад лише
-- лівий стовпчик, ми лишали в них порожні «Основні».
local function StatsAtHome()
    local row, home = PlayerStatFrameLeft1, CharacterAttributesFrame
    local x, y, hx, hy = row:GetLeft(), row:GetTop(), home:GetLeft(), home:GetTop()
    if not (x and y and hx and hy) then return true end
    return math.abs(x - hx) < 14 and math.abs(y - hy) < 14
end

local function Doll()
    A.BareFrame(PaperDollFrame)
    Bed(PaperDollFrame, 63, -80, 300, -265)
    for _, side in ipairs({ "Left", "Right" }) do
        Off(_G["PlayerStat" .. side .. "Top"], _G["PlayerStat" .. side .. "Middle"], _G["PlayerStat" .. side .. "Bottom"])
        for i = 1, 6 do _G["PlayerStatFrame" .. side .. i .. "Label"]:SetTextColor(unpack(C.mute)) end
    end
    if StatsAtHome() then
        Bed(PaperDollFrame, 63, -289, 179, -377); Bed(PaperDollFrame, 184, -289, 300, -377)
        PlayerStatFrameLeft1:SetPoint("TOPLEFT", CharacterAttributesFrame, 2, -3)
    end
    for _, s in ipairs(SLOTS) do Slot(_G["Character" .. s .. "Slot"]) end
    hooksecurefunc("PaperDollItemSlotButton_Update", Quality)
    -- верх карток і слотів на одній лінії, над ними лишається повітря для звання
    CharacterHeadSlot:SetPoint("TOPLEFT", PaperDollFrame, 21, -80); CharacterHandsSlot:SetPoint("TOPLEFT", PaperDollFrame, 305, -80)
    CharacterModelFrame:SetPoint("TOPLEFT", PaperDollFrame, 65, -82); CharacterModelFrame:SetHeight(211)
    GearManagerToggleButton:ClearAllPoints(); GearManagerToggleButton:SetPoint("CENTER", f, "TOPLEFT", 324, -60)
    CharacterResistanceFrame:SetPoint("TOPRIGHT", PaperDollFrame, "TOPLEFT", 298, -84)

    CharacterLevelText:SetTextColor(unpack(C.mute)); CharacterLevelText:ClearAllPoints(); CharacterLevelText:SetPoint("TOP", f, "TOPLEFT", (L + R) / 2, -43)
    -- вибір звання
    local t = PlayerTitleFrame
    t.amdirSkin = true
    Off(PlayerTitleFrameLeft, PlayerTitleFrameMiddle, PlayerTitleFrameRight)
    Blank(PlayerTitleFrameButton)
    t:ClearAllPoints(); t:SetPoint("TOP", f, "TOPLEFT", (L + R) / 2, -48)
    local box = CreateFrame("Frame", nil, t)
    box:SetFrameLevel(math.max(0, t:GetFrameLevel() - 1))
    box:SetWidth(176); box:SetHeight(18); box:SetPoint("CENTER", 0, 0)
    A.Fill(box, "BACKGROUND", C.panel):SetAllPoints(); A.Edge(box)
    PlayerTitleFrameText:ClearAllPoints(); PlayerTitleFrameText:SetPoint("LEFT", box, 8, 0); PlayerTitleFrameText:SetWidth(146)
    PlayerTitleFrameButton:ClearAllPoints(); PlayerTitleFrameButton:SetPoint("RIGHT", box, 3, 0)
    local v = A.Text(PlayerTitleFrameButton, 11, C.brass, "CENTER"); v:SetPoint("CENTER"); v:SetText("v")
    PlayerTitleFrameButton:HookScript("OnEnter", function() box:SetEdge(C.brass) end)
    PlayerTitleFrameButton:HookScript("OnLeave", function() box:SetEdge(C.line) end)
    A.SkinKit.Popup(PlayerTitlePickerFrame)

    Arrow(CharacterModelFrameRotateLeftButton, "<"); Arrow(CharacterModelFrameRotateRightButton, ">")
    CharacterModelFrameRotateRightButton:ClearAllPoints(); CharacterModelFrameRotateRightButton:SetPoint("LEFT", CharacterModelFrameRotateLeftButton, "RIGHT", -12, 0)
end

---------------------------------------------------------------------------------------------------
-- Вихованці, маунти, улюбленці

local function Pets()
    local page = PetPaperDollFrame
    A.BareFrame(page)
    if PetPaperDollFrameTab1 then A.SkinTabs(page, "PetPaperDollFrameTab", 3, 2, -8, -2, 1) end
    PetNameText:SetTextColor(unpack(C.brass)); PetNameText:SetFont(A.TITLE, 18); PetNameText:SetWidth(250); PetNameText:SetHeight(20); PetNameText:SetJustifyH("LEFT")
    PetNameText:ClearAllPoints(); PetNameText:SetPoint("TOPLEFT", f, L + 2, -14)

    local pet = PetPaperDollFramePetFrame
    A.BareFrame(pet); A.BareFrame(PetAttributesFrame)
    Bed(pet, L, -76, R, -314); Bed(pet, 65, -318, 181, -400); Bed(pet, 183, -318, 299, -400)
    for i = 1, 5 do local t = _G["PetStatFrame" .. i .. "Label"]; if t then t:SetTextColor(unpack(C.mute)) end end
    for _, n in ipairs({ "PetAttackPowerFrame", "PetDamageFrame", "PetSpellDamageFrame", "PetArmorFrame" }) do _G[n .. "Label"]:SetTextColor(unpack(C.mute)) end
    local xp = PetPaperDollFrameExpBar
    for _, r in ipairs({ xp:GetRegions() }) do if r:IsObjectType("Texture") and r ~= xp:GetStatusBarTexture() then r:SetAlpha(0) end end
    xp:SetStatusBarTexture(A.BAR); A.Fill(xp, "BACKGROUND", C.black, 0.5):SetAllPoints(); A.Edge(xp, C.line, 1, 1)
    Arrow(PetModelFrameRotateLeftButton, "<"); Arrow(PetModelFrameRotateRightButton, ">")

    local list = PetPaperDollFrameCompanionFrame
    A.BareFrame(list)
    Bed(list, L, -76, R, -306)
    CompanionSelectedName:SetFont(A.TITLE, 16); CompanionSelectedName:SetTextColor(unpack(C.brass))
    Arrow(CompanionModelFrameRotateLeftButton, "<"); Arrow(CompanionModelFrameRotateRightButton, ">")
    Arrow(CompanionPrevPageButton, "<"); Arrow(CompanionNextPageButton, ">")
    -- самі кнопки захищені: їхніх місць не чіпаємо
    for i = 1, 12 do
        local b = _G["CompanionButton" .. i]
        A.Fill(b, "BACKGROUND", C.panel):SetAllPoints()
        A.Edge(b, C.line, 1, 0, "OVERLAY")
        local on, hot = _G["CompanionButton" .. i .. "ActiveTexture"], b:GetHighlightTexture()
        if on then on:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.4); on:ClearAllPoints(); on:SetAllPoints() end
        if hot then hot:SetTexture(1, 1, 1, 0.16) end
        local check = b:GetCheckedTexture()
        if check then check:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.25); check:ClearAllPoints(); check:SetAllPoints() end
    end
    local function Icons()
        for i = 1, 12 do
            local b = _G["CompanionButton" .. i]
            local t = b:GetNormalTexture()
            if t then A.Crop(t) end
            b:SetEdge(b:GetChecked() and C.brass or C.line)
        end
    end
    if PetPaperDollFrame_UpdateCompanions then hooksecurefunc("PetPaperDollFrame_UpdateCompanions", Icons) end
    list:HookScript("OnShow", Icons)
end

---------------------------------------------------------------------------------------------------
-- Репутація

local function Reputation()
    A.BareFrame(ReputationFrame); A.BareFrame(ReputationListScrollFrame)
    A.SkinScroll("ReputationListScrollFrame")
    Bed(ReputationFrame, L, -76, R, -432)
    ReputationFrameFactionLabel:SetTextColor(unpack(C.mute)); ReputationFrameStandingLabel:SetTextColor(unpack(C.mute))
    Off(ReputationFrameTopTreeTexture, ReputationFrameTopTreeTexture2)
    for i = 1, NUM_FACTIONS_DISPLAYED do
        local n = "ReputationBar" .. i
        local row, bar = _G[n], _G[n .. "ReputationBar"]
        for _, part in ipairs({ "Background", "LeftLine", "BottomLine", "ReputationBarAtWarHighlight1", "ReputationBarAtWarHighlight2", "ReputationBarLeftTexture", "ReputationBarRightTexture", "ReputationBarHighlight1", "ReputationBarHighlight2" }) do Off(_G[n .. part]) end
        bar:SetStatusBarTexture(A.BAR)
        A.Fill(bar, "BACKGROUND", C.black, 0.5):SetAllPoints(); A.Edge(bar, C.line, 1, 1, "ARTWORK")
        Strip(row)
        row.amdirPick = A.Fill(row, "BORDER", C.brass, 0.20); row.amdirPick:SetPoint("TOPLEFT", 0, -1); row.amdirPick:SetPoint("BOTTOMRIGHT", 0, 1)
    end
    local function Paint()
        for i = 1, NUM_FACTIONS_DISPLAYED do
            local n = "ReputationBar" .. i
            local row, name = _G[n], _G[n .. "FactionName"]
            if row:IsShown() and row.index then
                local _, _, _, _, _, _, war, _, head, _, _, _, child = GetFactionInfo(row.index)
                Fold(_G[n .. "ExpandOrCollapseButton"], 8)
                name:SetTextColor(unpack(war and not head and C.red or head and C.brass or C.text))
                if head then row.amdirStrip:Show(); row.amdirStrip:SetAlpha(child and 0.45 or 0.9) else row.amdirStrip:Hide() end
                if row.index == GetSelectedFaction() and ReputationDetailFrame:IsShown() then row.amdirPick:Show() else row.amdirPick:Hide() end
            end
        end
    end
    hooksecurefunc("ReputationFrame_Update", Paint)
    ReputationFrame:HookScript("OnShow", Paint)

    local d = ReputationDetailFrame
    A.SkinKit.Window(d, 5, -5, -5, 5)
    ReputationDetailFactionName:SetFont(A.TITLE, 15); ReputationDetailFactionName:SetTextColor(unpack(C.brass)); ReputationDetailFactionDescription:SetTextColor(unpack(C.text))
    d:HookScript("OnHide", Paint)
end

---------------------------------------------------------------------------------------------------
-- Навички

local function Skills()
    A.BareFrame(SkillFrame); A.BareFrame(SkillFrameExpandButtonFrame); A.BareFrame(SkillListScrollFrame); A.BareFrame(SkillDetailScrollFrame)
    A.SkinScroll("SkillListScrollFrame"); A.SkinScroll("SkillDetailScrollFrame")
    Bed(SkillFrame, L, -74, R, -296); Bed(SkillFrame, L, -300, R, -406)
    local shown = SKILLS_TO_DISPLAY or 12
    local function Bar(n)
        local bar = _G[n]
        bar:SetStatusBarTexture(A.BAR)
        _G[n .. "Background"]:SetTexture(C.raised[1], C.raised[2], C.raised[3], 1)
        local b = _G[n .. "Border"]
        if b and b.GetNormalTexture then
            b:GetNormalTexture():SetAlpha(0)
            local h = b:GetHighlightTexture()
            h:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.20); h:ClearAllPoints(); h:SetAllPoints(bar)
        elseif b then b:SetAlpha(0) end
        A.Edge(bar, C.line, 1, 1, "ARTWORK")
    end
    local function Tint(n, index)
        local bar = _G[n]
        if not bar:IsShown() then return end
        local _, head, _, _, _, _, max = GetSkillLineInfo(index or 0)
        if head then return end
        if max == 1 then bar:SetStatusBarColor(C.raised[1] * 1.5, C.raised[2] * 1.5, C.raised[3] * 1.5, 1) else bar:SetStatusBarColor(0.42, 0.32, 0.13, 1) end
        _G[n .. "Background"]:SetVertexColor(1, 1, 1, 0.5)
        _G[n .. "SkillName"]:SetTextColor(unpack(C.text))
    end
    for i = 1, shown do Bar("SkillRankFrame" .. i); Strip(_G["SkillTypeLabel" .. i]) end
    Bar("SkillDetailStatusBar")
    -- «Усі» рівно над групами, які воно згортає
    SkillFrameCollapseAllButton:ClearAllPoints(); SkillFrameCollapseAllButton:SetPoint("BOTTOMLEFT", SkillTypeLabel1, "TOPLEFT", 0, 6)
    local drop = SkillDetailStatusBarUnlearnButton -- «Відмовитися від навички»
    if drop then
        Blank(drop); A.Cross(drop)
        drop:ClearAllPoints(); drop:SetPoint("LEFT", SkillDetailStatusBar, "RIGHT", 6, 0)
    end
    hooksecurefunc("SkillFrame_SetStatusBar", function(i, index) Tint("SkillRankFrame" .. i, index) end)
    hooksecurefunc("SkillFrame_UpdateSkills", function()
        for i = 1, shown do local b = _G["SkillTypeLabel" .. i]; if b:IsShown() then Fold(b, 11); b:GetFontString():SetTextColor(unpack(C.brass)) end end
        Fold(SkillFrameCollapseAllButton, 11)
        Tint("SkillDetailStatusBar", GetSelectedSkill())
    end)
end

---------------------------------------------------------------------------------------------------
-- Валюта

-- у самій грі ці заголовки лишилися російськими
local GROUPS = { ["Разное"] = "Різне", ["Подземелья и рейды"] = "Підземелля й рейди", ["Неактивно"] = "Неактивні", ["Праздники"] = "Свята", ["Рейд"] = "Рейд" }

local function Tokens()
    local page = TokenFrame
    if not page or page.amdirSkin then return end
    page.amdirSkin = true
    A.BareFrame(page)
    Bed(page, L, -76, R, -406)
    A.SkinScroll("TokenFrameContainer")
    for _, b in ipairs({ page:GetChildren() }) do -- власний хрестик лежить рівно на хрестику вікна
        local t = b.GetNormalTexture and b:GetNormalTexture()
        local path = t and t:GetTexture()
        if type(path) == "string" and path:lower():find("minimizebutton", 1, true) then A.Cross(b); b:ClearAllPoints(); b:SetPoint("CENTER", CharacterFrameCloseButton) end
    end
    local function Paint()
        for _, b in ipairs(TokenFrameContainer.buttons or {}) do
            Off(b.categoryLeft, b.categoryRight, b.stripe, b.expandIcon)
            Strip(b)
            if not b.amdirSign then
                b.amdirSign = A.Text(b, 13, C.brass, "RIGHT"); b.amdirSign:SetPoint("RIGHT", -8, 0)
                b.highlight:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.18)
            end
            if b.isHeader then local uk = GROUPS[b:GetText() or ""]; if uk then b:SetText(uk) end; b.amdirStrip:Show(); b.amdirSign:SetText(b.isExpanded and "-" or "+") else b.amdirStrip:Hide(); b.amdirSign:SetText("") end
            if b.name then b.name:SetTextColor(unpack(b.isHeader and C.brass or C.text)) end
        end
    end
    hooksecurefunc("TokenFrame_Update", Paint)
    page:HookScript("OnShow", Paint)
    if TokenFramePopup then A.SkinKit.Window(TokenFramePopup, 5, -5, -5, 5); A.SkinKit.Inside(TokenFramePopup, true); TokenFramePopupTitle:SetTextColor(unpack(C.brass)) end
    A.SkinKit.Inside(page, true)
end

---------------------------------------------------------------------------------------------------

function A.SkinCharacter()
    f = CharacterFrame
    if not f or f.amdirCharacter then return end
    f.amdirCharacter = true
    local kit = A.SkinKit
    CharacterFramePortrait:SetAlpha(0)
    local sheet = A.Sheet(f, f, L - 10, -5, R + 10 - 384, 44, C.ink, 0.97)
    A.SheetShadow(f, sheet)
    local head, rule = A.Fill(f, "ARTWORK", C.panel), A.Fill(f, "OVERLAY", C.line)
    head:SetPoint("TOPLEFT", sheet[2]); head:SetPoint("TOPRIGHT", sheet[2]); head:SetHeight(35)
    rule:SetPoint("TOPLEFT", head, "BOTTOMLEFT"); rule:SetPoint("TOPRIGHT", head, "BOTTOMRIGHT"); rule:SetHeight(A.Px(f))
    local foot, cut = A.Fill(f, "ARTWORK", C.panel), A.Fill(f, "OVERLAY", C.line)
    foot:SetPoint("BOTTOMLEFT", sheet[2]); foot:SetPoint("BOTTOMRIGHT", sheet[2]); foot:SetHeight(33)
    cut:SetPoint("BOTTOMLEFT", foot, "TOPLEFT"); cut:SetPoint("BOTTOMRIGHT", foot, "TOPRIGHT"); cut:SetHeight(A.Px(f))
    local name = CharacterNameText
    name:SetFont(A.TITLE, 18); name:SetTextColor(unpack(C.brass)); name:SetJustifyH("LEFT"); name:SetWidth(R - L - 34); name:SetHeight(20)
    name:ClearAllPoints(); name:SetPoint("TOPLEFT", f, L + 2, -14)
    A.Cross(CharacterFrameCloseButton)
    CharacterFrameCloseButton:ClearAllPoints(); CharacterFrameCloseButton:SetPoint("TOPRIGHT", f, "TOPLEFT", R + 4, -13)
    A.SkinTabs(f, "CharacterFrameTab", 5, 8, -3, -8, 6)
    -- гра пересуває вкладки, коли ховає сторінку вихованців, тож ставимо їх щоразу; прихована місця не займає
    local function Places()
        -- ширина - за написом: поля навколо нього стискаємо, доки весь ряд не влізе у вікно
        local last
        local n, text = 0, 0
        for i = 1, 5 do
            local t = _G["CharacterFrameTab" .. i]
            if t:IsShown() then _G[t:GetName() .. "Text"]:SetWidth(0); n = n + 1; text = text + t:GetTextWidth() end
        end
        local pad = math.min(18, (R - L + 10 - 2 * (n - 1) - text) / math.max(1, n))
        for i = 1, 5 do
            local t = _G["CharacterFrameTab" .. i]
            if t:IsShown() then
                t:SetWidth(t:GetTextWidth() + pad + 16)
                t:ClearAllPoints()
                if last then t:SetPoint("LEFT", last, "RIGHT", -14, 0) else t:SetPoint("BOTTOMLEFT", f, L - 13, 45) end
                last = t
            end
        end
    end
    A.PlaceCharacterTabs = Places
    f:HookScript("OnShow", Places)
    if PetPaperDollFrame_UpdateTabs then hooksecurefunc("PetPaperDollFrame_UpdateTabs", Places) end
    if PetTab_Update then hooksecurefunc("PetTab_Update", Places) end
    if CharacterFrame_TabBoundsCheck then hooksecurefunc("CharacterFrame_TabBoundsCheck", Places) end
    hooksecurefunc("PanelTemplates_UpdateTabs", function(who) if who == f then Places() end end)
    Places()
    Doll(); Pets(); Reputation(); Skills(); Tokens()
    A:On("ADDON_LOADED", function(_, addon) if addon == "Blizzard_TokenUI" then Tokens() end end)
    local g = GearManagerDialog
    if g then
        kit.Window(g, 4, -4, -4, 4)
        g:ClearAllPoints(); g:SetPoint("TOPLEFT", f, "TOPLEFT", R + 11, -1) -- поруч, а не краєм на вікні
        kit.Inside(g, true)
        for _, n in ipairs({ "DeleteSet", "EquipSet", "SaveSet", "PopupCancel", "PopupOkay" }) do local b = _G["GearManagerDialog" .. n]; if b then A.SkinPushButton(b); A.ButtonFont(b) end end
        if GearManagerDialogTitle then GearManagerDialogTitle:SetTextColor(unpack(C.brass)) end
        if GearManagerDialogPopup then kit.Window(GearManagerDialogPopup, 6, -6, -8, 8) end
    end
    local function Fill()
        kit.Inside(f, true)
        for _, n in ipairs({ "SkillFrameCancelButton", "TokenFrameCancelButton", "PetPaperDollCloseButton" }) do
            local b = _G[n]
            if b then A.ButtonFont(b); b:ClearAllPoints(); b:SetPoint("TOPRIGHT", f, "TOPLEFT", R, -409) end
        end
        for side, x in pairs({ Left = 63, Right = 184 }) do -- вибір показників рівно над своєю карткою
            local box = _G["PlayerStatFrame" .. side .. "DropDown"].amdirBox
            if box then box:ClearAllPoints(); box:SetPoint("TOPLEFT", f, x, -270); box:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", x + 116, -289) end
        end
    end
    f:HookScript("OnShow", Fill)
    Fill()
end
