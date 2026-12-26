-- Amdir Interface: обличчя рейдової рамки. Мітки хотів, бафів і дебафів ті самі й на тих самих місцях, що в AmdirFrame.
local _, A = ...
local C = A.C
local HealComm, ResComm = LibStub("LibHealComm-4.0", true), LibStub("LibResComm-1.0", true)

local function N(...) local t = {}; for i = 1, select("#", ...) do local id = select(i, ...); local s = GetSpellInfo(id); if s then t[#t + 1] = s end end return t end
local function Hex(s) return { tonumber(s:sub(1, 2), 16) / 255, tonumber(s:sub(3, 4), 16) / 255, tonumber(s:sub(5, 6), 16) / 255 } end

-- Мітки за класом: TL, TR, BL - квадратики в кутах; stack - число внизу праворуч; time - скільки лишилося моєму хоту.
-- mine: лише моє; missing: світиться, коли бафа НЕМАЄ; other: колір чужого.
local MARKS = {
    DRUID = { TL = { { N(33891), "33FF33" } }, TR = { { N(48470, 48469), "FF00FF", missing = true } }, BL = { { N(8936), "00FF10" }, { N(48438), "C8FF33" } }, stack = { N(33763), "A7FD0A", mine = true, hurry = true }, time = N(774) },
    PRIEST = { TL = { { N(17), "33FF33" }, { N(6788), "FF9900" } }, TR = { { N(48074, 48073), "FFFF00", missing = true }, { N(27683, 976), "9900FF", missing = true }, { N(21562, 1243), "00A1DE", missing = true }, { N(6346), "8B4513" } },
        BL = { { N(59542), "33FF33" } }, stack = { N(33076), "FFCF7F" }, time = N(139) },
    PALADIN = { TL = { { N(53601), "FF33FF", other = "FFFF10" } }, TR = { { N(53563), "FF33FF", other = "FFFF10" } }, time = N(53563) },
    SHAMAN = { TL = { { N(61301), "00FEBF", mine = true } }, stack = { N(49284), "FFCF7F" }, time = N(61301) },
    WARRIOR = { TL = { { N(50720), "DEB887", mine = true } } },
    DEATHKNIGHT = { TR = { { N(57623), "FFFF10" } } },
    MAGE = { TR = { { N(54646), "FFFF00" } } },
}
local marks, watch = MARKS[A.CLASS] or {}, {}
for key, list in pairs(marks) do
    if key == "time" then for _, n in ipairs(list) do watch[n] = true end
    elseif key == "stack" then list[2] = Hex(list[2]); for _, n in ipairs(list[1]) do watch[n] = true end
    else for _, v in ipairs(list) do v[2] = Hex(v[2]); if v.other then v.other = Hex(v.other) end; for _, n in ipairs(v[1]) do watch[n] = true end end end
end

-- Небезпечні дебафи: великою іконкою посередині. Більше число важливіше.
local BIG = {
    [70541] = 20, [73779] = 20, [73780] = 20, [73781] = 20, -- Зараження (Король-ліч)
    [70337] = 24, [70338] = 24, [69674] = 22, [70911] = 24, [72451] = 18, [70447] = 22, [70126] = 23, [69762] = 19, [70128] = 18, [71340] = 23, [71264] = 22, [72293] = 21,
    [3034] = 12, [57978] = 9, [47486] = 8, [46911] = 8, [49050] = 8, [2139] = 10, [2094] = 10, [33786] = 10, [12826] = 7, [53308] = 7, [14311] = 7, [3775] = 6, [1715] = 5, [2974] = 5, [6215] = 3, [10890] = 3, [17928] = 3,
}
local bigName = {}
for id, p in pairs(BIG) do local n = GetSpellInfo(id); if n then bigName[n] = math.max(bigName[n] or 0, p) end end
local CURE = { PRIEST = { Magic = 4, Disease = 1 }, SHAMAN = { Poison = 3, Disease = 1, Curse = 2 }, PALADIN = { Magic = 4, Poison = 3, Disease = 1 }, MAGE = { Curse = 2 }, DRUID = { Curse = 2, Poison = 3 } }
local cure = CURE[A.CLASS] or {}

---------------------------------------------------------------------------------------------------
-- Деталі. Їх малює і справжня рамка, і приклад.

function A.RaidFace(f, hp)
    local d = A.db.raid
    f.face = CreateFrame("Frame", nil, f)
    f.face:SetAllPoints(hp)
    f.face:SetFrameLevel(hp:GetFrameLevel() + 4)
    f.squares = { TL = {}, TR = {}, BL = {} }
    for corner, list in pairs(f.squares) do
        local side = corner == "TR" and -1 or 1
        for i = 1, 4 do
            local back = f.face:CreateTexture(nil, "ARTWORK")
            back:SetTexture(0, 0, 0, 1)
            local t = f.face:CreateTexture(nil, "OVERLAY")
            t.back = back
            t:SetPoint("CENTER", back)
            back:SetPoint(corner == "TL" and "TOPLEFT" or corner == "TR" and "TOPRIGHT" or "BOTTOMLEFT", side * (i - 1) * (d.mark + 2), 0)
            back:SetWidth(d.mark + 2); back:SetHeight(d.mark + 2)
            t:SetWidth(d.mark); t:SetHeight(d.mark)
            list[i] = t
        end
    end
    f.time = A.Text(f.face, math.max(9, d.font - 1), { 1, 1, 0.2 }, "CENTER")
    f.time:SetPoint("TOP", 0, -1)
    f.stack = A.Text(f.face, d.font + 1, C.text, "RIGHT", false, "OUTLINE")
    f.stack:SetPoint("BOTTOMRIGHT", -1, 1)
    f.heal = A.Text(f.face, math.max(9, d.font - 1), { 0.35, 1, 0.35 }, "CENTER")
    f.heal:SetPoint("BOTTOM", 0, 2)
    local function Icon(size, ...)
        local b = CreateFrame("Frame", nil, f.face)
        b:SetWidth(size); b:SetHeight(size)
        b:SetPoint(...)
        b:SetFrameLevel(f.face:GetFrameLevel() + 1)
        b.icon = b:CreateTexture(nil, "BORDER")
        b.icon:SetAllPoints()
        A.Crop(b.icon)
        b.cd = CreateFrame("Cooldown", nil, b)
        b.cd:SetAllPoints(); b.cd:SetReverse(true)
        local over = CreateFrame("Frame", nil, b)
        over:SetAllPoints(); over:SetFrameLevel(b.cd:GetFrameLevel() + 1)
        A.Edge(over, C.black, 1, 1, "OVERLAY")
        b.rim = over
        b.count = A.Text(over, 11, C.text, "RIGHT", false, "OUTLINE")
        b.count:SetPoint("BOTTOMRIGHT", 2, -2)
        b:Hide()
        return b
    end
    f.big = Icon(d.debuff, "CENTER", f.face, "CENTER", 0, 0)
    f.cure = Icon(math.max(10, math.floor(d.debuff * 0.7)), "BOTTOMLEFT", f.face, "BOTTOMLEFT", 0, 0)
    f.res = f.face:CreateTexture(nil, "BACKGROUND")
    f.res:SetTexture("Interface\\Icons\\Spell_Holy_Resurrection")
    f.res:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    f.res:SetAllPoints(); f.res:SetAlpha(0.6); f.res:Hide()
    -- ціль - біла лінія, фокус - зелена
    f.pick = CreateFrame("Frame", nil, f)
    f.pick:SetAllPoints(f)
    f.pick:SetFrameLevel(f.face:GetFrameLevel() + 2)
    A.Edge(f.pick, C.text, 1, 2, "OVERLAY", 2) -- лінія в один піксель на деяких рядах губилась
    f.pick:Hide()
    for corner in pairs(f.squares) do A.RaidSquare(f, corner, 1) end
end

-- Квадратики кута: colors по одному, решту сховати.
function A.RaidSquare(f, corner, from, color)
    local list = f.squares[corner]
    if color and list[from] then list[from]:SetTexture(color[1], color[2], color[3], 1); list[from]:Show(); list[from].back:Show(); return from + 1 end
    for i = from, 4 do list[i]:Hide(); list[i].back:Hide() end
end

function A.RaidIcon(b, texture, count, kind, duration, expires)
    if not texture then b:Hide() return end
    b.icon:SetTexture(texture)
    b.count:SetText(count and count > 1 and count or "")
    local c = DebuffTypeColor[kind or "none"] or DebuffTypeColor.none
    b.rim:SetEdge(c.r, c.g, c.b)
    if duration and duration > 0 then b.cd:Show(); b.cd:SetCooldown(expires - duration, duration) else b.cd:Hide() end
    b:Show()
end

---------------------------------------------------------------------------------------------------
-- Аури однієї рамки: один прохід на подію

local have, mine, stacks, ends = {}, {}, {}, {}
local function Any(names, only) for _, n in ipairs(names) do if only and mine[n] or not only and have[n] then return n end end end

local function Auras(f)
    local unit = f.unit
    if not unit or not f.face then return end
    wipe(have); wipe(mine); wipe(stacks); wipe(ends)
    for i = 1, 40 do
        local name, _, _, count, _, _, expires, caster = UnitBuff(unit, i)
        if not name then break end
        if watch[name] then
            have[name] = true
            if caster == "player" then mine[name] = true end
            if caster == "player" or not ends[name] then stacks[name], ends[name] = count, expires end
        end
    end
    local top, best, topCure, bestCure = nil, 0, nil, 0
    for i = 1, 40 do
        local name, _, _, _, kind, _, _, _, _, _, id = UnitDebuff(unit, i)
        if not name then break end
        if watch[name] then have[name] = true end
        local p = BIG[id] or bigName[name]
        if p and p > best then top, best = i, p end
        local q = kind and cure[kind]
        if q and q > bestCure then topCure, bestCure = i, q end
    end
    for _, v in ipairs({ { f.big, top }, { f.cure, topCure } }) do
        if v[2] then local _, _, texture, count, kind, duration, expires = UnitDebuff(unit, v[2]); A.RaidIcon(v[1], texture, count, kind, duration, expires) else v[1]:Hide() end
    end
    local alive = UnitIsConnected(unit) and not UnitIsDeadOrGhost(unit)
    for corner, list in pairs(f.squares) do
        local n = 1
        for _, v in ipairs(alive and marks[corner] or {}) do
            local own, any = Any(v[1], true), Any(v[1])
            local color
            if v.missing then color = not any and v[2] or nil
            elseif v.other then color = own and v[2] or any and v.other or nil
            elseif v.mine then color = own and v[2] or nil
            else color = any and v[2] or nil end
            if color then n = A.RaidSquare(f, corner, n, color) or n end
        end
        A.RaidSquare(f, corner, n)
    end
    -- нижній лівий кут ділимо з тим, що можна зняти
    f.squares.BL[1].back:SetPoint("BOTTOMLEFT", f.cure:IsShown() and f.cure:GetWidth() + 1 or 0, 0)
    local s = marks.stack
    local n = s and Any(s[1], s.mine)
    f.stackEnds = n and s.hurry and ends[n] or nil
    f.stack:SetText(n and math.max(1, stacks[n] or 1) or "")
    if n then f.stack:SetTextColor(unpack(s[2])) end
    n = marks.time and Any(marks.time, true)
    f.timeEnds = n and ends[n] or nil
    if not f.timeEnds then f.time:SetText("") end
end

local frames = {}
A.raidFrames = frames
local function Heals(f)
    local unit = f.unit
    if not f.heal then return end
    local text = ""
    if unit and A.db.raid.heals and HealComm and UnitIsConnected(unit) and not UnitIsDeadOrGhost(unit) then
        local guid = UnitGUID(unit)
        local v = guid and HealComm:GetHealAmount(guid, HealComm.ALL_HEALS) or 0
        if v and v > 0 then text = "+" .. A.Short(math.floor(v * (HealComm:GetHealModifier(guid) or 1))) end
    end
    f.heal:SetText(text)
end
local function FullName(unit) local n, r = UnitName(unit); return n and r and r ~= "" and n .. "-" .. r or n end
local function Res(f)
    local unit = f.unit
    if unit and ResComm and UnitIsDeadOrGhost(unit) and ResComm:IsUnitBeingRessed(FullName(unit) or "") then f.res:Show() else f.res:Hide() end
end
local function Pick(f)
    local unit = f.unit
    if unit and UnitIsUnit(unit, "target") then f.pick:SetEdge(0.95, 0.95, 0.95); f.pick:Show()
    elseif unit and UnitIsUnit(unit, "focus") then f.pick:SetEdge(0.6, 0.85, 0.1); f.pick:Show()
    else f.pick:Hide() end
end
local function All(what) for _, f in ipairs(frames) do if f:IsVisible() then what(f) end end end

function A.RaidLive(f)
    frames[#frames + 1] = f
    local was = f.PostUpdate
    f.PostUpdate = function(self, ...) if was then was(self, ...) end; Auras(self); Heals(self); Res(self); Pick(self) end
    f:RegisterEvent("UNIT_AURA", function(self, _, unit) if unit == self.unit then Auras(self) end end)
    f:RegisterEvent("UNIT_HEALTH", function(self, _, unit)
        if unit ~= self.unit then return end
        local dead = UnitIsDeadOrGhost(unit)
        if dead ~= self.wasDead then self.wasDead = dead; Auras(self); Heals(self) end
        if dead or self.res:IsShown() then Res(self) end
    end)
end

local started
function A.RaidStart()
    if started then return end
    started = true
    A:On("PLAYER_TARGET_CHANGED PLAYER_FOCUS_CHANGED RAID_ROSTER_UPDATE PARTY_MEMBERS_CHANGED", function() All(Pick) end)
    local wait = 0
    CreateFrame("Frame"):SetScript("OnUpdate", function(_, dt)
        wait = wait + dt
        if wait < 0.2 then return end
        wait = 0
        local now = GetTime()
        for _, f in ipairs(frames) do if f:IsVisible() then
            if f.timeEnds then local left = f.timeEnds - now; f.time:SetText(left > 0.5 and math.floor(left + 0.5) or "") end
            if f.stackEnds then
                local left = f.stackEnds - now
                if left < 2 then f.stack:SetTextColor(1, 0.1, 0.1) elseif left < 4 then f.stack:SetTextColor(1, 0.6, 0) else f.stack:SetTextColor(unpack(marks.stack[2])) end
            end
        end end
    end)
    if HealComm then
        local function Many(...) for i = 1, select("#", ...) do local g = select(i, ...); for _, f in ipairs(frames) do if f.unit and f:IsVisible() and UnitGUID(f.unit) == g then Heals(f) end end end end
        local function Heal(_, _, _, _, _, ...) Many(...) end
        local function One(_, guid) Many(guid) end
        for _, e in ipairs({ "HealStarted", "HealUpdated", "HealDelayed", "HealStopped" }) do HealComm.RegisterCallback("AmdirInterface", "HealComm_" .. e, Heal) end
        for _, e in ipairs({ "ModifierChanged", "GUIDDisappeared" }) do HealComm.RegisterCallback("AmdirInterface", "HealComm_" .. e, One) end
    end
    if ResComm then for _, e in ipairs({ "ResStart", "ResEnd", "Ressed", "ResExpired" }) do ResComm.RegisterCallback("AmdirInterface", "ResComm_" .. e, function() All(Res) end) end end
end

-- Рамка за зразком AmdirFrame: чорна підкладка трохи ширша за клітинку й густа тінь. Лінія в один піксель на дробовому місці зникала.
function A.RaidBox(f)
    local px = 2 * A.Px(f)
    local back = A.Fill(f, "BACKGROUND", C.black, 1)
    back:SetPoint("TOPLEFT", -px, px); back:SetPoint("BOTTOMRIGHT", px, -px)
    A.Shadow(f, 5, 1)
end
-- Колір під смугою. SetAlpha скидає перехід, тому прозорість задаємо разом із ним.
local function Back(hp)
    local b, a = hp.back, hp.far and 0.35 or 1
    local c = b.color
    if not c then return end
    if b.fade then
        b:SetTexture(A.WHITE)
        b:SetGradientAlpha("VERTICAL", c[1] * 0.87, c[2] * 0.87, c[3] * 0.87, a, c[1] * 0.42, c[2] * 0.42, c[3] * 0.42, a) -- знизу світліше
    else b:SetTexture(c[1] * 0.18, c[2] * 0.18, c[3] * 0.18, 0.95) end
end
-- Далеко: гасне вміст, а рамка лишається. Прозорою вся рамка губила край, і колір класу просвічував.
function A.RaidFar(f, far)
    far = far and true or false
    if f.far == far then return end
    f.far = far
    local a = far and 0.42 or 1
    local hp, mp = f.Health or f.hp, f.Power or f.mp
    hp.far = far
    Back(hp)
    if A.db.raid.look ~= "amdir" then hp:SetAlpha(a) end
    if mp then mp:SetAlpha(a) end
    f.face:SetAlpha(a)
    if f.top then f.top:SetAlpha(a) end
end

-- Заливка: темна смуга, під якою колір класу (як в AmdirFrame), або навпаки.
function A.RaidPaint(hp, r, g, b)
    if A.db.raid.look == "amdir" then
        hp:SetStatusBarColor(0, 0, 0, 0.8)
    else
        hp:SetStatusBarColor(r, g, b)
    end
    local c = hp.back.color or {}
    c[1], c[2], c[3] = r, g, b
    hp.back.color, hp.back.fade = c, A.db.raid.look == "amdir"
    Back(hp)
end
-- У темному вигляді кольори класів чисті, не приглушені.
function A.RaidColor(unit)
    if A.db.raid.look == "amdir" and UnitIsPlayer(unit) and UnitIsConnected(unit) then
        local c = RAID_CLASS_COLORS[select(2, UnitClass(unit)) or ""]
        if c then return c.r, c.g, c.b end
    end
    return A.UnitColor(unit)
end
function A.RaidLabel(name, share, lack, r, g, b, state)
    local d = A.db.raid
    if share > 0.9 or share == 0 or d.names then
        local n = A.Cut(name or "", math.max(3, math.floor((d.w - 4) / (d.font * 0.58))))
        return (d.look == "amdir" and A.Hex(r, g, b) or "") .. n .. (d.look == "amdir" and "|r" or "") .. (state and "\n|cff9aa3b5" .. state .. "|r" or "")
    end
    return "-" .. A.Short(lack)
end
