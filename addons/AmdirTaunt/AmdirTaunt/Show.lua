-- Amdir Taunt: сяйво на рамках рейду й дрібна сітка.
local _, T = ...
local C = T.C
local FONT = GameFontNormal:GetFont()

function T.Fill(parent, layer, color, alpha)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    color = color or C.raised
    t:SetTexture(color[1], color[2], color[3], alpha or 1)
    return t
end
function T.Text(parent, size, color, justify, outline)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size, outline)
    fs:SetTextColor(unpack(color or C.text))
    fs:SetJustifyH(justify or "LEFT")
    fs:SetShadowColor(0, 0, 0, outline and 0 or 0.8); fs:SetShadowOffset(1, -1)
    return fs
end
function T.Edge(f, color, alpha, thick, layer)
    local e = {}
    thick = thick or 1
    for i = 1, 4 do e[i] = T.Fill(f, layer or "BORDER", color or C.line, alpha) end
    e[1]:SetPoint("TOPLEFT"); e[1]:SetPoint("TOPRIGHT"); e[1]:SetHeight(thick)
    e[2]:SetPoint("BOTTOMLEFT"); e[2]:SetPoint("BOTTOMRIGHT"); e[2]:SetHeight(thick)
    e[3]:SetPoint("TOPLEFT"); e[3]:SetPoint("BOTTOMLEFT"); e[3]:SetWidth(thick)
    e[4]:SetPoint("TOPRIGHT"); e[4]:SetPoint("BOTTOMRIGHT"); e[4]:SetWidth(thick)
    f.SetEdge = function(_, c, a) for i = 1, 4 do e[i]:SetTexture(c[1], c[2], c[3], a or 1) end end
end

local function Cut(s, n)
    local i, count = 1, 0
    while i <= #s do
        count = count + 1
        if count > n then return s:sub(1, i - 1) end
        local b = s:byte(i)
        i = i + (b >= 240 and 4 or b >= 224 and 3 or b >= 192 and 2 or 1)
    end
    return s
end
local function Class(class) local c = RAID_CLASS_COLORS[class or ""]; if c then return c.r, c.g, c.b end return 0.7, 0.7, 0.7 end

-- Провокація готова? Поки ні, іконка сіра й з відліком.
local function Ready()
    if not T.main then return true, 0 end
    local start, len = GetSpellCooldown(T.main)
    if start and start > 0 and len > 1.5 then return false, start + len - GetTime() end
    return true, 0
end

---------------------------------------------------------------------------------------------------
-- Сяйво поверх чужої рамки. Сама рамка захищена, а наша накладка - ні, тож у бою вона вільна.

local glow = {}
local function Glow(f)
    local g = glow[f]
    if g then return g end
    g = CreateFrame("Frame", nil, f)
    g:SetPoint("TOPLEFT", -1, 1); g:SetPoint("BOTTOMRIGHT", 1, -1)
    g:SetFrameLevel(f:GetFrameLevel() + 12)
    T.Edge(g, C.red, 1, 3, "OVERLAY")
    g.icon = g:CreateTexture(nil, "ARTWORK")
    g.icon:SetPoint("RIGHT", -3, 0)
    g.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    g.text = T.Text(g, 11, C.text, "CENTER", "OUTLINE")
    g.text:SetPoint("CENTER", g.icon)
    g:Hide()
    glow[f] = g
    return g
end

local grid, cells
local function Blink() return 0.55 + 0.45 * math.abs(math.sin(GetTime() * 5)) end

local ding
function T.Draw()
    local ready, left = Ready()
    local on, any = T.On("frames"), nil
    local tex = T.main and GetSpellTexture(T.main) or "Interface\\Icons\\Spell_Nature_Reincarnation"
    local blink = Blink()
    for f in pairs(T.frames) do
        local u = f:GetAttribute("unit") or f.unit
        local c, h = on and u and T.cell[u], on and u and T.hit[u]
        if (c or h) and f:IsVisible() then
            local g = Glow(f)
            local loose = h or c.kind == "loose"
            g:SetEdge(h and C.red or c.kind == "swap" and C.blue or C.brass, loose and blink or 0.8)
            if c then
                local size = T.db.icon
                g.icon:SetWidth(size); g.icon:SetHeight(size)
                g.icon:SetTexture(c.stackIcon or tex)
                g.icon:SetDesaturated(not c.stackIcon and not ready)
                g.icon:SetAlpha(c.far and 0.4 or 1)
                g.text:SetText(c.stack or not ready and math.ceil(left) or "")
                g.icon:Show()
            else g.icon:Hide(); g.text:SetText("") end
            g:Show()
        elseif glow[f] then glow[f]:Hide() end
    end
    if next(T.hit) then any = true end
    if any and not ding and T.db.sound and not T.example then PlaySound("RaidWarning") end
    ding = any

    if not cells then return end
    on = T.On("grid") or T.moving
    for i, b in ipairs(cells) do
        local c = on and b.unit and T.cell[b.unit]
        if c then
            local loose = c.kind == "loose"
            b.back:SetTexture(Class(c.class))
            b.back:SetAlpha(ready and 0.85 or 0.4)
            b.name:SetText(Cut(c.victim or "", math.max(3, math.floor(T.db.size / 7))))
            b.over:SetEdge(loose and C.red or C.blue, loose and blink or 0.9)
            if c.stackIcon then b.pic:SetTexture(c.stackIcon); b.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92); b.pic:Show()
            elseif c.mark then b.pic:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. c.mark); b.pic:SetTexCoord(0, 1, 0, 1); b.pic:Show()
            else b.pic:Hide() end
            b.text:SetText(c.stack or not ready and math.ceil(left) or "")
            b:SetAlpha(c.far and 0.5 or 1)
            b.lit = true
        elseif b.lit ~= false then b:SetAlpha(T.moving and b.unit and 0.35 or 0); b.lit = false end
    end
end

---------------------------------------------------------------------------------------------------
-- Сітка: по клітинці на гравця, видно лише ті, де є кого перехоплювати.

local function Tip(b)
    local c = T.cell[b.unit or ""]
    if not c or b:GetAlpha() == 0 then return end
    GameTooltip:SetOwner(b, "ANCHOR_TOP")
    GameTooltip:AddLine(c.mob or "", 1, 0.86, 0.52)
    GameTooltip:AddDoubleLine("Б'є", c.victim or "", 0.75, 0.78, 0.84, Class(c.class))
    for _, v in ipairs(T.char.binds or {}) do if v.key and v.spell then GameTooltip:AddDoubleLine(T.KeyName(v.key), v.spell, 0.56, 0.60, 0.68, 0.93, 0.91, 0.85) end end
    GameTooltip:Show()
end

local function Cell(i)
    local b = CreateFrame("Button", "AmdirTauntCell" .. i, grid, "SecureActionButtonTemplate")
    b.amdirTaunt = true
    b.back = b:CreateTexture(nil, "BACKGROUND"); b.back:SetPoint("TOPLEFT", 1, -1); b.back:SetPoint("BOTTOMRIGHT", -1, 1)
    b.pic = b:CreateTexture(nil, "BORDER"); b.pic:SetPoint("TOP", 0, -2)
    b.over = CreateFrame("Frame", nil, b); b.over:SetAllPoints()
    T.Edge(b.over, C.red, 1, 2, "OVERLAY")
    b.name = T.Text(b.over, 9, C.text, "CENTER", "OUTLINE"); b.name:SetPoint("BOTTOM", 0, 3)
    b.text = T.Text(b.over, 12, C.text, "CENTER", "OUTLINE"); b.text:SetPoint("TOP", 0, -2)
    b:HookScript("OnEnter", Tip); b:HookScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetAlpha(0)
    return b
end

function T.Grid()
    if not grid then
        grid = CreateFrame("Frame", "AmdirTauntGrid", UIParent, "SecureHandlerStateTemplate")
        cells = {}
        T.grid = grid
        grid:SetMovable(true); grid:SetClampedToScreen(true)
        local h = CreateFrame("Frame", nil, UIParent)
        h:SetFrameStrata("DIALOG"); h:SetAllPoints(grid); h:EnableMouse(true); h:RegisterForDrag("LeftButton")
        T.Fill(h, "BACKGROUND", C.brass, 0.2):SetAllPoints(); T.Edge(h, C.brass)
        local t = T.Text(h, 11, C.text, "CENTER"); t:SetPoint("BOTTOM", h, "TOP", 0, 3); t:SetText("Перехоплення")
        h:SetScript("OnDragStart", function() if not InCombatLockdown() then grid:StartMoving(); h.drag = true end end)
        local function Drop()
            if not h.drag or InCombatLockdown() then return end
            h.drag = nil
            grid:StopMovingOrSizing(); grid:SetUserPlaced(false)
            T.db.pos = { math.floor(grid:GetLeft() + 0.5), math.floor(grid:GetTop() - UIParent:GetHeight() + 0.5) }
            T.Grid()
        end
        h:SetScript("OnDragStop", Drop); h:SetScript("OnHide", Drop)
        h:Hide()
        grid.handle = h
    end
    local on, list = T.On("grid") or T.moving, {}
    if GetNumRaidMembers() > 0 then
        for i = 1, GetNumRaidMembers() do list[i] = { "raid" .. i, select(3, GetRaidRosterInfo(i)) or 9 } end
        table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return tonumber(a[1]:sub(5)) < tonumber(b[1]:sub(5)) end)
        for i = #list + 1, 40 do list[i] = { "raid" .. i, 9 } end -- хто зайде посеред бою, матиме клітинку в кінці
    else for i = 1, 4 do list[i] = { "party" .. i, 1 } end end
    local s, cols = T.db.size, T.db.cols
    local shown = T.moving and 10 or GetNumRaidMembers() > 0 and math.min(40, math.ceil(GetNumRaidMembers() / 5) * 5) or 4
    if T.moving then shown = math.max(shown, 10) end
    for i, v in ipairs(list) do
        local b = cells[i] or Cell(i)
        cells[i] = b
        b.unit, b.lit = v[1], nil
        b:SetAttribute("unit", v[1])
        T.Teach(b, true, true)
        b:SetWidth(s); b:SetHeight(s)
        b.pic:SetWidth(s * 0.55); b.pic:SetHeight(s * 0.55)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", ((i - 1) % cols) * (s + 2), -math.floor((i - 1) / cols) * (s + 2))
        if i <= math.max(shown, GetNumRaidMembers()) then b:Show() else b:Hide() end
    end
    for i = #list + 1, #cells do cells[i]:Hide(); cells[i].unit = nil end
    grid:SetWidth(math.min(cols, shown) * (s + 2) - 2); grid:SetHeight(math.ceil(shown / cols) * (s + 2) - 2)
    grid:ClearAllPoints()
    local p = T.db.pos
    if p then grid:SetPoint("TOPLEFT", p[1], p[2]) else grid:SetPoint("CENTER", -260, -80) end
    -- поза боєм сітки нема, і мишці вона не заважає
    grid:SetFrameStrata(T.moving and "DIALOG" or "MEDIUM")
    grid.handle:SetFrameLevel(math.max(1, grid:GetFrameLevel()) + 20)
    if T.moving then RegisterStateDriver(grid, "visibility", "show"); grid.handle:Show()
    else
        RegisterStateDriver(grid, "visibility", on and "[group,combat] show; hide" or "hide")
        grid.handle:Hide()
    end
end

-- Приклад, щоб побачити вигляд без бою.
function T.Example(on)
    T.example = on and true or nil
    wipe(T.cell); wipe(T.hit)
    if on then
        local who = { { "Елуна", "PRIEST", "loose", nil, 8 }, { "Крижан", "MAGE", "loose" }, { "Борода", "WARRIOR", "swap", 4 } }
        for i, v in ipairs(who) do
            local u = T.units[i] or cells and cells[i] and cells[i].unit
            if u then
                T.cell[u] = { kind = v[3], victim = v[1], class = v[2], mob = "Приклад", mark = v[5], stack = v[4], stackIcon = v[4] and "Interface\\Icons\\Ability_Warrior_Sunder" or nil }
                if v[3] == "loose" then T.hit[u] = "loose" end
            end
        end
    end
end
