-- Amdir Interface: які ефекти показувати біля цілі й фокуса. Діє і на стандартні рамки, і на наші.
local _, A = ...
local db

local MINE = { player = true, pet = true, vehicle = true }
function A.AuraWanted(kind, caster)
    local how = A.db.targetfx and A.modules.targetfx.running and A.db.targetfx[kind] or "all"
    return how == "all" or how == "mine" and caster and MINE[caster] or false
end

local PLACE = 122 -- ширина ряду стандартної рамки
-- Після того, як гра розставила іконки, прибираємо зайві й зсуваємо решту впритул.
local function Tidy(frame)
    if db.buffs == "all" and db.debuffs == "all" then return end
    if frame ~= TargetFrame and not (frame == FocusFrame and db.focus) then return end
    local unit, name = frame.unit, frame:GetName()
    if not unit or not name then return end
    local lists = {}
    for _, k in ipairs({ { "buffs", "Buff", UnitBuff, MAX_TARGET_BUFFS or 32 }, { "debuffs", "Debuff", UnitDebuff, MAX_TARGET_DEBUFFS or 16 } }) do
        local list = {}
        for i = 1, k[4] do
            local b = _G[name .. k[2] .. i]
            if not b then break end
            if b:IsShown() then
                if A.AuraWanted(k[1], (select(8, k[3](unit, b.id or i)))) then list[#list + 1] = b else b:Hide() end
            end
        end
        lists[#lists + 1] = list
    end
    if not UnitIsFriend("player", unit) then lists[1], lists[2] = lists[2], lists[1] end
    local y, rows = 32, 0
    for _, list in ipairs(lists) do
        local x, high = 0, 0
        for _, b in ipairs(list) do
            local w = b:GetWidth()
            if x > 0 and x + w > PLACE then y, x, high, rows = y - high - 3, 0, 0, rows + 1 end
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 5 + x, y)
            x, high = x + w + 3, math.max(high, w)
        end
        if x > 0 then y, rows = y - high - 6, rows + 1 end
    end
    frame.auraRows = rows
    if frame.spellbar and Target_Spellbar_AdjustPosition then Target_Spellbar_AdjustPosition(frame.spellbar) end
end

function A.RefreshTargetFx()
    for _, f in ipairs({ TargetFrame, FocusFrame }) do if f and f.unit and UnitExists(f.unit) and f:IsShown() and TargetFrame_UpdateAuras then TargetFrame_UpdateAuras(f) end end
    for _, f in ipairs(A.oUF.objects) do
        if f.kind == "target" or f.kind == "focus" then for _, d in ipairs({ f.Buffs, f.Debuffs }) do if d.ForceUpdate then d:ForceUpdate() end end end
    end
end

local LIST = { { "all", "Усі" }, { "mine", "Лише мої" }, { "none", "Не показувати" } }
A:Module("targetfx", {
    name = "Ефекти цілі", tip = "Прибирає зайві іконки бафів і дебафів біля цілі. Працює і зі стандартною рамкою, і з нашою.",
    options = {
        { key = "buffs", type = "choice", text = "Бафи цілі", list = LIST, default = "all", apply = "RefreshTargetFx" },
        { key = "debuffs", type = "choice", text = "Дебафи цілі", list = LIST, default = "all", apply = "RefreshTargetFx" },
        { key = "focus", type = "switch", text = "Так само у фокуса", default = true, apply = "RefreshTargetFx" },
    },
    Enable = function(_, d)
        db = d
        if TargetFrame_UpdateAuras then hooksecurefunc("TargetFrame_UpdateAuras", Tidy) end
        A.After("targetfx", 0, A.RefreshTargetFx) -- рамки створюються пізніше за цей модуль
    end,
})
