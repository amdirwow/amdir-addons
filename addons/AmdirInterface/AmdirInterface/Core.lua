-- Amdir Interface: палітра, шрифти, панелі, модулі, збереження.
local ADDON, A = ...
AmdirInterface = A
A.version = GetAddOnMetadata(ADDON, "Version")

local PATH = "Interface\\AddOns\\AmdirInterface\\Media\\"
A.TEXT, A.TITLE = PATH .. "Fonts\\arsenal.ttf", PATH .. "Fonts\\philosopher.ttf"
A.BAR, A.SHADOW, A.GLOSS, A.WHITE = PATH .. "Bar", PATH .. "Shadow", PATH .. "Gloss", "Interface\\Buttons\\WHITE8X8"

A.C = {
    ink = { 0.030, 0.036, 0.052 }, panel = { 0.055, 0.066, 0.094 }, raised = { 0.095, 0.113, 0.158 }, line = { 0.17, 0.20, 0.27 },
    brass = { 0.84, 0.63, 0.24 }, text = { 0.93, 0.91, 0.85 }, mute = { 0.56, 0.60, 0.68 }, green = { 0.49, 0.86, 0.42 }, red = { 0.95, 0.40, 0.34 },
    black = { 0, 0, 0 },
}
local C = A.C

function A.Print(text) DEFAULT_CHAT_FRAME:AddMessage("|cffd6a13dAmdir Interface:|r " .. text) end
A.Dummy = function() end
A.Hidden = CreateFrame("Frame", "AmdirInterfaceHidden", UIParent)
A.Hidden:Hide()
A.CLASS = select(2, UnitClass("player"))

---------------------------------------------------------------------------------------------------
-- Числа й текст

function A.Short(v)
    v = v or 0
    if v >= 1e6 then return (("%.1fм"):format(v / 1e6):gsub("%.", ",")) end
    if v >= 1e5 then return ("%dк"):format(v / 1e3) end
    if v >= 1e4 then return (("%.1fк"):format(v / 1e3):gsub("%.", ",")) end
    return tostring(v)
end

-- Перші n літер: кирилична займає два байти.
function A.Cut(s, n)
    if not s then return "" end
    local bytes, count, i = #s, 0, 1
    while i <= bytes do
        count = count + 1
        if count > n then return s:sub(1, i - 1) end
        local b = s:byte(i)
        i = i + (b >= 240 and 4 or b >= 224 and 3 or b >= 192 and 2 or 1)
    end
    return s
end

function A.Clock(sec)
    if sec >= 86400 then return ("%dд"):format(sec / 86400 + 0.5) end
    if sec >= 3600 then return ("%dг"):format(sec / 3600 + 0.5) end
    if sec >= 60 then return ("%d:%02d"):format(sec / 60, sec % 60) end
    return ("%d"):format(math.ceil(sec))
end

function A.ClassColor(class)
    local c = RAID_CLASS_COLORS[class or ""]
    if c then return c.r, c.g, c.b end
    return 0.75, 0.75, 0.75
end
function A.Hex(r, g, b) return ("|cff%02x%02x%02x"):format(r * 255, g * 255, b * 255) end

local function Coin(n, kind) return n .. "|TInterface\\MoneyFrame\\UI-" .. kind .. "Icon:0:0:2:0|t" end
-- all - ще й мідь, коли є золото
function A.Money(v, all)
    local g, s, c = math.floor(v / 10000), math.floor(v / 100) % 100, v % 100
    if g > 0 then return Coin(g, "Gold") .. " " .. Coin(s, "Silver") .. (all and " " .. Coin(c, "Copper") or "") end
    if s > 0 then return Coin(s, "Silver") .. " " .. Coin(c, "Copper") end
    return Coin(c, "Copper")
end
function A.Gold(v) return Coin(math.floor(v / 10000), "Gold") end

---------------------------------------------------------------------------------------------------
-- Цеглинки

-- Одна справжня точка екрана в координатах рамки: лінії лишаються тонкими за будь-якого масштабу.
-- Висоті з налаштувань вірити не можна: у віконному режимі вікно буває нижчим, і тонша за точку лінія місцями зникає.
-- Тому міряємо саму точку: висота напису завжди ціле число точок, отже найменша різниця між розмірами і є точка.
local point, ruler
local function Measure()
    local h = tonumber((GetCVar("gxResolution") or ""):match("x(%d+)")) or 1080
    local guess = 768 / h
    ruler = ruler or UIParent:CreateFontString()
    local k, list, best = UIParent:GetEffectiveScale(), {}, nil
    for size = 10, 40 do
        ruler:SetFont(A.TEXT, size * guess / k); ruler:SetText("Щ")
        list[#list + 1] = ruler:GetStringHeight() * k
    end
    ruler:SetText("")
    for i = 2, #list do
        local step = list[i] - list[i - 1]
        if step > 0.05 and (not best or step < best) then best = step end
    end
    for _, v in ipairs(list) do if best and math.abs(v / best - math.floor(v / best + 0.5)) > 0.05 then best = nil end end
    if best then -- уточнюємо за найбільшим написом і звіряємо зі здоровим глуздом
        local top = list[#list]
        best = top / math.floor(top / best + 0.5)
        if best < guess * 0.5 or best > guess * 4 then best = nil end
    end
    return (best or guess) * 1.01 -- запас на округлення
end
function A.Px(f)
    point = point or Measure()
    return point / ((f or UIParent):GetEffectiveScale())
end

function A.Fill(parent, layer, color, alpha)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    color = color or C.raised
    t:SetTexture(color[1], color[2], color[3], alpha or 1)
    return t
end

A.fontStrings = setmetatable({}, { __mode = "k" })
function A.Text(parent, size, color, justify, title, outline)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(title and A.TITLE or A.TEXT, size, outline and "OUTLINE" or nil)
    if color then fs:SetTextColor(unpack(color)) end
    fs:SetJustifyH(justify or "LEFT")
    fs:SetShadowColor(0, 0, 0, outline and 0 or 0.9)
    fs:SetShadowOffset(1, -1)
    return fs
end

-- Розмір вікна чи масштаб змінився - перекладаємо всі рамки під нову точку.
local edges = {}
do
    local w, wait = CreateFrame("Frame"), nil
    w:Hide()
    local function Later() wait = 0.3; w:Show() end
    w:SetScript("OnEvent", Later)
    UIParent:HookScript("OnSizeChanged", Later) -- зміна масштабу подій не шле
    w:SetScript("OnUpdate", function(_, dt)
        wait = wait - dt
        if wait > 0 then return end
        w:Hide()
        point = nil
        for _, lay in ipairs(edges) do lay() end
    end)
    w:RegisterEvent("DISPLAY_SIZE_CHANGED"); w:RegisterEvent("UI_SCALE_CHANGED"); w:RegisterEvent("PLAYER_ENTERING_WORLD")
end

-- Тонка рамка навколо f: d - на скільки точок назовні.
function A.Edge(f, color, alpha, d, layer, thick)
    local out = d or 0
    local e = {}
    for i = 1, 4 do e[i] = A.Fill(f, layer or "BORDER", color or C.line, alpha) end
    local was
    local function Lay()
        local px = A.Px(f)
        if px == was then return end
        was = px
        local d = out * px
        px = px * (thick or 1)
        e[1]:SetPoint("TOPLEFT", -d, d); e[1]:SetPoint("TOPRIGHT", d, d); e[1]:SetHeight(px)
        e[2]:SetPoint("BOTTOMLEFT", -d, -d); e[2]:SetPoint("BOTTOMRIGHT", d, -d); e[2]:SetHeight(px)
        e[3]:SetPoint("TOPLEFT", -d, d); e[3]:SetPoint("BOTTOMLEFT", -d, -d); e[3]:SetWidth(px)
        e[4]:SetPoint("TOPRIGHT", d, d); e[4]:SetPoint("BOTTOMRIGHT", d, -d); e[4]:SetWidth(px)
    end
    Lay()
    edges[#edges + 1] = Lay
    f.SetEdge = function(_, c, a, g, b)
        if type(c) == "table" then for i = 1, 4 do e[i]:SetTexture(c[1], c[2], c[3], a or 1) end
        else for i = 1, 4 do e[i]:SetTexture(c, a, g, b or 1) end end
    end
    return e
end

function A.Shadow(f, size, alpha)
    local s = CreateFrame("Frame", nil, f)
    size = size or 5
    s:SetPoint("TOPLEFT", -size, size)
    s:SetPoint("BOTTOMRIGHT", size, -size)
    s:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
    s:SetBackdrop({ edgeFile = A.SHADOW, edgeSize = size })
    s:SetBackdropBorderColor(0, 0, 0, alpha or 0.7)
    f.shadow = s
    return s
end

-- Темна панель: тло, лінія, тінь.
function A.Panel(f, alpha, shadow)
    f.bg = A.Fill(f, "BACKGROUND", C.ink, alpha or 0.9)
    f.bg:SetAllPoints()
    A.Edge(f)
    if shadow ~= false then A.Shadow(f) end
    return f
end

function A.StatusBar(parent)
    local b = CreateFrame("StatusBar", nil, parent)
    b:SetStatusBarTexture(A.BAR)
    b:GetStatusBarTexture():SetHorizTile(false)
    b.back = A.Fill(b, "BACKGROUND", C.panel, 0.95)
    b.back:SetAllPoints()
    return b
end

function A.Crop(t) t:SetTexCoord(0.08, 0.92, 0.08, 0.92) end

-- Рамку ховаємо під невидиму, а не підміняємо їй Show: ігровий менеджер станів, спіткнувшись об чужу функцію,
-- втрачає право показувати захищені рамки до кінця бою.
function A.Kill(f)
    if not f then return end
    if f:IsObjectType("Texture") or f:IsObjectType("FontString") then f:Hide(); f.Show = A.Dummy return end
    f:UnregisterAllEvents()
    f:Hide()
    f:SetParent(A.Hidden)
end

-- Зняти намальоване грою, лишивши саму рамку.
function A.Strip(f, keep)
    if not f then return end
    local field = f:IsObjectType("EditBox")
    for _, r in ipairs({ f:GetRegions() }) do
        if r:IsObjectType("Texture") and not (keep and keep[r]) then
            -- у полі вводу безіменні однотонні текстури - це курсор і виділення самої гри
            local path = field and not r:GetName() and r:GetTexture()
            if not field or r:GetName() or path and path ~= "SolidTexture" then r:SetTexture(nil) end
        end
    end
end

function A.Tip(f, title, text, anchor)
    GameTooltip:SetOwner(f, anchor or "ANCHOR_TOP")
    GameTooltip:SetText(title, 1, 1, 1, 1, true)
    if text then GameTooltip:AddLine(text, 0.75, 0.78, 0.84, true) end
    GameTooltip:Show()
end

-- Підказка не має закривати того, про що вона. Біля краю екрана гра зсуває її назад, просто на кнопку під мишкою,
-- тож переставляємо самі: над кнопкою, під нею, а як і там тісно - збоку. Стосується й підказок інших аддонів.
local function Uncover(tip)
    local f = tip:GetOwner()
    if not f or f == UIParent or f == WorldFrame or not f.GetLeft or tip.GetAnchorType and tip:GetAnchorType() == "ANCHOR_CURSOR" then return end
    local l, r, b, t, tl, tr, tb, tt = f:GetLeft(), f:GetRight(), f:GetBottom(), f:GetTop(), tip:GetLeft(), tip:GetRight(), tip:GetBottom(), tip:GetTop()
    if not (l and r and b and t and tl and tr and tb and tt) then return end
    local fs, ts = f:GetEffectiveScale(), tip:GetEffectiveScale()
    local k = fs / ts -- усе в мірках підказки
    l, r, b, t = l * k, r * k, b * k, t * k
    if r - l > 420 or t - b > 150 then return end -- великі рамки (карта, чат) накривати можна
    if tl >= r - 1 or tr <= l + 1 or tb >= t - 1 or tt <= b + 1 then return end
    local W, H = UIParent:GetWidth() * UIParent:GetEffectiveScale() / ts, UIParent:GetHeight() * UIParent:GetEffectiveScale() / ts
    local w, h, gap = tr - tl, tt - tb, 6
    local x, y = math.max(0, math.min(W - w, (l + r - w) / 2)), math.max(h, math.min(H, t))
    local at
    if t + gap + h <= H then at, y = "BOTTOMLEFT", t + gap
    elseif b - gap - h >= 0 then at, y = "TOPLEFT", b - gap
    elseif l - gap - w >= 0 then at, x = "TOPRIGHT", l - gap
    elseif r + gap + w <= W then at, x = "TOPLEFT", r + gap
    else return end
    tip:ClearAllPoints()
    tip:SetPoint(at, UIParent, "BOTTOMLEFT", x, y)
end
hooksecurefunc(GameTooltip, "Show", Uncover)
GameTooltip:HookScript("OnShow", Uncover)
GameTooltip:HookScript("OnUpdate", Uncover) -- підказка росте й після показу

---------------------------------------------------------------------------------------------------
-- Події, відкладені дії, "після бою"

local bus, handlers = CreateFrame("Frame"), {}
bus:SetScript("OnEvent", function(_, event, ...)
    for _, f in ipairs(handlers[event]) do f(event, ...) end
end)
function A:On(events, f)
    for event in events:gmatch("%S+") do
        if not handlers[event] then handlers[event] = {}; bus:RegisterEvent(event) end
        table.insert(handlers[event], f)
    end
end

local timers, clock = {}, CreateFrame("Frame")
clock:Hide()
clock:SetScript("OnUpdate", function(self)
    local now, due = GetTime(), nil
    for key, t in pairs(timers) do if t.at <= now then due = due or {}; due[key] = t.f end end
    if due then
        for key in pairs(due) do timers[key] = nil end
        for _, f in pairs(due) do f() end
    end
    if not next(timers) then self:Hide() end
end)
function A.After(key, delay, f) timers[key] = { at = GetTime() + delay, f = f }; clock:Show() end

-- Захищені рамки в бою чіпати не можна.
local waiting = {}
function A.Safe(key, f)
    if InCombatLockdown() then waiting[key] = f else f() end
end
A:On("PLAYER_REGEN_ENABLED", function()
    local w = waiting
    waiting = {}
    for _, f in pairs(w) do f() end
end)

---------------------------------------------------------------------------------------------------
-- Модулі
-- def: name, tip, rivals (аддони, що роблять те саме), options, Enable(self, db)

A.modules, A.order = {}, {}
function A:Module(id, def)
    def.id = id
    self.modules[id] = def
    self.order[#self.order + 1] = def
    return def
end

function A:Rival(def)
    local own = def.Rival and def.Rival()
    if own then return own end
    for _, name in ipairs(def.rivals or {}) do
        if IsAddOnLoaded(name) then return name end
    end
end

function A:Defaults()
    local db = self.db
    db.on, db.pos = db.on or {}, db.pos or {}
    -- до 1.10.11 пам'ятали лише одне розставлення й самі місця
    if db.oldPos then
        db.saved = db.saved or {}
        tinsert(db.saved, { pos = db.oldPos, hold = db.oldHold })
        db.oldPos, db.oldHold = nil, nil
    end
    -- налаштування версії 1.0
    local b = db.bars
    if b and b.rows then b.count, b.rows, b.right, b.empty = b.rows + b.right, nil, nil, true end
    if db.raid and db.raid.look == nil and db.raid.w == 68 and db.raid.h == 34 then db.raid.w, db.raid.h = nil, nil end -- старий типовий розмір
    if db.units and type(db.units.portrait) == "boolean" then db.units.portrait = db.units.portrait and "model" or "none" end
    -- до 1.16 числа здоров'я належали рамкам Amdir
    local u = db.units
    if u and (u.hpself or u.hpother) then
        db.hp = db.hp or {}
        db.hp.me, db.hp.other = db.hp.me or u.hpself, db.hp.other or u.hpother
        u.hpself, u.hpother = nil, nil
    end
    for _, m in ipairs(self.order) do
        if db.on[m.id] == nil then db.on[m.id] = m.off ~= true end
        db[m.id] = db[m.id] or {}
        for _, o in ipairs(m.options or {}) do
            if o.key and db[m.id][o.key] == nil then db[m.id][o.key] = type(o.default) == "table" and {} or o.default end
        end
    end
end

function A:Reset() A.ResetProfile() end

A:On("ADDON_LOADED", function(_, name)
    if name ~= ADDON then return end
    AmdirInterfaceDB = AmdirInterfaceDB or {}
    AmdirInterfaceCharDB = AmdirInterfaceCharDB or {}
    A.db = A.LoadProfile()
    A:Defaults()
    A.PickFonts()
    if A.db.on.fonts and not IsAddOnLoaded("ElvUI") then A.LoadFonts() end -- до того, як решта аддонів створить свої написи
end)

A:On("PLAYER_LOGIN", function()
    if IsAddOnLoaded("ElvUI") then
        A.off = "ElvUI"
        A.Print("працює ElvUI. Два інтерфейси разом не живуть: вимкни один з них.")
        return
    end
    A.LoadMeter()
    A.plan = A.Plan()
    for _, m in ipairs(A.order) do
        m.rival = A:Rival(m)
        if A.db.on[m.id] and not m.rival then
            local ok, err = pcall(m.Enable, m, A.db[m.id])
            m.running = ok
            if not ok then A.Print("модуль \"" .. m.name .. "\" не запустився: " .. tostring(err)); geterrorhandler()(err) end
        end
    end
    A:LayoutMovers()
    if not A.db.welcomed then A.After("welcome", 8, function() A:Welcome() end) end
end)
