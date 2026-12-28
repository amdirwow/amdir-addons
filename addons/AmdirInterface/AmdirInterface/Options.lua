-- Amdir Interface: налаштування і перше знайомство.
local _, A = ...
local C = A.C
local WIDE = 484
local win, page, tabs, pages, dirty

-- Розділи ліворуч. Розгорнутий один: той, де відкрита сторінка, або той, на який клацнули.
local GROUPS = {
    { "Бій", { "combat", "units", "hp", "raid", "plates", "cast", "targetfx", "cooldowns", "meter", "tops" } },
    { "Панелі й карта", { "bars", "auras", "minimap", "buttons", "info" } },
    { "Чат", { "chat", "chatplus", "chatbar" } },
    { "Сумка й вікна", { "bags", "quests", "drag", "windows", "skins", "tooltip", "notices", "rolls", "fonts" } },
}
local heads, unfolded = {}, nil
local function GroupOf(id) for i, g in ipairs(GROUPS) do for _, m in ipairs(g[2]) do if m == id then return i end end end end
local function PlaceTabs()
    local y = -58
    local function Put(b, step) b:SetPoint("TOPLEFT", 18, y); b:Show(); y = y - step end
    for _, id in ipairs({ "main", "layout", "profiles" }) do Put(tabs[id], 24) end
    y = y - 10
    for i, g in ipairs(GROUPS) do
        local h, open = heads[i], unfolded == i
        h.sign:SetText(open and "-" or "+")
        h:On(not open and GroupOf(page) == i) -- згорнутий, але відкрита сторінка звідси
        Put(h, 27)
        for _, id in ipairs(g[2]) do if tabs[id] then if open then Put(tabs[id], 23) else tabs[id]:Hide() end end end
        if open then y = y - 6 end
    end
end

local function Window(name, w, h, title)
    local f = CreateFrame("Frame", name, UIParent)
    f:SetWidth(w); f:SetHeight(h)
    f:SetPoint("CENTER", 0, 40)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    A.Panel(f, 0.98)
    A.Shadow(f, 10)
    f:SetHitRectInsets(-10, -10, -10, -10) -- разом з тінню: інакше клік трохи повз край крутив камеру, а курсор стрибав у центр
    local t = A.Text(f, 22, C.brass, "LEFT", true)
    t:SetPoint("TOPLEFT", 18, -14)
    t:SetText(title)
    f:Hide()
    tinsert(UISpecialFrames, name)
    return f
end

local SCALES = { { 1, "Великий" }, { 0.85, "Середній" }, { 0.71, "Дрібний" } }
local function Scale() return GetCVar("useUiScale") == "1" and tonumber(GetCVar("uiScale")) or 1 end
local function SetScale(v)
    A.Safe("scale", function() SetCVar("useUiScale", "1"); SetCVar("uiScale", tostring(v)) end)
end
local function ScaleButtons(parent, x, y, w, after)
    local list = {}
    local function Draw() local now = Scale(); for i, b in ipairs(list) do b:On(math.abs(now - SCALES[i][1]) < 0.03) end end
    for i, s in ipairs(SCALES) do
        list[i] = A.Button(parent, w, 26, s[2], function() SetScale(s[1]); dirty = true; Draw(); A:DrawOptions(); if after then after() end end)
        list[i]:SetPoint("TOPLEFT", x + (i - 1) * (w + 6), y)
    end
    Draw()
    return list
end

local function Changed(o, m)
    if m.id == "raid" then A.RaidRedraw() end
    if o.reload then dirty = true; A:DrawOptions()
    elseif o.apply and A[o.apply] and m.running then A[o.apply](A) end
end
function A.OptionChanged(o, m) Changed(o, m) end

local function ModulePage(m)
    local p = CreateFrame("Frame", nil, win)
    p:SetPoint("TOPLEFT", 196, -54); p:SetPoint("BOTTOMRIGHT", -20, 50)
    local t = A.Text(p, 18, C.text, "LEFT", true)
    t:SetPoint("TOPLEFT")
    t:SetText(m.name)
    local note = A.Text(p, 12, C.mute)
    note:SetPoint("TOPLEFT", 0, -26)
    note:SetWidth(WIDE)
    note:SetText(m.rival and "У тебе вже працює окремий аддон " .. m.rival .. ". Поки його не вимкнеш, наше ввімкнути не можна." or m.tip)
    local on = A.Switch(p, WIDE, "Увімкнено", function() return A.db.on[m.id] and not m.rival end, function(v)
        if m.rival then A.Print("спершу вимкни " .. m.rival .. "."); A:DrawOptions(); return end
        A.db.on[m.id] = v; dirty = true; A:DrawOptions()
    end)
    on:SetPoint("TOPLEFT", 0, -64)
    local line = A.Fill(p, "BORDER", C.line)
    line:SetPoint("TOPLEFT", 0, -94); line:SetPoint("TOPRIGHT", 0, -94); line:SetHeight(A.Px())
    -- широкі поля на всю ширину, повзунки й перемикачі у дві колонки
    local top, half, db = -106, (WIDE - 24) / 2, A.db[m.id]
    if m.rival then
        A.Button(p, WIDE, 26, "Вимкнути " .. m.rival .. " і ввімкнути це", function() DisableAddOn(m.rival); A.db.on[m.id] = true; ReloadUI() end):Kind("gold"):SetPoint("TOPLEFT", 0, top)
        top = top - 40
    end
    for _, o in ipairs(m.options or {}) do
        if o.type == "choice" or o.type == "text" then
            local get, set = function() return db[o.key] end, function(v) if v ~= db[o.key] then db[o.key] = v; Changed(o, m) end end
            local f = o.type == "choice" and A.Choice(p, WIDE, o.text, o.list, get, set, o.tip) or A.Input(p, WIDE, o.text, get, set, o.tip)
            f:SetPoint("TOPLEFT", 0, top)
            top = top - 52
        end
    end
    local y = { top, top }
    for _, kind in ipairs({ "slider", "switch" }) do for _, o in ipairs(m.options or {}) do if o.type == kind then
        local get, set = function() return db[o.key] end, function(v) db[o.key] = v; Changed(o, m) end
        local f
        if kind == "slider" then f = A.Slider(p, half, o.text, o.min, o.max, o.step, get, set, o.tip)
        else f = A.Switch(p, half, o.text, get, set, o.tip); f.label:SetWidth(half - 42); f.label:SetFont(A.TEXT, 12) end
        local c = y[1] >= y[2] and 1 or 2
        f:SetPoint("TOPLEFT", (c - 1) * (half + 24), y[c])
        y[c] = y[c] - (kind == "slider" and 48 or 32)
    end end end
    if m.Page then m.Page(p, math.min(y[1], y[2]) - 10, WIDE, function() Changed({ reload = true }, m) end) end
    return p
end

local function MainPage()
    local p = CreateFrame("Frame", nil, win)
    p:SetPoint("TOPLEFT", 196, -54); p:SetPoint("BOTTOMRIGHT", -20, 50)
    local t = A.Text(p, 18, C.text, "LEFT", true)
    t:SetPoint("TOPLEFT")
    t:SetText("Загальне")
    local function Note(y, text)
        local n = A.Text(p, 12, C.mute)
        n:SetPoint("TOPLEFT", 0, y); n:SetWidth(WIDE); n:SetText(text)
    end
    Note(-30, "Масштаб усієї гри")
    ScaleButtons(p, 0, -50, 156)
    Note(-96, "Розставити елементи: кожен можна перетягнути мишкою")
    A.Button(p, 239, 26, "Рухати елементи", function() win:Hide(); A:Unlock(true) end):SetPoint("TOPLEFT", 0, -116)
    A.Button(p, 239, 26, "Усе на місця", A.ResetPlaces):SetPoint("TOPLEFT", 245, -116)
    A.Button(p, 239, 26, "Профілі персонажів", function() A:OpenPage("profiles") end, "Профілі", "Окремі налаштування для персонажа або взяті з іншого."):SetPoint("TOPLEFT", 0, -164)
    A.Button(p, 239, 26, "Скинути все", function() StaticPopup_Show("AMDIRINTERFACE_RESET") end, "Скинути все", "Повертає налаштування й місця, як після встановлення."):SetPoint("TOPLEFT", 0, -206)
    Note(-252, "Команди: /ai - це вікно, /ai рухати - перетягування, /kb або Ctrl+K - призначення клавіш наведенням.")
    return p
end

local function ProfilesPage()
    local p = CreateFrame("Frame", nil, win)
    p:SetPoint("TOPLEFT", 196, -54); p:SetPoint("BOTTOMRIGHT", -20, 50)
    local t = A.Text(p, 18, C.text, "LEFT", true)
    t:SetPoint("TOPLEFT")
    t:SetText("Профілі")
    A.ProfilePage(p, WIDE)
    return p
end

local function LayoutPage()
    local p = CreateFrame("Frame", nil, win)
    p:SetPoint("TOPLEFT", 196, -54); p:SetPoint("BOTTOMRIGHT", -20, 50)
    local t = A.Text(p, 18, C.text, "LEFT", true)
    t:SetPoint("TOPLEFT")
    t:SetText("Розставлення")
    -- вільне місце під мініатюрою
    A.Button(p, (WIDE - 6) / 2, 26, "Рухати мишкою", function() win:Hide(); A:Unlock(true) end, "Рухати мишкою", "Кожну панель, рамку, чат чи карту можна перетягнути будь-куди."):Kind("gold"):SetPoint("BOTTOMLEFT", 0, 0)
    A.Button(p, (WIDE - 6) / 2, 26, "Усе на місця", function() A.ResetPlaces(); if pages.layout then pages.layout.redraw() end end):SetPoint("BOTTOMRIGHT", 0, 0)
    A.TrialChanged = function() if pages.layout and pages.layout.redraw and win:IsShown() then pages.layout.redraw() end end
    p.redraw = A.LayoutControls(p, -34, WIDE, function() dirty = true; A:DrawOptions() end)
    return p
end

StaticPopupDialogs["AMDIRINTERFACE_RESET"] = {
    text = "Скинути налаштування цього профілю Amdir Interface і перезавантажити інтерфейс?", button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1, OnAccept = function() A:Reset() end,
}

function A:DrawOptions()
    if not win then return end
    for id, b in pairs(tabs) do b:On(id == page) end
    PlaceTabs()
    for id, p in pairs(pages) do if id == page then p:Show() else p:Hide() end end
    if dirty then win.reload:Show(); win.note:Show() else win.reload:Hide(); win.note:Hide() end
end

function A:OpenPage(id)
    if not win then self:ToggleOptions() end
    page, unfolded = id, GroupOf(id)
    if id == "bars" and pages.bars then pages.bars:Hide(); pages.bars = nil end -- кількість панелей могла змінитися
    if not pages[id] then pages[id] = id == "main" and MainPage() or id == "layout" and LayoutPage() or id == "profiles" and ProfilesPage() or ModulePage(A.modules[id]) end
    if pages[id].redraw then pages[id].redraw() end
    self:DrawOptions()
end

local function Create()
    win = Window("AmdirInterfaceOptions", 700, 600, "Amdir Interface")
    local ver = A.Text(win, 11, C.mute)
    ver:SetPoint("TOPLEFT", 198, -24)
    ver:SetText(A.version)
    A.Button(win, 24, 24, "x", function() win:Hide() end):SetPoint("TOPRIGHT", -10, -10)
    local side = A.Fill(win, "BORDER", C.panel)
    side:SetPoint("TOPLEFT", 12, -52); side:SetPoint("BOTTOMLEFT", 12, 12); side:SetWidth(166)
    tabs, pages, page = {}, {}, "main"
    local function Tab(id, name, off, deep)
        local b = A.Button(win, 154, 22, (off and "|cff6f7889" or "") .. name, function() A:OpenPage(id) end):Kind("tab")
        b.label:SetJustifyH("LEFT"); b.label:SetPoint("LEFT", deep and 22 or 10, 0)
        tabs[id] = b
    end
    Tab("main", "Загальне")
    Tab("layout", "Розставлення")
    Tab("profiles", "Профілі")
    for _, m in ipairs(A.order) do
        if not GroupOf(m.id) then tinsert(GROUPS[#GROUPS][2], m.id) end
        Tab(m.id, m.name, not A.db.on[m.id] or m.rival, true)
    end
    for i, g in ipairs(GROUPS) do
        local h = A.Button(win, 154, 24, g[1], function() unfolded = unfolded ~= i and i or nil; PlaceTabs() end):Kind("tab")
        h.label:SetFont(A.TITLE, 14); h.label:SetHeight(16)
        h.label:SetJustifyH("LEFT"); h.label:SetPoint("LEFT", 10, 0)
        h.sign = A.Text(h, 15, C.brass, "RIGHT"); h.sign:SetPoint("RIGHT", -8, 0)
        heads[i] = h
    end
    win.reload = A.Button(win, 170, 28, "Перезавантажити", function() ReloadUI() end):Kind("gold")
    win.reload:SetPoint("BOTTOMRIGHT", -20, 16)
    win.note = A.Text(win, 12, C.mute)
    win.note:SetPoint("BOTTOMLEFT", 196, 23)
    win.note:SetText("Зміни почнуть діяти після цього")
    A:OpenPage("main")
end

function A:ToggleOptions()
    if self.off then self.Print("спершу вимкни " .. self.off .. ".") return end
    if not win then Create() end
    if win:IsShown() then win:Hide() return end
    if self.stale then -- розміри мінялися мишкою: сторінки намалюємо наново
        self.stale = nil
        for id, p in pairs(pages) do p:Hide(); pages[id] = nil end
    end
    self:OpenPage(page)
    win:Show()
end

---------------------------------------------------------------------------------------------------
-- Перший вхід

function A:Welcome()
    if InCombatLockdown() or StaticPopup1:IsShown() or CinematicFrame:IsShown() then A.After("welcome", 5, function() A:Welcome() end) return end
    local f = Window("AmdirInterfaceWelcome", 520, 640, "Amdir Interface")
    f:ClearAllPoints(); f:SetPoint("CENTER")
    local p = CreateFrame("Frame", nil, f)
    p:SetPoint("TOPLEFT", 18, -48); p:SetPoint("BOTTOMRIGHT", -18, 56)
    local n = A.Text(p, 13, C.text)
    n:SetPoint("TOPLEFT"); n:SetWidth(WIDE)
    n:SetText("Заклинання, клавіші й макроси лишились на своїх місцях. Склади екран, як тобі зручно. Усе можна змінити будь-коли: команда /ai або кнопка AI внизу.")
    local draw
    ScaleButtons(p, 0, -48, 156, function() if draw then draw() end end)
    draw = A.LayoutControls(p, -90, WIDE, function() end, true)
    A.Button(f, 239, 30, "Готово", function() A.db.welcomed = true; ReloadUI() end):Kind("gold"):SetPoint("BOTTOMLEFT", 18, 14)
    A.Button(f, 239, 30, "Повернути звичайний інтерфейс", function() DisableAddOn("AmdirInterface"); ReloadUI() end, "Вимкнути Amdir Interface", "Увімкнути знову можна в меню Esc, Аддони."):SetPoint("BOTTOMRIGHT", -18, 14)
    f:SetScript("OnHide", function() A.db.welcomed = true end)
    f:Show()
end

SLASH_AMDIRINTERFACE1, SLASH_AMDIRINTERFACE2 = "/ai", "/amdirinterface"
SlashCmdList["AMDIRINTERFACE"] = function(text)
    text = A.Lower(text or "")
    if text:find("назад", 1, true) or text == "undo" then
        A.Unstash()
        if pages.layout then pages.layout.redraw() end
    elseif text:find("рух", 1, true) or text:find("редаг", 1, true) or text == "move" then A:Unlock() elseif text:find("клав", 1, true) or text == "keys" then A:Keys(true) else A:ToggleOptions() end
end
SLASH_AMDIRINTERFACEKEYS1 = "/kb"
SlashCmdList["AMDIRINTERFACEKEYS"] = function() A:Keys(true) end
