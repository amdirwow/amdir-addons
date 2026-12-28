-- Amdir Interface: власна смуга заклинання. Не залежить від «Рамок»: працює і зі стандартними.
local _, A = ...
local C = A.C
local db
local bars = {}

local function Read(unit)
    local name, _, text, icon, from, to, _, _, locked = UnitCastingInfo(unit)
    if name then return "cast", text ~= "" and text or name, icon, from / 1000, to / 1000, locked end
    name, _, text, icon, from, to, _, locked = UnitChannelInfo(unit)
    if name then return "channel", text ~= "" and text ~= CHANNELING and text or name, icon, from / 1000, to / 1000, locked end
end

local sent, lag = nil, 0
local function Color(bar, locked)
    if locked then bar:SetStatusBarColor(0.45, 0.47, 0.54)
    elseif db.color == "class" then local r, g, b = A.ClassColor(A.CLASS); bar:SetStatusBarColor(r * 0.8, g * 0.8, b * 0.8)
    else bar:SetStatusBarColor(unpack(C.brass)) end
end
local function Clock(v) return (("%.1f"):format(math.max(0, v)):gsub("%.", ",")) end

local function Update(h)
    local bar, unit, now = h.bar, h.unit, GetTime()
    if unit == "player" and UnitHasVehicleUI and UnitHasVehicleUI("player") and UnitCastingInfo("vehicle") then unit = "vehicle" end
    local kind, name, icon, from, to, locked = Read(unit)
    if not kind and A.unlocked then -- приклад, поки розставляють елементи
        local t = now % 3
        kind, name, icon, from, to = "cast", "Приклад заклинання", "Interface\\Icons\\Spell_Holy_FlashHeal", now - t, now - t + 3
    end
    if kind then
        h.fade, h.failed = nil, nil
        local all, left = math.max(0.01, to - from), to - now
        bar:SetMinMaxValues(0, all)
        bar:SetValue(math.max(0, math.min(all, kind == "cast" and now - from or left)))
        if h.name ~= name or h.locked ~= locked or h.from ~= from then
            h.name, h.locked, h.from = name, locked, from
            bar.text:SetText(name); bar.icon:SetTexture(icon); Color(bar, locked)
            local late = h.unit == "player" and db.lag and kind == "cast" and math.min(all, lag) or 0
            if late > 0.02 then bar.late:SetWidth(math.max(1, late / all * bar:GetWidth())); bar.late:Show() else bar.late:Hide() end
        end
        bar.time:SetText(db.time == "none" and "" or db.time == "both" and Clock(left) .. " / " .. Clock(all) or Clock(left))
        bar.spark:Show()
        h.body:SetAlpha(1); h.body:Show()
    elseif h.body:IsShown() then
        if not h.fade then
            h.fade = now + (h.failed and 0.7 or 0.15)
            bar.spark:Hide(); bar.late:Hide(); bar.time:SetText("")
            local _, all = bar:GetMinMaxValues()
            bar:SetValue(all)
            if h.failed then bar:SetStatusBarColor(0.72, 0.22, 0.20); bar.text:SetText(h.failed) end
        end
        local left = h.fade - now
        if left <= 0 then h.body:Hide(); h.fade, h.failed, h.name, h.from = nil, nil, nil, nil else h.body:SetAlpha(math.min(1, left / 0.15)) end
    end
end

local function Fit(h)
    local w, high = db.w, db.h
    h.mover:SetWidth(w); h.mover:SetHeight(high)
    local bar, side = h.bar, db.icon and high + 3 or 0
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", side, 0); bar:SetPoint("BOTTOMRIGHT")
    if db.icon then h.box:Show() else h.box:Hide() end
    h.box:SetWidth(high); h.box:SetHeight(high)
    for _, t in ipairs({ bar.text, bar.time }) do t:SetFont(A.TEXT, db.font); t:SetHeight(db.font + 2) end
    h.name, h.from = nil, nil -- перемалювати
end

local function New(key, title, unit, y)
    local h = CreateFrame("Frame", "AmdirInterfaceCast_" .. unit, UIParent)
    h.unit = unit
    h.mover = A:Mover(key, title, db.w, db.h, "BOTTOM", 0, y)
    h.mover.Fit = function() Fit(h) end
    h:SetAllPoints(h.mover)
    h:SetFrameStrata("MEDIUM")
    local body = CreateFrame("Frame", nil, h) -- ховаємо лише її: OnUpdate самої h має йти далі
    body:SetAllPoints(); body:Hide()
    h.body = body
    local bar = A.StatusBar(body)
    A.Edge(bar, C.black, 1, 1); A.Shadow(bar)
    h.bar = bar
    h.box = CreateFrame("Frame", nil, bar)
    h.box:SetPoint("RIGHT", bar, "LEFT", -3, 0)
    bar.icon = h.box:CreateTexture(nil, "ARTWORK")
    bar.icon:SetAllPoints(); A.Crop(bar.icon)
    A.Edge(h.box, C.black, 1, 1); A.Shadow(h.box)
    bar.late = bar:CreateTexture(nil, "ARTWORK")
    bar.late:SetTexture(0.80, 0.25, 0.22, 0.55)
    bar.late:SetPoint("TOPRIGHT"); bar.late:SetPoint("BOTTOMRIGHT")
    bar.spark = bar:CreateTexture(nil, "OVERLAY")
    bar.spark:SetTexture(1, 1, 1, 0.75); bar.spark:SetWidth(2)
    bar.spark:SetPoint("TOP", bar:GetStatusBarTexture(), "TOPRIGHT"); bar.spark:SetPoint("BOTTOM", bar:GetStatusBarTexture(), "BOTTOMRIGHT")
    bar.time = A.Text(bar, 11, C.text, "RIGHT"); bar.time:SetPoint("RIGHT", -5, 0)
    bar.text = A.Text(bar, 11, C.text); bar.text:SetPoint("LEFT", 5, 0); bar.text:SetPoint("RIGHT", bar.time, "LEFT", -6, 0)
    h:SetScript("OnUpdate", Update)
    Fit(h)
    bars[unit] = h
end

function A.RefreshCast() for _, h in pairs(bars) do Fit(h) end end

A:Module("cast", {
    name = "Смуга заклинання", tip = "Своя смуга заклинання замість ігрової. Рухається й тягнеться в режимі редагування. Працює і без наших рамок.",
    rivals = { "Quartz" },
    options = {
        { key = "time", type = "choice", text = "Час", list = { { "left", "Скільки лишилось" }, { "both", "Лишилось / усього" }, { "none", "Не показувати" } }, default = "left", apply = "RefreshCast" },
        { key = "color", type = "choice", text = "Колір", list = { { "brass", "Латунний" }, { "class", "Твого класу" } }, default = "brass", apply = "RefreshCast" },
        { key = "w", type = "slider", text = "Ширина", min = 120, max = 500, step = 2, default = 244, apply = "RefreshCast" },
        { key = "h", type = "slider", text = "Висота", min = 12, max = 48, step = 1, default = 22, apply = "RefreshCast" },
        { key = "font", type = "slider", text = "Розмір шрифту", min = 8, max = 22, step = 1, default = 11, apply = "RefreshCast" },
        { key = "icon", type = "switch", text = "Іконка заклинання", default = true, apply = "RefreshCast" },
        { key = "lag", type = "switch", text = "Затримка зв'язку", default = true, apply = "RefreshCast", tip = "Червоний кінець смуги: наступне заклинання вже можна натискати." },
        { key = "target", type = "switch", text = "Окрема смуга цілі", default = false, reload = true, tip = "Така сама велика смуга для заклинання цілі, стоїть де поставиш. Сіра - перервати не можна." },
        { key = "focus", type = "switch", text = "Окрема смуга фокуса", default = false, reload = true },
    },
    Enable = function(_, d)
        db = d
        for _, f in ipairs({ CastingBarFrame, PetCastingBarFrame }) do f:UnregisterAllEvents(); f:Hide() end
        New("castbar", "Заклинання", "player", 181)
        if d.target then New("casttarget", "Заклинання цілі", "target", 330) end
        if d.focus then New("castfocus", "Заклинання фокуса", "focus", 362) end
        A:On("UNIT_SPELLCAST_SENT", function(_, unit) if unit == "player" then sent = GetTime() end end)
        A:On("UNIT_SPELLCAST_START", function(_, unit) if unit == "player" and sent then lag, sent = math.min(1, GetTime() - sent), nil end end)
        -- FAILED приходить і тоді, коли натиснули друге заклинання під час першого: тоді перше ще йде, і напис не з'явиться
        A:On("UNIT_SPELLCAST_INTERRUPTED UNIT_SPELLCAST_FAILED", function(event, unit)
            local h = bars[unit]
            if h and h.body:IsShown() and not h.fade then h.failed = event == "UNIT_SPELLCAST_INTERRUPTED" and "Перервано" or h.failed or "Не вийшло" end
        end)
        A:On("PLAYER_TARGET_CHANGED", function() if bars.target then bars.target.body:Hide(); bars.target.fade = nil end end)
        A:On("PLAYER_FOCUS_CHANGED", function() if bars.focus then bars.focus.body:Hide(); bars.focus.fade = nil end end)
        A.OnPlan(A.RefreshCast)
    end,
})
