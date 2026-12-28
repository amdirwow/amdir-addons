-- Amdir Interface: кнопка, перемикач, повзунок.
local _, A = ...
local C, Fill, Text, Edge, Tip = A.C, A.Fill, A.Text, A.Edge, A.Tip

-- kind: gold - головна дія, plain - решта, tab - пункт списку; on - обрано.
function A.Button(parent, w, h, text, click, tip, tip2)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(w); b:SetHeight(h)
    b.bg = Fill(b)
    b.bg:SetAllPoints()
    Edge(b)
    b.label = Text(b, 12, C.text, "CENTER")
    b.label:SetPoint("LEFT", 4, 0)
    b.label:SetPoint("RIGHT", -4, 0)
    b.label:SetHeight(14)
    b.label:SetText(text or "")
    b.kind = "plain"
    function b:Paint()
        local hot, dead = self.over and self:IsEnabled() == 1, self:IsEnabled() ~= 1
        local m = hot and 1.5 or 1
        if self.kind == "tab" then
            if self.on then self.bg:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.16) else self.bg:SetTexture(1, 1, 1, hot and 0.05 or 0) end
            self:SetEdge(C.line, 0)
            self.label:SetTextColor(unpack(self.on and { 1, 0.86, 0.52 } or dead and C.mute or C.text))
        elseif dead then
            self.bg:SetTexture(unpack(C.panel)); self:SetEdge(C.line, 0.6); self.label:SetTextColor(unpack(C.mute))
        elseif self.kind == "gold" then
            m = hot and 1.12 or 1
            self.bg:SetTexture(C.brass[1] * m, C.brass[2] * m, C.brass[3] * m); self:SetEdge(C.brass); self.label:SetTextColor(0.08, 0.06, 0.02)
        elseif self.on then
            self.bg:SetTexture(0.26, 0.21, 0.11); self:SetEdge(C.brass); self.label:SetTextColor(1, 0.86, 0.52)
        else
            self.bg:SetTexture(C.raised[1] * m, C.raised[2] * m, C.raised[3] * m); self:SetEdge(hot and C.brass or C.line); self.label:SetTextColor(unpack(C.text))
        end
        self.label:SetShadowColor(0, 0, 0, self.kind == "gold" and not dead and 0 or 0.8)
    end
    function b:On(on) self.on = on and true or nil; self:Paint() end
    function b:Use(ok) if ok then self:Enable() else self:Disable() end; self:Paint() end
    function b:Kind(k) self.kind = k; self:Paint(); return self end
    b:SetScript("OnEnter", function(self) self.over = true; self:Paint(); if tip then Tip(self, tip, tip2) end end)
    b:SetScript("OnLeave", function(self) self.over = nil; self:Paint(); GameTooltip:Hide() end)
    b:SetScript("OnHide", function(self) self.over = nil; self:Paint() end)
    b:SetScript("OnClick", function(self, button) PlaySound("igMainMenuOptionCheckBoxOn"); if click then click(self, button) end end)
    b:Paint()
    return b
end

-- Написи на ігрових кнопках: один розмір і колір замість різнобою жовтих шрифтів гри.
function A.ButtonFonts()
    if A.FontPlain then return end
    for key, c in pairs({ FontPlain = C.text, FontMute = C.mute, FontOn = { 1, 0.86, 0.52 } }) do
        local f = CreateFont("AmdirInterface" .. key)
        f:SetFont(A.TEXT, 12); f:SetTextColor(unpack(c)); f:SetShadowColor(0, 0, 0, 0.8); f:SetShadowOffset(1, -1)
        A[key] = f
    end
end
function A.ButtonFont(b)
    A.ButtonFonts()
    b:SetNormalFontObject(A.FontPlain); b:SetHighlightFontObject(A.FontPlain); b:SetDisabledFontObject(A.FontMute)
end

function A.Switch(parent, w, text, get, set, hint)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(w); b:SetHeight(26)
    b.label = Text(b, 13, C.text)
    b.label:SetPoint("LEFT")
    b.label:SetText(text)
    b.box = CreateFrame("Frame", nil, b)
    b.box:SetWidth(34); b.box:SetHeight(18)
    b.box:SetPoint("RIGHT")
    b.bg = Fill(b.box)
    b.bg:SetAllPoints()
    Edge(b.box)
    b.knob = Fill(b.box, "ARTWORK", C.text)
    b.knob:SetWidth(12); b.knob:SetHeight(12)
    function b:Draw()
        local on = get()
        self.knob:ClearAllPoints()
        self.knob:SetPoint(on and "RIGHT" or "LEFT", on and -3 or 3, 0)
        if on then self.bg:SetTexture(0.20, 0.42, 0.20); self.knob:SetTexture(unpack(C.green)) else self.bg:SetTexture(unpack(C.ink)); self.knob:SetTexture(unpack(C.mute)) end
    end
    b:SetScript("OnClick", function(self) PlaySound("igMainMenuOptionCheckBoxOn"); set(not get()); self:Draw() end)
    b:SetScript("OnEnter", function(self) self.box:SetEdge(C.brass); if hint then Tip(self, text, hint) end end)
    b:SetScript("OnLeave", function(self) self.box:SetEdge(C.line); GameTooltip:Hide() end)
    b:Draw()
    return b
end

function A.Slider(parent, w, text, min, max, step, get, set, hint, show)
    local f = CreateFrame("Frame", nil, parent)
    f:SetWidth(w); f:SetHeight(40)
    local label = Text(f, 13, C.text)
    label:SetPoint("TOPLEFT")
    label:SetText(text)
    local value = Text(f, 13, C.brass, "RIGHT")
    value:SetPoint("TOPRIGHT")
    local s = CreateFrame("Slider", nil, f)
    s:SetPoint("BOTTOMLEFT", 0, 3); s:SetPoint("BOTTOMRIGHT", 0, 3)
    s:SetHeight(16)
    s:SetOrientation("HORIZONTAL")
    local line = Fill(s, "BACKGROUND", C.raised)
    line:SetPoint("LEFT"); line:SetPoint("RIGHT"); line:SetHeight(4)
    s:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
    local thumb = s:GetThumbTexture()
    thumb:SetVertexColor(unpack(C.brass))
    thumb:SetWidth(8); thumb:SetHeight(14)
    local done = Fill(s, "BORDER", C.brass, 0.7)
    done:SetPoint("LEFT"); done:SetPoint("RIGHT", thumb, "LEFT"); done:SetHeight(4)
    s:SetMinMaxValues(min, max)
    s:SetValueStep(step)
    s:EnableMouse(true)
    local function Put(v) value:SetText(show and show(v) or tostring(v)) end
    s:SetValue(get())
    Put(get())
    local quiet
    function f:Draw() quiet = true; s:SetValue(get()); quiet = nil; Put(get()) end
    s:SetScript("OnValueChanged", function(_, v)
        if quiet then return end
        v = math.floor(v / step + 0.5) * step
        if step < 1 then v = tonumber(("%.2f"):format(v)) end
        if v ~= get() then set(v) end
        Put(get())
    end)
    s:SetScript("OnEnter", function(self) if hint then Tip(self, text, hint) end end)
    s:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return f
end

-- Вибір з кількох: підпис зверху, кнопки в ряд.
function A.Choice(parent, w, text, list, get, set, hint)
    local f, all = CreateFrame("Frame", nil, parent), {}
    f:SetWidth(w); f:SetHeight(44)
    local label = Text(f, 13, C.text)
    label:SetPoint("TOPLEFT")
    label:SetText(text)
    local bw = (w - (#list - 1) * 6) / #list
    local function Draw() for i, b in ipairs(all) do b:On(get() == list[i][1]) end end
    for i, v in ipairs(list) do
        all[i] = A.Button(f, bw, 22, v[2], function() set(v[1]); Draw() end, hint and text, hint)
        all[i]:SetPoint("TOPLEFT", (i - 1) * (bw + 6), -18)
    end
    Draw()
    return f
end

-- Поле для слів. Полю введення в цьому клієнті потрібне унікальне ім'я.
local fields = 0
function A.Input(parent, w, text, get, set, hint)
    fields = fields + 1
    local f = CreateFrame("Frame", nil, parent)
    f:SetWidth(w); f:SetHeight(44)
    local label = Text(f, 13, C.text)
    label:SetPoint("TOPLEFT")
    label:SetText(text)
    local e = CreateFrame("EditBox", "AmdirInterfaceField" .. fields, f)
    e:SetPoint("TOPLEFT", 0, -18); e:SetPoint("TOPRIGHT", 0, -18)
    e:SetHeight(22)
    Fill(e, "BACKGROUND", C.black, 0.5):SetAllPoints()
    Edge(e)
    e:SetFont(A.TEXT, 12)
    e:SetTextColor(unpack(C.text))
    e:SetTextInsets(8, 8, 0, 0)
    e:SetAutoFocus(false)
    e:SetMaxLetters(200)
    e:SetText(get() or "")
    e:SetScript("OnEditFocusGained", function(self) self:SetEdge(C.brass) end)
    e:SetScript("OnEditFocusLost", function(self) self:SetEdge(C.line); set(self:GetText()) end)
    e:SetScript("OnEscapePressed", function(self) self:SetText(get() or ""); self:ClearFocus() end)
    e:SetScript("OnEnterPressed", e.ClearFocus)
    e:SetScript("OnEnter", function(self) if hint then Tip(self, text, hint) end end)
    e:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return f
end

-- Меню над кнопкою, а під верхнім краєм екрана - під нею: інакше воно лягло б на саму кнопку.
function A.Over(menu, owner, gap)
    local k = owner:GetEffectiveScale() / menu:GetEffectiveScale()
    local top, bottom = (owner:GetTop() or 0) * k, (owner:GetBottom() or 0) * k
    local high = UIParent:GetHeight() * UIParent:GetEffectiveScale() / menu:GetEffectiveScale()
    menu:ClearAllPoints()
    if top + gap + menu:GetHeight() > high and bottom > menu:GetHeight() + gap then menu:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -gap)
    else menu:SetPoint("BOTTOMLEFT", owner, "TOPLEFT", 0, gap) end
end

-- Маленьке меню під правою кнопкою: items = { { "назва", дія }, ... }
local menu
function A.Menu(owner, title, items)
    if not menu then
        menu = CreateFrame("Frame", "AmdirInterfaceMenu", UIParent)
        menu:SetFrameStrata("FULLSCREEN_DIALOG")
        menu:SetClampedToScreen(true)
        menu:EnableMouse(true)
        A.Panel(menu, 0.97)
        menu.title = Text(menu, 12, C.brass)
        menu.title:SetPoint("TOPLEFT", 10, -8)
        menu.rows = {}
        menu:SetScript("OnUpdate", function(self, dt)
            if MouseIsOver(self) or MouseIsOver(self.owner) then self.idle = 0 else self.idle = self.idle + dt end
            if self.idle > 1.2 then self:Hide() end
        end)
        tinsert(UISpecialFrames, "AmdirInterfaceMenu")
    end
    menu.owner, menu.idle = owner, 0
    GameTooltip:Hide()
    menu.title:SetText(title)
    for i, item in ipairs(items) do
        local b = menu.rows[i] or A.Button(menu, 180, 22, ""):Kind("tab")
        menu.rows[i] = b
        b.label:SetJustifyH("LEFT"); b.label:SetPoint("LEFT", 8, 0)
        b.label:SetText(item[1])
        b:SetPoint("TOPLEFT", 4, -4 - i * 22)
        b:SetScript("OnClick", function() menu:Hide(); item[2]() end)
        b:Show()
    end
    for i = #items + 1, #menu.rows do menu.rows[i]:Hide() end
    menu:SetWidth(188); menu:SetHeight(30 + #items * 22)
    A.Over(menu, owner, 6)
    menu:Show()
end
