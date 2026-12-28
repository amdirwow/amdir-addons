-- Amdir Interface: вікно спілкування (клавіша O): друзі, хто, гільдія, канали, рейд і їхні віконця.
local _, A = ...
local C = A.C

local function Clear(t) if t then t:SetTexture(nil); t:SetAlpha(0) end end
-- Гра повертає ці картинки за кожного оновлення, тож ще й робимо їх прозорими.
local function Bare(f)
    if not f then return end
    for _, r in ipairs({ f:GetRegions() }) do if r:IsObjectType("Texture") then r:SetTexture(nil); r:SetAlpha(0) end end
end

-- Ряд вкладок: однакові прямокутники, вибрана - латунна. l, t, r, b - відступи полотна від рамки кнопки.
local function Tabs(owner, prefix, n, l, t, r, b)
    local list = {}
    local function Paint()
        local at = PanelTemplates_GetSelectedTab(owner)
        for i, tab in ipairs(list) do
            local on = i == at
            tab.amdirFill:SetTexture(on and 0.26 or C.raised[1], on and 0.21 or C.raised[2], on and 0.11 or C.raised[3], 1)
            tab.amdirBox:SetEdge(on and C.brass or C.line)
        end
    end
    for i = 1, n do
        local tab = _G[prefix .. i]
        if tab then
            tab.amdirSkin = true
            Bare(tab)
            A.ButtonFonts() -- вибрану вкладку гра робить «вимкненою»
            tab:SetNormalFontObject(A.FontPlain); tab:SetHighlightFontObject(A.FontPlain); tab:SetDisabledFontObject(A.FontOn)
            tab:SetFrameLevel(owner:GetFrameLevel() + 3)
            local box = CreateFrame("Frame", nil, tab)
            box:SetFrameLevel(math.max(0, tab:GetFrameLevel() - 1))
            box:SetPoint("TOPLEFT", l, t); box:SetPoint("BOTTOMRIGHT", r, b)
            tab.amdirBox, tab.amdirFill = box, A.Fill(box, "BACKGROUND", C.raised)
            tab.amdirFill:SetAllPoints()
            A.Edge(box)
            tab:HookScript("OnEnter", function() box:SetEdge(C.brass) end)
            tab:HookScript("OnLeave", Paint)
            list[#list + 1] = tab
        end
    end
    hooksecurefunc("PanelTemplates_UpdateTabs", function(who) if who == owner then Paint() end end)
    owner:HookScript("OnShow", Paint)
    Paint()
end

A.SkinTabs, A.BareFrame = Tabs, Bare

-- Назви стовпців
local function Heads(prefix, n)
    for i = 1, n do
        local b = _G[prefix .. i]
        if b and not b.amdirSkin then
            b.amdirSkin = true
            for _, part in ipairs({ "Left", "Middle", "Right" }) do Clear(_G[prefix .. i .. part]) end
            local bg = A.Fill(b, "BACKGROUND", C.raised)
            bg:SetPoint("TOPLEFT", 0, -1); bg:SetPoint("BOTTOMRIGHT", -2, 1)
            local h = b:GetHighlightTexture()
            if h then h:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.16); h:ClearAllPoints(); h:SetAllPoints(bg) end
        end
    end
end

local function Rows(prefix, n)
    for i = 1, n do
        local b = _G[prefix .. i]
        if not b then return end
        if not b.amdirRow then
            b.amdirRow = true
            b:SetHighlightTexture(A.WHITE)
            local h = b:GetHighlightTexture()
            h:SetVertexColor(C.brass[1], C.brass[2], C.brass[3], 0.20); h:SetAllPoints()
            local mark = A.Fill(b, "HIGHLIGHT", C.brass) -- латунна риска, як у журналі завдань
            mark:SetPoint("TOPLEFT"); mark:SetPoint("BOTTOMLEFT"); mark:SetWidth(2)
        end
    end
end

-- Рамка списків і карток: світліша за звичайну, бо на темному полотні та губилася
local RIM = { 0.27, 0.31, 0.41 }

-- Підкладка списку
local function Bed(f, x1, y1, x2, y2)
    local p = CreateFrame("Frame", nil, f)
    p:SetFrameLevel(f:GetFrameLevel())
    p:SetPoint("TOPLEFT", FriendsFrame, x1, y1); p:SetPoint("BOTTOMRIGHT", FriendsFrame, "TOPLEFT", x2, y2)
    A.Fill(p, "BACKGROUND", C.panel, 0.55):SetAllPoints()
    A.Edge(p, RIM, 1, 0)
    return p
end

-- Межі вмісту в координатах вікна
local L, R = 21, 363

-- Кнопки рядом: порівну на всю ширину, з однаковими проміжками
local function Line(y, ...)
    local all = { ... }
    local gap = 6
    local w = (R - L - gap * (#all - 1)) / #all
    for i, b in ipairs(all) do
        A.SkinPushButton(b); A.ButtonFont(b)
        b:ClearAllPoints(); b:SetWidth(w); b:SetHeight(24)
        b:SetPoint("TOPLEFT", FriendsFrame, "TOPLEFT", L + (i - 1) * (w + gap), y)
    end
end
local FOOTER = -420

-- Рядок списку: рівні стовпці, ледь помітне чергування, світлі імена. cols = { суфікс, x, ширина }
local function Grid(prefix, n, top, step, cols)
    for i = 1, n do
        local b = _G[prefix .. i]
        if b then
            b:SetWidth(R - L - 14); b:SetHeight(step)
            if i == 1 then b:ClearAllPoints(); b:SetPoint("TOPLEFT", FriendsFrame, "TOPLEFT", L + 1, top) end
            if i % 2 == 0 then A.Fill(b, "BACKGROUND", { 1, 1, 1 }, 0.028):SetAllPoints() end
            for _, c in ipairs(cols) do
                local t = _G[prefix .. i .. c[1]]
                t:ClearAllPoints(); t:SetPoint("LEFT", b, "LEFT", c[2], 0); t:SetWidth(c[3]); t:SetHeight(14)
            end
        end
    end
end

local function Cross(b)
    if not b or b.amdirSkin then return end
    b:SetWidth(22); b:SetHeight(22)
    A.SkinPushButton(b)
    local x = A.Text(b, 12, C.text, "CENTER")
    x:SetPoint("CENTER"); x:SetText("x")
end

A.Cross = Cross

function A.SkinSocial()
    local f, kit = FriendsFrame, A.SkinKit
    if not f or f.amdirSocial then return end
    f.amdirSocial = true

    -- Полотно: ліворуч L, праворуч R, угорі заголовок, під ним рядок кнопок, далі список, унизу дії.
    Bare(f)
    local sheet = A.Sheet(f, f, L - 10, -5, R + 10 - 384, 26, C.ink, 0.97)
    A.SheetShadow(f, sheet)
    -- у рейді вікно вище: вісім груп окремими картками
    function A.SizeSocial()
        local more = f.selectedTab == 5 and GetNumRaidMembers() > 0 and 56 or 0
        if f.amdirMore == more then return end
        f.amdirMore = more
        sheet[1]:SetPoint("BOTTOMRIGHT", f, R + 11 - 384, 25 - more)
        sheet[2]:SetPoint("BOTTOMRIGHT", f, R + 10 - 384, 26 - more)
        FriendsFrameTab1:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", L - 13, 27 - more)
    end
    hooksecurefunc("FriendsFrame_Update", A.SizeSocial)
    local head = f:CreateTexture(nil, "ARTWORK")
    head:SetTexture(C.panel[1], C.panel[2], C.panel[3], 1)
    head:SetPoint("TOPLEFT", L - 10, -5); head:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", R + 10, -42)
    local rule = f:CreateTexture(nil, "OVERLAY")
    rule:SetTexture(C.line[1], C.line[2], C.line[3], 1)
    rule:SetPoint("TOPLEFT", L - 10, -42); rule:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", R + 10, -42 - A.Px(f))
    -- смуга вкладок унизу, усередині вікна
    local foot, cut = A.Fill(f, "ARTWORK", C.panel), A.Fill(f, "OVERLAY", C.line)
    foot:SetPoint("BOTTOMLEFT", sheet[2]); foot:SetPoint("BOTTOMRIGHT", sheet[2]); foot:SetHeight(34)
    cut:SetPoint("BOTTOMLEFT", foot, "TOPLEFT"); cut:SetPoint("BOTTOMRIGHT", foot, "TOPRIGHT"); cut:SetHeight(A.Px(f))
    local count = A.Text(f, 12, C.mute, "RIGHT"); count:SetPoint("TOPRIGHT", f, "TOPLEFT", R - 28, -17)
    local function Count()
        local at, name, a, b = f.selectedTab, nil, 0, 0
        if at == 1 and FriendsListFrame:IsShown() then name = "У мережі"; b, a = GetNumFriends()
        elseif at == 5 and GetNumRaidMembers() > 0 then
            name, b = "У мережі", GetNumRaidMembers()
            for i = 1, b do if select(8, GetRaidRosterInfo(i)) then a = a + 1 end end
        end
        count:SetText(name and b and b > 0 and name .. " |cffede8d9" .. (a or 0) .. " / " .. b .. "|r" or "")
    end
    A.SocialCount = Count
    hooksecurefunc("FriendsFrame_Update", Count); hooksecurefunc("FriendsList_Update", Count)
    local title = FriendsFrameTitleText
    title:SetFont(A.TITLE, 18); title:SetTextColor(unpack(C.brass)); title:SetJustifyH("LEFT"); title:SetWidth(R - L - 130); title:SetHeight(20)
    title:ClearAllPoints(); title:SetPoint("TOPLEFT", L + 2, -14); title:SetDrawLayer("OVERLAY")
    Cross(FriendsFrameCloseButton)
    FriendsFrameCloseButton:ClearAllPoints(); FriendsFrameCloseButton:SetPoint("TOPRIGHT", f, "TOPLEFT", R + 4, -13)
    Tabs(f, "FriendsFrameTab", 5, 8, -3, -8, 6)
    for i = 1, 5 do
        local t = _G["FriendsFrameTab" .. i]
        t:ClearAllPoints()
        if i == 1 then t:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", L - 13, 27) else t:SetPoint("LEFT", _G["FriendsFrameTab" .. (i - 1)], "RIGHT", -12, 0) end
    end
    if FriendsTabHeader then Tabs(FriendsTabHeader, "FriendsTabHeaderTab", 3, 2, -8, -2, 1) end

    for _, name in ipairs({ "FriendsListFrame", "IgnoreListFrame", "PendingListFrame", "WhoFrame", "GuildFrame", "GuildFrameLFGFrame", "GuildPlayerStatusFrame", "GuildStatusFrame", "ChannelFrame", "ChannelFrameVerticalBar", "RaidFrame" }) do Bare(_G[name]) end
    for _, name in ipairs({ "FriendsFrameFriendsScrollFrame", "FriendsFrameIgnoreScrollFrame", "FriendsFramePendingScrollFrame", "WhoListScrollFrame", "GuildListScrollFrame", "ChannelListScrollFrame", "ChannelRosterScrollFrame",
        "GuildInfoFrameScrollFrame", "GuildEventLogScrollFrame", "RaidInfoScrollFrame", "AddFriendNoteFrameScrollFrame", "FriendsFriendsScrollFrame", "FriendsFriendsNoteFrameScrollFrame" }) do
        local s, bar = _G[name], _G[name .. "ScrollBar"]
        if s and bar then
            Bare(s)
            local thumb = bar:GetThumbTexture()
            for _, r in ipairs({ bar:GetRegions() }) do if r:IsObjectType("Texture") and r ~= thumb then Clear(r) end end
            A.SkinScroll(name)
        end
    end

    Heads("WhoFrameColumnHeader", 5); Heads("GuildFrameColumnHeader", 4); Heads("GuildFrameGuildStatusColumnHeader", 4)
    -- Друзі й чорний список
    FriendsTabHeaderTab1:ClearAllPoints(); FriendsTabHeaderTab1:SetPoint("TOPLEFT", f, "TOPLEFT", L + 58, -42)
    FriendsFrameStatusDropDown:ClearAllPoints(); FriendsFrameStatusDropDown:SetPoint("TOPLEFT", f, "TOPLEFT", L - 17, -47)
    Bed(FriendsListFrame, L, -82, R, -410); Bed(IgnoreListFrame, L, -82, R, -410)
    if PendingListFrame then Bed(PendingListFrame, L, -82, R, -410) end
    FriendsFrameFriendsScrollFrame:ClearAllPoints(); FriendsFrameFriendsScrollFrame:SetPoint("TOPLEFT", f, "TOPLEFT", L + 6, -88)
    FriendsFrameFriendsScrollFrame:SetHeight(316); FriendsFrameFriendsScrollFrame:SetWidth(R - L - 24)
    -- смужка гортання потрібна лише тоді, коли є що гортати
    local function Friends()
        local bar = FriendsFrameFriendsScrollFrameScrollBar
        bar:SetAlpha((select(2, bar:GetMinMaxValues()) or 0) > 0 and 1 or 0)
        for i = 1, 30 do local b = _G["FriendsFrameFriendsScrollFrameButton" .. i]; if b then b:SetWidth(R - L - 26) end end
    end
    hooksecurefunc("FriendsList_Update", Friends)
    f:HookScript("OnShow", Friends)
    Line(FOOTER, FriendsFrameAddFriendButton, FriendsFrameSendMessageButton)

    -- Хто
    Bed(WhoFrame, L, -52, R, -378)
    for i, b in ipairs({ WhoFrameColumnHeader1, WhoFrameColumnHeader2, WhoFrameColumnHeader3, WhoFrameColumnHeader4 }) do
        b:ClearAllPoints(); b:SetPoint("TOPLEFT", f, "TOPLEFT", L + ({ 1, 121, 221, 251 })[i], -53)
    end
    local function WhoHeads() WhoFrameColumn_SetWidth(WhoFrameColumnHeader1, 118); WhoFrameColumn_SetWidth(WhoFrameColumnHeader2, 100); WhoFrameColumn_SetWidth(WhoFrameColumnHeader3, 30); WhoFrameColumn_SetWidth(WhoFrameColumnHeader4, 90) end
    WhoHeads()
    Grid("WhoFrameButton", 17, -79, 17.5, { { "Name", 8, 112 }, { "Variable", 126, 94 }, { "Level", 224, 22 }, { "Class", 254, 74 } })
    WhoListScrollFrame:ClearAllPoints(); WhoListScrollFrame:SetPoint("TOPLEFT", f, "TOPLEFT", L, -79); WhoListScrollFrame:SetWidth(R - L - 13); WhoListScrollFrame:SetHeight(297)
    WhoFrameTotals:ClearAllPoints(); WhoFrameTotals:SetPoint("TOPLEFT", f, "TOPLEFT", L + 124, -388); WhoFrameTotals:SetWidth(R - L - 126); WhoFrameTotals:SetJustifyH("RIGHT")
    WhoFrameEditBox:SetHeight(20); WhoFrameEditBox:SetWidth(112); WhoFrameEditBox:ClearAllPoints(); WhoFrameEditBox:SetPoint("TOPLEFT", f, "TOPLEFT", L + 5, -386)
    Line(FOOTER, WhoFrameWhoButton, WhoFrameAddFriendButton, WhoFrameGroupInviteButton)
    hooksecurefunc("WhoList_Update", function()
        WhoHeads()
        for i = 1, 17 do
            _G["WhoFrameButton" .. i .. "Variable"]:SetWidth(94); _G["WhoFrameButton" .. i .. "Variable"]:SetTextColor(unpack(C.mute))
            _G["WhoFrameButton" .. i .. "Name"]:SetTextColor(unpack(C.text))
        end
    end)

    -- Гільдія
    Bed(GuildFrame, L, -80, R, -324); Bed(GuildFrame, L, -350, R, -412)
    GuildFrameLFGFrame:ClearAllPoints(); GuildFrameLFGFrame:SetPoint("TOPRIGHT", f, "TOPLEFT", R + 8, -49)
    for _, head in ipairs({ "GuildFrameColumnHeader", "GuildFrameGuildStatusColumnHeader" }) do
        for i = 1, 4 do local b = _G[head .. i]; b:ClearAllPoints(); b:SetPoint("TOPLEFT", f, "TOPLEFT", L + (head == "GuildFrameColumnHeader" and { 1, 121, 221, 251 } or { 1, 109, 173, 262 })[i], -81) end
    end
    local function GuildHeads()
        for i, w in ipairs({ 118, 100, 30, 90 }) do WhoFrameColumn_SetWidth(_G["GuildFrameColumnHeader" .. i], w) end
        for i, w in ipairs({ 106, 62, 87, 79 }) do WhoFrameColumn_SetWidth(_G["GuildFrameGuildStatusColumnHeader" .. i], w) end
        GuildFrameGuildListToggleButton:ClearAllPoints(); GuildFrameGuildListToggleButton:SetPoint("TOPRIGHT", f, "TOPLEFT", R, -326)
        GuildFrameGuildListToggleButton:SetWidth(20); GuildFrameGuildListToggleButton:SetHeight(20)
    end
    Grid("GuildFrameButton", 13, -107, 16.5, { { "Name", 8, 112 }, { "Zone", 126, 94 }, { "Level", 224, 22 }, { "Class", 254, 74 } })
    Grid("GuildFrameGuildStatusButton", 13, -107, 16.5, { { "Name", 8, 100 }, { "Rank", 113, 58 }, { "Note", 177, 82 }, { "Online", 266, 66 } })
    GuildListScrollFrame:ClearAllPoints(); GuildListScrollFrame:SetPoint("TOPLEFT", f, "TOPLEFT", L, -107); GuildListScrollFrame:SetWidth(R - L - 13); GuildListScrollFrame:SetHeight(215)
    GuildFrameTotals:ClearAllPoints(); GuildFrameTotals:SetPoint("TOPLEFT", f, "TOPLEFT", L + 2, -329)
    GuildFrameNotesLabel:ClearAllPoints(); GuildFrameNotesLabel:SetPoint("TOPLEFT", f, "TOPLEFT", L + 8, -356)
    GuildFrameNotesText:SetWidth(R - L - 16); GuildFrameNotesText:SetHeight(36)
    Line(FOOTER, GuildFrameGuildInformationButton, GuildFrameAddMemberButton, GuildFrameControlButton)
    GuildHeads()
    hooksecurefunc("GuildStatus_Update", function()
        GuildHeads()
        for i = 1, 13 do
            local b, s = _G["GuildFrameButton" .. i], _G["GuildFrameGuildStatusButton" .. i]
            _G["GuildFrameButton" .. i .. "Zone"]:SetWidth(94); _G["GuildFrameGuildStatusButton" .. i .. "Note"]:SetWidth(82)
            local on = b.guildIndex and select(9, GetGuildRosterInfo(b.guildIndex))
            if on then _G["GuildFrameButton" .. i .. "Name"]:SetTextColor(unpack(C.text)); _G["GuildFrameButton" .. i .. "Zone"]:SetTextColor(unpack(C.mute)) end
            if s.guildIndex and select(9, GetGuildRosterInfo(s.guildIndex)) then _G["GuildFrameGuildStatusButton" .. i .. "Name"]:SetTextColor(unpack(C.text)) end
        end
    end)

    -- Канали
    Bed(ChannelFrame, L, -80, 188, -410); Bed(ChannelFrame, 194, -80, R, -410)
    ChannelFrameAutoJoin:ClearAllPoints(); ChannelFrameAutoJoin:SetPoint("TOPLEFT", f, "TOPLEFT", L + 2, -56)
    ChannelListScrollFrame:ClearAllPoints(); ChannelListScrollFrame:SetPoint("TOPLEFT", f, "TOPLEFT", L + 5, -85); ChannelListScrollFrame:SetHeight(320)
    -- гра щоразу повертає список учасників на своє місце, просто на назву каналу
    local function Members() ChannelMemberButton1:ClearAllPoints(); ChannelMemberButton1:SetPoint("TOPLEFT", f, "TOPLEFT", 200, -102) end
    for i = 1, MAX_CHANNEL_MEMBER_BUTTONS or 22 do _G["ChannelMemberButton" .. i]:SetHeight(13.8) end
    hooksecurefunc("ChannelList_SetScroll", Members)
    Members()
    ChannelRosterChannelName:ClearAllPoints(); ChannelRosterChannelName:SetPoint("TOPLEFT", f, "TOPLEFT", 203, -86)
    ChannelRosterScrollFrame:ClearAllPoints(); ChannelRosterScrollFrame:SetPoint("TOPLEFT", f, "TOPLEFT", 194, -84); ChannelRosterScrollFrame:SetWidth(R - 194 - 21); ChannelRosterScrollFrame:SetHeight(322)
    A.SkinPushButton(ChannelFrameNewButton); A.ButtonFont(ChannelFrameNewButton)
    ChannelFrameNewButton:ClearAllPoints(); ChannelFrameNewButton:SetWidth(110); ChannelFrameNewButton:SetHeight(24); ChannelFrameNewButton:SetPoint("TOPRIGHT", f, "TOPLEFT", R, FOOTER)

    -- Рейд, поки групи немає
    RaidFrameRaidDescription:ClearAllPoints(); RaidFrameRaidDescription:SetPoint("TOPLEFT", f, "TOPLEFT", L + 4, -92); RaidFrameRaidDescription:SetWidth(R - L - 8)
    RaidFrameRaidDescription:SetTextColor(unpack(C.text)); RaidFrameRaidBrowserDescription:SetTextColor(unpack(C.mute)); RaidFrameRaidBrowserDescription:SetWidth(R - L - 8)
    A.SkinPushButton(RaidFrameNotInRaidRaidBrowserButton); A.ButtonFont(RaidFrameNotInRaidRaidBrowserButton); RaidFrameNotInRaidRaidBrowserButton:SetHeight(26)
    for _, b in ipairs({ RaidFrameConvertToRaidButton, RaidFrameRaidInfoButton }) do A.SkinPushButton(b); A.ButtonFont(b); b:SetHeight(24); b:SetWidth(130); b:ClearAllPoints() end
    RaidFrameConvertToRaidButton:SetPoint("TOPLEFT", f, "TOPLEFT", L, -50); RaidFrameRaidInfoButton:SetPoint("TOPRIGHT", f, "TOPLEFT", R, -50)

    for _, name in ipairs({ "GuildInfoEditBox", "AddFriendNoteEditBox", "FriendsFriendsNoteEditBox" }) do if _G[name] then _G[name].amdirSkin = true end end -- рамка вже є в полотна довкола
    for _, name in ipairs({ "AddFriendNoteFrame", "FriendsFriendsNoteFrame" }) do
        local n = _G[name]
        if n then Bare(n); A.Fill(n, "BACKGROUND", C.black, 0.5):SetAllPoints(); A.Edge(n, C.line, 1, 0) end
    end
    for _, name in ipairs({ "GuildInfoFrame", "GuildMemberDetailFrame", "GuildEventLogFrame", "GuildControlPopupFrame", "RaidInfoFrame", "ChannelFrameDaughterFrame", "AddFriendFrame", "FriendsFriendsFrame" }) do
        local w = _G[name]
        if w then
            local head = _G[name .. "HeaderText"] or _G[name:gsub("Frame$", "Title")] or _G[name .. "Title"]
            kit.Window(w, 5, -5, -5, 5)
            if head and head.SetFont then head:SetFont(A.TITLE, 15); head:SetTextColor(unpack(C.brass)) end
            if name == "GuildInfoFrame" or name == "GuildEventLogFrame" then head:ClearAllPoints(); head:SetPoint("TOPLEFT", 14, -10) end
            for _, r in ipairs({ w:GetRegions() }) do
                if r:IsObjectType("FontString") then
                    r:SetDrawLayer("OVERLAY") -- інакше підпис лишається під нашим полотном
                    if name == "RaidInfoFrame" and r:GetText() == RAID_INFORMATION then
                        r:SetFont(A.TITLE, 15); r:SetTextColor(unpack(C.brass)); r:ClearAllPoints(); r:SetPoint("TOPLEFT", 16, -14)
                    end
                end
            end
            w:HookScript("OnShow", function() kit.Inside(w, true) end)
            kit.Inside(w, true)
        end
        -- бічні віконця - поруч із вікном, а не поверх нього; у рейді праворуч ще стоїть ряд значків класів
        if w and (name:find("^Guild") or name == "RaidInfoFrame") then
            local function Beside()
                local more = name == "RaidInfoFrame" and GetNumRaidMembers() > 0 and 26 or 0
                w:ClearAllPoints(); w:SetPoint("TOPLEFT", f, "TOPLEFT", R + 10 + more, 0)
            end
            w:HookScript("OnShow", Beside)
            Beside()
        end
    end

    -- заголовки каналів гра малює каменем щоразу, як оновлює список
    local function Channels()
        for i = 1, 20 do
            local b = _G["ChannelButton" .. i]
            local t = b and b:GetNormalTexture()
            if t then t:SetTexture(C.raised[1], C.raised[2], C.raised[3], 1); t:SetTexCoord(0, 1, 0, 1); t:SetAlpha(b.header and 1 or 0) end
            if b and not b.amdirRow then b.amdirRow = true; b:SetHighlightTexture(A.WHITE); b:GetHighlightTexture():SetVertexColor(C.brass[1], C.brass[2], C.brass[3], 0.18); b:GetHighlightTexture():SetAllPoints() end
        end
    end
    if ChannelList_Update then hooksecurefunc("ChannelList_Update", Channels) end

    -- обмеження на золото й предмети: поле гри вище за рядок і вилазить за край
    for _, name in ipairs({ "GuildControlWithdrawGoldEditBox", "GuildControlWithdrawItemsEditBox" }) do
        local e, mask = _G[name], _G[name .. "Mask"]
        e:SetHeight(16); e:SetWidth(48); e:SetFont(A.TEXT, 11)
        if mask then for _, r in ipairs({ mask:GetRegions() }) do if r:IsObjectType("FontString") then r:SetFont(A.TEXT, 11) end end end
    end

    -- кнопки чорного списку: гра міняє їм ширину, а третя з'являється лише з увімкненим голосом
    function A.PlaceIgnore()
        if FriendsFrameMutePlayerButton:IsShown() then Line(FOOTER, FriendsFrameIgnorePlayerButton, FriendsFrameMutePlayerButton, FriendsFrameUnsquelchButton)
        else Line(FOOTER, FriendsFrameIgnorePlayerButton, FriendsFrameUnsquelchButton) end
    end
    hooksecurefunc("FriendsFrame_Update", A.PlaceIgnore)

    local function Fill()
        kit.Inside(f, true)
        -- вибір стовпця сидить рівно в заголовку
        local pick = WhoFrameDropDown.amdirBox
        WhoFrameDropDownText:SetWidth(70)
        if pick then pick:ClearAllPoints(); pick:SetPoint("TOPLEFT", WhoFrameColumnHeader2, 0, -1); pick:SetPoint("BOTTOMRIGHT", WhoFrameColumnHeader2, -2, 1) end
        for _, name in ipairs({ "AmdirVoiceGuildButton", "FriendsFrameIgnorePlayerButton", "FriendsFrameUnsquelchButton", "FriendsFrameMutePlayerButton" }) do if _G[name] then A.ButtonFont(_G[name]) end end
        Rows("FriendsFrameFriendsScrollFrameButton", 30); Rows("FriendsFrameIgnoreButton", 30); Rows("WhoFrameButton", 17)
        Channels(); Rows("GuildFrameButton", 13); Rows("GuildFrameGuildStatusButton", 13)
        A.PlaceIgnore()
    end
    -- кнопка гільд-войсу з'являється пізніше за вікно
    for _, w in ipairs({ f, WhoFrame, GuildFrame, ChannelFrame, RaidFrame }) do w:HookScript("OnShow", Fill) end
    Fill()
    A.SkinRaid()
end

-- Рейдові групи й кнопки класів збоку приходять окремим ігровим аддоном
local home = {}
-- верхні кнопки в рейді - рядком посередині; поза рейдом - де їх тримає гра
local function Top()
    local look, ready, info = RaidFrameRaidBrowserButton, RaidFrameReadyCheckButton, RaidFrameRaidInfoButton
    if not look or not ready or not info then return end
    if GetNumRaidMembers() == 0 then
        if home.moved then
            home.moved = nil
            RaidFrameRaidInfoButton:SetWidth(130); info:ClearAllPoints(); info:SetPoint("TOPRIGHT", FriendsFrame, "TOPLEFT", R, -50)
        end
        return
    end
    home.moved = true
    if ready:IsShown() then Line(-50, look, ready, info) else Line(-50, look, info) end
end
local function Raid()
    for g = 1, 8 do
        local f = _G["RaidGroup" .. g]
        if f and not f.amdirSkin then
            f.amdirSkin = true
            Bare(f)
            local label = _G["RaidGroup" .. g .. "Label"]
            local head = label and label:GetFontString()
            if head then head:ClearAllPoints(); head:SetPoint("LEFT", 6, 1) end
            -- картка групи: рамка, смуга заголовка з кількістю, відступи від рядків
            local card = CreateFrame("Frame", nil, f)
            card:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
            card:SetPoint("TOPLEFT", -2, 17); card:SetPoint("BOTTOMRIGHT", 3, -2)
            A.Fill(card, "BACKGROUND", C.panel, 0.75):SetAllPoints()
            local strip = A.Fill(card, "BORDER", C.raised, 1)
            strip:SetPoint("TOPLEFT"); strip:SetPoint("BOTTOMRIGHT", card, "TOPRIGHT", 0, -17)
            A.Edge(card, RIM, 1, 0, "ARTWORK")
            f.amdirCount = A.Text(card, 10, C.mute, "RIGHT"); f.amdirCount:SetPoint("TOPRIGHT", -7, -3)
            for i = 1, 5 do
                local b = _G["RaidGroup" .. g .. "Slot" .. i]
                for _, t in ipairs({ b:GetRegions() }) do if t:IsObjectType("FontString") then t:ClearAllPoints(); t:SetPoint("LEFT", 6, 0) end end
                local bg = A.Fill(b, "BACKGROUND", C.black, 0.35)
                bg:SetPoint("TOPLEFT", 1, -1); bg:SetPoint("BOTTOMRIGHT", -1, 1)
                local h = b:GetHighlightTexture()
                if h then h:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.2); h:SetTexCoord(0, 1, 0, 1); h:ClearAllPoints(); h:SetAllPoints(bg) end
            end
        end
    end
    for i = 1, 40 do
        local b = _G["RaidGroupButton" .. i]
        if b and not b.amdirSkin then
            b.amdirSkin = true
            for _, get in ipairs({ "GetNormalTexture", "GetHighlightTexture" }) do
                local t, on = b[get](b), get == "GetHighlightTexture"
                if t then
                    if on then t:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.2) else t:SetTexture(C.raised[1], C.raised[2], C.raised[3], 1) end
                    t:SetTexCoord(0, 1, 0, 1); t:ClearAllPoints(); t:SetPoint("TOPLEFT", 1, -1); t:SetPoint("BOTTOMRIGHT", -1, 1)
                end
            end
        end
    end
    A.Safe("raidcards", function()
        for g = 1, 8 do
            local f = _G["RaidGroup" .. g]
            if f then f:ClearAllPoints(); f:SetPoint("TOPLEFT", FriendsFrame, "TOPLEFT", L + 2 + (g - 1) % 2 * 175, -99 - math.floor((g - 1) / 2) * 105) end
        end
    end)
    -- іконки класів збоку: у грі картинка зсунута з кнопки під кам'яну вкладку, садимо її рівно на кнопку
    local coords = {}
    for _, v in pairs(RAID_CLASS_BUTTONS) do coords[v.button] = v.coords end
    for i = 1, 13 do
        local b, icon = _G["RaidClassButton" .. i], _G["RaidClassButton" .. i .. "IconTexture"]
        if b and not b.amdirSkin then
            b.amdirSkin = true
            local light = b:GetHighlightTexture()
            for _, t in ipairs({ b:GetRegions() }) do if t:IsObjectType("Texture") and t ~= icon and t ~= light then Clear(t) end end
            icon:ClearAllPoints(); icon:SetAllPoints()
            if light then light:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.25); light:ClearAllPoints(); light:SetAllPoints() end
            local c = coords[i]
            if c then local x, y = (c[2] - c[1]) * 0.12, (c[4] - c[3]) * 0.12; icon:SetTexCoord(c[1] + x, c[2] - x, c[3] + y, c[4] - y) end
            A.Edge(b, C.line, 1, 0, "OVERLAY")
            if i == 13 then b:ClearAllPoints(); b:SetPoint("BOTTOMLEFT", RaidFrame, "BOTTOMRIGHT", -8, 95) end
        end
    end
    if A.raidRows then return end
    A.raidRows = true
    -- рядок гравця: ім'я від лівого краю, за ним три значки, рівень і клас іконкою
    local function Members()
        Top()
        A.SizeSocial()
        A.SocialCount()
        for i = 1, GetNumRaidMembers() do
            local b = _G["RaidGroupButton" .. i]
            if b and b.name then
                local class = _G["RaidGroupButton" .. i .. "Class"]
                if not b.amdirClass then
                    local name, level = _G["RaidGroupButton" .. i .. "Name"], _G["RaidGroupButton" .. i .. "Level"]
                    name:SetWidth(79); name:ClearAllPoints(); name:SetPoint("LEFT", 6, 0); name:SetJustifyH("LEFT")
                    level:ClearAllPoints(); level:SetPoint("LEFT", 120, 0)
                    class:Hide()
                    local t = b:CreateTexture(nil, "OVERLAY")
                    t:SetWidth(12); t:SetHeight(12); t:SetPoint("RIGHT", -3, 0)
                    t:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
                    b.amdirClass = t
                end
                -- звання, роль і здобич: гра щоразу садить їх на лівий край, тобто на ім'я
                local at = 86
                for _, n in ipairs({ "Rank", "Role", "Loot" }) do
                    local icon = _G["RaidGroupButton" .. i .. n]
                    if icon and icon:IsShown() then icon:ClearAllPoints(); icon:SetPoint("LEFT", b, at, 0); at = at + 11 end
                end
                local check = _G["RaidGroupButton" .. i .. "ReadyCheck"]
                if check then check:ClearAllPoints(); check:SetPoint("LEFT", b, 108, 0) end
                local c = CLASS_ICON_TCOORDS[b.class or ""]
                if c then
                    local x, y = (c[2] - c[1]) * 0.12, (c[4] - c[3]) * 0.12
                    b.amdirClass:SetTexCoord(c[1] + x, c[2] - x, c[3] + y, c[4] - y)
                    local _, _, _, _, _, _, _, online, dead = GetRaidRosterInfo(i)
                    b.amdirClass:SetAlpha(online and not dead and 1 or 0.35); b.amdirClass:Show()
                else b.amdirClass:Hide() end
            end
        end
        -- «Пусто» під зайнятим місцем: хвостик літери визирав з-під рядка
        for g = 1, 8 do local count = 0; for i = 1, 5 do
            local slot = _G["RaidGroup" .. g .. "Slot" .. i]
            for _, t in ipairs({ slot:GetRegions() }) do if t:IsObjectType("FontString") then t:SetAlpha(slot.button and 0 or 1) end end
            if slot.button then count = count + 1 end
        end
            local text = _G["RaidGroup" .. g].amdirCount
            _G["RaidGroup" .. g]:SetAlpha(count > 0 and 1 or 0.8) -- гра гасить порожні групи до половини, рамка зникала
            text:SetText(count .. "/5"); text:SetTextColor(unpack(count > 0 and C.text or C.mute))
        end
    end
    hooksecurefunc("RaidGroupFrame_Update", Members)
    Members()
end
A:On("ADDON_LOADED", function(_, name) if name == "Blizzard_RaidUI" and FriendsFrame.amdirSocial then Raid() end end)
A.SkinRaid = function() if IsAddOnLoaded("Blizzard_RaidUI") then Raid() end end
