-- Amdir Interface: профілі. Спільний - сама AmdirInterfaceDB, решта - в її розділі profiles; персонаж пам'ятає лише назву свого.
-- Окремою збереженою змінною не робимо: після оновлення без перезапуску гри нову змінну вона не зберегла б.
local _, A = ...
local C = A.C
local MARK = "AMDIRUI1:"

local function Copy(t)
    local c = {}
    for k, v in pairs(t) do c[k] = type(v) == "table" and Copy(v) or v end
    return c
end
local function Clean(t) -- що стосується рейду, а не вигляду, в чужий профіль не йде
    local keep = t.profiles
    t.profiles = nil
    local c = Copy(t)
    t.profiles, t = keep, c
    t.gold, t.profiles, t.saved, t.trial = nil, nil, nil, nil
    if t.tops then t.tops.owned, t.tops.kinds = nil, nil end
    return t
end
local function Me() return UnitName("player") .. " - " .. GetRealmName() end

-- Кличе Core, коли прочитано збережене
function A.LoadProfile()
    AmdirInterfaceDB.profiles = AmdirInterfaceDB.profiles or {}
    local p, char = AmdirInterfaceDB.profiles, AmdirInterfaceCharDB
    p.list, p.who = p.list or {}, p.who or {}
    local old = AmdirInterfaceProfiles -- 1.10 тримала їх окремо
    if old then
        for n, t in pairs(old.list or {}) do if not p.list[n] then p.list[n] = t end end
        for n, t in pairs(old.who or {}) do if p.who[n] == nil then p.who[n] = t end end
        AmdirInterfaceProfiles = nil
    end
    A.profiles = p
    if char.own then -- версії до 1.10: окремі налаштування лежали в самого персонажа
        local name = A.FreeName(UnitName("player"))
        p.list[name], char.profile, char.own = char.own, name, nil
    end
    if char.profile and not p.list[char.profile] then char.profile = nil end
    p.who[Me()] = char.profile or false
    return char.profile and p.list[char.profile] or AmdirInterfaceDB
end
function A.FreeName(base)
    local name, n = base, 2
    while A.profiles.list[name] do name = base .. " " .. n; n = n + 1 end
    return name
end
local function Table(name) return name and A.profiles.list[name] or not name and AmdirInterfaceDB or nil end

function A.UseProfile(name) AmdirInterfaceCharDB.profile = name or nil; ReloadUI() end
function A.NewProfile(name, from)
    name = A.FreeName(name)
    A.profiles.list[name] = Clean(from)
    A.UseProfile(name)
end
function A.ResetProfile()
    local name = AmdirInterfaceCharDB.profile
    if name then A.profiles.list[name] = {} else AmdirInterfaceDB = { profiles = A.profiles } end
    ReloadUI()
end
function A.DropProfile(name)
    A.profiles.list[name] = nil
    for who, p in pairs(A.profiles.who) do if p == name then A.profiles.who[who] = false end end
end

---------------------------------------------------------------------------------------------------
-- Профіль рядком: лише таблиці, числа, рядки й так/ні. Читаємо самі, без loadstring: рядок може бути чужий.

local function Esc(s) return (s:gsub("[^%w]", function(c) return ("%%%02x"):format(c:byte()) end)) end
local function Write(v, out)
    local t = type(v)
    if t == "table" then
        out[#out + 1] = "{"
        for k, x in pairs(v) do if (type(k) == "string" or type(k) == "number") and type(x) ~= "function" and type(x) ~= "userdata" then Write(k, out); Write(x, out) end end
        out[#out + 1] = "}"
    elseif t == "string" then out[#out + 1] = "s" .. Esc(v) .. ";"
    elseif t == "number" then out[#out + 1] = "n" .. ("%.14g"):format(v) .. ";"
    else out[#out + 1] = v and "t" or "f" end
end
function A.PackProfile(t) local out = {}; Write(Clean(t), out); return MARK .. table.concat(out) end
function A.UnpackProfile(s)
    s = s:gsub("%s+", "")
    if s:sub(1, #MARK) ~= MARK then return end
    local at = #MARK + 1
    local function Read(deep)
        local c = s:sub(at, at)
        at = at + 1
        if c == "t" then return true elseif c == "f" then return false
        elseif c == "s" or c == "n" then
            local stop = s:find(";", at, true) or error("обірвано")
            local raw = s:sub(at, stop - 1)
            at = stop + 1
            if c == "n" then return tonumber(raw) or error("не число") end
            return (raw:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
        elseif c == "{" and deep < 12 then
            local t = {}
            while s:sub(at, at) ~= "}" do
                if at > #s then error("обірвано") end
                local k = Read(deep + 1)
                t[k] = Read(deep + 1)
            end
            at = at + 1
            return t
        end
        error("зіпсовано")
    end
    local ok, t = pcall(Read, 0)
    if not ok or type(t) ~= "table" or at <= #s then return end
    -- розділ не може бути нічим іншим, як таблицею того самого виду, що в нас
    for _, m in ipairs(A.order) do
        local d = t[m.id]
        if d ~= nil and type(d) ~= "table" then return end
        for _, o in ipairs(m.options or {}) do if d and o.key and d[o.key] ~= nil and o.default ~= nil and type(d[o.key]) ~= type(o.default) then d[o.key] = nil end end
    end
    for _, k in ipairs({ "on", "pos" }) do if t[k] ~= nil and type(t[k]) ~= "table" then return end end
    return t
end

---------------------------------------------------------------------------------------------------
-- Вікно, куди вставляють рядок

local paste
local function Paste()
    if not paste then
        paste = CreateFrame("Frame", "AmdirInterfacePaste", UIParent)
        paste:SetWidth(460); paste:SetHeight(150); paste:SetPoint("CENTER", 0, 60)
        paste:SetFrameStrata("FULLSCREEN_DIALOG"); paste:EnableMouse(true)
        A.Panel(paste, 0.98); A.Shadow(paste, 10)
        local t = A.Text(paste, 16, C.brass, "LEFT", true); t:SetPoint("TOPLEFT", 14, -10); t:SetText("Вставити профіль")
        local note = A.Text(paste, 12, C.mute); note:SetPoint("TOPLEFT", 14, -38); note:SetWidth(432)
        note:SetText("Скопіюй профіль на іншому персонажі чи акаунті, клацни в поле й натисни Ctrl+V.")
        local e = CreateFrame("EditBox", "AmdirInterfacePasteText", paste)
        e:SetPoint("TOPLEFT", 14, -78); e:SetPoint("TOPRIGHT", -14, -78); e:SetHeight(22)
        A.Fill(e, "BACKGROUND", C.black, 0.5):SetAllPoints(); A.Edge(e)
        e:SetFont(A.TEXT, 12); e:SetTextInsets(8, 8, 0, 0); e:SetAutoFocus(true); e:SetMaxLetters(0)
        e:SetScript("OnEscapePressed", function() paste:Hide() end)
        paste.edit = e
        A.Button(paste, 210, 26, "Створити й увімкнути", function()
            local got = A.UnpackProfile(e:GetText())
            if not got then note:SetText("|cfff26657Це не профіль Amdir Interface, або рядок скопійовано не весь.|r") return end
            got.welcomed = true
            A.NewProfile("Вставлений", got)
        end):Kind("gold"):SetPoint("BOTTOMLEFT", 14, 12)
        A.Button(paste, 210, 26, "Скасувати", function() paste:Hide() end):SetPoint("BOTTOMRIGHT", -14, 12)
        tinsert(UISpecialFrames, "AmdirInterfacePaste")
    end
    paste.edit:SetText(""); paste:Show(); paste.edit:SetFocus()
end

---------------------------------------------------------------------------------------------------
-- Сторінка налаштувань

StaticPopupDialogs["AMDIRINTERFACE_DROP"] = {
    text = "Видалити профіль «%s»? Персонажі, що ним користуються, перейдуть на спільний.", button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
    OnAccept = function(_, data) A.DropProfile(data.name); data.redraw() end,
}
local ROWS = 7
function A.ProfilePage(p, w)
    local note = A.Text(p, 12, C.mute); note:SetPoint("TOPLEFT", 0, -28); note:SetWidth(w)
    note:SetText("«Увімкнути» - спільний профіль: зміниш на одному персонажі, зміниться на всіх, хто ним користується. «Копія» - взяти такий самий і міняти окремо. Клацни рядок, щоб обрати, що копіювати текстом. Заклинання на кнопках не входять.")
    local rows, first = {}, 0
    local picked -- nil - ще не обирали: копіюється свій; false - спільний
    local Draw, copy
    local function List()
        local names = {}
        for n in pairs(A.profiles.list) do names[#names + 1] = n end
        table.sort(names)
        tinsert(names, 1, false)
        return names
    end
    local function Users(name)
        local t = {}
        for who, n in pairs(A.profiles.who) do if (n or false) == name then t[#t + 1] = who:match("^(.-) %- ") or who end end
        table.sort(t)
        return #t > 0 and table.concat(t, ", ") or "ніхто"
    end
    for i = 1, ROWS do
        local r = CreateFrame("Frame", nil, p)
        r:SetWidth(w); r:SetHeight(38); r:SetPoint("TOPLEFT", 0, -82 - (i - 1) * 42)
        r.bg = A.Fill(r, "BACKGROUND", C.raised, 0.5); r.bg:SetAllPoints()
        A.Edge(r)
        r:EnableMouse(true)
        r:SetScript("OnMouseUp", function(_, b) if b == "LeftButton" then picked = r.id; Draw() end end)
        r:SetScript("OnEnter", function() r.over = true; r:Paint() end)
        r:SetScript("OnLeave", function() r.over = nil; r:Paint() end)
        function r:Paint()
            if self.on then self.bg:SetTexture(0.26, 0.21, 0.11) else self.bg:SetTexture(C.raised[1], C.raised[2], C.raised[3], self.over and 0.9 or 0.5) end
            self:SetEdge(self.on and C.brass or C.line)
        end
        r.name = A.Text(r, 13, C.text); r.name:SetPoint("TOPLEFT", 10, -5); r.name:SetWidth(w - 226); r.name:SetHeight(15)
        r.who = A.Text(r, 11, C.mute); r.who:SetPoint("BOTTOMLEFT", 10, 5); r.who:SetWidth(w - 226); r.who:SetHeight(13)
        r.use = A.Button(r, 84, 22, "Увімкнути", function() A.UseProfile(r.id) end); r.use:SetPoint("RIGHT", -110, 0)
        r.copy = A.Button(r, 66, 22, "Копія", function() A.NewProfile(UnitName("player"), Table(r.id)) end, "Взяти копію", "Створить профіль з ім'ям цього персонажа й увімкне його."); r.copy:SetPoint("RIGHT", -38, 0)
        r.del = A.Button(r, 24, 22, "x", function()
            local d = StaticPopup_Show("AMDIRINTERFACE_DROP", r.id)
            if d then d.data = { name = r.id, redraw = Draw } end
        end, "Видалити профіль"); r.del:SetPoint("RIGHT", -8, 0)
        rows[i] = r
    end
    function Draw()
        local names, now = List(), AmdirInterfaceCharDB.profile or false
        first = math.max(0, math.min(first, #names - ROWS))
        if picked == nil or picked and not A.profiles.list[picked] then picked = now end -- обраного могли видалити
        copy.label:SetText("Скопіювати «" .. (picked or "Спільний") .. "» текстом")
        for i, r in ipairs(rows) do
            local n = names[i + first]
            if n == nil then r:Hide() else
                r.id = n
                local mine = n == now
                r.name:SetText((n or "Спільний") .. (mine and "  |cffd6a13d(зараз)|r" or ""))
                r.who:SetText(Users(n))
                r.on = n == picked
                r:Paint()
                r.use:Use(not mine)
                if n and not mine then r.del:Show() else r.del:Hide() end
                r:Show()
            end
        end
    end
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel", function(_, d) first = first - d; Draw() end)
    copy = A.Button(p, (w - 6) / 2, 26, "", function() A.CopyText(A.PackProfile(Table(picked)), "Профіль «" .. (picked or "Спільний") .. "»") end, "Скопіювати обраний профіль", "Обери профіль у списку мишкою. Гра зберігає налаштування окремо для кожного акаунта: скопіюй текст тут і встав там.")
    copy:SetPoint("BOTTOMLEFT", 0, 0)
    A.Button(p, (w - 6) / 2, 26, "Вставити профіль", Paste, "Вставити профіль", "Рядок, скопійований на іншому акаунті або від друга."):SetPoint("BOTTOMRIGHT", 0, 0)
    p.redraw = Draw
    Draw()
end
