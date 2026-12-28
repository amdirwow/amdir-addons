-- Amdir Interface: чат.
local _, A = ...
local C = A.C

StaticPopupDialogs["AMDIRINTERFACE_URL"] = {
    text = "Скопіюй посилання: Ctrl+C", button1 = CLOSE, hasEditBox = 1, hasWideEditBox = 1, timeout = 0, whileDead = 1, hideOnEscape = 1,
    OnShow = function(self) local e = _G[self:GetName() .. "WideEditBox"]; e:SetText(A.url or ""); e:SetFocus(); e:HighlightText() end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
}

local ADDRESS = { "(%a+://%S+)", "(www%.%S+%.%S+)", "([%w_%-%.]+@[%w_%-]+%.%a+)" }
local function Links(_, _, text, ...)
    if not text:find("|H", 1, true) then
        for _, p in ipairs(ADDRESS) do
            local new, n = text:gsub(p, "|cff7fb8ff|Hurl:%1|h[%1]|h|r", 1)
            if n > 0 then return false, new, ... end
        end
    end
end

A:Module("chat", {
    name = "Вікно чату", tip = "Темна панель. Коліщатко гортає, з Shift - одразу в кінець. Посилання можна скопіювати.",
    rivals = { "Chatter", "Prat-3.0", "BasicChatMods" },
    options = {
        { key = "w", type = "slider", text = "Ширина", min = 200, max = 640, step = 10, default = 340, apply = "RefreshChat" },
        { key = "h", type = "slider", text = "Висота", min = 80, max = 420, step = 10, default = 140, apply = "RefreshChat" },
        { key = "font", type = "slider", text = "Розмір шрифту", min = 10, max = 24, step = 1, default = 13, apply = "ChatSize", tip = "Для всіх вікон. Окремо для одного: правий клік по вкладці, «Розмір шрифту»." },
        { key = "back", type = "slider", text = "Тло, %", min = 0, max = 100, step = 5, default = 70, apply = "RefreshChat" },
        { key = "edge", type = "switch", text = "Окантовка", default = true, apply = "RefreshChat", tip = "Тонка лінія навколо чату. З тлом 0% зникає сама." },
        { key = "fade", type = "switch", text = "Старі рядки згасають", default = true, apply = "RefreshChat" },
        { key = "class", type = "switch", text = "Імена кольором класу", default = true, reload = true },
        { key = "short", type = "switch", text = "Короткі назви каналів", default = true, reload = true, tip = "[1. Загальний] стає [1], [Гільдія] - [Г]." },
        { key = "stamp", type = "choice", text = "Час біля рядка", list = { { "", "Немає" }, { "%H:%M", "17:46" }, { "%H:%M:%S", "17:46:09" } }, default = "" },
        { key = "level", type = "switch", text = "Рівень біля імені", default = false, tip = "Для тих, чий рівень уже відомо: гільдія, друзі, група, твоя ціль." },
        { key = "lines", type = "slider", text = "Скільки рядків пам'ятати", min = 100, max = 2000, step = 100, default = 500, reload = true },
    },
    Enable = function(_, db)
        local m = A:Mover("chat", "Чат", db.w, db.h, "BOTTOMLEFT", 14, 10)
        A.chatMover = m
        -- на вузькому екрані чат не лізе під панелі дій, поки його не пересунули
        local function Width() return A.Plan().chat.w end
        local panel = CreateFrame("Frame", "AmdirInterfaceChatPanel", UIParent)
        panel:SetFrameStrata("BACKGROUND")
        panel:SetFrameLevel(1)
        panel:SetAllPoints(m)
        A.Panel(panel, 1) -- прозорість задає RefreshChat
        local head = A.Fill(panel, "BORDER", C.raised, 0.55)
        head:SetPoint("TOPLEFT"); head:SetPoint("TOPRIGHT"); head:SetHeight(22)

        for _, name in ipairs({ "FriendsMicroButton", "ChatFrameMenuButton" }) do if _G[name] then A.Kill(_G[name]) end end -- замість другої - кнопка "Меню" в чат-барі
        CHAT_FRAME_TAB_SELECTED_NOMOUSE_ALPHA, CHAT_FRAME_TAB_NORMAL_NOMOUSE_ALPHA, CHAT_FRAME_TAB_NORMAL_MOUSEOVER_ALPHA = 1, 0.55, 0.9

        local function Tab(tab, selected)
            local t = tab:GetFontString()
            if not t then return end
            t:SetFont(A.TEXT, 12)
            if selected then t:SetTextColor(1, 0.86, 0.52) else t:SetTextColor(unpack(C.mute)) end
        end
        local function Skin(f)
            if f.amdirSkin then return end
            f.amdirSkin = true
            local name = f:GetName()
            for _, part in ipairs(CHAT_FRAME_TEXTURES) do local t = _G[name .. part]; if t then t:SetTexture(nil) end end
            A.Kill(_G[name .. "ButtonFrame"])
            f:SetClampRectInsets(0, 0, 0, 0)
            local tab = _G[name .. "Tab"]
            if tab then
                for _, part in ipairs({ "Left", "Middle", "Right", "SelectedLeft", "SelectedMiddle", "SelectedRight", "HighlightLeft", "HighlightMiddle", "HighlightRight" }) do
                    local t = _G[name .. "Tab" .. part]
                    if t then t:SetTexture(nil) end
                end
                Tab(tab, f:GetID() == 1)
            end
            local e = _G[name .. "EditBox"]
            if e then
                for _, part in ipairs({ "Left", "Mid", "Right", "FocusLeft", "FocusMid", "FocusRight" }) do local t = _G[name .. "EditBox" .. part]; if t then t:SetTexture(nil) end end
                e:SetAltArrowKeyMode(false)
                e:ClearAllPoints()
                e:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)
                e:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, 0)
                e:SetHeight(23)
                e:SetFont(A.TEXT, 13)
                e.header:SetFont(A.TEXT, 13)
                A.Fill(e, "BACKGROUND", C.ink, 0.98):SetAllPoints()
                A.Edge(e, C.brass)
                e:Hide()
            end
            f:HookScript("OnMouseWheel", function(self, d)
                if IsShiftKeyDown() then if d > 0 then self:ScrollToTop() else self:ScrollToBottom() end
                elseif IsControlKeyDown() then if d > 0 then self:PageUp() else self:PageDown() end end
            end)
            if f:GetMaxLines() ~= db.lines then f:SetMaxLines(db.lines) end
            if f ~= ChatFrame2 then
                local add = f.AddMessage
                f.amdirLines = {}
                f.AddMessage = function(self, text, ...)
                    if type(text) == "string" then
                        if db.short then text = text:gsub("|Hchannel:(.-)|h%[(%d+)%. [^%]]-%]|h", "|Hchannel:%1|h[%2]|h") end
                        if A.ChatLine then text = A.ChatLine(text) end
                        if db.stamp ~= "" then text = "|cff6f7889" .. date(db.stamp) .. "|r " .. text end
                        local keep = self.amdirLines
                        keep[#keep + 1] = text
                        if #keep > 600 then tremove(keep, 1) end
                    end
                    return add(self, text, ...)
                end
            end
            -- стрілка вниз, коли прокручено вгору
            local down = A.Button(f, 22, 18, "v", function() f:ScrollToBottom() end, "До останнього рядка")
            down:SetPoint("BOTTOMRIGHT", 0, 0)
            down:SetFrameLevel(f:GetFrameLevel() + 5)
            down:Hide()
            local wait = 0
            f:HookScript("OnUpdate", function(self, dt)
                wait = wait + dt
                if wait < 0.25 then return end
                wait = 0
                if self:AtBottom() then down:Hide() else down:Show() end
            end)
        end
        -- Розмір, вибраний у меню вкладки, свій для кожного вікна. Повзунок у /ai ставить один на всі.
        local function Letters(f) f:SetFont(A.TEXT, db.sizes and db.sizes[f:GetID()] or db.font) end
        local pulled
        local function Refresh()
            if pulled then return end
            m:SetWidth(Width()); m:SetHeight(db.h)
            panel.bg:SetAlpha(db.back / 100); panel.shadow:SetAlpha(db.back / 100); head:SetAlpha(db.back / 100)
            panel:SetEdge(C.line, db.edge and db.back > 0 and 1 or 0)
            for i = 1, NUM_CHAT_WINDOWS do
                local f = _G["ChatFrame" .. i]
                Skin(f)
                Letters(f)
                f:SetShadowOffset(1, -1); f:SetShadowColor(0, 0, 0, 0.9)
                f:SetFading(db.fade); f:SetTimeVisible(90)
            end
            ChatFrame1:ClearAllPoints()
            ChatFrame1:SetPoint("TOPLEFT", m, "TOPLEFT", 6, -26)
            ChatFrame1:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", -6, 6)
            GeneralDockManager:ClearAllPoints()
            GeneralDockManager:SetPoint("TOPLEFT", m, "TOPLEFT", 0, 0)
            GeneralDockManager:SetPoint("TOPRIGHT", m, "TOPRIGHT", 0, 0)
            GeneralDockManager:SetHeight(22)
        end
        A.RefreshChat = Refresh
        A.OnPlan(Refresh)
        A.ChatSize = function() db.sizes = nil; Refresh() end
        -- Вікно можна тягти за вкладку й розтягувати за куток, як у грі: панель, вкладки й чат-бар їдуть разом із ним.
        local grip = ChatFrame1.resizeButton
        local size = grip:GetScript("OnMouseDown")
        grip:SetScript("OnMouseDown", function(...)
            -- чат тримається за панель двома кутами, а розтягнути можна лише вільний
            local x, y, w, h = ChatFrame1:GetLeft(), ChatFrame1:GetTop(), ChatFrame1:GetWidth(), ChatFrame1:GetHeight()
            ChatFrame1:ClearAllPoints()
            ChatFrame1:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
            ChatFrame1:SetWidth(w); ChatFrame1:SetHeight(h)
            return size(...)
        end)
        panel:SetScript("OnUpdate", function()
            local now = MOVING_CHATFRAME == ChatFrame1 or grip:GetButtonState() == "PUSHED"
            if now and not pulled then
                pulled = true
                m:ClearAllPoints()
                m:SetPoint("TOPLEFT", ChatFrame1, "TOPLEFT", -6, 26)
                m:SetPoint("BOTTOMRIGHT", ChatFrame1, "BOTTOMRIGHT", 6, -6)
            elseif pulled and not now then
                db.w = math.max(200, math.floor(ChatFrame1:GetWidth() + 12.5))
                db.h = math.max(80, math.floor(ChatFrame1:GetHeight() + 32.5))
                A.SaveMover(m)
                pulled = false
                Refresh()
            end
        end)
        UIPARENT_MANAGED_FRAME_POSITIONS["ChatFrame1"] = nil
        UIPARENT_MANAGED_FRAME_POSITIONS["ChatFrame2"] = nil
        ChatFrame1:SetMovable(true)
        ChatFrame1:SetUserPlaced(true)
        Refresh()
        hooksecurefunc("FCF_RestorePositionAndDimensions", function(f) if f == ChatFrame1 then A.After("chat", 0, Refresh) end end)
        hooksecurefunc("FCFTab_UpdateColors", Tab)
        -- гра кличе це й сама під час входу, але тоді без кнопки меню
        hooksecurefunc("FCF_SetChatWindowFontSize", function(button, f, size)
            f = f or FCF_GetCurrentChatFrame()
            size = size or button and button.value
            if not f then return end
            if button and size then db.sizes = db.sizes or {}; db.sizes[f:GetID()] = size end
            Letters(f)
        end)
        hooksecurefunc("FCF_OpenTemporaryWindow", function() A.After("chat", 0, function()
            for _, name in ipairs(CHAT_FRAMES) do if _G[name] then Skin(_G[name]); Letters(_G[name]) end end
        end) end)
        hooksecurefunc("ChatEdit_UpdateHeader", function(e) if e.header then e:SetTextInsets(8 + e.header:GetWidth(), 8, 0, 0); e.header:ClearAllPoints(); e.header:SetPoint("LEFT", 7, 0) end end)
        A:On("PLAYER_ENTERING_WORLD UPDATE_CHAT_WINDOWS DISPLAY_SIZE_CHANGED", function() A.After("chat", 0.1, Refresh) end)
        SetCVar("chatMouseScroll", "1")
        SetCVar("chatStyle", "classic")
        for i = 1, NUM_CHAT_WINDOWS do _G["ChatFrame" .. i]:EnableMouseWheel(true); if not _G["ChatFrame" .. i]:GetScript("OnMouseWheel") then _G["ChatFrame" .. i]:SetScript("OnMouseWheel", FloatingChatFrame_OnMouseScroll) end end

        if db.class then
            for _, t in ipairs({ "SAY", "YELL", "EMOTE", "GUILD", "OFFICER", "WHISPER", "WHISPER_INFORM", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "BATTLEGROUND", "BATTLEGROUND_LEADER", "ACHIEVEMENT", "GUILD_ACHIEVEMENT" }) do
                if ChatTypeInfo[t] then ChatTypeInfo[t].colorNameByClass = true end
            end
            for i = 1, 10 do if ChatTypeInfo["CHANNEL" .. i] then ChatTypeInfo["CHANNEL" .. i].colorNameByClass = true end end
        end
        if db.short then
            CHAT_GUILD_GET = "|Hchannel:Guild|h[Г]|h %s: "
            CHAT_OFFICER_GET = "|Hchannel:o|h[О]|h %s: "
            CHAT_PARTY_GET = "|Hchannel:Party|h[Гр]|h %s: "
            CHAT_PARTY_LEADER_GET = "|Hchannel:Party|h[ЛГ]|h %s: "
            CHAT_RAID_GET = "|Hchannel:raid|h[Р]|h %s: "
            CHAT_RAID_LEADER_GET = "|Hchannel:raid|h[ЛР]|h %s: "
            CHAT_BATTLEGROUND_GET = "|Hchannel:Battleground|h[ПБ]|h %s: "
            CHAT_BATTLEGROUND_LEADER_GET = "|Hchannel:Battleground|h[ЛПБ]|h %s: "
        end
        for _, e in ipairs({ "SAY", "YELL", "GUILD", "OFFICER", "WHISPER", "WHISPER_INFORM", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "BATTLEGROUND", "BATTLEGROUND_LEADER", "CHANNEL", "SYSTEM" }) do
            ChatFrame_AddMessageEventFilter("CHAT_MSG_" .. e, Links)
        end
        local item = ItemRefTooltip.SetHyperlink
        ItemRefTooltip.SetHyperlink = function(self, link, ...)
            if link:sub(1, 4) == "url:" then self:Hide(); A.url = link:sub(5); StaticPopup_Show("AMDIRINTERFACE_URL") return end
            if link:sub(1, 7) == "invite:" then self:Hide(); InviteUnit(link:sub(8)) return end
            return item(self, link, ...)
        end
    end,
})
