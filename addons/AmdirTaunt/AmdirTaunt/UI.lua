-- Amdir Taunt: вікно налаштувань.
local _, T = ...
local C, Fill, Text, Edge = T.C, T.Fill, T.Text, T.Edge
local win, rows, parts = nil, {}, {}

local function Tip(f, title, text)
    GameTooltip:SetOwner(f, "ANCHOR_TOP")
    GameTooltip:SetText(title, 1, 1, 1, 1, true)
    if text then GameTooltip:AddLine(text, 0.75, 0.78, 0.84, true) end
    GameTooltip:Show()
end
local function Button(parent, w, h, text, click, tip, tip2)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(w); b:SetHeight(h)
    b.bg = Fill(b); b.bg:SetAllPoints()
    Edge(b)
    b.label = Text(b, 12, C.text, "CENTER")
    b.label:SetPoint("LEFT", 4, 0); b.label:SetPoint("RIGHT", -4, 0); b.label:SetHeight(14)
    b.label:SetText(text or "")
    function b:Paint()
        if self.on then self.bg:SetTexture(0.26, 0.21, 0.11); self:SetEdge(C.brass); self.label:SetTextColor(1, 0.86, 0.52)
        else local m = self.over and 1.5 or 1; self.bg:SetTexture(C.raised[1] * m, C.raised[2] * m, C.raised[3] * m); self:SetEdge(self.over and C.brass or C.line); self.label:SetTextColor(unpack(C.text)) end
    end
    function b:On(on) self.on = on and true or nil; self:Paint() end
    b:SetScript("OnEnter", function(self) self.over = true; self:Paint(); if tip then Tip(self, tip, tip2) end end)
    b:SetScript("OnLeave", function(self) self.over = nil; self:Paint(); GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self, button) PlaySound("igMainMenuOptionCheckBoxOn"); if click then click(self, button) end end)
    b:Paint()
    return b
end
local function Slider(parent, w, text, min, max, get, set)
    local f = CreateFrame("Frame", nil, parent)
    f:SetWidth(w); f:SetHeight(38)
    local l, v = Text(f, 12), Text(f, 12, C.brass, "RIGHT")
    l:SetPoint("TOPLEFT"); l:SetText(text); v:SetPoint("TOPRIGHT")
    local s = CreateFrame("Slider", nil, f)
    s:SetPoint("BOTTOMLEFT", 0, 2); s:SetPoint("BOTTOMRIGHT", 0, 2); s:SetHeight(16)
    s:SetOrientation("HORIZONTAL")
    local line = Fill(s, "BACKGROUND", C.raised); line:SetPoint("LEFT"); line:SetPoint("RIGHT"); line:SetHeight(4)
    s:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
    local t = s:GetThumbTexture(); t:SetVertexColor(unpack(C.brass)); t:SetWidth(8); t:SetHeight(14)
    s:SetMinMaxValues(min, max); s:SetValueStep(1); s:SetValue(get()); v:SetText(get())
    s:SetScript("OnValueChanged", function(_, x) x = math.floor(x + 0.5); if x ~= get() then set(x); v:SetText(x); T.Refresh() end end)
    return f
end

-- Спіймати клавішу чи клік
local catch
local ESC = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, UNKNOWN = true }
local BUTTONS = { LeftButton = "BUTTON1", RightButton = "BUTTON2", MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }
local function Catch(done)
    if not catch then
        catch = CreateFrame("Frame", nil, win)
        catch:SetAllPoints(); catch:SetFrameLevel(win:GetFrameLevel() + 20)
        catch:EnableMouse(true); catch:EnableMouseWheel(true)
        Fill(catch, "BACKGROUND", C.ink, 0.94):SetAllPoints()
        local t = Text(catch, 15, C.brass, "CENTER"); t:SetPoint("CENTER", 0, 10); t:SetText("Натисни клавішу, кнопку миші або покрути коліщатко")
        local s = Text(catch, 12, C.mute, "CENTER"); s:SetPoint("CENTER", 0, -14); s:SetText("Можна з Shift, Ctrl чи Alt. Esc - скасувати")
        local function Take(key)
            if ESC[key] then return end
            catch:Hide()
            if key == "ESCAPE" then return end
            catch.done((IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key)
        end
        catch:SetScript("OnKeyDown", function(_, key) Take(key) end)
        catch:SetScript("OnMouseDown", function(_, b) if BUTTONS[b] then Take(BUTTONS[b]) end end)
        catch:SetScript("OnMouseWheel", function(_, d) Take(d > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN") end)
        catch:SetScript("OnShow", function() catch:EnableKeyboard(true) end)
        catch:SetScript("OnHide", function() catch:EnableKeyboard(false) end)
    end
    catch.done = done
    catch:Hide(); catch:Show()
end

local Draw
-- Заклинання: перетягнути з книги або вибрати з запропонованих
local function Take(b)
    local kind, slot, book = GetCursorInfo()
    if kind ~= "spell" then return end
    local name = GetSpellName(slot, book)
    ClearCursor()
    if name then b.spell = name; Draw(); T.Refresh() end
    return true
end
local function Next(b)
    local list, at = {}, 0
    for _, id in ipairs(T.SPELLS[T.CLASS] or {}) do local n = GetSpellInfo(id); if T.Known(n) then list[#list + 1] = n; if n == b.spell then at = #list end end end
    if #list > 0 then b.spell = list[at % #list + 1]; Draw(); T.Refresh() end
end

local function Row(i)
    local r = CreateFrame("Frame", nil, win)
    r:SetWidth(452); r:SetHeight(28)
    r:SetPoint("TOPLEFT", 14, -66 - (i - 1) * 32)
    local s = Button(r, 236, 28, "", function() local b = T.char.binds[i]; if not Take(b) then Next(b) end end, "Заклинання", "Клік перебирає провокації класу. Інше заклинання перетягни сюди з книги.")
    s:SetPoint("LEFT")
    s:SetScript("OnReceiveDrag", function() Take(T.char.binds[i]) end)
    s.label:SetJustifyH("LEFT"); s.label:SetPoint("LEFT", 34, 0)
    s.pic = s:CreateTexture(nil, "ARTWORK"); s.pic:SetWidth(24); s.pic:SetHeight(24); s.pic:SetPoint("LEFT", 2, 0); s.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.spell = s
    r.key = Button(r, 176, 28, "", function() Catch(function(key)
        for _, b in ipairs(T.char.binds) do if b.key == key then b.key = nil end end
        T.char.binds[i].key = key; Draw(); T.Refresh()
    end) end, "Клавіша", "Діє, коли мишка над гравцем.")
    r.key:SetPoint("LEFT", s, "RIGHT", 6, 0)
    r.del = Button(r, 28, 28, "x", function() table.remove(T.char.binds, i); Draw(); T.Refresh() end)
    r.del:SetPoint("LEFT", r.key, "RIGHT", 6, 0)
    return r
end

local MOST = 8
function Draw()
    T.char.binds = T.char.binds or {}
    local n = #T.char.binds
    for i = 1, MOST do
        local b = T.char.binds[i]
        if b then
            rows[i] = rows[i] or Row(i)
            local r = rows[i]
            r.spell.label:SetText(b.spell or "Перетягни заклинання з книги")
            r.spell.pic:SetTexture(b.spell and GetSpellTexture(b.spell) or "Interface\\Icons\\INV_Misc_QuestionMark")
            r.key.label:SetText(T.KeyName(b.key))
            r:Show()
        elseif rows[i] then rows[i]:Hide() end
    end
    if n < MOST then win.add:Show() else win.add:Hide() end
    win.add:SetPoint("TOPLEFT", 14, -66 - n * 32)
    win.low:SetPoint("TOPLEFT", 14, -66 - math.min(MOST, n + 1) * 32 - 8)
    win:SetHeight(66 + math.min(MOST, n + 1) * 32 + 8 + 218)
    for _, f in ipairs(parts) do f() end
end

local WHERE = {
    { "auto", "Сам вибере", "Є рамки рейду - працює на них, немає - дрібною сіткою." },
    { "frames", "На рамках", "Світяться самі рамки рейду. Місця не займає зовсім." },
    { "grid", "Сіткою", "Окремі клітинки. Їх видно лише там, де є кого перехоплювати." },
    { "both", "І там, і там", "Рамки й сітка разом." },
}
local function Build()
    win = CreateFrame("Frame", "AmdirTauntWindow", UIParent)
    win:SetWidth(480); win:SetPoint("CENTER", 0, 60)
    win:SetFrameStrata("HIGH"); win:SetToplevel(true)
    win:EnableMouse(true); win:SetMovable(true); win:SetClampedToScreen(true); win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving); win:SetScript("OnDragStop", win.StopMovingOrSizing)
    Fill(win, "BACKGROUND", C.ink, 0.97):SetAllPoints(); Edge(win)
    tinsert(UISpecialFrames, "AmdirTauntWindow")
    local t = Text(win, 16, C.brass); t:SetPoint("TOPLEFT", 14, -12); t:SetText("Перехоплення агро")
    local s = Text(win, 12, C.mute); s:SetPoint("TOPLEFT", 14, -40); s:SetText("Наведи на гравця, що світиться, і натисни:")
    Button(win, 22, 22, "x", function() win:Hide() end):SetPoint("TOPRIGHT", -8, -8)
    win.add = Button(win, 236, 26, "+ заклинання", function() table.insert(T.char.binds, {}); Draw() end)
    local low = CreateFrame("Frame", nil, win)
    low:SetWidth(452); low:SetHeight(250)
    win.low = low
    local note = Text(low, 11, C.mute); note:SetPoint("TOPLEFT"); note:SetWidth(452)
    note:SetText("На рамках рейду звичайні ліва й права кнопки лишаються за вибором цілі та меню, там працюють решта.")
    local wt = Text(low, 13); wt:SetPoint("TOPLEFT", 0, -34); wt:SetText("Де показувати")
    for i, v in ipairs(WHERE) do
        local b = Button(low, 108, 24, v[2], function() T.db.where = v[1]; Draw(); T.Refresh() end, v[2], v[3])
        b:SetPoint("TOPLEFT", (i - 1) * 114, -54)
        parts[#parts + 1] = function() b:On(T.db.where == v[1]) end
    end
    local function Switch(x, y, text, key, tip)
        local b = Button(low, 222, 24, text, function() T.db[key] = not T.db[key]; Draw() end, text, tip)
        b:SetPoint("TOPLEFT", x, y)
        parts[#parts + 1] = function() b:On(T.db[key]) end
    end
    Switch(0, -88, "Бос на іншому танку", "boss", "Синя рамка й заряди дебафу на тому танку: видно, коли час мінятись.")
    Switch(230, -88, "Звук, коли зірвали", "sound")
    Slider(low, 140, "Іконка на рамці", 10, 32, function() return T.db.icon end, function(v) T.db.icon = v end):SetPoint("TOPLEFT", 0, -124)
    Slider(low, 140, "Клітинка сітки", 18, 48, function() return T.db.size end, function(v) T.db.size = v end):SetPoint("TOPLEFT", 156, -124)
    Slider(low, 140, "Стовпців у сітці", 1, 10, function() return T.db.cols end, function(v) T.db.cols = v end):SetPoint("TOPLEFT", 312, -124)
    local m = Button(low, 222, 26, "Приклад і рухати сітку", function()
        if InCombatLockdown() then return end
        T.moving = not T.moving or nil
        T.Apply(); T.Example(T.moving); Draw()
    end, "Приклад", "Показує вигляд і дає перетягнути сітку.")
    m:SetPoint("TOPLEFT", 0, -178)
    parts[#parts + 1] = function() m:On(T.moving) end
    Button(low, 222, 26, "Типові клавіші", function() T.char.binds = nil; T.Binds(); Draw(); T.Refresh() end):SetPoint("TOPLEFT", 230, -178)
    win:SetScript("OnHide", function() if T.moving and not InCombatLockdown() then T.moving = nil; T.Example(); T.Apply() end end)
end

function T.Toggle()
    if win and win:IsShown() then win:Hide() return end
    T.Binds()
    if not win then Build() end
    Draw(); win:Show()
end
SLASH_AMDIRTAUNT1, SLASH_AMDIRTAUNT2 = "/at", "/amdirtaunt"
SlashCmdList.AMDIRTAUNT = T.Toggle
