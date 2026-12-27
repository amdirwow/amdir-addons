-- Amdir Interface: звіт лічильника текстом у буфер обміну, щоб вставити в Discord.
local _, A = ...
local C = A.C

---------------------------------------------------------------------------------------------------
-- Буфер: пише його лише клієнт Amdir (AMD_CopyText). Без нього - вікно з виділеним текстом, лишається Ctrl+C.

local box
function A.CopyText(text, what)
    if AMD_CopyText and AMD_CopyText(text) == 1 then A.Print((what or "Текст") .. ": скопійовано. Встав через Ctrl+V.") return end
    if not box then
        box = CreateFrame("Frame", "AmdirInterfaceCopy", UIParent)
        box:SetWidth(560); box:SetHeight(360); box:SetPoint("CENTER", 0, 60)
        box:SetFrameStrata("FULLSCREEN_DIALOG"); box:EnableMouse(true); box:SetMovable(true); box:SetClampedToScreen(true)
        box:RegisterForDrag("LeftButton"); box:SetScript("OnDragStart", box.StartMoving); box:SetScript("OnDragStop", box.StopMovingOrSizing)
        A.Panel(box, 0.98); A.Shadow(box, 10)
        box.title = A.Text(box, 16, C.brass, "LEFT", true); box.title:SetPoint("TOPLEFT", 14, -10)
        local hint = A.Text(box, 12, C.mute); hint:SetPoint("BOTTOMLEFT", 14, 12)
        hint:SetText("Текст уже виділено: натисни Ctrl+C, і вікно закриється.")
        A.Button(box, 22, 22, "x", function() box:Hide() end):SetPoint("TOPRIGHT", -8, -8)
        local s = CreateFrame("ScrollFrame", "AmdirInterfaceCopyScroll", box)
        s:SetPoint("TOPLEFT", 14, -40); s:SetPoint("BOTTOMRIGHT", -14, 36)
        A.Fill(s, "BACKGROUND", C.black, 0.4):SetAllPoints()
        s:EnableMouseWheel(true)
        s:SetScript("OnMouseWheel", function(_, d) s:SetVerticalScroll(math.max(0, math.min(s:GetVerticalScrollRange(), s:GetVerticalScroll() - d * 40))) end)
        local e = CreateFrame("EditBox", "AmdirInterfaceCopyText", s)
        e:SetMultiLine(true); e:SetFont(A.TEXT, 12); e:SetTextColor(unpack(C.text)); e:SetWidth(532); e:SetHeight(280); e:SetTextInsets(6, 6, 4, 4)
        e:SetAutoFocus(true); e:SetMaxLetters(0)
        s:SetScrollChild(e)
        e:SetScript("OnEscapePressed", function() box:Hide() end)
        e:SetScript("OnTextChanged", function(_, user) if user then e:SetText(box.text); e:HighlightText() end end) -- випадкова клавіша не зіпсує звіт
        -- закриваємо, коли відпустили Ctrl після C: клієнт уже скопіював
        -- поле введення не каже, яку клавішу натиснули, тому дивимось лише на Ctrl
        box:SetScript("OnUpdate", function()
            local down = IsControlKeyDown()
            if box.ctrl and not down and GetTime() - box.ctrl > 0.05 then box:Hide() end
            box.ctrl = down and (box.ctrl or GetTime()) or nil
        end)
        box:SetScript("OnHide", function() box.ctrl = nil end)
        e:SetScript("OnMouseUp", function() e:HighlightText() end)
        box.edit = e
        tinsert(UISpecialFrames, "AmdirInterfaceCopy")
    end
    box.text = text
    box.title:SetText(what or "Копіювання")
    box:Show()
    box.edit:SetText(text); box.edit:SetFocus(); box.edit:HighlightText()
end

---------------------------------------------------------------------------------------------------
-- Рядки режиму Skada без вікна: { { name, value, text }, ... } від найбільшого

function A.MeterRows(id, set, win)
    if not set then return {} end
    local mode, inner, boss, key = nil, nil, nil, nil
    if id == "boss" then
        boss, _, key = A.MeterBoss(set)
        mode = A.MeterMode("Enemy Damage Taken")
        inner = mode and mode.metadata and mode.metadata.click1
        if not boss or not inner then return {} end
    else mode = A.MeterMode(id) end
    if not mode then return {} end
    local w = Skada.Window.new(true)
    local ok, err = pcall(function()
        if inner then inner:Enter(w, key or boss, boss); inner:Update(w, set) else mode:Update(w, set) end
    end)
    if not ok then geterrorhandler()(err) return {} end
    local list = {}
    for _, d in ipairs(w.dataset) do
        if d.id and not d.ignore and d.label then
            local clean = tostring(d.valuetext or d.value or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            list[#list + 1] = { name = d.label, value = d.value or 0, text = clean, class = d.class }
        end
    end
    if not (mode.metadata and mode.metadata.ordersort) then table.sort(list, function(a, b) if a.value == b.value then return a.name < b.name end return a.value > b.value end) end
    return list, boss
end

local PARTS = {
    { "damage", "Шкода", "Damage" }, { "boss", "Шкода по босу", "boss" }, { "heal", "Зцілення", "Absorbs and Healing" },
    { "taken", "Отримана шкода", "Damage Taken" }, { "kicks", "Переривання", "Interrupts" }, { "dispels", "Розсіювання", "Dispels" }, { "deaths", "Смерті", "Deaths" },
    { "tops", "Топи", "Amdir Tops" },
}
local function Letters(s) return select(2, s:gsub("[^\128-\191]", "")) end

function A.MeterReport(win)
    local db, set = A.db.meter, win:GetSelectedSet()
    if not set then A.Print("немає бою, який можна скопіювати.") return end
    local out, titles = { "**" .. Skada:GetSetLabel(set):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") .. "**" }, {}
    for _, p in ipairs(PARTS) do if db["copy_" .. p[1]] then
        local rows, boss = A.MeterRows(p[3], set, win)
        if #rows > 0 then
            titles[#titles + 1] = p[2]:lower()
            local lines, wide, n = {}, 0, math.min(#rows, p[1] == "tops" and 99 or db.copyrows)
            for i = 1, n do wide = math.max(wide, Letters(rows[i].name)) end
            for i = 1, n do
                local r = rows[i]
                if p[1] == "tops" then lines[i] = r.text == "" and r.name or r.name .. (" "):rep(wide - Letters(r.name) + 2) .. r.text
                else lines[i] = ("%2d. %s%s%s"):format(i, r.name, (" "):rep(wide - Letters(r.name) + 2), r.text) end
            end
            out[#out + 1] = (boss and p[2] .. ": " .. boss or p[2]) .. "\n```\n" .. table.concat(lines, "\n") .. "\n```"
        end
    end end
    if #out == 1 then A.Print("у цьому бою ще немає того, що обрано для копіювання.") return end
    return table.concat(out, "\n")
end
function A.CopyMeter(win)
    local text = A.MeterReport(win)
    if not text then return end
    A.CopyText(text, "Звіт")
    if Letters(text) > 2000 then A.Print("звіт довший за 2000 знаків, Discord покладе його файлом. Правий клік по кнопці: менше рядків або таблиць.") end
end

-- Меню: що копіювати. Спільне для кнопки над вікном і для шестерні Skada.
local function CopyMenu(level, win)
    local db, i = A.db.meter, UIDropDownMenu_CreateInfo()
    i.text, i.notCheckable, i.func = "Копіювати зараз", 1, function() CloseDropDownMenus(); A.CopyMeter(win) end
    UIDropDownMenu_AddButton(i, level)
    i = UIDropDownMenu_CreateInfo(); i.text, i.isTitle, i.notCheckable = "Що саме", 1, 1
    UIDropDownMenu_AddButton(i, level)
    for _, p in ipairs(PARTS) do
        local k = "copy_" .. p[1]
        i = UIDropDownMenu_CreateInfo()
        i.text, i.checked, i.keepShownOnClick, i.func = p[2], db[k], 1, function() db[k] = not db[k] end
        UIDropDownMenu_AddButton(i, level)
    end
    i = UIDropDownMenu_CreateInfo(); i.text, i.isTitle, i.notCheckable = "Скільки рядків", 1, 1
    UIDropDownMenu_AddButton(i, level)
    for _, n in ipairs({ 5, 10, 25, 40 }) do
        i = UIDropDownMenu_CreateInfo()
        i.text, i.checked, i.func = n == 40 and "Усі" or tostring(n), db.copyrows == n, function() db.copyrows = n; CloseDropDownMenus() end
        UIDropDownMenu_AddButton(i, level)
    end
end
local drop
function A.CopyMenu(owner, win)
    drop = drop or CreateFrame("Frame", "AmdirInterfaceCopyMenu", UIParent, "UIDropDownMenuTemplate")
    drop.displayMode = "MENU"
    drop.initialize = function(_, level) if level then CopyMenu(level, win) end end
    ToggleDropDownMenu(1, nil, drop, owner, 0, 0)
end
-- Наші пункти в меню шестерні (Skada/Core/Menus.lua кличе цю функцію)
function A.MeterMenu(win, level, value)
    if level == 2 and value == "amdircopy" then CopyMenu(level, win) return true end
    if level ~= 1 or not win then return end
    local i = UIDropDownMenu_CreateInfo()
    i.text, i.notCheckable, i.hasArrow, i.value, i.func = "Копіювати звіт", 1, 1, "amdircopy", function() CloseDropDownMenus(); A.CopyMeter(win) end
    UIDropDownMenu_AddButton(i, level)
    if A.LooseMeter then
        i = UIDropDownMenu_CreateInfo()
        i.text, i.notCheckable, i.func = A.db.meter.loose and "Повернути вікно на місце" or "Відкріпити вікно", 1, function() A.LooseMeter(not A.db.meter.loose) end
        UIDropDownMenu_AddButton(i, level)
    end
end
