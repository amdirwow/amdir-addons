-- Amdir Interface: кожен елемент висить на тримачі, а тримач можна перетягнути.
local _, A = ...
local C = A.C
local movers, grid = {}, nil
A.byKey = {}

-- Тримач на місці за замовчуванням або там, де його лишив гравець.
function A:Mover(key, name, w, h, point, x, y)
    local m = CreateFrame("Frame", "AmdirInterfaceMover_" .. key, UIParent)
    local p = self.plan and self.plan[key]
    if p then point, x, y = p.point, p.x, p.y end
    m:SetWidth(w)
    m:SetHeight(h)
    m.key, m.name, m.default = key, name, { point, x, y }
    movers[#movers + 1] = m
    A.byKey[key] = m
    self:PlaceMover(m)
    if key == "chat" and A.byKey.info then self:PlaceMover(A.byKey.info) end
    return m
end

-- Рядок відомостей приклеєний до низу чату: одна ширина, рухаються разом.
function A.InfoStuck() return A.db.info.stick and A.db.on.info and A.byKey.info and A.byKey.chat and true or false end
local function Under() return A.plan and A.plan.under or 23 end
-- Кого насправді тягнуть за тримач m
local function Owner(m) return m.key == "info" and A.InfoStuck() and A.byKey.chat or m end

function A:PlaceMover(m)
    local p = A.Pos(m.key, m.default)
    m:ClearAllPoints()
    if m.key == "info" and A.InfoStuck() then
        m:SetPoint("TOPLEFT", A.byKey.chat, "BOTTOMLEFT", 0, 20 - Under())
        return
    end
    if m.key == "chat" and A.InfoStuck() and p[1]:find("BOTTOM") and p[3] < Under() then p = { p[1], p[2], Under() } end -- лишаємо місце під рядок
    if m.follow and not self.db.pos[m.key] then m:SetPoint(unpack(m.follow)) else m:SetPoint(p[1], UIParent, p[1], p[2], p[3]) end
    if m.OnPlace then m:OnPlace() end
end

function A:LayoutMovers() for _, m in ipairs(movers) do self:PlaceMover(m) end end

-- Зберігаємо відносно найближчого краю: інший розмір екрана нічого не зсуне.
local function Save(m)
    local x, y = m:GetCenter()
    local w, h = UIParent:GetWidth(), UIParent:GetHeight()
    local px = x < w / 3 and "LEFT" or x > w * 2 / 3 and "RIGHT" or ""
    local py = y < h / 3 and "BOTTOM" or y > h * 2 / 3 and "TOP" or ""
    local dx = px == "LEFT" and m:GetLeft() or px == "RIGHT" and m:GetRight() - w or x - w / 2
    local dy = py == "BOTTOM" and m:GetBottom() or py == "TOP" and m:GetTop() - h or y - h / 2
    local point = py .. px
    A.db.pos[m.key] = { point == "" and "CENTER" or point, math.floor(dx * 100 + 0.5) / 100, math.floor(dy * 100 + 0.5) / 100 }
    A:PlaceMover(m)
end
A.SaveMover = Save

-- Елемент можна тягти просто за нього самого, без «Рухати елементи».
function A.Grab(f, m)
    m:SetMovable(true)
    m:SetClampedToScreen(true)
    local function Drop()
        if m.pulled ~= f then return end
        m.pulled = nil
        m:StopMovingOrSizing()
        m:SetUserPlaced(false)
        Save(m)
    end
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function() if not (InCombatLockdown() and m:IsProtected()) then m.pulled = f; m:StartMoving() end end)
    f:SetScript("OnDragStop", Drop)
    if not f.amdirGrab then f.amdirGrab = true; f:HookScript("OnHide", Drop) end
end

-- Прилипання: краї й середини сусідів та екрана. Shift - без нього.
local NEAR, GAP = 3, 3 -- ширше не варто: лінії поруч перекривали все місце між собою, і елемент не ставав куди треба
local guide = {}
local function Guide(vertical, at)
    local l = guide[vertical]
    if not l then
        l = grid:CreateTexture(nil, "OVERLAY")
        l:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.9)
        guide[vertical] = l
    end
    if not at then l:Hide() return end
    l:ClearAllPoints()
    if vertical then l:SetPoint("TOPLEFT", UIParent, "TOPLEFT", at, 0); l:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", at, 0); l:SetWidth(A.Px() * 2)
    else l:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, at); l:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, at); l:SetHeight(A.Px() * 2) end
    l:Show()
end
-- pos - початок елемента по осі, size - довжина; повертає зсув до найближчої лінії та саму лінію
local function Snap(pos, size, screen, list, margin)
    local best, line, dist = pos, nil, NEAR
    local function Try(mine, to) local d = math.abs(mine - to); if d < dist then dist, best, line = d, pos + to - mine, to end end
    Try(pos, 0); Try(pos, margin); Try(pos + size, screen); Try(pos + size, screen - margin); Try(pos + size / 2, screen / 2)
    for _, o in ipairs(list) do
        Try(pos, o[1]); Try(pos + size, o[2]); Try(pos + size / 2, (o[1] + o[2]) / 2)
        Try(pos, o[2] + GAP); Try(pos + size, o[1] - GAP)
    end
    return best, line
end
local function Drag(m)
    local k, W, H = UIParent:GetEffectiveScale(), UIParent:GetWidth(), UIParent:GetHeight()
    local w, h, cx, cy = m:GetWidth(), m:GetHeight(), GetCursorPosition()
    local dx, dy = m:GetLeft() - cx / k, m:GetBottom() - cy / k
    local others, floor = {}, m.key == "chat" and A.InfoStuck() and Under() or 0
    for _, o in ipairs(movers) do
        if o ~= m and not o.off and o:GetLeft() and not (o.follow and o.follow[2] == m and not A.db.pos[o.key]) and Owner(o) ~= m then others[#others + 1] = { o:GetLeft(), o:GetRight(), o:GetBottom(), o:GetTop() } end
    end
    return function()
        local px, py = GetCursorPosition()
        local x, y = math.max(0, math.min(W - w, px / k + dx)), math.max(floor, math.min(H - h, py / k + dy))
        local lx, ly
        if not A.db.nosnap and not IsShiftKeyDown() then
            local xs, ys, low = {}, {}, A.db.bars.low
            for _, o in ipairs(others) do -- лише ті, що поруч: далекі тягнули б куди не треба
                if o[3] < y + h + 60 and o[4] > y - 60 then xs[#xs + 1] = { o[1], o[2] } end
                if o[1] < x + w + 60 and o[2] > x - 60 then ys[#ys + 1] = { o[3], o[4] } end
            end
            x, lx = Snap(x, w, W, xs, low); y, ly = Snap(y, h, H, ys, low)
        end
        y = math.max(floor, y)
        Guide(true, lx); Guide(false, ly)
        m:ClearAllPoints()
        m:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
    end
end

---------------------------------------------------------------------------------------------------
-- Розміри без перезавантаження: перераховуємо план екрана, і кожен модуль підлаштовує своє

local plans = {}
function A.OnPlan(f) plans[#plans + 1] = f end
function A.Relayout()
    if InCombatLockdown() or not A.plan then return end
    A.plan = A.Plan()
    for _, m in ipairs(movers) do
        local p = A.plan[m.key]
        if m.Fit then m:Fit() end
        if p then m.default = { p.point, p.x, p.y }; if not m.measured then m:SetWidth(p.w); m:SetHeight(p.h) end end
        A:PlaceMover(m)
        if m.overlay and m.overlay:IsShown() then m.overlay.Corner(); m.overlay.Label() end
    end
    for _, f in ipairs(plans) do f() end
end

-- Панель прибрали: її тримач лишається, але не заважає.
function A.HoldMover(key, off)
    for _, m in ipairs(movers) do if m.key == key then
        m.off = off
        if off then if m.overlay then m.overlay:Hide() end elseif A.unlocked then A.ShowMover(m) end
    end end
end

local function Clamp(v, low, high) return math.max(low, math.min(high, math.floor(v + 0.5))) end

-- Чи накриває елемент щось інше, і найближче вільне місце для нього.
local LOOSE = { pulse = true, remind = true, res = true, warn = true, alerts = true, bank = true, tooltip = true, bags = true, rolls = true, watch = true }
local function FreeSpot(m)
    local w, h, W, H = m:GetWidth(), m:GetHeight(), UIParent:GetWidth(), UIParent:GetHeight()
    local x0, y0, rects = m:GetLeft(), m:GetBottom(), {}
    for _, o in ipairs(movers) do
        if o ~= m and not o.off and not LOOSE[o.key] and o:GetLeft() then rects[#rects + 1] = { o:GetLeft() - 2, o:GetRight() + 2, o:GetBottom() - 2, o:GetTop() + 2 } end
    end
    local function Clear(x, y)
        for _, r in ipairs(rects) do if x < r[2] and x + w > r[1] and y < r[4] and y + h > r[3] then return end end
        return true
    end
    if Clear(x0, y0) then return end
    local bx, by, best
    for y = 0, H - h, 10 do for x = 0, W - w, 10 do
        local far = (x - x0) ^ 2 + (y - y0) ^ 2
        if (not best or far < best) and Clear(x, y) then bx, by, best = x, y, far end
    end end
    return bx, by
end
-- Профіль розставляли персонажем, у якого цього елемента немає: не кладемо його поверх чужих кнопок.
function A.Settle(m)
    if not A.db.hold or A.db.pos[m.key] or InCombatLockdown() then return end
    local x, y = FreeSpot(m)
    if not x then return end
    m:ClearAllPoints()
    m:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
    Save(m)
end
-- Більше чи менше панелей. Коли елементи вже стоять по-своєму, нова стає на вільне місце й нікого не зсуває.
function A.SetBarCount(n)
    local old, new = A.BarCount(), {}
    A.db.bars.count = Clamp(n, 1, #A.BARS)
    A.stale = true
    if InCombatLockdown() then return end
    for i = old + 1, A.BarCount() do
        local key = "bar_" .. A.BARS[i].key
        if A.db.hold and not A.Pos(key) then new[key] = true end
    end
    A.Relayout()
    for _, m in ipairs(movers) do if new[m.key] then
        local x, y = FreeSpot(m)
        if x then
            m:ClearAllPoints()
            m:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
            Save(m)
        end
        A.Hold()
        if m.overlay and m.overlay:IsShown() then m.overlay.Corner() end
    end end
end

local function BarIndex(key) for i, b in ipairs(A.BARS) do if "bar_" .. b.key == key then return i end end end

-- Усе, що складається зі стовпців і рядів однакових кнопок: панелі, стійки, улюбленець, мікроменю, сумки.
function A.Grid(key)
    local d, i = A.db.bars, BarIndex(key)
    if i then
        local p = A.plan[key]
        return p and { cols = p.cols, size = p.size, n = p.n, most = 12, count = true }
    end
    local _, cols, size, n
    if key == "bar_pet" or key == "bar_stance" then
        _, _, cols, size, n = A.SmallBar(key:sub(5))
        return { cols = cols, size = size, n = n, most = 10, count = true }
    elseif key == "micro" then
        _, _, cols, size, n = A.MicroBox()
        if not cols then
            n = A.MicroCount()
            cols, size = d.microv and 1 or n, math.max(16, math.min(A.plan.micro.w, A.plan.micro.h))
        end
        return { cols = cols, size = size, n = n, most = n }
    elseif key == "bagbar" then return { cols = d.bagcols, size = d.bagsize, n = 5, most = 5 }
    elseif key == "buttons" then
        local b, total = A.db.buttons, math.max(1, A.buttonsTotal or 1)
        return { cols = math.min(b.columns, total), size = b.size, n = total, most = math.min(12, total), low = 18, high = 40 }
    end
end
function A.SetGrid(key, k, v)
    local d, g = A.db.bars, A.Grid(key)
    if key == "micro" then d.microcols, d.micros = k == "cols" and v or g.cols, k == "size" and v or g.size
    elseif key == "bagbar" then d["bag" .. k] = v
    elseif key == "buttons" then A.db.buttons[k == "cols" and "columns" or "size"] = v; A.RefreshButtons()
    else
        local i = BarIndex(key) or key:sub(5)
        local o = d.own[i] or {}
        d.own[i] = o
        if k == "n" and g.n > 1 and g.cols >= g.n then o.cols = g.most end -- ряд лишається рядом, хоч скільки в ньому кнопок
        o[k] = v
    end
end

-- Які налаштування модуля показати під правим кліком: елемент -> модуль і ключі
local EDIT = {
    player = { "units", "width", "height" }, target = { "units", "width", "height" },
    targettarget = { "units", "small" }, pet = { "units", "small" }, focus = { "units", "small" }, boss = { "units", "small" },
    raid = { "raid", "w", "h" }, tanks = { "raid", "w", "h" }, chat = { "chat", "w", "h", "font", "back" }, meter = { "meter", "w", "h", "row", "font", "back" },
    auras = { "auras", "size", "row", "clock", "digits" }, minimap = { "minimap", "size" }, buttons = { "buttons", "size", "columns", "back" }, chatbar = { "chatbar", "size", "words", "vertical" },
    castbar = { "cast", "w", "h", "font", "icon" }, casttarget = { "cast", "w", "h", "font", "icon" }, castfocus = { "cast", "w", "h", "font", "icon" }, party = { "raid" }, tooltip = { "tooltip" }, bags = { "bags", "cols", "size" }, bank = { "bags", "cols", "size" }, pulse = { "combat", "size" }, remind = { "combat" }, res = { "combat" }, warn = { "combat", "low" }, alerts = { "notices" }, watch = { "minimap" }, eclipse = { "units" },
}
local function Rows(m, Redraw)
    local list, key = {}, m.key
    local function Add(kind, text, get, set, min, max, tip)
        list[#list + 1] = { kind = kind, text = text, get = get, min = min, max = max, tip = tip, set = function(v) A.Hold(); set(v); A.stale = true; A.Relayout(); Redraw() end }
    end
    local function Gone() Add("switch", "Сховати", function() return A.Gone(key) end, function(v) A.SetGone(key, v) end, nil, nil, "Панель зникне з екрана. Повернути: режим редагування, правий клік по її місцю, або правий клік по «AI».") end
    local g = key ~= "buttons" and A.Grid(key)
    if g then
        local function Now() return A.Grid(key) end
        local function Set(k, v) A.SetGrid(key, k, v) end
        Add("slider", "Стовпців", function() return Now().cols end, function(v) Set("cols", v) end, 1, g.most)
        Add("slider", "Рядів", function() local q = Now(); return math.ceil(q.n / q.cols) end, function(v) Set("cols", math.ceil(Now().n / v)) end, 1, g.most)
        if g.count then Add("slider", "Кнопок", function() return Now().n end, function(v) Set("n", v) end, 1, g.most) end
        Add("slider", "Розмір кнопки", function() return math.floor(Now().size + 0.5) end, function(v) Set("size", v) end, 16, 60)
        local i = BarIndex(key)
        if i then Add("switch", "Лише під мишкою", function() return A.BarOwn(i).fade end, function(v) Set("fade", v) end) end
        Gone()
        list.turn = function() local q = Now(); Set("cols", math.ceil(q.n / q.cols)); A.stale = true; A.Relayout(); Redraw() end
        return list, "bars"
    end
    if key == "totems" then
        local own = A.db.bars.own
        Add("switch", "Стовпчиком", function() return A.BarOwn("totems").up end, function(v) own.totems = own.totems or {}; own.totems.up = v end)
        Add("slider", "Розмір кнопки", function() return A.BarOwn("totems").size or 30 end, function(v) own.totems = own.totems or {}; own.totems.size = v end, 18, 60)
        Gone()
        return list, "bars"
    end
    if key == "info" then
        Add("switch", "Приклеїти до чату", function() return A.InfoStuck() end, function(v) A.db.info.stick = v; A.db.pos.info = nil end, nil, nil, "Стоїть рівно під чатом і завжди такої самої ширини. Рухаються вони разом.")
        Add("slider", "Ширина", function() return math.floor(m:GetWidth() + 0.5) end, function(v) if A.InfoStuck() then A.db.chat.w = Clamp(v, 200, 640) else A.db.info.w = v end end, 160, 900)
        return list, "info"
    end
    local e = EDIT[key]
    if not e or not A.modules[e[1]] or not A.modules[e[1]].running then return list, e and e[1] end
    local def, db = A.modules[e[1]], A.db[e[1]]
    for n = 2, #e do
        for _, o in ipairs(def.options) do if o.key == e[n] then
            local k = o.key
            local get = function() return db[k] end
            if key == "meter" and (k == "w" or k == "h") then get = function() return math.floor(m[k == "w" and "GetWidth" or "GetHeight"](m) + 0.5) end end
            Add(o.type, o.text, get, function(v)
                if key == "meter" and (k == "w" or k == "h") then A.db.hold.old = nil end
                db[k] = v
                if o.apply and A[o.apply] then A[o.apply](A) end
            end, o.min, o.max, o.tip)
            list[#list].step = o.step
        end end
    end
    if key == "meter" and A.FoldMeter then Add("switch", "Згорнути", function() return db.folded end, A.FoldMeter) end
    if key == "buttons" then Gone() end
    if key == "raid" or key == "tanks" then Add("switch", "Показати приклад", function() return A.RaidShown and A.RaidShown() end, function(v) A.RaidExample(v and 25 or 0) end) end
    return list, e[1]
end

-- Маленьке вікно біля мишки: розміри елемента, повернути на місце, усі налаштування.
local edit
local function CloseEdit() if edit then edit:Hide() end end
-- Підказка в смузі зверху: біля мишки вона закривала те, що рухаєш.
local HELP = "Тягни мишкою. Правий клік - стовпці, ряди, розмір. Стрілки зсувають обране на піксель."
local function Hint(m, text)
    if not grid or not grid.hint then return end
    grid.hint:SetText(m and A.Hex(unpack(C.brass)) .. m.name .. ":|r " .. text or HELP)
end
local function OpenEdit(m)
    CloseEdit()
    GameTooltip:Hide()
    m.edit = m.edit or (function()
        local f = CreateFrame("Frame", nil, UIParent)
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetWidth(250)
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", function()
            f:StopMovingOrSizing()
            f:SetUserPlaced(false)
            A.editAt = { f:GetLeft(), f:GetTop() } -- наступні вікна відкриваємо там само
        end)
        A.Panel(f, 0.98); A.Shadow(f, 8)
        local t = A.Text(f, 14, C.brass, "LEFT", true)
        t:SetPoint("TOPLEFT", 12, -10); t:SetText(m.name)
        A.Button(f, 20, 20, "x", CloseEdit):SetPoint("TOPRIGHT", -8, -8)
        local parts, y = {}, -38
        local list, module = Rows(m, function() for _, w in ipairs(parts) do w:Draw() end end)
        for _, o in ipairs(list) do
            local w = o.kind == "slider" and A.Slider(f, 226, o.text, o.min, o.max, o.step or 1, o.get, o.set, o.tip) or A.Switch(f, 226, o.text, o.get, o.set, o.tip)
            w:SetPoint("TOPLEFT", 12, y)
            y = y - (o.kind == "slider" and 46 or 32)
            parts[#parts + 1] = w
        end
        y = y - 2
        if list.turn then
            A.Button(f, 226, 24, "Повернути: ряд / стовпчик", function() if not InCombatLockdown() then A.Hold(); list.turn() end end):SetPoint("TOPLEFT", 12, y)
            y = y - 30
        end
        A.Button(f, 110, 24, "На місце", function() if not InCombatLockdown() then A.db.pos[m.key] = nil; if A.db.hold then A.db.hold.at[m.key] = nil end if m.key == "info" then A.db.info.stick = true end A.Relayout() end end, "На місце", "Повертає туди, де елемент стоїть типово. Розміри лишаються."):SetPoint("TOPLEFT", 12, y)
        if module then A.Button(f, 110, 24, "Докладніше", function() A:Unlock(false); if not (AmdirInterfaceOptions and AmdirInterfaceOptions:IsShown()) then A:ToggleOptions() end; A:OpenPage(module) end):SetPoint("TOPRIGHT", -12, y) end
        f:SetHeight(-y + 36)
        f.Draw = function() for _, w in ipairs(parts) do w:Draw() end end
        return f
    end)()
    edit = m.edit
    edit:Draw()
    edit:ClearAllPoints()
    if A.editAt then edit:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", A.editAt[1], A.editAt[2])
    else
        -- поруч з елементом, а не поверх нього
        local W, H, w, h = UIParent:GetWidth(), UIParent:GetHeight(), edit:GetWidth(), edit:GetHeight()
        local l, r, b, t = m:GetLeft(), m:GetRight(), m:GetBottom(), m:GetTop()
        local x = r + 16 + w < W and r + 16 or l - 16 - w > 0 and l - 16 - w
        local y = math.max(h + 4, math.min(H - 4, (t + b) / 2 + h / 2))
        if not x then
            x = math.max(4, math.min(W - w - 4, (l + r) / 2 - w / 2))
            y = t + 24 + h < H and t + 24 + h or math.max(h + 4, b - 16)
        end
        edit:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
    end
    edit:Show()
end

-- Куток: тягнеш, і елемент росте. У панелей дій його немає: форму й розмір міняють бігунки за правим кліком.
local function Put(db, k, v) if db[k] == v then return end db[k] = v; return true end
local function Both(a, b) return a or b end
local SIZE = {
    chat = function(_, w, h) local d = A.db.chat; local a, b = Put(d, "w", Clamp(w, 200, 640)), Put(d, "h", Clamp(h, 80, 420)); return Both(a, b) end,
    meter = function(_, w, h)
        local d = A.db.meter
        local a, b = Put(d, "w", Clamp(w, 200, 1200)), Put(d, "h", Clamp(h, 80, 1000))
        if a or b then A.db.hold.old = nil end
        return Both(a, b)
    end,
    info = function(_, w) if A.InfoStuck() then return Put(A.db.chat, "w", Clamp(w, 200, 640)) end return Put(A.db.info, "w", Clamp(w, 160, 900)) end,
    tanks = function(_, w, h)
        local d = A.db.raid
        local a, b = Put(d, "w", Clamp(d.tankcol and w or (w - 3) / 2, 34, 140)), Put(d, "h", Clamp(d.tankcol and (h - 3) / 2 or h, 20, 80))
        return Both(a, b)
    end,
    totems = function(_, w, h)
        local own = A.db.bars.own
        own.totems = own.totems or {}
        return Put(own.totems, "size", Clamp((own.totems.up and h or w) / 230 * 30, 18, 60))
    end,
    raid = function(_, w, h) local d = A.db.raid; local a, b = Put(d, "w", Clamp((w - 12) / 5, 34, 140)), Put(d, "h", Clamp((h - 12) / 5, 20, 80)); return Both(a, b) end,
    player = function(_, w, h) local d = A.db.units; local a, b = Put(d, "width", Clamp(w, 120, 300)), Put(d, "height", Clamp(h, 24, 60)); return Both(a, b) end,
    minimap = function(_, w, h) return Put(A.db.minimap, "size", Clamp((w + h) / 2, 130, 240)) end,
}
SIZE.target = SIZE.player
SIZE.castbar = function(_, w, h) local d = A.db.cast; local a, b = Put(d, "w", Clamp(w, 120, 500)), Put(d, "h", Clamp(h, 12, 48)); return Both(a, b) end
SIZE.casttarget, SIZE.castfocus = SIZE.castbar, SIZE.castbar
for key, base in pairs({ targettarget = 126, pet = 110, focus = 170, boss = 180 }) do SIZE[key] = function(_, w) return Put(A.db.units, "small", Clamp(w / base * 100, 60, 120)) end end

local function Handle(m, o, Set)
    local g = CreateFrame("Button", nil, o)
    g:SetWidth(14); g:SetHeight(14)
    g:SetFrameStrata("FULLSCREEN") -- вище за тримачі сусідів: інакше кутик ловив не той елемент
    g:SetFrameLevel(6)
    g:SetHitRectInsets(-3, -3, -3, -3)
    local t = A.Fill(g, "OVERLAY", C.brass, 0.9)
    t:SetAllPoints()
    A.Edge(g, C.black, 1)
    local fx, fy
    -- край навпроти того, за який елемент тримається: він і рухається
    function g.Place()
        if g.sizing then return end
        local point = Owner(m):GetPoint() or "CENTER"
        local side, up = point:find("RIGHT") and "LEFT" or "RIGHT", point:find("TOP") and "BOTTOM" or "TOP"
        fx = (side == "LEFT" and -1 or 1) * ((point:find("LEFT") or point:find("RIGHT")) and 1 or 2)
        fy = (up == "BOTTOM" and -1 or 1) * ((point:find("TOP") or point:find("BOTTOM")) and 1 or 2)
        g:ClearAllPoints()
        g:SetPoint("CENTER", o, up .. side)
    end
    local function Stop() if g.sizing then g.sizing = nil; g:SetScript("OnUpdate", nil); o.Corner() end end
    g:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" or InCombatLockdown() then return end
        CloseEdit()
        o.Corner()
        g.sizing = true
        local k, w, h, x0, y0, wait = UIParent:GetEffectiveScale(), m:GetWidth(), m:GetHeight(), GetCursorPosition(), select(2, GetCursorPosition()), 0
        g:SetScript("OnUpdate", function(_, dt)
            wait = wait + dt
            if wait < 0.04 then return end
            wait = 0
            local x, y = GetCursorPosition()
            if x == x0 and y == y0 then return end
            A.Hold()
            if Set(m, w + (x - x0) / k * fx, h + (y - y0) / k * fy) then A.stale = true; A.Relayout() end
        end)
    end)
    g:SetScript("OnMouseUp", Stop); g:SetScript("OnHide", Stop)
    g:SetScript("OnEnter", function() t:SetTexture(1, 1, 1, 1); Hint(m, "тягни квадратик, щоб змінити розмір.") end)
    g:SetScript("OnLeave", function() t:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.9); Hint() end)
    return g
end

local function Grip(m, o)
    local g = SIZE[m.key] and Handle(m, o, SIZE[m.key])
    o.Corner = function() if g then g.Place() end end
    o.Corner()
end

-- Стрілки зсувають обраний елемент на піксель, з Shift - на десять.
local keys, chosen = CreateFrame("Frame", "AmdirInterfaceNudge", UIParent), nil
local function Nudge(dx, dy)
    if not chosen or not A.unlocked or InCombatLockdown() then return end
    local m = Owner(chosen)
    local px = A.Px()
    local x, y = m:GetLeft() + dx * px, m:GetBottom() + dy * px
    x = math.max(0, math.min(UIParent:GetWidth() - m:GetWidth(), x))
    y = math.max(m.key == "chat" and A.InfoStuck() and Under() or 0, math.min(UIParent:GetHeight() - m:GetHeight(), y))
    m:ClearAllPoints()
    m:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
    Save(m)
    if m.overlay then m.overlay.Corner() end
end
for key, d in pairs({ UP = { 0, 1 }, DOWN = { 0, -1 }, LEFT = { -1, 0 }, RIGHT = { 1, 0 } }) do
    for _, far in ipairs({ 1, 10 }) do
        local b = CreateFrame("Button", "AmdirInterfaceNudge" .. key .. far, keys)
        b:RegisterForClicks("AnyDown")
        b:SetScript("OnClick", function() Nudge(d[1] * far, d[2] * far) end)
    end
end
local function Choose(m)
    if InCombatLockdown() then return end
    if chosen and chosen.overlay then chosen.overlay:SetEdge(C.brass, 0.9) end
    chosen = m
    ClearOverrideBindings(keys)
    if not m then return end
    m.overlay:SetEdge(C.text, 1)
    for _, key in ipairs({ "UP", "DOWN", "LEFT", "RIGHT" }) do
        SetOverrideBindingClick(keys, true, key, "AmdirInterfaceNudge" .. key .. 1)
        SetOverrideBindingClick(keys, true, "SHIFT-" .. key, "AmdirInterfaceNudge" .. key .. 10)
    end
end

local function Overlay(m)
    local o = CreateFrame("Frame", nil, m)
    o:SetAllPoints()
    o:SetFrameStrata("DIALOG")
    local fill = A.Fill(o, "BACKGROUND", C.brass, 0.22); fill:SetAllPoints()
    A.Edge(o, C.brass, 0.9)
    local t = A.Text(o, 12, C.text, "CENTER")
    t:SetPoint("CENTER")
    local function Label() t:SetText(m:GetWidth() < 60 and m.name:match("%d+") or m.name .. (A.Gone(m.key) and " (сховано)" or ""))
        if A.Gone(m.key) then fill:SetTexture(0.6, 0.12, 0.10, 0.45) else fill:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.22) end
    end
    o.Label = Label -- на вузькій панелі лише номер
    o:SetScript("OnShow", function() Label(); o.Corner() end)
    Label()
    m:SetMovable(true)
    m:SetClampedToScreen(true)
    o:EnableMouse(true)
    -- Тягнемо самі: OnDragStart чекає помітного зсуву миші, і малий рух не виходив.
    local moved
    local function Drop(self)
        if not self:GetScript("OnUpdate") then return end
        self:SetScript("OnUpdate", nil)
        Guide(true); Guide(false)
        if moved and not InCombatLockdown() then Save(Owner(m)); o.Corner() end
    end
    o:SetScript("OnHide", Drop)
    o:SetScript("OnMouseDown", function(self, button)
        if InCombatLockdown() then return end
        Choose(m)
        if button ~= "LeftButton" then return end
        moved = nil
        local step, x0, y0 = Drag(Owner(m)), GetCursorPosition()
        self:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition()
            if not moved and math.abs(x - x0) < 2 and math.abs(y - y0) < 2 then return end
            moved = true
            step()
        end)
    end)
    o:SetScript("OnMouseUp", function(self, button)
        if button == "LeftButton" then Drop(self) end
        if button == "RightButton" and not InCombatLockdown() then OpenEdit(m) end
    end)
    o:EnableMouseWheel(true)
    o:SetScript("OnMouseWheel", function(_, d)
        if InCombatLockdown() then return end
        local m = Owner(m)
        Save(m)
        local p = A.db.pos[m.key]
        local i = IsShiftKeyDown() and 2 or 3
        p[i] = p[i] + d
        A:PlaceMover(m)
    end)
    o:SetScript("OnEnter", function() Hint(m, "тягни мишкою, правий клік - розміри, стрілки - точно (Shift - по 10).") end)
    o:SetScript("OnLeave", function() Hint() end)
    Grip(m, o)
    return o
end

function A.ShowMover(m) m.overlay = m.overlay or Overlay(m); m.overlay:Show() end

local function Grid()
    grid = CreateFrame("Frame", nil, UIParent)
    grid:SetAllPoints()
    grid:SetFrameStrata("BACKGROUND")
    A.Fill(grid, "BACKGROUND", C.black, 0.45):SetAllPoints()
    local w, h, px = UIParent:GetWidth(), UIParent:GetHeight(), A.Px()
    for i = -20, 20 do
        for _, vertical in ipairs({ true, false }) do
            local at = i * 40
            if math.abs(at) < (vertical and w or h) / 2 then
                local l = A.Fill(grid, "BORDER", i == 0 and C.brass or C.text, i == 0 and 0.6 or 0.10)
                if vertical then l:SetPoint("TOP", at, 0); l:SetPoint("BOTTOM", at, 0); l:SetWidth(px)
                else l:SetPoint("LEFT", 0, at); l:SetPoint("RIGHT", 0, at); l:SetHeight(px) end
            end
        end
    end
    local bar = CreateFrame("Frame", nil, grid)
    bar:SetFrameStrata("FULLSCREEN_DIALOG")
    bar:SetWidth(720); bar:SetHeight(94)
    bar:SetPoint("TOP", 0, -120)
    A.Panel(bar, 0.97)
    bar:EnableMouse(true); bar:SetMovable(true); bar:SetClampedToScreen(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", bar.StartMoving)
    bar:SetScript("OnDragStop", function() bar:StopMovingOrSizing(); bar:SetUserPlaced(false) end)
    local t = A.Text(bar, 13, C.text, "CENTER")
    t:SetPoint("TOP", 0, -10)
    t:SetWidth(700)
    grid.hint = t
    Hint()
    local done = A.Button(bar, 210, 24, "Готово", function() A:Unlock(false) end):Kind("gold")
    done:SetPoint("BOTTOMLEFT", 16, 9)
    local stick
    stick = A.Button(bar, 210, 24, "Прилипання", function() A.db.nosnap = not A.db.nosnap or nil; stick:On(not A.db.nosnap) end, "Прилипання", "Краї й середини підганяються до сусідів. Тримай Shift, щоб рухати вільно.")
    stick:SetPoint("BOTTOM", 0, 9)
    stick:On(not A.db.nosnap)
    A.Button(bar, 210, 24, "Усе на місця", A.ResetPlaces):SetPoint("BOTTOMRIGHT", -16, 9)
    if A.modules.bars.running then
        local less, more, many
        local function Draw() local n = A.BarCount(); many:SetText("Панелей дій: " .. n); less:Use(n > 1); more:Use(n < #A.BARS) end
        local function Step(d) A.Hold(); A.SetBarCount(A.BarCount() + d); Draw() end
        less = A.Button(bar, 210, 24, "- панель", function() Step(-1) end, "Прибрати останню панель", "Заклинання на ній лишаються: повернеш панель, і вони на місці.")
        less:SetPoint("BOTTOMLEFT", 16, 38)
        more = A.Button(bar, 210, 24, "+ панель", function() Step(1) end, "Додати панель", "Найбільше від 6 до 10, залежно від класу.")
        more:SetPoint("BOTTOMRIGHT", -16, 38)
        many = A.Text(bar, 13, C.brass, "CENTER")
        many:SetPoint("BOTTOM", 0, 43)
        bar:SetScript("OnShow", Draw)
        Draw()
    end
end

function A:Unlock(on)
    if on and InCombatLockdown() then self.Print("у бою елементи не рухаються.") return end
    if on == nil then on = not self.unlocked end
    self.unlocked = on
    if on and not grid then Grid() end
    if self.aiCell then self.aiCell:SetFrameStrata(on and "FULLSCREEN" or self.aiCell:GetParent():GetFrameStrata()) end
    if not on then
        CloseEdit()
        Choose()
        -- приклад рейду лишався на екрані й після розставлення
        if A.RaidShown() then A.RaidExample(0) end
    end
    if grid then if on then grid:Show() else grid:Hide() end end
    for _, m in ipairs(movers) do
        if on and not m.off then A.ShowMover(m) elseif m.overlay then m.overlay:Hide() end
    end
end
A:On("PLAYER_REGEN_DISABLED", function() if A.unlocked then A:Unlock(false) end end)
