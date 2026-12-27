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
        { key = "copyrows", default = 10 }, { key = "copy_damage", default = true }, { key = "copy_boss", default = true }, { key = "copy_heal", default = true },
        { key = "place", type = "switch", text = "Ставити на наше місце", default = true, reload = true, tip = "Навіть тоді вікно можна відтягнути за заголовок і розтягнути за вкладки, край чи кут, а потім повернути кнопкою зі стрілкою." },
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

        -- Вільне вікно: заголовок рухає, рядок вкладок, краї й кути розтягують. Тримач m лишається на місці, тож сусіди не рухаються.
        local free
        if m then
            free = CreateFrame("Frame", "AmdirInterfaceMeterFree", UIParent)
            free:SetMovable(true); free:SetResizable(true); free:SetClampedToScreen(true)
            free:SetMinResize(200, 80); free:SetMaxResize(1200, 1000)
            local function Stand()
                local l = db.loose
                free:ClearAllPoints()
                free:SetWidth(l.w); free:SetHeight(l.h)
                free:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l.x, l.y)
            end
            function A.LooseMeter(on)
                if on and not db.loose then db.loose = { x = m:GetLeft(), y = m:GetBottom(), w = m:GetWidth(), h = m:GetHeight() } elseif not on then db.loose = nil end
                if on then Stand() end
                A.RefreshMeter()
            end
            if db.loose then Stand() end
            local busy
            local function Stop()
                if not busy then return end
                busy = nil
                free:StopMovingOrSizing(); free:SetUserPlaced(false)
                if db.loose then db.loose = { x = free:GetLeft(), y = free:GetBottom(), w = free:GetWidth(), h = free:GetHeight() }; Stand() end
                A.RefreshMeter()
            end
            local function Start(side)
                if A.unlocked then return end -- у режимі редагування рухає тримач
                if side and db.folded then return end
                A.LooseMeter(true)
                busy = true
                GameTooltip:Hide()
                if side then free:StartSizing(side) else free:StartMoving() end
            end
            free:SetScript("OnSizeChanged", function() if busy then A.After("meterfree", 0.03, A.RefreshMeter) end end)
            function A.MeterDrag(f, side)
                f:RegisterForDrag("LeftButton")
                f:SetScript("OnDragStart", function() Start(not db.folded and side or nil) end) -- згорнуте лише рухаємо
                f:SetScript("OnDragStop", Stop)
                f:HookScript("OnHide", Stop)
            end
            function A.MeterEdges(g, top)
                for _, e in ipairs({ { "LEFT", "TOPLEFT", -2, "BOTTOMLEFT", -2 }, { "RIGHT", "TOPRIGHT", 2, "BOTTOMRIGHT", 2 }, { "TOP", "TOPLEFT", 0, "TOPRIGHT", 0 }, { "BOTTOM", "BOTTOMLEFT", 0, "BOTTOMRIGHT", 0 }, { "BOTTOMRIGHT" }, { "TOPRIGHT" } }) do
                    local side = e[1]
                    local b = CreateFrame("Button", nil, g)
                    b:SetFrameLevel(g:GetFrameLevel() + (e[2] and 20 or 22))
                    local t = A.Fill(b, "OVERLAY", C.brass, 0.9)
                    if e[2] then
                        local up = side == "TOP" and top or 0
                        b:SetPoint(e[2], g, e[2], e[3], (e[2]:find("TOP") and (side == "TOP" and up + 2 or top) or side == "BOTTOM" and -2 or 0))
                        b:SetPoint(e[4], g, e[4], e[5], (e[4]:find("TOP") and up + 2 or side == "BOTTOM" and -2 or 0))
                        if side == "LEFT" or side == "RIGHT" then b:SetWidth(7) else b:SetHeight(7) end
                        t:SetAllPoints()
                    else
                        b:SetWidth(16); b:SetHeight(16); b:SetPoint(side, g, side, 2, side == "TOPRIGHT" and top + 2 or -2)
                        t:SetPoint(side); t:SetWidth(8); t:SetHeight(8)
                    end
                    local calm = e[2] and 0 or 0.45 -- кути видно завжди: за них і тягнуть
                    t:SetAlpha(calm)
                    b:SetScript("OnEnter", function() t:SetAlpha(1) end); b:SetScript("OnLeave", function() t:SetAlpha(calm) end)
                    b:SetScript("OnMouseDown", function(_, button) if button == "LeftButton" then Start(side) end end)
                    b:SetScript("OnMouseUp", Stop); b:SetScript("OnHide", Stop)
                end
            end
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
                local m = db.loose and free or m
                local w = pair and (m:GetWidth() - 3) / 2 or m:GetWidth()
                -- відтягнуте вікно лягає поверх панелей, щоб його було видно цілком
                if db.loose then g.amdirUnder = g.amdirUnder or g:GetFrameStrata(); if not db.folded then g:SetFrameStrata("HIGH") end
                elseif g.amdirUnder then g:SetFrameStrata(g.amdirUnder); g.amdirUnder = nil end
                if not g.amdirEdges then g.amdirEdges = true; A.MeterDrag(g.button); A.MeterEdges(g, db.tabs and A.TABS_H or 0) end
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
