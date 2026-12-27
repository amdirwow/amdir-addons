-- Amdir Interface: чат-бар. Одне натискання, і пишеш у потрібний канал.
local _, A = ...
local C = A.C

local function Raid() return GetNumRaidMembers() > 0 end
local function Pvp() return select(2, IsInInstance()) == "pvp" end
local LIST = {
    { "SAY", "С", "Сказати" }, { "YELL", "К", "Крикнути" },
    { "PARTY", "Гр", "Група", function() return GetNumPartyMembers() > 0 end, { "PARTY_LEADER" } },
    { "RAID", "Р", "Рейд", function() return Raid() and not Pvp() end, { "RAID_LEADER" } },
    { "RAID_WARNING", "О!", "Оголошення рейду", function() return Raid() and not Pvp() and (IsRaidLeader() or IsRaidOfficer()) end },
    { "BATTLEGROUND", "ПБ", "Поле бою", Pvp, { "BATTLEGROUND_LEADER" } },
    { "GUILD", "Г", "Гільдія", function() return IsInGuild() end },
    { "OFFICER", "Оф", "Офіцери", function() return IsInGuild() and CanEditOfficerNote() end },
    { "WHISPER", "Ш", "Шепіт" }, { "EMOTE", "Е", "Емоція" },
}

-- Ігрове меню чату: емоції, мови, голосові команди, макроси. Його власну кнопку біля чату ми прибрали.
function A.ChatMenu(owner)
    if ChatMenu:IsShown() then ChatMenu:Hide() return end
    ChatMenu.chatFrame = SELECTED_DOCK_FRAME or DEFAULT_CHAT_FRAME
    ChatMenu:ClearAllPoints()
    ChatMenu:SetPoint("BOTTOMLEFT", owner, "TOPLEFT", 0, 4)
    ChatMenu:Show()
end

A:Module("chatbar", {
    name = "Чат-бар", tip = "Рядок кнопок каналів над чатом. Права кнопка мишки відкриває меню каналу.", rivals = { "ChatBar" },
    options = {
        { key = "words", type = "switch", text = "Повні назви", default = false, apply = "RefreshChatBar" },
        { key = "vertical", type = "switch", text = "Стовпчиком", default = false, apply = "RefreshChatBar" },
        { key = "size", type = "slider", text = "Висота кнопок", min = 16, max = 30, step = 1, default = 19, apply = "RefreshChatBar" },
        { key = "flash", type = "switch", text = "Блимати, коли в каналі пишуть", default = true },
        { key = "channels", type = "switch", text = "Загальні й власні канали", default = true, apply = "RefreshChatBar" },
        { key = "roll", type = "switch", text = "Кнопка /roll", default = true, apply = "RefreshChatBar" },
        { key = "menu", type = "switch", text = "Кнопка меню чату", default = true, apply = "RefreshChatBar", tip = "Емоції, мови, голосові команди й макроси." },
        { key = "hidden", default = {} },
    },
    Page = function(p, y, w)
        A.Button(p, w, 24, "Повернути сховані кнопки", function() A.db.chatbar.hidden = {}; if A.RefreshChatBar then A.RefreshChatBar() end end):SetPoint("TOPLEFT", 0, y)
    end,
    Enable = function(_, db)
        local m = A:Mover("chatbar", "Чат-бар", 200, 20, "BOTTOMLEFT", 14, A.db.chat.h + 14)
        -- з чужим чатом стаємо над його вікном, вище вкладок
        m.follow = A.chatMover and { "BOTTOMLEFT", A.chatMover, "TOPLEFT", 0, 5 } or { "BOTTOMLEFT", ChatFrame1, "TOPLEFT", 0, 30 }
        A:PlaceMover(m)
        local bar = CreateFrame("Frame", "AmdirInterfaceChatBar", UIParent)
        bar:SetFrameStrata("LOW") -- під вікнами, а не поверх них
        bar:SetPoint("BOTTOMLEFT", m)
        bar:SetWidth(200); bar:SetHeight(20)
        local buttons, blink = {}, {}

        -- Почати писати в канал, не гублячи вже набраного.
        local function Open(kind, number)
            local e = ChatEdit_ChooseBoxForSend()
            if ChatEdit_GetActiveWindow() ~= e then ChatEdit_ActivateChat(e) end
            if kind == "WHISPER" then
                local name = UnitIsPlayer("target") and UnitIsFriend("player", "target") and not UnitIsUnit("player", "target") and UnitName("target") or ChatEdit_GetLastTellTarget()
                if not name or name == "" then e:SetText("/w "); return end
                e:SetAttribute("tellTarget", name)
            elseif kind == "CHANNEL" then e:SetAttribute("channelTarget", number) end
            e:SetAttribute("chatType", kind)
            ChatEdit_UpdateHeader(e)
        end
        local function Menu(b)
            local items = {}
            local sticky = ChatTypeInfo[b.kind] and ChatTypeInfo[b.kind].sticky == 1
            if b.kind == "CHANNEL" then
                items[#items + 1] = { "Хто в каналі", function() ListChannelByName(b.number) end }
                items[#items + 1] = { "Вийти з каналу", function() LeaveChannelByName(b.long) end }
            elseif b.kind == "WHISPER" then
                items[#items + 1] = { "Відповісти останньому", function() ChatFrame_ReplyTell() end }
            elseif b.kind == "PARTY" or b.kind == "RAID" then
                items[#items + 1] = { "Перевірити готовність", function() DoReadyCheck() end }
            end
            if ChatTypeInfo[b.kind] then
                items[#items + 1] = { sticky and "Не запам'ятовувати канал" or "Запам'ятовувати канал", function()
                    A.db.chatplus.sticky[b.kind] = not sticky
                    ChatTypeInfo[b.kind].sticky = sticky and 0 or 1
                end }
            end
            items[#items + 1] = { "Сховати кнопку", function() db.hidden[b.id] = true; A.RefreshChatBar() end }
            A.Menu(b, b.long, items)
        end
        local function Get(i)
            local b = buttons[i]
            if b then return b end
            b = CreateFrame("Button", nil, bar)
            b:RegisterForClicks("AnyUp")
            A.Fill(b, "BACKGROUND", C.ink, 0.85):SetAllPoints()
            A.Edge(b, C.black, 1, 0)
            b.glow = A.Fill(b, "ARTWORK", C.text, 0)
            b.glow:SetAllPoints()
            b.stripe = A.Fill(b, "ARTWORK")
            b.stripe:SetPoint("BOTTOMLEFT", 1, 1); b.stripe:SetPoint("BOTTOMRIGHT", -1, 1); b.stripe:SetHeight(2)
            b.text = A.Text(b, 11, C.text, "CENTER")
            b.text:SetPoint("CENTER", 0, 1)
            b:SetScript("OnClick", function(self, button)
                blink[self.number or self.id] = nil
                self.glow:SetTexture(1, 1, 1, 0)
                if button == "RightButton" then Menu(self) elseif self.kind == "MENU" then GameTooltip:Hide(); A.ChatMenu(self) elseif self.kind == "ROLL" then RandomRoll(1, 100) else Open(self.kind, self.number) end
            end)
            b:SetScript("OnEnter", function(self) self.over = true; self.glow:SetTexture(self.r, self.g, self.b, 0.25); A.Tip(self, self.long, self.kind == "MENU" and "Емоції, мови, голосові команди, макроси." or self.kind == "ROLL" and "Кинути 1-100. Права кнопка: меню" or "Писати сюди. Права кнопка: меню") end)
            b:SetScript("OnLeave", function(self) self.over = nil; self.glow:SetTexture(1, 1, 1, 0); GameTooltip:Hide() end)
            buttons[i] = b
            return b
        end
        function A.RefreshChatBar()
            local n, x, y = 0, 0, 0
            local function Add(id, kind, short, long, number)
                if db.hidden[id] then return end
                n = n + 1
                local b = Get(n)
                local c = ChatTypeInfo[number and "CHANNEL" .. number or kind] or { r = 0.84, g = 0.63, b = 0.24 }
                b.id, b.kind, b.long, b.number, b.r, b.g, b.b = id, kind, long, number, c.r, c.g, c.b
                b.text:SetFont(A.TEXT, math.floor(db.size * 0.62))
                b.text:SetText(db.words and long or short)
                b.text:SetTextColor(c.r, c.g, c.b)
                b.stripe:SetTexture(c.r, c.g, c.b, 0.9)
                b:SetHeight(db.size)
                b:SetWidth(math.max(db.size + 5, b.text:GetStringWidth() + 10))
                b:ClearAllPoints()
                if db.vertical then b:SetPoint("BOTTOMLEFT", 0, y); y = y + db.size + 3
                else b:SetPoint("BOTTOMLEFT", x, 0); x = x + b:GetWidth() + 3 end
                b:Show()
            end
            if db.menu then Add("MENU", "MENU", "Меню", "Меню чату") end
            for _, k in ipairs(LIST) do if not k[4] or k[4]() then Add(k[1], k[1], k[2], k[3]) end end
            if db.channels then
                local list = { GetChannelList() }
                for i = 1, #list, 2 do
                    local name = tostring(list[i + 1])
                    -- службові канали аддонів не для розмов
                    if not name:find("^Crb") and not name:find("^GatherMate") and not name:find("^LFG") then Add("ch:" .. name, "CHANNEL", tostring(list[i]), name, list[i]) end
                end
            end
            if db.roll then Add("ROLL", "ROLL", "1-100", "1-100") end
            for i = n + 1, #buttons do buttons[i]:Hide() end
            bar:SetWidth(math.max(20, x)); bar:SetHeight(math.max(db.size, y))
        end
        A.RefreshChatBar()
        A:On("PLAYER_ENTERING_WORLD PARTY_MEMBERS_CHANGED RAID_ROSTER_UPDATE PLAYER_GUILD_UPDATE CHANNEL_UI_UPDATE CHAT_MSG_CHANNEL_NOTICE UPDATE_CHAT_COLOR", function() A.After("chatbar", 0.5, A.RefreshChatBar) end)

        local kinds = {}
        for _, k in ipairs(LIST) do kinds["CHAT_MSG_" .. k[1]] = k[1]; for _, more in ipairs(k[5] or {}) do kinds["CHAT_MSG_" .. more] = k[1] end end
        local events = "CHAT_MSG_CHANNEL"
        for e in pairs(kinds) do events = events .. " " .. e end
        A:On(events, function(e, _, who, ...)
            if not db.flash or who == UnitName("player") then return end
            blink[kinds[e] or select(6, ...)] = GetTime() + 4
            bar.live = true
        end)
        bar:SetScript("OnUpdate", function(self)
            if not self.live then return end
            local now, any = GetTime(), false
            for _, b in ipairs(buttons) do
                local stop = blink[b.number or b.id or ""]
                if stop and b:IsShown() and not b.over then
                    if now < stop then any = true; b.glow:SetTexture(b.r, b.g, b.b, 0.18 + 0.18 * math.sin(now * 6))
                    else blink[b.number or b.id] = nil; b.glow:SetTexture(1, 1, 1, 0) end
                end
            end
            self.live = any
        end)
    end,
})
