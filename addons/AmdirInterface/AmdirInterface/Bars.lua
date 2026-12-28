-- Amdir Interface: панелі дій. Кнопки лишаються ігрові (заклинання, макроси й призначені клавіші на своїх місцях),
-- нове тут - самі панелі та вигляд.
local _, A = ...
local C = A.C
local db

local function Skin(b)
    if not b or b.amdirSkin then return end
    b.amdirSkin = true
    local name = b:GetName()
    local icon, normal, hotkey, count, macro, border = _G[name .. "Icon"], _G[name .. "NormalTexture"] or b:GetNormalTexture(), _G[name .. "HotKey"], _G[name .. "Count"], _G[name .. "Name"], _G[name .. "Border"]
    local bg = CreateFrame("Frame", nil, b)
    bg:SetAllPoints()
    bg:SetFrameLevel(math.max(0, b:GetFrameLevel() - 1))
    A.Fill(bg, "BACKGROUND", C.ink, 0.82):SetAllPoints()
    A.Shadow(bg, 4, 0.55)
    b.back = bg
    if icon then
        A.Crop(icon)
        icon:ClearAllPoints()
        icon:SetAllPoints()
        icon:SetDrawLayer("BORDER")
        local gloss = b:CreateTexture(nil, "ARTWORK")
        gloss:SetAllPoints()
        gloss:SetTexture(A.GLOSS)
    end
    A.Edge(b, C.black, 1, 1, "OVERLAY")
    if normal then normal:SetTexture(nil); normal:SetAlpha(0) end
    b.amdirNormal = normal
    for _, get in ipairs({ "GetPushedTexture", "GetHighlightTexture", "GetCheckedTexture" }) do
        local t = b[get] and b[get](b)
        if t then
            t:SetAllPoints()
            if get == "GetPushedTexture" then t:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.35)
            elseif get == "GetHighlightTexture" then t:SetTexture(1, 1, 1, 0.16)
            else t:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.42); t:SetBlendMode("ADD") end
        end
    end
    if hotkey then
        hotkey:SetFont(A.TEXT, 11, "OUTLINE")
        hotkey:ClearAllPoints()
        hotkey:SetPoint("TOPRIGHT", 0, -2)
        hotkey:SetWidth(0)
        if not db.keys then hotkey:SetAlpha(0) end
    end
    if count then count:SetFont(A.TEXT, 12, "OUTLINE"); count:ClearAllPoints(); count:SetPoint("BOTTOMRIGHT", 0, 1) end
    if macro then
        macro:SetFont(A.TEXT, 9, "OUTLINE"); macro:ClearAllPoints(); macro:SetPoint("BOTTOM", 0, 1); macro:SetHeight(10)
        macro.full = macro:GetText()
        hooksecurefunc(macro, "SetText", function(t, s) if not t.fitting then t.full = s; A.FitName(b) end end)
        A.FitName(b)
        if not db.macros then macro:SetAlpha(0) end
    end
    if border then
        border:ClearAllPoints(); border:SetAllPoints(); border:SetTexture(1, 1, 1, 0.45); border:SetBlendMode("BLEND")
    end
    local flash, cd, auto = _G[name .. "Flash"], _G[name .. "Cooldown"], _G[name .. "AutoCastable"]
    if flash then flash:SetTexture(0.9, 0.2, 0.15, 0.4); flash:SetAllPoints() end
    if cd then cd:ClearAllPoints(); cd:SetAllPoints() end
    if auto then auto:ClearAllPoints(); auto:SetPoint("TOPLEFT", -12, 12); auto:SetPoint("BOTTOMRIGHT", 12, -12) end
end
A.SkinButton = Skin

-- Назва макроса не ширша за кнопку: зменшуємо, а далі прибираємо зайві літери.
local function FitName(b)
    local t = _G[b:GetName() .. "Name"]
    if not t or t.fitting then return end
    t.fitting = true
    local room, s = b:GetWidth() + 3, t.full or t:GetText()
    t:SetWidth(0)
    if s and s ~= "" then
        t:SetText(s)
        for size = 9, 7, -1 do -- спершу менший шрифт: "dbm40" і "dbm10" мають різнитись
            t:SetFont(A.TEXT, size, "OUTLINE")
            if t:GetStringWidth() <= room then break end
        end
        for n = strlenutf8(s) - 1, 1, -1 do
            if t:GetStringWidth() <= room then break end
            t:SetText(A.Cut(s, n))
        end
    end
    t.fitting = nil
end
A.FitName = FitName

-- "Shift-Мышь 4" на кнопці не вміщується.
local MODS = { SHIFT = "S", CTRL = "C", ALT = "A" }
local KEYS = {
    BUTTON3 = "M3", BUTTON4 = "M4", BUTTON5 = "M5", MOUSEWHEELUP = "К+", MOUSEWHEELDOWN = "К-", SPACE = "Пр", INSERT = "Ins", DELETE = "Del", HOME = "Hm", END = "End",
    PAGEUP = "PU", PAGEDOWN = "PD", NUMPADPLUS = "N+", NUMPADMINUS = "N-", NUMPADMULTIPLY = "N*", NUMPADDIVIDE = "N/", NUMPADDECIMAL = "N.", CAPSLOCK = "Cp", BACKSPACE = "Bs", TAB = "Tab",
}
function A.ShortKey(key)
    if not key then return "" end
    local mods = ""
    for mod, letter in pairs(MODS) do
        if key:find(mod .. "-", 1, true) then mods = mods .. letter; key = key:gsub(mod .. "%-", "") end
    end
    return mods .. (KEYS[key] or key:gsub("NUMPAD", "N"):gsub("BUTTON", "M"))
end

local bars, BIND = {}, {
    ActionButton = "ACTIONBUTTON", MultiBarBottomLeftButton = "MULTIACTIONBAR1BUTTON", MultiBarBottomRightButton = "MULTIACTIONBAR2BUTTON", MultiBarRightButton = "MULTIACTIONBAR3BUTTON",
    MultiBarLeftButton = "MULTIACTIONBAR4BUTTON", PetActionButton = "BONUSACTIONBUTTON", ShapeshiftButton = "SHAPESHIFTBUTTON",
}

-- Команда, на яку призначають клавішу цієї кнопки.
function A.Command(bar, i) return BIND[bar.prefix] and BIND[bar.prefix] .. i or "CLICK " .. bar.prefix .. i .. ":LeftButton" end
A.bars = bars

-- Клавіші натискають саме ті кнопки, які видно, хоч би яку панель гра вважала поточною.
local function Rebind()
    for _, bar in ipairs(bars) do
        ClearOverrideBindings(bar)
        for i, b in ipairs(bar.buttons) do
            local keys = { GetBindingKey(A.Command(bar, i)) }
            if BIND[bar.prefix] then for _, key in ipairs(keys) do SetOverrideBindingClick(bar, false, key, b:GetName(), "LeftButton") end end
            local hotkey = _G[b:GetName() .. "HotKey"]
            if hotkey then
                hotkey:SetText(keys[1] and A.ShortKey(keys[1]) or "")
                if keys[1] then hotkey:Show() else hotkey:Hide() end
            end
        end
    end
end

local function Arrange(bar, size, columns)
    for i, b in ipairs(bar.buttons) do
        b:SetWidth(size); b:SetHeight(size); A.FitName(b)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", bar, "TOPLEFT", ((i - 1) % columns) * (size + 3), -math.floor((i - 1) / columns) * (size + 3))
    end
end

local function Fade(bar, on)
    on = on and true or false
    if (bar.fade or false) == on then return end
    bar.fade = on
    bar:SetAlpha(on and 0 or 1)
    bar:EnableMouse(on)
    if bar.fadeHooks then return end
    bar.fadeHooks = true
    local function In() bar:SetAlpha(1) end
    local function Out() if bar.fade and not MouseIsOver(bar) then bar:SetAlpha(0) end end
    bar:SetScript("OnEnter", In); bar:SetScript("OnLeave", Out)
    for _, b in ipairs(bar.all) do b:HookScript("OnEnter", In); b:HookScript("OnLeave", Out) end
end

-- Скільки кнопок, якого розміру і в скільки стовпців. Зайві кнопки ховаються разом зі своїм батьком.
local function Shape(bar, n, size, columns)
    bar.n, bar.size, bar.columns = n, size, columns
    bar:SetWidth(columns * (size + 3) - 3); bar:SetHeight(math.ceil(n / columns) * (size + 3) - 3)
    bar.buttons = {}
    for i, b in ipairs(bar.all) do
        if i <= n then bar.buttons[i] = b end
        local home = i <= n and bar or A.Hidden
        if b:GetParent() ~= home then b:SetParent(home) end
    end
    Arrange(bar, size, columns)
end

-- Порожні комірки показуємо й ховаємо самі: гра після кожного входу ховає їх за власним налаштуванням.
local slots = {}
local function Grid(drag)
    for _, bar in ipairs(slots) do
        for _, b in ipairs(bar.buttons) do
            if drag or db.empty or bar.page == nil or HasAction(b.action) then b:Show() else b:Hide() end
        end
    end
end

-- Панель видно, якщо вона ввімкнена кількістю і гравець її не сховав. Клавіші сховані панелі слухають далі.
local function Showing(bar)
    local want = bar.off and "hide" or bar.visible
    if not bar.off and A.Gone("bar_" .. bar.key) then want = bar.key == "main" and "[bonusbar:5] show; hide" or "hide" end -- у транспорті перша панель потрібна
    if bar.want ~= want then bar.want = want; RegisterStateDriver(bar, "visibility", want) end
end

local function Bar(key, name, prefix, n, size, columns, visible, page, own, most)
    local w, h = columns * (size + 3) - 3, math.ceil(n / columns) * (size + 3) - 3
    local bar = CreateFrame("Frame", "AmdirInterfaceBar_" .. key, UIParent, "SecureHandlerStateTemplate")
    bar:SetWidth(w); bar:SetHeight(h)
    bar:SetPoint("CENTER", A:Mover("bar_" .. key, name, w, h))
    bar.key, bar.prefix, bar.all, bar.page = key, prefix, {}, type(page) == "number" and page or nil
    for i = 1, most or n do
        local b = _G[prefix .. i]
        if own then
            b = b or CreateFrame("CheckButton", prefix .. i, bar, "ActionBarButtonTemplate")
            b:SetID(i)
        end
        bar.all[i] = b
        b:SetParent(bar)
        bar:SetFrameRef("b" .. i, b)
        Skin(b)
        if page then b:SetAttribute("statehidden", true); b:SetAttribute("showgrid", 100) end
        if db.down then b:RegisterForClicks("AnyDown") end
    end
    Shape(bar, n, size, columns)
    if page then
        if type(page) == "string" then
            bar:SetAttribute("_onstate-page", [[ self:SetAttribute("actionpage", tonumber(newstate)); control:ChildUpdate("page", newstate) ]])
            for _, b in ipairs(bar.all) do b:SetAttribute("_childupdate-page", [[ self:SetAttribute("actionpage", tonumber(message)) ]]) end
            RegisterStateDriver(bar, "page", page)
        else
            bar:SetAttribute("actionpage", page)
            for _, b in ipairs(bar.all) do b:SetAttribute("actionpage", page) end
        end
        slots[#slots + 1] = bar
    end
    bar.visible = visible
    Showing(bar)
    bars[#bars + 1] = bar
    return bar
end

---------------------------------------------------------------------------------------------------
-- Дальність: іконка червоніє цілком, а не лише підпис клавіші

local function Tint(b)
    if not b.amdirSkin or not b.action then return end
    local icon = _G[b:GetName() .. "Icon"]
    if IsActionInRange(b.action) == 0 then icon:SetVertexColor(0.85, 0.22, 0.18)
    else
        local ok, mana = IsUsableAction(b.action)
        if ok then icon:SetVertexColor(1, 1, 1) elseif mana then icon:SetVertexColor(0.35, 0.45, 0.95) else icon:SetVertexColor(0.38, 0.38, 0.40) end
    end
end

---------------------------------------------------------------------------------------------------
-- Мікроменю

-- Мікроменю: рідні малюнки кнопок гри без їхньої рамки, у нашій. Під мишкою й коли вікно відкрите - латунний край.
local U = "Interface\\Buttons\\UI-MicroButton-"
local MICRO = {
    { "CharacterMicroButton" }, { "SpellbookMicroButton", U .. "Spellbook-Up" }, { "TalentMicroButton", U .. "Talents-Up" }, { "AchievementMicroButton", U .. "Achievement-Up" },
    { "QuestLogMicroButton", U .. "Quest-Up" }, { "SocialsMicroButton", U .. "Socials-Up" }, { "PVPMicroButton" }, { "LFDMicroButton", U .. "LFG-Up" },
    { "AmdirCollectionsMicroButton", "Interface\\AddOns\\AmdirCollections\\Assets\\Interface\\Buttons\\UI-MicroButton-Collections-Up" }, { "MainMenuMicroButton", U .. "MainMenu-Up" }, { "HelpMicroButton", U .. "Help-Up" },
}
-- вирізка малюнка з файла 32x64; у портрета й емблем фракцій вона своя
local ART = { 4 / 32, 28 / 32, 31 / 64, 55 / 64 }
local HEAD, HORDE, ALLIANCE = { 0.08, 0.92, 0.08, 0.92 }, { 2 / 64, 38 / 64, 2 / 64, 38 / 64 }, { 2 / 64, 38 / 64, 3 / 64, 39 / 64 }
local function Art(name)
    if name == "CharacterMicroButton" then return HEAD end
    if name == "PVPMicroButton" then return UnitFactionGroup("player") == "Horde" and HORDE or ALLIANCE end
    return ART
end
local micro
local function PaintMicro(b)
    local open, dead = b:GetButtonState() == "PUSHED", b:IsEnabled() ~= 1
    local live = (open or b.amdirOver) and not dead
    if b.amdirIcon then
        b.amdirIcon:SetDesaturated(dead)
        local v = live and 1 or 0.9
        b.amdirIcon:SetVertexColor(v, v, v)
        b.amdirIcon:SetAlpha(dead and 0.3 or 1)
    end
    b.amdirRim:SetEdge(live and C.brass or C.black)
end
-- "Колекції" з клієнта Амдіру з'являються трохи згодом: місце для них тримаємо одразу
local function MicroList()
    local late, list = IsAddOnLoaded("AmdirCollectionsLauncher"), {}
    for _, v in ipairs(MICRO) do if _G[v[1]] or late and v[1] == "AmdirCollectionsMicroButton" then list[#list + 1] = v end end
    return list
end
function A.MicroCount() return #MicroList() end
local laying
local function LayoutMicro()
    if laying then return end
    laying = true
    local list = MicroList()
    if MainMenuBarPerformanceBar then MainMenuBarPerformanceBar:SetAlpha(0) end -- зелена смужка затримки, що звисала з-під меню
    local w, h = micro:GetWidth(), micro:GetHeight()
    -- кнопки квадратні, вільне місце ділимо між ними порівну
    local up = h > w -- стовпчиком
    if up then w, h = h, w end
    local size = math.min(h, (w - (#list - 1) * 2) / #list)
    local step = (w - size) / (#list - 1)
    local _, _, cols, own = A.MicroBox()
    if cols then size = own end
    for i, v in ipairs(list) do
        local name = v[1]
        local b = _G[name]
        if b then
            if b:GetParent() ~= micro then b:SetParent(micro) end
            if name == "AmdirCollectionsMicroButton" then b.__AmdirPosition = LayoutMicro end
            b:ClearAllPoints()
            b:SetWidth(size); b:SetHeight(size); A.FitName(b)
            b:SetHitRectInsets(0, 0, 0, 0)
            if cols then b:SetPoint("TOPLEFT", ((i - 1) % cols) * (size + 3), -math.floor((i - 1) / cols) * (size + 3))
            elseif up then b:SetPoint("TOP", 0, -(i - 1) * step) else b:SetPoint("LEFT", (i - 1) * step, 0) end
            b:Show()
            for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture" }) do
                local t = b[get](b)
                if t then t:SetAlpha(0) end
            end
            local hl = b:GetHighlightTexture()
            if hl then hl:SetTexture(1, 1, 1, 0.10); hl:ClearAllPoints(); hl:SetAllPoints() end
            if not b.amdirIcon then
                b.amdirBack = A.Fill(b, "BACKGROUND", C.raised)
                b.amdirBack:SetAllPoints()
                local icon
                if name == "CharacterMicroButton" then icon = MicroButtonPortrait
                elseif name == "PVPMicroButton" then
                    icon = b:CreateTexture(nil, "ARTWORK")
                    icon:SetTexture("Interface\\TargetingFrame\\UI-PVP-" .. (UnitFactionGroup("player") == "Horde" and "Horde" or "Alliance"))
                    if PVPMicroButtonTexture then PVPMicroButtonTexture:Hide() end -- не прозорість: після кліку гра повертає її
                    b.amdirBack:SetTexture(0.08, 0.075, 0.07) -- тло, як у решти малюнків
                else icon = b:CreateTexture(nil, "ARTWORK"); icon:SetTexture(v[2]) end
                b.amdirIcon = icon
                local rim = CreateFrame("Frame", nil, b)
                rim:SetAllPoints()
                A.Edge(rim, C.black, 1, 1, "OVERLAY")
                A.Shadow(rim, 4, 0.55)
                b.amdirRim = rim
            end
            -- "Колекції" перебудовують себе кілька разів: ховають чужі картинки й міняють обробники
            b.amdirBack:Show(); b.amdirIcon:Show()
            if b:GetScript("OnEnter") ~= b.amdirEnter then
                b:HookScript("OnEnter", function(f) f.amdirOver = true; PaintMicro(f) end)
                b:HookScript("OnLeave", function(f) f.amdirOver = nil; PaintMicro(f) end)
                b.amdirEnter = b:GetScript("OnEnter")
            end
            b.amdirIcon:ClearAllPoints(); b.amdirIcon:SetAllPoints(b)
            b.amdirIcon:SetTexCoord(unpack(Art(name)))
            PaintMicro(b)
        end
    end
    laying = nil
end

---------------------------------------------------------------------------------------------------

function A.TurnMicro() A.db.bars.microcols, A.db.bars.microw = 0, 0; A.Relayout() end
function A.CountChanged() -- повзунок уже записав нове число
    local n = A.db.bars.count
    local have = 0
    for _, bar in ipairs(bars) do for i, def in ipairs(A.BARS) do if def.key == bar.key and not bar.off then have = math.max(have, i) end end end
    A.db.bars.count = have
    A.SetBarCount(n)
end

-- Тотеми: гра сама ставить кнопки в ряд, стовпчик складаємо вслід за нею.
function A.Totems()
    local function Slots(prefix, first)
        local up = A.BarOwn("totems").up
        for i = first + 1, first + 3 do
            local b, prev = _G[prefix .. i], _G[prefix .. (i - 1)]
            b:ClearAllPoints()
            if up then b:SetPoint("BOTTOM", prev, "TOP", 0, 8) else b:SetPoint("LEFT", prev, "RIGHT", 8, 0) end
        end
    end
    local function Place()
        local _, _, scale, up = A.TotemBox()
        MultiCastActionBarFrame:SetScale(scale)
        MultiCastActionBarFrame:SetWidth(up and 38 or 230); MultiCastActionBarFrame:SetHeight(up and 230 or 38)
        local at = MultiCastSummonSpellButton:IsShown() and 41 or 3
        for i = 1, 3 do
            _G["MultiCastActionPage" .. i]:SetPoint("BOTTOMLEFT", MultiCastActionBarFrame, "BOTTOMLEFT", up and 3 or at, up and at or 3)
            Slots("MultiCastActionButton", (i - 1) * 4 + 1)
        end
        MultiCastSlotButton1:SetPoint("BOTTOMLEFT", MultiCastActionBarFrame, "BOTTOMLEFT", up and 3 or at, up and at or 3)
        Slots("MultiCastSlotButton", 1)
        local last = _G["MultiCastSlotButton" .. (MultiCastActionBarFrame.numActiveSlots or 0)]
        if last then
            MultiCastRecallSpellButton:ClearAllPoints()
            if up then MultiCastRecallSpellButton:SetPoint("BOTTOM", last, "TOP", 0, 8) else MultiCastRecallSpellButton:SetPoint("LEFT", last, "RIGHT", 8, 0) end
        end
    end
    local function Later() A.Safe("totems", Place) end
    hooksecurefunc("MultiCastSummonSpellButton_Update", Later)
    hooksecurefunc("MultiCastRecallSpellButton_Update", Later)
    -- у стовпчику вибір тотема відкривається вбік, а не поверх сусідніх кнопок
    local function Side(f)
        if not f.parent then return end
        f:ClearAllPoints()
        if not A.BarOwn("totems").up then f:SetPoint("BOTTOM", f.parent, "TOP")
        elseif (f.parent:GetCenter() or 0) * f.parent:GetEffectiveScale() < UIParent:GetWidth() * UIParent:GetEffectiveScale() / 2 then f:SetPoint("BOTTOMLEFT", f.parent, "BOTTOMRIGHT")
        else f:SetPoint("BOTTOMRIGHT", f.parent, "BOTTOMLEFT") end
    end
    hooksecurefunc("MultiCastFlyoutFrame_ToggleFlyout", Side)
    hooksecurefunc("MultiCastFlyoutFrameOpenButton_Show", Side)
    A.OnPlan(Later)
    Later()
end

A:Module("bars", {
    name = "Панелі дій", tip = "До десяти панелей, улюбленець, стійки, мікроменю. Твої заклинання й клавіші лишаються на місцях.",
    rivals = { "Bartender4", "Dominos", "Macaroon", "RazerNaga" },
    options = {
        { key = "low", type = "slider", text = "Відступ від низу", min = 0, max = 60, step = 1, default = 4, apply = "Relayout", tip = "0 - панелі, чат і меню лежать на самому краю екрана." },
        { key = "microw", default = 0 }, { key = "microv", type = "switch", text = "Меню стовпчиком", default = false, apply = "TurnMicro", tip = "Мікроменю стоїть вертикально. Стовпці, ряди й розмір кнопок - правим кліком у режимі редагування." }, { key = "microcols", default = 0 }, { key = "micros", default = 24 }, { key = "bagcols", default = 5 }, { key = "bagsize", default = 27 }, { key = "count", type = "slider", text = "Скільки панелей", min = 1, max = #A.BARS, step = 1, default = 5, apply = "CountChanged", tip = "Найбільше від 6 до 10, залежно від класу: частину комірок займають подоби або стійки." }, { key = "size", default = 34 }, { key = "style", default = "classic" }, { key = "own", default = {} }, { key = "gone", default = {} },
        { key = "fade", type = "switch", text = "Стовпчики праворуч лише під мишкою", default = false, reload = true },
        { key = "empty", type = "switch", text = "Порожні комірки", default = true, reload = true, tip = "Показувати комірки, в які ще нічого не покладено. Нижній ряд видно завжди." },
        { key = "keys", type = "switch", text = "Підписи клавіш", default = true, reload = true },
        { key = "macros", type = "switch", text = "Назви макросів", default = false, reload = true },
        { key = "down", type = "switch", text = "Спрацьовувати на натисканні", default = false, reload = true, tip = "Заклинання йде, щойно клавішу натиснуто, а не коли відпущено." },
    },
    Page = function(p, y, w, Changed) A.BarsPage(p, y, w, Changed) end,
    Enable = function(_, d)
        db = d
        -- Прибрати ігрове полотно
        for _, name in ipairs({ "MainMenuBar", "BonusActionBarFrame", "VehicleMenuBar", "ShapeshiftBarFrame", "PetActionBarFrame", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft" }) do
            _G[name]:SetParent(A.Hidden)
        end
        MainMenuBar:UnregisterAllEvents()
        MainMenuBar:RegisterEvent("KNOWN_CURRENCY_TYPES_UPDATE"); MainMenuBar:RegisterEvent("CURRENCY_DISPLAY_UPDATE")
        MainMenuExpBar:UnregisterAllEvents(); ReputationWatchBar:UnregisterAllEvents()
        VehicleMenuBar:UnregisterAllEvents(); BonusActionBarFrame:UnregisterAllEvents()
        for _, name in ipairs({ "MultiBarBottomLeft", "MultiBarRight", "ShapeshiftBarFrame", "PossessBarFrame", "MultiCastActionBarFrame", "PETACTIONBAR_YPOS" }) do UIPARENT_MANAGED_FRAME_POSITIONS[name] = nil end

        local s, forms = A.plan.bar_main.size, ""
        if A.CLASS == "DRUID" then forms = "[bonusbar:1,nostealth] 7; [bonusbar:1,stealth] 7; [bonusbar:2] 8; [bonusbar:3] 9; [bonusbar:4] 10; "
        elseif A.CLASS == "WARRIOR" then forms = "[bonusbar:1] 7; [bonusbar:2] 8; [bonusbar:3] 9; "
        elseif A.CLASS == "PRIEST" then forms = "[bonusbar:1] 7; "
        elseif A.CLASS == "ROGUE" then forms = "[bonusbar:1] 7; [bonusbar:2] 7; "
        elseif A.CLASS == "WARLOCK" then forms = "[form:2] 7; " end
        local paging = "[bonusbar:5] 11; [bar:2] 2; [bar:3] 3; [bar:4] 4; [bar:5] 5; [bar:6] 6; " .. forms .. "1"
        local main
        local function Make(i)
            local def, r = A.BARS[i], A.plan["bar_" .. A.BARS[i].key]
            local bar = Bar(def.key, "Панель " .. i, def.prefix, r.n, r.size, r.cols, i == 1 and "show" or "[bonusbar:5] hide; show", def.page or paging, def.own, 12)
            Fade(bar, r.fade)
            for _, b in ipairs(bar.all) do
                local t = b:GetNormalTexture()
                if t then t:SetTexture(nil); t:SetAlpha(0) end
            end
            main = main or bar
        end
        for i = 1, A.BarCount() do Make(i) end
        Grid()
        A:On("ACTIONBAR_SHOWGRID", function() A.Safe("grid", function() Grid(true) end) end)
        A:On("ACTIONBAR_HIDEGRID ACTIONBAR_SLOT_CHANGED PLAYER_ENTERING_WORLD", function() A.After("grid", 0.1, function() A.Safe("grid", function() Grid(GetCursorInfo() ~= nil) end) end) end)

        local function Small(key, name, prefix, visible)
            local _, _, cols, size, n = A.SmallBar(key)
            return Bar(key, name, prefix, n, size, cols, visible, nil, nil, 10)
        end
        if A.CLASS ~= "SHAMAN" and A.CLASS ~= "MAGE" then
            Small("stance", "Стійки", "ShapeshiftButton", "[bonusbar:5] hide; show")
            -- нова стійка чи подоба: панель росте разом із ними
            local forms = GetNumShapeshiftForms()
            A:On("UPDATE_SHAPESHIFT_FORMS PLAYER_ENTERING_WORLD", function() A.After("forms", 0.5, function() A.Safe("forms", function()
                if GetNumShapeshiftForms() ~= forms then forms = GetNumShapeshiftForms(); A.Relayout() end
            end) end) end)
        end
        Small("pet", "Панель улюбленця", "PetActionButton", "[bonusbar:5] hide; [target=pet,exists] show; hide")
        PetActionBarFrame.showgrid = 1

        -- Тотеми шамана
        if A.CLASS == "SHAMAN" and MultiCastActionBarFrame then
            local m = A:Mover("totems", "Тотеми", 230, 38)
            MultiCastActionBarFrame:SetParent(UIParent)
            MultiCastActionBarFrame:SetScript("OnUpdate", nil)
            MultiCastActionBarFrame:ClearAllPoints()
            MultiCastActionBarFrame:SetPoint("BOTTOMLEFT", m)
            A.Totems()
            A.After("totemspot", 1, function() A.Settle(m) end)
        end
        -- Контроль над чужою істотою
        PossessBarFrame:SetParent(UIParent)
        PossessBarFrame:ClearAllPoints()
        PossessBarFrame:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, A.plan.low + s + 11)

        -- Вийти з транспорту
        local leave = A.Button(UIParent, 118, 24, "Вийти", function() VehicleExit() end, "Вийти з транспорту"):Kind("gold")
        leave:SetPoint("BOTTOM", main, "TOP", 0, 10)
        leave:Hide()
        A:On("UNIT_ENTERED_VEHICLE UNIT_EXITED_VEHICLE UNIT_ENTERING_VEHICLE VEHICLE_UPDATE PLAYER_ENTERING_WORLD", function() if CanExitVehicle() then leave:Show() else leave:Hide() end end)

        -- Вигляд, який гра щоразу малює наново
        hooksecurefunc("ActionButton_Update", function(b) if b.amdirNormal then b.amdirNormal:SetTexture(nil); b.amdirNormal:SetAlpha(0) end end)
        hooksecurefunc("ActionButton_ShowGrid", function(b) if b.amdirNormal then b.amdirNormal:SetAlpha(0) end end)
        hooksecurefunc("PetActionBar_Update", function() for i = 1, 10 do local t = _G["PetActionButton" .. i]:GetNormalTexture(); if t then t:SetTexture(nil); t:SetAlpha(0) end end end)
        hooksecurefunc("ShapeshiftBar_Update", function()
            for _, bar in ipairs(bars) do if bar.prefix == "ShapeshiftButton" then A.Safe("stance", function() Arrange(bar, bar.size, bar.columns) end) end end
        end)
        hooksecurefunc("ActionButton_UpdateHotkeys", function(b)
            local hotkey, prefix, i = _G[b:GetName() .. "HotKey"], b:GetName():match("^(.-Button)(%d+)$")
            if prefix and prefix:find("^MultiCast") or b == MultiCastSummonSpellButton or b == MultiCastRecallSpellButton then
                local key = b.buttonType and GetBindingKey(b.buttonType .. (b.buttonIndex or b:GetID()))
                hotkey:SetFont(A.TEXT, 11, "OUTLINE"); hotkey:SetText(A.ShortKey(key)); hotkey:SetAlpha(db.keys and 1 or 0)
                if key then hotkey:Show() else hotkey:Hide() end
                return
            end
            if not b.amdirSkin or not prefix then return end
            local key = GetBindingKey(A.Command({ prefix = prefix }, i))
            hotkey:ClearAllPoints()
            hotkey:SetPoint("TOPRIGHT", 0, -2)
            hotkey:SetText(A.ShortKey(key))
            if key then hotkey:Show() else hotkey:Hide() end
        end)
        hooksecurefunc("ActionButton_UpdateUsable", Tint)
        hooksecurefunc("ActionButton_OnUpdate", function(b) if b.rangeTimer == TOOLTIP_UPDATE_TIME then Tint(b) end end)
        for _, bar in ipairs(bars) do
            for _, b in ipairs(bar.all) do
                local t = b:GetNormalTexture()
                if t then t:SetTexture(nil); t:SetAlpha(0) end
                if b.action then Tint(b) end
            end
        end
        Rebind()
        A:On("UPDATE_BINDINGS", function() A.Safe("bind", Rebind) end)

        micro = CreateFrame("Frame", "AmdirInterfaceMicro", UIParent)
        local at = A.plan.micro
        micro:SetWidth(at.w); micro:SetHeight(at.h)
        micro:SetPoint("CENTER", A:Mover("micro", "Меню", at.w, at.h))
        LayoutMicro()
        hooksecurefunc("UpdateMicroButtons", LayoutMicro)
        hooksecurefunc("VehicleMenuBar_MoveMicroButtons", LayoutMicro)
        -- останню кнопку ряду переставили - ставимо все назад тієї ж миті, щоб меню не стрибало
        hooksecurefunc(HelpMicroButton, "Show", LayoutMicro)
        hooksecurefunc("CharacterMicroButton_SetPushed", LayoutMicro)
        hooksecurefunc("CharacterMicroButton_SetNormal", LayoutMicro)
        local function Extra()
            if A.Gone("micro") then micro:Hide() else micro:Show() end
            if A.byKey.totems and MultiCastActionBarFrame then MultiCastActionBarFrame:SetParent(A.Gone("totems") and A.Hidden or UIParent) end
        end
        Extra()
        A.OnPlan(function()
            -- додали або прибрали панель
            local have, new = {}, false
            for _, bar in ipairs(bars) do have[bar.key] = bar end
            for i, def in ipairs(A.BARS) do
                local bar, off = have[def.key], i > A.BarCount()
                if bar and (bar.off or false) ~= off then
                    bar.off = off
                    A.HoldMover("bar_" .. def.key, off)
                elseif not bar and not off then Make(i); A.HoldMover("bar_" .. def.key, false); new = true end
            end
            if new then Rebind() end
            if A.BarsUse then A.BarsUse() end
            if A.CLASS ~= "SHAMAN" and A.CLASS ~= "MAGE" then A.HoldMover("bar_stance", GetNumShapeshiftForms() == 0) end
            for _, bar in ipairs(bars) do
                Showing(bar)
                local r = A.plan["bar_" .. bar.key]
                if r and r.cols then Shape(bar, r.n, r.size, r.cols); Fade(bar, r.fade)
                elseif r then local _, _, cols, size, n = A.SmallBar(bar.key); Shape(bar, n, size, cols) end
            end
            Grid()
            micro:SetWidth(A.plan.micro.w); micro:SetHeight(A.plan.micro.h)
            LayoutMicro()
            Extra()
        end)
        for _, wait in ipairs({ 1, 3, 7 }) do A.After("micro" .. wait, wait, LayoutMicro) end

        -- Комірки сумок, якщо власної сумки немає
        if not A.db.on.bags or A:Rival(A.modules.bags) then
            local w, h = A.BagBox()
            local m = A:Mover("bagbar", "Сумки", w, h, "BOTTOMRIGHT", -14, (A.plan.micro.y or 0) + 26)
            local list = {}
            -- рюкзак у правому нижньому кутку, решта ліворуч і вгору від нього
            m.Fit = function()
                local w, h, cols, size = A.BagBox()
                m:SetWidth(w); m:SetHeight(h)
                for i, b in ipairs(list) do
                    b:SetParent(A.Gone("bagbar") and A.Hidden or UIParent)
                    b:ClearAllPoints()
                    b:SetWidth(size); b:SetHeight(size); A.FitName(b)
                    b:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", -((i - 1) % cols) * (size + 3), math.floor((i - 1) / cols) * (size + 3))
                end
            end
            for i, name in ipairs({ "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot" }) do
                local b = _G[name]
                b:SetParent(UIParent)
                list[i] = b
                A.SkinItem(b)
            end
            m:Fit()
        end
    end,
})

-- Комірка речі: сумка, банк, спорядження.
function A.SkinItem(b)
    if b.amdirSkin then return end
    b.amdirSkin = true
    local name = b:GetName()
    local icon, normal, count = _G[name .. "IconTexture"], b:GetNormalTexture(), _G[name .. "Count"]
    A.Fill(b, "BACKGROUND", C.ink, 0.85):SetAllPoints()
    if icon then A.Crop(icon); icon:ClearAllPoints(); icon:SetAllPoints() end
    if normal then normal:SetTexture(nil); normal:SetAlpha(0); b.SetNormalTexture = A.Dummy end
    A.Edge(b, C.line, 1, 0, "OVERLAY")
    local h, p = b:GetHighlightTexture(), b:GetPushedTexture()
    if h then h:SetTexture(1, 1, 1, 0.16); h:SetAllPoints() end
    if p then p:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.3); p:SetAllPoints() end
    local ch = b.GetCheckedTexture and b:GetCheckedTexture()
    if ch then ch:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.3); ch:SetAllPoints() end
    if count then count:SetFont(A.TEXT, 12, "OUTLINE"); count:ClearAllPoints(); count:SetPoint("BOTTOMRIGHT", -1, 2) end
end
