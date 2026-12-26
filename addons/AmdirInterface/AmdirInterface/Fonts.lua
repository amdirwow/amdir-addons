-- Amdir Interface: шрифти в усій грі. Три ролі: текст, заголовки, довге читання (завдання, розмови, книги).
local _, A = ...
local C = A.C
local PATH = "Interface\\AddOns\\AmdirInterface\\Media\\"
local GAME = STANDARD_TEXT_FONT

-- Усі мають повну українську абетку.
A.FONTS = {
    { "game", "Ігровий", GAME },
}
for id, name in ("fira=Fira Condensed,philosopher=Philosopher,firasans=Fira Sans,ptsansnarrow=PT Sans Narrow,ptserif=PT Serif,arsenalr=Arsenal,arsenal=Arsenal Bold,robotocondensed=Roboto Condensed,ubuntucondensed=Ubuntu Condensed,opensans=Open Sans,nunito=Nunito,manrope=Manrope,"
    .. "rubik=Rubik,sofiasanscondensed=Sofia Condensed,cuprum=Cuprum,oswald=Oswald,exo2=Exo 2,play=Play,jura=Jura,comfortaa=Comfortaa,montserratalternates=Montserrat Alt,balsamiqsans=Balsamiq,bitter=Bitter,russoone=Russo One,prostoone=Prosto One,"
    .. "kellyslab=Kelly Slab,forum=Forum,yesevaone=Yeseva One,kurale=Kurale,oldstandardtt=Old Standard,playfairdisplaysc=Playfair SC,vollkornsc=Vollkorn SC,cormorantsc=Cormorant SC,alegreyasc=Alegreya SC,underdog=Underdog,"
    .. "ruslandisplay=Ruslan Display,lobster=Lobster,marckscript=Marck Script"):gmatch("([^=,]+)=([^,]+)") do
    A.FONTS[#A.FONTS + 1] = { id, name, PATH .. "Fonts\\" .. id .. ".ttf" }
end
local function File(id, default)
    for _, f in ipairs(A.FONTS) do if f[1] == id then return f[3] end end
    return default
end

local ROLES = { { "text", "Текст", "Кнопки, чат, підказки, рамки." }, { "title", "Заголовки", "Назви вікон і місцевостей." }, { "paper", "Читання", "Завдання, розмови, листи й книги." },
    { "names", "Імена", "Імена над головами гравців та істот у світі. Діє після повторного входу в гру." } }

A:Module("fonts", {
    name = "Шрифти", tip = "Обери роль, а потім шрифт. Кожну назву написано її власним шрифтом.",
    options = {
        { key = "damage", type = "switch", text = "Цифри шкоди над ворогами", default = true, reload = true, tip = "Цей шрифт гра бере під час входу персонажа." },
        { key = "grow", type = "slider", text = "Розмір у вікнах гри", min = -2, max = 4, step = 1, default = 0, reload = true },
        { key = "text", default = "arsenal" }, { key = "title", default = "philosopher" }, { key = "paper", default = "arsenal" }, { key = "names", default = "arsenal" },
    },
    Page = function(p, y, w, Changed)
        local db, role, buttons, tabs = A.db.fonts, "text", {}, {}
        local note = A.Text(p, 12, C.mute)
        note:SetPoint("TOPLEFT", 0, y - 30)
        local function Draw()
            for _, r in ipairs(ROLES) do tabs[r[1]]:On(r[1] == role); if r[1] == role then note:SetText(r[3]) end end
            for id, b in pairs(buttons) do b:On(db[role] == id) end
        end
        local tw, rw = (w - 12) / 3, (w - 18) / 4
        for i, r in ipairs(ROLES) do
            tabs[r[1]] = A.Button(p, rw, 24, r[2], function() role = r[1]; Draw() end)
            tabs[r[1]]:SetPoint("TOPLEFT", (i - 1) * (rw + 6), y)
        end
        for i, f in ipairs(A.FONTS) do
            local b = A.Button(p, tw, 20, f[2] .. " їжак", function() db[role] = f[1]; Changed(); Draw() end):Kind("tab")
            b.label:SetFont(f[3], 13)
            b.label:SetHeight(18)
            b.label:SetJustifyH("LEFT")
            b:SetPoint("TOPLEFT", ((i - 1) % 3) * (tw + 6), y - 50 - math.floor((i - 1) / 3) * 20)
            buttons[f[1]] = b
        end
        Draw()
    end,
    Enable = function() end,
})

local TITLES = { "ZoneTextFont", "SubZoneTextFont", "PVPInfoTextFont", "QuestTitleFont", "QuestFont_Super_Huge", "QuestFont_Shadow_Huge", "QuestFont_Large", "WorldMapTextFont", "DestinyFontLarge",
    "CoreAbilityFont", "SystemFont_OutlineThick_Huge2", "SystemFont_OutlineThick_Huge4", "SystemFont_OutlineThick_WTF", "SystemFont_Shadow_Huge1", "SystemFont_Shadow_Huge3", "GameFont_Gigantic" }
local PAPER = { "QuestFont", "QuestFontNormalSmall", "ItemTextFontNormal", "MailTextFontNormal", "InvoiceTextFontNormal", "InvoiceTextFontSmall" }
local TEXTS = { "SystemFont_Tiny", "SystemFont_Small", "SystemFont_Outline_Small", "SystemFont_Outline", "SystemFont_Shadow_Small", "SystemFont_InverseShadow_Small", "SystemFont_Med1",
    "SystemFont_Shadow_Med1", "SystemFont_Med2", "SystemFont_Med3", "SystemFont_Shadow_Med3", "SystemFont_Large", "SystemFont_Shadow_Large", "SystemFont_Shadow_Outline_Huge2",
    "NumberFont_Shadow_Small", "NumberFont_OutlineThick_Mono_Small", "NumberFont_Shadow_Med", "NumberFont_Outline_Med", "NumberFont_Outline_Large", "NumberFont_Outline_Huge",
    "ReputationDetailFont", "SpellFont_Small", "FriendsFont_Normal", "FriendsFont_Small", "FriendsFont_Large", "FriendsFont_UserText", "GameTooltipHeader", "GameTooltipText",
    "GameTooltipTextSmall", "AchievementFont_Small", "ChatFontNormal", "ChatFontSmall" }

-- Власні вікна й рамки беруть обраний шрифт, навіть коли решту гри лишено як є.
function A.PickFonts()
    local d = A.db.fonts
    if not A.db.on.fonts then d = {} end
    A.TEXT, A.TITLE, A.PAPER, A.NAMES = File(d.text, A.TEXT), File(d.title, A.TITLE), File(d.paper, A.TEXT), File(d.names, A.TEXT)
end

function A.LoadFonts()
    local grow = A.db.fonts.grow
    STANDARD_TEXT_FONT, UNIT_NAME_FONT, NAMEPLATE_FONT = A.TEXT, A.NAMES, A.TEXT
    if A.db.fonts.damage then DAMAGE_TEXT_FONT = A.TITLE end
    local function Set(list, font)
        for _, name in ipairs(list) do
            local f = _G[name]
            if f and f.GetFont then
                local _, size, flags = f:GetFont()
                if size then f:SetFont(font, math.max(8, size + grow), flags) end
            end
        end
    end
    Set(TEXTS, A.TEXT)
    Set(TITLES, A.TITLE)
    Set(PAPER, A.PAPER)
end
