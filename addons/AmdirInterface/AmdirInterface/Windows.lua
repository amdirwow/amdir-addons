-- Amdir Interface: ігрові вікна в тон решті. Не перемальовуємо їх, лише притлумлюємо сірий камінь і золото,
-- тож вікна інших аддонів і оновлення патча нічого тут не зламають.
local _, A = ...
local C = A.C

local FRAMES = { "CharacterFrame", "PaperDollFrame", "PetPaperDollFrame", "ReputationFrame", "SkillFrame", "TokenFrame", "FriendsFrame", "WhoFrame", "ChannelFrame", "RaidFrame", "MerchantFrame",
    "BankFrame", "TradeFrame", "PVPParentFrame", "PVPFrame", "PVPBattlegroundFrame", "LFDParentFrame", "LFRParentFrame", "WorldMapFrame", "TabardFrame", "DressUpFrame", "PetStableFrame", "GuildInfoFrame",
    "GuildControlPopupFrame", "GuildMemberDetailFrame", "AddFriendFrame", "HelpFrame", "ItemRefTooltip", "GroupLootFrame1", "GroupLootFrame2", "GroupLootFrame3",
    "GroupLootFrame4", "ReadyCheckFrame", "ContainerFrame1", "ContainerFrame2", "ContainerFrame3", "ContainerFrame4", "ContainerFrame5", "ContainerFrame6", "ContainerFrame7", "ContainerFrame8", "MailFrame", "LootFrame" }
local LATE = {
    Blizzard_TalentUI = { "PlayerTalentFrame" }, Blizzard_AchievementUI = { "AchievementFrame", "AchievementFrameHeader" }, Blizzard_AuctionUI = { "AuctionFrame" }, Blizzard_InspectUI = { "InspectFrame", "InspectPaperDollFrame" },
    Blizzard_TradeSkillUI = { "TradeSkillFrame" }, Blizzard_TrainerUI = { "ClassTrainerFrame" }, Blizzard_GlyphUI = {}, Blizzard_Calendar = { "CalendarFrame" },
    Blizzard_ItemSocketingUI = { "ItemSocketingFrame" }, Blizzard_BarbershopUI = { "BarberShopFrame" }, Blizzard_TimeManager = { "TimeManagerFrame" }, Blizzard_GuildBankUI = { "GuildBankFrame" },
}
-- портрети, іконки, сувої й кнопки лишаються як є
local KEEP = { "icon", "portrait", "parchment", "questbg", "qualityborder", "check", "highlight", "glow", "flash", "statusbar", "model", "worldmap\\", "talentframe\\", "maps", "arrow", "money", "coin" }

local function Shade(f, deep)
    for _, r in ipairs({ f:GetRegions() }) do
        if r:IsObjectType("Texture") and not r.amdirShade then
            local path = r:GetTexture()
            local skip = type(path) ~= "string" or path:lower() == "solidtexture" or path == A.WHITE or path:lower():find("amdirinterface", 1, true) -- суцільні кольори наші, їх не гасимо
            if not skip then
                path = path:lower()
                for _, k in ipairs(KEEP) do if path:find(k, 1, true) and not path:find("ui-character", 1, true) then skip = true end end
            end
            if not skip then r.amdirShade = true; r:SetVertexColor(0.42, 0.44, 0.50) end
        end
    end
    if deep < 2 then
        for _, c in ipairs({ f:GetChildren() }) do
            if c:GetObjectType() == "Frame" and not c:IsProtected() then Shade(c, deep + 1) end
        end
    end
end

-- Меню Esc і запитання малюємо самі
local function SkinPushButton(b)
    if not b or b.amdirSkin then return end
    b.amdirSkin = true
    for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do
        local t = b[get](b)
        if t then t:SetTexture(nil); t:SetAlpha(0) end
    end
    local name = b:GetName()
    for _, part in ipairs({ "Left", "Middle", "Right" }) do local t = name and _G[name .. part]; if t then t:SetTexture(nil); t:SetAlpha(0) end end -- частина кнопок сама вертає картинку, коли тиснеш
    local bg = A.Fill(b, "BACKGROUND", C.raised)
    bg:SetAllPoints()
    A.Edge(b)
    b:HookScript("OnEnter", function(self) bg:SetTexture(C.raised[1] * 1.5, C.raised[2] * 1.5, C.raised[3] * 1.5); self:SetEdge(C.brass) end)
    b:HookScript("OnLeave", function(self) bg:SetTexture(unpack(C.raised)); self:SetEdge(C.line) end)
end
A.SkinPushButton = SkinPushButton

A:Module("windows", {
    name = "Темні вікна", tip = "Меню Esc, налаштування гри, клавіші, макроси й запитання у нашому вигляді, решта ігрових вікон - темніші.", rivals = { "Aurora", "Skinner" },
    options = { { key = "shade", type = "switch", text = "Притлумлювати ігрові вікна", default = true, reload = true, tip = "Персонаж, торговець, таланти, аукціон та інші. Книгу заклинань не чіпаємо." },
        { key = "paper", type = "switch", text = "Темні завдання й розмови", default = true, reload = true, tip = "Завдання, розмови, журнал і книги: світлий текст на темному замість пергаменту." } },
    Enable = function(_, db)
        GameMenuFrame:SetBackdrop(nil)
        local menu = CreateFrame("Frame", nil, GameMenuFrame)
        menu:SetPoint("TOPLEFT", 0, 18); menu:SetPoint("BOTTOMRIGHT")
        menu:SetFrameLevel(math.max(0, GameMenuFrame:GetFrameLevel() - 1))
        A.Panel(menu, 0.96)
        GameMenuFrameHeader:SetTexture(nil)
        for _, r in ipairs({ GameMenuFrame:GetRegions() }) do
            if r:IsObjectType("FontString") then r:SetFont(A.TITLE, 16); r:SetTextColor(unpack(C.brass)); r:ClearAllPoints(); r:SetPoint("TOP", 0, 6) end
        end
        GameMenuFrame:HookScript("OnShow", function()
            menu:SetFrameLevel(math.max(0, GameMenuFrame:GetFrameLevel() - 1))
            for _, b in ipairs({ GameMenuFrame:GetChildren() }) do if b:IsObjectType("Button") then SkinPushButton(b) end end
        end)
        for i = 1, STATICPOPUP_NUMDIALOGS do
            local p = _G["StaticPopup" .. i]
            p:SetBackdrop(nil)
            A.Panel(p, 0.97)
            for j = 1, 3 do SkinPushButton(_G["StaticPopup" .. i .. "Button" .. j]) end
            p:HookScript("OnShow", function(self) self:SetBackdrop(nil) end)
        end
        A.SkinOptions()
        A.SkinSocial()
        if A.SkinCharacter then A.SkinCharacter() end -- файл новий: без перезапуску гри його ще нема
        if db.paper then A.DarkPaper() end
        if not db.shade then return end
        local function All(list) for _, name in ipairs(list) do
            local f = _G[name]
            if f and f.GetRegions then
                Shade(f, 0)
                f:HookScript("OnShow", function(self) Shade(self, 0) end)
            end
        end end
        All(FRAMES)
        for addon, list in pairs(LATE) do if IsAddOnLoaded(addon) then All(list); LATE[addon] = {} end end
        A:On("ADDON_LOADED", function(_, name) if LATE[name] then All(LATE[name]); LATE[name] = {} end end)
    end,
})

A:Module("rolls", {
    name = "Розіграш здобичі", tip = "Вікна «потрібно / не відмовлюсь» можна тягнути мишкою, усі їдуть разом. Угорі екрана наступні стають нижче, внизу - вище.",
    Enable = function()
        local first = GroupLootFrame1
        if not first then return end
        local m = A:Mover("rolls", "Розіграш здобичі", first:GetWidth(), first:GetHeight(), "TOP", 0, -130)
        UIPARENT_MANAGED_FRAME_POSITIONS["GroupLootFrame1"] = nil
        m.OnPlace = function()
            local _, y = m:GetCenter()
            local down = (y or 0) > UIParent:GetHeight() / 2
            local at, to = down and "TOP" or "BOTTOM", down and "BOTTOM" or "TOP"
            for i = 1, NUM_GROUP_LOOT_FRAMES or 4 do
                local f = _G["GroupLootFrame" .. i]
                f:ClearAllPoints()
                if i == 1 then f:SetPoint("CENTER", m) else f:SetPoint(at, _G["GroupLootFrame" .. (i - 1)], to, 0, down and -3 or 3) end
            end
        end
        m:OnPlace()
        for i = 1, NUM_GROUP_LOOT_FRAMES or 4 do
            A.Grab(_G["GroupLootFrame" .. i], m)
        end
    end,
})
