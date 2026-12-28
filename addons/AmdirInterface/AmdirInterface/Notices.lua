-- Amdir Interface: дрібне, що гра показує сама: смуги дихання, досягнення, червоні написи, і позначки на спорядженні.
local _, A = ...
local C = A.C
local db

local function Breath()
    for i = 1, MIRRORTIMER_NUMTIMERS do
        local name = "MirrorTimer" .. i
        local f, bar, text = _G[name], _G[name .. "StatusBar"], _G[name .. "Text"]
        A.Strip(f)
        bar:ClearAllPoints(); bar:SetPoint("TOP", 0, -2); bar:SetWidth(220); bar:SetHeight(18)
        bar:SetStatusBarTexture(A.BAR)
        A.Fill(bar, "BACKGROUND", C.panel, 0.95):SetAllPoints()
        A.Edge(bar, C.black, 1, 1); A.Shadow(bar)
        text:SetParent(bar); text:SetDrawLayer("OVERLAY")
        text:SetFont(A.TEXT, 12); text:ClearAllPoints(); text:SetPoint("LEFT", 7, 0)
        local left = A.Text(bar, 12, C.text, "RIGHT"); left:SetPoint("RIGHT", -7, 0)
        bar:HookScript("OnValueChanged", function(_, v) left:SetText(A.Clock(math.max(0, v))) end)
    end
    MirrorTimerColors.BREATH = { r = 0.25, g = 0.52, b = 0.85 }
    MirrorTimerColors.EXHAUSTION = { r = 0.80, g = 0.62, b = 0.24 }
end

local function Alerts()
    local m = A:Mover("alerts", "Досягнення", 300, 66, "TOP", 0, -190)
    local function Skin(f)
        if not f or f.amdirSkin then return end
        f.amdirSkin = true
        local n = f:GetName()
        for _, part in ipairs({ "Background", "Glow", "Shine", "IconOverlay", "IconBling", "IconBackfill" }) do local t = _G[n .. part]; if t then t:SetTexture(nil) end end
        local p = CreateFrame("Frame", nil, f)
        p:SetPoint("TOPLEFT", 0, -11); p:SetPoint("BOTTOMRIGHT", 0, 11)
        p:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
        A.Panel(p, 0.96)
        local icon, box = _G[n .. "IconTexture"], CreateFrame("Frame", nil, f)
        box:SetWidth(46); box:SetHeight(46); box:SetPoint("LEFT", p, 10, 0)
        A.Edge(box, C.brass, 1, 1)
        icon:SetParent(box); icon:ClearAllPoints(); icon:SetAllPoints(); A.Crop(icon)
        local head, name = _G[n .. "Unlocked"], _G[n .. "Name"]
        head:SetFont(A.TEXT, 12); head:SetTextColor(unpack(C.mute)); head:SetJustifyH("LEFT")
        head:ClearAllPoints(); head:SetPoint("TOPLEFT", p, 68, -13); head:SetWidth(170)
        name:SetFont(A.TITLE, 15); name:SetTextColor(unpack(C.brass)); name:SetJustifyH("LEFT")
        name:ClearAllPoints(); name:SetPoint("BOTTOMLEFT", p, 68, 13); name:SetWidth(172); name:SetHeight(18)
    end
    hooksecurefunc("AchievementAlertFrame_ShowAlert", function() for i = 1, MAX_ACHIEVEMENT_ALERTS do Skin(_G["AchievementAlertFrame" .. i]) end end)
    -- гра ставить їх над розіграшем здобичі, а той у нас може бути під верхнім краєм екрана
    local function Place()
        local up = (select(2, m:GetCenter()) or 0) < UIParent:GetHeight() / 2
        local last = m
        for i = 1, MAX_ACHIEVEMENT_ALERTS do
            local f = _G["AchievementAlertFrame" .. i]
            if f and f:IsShown() then
                f:ClearAllPoints()
                if last == m then f:SetPoint("CENTER", m) else f:SetPoint(up and "BOTTOM" or "TOP", last, up and "TOP" or "BOTTOM", 0, up and -14 or 14) end
                last = f
            end
        end
        local f = DungeonCompletionAlertFrame1
        f:ClearAllPoints()
        if last == m then f:SetPoint("CENTER", m) else f:SetPoint(up and "BOTTOM" or "TOP", last, up and "TOP" or "BOTTOM", 0, 0) end
    end
    hooksecurefunc("AchievementAlertFrame_FixAnchors", Place)
    hooksecurefunc("DungeonCompletionAlertFrame_FixAnchors", Place)
end

local function Errors()
    local skip = {}
    for _, k in ipairs({ "ERR_ABILITY_COOLDOWN", "ERR_SPELL_COOLDOWN", "ERR_ITEM_COOLDOWN", "ERR_OUT_OF_RAGE", "ERR_OUT_OF_ENERGY", "ERR_OUT_OF_FOCUS", "ERR_OUT_OF_RUNIC_POWER", "ERR_OUT_OF_RUNES",
        "SPELL_FAILED_SPELL_IN_PROGRESS", "SPELL_FAILED_NOT_READY", "SPELL_FAILED_NO_COMBO_POINTS", "ERR_POTION_COOLDOWN" }) do if _G[k] then skip[_G[k]] = true end end
    UIErrorsFrame:SetFont(A.TEXT, 15, "OUTLINE")
    UIErrorsFrame:UnregisterEvent("UI_ERROR_MESSAGE")
    A:On("UI_ERROR_MESSAGE", function(_, text)
        if text and not (db.quiet and InCombatLockdown() and skip[text]) then UIErrorsFrame:AddMessage(text, 0.95, 0.40, 0.34, 1) end
    end)
end

---------------------------------------------------------------------------------------------------
-- Цятка на речі без чарів чи каменя. Лише на найвищому рівні й на добрих речах.

local CHARM = { [1] = true, [3] = true, [5] = true, [7] = true, [8] = true, [9] = true, [10] = true, [15] = true, [16] = true, [17] = true }
local function Lacks(slot)
    local link = GetInventoryItemLink("player", slot)
    if not link or slot == 4 or slot == 19 then return end
    local id, charm, a, b, c = link:match("item:(%d+):(%d+):(%d+):(%d+):(%d+)")
    local _, _, quality, _, _, _, _, _, equip = GetItemInfo(link)
    if not id or not quality or quality < 3 or quality == 7 then return end
    local sockets, gems = 0, 0
    -- рахуємо в «чистої» речі: гнізда разом із заповненими
    for k, n in pairs(GetItemStats("item:" .. id) or {}) do if k:find("^EMPTY_SOCKET") then sockets = sockets + n end end
    for _, g in ipairs({ a, b, c }) do if g ~= "0" then gems = gems + 1 end end
    return CHARM[slot] and charm == "0" and equip ~= "INVTYPE_HOLDABLE", gems < sockets
end
local function Marks()
    hooksecurefunc("PaperDollItemSlotButton_Update", function(b)
        local slot = b:GetID()
        if slot < 1 or slot > 18 or not b:GetName():find("^Character") then return end
        local charm, gem
        if db.marks and UnitLevel("player") >= MAX_PLAYER_LEVEL then charm, gem = Lacks(slot) end
        local dot = b.amdirDot
        if not (charm or gem) then if dot then dot:Hide() end return end
        if not dot then
            dot = CreateFrame("Frame", nil, b)
            dot:SetWidth(7); dot:SetHeight(7); dot:SetPoint("TOPRIGHT", -2, -2); dot:SetFrameLevel(b:GetFrameLevel() + 3)
            A.Fill(dot, "ARTWORK", C.red):SetAllPoints(); A.Edge(dot, C.black, 1, 1)
            b.amdirDot = dot
            b:HookScript("OnEnter", function()
                if not dot:IsShown() or not GameTooltip:IsOwned(b) then return end
                if dot.charm then GameTooltip:AddLine("Немає чарів", unpack(C.red)) end
                if dot.gem then GameTooltip:AddLine("Є порожнє гніздо для каменя", unpack(C.red)) end
                GameTooltip:Show()
            end)
        end
        dot.charm, dot.gem = charm, gem
        dot:Show()
    end)
    A.RefreshMarks = function()
        for _, n in ipairs({ "Head", "Shoulder", "Chest", "Legs", "Feet", "Wrist", "Hands", "Back", "MainHand", "SecondaryHand", "Neck", "Waist", "Finger0", "Finger1", "Trinket0", "Trinket1", "Ranged" }) do
            PaperDollItemSlotButton_Update(_G["Character" .. n .. "Slot"])
        end
    end
    A.RefreshMarks()
end

A:Module("notices", {
    name = "Сповіщення", tip = "Смуги дихання, досягнення й червоні написи у нашому вигляді. Досягнення можна пересунути.",
    options = {
        { key = "breath", type = "switch", text = "Смуги дихання й утоми", default = true, reload = true },
        { key = "alerts", type = "switch", text = "Вікна досягнень", default = true, reload = true },
        { key = "errors", type = "switch", text = "Червоні написи", default = true, reload = true },
        { key = "quiet", type = "switch", text = "У бою без «ще не готово»", default = true, tip = "Ховає в бою написи про відновлення й нестачу люті, енергії чи рун. Решта лишається." },
        { key = "marks", type = "switch", text = "Цятка на речі без чарів", default = true, apply = "RefreshMarks", tip = "Маленька червона цятка у вікні персонажа, якщо на речі немає чарів або порожнє гніздо. Лише на найвищому рівні." },
    },
    Enable = function(_, d)
        db = d
        if d.breath then Breath() end
        if d.alerts then Alerts() end
        if d.errors then Errors() end
        Marks()
    end,
})
