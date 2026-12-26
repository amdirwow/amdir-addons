-- Amdir Interface: вікна інших аддонів сервера в нашому вигляді. Самі аддони не чіпаємо, лише перемальовуємо їхні рамки й кнопки.
local _, A = ...
local C = A.C

-- Темне полотно з тонкою лінією просто на вікні f, краї рахуються від anchor.
function A.Sheet(f, anchor, l, t, r, b, color, alpha)
    local line = f:CreateTexture(nil, "BACKGROUND")
    line:SetTexture(C.line[1], C.line[2], C.line[3], 1)
    line:SetPoint("TOPLEFT", anchor, l - 1, t + 1); line:SetPoint("BOTTOMRIGHT", anchor, r + 1, b - 1)
    local fill = f:CreateTexture(nil, "BORDER")
    fill:SetTexture(color[1], color[2], color[3], alpha)
    fill:SetPoint("TOPLEFT", anchor, l, t); fill:SetPoint("BOTTOMRIGHT", anchor, r, b)
    return { line, fill }
end

local function Path(b)
    local t = b.GetNormalTexture and b:GetNormalTexture()
    local p = t and t:GetTexture()
    return type(p) == "string" and p:lower() or ""
end

-- Кнопка вікна: наш квадрат зі знаком замість червоної ігрової.
local function Glyph(b, sign)
    if b.amdirSkin then return end
    b.amdirSkin = true
    for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do local t = b[get](b); if t then t:SetTexture(nil); t:SetAlpha(0) end end
    local box = CreateFrame("Frame", nil, b)
    box:SetWidth(18); box:SetHeight(18); box:SetPoint("CENTER")
    A.Fill(box, "BACKGROUND", C.raised):SetAllPoints()
    A.Edge(box)
    if sign then
        local x = A.Text(box, 12, C.text, "CENTER")
        x:SetPoint("CENTER"); x:SetText(sign)
    end
    b:HookScript("OnEnter", function() box:SetEdge(C.brass) end)
    b:HookScript("OnLeave", function() box:SetEdge(C.line) end)
    return box
end

local function Check(b)
    if b.amdirSkin then return end
    b.amdirSkin = true
    for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }) do local t = b[get](b); if t then t:SetTexture(nil); t:SetAlpha(0) end end
    local line, fill = A.Fill(b, "BACKGROUND", C.mute, 0.7), A.Fill(b, "BORDER", C.raised)
    line:SetPoint("CENTER"); line:SetWidth(16); line:SetHeight(16)
    fill:SetPoint("CENTER"); fill:SetWidth(14); fill:SetHeight(14)
    local on = b:GetCheckedTexture()
    if on then on:SetTexture(C.brass[1], C.brass[2], C.brass[3], 1); on:ClearAllPoints(); on:SetPoint("CENTER"); on:SetWidth(8); on:SetHeight(8) end
end

local function Field(e)
    if e.amdirSkin then return end
    e.amdirSkin = true
    A.Strip(e)
    if e:GetBackdrop() then e:SetBackdrop(nil) end
    local bg = A.Fill(e, "BACKGROUND", C.black, 0.55)
    bg:SetPoint("TOPLEFT", -5, 0); bg:SetPoint("BOTTOMRIGHT", 3, 0)
    A.Edge(e, C.line, 1, 0)
end

local function Slider(s)
    if s.amdirSkin then return end
    s.amdirSkin = true
    local t = s.GetThumbTexture and s:GetThumbTexture()
    if t then t:SetTexture(C.brass[1], C.brass[2], C.brass[3], 0.8); t:SetWidth(5); t:SetHeight(36) end
end

-- Тло вікна замінюємо своїм, навіть якщо аддон ставить його знову.
local function Backdrop(f)
    if f.amdirBack or not f:GetBackdrop() then return end
    f.amdirBack = true
    f:SetBackdrop(nil)
    local alpha = f:GetParent() == UIParent and 0.95 or 0.6
    f.amdirSheet = A.Sheet(f, f, 2, -2, -2, 2, alpha > 0.9 and C.ink or C.panel, alpha)
    hooksecurefunc(f, "SetBackdrop", function(self, b) if b then self:SetBackdrop(nil) end end)
end

function A.SkinTree(f, skip)
    if skip and skip(f) then return end
    Backdrop(f)
    for _, c in ipairs({ f:GetChildren() }) do
        local kind, path = c:GetObjectType(), Path(c)
        if skip and skip(c) then -- цим займається окремий код
        elseif kind == "CheckButton" and path:find("checkbox", 1, true) then Check(c)
        elseif kind == "EditBox" then Field(c)
        elseif kind == "Slider" then Slider(c)
        elseif kind == "Button" and path:find("minimizebutton", 1, true) then local box = Glyph(c, not c.icon and "x"); if box and c.icon then c.icon:SetParent(box) end
        elseif kind == "Button" and path:find("biggerbutton", 1, true) then Glyph(c, "+")
        elseif kind == "Button" and path:find("ui%-panel%-button") then A.SkinPushButton(c)
        end
        if c.GetChildren then A.SkinTree(c, skip) end
    end
end

---------------------------------------------------------------------------------------------------
-- AmdirSpaces: звичайне вікно й компактна сумка

local function Cell(b)
    if not b.amdirSkin then
        b.amdirSkin = true
        local n = b:GetNormalTexture()
        if n then n:SetTexture(nil); n:SetAlpha(0) end
        A.Fill(b, "BACKGROUND", C.panel, 0.9):SetAllPoints()
        A.Edge(b, C.line, 1, 0, "OVERLAY")
        A.Crop(b.image)
        b.countText:SetFont(A.TEXT, 12, "OUTLINE")
    end
    local link = b.item and b.item.link or b.entry and b.entry.link
    local q = link and select(3, GetItemInfo(link))
    if q and q > 1 then b:SetEdge(GetItemQualityColor(q)) else b:SetEdge(C.line) end
end

local function Spaces(f)
    local function Mine(c) local n = c:GetName(); return n and n:find("^AmdirSpacesItemSlot") end
    for _, t in ipairs(f.bagArtwork) do t:SetAlpha(0) end
    f.bagIcon:SetAlpha(0)
    f:SetBackdrop({ bgFile = A.WHITE })
    A.SkinTree(f, Mine)
    local small = A.Sheet(f, f, 6, -2, 0, 2, C.ink, 0.95)
    f.title:SetFont(A.TITLE, 17); f.title:SetTextColor(unpack(C.brass))
    f.miniSelect.label:SetFont(A.TITLE, 13)
    f.separator:SetTexture(unpack(C.line)); f.divider:SetTexture(unpack(C.line))
    local function Refresh()
        local compact = f.styledCompact
        for i = 1, 2 do
            if compact then small[i]:Show(); f.amdirSheet[i]:Hide() else small[i]:Hide(); f.amdirSheet[i]:Show() end
        end
        A.SkinTree(f, Mine)
        for _, grid in ipairs({ f.top, f.bottom }) do for _, b in ipairs(grid.cells) do Cell(b) end end
    end
    hooksecurefunc(f, "Update", Refresh)
    f:HookScript("OnShow", Refresh)
    Refresh()
end

---------------------------------------------------------------------------------------------------
-- Аукціон (WorldBid)

local function Bid(f)
    A.SkinTree(f)
    f:HookScript("OnShow", function() A.SkinTree(f) end)
    if f.title and f.title.SetFont then f.title:SetFont(A.TITLE, 16); f.title:SetTextColor(unpack(C.brass)) end
    local s = f.slot
    if s and s.slotBg then
        s.slotBg:SetTexture(unpack(C.raised))
        s.slotBg:ClearAllPoints(); s.slotBg:SetPoint("TOPLEFT", 3, -3); s.slotBg:SetPoint("BOTTOMRIGHT", -3, 3)
    end
end

---------------------------------------------------------------------------------------------------
-- Гільд-войс: вікно малює сам клієнт (voice.dll)

local function Voice(f)
    Backdrop(f)
    f.title:SetFont(A.TITLE, 15); f.title:SetTextColor(unpack(C.brass))
    f.count:SetFont(A.TEXT, 11)
    for _, t in ipairs({ f.note, f.more }) do t:SetFont(A.TEXT, 11); t:SetTextColor(unpack(C.mute)) end
    local line = A.Fill(f, "ARTWORK", C.line)
    line:SetPoint("TOPLEFT", 12, -35); line:SetPoint("TOPRIGHT", -12, -35); line:SetHeight(A.Px(f))
    Glyph(f.close, "x")
    A.SkinPushButton(f.join)
    if f.toast then f.toast.text:SetFont(A.TEXT, 11) end
    local bar = AmdirVoiceGuildScrollScrollBar
    if bar then
        Slider(bar)
        for _, side in ipairs({ "Up", "Down" }) do
            local b = _G["AmdirVoiceGuildScrollScrollBarScroll" .. side .. "Button"]
            if b then b:SetAlpha(0) end -- гортає коліщатко
        end
    end
    -- рядки додаються, коли вікно розтягують
    local done, wait = 0, 1
    f:HookScript("OnUpdate", function(_, dt)
        wait = wait + dt
        if wait < 0.2 then return end
        wait = 0
        for i = done + 1, #f.rows do
            local row = f.rows[i]
            row.name:SetFont(A.TEXT, 12)
            row.name:SetShadowOffset(1, -1); row.name:SetShadowColor(0, 0, 0, 0.9)
            row:SetHighlightTexture(A.WHITE)
            row:GetHighlightTexture():SetVertexColor(C.brass[1], C.brass[2], C.brass[3], 0.16)
            done = i
        end
    end)
end

local LIST = { AmdirVoiceGuildPanel = Voice, MVCVolumeFrame = Bid, AmdirSpacesFrame = Spaces, AmdirSpacesRules = Bid, WorldBidMainFrame = Bid, WorldBidSettingsFrame = Bid, WorldBidPromptFrame = Bid, WorldBidBuyOrdersFrame = Bid }
A:Module("skins", {
    name = "Вікна аддонів", tip = "AmdirSpaces, аукціон гравців і гільд-войс у тому самому вигляді, що й решта.",
    options = {},
    Enable = function()
        -- частина вікон створюється лише під час першого відкриття
        local wait = 1
        CreateFrame("Frame"):SetScript("OnUpdate", function(self, dt)
            wait = wait + dt
            if wait < 0.5 then return end
            wait = 0
            for name, Skin in pairs(LIST) do
                if _G[name] then LIST[name] = nil; Skin(_G[name]) end
            end
            if not next(LIST) then self:Hide() end
        end)
    end,
})
