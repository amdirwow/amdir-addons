-- Amdir Interface: ігрові вікна можна тягнути мишкою, місце запам'ятовується окремо для кожного.
local _, A = ...

-- Карта й заставки на весь екран; GameMenuFrame стоїть посередині свідомо.
local SKIP = { WorldMapFrame = true, CinematicFrame = true, GameMenuFrame = true, BankFrame = true, AmdirInterfaceOptions = true }
local seen = {}

local function Spots() local d = A.db.drag; d.spots = d.spots or {}; return d.spots end
local function Free(f) return not (InCombatLockdown() and f:IsProtected()) end

local function Put(f)
    local s = Spots()[f:GetName()]
    if not s or f.amdirBusy or not Free(f) or not A.modules.drag.running then return end
    -- здобич під курсором ставить сама гра
    if f == LootFrame and GetCVar("lootUnderMouse") == "1" then return end
    f.amdirBusy = true
    local k = UIParent:GetEffectiveScale() / f:GetEffectiveScale()
    local W, H = UIParent:GetWidth() * k, UIParent:GetHeight() * k
    f:ClearAllPoints()
    -- заголовок завжди лишається на екрані, навіть коли змінився масштаб
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", math.max(60 - f:GetWidth(), math.min(s[1] * k, W - 90)), math.max(60, math.min(s[2] * k, H + 10)))
    f.amdirBusy = nil
end

local function Start(f)
    if not Free(f) then return end
    f.amdirBusy = true
    f:StartMoving()
end
local function Stop(f)
    if not f.amdirBusy then return end
    f:StopMovingOrSizing()
    f:SetUserPlaced(false) -- місце пам'ятаємо самі
    local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local l, t = f:GetLeft(), f:GetTop()
    if l and t then Spots()[f:GetName()] = { l * k, t * k } end
    f.amdirBusy = nil
    Put(f)
end
local function Home(f)
    Spots()[f:GetName()] = nil
    if f.amdirHome then f:ClearAllPoints(); f:SetPoint(unpack(f.amdirHome)) end
    if f:IsShown() and Free(f) then UpdateUIPanelPositions(f) end
end

-- Чи є під курсором щось своє для кліку: вкладка, кнопка, поле. Смужка лежить над усім заголовком і забирала б їхні кліки.
local LIVE = { Button = true, CheckButton = true, EditBox = true, Slider = true }
local function Live(f, grip, x, y)
    for _, c in ipairs({ f:GetChildren() }) do
        if c ~= grip and c:IsVisible() then
            if LIVE[c:GetObjectType()] and c:IsMouseEnabled() and c:GetLeft() then
                local k = c:GetEffectiveScale()
                local l, r, t, b = c:GetHitRectInsets()
                if x >= (c:GetLeft() + l) * k and x <= (c:GetRight() - r) * k and y >= (c:GetBottom() + b) * k and y <= (c:GetTop() - t) * k then return true end
            end
            if Live(c, grip, x, y) then return true end
        end
    end
end
local function Yield(grip, dt)
    grip.wait = (grip.wait or 0) - dt
    if grip.wait > 0 or grip:GetParent().amdirBusy or not grip:GetLeft() then return end
    grip.wait = 0.03
    local x, y = GetCursorPosition()
    local k = grip:GetEffectiveScale()
    if x < grip:GetLeft() * k or x > grip:GetRight() * k or y < grip:GetBottom() * k or y > grip:GetTop() * k then return end
    local on = not Live(grip:GetParent(), grip, x, y)
    if on ~= grip.on then grip.on = on; grip:EnableMouse(on) end
end

-- own - вікно, яке гра не розставляє: { точка... }, куди вертати
function A.Draggable(f, own)
    local name = f and f.GetName and f:GetName()
    if not name or seen[name] or SKIP[name] or not f.StartMoving then return end
    if f:IsMovable() and not own and f:GetScript("OnDragStart") then return end -- вікно вже вміє саме
    seen[name] = f
    f.amdirHome = own
    local function Ready()
        f:SetMovable(true)
        local grip = CreateFrame("Frame", nil, f) -- смужка заголовка: дочірні рамки закривають решту вікна від мишки
        grip:SetPoint("TOPLEFT", 14, -8); grip:SetPoint("TOPRIGHT", -62, -8); grip:SetHeight(28)
        grip:SetFrameLevel(f:GetFrameLevel() + 20) -- вище за сторінку персонажа, що накриває все вікно
        for _, w in ipairs({ grip, f }) do
            if w == grip or f:IsMouseEnabled() then
                w:EnableMouse(true)
                w:RegisterForDrag("LeftButton")
                w:HookScript("OnDragStart", function() Start(f) end)
                w:HookScript("OnDragStop", function() Stop(f) end)
            end
        end
        grip.on = true
        grip:SetScript("OnUpdate", Yield)
        grip:SetScript("OnMouseUp", function(_, b) if b == "RightButton" and IsControlKeyDown() then Home(f) end end)
        f:HookScript("OnHide", function() if f.amdirBusy then Stop(f) end end)
        f:HookScript("OnShow", function() Put(f) end)
        hooksecurefunc(f, "SetPoint", function() Put(f) end)
        Put(f)
    end
    if f:IsProtected() then A.Safe("drag" .. name, Ready) else Ready() end
end

function A.WindowsHome()
    local list = Spots()
    for name in pairs(list) do list[name] = nil; if seen[name] then Home(seen[name]) end end
end

A:Module("drag", {
    name = "Рухомі вікна", tip = "Персонажа, книгу заклинань, завдання, торговця та решту ігрових вікон можна тягнути за заголовок. Вони відкриватимуться там, де ти їх лишиш. Ctrl + правий клік по заголовку повертає вікно на місце.",
    rivals = { "MoveAnything", "BlizzMove" }, options = {},
    Page = function(p, y, w) A.Button(p, 239, 26, "Усі вікна на місця", A.WindowsHome):SetPoint("TOPLEFT", 0, y) end,
    Enable = function(self)
        self.running = true
        for name, info in pairs(UIPanelWindows) do if info.area ~= "full" and _G[name] then A.Draggable(_G[name]) end end
        hooksecurefunc("ShowUIPanel", function(f)
            local info = f and f.GetName and f:GetName() and UIPanelWindows[f:GetName()]
            if info and info.area ~= "full" then A.Draggable(f) end
        end)
        A:On("ADDON_LOADED", function() for name, info in pairs(UIPanelWindows) do if info.area ~= "full" and _G[name] then A.Draggable(_G[name]) end end end)
        if A.questLog then A.Draggable(QuestLogFrame, A.questHome) end
    end,
})
