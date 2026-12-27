-- Amdir PallyPower: розмова з іншими паладинами тим самим протоколом, що й PallyPower.
local _, P = ...
if P.off then return end
local PREFIX = "PLPWR"
P.fixed = {} -- кому лідер чи помічник уже призначив: чужі самовільні зміни відкочуємо

function P.Send(msg)
    if not P.InGroup() then return end
    local _, kind = IsInInstance()
    SendAddonMessage(PREFIX, msg, kind == "pvp" and "BATTLEGROUND" or P.InRaid() and "RAID" or "PARTY")
end

-- Окремі призначення пачками. Кирилиця займає по два байти на літеру, тож рахуємо байти: понад 255 гра не відправить.
local function SendEach(name)
    local line = ""
    for class, list in pairs(P.Plan(name).each) do
        for who, id in pairs(list) do
            local s = ("%s %d %s %d"):format(name, class, who, id)
            if #line + #s > 220 then P.Send("NASSIGN " .. line); line = "" end
            line = line == "" and s or line .. "@" .. s
        end
    end
    if line ~= "" then P.Send("NASSIGN " .. line) end
end
function P.SendPlan(name)
    local p = P.Plan(name)
    local first, same = p.class[1] or 0, true
    for i = 2, P.SLOTS do if (p.class[i] or 0) ~= first then same = false end end
    if same then P.Send(("MASSIGN %s %d"):format(name, first))
    else for i = 1, P.SLOTS do P.Send(("ASSIGN %s %d %d"):format(name, i, p.class[i] or 0)) end end
    P.Send(("AASSIGN %s %d"):format(name, p.aura or 0))
    SendEach(name)
end
function P.SendSelf()
    local s = P.pals[P.me]
    if not s or not P.InGroup() then return end
    local p, t = P.Plan(P.me), {}
    for i = 1, 4 do t[i] = s.skill[i] and s.skill[i][1] .. s.skill[i][2] or "nn" end
    t[5] = "@"
    for i = 1, P.SLOTS do t[5 + i] = p.class[i] or "n" end
    P.Send("SELF " .. table.concat(t))
    t = {}
    for i = 1, 7 do t[i] = s.aura[i] and ("%x%x"):format(s.aura[i][1], s.aura[i][2]) or "nn" end
    P.Send("ASELF " .. table.concat(t) .. "@" .. (p.aura or 0))
    SendEach(P.me)
    P.Send("SYMCOUNT " .. s.symbols)
    P.Send("FREEASSIGN NO") -- вільного призначення тут нема
end
function P.Hello() P.SendSelf(); P.Send("REQ") end

local function Digit(s, i, base) return tonumber(s:sub(i, i), base or 10) end

-- Самовільне призначення в рейді не приймаємо, а лідер чи помічник ще й повертає як було
local function Allowed(sender, name)
    if P.MayAssign(sender, name) then
        if P.Officer(sender) then P.fixed[name] = true end
        return true
    end
    P.PushBack(name)
end
function P.PushBack(name)
    if P.Officer(P.me) and P.fixed[name] then P.Later("push" .. name, 1, function() if P.plan[name] then P.SendPlan(name) end end) end
end

local IN = {}
function IN.REQ()
    P.Later("self", 0.5 + math.random(), P.SendSelf) -- кілька запитів поспіль - одна відповідь
end
function IN.SELF(from, body)
    local skill, plan = body:match("^([%dn]+)@([%dn]*)$")
    if not skill then return end
    local old = P.pals[from]
    local s = { skill = {}, aura = old and old.aura or {}, symbols = old and old.symbols or 0 }
    for i = 1, 4 do
        local r, t = Digit(skill, i * 2 - 1), Digit(skill, i * 2)
        if r and t then s.skill[i] = { r, t } end
    end
    P.pals[from] = s
    local p = P.Plan(from)
    local new, differs = {}, false
    for i = 1, P.SLOTS do
        local id = Digit(plan, i) or 0
        if id < 1 or id > 4 then id = nil end
        new[i] = id
        if id ~= p.class[i] then differs = true end
    end
    if differs then
        if P.fixed[from] and P.Officer(P.me) then P.PushBack(from) else p.class = new end
    end
    if not old then P.Roster() end
end
function IN.ASELF(from, body)
    local s = P.pals[from]
    local ranks, aura = body:match("^([%xn]*)@(%d*)")
    if not s or not ranks then return end
    s.aura = {}
    for i = 1, 7 do
        local r, t = Digit(ranks, i * 2 - 1, 16), Digit(ranks, i * 2, 16)
        if r and t then s.aura[i] = { r, t } end
    end
    aura = tonumber(aura) or 0
    if aura > 7 then aura = 0 end
    if aura ~= P.Plan(from).aura then
        if P.fixed[from] and P.Officer(P.me) then P.PushBack(from) else P.Plan(from).aura = aura end
    end
end
function IN.ASSIGN(from, body)
    local name, class, id = body:match("^(%S+) (%d+) (%d+)$")
    class, id = tonumber(class), tonumber(id)
    if name and class >= 1 and class <= P.SLOTS and id <= 4 and Allowed(from, name) then P.SetClass(name, class, id, true) end
end
function IN.MASSIGN(from, body)
    local name, id = body:match("^(%S+) (%d+)$")
    id = tonumber(id)
    if name and id <= 4 and Allowed(from, name) then P.SetAll(name, id, true) end
end
function IN.NASSIGN(from, body)
    for name, class, who, id in body:gmatch("([^@ ]+) (%d+) ([^@]-) (%d+)") do
        class, id = tonumber(class), tonumber(id)
        -- окремі призначення паладин розсилає і про себе, у відповідь на запит: приймаємо, доки їх не призначив лідер
        if class >= 1 and class <= P.SLOTS and id <= 4 and (name == from and not P.fixed[name] or Allowed(from, name)) then P.SetEach(name, class, who, id, true) end
    end
end
function IN.AASSIGN(from, body)
    local name, id = body:match("^(%S+) (%d+)$")
    id = tonumber(id)
    if name and id <= 7 and Allowed(from, name) then P.SetAura(name, id, true) end
end
function IN.SYMCOUNT(from, body)
    if P.pals[from] then P.pals[from].symbols = tonumber(body:match("%d+")) or 0
    else P.Later("req", 2, function() P.Send("REQ") end) end
end
function IN.CLEAR(from)
    if not P.Officer(from) then return end
    for name in pairs(P.plan) do P.fixed[name] = true; P.Wipe(name) end
end

function P.CHAT_MSG_ADDON(prefix, msg, _, from)
    if prefix ~= PREFIX or from == P.me or not P.names[from] then return end
    local kind, body = msg:match("^(%u+) ?(.*)$")
    if kind and IN[kind] then IN[kind](from, body); P.Changed() end
end

---------------------------------------------------------------------------------------------------
-- Оголосити в чат

function P.Announce()
    if not P.InGroup() then P.Print("ти не в групі.") return end
    if not P.Officer(P.me) then P.Refuse() return end
    local to = P.InRaid() and "RAID" or "PARTY"
    SendChatMessage("Благословення:", to)
    for _, n in ipairs(P.Names()) do
        local by, order = {}, {}
        for i, class in ipairs(P.CLASSES) do
            local id = P.Plan(n).class[i]
            if id and #P.units[i] > 0 then
                if not by[id] then by[id] = {}; order[#order + 1] = id end
                table.insert(by[id], LOCALIZED_CLASS_NAMES_MALE[class])
            end
        end
        local parts = {}
        for _, id in ipairs(order) do parts[#parts + 1] = P.NORMAL[id] .. (#order > 1 and " (" .. table.concat(by[id], ", ") .. ")" or "") end
        local aura = P.Plan(n).aura or 0
        if aura > 0 then parts[#parts + 1] = P.AURA[aura] end
        local line = n .. ": " .. (#parts > 0 and "" or "нічого")
        for i, s in ipairs(parts) do -- рядок чату теж обмежений 255 байтами
            if #line + #s > 240 then SendChatMessage(line, to); line = n .. ": " .. s
            else line = line .. (i > 1 and "; " or "") .. s end
        end
        SendChatMessage(line, to)
    end
end
