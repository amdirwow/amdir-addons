-- Amdir Interface: зручності чату. Те, що гравці люблять у Chatter: копіювання, підсвічені слова, запрошення з чату й таке інше.
local _, A = ...
local C = A.C

local function Words(text)
    local list = {}
    for w in A.Lower(text or ""):gmatch("[^,;]+") do
        w = w:gsub("^%s+", ""):gsub("%s+$", "")
        if w ~= "" then list[#list + 1] = w end
    end
    return list
end
-- Слово цілком, а не шматок іншого. Великі й малі літери кирилиці однакової довжини, тож місця збігаються.
local function Letter(c) return c ~= "" and (c:find("%w") or c:byte() >= 128) end
local function Whole(text, word)
    local low, from = A.Lower(text), 1
    while true do
        local a, b = low:find(word, from, true)
        if not a then return end
        if not Letter(low:sub(a - 1, a - 1)) and not Letter(low:sub(b + 1, b + 1)) then return a, b end
        from = b + 1
    end
end

local levels = {}
local function Learn()
    if IsInGuild() then for i = 1, GetNumGuildMembers() do local name, _, _, level = GetGuildRosterInfo(i); if name then levels[name] = level end end end
    for i = 1, GetNumFriends() do local name, level = GetFriendInfo(i); if name and level and level > 0 then levels[name] = level end end
end
local function LearnUnit(u) if UnitIsPlayer(u) and UnitLevel(u) > 0 then levels[UnitName(u)] = UnitLevel(u) end end

-- Альт гільдії: у нотатці стоїть ім'я головного персонажа.
local mains = {}
local function Alts()
    local names = {}
    for i = 1, GetNumGuildMembers() do local n = GetGuildRosterInfo(i); if n then names[A.Lower(n)] = n end end
    mains = {}
    for i = 1, GetNumGuildMembers() do
        local n, _, _, _, _, _, note, officer = GetGuildRosterInfo(i)
        for word in ((note or "") .. " " .. (officer or "")):gmatch("[^%s%p]+") do
            local main = names[A.Lower(word)]
            if main and main ~= n then mains[n] = main break end
        end
    end
end

local EVENTS = { "SAY", "YELL", "GUILD", "OFFICER", "WHISPER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "BATTLEGROUND", "BATTLEGROUND_LEADER", "CHANNEL" }
local STICKY = { "SAY", "YELL", "PARTY", "RAID", "RAID_WARNING", "BATTLEGROUND", "GUILD", "OFFICER", "WHISPER", "CHANNEL", "EMOTE" }

local copy
local function Copy(frame)
    if not copy then
        copy = CreateFrame("Frame", "AmdirInterfaceCopy", UIParent)
        copy:SetWidth(620); copy:SetHeight(420)
        copy:SetPoint("CENTER")
        copy:SetFrameStrata("DIALOG")
        copy:EnableMouse(true)
        A.Panel(copy, 0.97)
        local t = A.Text(copy, 17, C.brass, "LEFT", true)
        t:SetPoint("TOPLEFT", 14, -12); t:SetText("Чат для копіювання")
        local hint = A.Text(copy, 12, C.mute)
        hint:SetPoint("LEFT", t, "RIGHT", 14, -1); hint:SetText("Виділи мишкою або Ctrl+A, далі Ctrl+C")
        A.Button(copy, 24, 24, "x", function() copy:Hide() end):SetPoint("TOPRIGHT", -8, -8)
        local s = CreateFrame("ScrollFrame", "AmdirInterfaceCopyScroll", copy, "UIPanelScrollFrameTemplate")
        s:SetPoint("TOPLEFT", 14, -42); s:SetPoint("BOTTOMRIGHT", -34, 14)
        local e = CreateFrame("EditBox", "AmdirInterfaceCopyBox", s)
        e:SetMultiLine(true); e:SetMaxLetters(0); e:SetAutoFocus(false)
        e:SetWidth(566); e:SetHeight(300)
        e:SetFont(A.TEXT, 13)
        e:SetTextColor(unpack(C.text))
        e:SetScript("OnEscapePressed", function() copy:Hide() end)
        s:SetScrollChild(e)
        copy.box, copy.scroll = e, s
        tinsert(UISpecialFrames, "AmdirInterfaceCopy")
    end
    local out = {}
    for _, line in ipairs(frame.amdirLines or {}) do
        out[#out + 1] = line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", ""):gsub("|", "||")
    end
    copy.box:SetText(table.concat(out, "\n"))
    copy:Show()
    A.After("copy", 0.05, function() copy.scroll:SetVerticalScroll(copy.scroll:GetVerticalScrollRange()) end)
end

local function GroupSlash()
    if select(2, IsInInstance()) == "pvp" then return SLASH_BATTLEGROUND1 end
    return GetNumRaidMembers() > 0 and SLASH_RAID1 or GetNumPartyMembers() > 0 and SLASH_PARTY1 or SLASH_SAY1
end

A:Module("chatplus", {
    name = "Чат: зручності", tip = "Копіювання, важливі слова, запрошення з чату, /tt шепоче цілі, /gr пише у свою групу або рейд.", rivals = { "Chatter", "Prat-3.0" },
    options = {
        { key = "words", type = "text", text = "Підсвічувати слова (через кому)", default = "", tip = "Своє ім'я підсвічується завжди." },
        { key = "invite", type = "text", text = "Слова-запрошення (через кому)", default = "інв, інвайт, запроси, inv, инв", tip = "Слово в чаті стає посиланням: натисни, і гравець отримає запрошення в групу." },
        { key = "ding", type = "switch", text = "Звук на важливе слово", default = true },
        { key = "whisper", type = "switch", text = "Звук на шепіт", default = true },
        { key = "copy", type = "switch", text = "Кнопка копіювання", default = true, reload = true },
        { key = "hover", type = "switch", text = "Підказка під мишкою на посиланні", default = true },
        { key = "alt", type = "switch", text = "Alt + клік по імені запрошує", default = true },
        { key = "mains", type = "switch", text = "Головний персонаж альта", default = true, tip = "Якщо в нотатці гільдії записано ім'я іншого її учасника, воно з'явиться поруч у дужках." },
        { key = "memory", type = "switch", text = "Пам'ятати написане", default = true, reload = true, tip = "Стрілка вгору в полі чату повертає твої рядки навіть після виходу з гри." },
        { key = "window", type = "switch", text = "Шепіт в окремій вкладці", default = false },
        { key = "log", type = "switch", text = "Записувати чат у файл", default = false, reload = true, tip = "Logs\\WoWChatLog.txt у теці гри." },
        { key = "sticky", default = {} },
    },
    Enable = function(_, db)
        local me = UnitName("player")
        A.ChatLine = function(text)
            if not text:find("|Hplayer:", 1, true) then return text end
            return (text:gsub("(|Hplayer:([^:|]+)[^|]*|h%[)(.-)(%]|h)", function(open, name, shown, close)
                local level, main = A.db.chat.level and levels[name], db.mains and mains[name]
                return open .. (level and level .. " " or "") .. shown .. (main and " (" .. main .. ")" or "") .. close
            end))
        end

        -- Слова: гра кличе фільтр для кожного вікна, а звук потрібен один
        local rang = 0
        local function Ring(sound) if GetTime() > rang then rang = GetTime() + 0.5; PlaySoundFile(sound) end end
        local function Filter(_, event, text, who, ...)
            if who == me then return end
            local new = text
            if event == "CHAT_MSG_WHISPER" and db.whisper then Ring("Sound\\Interface\\iTellMessage.wav") end
            if not text:find("|H", 1, true) then
                for _, w in ipairs(Words(db.invite)) do
                    local a, b = Whole(new, w)
                    if a then new = new:sub(1, a - 1) .. "|cffffd76a|Hinvite:" .. who .. "|h[" .. new:sub(a, b) .. "]|h|r" .. new:sub(b + 1) break end
                end
            end
            local list = Words(db.words)
            list[#list + 1] = A.Lower(me)
            for _, w in ipairs(list) do
                local a, b = Whole(text, w)
                if a then
                    if db.ding then Ring("Sound\\Interface\\AlarmClockWarning3.wav") end
                    if new == text and not text:find("|", 1, true) then new = text:sub(1, a - 1) .. "|cffffd76a" .. text:sub(a, b) .. "|r" .. text:sub(b + 1) end
                    break
                end
            end
            if new ~= text then return false, new, who, ... end
        end
        for _, e in ipairs(EVENTS) do ChatFrame_AddMessageEventFilter("CHAT_MSG_" .. e, Filter) end

        for _, k in ipairs(STICKY) do
            local v = db.sticky[k]
            if v == nil then v = k ~= "YELL" and k ~= "EMOTE" and k ~= "RAID_WARNING" end
            if ChatTypeInfo[k] then ChatTypeInfo[k].sticky = v and 1 or 0 end
        end
        hooksecurefunc("SetItemRef", function(link)
            if not db.alt or not IsAltKeyDown() then return end
            local name = link:match("^player:([^:]+)")
            if not name then return end
            InviteUnit(name)
            local e = ChatEdit_GetActiveWindow()
            if e then ChatEdit_OnEscapePressed(e) end
        end)

        local LINKS = { item = true, spell = true, enchant = true, quest = true, achievement = true, glyph = true, talent = true }
        local function Decorate(f)
            if f.amdirPlus then return end
            f.amdirPlus = true
            f:HookScript("OnHyperlinkEnter", function(self, link)
                if not db.hover or not LINKS[link:match("^(.-):") or ""] then return end
                GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
                GameTooltip:SetHyperlink(link)
                GameTooltip:Show()
            end)
            f:HookScript("OnHyperlinkLeave", function() GameTooltip:Hide() end)
            local e = _G[f:GetName() .. "EditBox"]
            if not e then return end
            e:HookScript("OnTextChanged", function(self, typed)
                if not typed then return end
                local text = A.Lower(self:GetText())
                if text == "/tt " then
                    if UnitIsPlayer("target") and UnitIsFriend("player", "target") then ChatFrame_SendTell((UnitName("target")), f)
                    else self:SetText(""); A.Print("/tt пише гравцеві, якого взято в ціль.") end
                elseif text == "/gr " then
                    self:SetText(GroupSlash() .. " ")
                    ChatEdit_ParseText(self, 0)
                end
            end)
            if db.memory then
                AmdirInterfaceCharDB.said = AmdirInterfaceCharDB.said or {}
                local said = AmdirInterfaceCharDB.said
                for _, line in ipairs(said) do e:AddHistoryLine(line) end
                hooksecurefunc(e, "AddHistoryLine", function(_, line)
                    if said[#said] == line then return end
                    said[#said + 1] = line
                    if #said > 40 then tremove(said, 1) end
                end)
            end
            if db.copy and f ~= ChatFrame2 then
                local b = A.Button(f, 22, 18, "=", function() Copy(f) end, "Копіювати чат")
                b:SetPoint("TOPRIGHT")
                b:SetFrameLevel(f:GetFrameLevel() + 5)
                b:SetAlpha(0.35)
                b:HookScript("OnEnter", function(self) self:SetAlpha(1) end)
                b:HookScript("OnLeave", function(self) self:SetAlpha(0.35) end)
            end
        end
        for i = 1, NUM_CHAT_WINDOWS do Decorate(_G["ChatFrame" .. i]) end
        hooksecurefunc("FCF_OpenTemporaryWindow", function() A.After("chatplus", 0.1, function() for _, name in ipairs(CHAT_FRAMES) do if _G[name] then Decorate(_G[name]) end end end) end)

        A:On("CHAT_MSG_WHISPER", function(_, _, who)
            if not db.window or InCombatLockdown() then return end
            for _, name in ipairs(CHAT_FRAMES) do
                local f = _G[name]
                if f and f.isTemporary and f.inUse and f.chatType == "WHISPER" and f.chatTarget and A.Lower(f.chatTarget) == A.Lower(who) then return end
            end
            FCF_OpenTemporaryWindow("WHISPER", who)
        end)
        if db.log then LoggingChat(true) end
        A:On("GUILD_ROSTER_UPDATE FRIENDLIST_UPDATE", function() A.After("levels", 1, function() Learn(); Alts() end) end)
        A:On("PLAYER_TARGET_CHANGED", function() LearnUnit("target") end)
        A:On("UPDATE_MOUSEOVER_UNIT", function() LearnUnit("mouseover") end)
        A:On("PARTY_MEMBERS_CHANGED RAID_ROSTER_UPDATE", function()
            for i = 1, GetNumRaidMembers() do LearnUnit("raid" .. i) end
            for i = 1, GetNumPartyMembers() do LearnUnit("party" .. i) end
        end)
    end,
})
