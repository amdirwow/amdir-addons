-- Amdir Interface: план екрана. З кількох відповідей (скільки панелей, як їх скласти, де рамки) виходить місце кожного елемента.
local _, A = ...
local C = A.C

-- Комірок у грі 120, це десять панелей. Частину займають подоби й стійки, тож у кожного класу вільних різна кількість.
local FREE = { DRUID = { 2 }, WARRIOR = { 2, 10 }, ROGUE = { 2, 8, 9, 10 }, PRIEST = { 2, 8, 9, 10 }, WARLOCK = { 2, 8, 9, 10 } }
A.BARS = {
    { key = "main", prefix = "ActionButton" }, { key = "low1", page = 6, prefix = "MultiBarBottomLeftButton" }, { key = "low2", page = 5, prefix = "MultiBarBottomRightButton" },
    { key = "side1", page = 3, prefix = "MultiBarRightButton" }, { key = "side2", page = 4, prefix = "MultiBarLeftButton" },
}
for i, page in ipairs(FREE[A.CLASS] or { 2, 7, 8, 9, 10 }) do
    A.BARS[5 + i] = { key = "more" .. i, page = page, prefix = "AmdirInterfaceBar" .. (5 + i) .. "Button", own = true }
end

A.STYLES = {
    { "classic", "Класика", "До трьох рядів унизу, далі стовпчики праворуч і блоки обабіч.", { "row", "row", "col", "col", "left", "right", "col", "col", "col" } },
    { "wall", "Усе внизу", "До п'яти рядів один над одним, решта обабіч.", { "row", "row", "row", "row", "left", "right", "left", "right", "col" } },
    { "wings", "Крила", "Два ряди посередині й блоки 4 на 3 ліворуч і праворуч.", { "row", "left", "right", "left", "right", "col", "col", "col", "col" } },
    { "compact", "Вузька", "Блоки по шість кнопок у ряд. Знизу менше зайнято посередині.", { "row", "left", "right", "left", "right", "col", "col", "col", "col" }, 6 },
    { "min", "Чиста", "Унизу одна панель, решта праворуч.", { "col", "col", "col", "col", "col", "col", "col", "col", "col" } },
}
A.LAYOUTS = {
    { "side", "Обабіч", "Гравець і ціль по боках над панелями, рейд ліворуч." },
    { "heal", "Для лікаря", "Рейд посередині над панелями, група такими самими рамками." },
    { "top", "Угорі", "Гравець і ціль у лівому верхньому кутку, як у звичайній грі." },
    { "near", "Біля персонажа", "Гравець і ціль посередині екрана, поруч із персонажем." },
}
A.CHATS = {
    { "left", "Чат ліворуч", "Чат у лівому кутку." },
    { "middle", "Чат посередині", "Чат унизу посередині, панелі обабіч нього." },
    { "row", "Усе в ряд", "Для широкого екрана: панелі, чат, лічильник і рейд рівним рядом, меню стовпчиком праворуч." },
    { "over", "Чат над панелями", "Чат посередині над панелями, гравець і ціль обабіч нього." },
}

---------------------------------------------------------------------------------------------------
-- Щойно гравець змінює щось руками, решта елементів завмирає там, де стоїть: план розставляє їх гуртом,
-- і одна панель тягнула б за собою всі. Місце, поставлене руками, лежить у db.pos, завмерле - у db.hold.at.

local FREE_AT = { buttons = true, auras = true } -- ці двоє завжди тримаються мінікарти
function A.Hold()
    local db, plan = A.db, A.plan
    if not plan then return end
    local h = db.hold or { at = {}, bars = {}, low = db.bars.low }
    db.hold = h
    for _, r in ipairs(plan.list) do
        if not h.at[r.key] and not FREE_AT[r.key] then h.at[r.key] = { r.point, r.x, r.y - (r.point:find("BOTTOM") and db.bars.low - h.low or 0) } end
    end
    for i, def in ipairs(A.BARS) do
        local r = plan["bar_" .. def.key]
        if r then
            local b = h.bars[i] or {}
            h.bars[i] = b
            b.cols, b.size = b.cols or r.cols, b.size or r.size
        end
    end
    if plan.chat and not h.chat then h.chat = { want = db.chat.w, w = plan.chat.w } end
    if plan.meter and not h.meter then
        h.meter = true
        h.old = { db.meter.same, db.meter.w, db.meter.h }
        db.meter.same, db.meter.w, db.meter.h = false, plan.meter.w, plan.meter.h
    end
    if plan.micro and not h.micro then h.micro = { want = tostring(db.bars.microv) .. db.bars.microw, w = plan.micro.w, h = plan.micro.h } end
end
function A.Release()
    local h, d = A.db.hold, A.db.meter
    if h and h.old then
        h.now = { d.same, d.w, d.h }
        d.same, d.w, d.h = unpack(h.old)
    end
    A.db.hold = nil
end
-- Де елемент стоїть: руками, завмерлий або за планом (d).
function A.Pos(key, d)
    local db = A.db
    if db.pos[key] then return db.pos[key] end
    local h = db.hold
    local p = h and h.at[key]
    if not p then return d end
    if key == "watch" then return { p[1], p[2], d and d[3] or p[3] } end -- завдання під картою, хоч яка вона
    return { p[1], p[2], p[3] + (p[1]:find("BOTTOM") and db.bars.low - h.low or 0) }
end
-- Розставлене руками не губимо: застосоване нове відкладає старе разом з розмірами. Пам'ятаємо п'ять останніх.
local SIZES = { chat = { "w", "h" }, meter = { "same", "w", "h" }, raid = { "w", "h", "compact" } }
local function Clone(t)
    if type(t) ~= "table" then return t end
    local c = {}
    for k, v in pairs(t) do c[k] = Clone(v) end
    return c
end
-- таблиці налаштувань тримають у руках модулі, тому міняємо вміст, а не саму таблицю
local function Into(to, from)
    for k in pairs(to) do if from[k] == nil then to[k] = nil end end
    for k, v in pairs(from) do
        if type(v) == "table" and type(to[k]) == "table" then Into(to[k], v) else to[k] = Clone(v) end
    end
end
local function Same(a, b)
    for k, v in pairs(a) do local o = b[k]; if not o or o[1] ~= v[1] or o[2] ~= v[2] or o[3] ~= v[3] then return end end
    for k in pairs(b) do if not a[k] then return end end
    return true
end
local function Snap()
    local db = A.db
    local s = { pos = Clone(db.pos), hold = Clone(db.hold), rowOld = Clone(db.rowOld), chatAt = db.chatAt, layout = db.layout, bars = Clone(db.bars), sizes = {} }
    for id, keys in pairs(SIZES) do s.sizes[id] = {}; for _, k in ipairs(keys) do s.sizes[id][k] = db[id][k] end end
    -- db.auto - місця, які лишив сам варіант "Усе в ряд": їх руками не ставили
    s.hand = (db.hold or next(db.pos) and not Same(db.pos, db.auto or {})) and true or nil
    return s
end
local function Restore(s)
    local db = A.db
    if s.bars then
        db.rowOld, db.chatAt, db.layout = s.rowOld, s.chatAt, s.layout
        Into(db.bars, s.bars)
        for id, keys in pairs(s.sizes) do for _, k in ipairs(SIZES[id]) do db[id][k] = keys[k] end end
    elseif s.hold and s.hold.old and s.hold.now then db.meter.same, db.meter.w, db.meter.h = unpack(s.hold.now) end
    db.pos, db.hold = s.pos, s.hold
    A.stale = true
    A.Safe("place", A.Relayout)
end

-- Примірка: зміни видно одразу, а лишаються вони тільки після "Застосувати". Пам'ятаємо її і після перезавантаження.
local bar
local function Shown()
    if bar then if A.db.trial then bar:Show() else bar:Hide() end end
    if A.TrialChanged then A.TrialChanged() end
end
local function Keep()
    local db = A.db
    local s = db.trial
    if not s then return end
    db.trial = nil
    if s.hand then
        db.saved = db.saved or {}
        tinsert(db.saved, 1, s)
        db.saved[6] = nil
        A.Print("нове розставлення застосовано. Попереднє збережено, повернути його: /ai назад.")
    end
    Shown()
end
local function Drop()
    if InCombatLockdown() then A.Print("у бою елементи не рухаються.") return end
    local s = A.db.trial
    if not s then return end
    A.db.trial = nil
    Restore(s)
    Shown()
end
function A.ShowTrial()
    if not A.db.trial then return end
    if not bar then
        bar = CreateFrame("Frame", "AmdirInterfaceTrial", UIParent)
        bar:SetFrameStrata("FULLSCREEN_DIALOG")
        bar:SetWidth(440); bar:SetHeight(66); bar:SetPoint("TOP", 0, -36)
        bar:EnableMouse(true)
        A.Panel(bar, 0.97); A.Shadow(bar, 8)
        local t = A.Text(bar, 13, C.text, "CENTER")
        t:SetPoint("TOP", 0, -9); t:SetText("Приміряєш розставлення. Лишити його?")
        A.Button(bar, 200, 26, "Застосувати", Keep):Kind("gold"):SetPoint("BOTTOMLEFT", 14, 9)
        A.Button(bar, 200, 26, "Відмінити", Drop, "Відмінити", "Усе повернеться, як було до примірки: місця, розміри, стовпці."):SetPoint("BOTTOMRIGHT", -14, 9)
    end
    Shown()
end
function A.Try()
    if not A.db.trial then A.db.trial = Snap() end
    A.ShowTrial()
end
A.After("trial", 3, function() if A.db then A.ShowTrial() end end)

function A.CanUnstash() return not A.db.trial and A.db.saved and A.db.saved[1] and true or false end
function A.Unstash()
    if A.db.trial then Drop() return end
    if InCombatLockdown() then A.Print("у бою елементи не рухаються.") return end
    local s = A.db.saved and tremove(A.db.saved, 1)
    if not s then A.Print("збереженого розставлення немає.") return end
    Restore(s)
    A.Print("розставлення повернуто.")
end
function A.ResetPlaces()
    if InCombatLockdown() then A.Print("у бою елементи не рухаються.") return end
    A.Try()
    A.db.pos = {}
    A.Release()
    A.Safe("place", A.Relayout)
    Shown()
end

local function Find(list, id) for _, v in ipairs(list) do if v[1] == id then return v end end return list[1] end

local function Box(cols, size, n) return cols * (size + 3) - 3, math.ceil(n / cols) * (size + 3) - 3, cols, size, n end
-- Панелі стійок і улюбленця: own.stance, own.pet. Стійок стільки, скільки їх є в персонажа.
function A.SmallBar(key)
    local o = A.BarOwn(key)
    local n = o.n or key == "stance" and math.max(1, math.min(10, GetNumShapeshiftForms())) or 10
    return Box(math.min(o.cols or n, n), o.size or 27, n)
end
-- Мікроменю, коли гравець сам склав його в стовпці й ряди.
function A.MicroBox()
    local d, n = A.db.bars, A.MicroCount()
    if d.microcols > 0 then return Box(math.min(d.microcols, n), d.micros, n) end
end
function A.BagBox() local d = A.db.bars; return Box(d.bagcols, d.bagsize, 5) end
function A.TotemBox()
    local o = A.BarOwn("totems")
    local k = (o.size or 30) / 30
    if o.up then return 38 * k, 230 * k, k, true end
    return 230 * k, 38 * k, k
end
-- Панель, яку гравець сховав: ключ тримача
function A.Gone(key) return A.db.bars.gone and A.db.bars.gone[key] or false end
function A.SetGone(key, on) A.db.bars.gone[key] = on and true or nil; A.stale = true; A.Safe("gone", A.Relayout) end
function A.BarOwn(i) return A.db.bars.own and A.db.bars.own[i] or {} end
local ROW = { "bar_main", "bar_low1", "bar_low2", "bar_side1", "bar_side2", "bar_stance", "bar_pet", "totems", "chat", "info", "chatbar", "meter", "micro", "raid", "tanks", "tooltip", "bags" }
for i = 1, #A.BARS - 5 do ROW[#ROW + 1] = "bar_more" .. i end
local function Copy(t)
    if type(t) ~= "table" then return t end
    local c = {}
    for k, v in pairs(t) do c[k] = Copy(v) end
    return c
end
-- "Усе в ряд" рівняє ще й розміри. Колишні пам'ятаємо й повертаємо, коли гравець обере інше.
local function RowOff()
    local db, o = A.db, A.db.rowOld
    if not o then return end
    db.rowOld = nil
    db.chat.h, db.meter.same, db.meter.w, db.meter.h, db.raid.w, db.raid.h = o.ch, o.same, o.mw, o.mh, o.rw, o.rh
    db.bars.microv, db.bars.microw, db.bars.microcols, db.bars.own = o.microv, o.microw, o.microcols or 0, o.own
end
local function RowOn(pos)
    local db = A.db
    local chat, meter, raid, bars = db.chat, db.meter, db.raid, db.bars
    local was = db.rowOld and db.rowOld.at or db.chatAt
    RowOff()
    db.rowOld = { at = was, ch = chat.h, same = meter.same, mw = meter.w, mh = meter.h, rw = raid.w, rh = raid.h, microv = bars.microv, microw = bars.microw, microcols = bars.microcols, own = Copy(bars.own) }
    db.chatAt = "row"
    -- верх чату, лічильника й рейду на одній лінії
    local under = db.on.info and A.Plan().under or 0
    raid.w, raid.h = 54, math.max(38, math.min(44, math.floor((chat.h + under - 12) / 5 + 0.5)))
    local h = raid.h * 5 + 12
    chat.h = h - under
    if meter.same then meter.same, meter.w = false, 240 end
    meter.h = h
    bars.microv, bars.microw, bars.microcols = true, 0, 0
    for i = 1, #A.BARS do if bars.own[i] then bars.own[i].cols, bars.own[i].size = nil, nil end end
    bars.own.stance, bars.own.pet = { cols = 5 }, nil
    db.pos = Copy(pos)
    for _, k in ipairs(ROW) do db.pos[k] = nil end
    db.auto = Clone(db.pos)
end
function A.BarCount() return math.min(A.db.bars.count, #A.BARS) end

function A.Plan()
    local db, d, W, H = A.db, A.db.bars, UIParent:GetWidth(), UIParent:GetHeight()
    local plan = { list = {}, W = W, H = H }
    local function Put(key, kind, w, h, point, x, y)
        if point == "BOTTOM" then local far = W / 2 - w / 2 - 8; x = math.max(-far, math.min(far, x)) end
        local r = { key = key, kind = kind, w = w, h = h, point = point, x = x, y = y }
        plan[key], plan.list[#plan.list + 1] = r, r
        return r
    end
    local function PutSmall(key, ...)
        local w, h = A.SmallBar(key)
        return Put("bar_" .. key, "small", w, h, ...)
    end
    local map = db.on.minimap and not A:Rival(A.modules.minimap) and db.minimap.size or 150
    local bars = db.on.bars and not A:Rival(A.modules.bars)
    local ownChat = db.on.chat and not A:Rival(A.modules.chat)
    local chatAt = ownChat and Find(A.CHATS, db.chatAt)[1] or "left"
    if chatAt == "middle" and not bars then chatAt = "over" end -- чужі панелі стоять якраз унизу посередині
    local row = chatAt == "row"
    local g, gap = d.low, 3 -- відступ від країв екрана і між сусідами
    plan.low = g

    -- Рядок відомостей завжди лежить під чатом, мікроменю такою самою стрічкою під лічильником
    local strip = 20
    local xp = db.info.xp and (UnitLevel("player") < MAX_PLAYER_LEVEL or GetWatchedFactionInfo())
    local mw, mh = A.MicroBox()
    local band = not d.microv and mh or strip -- висота мікроменю
    local under = db.on.info and strip + (xp and 11 or gap) or 0
    plan.under = under
    local chatTop = db.chat.h + (db.on.chatbar and not A:Rival(A.modules.chatbar) and db.chatbar.size + 8 or 2)
    local chatW = math.min(db.chat.w, W / 2 - 40)
    local meter = A.MeterOn()
    local meterW, meterH = db.chat.w, db.chat.h
    if not db.meter.same then meterW, meterH = db.meter.w, db.meter.h end
    if not meter then meterW, meterH = 300, 0 end
    local dock = (bars and band + gap or 0) + meterH -- висота правого стосу

    -- Панелі
    local s, style = d.size, Find(A.STYLES, d.style)
    local wide = 12 * (s + 3) - 3
    local y, topY, colX, edge, blockTop = g, 34, 0, { left = 0, right = 0 }, 0
    local late, stacked = {}, true
    local function Dim(i, cols, size)
        local o = A.BarOwn(i)
        local b = db.hold and db.hold.bars[i] or {}
        local n = o.n or 12
        return Box(math.min(o.cols or b.cols or cols, n), o.size or b.size or size, n)
    end
    local function Bar(i, point, x, by, w, h, cols, size, n)
        local r = Put("bar_" .. A.BARS[i].key, "bar", w, h, point, x, by)
        r.cols, r.size, r.n, r.fade = cols, size, n, A.BarOwn(i).fade
        return r
    end
    -- Меню стовпчиком: довжина задає й розмір кнопок
    local microL = d.microw > 0 and d.microw or 12 * (s + 3) - 3
    local microT = math.max(16, math.min(s, math.floor((microL + 3) / 11 - 3)))
    if mw then microT, microL = mw, mh end
    local stanceW, petW = A.SmallBar("stance"), A.SmallBar("pet")
    local line -- "Усе в ряд": де починаються чат, лічильник і рейд
    if row then
        local w, h, cols, size, n
        local rows = A.ButtonsOn() and db.buttons.rows * (db.buttons.size + 3) + 6 or 0
        local most = math.max(16, math.min(s, math.floor((H - map - 48 - rows - g + 3) / 12) - 3))
        for i = 4, A.BarCount() do
            w, h, cols, size, n = Dim(i, 1, most)
            local r = Bar(i, "BOTTOMRIGHT", -g - colX, g, w, h, cols, size, n)
            r.fade = r.fade or d.fade
            colX = colX + w + gap
        end
        if d.microv then
            Put("micro", "micro", microT, microL, "BOTTOMRIGHT", -g - colX, g)
            colX = colX + microT + gap
        end
        -- заклинання: два ряди на дванадцять, над ними блок на шість і стійки поруч
        local block = 0
        for i = 1, math.min(3, A.BarCount()) do w = Dim(i, i == 3 and 6 or 12, s); block = math.max(block, w) end
        if A.CLASS == "SHAMAN" and A.BarCount() > 2 and not (db.pos and db.pos.totems) then block = math.max(block, Dim(3, 6, s) + 11 + (A.TotemBox())) end -- тотеми поруч довші за стійки
        local rw, tw = db.raid.w * 5 + 12, db.raid.tanks and db.raid.tankcol and db.raid.w + 6 or 0
        local total, room = block + 8 + chatW + (meter and 8 + meterW or 0), W - 2 * g - colX - 8
        if total > room then chatW = math.max(230, chatW - (total - room)); total = block + 8 + chatW + (meter and 8 + meterW or 0) end
        local withRaid = db.layout ~= "heal" and total + 8 + rw + tw <= room
        if withRaid then total = total + 8 + rw + tw end
        local x = math.max(g, math.min((W - total) / 2, W - g - colX - 8 - total))
        for i = 1, math.min(3, A.BarCount()) do
            w, h, cols, size, n = Dim(i, i == 3 and 6 or 12, s)
            Bar(i, "BOTTOMLEFT", x, y, w, h, cols, size, n)
            if i == 3 then
                PutSmall("stance", "BOTTOMLEFT", x + w + 11, y)
                Put("totems", "small", 230, 38, "BOTTOMLEFT", x + w + 11, y)
            end
            y = y + h + gap
        end
        if A.BarCount() < 3 then
            PutSmall("stance", "BOTTOMLEFT", x, y)
            Put("totems", "small", 230, 38, "BOTTOMLEFT", x, y)
            y = y + (A.CLASS == "SHAMAN" and 38 or select(2, A.SmallBar("stance"))) + gap
        end
        PutSmall("pet", "BOTTOMLEFT", x, y)
        line = { chat = x + block + 8 }
        line.meter = line.chat + chatW + 8
        if withRaid then line.raid = x + total - rw - tw end
        topY = math.max(y + select(2, A.SmallBar("pet")), g + under + chatTop, g + meterH, withRaid and g + db.raid.h * 5 + 12 or 0)
        wide, edge.left, edge.right = 2 * math.max(W / 2 - x, 0), W / 2 - x, W / 2 - x
    elseif bars then
        local w, h, cols, size, n
        local side = 0
        if chatAt == "middle" then
            -- по черзі ліворуч і праворуч від чату
            local turn = "left"
            edge.left, edge.right = chatW / 2, chatW / 2
            for i = 1, A.BarCount() do
                local slot = i == 1 and "row" or style[4][i - 1]
                if slot == "col" then late[#late + 1] = i else
                    w, h, cols, size, n = Dim(i, slot == "row" and 6 or style[5] or 4, s)
                    if i == 1 or edge[turn] + 8 + w <= W / 2 - g then
                        Bar(i, "BOTTOM", (turn == "left" and -1 or 1) * (edge[turn] + 8 + w / 2), g, w, h, cols, size, n)
                        edge[turn], blockTop = edge[turn] + 8 + w, math.max(blockTop, g + h)
                        turn = turn == "left" and "right" or "left"
                    else late[#late + 1] = i end
                end
            end
            wide = chatW
        else
            w, h, cols, size, n = Dim(1, style[5] or 12, s)
            Bar(1, "BOTTOM", 0, y, w, h, cols, size, n)
            wide, y, side = w, y + h + gap, w / 2
            for i = 2, A.BarCount() do if style[4][i - 1] == "row" then
                w, h, cols, size, n = Dim(i, style[5] or 12, s)
                Bar(i, "BOTTOM", 0, y, w, h, cols, size, n)
                y, side = y + h + gap, math.max(side, w / 2)
            end end
            edge.left, edge.right = side, side
            for i = 2, A.BarCount() do
                local slot = style[4][i - 1]
                if slot == "left" or slot == "right" then
                    w, h, cols, size, n = Dim(i, style[5] or 4, s)
                    -- у кутах мають лишитися чат і лічильник
                    if edge[slot] + 8 + w <= W / 2 - 250 then
                        Bar(i, "BOTTOM", (slot == "left" and -1 or 1) * (edge[slot] + 8 + w / 2), g, w, h, cols, size, n)
                        edge[slot], blockTop = edge[slot] + 8 + w, math.max(blockTop, g + h)
                    else late[#late + 1] = i end
                elseif slot == "col" then late[#late + 1] = i end
            end
        end
    end

    -- Правий стіс: у кутку, якщо там вільно, інакше над панелями
    local u, uh, k = db.units.width, db.units.height, db.units.small / 100
    local petRight = A.CLASS == "WARLOCK" or A.CLASS == "DEATHKNIGHT" -- у кого є і стійки, і улюбленець; решті вистачить лівого боку
    local room, dockY, dockW = W / 2 - edge.right - 8 - g, g, meterW
    if row then dockW = meterW
    elseif room >= 230 then dockW = math.min(meterW, room)
    else
        dockY = blockTop + 6
        dockW = math.max(200, math.min(meterW, W / 2 - g - (u + 135)))
        if petRight and W / 2 - g - dockW < edge.right and chatAt == "middle" and W / 2 - g - dockW < chatW / 2 + 8 + petW then dockY = dockY + 30 end
    end
    if row then stacked = false
    elseif bars then
        -- Стовпчики над стосом; якщо для цього довелося б дуже здрібнити кнопки - стіс відступає ліворуч
        local rows = A.ButtonsOn() and db.buttons.rows * (db.buttons.size + 3) + 6 or 0
        local roof, floor = H - map - 48 - rows, dockY + dock + 8
        local function Fit(from) return math.floor((roof - from + 3) / 12) - 3 end
        if #late > 0 and Fit(floor) < s * 0.85 then
            local shift = #late * (math.min(s, Fit(g + 4)) + gap) + 5
            if dockY == g and room - shift >= 200 then stacked, floor, dockW = false, g + 4, math.min(dockW, room - shift) end
        end
        for _, i in ipairs(late) do
            local w, h, cols, size, n = Dim(i, 1, math.max(16, math.min(s, Fit(floor))))
            local cy = math.min(-10, roof - H / 2 - h / 2)
            cy = math.max(cy, floor + h / 2 - H / 2)
            local r = Bar(i, "RIGHT", -g - colX, cy, w, h, cols, size, n)
            r.fade = r.fade or d.fade
            colX = colX + w + gap
        end
        if chatAt == "middle" then
            local x, by = chatW / 2 + 8, blockTop + 6
            PutSmall("stance", "BOTTOM", -x - stanceW / 2, by)
            Put("totems", "small", 230, 38, "BOTTOM", -x - 115, by)
            PutSmall("pet", "BOTTOM", petRight and x + petW / 2 or -x - petW / 2, by)
            topY = math.max(g + under + chatTop, by + (A.CLASS == "SHAMAN" and 38 or 27))
        else
            local narrow = wide < 600
            y = y + gap
            PutSmall("stance", "BOTTOM", narrow and 0 or -wide / 2 + stanceW / 2, y)
            Put("totems", "small", 230, 38, "BOTTOM", narrow and 0 or -wide / 2 + 115, y)
            PutSmall("pet", "BOTTOM", narrow and 0 or wide / 2 - petW / 2, narrow and y + 30 or y)
            topY = math.max(y + (narrow and 57 or 27) + (A.CLASS == "SHAMAN" and 11 or 0), blockTop + 6)
        end
    else topY = 169 end
    plan.wide, plan.right = math.max(wide, 400), stacked and colX or 0
    local dockX = -g - (stacked and 0 or colX + 5)
    if row then
        dockX, dockY = -g - colX - 5, topY + 8 - meterH -- підказка й сумка - над рейдом
        local lift = d.microv and 0 or band + gap
        if not d.microv then Put("micro", "micro", mw or d.microw > 0 and d.microw or meter and meterW or 240, band, meter and "BOTTOMLEFT" or "BOTTOMRIGHT", meter and line.meter or dockX, g) end
        if meter then Put("meter", "chat", meterW, meterH - lift, "BOTTOMLEFT", line.meter, g + lift) end
        dock = meterH
    elseif bars and d.microv then
        dock = meterH
        if edge.right + 8 + microT + gap + dockW + g <= W / 2 or dockY > g then Put("micro", "micro", microT, microL, "BOTTOMRIGHT", dockX - (meter and dockW + gap or 0), dockY)
        else Put("micro", "micro", microT, microL, "BOTTOMRIGHT", -g - colX, dockY + dock + 8) end
    elseif bars then Put("micro", "micro", mw or d.microw > 0 and d.microw or dockW, band, "BOTTOMRIGHT", dockX, dockY) end
    if meter and not row then Put("meter", "chat", dockW, meterH, "BOTTOMRIGHT", dockX, dockY + (bars and not d.microv and band + gap or 0)) end
    plan.right = colX

    -- Рамки
    local look = Find(A.LAYOUTS, db.layout)[1]
    local side, base, top = u / 2 + 125, topY + 36, topY
    local leftTop = g -- звідси вгору лівий край вільний
    if chatAt == "over" then
        side = math.max(side, chatW / 2 + u / 2 + 16)
        Put("info", "micro", chatW, strip, "BOTTOM", 0, topY + 6)
        Put("chat", "chat", chatW, db.chat.h, "BOTTOM", 0, topY + 6 + under)
        top = topY + 6 + under + chatTop
    elseif row then
        Put("info", "micro", chatW, strip, "BOTTOMLEFT", line.chat, g)
        Put("chat", "chat", chatW, db.chat.h, "BOTTOMLEFT", line.chat, g + under)
        leftTop = topY
    elseif chatAt == "middle" then
        Put("info", "micro", chatW, strip, "BOTTOM", 0, g)
        Put("chat", "chat", chatW, db.chat.h, "BOTTOM", 0, g + under)
    else
        -- чат не лізе під панелі: на вузькому екрані він вужчий
        local w = math.min(db.chat.w, math.max(230, W / 2 - math.max(edge.left, wide / 2) - 8 - g))
        Put("info", "micro", w, strip, "BOTTOMLEFT", g, g)
        Put("chat", "chat", w, db.chat.h, "BOTTOMLEFT", g, g + under)
        leftTop = g + under + chatTop
    end
    local rw, rh = db.raid.w * 5 + 12, db.raid.h * 5 + 12
    if edge.left > W / 2 - g - rw - 8 then leftTop = math.max(leftTop, blockTop) end
    if chatAt == "middle" and chatW / 2 + 305 > W / 2 - g - rw then leftTop = math.max(leftTop, blockTop + 33) end
    local fx = math.min(side + 230, W / 2 - colX - 14 - 85) -- фокус не лізе на бічні панелі
    local high = top + 14 + db.cast.h -- усе, що стоїть посередині, має бути вище чату
    Put("castbar", "cast", db.cast.w, db.cast.h, "BOTTOM", 0, top + 12)
    if look == "top" then
        Put("player", "unit", u, uh, "TOPLEFT", 62, -14)
        Put("target", "unit", u, uh, "TOPLEFT", 86 + u, -14)
        Put("targettarget", "unit", 126 * k, 28 * k, "TOPLEFT", 90 + 2 * u, -18 - uh)
        Put("pet", "unit", 110 * k, 26 * k, "TOPLEFT", 62, -22 - uh)
        Put("focus", "unit", 170 * k, 36 * k, "TOPLEFT", 148 + 2 * u, -14)
    elseif look == "near" then
        local x, cy = u / 2 + 170, math.max(-60, high + 74 - H / 2)
        Put("player", "unit", u, uh, "CENTER", -x, cy)
        Put("target", "unit", u, uh, "CENTER", x, cy)
        Put("targettarget", "unit", 126 * k, 28 * k, "CENTER", x + u / 2 - 63, cy - uh / 2 - 6 - 13 * k)
        Put("pet", "unit", 110 * k, 26 * k, "CENTER", -x - u / 2 + 55, cy - uh / 2 - 6 - 13 * k)
        Put("focus", "unit", 170 * k, 36 * k, "CENTER", math.min(x + u / 2 + 100, W / 2 - colX - 99), cy + 60)
        if W / 2 - g - rw < x + u / 2 + 6 then leftTop = math.max(leftTop, H / 2 + cy + 22) end
    else
        -- рамки над правим стосом і над рейдом, якщо стоять в одному стовпчику
        if W / 2 - g - (stacked and 0 or colX + 5) - dockW < side + u / 2 + 6 and base - 35 < dockY + dock then base = dockY + dock + 41 end
        Put("player", "unit", u, uh, "BOTTOM", -side, base)
        Put("target", "unit", u, uh, "BOTTOM", side, base)
        if chatAt == "over" then Put("targettarget", "unit", 126 * k, 28 * k, "BOTTOM", side + u / 2 - 63, base - 35)
        else Put("targettarget", "unit", 126 * k, 28 * k, "BOTTOM", 0, math.max(base + 8, top + 40)) end
        Put("pet", "unit", 110 * k, 26 * k, "BOTTOM", -(side + u / 2 - 55), base - 35)
        Put("focus", "unit", 170 * k, 36 * k, "BOTTOM", fx, fx + 85 > W / 2 + dockX - dockW - 6 and math.max(base + 70, dockY + dock + 8) or base + 70)
        if look == "side" and W / 2 - g - rw < side + u / 2 + 6 then leftTop = math.max(leftTop, base + 44) end
    end
    local free = look == "top" and top + 40 or math.max(high + 10, look == "side" and base + 50 or 0)
    Put("eclipse", "small", 140, 38, "BOTTOM", 0, free + 30)
    Put("boss", "unit", 180 * k, 38 * k, "RIGHT", -(colX + 14), 200)

    if row and line.raid then Put("raid", "raid", rw, rh, "BOTTOMLEFT", line.raid, g)
    elseif look == "heal" then Put("raid", "raid", rw, rh, "BOTTOM", 0, math.max(high + 57, base + 52))
    elseif look == "top" then Put("raid", "raid", rw, rh, "TOPLEFT", g, -150)
    else Put("raid", "raid", rw, rh, "BOTTOMLEFT", g, leftTop + 10) end
    if db.raid.tanks then
        local col = db.raid.tankcol
        local r, tw, th = plan.raid, col and db.raid.w or db.raid.w * 2 + 3, col and db.raid.h * 2 + 3 or db.raid.h
        local ty = look == "top" and r.y - rh - 12 or r.y + rh + 12
        if row and line.raid then
            if col then Put("tanks", "unit", tw, th, "BOTTOMLEFT", r.x + rw + 6, g + rh - th) else Put("tanks", "unit", tw, th, "BOTTOMLEFT", r.x, g + rh + 8) end
        elseif look ~= "top" and ty + th > H - 20 then -- угорі місця нема, стаємо збоку
            Put("tanks", "unit", tw, th, r.point, r.x + (r.point == "BOTTOM" and rw / 2 + tw / 2 + 6 or rw + 6), r.y + rh - th)
        else Put("tanks", "unit", tw, th, r.point, r.x - (r.point == "BOTTOM" and (rw - tw) / 2 or 0), ty) end
    end
    if look == "top" then Put("party", "party", 170, 206, "TOPLEFT", 24, -150) else Put("party", "party", 170, 206, "LEFT", 24, 60) end

    local m = math.max(g, 4)
    Put("minimap", "map", map, map, "TOPRIGHT", -m, -m)
    local below = map + m + 6
    if A.ButtonsOn() then
        local bw = db.buttons.columns * (db.buttons.size + 3) - 3
        if db.buttons.rows > 0 then
            Put("buttons", "micro", bw, db.buttons.rows * (db.buttons.size + 3) - 3, "TOPRIGHT", -m, -below)
            below = below + db.buttons.rows * (db.buttons.size + 3)
        else Put("buttons", "small", bw, db.buttons.size, "TOPRIGHT", -m, -below) end
    end
    Put("auras", "small", 420, 90, "TOPRIGHT", -(map + m + 14), -m)
    Put("watch", "small", 210, 30, "TOPRIGHT", -m - 2 - colX, -(below + 14))
    Put("tooltip", "small", 160, 30, "BOTTOMRIGHT", -14 - colX, dockY + dock + 8)
    Put("bags", "small", 200, 60, "BOTTOMRIGHT", dockX, row and topY + 8 or dockY + (bars and strip + gap or 0))

    -- Розміри, які гравець уже бачить на екрані, план більше не підганяє під сусідів
    local hold = db.hold
    if hold and hold.chat and hold.chat.w and hold.chat.want ~= db.chat.w then hold.chat.w = nil end
    if db.pos.chat or hold then plan.chat.w = not db.pos.chat and hold.chat and hold.chat.w or db.chat.w end
    plan.info.w = db.info.w > 0 and not (db.info.stick and db.on.chat) and db.info.w or plan.chat.w
    if hold and plan.meter then plan.meter.w, plan.meter.h = db.meter.w, db.meter.h end
    if hold and plan.micro and hold.micro and not mw and hold.micro.want == tostring(d.microv) .. d.microw then plan.micro.w, plan.micro.h = hold.micro.w, hold.micro.h end
    if plan.totems then plan.totems.w, plan.totems.h = A.TotemBox() end
    return plan
end

---------------------------------------------------------------------------------------------------
-- Зменшений екран: що вийде, видно одразу

local COLOR = { bar = { 0.84, 0.63, 0.24 }, unit = { 0.36, 0.62, 0.34 }, raid = { 0.30, 0.52, 0.66 }, chat = { 0.20, 0.25, 0.36 }, map = { 0.22, 0.34, 0.30 }, cast = { 0.62, 0.42, 0.16 }, micro = { 0.30, 0.33, 0.42 } }
local LABEL = { player = "Гравець", target = "Ціль", raid = "Рейд", chat = "Чат", minimap = "Карта", boss = "Боси", focus = "Фокус", meter = "Skada", tanks = "МТ" }
function A.Preview(parent, w)
    local f = CreateFrame("Frame", nil, parent)
    f:SetWidth(w)
    A.Fill(f, "BACKGROUND", { 0.10, 0.13, 0.16 }):SetAllPoints()
    A.Edge(f, C.line)
    local pool, texts = {}, {}
    function f:Draw()
        local plan, used, said = A.Plan(), 0, 0
        local k = w / plan.W
        self:SetHeight(plan.H * k)
        local function Box(x, y, bw, bh, c, a)
            used = used + 1
            local t = pool[used] or A.Fill(self, "ARTWORK")
            pool[used] = t
            t:SetTexture(c[1], c[2], c[3], a)
            t:ClearAllPoints()
            t:SetPoint("BOTTOMLEFT", x * k, y * k)
            t:SetWidth(math.max(1, bw * k)); t:SetHeight(math.max(1, bh * k))
            t:Show()
        end
        for _, r in ipairs(plan.list) do
            local c, p = COLOR[r.kind], A.Pos(r.key)
            if c then
                local point, x, y = r.point, r.x, r.y
                if p then point, x, y = p[1], p[2], p[3] end
                x = point:find("LEFT") and x or point:find("RIGHT") and plan.W + x - r.w or plan.W / 2 + x - r.w / 2
                y = point:find("BOTTOM") and y or point:find("TOP") and plan.H + y - r.h or plan.H / 2 + y - r.h / 2
                if r.kind == "bar" then
                    for i = 0, r.n - 1 do
                        Box(x + (i % r.cols) * (r.size + 3), y + r.h - r.size - math.floor(i / r.cols) * (r.size + 3), r.size - 2, r.size - 2, c, r.fade and 0.35 or 0.95)
                    end
                elseif r.kind == "raid" then
                    local cw, ch = (r.w - 12) / 5, (r.h - 12) / 5
                    for i = 0, 24 do Box(x + (i % 5) * (cw + 3), y + math.floor(i / 5) * (ch + 3), cw, ch, c, 0.8) end
                else Box(x, y, r.w, r.h, c, 0.95) end
                if LABEL[r.key] then
                    said = said + 1
                    local t = texts[said] or A.Text(self, 10, C.text, "CENTER")
                    texts[said] = t
                    t:SetText(LABEL[r.key])
                    t:ClearAllPoints()
                    t:SetPoint("CENTER", self, "BOTTOMLEFT", (x + r.w / 2) * k, (y + r.h / 2) * k)
                    t:Show()
                end
            end
        end
        for i = used + 1, #pool do pool[i]:Hide() end
        for i = said + 1, #texts do texts[i]:Hide() end
    end
    return f
end

-- Готові варіанти з мініатюрою. Changed() кличемо після кожного вибору.
-- instant - без примірки: у вікні першого входу ще нема чого втрачати
function A.LayoutControls(parent, y, w, Changed, instant)
    local db, view, undo, note, all = A.db, A.Preview(parent, w), nil, nil, {}
    local function Redraw()
        for _, f in ipairs(all) do f() end
        view:Draw()
        if A.CanUnstash() then undo:Show() else undo:Hide() end
        note:SetText((db.chatAt == "row" and "" or Find(A.STYLES, db.bars.style)[3] .. " ") .. Find(A.LAYOUTS, db.layout)[3] .. " " .. Find(A.CHATS, db.chatAt)[3] .. (db.bars.fade and " |cffd6a13dСтовпчики праворуч видно лише під мишкою.|r" or ""))
    end
    -- розставлене руками не губимо: його можна повернути
    local function Fresh()
        if not instant then A.Try() end
        db.pos = {}
        A.Release()
    end
    local function Try() if not instant then A.Try() end end
    local function Set() Changed(); A.Relayout(); Redraw() end
    local function Live() A.Relayout(); Redraw() end
    local function Row(list, at, get, set)
        local bw = (w - (#list - 1) * 6) / #list
        for i, v in ipairs(list) do
            local b = A.Button(parent, bw, 24, v[2], function()
                local pos = db.pos
                Fresh(); set(v[1], pos)
                -- "Усе в ряд" стає на місце одразу
                if v[1] == "row" and not InCombatLockdown() then Live() else Set() end
            end, v[2], v[3])
            b:SetPoint("TOPLEFT", (i - 1) * (bw + 6), at)
            all[#all + 1] = function() b:On(get() == v[1]) end
        end
    end
    local half = (w - 48) / 3
    A.Slider(parent, half, "Відступ від низу", 0, 60, 1, function() return db.bars.low end, function(v) Try(); db.bars.low = v; Live() end,
        "0 - панелі, чат і меню лежать на самому краю екрана."):SetPoint("TOPLEFT", 2 * (half + 24), y)
    A.Slider(parent, half, "Скільки панелей", 1, #A.BARS, 1, function() return A.BarCount() end, function(v) Try(); A.SetBarCount(v); Redraw() end,
        "У грі 120 комірок на персонажа. Частину займають подоби або стійки, тому в різних класів вільних панелей від 6 до 10."):SetPoint("TOPLEFT", 0, y)
    A.Slider(parent, half, "Розмір кнопок", 24, 48, 1, function() return db.bars.size end, function(v)
        Try()
        db.bars.size = v
        for _, b in pairs(db.hold and db.hold.bars or {}) do b.size = nil end
        Live()
    end):SetPoint("TOPLEFT", half + 24, y)
    Row(A.STYLES, y - 48, function() return db.bars.style end, function(v)
        -- "Чиста" вмикає той самий перемикач, що й на сторінці панелей: його видно й можна вимкнути
        if (v == "min") ~= (db.bars.style == "min") then db.bars.fade = v == "min" end
        db.bars.style = v
    end)
    Row(A.LAYOUTS, y - 78, function() return Find(A.LAYOUTS, db.layout)[1] end, function(v)
        if (v == "heal") ~= (db.layout == "heal") then db.raid.compact = v == "heal" end
        db.layout = v
    end)
    Row(A.CHATS, y - 108, function() return Find(A.CHATS, db.chatAt)[1] end, function(v, pos)
        if v == "row" then RowOn(pos) else RowOff(); db.chatAt = v end
    end)
    note = A.Text(parent, 11, C.mute)
    note:SetPoint("TOPLEFT", 0, y - 138); note:SetWidth(w)
    view:SetPoint("TOPLEFT", 0, y - 168)
    undo = A.Button(view, 210, 26, "Повернути моє розставлення", function()
        local style, layout = db.bars.style, db.layout
        A.Unstash()
        if db.bars.style ~= style or db.layout ~= layout then Changed() end
        Redraw()
    end):Kind("gold")
    undo:SetPoint("CENTER", 0, 34)
    Redraw()
    return Redraw
end
