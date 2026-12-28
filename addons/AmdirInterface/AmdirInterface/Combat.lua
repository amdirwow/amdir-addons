-- Amdir Interface: підказки посеред екрана під час бою. Не залежать від «Рамок»: працюють і зі стандартними.
local _, A = ...
local C = A.C
local db

local function Icon(parent, size)
    local f = CreateFrame("Frame", nil, parent)
    f:SetWidth(size); f:SetHeight(size)
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetAllPoints(); A.Crop(f.icon)
    A.Edge(f, C.black, 1, 1); A.Shadow(f, 4)
    return f
end
local function Away() return UnitIsDeadOrGhost("player") or UnitInVehicle("player") or UnitOnTaxi("player") end
local function Grouped() return GetNumRaidMembers() + GetNumPartyMembers() > 0 end

---------------------------------------------------------------------------------------------------
-- Спалах: заклинання чи тринька знову готові

local watch, queue, muted = {}, {}, {}
local function Trouble() return IsAddOnLoaded("Doom_CooldownPulse") end
-- Руни відновлюються по десять секунд, і кожен удар спалахував би сам за себе.
local function Least() return A.CLASS == "DEATHKNIGHT" and math.max(db.least, 10.5) or db.least end
local function Follow(key, name, icon, get)
    local start, duration = get()
    if not start or start == 0 or duration < Least() or muted[A.Lower(name)] then return end
    watch[key] = { icon = icon, get = get }
end
local function Mute()
    wipe(muted)
    for word in (db.mute or ""):gmatch("[^,]+") do muted[A.Lower(strtrim(word))] = true end
end

local function Pulse()
    local m = A:Mover("pulse", "Спалах готового заклинання", db.size, db.size, "CENTER", 0, 90)
    m.Fit = function() m:SetWidth(db.size); m:SetHeight(db.size) end
    local f = Icon(m, db.size)
    f:SetPoint("CENTER"); f:Hide()
    local host, wait, age = CreateFrame("Frame"), 0, nil
    host:SetScript("OnUpdate", function(_, dt)
        wait = wait + dt
        if wait >= 0.1 then
            wait = 0
            local now = GetTime()
            for key, w in pairs(watch) do
                local start, duration, on = w.get()
                -- on = 0: ефект ще діє, відлік почнеться після нього. Коротке - це загальне відновлення.
                if not start then watch[key] = nil
                elseif on ~= 0 and (start == 0 or duration <= 1.5 or start + duration <= now) then
                    watch[key] = nil
                    if #queue < 5 then queue[#queue + 1] = w.icon end
                end
            end
        end
        if not age then
            local icon = tremove(queue, 1)
            if icon and not db.pulse then icon = nil end
            if not icon and A.unlocked then icon = "Interface\\Icons\\Spell_Holy_FlashHeal" end
            if not icon then return end
            f.icon:SetTexture(icon); f:SetAlpha(0); f:Show()
            age = 0
        end
        age = age + dt
        if age >= 0.8 then age = nil; f:Hide() return end
        local size = db.size * (1 + 0.35 * math.max(0, 1 - age / 0.2))
        f:SetWidth(size); f:SetHeight(size)
        f:SetAlpha(age < 0.15 and age / 0.15 or age > 0.5 and (0.8 - age) / 0.3 or 1)
    end)
    A:On("UNIT_SPELLCAST_SUCCEEDED", function(_, unit, name)
        if unit ~= "player" or not name or not db.pulse then return end
        local icon = GetSpellTexture(name)
        if not icon then return end -- не з книги заклинань: речі, ефекти
        A.After("pulse" .. name, 0.3, function() Follow(name, name, icon, function() return GetSpellCooldown(name) end) end)
    end)
    A:On("BAG_UPDATE_COOLDOWN", function()
        if not db.pulse then return end
        for slot = 13, 14 do
            local link = GetInventoryItemLink("player", slot)
            if link and not watch[slot] then
                -- зняв чи замінив, доки чекали: про стару річ уже не нагадуємо
                Follow(slot, link:match("%[(.-)%]") or "", GetInventoryItemTexture("player", slot), function()
                    if GetInventoryItemLink("player", slot) == link then return GetInventoryItemCooldown("player", slot) end
                end)
            end
        end
    end)
    A:On("PLAYER_ENTERING_WORLD", function() wipe(watch); wipe(queue) end)
end

---------------------------------------------------------------------------------------------------
-- Нагадування: чого на тобі бракує
-- own - що вмієш сам (показуємо перше відоме), also - що дає те саме від інших, fight - лише в бою: триває дві хвилини

local NEED = {
    WARRIOR = { { form = true, own = { 2457, 71, 2458 }, text = "Стійка" }, { own = { 6673, 469 }, also = { 19740, 25782 }, fight = true } },
    DEATHKNIGHT = { { form = true, own = { 48266, 48263, 48265 }, text = "Присутність" }, { own = { 57330 }, also = { 8075 }, fight = true } },
    PALADIN = { { form = true, own = { 465, 7294 }, text = "Аура" }, { own = { 21084, 20165, 20166, 20164, 31801, 53736, 20375 }, text = "Печатка" } },
    PRIEST = { { own = { 1243 }, also = { 21562 } }, { own = { 588 } } },
    MAGE = { { own = { 1459 }, also = { 23028, 61024, 61316 } }, { own = { 30482, 6117, 7302, 168 }, text = "Обладунок" } },
    WARLOCK = { { own = { 28176, 706, 687 }, text = "Обладунок" } },
    DRUID = { { own = { 1126 }, also = { 21849 } } },
    HUNTER = { { own = { 61846, 13165, 34074, 13163, 5118, 13159, 13161, 20043 }, text = "Аспект" } },
    SHAMAN = { { own = { 49281, 324, 52127, 974 }, text = "Щит" }, { weapon = true, own = { 51730, 8232, 8024, 8033, 8017 }, text = "Чари на зброї" } },
    ROGUE = { { weapon = true, own = { 2842 }, text = "Отрута" } },
}
local function Known(id) local name = GetSpellInfo(id); return name and GetSpellInfo(name) and name end

local function Missing()
    local list, on = {}, {}
    if db.remind == "off" or Away() then return list end
    local fight = InCombatLockdown()
    if not fight and (IsMounted() or IsResting() or db.remind == "group" and not Grouped() and not IsInInstance()) then return list end
    for i = 1, 40 do
        local name = UnitBuff("player", i)
        if not name then break end
        on[name] = true
    end
    for _, n in ipairs(NEED[A.CLASS] or {}) do
        local mine, have
        for _, id in ipairs(n.own) do
            mine = mine or Known(id) and id
            if on[GetSpellInfo(id) or ""] then have = true end
        end
        for _, id in ipairs(n.also or {}) do if on[GetSpellInfo(id) or ""] then have = true end end
        if n.form then have = GetShapeshiftForm() > 0 end
        if n.weapon then
            local main, _, _, off = GetWeaponEnchantInfo()
            have = (main or not GetInventoryItemLink("player", 16)) and (off or not OffhandHasWeapon()) and true
        end
        if mine and not have and (fight or not n.fight) then
            local name, _, icon = GetSpellInfo(mine)
            list[#list + 1] = { icon, n.text or name }
        end
    end
    return list
end

local function Remind()
    local m = A:Mover("remind", "Нагадування", 120, 38, "CENTER", 0, 170)
    local cells, wait = {}, 0
    local host = CreateFrame("Frame", nil, m)
    host:SetAllPoints()
    local function Draw()
        local list = Missing()
        if #list == 0 and A.unlocked then list = { { "Interface\\Icons\\Spell_Holy_WordFortitude", "Бракує бафа" } } end
        for i = 1, math.max(#list, #cells) do
            local c, item = cells[i], list[i]
            if item then
                if not c then
                    c = Icon(host, 34)
                    c.text = A.Text(c, 11, C.text, "CENTER", nil, true); c.text:SetPoint("TOP", c, "BOTTOM", 0, -3)
                    cells[i] = c
                end
                c.icon:SetTexture(item[1]); c.text:SetText(item[2])
                c:ClearAllPoints(); c:SetPoint("CENTER", ((i - 1) - (#list - 1) / 2) * 84, 0)
                c:Show()
            elseif c then c:Hide() end
        end
    end
    host:SetScript("OnUpdate", function(_, dt)
        wait = wait + dt
        host:SetAlpha(0.72 + 0.28 * math.sin(GetTime() * 4))
        if wait > 0.5 then wait = 0; Draw() end
    end)
end

---------------------------------------------------------------------------------------------------
-- Руни, серія прийомів і тотеми біля персонажа

-- кров, нечестивість, лід, смерть; порядок на екрані як у гри
local RUNE = { { 0.80, 0.20, 0.22 }, { 0.35, 0.72, 0.28 }, { 0.26, 0.62, 0.88 }, { 0.65, 0.35, 0.85 } }
local ORDER = { 1, 2, 5, 6, 3, 4 }
local TOTEM = { { 0.85, 0.36, 0.20 }, { 0.62, 0.48, 0.26 }, { 0.28, 0.55, 0.88 }, { 0.70, 0.76, 0.90 } }

local function Resources()
    local n = A.CLASS == "DEATHKNIGHT" and 6 or A.CLASS == "SHAMAN" and 4 or (A.CLASS == "ROGUE" or A.CLASS == "DRUID") and 5
    if not n or db.res == "off" or db.res == "auto" and A.modules.units.running then return end
    local m = A:Mover("res", n == 6 and "Руни" or n == 4 and "Тотеми" or "Серія прийомів", 200, 10, "CENTER", 0, -150)
    local host = CreateFrame("Frame", nil, m)
    host:SetAllPoints()
    local body = CreateFrame("Frame", nil, host) -- ховаємо лише його: OnUpdate має йти далі
    body:SetAllPoints()
    local each, list, wait = (200 - (n - 1) * 4) / n, {}, 0
    for i = 1, n do
        local b = A.StatusBar(body)
        b:SetWidth(each); b:SetHeight(10); b:SetPoint("LEFT", (i - 1) * (each + 4), 0)
        A.Edge(b, C.black, 1, 1); A.Shadow(b, 4)
        b.text = A.Text(b, 10, C.text, "CENTER", nil, true); b.text:SetPoint("CENTER", 0, 1)
        list[i] = b
    end
    local function Runes(now)
        local busy
        for i, b in ipairs(list) do
            local id = ORDER[i]
            local start, duration, ready = GetRuneCooldown(id)
            local c = RUNE[GetRuneType(id) or 1]
            local left = not ready and start and start > 0 and start + duration - now or 0
            if left > 0 then
                busy = true
                b:SetMinMaxValues(0, duration); b:SetValue(math.max(0, duration - left))
                b:SetStatusBarColor(c[1] * 0.55, c[2] * 0.55, c[3] * 0.55)
                b.text:SetText(math.ceil(left))
            else b:SetMinMaxValues(0, 1); b:SetValue(1); b:SetStatusBarColor(unpack(c)); b.text:SetText("") end
        end
        return busy or InCombatLockdown() or UnitCanAttack("player", "target") and not UnitIsDead("target")
    end
    local function Combo()
        local points = GetComboPoints("player", "target") or 0
        for i, b in ipairs(list) do
            b:SetMinMaxValues(0, 1); b:SetValue(i <= points and 1 or 0)
            b:SetStatusBarColor(0.95, 0.35 + i * 0.09, 0.22)
        end
        return points > 0
    end
    local function Totem(now)
        local any
        for i, b in ipairs(list) do
            local have, _, start, duration = GetTotemInfo(i)
            local left = have and duration > 0 and start + duration - now or 0
            if left > 0 then any = true; b:SetMinMaxValues(0, duration); b:SetValue(left); b.text:SetText(A.Clock(left))
            else b:SetMinMaxValues(0, 1); b:SetValue(0); b.text:SetText("") end
            b:SetStatusBarColor(unpack(TOTEM[i]))
        end
        return any
    end
    local Draw = n == 6 and Runes or n == 4 and Totem or Combo
    host:SetScript("OnUpdate", function(_, dt)
        wait = wait + dt
        if wait < 0.05 then return end
        wait = 0
        if (Draw(GetTime()) and not Away()) or A.unlocked then body:Show() else body:Hide() end
    end)
end

---------------------------------------------------------------------------------------------------
-- Напис: мало здоров'я, забагато загрози

-- Хто зараз танкує, тому загроза на ньому - не новина.
local function Tanking()
    if A.db.plates.tank then return true end
    local form = GetShapeshiftForm()
    if A.CLASS == "WARRIOR" or A.CLASS == "DEATHKNIGHT" then return form == 2 end
    if A.CLASS == "DRUID" then return form == 1 end
    return A.CLASS == "PALADIN" and UnitBuff("player", (GetSpellInfo(25780))) ~= nil
end
local function Warn()
    local m = A:Mover("warn", "Попередження", 260, 26, "CENTER", 0, -96)
    local host, wait = CreateFrame("Frame", nil, m), 0
    host:SetAllPoints()
    local t = A.Text(host, 20, C.red, "CENTER", true, true)
    t:SetPoint("CENTER")
    host:SetScript("OnUpdate", function(_, dt)
        wait = wait + dt
        if wait < 0.15 then return end
        wait = 0
        local text, color = "", C.red
        if A.unlocked then text = "Мало здоров'я: 25%"
        elseif InCombatLockdown() and not Away() then
            local hp = UnitHealth("player") / math.max(1, UnitHealthMax("player")) * 100
            if db.threat and Grouped() and select(2, IsInInstance()) ~= "pvp" and select(2, IsInInstance()) ~= "arena" and UnitCanAttack("player", "target") and not UnitIsPlayer("target") and not Tanking() then
                local on, _, pct = UnitDetailedThreatSituation("player", "target")
                if on then text = "Ціль б'є тебе!" elseif pct and pct >= 85 then text, color = ("Загроза: %d%%"):format(pct), C.brass end
            end
            if db.low > 0 and hp <= db.low then text, color = ("Мало здоров'я: %d%%"):format(math.ceil(hp)), C.red end
        end
        t:SetText(text); t:SetTextColor(unpack(color))
    end)
end

---------------------------------------------------------------------------------------------------

A:Module("combat", {
    name = "Підказки в бою", tip = "Підказки посеред екрана: що знову готове, чого на тобі бракує, руни й серія прийомів, мало здоров'я, забагато загрози. Кожну можна пересунути.",
    options = {
        { key = "remind", type = "choice", text = "Нагадувати про бафи, стійку й отруту", list = { { "group", "У групі й бою" }, { "always", "Усюди, крім міст" }, { "off", "Ні" } }, default = "group" },
        { key = "res", type = "choice", text = "Руни, серія прийомів, тотеми", list = { { "auto", "Коли немає наших рамок" }, { "on", "Завжди" }, { "off", "Ні" } }, default = "auto", reload = true },
        { key = "mute", type = "text", text = "Не спалахувати для цих заклинань (через кому)", default = "", apply = "RefreshCombat" },
        { key = "size", type = "slider", text = "Розмір спалаху", min = 32, max = 120, step = 4, default = 60, apply = "RefreshCombat" },
        { key = "least", type = "slider", text = "Відновлення від, с", min = 3, max = 60, step = 1, default = 8, tip = "Коротші не спалахують." },
        { key = "low", type = "slider", text = "Мало здоров'я, %", min = 0, max = 60, step = 5, default = 30, tip = "0 - не попереджати." },
        { key = "pulse", type = "switch", text = "Спалах готового заклинання", default = true, tip = "Якщо стоїть Doom_CooldownPulse, спалахує лише він." },
        { key = "threat", type = "switch", text = "Попереджати про загрозу", default = true, tip = "Лише в групі. Танкові не заважає: дивиться на стійку, присутність і форму." },
    },
    Enable = function(_, d)
        db = d
        Mute()
        A.RefreshCombat = function() Mute(); if A.byKey.pulse then A.byKey.pulse.Fit() end end
        if not Trouble() then Pulse() end
        Remind(); Resources(); Warn()
    end,
})
