-- Amdir Interface: топи за ролями (вкладка лічильника) і вікно роздачі триньок.
local _, A = ...
local C = A.C
local db

local KINDS = { { "ranged", "РДД", "Ability_Marksmanship" }, { "melee", "МДД", "Ability_MeleeDamage" }, { "heal", "Хіли", "Spell_Holy_FlashHeal" } }
local SPEC = { -- спек за нумерацією Skada
    [70] = "melee", [71] = "melee", [72] = "melee", [103] = "melee", [251] = "melee", [252] = "melee", [250] = "melee", [259] = "melee", [260] = "melee", [261] = "melee", [263] = "melee",
    [62] = "ranged", [63] = "ranged", [64] = "ranged", [102] = "ranged", [253] = "ranged", [254] = "ranged", [255] = "ranged", [258] = "ranged", [262] = "ranged", [265] = "ranged", [266] = "ranged", [267] = "ranged",
    [65] = "heal", [105] = "heal", [256] = "heal", [257] = "heal", [264] = "heal", [66] = "tank", [73] = "tank", [104] = "tank",
}
local CLASS = { ROGUE = "melee", WARRIOR = "melee", DEATHKNIGHT = "melee", MAGE = "ranged", WARLOCK = "ranged", HUNTER = "ranged" }

local function Guess(a)
    if a.role == "TANK" then return "tank" end
    if a.role == "HEALER" then return "heal" end
    if SPEC[a.spec] then return SPEC[a.spec] end
    if CLASS[a.class] then return CLASS[a.class] end
    -- таланти ще не прочитались: судимо з того, що робив
    if a:GetAbsorbHeal() > a:GetDamage() then return "heal" end
    if a.class == "PRIEST" then return "ranged" end
    if a.class == "PALADIN" then return "melee" end
    local swing = a.damagespells and (a.damagespells[6603] or a.damagespells["6603"])
    return swing and (swing.amount or 0) > a:GetDamage() * 0.1 and "melee" or "ranged"
end

-- Усе, що треба для топу, без самої Skada: такий замір переживає її очищення й вихід із гри
local function Measure(set)
    if not set or not set.actors then return end
    local m, by = { name = set.mobname or set.name, time = math.max(1, Skada:GetSetTime(set)), start = set.starttime, id = set.gotboss, list = {} }, {}
    local rows, name = A.MeterRows("boss", set)
    if name and #rows > 0 then m.boss = true; for _, r in ipairs(rows) do by[r.name] = r.value end end
    for who, a in pairs(set.actors) do
        if not a.enemy and not a.fake and a.class and RAID_CLASS_COLORS[a.class] then
            m.list[#m.list + 1] = { name = who, class = a.class, role = a.role, spec = a.spec, kind = Guess(a), all = a:GetDamage(), boss = by[who] or 0, heal = a:GetAbsorbHeal() }
        end
    end
    return m
end

-- { ranged = { {name, class, value}, ... }, melee = ..., heal = ... }, від найбільшого
local function Tops(m)
    local out = { ranged = {}, melee = {}, heal = {}, tank = {} }
    for _, a in ipairs(m and m.list or {}) do
        local k = db.kinds[a.name] or a.kind
        local v = k == "heal" and a.heal or k ~= "heal" and (db.by == "boss" and m.boss and a.boss or not (db.by == "boss" and m.boss) and a.all) or 0
        if v > 0 then tinsert(out[k], { name = a.name, class = a.class, value = v, role = a.role, spec = a.spec }) end
    end
    for _, l in pairs(out) do table.sort(l, function(a, b) if a.value == b.value then return a.name < b.name end return a.value > b.value end) end
    return out
end
function A.Tops(set) return Tops(Measure(set)) end

---------------------------------------------------------------------------------------------------
-- Замір: топ одного боса запам'ятовано, і далі здобич ділять за ним. У кожного рейду свій: бос із РС не зачіпає ЦКК.

local box -- вікно роздачі, нижче
local HOLD = 12 * 3600 -- вчорашній замір сьогоднішньому рейдові ні до чого
local ZARITHRIAN = 39746 -- у Рубіновому святилищі міряють по генералу, а здобич - з Галіона
local Redraw = function() end

local function Zone()
    local name, kind, _, _, size = GetInstanceInfo()
    if kind == "raid" then return name, name .. " " .. (size or 0) end
end
local function Good(m) return m and m.me == UnitName("player") and time() - m.at < HOLD end
-- замір цього рейду; поза рейдом - найсвіжіший
local function Fixed()
    local _, key = Zone()
    if key then return Good(db.fixed[key]) and db.fixed[key] or nil, key end
    local best
    for k, m in pairs(db.fixed) do if Good(m) and (not best or m.at > db.fixed[best].at) then best = k end end
    return best and db.fixed[best], best
end
local function Fix(set)
    local m = Measure(set)
    if not m or #m.list == 0 then A.Print("у цьому бою ще немає чого міряти.") return end
    local _, key = Zone()
    m.at, m.me = time(), UnitName("player")
    db.fixed[key or ""] = m
    A.Print("топ зафіксовано: " .. m.name .. ". Триньки ділимо за ним, наступні бої його не змінять.")
    Redraw()
    return true
end
local function Defeated(_, set)
    local zone = Zone()
    if not set or not zone or set.amdirKill then return end
    -- номер боса Skada знає не завжди, тоді звіряємо ім'я
    if set ~= Skada.current then set = Skada:GetSet(tostring(set.starttime)) else set = Skada:GetSet("current") end
    if not set then return end
    set.amdirKill, set.amdirZone = true, zone
    local w = db.auto[zone]
    if w == nil and set.gotboss == ZARITHRIAN or w and (w.id == set.gotboss or w.name == set.mobname) then Fix(set) end
end

-- Skada чекає десяту частку секунди й не позначає перемоги, якщо бій скінчився разом із босом: смерть ловимо самі
local late, dead = CreateFrame("Frame"), {}
late:Hide()
late:SetScript("OnUpdate", function(self, dt)
    self.wait = self.wait - dt
    if self.wait > 0 then return end
    self:Hide() -- останній удар Skada вже порахувала
    for _, set in pairs({ Skada.last or false, Skada.current or false }) do
        if set and set.gotboss and dead[set.gotboss] and not set.amdirKill then Defeated(nil, set) end
    end
    wipe(dead)
end)
local function Died(_, _, what, _, _, _, guid)
    if what ~= "UNIT_DIED" and what ~= "PARTY_KILL" then return end -- про Лорда Ребрада приходить лише друге
    local id = tonumber(guid:sub(7, 12), 16)
    if not id or id == 0 then return end
    dead[id] = true
    if not late:IsShown() then late.wait = 0.3; late:Show() end
end

function A.MeasureName()
    local m = Fixed()
    return m and m.name, m and date("%H:%M", m.at)
end
function A.MeasureMenu(owner)
    local list, m, key = {}, Fixed()
    if not box or owner ~= box.measure then
        list[1] = { "Рол для топ", function() A.OpenTrinkets() end }
        list[2] = { "Хто вже має триньку", function() A.OpenTrinkets(true) end }
    end
    local zone = Zone()
    if m then list[#list + 1] = { "Зняти замір: рахувати цей бій", function() db.fixed[key] = nil; Redraw() end } end
    local current, listed = Skada:GetSet("current"), 0
    if current and current.actors and not current.success and not current.amdirKill and next(current.actors) then list[#list + 1] = { "Зафіксувати цей бій", function() Fix(current) end } end
    local seen = {}
    local function Kill(set)
        if not set or not (set.success or set.amdirKill) or not set.gotboss or listed >= 10 or seen[set.starttime] then return end
        seen[set.starttime] = true
        listed = listed + 1
        list[#list + 1] = { (set.mobname or set.name) .. (m and m.start == set.starttime and "  (замір)" or "  " .. date("%H:%M", set.endtime or time())), function()
            -- обраного боса запам'ятовуємо: після наступної перемоги над ним замір стане сам
            if Fix(set) and set.amdirZone then db.auto[set.amdirZone] = { id = type(set.gotboss) == "number" and set.gotboss or nil, name = set.mobname or set.name } end
        end }
    end
    Kill(current)
    for i = 1, #Skada.sets do Kill(Skada:GetSet(i)) end
    local w = zone and db.auto[zone]
    if w or zone and w == nil and m and m.id == ZARITHRIAN then
        list[#list + 1] = { "Більше не міряти самому", function() db.auto[zone] = false end }
    end
    if #list == 0 then A.Print("ще немає бою, який можна зафіксувати. Убийте боса й відкрийте це меню.") return end
    A.Menu(owner, owner == (box and box.measure) and "По чому рахувати топ" or "Топи", list)
    return true
end

-- Вкладка «Топи»: звичайний режим Skada, тож працюють бої, коліщатко й копіювання
function A.TopsMode()
    if A.MeterMode("Amdir Tops") then return end
    local mode = { moduleName = "Amdir Tops", localeName = "Топи", metadata = { ordersort = true, icon = "Interface\\Icons\\Achievement_Arena_3v3_7" } }
    function mode:Update(win, set)
        -- у вікні з «цим боєм» стоїть замір; обраний руками інший бій показуємо як є
        local m = win.selectedset == "current" and Fixed() or nil
        win.title = m and "Топи: " .. m.name or "Топи"
        m = m or Measure(set)
        local tops, nr, time = Tops(m), 0, m and m.time or 1
        local most = 1
        for _, k in ipairs(KINDS) do if db[k[1]] and tops[k[1]][1] then most = math.max(most, tops[k[1]][1].value) end end
        if win.metadata then win.metadata.maxvalue = most end
        for _, k in ipairs(KINDS) do if db[k[1]] and #tops[k[1]] > 0 then
            nr = nr + 1
            local d = win:nr(nr)
            d.id, d.label, d.value, d.valuetext = "amdir" .. k[1], k[2], 0, ""
            d.icon = "Interface\\Icons\\" .. k[3]
            for i = 1, math.min(db.count, #tops[k[1]]) do
                local r = tops[k[1]][i]
                nr = nr + 1
                d = win:nr(nr)
                d.id, d.label, d.class, d.role, d.spec, d.value = r.name, r.name, r.class, r.role, r.spec, r.value
                d.icon, d.text = nil, i .. ". " .. r.name
                d.valuetext = ("%s (%s)"):format(Skada:FormatNumber(r.value), Skada:FormatNumber(r.value / time))
            end
        end end
    end
    Skada:AddMode(mode)
end

---------------------------------------------------------------------------------------------------
-- Хто вже має триньку. Дізнаємося чотирма шляхами: здобич у чаті, огляд, відповідь аддона гравця, клік рукою.

local PREFIX = "AmdirTrinket"
local items, now = {}, nil  -- items: { { link, name, icon, keep }, ... }; keep - обрано заздалегідь, переживає вихід
local Draw

-- Триньки, які обирають ще до бою: звичайна, героїчна, назва (клієнт може ще не знати речі)
local KNOWN = {
    { 54569, 54590, "Загострена сутінкова луска" }, { 54572, 54588, "Обвуглена сутінкова луска" }, { 54573, 54589, "Сяюча сутінкова луска" }, { 54571, 54591, "Скам'яніла сутінкова луска" },
    { 50362, 50363, "Воля Смертоносного" }, { 50342, 50343, "Шепітливий ікластий череп" }, { 50351, 50706, "Мініатюрне поганище у колбі" }, { 50360, 50365, "Філактерія безіменного ліча" },
    { 50353, 50348, "Об'єкт з іншого виміру" }, { 50354, 50726, "Підвіска істинної крові" }, { 50359, 50366, "Рахівниця Алтора" }, { 50361, 50364, "Бездоганне ікло Синдрагоси" },
    { 50341, 50344, "Невідомий орган" }, { 50352, 50349, "Монета на удачу" },
}
local PAIR = {}
for _, k in ipairs(KNOWN) do PAIR[k[1]], PAIR[k[2]] = k[2], k[1] end
-- героїчний череп у перекладі зветься інакше, а тринька та сама
local SAME = { ["Шепкий ікластий череп"] = "Шепітливий ікластий череп" }

local function Owned(item) item = SAME[item] or item; db.owned[item] = db.owned[item] or {}; return db.owned[item] end
local function Mark(name, item, v)
    if not name or not item then return end
    local t = Owned(item)
    if t[name] == v or v and t[name] == false then return end -- «ні», поставлене рукою, автоматика не міняє
    t[name] = v
    if Draw then Draw() end
end
local function IsTrinket(link)
    local name, full, quality, _, _, _, _, _, slot, icon = GetItemInfo(link)
    if name and slot == "INVTYPE_TRINKET" and quality >= 4 then return name, full, icon end
end

local function Mine(link)
    local name = GetItemInfo(link)
    if (GetItemCount(link, true) or 0) > 0 then return true end
    local other = PAIR[tonumber(link:match("item:(%d+)")) or 0]
    if other and (GetItemCount(other, true) or 0) > 0 then return true end
    if not name then return false end
    for slot = 13, 14 do local l = GetInventoryItemLink("player", slot); if l and (GetItemInfo(l) == name or l:match("item:(%d+)") == tostring(other)) then return true end end
    return (GetItemCount(name, true) or 0) > 0 -- героїчна й звичайна звуться однаково
end
local function Channel() return GetNumRaidMembers() > 0 and "RAID" or GetNumPartyMembers() > 0 and "PARTY" or nil end
local asked = {}
local function Ask(item)
    local id, to = item.link:match("item:(%d+)"), Channel()
    if not id or not to or asked[id] and GetTime() - asked[id] < 20 then return end
    asked[id] = GetTime()
    SendAddonMessage(PREFIX, "?" .. id, to)
end

-- Огляд сусідів по одному: триньки на персонажі. Відкрите вікно огляду не чіпаємо.
local looked, target = {}, nil
local function Units()
    local t = {}
    if GetNumRaidMembers() > 0 then for i = 1, GetNumRaidMembers() do t[#t + 1] = "raid" .. i end
    else t[1] = "player"; for i = 1, GetNumPartyMembers() do t[#t + 1] = "party" .. i end end
    return t
end
local function ReadWorn(unit)
    local name, got = UnitName(unit), false
    for slot = 13, 14 do
        local l = GetInventoryItemLink(unit, slot)
        local item = l and GetItemInfo(l)
        if item then got = true; Mark(name, item, true) end
    end
    return got
end
local function Look()
    if target then if UnitExists(target) and ReadWorn(target) then looked[UnitName(target)] = GetTime() end target = nil end
    if InCombatLockdown() or InspectFrame and InspectFrame:IsShown() then return end
    for _, u in ipairs(Units()) do
        local n = UnitName(u)
        if n and UnitIsUnit(u, "player") then ReadWorn("player")
        elseif n and UnitIsConnected(u) and UnitIsVisible(u) and CanInspect(u) and CheckInteractDistance(u, 1) and GetTime() - (looked[n] or -999) > 300 then
            looked[n] = GetTime() - 270 -- не відповів: спробуємо знов за пів хвилини
            target = u
            NotifyInspect(u)
            return
        end
    end
end

---------------------------------------------------------------------------------------------------
-- Вікно

local function Select(i) now = i; if items[i] then Ask(items[i]) end; if Draw then Draw() end end
local function Save() db.items = {}; for _, it in ipairs(items) do if it.keep then tinsert(db.items, it) end end end
local function Add(link, quiet, keep)
    local name, full, icon = IsTrinket(link)
    if not name then return end
    for i, it in ipairs(items) do if (SAME[it.name] or it.name) == (SAME[name] or name) then
        it.keep = it.keep or keep; Save()
        if not quiet then Select(i) end
        return true
    end end
    tinsert(items, { link = full, name = name, icon = icon, keep = keep })
    if #items > 6 then -- місця нема: спершу йдуть ті, що просто випали
        local out = 1
        for i = 1, #items - 1 do if not items[i].keep then out = i break end end
        tremove(items, out)
    end
    Save()
    if db.window ~= "off" and box then box.wanted = true; box:Show() end
    Select(#items)
    return true
end
A.AddTrinket = Add

-- Клієнт ще не бачив речі: просимо в сервера й додаємо, щойно відповість
local asking, scan = {}, nil
local function Plan(id)
    if Add("item:" .. id, false, true) then return end
    scan = scan or CreateFrame("GameTooltip", "AmdirInterfaceTrinketScan", UIParent, "GameTooltipTemplate")
    scan:SetOwner(UIParent, "ANCHOR_NONE"); scan:SetHyperlink("item:" .. id)
    asking[id] = GetTime()
end
local function PlanMenu(owner)
    local list = {}
    for _, k in ipairs(KNOWN) do list[#list + 1] = { k[3], function() Plan(k[1]) end } end
    A.Menu(owner, "Яку триньку ділимо", list)
end

-- «Не ролить нічого» діє до кінця рейду, а не назавжди
local function Out(name) local at = db.out[name]; return at and time() - at < HOLD end

local function Now()
    local m = Fixed()
    if m or not Skada then return Tops(m), m end
    local w = Skada:GetWindows()[1]
    return A.Tops(w and w:GetSelectedSet() or Skada:GetSet("current"))
end
-- перші n гравців без цієї триньки; решта - хто стоїть вище, але вже має
local function Choose(list, item)
    local take, skip, t = {}, {}, item and Owned(item.name) or {}
    for _, r in ipairs(list) do
        if #take >= db.count then break end
        if t[r.name] or Out(r.name) then skip[#skip + 1] = r else take[#take + 1] = r end
    end
    return take, skip
end

-- Увесь рейд за ролями, ще до першого бою. Роль: рукою, з заміру чи бою, інакше за класом.
local ROLES = { KINDS[1], KINDS[2], KINDS[3], { "tank", "Танки" }, { "any", "Роль невідома" } }
local function Roster(m)
    local out, seen = { ranged = {}, melee = {}, heal = {}, tank = {}, any = {} }, {}
    for _, a in ipairs(m and m.list or {}) do seen[a.name] = a.kind end
    local set = Skada and Skada:GetSet("total")
    for _, u in ipairs(Units()) do
        local name, _, class = UnitName(u), UnitClass(u)
        if name and name ~= UNKNOWNOBJECT then
            local a = set and set.actors and set.actors[name]
            local k = db.kinds[name] or seen[name] or a and a.class and a.GetDamage and a:GetDamage() + a:GetAbsorbHeal() > 0 and Guess(a) or CLASS[class] or "any"
            tinsert(out[k], { name = name, class = class })
        end
    end
    for _, l in pairs(out) do table.sort(l, function(a, b) if a.class ~= b.class then return (a.class or "") < (b.class or "") end return a.name < b.name end) end
    return out
end
local function MarkAll(v)
    local item = items[now or 0]
    if not item then A.Print("спершу обери триньку.") return end
    for _, u in ipairs(Units()) do local n = UnitName(u); if n then Owned(item.name)[n] = v end end
    Draw()
end

local function Announce()
    local item, to, tops, m = items[now or 0], Channel(), Now()
    if not item then A.Print("спершу обери триньку.") return end
    local function Say(s)
        if not to then print(s) return end
        local warn = to == "RAID" and (IsRaidLeader() or IsRaidOfficer())
        SendChatMessage(s, warn and "RAID_WARNING" or to)
    end
    Say(item.link .. " - ролять" .. (m and " (замір: " .. m.name .. ")" or "") .. ":")
    for _, k in ipairs(KINDS) do if db[k[1]] then
        local names = {}
        for _, r in ipairs((Choose(tops[k[1]], item))) do names[#names + 1] = r.name end
        if #names > 0 then Say(k[2] .. ": " .. table.concat(names, ", ")) end
    end end
end

local function Row(i)
    local b = box.rows[i]
    if b then return b end
    b = CreateFrame("Button", nil, box)
    b:SetHeight(18)
    b:RegisterForClicks("AnyUp")
    b.hot = A.Fill(b, "BACKGROUND", C.brass, 0.14); b.hot:SetAllPoints(); b.hot:Hide()
    b.name = A.Text(b, 12, C.text); b.name:SetPoint("LEFT", 6, 0)
    b.val = A.Text(b, 11, C.mute, "RIGHT"); b.val:SetPoint("RIGHT", -6, 0)
    b.name:SetPoint("RIGHT", b.val, "LEFT", -4, 0); b.name:SetHeight(14)
    b:SetScript("OnEnter", function()
        if not b.who then return end
        b.hot:Show()
        local item = items[now or 0]
        local what = Out(b.who) and "Сьогодні не ролить нічого. Клік: знову ролить." or not item and "Обери триньку зверху, щоб відмітити, хто її має." or b.has and "Не ролить цю триньку: вже має. Клік: хай ролить." or "Клік: прибрати, цю триньку вже має."
        A.Tip(b, b.who, what .. "\nПравий клік: інша роль або не ролить нічого.")
    end)
    b:SetScript("OnLeave", function() b.hot:Hide(); GameTooltip:Hide() end)
    b:SetScript("OnClick", function(_, button)
        if not b.who then return end
        local who, item = b.who, items[now or 0]
        if button == "RightButton" then
            local list = {}
            if Out(who) then list[1] = { "Знову ролить", function() db.out[who] = nil; Draw() end }
            else list[1] = { "Не ролить нічого (цей рейд)", function() db.out[who] = time(); Draw() end } end
            for _, k in ipairs({ { "ranged", "РДД" }, { "melee", "МДД" }, { "heal", "Хіл" }, { "tank", "Танк, без топу" }, { nil, "Визначати самому" } }) do
                local id, text = k[1], k[2]
                list[#list + 1] = { text, function() db.kinds[who] = id; Draw() end }
            end
            A.Menu(b, who, list)
        elseif Out(who) then db.out[who] = nil; Draw()
        elseif item then
            Owned(item.name)[who] = not b.has
            Draw()
        end
    end)
    box.rows[i] = b
    return b
end

function Draw()
    if not box or not box:IsShown() then return end
    local item, tops, m = items[now or 0], Now()
    box.measure.label:SetText(m and "Замір: " .. m.name .. ", " .. date("%H:%M", m.at) or "Замір: немає, цей бій")
    box.measure:On(m and true or false)
    for i = 1, 6 do
        local c, it = box.cells[i], items[i]
        if it then c.icon:SetTexture(it.icon); c:SetEdge(i == now and C.brass or C.black); c.icon:SetAlpha(i == now and 1 or 0.55); c:Show() else c:Hide() end
    end
    box.more:ClearAllPoints(); box.more:SetPoint("TOPLEFT", 10 + #items * 27, -52)
    box.name:SetText(item and item.link or "Обери триньку: + або перетягни")
    box.list:On(box.roster);
    if box.roster then box.all:Show(); box.none:Show() else box.all:Hide(); box.none:Hide() end

    local lines = {}
    local function Line(...) lines[#lines + 1] = { ... } end
    if box.roster then
        local all, t = Roster(m), item and Owned(item.name) or {}
        for _, k in ipairs(ROLES) do if #all[k[1]] > 0 then
            Line(k[2], #all[k[1]])
            for _, r in ipairs(all[k[1]]) do Line(r.name, Out(r.name) and "не ролить" or t[r.name] and "має" or "", r.name, r.class, Out(r.name) or t[r.name]) end
        end end
    else
        for _, k in ipairs(KINDS) do if db[k[1]] then
            local take, skip = Choose(tops[k[1]], item)
            Line(k[2], #take == 0 and "нікого")
            for i, r in ipairs(take) do Line(i .. ". " .. r.name, A.Short(math.floor(r.value)), r.name, r.class) end
            if #skip > 3 then Line("не ролять", #skip); skip = {} end -- поіменно вони в «Увесь рейд»
            for _, r in ipairs(skip) do Line(r.name, Out(r.name) and "не ролить" or "має", r.name, r.class, true) end
        end end
    end
    -- великий рейд - двома стовпчиками
    local cols = #lines > 20 and 2 or 1
    local per, top, low = math.ceil(#lines / cols), box.roster and -126 or -102, 0
    for n, v in ipairs(lines) do
        local b, col, y = Row(n), math.floor((n - 1) / per), top - ((n - 1) % per) * 18
        b.who, b.has = v[3], v[5]
        b:ClearAllPoints(); b:SetPoint("TOPLEFT", 4 + col * 206, y); b:SetWidth(202)
        b.name:SetText(v[1]); b.val:SetText(v[2] or "")
        if v[5] then b.name:SetTextColor(0.42, 0.45, 0.52) elseif v[1] == "не ролять" then b.name:SetTextColor(unpack(C.mute)) elseif v[4] then b.name:SetTextColor(A.ClassColor(v[4])) else b.name:SetTextColor(unpack(C.brass)) end
        b:Show()
        low = math.min(low, y - 18)
    end
    for i = #lines + 1, #box.rows do box.rows[i]:Hide() end
    box:SetWidth(4 + cols * 206); box:SetHeight(-(#lines > 0 and low or top) + 58)
end

local function Create()
    box = CreateFrame("Frame", "AmdirInterfaceTrinkets", UIParent)
    box:Hide()
    box:SetWidth(210); box:SetHeight(200)
    box:SetFrameStrata("HIGH"); box:SetToplevel(true)
    box:EnableMouse(true); box:SetMovable(true); box:SetClampedToScreen(true)
    local at = db.at
    if at then box:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", at[1], at[2]) else box:SetPoint("CENTER", 320, 60) end
    box:RegisterForDrag("LeftButton")
    box:SetScript("OnDragStart", box.StartMoving)
    box:SetScript("OnDragStop", function()
        box:StopMovingOrSizing(); box:SetUserPlaced(false)
        db.at = { box:GetLeft(), box:GetTop() }
        box:ClearAllPoints(); box:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", db.at[1], db.at[2])
    end)
    A.Panel(box, 0.93)
    local t = A.Text(box, 13, C.brass, "LEFT", true)
    t:SetPoint("TOPLEFT", 10, -8); t:SetText("Триньки")
    A.Button(box, 18, 18, "x", function() box.wanted = nil; box:Hide(); if db.window == "always" then db.window = "off" end end, "Закрити", "Повернути: /ai, «Топи й триньки», або /trinket."):SetPoint("TOPRIGHT", -5, -5)
    box.name = A.Text(box, 12, C.mute); box.name:SetWidth(190); box.name:SetHeight(14); box.name:SetPoint("TOPLEFT", 10, -82)
    box.rows, box.cells = {}, {}
    box.measure = A.Button(box, 190, 20, "", function(self) A.MeasureMenu(self) end, "По чому рахувати топ", "Обери вбитого боса: топ по ньому запам'ятається, і наступні бої його не змінять. Надалі після перемоги над цим босом замір стане сам. У кожного рейду свій бос.")
    box.measure:SetPoint("TOPLEFT", 10, -27)
    local function Drop()
        local kind, _, link = GetCursorInfo()
        if kind ~= "item" then return end
        ClearCursor()
        if not Add(link, false, true) then A.Print("це не епічна тринька.") end
    end
    box:SetScript("OnReceiveDrag", Drop); box:SetScript("OnMouseUp", Drop)
    for i = 1, 6 do
        local c = CreateFrame("Button", nil, box)
        c:SetWidth(24); c:SetHeight(24); c:SetPoint("TOPLEFT", 10 + (i - 1) * 27, -52)
        c.icon = c:CreateTexture(nil, "ARTWORK"); c.icon:SetAllPoints(); A.Crop(c.icon)
        A.Edge(c, C.black, 1, 1, "OVERLAY")
        c:RegisterForClicks("AnyUp")
        c:SetScript("OnReceiveDrag", Drop)
        c:SetScript("OnClick", function(_, b)
            if GetCursorInfo() == "item" then Drop()
            elseif b == "RightButton" then tremove(items, i); Save(); now = #items > 0 and math.min(now or 1, #items) or nil; GameTooltip:Hide(); Draw()
            elseif IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(items[i].link)
            else Select(i) end
        end)
        c:SetScript("OnEnter", function() if items[i] then GameTooltip:SetOwner(c, "ANCHOR_TOP"); GameTooltip:SetHyperlink(items[i].link); GameTooltip:AddLine("Правий клік: прибрати з вікна", 0.56, 0.60, 0.68); GameTooltip:Show() end end)
        c:SetScript("OnLeave", function() GameTooltip:Hide() end)
        box.cells[i] = c
    end
    box.more = A.Button(box, 24, 24, "+", PlanMenu, "Обрати триньку заздалегідь", "Триньки з Рубінового святилища й Цитаделі. Іншу перетягни у вікно. Обране лишається й після виходу з гри, прибрати - правою кнопкою.")
    box.all = A.Button(box, 93, 20, "Мають усі", function() MarkAll(true) end, "Мають усі", "Прибирає весь рейд із розіграшу цієї триньки. Далі клікни тих, кому вона потрібна.")
    box.all:SetPoint("TOPLEFT", 10, -100)
    box.none = A.Button(box, 93, 20, "Скинути", function() MarkAll(nil) end, "Скинути", "Знімає відмітки цієї триньки з усього рейду.")
    box.none:SetPoint("TOPLEFT", 107, -100)
    box.list = A.Button(box, 190, 20, "Увесь рейд", function() box.roster = not box.roster; Draw() end, "Увесь рейд", "Показує всіх, навіть до першого бою: відміть, хто вже має триньку, і постав роль тому, хто в іншому спеку. Ще клік - назад до топу.")
    box.list:SetPoint("BOTTOMLEFT", 10, 31)
    A.Button(box, 190, 20, "Оголосити в рейд", Announce, "Оголосити", "Пише, хто ролить обрану триньку: перші з кожної ролі, хто її ще не має."):SetPoint("BOTTOMLEFT", 10, 7)
    local wait, peek = 1, 0
    box:SetScript("OnUpdate", function(_, dt)
        wait, peek = wait + dt, peek + dt
        if peek > 1.6 then peek = 0; Look() end
        if wait > 1 then
            wait = 0
            for id, at in pairs(asking) do if Add("item:" .. id, false, true) or GetTime() - at > 10 then asking[id] = nil break end end
            Draw()
        end
    end)
    box:SetScript("OnShow", function() wait = 1 end)
end

Redraw = function() Draw(); if Skada and Skada.UpdateDisplay then Skada:UpdateDisplay(true) end end

function A.OpenTrinkets(roster)
    if not box then return end
    box.wanted, box.roster = true, roster
    if db.window == "off" then db.window = "loot" end
    box:Show(); Draw()
end

function A.RefreshTops()
    if not box then return end
    if db.window == "always" or db.window == "loot" and box.wanted then box:Show() else box:Hide() end
    Draw()
end

A:Module("tops", {
    name = "Топи й триньки", tip = "Вкладка «Топи» в лічильнику й вікно роздачі: хто з топу ще не має триньки, яка випала.",
    options = {
        { key = "by", type = "choice", text = "Топ бійців рахувати", list = { { "all", "За всією шкодою" }, { "boss", "За шкодою по босу" } }, default = "all", apply = "RefreshTops", tip = "По босу - лише коли Skada впізнала боса, інакше вся шкода." },
        { key = "window", type = "choice", text = "Вікно роздачі триньок", list = { { "off", "Ні" }, { "loot", "Коли випала тринька" }, { "always", "Завжди" } }, default = "off", apply = "RefreshTops", tip = "Триньку бере з вікна здобичі, з оголошення лідера або перетягни сам. Команда: /trinket" },
        { key = "count", type = "slider", text = "Скільки місць у топі", min = 1, max = 10, step = 1, default = 3, apply = "RefreshTops" },
        { key = "ranged", type = "switch", text = "РДД", default = true, apply = "RefreshTops" },
        { key = "melee", type = "switch", text = "МДД", default = true, apply = "RefreshTops" },
        { key = "heal", type = "switch", text = "Хіли", default = true, apply = "RefreshTops" },
        { key = "owned", default = {} }, { key = "kinds", default = {} }, { key = "fixed", default = {} }, { key = "auto", default = {} }, { key = "items", default = {} }, { key = "out", default = {} },
    },
    Page = function(p, y, w)
        local t = A.Text(p, 12, C.mute)
        t:SetPoint("TOPLEFT", 0, y); t:SetWidth(w)
        t:SetText("Замір: клікни «Замір» у вікні триньок або вкладку «Топи» правою кнопкою й обери вбитого боса. Топ по ньому не зміниться від наступних боїв, а після перемоги над цим босом іншого разу оновиться сам. У Рубіновому святилищі генерал уже обраний.\n\nХто вже має триньку, вікно дізнається саме: зі здобичі в чаті, з огляду сусідів поза боєм і від гравців, у кого теж Amdir Interface. Решту відміть кліком по імені, тоді на його місце стане наступний.")
        A.Button(p, 239, 26, "Забути, хто що має", function() wipe(db.owned); wipe(db.out); wipe(looked); wipe(asked); Draw() end, "Забути, хто що має", "Очищає відмітки про триньки в усіх гравців."):SetPoint("TOPLEFT", 0, y - 116)
    end,
    Enable = function(_, d)
        db = d
        if not Skada or not A.db.on.meter then return end
        A.TopsMode()
        Create()
        for k, m in pairs(db.fixed) do if type(m) ~= "table" or time() - (m.at or 0) > HOLD then db.fixed[k] = nil end end
        for n, at in pairs(db.out) do if time() - at > HOLD then db.out[n] = nil end end
        for i, it in ipairs(db.items) do items[i] = it end
        now = #items > 0 and 1 or nil
        LibStub("AceEvent-3.0").RegisterMessage("AmdirInterfaceTops", "COMBAT_BOSS_DEFEATED", Defeated)
        A:On("COMBAT_LOG_EVENT_UNFILTERED", Died)
        A:On("LOOT_OPENED", function() for i = 1, GetNumLootItems() do local l = GetLootSlotLink(i); if l then Add(l, true) end end end)
        A:On("START_LOOT_ROLL", function(_, id) local l = GetLootRollItemLink(id); if l then Add(l, true) end end)
        -- лідер кидає посилання в оголошення: воно й починає розіграш
        A:On("CHAT_MSG_RAID_WARNING CHAT_MSG_RAID_LEADER", function(_, text) for l in text:gmatch("|Hitem:.-|h%[.-%]|h") do Add(l:match("item:[%-%d:]+")) end end)
        -- здобич: "[гравець] отримує здобич: [річ]"
        local other, own = LOOT_ITEM:gsub("[%(%)%.%-%+%[%]%*%?]", "%%%0"):gsub("%%s", "(.+)"), LOOT_ITEM_SELF:gsub("[%(%)%.%-%+%[%]%*%?]", "%%%0"):gsub("%%s", "(.+)")
        A:On("CHAT_MSG_LOOT", function(_, text)
            local link = text:match("item:[%-%d:]+")
            local name = link and IsTrinket(link)
            if not name then return end
            local who, thing = text:match(other)
            if text:match(own) then who = UnitName("player") end
            if who and Owned(name)[who] == false then Owned(name)[who] = nil end
            Mark(who, name, true)
        end)
        A:On("CHAT_MSG_ADDON", function(_, prefix, text, _, from)
            if prefix ~= PREFIX or not from then return end
            local id = text:match("^%?(%d+)$")
            if id then
                if from ~= UnitName("player") and Channel() and Mine("item:" .. id) then SendAddonMessage(PREFIX, "+" .. id, Channel()) end
                return
            end
            id = text:match("^%+(%d+)$")
            if id then Mark(from, GetItemInfo("item:" .. id), true) end
        end)
        A.RefreshTops()
    end,
})
SLASH_AMDIRTRINKET1, SLASH_AMDIRTRINKET2 = "/trinket", "/триньки"
SlashCmdList["AMDIRTRINKET"] = function()
    if not box then A.Print("потрібні ввімкнені «Лічильник» і «Топи й триньки».") return end
    if box:IsShown() then box.wanted = nil; box:Hide() else A.OpenTrinkets() end
end
