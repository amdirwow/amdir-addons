-- Amdir PallyPower: дані, склад групи, хто що вміє, права. Формат призначень той самий, що в PallyPower.
local _, P = ...
AmdirPally = P

do -- разом зі звичайним PallyPower не працюємо: обидва бафали б і слали б одне й те саме
    local _, _, _, enabled = GetAddOnInfo("PallyPower")
    P.off = enabled and true or false
end

P.CLASSES = { "WARRIOR", "ROGUE", "PRIEST", "DRUID", "PALADIN", "HUNTER", "MAGE", "WARLOCK", "SHAMAN", "DEATHKNIGHT" } -- одинадцяте місце в протоколі - улюбленці
P.CLASS_ID = {}
for i, c in ipairs(P.CLASSES) do P.CLASS_ID[c] = i end
P.SLOTS = 11

local function Spell(id) return (GetSpellInfo(id)) end
-- 1 мудрість, 2 могутність, 3 королі, 4 недоторканність
P.NORMAL = { Spell(19742), Spell(19740), Spell(20217), Spell(20911) }
P.GREATER = { Spell(25894), Spell(25782), Spell(25898), Spell(25899) }
P.ICON = { "Interface\\Icons\\Spell_Holy_SealOfWisdom", "Interface\\Icons\\Spell_Holy_FistOfJustice", "Interface\\Icons\\Spell_Magic_MageArmor", "Interface\\Icons\\Spell_Nature_LightningShield" }
P.AURA = { Spell(465), Spell(7294), Spell(19746), Spell(19876), Spell(19888), Spell(19891), Spell(32223) }
P.AURA_ICON = {}
for i, id in ipairs({ 465, 7294, 19746, 19876, 19888, 19891, 32223 }) do P.AURA_ICON[i] = select(3, GetSpellInfo(id)) end
P.SEALS = {}
for _, id in ipairs({ 21084, 20375, 31801, 53736, 20165, 20166, 20164 }) do local n = Spell(id); if n then P.SEALS[#P.SEALS + 1] = n end end
P.FURY = Spell(25780)
P.SYMBOL = 21177

P.me = UnitName("player")
P.paladin = select(2, UnitClass("player")) == "PALADIN"
P.pals = {} -- ім'я -> { skill = {id -> {ранг, талант}}, aura = {id -> {ранг, талант}}, symbols }
P.plan = {} -- ім'я -> { class = {клас -> id}, each = {клас -> {гравець -> id}}, aura = id }
P.units = {} -- клас -> список { unit, name, pet, group }
P.names = {} -- усі в групі

P.DEFAULTS = {
    size = 34, columns = 1, popup = true, party = true, solo = false, seal = true, aura = true, symbols = true, extras = false, pulse = true, wait = false,
    keyall = "CTRL-,", keyone = ",", refresh = 5,
}
function P.Print(text) DEFAULT_CHAT_FRAME:AddMessage("|cffd6a13dAmdir PallyPower:|r " .. text) end

---------------------------------------------------------------------------------------------------
-- Права: у рейді призначає лише лідер або помічник. У групі - лідер усім, кожен паладин сам собі.

local rank = {}
function P.InRaid() return GetNumRaidMembers() > 0 end
function P.InGroup() return GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0 end
local function Battleground() local _, kind = IsInInstance(); return kind == "pvp" or kind == "arena" end
function P.Officer(name) return (rank[name] or 0) > 0 end
function P.MayAssign(who, target)
    if not P.InGroup() then return who == P.me end
    if P.Officer(who) then return true end
    if P.InRaid() and not Battleground() then return false end
    return who == target
end
function P.Can(target) return P.MayAssign(P.me, target) end
function P.Refuse() P.Print("у рейді призначає лише лідер або помічник."); PlaySound("igQuestFailed") end

---------------------------------------------------------------------------------------------------
-- Призначення

function P.Plan(name)
    local p = P.plan[name]
    if not p then p = { class = {}, each = {}, aura = 0 }; P.plan[name] = p end
    return p
end
function P.Knows(name, id) local s = P.pals[name]; return id == 0 or s and s.skill[id] and true or false end
function P.KnowsAura(name, id) local s = P.pals[name]; return id == 0 or s and s.aura[id] and true or false end

-- Кому благословення ні до чого: мудрість без мани, могутність магам
local NOMANA, NOSWING = { [1] = true, [2] = true, [10] = true }, { [3] = true, [7] = true, [8] = true }
function P.Useful(class, id) return not (id == 1 and NOMANA[class] or id == 2 and NOSWING[class]) end
-- Хто вже дає це благословення класові
function P.Taken(class, id, but)
    for name in pairs(P.pals) do if name ~= but and P.plan[name] and P.plan[name].class[class] == id then return name end end
end

local function Fix(name) if P.InGroup() and P.Officer(P.me) then P.fixed[name] = true end end
function P.SetClass(name, class, id, quiet)
    P.Plan(name).class[class] = id > 0 and id or nil
    if not quiet then Fix(name); P.Send(("ASSIGN %s %d %d"):format(name, class, id)) end
    P.Changed()
end
function P.SetAll(name, id, quiet)
    local c = P.Plan(name).class
    for i = 1, P.SLOTS do c[i] = id > 0 and id or nil end
    if not quiet then Fix(name); P.Send(("MASSIGN %s %d"):format(name, id)) end
    P.Changed()
end
function P.SetEach(name, class, who, id, quiet)
    local e = P.Plan(name).each
    e[class] = e[class] or {}
    e[class][who] = id > 0 and id or nil
    if not next(e[class]) then e[class] = nil end
    if not quiet then Fix(name); P.Send(("NASSIGN %s %d %s %d"):format(name, class, who, id)) end
    P.Changed()
end
function P.SetAura(name, id, quiet)
    P.Plan(name).aura = id
    if not quiet then Fix(name); P.Send(("AASSIGN %s %d"):format(name, id)) end
    P.Changed()
end
function P.Wipe(name)
    local p = P.Plan(name)
    wipe(p.class); wipe(p.each); p.aura = 0
    P.Changed()
end

-- Що саме цей паладин дає гравцеві; друге значення - чи це окреме призначення
function P.For(name, class, who)
    local p = P.plan[name]
    if not p then return 0 end
    local own = p.each[class] and p.each[class][who]
    if own and own ~= p.class[class] then return own, true end
    return p.class[class] or 0
end

---------------------------------------------------------------------------------------------------
-- Самому роздати все: кожному класові найпотрібніше, кожне благословення - тому, в кого воно сильніше

local WANT = {
    { 3, 2, 4 }, { 3, 2, 4 }, { 3, 1, 4 }, { 3, 1, 2, 4 }, { 3, 1, 2, 4 }, { 3, 2, 1, 4 }, { 3, 1, 4 }, { 3, 1, 4 }, { 3, 1, 2, 4 }, { 3, 2, 4 },
}
local WEIGHT = { 1000, 500, 250, 125 }
function P.Names()
    local t = {}
    for name in pairs(P.pals) do t[#t + 1] = name end
    table.sort(t)
    return t
end
function P.Auto()
    local all, may = P.Names(), true
    for _, n in ipairs(all) do if not P.Can(n) then may = false end end
    if not may then P.Refuse() return end
    local before = {}
    for class, want in ipairs(WANT) do
        local best, top, used, pick = nil, -1, {}, {}
        local function Try(i, score)
            if i > #want then
                if score > top then top = score; best = {}; for n, id in pairs(pick) do best[n] = id end end
                return
            end
            local id = want[i]
            for _, n in ipairs(all) do
                local s = P.pals[n].skill[id]
                if s and not used[n] then
                    used[n], pick[n] = true, id
                    -- за рівної сили той самий паладин дає всім те саме: так легше пам'ятати
                    Try(i + 1, score + WEIGHT[i] + s[1] * 4 + s[2] * 6 + (before[n] == id and 1 or 0))
                    used[n], pick[n] = nil, nil
                end
            end
            Try(i + 1, score)
        end
        Try(1, 0)
        for _, n in ipairs(all) do P.Plan(n).class[class] = best and best[n] or nil end
        for n, id in pairs(best or {}) do before[n] = before[n] or id end
    end
    local free = {}
    for _, n in ipairs(all) do free[n] = true; P.Plan(n).class[P.SLOTS] = P.Plan(n).class[1]; P.Plan(n).aura = 0; wipe(P.Plan(n).each) end
    for _, id in ipairs({ 1, 3, 2, 5, 6, 4, 7 }) do
        local who, power
        for _, n in ipairs(all) do
            local s = free[n] and P.pals[n].aura[id]
            if s and (not power or s[1] * 10 + s[2] > power) then who, power = n, s[1] * 10 + s[2] end
        end
        if who then free[who] = nil; P.Plan(who).aura = id end
    end
    if P.Officer(P.me) then P.Send("CLEAR") end
    for _, n in ipairs(all) do Fix(n); P.SendPlan(n) end
    P.Changed()
end

function P.Clear()
    local all = P.Names()
    for _, n in ipairs(all) do if not P.Can(n) then P.Refuse() return end end
    if P.Officer(P.me) then P.Send("CLEAR") end
    for _, n in ipairs(all) do Fix(n); P.Wipe(n) end
    if not P.Officer(P.me) then P.SendPlan(P.me) end
end

---------------------------------------------------------------------------------------------------
-- Склад групи

local function Add(unit, group, pet)
    local class = P.CLASS_ID[select(2, UnitClass(unit)) or ""] -- улюбленців сервер бафає за їхнім власним класом
    local name = UnitName(unit)
    if not class or not name or name == UNKNOWN then return end
    local list = P.units[class]
    list[#list + 1] = { unit = unit, name = name, pet = pet, group = group }
end
function P.Roster()
    for i = 1, #P.CLASSES do P.units[i] = P.units[i] or {}; wipe(P.units[i]) end
    wipe(rank); wipe(P.names)
    P.silent = P.silent and wipe(P.silent) or {}
    local raid = GetNumRaidMembers()
    if raid > 0 then
        for i = 1, raid do
            local name, r, group, _, _, class = GetRaidRosterInfo(i)
            if name then
                rank[name] = r; P.names[name] = true
                if class == "PALADIN" and not P.pals[name] then P.silent[#P.silent + 1] = name end
                if not (P.db.extras and group > 5) then
                    Add("raid" .. i, group)
                    if UnitExists("raidpet" .. i) then Add("raidpet" .. i, group, true) end
                end
            end
        end
    else
        rank[P.me] = IsPartyLeader() and 2 or 0; P.names[P.me] = true
        Add("player", 1)
        if UnitExists("pet") then Add("pet", 1, true) end
        for i = 1, GetNumPartyMembers() do
            local u = "party" .. i
            local name = UnitName(u)
            if name then
                rank[name] = UnitIsPartyLeader(u) and 2 or 0; P.names[name] = true
                if select(2, UnitClass(u)) == "PALADIN" and not P.pals[name] then P.silent[#P.silent + 1] = name end
                Add(u, 1)
                if UnitExists("partypet" .. i) then Add("partypet" .. i, 1, true) end
            end
        end
    end
    for i = 1, #P.CLASSES do table.sort(P.units[i], function(a, b) if a.pet ~= b.pet then return not a.pet end return a.name < b.name end) end
    -- хто вийшов, того в таблиці більше нема
    for name in pairs(P.pals) do if name ~= P.me and not P.names[name] then P.pals[name] = nil end end
    for name in pairs(P.plan) do if name ~= P.me and not P.names[name] then P.plan[name] = nil end end
end

---------------------------------------------------------------------------------------------------
-- Що вмію я сам

local TALENT = { [1] = { 1, 10 }, [2] = { 3, 5 } }
local AURA_TALENT = { [1] = { 2, 11 }, [2] = { 3, 14 }, [3] = { 1, 9 } }
local function Talent(t) return t and select(5, GetTalentInfo(t[1], t[2])) or 0 end
local function Known(name)
    local found, rankText = GetSpellInfo(name or "")
    if not found then return end
    return math.min(9, tonumber((rankText or ""):match("%d+")) or 1)
end
P.KnownSpell = function(name) return name and GetSpellInfo(name) and true or false end
function P.Learn()
    if not P.paladin then return end
    local s = { skill = {}, aura = {}, symbols = GetItemCount(P.SYMBOL) }
    for i = 1, 4 do
        local r = Known(P.GREATER[i]) or Known(P.NORMAL[i])
        if r then s.skill[i] = { r, Talent(TALENT[i]) } end
    end
    for i = 1, 7 do
        local r = Known(P.AURA[i])
        if r then s.aura[i] = { r, Talent(AURA_TALENT[i]) } end
    end
    P.pals[P.me] = s
end

---------------------------------------------------------------------------------------------------

local changed = CreateFrame("Frame")
changed:Hide()
changed:SetScript("OnUpdate", function(f) f:Hide(); if P.Layout then P.Layout() end if P.DrawWindow then P.DrawWindow() end end)
function P.Changed() changed:Show() end -- багато змін за раз - одне перемальовування

local ev = CreateFrame("Frame")
P.events = ev
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, e, ...) if P[e] then P[e](...) end end)

local function Defaults(t, d) for k, v in pairs(d) do if t[k] == nil then t[k] = v end end return t end
local grouped, wasRaid
function P.PLAYER_LOGIN()
    if P.off then
        StaticPopupDialogs.AMDIRPALLY_OLD = {
            text = "Amdir PallyPower замінює звичайний PallyPower. Разом вони не працюють. Вимкнути звичайний?", button1 = "Вимкнути", button2 = "Потім", timeout = 0, whileDead = 1, hideOnEscape = 1,
            OnAccept = function() DisableAddOn("PallyPower"); ReloadUI() end,
        }
        StaticPopup_Show("AMDIRPALLY_OLD")
        return
    end
    AmdirPallyDB = AmdirPallyDB or {}; AmdirPallyCharDB = AmdirPallyCharDB or {}
    P.db, P.char = Defaults(AmdirPallyDB, P.DEFAULTS), AmdirPallyCharDB
    P.char.plan = P.char.plan or { class = {}, each = {}, aura = 0 }
    P.char.spec = P.char.spec or {}
    if P.paladin then P.plan[P.me] = P.char.plan end
    P.Learn(); P.Roster()
    grouped, wasRaid = P.InGroup(), P.InRaid()
    if P.BuildBar then P.BuildBar() end
    P.Mini()
    for _, e in ipairs({ "CHAT_MSG_ADDON", "RAID_ROSTER_UPDATE", "PARTY_MEMBERS_CHANGED", "PARTY_LEADER_CHANGED", "UNIT_PET", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED", "CHARACTER_POINTS_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED", "BAG_UPDATE" }) do ev:RegisterEvent(e) end
    P.Later("hello", 3, function() P.Hello() end)
    P.Changed()
end

-- Відкладене: з тим самим ключем лишається останнє
local later = {}
CreateFrame("Frame"):SetScript("OnUpdate", function()
    local now = GetTime()
    for k, v in pairs(later) do if now >= v[1] then later[k] = nil; v[2]() break end end
end)
function P.Later(key, sec, f) later[key] = { GetTime() + sec, f } end

local function RosterSoon()
    P.Later("roster", 0.5, function()
        P.Roster()
        local g, r = P.InGroup(), P.InRaid()
        if g ~= grouped or r ~= wasRaid then
            if g and (not grouped or r) then P.fixed = {}; P.Later("hello", 1, P.Hello) end
            if not g then P.fixed = {} end
            grouped, wasRaid = g, r
        end
        P.Changed()
    end)
end
P.RAID_ROSTER_UPDATE, P.PARTY_MEMBERS_CHANGED, P.PARTY_LEADER_CHANGED, P.UNIT_PET, P.PLAYER_ENTERING_WORLD = RosterSoon, RosterSoon, RosterSoon, RosterSoon, RosterSoon
function P.PLAYER_REGEN_ENABLED() P.Changed() end
local function LearnSoon() P.Later("learn", 1, function() P.Learn(); P.SendSelf(); P.Changed() end) end
P.SPELLS_CHANGED, P.CHARACTER_POINTS_CHANGED = LearnSoon, LearnSoon
-- Печатка й праведна лють свої в кожної спеціалізації; благословення - теж, але в рейді ними розпоряджається лідер
function P.ACTIVE_TALENT_GROUP_CHANGED()
    if not P.paladin then return end
    local new = GetActiveTalentGroup()
    local old = 3 - new
    local c = P.char
    c.spec[old] = { seal = c.seal, fury = c.fury, class = {}, aura = c.plan.aura }
    for k, v in pairs(c.plan.class) do c.spec[old].class[k] = v end
    local s = c.spec[new]
    if s then
        c.seal, c.fury = s.seal, s.fury
        if P.Can(P.me) then wipe(c.plan.class); for k, v in pairs(s.class) do c.plan.class[k] = v end c.plan.aura = s.aura end
    end
    LearnSoon()
end
function P.BAG_UPDATE()
    if not P.paladin or not P.pals[P.me] then return end
    local n = GetItemCount(P.SYMBOL)
    if n ~= P.pals[P.me].symbols then
        P.pals[P.me].symbols = n
        P.Later("symbols", 5, function() P.Send("SYMCOUNT " .. n); P.Changed() end)
    end
end
