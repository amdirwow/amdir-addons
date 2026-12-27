-- Amdir PallyPower: вікно призначень і налаштування.
local _, P = ...
if P.off then return end
local C, Fill, Text, Edge, Tip = P.C, P.Fill, P.Text, P.Edge, P.Tip
local win, rows, heads, people = nil, {}, {}, {}
local page, pick = "plan", nil
local LEFT, CELL, MOSTP = 190, 38, 25
local FIRST = LEFT + CELL + 10 -- аура зліва, далі класи
local WIDE = LEFT + #P.CLASSES * CELL + 10 + CELL

---------------------------------------------------------------------------------------------------
-- Перебір

local function Step(cur, step, most, ok)
    for _ = 1, most + 1 do
        cur = (cur + step) % (most + 1)
        if cur == 0 or ok(cur) then return cur end
    end
    return 0
end
function P.CycleAll(name, class, step)
    if not P.Can(name) then P.Refuse() return end
    P.SetAll(name, Step(P.Plan(name).class[class] or 0, step, 4, function(i) return P.Knows(name, i) end))
end
function P.CycleClass(name, class, step)
    if IsShiftKeyDown() then P.CycleAll(name, class, step) return end
    if not P.Can(name) then P.Refuse() return end
    local cur = P.Plan(name).class[class] or 0
    -- зайняте іншим паладином і марне для класу пропускаємо
    P.SetClass(name, class, Step(cur, step, 4, function(i) return P.Knows(name, i) and P.Useful(class, i) and not P.Taken(class, i, name) end))
end
function P.CycleEach(name, class, who, step)
    if not P.Can(name) then P.Refuse() return end
    local e = P.Plan(name).each[class]
    P.SetEach(name, class, who, Step(e and e[who] or 0, step, 4, function(i) return P.Knows(name, i) and i ~= P.Plan(name).class[class] end))
end
function P.CycleAura(name, step)
    if not P.Can(name) then P.Refuse() return end
    P.SetAura(name, Step(P.Plan(name).aura or 0, step, 7, function(i) return P.KnowsAura(name, i) end))
end

---------------------------------------------------------------------------------------------------
-- Дрібні частини

local function Button(parent, w, h, text, click, tip, tip2)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(w); b:SetHeight(h)
    b.bg = Fill(b); b.bg:SetAllPoints(); Edge(b)
    b.label = Text(b, 12, C.text, "CENTER"); b.label:SetPoint("LEFT", 4, 0); b.label:SetPoint("RIGHT", -4, 0); b.label:SetHeight(14); b.label:SetText(text or "")
    function b:Paint()
        if self:IsEnabled() ~= 1 then self.bg:SetTexture(unpack(C.panel)); self:SetEdge(C.line, 0.5); self.label:SetTextColor(unpack(C.mute))
        elseif self.on then self.bg:SetTexture(0.26, 0.21, 0.11); self:SetEdge(C.brass); self.label:SetTextColor(1, 0.86, 0.52)
        else local m = self.over and 1.5 or 1; self.bg:SetTexture(C.raised[1] * m, C.raised[2] * m, C.raised[3] * m); self:SetEdge(self.over and C.brass or C.line); self.label:SetTextColor(unpack(C.text)) end
    end
    function b:On(on) self.on = on and true or nil; self:Paint() end
    function b:Use(ok) if ok then self:Enable() else self:Disable() end self:Paint() end
    b:SetScript("OnEnter", function(self) self.over = true; self:Paint(); if tip then Tip(self, tip, tip2) end end)
    b:SetScript("OnLeave", function(self) self.over = nil; self:Paint(); GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self, key) PlaySound("igMainMenuOptionCheckBoxOn"); click(self, key) end)
    b:Paint()
    return b
end
-- Комірка з благословенням: лівий клік і коліщатко міняють, правий прибирає
local function Slot(parent, size, step, clear, tip)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(size); b:SetHeight(size)
    Fill(b, "BACKGROUND", C.panel):SetAllPoints()
    b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetPoint("TOPLEFT", 1, -1); b.icon:SetPoint("BOTTOMRIGHT", -1, 1); b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    Edge(b, C.line, 1, 1, "OVERLAY")
    b:RegisterForClicks("AnyUp"); b:EnableMouseWheel(true)
    b:SetScript("OnClick", function(_, key) if key == "RightButton" then clear() else step(1) end; tip(b) end)
    b:SetScript("OnMouseWheel", function(_, d) step(d < 0 and 1 or -1); tip(b) end)
    b:SetScript("OnEnter", function() b:SetEdge(C.brass); tip(b) end)
    b:SetScript("OnLeave", function() b:SetEdge(C.line); GameTooltip:Hide() end)
    return b
end
local HOW = "Клік чи коліщатко: інше. Правий клік: прибрати."
local How0 = "Призначає лише лідер рейду або помічник."
local function How(name) return P.Can(name) and HOW or How0 end

---------------------------------------------------------------------------------------------------
-- Таблиця

local plan, sets
local function Row(i)
    local r = CreateFrame("Frame", nil, plan)
    r:SetHeight(CELL + 6); r:SetPoint("TOPLEFT", 0, -44 - (i - 1) * (CELL + 6)); r:SetPoint("RIGHT")
    if i % 2 == 1 then Fill(r, "BACKGROUND", C.panel, 0.7):SetAllPoints() end
    r.name = Text(r, 14); r.name:SetPoint("TOPLEFT", 8, -6); r.name:SetWidth(LEFT - 56); r.name:SetHeight(16)
    r.sym = Text(r, 11, C.mute, "RIGHT"); r.sym:SetPoint("TOPRIGHT", r, "TOPLEFT", LEFT - 8, -8)
    -- над ім'ям коліщатко міняє весь ряд і без Shift: у декого система сама перехоплює Shift+коліщатко
    local all = CreateFrame("Button", nil, r); all:SetPoint("TOPLEFT"); all:SetPoint("BOTTOMLEFT"); all:SetWidth(LEFT - 6)
    all:EnableMouseWheel(true); all:RegisterForClicks("AnyUp")
    all.lit = Fill(all, "BACKGROUND", C.brass, 0.14); all.lit:SetAllPoints(); all.lit:Hide()
    all:SetScript("OnMouseWheel", function(_, d) P.CycleAll(r.who, 1, d < 0 and 1 or -1) end)
    all:SetScript("OnClick", function(_, key) if key ~= "RightButton" then P.CycleAll(r.who, 1, 1) elseif P.Can(r.who) then P.SetAll(r.who, 0) else P.Refuse() end end)
    all:SetScript("OnEnter", function() all.lit:Show(); Tip(all, r.who, P.Can(r.who) and "Клік чи коліщатко: одне благословення всім класам. Правий клік: прибрати всі." or How0) end)
    all:SetScript("OnLeave", function() all.lit:Hide(); GameTooltip:Hide() end)
    r.skill = {}
    for id = 1, 4 do
        local t = r:CreateTexture(nil, "ARTWORK"); t:SetWidth(13); t:SetHeight(13); t:SetPoint("TOPLEFT", 8 + (id - 1) * 42, -26); t:SetTexCoord(0.08, 0.92, 0.08, 0.92); t:SetTexture(P.ICON[id])
        local s = Text(r, 10, C.mute); s:SetPoint("LEFT", t, "RIGHT", 2, 0)
        r.skill[id] = { t, s }
    end
    r.cell = {}
    for class = 1, #P.CLASSES do
        local b = Slot(r, CELL - 4, function(d) P.CycleClass(r.who, class, d) end,
            function() if P.Can(r.who) then if IsShiftKeyDown() then P.SetAll(r.who, 0) else P.SetClass(r.who, class, 0) end else P.Refuse() end end,
            function(f)
                local id = P.Plan(r.who).class[class] or 0
                Tip(f, r.who .. " - " .. LOCALIZED_CLASS_NAMES_MALE[P.CLASSES[class]], id > 0 and P.GREATER[id] or "Нічого не призначено", How(r.who), P.Can(r.who) and "Із Shift: одразу всім класам." or nil)
            end)
        b:SetPoint("LEFT", FIRST + (class - 1) * CELL, 0)
        r.cell[class] = b
    end
    r.aura = Slot(r, CELL - 4, function(d) P.CycleAura(r.who, d) end, function() if P.Can(r.who) then P.SetAura(r.who, 0) else P.Refuse() end end,
        function(f) local id = P.Plan(r.who).aura or 0; Tip(f, r.who .. " - аура", id > 0 and P.AURA[id] or "Не призначено", How(r.who)) end)
    r.aura:SetPoint("LEFT", LEFT, 0)
    return r
end
local function Person(i)
    local r = CreateFrame("Frame", nil, plan.each)
    r:SetWidth(200); r:SetHeight(24)
    r.name = Text(r, 12); r.name:SetPoint("LEFT", 6, 0); r.name:SetWidth(110); r.name:SetHeight(14)
    r.cell = {}
    return r
end

local function DrawEach(all)
    local e = plan.each
    for _, r in ipairs(people) do r:Hide() end
    if not pick then return 0 end
    local units = P.units[pick]
    e.title:SetText(LOCALIZED_CLASS_NAMES_MALE[P.CLASSES[pick]] .. ": окремо, замість спільного для класу" .. (#all > 1 and ". Зліва направо: " .. table.concat(all, ", ") or ""))
    local wide = 124 + #all * 24
    local cols = math.max(1, math.floor(plan:GetWidth() / wide))
    local n = math.min(#units, MOSTP)
    for i = 1, n do
        local r, u = people[i] or Person(i), units[i]
        people[i] = r
        r.who = u.name
        r:SetWidth(wide - 4)
        r:ClearAllPoints(); r:SetPoint("TOPLEFT", ((i - 1) % cols) * wide, -20 - math.floor((i - 1) / cols) * 25)
        local c = u.pet and C.mute or RAID_CLASS_COLORS[P.CLASSES[pick]]
        r.name:SetText(u.name); r.name:SetTextColor(c.r or c[1], c.g or c[2], c.b or c[3])
        for j, name in ipairs(all) do
            local b = r.cell[j]
            if not b then
                b = Slot(r, 22, function(d) P.CycleEach(b.pal, pick, r.who, d) end, function() if P.Can(b.pal) then P.SetEach(b.pal, pick, r.who, 0) else P.Refuse() end end,
                    function(f)
                        local own = P.Plan(b.pal).each[pick]; own = own and own[r.who]
                        Tip(f, b.pal .. " > " .. r.who, own and P.NORMAL[own] or "Як усьому класові", How(b.pal))
                    end)
                b:SetPoint("LEFT", 118 + (j - 1) * 24, 0)
                r.cell[j] = b
            end
            b.pal = name
            local own = P.Plan(name).each[pick]; own = own and own[u.name]
            b.icon:SetTexture(P.ICON[own or P.Plan(name).class[pick] or 0] or nil)
            b.icon:SetAlpha(own and 1 or 0.25)
            b:Show()
        end
        for j = #all + 1, #r.cell do r.cell[j]:Hide() end
        r:Show()
    end
    return 30 + math.ceil(n / cols) * 25
end

local function DrawPlan()
    local all = P.Names()
    local lead = P.InGroup() and P.Officer(P.me)
    for i, name in ipairs(all) do
        local r, s, p = rows[i] or Row(i), P.pals[name], P.Plan(name)
        rows[i] = r; r.who = name
        r.name:SetText(name)
        if P.Can(name) then r.name:SetTextColor(1, 1, 1) else r.name:SetTextColor(unpack(C.mute)) end
        r.sym:SetText((s.symbols or 0) .. " симв."); r.sym:SetTextColor(unpack((s.symbols or 0) < 10 and C.red or C.mute))
        for id = 1, 4 do
            local k = s.skill[id]
            r.skill[id][1]:SetAlpha(k and 1 or 0.2)
            r.skill[id][2]:SetText(k and (k[1] .. (k[2] > 0 and "+" .. k[2] or "")) or "-")
        end
        for class, b in ipairs(r.cell) do
            b.icon:SetTexture(P.ICON[p.class[class] or 0] or nil)
            b:SetAlpha(#P.units[class] > 0 and 1 or 0.45)
        end
        r.aura.icon:SetTexture(P.AURA_ICON[p.aura or 0] or nil)
        r:Show()
    end
    for i = #all + 1, #rows do rows[i]:Hide() end
    for class, h in ipairs(heads) do
        h.n:SetText(#P.units[class] > 0 and #P.units[class] or "")
        h:SetAlpha(#P.units[class] > 0 and 1 or 0.35)
        h:SetEdge(pick == class and C.brass or C.line)
    end
    local y = 44 + math.max(1, #all) * (CELL + 6) + 8
    if #all == 0 then plan.none:Show() else plan.none:Hide() end
    local note = P.InRaid() and (lead and "Ти призначаєш: усі паладини отримають це одразу." or "Призначає лідер рейду або помічник. Тобі видно, хто що дає.") or P.InGroup() and "У групі кожен паладин обирає собі сам, лідер - усім." or "Ти сам: призначення збережуться до наступної групи."
    if P.silent and #P.silent > 0 then note = note .. " Без аддона: " .. table.concat(P.silent, ", ") .. "." end
    plan.note:SetText(note)
    plan.note:SetPoint("TOPLEFT", 0, -y)
    y = y + 34
    plan.each:SetPoint("TOPLEFT", 0, -y)
    if pick then plan.each:Show() else plan.each:Hide() end
    y = y + DrawEach(all)
    local may = #all > 0
    for _, n in ipairs(all) do if not P.Can(n) then may = false end end
    plan.auto:Use(may); plan.clear:Use(may); plan.say:Use(lead)
    plan.foot:SetPoint("TOPLEFT", 0, -y)
    if not plan.guest then win:SetHeight(48 + y + 26 + 14) end
end

local function BuildPlan()
    plan = CreateFrame("Frame", nil, win or UIParent)
    plan:SetWidth(WIDE)
    for class = 1, #P.CLASSES do
        local h = CreateFrame("Button", nil, plan)
        h:SetWidth(CELL - 4); h:SetHeight(CELL - 4); h:SetPoint("TOPLEFT", FIRST + (class - 1) * CELL, -2)
        local t = h:CreateTexture(nil, "ARTWORK"); t:SetPoint("TOPLEFT", 1, -1); t:SetPoint("BOTTOMRIGHT", -1, 1); P.ClassIcon(t, class)
        Edge(h, C.line, 1, 1, "OVERLAY")
        h.n = Text(h, 12, C.text, "RIGHT", "OUTLINE"); h.n:SetPoint("BOTTOMRIGHT", -2, 2)
        h:SetScript("OnClick", function() pick = pick ~= class and class or nil; PlaySound("igMainMenuOptionCheckBoxOn"); P.DrawWindow() end)
        h:SetScript("OnEnter", function() Tip(h, LOCALIZED_CLASS_NAMES_MALE[P.CLASSES[class]], "Клік: призначити окремим гравцям.") end)
        h:SetScript("OnLeave", function() GameTooltip:Hide() end)
        heads[class] = h
    end
    local a = Text(plan, 12, C.mute, "CENTER"); a:SetPoint("TOP", plan, "TOPLEFT", LEFT + CELL / 2 - 2, -14); a:SetText("Аура")
    plan.none = Text(plan, 13, C.mute); plan.none:SetPoint("TOPLEFT", 8, -58); plan.none:SetText("Паладинів з аддоном у групі поки немає.")
    plan.note = Text(plan, 12, C.mute); plan.note:SetPoint("RIGHT"); plan.note:SetHeight(28); plan.note:SetJustifyV("TOP")
    plan.each = CreateFrame("Frame", nil, plan); plan.each:SetWidth(100); plan.each:SetHeight(20)
    plan.each.title = Text(plan.each, 12, C.brass); plan.each.title:SetPoint("TOPLEFT")
    local f = CreateFrame("Frame", nil, plan); f:SetWidth(620); f:SetHeight(26); plan.foot = f
    plan.auto = Button(f, 150, 26, "Роздати самому", P.Auto, "Роздати самому", "Кожному класові найпотрібніше; кому що давати, вирішують таланти паладинів. Аури теж.")
    plan.auto:SetPoint("LEFT")
    plan.clear = Button(f, 110, 26, "Очистити", P.Clear); plan.clear:SetPoint("LEFT", 158, 0)
    plan.say = Button(f, 150, 26, "Оголосити в чат", P.Announce); plan.say:SetPoint("LEFT", 276, 0)
    Button(f, 110, 26, "Оновити", function() P.Learn(); P.Hello(); P.Roster(); P.Changed() end, "Оновити", "Ще раз спитати всіх паладинів."):SetPoint("LEFT", 434, 0)
end

---------------------------------------------------------------------------------------------------
-- Налаштування

local parts = {}
local function Refresh() P.Roster(); P.Changed(); P.Mini() end
local function Switch(x, y, text, key, tip)
    local b = Button(sets, 296, 26, text, function() P.db[key] = not P.db[key]; Refresh() end, tip and text, tip)
    b:SetPoint("TOPLEFT", x, y)
    parts[#parts + 1] = function() b:On(P.db[key]) end
end
local function Slider(x, y, text, min, max, key)
    local f = CreateFrame("Frame", nil, sets); f:SetWidth(190); f:SetHeight(38); f:SetPoint("TOPLEFT", x, y)
    local l, v = Text(f, 12), Text(f, 12, C.brass, "RIGHT")
    l:SetPoint("TOPLEFT"); l:SetText(text); v:SetPoint("TOPRIGHT"); v:SetText(P.db[key])
    local s = CreateFrame("Slider", nil, f); s:SetPoint("BOTTOMLEFT", 0, 2); s:SetPoint("BOTTOMRIGHT", 0, 2); s:SetHeight(16); s:SetOrientation("HORIZONTAL")
    local line = Fill(s, "BACKGROUND", C.raised); line:SetPoint("LEFT"); line:SetPoint("RIGHT"); line:SetHeight(4)
    s:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
    local t = s:GetThumbTexture(); t:SetVertexColor(unpack(C.brass)); t:SetWidth(8); t:SetHeight(14)
    s:SetMinMaxValues(min, max); s:SetValueStep(1); s:SetValue(P.db[key])
    s:SetScript("OnValueChanged", function(_, n) n = math.floor(n + 0.5); if n ~= P.db[key] then P.db[key] = n; v:SetText(n); Refresh() end end)
end
local catch
local SKIP = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, UNKNOWN = true }
local function Catch(key)
    if not catch then
        catch = CreateFrame("Frame", nil, win); catch:SetAllPoints(); catch:SetFrameLevel(win:GetFrameLevel() + 30); catch:EnableMouse(true)
        Fill(catch, "BACKGROUND", C.ink, 0.95):SetAllPoints()
        local t = Text(catch, 15, C.brass, "CENTER"); t:SetPoint("CENTER", 0, 10); t:SetText("Натисни клавішу")
        t = Text(catch, 12, C.mute, "CENTER"); t:SetPoint("CENTER", 0, -14); t:SetText("Можна з Shift, Ctrl чи Alt. Esc - без клавіші")
        catch:SetScript("OnKeyDown", function(_, k)
            if SKIP[k] then return end
            catch:Hide()
            P.db[catch.key] = k ~= "ESCAPE" and (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. k or false
            P.Keys(); P.DrawWindow()
        end)
        catch:SetScript("OnShow", function() catch:EnableKeyboard(true) end); catch:SetScript("OnHide", function() catch:EnableKeyboard(false) end)
    end
    catch.key = key; catch:Hide(); catch:Show()
end
local function BuildSets()
    sets = CreateFrame("Frame", nil, win)
    sets:SetPoint("TOPLEFT", 14, -48); sets:SetPoint("BOTTOMRIGHT", -14, 14)
    Switch(306, P.paladin and -230 or -40, "Кнопка біля мінікарти", "mini")
    if not P.paladin then
        local t = Text(sets, 13, C.mute); t:SetPoint("TOPLEFT"); t:SetWidth(590); t:SetText("Панель бафів є лише в паладинів. Тобі доступна таблиця призначень.")
        return
    end
    Slider(0, 0, "Розмір кнопок", 22, 56, "size"); Slider(212, 0, "Кнопок у ряду", 1, 13, "columns"); Slider(424, 0, "Оновлювати за, хв", 1, 25, "refresh")
    Switch(0, -52, "Список гравців під мишкою", "popup"); Switch(306, -52, "Блимати, коли бракує", "pulse")
    Switch(0, -84, "Показувати в групі", "party"); Switch(306, -84, "Показувати наодинці", "solo")
    Switch(0, -116, "Кнопка аури", "aura"); Switch(306, -116, "Кнопка печатки й люті", "seal")
    Switch(0, -148, "Пропускати групи 6-8", "extras"); Switch(306, -148, "Чекати, доки клас збереться", "wait", "Велике благословення не застосовується, доки хтось із класу далеко.")
    for i, v in ipairs({ { "keyall", "Бафати великими" }, { "keyone", "Бафати звичайними" } }) do
        local b = Button(sets, 296, 26, "", function() Catch(v[1]) end, v[2], "Натисни й вибери клавішу.")
        b:SetPoint("TOPLEFT", (i - 1) * 306, -190)
        parts[#parts + 1] = function() b.label:SetText(v[2] .. ": " .. (P.db[v[1]] and GetBindingText(P.db[v[1]], "KEY_") or "немає")) end
    end
    Button(sets, 296, 26, "Повернути панель на середину", function() if InCombatLockdown() then return end P.char.pos = nil; AmdirPallyBar:ClearAllPoints(); AmdirPallyBar:SetPoint("CENTER", 320, 0); P.Changed() end):SetPoint("TOPLEFT", 0, -230)
end

---------------------------------------------------------------------------------------------------

local function Build()
    win = CreateFrame("Frame", "AmdirPallyWindow", UIParent)
    win:SetWidth(WIDE + 28); win:SetHeight(300); win:SetPoint("CENTER", 0, 60)
    win:SetFrameStrata("HIGH"); win:SetToplevel(true); win:EnableMouse(true); win:SetMovable(true); win:SetClampedToScreen(true); win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving); win:SetScript("OnDragStop", win.StopMovingOrSizing)
    Fill(win, "BACKGROUND", C.ink, 0.97):SetAllPoints(); Edge(win)
    tinsert(UISpecialFrames, "AmdirPallyWindow")
    local t = Text(win, 16, C.brass); t:SetPoint("TOPLEFT", 14, -14); t:SetText("Amdir PallyPower")
    Button(win, 22, 22, "x", function() win:Hide() end):SetPoint("TOPRIGHT", -8, -10)
    win.tab1 = Button(win, 120, 22, "Призначення", function() page = "plan"; P.DrawWindow() end); win.tab1:SetPoint("TOPRIGHT", -166, -10)
    win.tab2 = Button(win, 120, 22, "Налаштування", function() page = "sets"; P.DrawWindow() end); win.tab2:SetPoint("TOPRIGHT", -40, -10)
    BuildSets()
end
-- Таблиця одна: стоїть або в нашому вікні, або гостею в чужому (вкладка Raid Manager Plus)
local function Place(parent, x, y, guest)
    if not plan then BuildPlan() end
    plan.guest = guest
    plan:SetParent(parent); plan:ClearAllPoints()
    plan:SetPoint("TOPLEFT", parent, x, y); plan:SetHeight(420)
    plan:Show()
end
function P.Embed(parent)
    if not P.db then return end
    if win and win:IsShown() then win:Hide() end
    if not plan or plan:GetParent() ~= parent then Place(parent, 0, 0, true); P.Roster() end
    DrawPlan()
end
function P.DrawWindow()
    if plan and plan.guest then if plan:IsVisible() then DrawPlan() end return end
    if not win or not win:IsShown() then return end
    win.tab1:On(page == "plan"); win.tab2:On(page == "sets")
    if page == "plan" then sets:Hide(); plan:Show(); DrawPlan()
    else plan:Hide(); sets:Show(); win:SetHeight(P.paladin and 324 or 130); for _, f in ipairs(parts) do f() end end
end
function P.Toggle(to)
    if type(to) == "string" and to ~= "" then page = to end
    if not P.db then return end
    if win and win:IsShown() then win:Hide() return end
    if not win then Build() end
    Place(win, 14, -48)
    P.Roster(); win:Show(); P.DrawWindow()
end
---------------------------------------------------------------------------------------------------
-- Кнопка біля мінікарти. З Amdir Interface типово вимкнена: там є пункт у меню «AI».

local mini
function P.Mini()
    if P.db.mini == nil then P.db.mini = not IsAddOnLoaded("AmdirInterface") end
    if not P.db.mini then if mini then mini:Hide() end return end
    if not mini then
        mini = CreateFrame("Button", "AmdirPallyMinimapButton", Minimap)
        mini:SetWidth(31); mini:SetHeight(31); mini:SetFrameStrata("MEDIUM"); mini:SetFrameLevel(8)
        local i = mini:CreateTexture(nil, "ARTWORK"); i:SetTexture("Interface\\Icons\\Spell_Holy_GreaterBlessingofKings"); i:SetTexCoord(0.08, 0.92, 0.08, 0.92); i:SetWidth(18); i:SetHeight(18); i:SetPoint("TOPLEFT", 7, -6)
        local o = mini:CreateTexture(nil, "OVERLAY"); o:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder"); o:SetWidth(53); o:SetHeight(53); o:SetPoint("TOPLEFT")
        mini:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
        local function Put() local a = math.rad(P.db.angle or 200); mini:ClearAllPoints(); mini:SetPoint("CENTER", Minimap, "CENTER", 80 * math.cos(a), 80 * math.sin(a)) end
        Put()
        mini:RegisterForDrag("LeftButton")
        mini:SetScript("OnDragStart", function() mini:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition(); local k, mx, my = Minimap:GetEffectiveScale(), Minimap:GetCenter()
            P.db.angle = math.deg(math.atan2(y / k - my, x / k - mx)); Put()
        end) end)
        mini:SetScript("OnDragStop", function() mini:SetScript("OnUpdate", nil) end)
        mini:SetScript("OnClick", function() P.Toggle() end)
        mini:SetScript("OnEnter", function() Tip(mini, "Amdir PallyPower", "Клік: хто кого бафає.") end)
        mini:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    mini:Show()
end

SLASH_AMDIRPALLY1, SLASH_AMDIRPALLY2 = "/pp", "/amdirpally"
SlashCmdList.AMDIRPALLY = function() P.Toggle() end
