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
        { key = "details", type = "switch", text = "Подробиці у «Усе»", default = true, apply = "MeterDetails", tip = "Заклинання й цілі кожного гравця не лише за один бій, а й за всі разом. Збираються з наступного бою. Займає більше пам'яті." },
        { key = "folded", default = false },
        { key = "copyrows", default = 10 }, { key = "copy_damage", default = true }, { key = "copy_boss", default = true }, { key = "copy_heal", default = true },
        { key = "place", type = "switch", text = "Ставити на наше місце", default = true, reload = true, tip = "Навіть тоді вікно можна відтягнути за заголовок і розтягнути за вкладки, край чи кут, а потім повернути кнопкою зі стрілкою." },
        { key = "tabs", type = "switch", text = "Вкладки над вікном", default = true, reload = true, tip = "Шкода, лікування, бос, смерті й решта в одному вікні. Наведи на вкладку - побачиш перші рядки, не перемикаючи." },
        { key = "same", type = "switch", text = "Розмір як у чату", default = true, reload = true },
        { key = "pair", type = "switch", text = "Друге вікно поруч", default = false, reload = true, tip = "Якщо в лічильнику є друге вікно, обидва поділять місце навпіл. Створити його можна в меню лічильника." },
        { key = "w", type = "slider", text = "Ширина", min = 200, max = 1200, step = 10, default = 340, reload = true },
        { key = "h", type = "slider", text = "Висота", min = 80, max = 1000, step = 10, default = 140, reload = true },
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
            local l = db.loose
            if l then -- до 1.10.3 відтягнуте вікно жило окремо від свого тримача
                A.Hold()
                local hold = A.db.hold
                hold.at.meter = A.db.pos.meter or hold.at.meter
                db.home = { w = r.w, h = r.h, old = hold.old }
                hold.old, db.loose = nil, nil
                db.same, db.w, db.h = false, math.floor(l.w + 0.5), math.floor(l.h + 0.5)
                A.db.pos.meter = { "BOTTOMLEFT", l.x, l.y }
                r.w, r.h = db.w, db.h
            end
            m = A:Mover("meter", "Skada", r.w, r.h, "BOTTOMRIGHT", -6, 30)
            A.meterMover = m
        end

        -- Заголовок рухає, рядок вкладок, краї й кути розтягують - той самий тримач, що і в режимі редагування. Сусідів фіксує A.Hold.
        -- Рахуємо від мишки самі: ігрове StartSizing на найменшому розмірі починає возити вікно по екрану.
        if m then
            local LOW_W, LOW_H, drag = 200, 80, nil
            local driver = CreateFrame("Frame", nil, UIParent)
            driver:Hide()
            local function Clamp(v, low, high) return math.max(low, math.min(high, v)) end
            local function Past(v) return v > 8 and v - 8 or v < -8 and v + 8 or 0 end
            local function Strip() return db.tabs and A.TABS_H or 22 end
            function A.MeterMoved() return A.db.pos.meter and true or false end
            local function Apply()
                if InCombatLockdown() then m:SetWidth(db.w); m:SetHeight(db.h); A:PlaceMover(m) else A.Relayout() end
                A.RefreshMeter()
            end
            function A.MeterHome()
                local home, hold = db.home, A.db.hold
                A.db.pos.meter, db.home = nil, nil
                if hold and not home then hold.at.meter = nil end
                if home then db.w, db.h = home.w, home.h; if hold then hold.old = home.old end end
                Apply()
            end
            local function Move()
                local d, k, x, y = drag, UIParent:GetEffectiveScale(), GetCursorPosition()
                x, y = x / k - d.x, y / k - d.y
                if x == d.dx and y == d.dy then return end
                d.dx, d.dy = x, y
                if not d.moved then d.moved = true; A.Hold() end
                if d.soft == "x" then x = Past(x) elseif d.soft == "y" then y = Past(y) end
                local l, b, w, h, W, H = d.l, d.b, d.w, d.h, UIParent:GetWidth(), UIParent:GetHeight()
                local side = d.side
                if not side then
                    l = Clamp(l + x, 0, W - w)
                    if db.folded then
                        local up = db.foldtop and h - Strip() or 0
                        b = Clamp(b + up + y, 0, H - Strip()) - up
                    else b = Clamp(b + y, 0, H - h) end
                else
                    local right, top = l + w, b + h
                    if side:find("LEFT") then w = Clamp(w - x, LOW_W, math.max(LOW_W, right)); l = right - w elseif side:find("RIGHT") then w = Clamp(w + x, LOW_W, math.max(LOW_W, W - l)) end
                    if side:find("BOTTOM") then h = Clamp(h - y, LOW_H, math.max(LOW_H, top)); b = top - h elseif side:find("TOP") then h = Clamp(h + y, LOW_H, math.max(LOW_H, H - b)) end
                end
                m:ClearAllPoints()
                m:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b)
                if side then m:SetWidth(w); m:SetHeight(h); A.RefreshMeter() end
            end
            local function Stop()
                if not drag then return end
                Move() -- останній відрізок між кадрами
                local d = drag
                drag = nil
                driver:Hide()
                if not d.moved then return end
                if not A.db.pos.meter then db.home = { w = d.w, h = d.h, old = d.side and A.db.hold.old or nil } end
                if d.side then
                    db.same, db.w, db.h = false, math.floor(m:GetWidth() + 0.5), math.floor(m:GetHeight() + 0.5)
                    A.db.hold.old = nil
                    m:SetWidth(db.w); m:SetHeight(db.h)
                elseif db.folded then
                    -- рядок лишається там, де його відпустили, а вікно розгорнеться туди, де є місце
                    local at = db.foldtop and m:GetTop() - Strip() or m:GetBottom()
                    db.foldtop = at + Strip() / 2 > UIParent:GetHeight() / 2
                    m:ClearAllPoints()
                    m:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", m:GetLeft(), db.foldtop and at + Strip() - m:GetHeight() or at)
                end
                A.SaveMover(m)
                Apply()
            end
            driver:SetScript("OnUpdate", function() if IsMouseButtonDown("LeftButton") then Move() else Stop() end end)
            local function Start(side)
                if A.unlocked or drag then return end -- у режимі редагування рухає тримач
                if side and db.folded then return end
                local k, x, y = UIParent:GetEffectiveScale(), GetCursorPosition()
                GameTooltip:Hide()
                -- край міняє і ширину, і висоту, як найближчий до мишки кут; впоперек краю - після кількох точок, щоб рука не збивала рівне
                local cx, cy = m:GetCenter()
                local soft = (side == "TOP" or side == "BOTTOM") and "x" or (side == "LEFT" or side == "RIGHT") and "y" or nil
                if soft == "x" then side = side .. (x / k < cx and "LEFT" or "RIGHT") elseif soft == "y" then side = (y / k < cy and "BOTTOM" or "TOP") .. side end
                drag = { side = side, soft = soft, x = x / k, y = y / k, dx = 0, dy = 0, l = m:GetLeft(), b = m:GetBottom(), w = m:GetWidth(), h = m:GetHeight() }
                driver:Show()
            end
            function A.MeterDrag(f, side)
                f:RegisterForDrag("LeftButton")
                f:SetScript("OnDragStart", function() Start(not db.folded and side or nil) end) -- згорнуте лише рухаємо
                f:SetScript("OnDragStop", Stop)
            end
            function A.MeterEdges(g, top)
                for _, e in ipairs({ { "LEFT", "TOPLEFT", -2, "BOTTOMLEFT", -2 }, { "RIGHT", "TOPRIGHT", 2, "BOTTOMRIGHT", 2 }, { "TOP", "TOPLEFT", 0, "TOPRIGHT", 0 }, { "BOTTOM", "BOTTOMLEFT", 0, "BOTTOMRIGHT", 0 }, { "BOTTOMRIGHT" }, { "TOPRIGHT" }, { "BOTTOMLEFT" }, { "TOPLEFT" } }) do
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
                        -- трохи назовні, щоб не закривати крайні вкладки
                        local out, up = side:find("LEFT") and -1 or 1, side:find("TOP") and 1 or -1
                        b:SetWidth(14); b:SetHeight(14); b:SetPoint(side, g, side, out * 6, (up > 0 and top or 0) + up * 6)
                        t:SetPoint(side, -out * 4, -up * 4); t:SetWidth(8); t:SetHeight(8)
                    end
                    local calm = e[2] and 0 or 0.45 -- кути видно завжди: за них і тягнуть
                    t:SetAlpha(calm)
                    b:SetScript("OnEnter", function() t:SetAlpha(1) end); b:SetScript("OnLeave", function() t:SetAlpha(calm) end)
                    b:SetScript("OnMouseDown", function(_, button) if button == "LeftButton" then Start(side) end end)
                    b:SetScript("OnMouseUp", Stop)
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
            -- смуги без кольору класу (список режимів, заклинання) - у наш латунний тон, а не сині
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
                local moved = A.MeterMoved()
                local w = pair and (m:GetWidth() - 3) / 2 or m:GetWidth()
                -- відтягнуте вікно лягає поверх панелей, щоб його було видно цілком
                if moved then g.amdirUnder = g.amdirUnder or g:GetFrameStrata(); if not db.folded then g:SetFrameStrata("HIGH") end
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
                        if db.foldtop == nil then db.foldtop = (y or 0) > UIParent:GetHeight() / 2 end
                        local side = db.foldtop and "TOP" or "BOTTOM"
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
        if m then function A.FoldMeter(on) db.folded, db.foldtop = on and true or false, nil; A.RefreshMeter() end end
        A.RefreshMeter()
        A.After("meter", 1, A.RefreshMeter) -- Skada домальовує вікна трохи пізніше
    end,
})
for _, t in ipairs(A.METER_TABS) do
    tinsert(A.modules.meter.options, { key = "tab_" .. t.id, type = "switch", text = "Вкладка: " .. A.Lower(t.text), default = t.on or false, apply = "RefreshMeter", tip = t.tip })
end
