-- Amdir Interface: топи за ролями (вкладка лічильника) і вікно роздачі триньок.
local _, A = ...
local C = A.C
local db

local KINDS = { { "ranged", "РДД", "Ability_Marksmanship" }, { "melee", "МДД", "Ability_MeleeDamage" }, { "heal", "Хіли", "Spell_Holy_FlashHeal" } }
local SPEC = { -- спек за нумерацією Skada
    [70] = "melee", [71] = "melee", [72] = "melee", [103] = "melee", [251] = "melee", [252] = "melee", [250] = "melee", [259] = "melee", [260] = "melee", [261] = "melee", [263] = "melee",
    [62] = "ranged", [63] = "ranged", [64] = "ranged", [102] = "ranged", [253] = "ranged", [254] = "ranged", [255] = "ranged", [258] = "ranged", [262] = "ranged", [265] = "ranged", [266] = "ranged", [267] = "ranged",
    [65] = "heal", [105] = "heal", [256] = "heal", [257] = "heal", [264] = "heal", [66] = "tank", [73] = "tank", [104] = "tank",
}
local CLASS = { ROGUE = "melee", WARRIOR = "melee", DEATHKNIGHT = "melee", MAGE = "ranged", WARLOCK = "ranged", HUNTER = "ranged" }

local function Kind(name, a)
    if db.kinds[name] then return db.kinds[name] end
    if a.role == "TANK" then return "tank" end
    if a.role == "HEALER" then return "heal" end
    if SPEC[a.spec] then return SPEC[a.spec] end
    if CLASS[a.class] then return CLASS[a.class] end
    -- таланти ще не прочитались: судимо з того, що робив
    if a:GetAbsorbHeal() > a:GetDamage() then return "heal" end
    if a.class == "PRIEST" then return "ranged" end
    if a.class == "PALADIN" then return "melee" end
    local swing = a.damagespells and (a.damagespells[6603] or a.damagespells["6603"])
    return swing and (swing.amount or 0) > a:GetDamage() * 0.1 and "melee" or "ranged"
end

-- { ranged = { {name, class, value}, ... }, melee = ..., heal = ... }, від найбільшого
function A.Tops(set)
    local out, boss = { ranged = {}, melee = {}, heal = {}, tank = {} }, nil
    if not set or not set.actors then return out end
    if db.by == "boss" then
        local rows, name = A.MeterRows("boss", set)
        if name and #rows > 0 then boss = {}; for _, r in ipairs(rows) do boss[r.name] = r.value end end
    end
    for name, a in pairs(set.actors) do
        if not a.enemy and not a.fake and a.class and RAID_CLASS_COLORS[a.class] then
            local k = Kind(name, a)
            local v = k == "heal" and a:GetAbsorbHeal() or boss and (boss[name] or 0) or k ~= "heal" and not boss and a:GetDamage() or 0
            if v > 0 then tinsert(out[k], { name = name, class = a.class, value = v, role = a.role, spec = a.spec }) end
        end
    end
    for _, l in pairs(out) do table.sort(l, function(a, b) if a.value == b.value then return a.name < b.name end return a.value > b.value end) end
    return out
end

-- Вкладка «Топи»: звичайний режим Skada, тож працюють бої, коліщатко й копіювання
function A.TopsMode()
    if A.MeterMode("Amdir Tops") then return end
    local mode = { moduleName = "Amdir Tops", localeName = "Топи", metadata = { ordersort = true, icon = "Interface\\Icons\\Achievement_Arena_3v3_7" } }
    function mode:Update(win, set)
        win.title = "Топи"
        local tops, nr, time = A.Tops(set), 0, set and math.max(1, Skada:GetSetTime(set)) or 1
        local most = 1
        for _, k in ipairs(KINDS) do if db[k[1]] and tops[k[1]][1] then most = math.max(most, tops[k[1]][1].value) end end
        if win.metadata then win.metadata.maxvalue = most end
        for _, k in ipairs(KINDS) do if db[k[1]] and #tops[k[1]] > 0 then
            nr = nr + 1
            local d = win:nr(nr)
            d.id, d.label, d.value, d.valuetext = "amdir" .. k[1], k[2], 0, ""
            d.icon = "Interface\\Icons\\" .. k[3]
            for i = 1, math.min(db.count, #tops[k[1]]) do
                local r = tops[k[1]][i]
                nr = nr + 1
                d = win:nr(nr)
                d.id, d.label, d.class, d.role, d.spec, d.value = r.name, r.name, r.class, r.role, r.spec, r.value
                d.icon, d.text = nil, i .. ". " .. r.name
                d.valuetext = ("%s (%s)"):format(Skada:FormatNumber(r.value), Skada:FormatNumber(r.value / time))
            end
        end end
    end
    Skada:AddMode(mode)
end

---------------------------------------------------------------------------------------------------
-- Хто вже має триньку. Дізнаємося чотирма шляхами: здобич у чаті, огляд, відповідь аддона гравця, клік рукою.

local PREFIX = "AmdirTrinket"
local box, items, now = nil, {}, nil  -- items: { { link, name, icon }, ... }
local Draw

local function Owned(item) db.owned[item] = db.owned[item] or {}; return db.owned[item] end
local function Mark(name, item, v)
    if not name or not item then return end
    local t = Owned(item)
    if t[name] == v or v and t[name] == false then return end -- «ні», поставлене рукою, автоматика не міняє
    t[name] = v
    if Draw then Draw() end
end
local function IsTrinket(link)
    local name, full, quality, _, _, _, _, _, slot, icon = GetItemInfo(link)
    if name and slot == "INVTYPE_TRINKET" and quality >= 4 then return name, full, icon end
end

local function Mine(link)
    local name = GetItemInfo(link)
    if (GetItemCount(link, true) or 0) > 0 then return true end
    if not name then return false end
    for slot = 13, 14 do local l = GetInventoryItemLink("player", slot); if l and GetItemInfo(l) == name then return true end end
    return (GetItemCount(name, true) or 0) > 0 -- героїчна й звичайна звуться однаково
end
local function Channel() return GetNumRaidMembers() > 0 and "RAID" or GetNumPartyMembers() > 0 and "PARTY" or nil end
local asked = {}
local function Ask(item)
    local id, to = item.link:match("item:(%d+)"), Channel()
    if not id or not to or asked[id] and GetTime() - asked[id] < 20 then return end
    asked[id] = GetTime()
    SendAddonMessage(PREFIX, "?" .. id, to)
end

-- Огляд сусідів по одному: триньки на персонажі. Відкрите вікно огляду не чіпаємо.
local looked, target = {}, nil
local function Units()
    local t = {}
    if GetNumRaidMembers() > 0 then for i = 1, GetNumRaidMembers() do t[#t + 1] = "raid" .. i end
    else t[1] = "player"; for i = 1, GetNumPartyMembers() do t[#t + 1] = "party" .. i end end
    return t
end
local function ReadWorn(unit)
    local name, got = UnitName(unit), false
    for slot = 13, 14 do
        local l = GetInventoryItemLink(unit, slot)
        local item = l and GetItemInfo(l)
        if item then got = true; Mark(name, item, true) end
    end
    return got
end
local function Look()
    if target then if UnitExists(target) and ReadWorn(target) then looked[UnitName(target)] = GetTime() end target = nil end
    if InCombatLockdown() or InspectFrame and InspectFrame:IsShown() then return end
    for _, u in ipairs(Units()) do
        local n = UnitName(u)
        if n and UnitIsUnit(u, "player") then ReadWorn("player")
        elseif n and UnitIsConnected(u) and UnitIsVisible(u) and CanInspect(u) and CheckInteractDistance(u, 1) and GetTime() - (looked[n] or -999) > 300 then
            looked[n] = GetTime() - 270 -- не відповів: спробуємо знов за пів хвилини
            target = u
            NotifyInspect(u)
            return
        end
    end
end

---------------------------------------------------------------------------------------------------
-- Вікно

local function Select(i) now = i; if items[i] then Ask(items[i]) end; if Draw then Draw() end end
local function Add(link, quiet)
    local name, full, icon = IsTrinket(link)
    if not name then return end
    for i, it in ipairs(items) do if it.name == name then if not quiet then Select(i) end return true end end
    tinsert(items, { link = full, name = name, icon = icon })
    if #items > 6 then tremove(items, 1) end
    if db.window ~= "off" and box then box.wanted = true; box:Show() end
    Select(#items)
    return true
end
A.AddTrinket = Add

local function Set()
    if not Skada then return end
    local w = Skada:GetWindows()[1]
    return w and w:GetSelectedSet() or Skada:GetSet("current")
end
-- перші n гравців без цієї триньки; решта - хто стоїть вище, але вже має
local function Choose(list, item)
    local take, skip, t = {}, {}, item and db.owned[item.name] or {}
    for _, r in ipairs(list) do
        if #take >= db.count then break end
        if t[r.name] then skip[#skip + 1] = r else take[#take + 1] = r end
    end
    return take, skip
end

local function Announce()
    local item, tops, to = items[now or 0], A.Tops(Set()), Channel()
    if not item then A.Print("спершу обери триньку.") return end
    local function Say(s)
        if not to then print(s) return end
        local warn = to == "RAID" and (IsRaidLeader() or IsRaidOfficer())
        SendChatMessage(s, warn and "RAID_WARNING" or to)
    end
    Say(item.link .. " - ролять:")
    for _, k in ipairs(KINDS) do if db[k[1]] then
        local names = {}
        for _, r in ipairs((Choose(tops[k[1]], item))) do names[#names + 1] = r.name end
        if #names > 0 then Say(k[2] .. ": " .. table.concat(names, ", ")) end
    end end
end

local function Row(i)
    local b = box.rows[i]
    if b then return b end
    b = CreateFrame("Button", nil, box)
    b:SetHeight(18)
    b:RegisterForClicks("AnyUp")
    b.hot = A.Fill(b, "BACKGROUND", C.brass, 0.14); b.hot:SetAllPoints(); b.hot:Hide()
    b.name = A.Text(b, 12, C.text); b.name:SetPoint("LEFT", 6, 0)
    b.val = A.Text(b, 11, C.mute, "RIGHT"); b.val:SetPoint("RIGHT", -6, 0)
    b.name:SetPoint("RIGHT", b.val, "LEFT", -4, 0); b.name:SetHeight(14)
    b:SetScript("OnEnter", function()
        if not b.who then return end
        b.hot:Show()
        local item = items[now or 0]
        A.Tip(b, b.who, (not item and "Обери триньку зверху, щоб відмітити, хто її має." or b.has and "Вже має цю триньку. Клік: насправді не має." or "Клік: уже має цю триньку, хай ролить наступний.") .. "\nПравий клік: інша роль.")
    end)
    b:SetScript("OnLeave", function() b.hot:Hide(); GameTooltip:Hide() end)
    b:SetScript("OnClick", function(_, button)
        if not b.who then return end
        local who, item = b.who, items[now or 0]
        if button == "RightButton" then
            local list = {}
            for _, k in ipairs({ { "ranged", "РДД" }, { "melee", "МДД" }, { "heal", "Хіл" }, { "tank", "Танк, не показувати" }, { nil, "Визначати самому" } }) do
                local id, text = k[1], k[2]
                list[#list + 1] = { text, function() db.kinds[who] = id; Draw() end }
            end
            A.Menu(b, who, list)
        elseif item then
            Owned(item.name)[who] = not b.has
            Draw()
        end
    end)
    box.rows[i] = b
    return b
end

function Draw()
    if not box or not box:IsShown() then return end
    local item, tops = items[now or 0], A.Tops(Set())
    for i = 1, 6 do
        local c, it = box.cells[i], items[i]
        if it then c.icon:SetTexture(it.icon); c:SetEdge(i == now and C.brass or C.black); c.icon:SetAlpha(i == now and 1 or 0.55); c:Show() else c:Hide() end
    end
    box.name:SetText(item and item.link or "Перетягни сюди триньку")
    box.name:ClearAllPoints()
    local y = -28
    if #items > 0 then box.name:SetPoint("TOPLEFT", 10, -60); y = -78 else box.name:SetPoint("TOPLEFT", 10, -32); y = -50 end
    local n = 0
    local function Line(text, val, who, class, has)
        n = n + 1
        local b = Row(n)
        b.who, b.has = who, has
        b:ClearAllPoints(); b:SetPoint("TOPLEFT", 4, y); b:SetPoint("TOPRIGHT", -4, y)
        b.name:SetText(text); b.val:SetText(val or "")
        if has then b.name:SetTextColor(0.42, 0.45, 0.52) elseif class then b.name:SetTextColor(A.ClassColor(class)) else b.name:SetTextColor(unpack(C.brass)) end
        b:Show()
        y = y - (who and 17 or 19)
    end
    for _, k in ipairs(KINDS) do if db[k[1]] then
        local take, skip = Choose(tops[k[1]], item)
        Line(k[2], #take == 0 and "нікого")
        for i, r in ipairs(take) do Line(i .. ". " .. r.name, A.Short(math.floor(r.value)), r.name, r.class) end
        for _, r in ipairs(skip) do Line(r.name, "має", r.name, r.class, true) end
        y = y - 3
    end end
    for i = n + 1, #box.rows do box.rows[i]:Hide() end
    box:SetHeight(-y + 32)
end

local function Create()
    box = CreateFrame("Frame", "AmdirInterfaceTrinkets", UIParent)
    box:Hide()
    box:SetWidth(210); box:SetHeight(200)
    box:SetFrameStrata("HIGH"); box:SetToplevel(true)
    box:EnableMouse(true); box:SetMovable(true); box:SetClampedToScreen(true)
    local at = db.at
    if at then box:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", at[1], at[2]) else box:SetPoint("CENTER", 320, 60) end
    box:RegisterForDrag("LeftButton")
    box:SetScript("OnDragStart", box.StartMoving)
    box:SetScript("OnDragStop", function()
        box:StopMovingOrSizing(); box:SetUserPlaced(false)
        db.at = { box:GetLeft(), box:GetTop() }
        box:ClearAllPoints(); box:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", db.at[1], db.at[2])
    end)
    A.Panel(box, 0.93)
    local t = A.Text(box, 13, C.brass, "LEFT", true)
    t:SetPoint("TOPLEFT", 10, -8); t:SetText("Триньки")
    A.Button(box, 18, 18, "x", function() box.wanted = nil; box:Hide(); if db.window == "always" then db.window = "off" end end, "Закрити", "Повернути: /ai, «Топи й триньки», або /trinket."):SetPoint("TOPRIGHT", -5, -5)
    box.name = A.Text(box, 12, C.mute); box.name:SetWidth(190); box.name:SetHeight(14)
    box.rows, box.cells = {}, {}
    local function Drop()
        local kind, _, link = GetCursorInfo()
        if kind ~= "item" then return end
        ClearCursor()
        if not Add(link) then A.Print("це не епічна тринька.") end
    end
    box:SetScript("OnReceiveDrag", Drop); box:SetScript("OnMouseUp", Drop)
    for i = 1, 6 do
        local c = CreateFrame("Button", nil, box)
        c:SetWidth(26); c:SetHeight(26); c:SetPoint("TOPLEFT", 10 + (i - 1) * 32, -28)
        c.icon = c:CreateTexture(nil, "ARTWORK"); c.icon:SetAllPoints(); A.Crop(c.icon)
        A.Edge(c, C.black, 1, 1, "OVERLAY")
        c:RegisterForClicks("AnyUp")
        c:SetScript("OnReceiveDrag", Drop)
        c:SetScript("OnClick", function(_, b)
            if GetCursorInfo() == "item" then Drop()
            elseif b == "RightButton" then tremove(items, i); now = #items > 0 and math.min(now or 1, #items) or nil; GameTooltip:Hide(); Draw()
            elseif IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(items[i].link)
            else Select(i) end
        end)
        c:SetScript("OnEnter", function() if items[i] then GameTooltip:SetOwner(c, "ANCHOR_TOP"); GameTooltip:SetHyperlink(items[i].link); GameTooltip:AddLine("Правий клік: прибрати з вікна", 0.56, 0.60, 0.68); GameTooltip:Show() end end)
        c:SetScript("OnLeave", function() GameTooltip:Hide() end)
        box.cells[i] = c
    end
    A.Button(box, 190, 20, "Оголосити в рейд", Announce, "Оголосити", "Пише, хто ролить обрану триньку: перші з кожної ролі, хто її ще не має."):SetPoint("BOTTOMLEFT", 10, 7)
    local wait, peek = 1, 0
    box:SetScript("OnUpdate", function(_, dt)
        wait, peek = wait + dt, peek + dt
        if peek > 1.6 then peek = 0; Look() end
        if wait > 1 then wait = 0; Draw() end
    end)
    box:SetScript("OnShow", function() wait = 1 end)
end

function A.RefreshTops()
    if not box then return end
    if db.window == "always" or db.window == "loot" and box.wanted then box:Show() else box:Hide() end
    Draw()
end

A:Module("tops", {
    name = "Топи й триньки", tip = "Вкладка «Топи» в лічильнику й вікно роздачі: хто з топу ще не має триньки, яка випала.",
    options = {
        { key = "by", type = "choice", text = "Топ бійців рахувати", list = { { "all", "За всією шкодою" }, { "boss", "За шкодою по босу" } }, default = "all", apply = "RefreshTops", tip = "По босу - лише коли Skada впізнала боса, інакше вся шкода." },
        { key = "window", type = "choice", text = "Вікно роздачі триньок", list = { { "off", "Ні" }, { "loot", "Коли випала тринька" }, { "always", "Завжди" } }, default = "off", apply = "RefreshTops", tip = "Триньку бере з вікна здобичі, з оголошення лідера або перетягни сам. Команда: /trinket" },
        { key = "count", type = "slider", text = "Скільки місць у топі", min = 1, max = 10, step = 1, default = 3, apply = "RefreshTops" },
        { key = "ranged", type = "switch", text = "РДД", default = true, apply = "RefreshTops" },
        { key = "melee", type = "switch", text = "МДД", default = true, apply = "RefreshTops" },
        { key = "heal", type = "switch", text = "Хіли", default = true, apply = "RefreshTops" },
        { key = "owned", default = {} }, { key = "kinds", default = {} },
    },
    Page = function(p, y, w)
        local t = A.Text(p, 12, C.mute)
        t:SetPoint("TOPLEFT", 0, y); t:SetWidth(w)
        t:SetText("Хто вже має триньку, вікно дізнається саме: зі здобичі в чаті, з огляду сусідів поза боєм і від гравців, у кого теж Amdir Interface. Решту відміть кліком по імені, тоді на його місце стане наступний.")
        A.Button(p, 239, 26, "Забути, хто що має", function() wipe(db.owned); wipe(looked); wipe(asked); Draw() end, "Забути, хто що має", "Очищає відмітки про триньки в усіх гравців."):SetPoint("TOPLEFT", 0, y - 54)
    end,
    Enable = function(_, d)
        db = d
        if not Skada or not A.db.on.meter then return end
        A.TopsMode()
        Create()
        A:On("LOOT_OPENED", function() for i = 1, GetNumLootItems() do local l = GetLootSlotLink(i); if l then Add(l, true) end end end)
        A:On("START_LOOT_ROLL", function(_, id) local l = GetLootRollItemLink(id); if l then Add(l, true) end end)
        -- лідер кидає посилання в оголошення: воно й починає розіграш
        A:On("CHAT_MSG_RAID_WARNING CHAT_MSG_RAID_LEADER", function(_, text) for l in text:gmatch("|Hitem:.-|h%[.-%]|h") do Add(l:match("item:[%-%d:]+")) end end)
        -- здобич: "[гравець] отримує здобич: [річ]"
        local other, own = LOOT_ITEM:gsub("[%(%)%.%-%+%[%]%*%?]", "%%%0"):gsub("%%s", "(.+)"), LOOT_ITEM_SELF:gsub("[%(%)%.%-%+%[%]%*%?]", "%%%0"):gsub("%%s", "(.+)")
        A:On("CHAT_MSG_LOOT", function(_, text)
            local link = text:match("item:[%-%d:]+")
            local name = link and IsTrinket(link)
            if not name then return end
            local who, thing = text:match(other)
            if text:match(own) then who = UnitName("player") end
            if who and Owned(name)[who] == false then Owned(name)[who] = nil end
            Mark(who, name, true)
        end)
        A:On("CHAT_MSG_ADDON", function(_, prefix, text, _, from)
            if prefix ~= PREFIX or not from then return end
            local id = text:match("^%?(%d+)$")
            if id then
                if from ~= UnitName("player") and Channel() and Mine("item:" .. id) then SendAddonMessage(PREFIX, "+" .. id, Channel()) end
                return
            end
            id = text:match("^%+(%d+)$")
            if id then Mark(from, GetItemInfo("item:" .. id), true) end
        end)
        A.RefreshTops()
    end,
})
SLASH_AMDIRTRINKET1, SLASH_AMDIRTRINKET2 = "/trinket", "/триньки"
SlashCmdList["AMDIRTRINKET"] = function()
    if not box then A.Print("потрібні ввімкнені «Лічильник» і «Топи й триньки».") return end
    if box:IsShown() then box.wanted = nil; box:Hide() else box.wanted = true; if db.window == "off" then db.window = "loot" end box:Show() end
end
