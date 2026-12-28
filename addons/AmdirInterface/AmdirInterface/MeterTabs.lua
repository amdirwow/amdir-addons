-- Amdir Interface: вкладки над вікном Skada. Одне вікно замість п'яти: клік відкриває потрібне, наведення показує перші рядки, не перемикаючи.
local _, A = ...
local C = A.C

local TABS = {
    { id = "damage", mode = "Damage", text = "Шкода", tip = "Хто скільки завдав шкоди.", on = true, icon = "Ability_Warrior_SavageBlow" },
    { id = "heal", mode = "Absorbs and Healing", text = "Зцілення", short = "Зціл.", tip = "Зцілення разом із поглинанням щитами.", on = true, icon = "Spell_Holy_FlashHeal" },
    { id = "absorb", mode = "Absorbs", text = "Щити", tip = "Лише поглинання.", icon = "Spell_Holy_PowerWordShield" },
    { id = "boss", mode = "Enemy Damage Taken", text = "Бос", tip = "Шкода саме по босу цього бою. Ще один клік відкриває всіх ворогів.", on = true, icon = "Achievement_Boss_LichKing" },
    { id = "taken", mode = "Damage Taken", text = "Отримано", short = "Отр.", tip = "Хто скільки отримав шкоди.", icon = "Ability_Defend" },
    { id = "deaths", mode = "Deaths", text = "Смерті", tip = "Хто помер. Клік по імені покаже останні удари.", on = true, icon = "Ability_Rogue_FeignDeath" },
    { id = "dispels", mode = "Dispels", text = "Розсіювання", short = "Розс.", tip = "Хто скільки зняв шкідливих ефектів.", on = true, icon = "Spell_Holy_DispelMagic" },
    { id = "kicks", mode = "Interrupts", text = "Переривання", short = "Перер.", tip = "Хто скільки разів перервав заклинання.", on = true, icon = "Ability_Kick" },
    { id = "fails", mode = "Fails", text = "Помилки", short = "Пом.", tip = "Хто стояв там, де не слід.", icon = "Ability_Creature_Cursed_02" },
    { id = "tops", mode = "Amdir Tops", text = "Топи", tip = "Перші в кожній ролі: РДД, МДД, хіли. Скільки місць і які ролі - у /ai, «Топи й триньки».", on = true, icon = "Achievement_Arena_3v3_7" },
    { id = "threat", mode = "Threat", text = "Загроза", short = "Загр.", tip = "Загроза на цілі.", icon = "Ability_Warrior_Challange" },
}
A.METER_TABS = TABS
A.TABS_H = 21

local L
-- у новішій Skada режим зветься англійським ключем, у старішій - вже перекладеним словом
local function Mode(key)
    L = L or LibStub("AceLocale-3.0"):GetLocale("Skada", true) or {}
    local name = rawget(L, key)
    for _, m in ipairs(Skada:GetModes()) do if m.moduleName == key or m.moduleName == name then return m end end
end
A.MeterMode = Mode
local function IsTop(mode) for _, m in ipairs(Skada:GetModes()) do if m == mode then return true end end end

-- бос вибраного бою: лише коли Skada впізнала боса й по ньому вже є шкода
local function BossOf(set)
    if not set or not set.gotboss or not set.mobname then return nil, set end
    local ok, actor = pcall(function() return set.GetEnemy and set:GetEnemy(set.mobname) or set.GetActor and set:GetActor(set.mobname) end)
    if ok and actor then return set.mobname, set, actor.id end
    return nil, set
end
A.MeterBoss = BossOf
local function Boss(win) return BossOf(win:GetSelectedSet()) end

local function ShowBoss(win)
    local list = Mode("Enemy Damage Taken")
    local name, set, id = Boss(win)
    if not list then return end
    if win.history then wipe(win.history) end
    win:DisplayMode(list)
    local inner = list.metadata and list.metadata.click1
    if name and inner then
        if win.history then tinsert(win.history, list) end -- правий клік веде до всіх ворогів
        inner:Enter(win, id or name, name)
        win:DisplayMode(inner)
    end
    win.amdirBoss, win.amdirName, win.amdirStart = true, name, set and set.starttime
end

function A.MeterTab(win, id)
    local tab
    for _, t in ipairs(TABS) do if t.id == id then tab = t end end
    if not tab then return end
    if id == "boss" and not (win.amdirBoss and win.amdirName and win.targetname == win.amdirName and win.selectedmode ~= Mode(tab.mode)) then
        ShowBoss(win)
    else
        local mode = Mode(tab.mode)
        if not mode then return end
        win.amdirBoss = nil
        if win.history then wipe(win.history) end
        win.class = nil
        win:DisplayMode(mode)
    end
end

-- бій змінився, а відкрито боса: показуємо нового. Пішли з цієї вкладки самі - не заважаємо.
local function Follow(win)
    if not win.amdirBoss then return end
    local name, set = Boss(win)
    if name ~= win.amdirName or (set and set.starttime) ~= win.amdirStart then ShowBoss(win)
    elseif not win.selectedmode or name and IsTop(win.selectedmode) then win.amdirBoss = nil end
end

local function Current(win)
    if win.amdirBoss then return "boss" end
    local mode = win.selectedmode
    if not mode then return end
    if not IsTop(mode) then mode = win.parentmode or mode end
    for _, t in ipairs(TABS) do if Mode(t.mode) == mode then return t.id end end
end

local function Peek(win, tab, owner)
    GameTooltip:SetOwner(owner, "ANCHOR_TOP", 0, 6)
    local mode = Mode(tab.mode)
    if mode and Skada.ShowTooltip then
        win.amdirPeek = win.amdirPeek or setmetatable({}, { __index = win })
        local p, boss, id = win.amdirPeek
        if tab.id == "boss" then local _; boss, _, id = Boss(win) end
        p.metadata = boss and { click1 = mode.metadata.click1 } or { is_modelist = true }
        pcall(Skada.ShowTooltip, Skada, p, boss and (id or boss) or mode.moduleName, boss or mode.moduleName)
    end
    if GameTooltip:NumLines() == 0 then GameTooltip:AddLine(tab.text, 1, 0.86, 0.52) end
    if tab.id == "tops" and A.MeasureName then
        local name, at = A.MeasureName()
        GameTooltip:AddLine(name and ("Замір: %s, %s"):format(name, at) or "Заміру немає: показано цей бій", 0.84, 0.63, 0.24)
        GameTooltip:AddLine("Правий клік: рол для топ, замір по босу", 0.93, 0.91, 0.85)
    end
    GameTooltip:AddLine(tab.tip, 0.56, 0.60, 0.68, true)
    GameTooltip:Show()
end

local function SetName(win)
    local s = win.selectedset
    return s == "total" and "Усе" or type(s) == "number" and "№" .. s or "Цей бій"
end
local function Step(win, d) if win.SetSelectedSet then win:SetSelectedSet(nil, d) else win:set_selected_set(nil, d) end end
local function Pick(win, s) if win.SetSelectedSet then win:SetSelectedSet(s) else win:set_selected_set(s) end end

function A.MeterTabs(win, m)
    local g, db = win.bargroup, A.db.meter
    local f = g.amdirTabs
    if not f then
        f = CreateFrame("Frame", nil, g)
        f:SetHeight(A.TABS_H - 1)
        A.Panel(f, 1)
        f.cells = {}
        local function Cell()
            local b = CreateFrame("Button", nil, f)
            b:SetHeight(A.TABS_H - 3)
            b:RegisterForClicks("AnyUp")
            b.fill = A.Fill(b, "ARTWORK", C.brass, 0.16); b.fill:SetAllPoints()
            b.mark = A.Fill(b, "ARTWORK", C.brass); b.mark:SetHeight(2); b.mark:SetPoint("BOTTOMLEFT", 1, 0); b.mark:SetPoint("BOTTOMRIGHT", -1, 0)
            b.text = A.Text(b, 11, C.mute, "CENTER"); b.text:SetPoint("CENTER", 0, 1)
            b.pic = b:CreateTexture(nil, "OVERLAY"); b.pic:SetWidth(14); b.pic:SetHeight(14); b.pic:SetPoint("CENTER", 0, 1); A.Crop(b.pic)
            b:EnableMouseWheel(true)
            b:SetScript("OnMouseWheel", function(_, d) Step(win, d > 0 and 1 or -1); f.Paint() end)
            b:SetScript("OnLeave", function(self) self.over = nil; f.Paint(); GameTooltip:Hide() end)
            return b
        end
        for i, t in ipairs(TABS) do
            local b = Cell()
            b.tab = t
            b.pic:SetTexture("Interface\\Icons\\" .. t.icon)
            b:SetScript("OnClick", function(self, button)
                if button == "RightButton" and t.id == "tops" and A.MeasureMenu then A.MeasureMenu(self) return end
                if button == "RightButton" then win:RightClick() else A.MeterTab(win, t.id) end
                if db.folded then A.FoldMeter(false) end
                f.Paint(); Peek(win, t, self)
            end)
            b:SetScript("OnEnter", function(self) self.over = true; f.Paint(); Peek(win, t, self) end)
            f.cells[i] = b
        end
        local s = Cell()
        s.pic:Hide()
        f.set = s
        s:SetScript("OnClick", function() Pick(win, win.selectedset == "current" and "total" or "current"); f.Paint() end)
        s:SetScript("OnEnter", function(self)
            self.over = true; f.Paint()
            GameTooltip:SetOwner(self, "ANCHOR_TOP", 0, 6)
            GameTooltip:AddLine("Який бій показано", 1, 0.86, 0.52)
            GameTooltip:AddLine("Клік: цей бій або все разом. Коліщатко: попередні бої.", 0.93, 0.91, 0.85, true)
            GameTooltip:Show()
        end)
        local z = Cell()
        z.pic:Hide(); z.mark:Hide()
        f.fold = z
        z:SetScript("OnClick", function() A.FoldMeter(not db.folded); GameTooltip:Hide() end)
        z:SetScript("OnEnter", function(self) self.over = true; f.Paint(); A.Tip(self, db.folded and "Розгорнути" or "Згорнути", db.folded and "Клік по вкладці теж розгортає." or "Лишиться тільки цей рядок.") end)
        local k = Cell()
        k.text:Hide(); k.mark:Hide(); k.pic:SetTexture("Interface\\Icons\\INV_Scroll_03")
        f.copy = k
        k:SetScript("OnClick", function(self, button) GameTooltip:Hide(); if button == "RightButton" then A.CopyMenu(self, win) else A.CopyMeter(win) end end)
        k:SetScript("OnEnter", function(self) self.over = true; f.Paint(); A.Tip(self, "Копіювати звіт", "Клік: у буфер, щоб вставити в Discord. Правий клік: що саме копіювати.") end)
        local h = Cell()
        h.text:Hide(); h.mark:Hide(); h.pic:SetTexture("Interface\\Buttons\\UI-RotationLeft-Button-Up"); h.pic:SetTexCoord(0.2, 0.8, 0.2, 0.8)
        f.home = h
        h:SetScript("OnClick", function() GameTooltip:Hide(); A.MeterHome() end)
        h:SetScript("OnEnter", function(self) self.over = true; f.Paint(); A.Tip(self, "На місце", "Вікно стане на типове місце, такого розміру, як було до перетягування.") end)
        if A.MeterDrag then
            f:EnableMouse(true)
            for _, b in ipairs(f.cells) do A.MeterDrag(b, "TOP") end
            for _, b in ipairs({ s, z, k, f }) do A.MeterDrag(b, "TOP") end
        end
        function f.Paint()
            for _, b in ipairs({ k, h }) do if b.over then b.fill:Show() else b.fill:Hide() end b.pic:SetAlpha(b.over and 1 or 0.7) end
            local now = Current(win)
            for _, b in ipairs(f.cells) do
                local on = b.tab.id == now
                if on then b.mark:Show(); b.fill:Show() else b.mark:Hide(); if b.over then b.fill:Show() else b.fill:Hide() end end
                if on or b.over then b.text:SetTextColor(1, 0.86, 0.52) else b.text:SetTextColor(unpack(C.mute)) end
                b.pic:SetAlpha((on or b.over) and 1 or 0.6)
            end
            if z.over then z.fill:Show() else z.fill:Hide() end
            z.text:SetText(db.folded and "+" or "-"); z.text:SetTextColor(unpack(z.over and { 1, 0.86, 0.52 } or C.text))
            s.mark:Hide(); if s.over then s.fill:Show() else s.fill:Hide() end
            s.text:SetText(SetName(win)); s.text:SetTextColor(unpack(s.over and { 1, 0.86, 0.52 } or C.text))
        end
        local wait = 0
        f:SetScript("OnUpdate", function(_, e)
            wait = wait + e
            if wait < 0.25 then return end
            wait = 0
            Follow(win); f.Paint()
        end)
        g.amdirTabs = f
    end
    f:ClearAllPoints()
    f:SetPoint("BOTTOMLEFT", g, "TOPLEFT", 0, 1); f:SetPoint("BOTTOMRIGHT", g, "TOPRIGHT", 0, 1)
    local a = db.back / 100
    f.bg:SetAlpha(a); f.shadow:SetAlpha(a); f:SetEdge(C.line, db.back > 0 and 1 or 0)

    -- ширина за написом: повні слова, далі скорочені, а як і так тісно - іконки
    local extra = 18 + (A.MeterMoved and A.MeterMoved() and 18 or 0)
    local list, room = {}, m - 4 - 54 - 18 - extra
    for _, b in ipairs(f.cells) do if db["tab_" .. b.tab.id] and Mode(b.tab.mode) then list[#list + 1] = b else b:Hide() end end
    local function Total(short)
        local sum = 0
        for _, b in ipairs(list) do b.text:SetText(short and b.tab.short or b.tab.text); b.need = b.text:GetStringWidth() + 8; sum = sum + b.need end
        return sum
    end
    local sum = Total(false)
    if sum > room then sum = Total(true) end
    local icons = sum > room
    local x = 2
    for _, b in ipairs(list) do
        local w = icons and room / #list or b.need + (room - sum) / #list
        if icons then b.pic:Show(); b.text:Hide() else b.pic:Hide(); b.text:Show() end
        b:SetWidth(w); b:ClearAllPoints(); b:SetPoint("LEFT", x, 0); b:Show()
        x = x + w
    end
    f.set:SetWidth(54); f.set:ClearAllPoints(); f.set:SetPoint("RIGHT", -20 - extra, 0)
    f.fold:SetWidth(18); f.fold:ClearAllPoints(); f.fold:SetPoint("RIGHT", -2, 0)
    f.copy:SetWidth(18); f.copy:ClearAllPoints(); f.copy:SetPoint("RIGHT", -20, 0)
    f.home:SetWidth(18); f.home:ClearAllPoints(); f.home:SetPoint("RIGHT", -38, 0)
    if A.MeterMoved and A.MeterMoved() then f.home:Show() else f.home:Hide() end
    f:Show(); f.Paint()
    -- нове вікно Skada відкриває списком режимів: одразу показуємо першу вкладку
    if not win.amdirSeen then
        win.amdirSeen = true
        if not win.selectedmode and not win.db.mode and list[1] then A.MeterTab(win, list[1].tab.id); f.Paint() end
    end
end
