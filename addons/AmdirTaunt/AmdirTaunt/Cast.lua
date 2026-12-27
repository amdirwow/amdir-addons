-- Amdir Taunt: що робить клік або клавіша над гравцем. Гра дозволяє це лише на захищених кнопках,
-- налаштованих до бою, тому макрос сталий, а ціль він бере з-під мишки.
local _, T = ...

local NUMBER = { BUTTON1 = "1", BUTTON2 = "2", BUTTON3 = "3", BUTTON4 = "4", BUTTON5 = "5" }
local NAME = { BUTTON1 = "Ліва", BUTTON2 = "Права", BUTTON3 = "Середня", BUTTON4 = "Миша 4", BUTTON5 = "Миша 5", MOUSEWHEELUP = "Коліщатко вгору", MOUSEWHEELDOWN = "Коліщатко вниз", SPACE = "Пробіл" }
function T.KeyName(key)
    if not key then return "Призначити" end
    local mods, base = key:match("^(.-)([^%-]+)$")
    if key:sub(-1) == "-" then mods, base = key:sub(1, -2), "-" end
    return mods:gsub("ALT%-", "Alt+"):gsub("CTRL%-", "Ctrl+"):gsub("SHIFT%-", "Shift+") .. (NAME[base] or base)
end
local function Split(key) -- "CTRL-SHIFT-BUTTON3" -> "ctrl-shift-", "3"
    local mods, base = key:match("^(.-)(BUTTON%d)$")
    if base then return mods:lower(), NUMBER[base] end
end

local function Known(name) return name and GetSpellInfo(name) and true or false end -- за назвою гра знає лише вивчене
T.Known = Known

function T.Binds()
    local char = T.char
    if char.binds then return end
    char.binds = {}
    local list = {}
    for _, id in ipairs(T.SPELLS[T.CLASS] or {}) do local n = GetSpellInfo(id); if Known(n) then list[#list + 1] = n end end
    if not list[1] then char.binds = nil return end -- провокації ще не вивчено
    local b = char.binds
    b[1] = { key = "BUTTON1", spell = list[1] }
    b[2] = { key = "BUTTON3", spell = list[1] }
    if list[2] then b[3] = { key = "BUTTON2", spell = list[2] }; b[4] = { key = "SHIFT-BUTTON3", spell = list[2] } end
end

function T.Macro(spell)
    if IsHarmfulSpell(spell) then return "/cast [@mouseovertarget,harm,nodead] " .. spell end
    if IsHelpfulSpell(spell) then return "/cast [@mouseovertargettarget,help,nodead] [@mouseover,help,nodead] " .. spell end
    return "/cast " .. spell
end

local keys = CreateFrame("Frame", "AmdirTauntKeys", UIParent, "SecureHandlerBaseTemplate")
local ENTER = [[ for i = 1, (owner:GetAttribute("many") or 0) do self:SetBindingClick(true, owner:GetAttribute("key" .. i), self, "amdir" .. i) end ]]
local LEAVE = [[ self:ClearBindings() ]]

-- own: наша клітинка, там доступні й звичайні ліва та права кнопки
local set, wrapped = {}, {}
local function Teach(f, on, own)
    for _, k in ipairs(set[f] or {}) do f:SetAttribute(k, nil) end
    local list, n = {}, 0
    set[f] = list
    local function Put(k, v) f:SetAttribute(k, v); list[#list + 1] = k end
    if on then for _, b in ipairs(T.char.binds or {}) do if b.key and b.spell then
        local mods, button = Split(b.key)
        if button then
            if own or mods ~= "" or button ~= "1" and button ~= "2" then
                Put(mods .. "type" .. button, "macro"); Put(mods .. "macrotext" .. button, T.Macro(b.spell))
            end
        else
            n = n + 1
            Put("*type-amdir" .. n, "macro"); Put("*macrotext-amdir" .. n, T.Macro(b.spell))
        end
    end end end
    if on then f:RegisterForClicks("AnyUp") end
    if on and n > 0 and not wrapped[f] and f:GetName() then
        wrapped[f] = true
        SecureHandlerWrapScript(f, "OnEnter", keys, ENTER)
        SecureHandlerWrapScript(f, "OnLeave", keys, LEAVE)
        SecureHandlerWrapScript(f, "OnHide", keys, LEAVE)
    end
end
T.Teach = Teach

-- Рамки рейду й групи: усі, що записались у спільний список (oUF, Grid, HealBot...), та ігрові.
local frames = {}
T.frames = frames
local function Fits(f)
    if type(f) ~= "table" or not f.GetAttribute or not f.IsProtected or f.amdirTaunt then return end
    if not select(2, f:IsProtected()) then return end
    local u = f:GetAttribute("unit") or f.unit
    return type(u) == "string" and (u:match("^raid%d+$") or u:match("^party%d$")) and true
end
local function Collect()
    for f in pairs(ClickCastFrames or {}) do if not frames[f] and Fits(f) then frames[f] = true end end
    for i = 1, 40 do
        local f = _G["CompactRaidFrame" .. i]
        if f and not frames[f] and Fits(f) then frames[f] = true end
    end
    for i = 1, 5 do for _, name in ipairs({ "PartyMemberFrame", "CompactPartyFrameMember" }) do
        local f = _G[name .. i]
        if f and not frames[f] and Fits(f) then frames[f] = true end
    end end
end
-- Чи є на екрані рамки рейду, на яких можна працювати.
function T.HasFrames()
    for f in pairs(frames) do if f:IsVisible() then return true end end
end
function T.On(what)
    local w = T.db.where
    if w == "both" then return true end
    if w == "auto" then w = T.HasFrames() and "frames" or "grid" end
    return w == what
end

-- Усе, що чіпає захищені кнопки: лише поза боєм.
function T.Apply()
    T.Binds()
    local n = 0
    for _, b in ipairs(T.char.binds or {}) do if b.key and b.spell and not Split(b.key) then n = n + 1; keys:SetAttribute("key" .. n, b.key) end end
    keys:SetAttribute("many", n)
    T.main = T.char.binds and T.char.binds[1] and T.char.binds[1].spell
    Collect()
    local on = T.On("frames")
    for f in pairs(frames) do Teach(f, on) end
    T.Grid()
end
