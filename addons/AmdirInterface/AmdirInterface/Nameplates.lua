-- Amdir Interface: імена над головами. Гра малює свої рамки, ми беремо з них числа й показуємо по-своєму.
local _, A = ...
local C = A.C

A:Module("plates", {
    name = "Імена над головами", tip = "Смуга здоров'я, заклинання, ціль підсвічено. Загроза: золота - зриваєш, червона - вже б'ють тебе.",
    rivals = { "TidyPlates", "Kui_Nameplates", "Aloft", "caelNameplates", "Healers-Have-To-Die" },
    options = {
        { key = "w", type = "slider", text = "Ширина", min = 80, max = 180, step = 5, default = 120, reload = true },
        { key = "h", type = "slider", text = "Висота", min = 6, max = 22, step = 1, default = 11, reload = true },
        { key = "tank", type = "switch", text = "Я танк", default = false, tip = "Кольори загрози навпаки: зелене - тримаєш, червоне - втік." },
        { key = "dim", type = "switch", text = "Приглушувати всіх, крім цілі", default = true },
    },
    Enable = function(_, db)
        local plates = {}
        local function Refresh(p)
            local f = p.amdir
            local r, g, b = f.old:GetStatusBarColor()
            -- гра фарбує: синій - гравець свого боку, зелений - свій, червоний - ворог, жовтий - нейтральний, решта - колір класу
            if r < 0.01 and b < 0.01 and g > 0.99 then f.kind = "friend"; r, g, b = 0.33, 0.66, 0.32
            elseif r < 0.01 and g < 0.01 and b > 0.99 then f.kind = "ally"; r, g, b = 0.27, 0.50, 0.85
            elseif r > 0.99 and g < 0.01 and b < 0.01 then f.kind = "enemy"; r, g, b = 0.78, 0.25, 0.22
            elseif r > 0.99 and g > 0.99 and b < 0.01 then f.kind = "neutral"; r, g, b = 0.85, 0.70, 0.28
            else f.kind = "player" end
            f.r, f.g, f.b = r, g, b
            local level, boss = f.oldLevel:GetText() or "", f.boss:IsShown()
            f.name:SetText((boss and "|cfff26657??|r " or f.elite:IsShown() and "|cffd6a13d" .. level .. "+|r " or tonumber(level) ~= UnitLevel("player") and "|cff8f99ad" .. level .. "|r " or "") .. (f.oldName:GetText() or ""))
            f.oldLevel:SetWidth(0.001); f.oldLevel:SetAlpha(0)
            f.boss:SetAlpha(0); f.elite:SetAlpha(0)
        end
        local function Value(f)
            local v = f.old:GetValue()
            local _, max = f.old:GetMinMaxValues()
            f.bar:SetMinMaxValues(0, max); f.bar:SetValue(v)
            f.pct:SetText(max > 0 and v < max and math.ceil(v / max * 100) .. "%" or "")
        end
        local function Create(p)
            local old, cast = p:GetChildren()
            local threat, border, castBorder, shield, castIcon, light, name, level, boss, raid, elite = p:GetRegions()
            local f = CreateFrame("Frame", nil, p)
            p.amdir = f
            f:SetWidth(db.w); f:SetHeight(db.h)
            f:SetPoint("BOTTOM", p, "BOTTOM", 0, 6)
            f.old, f.threat, f.oldName, f.oldLevel, f.boss, f.elite, f.light, f.cast, f.shield = old, threat, name, level, boss, elite, light, cast, shield
            for _, t in ipairs({ threat, border, castBorder, shield, light }) do t:SetTexture(nil) end
            old:SetStatusBarTexture(""); cast:SetStatusBarTexture("")
            name:SetWidth(0.001); name:SetAlpha(0)
            f.bar = A.StatusBar(f)
            f.bar:SetAllPoints()
            A.Edge(f.bar, C.black, 1, 1)
            A.Shadow(f.bar, 4)
            f.name = A.Text(f.bar, 11, C.text, "CENTER", nil, true)
            f.name:SetPoint("BOTTOM", f, "TOP", 0, 3)
            f.pct = A.Text(f.bar, math.max(8, math.min(11, db.h - 1)), C.text, "CENTER", nil, true)
            f.pct:SetPoint("CENTER")
            raid:SetParent(f); raid:ClearAllPoints(); raid:SetPoint("RIGHT", f, "LEFT", -5, 0); raid:SetWidth(20); raid:SetHeight(20)

            local c = A.StatusBar(f)
            c:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -4); c:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -4)
            c:SetHeight(7)
            A.Edge(c, C.black, 1, 1)
            c:Hide()
            castIcon:SetParent(c); castIcon:ClearAllPoints(); castIcon:SetPoint("TOPLEFT", f, "TOPRIGHT", 4, 0); castIcon:SetWidth(db.h + 11); castIcon:SetHeight(db.h + 11)
            A.Crop(castIcon)
            cast:HookScript("OnShow", function() c:Show() end)
            cast:HookScript("OnHide", function() c:Hide() end)
            cast:HookScript("OnValueChanged", function(self, v)
                c:SetMinMaxValues(self:GetMinMaxValues()); c:SetValue(v)
                if shield:IsShown() then c:SetStatusBarColor(0.45, 0.47, 0.54) else c:SetStatusBarColor(unpack(C.brass)) end
            end)
            old:HookScript("OnValueChanged", function() Value(f) end)
            p:HookScript("OnShow", function() Refresh(p); Value(f) end)
            plates[#plates + 1] = p
            Refresh(p); Value(f)
        end

        local seen, wait = 0, 0
        local function Scan(...)
            for i = seen + 1, select("#", ...) do
                local f = select(i, ...)
                local r = f:GetRegions()
                if not f:GetName() and r and r:IsObjectType("Texture") and r:GetTexture() == "Interface\\TargetingFrame\\UI-TargetingFrame-Flash" then Create(f) end
            end
            seen = select("#", ...)
        end
        CreateFrame("Frame"):SetScript("OnUpdate", function(_, dt)
            if WorldFrame:GetNumChildren() ~= seen then Scan(WorldFrame:GetChildren()) end
            wait = wait + dt
            if wait < 0.1 then return end
            wait = 0
            local target, group = UnitExists("target"), GetNumPartyMembers() > 0 or GetNumRaidMembers() > 0 or UnitExists("pet")
            for _, p in ipairs(plates) do
                if p:IsShown() then
                    local f = p.amdir
                    local mine = target and p:GetAlpha() > 0.99
                    f:SetAlpha((mine or not target or not db.dim) and 1 or 0.65)
                    if mine then f.bar:SetEdge(C.brass) elseif f.light:IsShown() then f.bar:SetEdge(1, 1, 1) else f.bar:SetEdge(C.black) end
                    local r, g, b = f.old:GetStatusBarColor()
                    if r ~= f.sr or g ~= f.sg or b ~= f.sb then f.sr, f.sg, f.sb = r, g, b; Refresh(p) end
                    r, g, b = f.r, f.g, f.b
                    if f.kind == "enemy" or f.kind == "neutral" then
                        local hot = f.threat:IsShown()
                        if hot then
                            local _, tg = f.threat:GetVertexColor()
                            local held = tg < 0.1 -- червоне сяйво: ціль на тобі
                            if db.tank then r, g, b = unpack(held and { 0.33, 0.66, 0.32 } or C.brass)
                            elseif group then r, g, b = unpack(held and { 0.95, 0.20, 0.18 } or { 0.95, 0.60, 0.15 }) end
                        elseif db.tank and group and InCombatLockdown() and f.kind == "enemy" then r, g, b = 0.95, 0.20, 0.18 end
                    end
                    f.bar:SetStatusBarColor(r, g, b)
                    f.bar.back:SetTexture(r * 0.18, g * 0.18, b * 0.18, 0.95)
                end
            end
        end)
        SetCVar("threatWarning", "3")
        SetCVar("ShowClassColorInNameplate", "1")
    end,
})
