-- Amdir Taunt: хто кого б'є.
local ADDON, T = ...
AmdirTaunt = T
T.CLASS = select(2, UnitClass("player"))
T.C = {
    ink = { 0.030, 0.036, 0.052 }, panel = { 0.055, 0.066, 0.094 }, raised = { 0.095, 0.113, 0.158 }, line = { 0.20, 0.23, 0.30 },
    brass = { 0.84, 0.63, 0.24 }, text = { 0.93, 0.91, 0.85 }, mute = { 0.56, 0.60, 0.68 }, green = { 0.49, 0.86, 0.42 }, red = { 0.95, 0.24, 0.18 }, blue = { 0.30, 0.62, 0.95 },
}
function T.Print(text) DEFAULT_CHAT_FRAME:AddMessage("|cffd6a13dAmdir Taunt:|r " .. text) end

-- Заклинання, які пропонуємо. Перші два стають типовими.
T.SPELLS = {
    DEATHKNIGHT = { 56222, 49576, 47476 },
    WARRIOR = { 355, 694, 3411, 1161 },
    PALADIN = { 62124, 31789, 10278, 1038 },
    DRUID = { 6795, 5209, 5229 },
    HUNTER = { 20736, 34477 }, ROGUE = { 57934 }, PRIEST = { 33206 }, SHAMAN = { 57994 }, WARLOCK = {}, MAGE = {},
}
T.DEFAULTS = { where = "auto", boss = true, sound = false, size = 26, cols = 5, icon = 16 }

---------------------------------------------------------------------------------------------------
-- Група

local units, tanks, tankAt = {}, {}, 0
T.units = units
function T.Roster()
    wipe(units); wipe(tanks); tankAt = 0
    local raid = GetNumRaidMembers()
    if raid > 0 then for i = 1, raid do units[i] = "raid" .. i end
    else for i = 1, GetNumPartyMembers() do units[i] = "party" .. i end end
end

-- Танка впізнаємо за роллю, призначенням або за танковою стійкою.
local STANCE = {}
for _, id in ipairs({ 25780, 48263, 5487, 9634 }) do local n = GetSpellInfo(id); if n then STANCE[n] = true end end
local function Tank(u)
    -- про роль гра відповідає лише за справжньою назвою учасника: на "raid2targettarget" пише в чат, що такого в групі нема
    local m
    for _, v in ipairs(units) do if UnitIsUnit(v, u) then m = v break end end
    if m and UnitGroupRolesAssigned and UnitGroupRolesAssigned(m) == true then return true end
    if m and GetPartyAssignment("MAINTANK", m) then return true end
    for i = 1, 40 do
        local n = UnitBuff(u, i)
        if not n then return false end
        if STANCE[n] then return true end
    end
end
function T.IsTank(u)
    local now = GetTime()
    if now - tankAt > 2 then wipe(tanks); tankAt = now end
    local g = UnitGUID(u)
    if not g then return end
    if tanks[g] == nil then tanks[g] = Tank(u) and true or false end
    return tanks[g]
end

---------------------------------------------------------------------------------------------------
-- Перегляд бою. Моба видно, лише коли він чиясь ціль: саме через цю ціль його й провокуємо.
-- T.cell[гравець] = { kind, victim, ... } - клік по цьому гравцеві перехоплює моба
-- T.hit[гравець] = "loose" - його б'ють

local cell, hit, last = {}, {}, {}
T.cell, T.hit = cell, hit
local mobs, spare = {}, {}
local function Stacks(u)
    local best, icon = 1, nil
    for i = 1, 40 do
        local n, _, tex, count = UnitDebuff(u, i)
        if not n then break end
        if count and count > best then best, icon = count, tex end
    end
    return icon and best or nil, icon
end
local function Member(u) return UnitInRaid(u) or UnitInParty(u) or UnitPlayerOrPetInRaid(u) or UnitPlayerOrPetInParty(u) end
local function Boss(u) local c = UnitClassification(u); return c == "worldboss" or UnitLevel(u) == -1 end

function T.Scan()
    for u, c in pairs(cell) do spare[#spare + 1] = c; cell[u] = nil end
    wipe(hit); wipe(mobs)
    for _, u in ipairs(units) do
        local t = u .. "target"
        if UnitExists(t) and UnitCanAttack("player", t) and not UnitIsDead(t) and not UnitIsPlayer(t) and UnitAffectingCombat(t) then
            local g, v = UnitGUID(t), t .. "target"
            local was = mobs[g]
            if was == nil then
                -- кого б'є: мене самого не чіпаємо, іншого танка - лише коли це бос
                local kind = false
                if UnitExists(v) and Member(v) and not UnitIsUnit(v, "player") then
                    if not T.IsTank(v) then kind = "loose" elseif T.db.boss and Boss(t) then kind = "swap" end
                end
                mobs[g] = kind and { u = u, kind = kind } or false
                was = mobs[g]
            end
            -- один моб - одна рамка: сама жертва, якщо дивиться на нього, далі та, що була
            if was and (UnitIsUnit(v, u) or last[g] == u and not UnitIsUnit(was.u .. "targettarget", was.u)) and not UnitIsUnit(u, "player") then was.u = u end
        end
    end
    wipe(last)
    for g, m in pairs(mobs) do if m then
        last[g] = m.u
        local t = m.u .. "target"
        local v = t .. "target"
        local c = table.remove(spare) or {}
        c.kind, c.guid, c.victim, c.class, c.pet = m.kind, g, UnitName(v), select(2, UnitClass(v)), not UnitIsPlayer(v)
        c.mob, c.mark, c.far = UnitName(t), GetRaidTargetIndex(t), T.main and IsSpellInRange(T.main, t) == 0
        c.stack, c.stackIcon = nil, nil
        if m.kind == "swap" then c.stack, c.stackIcon = Stacks(v) end
        cell[m.u] = c
        if m.kind == "loose" then for _, u in ipairs(units) do if UnitIsUnit(u, v) then hit[u] = "loose" end end end
    end end
    -- агро є, а моба ніхто не взяв у ціль
    for _, u in ipairs(units) do
        local t = u .. "target"
        local other = UnitCanAttack("player", t) and UnitExists(t .. "target") and not UnitIsUnit(t .. "target", u) -- його ціль уже б'є іншого: сервер ще тримає старий стан
        if not hit[u] and not other and not UnitIsUnit(u, "player") and not UnitIsDeadOrGhost(u) and (UnitThreatSituation(u) or 0) >= 2 and not T.IsTank(u) then hit[u] = "loose" end
    end
end

---------------------------------------------------------------------------------------------------

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED"); f:RegisterEvent("PLAYER_LOGIN"); f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:RegisterEvent("RAID_ROSTER_UPDATE"); f:RegisterEvent("PARTY_MEMBERS_CHANGED"); f:RegisterEvent("PLAYER_ENTERING_WORLD"); f:RegisterEvent("SPELLS_CHANGED")
local due
function T.Refresh(delay) due = GetTime() + (delay or 0) end
f:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then
        if name ~= ADDON then return end
        AmdirTauntDB, AmdirTauntCharDB = AmdirTauntDB or {}, AmdirTauntCharDB or {}
        T.db, T.char = AmdirTauntDB, AmdirTauntCharDB
        for k, v in pairs(T.DEFAULTS) do if T.db[k] == nil then T.db[k] = v end end
    elseif event == "PLAYER_LOGIN" then
        T.ready = true
        T.Roster(); T.Binds(); T.Refresh(1)
    elseif T.ready then
        if event ~= "SPELLS_CHANGED" then T.Roster() end
        T.Refresh(0.5)
    end
end)
local wait, busy = 0, nil
f:SetScript("OnUpdate", function(_, dt)
    if not T.ready then return end
    if due and GetTime() >= due and not InCombatLockdown() then due = nil; T.Apply() end
    wait = wait + dt
    if wait < 0.15 then return end
    wait = 0
    if #units > 0 and (T.example or UnitAffectingCombat("player") or UnitAffectingCombat("party1") or InCombatLockdown() or GetNumRaidMembers() > 0) then
        if not T.example then T.Scan() end
        T.Draw(); busy = true
    elseif busy or T.example then
        busy = T.example
        if not T.example then wipe(cell); wipe(hit) end
        T.Draw()
    end
end)
