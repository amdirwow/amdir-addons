-- Amdir Interface: лічильник бою. Сам рахунок - Skada з теки AmdirInterface_Skada (збирає tools/embed_skada.py), вантажиться лише коли модуль увімкнений.
local _, A = ...
local C = A.C

local OWN = "AmdirInterface_Skada"
-- Кличемо до розставлення: йому треба знати, чи є лічильник.
function A.LoadMeter()
    if not A.db.on.meter or IsAddOnLoaded("Skada") then return end
    EnableAddOn(OWN)
    LoadAddOn(OWN)
end
function A.MeterOn() return A.db.on.meter and A.db.meter.place and IsAddOnLoaded(OWN) and Skada and true or false end

A:Module("meter", {
    name = "Лічильник", tip = "Шкода, зцілення, бос, смерті й решта вкладками в одному вікні. Усередині - Skada, її меню під шестернею.", rivals = { "Skada" },
    options = {
        { key = "details", type = "switch", text = "Подробиці у «Усе»", default = true, apply = "MeterDetails", tip = "Закляття й цілі кожного гравця не лише за один бій, а й за всі разом. Збираються з наступного бою. Займає більше пам'яті." },
        { key = "folded", default = false },
        { key = "place", type = "switch", text = "Ставити на наше місце", default = true, reload = true, tip = "Вимкни, щоб поставити вікно самому." },
        { key = "tabs", type = "switch", text = "Вкладки над вікном", default = true, reload = true, tip = "Шкода, лікування, бос, смерті й решта в одному вікні. Наведи на вкладку - побачиш перші рядки, не перемикаючи." },
        { key = "same", type = "switch", text = "Розмір як у чату", default = true, reload = true },
        { key = "pair", type = "switch", text = "Друге вікно поруч", default = false, reload = true, tip = "Якщо в лічильнику є друге вікно, обидва поділять місце навпіл. Створити його можна в меню лічильника." },
        { key = "w", type = "slider", text = "Ширина", min = 200, max = 640, step = 10, default = 340, reload = true },
        { key = "h", type = "slider", text = "Висота", min = 80, max = 420, step = 10, default = 140, reload = true },
        { key = "row", type = "slider", text = "Висота рядка", min = 12, max = 28, step = 1, default = 17, apply = "RefreshMeter" },
        { key = "font", type = "slider", text = "Розмір шрифту", min = 9, max = 18, step = 1, default = 12, apply = "RefreshMeter" },
        { key = "back", type = "slider", text = "Тло, %", min = 0, max = 100, step = 5, default = 70, apply = "RefreshMeter" },
    },
    Page = function(p, y, w)
        if A.modules.meter.rival or not A.db.on.meter or Skada then return end
        local t = A.Text(p, 12, C.brass)
        t:SetPoint("TOPLEFT", 0, y); t:SetWidth(w)
        t:SetText("Лічильник не запустився: поруч з текою AmdirInterface має лежати AmdirInterface_Skada.")
    end,
    Enable = function(_, db)
        if not Skada then return end
        -- без цього Skada в «Усе» пам'ятає лише суми, і клік по гравцеві нічого не відкриває
        function A.MeterDetails() Skada.profile.totalidc = db.details or nil end
        if IsAddOnLoaded(OWN) and Skada.profile then A.MeterDetails() end
        local display = Skada:GetModule("BarDisplay", true) or Skada:GetModule("Bar Display", true) -- назва різна в різних версіях
        if not display then return end
        local m
        if db.place then
            local r = A.plan.meter
            m = A:Mover("meter", "Skada", r.w, r.h, "BOTTOMRIGHT", -6, 30)
            A.meterMover = m
        end

        -- колір смуг підставляємо лише на час гри, у налаштування Skada він не потрапляє
        local CALM, colors = { r = 0.33, g = 0.26, b = 0.13, a = 1 }, {}
        A:On("PLAYER_LOGOUT", function() for p, was in pairs(colors) do p.barcolor = was or nil end end)

        local function Skin(win)
            local g = win.bargroup
            if not g or not win.db or win.db.display ~= "bar" then return end
            local index
            for i, v in ipairs(Skada:GetWindows()) do if v == win then index = i end end
            if not g.amdirPanel then
                local f = CreateFrame("Frame", nil, g)
                f:SetAllPoints(g)
                A.Panel(f, 1)
                f.head = A.Fill(f, "BORDER", C.raised, 0.55)
                f.head:SetAllPoints(g.button)
                g.amdirPanel = f
                -- кольори класів трохи темніші, щоб написи читались і на білому, і на жовтому
                local wait = 1
                f:SetScript("OnUpdate", function(_, e)
                    wait = wait + e
                    if wait < 0.3 then return end
                    wait = 0
                    for _, bar in pairs(g:GetBars() or {}) do
                        local t = bar.fg or bar.texture
                        if type(t) == "table" and t.SetAlpha then t:SetAlpha(0.62) end
                        for _, k in ipairs({ "label", "timerLabel" }) do if bar[k] and bar[k].SetShadowOffset then bar[k]:SetShadowOffset(1, -1); bar[k]:SetShadowColor(0, 0, 0, 1) end end
                    end
                end)
            end
            local f, a = g.amdirPanel, db.back / 100
            f:SetFrameLevel(math.max(0, g:GetFrameLevel() - 1))
            f.bg:SetAlpha(a); f.shadow:SetAlpha(a); f.head:SetAlpha(a)
            f:SetEdge(C.line, db.back > 0 and 1 or 0)
            g:SetBackdrop(nil); g.button:SetBackdrop(nil)
            for _, t in ipairs({ g, g.button }) do if t.borderFrame then t.borderFrame:SetBackdrop(nil) end end
            g:SetTexture(A.BAR)
            g:SetBarBackgroundColor(C.panel[1], C.panel[2], C.panel[3], 0.55 * a)
            g:SetFont(A.TEXT, db.font, "", A.TEXT, db.font, "")
            -- смуги без кольору класу (список режимів, закляття) - у наш латунний тон, а не сині
            local p = win.db
            if p.barcolor ~= CALM then colors[p] = p.barcolor or false; p.barcolor = CALM end
            if g.UnsetAllColors then g:UnsetAllColors(); g:SetColorAt(0, CALM.r, CALM.g, CALM.b, 1) elseif g.SetColor then g:SetColor(CALM.r, CALM.g, CALM.b, 1) end
            g:SetSpacing(1)
            g:SetBarHeight(db.row)
            g.button:SetHeight(22)
            local title = g.TitleFont or _G["TitleFont" .. win.db.name]
            if title then title:SetFont(A.TEXT, 12); title:SetTextColor(1, 0.86, 0.52); title:SetShadowOffset(1, -1); title:SetShadowColor(0, 0, 0, 0.9) end
            if g.amdirAway and not (m and db.folded) then
                g:SetParent(UIParent); g:SetFrameStrata(g.amdirAway); g.amdirAway = nil
                if g.amdirTabs then g.amdirTabs:SetParent(g) end
            end
            local pair = db.pair and #Skada:GetWindows() > 1
            if m and (index == 1 or pair and index == 2) then
                local w = pair and (m:GetWidth() - 3) / 2 or m:GetWidth()
                g:SetScale(1)
                g:Lock() -- рухає його наш тримач
                if not g.amdirStick then
                    -- клік по заголовку закріпленого вікна Skada вважає розтягуванням, а після нього ставить вікно на власне місце
                    g.amdirStick = true
                    g.StartSizing, g.StartMoving = A.Dummy, A.Dummy
                    local function Back() if not g.amdirPut then A.After("meterstick", 0, A.RefreshMeter) end end
                    hooksecurefunc(g, "SetPoint", Back); hooksecurefunc(g, "StopMovingOrSizing", Back)
                end
                g.amdirPut = true
                -- кнопки розміру й розтягування лягали на вкладки
                for _, f in ipairs({ "SetDisableResize", "SetDisableStretch" }) do if g[f] then g[f](g, true) end end
                if g.SetEnableStretch then g:SetEnableStretch(false) end
                local tabs = db.tabs and A.TABS_H or 0
                g:SetWidth(w); g:SetHeight(m:GetHeight() - tabs); g:SetLength(w)
                g:ClearAllPoints()
                g:SetPoint(index == 1 and "BOTTOMLEFT" or "BOTTOMRIGHT", m)
                if db.folded then
                    -- згорнуто: вікно ховаємо разом із батьком, хоч би що робила Skada, лишається рядок вкладок
                    g.amdirAway = g.amdirAway or g:GetFrameStrata()
                    g:SetParent(A.Hidden)
                    if index == 1 then
                        A.MeterTabs(win, m:GetWidth())
                        local f, _, y = g.amdirTabs, m:GetCenter()
                        local side = (y or 0) > UIParent:GetHeight() / 2 and "TOP" or "BOTTOM"
                        f:SetParent(UIParent); f:SetFrameStrata(g.amdirAway)
                        f:ClearAllPoints(); f:SetPoint(side .. "LEFT", m); f:SetPoint(side .. "RIGHT", m)
                        if not g:IsShown() then f:Hide() end
                        if not g.amdirFold then
                            g.amdirFold = true
                            for _, how in ipairs({ "Show", "Hide" }) do hooksecurefunc(g, how, function() if g.amdirAway and g.amdirTabs then g.amdirTabs[how](g.amdirTabs) end end) end
                        end
                    elseif g.amdirTabs then g.amdirTabs:Hide() end
                elseif db.tabs then A.MeterTabs(win, w) elseif g.amdirTabs then g.amdirTabs:Hide() end
                g.amdirPut = nil
            end
            if g.GuessMaxBars and g.SortBars then local n = g:GuessMaxBars(); if n then g:SetMaxBars(n) end; g:SortBars() end
        end
        hooksecurefunc(display, "ApplySettings", function(_, win) if win then Skin(win) end end)
        function A.RefreshMeter() for _, win in ipairs(Skada:GetWindows()) do Skin(win) end end
        A.OnPlan(A.RefreshMeter)
        if m then function A.FoldMeter(on) db.folded = on and true or false; A.RefreshMeter() end end
        A.RefreshMeter()
        A.After("meter", 1, A.RefreshMeter) -- Skada домальовує вікна трохи пізніше
    end,
})
for _, t in ipairs(A.METER_TABS) do
    tinsert(A.modules.meter.options, { key = "tab_" .. t.id, type = "switch", text = "Вкладка: " .. A.Lower(t.text), default = t.on or false, apply = "RefreshMeter", tip = t.tip })
end
