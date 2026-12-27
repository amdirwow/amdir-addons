-- Amdir Interface: BTCollector (кнопки аддонів з мінікарти) рівним рядком під картою.
local _, A = ...
local C = A.C

function A.ButtonsOn() return A.db.on.buttons and IsAddOnLoaded("BTCollector") and BTCollectorPanel and true or false end

-- Іконка за назвою кнопки. Рідні в аддонів хто круглі, хто з полями, хто намальовані мишкою.
local ICON = {
    { "atlasloot", "INV_Box_01" }, { "dbm", "Ability_Warrior_BattleShout" }, { "nxminimap", "INV_Misc_Map_01" }, { "carbonite", "INV_Misc_Map_01" }, { "wim", "INV_Letter_15" },
    { "skada", "Spell_Lightning_LightningBolt01" }, { "recount", "Spell_Lightning_LightningBolt01" }, { "omen", "Ability_Warrior_Challange" }, { "ailo", "Achievement_Dungeon_UlduarRaid_Archway_01" },
    { "music", "INV_Misc_Drum_02" }, { "helper", "INV_Misc_Book_09" }, { "enxorb", "INV_Enchant_Disenchant" }, { "enchantrix", "INV_Enchant_Disenchant" }, { "tmicon", "INV_Misc_PocketWatch_01" }, { "tellmewhen", "INV_Misc_PocketWatch_01" },
    { "raidroll", "INV_Misc_Dice_01" }, { "raid roll", "INV_Misc_Dice_01" }, { "gathermate", "INV_Misc_Flower_02" }, { "raidmanager", "Ability_Warrior_RallyingCry" }, { "epgp", "INV_Misc_Coin_01" }, { "scrap", "INV_Misc_Coin_02" },
    { "auction", "INV_Misc_Coin_17" }, { "healbot", "Spell_Holy_FlashHeal" }, { "vuhdo", "Spell_Holy_FlashHeal" }, { "grid", "Spell_Holy_PrayerOfHealing02" }, { "pallypower", "Spell_Holy_GreaterBlessingofKings" },
    { "gearscore", "INV_Chest_Plate06" }, { "voice", "INV_Misc_Horn_01" }, { "collections", "INV_Misc_Gem_Pearl_05" }, { "wheel", "INV_Misc_Gear_01" }, { "atlas", "INV_Misc_Map_01" }, { "questhelper", "INV_Misc_Note_01" },
    { "bartender", "INV_Misc_Gear_01" }, { "dominos", "INV_Misc_Gear_01" }, { "mail", "INV_Letter_15" }, { "spam", "INV_Misc_Note_02" },
}
local PALETTE = {} -- з чого вибирає гравець
for n in ([[INV_Misc_Gear_01 INV_Misc_Map_01 INV_Letter_15 INV_Box_01 INV_Misc_Book_09 INV_Misc_Note_01 INV_Misc_PocketWatch_01 INV_Misc_Drum_02 INV_Misc_Horn_01 INV_Misc_Dice_01
INV_Misc_Coin_01 INV_Misc_Bag_10 INV_Misc_Gem_Pearl_05 INV_Enchant_Disenchant INV_Misc_Flower_02 INV_Misc_Key_03 INV_Misc_Head_Dragon_01 INV_Sword_27 INV_Shield_06 INV_Chest_Plate06
Ability_Warrior_BattleShout Ability_Warrior_Challange Ability_Warrior_RallyingCry Ability_DualWield Ability_Rogue_FeignDeath Spell_Lightning_LightningBolt01 Spell_Holy_FlashHeal Spell_Holy_PowerWordShield Spell_Fire_FlameBolt Spell_Frost_FrostBolt02
Spell_Nature_Reincarnation Spell_Shadow_SkullBeast]]):gmatch("%S+") do PALETTE[#PALETTE + 1] = n end

local list, known, db = {}, {}, nil -- list: { b, key, name, src, def, icon, rim }

local function Path(r) local p = r:GetTexture(); return type(p) == "string" and p:lower() or "" end
local function Junk(p) return p == "" or p == "solidtexture" or p:find("trackingborder", 1, true) or p:find("minimap%-background") or p:find("alphamask", 1, true) or p:find("zoombutton", 1, true) end

-- Чиста назва для підказок і списку
local function Title(key)
    local t = key:gsub("LibDBIcon10_", ""):gsub("FuBarPlugin", ""):gsub("[Mm]ini[Mm]ap", ""):gsub("Button", ""):gsub("Frame", ""):gsub("But$", ""):gsub("_", " "):gsub("^%s+", ""):gsub("%s+$", "")
    if key == "NXMiniMapBut" then t = "Carbonite" elseif key:lower():find("enxorb", 1, true) then t = "Enchantrix" elseif t == "WIM3" then t = "WIM" end
    return t ~= "" and t or key
end

-- Порожні поля рідних картинок: { ліворуч, праворуч, вгорі, внизу }
local TRIM = { ["mmbut"] = { 0.08, 0.92, 0.08, 0.92 }, ["minimap"] = { 0.12, 0.88, 0.14, 0.90 }, ["tmicon"] = { 0.04, 0.92, 0.04, 0.92 }, ["enxorb"] = { 0.10, 0.90, 0.10, 0.90 } }

-- Усі кнопки в однаковій темній комірці. Квадратні картинки гри заповнюють її, намальовані аддонами стоять з однаковим полем.
local function Paint(e, hot)
    local icon, own = e.icon, db.icons[e.key]
    local path = own or db.art == "swap" and e.def
    local pad = 1
    if path then
        icon:SetTexture("Interface\\Icons\\" .. path); A.Crop(icon)
    else
        local p = Path(e.src)
        icon:SetTexture(e.src:GetTexture())
        if p:find("interface\\icons\\", 1, true) then A.Crop(icon)
        else
            local t = TRIM[p:match("[^\\]*$"):gsub("%.%a+$", "")]
            pad = 2
            if t then icon:SetTexCoord(t[1], t[2], t[3], t[4]) else icon:SetTexCoord(0, 1, 0, 1) end
        end
    end
    icon:ClearAllPoints(); icon:SetPoint("TOPLEFT", pad, -pad); icon:SetPoint("BOTTOMRIGHT", -pad, pad)
    local mono = db.art == "mono" and not hot
    icon:SetDesaturated(mono)
    if mono then icon:SetVertexColor(0.95, 0.82, 0.55) else icon:SetVertexColor(1, 1, 1) end
    e.rim:SetEdge(hot and C.brass or C.black)
end

-- Рідну картинку ховаємо, зверху своя: однакова за розміром і стилем. false - у кнопки ще нема картинки.
local function Skin(b)
    if known[b] then return known[b] end
    local src
    for _, r in ipairs({ b:GetRegions() }) do
        if r:IsObjectType("Texture") and r ~= b:GetHighlightTexture() and not Junk(Path(r)) and (not src or r:GetWidth() > src:GetWidth()) then src = r end
    end
    if not src then return end
    local file = Path(src):match("[^\\]*$")
    local key = b:GetName() or file
    local e = { b = b, key = key, name = Title(key), src = src }
    local low = (key .. " " .. file):lower()
    for _, v in ipairs(ICON) do if low:find(v[1], 1, true) then e.def = v[2] break end end
    for _, r in ipairs({ b:GetRegions() }) do if r:IsObjectType("Texture") then r:SetAlpha(0) end end
    local h = b:GetHighlightTexture()
    if h then h:SetTexture(1, 1, 1, 0.15); h:ClearAllPoints(); h:SetAllPoints(b); h:SetAlpha(1) end
    e.back = A.Fill(b, "BACKGROUND", C.ink); e.back:SetAllPoints()
    e.icon = b:CreateTexture(nil, "ARTWORK")
    e.rim = CreateFrame("Frame", nil, b) -- лінія поверх іконки, а не під нею
    e.rim:SetAllPoints()
    A.Edge(e.rim, C.black, 1, 1, "OVERLAY")
    b:HookScript("OnEnter", function() Paint(e, true) end)
    b:HookScript("OnLeave", function() Paint(e) end)
    known[b] = e
    list[#list + 1] = e
    Paint(e)
    return e
end

A:Module("buttons", {
    name = "Кнопки аддонів", tip = "BTCollector збирає кнопки з мінікарти, а ми показуємо їх рівними комірками під нею. Панель можна тягти мишкою за будь-яку кнопку, а за кутики - міняти кількість стовпців і рядів.",
    options = {
        { key = "art", type = "choice", text = "Іконки", list = { { "own", "Рідні аддонів" }, { "mono", "Рідні однотонні" }, { "swap", "Малюнки гри" } }, default = "own", apply = "RefreshButtons", tip = "Однотонні стають кольоровими, коли навести мишку." },
        { key = "size", type = "slider", text = "Розмір", min = 18, max = 40, step = 1, default = 24, apply = "RefreshButtons" },
        { key = "columns", type = "slider", text = "Кнопок у ряду", min = 1, max = 12, step = 1, default = 6, apply = "RefreshButtons" },
        { key = "back", type = "switch", text = "Тло панелі", default = false, apply = "RefreshButtons" },
        { key = "rows", default = 1 }, { key = "icons", default = {} },
    },
    Page = function(p, y, w)
        if not IsAddOnLoaded("BTCollector") then
            local t = A.Text(p, 12, C.brass)
            t:SetPoint("TOPLEFT", 0, y); t:SetWidth(w)
            t:SetText("BTCollector не встановлений або вимкнений. Його можна поставити просто в грі: Esc, Аддони.")
            return
        end
        if not db then return end
        local t = A.Text(p, 13, C.brass); t:SetPoint("TOPLEFT", 0, y)
        local cells, tiles, chosen = {}, {}, nil
        local Draw
        local function Tile(x, at, click)
            local b = CreateFrame("Button", nil, p)
            b:SetWidth(27); b:SetHeight(27); b:SetPoint("TOPLEFT", x, at)
            b:RegisterForClicks("AnyUp")
            b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetAllPoints(); A.Crop(b.icon)
            A.Edge(b, C.black, 1, 1, "OVERLAY")
            b:SetScript("OnClick", click); b:SetScript("OnLeave", function() GameTooltip:Hide() end)
            return b
        end
        function Draw()
            if chosen and not known[chosen.b] then chosen = nil end
            t:SetText(chosen and "Іконка для: " .. chosen.name or "Клацни кнопку, щоб вибрати їй іншу іконку")
            for i = 1, math.max(#cells, #list) do
                local e, b = list[i], cells[i]
                if e and not b and i <= 30 then
                    b = Tile(((i - 1) % 15) * 32, y - 22 - math.floor((i - 1) / 15) * 32, function()
                        local e = list[i]
                        chosen = chosen ~= e and e or nil
                        Draw()
                    end)
                    b:SetScript("OnEnter", function() local e = list[i]; if e then A.Tip(b, e.name, "Клік: вибрати іконку.") end end)
                    cells[i] = b
                end
                if b then
                    if e then
                        b.icon:SetTexture(e.icon:GetTexture()); b.icon:SetTexCoord(e.icon:GetTexCoord())
                        b:SetEdge(e == chosen and C.brass or C.black); b:Show()
                    else b:Hide() end
                end
            end
            for i, n in ipairs(PALETTE) do
                local b = tiles[i]
                if not b then
                    b = Tile(((i - 1) % 15) * 32, y - 96 - math.floor((i - 1) / 15) * 32, function() db.icons[chosen.key] = n; Paint(chosen); A.RefreshButtons(); Draw() end)
                    b.icon:SetTexture("Interface\\Icons\\" .. n)
                    tiles[i] = b
                end
                if chosen then b:Show() else b:Hide() end
            end
            if chosen then p.back:Show() else p.back:Hide() end
        end
        p.back = A.Button(p, 200, 22, "Повернути звичайну", function() db.icons[chosen.key] = nil; Paint(chosen); A.RefreshButtons(); Draw() end)
        p.back:SetPoint("TOPLEFT", 0, y - 196)
        p.redraw = Draw
        Draw()
    end,
    Enable = function(_, d)
        db = d
        local panel, own = BTCollectorPanel, BTCollectorDB
        if not IsAddOnLoaded("BTCollector") or not panel or not own then return end
        local m = A:Mover("buttons", "Кнопки аддонів", 170, 30, "TOPRIGHT", -14, -200)
        m.measured = true -- розмір знає лише він сам: скільки кнопок зібрав
        if not A.modules.minimap.running then m.follow = { "TOP", Minimap, "BOTTOM", 0, -26 }; A:PlaceMover(m) end
        -- свої числа він читає щоразу, тож наші підставляємо лише на час гри
        local was = { columns = own.columns, buttonSize = own.buttonSize }
        A:On("PLAYER_LOGOUT", function() own.columns, own.buttonSize = was.columns, was.buttonSize end)

        -- Кутики: тягнеш убік - міняються стовпці, вгору чи вниз - ряди. Видно, коли мишка над панеллю.
        local corners, total, sizing = {}, 0, nil
        for i, f in ipairs({ panel.resizeTopLeft, panel.resizeTopRight, panel.resizeBottomLeft, panel.resizeBottomRight }) do
            local fx, fy = i % 2 == 1 and -1 or 1, i <= 2 and 1 or -1
            corners[i] = f
            f:SetAlpha(0)
            f:SetWidth(13); f:SetHeight(13)
            local function Stop() if sizing == f then sizing = nil; f:SetScript("OnUpdate", nil) end end
            f:SetScript("OnMouseDown", function(_, button)
                if button ~= "LeftButton" then return end
                sizing = f
                local k, x0, y0 = panel:GetEffectiveScale(), GetCursorPosition()
                local cols = math.min(db.columns, math.max(total, 1))
                local rows = math.ceil(math.max(total, 1) / cols)
                f:SetScript("OnUpdate", function()
                    local x, y = GetCursorPosition()
                    local dx, dy = (x - x0) / k * fx / (db.size + 3), (y - y0) / k * fy / (db.size + 3)
                    local v = math.abs(dx) >= math.abs(dy) and cols + math.floor(dx + 0.5) or math.ceil(total / math.max(1, rows + math.floor(dy + 0.5)))
                    if math.abs(dx) < 0.5 and math.abs(dy) < 0.5 then v = cols end
                    v = math.max(1, math.min(12, math.max(total, 1), v))
                    if v ~= db.columns then db.columns = v; A.stale = true; A.RefreshButtons() end
                end)
            end)
            f:SetScript("OnMouseUp", Stop); f:SetScript("OnHide", Stop)
        end
        -- ручку видно, коли навести на неї; тягти можна й за самі кнопки
        local handle = panel.dragHandle
        A.Grab(panel, m)
        if handle then
            A.Grab(handle, m)
            handle:SetAlpha(0)
            handle:HookScript("OnEnter", function(f) f:SetAlpha(1) end)
            handle:HookScript("OnLeave", function(f) f:SetAlpha(0) end)
        end
        panel:SetBackdrop(nil)
        local back = CreateFrame("Frame", nil, panel)
        back:SetPoint("TOPLEFT", 3, -3); back:SetPoint("BOTTOMRIGHT", -3, 3)
        back:SetFrameLevel(math.max(0, panel:GetFrameLevel() - 1))
        A.Panel(back, 0.85)

        -- у нього є власне «Тло» в меню: це той самий перемикач, що й наш
        if own.backgroundShown == false then db.back = false end
        hooksecurefunc(panel, "SetBackdropColor", function(_, _, _, _, a)
            db.back = (a or 1) > 0
            A.RefreshButtons()
            panel:EnableMouse(true)
        end)

        local function Look()
            local n = 0
            for _, slot in ipairs({ panel:GetChildren() }) do
                local b = slot ~= back and slot:GetChildren()
                if b and b.GetHighlightTexture and slot:IsShown() then
                    n = n + 1
                    local e = Skin(b)
                    if e then Paint(e, MouseIsOver(b)) end
                    if not slot.amdirSkin then
                        slot.amdirSkin = true
                        slot.amdirBack = A.Fill(slot, "BACKGROUND", C.raised)
                        slot.amdirBack:SetAllPoints()
                        if not b:IsProtected() then A.Grab(b, m) end
                    end
                end
            end
            for _, slot in ipairs({ panel:GetChildren() }) do if slot.amdirBack then slot.amdirBack:SetAlpha(db.back and 1 or 0) end end
            total, A.buttonsTotal = n, n
            if A.Gone("buttons") then m.gone = true; panel:Hide() elseif m.gone then m.gone = nil; panel:Show() end
            if m.pulled then return end
            db.rows = panel:IsShown() and math.max(1, math.ceil(n / db.columns)) or 0
            panel:ClearAllPoints()
            panel:SetPoint("TOPRIGHT", m, "TOPRIGHT", 7, 5) -- у нього власні поля, вирівнюємо самі комірки
            m:SetWidth(math.max(24, panel:GetWidth() - 14)); m:SetHeight(math.max(24, panel:GetHeight() - 10))
        end
        function A.RefreshButtons()
            own.columns, own.buttonSize, own.backgroundShown = db.columns, db.size, db.back
            if db.back then back:Show() else back:Hide() end
            A.After("buttons", 0.4, Look) -- він перекладає кнопки чотири рази на секунду
        end
        A.OnPlan(Look)
        A.RefreshButtons()
        local wait, scans, look = 0, 0, 0
        CreateFrame("Frame"):SetScript("OnUpdate", function(self, dt)
            look = look + dt
            if look > 0.15 then
                look = 0
                local over = panel:IsShown() and (sizing or MouseIsOver(panel)) and 1 or 0
                for _, f in ipairs(corners) do f:SetAlpha(over) end
            end
            wait = wait + dt
            if wait < (scans < 12 and 1 or 6) then return end
            wait, scans = 0, scans + 1
            if not A.unlocked then Look() end
        end)

        -- Його власна кнопка на карті
        local b = BTCollectorButton
        if b and A.modules.minimap.running then
            Skin(b)
            b:RegisterForDrag()
            b:SetWidth(20); b:SetHeight(20)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", Minimap, 3, -3)
        end
    end,
})
