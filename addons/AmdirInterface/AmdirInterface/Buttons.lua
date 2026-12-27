-- Amdir Interface: BTCollector (кнопки аддонів з мінікарти) рівним рядком під картою.
local _, A = ...
local C = A.C

function A.ButtonsOn() return A.db.on.buttons and IsAddOnLoaded("BTCollector") and BTCollectorPanel and true or false end

-- Кругла кнопка мінікарти стає квадратною: без кільця, іконка на всю комірку.
local function Square(b)
    local icon
    for _, r in ipairs({ b:GetRegions() }) do
        if r:IsObjectType("Texture") and r ~= b:GetHighlightTexture() then
            local p = r:GetTexture()
            p = type(p) == "string" and p:lower() or ""
            if p:find("trackingborder", 1, true) or p:find("minimap%-background") or p:find("tempportraitalphamask", 1, true) then r:SetTexture(nil); r:SetAlpha(0)
            elseif p ~= "" and r:IsShown() and r:GetAlpha() > 0 and (not icon or r:GetWidth() > icon:GetWidth()) then icon = r end
        end
    end
    local h = b:GetHighlightTexture()
    if h then h:SetTexture(1, 1, 1, 0.18); h:ClearAllPoints(); h:SetAllPoints(b) end
    if not icon then return end
    icon:ClearAllPoints()
    icon:SetAllPoints(b)
    if icon:GetTexture():lower():find("interface\\icons\\", 1, true) then A.Crop(icon) end
    return true
end

A:Module("buttons", {
    name = "Кнопки аддонів", tip = "BTCollector збирає кнопки з мінікарти, а ми показуємо їх рівними комірками під нею. Панель можна тягти мишкою за будь-яку кнопку, а за кутики - міняти кількість стовпців і рядів.",
    options = {
        { key = "size", type = "slider", text = "Розмір", min = 18, max = 40, step = 1, default = 24, apply = "RefreshButtons" },
        { key = "columns", type = "slider", text = "Кнопок у ряду", min = 1, max = 12, step = 1, default = 6, apply = "RefreshButtons" },
        { key = "back", type = "switch", text = "Тло панелі", default = false, apply = "RefreshButtons" },
        { key = "rows", default = 1 },
    },
    Page = function(p, y, w)
        if not IsAddOnLoaded("BTCollector") then
            local t = A.Text(p, 12, C.brass)
            t:SetPoint("TOPLEFT", 0, y); t:SetWidth(w)
            t:SetText("BTCollector не встановлений або вимкнений. Його можна поставити просто в грі: Esc, Аддони.")
        end
    end,
    Enable = function(_, db)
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
                    if not slot.amdirSkin then
                        slot.amdirSkin = true
                        slot.amdirBack = A.Fill(slot, "BACKGROUND", C.raised)
                        slot.amdirBack:SetAllPoints()
                        Square(b)
                        if not b:IsProtected() then A.Grab(b, m) end
                        -- лінія поверх іконки, а не під нею
                        local rim = CreateFrame("Frame", nil, b)
                        rim:SetAllPoints(slot)
                        A.Edge(rim, C.black, 1, 1, "OVERLAY")
                        b:HookScript("OnEnter", function() rim:SetEdge(C.brass) end)
                        b:HookScript("OnLeave", function() rim:SetEdge(C.black) end)
                    end
                end
            end
            for _, slot in ipairs({ panel:GetChildren() }) do if slot.amdirBack then slot.amdirBack:SetAlpha(db.back and 1 or 0) end end
            total, A.buttonsTotal = n, n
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
            Square(b)
            b:RegisterForDrag()
            b:SetWidth(20); b:SetHeight(20)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", Minimap, 3, -3)
            local rim = CreateFrame("Frame", nil, b)
            rim:SetAllPoints()
            A.Edge(rim, C.black, 1, 1, "OVERLAY")
        end
    end,
})
