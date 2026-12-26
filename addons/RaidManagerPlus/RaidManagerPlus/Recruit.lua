-- Raid Manager Plus: збір рейду - текст оголошення і відправка за розкладом.
local _, R = ...
local Print = R.Print

-- hm - чи буває героїчний режим; size - якщо розмір лише один.
R.RAIDS = {
    { name = "ЦКК", tip = "Цитадель Крижаної Корони", hm = true }, { name = "РС", tip = "Рубінове святилище", hm = true },
    { name = "ВХ", tip = "Випробування хрестоносця", hm = true }, { name = "Ульдуар", tip = "Ульдуар" },
    { name = "Накс", tip = "Наксрамас" }, { name = "ОС", tip = "Обсидіанове святилище" },
    { name = "Око вічності", tip = "Око вічності" }, { name = "СА", tip = "Склеп Аркавона" },
    { name = "Оніксія", tip = "Лігво Оніксії" }, { name = "Плато", tip = "Плато Сонячної криниці", size = 25 },
    { name = "Тижневий", tip = "Тижневий рейдовий квест" }, { name = "Інше", tip = "Напиши, куди саме, у полі \"Додати\"" },
}
R.RAID = {}
for _, r in ipairs(R.RAIDS) do R.RAID[r.name] = r end
R.INTERVALS = { 30, 60, 90, 120, 180, 300 }
local HOUR = 3600

local function Defaults(size)
    if size == 10 then return { tanks = 2, healers = 2, melee = 3, ranged = 3 } end
    return { tanks = 2, healers = 5, melee = 9, ranged = 9 }
end

function R:LoadRecruit()
    local r = self.db.recruit
    if not r.want then
        -- з версії 1: raidName = "ЦКК 25 хм", baseTanks...
        local old = r.raidName or "ЦКК 25"
        local base, size, hm = old:match("^(.-) (%d+) ?(.*)$")
        local alias = { ["Плато сонячної криниці"] = "Плато", ["Тижневий квест"] = "Тижневий" }
        base = alias[base or old] or base or old
        r.raid = R.RAID[base] and base or "Інше"
        r.size = tonumber(size) == 10 and 10 or 25
        r.heroic = hm == "хм" and true or false
        r.want = Defaults(r.size)
        r.class = { tanks = r.tankClasses or "", healers = r.healerClasses or "", melee = r.meleeClasses or "", ranged = r.rangedClasses or "" }
        for kind, key in pairs({ tanks = "baseTanks", healers = "baseHealers", melee = "baseMelee", ranged = "baseRanged" }) do
            if tonumber(r[key]) then r.want[kind] = tonumber(r[key]) end
        end
        r.text = r.additionalText or ""
        r.minus = true
        r.missing = self.db.settings.addMissingClassesToRecruit and true or false
        for _, k in ipairs({ "raidName", "tanks", "healers", "melee", "ranged", "baseTanks", "baseHealers", "baseMelee", "baseRanged", "tankClasses", "healerClasses", "meleeClasses", "rangedClasses", "additionalText", "autoMinus" }) do r[k] = nil end
    end
    local best = 60
    for _, v in ipairs(R.INTERVALS) do if v == r.interval then best = v end end
    r.interval = best
    r.channels = r.channels or { GUILD = true }
end

function R:SetRaid(name, size, heroic)
    local r, info = self.db.recruit, R.RAID[name]
    size = info.size or size
    if size ~= r.size then r.want = Defaults(size) end
    r.raid, r.size, r.heroic = name, size, (heroic and info.hm) and true or false
    self:Changed()
end

-- Кого ще бракує. Мілі й рендж взаємозамінні: зайвий мілі закриває місце ренджа.
function R:Need()
    local r, c = self.db.recruit, self:Count()
    if not r.minus then return { tanks = r.want.tanks, healers = r.want.healers, melee = r.want.melee, ranged = r.want.ranged }, c end
    local need = {}
    for _, k in ipairs(R.KINDS) do need[k] = math.max(0, r.want[k] - c[k]) end
    local extra = math.max(0, c.melee - r.want.melee) + math.max(0, c.ranged - r.want.ranged) + c.unknown
    for _, k in ipairs({ "ranged", "melee" }) do local d = math.min(extra, need[k]); need[k] = need[k] - d; extra = extra - d end
    -- не кликати більше, ніж є місць
    local over = need.tanks + need.healers + need.melee + need.ranged - math.max(0, r.size - c.total)
    for _, k in ipairs({ "ranged", "melee", "healers", "tanks" }) do
        if over > 0 then local d = math.min(over, need[k]); need[k] = need[k] - d; over = over - d end
    end
    return need, c
end

function R:RecruitMessage()
    local r = self.db.recruit
    local need, c = self:Need()
    local parts, sum = {}, 0
    for _, k in ipairs(R.KINDS) do
        if need[k] > 0 then
            local who = R.Trim(r.class[k])
            parts[#parts + 1] = (k == "tanks" and "танки" or k == "healers" and "хіли" or R.KIND_NAME[k]) .. " " .. need[k] .. (who ~= "" and " (" .. who .. ")" or "")
            sum = sum + need[k]
        end
    end
    local where = r.raid == "Інше" and "рейд" or r.raid
    local text = "Збір: " .. where .. " " .. r.size .. (r.heroic and " хм" or "") .. ". " .. (sum > 0 and "Потрібні: " .. table.concat(parts, ", ") .. "." or "Добір закрито.")
    if r.missing and sum > 0 and c.total > 1 then
        local none = {}
        for _, class in ipairs(R.CLASSES) do if not c.class[class] then none[#none + 1] = R.CLASS_NAME[class] end end
        if #none > 0 and #none <= 5 then text = text .. " Немає: " .. table.concat(none, ", ") .. "." end
    end
    if R.Trim(r.text) ~= "" then text = text .. " " .. R.Trim(r.text) end
    if R.InGroup() then text = text .. " (" .. c.total .. "/" .. r.size .. ")" end
    -- "|" у чаті - службовий знак, з ним сервер повідомлення не пропустить
    return R.Cut((text:gsub("|", "/"):gsub("[\r\n]+", " ")), 250), sum, #text > 250
end

---------------------------------------------------------------------------------------------------
-- Канали

function R:Channels()
    local t = { { key = "GUILD", label = "Гільдія", off = not IsInGuild() }, { key = "YELL", label = "Крик" } }
    for i = 1, 10 do
        local id, name = GetChannelName(i)
        if id and id > 0 and name then
            local short = name:match("^(.-) %- ") or name:match("^(.-): ") or name -- "Торгівля: Даларан": назва міста міняється
            t[#t + 1] = { key = "CHANNEL_NAME_" .. R.Lower(short), label = short, id = id }
        end
    end
    return t
end

function R:SendRecruit()
    local text, sum = self:RecruitMessage()
    if sum == 0 then return false, "Добір закрито: усі місця зайняті." end
    local to = {}
    for _, ch in ipairs(self:Channels()) do
        if self.db.recruit.channels[ch.key] and not ch.off then
            if ch.id then SendChatMessage(text, "CHANNEL", nil, ch.id) else SendChatMessage(text, ch.key) end
            to[#to + 1] = ch.label
        end
    end
    if #to == 0 then return false, "Обери хоча б один канал." end
    return true, table.concat(to, ", ")
end

function R:StartRecruit()
    local ok, info = self:SendRecruit()
    if not ok then Print(info) return end
    self.recruiting = { next = GetTime() + self.db.recruit.interval, stop = GetTime() + HOUR }
    Print("Збір запущено: " .. info .. ". Кожні " .. self.db.recruit.interval .. " с, найдовше годину.")
    self:RecruitTick()
end

function R:StopRecruit(why)
    self.recruiting = nil
    R.Cancel("recruit")
    Print(why or "Збір зупинено.")
    self:Changed()
end

function R:RecruitTick()
    local job = self.recruiting
    if not job then return end
    local now = GetTime()
    if now >= job.stop then self:StopRecruit("Збір іде вже годину, зупиняю. Запусти знову, якщо ще треба.") return end
    local _, sum = self:RecruitMessage()
    job.full = sum == 0
    if job.full then
        job.next = math.max(job.next, now + 5) -- місця зайняті: мовчимо, доки хтось не вийде
    elseif now >= job.next then
        job.next = now + self.db.recruit.interval
        local ok, info = self:SendRecruit()
        if not ok then self:StopRecruit(info) return end
    end
    if self.DrawTimer then self:DrawTimer() end
    R.After("recruit", 1, function() R:RecruitTick() end)
end

---------------------------------------------------------------------------------------------------
-- Зміна спеку: хто на що ролить

R.MS = { "Танк", "Хіл", "МДД", "РДД", "Ферал", "Інше" }

function R:AddMS(name, spec)
    name = R.Trim(name):gsub("|", "")
    if name == "" then Print("Вкажи ім'я гравця.") return end
    for _, e in ipairs(self.db.msChanges) do if R.Lower(e.name) == R.Lower(name) then e.spec = spec; self:Changed(); return true end end
    table.insert(self.db.msChanges, { name = name, spec = spec })
    self:Changed()
    return true
end

function R:ReportMS()
    local t = {}
    for _, e in ipairs(self.db.msChanges) do t[#t + 1] = (e.name or "?") .. " - " .. (e.spec or "?") end
    if #t == 0 then Print("Список порожній.") return end
    R.SayList("Ролять на інший спек: ", t, ", ")
end
