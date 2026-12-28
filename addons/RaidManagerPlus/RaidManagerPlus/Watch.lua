-- Raid Manager Plus: бойовий журнал - відновлення рейду, корисні заклинання в чат, помилки на босах.
local _, R = ...
local Print = R.Print

-- Куди писати про заклинання кожної групи: "off", "me" (лише собі), "raid".
R.CATS = {
    { id = "raid", name = "Рейдові", tip = "Героїзм, гімни, тотем мани, аури" },
    { id = "tank", name = "Прожимки танків", tip = "Коли танк увімкнув захист і коли той скінчився" },
    { id = "save", name = "Порятунок", tip = "Длані, покладання рук, рятівні заклинання жерців" },
    { id = "res", name = "Воскресіння", tip = "Бойове воскресіння й камінь душі" },
    { id = "help", name = "Допомога", tip = "Озаріння, придання сил, перенаправлення" },
    { id = "arms", name = "Роззброєння", tip = "Хто роззброїв ворога" },
    { id = "food", name = "Їжа й портали", tip = "Столи, портали, джерела каменів. Скаже й про тих, хто даремно виклацує їжу" },
    { id = "boss", name = "Помилки в ЦКК", tip = "Синдрагоса: вибухи й стаки. Мерзоцид: слиз, газ, червоний слиз. Келесет: темниця. Після бою - підсумок" },
}

-- cd - секунди зі Spell.dbc; talent - є не в кожного, тож на панелі з'являється після першого застосування.
R.SPELLS = {
    { id = 2825, cat = "raid", class = "SHAMAN", cd = 300, panel = true, side = "Horde" },
    { id = 32182, cat = "raid", class = "SHAMAN", cd = 300, panel = true, side = "Alliance" },
    { id = 64843, cat = "raid", class = "PRIEST", cd = 480, panel = true },
    { id = 64901, cat = "raid", class = "PRIEST", cd = 360, panel = true },
    { id = 48447, cat = "raid", class = "DRUID", cd = 480 },
    { id = 16190, cat = "raid", class = "SHAMAN", cd = 300, panel = true, talent = true },
    { id = 31821, cat = "raid", class = "PALADIN", cd = 120, panel = true, talent = true },
    { id = 64205, cat = "raid", class = "PALADIN", cd = 120, panel = true, talent = true },
    { id = 51052, cat = "raid", class = "DEATHKNIGHT", cd = 120, talent = true },
    { id = 42650, cat = "raid", class = "DEATHKNIGHT", cd = 600 },
    { id = 64382, cat = "raid", class = "WARRIOR", cd = 300 },
    { id = 48477, cat = "res", class = "DRUID", cd = 600, panel = true },
    { id = 27239, cat = "res", class = "WARLOCK", cd = 900, panel = true, aura = true }, -- камінь душі
    { id = 20608, cat = "res", class = "SHAMAN", cd = 1800 },
    { id = 10278, cat = "save", class = "PALADIN", cd = 300 },
    { id = 6940, cat = "save", class = "PALADIN", cd = 120 },
    { id = 48788, cat = "save", class = "PALADIN", cd = 1200 },
    { id = 1038, cat = "save", class = "PALADIN", cd = 120 },
    { id = 1044, cat = "save", class = "PALADIN", cd = 25 },
    { id = 19752, cat = "save", class = "PALADIN", cd = 600 },
    { id = 33206, cat = "save", class = "PRIEST", cd = 180, panel = true, talent = true },
    { id = 47788, cat = "save", class = "PRIEST", cd = 180, panel = true, talent = true },
    { id = 47875, cat = "save" }, -- камінь здоров'я
    { id = 29166, cat = "help", class = "DRUID", cd = 180, panel = true },
    { id = 10060, cat = "help", class = "PRIEST", cd = 120, talent = true },
    { id = 49016, cat = "help", class = "DEATHKNIGHT", cd = 180, talent = true },
    { id = 49005, cat = "help", class = "DEATHKNIGHT", cd = 180, talent = true },
    { id = 6346, cat = "help", class = "PRIEST", cd = 180 },
    { id = 34477, cat = "help", class = "HUNTER", cd = 30 },
    { id = 57934, cat = "help", class = "ROGUE", cd = 30 },
    { id = 29858, cat = "help", class = "WARLOCK", cd = 180 },
    { id = 32375, cat = "help" },
    { id = 871, cat = "tank", class = "WARRIOR", cd = 300 },
    { id = 12975, cat = "tank", class = "WARRIOR", cd = 180, talent = true },
    { id = 55694, cat = "tank", class = "WARRIOR", cd = 180 },
    { id = 48792, cat = "tank", class = "DEATHKNIGHT", cd = 120 },
    { id = 48707, cat = "tank", class = "DEATHKNIGHT", cd = 45 },
    { id = 55233, cat = "tank", class = "DEATHKNIGHT", cd = 60, talent = true },
    { id = 498, cat = "tank", class = "PALADIN", cd = 180 },
    { id = 642, cat = "tank", class = "PALADIN", cd = 300 },
    { id = 61336, cat = "tank", class = "DRUID", cd = 180, talent = true },
    { id = 22812, cat = "tank", class = "DRUID", cd = 60 },
    { id = 22842, cat = "tank", class = "DRUID", cd = 180 },
    { id = 70654, cat = "tank" }, -- комплект і брязкальця: Кривавий обладунок, Егіда Даларана, Затверділа шкіра, Люта оборона
    { id = 71638, cat = "tank" },
    { id = 71586, cat = "tank" },
    { id = 70725, cat = "tank" },
    { id = 51722, cat = "arms", class = "ROGUE", cd = 60 },
    { id = 676, cat = "arms", class = "WARRIOR", cd = 60 },
    { id = 53359, cat = "arms" },
    { id = 57426, cat = "food", create = true },
    { id = 698, cat = "food" },
    { id = 58659, cat = "food", class = "MAGE", cd = 300 },
    { id = 58887, cat = "food", class = "WARLOCK", cd = 300 },
    { id = 67826, cat = "food" },
}

-- Журнал дає назву мовою клієнта, а рангів у заклинання багато - тож шукаємо за назвою.
local byName, byId = {}, {}
for i, s in ipairs(R.SPELLS) do
    s.order, s.kind = i, s.cat -- kind - рідний ряд: від нього залежить, як заклинання ловити
    s.name, _, s.icon = GetSpellInfo(s.id)
    byId[s.id] = s
    if s.name then byName[s.name] = s end
end
R.SPELL = byId
local FEAST = GetSpellInfo(57426)
local BOSS = {}
for id, what in pairs({ [69766] = "instability", [69770] = "backlash", [70106] = "chill", [70852] = "goo", [71278] = "gas", [72999] = "prison", [70672] = "bloat" }) do
    local name = GetSpellInfo(id)
    if name then BOSS[name] = what end
end
local LIMIT = { instability = 3, chill = 6, prison = 10 } -- з якого стаку вже час кричати

R.cd = {}   -- [ім'я][заклинання] = коли буде готове
R.seen = {} -- [ім'я][заклинання] = бачили в справі
R.log = {}

function R:LoadWatch()
    local w = self.db.watch or {}
    self.db.watch = w
    w.mode = w.mode or {}
    for _, c in ipairs(R.CATS) do if not w.mode[c.id] then w.mode[c.id] = c.id == "arms" and "off" or "me" end end
    w.mute = w.mute or {}
    w.panel = w.panel or {}
    for _, s in ipairs(R.SPELLS) do if s.class and w.panel[s.id] == nil then w.panel[s.id] = s.panel or false end end
    for k, v in pairs({ show = true, lock = false, onlyLead = true, onlyCombat = false, back = 1, cols = 0, wide = 160 }) do if w[k] == nil then w[k] = v end end
    self:LoadSets()
end

---------------------------------------------------------------------------------------------------
-- Ряди й порядок заклинань: гравець перетягує їх мишкою, перейменовує, прибирає й додає свої. Без його правок у db лежить nil.
-- w.names - свої назви, w.gone - прибрані рідні ряди, w.own - ряди гравця. "none" - заклинання без ряду: у чат не йдуть.

R.MAXROWS = 12

function R:LoadSets()
    local w = self.db.watch
    local names, gone, own = w.names or {}, w.gone or {}, w.own or {}
    local all, taken = {}, {}
    R.CAT = {}
    for _, c in ipairs(R.CATS) do if not gone[c.id] then all[#all + 1] = { id = c.id, name = names[c.id] or c.name, tip = c.tip } end end
    for _, id in ipairs(own) do all[#all + 1] = { id = id, name = names[id] or "Мій набір", tip = "Власний набір. Перетягни сюди заклинання з інших рядів", own = true } end
    for _, c in ipairs(all) do R.CAT[c.id] = c; w.mode[c.id] = w.mode[c.id] or "me" end
    R.ROWS, R.SETS = {}, { none = {} }
    for _, id in ipairs(w.rows or {}) do if R.CAT[id] and not taken[id] then taken[id] = true; table.insert(R.ROWS, R.CAT[id]) end end
    for _, c in ipairs(all) do R.SETS[c.id] = {}; if not taken[c.id] then table.insert(R.ROWS, c) end end
    local used = {}
    for cat, list in pairs(w.sets or {}) do
        for _, id in ipairs(R.SETS[cat] and list or {}) do
            local s = R.SPELL[id]
            if s and not used[id] then used[id] = true; table.insert(R.SETS[cat], s) end
        end
    end
    for _, s in ipairs(R.SPELLS) do if not used[s.id] then table.insert(R.SETS[s.kind] or R.SETS.none, s) end end -- нові заклинання стають у свій ряд
    local n = 0
    local function Number(id) for _, s in ipairs(R.SETS[id]) do n = n + 1; s.cat, s.order = id, n end end
    for _, c in ipairs(R.ROWS) do Number(c.id) end
    Number("none")
end

local function SaveSets()
    local w = R.db.watch
    w.rows, w.sets = {}, {}
    for i, c in ipairs(R.ROWS) do w.rows[i] = c.id end
    for id, list in pairs(R.SETS) do
        w.sets[id] = {}
        for j, s in ipairs(list) do w.sets[id][j] = s.id end
    end
    R:LoadSets()
end

-- Куди писати про ряд; прибраний ряд мовчить.
function R:Mode(cat) return R.CAT[cat] and self.db.watch.mode[cat] or "off" end

function R:AddRow()
    local w = self.db.watch
    if #R.ROWS >= R.MAXROWS then return end
    w.own = w.own or {}
    local n = 1
    while R.CAT["own" .. n] do n = n + 1 end
    table.insert(w.own, "own" .. n)
    self:LoadSets()
    SaveSets()
    return "own" .. n
end
function R:RemoveRow(id)
    local w = self.db.watch
    if not R.CAT[id] then return end
    for _, s in ipairs(R.SETS[id]) do table.insert(R.SETS.none, s) end
    R.SETS[id] = {}
    SaveSets()
    if R.CAT[id].own then
        for i, v in ipairs(w.own) do if v == id then table.remove(w.own, i) break end end
        w.mode[id] = nil
        if w.names then w.names[id] = nil end
    else
        w.gone = w.gone or {}
        w.gone[id] = true
    end
    self:LoadSets()
    SaveSets()
end
function R:RestoreRow(id)
    if #R.ROWS >= R.MAXROWS then return end
    self.db.watch.gone[id] = nil
    self:LoadSets()
    SaveSets()
end
-- Порожня назва повертає звичну.
function R:RenameRow(id, name)
    local w = self.db.watch
    if not R.CAT[id] then return end
    name = name:gsub("|", ""):match("^%s*(.-)%s*$")
    w.names = w.names or {}
    w.names[id] = name ~= "" and name or nil
    self:LoadSets()
    SaveSets()
end

-- at - перед котрою за рахунком іконкою (рядом) поставити.
local function Put(from, i, to, at)
    local v = table.remove(from, i)
    if from == to and at > i then at = at - 1 end
    table.insert(to, math.max(1, math.min(#to + 1, at)), v)
    SaveSets()
end
function R:MoveSpell(s, cat, at)
    for i, v in ipairs(R.SETS[s.cat]) do if v == s then Put(R.SETS[s.cat], i, R.SETS[cat], at) return end end
end
function R:MoveRow(cat, at)
    for i, c in ipairs(R.ROWS) do if c.id == cat then Put(R.ROWS, i, R.ROWS, at) return end end
end
function R:ResetSets()
    local w = self.db.watch
    for _, id in ipairs(w.own or {}) do w.mode[id] = nil end
    w.rows, w.sets, w.names, w.gone, w.own = nil, nil, nil, nil, nil
    self:LoadSets()
end

---------------------------------------------------------------------------------------------------
-- Повідомлення

local function Color(name)
    local p = R.by and R.by[name]
    local c = p and RAID_CLASS_COLORS[p.class or ""]
    return c and ("|cff%02x%02x%02x%s|r"):format(c.r * 255, c.g * 255, c.b * 255, name) or name
end

-- У рейд пише один: лідер, а коли в нього нема аддона - перший за абеткою помічник, що його має.
function R:IsSpeaker()
    local me = R.Name(UnitName("player"))
    local best
    for name, p in pairs(self.by) do
        local has = name == me or tonumber((self.users[name] or ""):match("^(%d+)") or 0) >= 2
        if has and p.online and p.rank > 0 then
            if p.rank == 2 then best = name break end
            if not best or name < best then best = name end
        end
    end
    return best == me
end

-- names - хто згаданий: у своєму чаті вони кольором класу, решта тексту біла. kind - рідний ряд заклинання.
function R:Tell(cat, text, names, kind)
    local w = self.db.watch
    local own = text
    for _, n in ipairs(names or {}) do
        local at, to = own:find(n, 1, true)
        if at then own = own:sub(1, at - 1) .. Color(n) .. own:sub(to + 1) end
    end
    self.log[#self.log + 1] = { at = date("%H:%M:%S"), text = own }
    if #self.log > 200 then table.remove(self.log, 1) end
    if self.DrawLog then self:DrawLog() end
    local mode = self:Mode(cat)
    kind = kind or cat
    if mode == "off" or (w.onlyCombat and kind ~= "food" and kind ~= "boss" and not UnitAffectingCombat("player")) then return end
    if mode == "raid" and self:IsSpeaker() then R.Say(text)
    elseif not w.onlyLead or R.CanManage() then DEFAULT_CHAT_FRAME:AddMessage(own, 1, 1, 1) end
end

---------------------------------------------------------------------------------------------------
-- Відновлення

function R:StartCD(name, s, left)
    if not s.cd then return end
    self.cd[name] = self.cd[name] or {}
    self.seen[name] = self.seen[name] or {}
    self.cd[name][s.id] = GetTime() + (left or s.cd)
    self.seen[name][s.id] = true
end

-- На Амдірі смерть рейдового боса скидає відновлення всім.
function R:BossDied(guid)
    local _, kind = IsInInstance()
    if kind ~= "raid" then return end
    local units = { "boss1", "boss2", "boss3", "boss4", "target", "focus" }
    for i = 1, GetNumRaidMembers() do units[#units + 1] = "raid" .. i .. "target" end
    for _, u in ipairs(units) do
        if UnitGUID(u) == guid then
            if UnitLevel(u) == -1 or UnitClassification(u) == "worldboss" then self.cd = {} end
            return
        end
    end
end

-- Рядки панелі: за заклинаннями, у межах заклинання - хто готовий раніше.
function R:Cooldowns()
    local out, now, w = {}, GetTime(), self.db.watch
    for _, p in ipairs(self.list or {}) do
        for _, s in ipairs(R.SPELLS) do
            if s.class == p.class and s.class and w.panel[s.id] and (not s.side or (UnitFactionGroup(p.unit) or s.side) == s.side)
                and (not s.talent or (self.seen[p.name] and self.seen[p.name][s.id]) or (UnitIsUnit(p.unit, "player") and IsSpellKnown(s.id))) then
                local left = math.max(0, (self.cd[p.name] and self.cd[p.name][s.id] or 0) - now)
                out[#out + 1] = { spell = s, name = p.name, class = p.class, left = left, state = not p.online and "off" or UnitIsDeadOrGhost(p.unit) and "dead" or nil }
            end
        end
    end
    table.sort(out, function(a, b)
        if a.spell ~= b.spell then return a.spell.order < b.spell.order end
        if a.left ~= b.left then return a.left < b.left end
        return a.name < b.name
    end)
    return out
end

function R.Clock(sec)
    sec = math.ceil(sec)
    return ("%d:%02d"):format(math.floor(sec / 60), sec % 60)
end

function R:ReportCD(row)
    R.Say(row.name .. ": " .. (GetSpellLink(row.spell.id) or row.spell.name) .. (row.state == "off" and " - не в мережі" or row.state == "dead" and " - мертвий гравець" or row.left > 0 and " - через " .. R.Clock(row.left) or " - готово"))
end

---------------------------------------------------------------------------------------------------
-- Помилки на босах

local fight -- { [ім'я] = { goo, gas, bang, most } }, поки триває бій
local stacks, bang = {}, nil

local function Stat(name, key, n, max)
    if not fight then fight = {}; R.After("fight", 3, function() R:FightCheck() end) end
    local t = fight[name] or {}
    fight[name] = t
    t[key] = max and math.max(t[key] or 0, n) or (t[key] or 0) + n
end

function R:FightCheck()
    for _, p in ipairs(self:Roster()) do
        if p.online and not p.dead and UnitAffectingCombat(p.unit) then R.After("fight", 3, function() R:FightCheck() end) return end
    end
    local names, out = {}, {}
    for name in pairs(fight or {}) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do
        local t, part = fight[name], {}
        if t.goo then part[#part + 1] = "слиз " .. t.goo end
        if t.gas then part[#part + 1] = "газ " .. t.gas end
        if t.bang then part[#part + 1] = "вибухи " .. t.bang .. " (до " .. t.most .. " ст.)" end
        out[#out + 1] = name .. " - " .. table.concat(part, ", ")
    end
    fight = nil
    if #out == 0 then return end
    local w = self.db.watch
    if self:Mode("boss") == "raid" and self:IsSpeaker() then R.SayList("Помилки за бій: ", out, "; ")
    elseif self:Mode("boss") ~= "off" and (not w.onlyLead or R.CanManage()) then DEFAULT_CHAT_FRAME:AddMessage("Помилки за бій: " .. table.concat(out, "; "), 1, 1, 1) end
    self.log[#self.log + 1] = { at = date("%H:%M:%S"), text = "Помилки за бій: " .. table.concat(out, "; ") }
    if self.DrawLog then self:DrawLog() end
end

local function BossEvent(what, sub, name, amount)
    local applied = sub == "SPELL_AURA_APPLIED"
    if what == "backlash" then
        if sub == "SPELL_DAMAGE" and bang and name ~= bang.name then bang.hit = bang.hit + 1 end
    elseif what == "goo" then
        if applied or sub == "SPELL_AURA_REFRESH" then R:Tell("boss", name .. ": в'язкий слиз", { name }); Stat(name, "goo", 1) end
    elseif what == "gas" then
        if applied then R:Tell("boss", name .. ": задушливий газ", { name }); Stat(name, "gas", 1) end
    elseif what == "bloat" then
        if applied then R:Tell("boss", "Червоний слиз біжить за " .. name, { name }) end
    elseif applied or sub == "SPELL_AURA_APPLIED_DOSE" then
        local n = applied and 1 or amount or 1
        if what == "instability" then stacks[name] = n end
        if n == LIMIT[what] then
            R:Tell("boss", name .. ": " .. n .. " ст. " .. (what == "chill" and "обмороження" or what == "prison" and "темниці тьми" or "нестабільності"), { name })
        end
    elseif what == "instability" and sub == "SPELL_AURA_REMOVED" then
        local b = { name = name, n = stacks[name] or 1, hit = 0 }
        stacks[name], bang = nil, b
        R.After("bang" .. name, 0.4, function()
            if b.hit == 0 then return end
            R:Tell("boss", name .. ": вибух на " .. b.n .. " ст., зачепило гравців: " .. b.hit, { name })
            Stat(name, "bang", 1); Stat(name, "most", b.n, true)
        end)
    end
end

---------------------------------------------------------------------------------------------------
-- Бойовий журнал. Подій тисячі за хвилину: спершу найдешевші перевірки.

local SUBS = { SPELL_CAST_SUCCESS = true, SPELL_RESURRECT = true, SPELL_CREATE = true, SPELL_AURA_APPLIED = true, SPELL_AURA_REMOVED = true, SPELL_AURA_APPLIED_DOSE = true, SPELL_AURA_REFRESH = true, SPELL_DAMAGE = true }
local last, clicks = {}, {}

local function IsTank(p)
    local role = R:Role(p.name)
    if role then return R.ROLE[role].kind == "tanks" end
    return p.class == "WARRIOR" and UnitBuff(p.unit, (GetSpellInfo(71))) ~= nil or p.class == "PALADIN" and UnitBuff(p.unit, (GetSpellInfo(25780))) ~= nil
        or p.class == "DEATHKNIGHT" and UnitBuff(p.unit, (GetSpellInfo(48263))) ~= nil or p.class == "DRUID" and UnitBuff(p.unit, (GetSpellInfo(9634))) ~= nil
end

local function Fresh(key, sec)
    local now = GetTime()
    if last[key] and now - last[key] < sec then return end
    last[key] = now
    return true
end

function R:COMBAT_LOG_EVENT_UNFILTERED(_, sub, _, src, _, dst, dstName, _, id, spell, _, _, amount)
    if sub == "UNIT_DIED" then self:BossDied(dst) return end
    if not SUBS[sub] then return end
    local s, boss = byName[spell], BOSS[spell]
    if not s and not boss then return end
    src, dstName = R.Name(src), R.Name(dstName)
    if boss then
        if dstName and self.by[dstName] and not self.by[src or ""] then BossEvent(boss, sub, dstName, amount) end
        return
    end
    local p = src and self.by[src]
    if not p then return end
    local cast = sub == "SPELL_CAST_SUCCESS" or sub == "SPELL_RESURRECT"
    if s.cd and (cast or (sub == "SPELL_AURA_APPLIED" and (src == dstName or s.aura))) and Fresh("cd" .. src .. s.id, 5) then
        self:StartCD(src, s)
        -- журнал чує лише тих, хто поруч: про своє кажемо решті самі
        if UnitIsUnit(p.unit, "player") then self:Send("CD|" .. s.id) end
    end
    if spell == FEAST and cast then
        local c = clicks[src]
        if not c or GetTime() - c.at > 10 then c = { n = 0 }; clicks[src] = c end
        c.n, c.at = c.n + 1, GetTime()
        if c.n == 4 then self:Tell(s.cat, src .. " виклацує їжу!", { src }, s.kind) end
    end
    if self.db.watch.mute[s.id] then return end
    local link = GetSpellLink(id) or "[" .. spell .. "]"
    if s.kind == "tank" then
        if src == dstName and IsTank(p) then
            if sub == "SPELL_AURA_APPLIED" and Fresh("on" .. src .. s.id, 1) then self:Tell(s.cat, src .. ": " .. link, { src }, s.kind)
            elseif sub == "SPELL_AURA_REMOVED" and Fresh("no" .. src .. s.id, 1) then self:Tell(s.cat, src .. ": " .. link .. " скінчилось", { src }, s.kind) end
        end
        return
    end
    local hit
    if s.create then hit = sub == "SPELL_CREATE" elseif s.aura then hit = sub == "SPELL_AURA_APPLIED" else hit = cast end
    if hit and Fresh(src .. s.id .. (dstName or ""), s.kind == "food" and 10 or 3) then
        local to = dstName and dstName ~= src and dstName or nil
        self:Tell(s.cat, src .. ": " .. link .. (to and " на " .. to or ""), { src, to }, s.kind)
    end
end

-- Слухаємо лише в групі й не на полях бою.
function R:WatchCheck()
    local _, kind = IsInInstance()
    local on = R.InGroup() and kind ~= "pvp" and kind ~= "arena"
    if on ~= self.watching then
        self.watching = on
        if on then self.events:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED") else self.events:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED") end
    end
    if not R.InGroup() then self.cd, self.seen, last, clicks = {}, {}, {}, {} end
    if self.DrawPanel then self:DrawPanel() end
end
