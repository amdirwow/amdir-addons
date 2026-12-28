-- Amdir Interface: рядок відомостей під панелями та смуга досвіду.
local _, A = ...
local C = A.C

local function Friends()
    local on = 0
    for i = 1, GetNumFriends() do if select(5, GetFriendInfo(i)) then on = on + 1 end end
    return on
end
local function Guild()
    local on = 0
    if IsInGuild() then for i = 1, GetNumGuildMembers(true) do if select(9, GetGuildRosterInfo(i)) then on = on + 1 end end end
    return on
end
local function Durability()
    local low = 1
    for i = 1, 18 do
        local cur, max = GetInventoryItemDurability(i)
        if cur and max > 0 then low = math.min(low, cur / max) end
    end
    return low
end
-- Сагайдаки й сумки для трав чи руди рахуємо окремо: звичайна річ туди не ляже.
local function Slots()
    local free, all, other = 0, 0, {}
    for i = 0, NUM_BAG_SLOTS do
        local n, kind = GetContainerNumFreeSlots(i)
        local size = GetContainerNumSlots(i)
        if size > 0 then
            if (kind or 0) == 0 then free, all = free + n, all + size
            else other[#other + 1] = { GetBagName(i) or "?", n, size } end
        end
    end
    return free, all, other
end
local start

-- Меню під правою кнопкою на AI
function A.MainMenu(owner)
    local bars = #A.bars > 0
    local items = { { A.unlocked and "Завершити редагування" or "Редагувати панелі", function() A:Unlock() end } }
    if bars then items[#items + 1] = { "Призначити клавіші", function() A:Unlock(false); A:Keys(true) end } end
    if bars and next(A.db.bars.gone) then items[#items + 1] = { "Показати сховані панелі", function() wipe(A.db.bars.gone); A.SetGone("", false) end } end
    if A.FoldMeter then items[#items + 1] = { A.db.meter.folded and "Розгорнути лічильник" or "Згорнути лічильник", function() A.FoldMeter(not A.db.meter.folded) end } end
    if AmdirTaunt then items[#items + 1] = { "Перехоплення агро", AmdirTaunt.Toggle } end
    if AmdirPally and AmdirPally.db then items[#items + 1] = { "PallyPower", function() AmdirPally.Toggle("plan") end } end
    if AmdirRaids and AmdirRaids.db then items[#items + 1] = { "Рейди гільдії", function() AmdirRaids.Toggle() end } end
    items[#items + 1] = { "Меню чату", function() A.ChatMenu(owner) end }
    items[#items + 1] = { "Усі налаштування", function() A:ToggleOptions() end }
    A.Menu(owner, "Amdir Interface", items)
end

A:Module("info", {
    name = "Рядок відомостей", tip = "Кадри й затримка, міцність, золото, вільні місця в сумках, друзі, гільдія, час. Кожне натискається.",
    options = {
        { key = "xp", type = "switch", text = "Смуга досвіду або репутації", default = true, reload = true },
        { key = "w", default = 0 }, -- 0 - як у чату
        { key = "stick", type = "switch", text = "Приклеїти до чату", default = true, apply = "RefreshInfo", tip = "Стоїть рівно під чатом і завжди такої самої ширини. Рухаються вони разом." },
        { key = "server", type = "switch", text = "Серверний час", default = true },
    },
    Enable = function(_, db)
        local w = A.plan.info.w
        local tight, tiny = w < 420, w < 300 -- під вузьким чатом коротші написи
        local m = A:Mover("info", "Відомості", w, 20, "BOTTOM", 0, 5)
        local f = CreateFrame("Frame", "AmdirInterfaceInfo", UIParent)
        f:SetAllPoints(m)
        A.Panel(f, 0.85)
        local cells = {}
        local function Cell(share, get, tip, click)
            local b = CreateFrame("Button", nil, f)
            b:RegisterForClicks("AnyUp")
            b:SetHeight(20)
            b.text = A.Text(b, 11, C.text, "CENTER")
            b.text:SetPoint("CENTER")
            b.share, b.get = share, get
            b:SetScript("OnEnter", function(self)
                self.text:SetTextColor(1, 0.86, 0.52)
                GameTooltip:SetOwner(self, "ANCHOR_TOP", 0, 6)
                tip(GameTooltip)
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function(self) self.text:SetTextColor(unpack(C.text)); GameTooltip:Hide() end)
            b:SetScript("OnClick", click)
            cells[#cells + 1] = b
        end
        local function Mark(v, good, bad) return v >= good and "|cff7ddc6a" or v >= bad and "|cffd6a13d" or "|cfff26657" end

        Cell(0.21, function()
            local fps, ping = math.floor(GetFramerate() + 0.5), select(3, GetNetStats())
            return Mark(fps, 50, 25) .. fps .. (tight and "|r  " or "|r к/с  ") .. Mark(-ping, -120, -300) .. ping .. "|r мс"
        end, function(t)
            t:AddLine("Кадри за секунду й затримка", 1, 1, 1)
            t:AddLine("Пам'ять аддонів", 0.84, 0.63, 0.24)
            UpdateAddOnMemoryUsage()
            local list = {}
            for i = 1, GetNumAddOns() do if IsAddOnLoaded(i) then list[#list + 1] = { (GetAddOnInfo(i)), GetAddOnMemoryUsage(i) } end end
            table.sort(list, function(a, b) return a[2] > b[2] end)
            for i = 1, math.min(10, #list) do t:AddDoubleLine(list[i][1], ("%.1f МБ"):format(list[i][2] / 1024), 0.75, 0.78, 0.84, 0.93, 0.91, 0.85) end
            t:AddLine("Натисни, щоб прибрати зайве з пам'яті", 0.56, 0.60, 0.68)
        end, function() local was = collectgarbage("count"); collectgarbage(); A.Print(("звільнено %.1f МБ"):format((was - collectgarbage("count")) / 1024)) end)

        Cell(0.12, function() local d = Durability(); return Mark(d, 0.6, 0.25) .. math.floor(d * 100) .. "%|r" end,
            function(t) t:AddLine("Міцність спорядження", 1, 1, 1); t:AddLine("Показано найгіршу річ", 0.75, 0.78, 0.84) end, function() ToggleCharacter("PaperDollFrame") end)

        Cell(0.19, function()
            local v = GetMoney()
            return v >= 10000 and A.Gold(v) or A.Money(v)
        end, function(t)
            t:AddLine("Золото", 1, 1, 1)
            local diff = GetMoney() - (start or GetMoney())
            t:AddDoubleLine("За цей вхід", (diff < 0 and "-" or "") .. A.Money(math.abs(diff)), 0.75, 0.78, 0.84, 1, 1, 1)
            local realm, sum, list = GetRealmName(), 0, {}
            for name, v in pairs(AmdirInterfaceDB.gold and AmdirInterfaceDB.gold[realm] or {}) do sum = sum + v[1]; list[#list + 1] = { name, v[1], v[2] } end
            table.sort(list, function(a, b) return a[2] > b[2] end)
            for _, v in ipairs(list) do local r, g, b = A.ClassColor(v[3]); t:AddDoubleLine(v[1], A.Money(v[2]), r, g, b, 1, 1, 1) end
            t:AddDoubleLine("Разом", A.Money(sum), 0.84, 0.63, 0.24, 1, 1, 1)
        end, function() ToggleBackpack() end)

        Cell(0.10, function()
            local free, all = Slots()
            return "|TInterface\\Buttons\\Button-Backpack-Up:13:13:0:0|t " .. Mark(free, math.min(10, all / 4), 4) .. free .. "|r"
        end, function(t)
            local free, all, other = Slots()
            t:AddLine("Вільні місця в сумках", 1, 1, 1)
            t:AddDoubleLine("Звичайні сумки", free .. " з " .. all, 0.75, 0.78, 0.84, 1, 1, 1)
            for _, v in ipairs(other) do t:AddDoubleLine(v[1], v[2] .. " з " .. v[3], 0.75, 0.78, 0.84, 1, 1, 1) end
            t:AddLine("Натисни, щоб відкрити сумку", 0.56, 0.60, 0.68)
        end, function() ToggleBackpack() end)

        Cell(0.14, function() return (tight and "Др " or "Друзі ") .. Friends() end, function(t)
            t:AddLine("Друзі в грі", 1, 1, 1)
            for i = 1, GetNumFriends() do
                local name, level, _, area, on = GetFriendInfo(i)
                if on then t:AddDoubleLine(name .. " " .. level, area, 0.93, 0.91, 0.85, 0.56, 0.60, 0.68) end
            end
        end, function() ToggleFriendsFrame(1) end)

        Cell(0.16, function() return IsInGuild() and (tight and "Гі " or "Гільдія ") .. Guild() or tight and "Гі -" or "Без гільдії" end, function(t)
            t:AddLine(GetGuildInfo("player") or "Гільдії немає", 1, 1, 1)
            local n = 0
            if IsInGuild() then for i = 1, GetNumGuildMembers(true) do
                local name, _, _, level, _, zone, _, _, on, _, class = GetGuildRosterInfo(i)
                if on and n < 30 then n = n + 1; local r, g, b = A.ClassColor(class); t:AddDoubleLine(name .. " " .. level, zone or "", r, g, b, 0.56, 0.60, 0.68) end
            end end
        end, function() if IsInGuild() then ToggleFriendsFrame(3) end end)

        Cell(0.12, function() if db.server then return ("%02d:%02d"):format(GetGameTime()) end return date("%H:%M") end, function(t)
            t:AddLine("Час", 1, 1, 1)
            t:AddDoubleLine("Сервер", ("%02d:%02d"):format(GetGameTime()), 0.75, 0.78, 0.84, 1, 1, 1)
            t:AddDoubleLine("Твій", date("%H:%M"), 0.75, 0.78, 0.84, 1, 1, 1)
            for i = 1, GetNumSavedInstances() do
                local name, _, reset, _, locked, _, _, raid, players = GetSavedInstanceInfo(i)
                if locked and raid then t:AddDoubleLine(name .. " " .. players, A.Clock(reset), 0.84, 0.63, 0.24, 0.93, 0.91, 0.85) end
            end
            t:AddLine("Натисни - календар, правою - годинник", 0.56, 0.60, 0.68)
        end, function(_, button) if button == "RightButton" then ToggleTimeManager() else ToggleCalendar() end end)

        Cell(0.06, function() return A.Hex(unpack(C.brass)) .. "AI|r" end, function(t) t:AddLine("Amdir Interface", 1, 1, 1); t:AddLine("Лівий клік - налаштування, правий - меню", 0.75, 0.78, 0.84) end, function(b, button) if button == "RightButton" then A.MainMenu(b) else A:ToggleOptions() end end)
        A.aiCell = cells[#cells]

        if tiny then for i, b in ipairs(cells) do if i == 5 or i == 6 then b.share = 0; b:Hide() end end end
        local sum = 0
        for _, b in ipairs(cells) do sum = sum + b.share end
        for _, b in ipairs(cells) do b.share = b.share / sum end
        local function Fit()
            local w, x = m:GetWidth(), 0
            tight = w < 420
            for _, b in ipairs(cells) do b:SetWidth(math.max(1, w * b.share)); b:SetPoint("LEFT", x, 0); x = x + w * b.share end
        end
        Fit()
        A.OnPlan(Fit)
        function A.RefreshInfo() A.Safe("info", A.Relayout) end
        local wait = 1
        f:SetScript("OnUpdate", function(_, dt)
            wait = wait + dt
            if wait < 1 then return end
            wait = 0
            for _, b in ipairs(cells) do b.text:SetText(b.get()) end
        end)
        A:On("PLAYER_ENTERING_WORLD PLAYER_MONEY", function()
            start = start or GetMoney()
            local realm = GetRealmName()
            AmdirInterfaceDB.gold = AmdirInterfaceDB.gold or {}
            AmdirInterfaceDB.gold[realm] = AmdirInterfaceDB.gold[realm] or {}
            AmdirInterfaceDB.gold[realm][UnitName("player")] = { GetMoney(), A.CLASS }
        end)
        A:On("PLAYER_ENTERING_WORLD", function() if IsInGuild() then GuildRoster() end; ShowFriends() end)

        if not db.xp then return end
        local bar = A.StatusBar(UIParent)
        bar:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, 4); bar:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 0, 4)
        bar:SetHeight(4)
        A.Edge(bar, C.black, 1, 1)
        local rest = A.Fill(bar, "BORDER", { 0.30, 0.45, 0.85 }, 0.45)
        rest:SetPoint("TOPLEFT"); rest:SetHeight(4)
        bar:EnableMouse(true)
        bar:SetHitRectInsets(0, 0, -3, -3)
        local label
        local function XP()
            local name, _, min, max, v = GetWatchedFactionInfo()
            rest:Hide()
            if name then
                local c = FACTION_BAR_COLORS[select(2, GetWatchedFactionInfo())] or { r = 0.5, g = 0.5, b = 0.5 }
                bar:SetMinMaxValues(0, math.max(1, max - min)); bar:SetValue(v - min); bar:SetStatusBarColor(c.r, c.g, c.b)
                label = { name, _G["FACTION_STANDING_LABEL" .. select(2, GetWatchedFactionInfo())] .. ", " .. (v - min) .. " / " .. (max - min) }
                bar:Show()
            elseif UnitLevel("player") < MAX_PLAYER_LEVEL then
                local cur, top, extra = UnitXP("player"), math.max(1, UnitXPMax("player")), GetXPExhaustion() or 0
                bar:SetMinMaxValues(0, top); bar:SetValue(cur); bar:SetStatusBarColor(unpack(C.brass))
                if extra > 0 then rest:SetWidth(math.max(1, w * math.min(1, (cur + extra) / top))); rest:Show() end
                label = { "Досвід", ("%s / %s (%d%%)"):format(A.Short(cur), A.Short(top), cur / top * 100) .. (extra > 0 and "\nВідпочинок: " .. A.Short(extra) or "") }
                bar:Show()
            else bar:Hide() end
        end
        bar:SetScript("OnEnter", function(self) if label then A.Tip(self, label[1], label[2]) end end)
        bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
        A:On("PLAYER_ENTERING_WORLD PLAYER_XP_UPDATE PLAYER_LEVEL_UP UPDATE_EXHAUSTION UPDATE_FACTION", XP)
        XP()
    end,
})
