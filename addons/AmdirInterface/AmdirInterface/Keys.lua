-- Amdir Interface: клавіші наведенням. Наводиш на кнопку панелі й натискаєш клавішу. І сторінка окремих налаштувань панелей.
local _, A = ...
local C = A.C
local panel, catcher, target

local MOUSE = { MiddleButton = "BUTTON3" }
local function Tip()
    local keys = { GetBindingKey(target.command) }
    GameTooltip:SetOwner(catcher, "ANCHOR_TOP")
    GameTooltip:SetText(target.name, 1, 1, 1)
    if #keys == 0 then GameTooltip:AddLine("Клавіші ще немає", 0.56, 0.60, 0.68) end
    for _, k in ipairs(keys) do GameTooltip:AddLine(GetBindingText(k, "KEY_"), 0.84, 0.63, 0.24) end
    GameTooltip:Show()
end
local function Press(key)
    if not target or InCombatLockdown() then return end
    if key == "ESCAPE" then A:ToggleKeys() return end
    if key == "DELETE" then
        for _, k in ipairs({ GetBindingKey(target.command) }) do SetBinding(k) end
        Tip()
        return
    end
    if GetBindingAction((IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key) == "AMDIRINTERFACE_KEYS" then A:ToggleKeys() return end
    if key:find("SHIFT") or key:find("CTRL") or key:find("ALT") or key == "UNKNOWN" or key == "PRINTSCREEN" or key == "LeftButton" or key == "RightButton" then return end
    key = MOUSE[key] or key:gsub("^Button(%d+)$", "BUTTON%1")
    key = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
    SetBinding(key, target.command)
    Tip()
end

-- Набір клавіш: 1 - спільний для акаунта, 2 - лише цього персонажа. Клавіша тримається місця на панелі, а не заклинання.
local function Use(set)
    if InCombatLockdown() then return end
    SaveBindings(GetCurrentBindingSet()) -- щойно призначене не губимо
    LoadBindings(set)
    SaveBindings(set)
    if panel then panel.own:Draw() end
end
StaticPopupDialogs.AMDIRINTERFACE_KEYS_SHARED = {
    text = "Повернути спільні клавіші? Окремі клавіші цього персонажа зітруться.", button1 = YES, button2 = NO,
    timeout = 0, whileDead = 1, hideOnEscape = 1, OnAccept = function() Use(1) end, OnCancel = function() if panel then panel.own:Draw() end end,
}

local function Create()
    panel = CreateFrame("Frame", "AmdirInterfaceKeys", UIParent)
    panel:SetFrameStrata("FULLSCREEN_DIALOG")
    panel:SetWidth(470); panel:SetHeight(118)
    panel:SetPoint("TOP", 0, -120)
    A.Panel(panel, 0.97)
    local t = A.Text(panel, 13, C.text, "CENTER")
    t:SetPoint("TOP", 0, -10); t:SetWidth(446)
    t:SetText("Наведи мишку на кнопку панелі й натисни клавішу. Shift, Ctrl, Alt, коліщатко й бокові кнопки мишки теж працюють. Delete стирає клавіші кнопки, Esc зберігає й закриває.")
    A.Button(panel, 150, 24, "Зберегти", function() SaveBindings(GetCurrentBindingSet()); A:Keys(false) end):Kind("gold"):SetPoint("BOTTOMLEFT", 80, 8)
    A.Button(panel, 150, 24, "Не зберігати", function() LoadBindings(GetCurrentBindingSet()); A:Keys(false) end):SetPoint("BOTTOMRIGHT", -80, 8)

    panel.own = A.Switch(panel, 310, "Окремі клавіші для цього персонажа", function() return GetCurrentBindingSet() == 2 end, function(on)
        if on then Use(2) else StaticPopup_Show("AMDIRINTERFACE_KEYS_SHARED") end
    end, "Вимкнено - клавіші однакові на всіх персонажах, і зміна на одному міняє всіх. Увімкнеш - цей персонаж бере копію й далі має свої.")
    panel.own:SetPoint("TOPLEFT", 80, -52)
    local done = CreateFrame("Button", "AmdirInterfaceKeysDone", panel)
    done:SetScript("OnClick", function() A:ToggleKeys() end)
    panel:SetScript("OnShow", function() panel.own:Draw(); SetOverrideBindingClick(panel, true, "ESCAPE", "AmdirInterfaceKeysDone") end)
    panel:SetScript("OnHide", function() if not InCombatLockdown() then ClearOverrideBindings(panel) end end)
    panel:Hide()

    catcher = CreateFrame("Button", nil, panel)
    catcher:SetFrameStrata("FULLSCREEN_DIALOG")
    catcher:RegisterForClicks("AnyUp")
    catcher:EnableKeyboard(true)
    catcher:EnableMouseWheel(true)
    A.Fill(catcher, "BACKGROUND", C.brass, 0.35):SetAllPoints()
    A.Edge(catcher, C.brass)
    catcher:SetScript("OnKeyDown", function(_, key) Press(key) end)
    catcher:SetScript("OnClick", function(_, button) Press(button) end)
    catcher:SetScript("OnMouseWheel", function(_, d) Press(d > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN") end)
    catcher:SetScript("OnLeave", function(self) self:Hide(); target = nil; GameTooltip:Hide() end)
    catcher:Hide()
end
local function Aim(f, command, name)
    if not panel or not panel:IsShown() then return end
    target = { command = command, name = name }
    catcher:ClearAllPoints()
    catcher:SetAllPoints(f)
    catcher:Show()
    Tip()
end
-- Тотеми шамана: у гри для них свої команди. На панелі видно лише одну сторінку, тому всі заклики показуємо ще й у нашому вікні.
local calls
local function Totems()
    if A.CLASS ~= "SHAMAN" or not MultiCastSummonSpellButton or not TOTEM_MULTI_CAST_SUMMON_SPELLS then return end
    if not calls then
        for i = 1, 12 do
            local b = _G["MultiCastActionButton" .. i]
            if b then b:HookScript("OnEnter", function(self) Aim(self, "MULTICASTACTIONBUTTON" .. i, "Тотем " .. i) end) end
        end
        MultiCastSummonSpellButton:HookScript("OnEnter", function(self) Aim(self, "MULTICASTSUMMONBUTTON" .. self:GetID(), self.spellId and GetSpellInfo(self.spellId) or "Набір тотемів") end)
        MultiCastRecallSpellButton:HookScript("OnEnter", function(self) Aim(self, "MULTICASTRECALLBUTTON1", self.spellId and GetSpellInfo(self.spellId) or "Відкликати тотеми") end)
        calls = { list = {} }
        calls.text = A.Text(panel, 12, C.mute)
        calls.text:SetText("Набори тотемів:")
        for i = 1, 4 do
            local spell = TOTEM_MULTI_CAST_SUMMON_SPELLS[i] or i == 4 and TOTEM_MULTI_CAST_RECALL_SPELLS and TOTEM_MULTI_CAST_RECALL_SPELLS[1]
            if spell then
                local name, _, icon = GetSpellInfo(spell)
                local b = CreateFrame("Button", nil, panel)
                b:SetWidth(28); b:SetHeight(28)
                b.spell = spell
                local t = b:CreateTexture(nil, "ARTWORK"); t:SetAllPoints(); t:SetTexture(icon); A.Crop(t)
                A.Edge(b)
                b:SetScript("OnEnter", function(self) Aim(self, i == 4 and "MULTICASTRECALLBUTTON1" or "MULTICASTSUMMONBUTTON" .. i, name) end)
                calls.list[#calls.list + 1] = b
            end
        end
    end
    local x = 0
    for _, b in ipairs(calls.list) do
        if IsSpellKnown(b.spell) then b:ClearAllPoints(); b:SetPoint("TOPLEFT", 200 + x, -86); b:Show(); x = x + 34 else b:Hide() end
    end
    calls.text:SetPoint("TOPLEFT", 80, -93)
    if x > 0 then calls.text:Show() else calls.text:Hide() end
    panel:SetHeight(x > 0 and 160 or 118)
end
-- Панелі додаються й міняють кількість кнопок на ходу, тому дивимось щоразу.
local function Watch()
    for _, bar in ipairs(A.bars) do
        for i, b in ipairs(bar.all) do if not b.amdirKeys then
            b.amdirKeys = true
            local command, name = A.Command(bar, i), "Кнопка " .. i
            b:HookScript("OnEnter", function(self) Aim(self, command, name) end)
        end end
    end
end

function A:Keys(on)
    if #self.bars == 0 then self.Print("панелями зараз керує інший аддон, клавіші призначай там.") return end
    if on and InCombatLockdown() then self.Print("у бою клавіші не змінюються.") return end
    if on then if not panel then Create() end Watch(); Totems() end
    if panel then if on then panel:Show() else catcher:Hide(); panel:Hide() end end
end
-- Клавіша з меню "Призначення клавіш": перше натискання відкриває, друге зберігає й закриває.
BINDING_HEADER_AMDIRINTERFACE = "Amdir Interface"
BINDING_NAME_AMDIRINTERFACE_KEYS = "Призначити клавіші наведенням"
BINDING_NAME_AMDIRINTERFACE_OPTIONS = "Відкрити налаштування"
BINDING_NAME_AMDIRINTERFACE_METER = "Згорнути чи розгорнути лічильник"
function A:ToggleKeys()
    if panel and panel:IsShown() then SaveBindings(GetCurrentBindingSet()); self:Keys(false) else self:Keys(true) end
end
-- Один раз пропонуємо Ctrl+K, якщо гравець її нічим не зайняв.
A.After("keybind", 4, function()
    if not A.db or A.db.keyset or not A.bars or #A.bars == 0 or InCombatLockdown() then return end
    A.db.keyset = true
    if GetBindingKey("AMDIRINTERFACE_KEYS") or GetBindingAction("CTRL-K") ~= "" then return end
    SetBinding("CTRL-K", "AMDIRINTERFACE_KEYS")
    SaveBindings(GetCurrentBindingSet())
end)
A:On("PLAYER_REGEN_DISABLED", function() if panel and panel:IsShown() then A.Print("бій почався, призначення клавіш закрито. Зміни діють, але не збережені: відкрий ще раз і натисни \"Зберегти\"."); A:Keys(false) end end)

---------------------------------------------------------------------------------------------------
-- Кожна панель окремо

function A.BarsPage(p, y, w, Changed)
    local half = (w - 24) / 2
    local third = (w - 12) / 3
    A.Button(p, third, 26, "Кількість і вигляд", function() A:OpenPage("layout") end):Kind("gold"):SetPoint("TOPLEFT", 0, y)
    A.Button(p, third, 26, "Рухати мишкою", function() AmdirInterfaceOptions:Hide(); A:Unlock(true) end):Kind("gold"):SetPoint("TOPLEFT", third + 6, y)
    A.Button(p, third, 26, "Призначити клавіші", function() AmdirInterfaceOptions:Hide(); A:Keys(true) end):SetPoint("TOPLEFT", 2 * (third + 6), y)
    local line = A.Text(p, 13, C.brass)
    line:SetPoint("TOPLEFT", 0, y - 42)
    line:SetText("Окрема панель")
    local own = A.db.bars.own
    local buttons, box, pick = {}, nil, 1
    A.BarsUse = function() for i, b in ipairs(buttons) do b:Use(i <= A.BarCount()) end end
    local function Draw()
        for i, b in ipairs(buttons) do b:On(i == pick); b:Use(i <= A.BarCount()) end
        if box then box:Hide() end
        box = CreateFrame("Frame", nil, p)
        box:SetPoint("TOPLEFT", 0, y - 96); box:SetWidth(w); box:SetHeight(140)
        local r = A.Plan()["bar_" .. A.BARS[pick].key]
        if not r then return end
        local function Set(k, v) A.Hold(); A.SetGrid("bar_" .. A.BARS[pick].key, k, v); A.Relayout() end
        A.Slider(box, half, "Скільки кнопок", 1, 12, 1, function() return A.BarOwn(pick).n or 12 end, function(v) Set("n", v) end):SetPoint("TOPLEFT")
        A.Slider(box, half, "Кнопок у ряду", 1, 12, 1, function() return A.Plan()["bar_" .. A.BARS[pick].key].cols end, function(v) Set("cols", v) end):SetPoint("TOPLEFT", half + 24, 0)
        A.Slider(box, half, "Розмір", 20, 60, 1, function() return A.Plan()["bar_" .. A.BARS[pick].key].size end, function(v) Set("size", v) end):SetPoint("TOPLEFT", 0, -48)
        A.Switch(box, half, "Лише під мишкою", function() return A.BarOwn(pick).fade end, function(v) Set("fade", v) end):SetPoint("TOPLEFT", half + 24, -52)
        A.Switch(box, half, "Сховати цю панель", function() return A.Gone("bar_" .. A.BARS[pick].key) end, function(v) A.SetGone("bar_" .. A.BARS[pick].key, v) end, "Клавіші на ній працюють і далі."):SetPoint("TOPLEFT", half + 24, -98)
        A.Button(box, half, 24, "Як у решти", function() own[pick] = nil; if A.db.hold then A.db.hold.bars[pick] = nil end A.Relayout(); Draw() end):SetPoint("TOPLEFT", 0, -98)
    end
    local bw = (w - 9 * 4) / 10
    for i = 1, #A.BARS do
        buttons[i] = A.Button(p, bw, 22, tostring(i), function() pick = i; Draw() end)
        buttons[i]:SetPoint("TOPLEFT", (i - 1) * (bw + 4), y - 62)
    end
    Draw()
end
