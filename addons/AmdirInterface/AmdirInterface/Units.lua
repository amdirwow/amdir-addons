-- Amdir Interface: рамки гравця, цілі, фокуса, боса, групи й рейду (на oUF).
local _, A = ...
local oUF, C = A.oUF, A.C
local db

---------------------------------------------------------------------------------------------------
-- Кольори: спокійніші за стандартні, щоб білий текст читався на будь-якому

local colors = setmetatable({
    power = setmetatable({
        MANA = { 0.25, 0.48, 0.85 }, RAGE = { 0.80, 0.24, 0.22 }, FOCUS = { 0.85, 0.52, 0.28 }, ENERGY = { 0.88, 0.78, 0.32 }, RUNIC_POWER = { 0.20, 0.70, 0.86 },
    }, { __index = oUF.colors.power }),
    runes = { { 0.80, 0.20, 0.22 }, { 0.35, 0.72, 0.28 }, { 0.26, 0.62, 0.88 }, { 0.65, 0.35, 0.85 } },
    reaction = {}, class = {},
    disconnected = { 0.35, 0.36, 0.40 }, tapped = { 0.45, 0.46, 0.50 },
}, { __index = oUF.colors })
colors.power[0], colors.power[1], colors.power[2], colors.power[3], colors.power[6] = colors.power.MANA, colors.power.RAGE, colors.power.FOCUS, colors.power.ENERGY, colors.power.RUNIC_POWER
for i = 1, 8 do colors.reaction[i] = i < 4 and { 0.78, 0.25, 0.22 } or i == 4 and { 0.85, 0.70, 0.28 } or { 0.33, 0.66, 0.32 } end
for class, c in pairs(RAID_CLASS_COLORS) do local k = class == "PRIEST" and 0.68 or (class == "ROGUE" or class == "DRUID") and 0.80 or 0.86; colors.class[class] = { c.r * k, c.g * k, c.b * k } end
A.unitColors = colors

function A.UnitColor(unit)
    if not UnitIsConnected(unit) and UnitIsPlayer(unit) then return unpack(colors.disconnected) end
    if UnitIsPlayer(unit) then local _, class = UnitClass(unit); if colors.class[class] then return unpack(colors.class[class]) end end
    if UnitIsTapped(unit) and not UnitIsTappedByPlayer(unit) and not UnitPlayerControlled(unit) then return unpack(colors.tapped) end
    return unpack(colors.reaction[UnitReaction(unit, "player") or 5])
end

---------------------------------------------------------------------------------------------------
-- Написи

local T, E = oUF.Tags.Methods, oUF.Tags.Events
local function State(u) return not UnitIsConnected(u) and "офлайн" or UnitIsGhost(u) and "дух" or UnitIsDead(u) and "смерть" or nil end
-- Здоров'я гравця й решти показуємо кожне по-своєму.
local function Health(u, how)
    local s = State(u)
    if s then return "|cff8f99ad" .. s .. "|r" end
    local v, m = UnitHealth(u), UnitHealthMax(u)
    if how == "none" or m == 0 then return "" end
    if how == "num" then return A.Short(v) end
    -- живому не пишемо 0%, пораненому 100%
    local p = v == m and 100 or math.max(1, math.min(99, math.floor(v / m * 100 + 0.5)))
    if how == "pct" then return p .. "%" end
    if how == "max" then return A.Short(v) .. " / " .. A.Short(m) end
    return A.Short(v) .. "  |cffe0b04a" .. p .. "%|r"
end
T["ai:hp"] = function(u) return Health(u, db.hpother) end
T["ai:hpself"] = function(u) return Health(u, db.hpself) end
E["ai:hp"] = "UNIT_HEALTH UNIT_MAXHEALTH UNIT_CONNECTION PLAYER_FLAGS_CHANGED"
E["ai:hpself"] = E["ai:hp"]
T["ai:pct"] = function(u)
    local m = UnitHealthMax(u)
    return State(u) and "|cff8f99ad" .. State(u) .. "|r" or m > 0 and math.floor(UnitHealth(u) / m * 100 + 0.5) .. "%" or ""
end
E["ai:pct"] = E["ai:hp"]
T["ai:lack"] = function(u)
    local s = State(u)
    if s then return "|cff8f99ad" .. s .. "|r" end
    local v = UnitHealthMax(u) - UnitHealth(u)
    return v > 0 and "|cffe8b0a0-" .. A.Short(v) .. "|r" or ""
end
E["ai:lack"] = E["ai:hp"]
T["ai:raid"] = function(u)
    local v, m = UnitHealth(u), math.max(1, UnitHealthMax(u))
    local r, g, b = A.RaidColor(u)
    return A.RaidLabel(UnitName(u), State(u) and 0 or v / m, m - v, r, g, b, State(u))
end
E["ai:raid"] = E["ai:hp"] .. " UNIT_NAME_UPDATE"
T["ai:mp"] = function(u)
    local v = UnitPower(u)
    return v > 0 and not UnitIsDeadOrGhost(u) and A.Short(v) or ""
end
E["ai:mp"] = "UNIT_MANA UNIT_RAGE UNIT_FOCUS UNIT_ENERGY UNIT_RUNIC_POWER UNIT_MAXMANA UNIT_DISPLAYPOWER UNIT_HEALTH"
T["ai:level"] = function(u)
    local l, c = UnitLevel(u), UnitClassification(u)
    if l == UnitLevel("player") and c == "normal" then return "" end
    local q = l > 0 and GetQuestDifficultyColor(l) or { r = 1, g = 0.3, b = 0.25 }
    return A.Hex(q.r, q.g, q.b) .. (l > 0 and l or "??") .. (c == "rare" and "р" or c == "rareelite" and "р+" or (c == "elite" or c == "worldboss") and "+" or "") .. "|r "
end
E["ai:level"] = "UNIT_LEVEL PLAYER_LEVEL_UP UNIT_CLASSIFICATION_CHANGED"
for tag, n in pairs({ long = 22, mid = 13, short = 9 }) do
    T["ai:" .. tag] = function(u) return A.Cut(UnitName(u), n) end
    E["ai:" .. tag] = "UNIT_NAME_UPDATE"
end

---------------------------------------------------------------------------------------------------
-- Деталі рамок

-- Смуга наздоганяє значення, а не стрибає.
local gliding, glider = {}, CreateFrame("Frame")
glider:SetScript("OnUpdate", function(_, dt)
    for bar, to in pairs(gliding) do
        local now = bar:GetValue()
        local step = now + (to - now) * math.min(1, dt * 11)
        local _, max = bar:GetMinMaxValues()
        if math.abs(to - step) <= max * 0.002 then step = to; gliding[bar] = nil end
        bar:Jump(step)
    end
end)
local function Glide(bar)
    bar.Jump = bar.SetValue
    bar.SetValue = function(self, v)
        local _, max = self:GetMinMaxValues()
        if not self:IsVisible() or max ~= self.lastMax or self.owner.guid ~= UnitGUID(self.owner.unit or "") then
            self.lastMax, gliding[self] = max, nil
            self:Jump(v)
            self.newUnit = true
        else
            gliding[self] = v
        end
    end
end

local function SkinAura(row, b)
    b.cd.amdirKind = row.kind
    A.Crop(b.icon)
    b.icon:SetDrawLayer("ARTWORK")
    A.Fill(b, "BACKGROUND", C.black):SetAllPoints()
    A.Edge(b, C.black, 1, 1, "OVERLAY")
    b.overlay:SetTexture(nil)
    b.overlay.Show = A.Dummy
    b.count:GetParent():SetFrameLevel(b.cd:GetFrameLevel() + 4) -- поверх часу
    b.count:SetFont(A.TEXT, math.max(11, math.floor(row.size * 0.5)), "OUTLINE")
    b.count:SetPoint("BOTTOMRIGHT", 2, -2)
    b.cd:SetReverse(true)
end
local function PaintAura(_, unit, b, _, _, _, _, kind)
    if b.isDebuff then
        local c = DebuffTypeColor[kind or "none"] or DebuffTypeColor.none
        b:SetEdge(c.r, c.g, c.b)
        -- чужі дебафи на ворогові приглушено: своє видно одразу
        local other = not b.isPlayer and UnitCanAttack("player", unit)
        b.icon:SetDesaturated(other)
        b.icon:SetAlpha(other and 0.55 or 1)
    else b:SetEdge(C.black) end
end
local function AuraRow(self, size, n, w)
    local f = CreateFrame("Frame", nil, self)
    f.size, f.spacing, f.num, f.kind = size, 3, n, "debuffs"
    f:SetWidth(w); f:SetHeight(size)
    f.PostCreateIcon, f.PostUpdateIcon = SkinAura, PaintAura
    return f
end

local function CastColor(bar)
    if bar.notInterruptible then bar:SetStatusBarColor(0.45, 0.47, 0.54) else bar:SetStatusBarColor(C.brass[1], C.brass[2], C.brass[3]) end
end
local function Castbar(self, w, h, icon)
    local holder = CreateFrame("Frame", nil, self)
    holder:SetWidth(w); holder:SetHeight(h)
    local bar = A.StatusBar(holder)
    bar:SetPoint("TOPLEFT", icon and h + 3 or 0, 0)
    bar:SetPoint("BOTTOMRIGHT")
    A.Edge(bar, C.black, 1, 1)
    A.Shadow(bar)
    if icon then
        local f = CreateFrame("Frame", nil, bar)
        f:SetWidth(h); f:SetHeight(h)
        f:SetPoint("RIGHT", bar, "LEFT", -3, 0)
        bar.Icon = f:CreateTexture(nil, "ARTWORK")
        bar.Icon:SetAllPoints()
        A.Crop(bar.Icon)
        A.Edge(f, C.black, 1, 1)
        A.Shadow(f)
    end
    bar.Time = A.Text(bar, 11, C.text, "RIGHT")
    bar.Time:SetPoint("RIGHT", -5, 0)
    bar.Text = A.Text(bar, 11, C.text)
    bar.Text:SetPoint("LEFT", 5, 0)
    bar.Text:SetPoint("RIGHT", bar.Time, "LEFT", -6, 0)
    bar.Text:SetHeight(13)
    bar.Spark = bar:CreateTexture(nil, "OVERLAY")
    bar.Spark:SetTexture(1, 1, 1, 0.75)
    bar.Spark:SetWidth(2)
    bar.Spark:SetPoint("TOP", bar:GetStatusBarTexture(), "TOPRIGHT")
    bar.Spark:SetPoint("BOTTOM", bar:GetStatusBarTexture(), "BOTTOMRIGHT")
    bar.timeToHold = 0.6
    -- скільки лишилось, а не скільки минуло
    bar.CustomTimeText = function(b, d) b.Time:SetText((("%.1f"):format(b.casting and b.max - d or d):gsub("%.", ","))) end
    bar.CustomDelayText = bar.CustomTimeText
    bar.PostCastStart, bar.PostCastInterruptible = CastColor, CastColor
    bar.PostCastFail = function(b) b:SetStatusBarColor(0.72, 0.22, 0.20) end
    self.Castbar = bar
    bar.holder = holder
    return holder
end

local function Pips(self, n, w, h)
    local list = CreateFrame("Frame", nil, self)
    list:SetAllPoints()
    for i = 1, n do
        local b = A.StatusBar(list)
        b:SetHeight(h)
        A.Edge(b, C.black, 1, 1)
        list[i] = b
    end
    self.FitPips = function(width)
        local each = (width - (n - 1) * 3) / n
        for i, b in ipairs(list) do b:SetWidth(each); b:ClearAllPoints(); b:SetPoint("BOTTOMLEFT", self, "TOPLEFT", (i - 1) * (each + 3), 4) end
    end
    self.FitPips(w)
    return list
end

-- Тотеми шамана: скільки ще стоять.
local function Totems(self, w)
    local list = Pips(self, 4, w, 5)
    local tint = { { 0.85, 0.36, 0.20 }, { 0.62, 0.48, 0.26 }, { 0.28, 0.55, 0.88 }, { 0.70, 0.76, 0.90 } }
    for i, b in ipairs(list) do
        b:SetStatusBarColor(unpack(tint[i]))
        b:EnableMouse(true)
        b:SetScript("OnEnter", function(f) if f.name then A.Tip(f, f.name) end end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    local wait, f = 0, CreateFrame("Frame", nil, self)
    f:SetScript("OnUpdate", function(_, dt)
        wait = wait + dt
        if wait < 0.2 then return end
        wait = 0
        for i, b in ipairs(list) do
            local have, name, start, duration = GetTotemInfo(i)
            if have and duration > 0 then b.name = name; b:SetMinMaxValues(0, duration); b:SetValue(start + duration - GetTime()); b:SetAlpha(1)
            else b.name = nil; b:SetMinMaxValues(0, 1); b:SetValue(0); b:SetAlpha(0.35) end
        end
    end)
end

---------------------------------------------------------------------------------------------------
-- Одна рамка

local SIZE = { -- ширина, висота, смуга ресурсу
    player = { 230, 44, 7 }, target = { 230, 44, 7 }, targettarget = { 126, 28, 4 }, pet = { 110, 26, 4 }, focus = { 170, 36, 5 }, focustarget = { 100, 26, 0 },
    boss = { 180, 38, 5 }, party = { 170, 40, 5 }, raid = { 68, 34, 3 },
}

local function PaintHealth(h, unit)
    if h.owner.kind == "raid" then A.RaidPaint(h, A.RaidColor(unit)) return end
    local r, g, b = A.UnitColor(unit)
    if db.dark then
        h:SetStatusBarColor(0.13, 0.15, 0.20)
        h.back:SetTexture(r * 0.55, g * 0.55, b * 0.55, 0.9)
    else
        h:SetStatusBarColor(r, g, b)
        h.back:SetTexture(r * 0.18, g * 0.18, b * 0.18, 0.95)
    end
end

local function Size(kind)
    local w, h, ph = unpack(SIZE[kind])
    if kind == "raid" then w, h = A.db.raid.w, A.db.raid.h; if not A.db.raid.mana then ph = 0 end end
    if kind == "player" or kind == "target" then w, h = db.width, db.height; if h < 36 then ph = 5 end
    elseif kind == "targettarget" or kind == "pet" or kind == "focus" or kind == "focustarget" or kind == "boss" then
        local k = db.small / 100
        w, h = math.floor(w * k + 0.5), math.floor(h * k + 0.5)
    end
    return w, h, ph
end

-- Новий розмір уже створеної рамки, без перезавантаження.
local function Fit(self)
    local w, h = Size(self.kind)
    if self.fitW == w and self.fitH == h then return end
    self.fitW, self.fitH = w, h
    self:SetAttribute("initial-width", w); self:SetAttribute("initial-height", h)
    self:SetWidth(w); self:SetHeight(h)
    if self.box then self.box:SetWidth(h); self.box:SetHeight(h) end
    if self.FitPips then self.FitPips(w) end
    if self.kind == "target" or self.kind == "player" then
        for _, d in ipairs({ self.Debuffs, self.Buffs }) do d:SetWidth(w); d.anchoredIcons = 0; if d.ForceUpdate then d:ForceUpdate() end end
        self.Stack()
    end
    if self.Castbar and self.kind ~= "player" then self.Castbar.holder:SetWidth(w) end
end
function A.FitUnits(raid)
    for _, f in ipairs(oUF.objects) do if f.kind and (f.kind == "raid") == raid then Fit(f) end end
end

local function Style(self, unit)
    local kind = (unit or "raid"):match("^boss") and "boss" or unit or "raid"
    if not SIZE[kind] then kind = "raid" end
    local w, h, ph = Size(kind)
    self.fitW, self.fitH = w, h
    local big, small = kind == "player" or kind == "target", kind == "raid"
    self.kind, self.colors = kind, colors
    self:SetAttribute("initial-width", w)
    self:SetAttribute("initial-height", h)
    self:SetWidth(w); self:SetHeight(h)
    self:RegisterForClicks("AnyUp")
    -- Shift+клік бере у фокус (працює і в бою), на самому фокусі - знімає
    if kind == "focus" then self:SetAttribute("shift-type1", "macro"); self:SetAttribute("shift-macrotext1", SLASH_CLEARFOCUS1 or "/clearfocus")
    else self:SetAttribute("shift-type1", "focus") end
    self:SetScript("OnEnter", function(f) UnitFrame_OnEnter(f); f.glow:Show() end)
    self:SetScript("OnLeave", function(f) UnitFrame_OnLeave(f); f.glow:Hide() end)

    local base = CreateFrame("Frame", nil, self)
    base:SetAllPoints()
    base:SetFrameLevel(math.max(0, self:GetFrameLevel()))
    if small then A.RaidBox(base)
    else
        A.Fill(base, "BACKGROUND", C.black, 0.95):SetAllPoints()
        A.Edge(base, C.black, 1, 1)
        A.Shadow(base, 6)
    end

    local hp = A.StatusBar(self)
    hp:SetPoint("TOPLEFT")
    hp:SetPoint("BOTTOMRIGHT", 0, ph > 0 and ph + 1 or 0)
    hp.owner, hp.frequentUpdates, hp.PostUpdate = self, big, PaintHealth
    self.Health = hp

    local mini = kind == "targettarget" and db.tot
    local portrait = big and db.portrait ~= "none" or mini
    if portrait then
        local box = CreateFrame("Frame", nil, self)
        self.box = box
        box:SetWidth(h); box:SetHeight(h)
        if kind == "player" then box:SetPoint("RIGHT", self, "LEFT", -4, 0) else box:SetPoint("LEFT", self, "RIGHT", 4, 0) end
        A.Fill(box, "BACKGROUND", C.panel, 0.95):SetAllPoints()
        A.Edge(box, C.black, 1, 1)
        A.Shadow(box, 6)
        if db.portrait == "class" or mini then
            -- у гравців значок класу, в істот звичайний портрет
            local t = box:CreateTexture(nil, "ARTWORK")
            t:SetAllPoints()
            t.Override = function(f, _, u)
                if not u or not f.unit or not UnitIsUnit(f.unit, u) then return end
                local class = UnitIsPlayer(u) and select(2, UnitClass(u))
                local c = class and CLASS_ICON_TCOORDS[class]
                if c then
                    t:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
                    t:SetTexCoord(c[1] + 0.02, c[2] - 0.02, c[3] + 0.02, c[4] - 0.02)
                else t:SetTexCoord(0.12, 0.88, 0.12, 0.88); SetPortraitTexture(t, u) end
            end
            self.Portrait = t
        else
            local model = CreateFrame("PlayerModel", nil, box)
            model:SetAllPoints()
            self.Portrait = model
        end
    end

    if ph > 0 then
        local p = A.StatusBar(self)
        p:SetPoint("BOTTOMLEFT"); p:SetPoint("BOTTOMRIGHT")
        p:SetHeight(ph)
        p.owner, p.colorPower, p.frequentUpdates = self, true, big
        p.PostUpdate = function(b) local r, g, bl = b:GetStatusBarColor(); b.back:SetTexture(r * 0.2, g * 0.2, bl * 0.2, 0.95) end
        self.Power = p
    end
    if db.smooth then
        Glide(hp)
        if self.Power then Glide(self.Power) end
        self.PostUpdate = function(f) f.guid = UnitGUID(f.unit or "") end
    end

    local top = CreateFrame("Frame", nil, self)
    top:SetAllPoints(hp)
    top:SetFrameLevel(hp:GetFrameLevel() + 3)
    self.top = top
    self.glow = top:CreateTexture(nil, "OVERLAY")
    self.glow:SetAllPoints(self)
    self.glow:SetTexture(1, 1, 1, 0.09)
    self.glow:Hide()

    if small then
        if A.db.raid.vertical then hp:SetOrientation("VERTICAL") end
        A.RaidFace(self, hp)
        top:SetFrameLevel(self.face:GetFrameLevel() + 3) -- значки поверх міток
        local n = A.Text(self.face, A.db.raid.font, C.text, "CENTER")
        n:SetPoint("CENTER")
        self:Tag(n, "[ai:raid]")
        A.RaidLive(self)
    elseif kind == "targettarget" or kind == "pet" or kind == "focustarget" then
        local n = A.Text(top, 11, C.text, "CENTER")
        n:SetPoint("CENTER")
        self:Tag(n, "[ai:mid]")
    else
        local v = A.Text(top, big and h >= 36 and 13 or 12, C.text, "RIGHT")
        v:SetPoint("RIGHT", -6, 0)
        self:Tag(v, kind == "player" and "[ai:hpself]" or "[ai:hp]")
        self.hpText = v
        local n = A.Text(top, big and h >= 36 and 14 or 12, C.text)
        n:SetPoint("LEFT", 6, 0)
        n:SetPoint("RIGHT", v, "LEFT", -6, 0)
        n:SetHeight(16)
        self:Tag(n, "[ai:level][ai:long]")
        if big and h >= 38 then -- на нижчій рамці число мани налазило б на здоров'я
            local m = A.Text(top, 10, C.text, "RIGHT")
            m:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -6, 0)
            self:Tag(m, "[ai:mp]")
        end
    end

    -- Значки
    local function Icon(size, point, x, y)
        local t = top:CreateTexture(nil, "OVERLAY")
        t:SetWidth(size); t:SetHeight(size)
        t:SetPoint("CENTER", self, point, x, y)
        return t
    end
    self.RaidTargetIndicator = Icon(small and 14 or 20, "TOP", 0, 0)
    if kind ~= "boss" and kind ~= "pet" and kind ~= "targettarget" and kind ~= "focustarget" then
        self.LeaderIndicator = Icon(small and 11 or 14, "TOPLEFT", 8, small and 3 or 1)
        self.MasterLooterIndicator = Icon(small and 10 or 12, "TOPLEFT", small and 19 or 22, small and 3 or 1)
        self.ReadyCheckIndicator = Icon(small and 20 or 28, "CENTER", 0, 0)
    end
    if small or kind == "party" then
        self.AssistantIndicator = Icon(small and 11 or 14, "TOPLEFT", 8, small and 3 or 1)
        self.GroupRoleIndicator = Icon(small and 11 or 12, small and "LEFT" or "BOTTOMLEFT", small and 1 or 7, small and 3 or 7)
        if small then self.GroupRoleIndicator.PostUpdate = function(icon, tank, heal) if not (tank or heal) then icon:Hide() end end end -- бійців більшість, їм значок лише закриває ім'я
        if small and not A.db.raid.roles then self.GroupRoleIndicator:Hide(); self.GroupRoleIndicator = nil end
        self.Range = { insideAlpha = 1, outsideAlpha = A.db.raid.far / 100 }
        if small then self.Range.Override = function(f) if f.unit then A.RaidFar(f, UnitIsConnected(f.unit) and not UnitInRange(f.unit)) end end end
    end
    if kind == "player" then
        self.CombatIndicator = Icon(20, "BOTTOMLEFT", 2, 2)
        self.RestingIndicator = Icon(18, "TOPLEFT", 0, 0)
    end

    -- Загроза: рамка світиться
    local threat = CreateFrame("Frame", nil, self)
    threat:SetPoint("TOPLEFT", -5, 5); threat:SetPoint("BOTTOMRIGHT", 5, -5)
    threat:SetBackdrop({ edgeFile = A.SHADOW, edgeSize = 5 })
    threat:Hide()
    threat.SetVertexColor = threat.SetBackdropBorderColor
    threat.IsObjectType = function(_, t) return t == "Frame" end
    self.ThreatIndicator = threat

    -- Аури
    if kind == "target" then
        local size = db.auras
        self.Debuffs = AuraRow(self, size, 16, w)
        self.Buffs = AuraRow(self, math.floor(size * 0.77 + 0.5), 11, w)
        self.Buffs.showStealableBuffs, self.Buffs.kind = true, "buffs"
        -- Ефекти впритул до рамки. Під рамкою смуга закляття стає вже після них.
        local function Tall(d, n)
            local step = d.size + d.spacing
            return math.ceil((n or 0) / math.max(1, math.floor(d:GetWidth() / step + 0.5))) * step
        end
        local pad = (A.CLASS == "ROGUE" or A.CLASS == "DRUID") and 14 or 6
        self.Stack = function()
            local d, b = self.Debuffs, self.Buffs
            local first, second = Tall(d, d.visibleDebuffs), Tall(b, b.visibleBuffs)
            -- як у стандартній рамці: у своїх спершу бафи, у ворогів дебафи
            if self.unit and not UnitCanAttack("player", self.unit) then d, b, first, second = b, d, second, first end
            local at, to, sign, from = "BOTTOMLEFT", "TOPLEFT", 1, pad
            if self.high then at, to, sign, from = "TOPLEFT", "BOTTOMLEFT", -1, 6 end
            d:ClearAllPoints(); d:SetPoint(at, self, to, 0, sign * from)
            b:ClearAllPoints(); b:SetPoint(at, self, to, 0, sign * (from + first))
            if self.Castbar then
                self.Castbar.holder:ClearAllPoints()
                self.Castbar.holder:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, self.high and -6 - first - second or -6)
            end
        end
        self.Debuffs.PostUpdate, self.Buffs.PostUpdate = self.Stack, self.Stack
        if A.CLASS == "ROGUE" or A.CLASS == "DRUID" then
            self.ComboPoints = Pips(self, 5, w, 5)
            for i, b in ipairs(self.ComboPoints) do b:SetStatusBarColor(0.95, 0.35 + i * 0.09, 0.22); b:SetMinMaxValues(0, 1); b:SetValue(1); b.back:Hide() end
        end
    elseif kind == "player" then
        self.Debuffs = AuraRow(self, db.auras + 2, 14, w)
        local pad = (A.CLASS == "DEATHKNIGHT" or A.CLASS == "SHAMAN") and 14 or 6
        self.Stack = function()
            local d, y = self.Debuffs, pad
            if self.high then
                -- улюбленець стоїть просто під рамкою: ефекти йдуть під нього
                local pet, bottom = A.units.pet, self:GetBottom()
                y = -6
                if pet and bottom and UnitExists("pet") and pet:GetTop() and pet:GetTop() <= bottom + 1 and pet:GetTop() > bottom - 40 and pet:GetLeft() < self:GetRight() and pet:GetRight() > self:GetLeft() then
                    y = pet:GetBottom() - bottom - 6
                end
            end
            d:ClearAllPoints()
            d:SetPoint(self.high and "TOPRIGHT" or "BOTTOMRIGHT", self, self.high and "BOTTOMRIGHT" or "TOPRIGHT", 0, y)
        end
        self.Debuffs.PostUpdate = self.Stack
        A:On("UNIT_PET", function(_, unit) if unit == "player" then self.Stack() end end)
        self.Debuffs.initialAnchor, self.Debuffs["growth-x"] = "BOTTOMRIGHT", "LEFT"
        if A.CLASS == "DEATHKNIGHT" then self.Runes = Pips(self, 6, w, 5) end
        if A.CLASS == "SHAMAN" then Totems(self, w) end
    elseif kind == "focus" or kind == "boss" then
        self.Debuffs = AuraRow(self, 22, kind == "boss" and 5 or 6, 150)
        if kind == "boss" then
            self.Debuffs:SetPoint("RIGHT", self, "LEFT", -5, 0)
            self.Debuffs.initialAnchor, self.Debuffs["growth-x"] = "RIGHT", "LEFT"
            self.Debuffs.onlyShowPlayer = true
        else self.Debuffs:SetPoint("BOTTOMLEFT", self, "TOPLEFT", 0, 5) end
    elseif kind == "party" then
        self.Debuffs = AuraRow(self, 24, 5, 140)
        self.Debuffs:SetPoint("LEFT", self, "RIGHT", 5, 0)
        self.Debuffs.initialAnchor = "LEFT"
    end

    -- Смуги заклять
    if db.castbar then
        if kind == "player" then
            local c = Castbar(self, 244, 22, true)
            c:SetPoint("CENTER", A:Mover("castbar", "Закляття", 244, 22, "BOTTOM", 0, 181))
            local z = self.Castbar:CreateTexture(nil, "ARTWORK")
            z:SetTexture(0.80, 0.25, 0.22, 0.45)
            self.Castbar.SafeZone = z
        elseif kind == "target" then
            Castbar(self, w, 18, true):SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -6)
        elseif kind == "focus" or kind == "boss" then
            Castbar(self, w, 14, true):SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -5)
        end
    end
end

oUF:RegisterStyle("Amdir", Style)

---------------------------------------------------------------------------------------------------
-- Розставляння

-- Рамка під верхнім краєм екрана тримає аури знизу, інакше їх не видно.
local function Flip(f, high)
    if f.high == high or not f.Debuffs then return end
    f.high = high
    local edge = f.unit == "player" and "RIGHT" or "LEFT"
    local at = high and "TOP" or "BOTTOM"
    for _, d in ipairs({ f.Debuffs, f.Buffs }) do
        d.initialAnchor, d["growth-y"] = at .. edge, high and "DOWN" or "UP"
        d.anchoredIcons = 0
        if d.ForceUpdate then d:ForceUpdate() end
    end
    f.Stack()
end

local function Put(unit, key, name, point, x, y)
    local f = oUF:Spawn(unit, "AmdirInterface_" .. unit)
    local m = A:Mover(key or unit, name, f:GetWidth(), f:GetHeight(), point, x, y)
    f:SetPoint("CENTER", m)
    if unit == "player" or unit == "target" then
        m.OnPlace = function() Flip(f, (m:GetTop() or 0) > UIParent:GetHeight() * 0.75) end
        m:OnPlace()
    end
    A.units[unit] = f
    return f
end

A.units = {}
local HP = { { "both", "8540  72%" }, { "pct", "72%" }, { "num", "8540" }, { "max", "8540 / 11,8к" }, { "none", "Немає" } }
A:Module("units", {
    name = "Рамки", tip = "Гравець, ціль, ціль цілі, улюбленець, фокус і боси. Смуги заклять, аури, руни, тотеми, серія прийомів.",
    rivals = { "ShadowedUnitFrames", "XPerl", "PitBull4", "Stuf", "oUF_Neav", "ag_UnitFrames" },
    options = {
        { key = "dark", type = "switch", text = "Темні смуги здоров'я", default = false, tip = "Смуга темна, а втрачене здоров'я підсвічується кольором класу.", apply = "RefreshUnits" },
        { key = "portrait", type = "choice", text = "Портрет гравця й цілі", list = { { "model", "3D-модель" }, { "class", "Іконка класу" }, { "none", "Без портрета" } }, default = "model", reload = true },
        { key = "hpself", type = "choice", text = "Твоє здоров'я", list = HP, default = "both", apply = "RefreshUnits" },
        { key = "hpother", type = "choice", text = "Здоров'я цілі, фокуса, босів і групи", list = HP, default = "both", apply = "RefreshUnits" },
        { key = "tot", type = "switch", text = "Іконка цілі цілі", default = true, reload = true, tip = "Клас гравця або портрет істоти праворуч від рамки." },
        { key = "smooth", type = "switch", text = "Плавні смуги", default = true, reload = true },
        { key = "castbar", type = "switch", text = "Смуги заклять", default = true, reload = true },
        { key = "width", type = "slider", text = "Ширина гравця й цілі", min = 120, max = 300, step = 10, default = 230, reload = true },
        { key = "height", type = "slider", text = "Висота гравця й цілі", min = 24, max = 60, step = 2, default = 44, reload = true },
        { key = "small", type = "slider", text = "Решта рамок, %", min = 60, max = 120, step = 5, default = 100, reload = true, tip = "Ціль цілі, улюбленець, фокус і боси." },
        { key = "auras", type = "slider", text = "Іконки ефектів", min = 16, max = 36, step = 1, default = 26, reload = true, tip = "Дебафи біля твоєї рамки й біля цілі. Бафи цілі трохи менші." },
    },
    Enable = function(_, d)
        A.SafeMenu()
        db = d
        if d.castbar and not (IsAddOnLoaded("Quartz")) then
            CastingBarFrame:UnregisterAllEvents(); CastingBarFrame:Hide()
            PetCastingBarFrame:UnregisterAllEvents(); PetCastingBarFrame:Hide()
        elseif d.castbar then d.castbar = false end
        oUF:SetActiveStyle("Amdir")
        local side = d.width / 2 + 125
        Put("player", nil, "Гравець", "BOTTOM", -side, 205)
        Put("target", nil, "Ціль", "BOTTOM", side, 205)
        Put("targettarget", nil, "Ціль цілі", "BOTTOM", 0, 213)
        Put("pet", nil, "Улюбленець", "BOTTOM", -(side + d.width / 2 - 55), 170)
        Put("focus", nil, "Фокус", "BOTTOM", side + 230, 275)
        local ft = oUF:Spawn("focustarget", "AmdirInterface_focustarget")
        ft:SetPoint("BOTTOMRIGHT", A.units.focus, "TOPRIGHT", 0, 32)
        local boss = A:Mover("boss", "Боси", 180, 38)
        for i = 1, 4 do
            local f = oUF:Spawn("boss" .. i, "AmdirInterface_boss" .. i)
            f:SetPoint("TOPRIGHT", boss, "TOPRIGHT", 0, -(i - 1) * 74)
            A.units["boss" .. i] = f
        end
        -- шкала сонця й місяця HD-клієнта висіла на рамці гравця, якої більше нема
        if EclipseBarFrame then
            local m = A:Mover("eclipse", "Затемнення", 140, 38, "BOTTOM", 0, 252)
            EclipseBarFrame:SetParent(UIParent)
            EclipseBarFrame:ClearAllPoints()
            EclipseBarFrame:SetPoint("CENTER", m)
        end
        A.OnPlan(function() A.FitUnits(false) end)
    end,
})

function A:RefreshUnits() for _, f in ipairs(oUF.objects) do f:UpdateAllElements("RefreshUnits"); if f.hpText then f.hpText:UpdateTag() end end end

A:Module("raid", {
    name = "Група й рейд", tip = "Хоти, бафи й дебафи там само, де в AmdirFrame. МТ окремо.",
    rivals = { "HealBot", "Grid", "Grid2", "VuhDo", "AmdirFrame", "RUF", "ShadowedUnitFrames", "XPerl" },
    Page = function(...) A.RaidPage(...) end,
    options = {
        { key = "compact", type = "switch", text = "Група рейдовими рамками", default = false, reload = true, tip = "Маленькі рамки і в групі на п'ятьох. Зручно, коли лікуєш." },
        { key = "look", type = "choice", text = "Вигляд", list = { { "amdir", "Темні, як AmdirFrame" }, { "color", "Кольором класу" } }, default = "amdir", reload = true },
        { key = "w", type = "slider", text = "Ширина рамки в рейді", min = 34, max = 140, step = 2, default = 56, reload = true },
        { key = "h", type = "slider", text = "Висота рамки в рейді", min = 20, max = 80, step = 2, default = 42, reload = true },
        { key = "font", type = "slider", text = "Розмір шрифту", min = 9, max = 16, step = 1, default = 12, reload = true },
        { key = "debuff", type = "slider", text = "Іконка дебафу", min = 12, max = 34, step = 1, default = 20, reload = true, tip = "Небезпечний дебаф посередині рамки. Той, що ти можеш зняти, меншим у нижньому лівому кутку." },
        { key = "mark", type = "slider", text = "Мітки в кутах", min = 4, max = 12, step = 1, default = 6, reload = true, tip = "Квадратики твоїх хотів, щитів і бафів, яких бракує." },
        { key = "far", type = "slider", text = "Видимість далеких, %", min = 10, max = 100, step = 5, default = 40, reload = true, tip = "Хто далі за дальність зцілення, той блідне весь, як в AmdirFrame." },
        { key = "tanks", type = "switch", text = "Окремо головні танки (МТ)", default = true, reload = true, tip = "Ті, кого лідер призначив головним танком: правий клік по рамці в рейді." },
        { key = "assists", type = "switch", text = "Поруч із ними помічники (ОТ)", default = true, reload = true },
        { key = "tankcol", type = "switch", text = "Танки стовпчиком", default = false, reload = true, tip = "МТ й ОТ один під одним, а не в ряд." },
        { key = "vertical", type = "switch", text = "Здоров'я знизу вгору", default = true, reload = true },
        { key = "mana", type = "switch", text = "Смужка мани", default = true, reload = true },
        { key = "heals", type = "switch", text = "Вхідне лікування", default = true, tip = "Зелене число внизу: скільки вже лікують. Бачить тих, у кого теж є такий аддон." },
        { key = "names", type = "switch", text = "Імена і в поранених", default = false, reload = true, tip = "Інакше замість імені видно, скільки здоров'я бракує." },
        { key = "roles", type = "switch", text = "Значок танка й лікаря", default = true, reload = true },
    },
    Enable = function(_, d)
        A.SafeMenu()
        if not db then db = A.db.units end
        local headers = {}
        A.OnPlan(function()
            if d.w == A.raidW and d.h == A.raidH then return end
            A.raidW, A.raidH = d.w, d.h
            A.FitUnits(true)
            for _, h in ipairs(headers) do h:SetAttribute("maxColumns", h:GetAttribute("maxColumns")) end -- перерахувати ряди
            A.RaidRedraw()
            A.After("raidfit", 0.3, function() A:RefreshUnits() end)
        end)
        A.raidW, A.raidH = d.w, d.h
        A.RaidStart()
        oUF:SetActiveStyle("Amdir")
        -- рейдові рамки HD-клієнта
        for _, name in ipairs({ "CompactRaidFrameManager", "CompactRaidFrameContainer", "CompactPartyFrame" }) do
            local f = _G[name]
            if f then A.Kill(f) end
        end
        -- сховані, вони однаково перераховувались і в бою сипали «дію заблоковано»
        for _, f in ipairs({ "CompactRaidFrameContainer_TryUpdate", "CompactRaidFrameContainer_LayoutFrames", "CompactRaidFrameManager_UpdateShown", "CompactUnitFrame_UpdateVisible", "CompactUnitFrame_UpdateAll" }) do
            if type(_G[f]) == "function" then _G[f] = A.Dummy end
        end
        for i = 1, 80 do local f = _G["CompactRaidFrame" .. i]; if f then f:UnregisterAllEvents(); f:SetScript("OnUpdate", nil) end end
        if not d.compact then
            local m = A:Mover("party", "Група", 170, 206, "LEFT", 24, 60)
            local h = oUF:SpawnHeader("AmdirInterfaceParty", nil, "custom [@raid1,exists] hide; [group:party] show; hide", "showParty", true, "yOffset", -15, "point", "TOP")
            h:SetPoint("TOPLEFT", m)
        else oUF:DisableBlizzard("party") end
        local m = A:Mover("raid", "Рейд", d.w * 5 + 12, d.h * 5 + 12, A.db.layout == "heal" and "BOTTOM" or "BOTTOMLEFT", A.db.layout == "heal" and 0 or 14, A.db.layout == "heal" and 262 or 262)
        local h = oUF:SpawnHeader("AmdirInterfaceRaid", nil, d.compact and "custom [group] show; hide" or "custom [@raid1,exists] show; hide", "showRaid", true, "showParty", d.compact, "showPlayer", d.compact,
            "yOffset", -3, "point", "TOP", "groupFilter", "1,2,3,4,5,6,7,8", "groupingOrder", "1,2,3,4,5,6,7,8", "groupBy", "GROUP",
            "maxColumns", 8, "unitsPerColumn", 5, "columnSpacing", 3, "columnAnchorPoint", "LEFT")
        h:SetPoint("TOPLEFT", m)
        headers[1] = h
        -- у бою нових кнопок не створити, тож робимо всі одразу
        if not InCombatLockdown() then
            local was = h:IsShown()
            h:Show()
            h:SetAttribute("startingIndex", -39)
            h:SetAttribute("startingIndex", 1)
            if not was then h:Hide() end
        end
        if d.tanks then
            local t = A:Mover("tanks", "Головні танки", d.tankcol and d.w or d.w * 2 + 3, d.tankcol and d.h * 2 + 3 or d.h, "BOTTOMLEFT", 14, 480)
            local roles = d.assists and "MAINTANK,MAINASSIST" or "MAINTANK"
            local th = oUF:SpawnHeader("AmdirInterfaceTanks", nil, "custom [@raid1,exists] show; hide", "showRaid", true, "point", d.tankcol and "TOP" or "LEFT", "xOffset", d.tankcol and 0 or 3, "yOffset", d.tankcol and -3 or 0,
                "groupFilter", roles, "groupBy", "ROLE", "groupingOrder", roles, "maxColumns", 2, "unitsPerColumn", 5, "columnSpacing", 3, "columnAnchorPoint", d.tankcol and "LEFT" or "BOTTOM")
            local corner = d.tankcol and "TOPLEFT" or "BOTTOMLEFT"
            th:SetPoint(corner, t, corner)
            headers[2] = th
            if not InCombatLockdown() then
                local was = th:IsShown()
                th:Show()
                th:SetAttribute("startingIndex", -5)
                th:SetAttribute("startingIndex", 1)
                if not was then th:Hide() end
            end
        end
    end,
})
