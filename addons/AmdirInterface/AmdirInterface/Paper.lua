-- Amdir Interface: завдання, розмови, журнал і книги. Світлий текст на темному замість чорного на пергаменті.
local _, A = ...
local C = A.C
local INK, HEAD, DONE = { 0.90, 0.88, 0.82 }, { 0.93, 0.74, 0.36 }, { 0.49, 0.72, 0.44 }

-- Темні кольори сервера писано під пергамент: піднімаємо їх до читабельних.
local function Lighten(text)
    if not text or not text:find("|c", 1, true) then return text end
    return (text:gsub("|c(%x%x)(%x%x)(%x%x)(%x%x)", function(a, r, g, b)
        r, g, b = tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255
        local light = 0.3 * r + 0.59 * g + 0.11 * b
        if light >= 0.5 then return end
        if light < 0.08 then r, g, b = unpack(INK) else r, g, b = r + (1 - r) * 0.55, g + (1 - g) * 0.55, b + (1 - b) * 0.55 end
        return ("|c%s%02x%02x%02x"):format(a, r * 255, g * 255, b * 255)
    end))
end
local function Bright(fs, color)
    if not fs then return end
    fs:SetTextColor(unpack(color or INK))
    fs:SetShadowColor(0, 0, 0, 0.9)
    local t = fs:GetText()
    local new = Lighten(t)
    if new ~= t then fs:SetText(new) end
end

local function Close(b)
    if not b then return end
    b:SetWidth(24); b:SetHeight(24)
    A.SkinPushButton(b)
    local x = A.Text(b, 13, C.text, "CENTER")
    x:SetPoint("CENTER"); x:SetText("x")
end
local function Scroll(name)
    local bar = _G[name .. "ScrollBar"]
    if not bar or bar.amdirSkin then return end
    bar.amdirSkin = true
    A.Strip(_G[name])
    for _, part in ipairs({ "ScrollUpButton", "ScrollDownButton" }) do local b = _G[name .. "ScrollBar" .. part]; if b then b:SetAlpha(0); b:EnableMouse(false) end end
    local thumb = bar:GetThumbTexture()
    if thumb then thumb:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.75); thumb:SetWidth(5); thumb:SetHeight(44) end
    local line = A.Fill(bar, "BACKGROUND", C.raised, 0.9)
    line:SetPoint("TOP", 0, 10); line:SetPoint("BOTTOM", 0, -10); line:SetWidth(3)
end
A.SkinScroll = Scroll
local function Board(f, l, t, r, b)
    local p = CreateFrame("Frame", nil, f)
    p:SetPoint("TOPLEFT", l, t); p:SetPoint("BOTTOMRIGHT", r, b)
    p:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
    A.Panel(p, 0.96)
    f:HookScript("OnShow", function() p:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1)) end)
    return p
end
local function Title(fs, board)
    fs:SetFont(A.TITLE, 17)
    fs:SetTextColor(unpack(C.brass))
    fs:ClearAllPoints()
    fs:SetPoint("TOP", board, "TOP", 0, -14)
end

-- Карта світу: рама геть, під картою темне полотно. Розміри й місце лишаємо грі та Mapster.
function A.DarkMap()
    local map = WorldMapFrame
    for i = 1, 18 do _G["WorldMapFrameTexture" .. i]:SetAlpha(0) end
    WorldMapFrameMiniBorderLeft:SetAlpha(0); WorldMapFrameMiniBorderRight:SetAlpha(0)
    local big = A.Sheet(map, WorldMapPositioningGuide, 5, -3, -9, -3, C.ink, 1)
    local small = A.Sheet(map, WorldMapDetailFrame, -8, 28, 8, -30, C.ink, 0.96)
    local function Pick()
        -- Mapster у маленькій карті ховає раму, коли мишка не над нею: тоді лишаємо саму карту
        local framed = WorldMapFrameMiniBorderLeft:IsShown()
        local mini = framed or WORLDMAP_SETTINGS.size == WORLDMAP_WINDOWED_SIZE
        for i = 1, 2 do
            if mini then big[i]:Hide() else big[i]:Show() end
            if framed then small[i]:Show() else small[i]:Hide() end
        end
    end
    for _, b in ipairs({ WorldMapFrameMiniBorderLeft }) do hooksecurefunc(b, "Show", Pick); hooksecurefunc(b, "Hide", Pick) end
    map:HookScript("OnShow", Pick)
    Pick()
    WorldMapFrameTitle:SetFont(A.TITLE, 15); WorldMapFrameTitle:SetTextColor(unpack(C.brass))
    A.SkinPushButton(WorldMapZoomOutButton)
    map:HookScript("OnShow", function() if MapsterOptionsButton then A.SkinPushButton(MapsterOptionsButton) end end)
    for _, name in ipairs({ "WorldMapZoneMinimapDropDown", "WorldMapContinentDropDown", "WorldMapZoneDropDown", "WorldMapLevelDropDown" }) do
        for _, part in ipairs({ "Left", "Middle", "Right" }) do local t = _G[name .. part]; if t then t:SetVertexColor(0.42, 0.44, 0.50) end end
    end
    for _, s in ipairs({ "WorldMapQuestScrollFrame", "WorldMapQuestDetailScrollFrame", "WorldMapQuestRewardScrollFrame" }) do Scroll(s) end
end

local dark
function A.DarkPaper()
    if dark then return end
    dark = true
    for _, list in ipairs({ MATERIAL_TEXT_COLOR_TABLE, MATERIAL_TITLETEXT_COLOR_TABLE }) do
        for _, c in pairs(list) do c[1], c[2], c[3] = unpack(list == MATERIAL_TEXT_COLOR_TABLE and INK or HEAD) end
    end
    NORMAL_QUEST_DISPLAY = NORMAL_QUEST_DISPLAY:gsub("|cff000000", "|cffe6e0d1")
    TRIVIAL_QUEST_DISPLAY = TRIVIAL_QUEST_DISPLAY:gsub("|cff000000", "|cff8f99ad")
    local font = CreateFont("AmdirInterfacePaperFont")
    font:SetFont(A.PAPER, 13 + A.db.fonts.grow)
    font:SetTextColor(unpack(INK))
    font:SetShadowColor(0, 0, 0, 0.9); font:SetShadowOffset(1, -1)
    font:SetJustifyH("LEFT")

    -- Розмова й завдання: однакові полотна
    for _, frame in ipairs({ "QuestFrame", "GossipFrame" }) do
        local f = _G[frame]
        A.Strip(f)
        _G[frame .. "Portrait"]:SetAlpha(0)
        local board = Board(f, 12, -14, -34, 66)
        Title(_G[frame .. "NpcNameText"], board)
        Close(_G[frame .. "CloseButton"])
        _G[frame .. "CloseButton"]:ClearAllPoints()
        _G[frame .. "CloseButton"]:SetPoint("TOPRIGHT", board, "TOPRIGHT", -9, -9)
    end
    for _, panel in ipairs({ "QuestFrameRewardPanel", "QuestFrameProgressPanel", "QuestFrameDetailPanel", "QuestFrameGreetingPanel", "GossipFrameGreetingPanel" }) do
        A.Strip(_G[panel])
        for _, part in ipairs({ "TopLeft", "TopRight", "BotLeft", "BotRight" }) do local t = _G[panel .. part]; if t then t:SetAlpha(0) end end -- гра малює їх знову
    end
    for _, b in ipairs({ "QuestFrameCancelButton", "QuestFrameCompleteQuestButton", "QuestFrameGoodbyeButton", "QuestFrameCompleteButton", "QuestFrameDeclineButton", "QuestFrameAcceptButton", "QuestFrameGreetingGoodbyeButton",
        "GossipFrameGreetingGoodbyeButton", "QuestLogFrameAbandonButton", "QuestLogFrameTrackButton", "QuestLogFramePushQuestButton", "QuestLogFrameCancelButton" }) do A.SkinPushButton(_G[b]) end
    for _, s in ipairs({ "QuestRewardScrollFrame", "QuestProgressScrollFrame", "QuestDetailScrollFrame", "QuestGreetingScrollFrame", "GossipGreetingScrollFrame", "QuestLogDetailScrollFrame", "ItemTextScrollFrame" }) do Scroll(s) end
    hooksecurefunc("QuestFrame_SetMaterial", function(f)
        for _, part in ipairs({ "TopLeft", "TopRight", "BotLeft", "BotRight" }) do local t = _G[f:GetName() .. "Material" .. part]; if t then t:Hide() end end
    end)

    for i = 1, NUMGOSSIPBUTTONS do
        _G["GossipTitleButton" .. i]:SetNormalFontObject(font)
        _G["QuestTitleButton" .. i]:SetNormalFontObject(font)
    end
    hooksecurefunc("GossipFrameUpdate", function()
        Bright(GossipGreetingText)
        for i = 1, NUMGOSSIPBUTTONS do
            local b = _G["GossipTitleButton" .. i]
            if b:IsShown() then local t = b:GetText(); local new = Lighten(t); if new ~= t then b:SetText(new) end end
        end
    end)
    QuestFrameGreetingPanel:HookScript("OnShow", function() Bright(GreetingText); Bright(CurrentQuestsText, HEAD); Bright(AvailableQuestsText, HEAD) end)
    hooksecurefunc("QuestInfo_Display", function()
        for _, name in ipairs({ "QuestInfoTitleHeader", "QuestInfoDescriptionHeader", "QuestInfoObjectivesHeader", "QuestInfoRewardsHeader" }) do Bright(_G[name], HEAD) end
        for _, name in ipairs({ "QuestInfoObjectivesText", "QuestInfoGroupSize", "QuestInfoRewardText", "QuestInfoItemChooseText", "QuestInfoItemReceiveText", "QuestInfoSpellLearnText", "QuestInfoHonorFrameReceiveText",
            "QuestInfoArenaPointsFrameReceiveText", "QuestInfoTalentFrameReceiveText", "QuestInfoXPFrameReceiveText", "QuestInfoRequiredMoneyText", "QuestInfoTimerText", "QuestInfoReputationText", "QuestInfoPlayerTitleFrameTitle" }) do Bright(_G[name]) end
        QuestInfoDescriptionText:SetTextColor(unpack(INK))
        for i = 1, MAX_REPUTATIONS do Bright(_G["QuestInfoReputation" .. i .. "Faction"]) end
        for i = 1, GetNumQuestLeaderBoards() do
            local t = _G["QuestInfoObjective" .. i]
            if t then Bright(t, select(3, GetQuestLogLeaderBoard(i)) and DONE or INK) end
        end
    end)
    hooksecurefunc("QuestFrameProgressItems_Update", function()
        Bright(QuestProgressTitleText, HEAD); Bright(QuestProgressRequiredItemsText, HEAD); Bright(QuestProgressText); Bright(QuestProgressRequiredMoneyText)
    end)

    -- Журнал: сірий камінь і сторінка геть, список і кнопки на місці
    for _, name in ipairs({ "QuestLogFrame", "QuestLogDetailFrame" }) do
        local f = _G[name]
        A.Strip(f)
        f.amdirBoard = Board(f, 10, -10, name == "QuestLogFrame" and -2 or -30, name == "QuestLogFrame" and 8 or 6)
        Close(_G[name .. "CloseButton"])
    end
    A.Strip(EmptyQuestLogFrame)
    for _, fs in ipairs({ QuestLogTitleText, QuestLogDetailTitleText }) do fs:SetFont(A.TITLE, 16); fs:SetTextColor(unpack(C.brass)) end

    A.DarkMap()

    -- Книги й записки
    A.Strip(ItemTextFrame)
    Close(ItemTextCloseButton)
    Title(ItemTextTitleText, Board(ItemTextFrame, 12, -14, -34, 66))
    ItemTextFrame:HookScript("OnEvent", function()
        for _, part in ipairs({ "TopLeft", "TopRight", "BotLeft", "BotRight" }) do _G["ItemTextMaterial" .. part]:Hide() end
        ItemTextPageText:SetTextColor(unpack(INK))
    end)
end
