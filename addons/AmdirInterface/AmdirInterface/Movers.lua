-- Amdir Interface: кожен елемент висить на тримачі, а тримач можна перетягнути.
local _, A = ...
local C = A.C
local movers, grid = {}, nil

-- Тримач на місці за замовчуванням або там, де його лишив гравець.
function A:Mover(key, name, w, h, point, x, y)
    local m = CreateFrame("Frame", "AmdirInterfaceMover_" .. key, UIParent)
    local p = self.plan and self.plan[key]
    if p then point, x, y = p.point, p.x, p.y end
    m:SetWidth(w)
    m:SetHeight(h)
    m.key, m.name, m.default = key, name, { point, x, y }
    movers[#movers + 1] = m
    self:PlaceMover(m)
    return m
end

function A:PlaceMover(m)
    local p = self.db.pos[m.key] or m.default
    m:ClearAllPoints()
    if m.follow and not self.db.pos[m.key] then m:SetPoint(unpack(m.follow)) else m:SetPoint(p[1], UIParent, p[1], p[2], p[3]) end
    if m.OnPlace then m:OnPlace() end
end

function A:LayoutMovers() for _, m in ipairs(movers) do self:PlaceMover(m) end end

-- Зберігаємо відносно найближчого краю: інший розмір екрана нічого не зсуне.
local function Save(m)
    local x, y = m:GetCenter()
    local w, h = UIParent:GetWidth(), UIParent:GetHeight()
    local px = x < w / 3 and "LEFT" or x > w * 2 / 3 and "RIGHT" or ""
    local py = y < h / 3 and "BOTTOM" or y > h * 2 / 3 and "TOP" or ""
    local dx = px == "LEFT" and m:GetLeft() or px == "RIGHT" and m:GetRight() - w or x - w / 2
    local dy = py == "BOTTOM" and m:GetBottom() or py == "TOP" and m:GetTop() - h or y - h / 2
    local point = py .. px
    A.db.pos[m.key] = { point == "" and "CENTER" or point, math.floor(dx * 100 + 0.5) / 100, math.floor(dy * 100 + 0.5) / 100 }
    A:PlaceMover(m)
end
A.SaveMover = Save

-- Елемент можна тягти просто за нього самого, без «Рухати елементи».
function A.Grab(f, m)
    m:SetMovable(true)
    m:SetClampedToScreen(true)
    local function Drop()
        if m.pulled ~= f then return end
        m.pulled = nil
        m:StopMovingOrSizing()
        m:SetUserPlaced(false)
        Save(m)
    end
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function() if not (InCombatLockdown() and m:IsProtected()) then m.pulled = f; m:StartMoving() end end)
    f:SetScript("OnDragStop", Drop)
    if not f.amdirGrab then f.amdirGrab = true; f:HookScript("OnHide", Drop) end
end

-- Прилипання: краї й середини сусідів та екрана. Shift - без нього.
local NEAR, GAP = 8, 3
local guide = {}
local function Guide(vertical, at)
    local l = guide[vertical]
    if not l then
        l = grid:CreateTexture(nil, "OVERLAY")
        l:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.9)
        guide[vertical] = l
    end
    if not at then l:Hide() return end
    l:ClearAllPoints()
    if vertical then l:SetPoint("TOPLEFT", UIParent, "TOPLEFT", at, 0); l:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", at, 0); l:SetWidth(A.Px() * 2)
    else l:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, at); l:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, at); l:SetHeight(A.Px() * 2) end
    l:Show()
end
-- pos - початок елемента по осі, size - довжина; повертає зсув до найближчої лінії та саму лінію
local function Snap(pos, size, screen, list, margin)
    local best, line, dist = pos, nil, NEAR
    local function Try(mine, to) local d = math.abs(mine - to); if d < dist then dist, best, line = d, pos + to - mine, to end end
    Try(pos, 0); Try(pos, margin); Try(pos + size, screen); Try(pos + size, screen - margin); Try(pos + size / 2, screen / 2)
    for _, o in ipairs(list) do
        Try(pos, o[1]); Try(pos + size, o[2]); Try(pos + size / 2, (o[1] + o[2]) / 2)
        Try(pos, o[2] + GAP); Try(pos + size, o[1] - GAP)
    end
    return best, line
end
local function Drag(m)
    local k, W, H = UIParent:GetEffectiveScale(), UIParent:GetWidth(), UIParent:GetHeight()
    local w, h, cx, cy = m:GetWidth(), m:GetHeight(), GetCursorPosition()
    local dx, dy = m:GetLeft() - cx / k, m:GetBottom() - cy / k
    local others = {}
    for _, o in ipairs(movers) do
        if o ~= m and o:GetLeft() and not (o.follow and o.follow[2] == m and not A.db.pos[o.key]) then others[#others + 1] = { o:GetLeft(), o:GetRight(), o:GetBottom(), o:GetTop() } end
    end
    return function()
        local px, py = GetCursorPosition()
        local x, y = math.max(0, math.min(W - w, px / k + dx)), math.max(0, math.min(H - h, py / k + dy))
        local lx, ly
        if not A.db.nosnap and not IsShiftKeyDown() then
            local xs, ys, low = {}, {}, A.db.bars.low
            for _, o in ipairs(others) do -- лише ті, що поруч: далекі тягнули б куди не треба
                if o[3] < y + h + 60 and o[4] > y - 60 then xs[#xs + 1] = { o[1], o[2] } end
                if o[1] < x + w + 60 and o[2] > x - 60 then ys[#ys + 1] = { o[3], o[4] } end
            end
            x, lx = Snap(x, w, W, xs, low); y, ly = Snap(y, h, H, ys, low)
        end
        Guide(true, lx); Guide(false, ly)
        m:ClearAllPoints()
        m:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
    end
end

local function Overlay(m)
    local o = CreateFrame("Frame", nil, m)
    o:SetAllPoints()
    o:SetFrameStrata("DIALOG")
    A.Fill(o, "BACKGROUND", C.brass, 0.22):SetAllPoints()
    A.Edge(o, C.brass, 0.9)
    local t = A.Text(o, 12, C.text, "CENTER")
    t:SetPoint("CENTER")
    local function Label() t:SetText(m:GetWidth() < 60 and m.name:match("%d+") or m.name) end -- на вузькій панелі лише номер
    o:SetScript("OnShow", Label)
    Label()
    m:SetMovable(true)
    m:SetClampedToScreen(true)
    o:EnableMouse(true)
    o:RegisterForDrag("LeftButton")
    o:SetScript("OnDragStart", function(self) if not InCombatLockdown() then self:SetScript("OnUpdate", Drag(m)) end end)
    local function Drop(self)
        if not self:GetScript("OnUpdate") then return end
        self:SetScript("OnUpdate", nil)
        Guide(true); Guide(false)
        if not InCombatLockdown() then Save(m) end
    end
    o:SetScript("OnDragStop", Drop); o:SetScript("OnHide", Drop)
    o:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" and not InCombatLockdown() then A.db.pos[m.key] = nil; A:PlaceMover(m) end
    end)
    o:EnableMouseWheel(true)
    o:SetScript("OnMouseWheel", function(_, d)
        if InCombatLockdown() then return end
        Save(m)
        local p = A.db.pos[m.key]
        local i = IsShiftKeyDown() and 2 or 3
        p[i] = p[i] + d
        A:PlaceMover(m)
    end)
    o:SetScript("OnEnter", function(self) A.Tip(self, m.name, "Тягни мишкою. Коліщатко - на крок угору чи вниз, з Shift - убік. Правий клік повертає на місце.") end)
    o:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return o
end

local function Grid()
    grid = CreateFrame("Frame", nil, UIParent)
    grid:SetAllPoints()
    grid:SetFrameStrata("BACKGROUND")
    A.Fill(grid, "BACKGROUND", C.black, 0.45):SetAllPoints()
    local w, h, px = UIParent:GetWidth(), UIParent:GetHeight(), A.Px()
    for i = -20, 20 do
        for _, vertical in ipairs({ true, false }) do
            local at = i * 40
            if math.abs(at) < (vertical and w or h) / 2 then
                local l = A.Fill(grid, "BORDER", i == 0 and C.brass or C.text, i == 0 and 0.6 or 0.10)
                if vertical then l:SetPoint("TOP", at, 0); l:SetPoint("BOTTOM", at, 0); l:SetWidth(px)
                else l:SetPoint("LEFT", 0, at); l:SetPoint("RIGHT", 0, at); l:SetHeight(px) end
            end
        end
    end
    local bar = CreateFrame("Frame", nil, grid)
    bar:SetFrameStrata("FULLSCREEN_DIALOG")
    bar:SetWidth(560); bar:SetHeight(64)
    bar:SetPoint("TOP", 0, -120)
    A.Panel(bar, 0.97)
    local t = A.Text(bar, 13, C.text, "CENTER")
    t:SetPoint("TOP", 0, -10)
    t:SetText("Тягни мишкою: елементи липнуть один до одного. Правий клік повертає на місце.")
    local done = A.Button(bar, 168, 24, "Готово", function() A:Unlock(false) end):Kind("gold")
    done:SetPoint("BOTTOMLEFT", 16, 9)
    local stick
    stick = A.Button(bar, 168, 24, "Прилипання", function() A.db.nosnap = not A.db.nosnap or nil; stick:On(not A.db.nosnap) end, "Прилипання", "Краї й середини підганяються до сусідів. Тримай Shift, щоб рухати вільно.")
    stick:SetPoint("BOTTOM", 0, 9)
    stick:On(not A.db.nosnap)
    A.Button(bar, 168, 24, "Усе на місця", function() A.db.pos = {}; A:LayoutMovers() end):SetPoint("BOTTOMRIGHT", -16, 9)
end

function A:Unlock(on)
    if on and InCombatLockdown() then self.Print("у бою елементи не рухаються.") return end
    if on == nil then on = not self.unlocked end
    self.unlocked = on
    if on and not grid then Grid() end
    if self.aiCell then self.aiCell:SetFrameStrata(on and "FULLSCREEN" or self.aiCell:GetParent():GetFrameStrata()) end -- другий правий клік по AI завершує
    if grid then if on then grid:Show() else grid:Hide() end end
    for _, m in ipairs(movers) do
        if on then m.overlay = m.overlay or Overlay(m); m.overlay:Show() elseif m.overlay then m.overlay:Hide() end
    end
end
A:On("PLAYER_REGEN_DISABLED", function() if A.unlocked then A:Unlock(false) end end)
