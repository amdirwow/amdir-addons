-- Raid Manager Plus: вікно.
local _, R = ...
local Print = R.Print

local W, H, PAD, SIDE = 920, 530, 14, 206
-- Вкладка "Рейд" вужча за решту: три стовпці груп. Шоста, сьома й восьма група з'являються на вимогу.
local RAID_W, RAID_H, GH, GAP, COLS, USUAL = 760, 514, 182, 8, 3, 5
local C = {
    ink = { 0.030, 0.036, 0.052 }, panel = { 0.055, 0.066, 0.094 }, raised = { 0.095, 0.113, 0.158 }, line = { 0.20, 0.23, 0.30 },
    brass = { 0.84, 0.63, 0.24 }, text = { 0.93, 0.91, 0.85 }, mute = { 0.56, 0.60, 0.68 }, green = { 0.49, 0.86, 0.42 }, red = { 0.95, 0.40, 0.34 },
}
local FONT = GameFontNormal:GetFont()
local win, tab, pages, tabs = nil, "raid", {}, {}

---------------------------------------------------------------------------------------------------
-- Цеглинки

local function Size(f, w, h) f:SetWidth(w); f:SetHeight(h) end

local function Fill(parent, layer, color, alpha)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    color = color or C.raised
    t:SetTexture(color[1], color[2], color[3], alpha or 1)
    return t
end

local function Text(parent, size, color, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size)
    fs:SetTextColor(unpack(color or C.text))
    fs:SetJustifyH(justify or "LEFT")
    fs:SetShadowColor(0, 0, 0, 0.8)
    fs:SetShadowOffset(1, -1)
    return fs
end

local function Edge(f, color, alpha)
    local e = {}
    for i = 1, 4 do e[i] = Fill(f, "BORDER", color, alpha) end
    e[1]:SetPoint("TOPLEFT"); e[1]:SetPoint("TOPRIGHT"); e[1]:SetHeight(1)
    e[2]:SetPoint("BOTTOMLEFT"); e[2]:SetPoint("BOTTOMRIGHT"); e[2]:SetHeight(1)
    e[3]:SetPoint("TOPLEFT"); e[3]:SetPoint("BOTTOMLEFT"); e[3]:SetWidth(1)
    e[4]:SetPoint("TOPRIGHT"); e[4]:SetPoint("BOTTOMRIGHT"); e[4]:SetWidth(1)
    f.SetEdge = function(_, c, a) for i = 1, 4 do e[i]:SetTexture(c[1], c[2], c[3], a or 1) end end
end

local function Tip(f, title, text)
    if not title then return end
    GameTooltip:SetOwner(f, "ANCHOR_TOP")
    GameTooltip:SetText(title, 1, 1, 1, 1, true)
    if text then GameTooltip:AddLine(text, 0.75, 0.78, 0.84, true) end
    GameTooltip:Show()
end

-- kind: gold - головна дія, plain - решта, red - небезпечна; on - обрано (сегменти, ролі, канали).
local function Button(parent, w, h, text, click, tip, tip2)
    local b = CreateFrame("Button", nil, parent)
    Size(b, w, h)
    b.bg = Fill(b)
    b.bg:SetAllPoints()
    Edge(b, C.line)
    b.label = Text(b, 12, C.text, "CENTER")
    b.label:SetPoint("LEFT", 4, 0)
    b.label:SetPoint("RIGHT", -4, 0)
    b.label:SetHeight(14)
    b.label:SetText(text or "")
    b.kind = "plain"
    function b:Paint()
        local hot, dead = self.over and self:IsEnabled() == 1, self:IsEnabled() ~= 1
        local m = hot and 1.5 or 1
        if dead then
            self.bg:SetTexture(unpack(C.panel)); self:SetEdge(C.line, 0.6); self.label:SetTextColor(unpack(C.mute))
        elseif self.kind == "gold" then
            m = hot and 1.12 or 1
            self.bg:SetTexture(C.brass[1] * m, C.brass[2] * m, C.brass[3] * m); self:SetEdge(C.brass); self.label:SetTextColor(0.08, 0.06, 0.02)
        elseif self.on then
            self.bg:SetTexture(0.26 * m ^ 0.3, 0.21 * m ^ 0.3, 0.11); self:SetEdge(C.brass); self.label:SetTextColor(1, 0.86, 0.52)
        else
            self.bg:SetTexture(C.raised[1] * m, C.raised[2] * m, C.raised[3] * m)
            self:SetEdge(self.kind == "red" and C.red or hot and C.brass or C.line, self.kind == "red" and 0.5 or 1)
            self.label:SetTextColor(unpack(self.kind == "red" and C.red or C.text))
        end
        self.label:SetShadowColor(0, 0, 0, self.kind == "gold" and not dead and 0 or 0.8)
        if self.icon then self.icon:SetAlpha(dead and 0.4 or 1) end
    end
    function b:On(on) self.on = on and true or nil; self:Paint() end
    function b:Use(ok) if ok then self:Enable() else self:Disable() end; self:Paint() end
    function b:Kind(k) self.kind = k; self:Paint(); return self end
    function b:Icon(name)
        self.icon = self:CreateTexture(nil, "ARTWORK")
        Size(self.icon, h - 8, h - 8)
        self.icon:SetPoint("LEFT", 4, 0)
        self.icon:SetTexture("Interface\\Icons\\" .. name)
        self.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        self.label:SetPoint("LEFT", h - 1, 0)
        return self
    end
    b.tip, b.tip2 = tip, tip2
    b:SetScript("OnEnter", function(self) self.over = true; self:Paint(); Tip(self, self.tip, self.tip2) end)
    b:SetScript("OnLeave", function(self) self.over = nil; self:Paint(); GameTooltip:Hide() end)
    b:SetScript("OnHide", function(self) self.over = nil end)
    b:SetScript("OnClick", function(self) PlaySound("igMainMenuOptionCheckBoxOn"); if click then click(self) end end)
    b:Paint()
    return b
end

-- Рядок "підпис ... перемикач".
local function Switch(parent, w, text, get, set, hint)
    local b = CreateFrame("Button", nil, parent)
    Size(b, w, 24)
    b.label = Text(b, 12)
    b.label:SetPoint("LEFT")
    b.label:SetText(text)
    b.box = CreateFrame("Frame", nil, b)
    Size(b.box, 34, 18)
    b.box:SetPoint("RIGHT")
    b.bg = Fill(b.box)
    b.bg:SetAllPoints()
    Edge(b.box, C.line)
    b.knob = Fill(b.box, "ARTWORK", C.text)
    Size(b.knob, 12, 12)
    function b:Draw()
        local on = get()
        self.knob:ClearAllPoints()
        self.knob:SetPoint(on and "RIGHT" or "LEFT", on and -3 or 3, 0)
        if on then self.bg:SetTexture(0.20, 0.42, 0.20); self.knob:SetTexture(unpack(C.green)) else self.bg:SetTexture(unpack(C.ink)); self.knob:SetTexture(unpack(C.mute)) end
    end
    b:SetScript("OnClick", function(self) PlaySound("igMainMenuOptionCheckBoxOn"); set(not get()); self:Draw(); R:Changed() end)
    b:SetScript("OnEnter", function(self) self.box:SetEdge(C.brass); if hint then Tip(self, text, hint) end end)
    b:SetScript("OnLeave", function(self) self.box:SetEdge(C.line); GameTooltip:Hide() end)
    return b
end

-- Клієнт 3.3.5 губить текст поля без власного імені та відступів.
local fields = 0
local function Edit(parent, w, h, hint, get, set, letters)
    fields = fields + 1
    local e = CreateFrame("EditBox", "RaidManagerPlusField" .. fields, parent)
    Size(e, w, h)
    Fill(e, "BACKGROUND", C.ink):SetAllPoints()
    Edge(e, C.line)
    e:SetFont(FONT, 12)
    e:SetTextColor(unpack(C.text))
    e:SetAutoFocus(false)
    e:SetTextInsets(8, 8, 0, 0)
    e:SetMaxLetters(letters or 60)
    e.hint = Text(e, 12, C.mute)
    e.hint:SetPoint("LEFT", 8, 0)
    e.hint:SetText(hint or "")
    local function Hint(self) if self:GetText() == "" and not self.focus then self.hint:Show() else self.hint:Hide() end end
    e:SetScript("OnTextChanged", function(self) Hint(self); if self.focus and set then set(self:GetText()); R:Changed() end end)
    e:SetScript("OnEditFocusGained", function(self) self.focus = true; self:SetEdge(C.brass); Hint(self) end)
    e:SetScript("OnEditFocusLost", function(self) self.focus = nil; self:SetEdge(C.line); self:HighlightText(0, 0); Hint(self) end)
    e:SetScript("OnEscapePressed", e.ClearFocus)
    e:SetScript("OnEnterPressed", function(self) self:ClearFocus(); if self.enter then self.enter() end end)
    function e:Draw() if get and not self.focus and self:GetText() ~= get() then self:SetText(get()); self:SetCursorPosition(0) end; Hint(self) end
    return e
end

local function Head(parent, text, x, y)
    local t = Text(parent, 11, C.mute)
    t:SetPoint("TOPLEFT", x, y)
    t:SetText(text)
    return t
end

local function Page(name)
    local p = CreateFrame("Frame", nil, win)
    p:SetPoint("TOPLEFT", PAD, -88)
    p:SetPoint("BOTTOMRIGHT", -PAD, 12)
    p:Hide()
    pages[name] = p
    return p
end

StaticPopupDialogs["RAIDMANAGERPLUS_KICK"] = {
    text = "Виключити %s?", button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
    OnAccept = function() if R.kick then UninviteUnit(R.kick) end end,
}
StaticPopupDialogs["RAIDMANAGERPLUS_CLEAR"] = {
    text = "Скинути відмічені ролі в усіх, хто зараз у рейді?", button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
    OnAccept = function() R:ClearRoles() end,
}

---------------------------------------------------------------------------------------------------
-- Вкладка "Рейд"

local slots, boxes = {}, {}
local drag

local function DropTarget()
    for g = 1, 8 do
        for s = 1, 5 do local b = slots[g][s]; if b:IsVisible() and MouseIsOver(b) then return g, b.name ~= drag.name and b.name or nil, b end end
        if boxes[g]:IsVisible() and MouseIsOver(boxes[g]) then return g, nil, boxes[g] end
    end
    local plus = pages.raid.plus
    if plus:IsVisible() and MouseIsOver(plus) then return plus.group, nil, plus end
end

local function DragUpdate(self)
    local x, y = GetCursorPosition()
    local scale = self:GetEffectiveScale()
    self:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x / scale + 12, y / scale - 24)
    local g, onto, frame = DropTarget()
    if self.mark and self.mark ~= frame then self.mark:SetEdge(C.line) end
    self.mark = frame
    if frame then frame:SetEdge(C.brass) end
    if not IsMouseButtonDown("LeftButton") then
        local name = self.name
        self:Hide()
        if frame then frame:SetEdge(C.line) end
        self.mark = nil
        if g then R:MoveTo(name, g, onto) end
    end
end

local function ClassColor(class)
    local c = RAID_CLASS_COLORS[class or ""]
    if c then return c.r, c.g, c.b end
    return 0.8, 0.8, 0.8
end

local function SlotTip(b)
    local p = b.name and R.by[b.name]
    if not p then return end
    local role, own = R:Role(p.name)
    GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
    GameTooltip:SetText(p.name, ClassColor(p.class))
    GameTooltip:AddLine((R.CLASS_NAME[p.class] or "") .. ", рівень " .. (p.level or "?"), 1, 1, 1)
    if role then GameTooltip:AddLine("Роль: " .. R.ROLE[role].tip .. (own and "" or " (визначено автоматично)"), 0.84, 0.63, 0.24)
    else GameTooltip:AddLine("Роль не визначена", unpack(C.red)) end
    if R:HasSpec(p.name, "HEALSPEC") then GameTooltip:AddLine("Має другий спек: хіл", 0.6, 0.9, 0.6) end
    if R:HasSpec(p.name, "TANKSPEC") then GameTooltip:AddLine("Має другий спек: танк", 0.6, 0.8, 1) end
    if p.zone and p.zone ~= "" then GameTooltip:AddLine(AmdirUkrainizerZones and AmdirUkrainizerZones[p.zone] or p.zone, unpack(C.mute)) end
    if R.users[p.name] then GameTooltip:AddLine("Має цей аддон, версія " .. R.users[p.name], unpack(C.mute)) end
    GameTooltip:Show()
end

local function CreateSlot(box, g, s)
    local b = CreateFrame("Button", nil, box)
    b:SetHeight(28)
    b:SetPoint("TOPLEFT", 4, -25 - (s - 1) * 31)
    b:SetPoint("TOPRIGHT", -4, -25 - (s - 1) * 31)
    b.bg = Fill(b)
    b.bg:SetAllPoints()
    Edge(b, C.line, 0.5)
    b.stripe = Fill(b, "ARTWORK", C.text)
    b.stripe:SetPoint("TOPLEFT"); b.stripe:SetPoint("BOTTOMLEFT"); b.stripe:SetWidth(3)
    b.role = b:CreateTexture(nil, "ARTWORK")
    Size(b.role, 16, 16)
    b.role:SetPoint("LEFT", 7, 0)
    b.role:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.state = b:CreateTexture(nil, "ARTWORK")
    Size(b.state, 15, 15)
    b.state:SetPoint("RIGHT", -4, 0)
    b.note = Text(b, 10, C.mute, "RIGHT")
    b.note:SetPoint("RIGHT", -5, 0)
    b.crown = b:CreateTexture(nil, "ARTWORK")
    Size(b.crown, 13, 13)
    b.crown:SetPoint("RIGHT", -22, 0)
    b.label = Text(b, 12)
    b.label:SetPoint("LEFT", 27, 0)
    b.label:SetPoint("RIGHT", -36, 0)
    b.label:SetHeight(14)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnClick", function(self)
        R.selected = self.name and self.name ~= R.selected and self.name or nil
        R:Changed()
    end)
    b:SetScript("OnDragStart", function(self)
        if not self.name or not R.InRaid() then return end
        drag.name = self.name
        drag.label:SetText(self.name)
        drag.label:SetTextColor(self.label:GetTextColor())
        drag:Show()
        GameTooltip:Hide()
    end)
    b:SetScript("OnEnter", function(self) self.over = true; self:Paint(); if not drag:IsShown() then SlotTip(self) end end)
    b:SetScript("OnLeave", function(self) self.over = nil; self:Paint(); GameTooltip:Hide() end)
    function b:Paint()
        local on = self.name and self.name == R.selected
        local k = on and 2 or (self.over and self.name) and 1.5 or 1
        self.bg:SetTexture(C.raised[1] * k, C.raised[2] * k, C.raised[3] * k, self.name and 1 or 0.35)
        self:SetEdge(on and C.brass or C.line, on and 1 or 0.5)
    end
    function b:Draw(p)
        self.name = p and p.name
        self.state:Hide(); self.crown:Hide(); self.role:Hide(); self.note:SetText("")
        if not p then self.label:SetText(""); self.stripe:Hide(); self:Paint() return end
        local r, gg, bb = ClassColor(p.class)
        self.stripe:SetTexture(r, gg, bb); self.stripe:Show()
        self.label:SetText(p.name)
        if p.online then self.label:SetTextColor(r, gg, bb) else self.label:SetTextColor(unpack(C.mute)) end
        local role, own = R:Role(p.name)
        self.role:SetTexture("Interface\\Icons\\" .. (role and R.ROLE[role].icon or "INV_Misc_QuestionMark"))
        self.role:SetAlpha(own and 1 or 0.55)
        self.role:Show()
        if p.rank > 0 then self.crown:SetTexture(p.rank == 2 and "Interface\\GroupFrame\\UI-Group-LeaderIcon" or "Interface\\GroupFrame\\UI-Group-AssistantIcon"); self.crown:Show() end
        local ready = R.ready and R.ready[p.name]
        if not p.online then self.note:SetText("оф")
        elseif ready then
            self.state:SetTexture("Interface\\RAIDFRAME\\ReadyCheck-" .. (ready == "ready" and "Ready" or ready == "notready" and "NotReady" or "Waiting")); self.state:Show()
        elseif p.dead then self.state:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull"); self.state:Show()
        elseif p.afk then self.note:SetText("афк") end
        self:Paint()
    end
    return b
end

local GROUP_NOTE = { [25] = { "мілі", "мілі", "рендж", "рендж", "хіли" }, [10] = { "танки, мілі", "рендж, хіли" } }

local function BuildRaid()
    local p = Page("raid")
    local gw, gh = math.floor((RAID_W - PAD * 2 - SIDE - GAP * COLS) / COLS), GH
    for g = 1, 8 do
        local box = CreateFrame("Frame", nil, p)
        Size(box, gw, gh)
        box:SetPoint("TOPLEFT", ((g - 1) % COLS) * (gw + GAP), -math.floor((g - 1) / COLS) * (gh + GAP))
        Fill(box, "BACKGROUND", C.panel):SetAllPoints()
        Edge(box, C.line)
        box:EnableMouse(true)
        box.title = Text(box, 12)
        box.title:SetPoint("TOPLEFT", 7, -6)
        box.count = Text(box, 11, C.mute, "RIGHT")
        box.count:SetPoint("TOPRIGHT", -7, -7)
        boxes[g], slots[g] = box, {}
        for s = 1, 5 do slots[g][s] = CreateSlot(box, g, s) end
        if g > USUAL then
            box.less = Button(box, 16, 16, "x", function() R.groups = g - 1; R:Changed() end, "Прибрати порожню групу")
            box.less:SetPoint("TOPRIGHT", -5, -5)
        end
    end
    -- "+" завжди на тому самому місці внизу, поруч із класами, і додає по одній групі
    p.plus = Button(p, 104, 26, "", function(self) R.groups = self.group; R:Changed() end, "Додати групу", "Сюди можна й перетягнути гравця: він одразу стане в нову групу.")
    p.plus:SetPoint("BOTTOMRIGHT", p, "BOTTOMLEFT", COLS * gw + (COLS - 1) * GAP, 4)
    function p.plus:Place(shown)
        self.group = shown + 1
        self.label:SetText("+ Група " .. self.group)
        if shown < 8 then self:Show() else self:Hide() end
    end
    drag = CreateFrame("Frame", nil, UIParent)
    Size(drag, 130, 24)
    drag:SetFrameStrata("TOOLTIP")
    Fill(drag, "BACKGROUND", C.raised):SetAllPoints()
    Edge(drag, C.brass)
    drag.label = Text(drag, 12, C.text, "CENTER")
    drag.label:SetPoint("CENTER")
    drag:Hide()
    drag:SetScript("OnUpdate", DragUpdate)

    -- Коли рейду ще нема
    local empty = CreateFrame("Frame", nil, p)
    empty:SetPoint("TOPLEFT", gw + 24, 0)
    Size(empty, gw * 2, gh)
    empty.title = Text(empty, 16)
    empty.title:SetPoint("TOPLEFT", 10, -20)
    empty.text = Text(empty, 12, C.mute)
    empty.text:SetPoint("TOPLEFT", 10, -46)
    empty.text:SetWidth(gw * 2 - 20)
    empty.make = Button(empty, 150, 30, "Створити рейд", function() R:CreateRaid() end):Kind("gold")
    empty.make:SetPoint("TOPLEFT", 10, -96)
    empty.find = Button(empty, 150, 30, "Зібрати людей", function() R:Open("recruit", true) end)
    empty.find:SetPoint("LEFT", empty.make, "RIGHT", 8, 0)
    p.empty = empty

    -- Класи в рейді
    local strip = CreateFrame("Frame", nil, p)
    strip:SetPoint("BOTTOMLEFT")
    Size(strip, COLS * gw + (COLS - 1) * GAP, 34)
    strip.icons = {}
    for i, class in ipairs(R.CLASSES) do
        local f = CreateFrame("Frame", nil, strip)
        Size(f, 38, 26)
        f:SetPoint("LEFT", (i - 1) * 40, 0)
        f:EnableMouse(true)
        f.tex = f:CreateTexture(nil, "ARTWORK")
        Size(f.tex, 20, 20)
        f.tex:SetPoint("LEFT")
        f.tex:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
        f.tex:SetTexCoord(unpack(CLASS_ICON_TCOORDS[class]))
        f.count = Text(f, 12)
        f.count:SetPoint("LEFT", f.tex, "RIGHT", 4, 0)
        f:SetScript("OnEnter", function(self)
            local names = {}
            for _, x in ipairs(R.list) do if x.class == class then names[#names + 1] = x.name end end
            Tip(self, R.CLASS_NAME[class], #names > 0 and table.concat(names, ", ") or "Нікого немає")
        end)
        f:SetScript("OnLeave", function() GameTooltip:Hide() end)
        strip.icons[class] = f
    end
    p.strip = strip

    -- Права панель: дії з рейдом або з обраним гравцем
    local side = CreateFrame("Frame", nil, p)
    side:SetPoint("TOPRIGHT")
    side:SetPoint("BOTTOMRIGHT")
    side:SetWidth(SIDE)
    Fill(side, "BACKGROUND", C.panel):SetAllPoints()
    Edge(side, C.line)
    local w = SIDE - 20

    local all = CreateFrame("Frame", nil, side)
    all:SetAllPoints()
    p.all = all
    local y = -10
    local function Row(b, gap) b:SetPoint("TOPLEFT", 10, y); y = y - b:GetHeight() - (gap or 5); return b end
    Head(all, "ГРУПИ", 10, y); y = y - 17
    all.arrange = Row(Button(all, w, 28, "Розставити групи", function() R:Arrange() end, "Розставити групи",
        "1-2 мілі, 3-4 рендж, 5 хіли. Зайві стають на вільні місця перших п'яти груп; шоста й далі - лише коли людей понад 25."), 5):Kind("gold")
    all.s10 = Button(all, w / 2 - 3, 22, "10", function() R:SetRaid(R.db.recruit.raid, 10, R.db.recruit.heroic) end, "Рейд на 10", "Дві групи: танки й мілі, рендж і хіли.")
    all.s10:SetPoint("TOPLEFT", 10, y)
    all.s25 = Button(all, w / 2 - 3, 22, "25", function() R:SetRaid(R.db.recruit.raid, 25, R.db.recruit.heroic) end, "Рейд на 25")
    all.s25:SetPoint("TOPRIGHT", -10, y); y = y - 27
    all.auto = Row(Switch(all, w, "Ставити новачків", function() return R.db.settings.autoArrange end, function(v) R.db.settings.autoArrange = v end,
        "Хто зайшов у рейд, одразу стає в групу своєї ролі. Працює, коли ти лідер; тих, хто вже стоїть, не чіпає."), 9)
    Head(all, "РОЛІ", 10, y); y = y - 17
    all.scan = Row(Button(all, w, 24, "Визначити за талантами", function() R:DetectAll() end, "Визначити за талантами",
        "Оглядає по черзі тих, хто поруч і ще без ролі. Танків серед лицарів смерті й друїдів відміть сам."))
    all.tanks = Row(Button(all, w, 24, "МТ і ОТ у рейд", function() Print(R:TankHint()) end, "МТ і ОТ у рейд",
        "Відмічені МТ і ОТ стають головним танком і головним помічником у самій грі: їх побачать усі, навіть без цього аддона. Гра приймає одне призначення на секунду, тож клік - один крок."))
    all.roles = Row(Button(all, w, 24, "Оголосити ролі", function() R:ReportRoles() end))
    all.clear = Row(Button(all, w, 24, "Скинути ролі", function() StaticPopup_Show("RAIDMANAGERPLUS_CLEAR") end), 9)
    Head(all, "ПЕРЕД БОЄМ", 10, y); y = y - 17
    all.ready = Row(Button(all, w, 24, "Перевірка готовності", function() R:StartReady() end))
    all.notready = Row(Button(all, w, 24, "Хто не готовий", function() R:ReportReady() end, "Написати в рейд, хто не готовий"))
    all.mc = Button(all, w / 2 - 3, 24, "МК у рейд", function() R:ReportFocusMagic(false) end, "Магічна концентрація", "Розписує магів по колу й оголошує в рейд.")
    all.mc:SetPoint("TOPLEFT", 10, y)
    all.mcw = Button(all, w / 2 - 3, 24, "і в особисті", function() R:ReportFocusMagic(true) end, "Магічна концентрація", "Оголошує в рейд і пише кожному магові, на кого вішати.")
    all.mcw:SetPoint("TOPRIGHT", -10, y); y = y - 29
    all.help = Text(all, 11, C.mute)
    all.help:SetPoint("TOPLEFT", 10, y - 4)
    all.help:SetWidth(w)
    all.help:SetText("Клік по гравцю - роль і права. Перетягни, щоб змінити групу.")

    local one = CreateFrame("Frame", nil, side)
    one:SetAllPoints()
    p.one = one
    one.name = Text(one, 15)
    one.name:SetPoint("TOPLEFT", 10, -10)
    one.name:SetPoint("RIGHT", -30, 0)
    one.name:SetHeight(17)
    one.sub = Text(one, 11, C.mute)
    one.sub:SetPoint("TOPLEFT", 10, -29)
    local x = Button(one, 20, 20, "x", function() R.selected = nil; R:Changed() end)
    x:SetPoint("TOPRIGHT", -8, -8)
    y = -52
    Head(one, "РОЛЬ", 10, y); y = y - 17
    one.role = {}
    for i, r in ipairs(R.ROLES) do
        local b = Button(one, w / 2 - 3, 26, r.name, function()
            local add = R.db.role[R.selected] ~= r.id
            R:SetRole(R.selected, add and r.id or nil)
            if add and (r.id == "MT" or r.id == "OT") and InCombatLockdown() and R.InRaid() then Print("Під час бою гра не дає призначати танків. Після бою натисни \"Зробити " .. r.name .. "\" праворуч.") end
        end, r.tip, r.id == "MT" and "У рейді одразу стає головним танком. Ще один клік знімає." or r.id == "OT" and "У рейді одразу стає головним помічником: другого танка гра не має. Ще один клік знімає." or "Ще один клік знімає позначку."):Icon(r.icon)
        b:SetPoint("TOPLEFT", 10 + ((i - 1) % 2) * (w / 2 + 3), y)
        one.role[r.id] = b
        if i % 2 == 0 then y = y - 31 end
    end
    y = y - 4
    one.heal = Row(Switch(one, w, "Має хіл-спек", function() return R.selected and R:HasSpec(R.selected, "HEALSPEC") end, function(v) R:SetSpec(R.selected, "HEALSPEC", v) end), 0)
    one.tank = Row(Switch(one, w, "Має танк-спек", function() return R.selected and R:HasSpec(R.selected, "TANKSPEC") end, function(v) R:SetSpec(R.selected, "TANKSPEC", v) end), 9)
    Head(one, "ПРАВА", 10, y); y = y - 17
    one.assist = Row(Button(one, w, 24, "", function() local q = R:Player(R.selected); if q then R:SetAssist(q.name, q.rank == 0) end end))
    one.auto = Row(Switch(one, w, "Завжди помічник", function() return R.selected and R.db.autoAssist[R.selected] end, function(v) R:SetAutoAssist(R.selected, v) end,
        "Отримає помічника щоразу, як зайде у твій рейд."), 5)
    one.lead = Row(Button(one, w, 24, "Передати лідера", function() PromoteToLeader(R.selected) end))
    one.ms = Row(Button(one, w, 24, "Записати зміну спеку", function() R.msName = R.selected; R:Open("specs", true) end), 14)
    one.kick = Row(Button(one, w, 24, "Виключити", function() R.kick = R.selected; StaticPopup_Show("RAIDMANAGERPLUS_KICK", R.selected) end)):Kind("red")
end

---------------------------------------------------------------------------------------------------
-- Головного танка й помічника гра дозволяє ставити лише захищеним кнопкам. Тому поверх наших кнопок лежать
-- прозорі захищені: клік виконує макрос гри, а потім і звичайну дію. Чіпляти їх до вікна не можна -
-- тоді й саме воно стало б захищеним і в бою не відкривалось би.

local covers = {}
local function HideCovers(keep)
    if InCombatLockdown() then return end
    for key, c in pairs(covers) do if not (keep and keep[key]) then c:Hide() end end
end
local function Cover(key, base, text, keep)
    if not text or text == "" or not base:IsVisible() or base:IsEnabled() ~= 1 then return end
    local c = covers[key]
    if not c then
        c = CreateFrame("Button", "RaidManagerPlusTank" .. key, UIParent, "SecureActionButtonTemplate")
        c:SetFrameStrata("DIALOG")
        c:RegisterForClicks("LeftButtonUp")
        c:SetAttribute("type", "macro")
        c:SetScript("OnEnter", function() base:GetScript("OnEnter")(base) end)
        c:SetScript("OnLeave", function() base:GetScript("OnLeave")(base) end)
        c:SetScript("PostClick", function() if key ~= "all" then base:Click() end
            R.tankWait = GetTime() + 1.1
            R.After("tanks", 1.2, function() R:Changed() end)
            R:Changed()
        end)
        covers[key] = c
    end
    keep[key] = true
    c:SetAttribute("macrotext", text)
    local k = base:GetEffectiveScale() / UIParent:GetEffectiveScale()
    Size(c, base:GetWidth() * k, base:GetHeight() * k)
    c:ClearAllPoints()
    c:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", base:GetLeft() * k, base:GetBottom() * k)
    c:Show()
end
local function PlaceCovers()
    if InCombatLockdown() then return end
    if not win:IsShown() or win.moving or tab ~= "raid" or not R.InRaid() or not R.CanManage() then HideCovers() return end
    local keep = {}
    local p, s = pages.raid, R.selected and R.by[R.selected]
    if s then
        local own = R.db.role[s.name]
        for id, b in pairs(p.one.role) do Cover(id, b, R:TankMacro(s, own ~= id and id or nil), keep) end
    else
        Cover("all", p.all.tanks, (R:TankStep()), keep)
    end
    HideCovers(keep)
end
local watcher = CreateFrame("Frame")
watcher:RegisterEvent("PLAYER_REGEN_DISABLED") -- приходить ще до заборони
watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
watcher:SetScript("OnEvent", function(_, e) if e == "PLAYER_REGEN_DISABLED" then HideCovers() else R:Changed() end end)

local function DrawRaid()
    local p = pages.raid
    local raid, manage, lead = R.InRaid(), R.CanManage(), R.IsLeader()
    local groups = {}
    for g = 1, 8 do groups[g] = {} end
    for _, x in ipairs(R.list) do table.insert(groups[x.group], x) end
    local ten = R.db.recruit.size == 10 and #R.list <= 10
    local top, shown = 0, 1
    for g = 1, 8 do if #groups[g] > 0 then top = g end end
    if raid then shown = math.max(USUAL, R.groups or 0, top) else R.groups = nil end
    p.shown = shown
    if raid then p.plus:Place(shown) else p.plus:Hide() end
    for g = 1, 8 do
        if g <= shown then
            if boxes[g].less then
                if g == shown and g > top then boxes[g].less:Show() else boxes[g].less:Hide() end
            end
            boxes[g]:Show()
            local note = raid and GROUP_NOTE[ten and 10 or 25][g]
            boxes[g].title:SetText("Група " .. g .. (note and "  |cff8f99ad" .. note .. "|r" or ""))
            boxes[g].count:SetText(#groups[g] > 0 and tostring(#groups[g]) or "")
            boxes[g]:SetAlpha((#groups[g] > 0 or g <= (ten and 2 or 5)) and 1 or 0.7)
            for s = 1, 5 do slots[g][s]:Draw(groups[g][s]) end
        else
            boxes[g]:Hide()
        end
    end
    if raid then p.empty:Hide() else
        local party = GetNumPartyMembers() > 0
        p.empty.title:SetText(party and "Група ще не рейд" or "Рейду ще немає")
        p.empty.text:SetText(party and "Перетвори групу на рейд, і тут з'являться групи." or "Запроси гравців, запусти збір в чаті або ввімкни автоприйом у налаштуваннях.")
        p.empty.make:Use(party and lead)
        p.empty:Show()
    end
    local count = R:Count()
    for class, f in pairs(p.strip.icons) do
        local n = count.class[class] or 0
        f.count:SetText(n)
        f.count:SetTextColor(unpack(n > 0 and C.text or C.mute))
        f.tex:SetDesaturated(n == 0)
        f.tex:SetAlpha(n > 0 and 1 or 0.4)
    end
    local s = R.selected and R.by[R.selected]
    if s then
        local o = p.one
        p.all:Hide(); o:Show()
        o.name:SetText(s.name); o.name:SetTextColor(ClassColor(s.class))
        o.sub:SetText((R.CLASS_NAME[s.class] or "") .. ", група " .. s.group)
        local role, own = R:Role(s.name)
        for id, b in pairs(o.role) do b:On(role == id and own) end
        o.heal:Draw(); o.tank:Draw(); o.auto:Draw()
        o.assist.label:SetText(s.rank == 1 and "Зняти помічника" or "Зробити помічником")
        o.assist:Use(raid and lead and s.rank < 2)
        o.lead:Use(lead and s.rank < 2)
        o.kick:Use(manage and s.rank < 2 and not UnitIsUnit(s.unit, "player"))
    else
        local a = p.all
        p.one:Hide(); a:Show()
        a.arrange.label:SetText(R.arranging and "Зупинити" or "Розставити групи")
        a.arrange:Use(raid and manage)
        a.s10:On(R.db.recruit.size == 10); a.s25:On(R.db.recruit.size == 25)
        a.auto:Draw()
        a.scan.label:SetText(R.scan and "Визначаю..." or "Визначити за талантами")
        a.scan:Use(R.InGroup() and not R.scan)
        local step, label = R:TankStep()
        local wait = R.tankWait and GetTime() < R.tankWait
        a.tanks.label:SetText(raid and step and (wait and "Секунду..." or label) or "МТ і ОТ у рейд")
        a.tanks:Kind(step and not wait and "gold" or "plain")
        a.tanks:Use(raid and manage and step and not wait)
        a.roles:Use(R.InGroup()); a.ready:Use(manage); a.notready:Use(R.ready and true); a.mc:Use(R.InGroup()); a.mcw:Use(R.InGroup())
    end
end

---------------------------------------------------------------------------------------------------
-- Вкладка "Збір"

local function BuildRecruit()
    local p = Page("recruit")
    local half = (W - PAD * 2) / 2 - 12
    local r = R.db.recruit
    Head(p, "КУДИ", 0, 0)
    p.raids = {}
    local bw = math.floor((half - 18) / 4)
    for i, info in ipairs(R.RAIDS) do
        local b = Button(p, bw, 26, info.name, function() R:SetRaid(info.name, r.size, r.heroic) end, info.tip)
        b:SetPoint("TOPLEFT", ((i - 1) % 4) * (bw + 6), -17 - math.floor((i - 1) / 4) * 31)
        p.raids[info.name] = b
    end
    p.s10 = Button(p, bw, 26, "10", function() R:SetRaid(r.raid, 10, r.heroic) end)
    p.s10:SetPoint("TOPLEFT", 0, -118)
    p.s25 = Button(p, bw, 26, "25", function() R:SetRaid(r.raid, 25, r.heroic) end)
    p.s25:SetPoint("TOPLEFT", bw + 6, -118)
    p.hm = Button(p, bw * 2 + 6, 26, "Героїчний режим", function() R:SetRaid(r.raid, r.size, not r.heroic) end)
    p.hm:SetPoint("TOPLEFT", (bw + 6) * 2, -118)

    Head(p, "КОГО", 0, -160)
    p.kinds = {}
    for i, k in ipairs(R.KINDS) do
        local y = -177 - (i - 1) * 33
        local row = {}
        row.label = Text(p, 13)
        row.label:SetPoint("TOPLEFT", 0, y - 6)
        row.label:SetText(R.KIND_NAME[k])
        row.less = Button(p, 24, 26, "-", function() r.want[k] = math.max(0, r.want[k] - 1); R:Changed() end)
        row.less:SetPoint("TOPLEFT", 58, y)
        row.num = Text(p, 14, C.text, "CENTER")
        row.num:SetPoint("LEFT", row.less, "RIGHT", 0, 0)
        row.num:SetWidth(30)
        row.more = Button(p, 24, 26, "+", function() r.want[k] = math.min(25, r.want[k] + 1); R:Changed() end)
        row.more:SetPoint("LEFT", row.less, "RIGHT", 30, 0)
        row.have = Text(p, 12, C.mute)
        row.have:SetPoint("LEFT", row.more, "RIGHT", 10, 0)
        row.class = Edit(p, half - 236, 26, "класи, якщо важливо", function() return r.class[k] end, function(v) r.class[k] = v end)
        row.class:SetPoint("TOPLEFT", 236, y)
        p.kinds[k] = row
    end
    p.minus = Switch(p, half, "Віднімати тих, хто вже в рейді", function() return r.minus end, function(v) r.minus = v end)
    p.minus:SetPoint("TOPLEFT", 0, -316)
    p.missing = Switch(p, half, "Дописувати, яких класів немає", function() return r.missing end, function(v) r.missing = v end, "Дописує, коли бракує не більше п'яти класів.")
    p.missing:SetPoint("TOPLEFT", 0, -342)

    local X = half + 24
    Head(p, "ДОДАТИ ВІД СЕБЕ", X, 0)
    p.text = Edit(p, half, 28, "вимоги, час, лут...", function() return r.text end, function(v) r.text = v end, 120)
    p.text:SetPoint("TOPLEFT", X, -17)
    Head(p, "КАНАЛИ", X, -60)
    p.channels = {}
    Head(p, "ЯК ЧАСТО, СЕКУНД", X, -160)
    p.every = {}
    local iw = math.floor((half - 30) / 6)
    for i, v in ipairs(R.INTERVALS) do
        local b = Button(p, iw, 26, tostring(v), function() r.interval = v; if R.recruiting then R.recruiting.next = math.min(R.recruiting.next, GetTime() + v) end; R:Changed() end)
        b:SetPoint("TOPLEFT", X + (i - 1) * (iw + 6), -177)
        p.every[v] = b
    end
    Head(p, "ЩО ПОБАЧАТЬ ЛЮДИ", X, -226)
    local box = CreateFrame("Frame", nil, p)
    Size(box, half, 74)
    box:SetPoint("TOPLEFT", X, -243)
    Fill(box, "BACKGROUND", C.ink):SetAllPoints()
    Edge(box, C.line)
    p.preview = Text(box, 12)
    p.preview:SetPoint("TOPLEFT", 8, -7)
    p.preview:SetPoint("BOTTOMRIGHT", -8, 6)
    p.preview:SetJustifyV("TOP")
    p.status = Text(p, 12, C.mute)
    p.status:SetPoint("TOPLEFT", X, -326)
    p.status:SetPoint("RIGHT")
    p.once = Button(p, half / 2 - 3, 32, "Написати раз", function() local ok, info = R:SendRecruit(); Print(ok and "Надіслано: " .. info .. "." or info) end)
    p.once:SetPoint("TOPLEFT", X, -350)
    p.go = Button(p, half / 2 - 3, 32, "", function() if R.recruiting then R:StopRecruit() else R:StartRecruit(); R:Changed() end end):Kind("gold")
    p.go:SetPoint("TOPRIGHT", 0, -350)
end

local function DrawRecruit()
    local p, r = pages.recruit, R.db.recruit
    local info = R.RAID[r.raid]
    for name, b in pairs(p.raids) do b:On(name == r.raid) end
    p.s10:On(r.size == 10); p.s25:On(r.size == 25); p.hm:On(r.heroic)
    p.s10:Use(not info.size or info.size == 10); p.hm:Use(info.hm)
    local need, count = R:Need()
    for k, row in pairs(p.kinds) do
        row.num:SetText(r.want[k])
        if R.InGroup() then
            row.have:SetText("є " .. count[k] .. (need[k] > 0 and ", ще " .. need[k] or ""))
            row.have:SetTextColor(unpack(need[k] > 0 and C.brass or C.green))
        else row.have:SetText("") end
        row.class:Draw()
    end
    p.minus:Draw(); p.missing:Draw(); p.text:Draw()
    local list = R:Channels()
    local cw = math.floor(((W - PAD * 2) / 2 - 12 - 18) / 4)
    for i = 1, math.max(#list, #p.channels) do
        local ch = list[i]
        local b = p.channels[i]
        if ch and i <= 8 then
            if not b then
                b = Button(p, cw, 26, "", function(self) r.channels[self.key] = not r.channels[self.key] or nil; R:Changed() end)
                b:SetPoint("TOPLEFT", (W - PAD * 2) / 2 + 12 + ((i - 1) % 4) * (cw + 6), -77 - math.floor((i - 1) / 4) * 31)
                p.channels[i] = b
            end
            b.key, b.tip = ch.key, ch.label
            b.label:SetText(ch.label)
            b:On(r.channels[ch.key] and not ch.off)
            b:Use(not ch.off)
            b:Show()
        elseif b then b:Hide() end
    end
    for v, b in pairs(p.every) do b:On(v == r.interval) end
    local text, sum, cut = R:RecruitMessage()
    p.preview:SetText(text)
    p.cut = cut
    p.go.label:SetText(R.recruiting and "Зупинити збір" or "Запустити збір")
    p.go:Kind(R.recruiting and "red" or "gold")
    p.go:Use(R.recruiting or sum > 0); p.once:Use(sum > 0)
    R:DrawTimer()
end

function R:DrawTimer()
    if not win or not win:IsShown() or tab ~= "recruit" then return end
    local s, job = pages.recruit.status, R.recruiting
    if job then
        s:SetText(job.full and "Усі місця зайняті, чекаю, поки хтось вийде." or "Наступне повідомлення через " .. math.max(0, math.ceil(job.next - GetTime())) .. " с.")
        s:SetTextColor(unpack(C.green))
    else
        s:SetText(pages.recruit.cut and "Задовго для чату: кінець обрізано." or "Збір сам замовкає, коли рейд повний, і зупиняється за годину.")
        s:SetTextColor(unpack(pages.recruit.cut and C.red or C.mute))
    end
end

---------------------------------------------------------------------------------------------------
-- Вкладка "Зміна спеку"

local MSROWS, msOffset, msSpec = 12, 0, "Танк"

local function BuildSpecs()
    local p = Page("specs")
    Head(p, "ХТО НА ЩО РОЛИТЬ", 0, 0)
    local list = CreateFrame("Frame", nil, p)
    list:SetPoint("TOPLEFT", 0, -17)
    Size(list, 560, MSROWS * 32)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, d) msOffset = math.max(0, math.min(#R.db.msChanges - MSROWS, msOffset - d)); R:Changed() end)
    p.rows = {}
    for i = 1, MSROWS do
        local f = CreateFrame("Frame", nil, list)
        Size(f, 560, 30)
        f:SetPoint("TOPLEFT", 0, -(i - 1) * 32)
        Fill(f, "BACKGROUND", C.panel):SetAllPoints()
        f.name = Text(f, 13); f.name:SetPoint("LEFT", 10, 0)
        f.spec = Text(f, 13, C.brass); f.spec:SetPoint("LEFT", 250, 0)
        f.del = Button(f, 90, 22, "Прибрати", function() table.remove(R.db.msChanges, f.i); R:Changed() end)
        f.del:SetPoint("RIGHT", -4, 0)
        p.rows[i] = f
    end
    p.none = Text(p, 12, C.mute)
    p.none:SetPoint("TOPLEFT", 10, -30)
    p.none:SetWidth(520)
    p.none:SetText("Поки нікого. Попроси рейд написати, хто ролить не на свій спек, і запиши їх праворуч.")

    local X, w = 584, W - PAD * 2 - 584
    Head(p, "ЗАПИСАТИ", X, 0)
    p.name = Edit(p, w, 28, "ім'я гравця")
    p.name:SetPoint("TOPLEFT", X, -17)
    p.target = Button(p, w, 24, "Узяти ціль", function() if UnitIsPlayer("target") then p.name:SetText(R.Name(UnitName("target"))) else Print("Візьми гравця в ціль.") end end)
    p.target:SetPoint("TOPLEFT", X, -50)
    p.spec = {}
    for i, s in ipairs(R.MS) do
        local b = Button(p, (w - 12) / 3, 26, s, function() msSpec = s; R:Changed() end)
        b:SetPoint("TOPLEFT", X + ((i - 1) % 3) * ((w - 12) / 3 + 6), -84 - math.floor((i - 1) / 3) * 31)
        p.spec[s] = b
    end
    local function Add() if R:AddMS(p.name:GetText(), msSpec) then p.name:SetText(""); msOffset = math.max(0, #R.db.msChanges - MSROWS) end end
    p.name.enter = Add
    p.add = Button(p, w, 30, "Додати до списку", Add):Kind("gold")
    p.add:SetPoint("TOPLEFT", X, -150)
    Head(p, "РЕЙДУ", X, -200)
    p.ask = Button(p, w, 26, "Попросити написати спек", function() R.Say("Ролите не на свій спек? Напишіть мені в особисті, на який.", true) end)
    p.ask:SetPoint("TOPLEFT", X, -217)
    p.say = Button(p, w, 26, "Оголосити список", function() R:ReportMS() end)
    p.say:SetPoint("TOPLEFT", X, -248)
    p.wipe = Button(p, w, 26, "Очистити список", function() R.db.msChanges = {}; msOffset = 0; R:Changed() end):Kind("red")
    p.wipe:SetPoint("TOPLEFT", X, -279)
end

local function DrawSpecs()
    local p, t = pages.specs, R.db.msChanges
    msOffset = math.max(0, math.min(msOffset, #t - MSROWS))
    for i, f in ipairs(p.rows) do
        local e = t[i + msOffset]
        f.i = i + msOffset
        if e then
            f.name:SetText(e.name); f.spec:SetText(e.spec)
            local q = R.by[e.name]
            if q then f.name:SetTextColor(ClassColor(q.class)) else f.name:SetTextColor(unpack(C.text)) end
            f:Show()
        else f:Hide() end
    end
    if #t == 0 then p.none:Show() else p.none:Hide() end
    if R.msName then p.name:SetText(R.msName); R.msName = nil end
    for s, b in pairs(p.spec) do b:On(s == msSpec) end
    p.name:Draw()
    p.say:Use(#t > 0); p.wipe:Use(#t > 0)
end

---------------------------------------------------------------------------------------------------
-- Вкладка "Налаштування"

local function BuildSettings()
    local p = Page("settings")
    local s, w = R.db.settings, 420
    p.sw = {}
    local function Add(x, y, text, key, hint, set)
        local b = Switch(p, w, text, function() return s[key] end, set or function(v) s[key] = v end, hint)
        b:SetPoint("TOPLEFT", x, y)
        p.sw[#p.sw + 1] = b
    end
    Head(p, "АВТОПРИЙОМ", 0, 0)
    Add(0, -17, "Запрошувати за кодовим словом", "inviteEnabled", nil, function(v) R:SetInvite(v) end)
    p.phrase = Edit(p, w, 28, "кодове слово", function() return s.invitePhrase end, function(v) s.invitePhrase = R.Trim(v) end)
    p.phrase:SetPoint("TOPLEFT", 0, -46)
    p.note = Text(p, 11, C.mute)
    p.note:SetPoint("TOPLEFT", 0, -80)
    p.note:SetWidth(w)
    p.note:SetText("Для слова \"інвайт\" підходять і \"інв\", \"invite\", \"inv\", а в особистих ще й \"+\".")
    Add(0, -112, "Слухати чат гільдії", "listenGuild")
    Add(0, -138, "Слухати особисті повідомлення", "listenWhisper")
    Add(0, -164, "В особистих - лише члени гільдії", "onlyGuild")
    Add(0, -190, "Одразу перетворювати групу на рейд", "autoConvertRaid", "Лише поки ввімкнено автоприйом.")
    local X = W - PAD * 2 - w
    Head(p, "РЕЙД", X, 0)
    Add(X, -17, "Новачків - одразу в групу їхньої ролі", "autoArrange", "Працює, коли ти лідер рейду. Тих, хто вже стоїть, не чіпає.")
    Add(X, -43, "Ділитися ролями з іншими", "sync", "Ролі бачать усі, хто має цей аддон. Міняти їх можуть лише лідер і помічники.")
    Head(p, "ПОСТІЙНІ ПОМІЧНИКИ", X, -84)
    p.assist = Text(p, 12)
    p.assist:SetPoint("TOPLEFT", X, -102)
    p.assist:SetWidth(w)
    p.users = Text(p, 12, C.mute)
    p.users:SetPoint("BOTTOMLEFT")
    p.users:SetWidth(W - PAD * 2)
end

local function DrawSettings()
    local p = pages.settings
    for _, b in ipairs(p.sw) do b:Draw() end
    p.phrase:Draw()
    local a, u = {}, {}
    for name in pairs(R.db.autoAssist) do a[#a + 1] = name end
    for name in pairs(R.users) do u[#u + 1] = name end
    table.sort(a); table.sort(u)
    p.assist:SetText(#a > 0 and table.concat(a, ", ") or "|cff8f99adНікого. Обери гравця на вкладці \"Рейд\" і ввімкни \"Завжди помічник\".|r")
    p.users:SetText(#u > 0 and "Цей аддон мають: " .. table.concat(u, ", ") or "")
end

---------------------------------------------------------------------------------------------------
-- Вікно

R.ui = { C = C, W = W, PAD = PAD, Size = Size, Fill = Fill, Text = Text, Edge = Edge, Tip = Tip, Button = Button, Switch = Switch, Head = Head, Page = Page, Edit = Edit, ClassColor = ClassColor, extra = {} }

local TABS = { { "raid", "Рейд", DrawRaid, BuildRaid }, { "recruit", "Збір", DrawRecruit, BuildRecruit }, { "specs", "Зміна спеку", DrawSpecs, BuildSpecs }, { "settings", "Налаштування", DrawSettings, BuildSettings } }
R.ui.TABS = TABS -- WatchUI.lua додає свої вкладки

-- Розмір залежить від вкладки; лівий верхній кут лишається на місці.
local function Fit()
    local w, h = W, H
    if tab == "raid" then w, h = RAID_W, RAID_H + ((pages.raid.shown or USUAL) > COLS * 2 and GH + GAP or 0) end
    h = h + (R.ui.extra[tab] or 0)
    if math.abs(win:GetWidth() - w) < 1 and math.abs(win:GetHeight() - h) < 1 or win.moving then return end
    local left, top = win:GetLeft(), win:GetTop()
    Size(win, w, h)
    if left and top then
        win:ClearAllPoints()
        win:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left, top - UIParent:GetHeight())
    end
end

local function Create()
    win = CreateFrame("Frame", "RaidManagerPlusFrame", UIParent)
    Size(win, tab == "raid" and RAID_W or W, tab == "raid" and RAID_H or H)
    local at = R.db.window
    if at then win:SetPoint(at[1], UIParent, at[1], at[2], at[3]) else win:SetPoint("CENTER", 0, 20) end
    win:SetFrameStrata("HIGH")
    win:SetToplevel(true)
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self) self.moving = true; HideCovers(); self:StartMoving() end)
    win:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        self.moving = nil
        R:Changed()
        local point, _, _, x, y = self:GetPoint(1)
        R.db.window = { point, x, y }
    end)
    win:Hide()
    win:SetScript("OnHide", function() R.selected = nil; win.moving = nil; drag:Hide(); HideCovers(); PlaySound("igCharacterInfoClose") end)
    win:SetScript("OnShow", function() PlaySound("igCharacterInfoOpen") end)
    tinsert(UISpecialFrames, "RaidManagerPlusFrame")
    Fill(win, "BACKGROUND", C.ink, 0.97):SetAllPoints()
    Edge(win, C.brass, 0.7)
    win.title = Text(win, 18)
    win.title:SetPoint("TOPLEFT", PAD, -13)
    win.title:SetText("Рейд")
    win.sum = Text(win, 12, C.mute, "RIGHT")
    win.sum:SetPoint("TOPRIGHT", -50, -17)
    local x = Button(win, 26, 26, "x", function() win:Hide() end)
    x:SetPoint("TOPRIGHT", -PAD, -10)
    local line = Fill(win, "BORDER", C.brass, 0.5)
    line:SetPoint("TOPLEFT", 1, -76); line:SetPoint("TOPRIGHT", -1, -76); line:SetHeight(1)
    local left = PAD
    for _, t in ipairs(TABS) do
        local b = CreateFrame("Button", nil, win)
        b.label = Text(b, 13, C.mute, "CENTER")
        b.label:SetPoint("CENTER")
        b.label:SetText(t[2])
        Size(b, b.label:GetStringWidth() + 28, 30)
        b:SetPoint("TOPLEFT", left, -46)
        left = left + b:GetWidth()
        b.mark = Fill(b, "ARTWORK", C.brass)
        b.mark:SetPoint("BOTTOMLEFT"); b.mark:SetPoint("BOTTOMRIGHT"); b.mark:SetHeight(3)
        b.dot = Fill(b, "ARTWORK", C.green)
        Size(b.dot, 5, 5)
        b.dot:SetPoint("LEFT", b.label, "RIGHT", 4, 4)
        b.dot:Hide()
        b:SetScript("OnClick", function() PlaySound("igCharacterInfoTab"); R:Open(t[1], true) end)
        b:SetScript("OnEnter", function(self) self.label:SetTextColor(unpack(C.text)) end)
        b:SetScript("OnLeave", function(self) self.label:SetTextColor(unpack(tab == t[1] and C.text or C.mute)) end)
        tabs[t[1]] = b
        t[4]()
    end
    -- зона, смерті й афк подій не мають
    local tick = 0
    win:SetScript("OnUpdate", function(_, dt) tick = tick + dt; if tick > 2 then tick = 0; if not drag:IsShown() then R:Draw() end end end)
end

function R:Draw()
    if not win or not win:IsShown() then return end
    self:Roster()
    if self.selected and not self.by[self.selected] then self.selected = nil end
    local c = self:Count()
    win.sum:SetText(not R.InGroup() and "" or "|cffede8d9" .. c.total .. (R.InRaid() and "|r у рейді " or "|r у групі ") .. "   танки |cffede8d9" .. c.tanks .. "|r    хіли |cffede8d9" .. c.healers .. "|r    мілі |cffede8d9" .. c.melee ..
        "|r    рендж |cffede8d9" .. c.ranged .. "|r" .. (c.unknown > 0 and "    |cfff26657без ролі " .. c.unknown .. "|r" or ""))
    for _, t in ipairs(TABS) do
        local on, b = t[1] == tab, tabs[t[1]]
        if on then b.mark:Show(); pages[t[1]]:Show(); t[3]() else b.mark:Hide(); pages[t[1]]:Hide() end
        b.label:SetTextColor(unpack(on and C.text or C.mute))
    end
    Fit()
    PlaceCovers()
    if self.recruiting then tabs.recruit.dot:Show() else tabs.recruit.dot:Hide() end
    if self.handing then tabs.potions.dot:Show() else tabs.potions.dot:Hide() end
    if self.db.settings.inviteEnabled then tabs.settings.dot:Show() else tabs.settings.dot:Hide() end
end

-- Без keep та сама вкладка вдруге закриває вікно.
function R:Open(name, keep)
    if not win then Create() end
    if win:IsShown() and not keep and (not name or name == tab) then win:Hide() return end
    tab = name or tab
    win:Show()
    self:Draw()
end
