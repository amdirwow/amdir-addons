-- Amdir Interface: одна сумка замість п'яти, і такий самий банк.
local _, A = ...
local C = A.C
local db, search = nil, ""
local boxes = {} -- сумка й банк: { frame, ids, cells, bags, foot }

local function Matches(link, text)
    if text == "" then return true end
    if not link then return false end
    local name, _, _, _, _, kind, sub, _, slot = GetItemInfo(link)
    for _, s in ipairs({ name or "", kind or "", sub or "", slot and _G[slot] or "" }) do
        if A.Lower(s):find(text, 1, true) then return true end
    end
end

-- string.lower у клієнті не знає кирилиці.
local LOW = {}
for i = 0x90, 0x9F do LOW["\208" .. string.char(i)] = "\208" .. string.char(i + 0x20) end
for i = 0xA0, 0xAF do LOW["\208" .. string.char(i)] = "\209" .. string.char(i - 0x20) end
LOW["\208\134"], LOW["\208\135"], LOW["\208\132"], LOW["\210\144"], LOW["\208\129"] = "\209\150", "\209\151", "\209\148", "\210\145", "\209\145"
function A.Lower(s) return (s:lower():gsub("[\208\210].", LOW)) end

local function Paint(b)
    local bag, slot = b:GetParent():GetID(), b:GetID()
    local texture, count, locked, quality, readable = GetContainerItemInfo(bag, slot)
    local link = GetContainerItemLink(bag, slot)
    local quest, questId, active = GetContainerItemQuestInfo(bag, slot)
    SetItemButtonTexture(b, texture)
    SetItemButtonCount(b, count)
    SetItemButtonDesaturated(b, locked, 0.5, 0.5, 0.5)
    b.hasItem, b.readable = texture and 1 or nil, readable
    local q = link and select(3, GetItemInfo(link)) or quality
    if quest or questId then b:SetEdge(1, 0.82, 0.2)
    elseif q and q > 1 then b:SetEdge(GetItemQualityColor(q))
    elseif b.special then b:SetEdge(0.25, 0.45, 0.35)
    else b:SetEdge(C.line) end
    local bang = _G[b:GetName() .. "IconQuestTexture"]
    if questId and not active then bang:SetTexture(TEXTURE_ITEM_QUEST_BANG); bang:Show() else bang:Hide() end
    if texture then ContainerFrame_UpdateCooldown(bag, b) else _G[b:GetName() .. "Cooldown"]:Hide() end
    b:SetAlpha(Matches(link, search) and (q == 0 and db.junk and 0.55 or 1) or (search == "" and 1 or 0.2))
    if GameTooltip:IsOwned(b) then b.UpdateTooltip(b) end
end

local function Update(box)
    local frame = box.frame
    if not frame:IsShown() then return end
    local free, total = 0, 0
    for _, bag in ipairs(box.ids) do
        total = total + GetContainerNumSlots(bag)
        free = free + (GetContainerNumFreeSlots(bag) or 0)
    end
    for _, b in ipairs(box.cells) do if b:IsShown() then Paint(b) end end
    frame.space:SetText((free < 4 and "|cfff26657" or "|cffede8d9") .. free .. "|r / " .. total)
    if box.Update then box:Update() end
end
local function UpdateAll() for _, box in pairs(boxes) do Update(box) end end

-- Речі з самого банку гра знає як спорядження, а не як вміст сумки
local function BankTip(b)
    GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
    GameTooltip:SetInventoryItem("player", BankButtonIDToInvSlotID(b:GetID()))
    CursorUpdate(b)
end

local function Layout(box)
    local frame, cells = box.frame, box.cells
    if not frame:IsShown() then return end
    local size, cols, n = db.size, db.cols, 0
    for _, b in ipairs(cells) do b:Hide() end
    -- великі сумки не влазили по висоті, і заголовок виїжджав за екран: додаємо стовпців, скільки треба
    local all, high = 0, math.max(1, math.floor((UIParent:GetHeight() - 86 - box.foot) / (size + 4)))
    for _, bag in ipairs(box.ids) do all = all + GetContainerNumSlots(bag) end
    cols = math.max(cols, math.ceil(all / high))
    for _, bag in ipairs(box.ids) do
        local _, kind = GetContainerNumFreeSlots(bag)
        for slot = 1, GetContainerNumSlots(bag) do
            n = n + 1
            local b = box.bags[bag].slots[slot]
            if not b then
                b = CreateFrame("Button", "AmdirInterfaceBag" .. (bag < 0 and "Bank" or bag) .. "Item" .. slot, box.bags[bag], "ContainerFrameItemButtonTemplate")
                b:SetID(slot)
                A.SkinItem(b)
                if bag < 0 then b.UpdateTooltip = BankTip; b:SetScript("OnEnter", BankTip) end
                box.bags[bag].slots[slot] = b
                cells[#cells + 1] = b
            end
            b.special = bag > 0 and kind and kind ~= 0
            b:SetWidth(size); b:SetHeight(size)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", frame, "TOPLEFT", 12 + ((n - 1) % cols) * (size + 4), -66 - math.floor((n - 1) / cols) * (size + 4))
            b:Show()
        end
    end
    frame:SetWidth(cols * (size + 4) + 20)
    frame:SetHeight(math.ceil(n / cols) * (size + 4) + 66 + box.foot)
    Update(box)
end
local function LayoutAll() for _, box in pairs(boxes) do Layout(box) end end

---------------------------------------------------------------------------------------------------
-- Впорядкування: спершу складаємо неповні стоси, тоді міняємо місцями.
-- Ходимо кроками: доки сервер не відпустив попередню пару, комірки замкнені.

local sorter, steps, scope = CreateFrame("Frame"), 0, nil
local held, tried, solo, seen, same = 0, {}, {}, nil, 0
sorter:Hide()
local CLASS_ORDER = {}
local function Weight(link, count)
    local id = tonumber(link:match("item:(%d+)"))
    local name, _, q, ilvl, _, kind, sub = GetItemInfo(link)
    if not name then return "9" .. link end
    if id == 6948 then return "0" end
    return ("%d%02d%s%d%04d%s%04d%s"):format(q == 0 and 8 or 1, CLASS_ORDER[kind] or 50, sub or "", 9 - q, 9999 - (ilvl or 0), name, 9999 - count, link)
end
local function Step()
    local list, spots, shut = {}, {}, nil
    for _, bag in ipairs(scope.ids) do
        local _, kind = GetContainerNumFreeSlots(bag)
        if kind == 0 or bag <= 0 then
            for slot = 1, GetContainerNumSlots(bag) do
                local _, count, locked = GetContainerItemInfo(bag, slot)
                local link = GetContainerItemLink(bag, slot)
                local s = { bag = bag, slot = slot }
                -- замкнене чекаємо секунду з гаком; якщо не відпускає (обмін, пошта) - обходимо
                if locked then shut = true; if held < 12 then held = held + 1; return true end end
                if not locked then
                if link then
                    s.key = Weight(link, count)
                    s.id, s.count, s.max = link:match("item:%d+"), count, select(8, GetItemInfo(link)) or 1
                    list[#list + 1] = s.key
                end
                spots[#spots + 1] = s
                end
            end
        end
    end
    if not shut then held = 0 end
    local partial, sum = {}, {}
    for _, s in ipairs(spots) do if s.id and s.count < s.max then sum[s.id] = sum[s.id] or {}; table.insert(sum[s.id], s.count) end end
    for _, s in ipairs(spots) do
        if s.id and s.count < s.max and not solo[s.id] then
            local p = partial[s.id]
            if p then
                -- сервер не склав їх минулого разу: такі стоси лишаються окремо
                table.sort(sum[s.id])
                local now = table.concat(sum[s.id], ",")
                if tried[s.id] == now then solo[s.id] = true; return true end
                tried[s.id] = now
                PickupContainerItem(s.bag, s.slot); PickupContainerItem(p.bag, p.slot)
                return true
            end
            partial[s.id] = s
        end
    end
    -- нічого не змінилось після кількох спроб - сервер не дає, досить
    local face = {}
    for i, s in ipairs(spots) do face[i] = s.key or "" end
    face = table.concat(face, "|")
    same = face == seen and same + 1 or 0; seen = face
    if same >= 5 then return false end
    table.sort(list)
    local moved, used = 0, {}
    for i, key in ipairs(list) do
        local here = spots[i]
        if here.key ~= key and not used[here] then
            for j = i + 1, #spots do
                local from = spots[j]
                -- місце, де вже лежить правильна річ, не чіпаємо
                if from.key == key and list[j] ~= key and not used[from] then
                    PickupContainerItem(from.bag, from.slot); PickupContainerItem(here.bag, here.slot)
                    ClearCursor()
                    used[from], used[here] = true, true
                    moved = moved + 1
                    break
                end
            end
            if moved >= 5 then break end
        end
    end
    return moved > 0
end
local wait = 0
sorter:SetScript("OnUpdate", function(self, dt)
    wait = wait - dt
    if wait > 0 then return end
    wait = 0.12
    steps = steps + 1
    if steps > 400 or InCombatLockdown() or not scope.frame:IsShown() or not Step() then self:Hide(); scope.frame.sort:Use(true); Update(scope) end
end)
local function Sort(box)
    if sorter:IsShown() then return end
    if InCombatLockdown() then A.Print("сумку можна впорядкувати після бою") return end
    if CursorHasItem() then ClearCursor() end
    steps, wait, held, seen, same = 0, 0, 0, nil, 0
    wipe(tried); wipe(solo)
    scope = box
    box.frame.sort:Use(false)
    sorter:Show()
end

---------------------------------------------------------------------------------------------------

-- Вікно з заголовком, пошуком і впорядкуванням. right - скільки місця праворуч від пошуку зайнято кнопками.
local function Shell(box, name, text, key, right, point, x, y)
    local frame = CreateFrame("Frame", name, UIParent)
    box.frame = frame
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:EnableMouse(true)
    local mover = A:Mover(key, text, 200, 60, point, x, y)
    local corner = point:find("RIGHT") and "BOTTOMRIGHT" or "BOTTOMLEFT"
    frame:SetPoint(corner, mover)
    frame:Hide()
    A.Panel(frame, 0.96)
    tinsert(UISpecialFrames, name)
    frame:SetClampedToScreen(true)
    local head = A.Fill(frame, "BORDER", C.raised, 0.6)
    head:SetPoint("TOPLEFT"); head:SetPoint("TOPRIGHT"); head:SetHeight(30)
    local title = A.Text(frame, 16, C.brass, "LEFT", true)
    title:SetPoint("TOPLEFT", 12, -7)
    title:SetText(text)
    frame.space = A.Text(frame, 12, C.text)
    frame.space:SetPoint("LEFT", title, "RIGHT", 10, -1)
    -- Тягнемо за заголовок. Тримач спершу стає туди, де вікно насправді: край екрана міг його відсунути.
    local grip = CreateFrame("Frame", nil, frame)
    local function Meet()
        local x, y = corner == "BOTTOMRIGHT" and frame:GetRight() or frame:GetLeft(), frame:GetBottom()
        mover:ClearAllPoints()
        mover:SetPoint(corner, UIParent, "BOTTOMLEFT", x, y)
    end
    grip:SetPoint("TOPLEFT"); grip:SetPoint("TOPRIGHT", -140, 0); grip:SetHeight(30) -- не далі кнопок: інакше забирає їхні кліки
    A.Grab(grip, mover)
    local start, stop = grip:GetScript("OnDragStart"), grip:GetScript("OnDragStop")
    grip:SetScript("OnDragStart", function() Meet(); start() end)
    grip:SetScript("OnDragStop", function() if mover.pulled then mover:StopMovingOrSizing(); Meet(); stop() end end)
    local close = A.Button(frame, 22, 22, "x", function() frame:Hide() end)
    close:SetPoint("TOPRIGHT", -4, -4)
    frame.sort = A.Button(frame, 106, 22, "Впорядкувати", function() Sort(box) end, "Впорядкувати", "Складає неповні стоси й розставляє речі за видом та якістю. Сірий мотлох іде в кінець.")
    frame.sort:SetPoint("RIGHT", close, "LEFT", -4, 0)
    local e = CreateFrame("EditBox", name .. "Search", frame)
    frame.search = e
    e:SetPoint("TOPLEFT", 12, -36)
    e:SetPoint("TOPRIGHT", -right, -36)
    e:SetHeight(22)
    A.Fill(e, "BACKGROUND", C.black, 0.5):SetAllPoints()
    A.Edge(e)
    e:SetFont(A.TEXT, 12)
    e:SetTextColor(unpack(C.text))
    e:SetTextInsets(8, 8, 0, 0)
    e:SetAutoFocus(false)
    e:SetMaxLetters(40)
    e.hint = A.Text(e, 12, C.mute)
    e.hint:SetPoint("LEFT", 8, 0)
    e.hint:SetText("Пошук")
    e:SetScript("OnTextChanged", function(self)
        local text = self:GetText()
        search = A.Lower(text)
        if text == "" and not self.focus then self.hint:Show() else self.hint:Hide() end
        for _, o in pairs(boxes) do if o.frame.search:GetText() ~= text then o.frame.search:SetText(text) end end -- шукаємо і в сумці, і в банку
        UpdateAll()
    end)
    e:SetScript("OnEditFocusGained", function(self) self.focus = true; self.hint:Hide(); self:SetEdge(C.brass) end)
    e:SetScript("OnEditFocusLost", function(self) self.focus = nil; self:SetEdge(C.line); if self:GetText() == "" then self.hint:Show() end end)
    e:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    e:SetScript("OnEnterPressed", e.ClearFocus)
    box.cells, box.bags = {}, {}
    for _, bag in ipairs(box.ids) do
        local f = CreateFrame("Frame", nil, frame)
        f:SetAllPoints()
        f:SetID(bag)
        f.slots = {}
        box.bags[bag] = f
    end
    return frame
end

local function CreateBag()
    local box = { ids = { 0, 1, 2, 3, 4 }, foot = 34 }
    local frame = Shell(box, "AmdirInterfaceBags", "Сумка", "bags", 130, "BOTTOMRIGHT", -14, 48)
    boxes.bag = box
    local keys = A.Button(frame, 54, 22, "Ключі", function() ToggleKeyRing() end)
    keys:SetPoint("TOPRIGHT", -12, -36)
    local slots = A.Button(frame, 54, 22, "Сумки", nil, "Самі сумки", "Тут міняють сумки на більші.")
    slots:SetPoint("RIGHT", keys, "LEFT", -4, 0)
    frame.money = A.Text(frame, 13, C.text, "RIGHT")
    frame.money:SetPoint("BOTTOMRIGHT", -12, 10)
    frame.tokens = A.Text(frame, 12, C.text)
    frame.tokens:SetPoint("BOTTOMLEFT", 12, 10)
    function box:Update()
        frame.money:SetText(A.Money(GetMoney(), true))
        local text = ""
        for i = 1, 3 do
            local name, count, _, icon = GetBackpackCurrencyInfo(i)
            if name then text = text .. count .. " |T" .. icon .. ":13:13:0:0:64:64:5:59:5:59|t  " end
        end
        frame.tokens:SetText(text)
    end

    -- Комірки під самі сумки
    local strip = CreateFrame("Frame", nil, frame)
    strip:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, 6)
    strip:SetWidth(4 * 36 + 12); strip:SetHeight(48)
    A.Panel(strip, 0.96)
    strip:Hide()
    for i = 0, 3 do
        local b = _G["CharacterBag" .. i .. "Slot"]
        b:SetParent(strip)
        b:ClearAllPoints()
        b:SetWidth(32); b:SetHeight(32)
        b:SetPoint("LEFT", 8 + i * 36, 0)
        A.SkinItem(b)
    end
    slots:SetScript("OnClick", function() if strip:IsShown() then strip:Hide() return end
        strip:ClearAllPoints()
        if frame:GetTop() + 54 > UIParent:GetHeight() then strip:SetPoint("TOPRIGHT", frame, "TOPLEFT", -6, 0) else strip:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, 6) end
        strip:Show()
    end)
    frame:SetScript("OnShow", function() PlaySound("igBackPackOpen"); Layout(box) end)
    frame:SetScript("OnHide", function() PlaySound("igBackPackClose"); frame.search:SetText(""); frame.search:ClearFocus(); CloseDropDownMenus() end)
    return frame
end

-- Банк: 28 комірок самого банку, далі куплені сумки. Унизу самі сумки, наступну купують тут же.
local function CreateBank()
    local box = { ids = { -1, 5, 6, 7, 8, 9, 10, 11 }, foot = 48 }
    local frame = Shell(box, "AmdirInterfaceBank", "Банк", "bank", 12, "BOTTOMLEFT", 14, 220)
    local slots = {}
    for i = 1, NUM_BANKBAGSLOTS do
        local b, inv = CreateFrame("Button", "AmdirInterfaceBankSlot" .. i, frame), ContainerIDToInventoryID(4 + i)
        b:SetWidth(28); b:SetHeight(28); b:SetPoint("BOTTOMLEFT", 12 + (i - 1) * 32, 10)
        A.Fill(b, "BACKGROUND", C.ink, 0.85):SetAllPoints()
        b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetAllPoints(); A.Crop(b.icon)
        b.plus = A.Text(b, 16, C.brass, "CENTER"); b.plus:SetPoint("CENTER"); b.plus:SetText("+")
        A.Edge(b, C.line, 1, 0, "OVERLAY")
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp"); b:RegisterForDrag("LeftButton")
        local function Owned() return i <= GetNumBankSlots() end
        b:SetScript("OnClick", function()
            if Owned() then PutItemInBag(inv)
            elseif i == GetNumBankSlots() + 1 then
                BankFrame.nextSlotCost = GetBankSlotCost(i - 1)
                StaticPopup_Show("CONFIRM_BUY_BANK_SLOT")
            end
        end)
        b:SetScript("OnDragStart", function() if Owned() then PickupBagFromSlot(inv) end end)
        b:SetScript("OnReceiveDrag", function() if Owned() then PutItemInBag(inv) end end)
        b:SetScript("OnEnter", function(self)
            self:SetEdge(C.brass)
            if not Owned() then
                local next = i == GetNumBankSlots() + 1
                A.Tip(self, "Місце для сумки", next and "Клік: купити за " .. A.Money(GetBankSlotCost(i - 1)) or "Спершу купи попереднє.")
                return
            end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            if not GameTooltip:SetInventoryItem("player", inv) then GameTooltip:SetText("Місце для сумки", 1, 1, 1) end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function(self) self:SetEdge(C.line); GameTooltip:Hide() end)
        slots[i] = b
        b.inv = inv
    end
    function box:Update()
        local bought = GetNumBankSlots()
        for i, b in ipairs(slots) do
            b.icon:SetTexture(GetInventoryItemTexture("player", b.inv))
            if i == bought + 1 then b.plus:Show() else b.plus:Hide() end
            b:SetAlpha(i <= bought + 1 and 1 or 0.35)
        end
    end
    frame:SetScript("OnShow", function() PlaySound("igMainMenuOpen"); Layout(box) end)
    frame:SetScript("OnHide", function()
        PlaySound("igMainMenuClose")
        StaticPopup_Hide("CONFIRM_BUY_BANK_SLOT")
        BankFrame:Hide()
        CloseBankFrame()
    end)
    boxes.bank = box
    -- Ігрове вікно далі відкривається й закривається, лише невидиме: інші аддони питають у нього, чи відкрито банк.
    UIPanelWindows["BankFrame"] = nil
    BankFrame:SetParent(A.Hidden)
    BankFrame:ClearAllPoints(); BankFrame:SetPoint("TOPRIGHT", UIParent, "TOPLEFT")
    A:On("BANKFRAME_OPENED", function() frame:Show() end)
    A:On("BANKFRAME_CLOSED", function() frame:Hide() end)
    A:On("BAG_UPDATE PLAYERBANKBAGSLOTS_CHANGED", function() if frame:IsShown() then A.After("bank", 0.02, function() Layout(box) end) end end)
    A:On("PLAYERBANKSLOTS_CHANGED", function() if frame:IsShown() then A.After("bank", 0.02, function() Layout(box) end) end end)
end

A:Module("bags", {
    name = "Сумка", tip = "Усі сумки в одному вікні: пошук, впорядкування, колір якості. Банк такий самий, пошук шукає одразу в обох.",
    Rival = function() return IsAddOnLoaded("AmdirSpaces") and AmdirSpacesDB and AmdirSpacesDB.replaceBags and "AmdirSpaces" end, -- лише коли вона замінює звичайні сумки
    rivals = { "Bagnon", "AdiBags", "ArkInventory", "OneBag3", "Combuctor", "BaudBag" },
    options = {
        { key = "cols", type = "slider", text = "Речей у ряду", min = 8, max = 18, step = 1, default = 11, apply = "RefreshBags" },
        { key = "size", type = "slider", text = "Розмір комірки", min = 26, max = 44, step = 1, default = 34, apply = "RefreshBags" },
        { key = "bank", type = "switch", text = "Банк одним вікном", default = true, reload = true },
        { key = "junk", type = "switch", text = "Приглушувати сірі речі", default = true, apply = "RefreshBags" },
        { key = "sell", type = "switch", text = "Продавати сіре в торговця", default = false, tip = "Щойно відкриєш торговця, увесь сірий мотлох продасться." },
        { key = "repair", type = "switch", text = "Лагодити спорядження в торговця", default = false },
    },
    Enable = function(_, d)
        db = d
        for i, kind in ipairs({ GetAuctionItemClasses() }) do CLASS_ORDER[kind] = i end
        local frame = CreateBag()
        if db.bank then CreateBank() end
        A.RefreshBags = LayoutAll
        local function DrawBag() Layout(boxes.bag) end
        local function Open() frame:Show() end
        local function Close() frame:Hide() end
        local function Toggle() if frame:IsShown() then frame:Hide() else frame:Show() end end
        ToggleBackpack, OpenBackpack, CloseBackpack = Toggle, Open, Close
        local bagToggle, bagOpen, bagClose, isOpen = ToggleBag, OpenBag, CloseBag, IsBagOpen
        ToggleBag = function(id) if id >= 0 and id <= 4 then Toggle() else bagToggle(id) end end
        OpenBag = function(id) if id >= 0 and id <= 4 then Open() else bagOpen(id) end end
        CloseBag = function(id) if id >= 0 and id <= 4 then Close() else bagClose(id) end end
        IsBagOpen = function(id) if id >= 0 and id <= 4 then return frame:IsShown() and 1 or nil end return isOpen(id) end
        OpenAllBags = function(force)
            local show = force or not frame:IsShown()
            if show then Open() else Close() end
            if BankFrame:IsShown() and not boxes.bank then for id = 5, 11 do if show then bagOpen(id) else bagClose(id) end end end
        end
        CloseAllBags = function() Close(); for id = 5, 11 do bagClose(id) end end
        A.ToggleBags = Toggle
        A:On("BAG_UPDATE", function() if frame:IsShown() then A.After("bags", 0.02, DrawBag) end end)
        A:On("ITEM_LOCK_CHANGED BAG_UPDATE_COOLDOWN PLAYER_MONEY QUEST_ACCEPTED UNIT_QUEST_LOG_CHANGED CURRENCY_DISPLAY_UPDATE", function() A.After("bagpaint", 0.02, UpdateAll) end)
        A:On("MERCHANT_SHOW BANKFRAME_OPENED TRADE_SHOW GUILDBANKFRAME_OPENED AUCTION_HOUSE_SHOW MAIL_SHOW", Open)
        A:On("MERCHANT_CLOSED BANKFRAME_CLOSED GUILDBANKFRAME_CLOSED AUCTION_HOUSE_CLOSED MAIL_CLOSED TRADE_CLOSED", Close)
        A:On("MERCHANT_SHOW", function()
            if db.sell then
                local sum, n = 0, 0
                for bag = 0, 4 do for slot = 1, GetContainerNumSlots(bag) do
                    local link = GetContainerItemLink(bag, slot)
                    if link then
                        local _, _, q, _, _, _, _, _, _, _, price = GetItemInfo(link)
                        if q == 0 and price and price > 0 and n < 40 then
                            sum = sum + price * select(2, GetContainerItemInfo(bag, slot)); n = n + 1
                            UseContainerItem(bag, slot)
                        end
                    end
                end end
                if n > 0 then A.Print("продано сірого: " .. n .. ", " .. A.Money(sum)) end
            end
            if db.repair and CanMerchantRepair() then
                local cost = GetRepairAllCost()
                if cost > 0 then
                    if cost <= GetMoney() then RepairAllItems(); A.Print("полагоджено за " .. A.Money(cost)) else A.Print("на ремонт бракує золота: треба " .. A.Money(cost)) end
                end
            end
        end)
    end,
})
