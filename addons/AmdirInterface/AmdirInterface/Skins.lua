-- Amdir Interface: вікна інших аддонів сервера в нашому вигляді. Самі аддони не чіпаємо, лише перемальовуємо їхні рамки й кнопки.
local _, A = ...
local C = A.C

-- Темне полотно з тонкою лінією просто на вікні f, краї рахуються від anchor.
function A.Sheet(f, anchor, l, t, r, b, color, alpha)
    local line = f:CreateTexture(nil, "BACKGROUND")
    line:SetTexture(C.line[1], C.line[2], C.line[3], 1)
    line:SetPoint("TOPLEFT", anchor, l - 1, t + 1); line:SetPoint("BOTTOMRIGHT", anchor, r + 1, b - 1)
    local fill = f:CreateTexture(nil, "BORDER")
    fill:SetTexture(color[1], color[2], color[3], alpha)
    fill:SetPoint("TOPLEFT", anchor, l, t); fill:SetPoint("BOTTOMRIGHT", anchor, r, b)
    return { line, fill }
end

-- М'яка тінь довкола полотна
function A.SheetShadow(f, sheet, size)
    local s = CreateFrame("Frame", nil, f)
    s:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
    s:SetPoint("TOPLEFT", sheet[1]); s:SetPoint("BOTTOMRIGHT", sheet[1])
    A.Shadow(s, size or 6, 0.75).amdirBack = true -- це тінь, а не чуже тло
    return s
end

local function Path(b)
    local t = b.GetNormalTexture and b:GetNormalTexture()
    local p = t and t:GetTexture()
    return type(p) == "string" and p:lower() or ""
end

-- Кнопка вікна: наш квадрат зі знаком замість червоної ігрової.
local function Glyph(b, sign)
    if b.amdirSkin then return end
    b.amdirSkin = true
    for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do local t = b[get](b); if t then t:SetTexture(nil); t:SetAlpha(0) end end
    local box = CreateFrame("Frame", nil, b)
    box:SetWidth(18); box:SetHeight(18); box:SetPoint("CENTER")
    A.Fill(box, "BACKGROUND", C.raised):SetAllPoints()
    A.Edge(box)
    if sign then
        local x = A.Text(box, 12, C.text, "CENTER")
        x:SetPoint("CENTER"); x:SetText(sign)
    end
    b:HookScript("OnEnter", function() box:SetEdge(C.brass) end)
    b:HookScript("OnLeave", function() box:SetEdge(C.line) end)
    return box
end

local function Check(b)
    if b.amdirSkin then return end
    b.amdirSkin = true
    for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }) do local t = b[get](b); if t then t:SetTexture(nil); t:SetAlpha(0) end end
    local line, fill = A.Fill(b, "BACKGROUND", C.mute, 0.7), A.Fill(b, "BORDER", C.raised)
    line:SetPoint("CENTER"); line:SetWidth(16); line:SetHeight(16)
    fill:SetPoint("CENTER"); fill:SetWidth(14); fill:SetHeight(14)
    local on = b:GetCheckedTexture()
    if on then on:SetTexture(C.brass[1], C.brass[2], C.brass[3], 1); on:ClearAllPoints(); on:SetPoint("CENTER"); on:SetWidth(8); on:SetHeight(8) end
    local off = b.GetDisabledCheckedTexture and b:GetDisabledCheckedTexture()
    if off then off:SetTexture(C.mute[1], C.mute[2], C.mute[3], 0.7); off:ClearAllPoints(); off:SetPoint("CENTER"); off:SetWidth(8); off:SetHeight(8) end
end

local function Field(e)
    if e.amdirSkin then return end
    e.amdirSkin = true
    A.Strip(e)
    if e:GetBackdrop() then e:SetBackdrop(nil) end
    local bg = A.Fill(e, "BACKGROUND", C.black, 0.55)
    bg:SetPoint("TOPLEFT", -5, 0); bg:SetPoint("BOTTOMRIGHT", 3, 0)
    A.Edge(e, C.line, 1, 0)
end

local function Slider(s)
    if s.amdirSkin then return end
    s.amdirSkin = true
    local t = s.GetThumbTexture and s:GetThumbTexture()
    if t then t:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.8); t:SetWidth(5); t:SetHeight(36) end
end

-- Тло вікна замінюємо своїм, навіть якщо аддон ставить його знову.
local function Backdrop(f)
    if f.amdirBack or not f:GetBackdrop() then return end
    f.amdirBack = true
    f:SetBackdrop(nil)
    local alpha = f:GetParent() == UIParent and 0.95 or 0.6
    f.amdirSheet = A.Sheet(f, f, 2, -2, -2, 2, alpha > 0.9 and C.ink or C.panel, alpha)
    hooksecurefunc(f, "SetBackdrop", function(self, b) if b then self:SetBackdrop(nil) end end)
end

function A.SkinTree(f, skip)
    if skip and skip(f) then return end
    Backdrop(f)
    for _, c in ipairs({ f:GetChildren() }) do
        local kind, path = c:GetObjectType(), Path(c)
        if skip and skip(c) then -- цим займається окремий код
        elseif kind == "CheckButton" and path:find("checkbox", 1, true) then Check(c)
        elseif kind == "EditBox" then Field(c)
        elseif kind == "Slider" then Slider(c)
        elseif kind == "Button" and path:find("minimizebutton", 1, true) then local box = Glyph(c, not c.icon and "x"); if box and c.icon then c.icon:SetParent(box) end
        elseif kind == "Button" and path:find("biggerbutton", 1, true) then Glyph(c, "+")
        elseif kind == "Button" and path:find("ui%-panel%-button") then A.SkinPushButton(c)
        end
        if c.GetChildren then A.SkinTree(c, skip) end
    end
end

---------------------------------------------------------------------------------------------------
-- Ігрові налаштування: інтерфейс, графіка, звук, чат, клавіші, макроси й спливні списки

-- Горизонтальний повзунок
local function Track(s)
    if s.amdirSkin then return end
    s.amdirSkin = true
    s:SetBackdrop(nil)
    local line = A.Fill(s, "BACKGROUND", C.line)
    line:SetPoint("LEFT"); line:SetPoint("RIGHT"); line:SetHeight(4)
    local t = s:GetThumbTexture()
    if t then t:SetTexture(unpack(C.brass)); t:SetWidth(8); t:SetHeight(14) end
end

local MENU = { bgFile = A.WHITE, edgeFile = A.WHITE, edgeSize = 1 }
local function Popup(f)
    if not f or f.amdirSkin then return end
    f.amdirSkin = true
    local function Paint()
        f:SetBackdrop(MENU)
        f:SetBackdropColor(C.ink[1], C.ink[2], C.ink[3], 0.97); f:SetBackdropBorderColor(unpack(C.line))
    end
    f:HookScript("OnShow", Paint)
    Paint()
end

local function Dropdown(f, name)
    if f.amdirSkin then return end
    f.amdirSkin = true
    for _, part in ipairs({ "Left", "Middle", "Right" }) do _G[name .. part]:SetTexture(nil) end
    local b = _G[name .. "Button"]
    -- Тло малюємо на самому списку: окрема рамка всередині прокрутки лягає поверх тексту й стрілки.
    local bg = CreateFrame("Frame", nil, f)
    f.amdirBox = bg
    bg:SetPoint("TOPLEFT", _G[name .. "Left"], "TOPLEFT", 17, -19); bg:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 1)
    local rim, fill = A.Fill(f, "BACKGROUND", C.line), A.Fill(f, "BORDER", C.panel)
    rim:SetAllPoints(bg)
    local px = A.Px(f)
    fill:SetPoint("TOPLEFT", bg, px, -px); fill:SetPoint("BOTTOMRIGHT", bg, -px, px)
    bg.SetEdge = function(_, c) rim:SetTexture(c[1], c[2], c[3], 1) end
    -- клікається все поле, а не лише стрілка
    local function Reach(_, w) b:SetHitRectInsets(math.min(0, b:GetWidth() - (w or bg:GetWidth())), 0, 0, 0) end
    bg:SetScript("OnSizeChanged", Reach)
    Reach()
    if f.obj and f.obj.pullout then b:HookScript("OnClick", function() if f.obj.pullout then Popup(f.obj.pullout.frame) end end) end
    for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do local t = b[get](b); if t then t:SetTexture(nil); t:SetAlpha(0) end end
    local v = A.Text(b, 11, C.brass, "CENTER")
    v:SetPoint("CENTER"); v:SetText("v")
    b:HookScript("OnEnter", function() bg:SetEdge(C.brass) end)
    b:HookScript("OnLeave", function() bg:SetEdge(C.line) end)
end

-- Елементи всередині вікна; тло чужих аддонів лишаємо їхнім.
local function Inside(f, own)
    for _, c in ipairs({ f:GetChildren() }) do
        local kind, name, path = c:GetObjectType(), c:GetName(), Path(c)
        if name and kind == "Frame" and _G[name .. "Button"] and _G[name .. "Left"] and _G[name .. "Middle"] and _G[name .. "Right"] and _G[name .. "Left"].SetTexture then Dropdown(c, name)
        elseif kind == "CheckButton" and path:find("checkbox", 1, true) then Check(c)
        elseif kind == "EditBox" then Field(c)
        elseif kind == "Slider" then
            if c:GetOrientation() == "HORIZONTAL" then Track(c) else Slider(c) end
        elseif kind == "Button" and path:find("minimizebutton", 1, true) then Glyph(c, "x")
        elseif kind == "Button" and (path:find("ui%-panel%-button") or path:find("ui%-dialogbox%-button")) then A.SkinPushButton(c)
        elseif kind == "Button" and name and _G[name .. "Left"] and _G[name .. "Middle"] and _G[name .. "Right"] and _G[name .. "Left"].GetTexture and tostring(_G[name .. "Left"]:GetTexture()):lower():find("panel-button", 1, true) then
            A.SkinPushButton(c)
            local h = c:GetHighlightTexture() -- вибрана клавіша тримається підсвіченою
            if h then h:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.22); h:SetAlpha(1); h:ClearAllPoints(); h:SetAllPoints(c) end
        elseif own and c.GetBackdrop and c:GetBackdrop() then Backdrop(c)
        end
        if kind ~= "Slider" then Inside(c, own) end
    end
end

local function List(name)
    local f = _G[name]
    if not f then return end
    A.Strip(f)
    A.Sheet(f, f, 2, -2, -2, 2, C.panel, 0.6)
    local s = _G[name .. "List"]
    if s then A.Strip(s) end
end

local function Tab(b)
    if not b or b.amdirSkin then return end
    b.amdirSkin = true
    b:SetHitRectInsets(0, 0, -3, -3) -- намальована трохи нижче за місце кліку
    local n = b:GetName()
    for _, r in ipairs({ b:GetRegions() }) do
        local rn = r:GetName() or ""
        if r:IsObjectType("Texture") then
            if rn:find("Disabled$") then r:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.22) -- видно лише на вибраній
            elseif rn == n .. "Left" or rn == n .. "Middle" or rn == n .. "Right" then r:SetTexture(C.raised[1], C.raised[2], C.raised[3], 0.9)
            else r:SetTexture(nil); r:SetAlpha(0) end
        end
    end
end

-- Вікно з власним тлом: l, t, r, b - відступи справжніх країв від рамки.
local function Window(f, l, t, r, b, title)
    if f.amdirWindow then return end
    f.amdirWindow = true
    if f:GetBackdrop() then f:SetBackdrop(nil) end
    A.Strip(f)
    A.SheetShadow(f, A.Sheet(f, f, l, t, r, b, C.ink, 0.96))
    if title then title:SetFont(A.TITLE, 16); title:SetTextColor(unpack(C.brass)); title:ClearAllPoints(); title:SetPoint("TOP", f, "TOP", 0, t - 8) end
end

local function Lists()
    for i = 1, UIDROPDOWNMENU_MAXLEVELS do Popup(_G["DropDownList" .. i .. "Backdrop"]); Popup(_G["DropDownList" .. i .. "MenuBackdrop"]) end
end

A.SkinKit = { Window = Window, Inside = Inside, Popup = Popup }

local LATER = {
    Blizzard_BindingUI = function()
        Window(KeyBindingFrame, 2, 0, -40, 12, KeyBindingFrameHeaderText)
        KeyBindingFrameHeaderText:ClearAllPoints(); KeyBindingFrameHeaderText:SetPoint("TOPLEFT", 20, -10)
        Inside(KeyBindingFrame, true)
    end,
    Blizzard_MacroUI = function()
        local f = MacroFrame
        for _, r in ipairs({ f:GetRegions() }) do
            if r:IsObjectType("FontString") and not r:GetName() then r:SetFont(A.TITLE, 16); r:SetTextColor(unpack(C.brass)); r:ClearAllPoints(); r:SetPoint("TOPLEFT", 24, -20) end
        end
        Window(f, 12, -12, -32, 72)
        A.SkinScroll("MacroButtonScrollFrame"); A.SkinScroll("MacroFrameScrollFrame")
        MacroFrameTextBackground:SetBackdrop(nil)
        MacroFrameText.amdirSkin = true
        Inside(f, true)

        -- вкладки: однакові прямокутники, вибрана - латунна
        local tabs = { MacroFrameTab1, MacroFrameTab2 }
        for i, b in ipairs(tabs) do
            A.Strip(b)
            b.amdirSkin = true
            b.fill = A.Fill(b, "BACKGROUND", C.raised); b.fill:SetAllPoints()
            A.Edge(b)
            b:ClearAllPoints()
            if i == 1 then b:SetPoint("TOPLEFT", f, 24, -46) else b:SetPoint("LEFT", tabs[1], "RIGHT", 6, 0) end
            local t = _G[b:GetName() .. "Text"]
            t:ClearAllPoints(); t:SetPoint("CENTER")
            b:HookScript("OnEnter", function() b:SetEdge(C.brass) end)
            b:HookScript("OnLeave", function() b:Paint() end)
            function b:Paint()
                local on = PanelTemplates_GetSelectedTab(f) == i
                self:SetWidth(154); self:SetHeight(24); t:SetWidth(146); t:SetHeight(14)
                self.fill:SetTexture(on and 0.26 or C.raised[1], on and 0.21 or C.raised[2], on and 0.11 or C.raised[3], 1)
                self:SetEdge(on and C.brass or C.line)
            end
        end
        local function Tabs() for _, b in ipairs(tabs) do b:Paint() end end
        hooksecurefunc("PanelTemplates_UpdateTabs", function(who) if who == f then Tabs() end end)
        f:HookScript("OnShow", Tabs)
        Tabs()

        local function Slot(b)
            if not b or b.amdirSlot then return end
            b.amdirSlot = true
            local n = b:GetName()
            local icon, name = _G[n .. "Icon"], _G[n .. "Name"]
            A.Strip(b, { [icon] = true })
            local bg = A.Fill(b, "BACKGROUND", C.panel); bg:SetAllPoints()
            A.Edge(b, C.line, 1, 0, "OVERLAY")
            icon:ClearAllPoints(); icon:SetPoint("TOPLEFT", 1, -1); icon:SetPoint("BOTTOMRIGHT", -1, 1); A.Crop(icon)
            b:SetHighlightTexture(A.WHITE); b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.16); b:GetHighlightTexture():SetAllPoints()
            b:SetCheckedTexture(A.WHITE); b:GetCheckedTexture():SetVertexColor(C.brass[1], C.brass[2], C.brass[3], 0.38); b:GetCheckedTexture():SetAllPoints()
            if name then name:SetFont(A.TEXT, 10, "OUTLINE"); name:ClearAllPoints(); name:SetPoint("BOTTOM", 0, 2); name:SetWidth(b:GetWidth() + 6); name:SetHeight(11) end
        end
        for i = 1, 60 do Slot(_G["MacroButton" .. i]) end
        local function Marks(name, n) for i = 1, n do local b = _G[name .. i]; if b then b:SetEdge(b:GetChecked() and C.brass or C.line) end end end
        hooksecurefunc("MacroFrame_Update", function() Marks("MacroButton", 60) end)
        MacroButtonScrollFrame:SetHeight(140) -- рівно три ряди, без обрізаного четвертого
        MacroButtonScrollFrame:ClearAllPoints(); MacroButtonScrollFrame:SetPoint("TOPLEFT", 20, -78)

        local cut = A.Fill(f, "ARTWORK", C.line); cut:SetPoint("TOPLEFT", 24, -226); cut:SetPoint("TOPRIGHT", -44, -226); cut:SetHeight(A.Px(f))
        local pick = MacroFrameSelectedMacroButton
        Slot(pick)
        pick:ClearAllPoints(); pick:SetPoint("TOPLEFT", 24, -236)
        pick:SetCheckedTexture(nil)
        local title = MacroFrameSelectedMacroName
        title:SetFont(A.TEXT, 14); title:SetTextColor(unpack(C.text)); title:ClearAllPoints(); title:SetPoint("LEFT", pick, "RIGHT", 10, 0); title:SetWidth(120)
        MacroEditButton:ClearAllPoints(); MacroEditButton:SetPoint("TOPRIGHT", -44, -243); MacroEditButton:SetWidth(150)

        local hint, count = MacroFrameEnterMacroText, MacroFrameCharLimitText
        hint:SetFont(A.TEXT, 12); hint:SetTextColor(unpack(C.mute)); hint:ClearAllPoints(); hint:SetPoint("TOPLEFT", 24, -286)
        count:SetFont(A.TEXT, 12); count:SetTextColor(unpack(C.mute)); count:ClearAllPoints(); count:SetPoint("TOPRIGHT", -44, -286)

        local box, text = MacroFrameTextBackground, MacroFrameText
        box:ClearAllPoints(); box:SetPoint("TOPLEFT", 24, -303); box:SetWidth(316); box:SetHeight(98)
        A.Fill(box, "BACKGROUND", C.black, 0.5):SetAllPoints()
        A.Edge(box, C.line, 1, 0, "OVERLAY")
        MacroFrameScrollFrame:ClearAllPoints(); MacroFrameScrollFrame:SetPoint("TOPLEFT", box, 8, -7); MacroFrameScrollFrame:SetWidth(284); MacroFrameScrollFrame:SetHeight(84)
        MacroFrameTextButton:ClearAllPoints(); MacroFrameTextButton:SetAllPoints(box)
        text:SetFont(A.TEXT, 13); text:SetWidth(284)
        text:HookScript("OnEditFocusGained", function() box:SetEdge(C.brass) end)
        text:HookScript("OnEditFocusLost", function() box:SetEdge(C.line) end)

        MacroDeleteButton:ClearAllPoints(); MacroDeleteButton:SetPoint("TOPLEFT", 24, -408); MacroDeleteButton:SetWidth(98)
        MacroExitButton:ClearAllPoints(); MacroExitButton:SetPoint("TOPRIGHT", -44, -408); MacroExitButton:SetWidth(98)
        MacroNewButton:ClearAllPoints(); MacroNewButton:SetPoint("RIGHT", MacroExitButton, "LEFT", -6, 0); MacroNewButton:SetWidth(98)

        local p = MacroPopupFrame
        if not p then return end
        Window(p, 6, -6, -8, 8)
        A.SkinScroll("MacroPopupScrollFrame")
        Inside(p, true)
        for _, r in ipairs({ p:GetRegions() }) do if r:IsObjectType("FontString") then r:SetDrawLayer("OVERLAY"); r:SetFont(A.TEXT, 10); r:SetTextColor(unpack(C.mute)) end end -- підкладка лежить вище за їхній шар
        local shown = NUM_MACRO_ICONS_SHOWN or 20
        for i = 1, shown do Slot(_G["MacroPopupButton" .. i]) end
        hooksecurefunc("MacroPopupFrame_Update", function() Marks("MacroPopupButton", shown) end)
        MacroPopupEditBox:SetFont(A.TEXT, 13); MacroPopupEditBox:SetTextInsets(4, 4, 0, 0)
    end,
}
function A.SkinOptions()
    for _, name in ipairs({ "InterfaceOptionsFrame", "VideoOptionsFrame", "AudioOptionsFrame" }) do
        local f = _G[name]
        if f then
            Window(f, 4, -2, -4, 6, _G[name .. "HeaderText"])
            List(name .. "Categories"); List(name .. "AddOns"); List(name .. "CategoryFrame")
            Tab(_G[name .. "Tab1"]); Tab(_G[name .. "Tab2"])
            if _G[name .. "Tab2"] then _G[name .. "Tab2"]:ClearAllPoints(); _G[name .. "Tab2"]:SetPoint("TOPLEFT", _G[name .. "Tab1"], "TOPRIGHT", 3, 0) end
            local def = _G[name .. "Defaults"]
            if def then def:SetWidth(math.max(def:GetWidth(), def:GetTextWidth() + 20)) end
            local box = _G[name .. "PanelContainer"]
            if box then A.Strip(box); Backdrop(box) end
            local function Fill()
                for _, c in ipairs({ f:GetChildren() }) do
                    if c ~= box and c:IsObjectType("Button") and Path(c):find("ui%-panel%-button") then A.SkinPushButton(c) end
                end
                if not box then return end
                for _, p in ipairs({ box:GetChildren() }) do
                    if p:IsShown() then Inside(p, (p:GetName() or ""):find("^%a+OptionsPanel") or (p:GetName() or ""):find("OptionsControlsPanel")) end
                end
                for _, side in ipairs({ "Categories", "AddOns" }) do local s = _G[name .. side .. "ListScrollBar"]; if s then Slider(s) end end
            end
            f:HookScript("OnShow", Fill)
            Fill()
        end
    end
    -- сторінка аддона малюється, коли її відкрили
    if InterfaceOptionsList_DisplayPanel then
        hooksecurefunc("InterfaceOptionsList_DisplayPanel", function(p) if p then Inside(p, (p:GetName() or ""):find("^InterfaceOptions%a+Panel")) end end)
    end
    if ChatConfigFrame then
        Window(ChatConfigFrame, 4, -2, -4, 6, ChatConfigFrameHeaderText)
        ChatConfigFrame:HookScript("OnShow", function(f) Inside(f, true) end)
        Inside(ChatConfigFrame, true)
    end
    for _, name in ipairs({ "ChatMenu", "EmoteMenu", "LanguageMenu", "VoiceMacroMenu" }) do Popup(_G[name]) end
    Lists()
    hooksecurefunc("UIDropDownMenu_CreateFrames", Lists)
    for addon, f in pairs(LATER) do if IsAddOnLoaded(addon) then f(); LATER[addon] = nil end end
    A:On("ADDON_LOADED", function(_, name) local f = LATER[name]; if f then LATER[name] = nil; f() end end)
end

---------------------------------------------------------------------------------------------------
-- AmdirSpaces: звичайне вікно й компактна сумка

local function Cell(b)
    if not b.amdirSkin then
        b.amdirSkin = true
        local n = b:GetNormalTexture()
        if n then n:SetTexture(nil); n:SetAlpha(0) end
        A.Fill(b, "BACKGROUND", C.panel, 0.9):SetAllPoints()
        A.Edge(b, C.line, 1, 0, "OVERLAY")
        A.Crop(b.image)
        b.countText:SetFont(A.TEXT, 12, "OUTLINE")
    end
    local link = b.item and b.item.link or b.entry and b.entry.link
    local q = link and select(3, GetItemInfo(link))
    if q and q > 1 then b:SetEdge(GetItemQualityColor(q)) else b:SetEdge(C.line) end
end

local function Spaces(f)
    local function Mine(c) local n = c:GetName(); return n and n:find("^AmdirSpacesItemSlot") end
    for _, t in ipairs(f.bagArtwork) do t:SetAlpha(0) end
    f.bagIcon:SetAlpha(0)
    f:SetBackdrop({ bgFile = A.WHITE })
    A.SkinTree(f, Mine)
    local small = A.Sheet(f, f, 6, -2, 0, 14, C.ink, 0.95)
    f.title:SetFont(A.TITLE, 17); f.title:SetTextColor(unpack(C.brass))
    f.miniSelect.label:SetFont(A.TITLE, 13)
    f.separator:SetTexture(unpack(C.line)); f.divider:SetTexture(unpack(C.line))
    local function Refresh()
        local compact = f.styledCompact
        for i = 1, 2 do
            if compact then small[i]:Show(); f.amdirSheet[i]:Hide() else small[i]:Hide(); f.amdirSheet[i]:Show() end
        end
        -- Портрета сумки в нас нема, тож назва й пошук стоять рівно над комірками
        local close, pick = AmdirSpacesCloseButton, f.miniSelect
        close:ClearAllPoints()
        if compact then
            close:SetPoint("TOPRIGHT", -5, 2)
            pick:ClearAllPoints(); pick:SetPoint("TOPLEFT", 15, -7); pick:SetWidth(124)
            pick.label:SetJustifyH("LEFT")
            f.search:ClearAllPoints(); f.search:SetPoint("TOPLEFT", 17, -28); f.search:SetWidth(163)
        else
            close:SetPoint("TOPRIGHT", 0, -1)
        end
        A.SkinTree(f, Mine)
        for _, grid in ipairs({ f.top, f.bottom }) do for _, b in ipairs(grid.cells) do Cell(b) end end
    end
    hooksecurefunc(f, "Update", Refresh)
    f:HookScript("OnShow", Refresh)
    Refresh()
end

---------------------------------------------------------------------------------------------------
-- Аукціон (WorldBid)

local function Bid(f)
    A.SkinTree(f)
    f:HookScript("OnShow", function() A.SkinTree(f) end)
    if f.title and f.title.SetFont then f.title:SetFont(A.TITLE, 16); f.title:SetTextColor(unpack(C.brass)) end
    local s = f.slot
    if s and s.slotBg then
        s.slotBg:SetTexture(unpack(C.raised))
        s.slotBg:ClearAllPoints(); s.slotBg:SetPoint("TOPLEFT", 3, -3); s.slotBg:SetPoint("BOTTOMRIGHT", -3, 3)
    end
end

---------------------------------------------------------------------------------------------------
-- Гільд-войс: вікно малює сам клієнт (voice.dll)

local function Voice(f)
    Backdrop(f)
    f.title:SetFont(A.TITLE, 15); f.title:SetTextColor(unpack(C.brass))
    f.count:SetFont(A.TEXT, 11)
    for _, t in ipairs({ f.note, f.more }) do t:SetFont(A.TEXT, 11); t:SetTextColor(unpack(C.mute)) end
    local line = A.Fill(f, "ARTWORK", C.line)
    line:SetPoint("TOPLEFT", 12, -35); line:SetPoint("TOPRIGHT", -12, -35); line:SetHeight(A.Px(f))
    Glyph(f.close, "x")
    A.SkinPushButton(f.join)
    if f.toast then f.toast.text:SetFont(A.TEXT, 11) end
    local bar = AmdirVoiceGuildScrollScrollBar
    if bar then
        Slider(bar)
        for _, side in ipairs({ "Up", "Down" }) do
            local b = _G["AmdirVoiceGuildScrollScrollBarScroll" .. side .. "Button"]
            if b then b:SetAlpha(0) end -- гортає коліщатко
        end
    end
    -- рядки додаються, коли вікно розтягують
    local done, wait = 0, 1
    f:HookScript("OnUpdate", function(_, dt)
        wait = wait + dt
        if wait < 0.2 then return end
        wait = 0
        for i = done + 1, #f.rows do
            local row = f.rows[i]
            row.name:SetFont(A.TEXT, 12)
            row.name:SetShadowOffset(1, -1); row.name:SetShadowColor(0, 0, 0, 0.9)
            row:SetHighlightTexture(A.WHITE)
            row:GetHighlightTexture():SetVertexColor(C.brass[1], C.brass[2], C.brass[3], 0.16)
            done = i
        end
    end)
end

local LIST = { AmdirVoiceGuildPanel = Voice, MVCVolumeFrame = Bid, AmdirSpacesFrame = Spaces, AmdirSpacesRules = Bid, WorldBidMainFrame = Bid, WorldBidSettingsFrame = Bid, WorldBidPromptFrame = Bid, WorldBidBuyOrdersFrame = Bid }
A:Module("skins", {
    name = "Вікна аддонів", tip = "AmdirSpaces, аукціон гравців і гільд-войс у тому самому вигляді, що й решта.",
    options = {},
    Enable = function()
        -- частина вікон створюється лише під час першого відкриття
        local wait = 1
        CreateFrame("Frame"):SetScript("OnUpdate", function(self, dt)
            wait = wait + dt
            if wait < 0.5 then return end
            wait = 0
            for name, Skin in pairs(LIST) do
                if _G[name] then LIST[name] = nil; Skin(_G[name]) end
            end
            if not next(LIST) then self:Hide() end
        end)
    end,
})
