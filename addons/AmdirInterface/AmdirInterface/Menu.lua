-- Amdir Interface: пункти меню гравця, які гра дозволяє лише своїм кнопкам (фокус, головний танк, ціль).
-- Поверх такого пункту кладемо захищену кнопку: клік робить саме вона, і гра нічого не забороняє.
local _, A = ...

local function Macro(slash, back) return function(_, who) return "macro", (_G[slash] or back) .. (who and " " .. who or "") end end
local ACTIONS = {
    SET_FOCUS = function(unit) if unit then return "focus" end end,
    CLEAR_FOCUS = function() return "macro", SLASH_CLEARFOCUS1 or "/clearfocus" end,
    RAID_MAINTANK = Macro("SLASH_MAINTANKON1", "/mt"),
    RAID_MAINASSIST = Macro("SLASH_MAINASSISTON1", "/ma"),
    TARGET = Macro("SLASH_TARGET_EXACT1", "/targetexact"),
}
local covers, ready = {}, nil

local function Cover(i)
    local c = covers[i]
    if c then return c end
    c = CreateFrame("Button", "AmdirInterfaceMenuAction" .. i, UIParent, "SecureActionButtonTemplate")
    c:SetFrameStrata("TOOLTIP")
    c:RegisterForClicks("LeftButtonUp")
    c:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    c:SetScript("OnEnter", function() UIDropDownMenu_StopCounting(DropDownList1) end)
    c:SetScript("OnLeave", function() UIDropDownMenu_StartCounting(DropDownList1) end)
    c:SetScript("PostClick", function() CloseDropDownMenus() end)
    c:Hide()
    covers[i] = c
    return c
end
local function Clear()
    if InCombatLockdown() then return end
    for _, c in ipairs(covers) do c:Hide() end
end

local function Place(level)
    if (level or 1) ~= 1 then return end
    Clear()
    local list, menu = DropDownList1, UIDROPDOWNMENU_INIT_MENU
    if not list:IsShown() or not menu then return end
    if type(menu) == "string" then menu = _G[menu] end
    local used, k = 0, list:GetEffectiveScale() / UIParent:GetEffectiveScale()
    for i = 1, list.numButtons or 0 do
        local b = _G["DropDownList1Button" .. i]
        local Get = b and b:IsShown() and b.func == UnitPopup_OnClick and ACTIONS[b.value]
        if Get then
            local who = menu.name and menu.server and menu.server ~= "" and menu.name .. "-" .. menu.server or menu.name
            local kind, text = Get(menu.unit, who)
            if InCombatLockdown() then
                -- у бою гра не дає ні показати, ні пересунути захищену кнопку
                b:Disable()
                b:SetText(b.value == "SET_FOCUS" and "Фокус: Shift+клік по рамці" or b:GetText() .. " (після бою)")
            elseif kind and b:GetLeft() then
                used = used + 1
                local c = Cover(used)
                c:SetAttribute("type", kind)
                c:SetAttribute("unit", menu.unit)
                c:SetAttribute("macrotext", text)
                c:ClearAllPoints()
                c:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", b:GetLeft() * k, b:GetBottom() * k)
                c:SetWidth(b:GetWidth() * k); c:SetHeight(b:GetHeight() * k)
                c:Show()
            end
        end
    end
end

function A.SafeMenu()
    if ready then return end
    ready = true
    hooksecurefunc("ToggleDropDownMenu", Place)
    DropDownList1:HookScript("OnHide", Clear)
    -- подія приходить ще до заборони, тож устигаємо все прибрати
    A:On("PLAYER_REGEN_DISABLED", function() for _, c in ipairs(covers) do c:Hide() end; if DropDownList1:IsShown() then CloseDropDownMenus() end end)
    -- ці пункти стосуються ігрової рамки фокуса, а її замінено
    for i = #UnitPopupMenus.FOCUS, 1, -1 do local v = UnitPopupMenus.FOCUS[i]; if v == "LOCK_FOCUS_FRAME" or v == "UNLOCK_FOCUS_FRAME" then tremove(UnitPopupMenus.FOCUS, i) end end
end

-- Якщо гра все ж щось заборонила, кажемо в чаті що саме, а не лякаємо вікном "вимкнути модифікацію".
local told = {}
A:On("ADDON_ACTION_FORBIDDEN", function(_, name, func)
    if name ~= "AmdirInterface" then return end
    A.After("forbidden", 0, function() StaticPopup_Hide("ADDON_ACTION_FORBIDDEN") end)
    if told[func] then return end
    told[func] = true
    A.Print("гра не дозволила аддону дію " .. tostring(func) .. ". Напиши нам, що ти натиснув, і ми виправимо.")
end)
