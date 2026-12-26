-- Amdir Interface: час відновлення цифрами на іконках.
local _, A = ...

A:Module("cooldowns", {
    name = "Час на іконках", tip = "Скільки лишилось, цифрами просто на іконці закляття, аури чи речі.", rivals = { "OmniCC", "tullaCC", "CooldownCount" },
    options = { { key = "min", type = "slider", text = "Не показувати коротші за, с", min = 2, max = 10, step = 1, default = 2 } },
    Enable = function(_, db)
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
                end
                f:SetFrameLevel(cd:GetFrameLevel() + 2)
                f.text:SetFont(A.TEXT, math.max(9, math.min(20, math.floor(w * 0.42))), "OUTLINE")
                f.start, f.duration, f.wait = start, duration, 0
                f:Show()
            elseif f then
                f:Hide()
            end
        end)
    end,
})
