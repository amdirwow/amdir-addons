-- Amdir Interface: квадратна мінікарта. Кнопки аддонів лишаються на ній.
local _, A = ...
local C = A.C

A:Module("minimap", {
    name = "Мінікарта", tip = "Квадратна, з назвою місцевості. Коліщатко наближує, середня кнопка відкриває стеження.",
    rivals = { "SexyMap", "Chinchilla", "MinimapButtonBag" },
    options = {
        { key = "size", type = "slider", text = "Розмір", min = 130, max = 240, step = 5, default = 175, reload = true },
        { key = "north", type = "switch", text = "Координати під курсором", default = true, tip = "Наведи на карту, і внизу з'являться твої координати." },
    },
    Enable = function(_, db)
        local s = db.size
        local m = A:Mover("minimap", "Мінікарта", s, s, "TOPRIGHT", -14, -14)
        MinimapCluster:EnableMouse(false)
        MinimapCluster:ClearAllPoints()
        MinimapCluster:SetPoint("TOPRIGHT", m)
        MinimapCluster:SetWidth(s); MinimapCluster:SetHeight(s)
        Minimap:ClearAllPoints()
        Minimap:SetPoint("CENTER", MinimapCluster)
        Minimap:SetWidth(s); Minimap:SetHeight(s)
        Minimap:SetMaskTexture("Interface\\ChatFrame\\ChatFrameBackground")
        -- форму карти гра тримає до свого перезапуску: без цього після вимкнення аддона лишався квадрат
        A:On("PLAYER_LOGOUT", function() Minimap:SetMaskTexture("Textures\\MinimapMask") end)
        Minimap:SetFrameStrata("LOW")
        function GetMinimapShape() return "SQUARE" end -- LibDBIcon розставить кнопки по квадрату
        local box = CreateFrame("Frame", nil, MinimapCluster)
        box:SetAllPoints(Minimap)
        box:SetFrameLevel(math.max(0, Minimap:GetFrameLevel() - 1))
        A.Panel(box, 0.9)
        local rim = CreateFrame("Frame", nil, Minimap)
        rim:SetAllPoints()
        A.Edge(rim, C.black, 1, 1, "OVERLAY")

        for _, name in ipairs({ "MinimapBorder", "MinimapBorderTop", "MinimapNorthTag", "MinimapCompassTexture", "MiniMapWorldMapButton", "MinimapZoomIn", "MinimapZoomOut", "MinimapZoneTextButton",
            "MiniMapMailBorder", "MiniMapBattlefieldBorder", "MiniMapLFGFrameBorder", "MiniMapTrackingButtonBorder", "MiniMapTrackingBackground", "GameTimeFrame", "MinimapToggleButton" }) do
            A.Kill(_G[name])
        end

        -- годинник приходить з окремим ігровим аддоном і сам себе показує
        local function Clock() if TimeManagerClockButton then A.Kill(TimeManagerClockButton) end end
        Clock()
        A:On("ADDON_LOADED", function(_, name) if name == "Blizzard_TimeManager" then Clock() end end)

        local zone = A.Text(rim, 13, C.text, "CENTER", true)
        zone:SetPoint("TOP", 2, -5); zone:SetWidth(s - 50)
        local function Zone()
            zone:SetText(GetMinimapZoneText())
            local t = GetZonePVPInfo()
            local c = t == "hostile" and C.red or t == "friendly" and C.green or (t == "contested" or t == "combat") and C.brass or t == "sanctuary" and { 0.41, 0.80, 0.94 } or C.text
            zone:SetTextColor(unpack(c))
        end
        A:On("ZONE_CHANGED ZONE_CHANGED_INDOORS ZONE_CHANGED_NEW_AREA PLAYER_ENTERING_WORLD", Zone)

        A.OnPlan(function()
            local s = db.size
            if m:GetWidth() ~= s then m:SetWidth(s); m:SetHeight(s) end
            if MinimapCluster:GetWidth() == s then return end
            MinimapCluster:SetWidth(s); MinimapCluster:SetHeight(s)
            Minimap:SetWidth(s); Minimap:SetHeight(s)
            zone:SetWidth(s - 50)
        end)

        local coords = A.Text(rim, 12, C.text, "CENTER")
        coords:SetPoint("BOTTOM", 0, 5)
        local wait = 0
        rim:SetScript("OnUpdate", function(_, dt)
            wait = wait + dt
            if wait < 0.2 then return end
            wait = 0
            if not db.north or not MouseIsOver(Minimap) or WorldMapFrame:IsShown() then coords:SetText("") return end
            local x, y = GetPlayerMapPosition("player")
            coords:SetText((x > 0 or y > 0) and ("%.1f, %.1f"):format(x * 100, y * 100) or "")
        end)
        A:On("ZONE_CHANGED_NEW_AREA PLAYER_ENTERING_WORLD", function() if not WorldMapFrame:IsShown() then SetMapToCurrentZone() end end)

        Minimap:EnableMouseWheel(true)
        Minimap:SetScript("OnMouseWheel", function(_, d) if d > 0 then MinimapZoomIn:Click() else MinimapZoomOut:Click() end end)
        Minimap:HookScript("OnMouseUp", function(self, button)
            if button == "MiddleButton" then ToggleDropDownMenu(1, nil, MiniMapTrackingDropDown, "cursor", 0, 0) end
        end)

        local function Corner(name, point, x, y, scale)
            local f = _G[name]
            if not f then return end
            f:SetParent(Minimap)
            f:ClearAllPoints()
            f:SetPoint(point, Minimap, point, x, y)
            if scale then f:SetScale(scale) end
        end
        Corner("MiniMapMailFrame", "BOTTOMLEFT", 1, 1)
        MiniMapMailIcon:SetTexture("Interface\\Minimap\\Tracking\\Mailbox")
        Corner("MiniMapBattlefieldFrame", "BOTTOMRIGHT", 0, 0)
        Corner("MiniMapLFGFrame", "BOTTOMRIGHT", 0, 0)
        Corner("MiniMapTracking", "TOPRIGHT", 2, 0, 0.8)
        Corner("MiniMapInstanceDifficulty", "TOPLEFT", 2, -22, 0.8)

        -- Список завдань під картою, поруч із правими панелями
        local right = A.plan.right
        local watch = A:Mover("watch", "Завдання", 210, 30, "TOPRIGHT", -16 - right, -(s + 34))
        local function Watch()
            if WatchFrame:IsUserPlaced() then WatchFrame:SetUserPlaced(false) end
            WatchFrame:ClearAllPoints()
            WatchFrame:SetPoint("TOPRIGHT", watch, "TOPRIGHT")
            WatchFrame:SetHeight(math.max(150, (watch:GetTop() or 600) - 230))
        end
        hooksecurefunc("UIParent_ManageFramePositions", function() A.Safe("watch", Watch) end)
        A.Safe("watch", Watch)
        WatchFrameTitle:SetFont(A.TITLE, 14)
        -- Бій з босом: на місці завдань його рамка
        A:On("INSTANCE_ENCOUNTER_ENGAGE_UNIT PLAYER_REGEN_ENABLED PLAYER_ENTERING_WORLD", function() WatchFrame:SetAlpha(UnitExists("boss1") and A.modules.units.running and 0 or 1) end)
    end,
})
