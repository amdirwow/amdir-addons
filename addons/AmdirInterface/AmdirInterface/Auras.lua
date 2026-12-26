-- Amdir Interface: твої бафи й дебафи біля мінікарти.
local _, A = ...
local C = A.C

A:Module("auras", {
    name = "Бафи", tip = "Бафи біля мінікарти. Правий клік знімає.", rivals = { "SatrinaBuffFrame", "ElkBuffBars", "Buffalo", "Raven" },
    options = {
        { key = "size", type = "slider", text = "Розмір", min = 22, max = 44, step = 1, default = 31, apply = "RefreshAuras" },
        { key = "row", type = "slider", text = "Іконок у ряду", min = 6, max = 20, step = 1, default = 12, apply = "RefreshAuras" },
        { key = "time", type = "switch", text = "Час під іконками", default = true, apply = "RefreshAuras" },
    },
    Enable = function(_, db)
        local mapOn = A.db.on.minimap and not A:Rival(A.modules.minimap)
        local m = A:Mover("auras", "Бафи", 420, 90, "TOPRIGHT", mapOn and -(A.db.minimap.size + 28) or -200, -14)
        SetCVar("buffDurations", "1")
        SHOW_BUFF_DURATIONS = "1"
        local function Skin(b, debuff)
            if b.amdirSkin then return end
            b.amdirSkin = true
            local name = b:GetName()
            local icon, border, time, count = _G[name .. "Icon"], _G[name .. "Border"], _G[name .. "Duration"], _G[name .. "Count"]
            if icon then A.Crop(icon); icon:SetAllPoints(); icon:SetDrawLayer("ARTWORK") end
            A.Fill(b, "BACKGROUND", C.black):SetAllPoints()
            A.Edge(b, C.black, 1, 1, "OVERLAY")
            local f = CreateFrame("Frame", nil, b)
            f:SetAllPoints(); f:SetFrameLevel(math.max(0, b:GetFrameLevel() - 1))
            A.Shadow(f, 4, 0.55)
            if border then
                border:SetAlpha(0)
                if debuff then hooksecurefunc(border, "SetVertexColor", function(_, r, g, bl) b:SetEdge(r, g, bl) end) else b:SetEdge(0.60, 0.35, 0.85) end
            end
            if time then time:SetFont(A.TEXT, 11, "OUTLINE"); time:ClearAllPoints(); time:SetPoint("TOP", b, "BOTTOM", 0, -2) end
            if count then count:SetDrawLayer("OVERLAY"); count:SetFont(A.TEXT, 13, "OUTLINE"); count:ClearAllPoints(); count:SetPoint("BOTTOMRIGHT", 0, 1) end
        end
        local function Place(b, i, down)
            local s = db.size
            b:SetWidth(s); b:SetHeight(s)
            b:ClearAllPoints()
            b:SetPoint("TOPRIGHT", m, "TOPRIGHT", -((i - 1) % db.row) * (s + 5), -(math.floor((i - 1) / db.row) + down) * (s + (db.time and 17 or 5)))
        end
        local rows = 0
        local function Buffs()
            local n = 0
            if BuffFrame.numConsolidated and BuffFrame.numConsolidated > 0 and ConsolidatedBuffs:IsShown() then n = 1; Place(ConsolidatedBuffs, 1, 0) end
            for i = 1, BuffFrame.numEnchants or 0 do
                local b = _G["TempEnchant" .. i]
                if b then n = n + 1; Skin(b); Place(b, n, 0) end
            end
            for i = 1, BUFF_ACTUAL_DISPLAY do
                local b = _G["BuffButton" .. i]
                if b then Skin(b); if not b.consolidated then n = n + 1; Place(b, n, 0) end end
            end
            rows = math.ceil(n / db.row)
            for i = 1, DEBUFF_ACTUAL_DISPLAY do local b = _G["DebuffButton" .. i]; if b then Skin(b, true); Place(b, i, rows) end end
        end
        hooksecurefunc("BuffFrame_UpdateAllBuffAnchors", Buffs)
        hooksecurefunc("DebuffButton_UpdateAnchors", function(name, i)
            local b = _G[name .. i]
            Skin(b, true)
            Place(b, i, rows)
        end)
        hooksecurefunc("AuraButton_UpdateDuration", function(b, left)
            if not db.time then if b.duration then b.duration:Hide() end return end
            if left and b.duration then b.duration:SetText(A.Clock(left)); if left < 60 then b.duration:SetTextColor(1, 0.85, 0.45) else b.duration:SetTextColor(0.93, 0.91, 0.85) end end
        end)
        A.RefreshAuras = function() BuffFrame_Update(); Buffs() end
        BuffFrame_Update()
        Buffs()
    end,
})
