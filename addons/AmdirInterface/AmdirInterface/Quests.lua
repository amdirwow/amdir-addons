-- Amdir Interface: журнал завдань. Рамка й подробиці ігрові (їх знають інші аддони), список зліва наш:
-- рівень, вид завдання, поступ, позначка стеження, супутники, пошук.
local _, A = ...
local C = A.C
local W, H, LEFT, ROW, TOP, FOOT = 760, 520, 318, 22, -78, 46
local ROWS = math.floor((H + TOP - FOOT) / ROW)
local TEXT = W - LEFT - 62 -- ширина подробиць
local GREEN = { 0.49, 0.80, 0.44 }

local log, field, rows, first, list, bar, info, empty = nil, nil, {}, 0, {}, nil, nil, nil
A.questHome = { "TOPLEFT", UIParent, "TOPLEFT", 40, -90 }

---------------------------------------------------------------------------------------------------
-- Стеження: з Carbonite його список, без нього - ігровий

local function Nxt() return Nx and Nx.Que and Nx.Que.Lis and Nx.Que.Lis.ToW and Nx.CuC and Nx.CuC.Q and Nx.Que.Wat end
local function Watched(i, id)
    if Nxt() and id then return Nx:GeQ(id) == "W" end
    return IsQuestWatched(i)
end
local function Watch(i, id)
    if Nxt() and id then Nx.Que.Lis:ToW(id, i, 0)
    elseif IsQuestWatched(i) then RemoveQuestWatch(i); WatchFrame_Update()
    elseif GetNumQuestWatches() >= MAX_WATCHABLE_QUESTS then UIErrorsFrame:AddMessage(QUEST_WATCH_TOO_MANY:format(MAX_WATCHABLE_QUESTS), 1, 0.1, 0.1, 1)
    else AddQuestWatch(i); WatchFrame_Update() end
    A.DrawQuests()
end

---------------------------------------------------------------------------------------------------
-- Список

local function Progress(i)
    local done, all, n = 0, 0, GetNumQuestLeaderBoards(i)
    for j = 1, n do
        local text, _, ok = GetQuestLogLeaderBoard(j, i)
        local a, b = (text or ""):match("(%d+)%s*/%s*(%d+)")
        a, b = tonumber(a), tonumber(b)
        if n == 1 and a and b and b > 1 then return a, b end
        all = all + 1
        if ok then done = done + 1 end
    end
    return done, all
end

-- Згортаємо самі: Carbonite тримає ігрові розділи розгорнутими, бо згорнутих завдань гра не віддає взагалі.
local function Folds() local d = A.db.quests; d.fold = d.fold or {}; return d.fold end
local function Unfold()
    for i = GetNumQuestLogEntries(), 1, -1 do
        local _, _, _, _, isHead, folded = GetQuestLogTitle(i)
        if isHead and folded then ExpandQuestHeader(i) end
    end
end

local function Collect()
    wipe(list)
    local folds = Folds()
    local want = A.Lower(field:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local head
    for i = 1, (GetNumQuestLogEntries()) do
        local title, level, tag, group, isHead, _, state, daily, id = GetQuestLogTitle(i)
        if isHead then
            head = { i = i, head = true, title = title or "", folded = folds[title or ""] }
            if want == "" then list[#list + 1] = head end
        elseif title and (want == "" and not (head and head.folded) or want ~= "" and A.Lower(title):find(want, 1, true)) then
            if want ~= "" and head then list[#list + 1] = head; head = nil end
            list[#list + 1] = { i = i, title = title, level = level, tag = tag, group = group, state = state, daily = daily, id = id }
        end
    end
end

local function Mates(i)
    local names
    for j = 1, GetNumPartyMembers() do
        if IsUnitOnQuest(i, "party" .. j) then names = names or {}; names[#names + 1] = UnitName("party" .. j) end
    end
    return names
end

local function Hint(r)
    local q = r.q
    if q.head then return end
    local t = GameTooltip
    t:SetOwner(r, "ANCHOR_NONE"); t:SetPoint("TOPRIGHT", log, "TOPLEFT", -6, 0)
    if (log:GetLeft() or 0) < 260 then t:ClearAllPoints(); t:SetPoint("TOPLEFT", r, "TOPRIGHT", 14, 0) end
    local c = GetQuestDifficultyColor(q.level)
    t:SetText(q.title, c.r, c.g, c.b, 1, true)
    local kind = q.level .. " рівень"
    if q.tag then kind = kind .. ", " .. q.tag end
    if q.group and q.group > 1 then kind = kind .. ", гравців: " .. q.group end
    if q.daily then kind = kind .. ", щоденне" end
    t:AddLine(kind, unpack(C.mute))
    for j = 1, GetNumQuestLeaderBoards(q.i) do
        local text, _, ok = GetQuestLogLeaderBoard(j, q.i)
        if text then local k = ok and GREEN or C.text; t:AddLine("- " .. text, k[1], k[2], k[3], true) end
    end
    local names = Mates(q.i)
    if names then t:AddLine("Теж виконують: " .. table.concat(names, ", "), C.brass[1], C.brass[2], C.brass[3], true) end
    t:Show()
end

local function Click(r, button)
    local q = r.q
    if q.head then
        if field:GetText() ~= "" then return end
        PlaySound("igMainMenuOptionCheckBoxOn")
        Folds()[q.title] = not q.folded or nil
        A.DrawQuests()
        return
    end
    if IsModifiedClick("CHATLINK") and ChatEdit_GetActiveWindow() then
        local link = GetQuestLink(q.i)
        if link then ChatEdit_InsertLink(link) end
    elseif button == "RightButton" or IsModifiedClick("QUESTWATCHTOGGLE") then Watch(q.i, q.id)
    else
        PlaySound("igMainMenuOptionCheckBoxOn")
        QuestLog_SetSelection(q.i)
        A.DrawQuests()
    end
end

local function Row(n)
    local r = CreateFrame("Button", nil, log)
    r:SetWidth(LEFT - 24); r:SetHeight(ROW)
    r:SetPoint("TOPLEFT", 14, TOP - (n - 1) * ROW)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.bg = A.Fill(r); r.bg:SetPoint("TOPLEFT", 0, 0); r.bg:SetPoint("BOTTOMRIGHT", 0, 1)
    r.mark = A.Fill(r, "ARTWORK", C.brass); r.mark:SetPoint("TOPLEFT", 0, 0); r.mark:SetPoint("BOTTOMLEFT", 0, 1); r.mark:SetWidth(2)
    r.level = A.Text(r, 11, C.mute, "RIGHT"); r.level:SetPoint("LEFT", 24, 0); r.level:SetWidth(26)
    r.name = A.Text(r, 12, C.text); r.name:SetHeight(14)
    r.side = A.Text(r, 11, C.mute, "RIGHT"); r.side:SetPoint("RIGHT", -8, 0)
    -- квадратик стеження
    local w = CreateFrame("Button", nil, r)
    w:SetWidth(20); w:SetHeight(ROW); w:SetPoint("LEFT", 4, 0)
    local box = CreateFrame("Frame", nil, w); box:SetWidth(11); box:SetHeight(11); box:SetPoint("CENTER")
    A.Fill(box, "BACKGROUND", C.black, 0.5):SetAllPoints(); A.Edge(box)
    w.on = A.Fill(box, "ARTWORK", C.brass); w.on:SetPoint("TOPLEFT", 2, -2); w.on:SetPoint("BOTTOMRIGHT", -2, 2)
    w:SetScript("OnClick", function() PlaySound("igMainMenuOptionCheckBoxOn"); Watch(r.q.i, r.q.id) end)
    w:SetScript("OnEnter", function() box:SetEdge(C.brass); A.Tip(w, w.on:IsShown() and "Не стежити" or "Стежити", "Показувати завдання у списку на екрані.") end)
    w:SetScript("OnLeave", function() box:SetEdge(C.line); GameTooltip:Hide() end)
    r.watch = w
    r:SetScript("OnClick", Click)
    r:SetScript("OnEnter", function() r.over = true; r:Paint(); Hint(r) end)
    r:SetScript("OnLeave", function() r.over = nil; r:Paint(); GameTooltip:Hide() end)
    function r:Paint()
        local q = self.q
        if not q then return end
        local on = not q.head and q.i == GetQuestLogSelection()
        if on then self.mark:Show() else self.mark:Hide() end
        if on then self.bg:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.20)
        elseif q.head then self.bg:SetTexture(C.raised[1], C.raised[2], C.raised[3], self.over and 1 or 0.75)
        else self.bg:SetTexture(1, 1, 1, self.over and 0.07 or 0) end
    end
    return r
end

-- Назви зон клієнт віддає російськими. Українізатор підміняє їх на екрані із запізненням, тож беремо його таблицю самі.
local function Zone(title) return AmdirUkrainizerZones and AmdirUkrainizerZones[title] or title end

local function Clamp() first = math.max(0, math.min(first, #list - ROWS)) end

function A.DrawQuests()
    if not log or not log:IsShown() then return end
    Collect()
    Clamp()
    for n = 1, ROWS do
        local r, q = rows[n], list[n + first]
        r.q = q
        if not q then r:Hide()
        else
            r.name:ClearAllPoints()
            if q.head then
                r.level:SetText(""); r.watch:Hide()
                r.name:SetPoint("LEFT", 8, 0); r.name:SetPoint("RIGHT", -28, 0)
                r.name:SetText(Zone(q.title)); r.name:SetTextColor(unpack(C.brass))
                r.side:SetText(field:GetText() ~= "" and "" or q.folded and "+" or "-"); r.side:SetTextColor(unpack(C.brass))
            else
                local c = GetQuestDifficultyColor(q.level)
                r.watch:Show()
                if Watched(q.i, q.id) then r.watch.on:Show() else r.watch.on:Hide() end
                r.level:SetText(q.level .. (q.tag and "+" or "")); r.level:SetTextColor(c.r, c.g, c.b)
                local side, k = "", C.mute
                if q.state and q.state < 0 then side, k = "провал", C.red
                elseif q.state and q.state > 0 then side, k = "готово", GREEN
                else
                    local a, b = Progress(q.i)
                    if b > 0 then side = a .. "/" .. b end
                end
                if q.daily then side = (side ~= "" and side .. "  " or "") .. "|cff69a8e0щод.|r" end
                local names = Mates(q.i)
                if names then side = "|cffd6a13d" .. #names .. " з групи|r  " .. side end
                r.side:SetText(side); r.side:SetTextColor(unpack(k))
                r.name:SetPoint("LEFT", 58, 0); r.name:SetPoint("RIGHT", r.side, "LEFT", -6, 0)
                r.name:SetText(q.title); r.name:SetTextColor(unpack(C.text))
            end
            r:Paint(); r:Show()
        end
    end
    -- смужка гортання
    local more = #list > ROWS
    if more then
        local tall = ROWS * ROW
        local h = math.max(24, tall * ROWS / #list)
        bar:SetHeight(h); bar:ClearAllPoints(); bar:SetPoint("TOPLEFT", log, "TOPLEFT", LEFT - 6, TOP - (tall - h) * first / (#list - ROWS))
        bar:Show()
    else bar:Hide() end
    local _, count = GetNumQuestLogEntries()
    local day = GetDailyQuestsCompleted()
    log.count:SetText(("Завдань |cffeee8d9%d / %d|r"):format(count, MAX_QUESTLOG_QUESTS) .. (day > 0 and ("     Щоденних сьогодні |cffeee8d9%d / %d|r"):format(day, GetMaxDailyQuests()) or ""))
    if #list == 0 then empty:SetText(count == 0 and "Завдань поки немає" or "Нічого не знайдено"); empty:Show() else empty:Hide() end

    -- рядок над подробицями
    local pick = GetQuestLogSelection()
    local title, level, tag, group, isHead, _, _, daily, id = GetQuestLogTitle(pick)
    if pick == 0 or isHead or not title then info:SetText("") return end
    local c = GetQuestDifficultyColor(level)
    local t = { A.Hex(c.r, c.g, c.b) .. level .. " рівень|r" }
    if tag then t[#t + 1] = tag end
    if group and group > 1 then t[#t + 1] = "гравців: " .. group end
    if daily then t[#t + 1] = "щоденне" end
    if id then t[#t + 1] = "№ " .. id end
    info:SetText(table.concat(t, "   ·   "))
    QuestLogDetailScrollFrameScrollBar:SetAlpha(QuestLogDetailScrollFrame:GetVerticalScrollRange() > 1 and 1 or 0)
    QuestLogFrameTrackButton:SetText(Watched(pick, id) and "Не стежити" or "Стежити")
end

-- Відкрити журнал на завданні: гачок для Carbonite
function A.ShowQuest(index, id)
    ShowUIPanel(QuestLogFrame)
    field:SetText("")
    Unfold()
    local zone
    for i = 1, (GetNumQuestLogEntries()) do
        local title, _, _, _, isHead, _, _, _, qid = GetQuestLogTitle(i)
        if isHead then zone = title end
        if not isHead and (id and id > 0 and qid == id or (not id or id == 0) and i == index) then
            if zone then Folds()[zone] = nil end
            QuestLog_SetSelection(i)
            Collect()
            for n, q in ipairs(list) do if q.i == i and (n <= first or n > first + ROWS) then first = n - 4 end end
        end
    end
    A.DrawQuests()
end

---------------------------------------------------------------------------------------------------
-- Вікно

local WIDE = { "QuestInfoTitleHeader", "QuestInfoDescriptionHeader", "QuestInfoDescriptionText", "QuestInfoObjectivesHeader", "QuestInfoObjectivesText", "QuestInfoGroupSize", "QuestInfoRewardText",
    "QuestInfoItemChooseText", "QuestInfoItemReceiveText", "QuestInfoSpellLearnText", "QuestInfoReputationText", "QuestInfoRewardsFrame", "QuestInfoObjectivesFrame", "QuestInfoRewardsHeader" }
local function Widths()
    for i = 1, MAX_OBJECTIVES do WIDE[#WIDE + 1] = "QuestInfoObjective" .. i end
    local was = {}
    -- тексти спільні з вікном розмови: для журналу ширші, для розмови - як у грі
    local plain = QuestInfo_Display
    local last
    local function Set(on)
        if last == on then return end
        last = on
        for _, name in ipairs(WIDE) do
            local o = _G[name]
            if o then
                was[name] = was[name] or o:GetWidth()
                local w = was[name]
                if w > 200 then o:SetWidth(on and TEXT - 14 or w) end
            end
        end
    end
    hooksecurefunc("QuestInfo_Display", function(_, parent) Set(parent == QuestLogDetailScrollChildFrame) end)
end

local function Build()
    log = QuestLogFrame
    A.DarkPaper()
    GetUIPanelWidth(log) -- гра читає таблицю вікон один раз; далі розставляємо самі
    for _, f in ipairs({ log, QuestLogDetailFrame }) do GetUIPanelWidth(f); f:SetAttribute("UIPanelLayout-enabled", false) end
    tinsert(UISpecialFrames, "QuestLogFrame")
    log:SetWidth(W); log:SetHeight(H)
    log:SetHitRectInsets(0, 0, 0, 0)
    log:SetToplevel(true)
    log:EnableMouse(true)
    log:ClearAllPoints(); log:SetPoint(unpack(A.questHome))
    for _, r in ipairs({ log:GetRegions() }) do if r:IsObjectType("Texture") then r:SetTexture(nil); r:SetAlpha(0) end end
    if log.amdirBoard then log.amdirBoard:Hide() end
    A.Panel(log, 0.97)
    local head = A.Fill(log, "BORDER", C.panel, 0.9); head:SetPoint("TOPLEFT", 1, -1); head:SetPoint("TOPRIGHT", -1, -1); head:SetHeight(37)
    local function Line(x1, y1, x2, y2)
        local l = A.Fill(log, "ARTWORK", C.line)
        l:SetPoint("TOPLEFT", x1, y1)
        if x1 == x2 then l:SetPoint("BOTTOMLEFT", x1, y2); l:SetWidth(A.Px(log)) else l:SetPoint("TOPRIGHT", x2, y2); l:SetHeight(A.Px(log)) end
    end
    Line(1, -38, -1, -38); Line(LEFT + 6, -38, LEFT + 6, 1)

    QuestLogTitleText:SetFont(A.TITLE, 18); QuestLogTitleText:SetTextColor(unpack(C.brass)); QuestLogTitleText:SetJustifyH("LEFT")
    QuestLogTitleText:SetText("Журнал завдань")
    QuestLogTitleText:SetWidth(200); QuestLogTitleText:ClearAllPoints(); QuestLogTitleText:SetPoint("TOPLEFT", 16, -11); QuestLogTitleText:SetDrawLayer("OVERLAY")
    log.count = A.Text(log, 12, C.mute, "RIGHT"); log.count:SetPoint("TOPRIGHT", -46, -13)
    QuestLogCount:SetParent(A.Hidden)
    local close = QuestLogFrameCloseButton
    close:SetWidth(24); close:SetHeight(24); close:ClearAllPoints(); close:SetPoint("TOPRIGHT", -8, -7)

    -- ігровий список лишається живим для самої гри, але невидимим
    local s = QuestLogScrollFrame
    s:SetAlpha(0); s:EnableMouse(false); s:EnableMouseWheel(false); s:SetFrameLevel(0)
    for _, b in ipairs(s.buttons) do b:EnableMouse(false) end
    QuestLogScrollFrameScrollBar:SetParent(A.Hidden)
    for _, side in ipairs({ "UpButton", "DownButton" }) do local b = _G["QuestLogScrollFrameScrollBarScroll" .. side]; if b then b:EnableMouse(false) end end
    EmptyQuestLogFrame:SetParent(A.Hidden)

    field = CreateFrame("EditBox", "AmdirInterfaceQuestSearch", log)
    field:SetPoint("TOPLEFT", 14, -47); field:SetWidth(LEFT - 24); field:SetHeight(23)
    A.Fill(field, "BACKGROUND", C.black, 0.5):SetAllPoints(); A.Edge(field)
    field:SetFont(A.TEXT, 12); field:SetTextColor(unpack(C.text)); field:SetTextInsets(8, 8, 0, 0); field:SetAutoFocus(false); field:SetMaxLetters(60)
    local hint = A.Text(field, 12, C.mute); hint:SetPoint("LEFT", 8, 0); hint:SetText("Пошук завдання")
    field:SetScript("OnTextChanged", function(self) if self:GetText() == "" and not self.live then hint:Show() else hint:Hide() end first = 0; A.DrawQuests() end)
    field:SetScript("OnEditFocusGained", function(self) self.live = true; hint:Hide(); self:SetEdge(C.brass) end)
    field:SetScript("OnEditFocusLost", function(self) self.live = nil; self:SetEdge(C.line); if self:GetText() == "" then hint:Show() end end)
    field:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    field:SetScript("OnEnterPressed", field.ClearFocus)

    for n = 1, ROWS do rows[n] = Row(n) end
    bar = A.Fill(log, "ARTWORK", C.brass, 0.7); bar:SetWidth(4); bar:Hide()
    empty = A.Text(log, 13, C.mute, "CENTER"); empty:SetPoint("TOPLEFT", 14, -200); empty:SetWidth(LEFT - 24)
    local wheel = CreateFrame("Frame", nil, log)
    wheel:SetPoint("TOPLEFT", 14, TOP); wheel:SetWidth(LEFT - 14); wheel:SetHeight(ROWS * ROW)
    wheel:SetFrameLevel(log:GetFrameLevel() + 1)
    local function Roll(_, d) first = first - d * 3; Clamp(); A.DrawQuests() end
    wheel:EnableMouseWheel(true); wheel:SetScript("OnMouseWheel", Roll)
    for _, r in ipairs(rows) do r:EnableMouseWheel(true); r:SetScript("OnMouseWheel", Roll) end

    info = A.Text(log, 12, C.mute); info:SetPoint("TOPLEFT", LEFT + 24, -51)

    -- кнопки внизу одним рядом
    local panel = QuestLogControlPanel
    local buttons = { { QuestLogFrameTrackButton, 112, "Стежити" }, { QuestLogFramePushQuestButton, 112, "Поділитися" }, { QuestLogFrameAbandonButton, 112, "Покинути" } }
    local map = A.Button(log, 98, 24, "На карті", function()
        local pick = GetQuestLogSelection()
        if pick == 0 then return end
        if WorldMap_OpenToQuest then WorldMap_OpenToQuest(select(9, GetQuestLogTitle(pick)), QuestLogFrame) end
    end)
    QuestLogFrameShowMapButton:SetParent(A.Hidden)
    QuestLogFrameCancelButton:SetParent(A.Hidden)
    local x = LEFT + 24
    for _, b in ipairs(buttons) do
        local o = b[1]
        A.SkinPushButton(o); o:SetParent(log); o:SetText(b[3])
        A.ButtonFont(o)
        o:ClearAllPoints(); o:SetWidth(b[2] - 14); o:SetHeight(24); o:SetPoint("BOTTOMLEFT", x, 12)
        o:SetFrameLevel(log:GetFrameLevel() + 3)
        x = x + b[2] - 8
    end
    map:SetPoint("BOTTOMLEFT", x, 12)
    panel:SetParent(A.Hidden)
    QuestLogFrameTrackButton:SetScript("OnClick", function() local i = GetQuestLogSelection(); if i > 0 then Watch(i, (select(9, GetQuestLogTitle(i)))) end end)

    local d = QuestLogDetailScrollFrame
    local function Place()
        d:SetParent(log); d:ClearAllPoints()
        d:SetPoint("TOPLEFT", log, "TOPLEFT", LEFT + 24, -74); d:SetWidth(TEXT); d:SetHeight(H - 74 - 48)
        QuestLogDetailScrollFrameScrollBar:ClearAllPoints()
        QuestLogDetailScrollFrameScrollBar:SetPoint("TOPLEFT", d, "TOPRIGHT", 8, -10); QuestLogDetailScrollFrameScrollBar:SetPoint("BOTTOMLEFT", d, "BOTTOMRIGHT", 8, 10)
        QuestLogDetailScrollChildFrame:SetWidth(TEXT)
        QuestLogControlPanel:Hide()
        for _, b in ipairs({ QuestLogFrameShowMapButton, QuestLogControlPanel }) do b:SetParent(A.Hidden) end
        QuestLogDetailScrollFrameScrollBackgroundBottomRight:Hide(); QuestLogDetailScrollFrameScrollBackgroundTopLeft:Hide()
    end
    hooksecurefunc("QuestLogDetailFrame_AttachToQuestLog", Place)
    hooksecurefunc("QuestLogDetailFrame_DetachFromQuestLog", Place)
    hooksecurefunc("QuestLogControlPanel_UpdatePosition", function() panel:SetParent(A.Hidden) end)
    hooksecurefunc("QuestLogShowMapPOI_UpdatePosition", function() QuestLogFrameShowMapButton:SetParent(A.Hidden) end)
    Place()
    -- окреме віконце подробиць (клік у списку на екрані) - це теж наш журнал
    QuestLogDetailFrame:SetAlpha(0)
    QuestLogDetailFrame:HookScript("OnShow", function(f)
        f:Hide()
        local i = GetQuestLogSelection()
        if not log:IsShown() then if i > 0 then A.ShowQuest(i, (select(9, GetQuestLogTitle(i)))) else ShowUIPanel(log) end end
    end)

    Widths()
    hooksecurefunc("QuestLog_Update", function() A.DrawQuests() end)
    hooksecurefunc("QuestLog_SetSelection", function() A.DrawQuests() end)
    d:HookScript("OnScrollRangeChanged", function(_, _, y) QuestLogDetailScrollFrameScrollBar:SetAlpha((y or 0) > 1 and 1 or 0) end)
    log:HookScript("OnShow", function() Unfold(); A.DrawQuests(); QuestLog_UpdateQuestDetails(true) end)
    A:On("QUEST_WATCH_UPDATE", function() A.DrawQuests() end)
end

A:Module("quests", {
    name = "Журнал завдань", tip = "Журнал (клавіша L) у нашому вигляді: рівень, поступ, пошук, стеження одним кліком. Замінює і вікно журналу Carbonite, а його список на екрані та карта працюють далі. Разом із ним темніють розмови й завдання.",
    options = {},
    Enable = function()
        A.questLog = true
        Build()
        if A.modules.drag.running then A.Draggable(QuestLogFrame, A.questHome) end
    end,
})
