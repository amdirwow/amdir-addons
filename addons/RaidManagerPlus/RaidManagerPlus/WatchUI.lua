-- Raid Manager Plus: вкладки "Бій" і "Зілля" та панель відновлень на екрані.
local _, R = ...
local ui = R.ui
local C, Size, Fill, Text, Edge, Tip, Button, Switch, Head, Page = ui.C, ui.Size, ui.Fill, ui.Text, ui.Edge, ui.Tip, ui.Button, ui.Switch, ui.Head, ui.Page
local WIDE = ui.W - ui.PAD * 2
local battle, potions

local function SpellButton(parent, s, size, click, isOn, more)
    local b = CreateFrame("Button", nil, parent)
    Size(b, size, size)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.icon:SetTexture(s.icon)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    function b:Draw()
        local on = isOn()
        self.icon:SetDesaturated(not on)
        self.icon:SetAlpha(on and 1 or 0.3)
    end
    b:SetScript("OnClick", function(self) PlaySound("igMainMenuOptionCheckBoxOn"); click(); self:Draw(); R:Changed() end)
    b:SetScript("OnEnter", function(self) Tip(self, s.name, (s.cd and "Відновлення " .. R.Clock(s.cd) .. ". " or "") .. (type(more) == "function" and more() or "Клік вмикає й вимикає." .. (more or ""))) end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

-- Повзунок: тягнути, клацати по смузі або крутити коліщатко. Без меж - це 0-100%.
local function Slider(parent, w, text, get, set, min, max, step, show)
    min, max, step = min or 0, max or 1, step or 0.05
    local f = CreateFrame("Frame", nil, parent)
    Size(f, w, 24)
    local label, num = Text(f, 12), Text(f, 12, C.mute, "RIGHT")
    label:SetPoint("LEFT")
    label:SetText(text)
    num:SetPoint("RIGHT")
    local track = CreateFrame("Button", nil, f)
    Size(track, w - 150, 18)
    track:SetPoint("RIGHT", -42, 0)
    local line = Fill(track, "BACKGROUND", C.line)
    line:SetPoint("LEFT"); line:SetPoint("RIGHT"); line:SetHeight(4)
    local full = Fill(track, "BORDER", C.brass)
    full:SetPoint("LEFT"); full:SetHeight(4)
    local knob = Fill(track, "ARTWORK", C.text)
    Size(knob, 8, 16)
    function f:Draw()
        local v = get()
        local x = (v - min) / (max - min) * (track:GetWidth() - 8)
        knob:SetPoint("LEFT", x, 0)
        full:SetWidth(math.max(1, x))
        num:SetText(show and show(v) or math.floor(v * 100 + 0.5) .. "%")
    end
    local function Put(v) set(math.max(min, math.min(max, min + math.floor((v - min) / step + 0.5) * step))); f:Draw() end
    local function Follow(self)
        if not IsMouseButtonDown("LeftButton") then self:SetScript("OnUpdate", nil) return end
        Put(min + (max - min) * (GetCursorPosition() / self:GetEffectiveScale() - self:GetLeft() - 4) / (self:GetWidth() - 8))
    end
    track:SetScript("OnMouseDown", function(self) self:SetScript("OnUpdate", Follow) end)
    track:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
    track:EnableMouseWheel(true)
    track:SetScript("OnMouseWheel", function(_, d) Put(get() + d * step) end)
    return f
end

---------------------------------------------------------------------------------------------------
-- Вкладка "Бій"

local LEFT, LOGROWS, MAXLOG = 578, 21, 28
local logOffset = 0
local MODES = { { "off", "Ні" }, { "me", "Мені" }, { "raid", "У рейд" } }

-- Перетягування: іконка чи ряд їде за мишкою, риска показує, куди стане.
local PITCH, ICONS, ROWH, TOP, LOOSE = 19.4, 300, 27, 17, 92
local ghost
local function Drag(b, paint, target, drop)
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function(self)
        if not ghost then
            ghost = CreateFrame("Frame", nil, UIParent)
            ghost:SetFrameStrata("TOOLTIP")
            ghost.icon = ghost:CreateTexture(nil, "ARTWORK"); ghost.icon:SetAllPoints(); ghost.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            ghost.text = Text(ghost, 12, C.brass); ghost.text:SetPoint("LEFT")
            ghost.mark = Fill(ghost, "OVERLAY", C.brass)
        end
        GameTooltip:Hide()
        ghost.icon:SetTexture(nil); ghost.text:SetText("")
        paint(ghost)
        ghost:SetScale(self:GetEffectiveScale() / UIParent:GetEffectiveScale())
        ghost.owner = self
        ghost:SetScript("OnUpdate", function(g)
            local k = g:GetEffectiveScale()
            local x, y = GetCursorPosition()
            g:ClearAllPoints(); g:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / k + 14, y / k - 10)
            if not self:IsVisible() then g:Hide() return end
            local where = target(battle, x / k - battle:GetLeft(), battle:GetTop() - y / k, g.mark)
            if where then g.mark:Show() else g.mark:Hide() end
        end)
        ghost:Show()
    end)
    b:SetScript("OnDragStop", function(self)
        if not ghost or not ghost:IsShown() then return end
        ghost:Hide()
        local k = self:GetEffectiveScale()
        local x, y = GetCursorPosition()
        local a, c = target(battle, x / k - battle:GetLeft(), battle:GetTop() - y / k)
        if not a then return end
        drop(a, c)
        PlaySound("igMainMenuOptionCheckBoxOn")
        battle:Place()
        R:Changed()
    end)
end
-- Де в ряду починаються іконки: у рядку "Без набору" кнопок нема, тож місця більше.
local function Start(cat) return cat == "none" and LOOSE or ICONS end
local function Pitch(cat) return math.min(PITCH, (LEFT - Start(cat)) / math.max(1, #R.SETS[cat])) end
local function SpellTarget(p, x, y, mark)
    local i = math.floor((y - TOP) / ROWH) + 1
    local id = R.ROWS[i] and R.ROWS[i].id or i == #R.ROWS + 1 and p.none:IsShown() and "none"
    if not id or id == "boss" or x < -20 or x > LEFT + 10 then return end
    local step, from = Pitch(id), Start(id)
    local at = math.max(1, math.min(#R.SETS[id] + 1, math.floor((x - from) / step + 0.5) + 1))
    if mark then mark:ClearAllPoints(); Size(mark, 2, 22); mark:SetPoint("CENTER", id == "none" and p.none or p.rows[id], "LEFT", from + (at - 1) * step - 1, 0) end
    return id, at
end
local function RowTarget(p, x, y, mark)
    if x < -20 or x > LEFT + 10 or y < 0 or y > TOP + #R.ROWS * ROWH + 14 then return end
    local at = math.max(1, math.min(#R.ROWS + 1, math.floor((y - TOP) / ROWH + 0.5) + 1))
    if mark then mark:ClearAllPoints(); Size(mark, LEFT, 2); mark:SetPoint("LEFT", p, "TOPLEFT", 0, -TOP - (at - 1) * ROWH + 1) end
    return at
end

StaticPopupDialogs["RAIDMANAGERPLUS_ROW"] = {
    text = "Прибрати набір \"%s\"? Його заклинання лишаться внизу, в рядку \"Без набору\".", button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
    OnAccept = function(_, id) R:RemoveRow(id); battle:Place(); R:Changed() end,
}
StaticPopupDialogs["RAIDMANAGERPLUS_ROWS"] = {
    text = "Повернути набори й заклинання, як було спочатку? Власні набори й назви зникнуть.", button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
    OnAccept = function() R:ResetSets(); battle:Place(); R:Changed() end,
}

-- Поле назви одне на всі ряди: стає поверх підпису. Enter і клік повз зберігають, Esc скасовує.
local function Rename(id)
    local p = battle
    local e = p.field
    if not e then
        e = ui.Edit(p, 130, 22, "", nil, nil, 20)
        e:SetTextInsets(4, 4, 0, 0)
        e:HookScript("OnEditFocusLost", function(self)
            local row, text = self.row, self:GetText()
            self.row = nil
            self:Hide()
            if row and not self.cancel then R:RenameRow(row, text) end
            p:Place()
            R:Changed()
        end)
        e:SetScript("OnEscapePressed", function(self) self.cancel = true; self:ClearFocus() end)
        e:HookScript("OnHide", function(self) if self.row then self:ClearFocus() end end)
        p.field = e
    end
    if e.row then e:ClearFocus() end
    e.row, e.cancel = id, nil
    e:ClearAllPoints(); e:SetPoint("LEFT", p.rows[id], "LEFT", 0, 0)
    e:SetFrameLevel(p.rows[id]:GetFrameLevel() + 6)
    e:SetText(R.CAT[id].name)
    e:Show(); e:SetFocus(); e:HighlightText()
end

local function CreateRow(p, id)
    local w = R.db.watch
    local row = CreateFrame("Button", nil, p)
    Size(row, LEFT, 26)
    row.label = Text(row, 12)
    row.label:SetPoint("LEFT")
    Size(row.label, 110, 14)
    local function Named() return row:IsMouseOver() and GetCursorPosition() / row:GetEffectiveScale() - row:GetLeft() < 112 end
    row:SetScript("OnEnter", function(self) local c = R.CAT[id]; if c then Tip(self, c.name, c.tip .. ". Клік по назві змінює її, а перетягнути можна весь ряд.") end end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:SetScript("OnMouseDown", function(self) self.dragged = nil end)
    row:SetScript("OnClick", function(self) if not self.dragged and Named() then GameTooltip:Hide(); Rename(id) end end)
    row.del = Button(row, 16, 16, "x", function()
        if #R.SETS[id] == 0 then R:RemoveRow(id); p:Place(); R:Changed() return end
        local d = StaticPopup_Show("RAIDMANAGERPLUS_ROW", R.CAT[id].name)
        if d then d.data = id end
    end, "Прибрати набір")
    row.del:SetPoint("LEFT", 113, 0)
    row.del:SetAlpha(0.6)
    row.mode = {}
    for j, m in ipairs(MODES) do
        local b = Button(row, 50, 22, m[2], function() w.mode[id] = m[1]; R:Changed() end)
        b:SetPoint("LEFT", 135 + (j - 1) * 53, 0)
        row.mode[m[1]] = b
    end
    Drag(row, function(g) row.dragged = true; Size(g, 120, 20); g.text:SetText(R.CAT[id].name) end, RowTarget, function(at) R:MoveRow(id, at) end)
    p.rows[id] = row
    return row
end

local function BuildBattle()
    local w = R.db.watch
    local p = Page("battle")
    battle = p
    Head(p, "ПИСАТИ В ЧАТ", 0, 0)
    p.rows = {}
    p.none = CreateFrame("Frame", nil, p)
    Size(p.none, LEFT, 26)
    p.none:EnableMouse(true)
    p.none:SetScript("OnEnter", function(self) Tip(self, "Без набору", "Про ці заклинання в чат не пишемо. Перетягни їх у будь-який набір.") end)
    p.none:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local none = Text(p.none, 12, C.mute)
    none:SetPoint("LEFT"); none:SetText("Без набору")
    p.spells = {}
    for _, s in ipairs(R.SPELLS) do
        if s.name then
            local b = SpellButton(p, s, 18, function() if s.cat ~= "none" then w.mute[s.id] = not w.mute[s.id] or nil end end, function() return R:Mode(s.cat) ~= "off" and not w.mute[s.id] end,
                function() return s.cat == "none" and "Без набору. Перетягни в потрібний ряд." or "Клік вмикає й вимикає. Перетягни мишкою на інше місце чи в інший ряд." end)
            Drag(b, function(g) Size(g, 22, 22); g.icon:SetTexture(s.icon) end, SpellTarget, function(cat, at) R:MoveSpell(s, cat, at) end)
            p.spells[s.id] = b
        end
    end
    p.reset = Button(p, 136, 16, "Звичний порядок", function() StaticPopup_Show("RAIDMANAGERPLUS_ROWS") end)
    p.reset:SetPoint("TOPRIGHT", p, "TOPLEFT", LEFT, 2)
    p.reset.tip = "Повернути набори й заклинання, як було спочатку"
    p.add = Button(p, 104, 16, "+ Свій набір", function() local id = R:AddRow(); if id then p:Place(); R:Changed(); Rename(id) end end, "Додати набір", "Назви його й перетягни сюди заклинання з інших рядів.")
    p.add:SetPoint("TOPLEFT", 135, 2)
    -- у помилок на босах нема іконок, тож повернути цей ряд можна лише кнопкою
    p.boss = Button(p, 140, 16, "+ Помилки в ЦКК", function() R:RestoreRow("boss"); p:Place(); R:Changed() end, "Повернути ряд \"Помилки в ЦКК\"")
    p.boss:SetPoint("LEFT", p.add, "RIGHT", 6, 0)
    -- усе нижче рядів з'їжджає разом з ними
    local low = CreateFrame("Frame", nil, p)
    Size(low, LEFT, 200)
    p.low = low
    -- Панель відновлень тримає той самий порядок, що й ряди вгорі.
    function p:Place()
        for _, row in pairs(self.rows) do row:Hide() end
        local function Set(row, id, i)
            local step, n = Pitch(id), 0
            row:ClearAllPoints(); row:SetPoint("TOPLEFT", 0, -TOP - (i - 1) * ROWH)
            row:Show()
            for _, s in ipairs(R.SETS[id]) do
                local b = self.spells[s.id]
                if b then
                    b:SetParent(row); b:SetFrameLevel(row:GetFrameLevel() + 2)
                    Size(b, math.min(18, step - 1), math.min(18, step - 1))
                    b:ClearAllPoints(); b:SetPoint("LEFT", Start(id) + n * step, 0)
                    n = n + 1
                end
            end
        end
        local count = #R.ROWS
        for i, c in ipairs(R.ROWS) do
            local row = self.rows[c.id] or CreateRow(self, c.id)
            row.label:SetText(c.name)
            Set(row, c.id, i)
        end
        if #R.SETS.none > 0 then count = count + 1; Set(self.none, "none", count) else self.none:Hide() end
        count = math.max(count, #R.CATS)
        self.low:ClearAllPoints(); self.low:SetPoint("TOPLEFT", 0, -TOP - count * ROWH - 6)
        ui.extra.battle = (count - #R.CATS) * ROWH
        LOGROWS = math.min(MAXLOG, 21 + math.floor(ui.extra.battle / 19))
        for i, line in ipairs(self.lines or {}) do if i <= LOGROWS then line.at:Show(); line.text:Show() else line.at:Hide(); line.text:Hide() end end
        self.add:Use(#R.ROWS < R.MAXROWS)
        if R.CAT.boss then self.boss:Hide() else self.boss:Show(); self.boss:Use(#R.ROWS < R.MAXROWS) end
        table.sort(self.panel, function(a, b) return a.spell.order < b.spell.order end)
        for i, b in ipairs(self.panel) do b:ClearAllPoints(); b:SetPoint("TOPLEFT", ((i - 1) % 25) * 23.2, self.panelY - math.floor((i - 1) / 25) * 26) end
        if w.sets then self.reset:Show() else self.reset:Hide() end
    end
    local y = 0
    p.lead = Switch(low, 274, "Мені - лише коли я лідер чи помічник", function() return w.onlyLead end, function(v) w.onlyLead = v end)
    p.lead:SetPoint("TOPLEFT", 0, y)
    p.combat = Switch(low, 274, "Заклинання - лише в бою", function() return w.onlyCombat end, function(v) w.onlyCombat = v end, "Їжі, порталів і помилок на босах це не стосується.")
    p.combat:SetPoint("TOPLEFT", 300, y)

    y = y - 36
    Head(low, "ПАНЕЛЬ ВІДНОВЛЕНЬ", 0, y)
    p.show = Switch(low, 274, "Показувати на екрані", function() return w.show end, function(v) w.show = v; R:DrawPanel() end, "З'являється в групі й рейді. Клік по рядку пише в рейд, скільки лишилось.")
    p.show:SetPoint("TOPLEFT", 0, y - 15)
    p.lock = Switch(low, 274, "Закріпити на місці", function() return w.lock end, function(v) w.lock = v end)
    p.lock:SetPoint("TOPLEFT", 300, y - 15)
    p.panel = {}
    for _, s in ipairs(R.SPELLS) do
        if s.class and s.name then
            local b = SpellButton(low, s, 22, function() w.panel[s.id] = not w.panel[s.id] end, function() return w.panel[s.id] end)
            b.spell = s
            p.panel[#p.panel + 1] = b
        end
    end

    p.panelY = y - 45

    p.back = Slider(low, 274, "Фон панелі", function() return w.back end, function(v) w.back = v; R:DrawPanel() end)
    p.back:SetPoint("TOPLEFT", 0, y - 108)
    p.cols = Slider(low, 274, "Стовпців", function() return w.cols end, function(v) w.cols = v; R:DrawPanel() end, 0, 8, 1, function(v) return v == 0 and "авто" or tostring(v) end)
    p.cols:SetPoint("TOPLEFT", 300, y - 108)
    p.wide = Slider(low, 274, "Ширина стовпця", function() return w.wide end, function(v) w.wide = v; R:DrawPanel() end, 90, 220, 10, tostring)
    p.wide:SetPoint("TOPLEFT", 300, y - 132)

    local X = LEFT + 22
    Head(p, "ЖУРНАЛ БОЮ", X, 0)
    local box = CreateFrame("Frame", nil, p)
    box:SetPoint("TOPLEFT", X, -17)
    box:SetPoint("BOTTOMRIGHT")
    Fill(box, "BACKGROUND", C.panel):SetAllPoints()
    Edge(box, C.line)
    box:EnableMouseWheel(true)
    box:SetScript("OnMouseWheel", function(_, d) logOffset = math.max(0, math.min(#R.log - LOGROWS, logOffset + d * 3)); R:DrawLog() end)
    p.lines = {}
    for i = 1, MAXLOG do
        local at, t = Text(box, 11, C.mute), Text(box, 11)
        at:SetPoint("TOPLEFT", 7, -7 - (i - 1) * 19)
        t:SetPoint("TOPLEFT", 66, -7 - (i - 1) * 19)
        t:SetPoint("RIGHT", -6, 0)
        t:SetHeight(13)
        p.lines[i] = { at = at, text = t }
    end
    p.empty = Text(box, 12, C.mute)
    p.empty:SetPoint("TOPLEFT", 10, -10)
    p.empty:SetWidth(WIDE - LEFT - 22 - 20)
    p.empty:SetText("Тут буде все, що помітив аддон, навіть коли в чат воно не пишеться. Чує лише тих, хто поруч.")
    p:Place()
end

function R:DrawLog()
    if not battle or not battle:IsVisible() then return end
    logOffset = math.max(0, math.min(logOffset, #self.log - LOGROWS))
    for i = 1, LOGROWS do
        local line = battle.lines[i]
        local e = self.log[math.max(0, #self.log - LOGROWS) - logOffset + i]
        line.at:SetText(e and e.at or "")
        line.text:SetText(e and e.text or "")
    end
    if #self.log == 0 then battle.empty:Show() else battle.empty:Hide() end
end

local function DrawBattle()
    local p, w = battle, R.db.watch
    for id, row in pairs(p.rows) do
        for m, b in pairs(row.mode) do b:On(R:Mode(id) == m) end
    end
    for _, b in pairs(p.spells) do b:Draw() end
    for _, b in ipairs(p.panel) do b:Draw() end
    p.lead:Draw(); p.combat:Draw(); p.show:Draw(); p.lock:Draw(); p.back:Draw(); p.cols:Draw(); p.wide:Draw()
    R:DrawLog()
    R:DrawPanel()
end

---------------------------------------------------------------------------------------------------
-- Вкладка "Зілля"

local function BuildPotions()
    local p = Page("potions")
    potions = p
    Head(p, "НАБІР ДЛЯ КОЖНОЇ РОЛІ", 0, 0)
    p.items, p.cells = {}, {}
    for i, id in ipairs(R.POTIONS) do
        local b = CreateFrame("Button", nil, p)
        Size(b, 34, 34)
        b:SetPoint("TOPLEFT", 78 + (i - 1) * 56, -20)
        local icon = b:CreateTexture(nil, "ARTWORK")
        icon:SetAllPoints()
        icon:SetTexture(GetItemIcon(id))
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetHyperlink("item:" .. id); GameTooltip:Show() end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b.have = Text(p, 12, C.text, "CENTER")
        b.have:SetPoint("TOP", b, "BOTTOM", 0, -148)
        p.items[id] = b
        for k, kind in ipairs(R.KINDS) do
            local cell = Button(p, 44, 28, "", nil, nil)
            cell:SetPoint("TOPLEFT", 73 + (i - 1) * 56, -62 - (k - 1) * 34)
            cell:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            cell.tip, cell.tip2 = "Скільки дати: " .. R.KIND_NAME[kind], "Лівий клік додає, правий віднімає. З Shift - по п'ять."
            cell:SetScript("OnClick", function(_, button)
                PlaySound("igMainMenuOptionCheckBoxOn")
                R:SetPotion(kind, id, (R.db.potions.set[kind][id] or 0) + (button == "RightButton" and -1 or 1) * (IsShiftKeyDown() and 5 or 1))
            end)
            p.cells[#p.cells + 1] = { b = cell, kind = kind, id = id }
        end
    end
    for k, kind in ipairs(R.KINDS) do
        local t = Text(p, 13)
        t:SetPoint("TOPLEFT", 0, -69 - (k - 1) * 34)
        t:SetText(R.KIND_NAME[kind])
    end
    local t = Text(p, 12, C.mute)
    t:SetPoint("TOPLEFT", 0, -203)
    t:SetText("Є / треба")
    p.go = Button(p, 200, 32, "", function() if R.handing then R:StopPotions() else R:StartPotions() end end):Kind("gold")
    p.go:SetPoint("TOPLEFT", 0, -240)
    p.call = Button(p, 200, 32, "Покликати рейд", function() R.Say("Роздаю зілля: підходьте й відкривайте зі мною обмін.", true) end)
    p.call:SetPoint("LEFT", p.go, "RIGHT", 8, 0)
    p.help = Text(p, 12, C.mute)
    p.help:SetPoint("TOPLEFT", 0, -288)
    p.help:SetWidth(560)
    p.help:SetText("Поки роздача триває, відкритий обмін сам заповнюється набором ролі гравця. Лишається підтвердити. Роль беремо з вкладки \"Рейд\", потрібна вільна комірка в сумках.")
    local X = 610
    Head(p, "ОТРИМАЛИ", X, 0)
    p.given = Text(p, 13)
    p.given:SetPoint("TOPLEFT", X, -20)
    p.given:SetWidth(WIDE - X)
    Head(p, "ЩЕ НІ", X, -180)
    p.left = Text(p, 13)
    p.left:SetPoint("TOPLEFT", X, -200)
    p.left:SetWidth(WIDE - X)
    p.reset = Button(p, 200, 26, "Почати список спочатку", function() R.db.potions.given = {}; R:Changed() end, "Почати список спочатку", "Усі знову зможуть отримати набір.")
    p.reset:SetPoint("BOTTOMLEFT", X, 0)
end

local function DrawPotions()
    local p, db = potions, R.db.potions
    for _, c in ipairs(p.cells) do
        local n = db.set[c.kind][c.id] or 0
        c.b.label:SetText(n > 0 and tostring(n) or "-")
        c.b:On(n > 0)
    end
    for id, b in pairs(p.items) do
        local have, need = GetItemCount(id), R:PotionNeed(id)
        b.have:SetText(have .. " / " .. need)
        b.have:SetTextColor(unpack(need == 0 and C.mute or have >= need and C.green or C.red))
    end
    local given, left, any = {}, {}, next(db.given)
    for _, q in ipairs(R.list) do
        if not UnitIsUnit(q.unit, "player") then
            local r, g, b = ui.ClassColor(q.class)
            local t = db.given[q.name] and given or left
            t[#t + 1] = ("|cff%02x%02x%02x%s|r"):format(r * 255, g * 255, b * 255, q.name)
        end
    end
    p.given:SetText(#given > 0 and table.concat(given, ", ") or "|cff8f99adПоки ніхто.|r")
    p.left:SetText(#left > 0 and table.concat(left, ", ") or "|cff8f99adНікого.|r")
    p.go.label:SetText(R.handing and "Закінчити роздачу" or "Почати роздачу")
    p.go:Kind(R.handing and "red" or "gold")
    p.go:Use(R.handing or R.InGroup())
    p.call:Use(R.InGroup())
    p.reset:Use(any)
end

---------------------------------------------------------------------------------------------------
-- Вкладка "Благословення": таблицю малює окремий аддон Amdir PallyPower, він працює й без нас

local bless
local function BuildBless()
    local p = Page("bless")
    bless = p
    p.note = Text(p, 14, C.mute, "CENTER")
    p.note:SetPoint("TOP", 0, -120); p.note:SetWidth(560)
    p.sets = Button(p, 200, 26, "Панель і клавіші", function() AmdirPally.Toggle("sets") end, "Панель і клавіші", "Налаштування Amdir PallyPower. Таблиця повернеться сюди, коли закриєш його вікно.")
    p.sets:SetPoint("BOTTOMRIGHT", 0, 0)
end
local function DrawBless()
    local a = AmdirPally
    local ready = a and a.db and a.Embed
    if ready then
        bless.note:Hide(); bless.sets:Show()
        if not (AmdirPallyWindow and AmdirPallyWindow:IsShown()) then a.Embed(bless) end
    else
        bless.sets:Hide(); bless.note:Show()
        bless.note:SetText(a and a.off and "Увімкнений звичайний PallyPower. Вимкни його, і тут буде таблиця Amdir PallyPower." or
            "Тут лідер призначає, хто з паладинів кого бафає. Для цього постав аддон Amdir PallyPower: Esc, Аддони. Паладини можуть мати його або звичайний PallyPower.")
    end
end

table.insert(ui.TABS, 4, { "battle", "Бій", DrawBattle, BuildBattle })
table.insert(ui.TABS, 5, { "potions", "Зілля", DrawPotions, BuildPotions })

---------------------------------------------------------------------------------------------------
-- Панель відновлень

local ROW, COLUMN, MAX = 17, 15, 90
local panel, lines = nil, {}

local function CreateLine(i)
    local b = CreateFrame("Button", nil, panel)
    b.back = Fill(b, "BACKGROUND", C.ink)
    b.back:SetAllPoints()
    b.bar = Fill(b, "BORDER", C.raised)
    b.bar:SetPoint("TOPLEFT", ROW, 0)
    b.bar:SetPoint("BOTTOMLEFT", ROW, 0)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    Size(b.icon, ROW - 1, ROW - 1)
    b.icon:SetPoint("LEFT")
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.time = Text(b, 11, C.text, "RIGHT")
    b.time:SetPoint("RIGHT", -4, 0)
    b.name = Text(b, 11)
    b.name:SetPoint("LEFT", ROW + 4, 0)
    b.name:SetPoint("RIGHT", -40, 0)
    b.name:SetHeight(12)
    b:SetScript("OnClick", function(self) if self.row then R:ReportCD(self.row) end end)
    b:SetScript("OnEnter", function(self) if self.row then Tip(self, self.row.name .. ": " .. self.row.spell.name, "Клік пише в рейд.") end end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    lines[i] = b
    return b
end

local function CreatePanel()
    local w = R.db.watch
    panel = CreateFrame("Frame", "RaidManagerPlusCooldowns", UIParent)
    Size(panel, 160, 40)
    local at = w.at
    if at then panel:SetPoint(at[1], UIParent, at[1], at[2], at[3]) else panel:SetPoint("TOPLEFT", 20, -230) end
    panel:SetMovable(true)
    panel:SetClampedToScreen(true)
    local head = CreateFrame("Button", nil, panel)
    head:SetPoint("TOPLEFT"); head:SetPoint("TOPRIGHT")
    head:SetHeight(18)
    panel.back = Fill(head, "BACKGROUND", C.panel)
    panel.back:SetAllPoints()
    local t = Text(head, 11, C.brass)
    t:SetPoint("LEFT", 5, 0)
    t:SetText("Відновлення")
    head:RegisterForDrag("LeftButton")
    head:SetScript("OnDragStart", function() if not w.lock then panel:StartMoving() end end)
    head:SetScript("OnDragStop", function()
        panel:StopMovingOrSizing()
        local point, _, _, x, y = panel:GetPoint(1)
        w.at = { point, x, y }
    end)
    head:SetScript("OnClick", function() R:Open("battle", true) end)
    head:SetScript("OnEnter", function(self) Tip(self, "Відновлення рейду", w.lock and "Клік - налаштування." or "Перетягни, щоб пересунути. Клік - налаштування.") end)
    head:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- куток: тягнеш убік - більше чи менше стовпців
    local grip = CreateFrame("Button", nil, panel)
    Size(grip, 12, 12)
    grip:SetPoint("BOTTOMRIGHT")
    grip:SetFrameLevel(panel:GetFrameLevel() + 5)
    Fill(grip, "OVERLAY", C.brass):SetAllPoints()
    grip:SetAlpha(0)
    local function Stop() grip:SetScript("OnUpdate", nil) end
    grip:SetScript("OnMouseDown", function()
        if w.lock then return end
        GameTooltip:Hide()
        -- лівий верхній кут стоїть на місці
        local x, y = panel:GetLeft(), panel:GetTop() - UIParent:GetHeight()
        panel:ClearAllPoints(); panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, y)
        w.at = { "TOPLEFT", x, y }
        grip:SetScript("OnUpdate", function()
            local v = math.max(1, math.min(8, math.floor((GetCursorPosition() / panel:GetEffectiveScale() - panel:GetLeft()) / w.wide + 0.5)))
            if v ~= w.cols then w.cols = v; R:DrawPanel(); if battle and battle:IsVisible() then battle.cols:Draw() end end
        end)
    end)
    grip:SetScript("OnMouseUp", Stop); grip:SetScript("OnHide", Stop)
    grip:SetScript("OnEnter", function(self) if not w.lock then self:SetAlpha(1); Tip(self, "Стовпці", "Тягни вліво чи вправо, щоб розкласти відновлення в кілька стовпців.") end end)
    grip:SetScript("OnLeave", function(self) self:SetAlpha(0); GameTooltip:Hide() end)
    local wait = 0
    panel:SetScript("OnUpdate", function(_, dt) wait = wait + dt; if wait > 0.25 then wait = 0; R:DrawPanel() end end)
end

function R:DrawPanel()
    local want = self.db.watch.show and self.watching
    local rows = want and self:Cooldowns() or {}
    if #rows == 0 then if panel then panel:Hide() end return end
    if not panel then CreatePanel() end
    panel:Show()
    local back = self.db.watch.back
    panel.back:SetAlpha(0.85 * back)
    local n, wide = math.min(#rows, MAX), self.db.watch.wide
    local cols = self.db.watch.cols
    cols = math.min(n, cols > 0 and cols or math.ceil(n / COLUMN))
    local tall = math.ceil(n / cols) -- рядів у стовпці
    cols = math.ceil(n / tall)
    for i = 1, math.max(n, #lines) do
        local r, b = rows[i], lines[i]
        if i <= n then
            b = b or CreateLine(i)
            b.row = r
            Size(b, wide - 2, ROW - 1)
            b:SetPoint("TOPLEFT", 1 + math.floor((i - 1) / tall) * wide, -19 - ((i - 1) % tall) * ROW)
            local cr, cg, cb = ui.ClassColor(r.class)
            b.icon:SetTexture(r.spell.icon)
            b.icon:SetDesaturated(r.left > 0 or r.state ~= nil)
            b.name:SetText(r.name)
            b.name:SetTextColor(0.45 + cr * 0.55, 0.45 + cg * 0.55, 0.45 + cb * 0.55, r.state and 0.5 or 1)
            b.bar:SetTexture(cr, cg, cb, (r.left > 0 and 0.14 or 0.26) * back)
            b.back:SetAlpha(0.6 * back)
            b.bar:SetWidth(math.max(1, (wide - 2 - ROW) * (1 - r.left / math.max(r.left, r.spell.cd))))
            local t, c = "готово", C.green
            if r.state == "off" then t, c = "оф", C.mute elseif r.state == "dead" then t, c = r.left > 0 and R.Clock(r.left) or "мертв.", C.red elseif r.left > 0 then t, c = R.Clock(r.left), C.text end
            b.time:SetText(t)
            b.time:SetTextColor(unpack(c))
            b:Show()
        else
            b.row = nil
            b:Hide()
        end
    end
    Size(panel, cols * wide, 19 + tall * ROW)
end
table.insert(ui.TABS, 6, { "bless", "Благословення", DrawBless, BuildBless })
