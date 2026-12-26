-- Amdir Interface: несправжній рейд, щоб підібрати розмір і місце рамок без черг і людей.
local _, A = ...
local C = A.C
local box, cells, count = nil, {}, 0

local NAMES = { "Оленка", "Мирослав", "Zolotko", "Громовиця", "Тарас", "Svarog", "Калина", "Остап", "Ярина", "Bohdan", "Мавка", "Перун", "Lisovyk", "Веснянка", "Данило", "Морена", "Козак", "Rusalka", "Гетьман", "Зоряна",
    "Богун", "Соломія", "Vovkulak", "Іскра", "Лукаш", "Хмаринка", "Орест", "Dzvinka", "Чугайстер", "Роксолана", "Назар", "Полин", "Характерник", "Любава", "Стожар", "Kvitka", "Захар", "Імла", "Святослав", "Ружа" }
local CLASSES = { "WARRIOR", "PALADIN", "PRIEST", "MAGE", "DRUID", "ROGUE", "HUNTER", "SHAMAN", "WARLOCK", "DEATHKNIGHT" }
local ROLE = { tank = { 0, 19 / 64, 22 / 64, 41 / 64 }, heal = { 20 / 64, 39 / 64, 1 / 64, 20 / 64 }, dps = { 20 / 64, 39 / 64, 22 / 64, 41 / 64 } }

local ICON = "Interface\\Icons\\"
local function Cell(i)
    local d = A.db.raid
    local f = CreateFrame("Frame", nil, box)
    A.RaidBox(f)
    f.hp = A.StatusBar(f)
    f.mp = A.StatusBar(f)
    f.mp:SetPoint("BOTTOMLEFT"); f.mp:SetPoint("BOTTOMRIGHT"); f.mp:SetHeight(3)
    f.mp:SetMinMaxValues(0, 1); f.mp:SetValue(0.4 + (i * 7 % 10) / 16)
    f.mp:SetStatusBarColor(0.25, 0.48, 0.85)
    A.RaidFace(f, f.hp)
    f.name = A.Text(f.face, d.font, C.text, "CENTER")
    f.name:SetPoint("CENTER")
    f.role = f.face:CreateTexture(nil, "OVERLAY")
    f.role:SetWidth(11); f.role:SetHeight(11); f.role:SetPoint("CENTER", f, "LEFT", 1, 3)
    f.role:SetTexture("Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES")
    if i == 1 then
        local threat = CreateFrame("Frame", nil, f)
        threat:SetPoint("TOPLEFT", -5, 5); threat:SetPoint("BOTTOMRIGHT", 5, -5)
        threat:SetBackdrop({ edgeFile = A.SHADOW, edgeSize = 5 })
        threat:SetBackdropBorderColor(1, 0.1, 0.1)
    end
    return f
end

local function Draw(f, i, class)
    local d = A.db.raid
    local col, dead = A.unitColors.class[class], i % 17 == 9
    if d.look == "amdir" then local c = RAID_CLASS_COLORS[class]; col = { c.r, c.g, c.b } end
    local v = dead and 0 or i % 3 == 0 and 0.35 + (i * 11 % 60) / 100 or 1
    if v > 1 then v = 1 end
    f:SetWidth(d.w); f:SetHeight(d.h)
    f.hp:ClearAllPoints()
    f.hp:SetPoint("TOPLEFT"); f.hp:SetPoint("BOTTOMRIGHT", 0, d.mana and 4 or 0)
    if d.mana then f.mp:Show() else f.mp:Hide() end
    f.hp:SetOrientation(d.vertical and "VERTICAL" or "HORIZONTAL")
    f.hp:SetMinMaxValues(0, 1); f.hp:SetValue(v)
    A.RaidPaint(f.hp, col[1], col[2], col[3])
    f.name:SetFont(A.TEXT, d.font)
    f.name:SetText(A.RaidLabel(NAMES[i], v, math.floor((1 - v) * 24000), col[1], col[2], col[3], dead and "смерть"))
    f.role:SetTexCoord(unpack(ROLE[i <= 2 and "tank" or i % 5 == 0 and "heal" or "dps"]))
    if d.roles and (i <= 2 or i % 5 == 0) then f.role:Show() else f.role:Hide() end
    -- мітки: як у лікаря посеред бою
    for corner, on in pairs({ TL = i % 4 == 1 and { 0.2, 1, 0.2 }, TR = i % 6 == 2 and { 1, 0, 1 }, BL = i % 5 == 3 and { 0, 1, 0.06 } }) do
        A.RaidSquare(f, corner, 1)
        if on and not dead then A.RaidSquare(f, corner, 1, on) end
    end
    f.time:SetText(not dead and i % 4 == 1 and 3 + i % 11 or "")
    f.stack:SetText(not dead and i % 8 == 1 and 3 or ""); f.stack:SetTextColor(0.65, 0.99, 0.04)
    f.heal:SetText(d.heals and not dead and v < 0.8 and "+" .. A.Short(4200 + i * 310) or "")
    A.RaidIcon(f.big, i % 13 == 4 and ICON .. "Spell_Frost_FrostShock", 1, "Magic")
    A.RaidIcon(f.cure, i % 9 == 7 and ICON .. "Spell_Shadow_CurseOfTounges", 1, "Curse")
    if i == 3 then f.pick:SetEdge(0.95, 0.95, 0.95); f.pick:Show() end
    A.RaidFar(f, i % 5 == 4) -- задалеко
    f:Show()
end

local tanks = {}
function A.RaidRedraw()
    if not box or count == 0 then return end
    local d = A.db.raid
    for i = 1, math.max(count, #cells) do
        local f = cells[i]
        if i <= count then
            if not f then f = Cell(i); cells[i] = f end
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", math.floor((i - 1) / 5) * (d.w + 3), -((i - 1) % 5) * (d.h + 3))
            Draw(f, i, CLASSES[(i * 7) % 10 + 1])
        elseif f then f:Hide() end
    end
    local at = _G["AmdirInterfaceMover_tanks"]
    for i = 1, 2 do
        local f = tanks[i]
        if at and d.tanks and (i == 1 or d.assists) then
            if not f then f = Cell(i); tanks[i] = f end
            f:ClearAllPoints()
            if d.tankcol then f:SetPoint("TOPLEFT", at, "TOPLEFT", 0, -(i - 1) * (d.h + 3)) else f:SetPoint("BOTTOMLEFT", at, "BOTTOMLEFT", (i - 1) * (d.w + 3), 0) end
            Draw(f, i, CLASSES[(i * 7) % 10 + 1])
        elseif f then f:Hide() end
    end
end

function A.RaidShown() return count > 0 end
function A.RaidExample(n)
    local at = _G["AmdirInterfaceMover_raid"]
    if not at then A.Print("рейдові рамки зараз показує інший аддон.") return end
    if n > 0 and GetNumRaidMembers() > 0 then A.Print("ти вже в рейді, його рамки на екрані.") n = 0 end
    count = n
    if not box then
        box = CreateFrame("Frame", "AmdirInterfaceRaidExample", UIParent)
        box:SetWidth(1); box:SetHeight(1)
        box:SetPoint("TOPLEFT", at)
        A:On("RAID_ROSTER_UPDATE PLAYER_REGEN_DISABLED", function() if count > 0 and (InCombatLockdown() or GetNumRaidMembers() > 0) then A.RaidExample(0) end end)
    end
    if n == 0 then box:Hide() else box:Show(); A.RaidRedraw() end
    if A.RaidButtons then A.RaidButtons(n) end
end

function A.RaidPage(p, y, w)
    local t = A.Text(p, 13, C.brass)
    t:SetPoint("TOPLEFT", 0, y)
    t:SetText("Показати приклад")
    local note = A.Text(p, 11, C.mute)
    note:SetPoint("TOPLEFT", 0, y - 50); note:SetWidth(w)
    note:SetText("Несправжній рейд на місці справжнього. Розмір міняється одразу, місце - через \"Рухати елементи\". У бою приклад зникає.")
    local list, buttons = { { 10, "10" }, { 25, "25" }, { 40, "40" }, { 0, "Сховати" } }, {}
    local bw = (w - 18) / 4
    for i, v in ipairs(list) do
        buttons[i] = A.Button(p, bw, 24, v[2], function() A.RaidExample(v[1]) end)
        buttons[i]:SetPoint("TOPLEFT", (i - 1) * (bw + 6), y - 20)
    end
    A.RaidButtons = function(n) for i, v in ipairs(list) do buttons[i]:On(n > 0 and v[1] == n) end end
    A.RaidButtons(count)
end
