-- Raid Manager Plus: дії в рейді - групи, готовність, помічники, оголошення.
local _, R = ...
local Print, Name = R.Print, R.Name

---------------------------------------------------------------------------------------------------
-- Оголошення. Гра ріже повідомлення на 255 байтах, а кирилична літера - це два.

local MAX = 250

function R.Say(text, warn)
    if R.InRaid() then
        SendChatMessage(text, warn and R.CanManage() and "RAID_WARNING" or "RAID")
    elseif GetNumPartyMembers() > 0 then
        SendChatMessage(text, "PARTY")
    else
        Print(text)
    end
end

-- Довгий перелік - кількома повідомленнями, не розриваючи імен.
function R.SayList(head, items, sep, warn)
    local line = head
    local empty = true
    for _, item in ipairs(items) do
        local add = (empty and "" or sep) .. item
        if not empty and #line + #add > MAX then
            R.Say(line, warn)
            line, add = head, item
        end
        line = line .. add
        empty = false
    end
    R.Say(line, warn)
end

function R:ReportRoles()
    self:Roster()
    local by, none = {}, {}
    for _, p in ipairs(self.list) do
        local role = self:Role(p.name)
        if role then by[role] = by[role] or {}; table.insert(by[role], p.name) else none[#none + 1] = p.name end
    end
    local any
    for _, r in ipairs(R.ROLES) do
        if by[r.id] then table.sort(by[r.id]); R.SayList(r.many .. ": ", by[r.id], ", "); any = true end
    end
    if not any then Print("Ролі ще не відмічені.") end
    if #none > 0 then Print("Без ролі: " .. table.concat(none, ", ")) end
end

-- Магічна концентрація по колу: кожен маг вішає на наступного.
function R:ReportFocusMagic(whisper)
    local mages = {}
    for _, p in ipairs(self:Roster()) do if p.class == "MAGE" and p.online then mages[#mages + 1] = p end end
    if #mages < 2 then Print("Для кола магічної концентрації потрібно щонайменше два маги в мережі.") return end
    table.sort(mages, function(a, b) if a.group ~= b.group then return a.group < b.group end return a.name < b.name end)
    local names = {}
    for i, m in ipairs(mages) do names[i] = m.name end
    names[#names + 1] = names[1]
    R.SayList("Магічна концентрація: ", names, " > ", true)
    if whisper then
        for i, m in ipairs(mages) do
            if m.unit ~= "player" and not UnitIsUnit(m.unit, "player") then SendChatMessage("Твоя магічна концентрація - на " .. names[i + 1], "WHISPER", nil, m.name) end
        end
    end
end

---------------------------------------------------------------------------------------------------
-- Перевірка готовності. Відповіді гра показує лише лідеру й помічникам.

function R:StartReady()
    if not R.CanManage() then Print("Перевірку готовності запускає лідер або помічник.") return end
    DoReadyCheck()
end

function R:READY_CHECK(starter)
    R.Cancel("ready")
    self.ready = nil
    if not R.CanManage() then self:Changed() return end
    self.ready = {}
    for _, p in ipairs(self:Roster()) do self.ready[p.name] = p.online and "waiting" or nil end
    if Name(starter) then self.ready[Name(starter)] = "ready" end
    self:Changed()
end

function R:READY_CHECK_CONFIRM(unit, answer)
    if not self.ready then return end
    if type(unit) == "number" then unit = (R.InRaid() and "raid" or "party") .. unit end
    local name = unit and Name(UnitName(unit))
    if name and self.ready[name] == "waiting" then self.ready[name] = (answer == 1 or answer == true) and "ready" or "notready" end
    for _, p in ipairs(self:Roster()) do
        local s = GetReadyCheckStatus(p.unit)
        if s == "ready" or s == "notready" then self.ready[p.name] = s end
    end
    self:Changed()
end

function R:READY_CHECK_FINISHED()
    if not self.ready then return end
    R.After("ready", 45, function() R.ready = nil; R:Changed() end)
    self:Changed()
end

function R:ReportReady()
    if not self.ready then Print("Спершу запусти перевірку готовності.") return end
    local no, silent, off = {}, {}, {}
    for _, p in ipairs(self:Roster()) do
        local s = self.ready[p.name]
        if not p.online then off[#off + 1] = p.name elseif s == "notready" then no[#no + 1] = p.name elseif s == "waiting" then silent[#silent + 1] = p.name end
    end
    if #no + #silent + #off == 0 then R.Say("Усі готові!", true) return end
    if #no > 0 then R.SayList("Не готові: ", no, ", ") end
    if #silent > 0 then R.SayList("Не відповіли: ", silent, ", ") end
    if #off > 0 then R.SayList("Не в мережі: ", off, ", ") end
end

---------------------------------------------------------------------------------------------------
-- Групи. Спершу - план (хто в якій групі), потім по одному переміщенню: сервер не любить пачок.

-- Домівка кожної ролі, далі - куди йти, коли вдома повно. Шоста група й далі - лише коли людей понад 25.
local HOME = {
    [25] = { MT = { 1 }, OT = { 3 }, OOT = { 1, 3 }, MDD = { 1, 2 }, RDD = { 3, 4 }, HEAL = { 5 } },
    [10] = { MT = { 1 }, OT = { 1 }, OOT = { 2 }, MDD = { 1 }, RDD = { 2 }, HEAL = { 2 } },
}
local SPARE = {
    [25] = { MT = { 1, 2, 3, 4, 5 }, OT = { 3, 2, 4, 1, 5 }, OOT = { 2, 4, 1, 3, 5 }, MDD = { 2, 1, 3, 4, 5 }, RDD = { 4, 3, 2, 1, 5 }, HEAL = { 5, 4, 3, 2, 1 }, none = { 4, 3, 2, 1, 5 } },
    [10] = { MT = { 1, 2 }, OT = { 1, 2 }, OOT = { 2, 1 }, MDD = { 1, 2 }, RDD = { 2, 1 }, HEAL = { 2, 1 }, none = { 1, 2 } },
}
local TURN = { "MT", "OT", "OOT", "HEAL", "MDD", "RDD", "none" }

-- only - кого рухати (новачки); решта лишається, де стоїть.
function R:Plan(only)
    local list = self:Roster()
    local size = #list <= 10 and self.db.recruit.size == 10 and 10 or 25
    local free, target, byRole = {}, {}, {}
    for g = 1, 8 do free[g] = 5 end
    for _, p in ipairs(list) do
        if only and not only[p.name] then
            target[p.name] = p.group
            free[p.group] = free[p.group] - 1
        else
            local role = self:Role(p.name) or "none"
            byRole[role] = byRole[role] or {}
            table.insert(byRole[role], p)
        end
    end
    -- спершу ті, хто вже в цій групі: менше переміщень
    local function Fill(role, groups)
        for pass = 1, 2 do
            for _, g in ipairs(groups or {}) do
                for _, p in ipairs(byRole[role] or {}) do
                    if free[g] > 0 and not target[p.name] and (pass == 2 or p.group == g) then target[p.name] = g; free[g] = free[g] - 1 end
                end
            end
        end
    end
    for _, role in ipairs(TURN) do Fill(role, HOME[size][role]) end
    for _, role in ipairs(TURN) do Fill(role, SPARE[size][role]) end
    local more = {}
    for g = 6, math.ceil(#list / 5) do more[#more + 1] = g end
    for _, role in ipairs(TURN) do Fill(role, more) end
    return target
end

function R:StopArrange(text)
    self.arranging = nil
    R.Cancel("arrange")
    if text then Print(text) end
    self:Changed()
end

function R:Arrange(only)
    local quiet = only and true
    if self.arranging and not only then self:StopArrange("Розстановку зупинено.") return end
    local why = not R.InRaid() and "Групи є лише в рейді." or not R.CanManage() and "Групи розставляє лідер або помічник." or InCombatLockdown() and "Під час бою групи не чіпаю."
    if why then if not quiet then Print(why) end return end
    if self.arranging then
        -- ще рухаємо попередніх: додати новачків, якщо йде не повна розстановка
        if self.arranging.only then for name in pairs(only) do self.arranging.only[name] = true end; self.arranging.target = self:Plan(self.arranging.only) end
        return
    end
    local unknown = 0
    for _, p in ipairs(self:Roster()) do if not self:Role(p.name) then unknown = unknown + 1 end end
    self.arranging = { target = self:Plan(only), steps = 0, quiet = quiet, only = only }
    if unknown > 0 and not quiet then Print("Гравців без ролі: " .. unknown .. ". Займуть вільні місця.") end
    self:ArrangeStep()
end

function R:ArrangeStep()
    local job = self.arranging
    if not job then return end
    if not R.InRaid() or not R.CanManage() then self:StopArrange("Розстановку зупинено.") return end
    if InCombatLockdown() then self:StopArrange("Почався бій, розстановку зупинено.") return end
    self:Roster()
    local size, n = {}, 0
    for _, p in ipairs(self.list) do
        size[p.group] = (size[p.group] or 0) + 1
        if job.target[p.name] then n = n + 1 end
    end
    for _ in pairs(job.target) do n = n - 1 end
    if n ~= 0 or #self.list ~= self:TargetCount(job) then job.target = self:Plan(job.only) end -- хтось прийшов або вийшов

    local mover
    for _, p in ipairs(self.list) do if p.group ~= job.target[p.name] then mover = p; break end end
    if not mover then
        self:StopArrange(not (job.quiet or job.steps == 0) and "Групи розставлено." or not job.quiet and "Усі вже на своїх місцях." or nil)
        return
    end
    job.steps = job.steps + 1
    if job.steps > 80 then self:StopArrange("Не вдалося розставити групи: хтось міняє їх одночасно.") return end
    local g = job.target[mover.name]
    if (size[g] or 0) < 5 then
        SetRaidSubgroup(mover.index, g)
    else
        local other
        for _, q in ipairs(self.list) do
            if q.group == g and job.target[q.name] ~= g and (not other or job.target[q.name] == mover.group) then other = q end
        end
        if not other then self:StopArrange("Група " .. g .. " повна, розстановку зупинено.") return end
        SwapRaidSubgroup(mover.index, other.index)
    end
    R.After("arrange", 0.8, function() R:ArrangeStep() end)
    self:Changed()
end

function R:TargetCount(job) local n = 0; for _ in pairs(job.target) do n = n + 1 end return n end

function R:MoveTo(name, group, onto)
    if not R.CanManage() or not R.InRaid() then Print("Міняти групи може лідер або помічник рейду.") return end
    if InCombatLockdown() then Print("Під час бою групи не чіпаю.") return end
    self:Roster()
    local p, q = self.by[Name(name)], onto and self.by[Name(onto)]
    if not p or p == q then return end
    if q and q.group ~= p.group then SwapRaidSubgroup(p.index, q.index) return end
    if p.group == group then return end
    local size = 0
    for _, x in ipairs(self.list) do if x.group == group then size = size + 1 end end
    if size >= 5 then Print("Група " .. group .. " повна. Перетягни на гравця, щоб поміняти їх місцями.") return end
    SetRaidSubgroup(p.index, group)
end

---------------------------------------------------------------------------------------------------
-- Лідер і помічники

function R:CreateRaid()
    if R.InRaid() then Print("Рейд уже створено.") return end
    if GetNumPartyMembers() == 0 then Print("Спершу запроси в групу хоча б одного гравця.") return end
    if not IsPartyLeader() then Print("Рейд створює лідер групи.") return end
    ConvertToRaid()
end

function R:SetAssist(name, on)
    name = Name(name)
    if not R.InRaid() or not R.IsLeader() then Print("Помічників призначає лідер рейду.") return end
    if on then PromoteToAssistant(name) else DemoteAssistant(name) end
end

-- Головний танк (МТ) і головний помічник (ОТ) у самій грі. Ставить їх макрос захищеної кнопки, див. UI.lua.
-- Знімати можна лише в того, хто справді призначений: сервер на "зняти" прибирає позначку в будь-кого.
local GAME = {
    MT = { flag = "MAINTANK", on = "MAINTANKON", off = "MAINTANKOFF", back = "/maintank" },
    OT = { flag = "MAINASSIST", on = "MAINASSISTON", off = "MAINASSISTOFF", back = "/mainassist" },
}
local function Line(role, name, on)
    local g = GAME[role]
    return (_G["SLASH_" .. (on and g.on or g.off) .. "1"] or g.back .. (on and "" or "off")) .. " " .. name
end
local function Has(p, role) return GetPartyAssignment(GAME[role].flag, p.unit) end

-- Клієнт приймає одне призначення на секунду, решту мовчки губить. Тому за клік - один крок, призначення важливіше за зняття.
-- Крок для гравця p, який отримує роль role (або втрачає її)
function R:TankMacro(p, role)
    if GAME[role] and not Has(p, role) then return Line(role, p.name, true) end
    for _, id in ipairs({ "MT", "OT" }) do if id ~= role and Has(p, id) then return Line(id, p.name) end end
end
-- Наступний крок, щоб гра збіглася з відміченими ролями: макрос і напис на кнопку. Місце в грі одне: хто вже має
-- його за роллю, той і лишається. Кого призначили в грі, а ролі не дали, не чіпаємо.
function R:TankStep()
    local off, label
    for _, id in ipairs({ "MT", "OT" }) do
        local first, ok
        for _, p in ipairs(self.list or {}) do
            local role, own = self:Role(p.name)
            if role == id and own then first = first or p; if Has(p, id) then ok = true end
            elseif own and Has(p, id) and not off then off, label = Line(id, p.name), "Зняти " .. R.ROLE[id].name .. ": " .. p.name end
        end
        if first and not ok then return Line(id, first.name, true), "Зробити " .. R.ROLE[id].name .. ": " .. first.name end
    end
    return off, label
end
function R:TankHint() return InCombatLockdown() and "Під час бою гра не дає призначати танків. Натисни ще раз після бою." or "Призначати МТ і ОТ може лідер або помічник рейду." end

function R:SetAutoAssist(name, on)
    name = Name(name)
    self.db.autoAssist[name] = on and true or nil
    Print(on and name .. " отримуватиме помічника щоразу, як зайде у твій рейд." or name .. " більше не постійний помічник.")
    self:AutoAssist()
    self:Changed()
end

function R:AutoAssist()
    if not R.InRaid() or not R.IsLeader() then return end
    for _, p in ipairs(self:Roster()) do
        -- раз на гравця: якщо лідер зняв помічника руками, не сперечаємось
        if p.rank == 0 and self.db.autoAssist[p.name] and not self.assisted[p.name] then self.assisted[p.name] = true; PromoteToAssistant(p.name) end
    end
end

function R:RosterChanged()
    self:Roster()
    self.assisted = self.assisted or {}
    for name in pairs(self.assisted) do if not self.by[name] then self.assisted[name] = nil end end
    for name in pairs(self.users) do if not self.by[name] then self.users[name] = nil end end
    if self.selected and not self.by[self.selected] then self.selected = nil end
    local inGroup = R.InGroup()
    if inGroup and not self.wasInGroup then self:Send("PING|" .. R.version) end
    if not inGroup then self.ready = nil; if self.arranging then self:StopArrange() end end
    self.wasInGroup = inGroup
    self:AutoAssist()
    self:AutoConvert()
    self:WatchCheck()
    -- новачки: лідер одразу ставить їх у групу їхньої ролі, решту не чіпаємо
    local known = self.known
    self.known = {}
    self.fresh = self.fresh or {}
    for name in pairs(self.by) do self.known[name] = true; if known and not known[name] then self.fresh[name] = true end end
    if next(self.fresh) then R.After("fresh", 1.5, function() R:PlaceFresh() end) end
    self:Changed()
end

function R:PlaceFresh()
    if not next(self.fresh or {}) or InCombatLockdown() then return end -- після бою спробуємо ще раз
    local only = self.fresh
    self.fresh = {}
    if self.db.settings.autoArrange and R.InRaid() and R.IsLeader() then self:Arrange(only) end
end
function R:PLAYER_REGEN_ENABLED() self:PlaceFresh() end
