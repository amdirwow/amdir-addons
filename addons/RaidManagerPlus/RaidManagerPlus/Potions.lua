-- Raid Manager Plus: роздача зілля. Гравець відкриває обмін - аддон сам кладе набір його ролі.
local _, R = ...
local Print = R.Print

R.POTIONS = { 46377, 46376, 46379, 46378, 40211, 40212, 40093, 33448, 33447 }
local DEFAULT = {
    tanks = { [46379] = 2, [40093] = 5 }, healers = { [46376] = 2, [33448] = 5 },
    melee = { [46377] = 2, [40211] = 2 }, ranged = { [46376] = 2, [40212] = 2 },
}

function R:LoadPotions()
    local p = self.db.potions or {}
    self.db.potions = p
    p.given = p.given or {}
    p.set = p.set or {}
    for _, k in ipairs(R.KINDS) do
        if not p.set[k] then p.set[k] = {}; for id, n in pairs(DEFAULT[k]) do p.set[k][id] = n end end
    end
end

-- GetItemInfo знає предмет не завжди; на Амдірі зілля й настої лежать по сто.
local function GetItemStack(id) return select(8, GetItemInfo(id)) or 100 end

function R:SetPotion(kind, id, n)
    local set = self.db.potions.set[kind]
    set[id] = nil
    if n > 0 then
        local used = 0
        for _ in pairs(set) do used = used + 1 end
        if used >= 6 then Print("В обмін влазить лише шість видів.") else set[id] = math.min(n, GetItemStack(id)) end
    end
    self:Changed()
end

-- Скільки треба на весь рейд, без тих, хто вже отримав.
function R:PotionNeed(id)
    local n = 0
    for _, p in ipairs(self.list or {}) do
        local role = self:Role(p.name)
        if role and not self.db.potions.given[p.name] and not UnitIsUnit(p.unit, "player") then n = n + (self.db.potions.set[R.ROLE[role].kind][id] or 0) end
    end
    return n
end

function R:StartPotions()
    self.handing = true
    for _, e in ipairs({ "TRADE_SHOW", "TRADE_CLOSED", "UI_INFO_MESSAGE" }) do self.events:RegisterEvent(e) end
    Print("Роздача почалась. Хто відкриє з тобою обмін, отримає набір своєї ролі.")
    self:Changed()
end

function R:StopPotions()
    self.handing, self.trade = nil, nil
    R.Cancel("trade")
    for _, e in ipairs({ "TRADE_SHOW", "TRADE_CLOSED", "UI_INFO_MESSAGE" }) do self.events:UnregisterEvent(e) end
    Print("Роздачу закінчено.")
    self:Changed()
end

function R:TRADE_SHOW()
    self:Roster()
    local name = R.Name(UnitName("NPC"))
    if not name or not self.by[name] then return end
    if self.db.potions.given[name] then Print(name .. " уже має свій набір, нічого не кладу.") return end
    self.trade = { name = name, wait = 0 }
    self:TradeStep()
end

function R:TRADE_CLOSED()
    R.Cancel("trade")
    if self.trade and self.trade.busy then ClearCursor() end
    -- повідомлення про вдалий обмін приходить уже після закриття вікна
    R.After("traded", 1, function() R.trade = nil end)
end

function R:UI_INFO_MESSAGE(text)
    if text ~= ERR_TRADE_COMPLETE or not self.trade or not self.trade.ready then return end
    self.db.potions.given[self.trade.name] = true
    self.trade = nil
    self:Changed()
end

local function Stop(text) R.trade.busy = nil; Print(text) end

-- В обмін гра бере лише цілий стос, тож спершу відділяємо потрібну кількість у вільну комірку.
-- Кожен крок наново дивиться в сумки: сервер відповідає не одразу.
function R:TradeStep()
    local t = self.trade
    if not t then return end
    local function Again(sec) t.wait = t.wait + 1; R.After("trade", sec or 0.2, function() R:TradeStep() end) end
    if t.wait > 150 then Stop("Не вдалося зібрати набір для " .. t.name .. ", доклади руками.") return end
    local role = self:Role(t.name)
    if not role then
        if not t.asked then t.asked = true; Print("Роль " .. t.name .. " невідома. Відміть її на вкладці \"Рейд\", і набір ляже сам.") end
        t.wait = 0
        Again(0.5)
        return
    end
    t.busy = true
    if CursorHasItem() then Again() return end
    local set, slot = self.db.potions.set[R.ROLE[role].kind], 0
    for _, id in ipairs(R.POTIONS) do
        local n = set[id]
        if n then
            slot = slot + 1
            local link = GetTradePlayerItemLink(slot)
            if not link then
                local exact, big, small, free, locked, have = nil, nil, {}, nil, nil, 0
                for bag = 0, 4 do
                    local _, special = GetContainerNumFreeSlots(bag)
                    for i = 1, GetContainerNumSlots(bag) do
                        local item = GetContainerItemID(bag, i)
                        if not item then
                            if special == 0 then free = free or { bag, i } end
                        elseif item == id then
                            local _, count, lock = GetContainerItemInfo(bag, i)
                            have = have + count
                            if lock then locked = true
                            elseif count == n then exact = { bag, i }
                            elseif count > n then big = { bag, i }
                            else small[#small + 1] = { bag, i } end
                        end
                    end
                end
                if have < n then Stop("Для " .. t.name .. " бракує: " .. (GetItemInfo(id) or "предмет " .. id) .. ", треба " .. n .. ", є " .. have .. ".") return end
                if exact then
                    PickupContainerItem(exact[1], exact[2])
                    ClickTradeButton(slot)
                elseif locked then
                    -- попередній поділ ще в дорозі
                elseif big then
                    if not free then Stop("Потрібна вільна комірка в сумках, щоб розділити зілля.") return end
                    SplitContainerItem(big[1], big[2], n)
                    PickupContainerItem(free[1], free[2])
                else
                    PickupContainerItem(small[1][1], small[1][2])
                    PickupContainerItem(small[2][1], small[2][2])
                end
                Again(0.3)
                return
            end
        end
    end
    t.busy, t.ready = nil, slot > 0
    Print(slot > 0 and "Набір для " .. t.name .. " (" .. R.ROLE[role].name .. ") лежить в обміні, підтверджуй." or "Для ролі " .. R.ROLE[role].name .. " набір порожній.")
end
