-- Amdir PallyPower: кому чого бракує і кого бафати наступним.
local _, P = ...
if P.off then return end

local tried = {} -- щойно забафали, а бафа ще не видно
function P.Tried(name) tried[name] = GetTime() end

-- Скільки ще триватиме благословення; nil - його нема
function P.Left(unit, id)
    local a, b = P.NORMAL[id], P.GREATER[id]
    for i = 1, 40 do
        local name, _, _, _, _, dur, ends = UnitBuff(unit, i)
        if not name then return end
        if name == a or name == b then return ends and ends > 0 and ends - GetTime() or 9999, dur, name == b end
    end
end
function P.Here(unit) return UnitIsConnected(unit) and not UnitIsDeadOrGhost(unit) and UnitIsVisible(unit) end
function P.Near(unit, id) return P.Here(unit) and IsSpellInRange(P.NORMAL[id], unit) == 1 end

-- Огляд класу: скільки має отримати, скільком бракує, найменший час
function P.Check(class)
    local s = { total = 0, missing = 0, special = 0, least = nil }
    for _, u in ipairs(P.units[class]) do
        local id, own = P.For(P.me, class, u.name)
        u.id, u.own, u.left = id, own, nil
        if id > 0 and P.Knows(P.me, id) and UnitExists(u.unit) then
            u.left = P.Left(u.unit, id)
            u.here = P.Here(u.unit)
            u.near = P.Near(u.unit, id)
            if u.here then
                s.total = s.total + 1
                if not u.left then
                    s.missing = s.missing + 1
                    if own then s.special = s.special + 1 end
                elseif not s.least or u.left < s.least then s.least = u.left end
            end
        else u.here, u.near = false, false end
    end
    return s
end

-- Кого бафати в класі. big - великим: на весь клас, де немає окремих призначень.
-- Повертає unit, заклинання, терміновість (менше - раніше)
function P.Pick(class, big)
    local best, spell, rush
    local now = GetTime()
    local soon = P.db.refresh * 60
    local greater = big and GetItemCount(P.SYMBOL) > 0
    local away
    for _, u in ipairs(P.units[class]) do
        local id, own = P.For(P.me, class, u.name)
        if id > 0 and P.Knows(P.me, id) then
            if greater and not own and not P.Near(u.unit, id) and UnitIsConnected(u.unit) and not UnitIsDeadOrGhost(u.unit) then away = true end
            if P.Near(u.unit, id) and not (tried[u.name] and now - tried[u.name] < 2) then
                local left = P.Left(u.unit, id) or 0
                local r = left + (own and 1 or 0) -- спершу клас, потім окремі
                if left < soon and (not rush or r < rush) then
                    best, rush = u, r
                    spell = greater and not own and P.KnownSpell(P.GREATER[id]) and P.GREATER[id] or P.NORMAL[id]
                end
            end
        end
    end
    if away and P.db.wait and best and not best.own and greater then return end -- чекаємо, доки клас збереться
    if best then return best.unit, spell, rush, best.name end
end
-- Те саме по всіх класах: для однієї кнопки
function P.Next(big)
    local unit, spell, rush, name
    for class = 1, #P.CLASSES do
        local u, s, r, n = P.Pick(class, big)
        if u and (not rush or r < rush) then unit, spell, rush, name = u, s, r, n end
    end
    return unit, spell, name
end
-- Великим після касту накрито весь клас
function P.Cast(name, spell)
    for class = 1, #P.CLASSES do
        for _, u in ipairs(P.units[class]) do
            if u.name == name then
                P.Tried(name)
                for i = 1, 4 do
                    if spell == P.GREATER[i] then
                        for _, v in ipairs(P.units[class]) do if not select(2, P.For(P.me, class, v.name)) and P.Near(v.unit, i) then P.Tried(v.name) end end
                    end
                end
                return
            end
        end
    end
end
function P.SelfBuff(spell)
    if not spell then return end
    local name, _, _, _, _, _, ends = UnitBuff("player", spell)
    return name and (ends and ends > 0 and ends - GetTime() or 9999) or nil
end
function P.AuraOn(id)
    for i = 1, 40 do
        local name, _, _, _, _, _, _, by = UnitBuff("player", i)
        if not name then return end
        if name == P.AURA[id] then return true, by == "player" end
    end
end
function P.Clock(t)
    if not t or t > 7200 then return "" end
    return t >= 60 and math.ceil(t / 60) .. "хв" or math.ceil(t) .. "с"
end
