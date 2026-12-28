-- Raid Manager Plus: дані, ролі, склад рейду, обмін між гравцями з аддоном.
local _, R = ...
RaidManagerPlus = R

R.version = "2.6.0"
local PREFIX = "RRMPLUS"

-- Порядок ролей - це й порядок у групах: танки, мілі, рендж, хіли.
R.ROLES = {
    { id = "MT", name = "МТ", many = "МТ", tip = "Головний танк", icon = "Ability_Warrior_DefensiveStance", kind = "tanks" },
    { id = "OT", name = "ОТ", many = "ОТ", tip = "Другий танк", icon = "INV_Shield_06", kind = "tanks" },
    { id = "OOT", name = "ООТ", many = "ООТ", tip = "Запасний танк", icon = "Ability_Racial_BearForm", kind = "tanks" },
    { id = "MDD", name = "МДД", many = "МДД", tip = "Бійці ближнього бою", icon = "Ability_DualWield", kind = "melee" },
    { id = "RDD", name = "РДД", many = "РДД", tip = "Бійці дальнього бою", icon = "INV_Weapon_Bow_07", kind = "ranged" },
    { id = "HEAL", name = "Хіл", many = "Хіли", tip = "Цілитель", icon = "Spell_Nature_HealingTouch", kind = "healers" },
}
R.ROLE = {}
for i, r in ipairs(R.ROLES) do r.order = i; R.ROLE[r.id] = r end

R.KINDS = { "tanks", "healers", "melee", "ranged" }
R.KIND_NAME = { tanks = "Танки", healers = "Хіли", melee = "МДД", ranged = "РДД" }

R.CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
R.CLASS_NAME = {
    DRUID = "Друїд", HUNTER = "Мисливець", MAGE = "Маг", PALADIN = "Паладин", PRIEST = "Жрець",
    ROGUE = "Розбійник", SHAMAN = "Шаман", WARLOCK = "Чорнокнижник", WARRIOR = "Воїн", DEATHKNIGHT = "Лицар смерті",
}
-- Роль за гілкою талантів. Лицаря смерті й друїда-ферала за гілкою від танка не відрізнити - їх відмічають руками.
local TREE_ROLE = {
    WARRIOR = { "MDD", "MDD", "OT" }, PALADIN = { "HEAL", "OT", "MDD" }, PRIEST = { "HEAL", "HEAL", "RDD" },
    DEATHKNIGHT = { "MDD", "MDD", "MDD" }, SHAMAN = { "RDD", "MDD", "HEAL" }, DRUID = { "RDD", "MDD", "HEAL" },
}
local CLASS_ROLE = { ROGUE = "MDD", MAGE = "RDD", WARLOCK = "RDD", HUNTER = "RDD" }

---------------------------------------------------------------------------------------------------
-- Дрібниці

function R.Print(text) DEFAULT_CHAT_FRAME:AddMessage("|cffd6a13dRaid Manager:|r " .. text) end
local Print = R.Print

function R.Trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

function R.Name(name)
    if not name or name == "" then return nil end
    return tostring(name):match("^([^%-]+)") or name
end
local Name = R.Name

-- string.lower у клієнті не знає кирилиці.
local LOWER = {}
do
    local up = { "А","Б","В","Г","Ґ","Д","Е","Є","Ё","Ж","З","И","І","Ї","Й","К","Л","М","Н","О","П","Р","С","Т","У","Ф","Х","Ц","Ч","Ш","Щ","Ъ","Ы","Ь","Э","Ю","Я" }
    local lo = { "а","б","в","г","ґ","д","е","є","ё","ж","з","и","і","ї","й","к","л","м","н","о","п","р","с","т","у","ф","х","ц","ч","ш","щ","ъ","ы","ь","э","ю","я" }
    for i, u in ipairs(up) do LOWER[u] = lo[i] end
end
function R.Lower(s) return (tostring(s or ""):gsub("[\208\209\210][\128-\191]", LOWER):lower()) end

-- Обрізати до max байтів, не розриваючи літеру.
function R.Cut(s, max)
    if #s <= max then return s end
    while max > 0 do
        local b = s:byte(max + 1)
        if b < 128 or b > 191 then break end
        max = max - 1
    end
    return s:sub(1, max)
end

-- Відкладені дії: After("ключ", 2, f). Та сама дія, замовлена вдруге, просто переноситься.
local timers, clock = {}, CreateFrame("Frame")
clock:Hide()
clock:SetScript("OnUpdate", function(self)
    local now, due = GetTime(), nil
    for key, t in pairs(timers) do
        if t.at <= now then due = due or {}; due[key] = t.f end
    end
    if due then
        for key in pairs(due) do timers[key] = nil end
        for _, f in pairs(due) do f() end
    end
    if not next(timers) then self:Hide() end
end)
function R.After(key, delay, f) timers[key] = { at = GetTime() + delay, f = f }; clock:Show() end
function R.Cancel(key) timers[key] = nil end

-- Перемалювати вікно, але не частіше разу на кадр.
function R:Changed() R.After("redraw", 0, function() if R.Draw then R:Draw() end end) end

---------------------------------------------------------------------------------------------------
-- Склад групи й рейду

function R.InRaid() return GetNumRaidMembers() > 0 end
function R.InGroup() return GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0 end
function R.IsLeader()
    if R.InRaid() then return IsRaidLeader() and true or false end
    return GetNumPartyMembers() > 0 and IsPartyLeader() and true or false
end
function R.CanManage()
    return R.IsLeader() or (R.InRaid() and IsRaidOfficer() and true or false)
end

function R:Roster()
    local list, by = {}, {}
    local function Add(p)
        if not p.name then return end
        p.dead = p.online and UnitIsDeadOrGhost(p.unit) and true or false
        p.afk = p.online and UnitIsAFK(p.unit) and true or false
        list[#list + 1] = p
        by[p.name] = p
    end
    if R.InRaid() then
        for i = 1, GetNumRaidMembers() do
            local name, rank, group, level, _, class, zone, online = GetRaidRosterInfo(i)
            Add({ name = Name(name), index = i, unit = "raid" .. i, rank = rank or 0, group = group or 1, level = level, class = class, zone = zone, online = online and true or false })
        end
    else
        local leader = GetNumPartyMembers() > 0 and GetPartyLeaderIndex() or 0
        local _, class = UnitClass("player")
        Add({ name = Name(UnitName("player")), unit = "player", rank = leader == 0 and 2 or 0, group = 1, level = UnitLevel("player"), class = class, zone = GetRealZoneText(), online = true })
        for i = 1, GetNumPartyMembers() do
            local unit = "party" .. i
            local _, c = UnitClass(unit)
            Add({ name = Name(UnitName(unit)), unit = unit, rank = leader == i and 2 or 0, group = 1, level = UnitLevel(unit), class = c, zone = "", online = UnitIsConnected(unit) and true or false })
        end
    end
    self.list, self.by = list, by
    return list, by
end

function R:Player(name) if not self.by then self:Roster() end return self.by[Name(name)] end

---------------------------------------------------------------------------------------------------
-- Ролі: відмічена людиною -> визначена за талантами -> єдина можлива для класу

R.detected = {}

function R:Role(name)
    name = Name(name)
    if self.db.role[name] then return self.db.role[name], true end
    local p = self.by and self.by[name]
    return self.detected[name] or (p and CLASS_ROLE[p.class]) or nil, false
end

function R:SetRole(name, role, silent)
    name = Name(name)
    if not name or (role and not R.ROLE[role]) then return end
    local old = self.db.role[name]
    if old == role then return end
    self.db.role[name] = role
    if not silent then
        if old and not role then self:Send("ROLE|" .. name .. "|" .. old .. "|0") end
        if role then self:Send("ROLE|" .. name .. "|" .. role .. "|1") end
    end
    self:Changed()
end

function R:HasSpec(name, spec) local t = self.db.specs[Name(name)]; return t and t[spec] or false end
function R:SetSpec(name, spec, on, silent)
    name = Name(name)
    if not name or (spec ~= "HEALSPEC" and spec ~= "TANKSPEC") then return end
    local t = self.db.specs[name] or {}
    t[spec] = on and true or nil
    self.db.specs[name] = next(t) and t or nil
    if not silent then self:Send("SPEC|" .. name .. "|" .. spec .. "|" .. (on and "1" or "0")) end
    self:Changed()
end

-- Лише ті, хто зараз у рейді: пам'ять про решту гравців лишається.
function R:ClearRoles(silent)
    for _, p in ipairs(self:Roster()) do self.db.role[p.name] = nil end
    if not silent then self:Send("CLEARROLES|ALL") end
    self:Changed()
end

-- Скільки кого є: tanks, healers, melee, ranged, unknown, total.
function R:Count()
    local c = { tanks = 0, healers = 0, melee = 0, ranged = 0, unknown = 0, total = 0, class = {} }
    for _, p in ipairs(self:Roster()) do
        local role = self:Role(p.name)
        local kind = role and R.ROLE[role].kind or "unknown"
        c[kind] = c[kind] + 1
        c.total = c.total + 1
        if p.class then c.class[p.class] = (c.class[p.class] or 0) + 1 end
    end
    return c
end

local function RoleByTalents(class, inspect)
    local best, most = nil, 0
    local group = GetActiveTalentGroup(inspect)
    for tab = 1, 3 do
        local _, _, points = GetTalentTabInfo(tab, inspect, false, group)
        if (points or 0) > most then best, most = tab, points end
    end
    return best and most > 10 and TREE_ROLE[class] and TREE_ROLE[class][best] or nil
end

function R:DetectSelf()
    local _, class = UnitClass("player")
    self.detected[Name(UnitName("player"))] = RoleByTalents(class, false)
end

-- Оглянути тих, чия роль невідома. Гра дозволяє оглядати по одному й лише поруч.
function R:DetectAll()
    if self.scan then return end
    if InspectFrame and InspectFrame:IsShown() then Print("Закрий вікно огляду й натисни ще раз.") return end
    local queue, far = {}, {}
    self:DetectSelf()
    for _, p in ipairs(self:Roster()) do
        if p.online and not self:Role(p.name) and not UnitIsUnit(p.unit, "player") then
            if UnitIsVisible(p.unit) and CanInspect(p.unit) and CheckInteractDistance(p.unit, 1) then queue[#queue + 1] = p.name else far[#far + 1] = p.name end
        end
    end
    self.scan = { queue = queue, far = far, found = 0 }
    self:ScanNext()
end

function R:ScanNext()
    local s = self.scan
    if not s then return end
    s.now = table.remove(s.queue, 1)
    if not s.now then
        self.scan = nil
        R.Cancel("scan")
        if s.found == 0 and #s.far == 0 then
            Print("Усі ролі вже відомі.")
        else
            Print("Визначено ролей: " .. s.found .. "." .. (#s.far > 0 and " Задалеко: " .. table.concat(s.far, ", ") .. "." or ""))
        end
        self:Changed()
        return
    end
    self:Roster()
    local p = self.by[s.now]
    if p then NotifyInspect(p.unit) end
    R.After("scan", 1.5, function() s.far[#s.far + 1] = s.now; R:ScanNext() end)
    self:Changed()
end

function R:INSPECT_TALENT_READY()
    local s = self.scan
    local p = s and s.now and self.by[s.now]
    if not p then return end
    local role = RoleByTalents(p.class, true)
    if role then self.detected[p.name] = role; s.found = s.found + 1 end
    ClearInspectPlayer()
    R.After("scan", 0.2, function() R:ScanNext() end)
end

---------------------------------------------------------------------------------------------------
-- Обмін ролями між аддонами

function R:Send(msg)
    if not self.db.settings.sync then return end
    local channel = R.InRaid() and "RAID" or GetNumPartyMembers() > 0 and "PARTY"
    if channel then SendAddonMessage(PREFIX, msg, channel) end
end

-- Лідер віддає всі ролі тому, хто щойно зайшов.
function R:SendAll()
    local line = ""
    for _, p in ipairs(self:Roster()) do
        local role = self.db.role[p.name]
        if role then
            local part = p.name .. ":" .. role
            if #line + #part > 220 then self:Send("ROLES|" .. line); line = "" end
            line = line .. (line == "" and "" or ",") .. part
        end
    end
    if line ~= "" then self:Send("ROLES|" .. line) end
end

function R:CHAT_MSG_ADDON(prefix, msg, _, sender)
    sender = Name(sender)
    if prefix ~= PREFIX or not msg or sender == Name(UnitName("player")) or not self.db.settings.sync then return end
    self:Roster()
    local from = self.by[sender]
    if not from then return end
    local cmd, a, b, c = msg:match("^([^|]*)|?([^|]*)|?([^|]*)|?([^|]*)")
    if cmd == "PING" then
        self.users[sender] = a
        self:Send("PONG|" .. R.version)
        if R.IsLeader() then R.After("sendall", 2, function() R:SendAll() end) end
        self:Changed()
    elseif cmd == "PONG" then
        self.users[sender] = a
        self:Changed()
    elseif cmd == "CD" then
        local s = R.SPELL[tonumber(a)]
        if s then self:StartCD(sender, s) end
    elseif from.rank == 0 then
        return -- чужі ролі міняють лише лідер і помічники
    elseif cmd == "ROLE" and R.ROLE[b] then
        if c == "1" then self:SetRole(a, b, true) elseif self.db.role[Name(a)] == b then self:SetRole(a, nil, true) end
    elseif cmd == "ROLES" then
        for name, role in a:gmatch("([^:,]+):([^:,]+)") do self:SetRole(name, role, true) end
    elseif cmd == "SPEC" then
        self:SetSpec(a, b, c == "1", true)
    elseif cmd == "CLEARROLES" then
        self:ClearRoles(true)
    end
end

---------------------------------------------------------------------------------------------------
-- Запуск

local function LoadDB()
    RaidManagerPlusDB = RaidManagerPlusDB or {}
    local db = RaidManagerPlusDB
    if not db.role then
        -- з версії 1: roles[ім'я] = { MT = true }
        db.role = {}
        for name, t in pairs(db.roles or {}) do
            for _, r in ipairs(R.ROLES) do if type(t) == "table" and t[r.id] then db.role[name] = r.id; break end end
        end
        db.roles, db.autoHeal = nil, nil
        for name, t in pairs(db.specs or {}) do if type(t) ~= "table" or not next(t) then db.specs[name] = nil end end
    end
    db.specs = db.specs or {}
    db.autoAssist = db.autoAssist or {}
    db.msChanges = db.msChanges or {}
    db.recruit = db.recruit or {}
    db.settings = db.settings or {}
    local defaults = { sync = true, inviteEnabled = false, invitePhrase = "інвайт", listenGuild = true, listenWhisper = true, onlyGuild = true, autoConvertRaid = true, autoArrange = true }
    for k, v in pairs(defaults) do if db.settings[k] == nil then db.settings[k] = v end end
    R.db = db
end

R.users = {}
local events = CreateFrame("Frame")
R.events = events
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= "RaidManagerPlus" then return end
        events:UnregisterEvent("ADDON_LOADED")
        LoadDB()
        R:LoadRecruit()
        R:LoadWatch()
        R:LoadPotions()
        for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "RAID_ROSTER_UPDATE", "PARTY_MEMBERS_CHANGED", "CHAT_MSG_ADDON", "READY_CHECK", "READY_CHECK_CONFIRM", "READY_CHECK_FINISHED",
            "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_WHISPER", "INSPECT_TALENT_READY", "PLAYER_TALENT_UPDATE", "PLAYER_REGEN_ENABLED" }) do events:RegisterEvent(e) end
        return
    end
    R[event](R, ...)
end)

function R:PLAYER_ENTERING_WORLD()
    self:DetectSelf()
    if not self.greeted then
        self.greeted = true
        if self.db.settings.inviteEnabled then Print("Автоприйом увімкнено: запрошую за словом \"" .. self.db.settings.invitePhrase .. "\".") end
        self:Send("PING|" .. R.version)
    end
    self:RosterChanged()
end
function R:PLAYER_TALENT_UPDATE() self:DetectSelf(); self:Changed() end

-- Події складу приходять пачками - обробляємо раз.
function R:RAID_ROSTER_UPDATE() R.After("roster", 0.1, function() R:RosterChanged() end) end
R.PARTY_MEMBERS_CHANGED = R.RAID_ROSTER_UPDATE

SLASH_RAIDMANAGERPLUS1, SLASH_RAIDMANAGERPLUS2 = "/rrm", "/raidmanager"
SLASH_RRMSPECWINDOW1, SLASH_RRMSPECWINDOW2 = "/rrmspec", "/msnotepad"
SLASH_RRMRECRUITWINDOW1 = "/raidspam"
SlashCmdList.RRMSPECWINDOW = function() R:Open("specs") end
SlashCmdList.RRMRECRUITWINDOW = function() R:Open("recruit") end
SlashCmdList.RAIDMANAGERPLUS = function(msg)
    local cmd, sub, arg = R.Trim(msg):match("^(%S*)%s*(%S*)%s*(%S*)")
    cmd, sub = R.Lower(cmd), R.Lower(sub)
    if cmd == "" then R:Open()
    elseif cmd == "show" then R:Open("raid", true)
    elseif cmd == "raid" then R:CreateRaid()
    elseif cmd == "cd" or cmd == "кд" then R.db.watch.show = not R.db.watch.show; R:DrawPanel(); R:Changed()
    elseif cmd == "fight" or cmd == "бій" then R:Open("battle")
    elseif cmd == "pots" or cmd == "зілля" then R:Open("potions")
    elseif cmd == "ms" or cmd == "spec" then R:Open("specs")
    elseif cmd == "spam" or cmd == "recruit" or cmd == "збір" then R:Open("recruit")
    elseif cmd == "mc" or cmd == "мк" then R:ReportFocusMagic(false)
    elseif cmd == "ready" then R:StartReady()
    elseif cmd == "resetroles" then R:ClearRoles()
    elseif cmd == "groups" or cmd == "групи" then R:Arrange()
    elseif cmd == "ion" or cmd == "ioff" then R:SetInvite(cmd == "ion")
    elseif cmd == "assist" and sub == "add" and arg ~= "" then R:SetAutoAssist(arg, true)
    elseif cmd == "assist" and sub == "del" and arg ~= "" then R:SetAutoAssist(arg, false)
    elseif cmd == "assist" then
        local t = {}
        for name in pairs(R.db.autoAssist) do t[#t + 1] = name end
        table.sort(t)
        Print(#t > 0 and "Помічники: " .. table.concat(t, ", ") or "Список помічників порожній. Додати: /rrm assist add Ім'я")
    else
        Print("/rrm - вікно, /rrm raid - створити рейд, /rrm groups - розставити групи, /rrm ready - перевірка готовності, /rrm mc - магічна концентрація")
        Print("/rrm spam - збір рейду, /rrm ms - зміна спеку, /rrm ion | ioff - автоприйом, /rrm assist add | del Ім'я - помічники, /rrm resetroles - скинути ролі")
        Print("/rrm cd - панель відновлень, /rrm fight - що писати в чат, /rrm pots - роздача зілля")
    end
end
