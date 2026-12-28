-- Amdir Interface: здоров'я числами. Однакове налаштування і для наших рамок (мітки ai:hp в Units.lua), і для звичайних ігрових.
local _, A = ...

-- Смуги звичайних рамок. Сховані (бо працюють наші чи чужі рамки) просто пропускаємо.
local bars = {}
local function Add(name, mine, size)
    local bar = _G[name .. "HealthBar"]
    if not bar then return end
    local holder = CreateFrame("Frame", nil, bar)
    holder:SetAllPoints(bar)
    holder:SetFrameLevel(bar:GetFrameLevel() + 6) -- оздоба рамки лежить поверх смуги
    local text = A.Text(holder, size, A.C.text, "CENTER", nil, true)
    text:SetPoint("CENTER", 0, 0.5)
    bars[#bars + 1] = { bar = bar, text = text, mine = mine, own = bar.TextString, dead = _G[name .. "TextureFrameDeadText"] }
end

local function Draw(b)
    local how, unit = A.db.hp[b.mine and "me" or "other"], b.bar.unit
    if b.own then b.own:SetAlpha(how == "none" and 1 or 0) end -- гра пише своє число на тому самому місці
    local s = how ~= "none" and unit and UnitExists(unit) and A.Health(unit, how) or ""
    if b.dead and unit and UnitIsDeadOrGhost(unit) then s = "" end -- «Труп» гра пише сама
    if s ~= b.now then b.now = s; b.text:SetText(s) end
end

local HP = { { "both", "8540  72%" }, { "pct", "72%" }, { "num", "8540" }, { "max", "8540 / 11,8к" }, { "none", "Немає" } }
A:Module("hp", {
    name = "Здоров'я числами", tip = "Числа на смугах здоров'я. Працює і на рамках Amdir, і на звичайних рамках гри.",
    options = {
        { key = "me", type = "choice", text = "Твоє здоров'я", list = HP, default = "both", apply = "RefreshHealth" },
        { key = "other", type = "choice", text = "Здоров'я цілі, фокуса, босів і групи", list = HP, default = "both", apply = "RefreshHealth" },
    },
    Enable = function()
        Add("PlayerFrame", true, 11)
        Add("TargetFrame", false, 11)
        Add("FocusFrame", false, 11)
        for i = 1, 4 do Add("Boss" .. i .. "TargetFrame", false, 11); Add("PartyMemberFrame" .. i, false, 9) end
        local wait = 0
        CreateFrame("Frame"):SetScript("OnUpdate", function(_, dt)
            wait = wait + dt
            if wait < 0.1 then return end
            wait = 0
            for _, b in ipairs(bars) do if b.bar:IsVisible() then Draw(b) end end
        end)
    end,
})

function A:RefreshHealth()
    for _, b in ipairs(bars) do Draw(b) end
    self:RefreshUnits()
end
