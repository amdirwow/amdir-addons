-- Raid Manager Plus: автоприйом за кодовим словом.
local _, R = ...
local Print, Name = R.Print, R.Name

local ALIAS = { ["інвайт"] = true, ["инвайт"] = true, ["інв"] = true, ["инв"] = true, ["invite"] = true, ["inv"] = true }
local asked = {}

function R:SetInvite(on)
    self.db.settings.inviteEnabled = on and true or false
    if on and IsInGuild() then GuildRoster() end
    Print(on and "Автоприйом увімкнено: запрошую за словом \"" .. self.db.settings.invitePhrase .. "\"." or "Автоприйом вимкнено.")
    self:Changed()
end

-- "+" годиться лише в особистих: у гільдії ним відповідають на що завгодно.
function R:IsInvitePhrase(text, whisper)
    text = R.Lower(R.Trim(text))
    local phrase = R.Lower(R.Trim(self.db.settings.invitePhrase))
    if text == "" or phrase == "" then return false end
    return text == phrase or (ALIAS[phrase] and (ALIAS[text] or (whisper and text == "+")) or false)
end

local function InMyGuild(name)
    if not IsInGuild() then return false end
    for i = 1, GetNumGuildMembers(true) do if Name((GetGuildRosterInfo(i))) == name then return true end end
    return false
end

function R:InviteRequest(text, sender, whisper)
    local s = self.db.settings
    if not s.inviteEnabled or not (whisper and s.listenWhisper or not whisper and s.listenGuild) then return end
    if not self:IsInvitePhrase(text, whisper) then return end
    local name = Name(sender)
    self:Roster()
    if not name or self.by[name] or (asked[name] or 0) > GetTime() then return end
    asked[name] = GetTime() + 8
    if whisper and s.onlyGuild and not InMyGuild(name) then Print(name .. " проситься, але він не з гільдії.") return end
    if R.InGroup() and not R.CanManage() then Print(name .. " проситься, але запрошувати може лідер або помічник.") return end
    if #self.list >= 40 then Print(name .. " проситься, але рейд повний.") return end
    if not R.InRaid() and GetNumPartyMembers() == 4 then
        if not s.autoConvertRaid then Print(name .. " проситься, але група повна. Створи рейд.") return end
        ConvertToRaid()
        R.After("invite" .. name, 1, function() InviteUnit(name) end)
    else
        InviteUnit(name)
    end
    Print("Запрошую: " .. name)
end

function R:CHAT_MSG_GUILD(text, sender) self:InviteRequest(text, sender, false) end
R.CHAT_MSG_OFFICER = R.CHAT_MSG_GUILD
function R:CHAT_MSG_WHISPER(text, sender) self:InviteRequest(text, sender, true) end

function R:AutoConvert()
    local s = self.db.settings
    if s.inviteEnabled and s.autoConvertRaid and not R.InRaid() and GetNumPartyMembers() > 0 and IsPartyLeader() then ConvertToRaid() end
end
