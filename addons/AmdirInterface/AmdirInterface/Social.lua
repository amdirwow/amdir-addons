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
            h:SetVertexColor(C.brass[1], C.brass[2], C.brass[3], 0.18); h:SetAllPoints()
        end
    end
end

-- Підкладка списку
local function Bed(f, x1, y1, x2, y2)
    local p = CreateFrame("Frame", nil, f)
    p:SetFrameLevel(f:GetFrameLevel())
    p:SetPoint("TOPLEFT", FriendsFrame, x1, y1); p:SetPoint("BOTTOMRIGHT", FriendsFrame, "TOPLEFT", x2, y2)
    A.Fill(p, "BACKGROUND", C.black, 0.35):SetAllPoints()
    A.Edge(p, C.line, 1, 0)
    return p
end

local function Cross(b)
    if not b or b.amdirSkin then return end
    b:SetWidth(22); b:SetHeight(22)
    A.SkinPushButton(b)
    local x = A.Text(b, 12, C.text, "CENTER")
    x:SetPoint("CENTER"); x:SetText("x")
end

function A.SkinSocial()
    local f, kit = FriendsFrame, A.SkinKit
    if not f or f.amdirSocial then return end
    f.amdirSocial = true

    Bare(f)
    A.Sheet(f, f, 11, -12, -33, 76, C.ink, 0.96)
    local title = FriendsFrameTitleText
    title:SetFont(A.TITLE, 16); title:SetTextColor(unpack(C.brass)); title:ClearAllPoints(); title:SetPoint("TOP", -11, -16)
    Cross(FriendsFrameCloseButton)
    FriendsFrameCloseButton:ClearAllPoints(); FriendsFrameCloseButton:SetPoint("TOPRIGHT", -39, -18)
    Tabs(f, "FriendsFrameTab", 5, 8, -3, -8, 6)
    if FriendsTabHeader then Tabs(FriendsTabHeader, "FriendsTabHeaderTab", 3, 2, -8, -2, 1) end

    -- Carbonite кладе вікно до себе й додає свої вкладки: малюємо їх як наші
    local function NxTabs()
        local bar = Nx and Nx.Soc and Nx.Soc.Bar
        for _, tab in pairs(bar and bar.Tab1 or {}) do
            local but = tab.But2
            local b = but.Frm
            if not b.amdirSkin then
                b.amdirSkin = true
                b.tex:Hide()
                local box = CreateFrame("Frame", nil, b)
                box:SetFrameLevel(math.max(0, b:GetFrameLevel() - 1))
                box:SetPoint("TOPLEFT", 0, -1); box:SetPoint("BOTTOMRIGHT", 1, 0)
                local fill = A.Fill(box, "BACKGROUND", C.raised)
                fill:SetAllPoints()
                A.Edge(box)
                but.FSt:SetFont(A.TEXT, 11)
                local function Paint()
                    local on = but.Pre
                    fill:SetTexture(on and 0.26 or C.raised[1], on and 0.21 or C.raised[2], on and 0.11 or C.raised[3], 1)
                    box:SetEdge((on or but.Ove) and C.brass or C.line)
                    if but.Ove and Nx.But.OvF then Nx.But.OvF:Hide() end
                    but.FSt:SetText(tab.Nam); but.FSt:SetTextColor(unpack(on and C.text or C.brass))
                    but.FSt:ClearAllPoints(); but.FSt:SetPoint("CENTER", 0, 0)
                end
                but.Upd = function(self) Nx.But.Upd(self); Paint() end
                but.SetText = Paint
                Paint()
            end
        end
    end
    local function Home()
        if not NxSocial or NxSocial.amdirSkin then return end
        NxSocial.amdirSkin = true
        NxSocial:HookScript("OnShow", function() A.After("nxtabs", 0, NxTabs) end)
        A.After("nxtabs", 0, NxTabs)
    end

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
    Bed(FriendsListFrame, 18, -96, 344, -410); Bed(IgnoreListFrame, 18, -96, 344, -410)
    if PendingListFrame then Bed(PendingListFrame, 18, -96, 344, -410) end
    Bed(WhoFrame, 18, -94, 344, -386)
    Bed(GuildFrame, 18, -94, 344, -336); Bed(GuildFrame, 18, -340, 344, -406)

    Bed(ChannelFrame, 18, -70, 176, -410); Bed(ChannelFrame, 180, -70, 344, -380)
    WhoFrameEditBox:SetHeight(20); WhoFrameEditBox:SetWidth(314); WhoFrameEditBox:ClearAllPoints(); WhoFrameEditBox:SetPoint("BOTTOMLEFT", FriendsFrame, "BOTTOMLEFT", 24, 105)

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
            w:HookScript("OnShow", function() kit.Inside(w, true) end)
            kit.Inside(w, true)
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

    local function Fill()
        Home()
        kit.Inside(f, true)
        Rows("FriendsFrameFriendsScrollFrameButton", 30); Rows("FriendsFrameIgnoreButton", 30); Rows("WhoFrameButton", 17)
        Channels(); Rows("GuildFrameButton", 13); Rows("GuildFrameGuildStatusButton", 13)
    end
    -- кнопка гільд-войсу з'являється пізніше за вікно
    for _, w in ipairs({ f, WhoFrame, GuildFrame, ChannelFrame, RaidFrame }) do w:HookScript("OnShow", Fill) end
    hooksecurefunc(f, "SetParent", Home)
    Fill()
    A.SkinRaid()
end

-- Рейдові групи й кнопки класів збоку приходять окремим ігровим аддоном
local home = {}
-- верхні кнопки в рейді - рядком посередині; поза рейдом - де їх тримає гра
local function Top()
    local look, ready, info = RaidFrameRaidBrowserButton, RaidFrameReadyCheckButton, RaidFrameRaidInfoButton
    if not look or not ready or not info then return end
    for _, b in ipairs({ look, info }) do if not home[b] then home[b] = { b:GetPoint() } end end
    if GetNumRaidMembers() == 0 then
        if home.moved then home.moved = nil; for _, b in ipairs({ look, info }) do b:ClearAllPoints(); b:SetPoint(unpack(home[b])) end end
        return
    end
    home.moved = true
    local three = ready:IsShown()
    look:ClearAllPoints(); look:SetPoint("TOPLEFT", RaidFrame, "TOPLEFT", three and 44 or 90, -37)
    if three then ready:ClearAllPoints(); ready:SetPoint("LEFT", look, "RIGHT", 2, 0) end
    info:ClearAllPoints(); info:SetPoint("LEFT", three and ready or look, "RIGHT", 2, 0)
end
local function Raid()
    for g = 1, 8 do
        local f = _G["RaidGroup" .. g]
        if f and not f.amdirSkin then
            f.amdirSkin = true
            Bare(f)
            for i = 1, 5 do
                local b = _G["RaidGroup" .. g .. "Slot" .. i]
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
            if i == 13 then b:ClearAllPoints(); b:SetPoint("BOTTOMLEFT", RaidFrame, "BOTTOMRIGHT", -29, 95) end
        end
    end
    if A.raidRows then return end
    A.raidRows = true
    -- рядок гравця: місце під три значки, довше ім'я, клас - іконкою
    local function Members()
        Top()
        for i = 1, GetNumRaidMembers() do
            local b = _G["RaidGroupButton" .. i]
            if b and b.name then
                local class = _G["RaidGroupButton" .. i .. "Class"]
                if not b.amdirClass then
                    local name, level = _G["RaidGroupButton" .. i .. "Name"], _G["RaidGroupButton" .. i .. "Level"]
                    name:SetWidth(82); name:ClearAllPoints(); name:SetPoint("LEFT", 36, 0)
                    level:ClearAllPoints(); level:SetPoint("LEFT", 120, 0)
                    class:Hide()
                    local t = b:CreateTexture(nil, "OVERLAY")
                    t:SetWidth(12); t:SetHeight(12); t:SetPoint("RIGHT", -3, 0)
                    t:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
                    b.amdirClass = t
                end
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
        for g = 1, 8 do for i = 1, 5 do
            local slot = _G["RaidGroup" .. g .. "Slot" .. i]
            for _, t in ipairs({ slot:GetRegions() }) do if t:IsObjectType("FontString") then t:SetAlpha(slot.button and 0 or 1) end end
        end end
    end
    hooksecurefunc("RaidGroupFrame_Update", Members)
    Members()
end
A:On("ADDON_LOADED", function(_, name) if name == "Blizzard_RaidUI" and FriendsFrame.amdirSocial then Raid() end end)
A.SkinRaid = function() if IsAddOnLoaded("Blizzard_RaidUI") then Raid() end end
