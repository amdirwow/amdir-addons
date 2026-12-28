-- Amdir Interface: час відновлення цифрами на іконках.
local _, A = ...

A:Module("cooldowns", {
    name = "Час на іконках", tip = "Скільки лишилось, цифрами просто на іконці заклинання, аури чи речі.", rivals = { "OmniCC", "tullaCC", "CooldownCount" },
    options = {
        { key = "spells", type = "switch", text = "На заклинаннях і речах", default = true, apply = "RefreshTimes" },
        { key = "buffs", type = "switch", text = "На бафах біля рамок", default = true, apply = "RefreshTimes" },
        { key = "debuffs", type = "switch", text = "На дебафах біля рамок", default = true, apply = "RefreshTimes", tip = "І в рейді. Час на твоїх бафах біля карти вмикається в розділі «Бафи»." },
        { key = "min", type = "slider", text = "Не показувати коротші за, с", min = 2, max = 10, step = 1, default = 2 },
    },
    Enable = function(_, db)
        local all = {}
        local function Allowed(cd) return db[cd.amdirKind or "spells"] end
        local function Update(self, dt)
            self.wait = self.wait - dt
            if self.wait > 0 then return end
            local left = self.start + self.duration - GetTime()
            if left <= 0 or not self.cd:IsVisible() then self:Hide() return end
            self.text:SetText(left < 3 and (("%.1f"):format(left):gsub("%.", ",")) or A.Clock(left))
            if left < 3 then self.text:SetTextColor(1, 0.35, 0.3) elseif left < 60 then self.text:SetTextColor(1, 0.9, 0.55) else self.text:SetTextColor(0.85, 0.88, 0.95) end
            self.wait = left < 3 and 0.05 or left < 60 and 0.2 or 0.5
        end
        hooksecurefunc(getmetatable(CreateFrame("Cooldown", nil, A.Hidden)).__index, "SetCooldown", function(cd, start, duration)
            if cd.noTime then return end
            local f = cd.amdirTime
            if start > 0 and duration > db.min then
                local w = cd:GetWidth()
                if w < 15 then return end
                if not f then
                    f = CreateFrame("Frame", nil, cd:GetParent())
                    f:SetAllPoints(cd)
                    f.cd = cd
                    f.text = A.Text(f, 12, nil, "CENTER", nil, true)
                    f.text:SetPoint("CENTER", 1, 0)
                    f:SetScript("OnUpdate", Update)
                    cd.amdirTime = f
                    all[#all + 1] = f
                end
                f:SetFrameLevel(cd:GetFrameLevel() + 2)
                f.text:SetFont(A.TEXT, math.max(9, math.min(20, math.floor(w * 0.42))), "OUTLINE")
                if cd.amdirKind then f.text:ClearAllPoints(); f.text:SetPoint("TOP", 1, 0) end -- внизу кількість зарядів
                f.start, f.duration, f.wait = start, duration, 0
                if Allowed(cd) then f:Show() else f:Hide() end
            elseif f then
                f.start = nil
                f:Hide()
            end
        end)
        function A.RefreshTimes()
            for _, f in ipairs(all) do if f.start and Allowed(f.cd) then f.wait = 0; f:Show() else f:Hide() end end
        end
    end,
})
