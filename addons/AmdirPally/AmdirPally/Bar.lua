-- Amdir PallyPower: панель бафів. Класи, гравці під мишкою, одна кнопка на все, аура, печатка й лють.
local _, P = ...
local C = {
    ink = { 0.030, 0.036, 0.052 }, panel = { 0.055, 0.066, 0.094 }, raised = { 0.095, 0.113, 0.158 }, line = { 0.20, 0.23, 0.30 }, black = { 0, 0, 0 },
    brass = { 0.84, 0.63, 0.24 }, text = { 0.93, 0.91, 0.85 }, mute = { 0.56, 0.60, 0.68 }, green = { 0.49, 0.86, 0.42 }, red = { 0.95, 0.24, 0.18 }, blue = { 0.30, 0.62, 0.95 },
}
P.C = C
local FONT = GameFontNormal:GetFont()
function P.Fill(parent, layer, color, alpha)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    color = color or C.raised
    t:SetTexture(color[1], color[2], color[3], alpha or 1)
    return t
end
function P.Text(parent, size, color, justify, outline)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size, outline)
    fs:SetTextColor(unpack(color or C.text))
    fs:SetJustifyH(justify or "LEFT")
    fs:SetShadowColor(0, 0, 0, outline and 0 or 0.8); fs:SetShadowOffset(1, -1)
    return fs
end
function P.Edge(f, color, alpha, thick, layer)
    local e = {}
    thick = thick or 1
    for i = 1, 4 do e[i] = P.Fill(f, layer or "BORDER", color or C.line, alpha) end
    e[1]:SetPoint("TOPLEFT"); e[1]:SetPoint("TOPRIGHT"); e[1]:SetHeight(thick)
    e[2]:SetPoint("BOTTOMLEFT"); e[2]:SetPoint("BOTTOMRIGHT"); e[2]:SetHeight(thick)
    e[3]:SetPoint("TOPLEFT"); e[3]:SetPoint("BOTTOMLEFT"); e[3]:SetWidth(thick)
    e[4]:SetPoint("TOPRIGHT"); e[4]:SetPoint("BOTTOMRIGHT"); e[4]:SetWidth(thick)
    f.SetEdge = function(_, c, a) for i = 1, 4 do e[i]:SetTexture(c[1], c[2], c[3], a or 1) end end
end
function P.Tip(f, title, ...)
    GameTooltip:SetOwner(f, "ANCHOR_RIGHT")
    GameTooltip:SetText(title, 1, 1, 1, 1, true)
    for i = 1, select("#", ...) do local s = select(i, ...); if s then GameTooltip:AddLine(s, 0.75, 0.78, 0.84, true) end end
    GameTooltip:Show()
end
function P.ClassIcon(t, class)
    t:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
    local c = CLASS_ICON_TCOORDS[P.CLASSES[class]]
    t:SetTexCoord(c[1] + 0.012, c[2] - 0.012, c[3] + 0.012, c[4] - 0.012)
end
if P.off or not P.paladin then return end

local PLAYERS = 20
local bar, grip, auto, aura, seal
local cells = {}
P.cells = cells

local function Crop(t) t:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
local function Cell(name, template)
    local b = CreateFrame("Button", name, bar, template)
    b.fill = P.Fill(b, "BACKGROUND", C.ink); b.fill:SetAllPoints()
    b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetPoint("TOPLEFT", 1, -1); b.icon:SetPoint("BOTTOMRIGHT", -1, 1); Crop(b.icon)
    local top = CreateFrame("Frame", nil, b); top:SetAllPoints(); b.top = top
    P.Edge(top, C.black, 1, 1, "OVERLAY")
    b.SetEdge = function(_, ...) top:SetEdge(...) end
    b.time = P.Text(top, 10, C.text, "CENTER", "OUTLINE"); b.time:SetPoint("BOTTOM", 0, 1)
    b.count = P.Text(top, 13, C.red, "RIGHT", "OUTLINE"); b.count:SetPoint("TOPRIGHT", -1, -1)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

-- Колір рамки: червоний - бракує всім, жовтий - декому, синій - лише тим, у кого окреме
local YELLOW = { 1, 0.80, 0.20 }
local pulse = {}
local function Mark(b, color, on)
    b:SetEdge(color or C.black)
    pulse[b] = color and on and P.db.pulse and color or nil
    if not pulse[b] then b.top:SetAlpha(1) end
end

local function Column(b, class, i)
    local r = CreateFrame("Button", b:GetName() .. "P" .. i, b.pop, "SecureActionButtonTemplate")
    r:SetHeight(22)
    r:SetPoint("TOPLEFT", 1, -1 - (i - 1) * 22); r:SetPoint("RIGHT", -1, 0)
    r:RegisterForClicks("LeftButtonDown", "RightButtonDown")
    r:SetAttribute("type", "spell")
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetWidth(18); r.icon:SetHeight(18); r.icon:SetPoint("LEFT", 2, 0); Crop(r.icon)
    r.name = P.Text(r, 12); r.name:SetPoint("LEFT", 26, 0); r.name:SetPoint("RIGHT", -44, 0); r.name:SetHeight(14)
    r.time = P.Text(r, 11, C.mute, "RIGHT"); r.time:SetPoint("RIGHT", -5, 0)
    r.lit = P.Fill(r, "BACKGROUND", C.brass, 0.18); r.lit:SetAllPoints(); r.lit:Hide()
    r:SetScript("OnEnter", function() r.lit:Show() end)
    r:SetScript("OnLeave", function() r.lit:Hide() end)
    r:EnableMouseWheel(true)
    r:SetScript("OnMouseWheel", function(_, d) if r.who then P.CycleEach(P.me, class, r.who, d < 0 and 1 or -1) end end)
    r:SetScript("PostClick", function(_, key) if r.who then P.Cast(r.who, r:GetAttribute(key == "RightButton" and "spell2" or "spell1")) end end)
    return r
end

local function ClassCell(class)
    local b = Cell("AmdirPallyClass" .. class, "SecureActionButtonTemplate, SecureHandlerEnterLeaveTemplate")
    P.ClassIcon(b.icon, class)
    b.buff = b.top:CreateTexture(nil, "ARTWORK"); b.buff:SetPoint("BOTTOMRIGHT", b, -1, 1); Crop(b.buff)
    b.time:ClearAllPoints(); b.time:SetPoint("BOTTOMLEFT", 2, 1)
    b.count:ClearAllPoints(); b.count:SetPoint("TOPLEFT", 2, -1)
    b:RegisterForClicks("LeftButtonDown", "RightButtonDown")
    b:SetAttribute("type", "spell")
    local pop = CreateFrame("Frame", b:GetName() .. "List", b, "SecureHandlerBaseTemplate")
    pop:SetWidth(170); pop:SetHeight(24); pop:EnableMouse(true); pop:SetFrameStrata("DIALOG")
    P.Fill(pop, "BACKGROUND", C.ink, 0.95):SetAllPoints(); P.Edge(pop, C.line)
    pop:Hide()
    b.pop, b.rows = pop, {}
    b:SetAttribute("_onenter", [[
        for i = 1, 10 do
            local p = self:GetFrameRef("list" .. i)
            if p then p:Hide() end
        end
        if self:GetAttribute("open") then
            local p = self:GetFrameRef("mine")
            p:Show()
            p:RegisterAutoHide(0.3)
            p:AddToAutoHide(self)
        end
    ]])
    b:EnableMouseWheel(true)
    b:SetScript("OnMouseWheel", function(_, d) P.CycleClass(P.me, class, d < 0 and 1 or -1) end)
    -- кого саме бафати, вирішуємо в мить натискання; у бою лишається вибране до нього
    b:SetScript("PreClick", function() P.Aim(b, class) end)
    b:SetScript("PostClick", function(_, key)
        local right = key == "RightButton"
        if b.aimed then P.Cast(b.aimed[right and 2 or 1], b:GetAttribute(right and "spell2" or "spell1")) end
    end)
    return b
end
function P.Aim(b, class)
    if InCombatLockdown() then return end
    local u1, s1, _, n1 = P.Pick(class, true)
    local u2, s2, _, n2 = P.Pick(class, false)
    b.aimed = { n1, n2 }
    b:SetAttribute("unit1", u1); b:SetAttribute("spell1", s1)
    b:SetAttribute("unit2", u2); b:SetAttribute("spell2", s2)
end

---------------------------------------------------------------------------------------------------

function P.Keys()
    if InCombatLockdown() or not auto then return end
    ClearOverrideBindings(auto)
    if P.db.keyall then SetOverrideBindingClick(auto, false, P.db.keyall, "AmdirPallyAuto", "LeftButton") end
    if P.db.keyone then SetOverrideBindingClick(auto, false, P.db.keyone, "AmdirPallyAuto", "RightButton") end
end
local function KeyLine() return "Клавіші: великим " .. (P.db.keyall and GetBindingText(P.db.keyall, "KEY_") or "немає") .. ", звичайним " .. (P.db.keyone and GetBindingText(P.db.keyone, "KEY_") or "немає") .. "." end

function P.SetSeal(step)
    local n, at = #P.SEALS, 0
    for i, s in ipairs(P.SEALS) do if s == P.char.seal then at = i end end
    for _ = 1, n + 1 do
        at = (at + step) % (n + 1)
        if at == 0 or P.KnownSpell(P.SEALS[at]) then break end
    end
    P.char.seal = P.SEALS[at]
    P.Changed()
end

function P.BuildBar()
    bar = CreateFrame("Frame", "AmdirPallyBar", UIParent)
    bar:SetWidth(34); bar:SetHeight(34); bar:SetMovable(true); bar:SetClampedToScreen(true)
    local at = P.char.pos or { "CENTER", "CENTER", 320, 0 }
    bar:SetPoint(at[1], UIParent, at[2], at[3], at[4])

    grip = CreateFrame("Button", nil, bar)
    grip:SetPoint("TOPLEFT")
    P.Fill(grip, "BACKGROUND", C.raised):SetAllPoints(); P.Edge(grip, C.black)
    grip.dots = P.Text(grip, 10, C.brass, "CENTER"); grip.dots:SetPoint("CENTER", 0, 0); grip.dots:SetText("PP")
    grip:RegisterForClicks("AnyUp"); grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart", function() if not InCombatLockdown() then bar:StartMoving(); grip.moving = true end end)
    grip:SetScript("OnDragStop", function()
        if not grip.moving then return end
        grip.moving = nil
        bar:StopMovingOrSizing()
        local p, _, r, x, y = bar:GetPoint()
        P.char.pos = { p, r, x, y }
        P.Changed() -- список гравців має відкриватися у вільний бік
    end)
    grip:SetScript("OnClick", function() P.Toggle() end)
    grip:SetScript("OnEnter", function() grip:SetEdge(C.brass); P.Tip(grip, "Amdir PallyPower", "Клік: призначення й налаштування.", "Тягни, щоб перемістити.") end)
    grip:SetScript("OnLeave", function() grip:SetEdge(C.black); GameTooltip:Hide() end)

    auto = Cell("AmdirPallyAuto", "SecureActionButtonTemplate")
    auto.icon:SetTexture("Interface\\Icons\\Spell_Holy_SummonChampion")
    auto:RegisterForClicks("LeftButtonDown", "RightButtonDown")
    auto:SetAttribute("type", "spell")
    auto:SetScript("PreClick", function(_, key)
        if InCombatLockdown() then return end
        local unit, spell, name = P.Next(key ~= "RightButton")
        auto:SetAttribute("unit", unit); auto:SetAttribute("spell", spell)
        auto.aimed = unit and name
        if not unit then UIErrorsFrame:AddMessage("Усі поруч уже забафані", 0.5, 0.9, 0.4) end
    end)
    auto:SetScript("PostClick", function()
        if InCombatLockdown() then return end
        if auto.aimed then P.Cast(auto.aimed, auto:GetAttribute("spell")) end
        auto.aimed = nil
        auto:SetAttribute("unit", nil); auto:SetAttribute("spell", nil)
    end)
    auto:SetScript("OnEnter", function() P.Tip(auto, "Бафати наступного", "Лівий клік: великі благословення. Правий: звичайні, по одному.", "Натискай, доки число не зникне. У бою не діє.", KeyLine(), "Символів: " .. GetItemCount(P.SYMBOL)) end)

    aura = Cell("AmdirPallyAura", "SecureActionButtonTemplate")
    aura:RegisterForClicks("LeftButtonDown")
    aura:SetAttribute("type", "spell")
    aura:EnableMouseWheel(true)
    aura:SetScript("OnMouseWheel", function(_, d) P.CycleAura(P.me, d < 0 and 1 or -1) end)
    aura:SetScript("OnEnter", function() local id = P.Plan(P.me).aura; P.Tip(aura, id > 0 and P.AURA[id] or "Ауру не призначено", "Клік: увімкнути. Коліщатко: інша.") end)

    seal = Cell("AmdirPallySeal", "SecureActionButtonTemplate")
    seal.fury = seal.top:CreateTexture(nil, "ARTWORK"); seal.fury:SetPoint("BOTTOMRIGHT", seal, -1, 1); Crop(seal.fury)
    seal:RegisterForClicks("LeftButtonDown", "RightButtonDown")
    seal:SetAttribute("type", "spell")
    seal:EnableMouseWheel(true)
    seal:SetScript("OnMouseWheel", function(_, d) if IsShiftKeyDown() then P.char.fury = not P.char.fury; P.Changed() else P.SetSeal(d < 0 and 1 or -1) end end)
    seal:SetScript("OnEnter", function()
        P.Tip(seal, P.char.seal or "Печатку не вибрано", "Лівий клік: печатка. Коліщатко: інша.", "Правий клік: " .. (P.FURY or "") .. ". Shift+коліщатко: стежити за нею чи ні.")
    end)

    for class = 1, #P.CLASSES do cells[class] = ClassCell(class) end
    for class, b in ipairs(cells) do
        SecureHandlerSetFrameRef(b, "mine", b.pop)
        for i, o in ipairs(cells) do if i ~= class then SecureHandlerSetFrameRef(b, "list" .. i, o.pop) end end
    end

    local wait, beat = 0, 0
    CreateFrame("Frame"):SetScript("OnUpdate", function(_, dt)
        beat = (beat + dt * 3) % (math.pi * 2)
        for b in pairs(pulse) do b.top:SetAlpha(0.55 + 0.45 * math.cos(beat)) end
        wait = wait + dt
        if wait > 0.8 then wait = 0; if bar:IsShown() then P.Paint() end end
    end)
    P.Keys()
end

---------------------------------------------------------------------------------------------------
-- Розкласти: лише поза боєм

local shown = {}
function P.Layout()
    if not bar or InCombatLockdown() then return end
    local db = P.db
    local show = P.InRaid() or db.party and P.InGroup() or db.solo
    if not show then bar:Hide() return end
    bar:Show()
    local s = db.size
    wipe(shown)
    shown[1] = auto
    for class, b in ipairs(cells) do
        local any = false
        for _, u in ipairs(P.units[class]) do if P.For(P.me, class, u.name) > 0 then any = true break end end
        if any then shown[#shown + 1] = b else b:Hide() end
        b.pop:Hide()
        b:SetAttribute("open", any and db.popup or nil)
    end
    if db.aura then shown[#shown + 1] = aura else aura:Hide() end
    if db.seal then shown[#shown + 1] = seal else seal:Hide() end
    local cols = math.max(1, db.columns)
    local w = math.min(cols, #shown) * (s + 2) - 2
    local rows = math.ceil(#shown / cols)
    bar:SetWidth(w); bar:SetHeight(rows * (s + 2) + 14)
    grip:SetWidth(w); grip:SetHeight(14)
    for i, b in ipairs(shown) do
        b:ClearAllPoints(); b:SetWidth(s); b:SetHeight(s)
        b:SetPoint("TOPLEFT", ((i - 1) % cols) * (s + 2), -16 - math.floor((i - 1) / cols) * (s + 2))
        b:Show()
    end
    -- список відкривається туди, де більше місця: збоку від стовпчика, над чи під рядком
    local x, y = bar:GetCenter()
    local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
    local side = cols <= 2
    for class, b in ipairs(cells) do
        b.buff:SetWidth(s * 0.46); b.buff:SetHeight(s * 0.46)
        b.pop:ClearAllPoints()
        if side then
            local v = b:IsShown() and select(2, b:GetCenter()) or y or 0
            local up = v < sh / 2 and "BOTTOM" or "TOP"
            local shift = ((x or 0) > sw / 2 and "RIGHT" or "LEFT")
            b.pop:SetPoint(up .. shift, b, up .. (shift == "RIGHT" and "LEFT" or "RIGHT"))
        elseif (y or 0) < sh / 2 then b.pop:SetPoint("BOTTOMLEFT", b, "TOPLEFT") else b.pop:SetPoint("TOPLEFT", b, "BOTTOMLEFT") end
        local units = P.units[class]
        local n = math.min(#units, PLAYERS)
        b.pop:SetHeight(math.max(1, n) * 22 + 2)
        for i = 1, math.max(n, #b.rows) do
            local u, r = units[i], b.rows[i]
            if u and i <= n then
                if not r then r = Column(b, class, i); b.rows[i] = r end
                local id, own = P.For(P.me, class, u.name)
                r.who, r.unit, r.data = u.name, u.unit, u
                r:SetAttribute("unit", u.unit)
                r:SetAttribute("spell1", id > 0 and (not own and P.KnownSpell(P.GREATER[id]) and P.GREATER[id] or P.NORMAL[id]) or nil)
                r:SetAttribute("spell2", id > 0 and P.NORMAL[id] or nil)
                r:Show()
            elseif r then r.who = nil; r:Hide() end
        end
        P.Aim(b, class)
    end
    local a = P.Plan(P.me).aura or 0
    aura:SetAttribute("spell", P.AURA[a])
    aura.icon:SetTexture(P.AURA_ICON[a] or "Interface\\Icons\\INV_Misc_QuestionMark")
    seal:SetAttribute("spell1", P.char.seal); seal:SetAttribute("spell2", P.FURY)
    seal.icon:SetTexture(P.char.seal and select(3, GetSpellInfo(P.char.seal)) or "Interface\\Icons\\INV_Misc_QuestionMark")
    seal.fury:SetTexture(select(3, GetSpellInfo(25780))); seal.fury:SetWidth(s * 0.46); seal.fury:SetHeight(s * 0.46)
    P.Paint()
end

function P.Paint()
    local missing, least = 0, nil
    local fight = InCombatLockdown()
    for class, b in ipairs(cells) do
        if b:IsShown() then
            local s = P.Check(class)
            local id = P.Plan(P.me).class[class] or 0
            b.buff:SetTexture(P.ICON[id])
            missing = missing + s.missing
            if s.least and (not least or s.least < least) then least = s.least end
            b.count:SetText(s.missing > 0 and s.missing or "")
            b.time:SetText(P.Clock(s.least))
            Mark(b, s.missing > 0 and (s.missing == s.special and C.blue or s.missing == s.total and C.red or YELLOW) or nil, not fight)
            if not fight then P.Aim(b, class) end
            if b.pop:IsShown() then
                for _, r in ipairs(b.rows) do
                    local u = r.who and r.data
                    if u then
                        r.icon:SetTexture(P.ICON[u.id] or nil)
                        r.name:SetText((u.own and "* " or "") .. u.name)
                        local c = u.pet and C.mute or RAID_CLASS_COLORS[P.CLASSES[class]]
                        r.name:SetTextColor(c.r or c[1], c.g or c[2], c.b or c[3])
                        r.name:SetAlpha(u.near and 1 or 0.45)
                        if not UnitIsConnected(u.unit) then r.time:SetText("поза грою"); r.time:SetTextColor(unpack(C.mute))
                        elseif UnitIsDeadOrGhost(u.unit) then r.time:SetText("мертвий"); r.time:SetTextColor(unpack(C.mute))
                        elseif u.left then r.time:SetText(P.Clock(u.left)); r.time:SetTextColor(unpack(u.left < 120 and YELLOW or C.green))
                        else r.time:SetText(u.near and "немає" or "далеко"); r.time:SetTextColor(unpack(C.red)) end
                    end
                end
            end
        end
    end
    auto.count:SetText(missing > 0 and missing or "")
    auto.time:SetText(P.Clock(least))
    auto.icon:SetVertexColor(fight and 0.4 or 1, fight and 0.4 or 1, fight and 0.4 or 1)
    Mark(auto, missing > 0 and YELLOW or nil, not fight)
    local a = P.Plan(P.me).aura or 0
    local on, mine = P.AuraOn(a)
    Mark(aura, a > 0 and (not on and C.red or not mine and YELLOW) or nil, false)
    local st, ft = P.SelfBuff(P.char.seal), P.char.fury and P.SelfBuff(P.FURY)
    seal.time:SetText(P.Clock(st))
    if P.char.fury then seal.fury:Show() else seal.fury:Hide() end
    seal.fury:SetVertexColor(1, ft and 1 or 0.35, ft and 1 or 0.35)
    Mark(seal, (P.char.seal and not st or P.char.fury and not ft) and C.red or nil, false)
end
