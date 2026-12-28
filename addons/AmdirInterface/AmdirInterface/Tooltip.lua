-- Amdir Interface: підказки.
local _, A = ...
local C = A.C

A:Module("tooltip", {
    name = "Підказки", tip = "Темні підказки: колір класу, гільдія, ціль того, на кого дивишся, рамка кольором якості речі.",
    rivals = { "TipTac", "TinyTip", "CowTip", "Aurora" },
    options = {
        { key = "cursor", type = "switch", text = "Біля курсора", default = false },
        { key = "target", type = "switch", text = "На кого дивиться", default = true },
        { key = "ids", type = "switch", text = "Номери речей і заклинань", default = false, tip = "Знадобиться, коли пишеш про помилку." },
        { key = "combat", type = "switch", text = "Ховати підказки істот у бою", default = false },
    },
    Enable = function(_, db)
        local BACK = { bgFile = A.WHITE, edgeFile = A.WHITE, edgeSize = 1, insets = { left = 0, right = 0, top = 0, bottom = 0 } }
        local function Paint(t, r, g, b)
            t:SetBackdropColor(C.ink[1], C.ink[2], C.ink[3], 0.94)
            if not r then r, g, b = unpack(C.line) end
            t:SetBackdropBorderColor(r, g, b, 1)
        end
        local function Skin(t)
            if not t or t.amdirSkin then return end
            t.amdirSkin = true
            BACK.edgeSize = A.Px(t)
            t:SetBackdrop(BACK)
            A.Shadow(t, 5)
            Paint(t)
            t:HookScript("OnShow", function(self)
                local r, g, b
                if self.GetItem then
                    local _, link = self:GetItem()
                    local q = link and select(3, GetItemInfo(link))
                    if q and q > 1 then r, g, b = GetItemQualityColor(q) end
                end
                if not r and self.GetUnit and self.amdirColor then r, g, b = unpack(self.amdirColor) end
                Paint(self, r, g, b)
            end)
        end
        for _, name in ipairs({ "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ShoppingTooltip3", "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2", "ItemRefShoppingTooltip3",
            "WorldMapTooltip", "WorldMapCompareTooltip1", "WorldMapCompareTooltip2", "WorldMapCompareTooltip3", "FriendsTooltip", "ConsolidatedBuffsTooltip", "ChatMenu", "EmoteMenu", "LanguageMenu", "VoiceMacroMenu" }) do Skin(_G[name]) end
        local function Menus()
            for i = 1, UIDROPDOWNMENU_MAXLEVELS do Skin(_G["DropDownList" .. i .. "Backdrop"]); Skin(_G["DropDownList" .. i .. "MenuBackdrop"]) end
        end
        Menus()
        hooksecurefunc("UIDropDownMenu_CreateFrames", Menus)

        local m = A:Mover("tooltip", "Підказка", 160, 30, "BOTTOMRIGHT", -14 - 2 * 35, 60)
        hooksecurefunc("GameTooltip_SetDefaultAnchor", function(t, parent)
            if db.cursor then t:SetOwner(parent, "ANCHOR_CURSOR") return end
            t:SetOwner(parent, "ANCHOR_NONE")
            t:ClearAllPoints()
            if AmdirInterfaceBags and AmdirInterfaceBags:IsShown() and not A.db.pos.tooltip then t:SetPoint("BOTTOMRIGHT", AmdirInterfaceBags, "TOPRIGHT", 0, 8)
            else t:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT") end
        end)

        local bar = GameTooltipStatusBar
        bar:SetStatusBarTexture(A.BAR)
        bar:ClearAllPoints()
        bar:SetPoint("BOTTOMLEFT", GameTooltip, "TOPLEFT", 0, 3); bar:SetPoint("BOTTOMRIGHT", GameTooltip, "TOPRIGHT", 0, 3)
        bar:SetHeight(6)
        A.Fill(bar, "BACKGROUND", C.panel, 0.95):SetAllPoints()
        A.Edge(bar, C.black, 1, 1)
        local value = A.Text(bar, 11, C.text, "CENTER", nil, true)
        value:SetPoint("CENTER", 0, 5)
        bar:HookScript("OnValueChanged", function(self, v)
            local _, max = self:GetMinMaxValues()
            value:SetText(v and max and max > 1 and v > 0 and A.Short(v) .. " / " .. A.Short(max) or "")
            if GameTooltip.amdirColor then self:SetStatusBarColor(unpack(GameTooltip.amdirColor)) end
        end)

        GameTooltip:HookScript("OnTooltipCleared", function(self) self.amdirColor = nil end)
        GameTooltip:HookScript("OnTooltipSetUnit", function(self)
            local _, unit = self:GetUnit()
            unit = unit or (UnitExists("mouseover") and "mouseover")
            if not unit then return end
            if db.combat and InCombatLockdown() and self:GetOwner() == UIParent then self:Hide() return end
            local r, g, b
            if UnitIsPlayer(unit) then
                local _, class = UnitClass(unit)
                r, g, b = A.ClassColor(class)
                local name, realm = UnitName(unit)
                GameTooltipTextLeft1:SetText(A.Hex(r, g, b) .. (UnitPVPName(unit) or name) .. "|r" .. (realm and realm ~= "" and " |cff8f99ad" .. realm .. "|r" or "") .. (UnitIsAFK(unit) and " |cffd6a13dвідійшов|r" or UnitIsDND(unit) and " |cfff26657не турбувати|r" or ""))
                local guild, rank = GetGuildInfo(unit)
                if guild and GameTooltipTextLeft2:GetText() and GameTooltipTextLeft2:GetText():find(guild, 1, true) then
                    GameTooltipTextLeft2:SetText("|cff7ddc6a" .. guild .. "|r  |cff8f99ad" .. (rank or "") .. "|r")
                end
            else
                local c = A.modules.units and A.unitColors.reaction[UnitReaction(unit, "player") or 5]
                r, g, b = unpack(c)
            end
            self.amdirColor = { r, g, b }
            bar:SetStatusBarColor(r, g, b)
            if db.target and UnitExists(unit .. "target") then
                local t = unit .. "target"
                if UnitIsUnit(t, "player") then self:AddLine("Дивиться на |cfff26657тебе|r", unpack(C.mute))
                else
                    local tr, tg, tb = 0.93, 0.91, 0.85
                    if UnitIsPlayer(t) then tr, tg, tb = A.ClassColor(select(2, UnitClass(t))) end
                    self:AddLine("Дивиться на " .. A.Hex(tr, tg, tb) .. UnitName(t) .. "|r", unpack(C.mute))
                end
            end
        end)
        local function Item(self)
            if not db.ids then return end
            local _, link = self:GetItem()
            local id = link and link:match("item:(%d+)")
            if id then self:AddLine("Річ " .. id, unpack(C.mute)); self:Show() end
        end
        GameTooltip:HookScript("OnTooltipSetItem", Item)
        ItemRefTooltip:HookScript("OnTooltipSetItem", Item)
        GameTooltip:HookScript("OnTooltipSetSpell", function(self)
            local id = db.ids and select(3, self:GetSpell())
            if id then self:AddLine("Заклинання " .. id, unpack(C.mute)); self:Show() end
        end)
        hooksecurefunc(GameTooltip, "SetUnitAura", function(self, unit, i, filter)
            local id = db.ids and select(11, UnitAura(unit, i, filter))
            if id then self:AddLine("Заклинання " .. id, unpack(C.mute)); self:Show() end
        end)
    end,
})
