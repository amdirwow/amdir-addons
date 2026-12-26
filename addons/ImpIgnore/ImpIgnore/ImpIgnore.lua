local aname, MenuClass = ...
aname = aname .. "Frame"

local Invite = InviteUnit

local f = CreateFrame("Frame", aname)

local sec = 1
local minute = 60 * sec
local hr = 60 * minute
local day = 24 * hr
local week = 7 * day

local timeTable = {
	s = 1,
	m = 60 * sec,
	h = 60 * minute,
	d = 24 * hr,
	w = 7 * day,
}
local events = {
	CHAT_MSG_CHANNEL = {},
	CHAT_MSG_EMOTE = {},
	CHAT_MSG_GUILD = {},
	CHAT_MSG_GUILD_ACHIEVEMENT = {},
	CHAT_MSG_ACHIEVEMENT = {},
	CHAT_MSG_OFFICER = {},
	CHAT_MSG_PARTY = {},
	CHAT_MSG_RAID = {},
	CHAT_MSG_RAID_LEADER = {},
	CHAT_MSG_RAID_WARNING = {},
	CHAT_MSG_SAY = {},
	CHAT_MSG_TEXT_EMOTE = {},
	CHAT_MSG_WHISPER = {},
	CHAT_MSG_YELL = {},
	IGNORELIST_UPDATE = {},
}

local realm = GetRealmName()
local pname = UnitName("player")
local names = {}
local blockedCount = {}
ImpIgnoreIgnores = {}
ImpIgnoreIgnores[realm] = {}
ImpIgnoreIgnores["settings"] = {} -- global settings
ImpIgnoreSettings = {} -- character settings - overrides global settings

local REMOVED = "Removed %d |4player:players; from your ignore list."
local SLASH_HELP = "/impignore [char|global] [<seconds> or <number>[smhdw]]"

-- Even though I am replacing them, hook them all just in case.
Blizz_AddIgnore = AddIgnore
Blizz_DelIgnore = DelIgnore
Blizz_GetNumIgnores = GetNumIgnores
Blizz_GetIgnoreName = GetIgnoreName
Blizz_AddOrDelIgnore = AddOrDelIgnore
Blizz_SetSelectedIgnore = SetSelectedIgnore
Blizz_GetSelectedIgnore = GetSelectedIgnore
Blizz_IgnoreList_Update = IgnoreList_Update

local function UpdateCheck()
	local temp = {}
	temp.settings = ImpIgnoreIgnores.settings
	
	for realm, data in pairs(ImpIgnoreIgnores) do
		if realm ~= "settings" and realm ~= "times" then
			temp[realm] = temp[realm] or {}
			for i, name in pairs(data) do
				if type(name) == "string" then
					local t = ImpIgnoreIgnores.times and ImpIgnoreIgnores.times[realm] and ImpIgnoreIgnores.times[realm][i]
					table.insert(temp[realm], {
						name = name,
						time = t or time(),
					})
				else
					temp[realm][i] = name
				end
			end
		end
	end
	ImpIgnoreIgnores = temp
end

local function impSort()
	local temp = {}
	for i, vi in pairs(ImpIgnoreIgnores[realm]) do
		for j, vj in pairs(ImpIgnoreIgnores[realm]) do
			if vi.name and vj.name and vi.name < vj.name then
				tcopy(temp, vi)
				tcopy(vi, vj)
				tcopy(vj, temp)
			end
		end
	end
	IgnoreListFrame.waitingForSort = nil
	--[[
	times = wipe(times)
	for i, name in pairs(ImpIgnoreIgnores[realm]) do
		times[name] = ImpIgnoreIgnores["times"][realm][i]
	end
	sort(ImpIgnoreIgnores[realm])
	ImpIgnoreIgnores["times"][realm] = wipe(ImpIgnoreIgnores["times"][realm])
	for i, name in pairs(ImpIgnoreIgnores[realm]) do
		ImpIgnoreIgnores["times"][realm][i] = times[name]
	end	
	--]]
end

local addNoteStatic = "IMPIGNORE_ADDNOTE"

local function AddNote(i, msg)
	if not msg and ImpIgnoreIgnores[realm][i] then
		StaticPopupDialogs[addNoteStatic].note = ImpIgnoreIgnores[realm][i].reason
		local dialog = StaticPopup_Show(addNoteStatic, ImpIgnoreIgnores[realm][i].name)
		if dialog then
			dialog.data = i
		end
	elseif ImpIgnoreIgnores[realm][i] then
		ImpIgnoreIgnores[realm][i].reason = msg
	end
end

StaticPopupDialogs[addNoteStatic] = {
	text = "Add reason for %s. Leave blank to not set a reason.",
	button1 = ACCEPT,
	hasEditBox = 1,
	OnAccept = function(self, data)
		AddNote(self.data, self.editBox:GetText());
	end,
	OnShow = function(self)
		self.editBox:SetFocus();
		if StaticPopupDialogs[addNoteStatic].note then
			self.editBox:SetText(StaticPopupDialogs[addNoteStatic].note)
		end
	end,
	OnHide = function(self)
		local ChatFrameEditBox = ChatEdit_GetActiveWindow()
		if ( ChatFrameEditBox and ChatFrameEditBox:IsShown() ) then
			ChatEdit_FocusActiveWindow()
		end
		self.editBox:SetText("");
		self.data = nil
		IgnoreList_Update()
	end,
	EditBoxOnEnterPressed = function(self, data)
		local parent = self:GetParent();
		AddNote(parent.data, parent.editBox:GetText());
		parent:Hide();
	end,
	EditBoxOnEscapePressed = function(self)
		self:GetParent():Hide();
	end,
	timeout = 0,
	exclusive = 1,
	hideOnEscape = 1
};

StaticPopupDialogs["INVITE_ANYWAY"] = {
	text = "You are ignoring %s. Invite anyway?",
	button1 = YES,
	button2 = NO,
	OnAccept = function(self, data)
		Invite(self.data);
	end,
	OnCancel = function(self)
		self:Hide();
	end,
	hideOnEscape = 1
};

-- Check if val is already being ignored. If it is, return the index in which it lives currently.
local function ignored(val)
	if not val then
		return
	end
	for i, v in pairs(ImpIgnoreIgnores[realm]) do
		if string.utf8lower(val) == string.utf8lower(tostring(v.name)) then
			return i, v.reason
		end
	end
end

function InviteUnit(name)
	if ignored(name) then
		local dialog = StaticPopup_Show("INVITE_ANYWAY", name)
		if dialog then
			dialog.data = name
		end
	else
		Invite(name)
	end
end

local function CountChars(haystack, needle)
	needle = string.utf8sub(needle, 1, 1) -- truncate to 1 character
	haystack = string.utf8lower(tostring(haystack));
	needle = string.utf8lower(tostring(needle));
	local ret, pos = 0, 0
	for i = 1, string.utf8len(haystack) do
		local char = string.utf8sub(haystack, i, i)
		if char == needle then
			ret = ret + 1;
		end
	end
	return ret
end

local function getSeconds(...)
	local r, p, m1, m2 = 0
	for i = 1, select("#", ...) do
		p = select(i, ...)
		m1, m2 = strmatch(p, "([%d%.]*)([shdwm])")
		if m1 and m2 and CountChars(m1, ".") <= 1 then
			r = r + (tonumber(m1) * timeTable[m2])
		end
	end
	return r
end


-- add name to tab - use the time as the index
local function insertName(tab, name)
	tinsert(tab, type(name) == "table" and name or { name = name, time = time() })
--	ImpIgnoreIgnores["times"][realm][#tab] = time()
	impSort()
end

-- remove name from tab
local function removeName(tab, t)
	tremove(tab, t)
--	ImpIgnoreIgnores["times"][realm][t] = nil
	impSort()
end

-- Check if val is being ignored by Blizzard. If it is, return the index at which it currently lives.
local function blizz_ignored(val)
	if not val then
		return
	end
	for i = 1, Blizz_GetNumIgnores() do
		if val == Blizz_GetIgnoreName(i) then
			return i
		end
	end
end

--[[ Adding and removing elements from an array creates gaps in continuity.
 	convert
 table {
 	[1] = "something",
 	[3] = "something else",
 	[10] = "something different",
 }
 	to
 table {
 	[1] = "something",
 	[2] = "something else",
 	[3] = "something different",
 }
--]]
local function RemoveGaps()
	names = wipe(names)
--	times = wipe(times)
--	local index = 1
	for i, name in pairs(ImpIgnoreIgnores[realm]) do
		if name and name.name ~= UNKNOWN and name.name ~= UNKNOWNOBJECT then
			tinsert(names, name)
--			times[index] = ImpIgnoreIgnores["times"][realm][i]
--			index = index + 1
		end
	end
--	ImpIgnoreIgnores["times"][realm] = wipe(ImpIgnoreIgnores["times"][realm])
	ImpIgnoreIgnores[realm] = wipe(ImpIgnoreIgnores[realm])
	for i, name in pairs(names) do
		tinsert(ImpIgnoreIgnores[realm], name)
--		ImpIgnoreIgnores["times"][realm][i] = times[i] or time()
	end
end

function tcopy(a, b)
	wipe(a)
	for k,v in pairs(b) do
		a[k] = v
	end
end

-- print() one msg in color.
local function sendNotice(msg)
	ChatFrame1:AddMessage(msg, ChatTypeInfo["SYSTEM"].r, ChatTypeInfo["SYSTEM"].g, ChatTypeInfo["SYSTEM"].b, ChatTypeInfo["SYSTEM"].id)
end

local units = {
	"focus",
	"mouseover",
	"target",
	"focus-target",
	"mouseover-target",
	"target-target",
	"focus-target-target",
	"mouseover-target-target",
	"target-target-target",
}

local validUnits = {}
local function FindUnitName(name)
	if UnitName(name) then
		return name -- the player is in your party/raid
	end
	for _, unit in pairs(validUnits) do
		--print("Checking", name, unit)
		if name == UnitName(unit) then
			return unit
		end
	end
end

local function CheckForValidUnit()
	wipe(validUnits)
	local ret
	for _, unit in pairs(units) do
		if UnitExists(unit) then
			tinsert(validUnits, unit)
			ret = 1
		end
	end
	return ret
end

function IgnoreList_Update()
	-- expire old ignores
	if ImpIgnoreIgnores["settings"].expire or ImpIgnoreSettings.expire then
		local removed = 0
		local expire = time() - (ImpIgnoreSettings.expire or ImpIgnoreIgnores["settings"].expire or 0)
		for i, t in pairs(ImpIgnoreIgnores[realm]) do
			if expire > t.time and not blizz_ignored(t.name) then
				removeName(ImpIgnoreIgnores[realm], i)
				removed = removed + 1
			end
		end
		if removed > 0 then
			sendNotice(REMOVED:format(removed))
			RemoveGaps()
		end
	end
	if CheckForValidUnit() then
		-- to do: capture /who data if available
		for i, t in pairs(ImpIgnoreIgnores[realm]) do
			local unit = FindUnitName(t.name)
			if unit then
				t.lastKnownLevel = UnitLevel(unit)
				t.lastKnownClass = select(2, UnitClass(unit))
				t.lastKnownRace = select(2, UnitRace(unit))
				t.lastKnownSex = UnitSex(unit)
				t.lastKnownGuild = GetGuildInfo(unit)
			end
		end
	end	
	local name
	for i = 1, Blizz_GetNumIgnores() do
		name = Blizz_GetIgnoreName(i)
		if not ignored(name) then
			insertName(ImpIgnoreIgnores[realm], name)
		end
	end
	local numIgnores = GetNumIgnores();
	local nameText;
	local ignoreButton;
	local reason
	FriendsFrame.selectedIgnore = GetSelectedIgnore();
	if ( numIgnores > 0 ) then
		if ( FriendsFrame.selectedIgnore == 0 ) then
			SetSelectedIgnore(1);
		end
		FriendsFrameUnsquelchButton:Enable();
	else
		FriendsFrameUnsquelchButton:Disable();
	end
	if IgnoreListFrame:IsShown() and not IgnoreListFrame.waitingForSort then
		local ignoreOffset = FauxScrollFrame_GetOffset(FriendsFrameIgnoreScrollFrame);
		local ignoreIndex, displayText;
		for i=1, IGNORES_TO_DISPLAY, 1 do
			ignoreIndex = i + ignoreOffset;
			name, reason = GetIgnoreName(ignoreIndex)
			ignoreButton = _G["FriendsFrameIgnoreButton"..i];
			if not ignoreButton.playerText then
				ignoreButton.playerText = CreateFrame("Frame", "FriendsFrameIgnoreButton"..i.."OverlayLeft", ignoreButton, "FriendsFrameIgnoreButtonTemplate")
				ignoreButton.playerText:SetPoint("TOPLEFT")
				ignoreButton.playerText:SetWidth(ignoreButton:GetWidth())
				ignoreButton.playerText:SetHeight(ignoreButton:GetHeight())
				ignoreButton.playerText:EnableMouse(false)
				ignoreButton.playerText.text = ignoreButton.playerText.name
				ignoreButton.playerText.text:ClearAllPoints()
				ignoreButton.playerText.text:SetPoint("LEFT")
			end
			if not ignoreButton.msgsText then
				ignoreButton.msgsText = CreateFrame("Frame", "FriendsFrameIgnoreButton"..i.."OverlayRight", ignoreButton, "FriendsFrameIgnoreButtonTemplate")
				ignoreButton.msgsText:SetWidth(ignoreButton:GetWidth())
				ignoreButton.msgsText:SetHeight(ignoreButton:GetHeight())
				ignoreButton.msgsText:EnableMouse(false)
				ignoreButton.msgsText.text = ignoreButton.msgsText.name
				ignoreButton.msgsText.text:ClearAllPoints()
				ignoreButton.msgsText.text:SetPoint("RIGHT", 10, 0)
				ignoreButton.msgsText.text:SetJustifyH("RIGHT")
			end
			ignoreButton.msgsText:ClearAllPoints()
			if numIgnores > IGNORES_TO_DISPLAY then
				ignoreButton.msgsText:SetPoint("TOPRIGHT", -1 * FriendsFrameIgnoreScrollFrameScrollBar:GetWidth(), 0)
			else
				ignoreButton.msgsText:SetPoint("TOPRIGHT")
			end
			if blizz_ignored(name) then
				displayText = "|cffff0000" .. name .. "|r"
				ignoreButton.blizz_ignored = 1
			elseif name == UNKNOWN or name == UNKNOWNOBJECT then
				displayText = "|cffcccccc" .. name .. "|r"
			else
				displayText = name
				ignoreButton.blizz_ignored = nil
			end
			ignoreButton.ignoreName = name
			ignoreButton.ignoreReason = reason
			ignoreButton.ignoreDate = ImpIgnoreIgnores[realm][ignoreIndex] and ImpIgnoreIgnores[realm][ignoreIndex].time or time()
			ignoreButton.msgs = blockedCount[name] or 0
			ignoreButton.playerText.text:SetText(displayText)
			ignoreButton.msgsText.text:SetText(ignoreButton.msgs)
	--		nameText = _G["FriendsFrameIgnoreButton"..i.."ButtonTextName"];
	--		nameText:SetText("");
			ignoreButton:SetID(ignoreIndex);
			if not ignoreButton:GetScript("OnEnter") then
				ignoreButton:SetScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
					GameTooltip:SetText(self.ignoreName, 0, 255, 0)
					if self.ignoreName == UNKNOWN or self.ignoreName == UNKNOWNOBJECT then
						GameTooltip:AddLine("This entry is anomalous and cannot be hidden for some reason.")
					else
						GameTooltip:AddLine("Messages Blocked: " .. self.msgs)
						GameTooltip:AddLine("Added: " .. date("%x %X", self.ignoreDate))
						local expire = ImpIgnoreSettings.expire or ImpIgnoreIgnores["settings"].expire
						if expire and not self.blizz_ignored then
							GameTooltip:AddLine("Expires: " .. (date("%x %X", self.ignoreDate + expire) or "#inf"))
						end
						if self.ignoreReason and self.ignoreReason ~= "" then
							GameTooltip:AddLine("Reason: " .. self.ignoreReason)
						end
						if self.blizz_ignored then
							GameTooltip:AddLine("This person is on Blizzard's default ignore list.\nCtrl-Click the \"" .. STOP_IGNORE .. "\" button if you wish to remove this person from Blizzard's list.\nUntil then, this player will be permenantly ignored.", 1, 0, 0)
						end
					end
					GameTooltip:Show()
				end)
			end
			if not ignoreButton.OnClick then
				ignoreButton.OnClick = 1
				ignoreButton:RegisterForClicks("AnyUp")
				ignoreButton:HookScript("OnClick", function(self, button, ...)
					if button == "RightButton" then
						self.menu:SetAttribute(1, "text", "|cff00ff00" .. self.ignoreName .. "|r")
						self.menu:SetAttribute(2, "ignoreIndex", (ignored(self.ignoreName)))
						self.menu:Show()
					end
					if not self.ignoreName then
						return
					end
					if IsControlKeyDown() then
						if self.blizz_ignored then
							Blizz_DelIgnore(self.ignoreName)
							self.blizz_ignored = nil
						else
							Blizz_AddIgnore(self.ignoreName)
							self.blizz_ignored = 1
						end
					end
					SetSelectedIgnore((ignored(self.ignoreName)))
					self:GetScript("OnEnter")(self)
				end)
			end
			if not ignoreButton:GetScript("OnLeave") then
				ignoreButton:SetScript("OnLeave", function(self)
					GameTooltip:Hide()
				end)
			end
			if not ignoreButton:GetScript("OnDoubleClick") then
				ignoreButton:SetScript("OnDoubleClick", function(self, ...)
					AddNote((ignored(self.ignoreName)))
				end)
			end
			-- Update the highlight
			if ( ignoreIndex == FriendsFrame.selectedIgnore ) then
				ignoreButton:LockHighlight();
			else
				ignoreButton:UnlockHighlight();
			end
			
			if ( ignoreIndex > numIgnores ) then
				ignoreButton:Hide();
			else
				ignoreButton:Show();
			end
		end
		
		-- ScrollFrame stuff
		FauxScrollFrame_Update(FriendsFrameIgnoreScrollFrame, numIgnores, IGNORES_TO_DISPLAY, FRIENDS_FRAME_IGNORE_HEIGHT );
	end
end

FriendsFrameUnsquelchButton:SetScript("OnClick", function(self, button)
	FriendsFrame_UnIgnore()
end)

local function SlashCmdList_AddSlashCommand(name, func, ...)
	SlashCmdList[name] = func
	for i = 1, select('#', ...) do
		command = select(i, ...)
		if string.utf8sub(command, 1, 1) == '/' then
			command = string.utf8sub(command, 2)
		end
		_G['SLASH_' .. name .. i] = '/' .. command
	end
end

function FriendsFrame_UnIgnore()
	local name = GetIgnoreName(FriendsFrame.selectedIgnore);
	if IsControlKeyDown() then
		Blizz_DelIgnore(name)
	else
		DelIgnore(name)
	end
	IgnoreList_Update()
end

SlashCmdList["IGNORE"] = function(msg)
	if ( (msg ~= "" or UnitIsPlayer(msg)) and not UnitIsUnit(msg, "player") ) then
		if msg == "" then
			msg = UnitName("target")
		end
		AddOrDelIgnore(msg);
	else
		ToggleIgnorePanel();
	end
end

-- Unlike /ignore, this slash command only removes the name from Blizzard's lists.
SlashCmdList_AddSlashCommand("BLIZZ_IGNORE", function(msg)
	if msg == "clear list" then
		for i = 1, Blizz_GetNumIgnores() do
			Blizz_DelIgnore((Blizz_GetIgnoreName(i)))
		end
		IgnoreList_Update()
	else
		if ( (msg ~= "" or UnitIsPlayer(msg)) and not UnitIsUnit(msg, "player") ) then
			if msg == "" then
				msg = UnitName("target")
			end
			Blizz_DelIgnore(msg)
		else
			ToggleIgnorePanel()
		end
	end
end, "/blizzignore")

SlashCmdList_AddSlashCommand("IMPIGNORE", function(msg)
	local l, r = strsplit(" ", string.utf8lower(msg), 2)
	if r then
		local sec = getSeconds(strsplit(" ", r))
		if l == "char" and sec then
			ImpIgnoreSettings.expire = sec > 0 and sec or nil
			sendNotice("ImpIgnore will delete ignores" .. (ImpIgnoreSettings.expire and " older than " .. SecondsToTime(ImpIgnoreSettings.expire) or " never") .. ".")
		elseif l == "global" and sec then
			ImpIgnoreIgnores["settings"].expire = sec > 0 and sec or nil
			ImpIgnoreSettings.expire = nil
			sendNotice("ImpIgnore will delete ignores" .. (ImpIgnoreIgnores["settings"].expire and " older than " .. SecondsToTime(ImpIgnoreIgnores["settings"].expire) or " never") .. ".")
		else
			sendNotice(SLASH_HELP)
		end
	else
		sendNotice(SLASH_HELP)
	end
end, "/impignore")

function AddIgnore(name)
	local unitName = UnitName(name)
	if unitName then
		name = unitName
	end
	if name then
		name = string.utf8upper(string.utf8sub(name, 1, 1)) .. string.utf8sub(name, 2)
		if name == pname then
			return sendNotice(ERR_IGNORE_SELF)
		end
		if ignored(name) then
			return sendNotice(format(ERR_IGNORE_ALREADY_S, name))
		end
		insertName(ImpIgnoreIgnores[realm], {name = name, time = time()})
		RemoveGaps()
		sendNotice(format(ERR_IGNORE_ADDED_S, name))
		IgnoreList_Update()
		AddNote((ignored(name)))
	end
end

function DelIgnore(name)
	local unitName = UnitName(name)
	if unitName then
		name = unitName
	end
	if name then
		local blizzDel = false
		if blizz_ignored(name) then
			Blizz_DelIgnore(name)
			blizzDel = true
		end
		name = string.utf8upper(string.utf8sub(name, 1, 1)) .. string.utf8sub(name, 2)
		removeName(ImpIgnoreIgnores[realm], ignored(name))
		RemoveGaps()
		if ignored(name) then
			sendNotice("Failed to remove "..name..".")
		elseif not blizzDel then
			sendNotice(format(ERR_IGNORE_REMOVED_S, name))
		end
--		IgnoreList_Update()
	end
end

function AddOrDelIgnore(name)
	if ignored(name) then
		DelIgnore(name)
	else
		AddIgnore(name)
	end
end

function SetSelectedIgnore(index)
	FriendsFrame.selectedIgnore = index
	IgnoreList_Update()
end

function GetSelectedIgnore()
	return FriendsFrame.selectedIgnore
end

function GetNumIgnores()
	return ImpIgnoreIgnores[realm] and #ImpIgnoreIgnores[realm] or 0
end

function GetIgnoreName(index)
	if ImpIgnoreIgnores[realm][index] then
		return (ImpIgnoreIgnores[realm][index].name or UNKNOWNOBJECT), ImpIgnoreIgnores[realm][index].reason
	end
end

local fallback_fname = ""
local function CollectFramesForEvent(tabID, ...)
	local f
	if Cellular then
		fallback_fname = "Cellular"
	elseif WIM then
		fallback_fname = "WIM"
	end
	for i = 1, select("#", ...) do
		f = select(i, ...)
		if f:GetName() ~= aname then
			if not f.Blizz_UnregisterEvent then
				f.Blizz_UnregisterEvent = f.UnregisterEvent
				function f:UnregisterEvent(event)
					self:Blizz_UnregisterEvent(event)
					if events[event] then
						events[event][self:GetName() or fallback_fname] = nil
					end
				end
			end
			if not f.Blizz_RegisterEvent then
				f.Blizz_RegisterEvent = f.RegisterEvent
				function f:RegisterEvent(event)
					if events[event] then
						self:Blizz_UnregisterEvent(event)
						events[event][self:GetName() or fallback_fname] = self
					else
						self:Blizz_RegisterEvent(event)
					end
				end
			end
			if events[tabID] then
				events[tabID][f:GetName() or fallback_fname] = f
			end
			f:Blizz_UnregisterEvent(tabID)
		end
	end
end

f:RegisterEvent("VARIABLES_LOADED")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:RegisterEvent("DUEL_REQUESTED")
f:RegisterEvent("TRADE_REQUEST")
f:RegisterEvent("GUILD_INVITE_REQUEST")
f:RegisterEvent("PARTY_INVITE_REQUEST")
f:RegisterEvent("PARTY_MEMBERS_CHANGED")

local invites = {
	["DUEL_REQUESTED"] = function()
		CancelDuel()
		StaticPopup_Hide("DUEL_REQUESTED")
	end,
	["TRADE_REQUEST"] = function()
		CancelTrade()
		StaticPopup_Hide("TRADE")
		TradeFrame:Hide()
	end,
	["GUILD_INVITE_REQUEST"] = function()
		DeclineGuild()
		StaticPopup_Hide("GUILD_INVITE")
	end,
	["PARTY_INVITE_REQUEST"] = function()
		DeclineGroup()
		StaticPopup_Hide("PARTY_INVITE")
	end,
}

local eventHandler, frames_CHAT_MSG_WHISPER_INFORM
frames_CHAT_MSG_WHISPER_INFORM = {}
--ERR_IGNORING_YOU_S

local function GetCHAT_MSG_WHISPER_INFORMFrames(...)
	frames_CHAT_MSG_WHISPER_INFORM = wipe(frames_CHAT_MSG_WHISPER_INFORM)
	f:RegisterEvent("CHAT_MSG_WHISPER_INFORM")
	for i = 1, select("#", ...) do
		local frame = select(i, ...)
		frame:UnregisterEvent("CHAT_MSG_WHISPER_INFORM")
		insertName(frames_CHAT_MSG_WHISPER_INFORM, f)
	end
end

local informTimer = 60
local startTimer = time()
local function InformIgnored(player)
	local curTime = time()
	if informTimer < curTime - startTimer then
		return
	end
	startTimer = curTime
	GetCHAT_MSG_WHISPER_INFORMFrames(GetFramesRegisteredForEvent("CHAT_MSG_WHISPER_INFORM"))
	SendChatMessage(format(ERR_IGNORING_YOU_S, pname), "WHISPER", nil, player)
end

local function Restore_CHAT_MSG_WHISPER_INFORM()
	f:UnregisterEvent("CHAT_MSG_WHISPER_INFORM")
	for _, frame in pairs(frames_CHAT_MSG_WHISPER_INFORM) do
		frame:RegisterEvent("CHAT_MSG_WHISPER_INFORM")
	end
end
local partyIgnoreStatic = "IMPIGNORE_PARTY_MEMBER_IGNORED"
StaticPopupDialogs[partyIgnoreStatic] = {
	text = "The following ignored players are in your party: %s",
	delayText = OKAY .. ": %d",
	button1 = "",
	OnAccept = function(self, data)
		self:Hide()
	end,
	OnShow = function(self)
		local parent = self
		self.timeleft = 20
		self.extraFrame:SetAllPoints(self.text)
		self.extraFrame:Show()
		self.extraFrame:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self)
			GameTooltip:AddLine("Ignored Party Members", 0, 1, 0, 1)
			local players = StaticPopupDialogs[partyIgnoreStatic].players
			for player, reason in pairs(players) do
				--print(player, reason)
				if not(reason) or reason == "" then
					reason = "No reason given."
				end
				GameTooltip:AddDoubleLine(player, reason)
			end
			GameTooltip:Show()
		end)
		self.extraFrame:SetScript("OnLeave", GameTooltip_Hide)
	end,
	OnHide = function(self)
		self.extraFrame:SetScript("OnEnter", nil)
		self.extraFrame:SetScript("OnLeave", nil)
	end,
	timeout = 20,
	hideOnEscape = 1,
	players = {},
};

for index = 1, STATICPOPUP_NUMDIALOGS, 1 do
	local frame = _G["StaticPopup"..index];
	if frame then
		frame:HookScript("OnUpdate", function(self, ...)
			if self.which == partyIgnoreStatic then
				local button1 = _G[self:GetName().."Button1"];
				local info = StaticPopupDialogs[self.which];
				button1:SetFormattedText(info.delayText, self.timeleft)
			end
		end)
	end
end

local tempNames = {}
f:SetScript("OnEvent", function(self, event, requester, author, ...)
	if events[event] then
		CollectFramesForEvent(event, GetFramesRegisteredForEvent(event))
	end
	if event == "CHAT_MSG_WHISPER_INFORM" then
		Restore_CHAT_MSG_WHISPER_INFORM()
	elseif event == "PARTY_MEMBERS_CHANGED" then
		local players = StaticPopupDialogs[partyIgnoreStatic].players
		local names = ""
		if GetNumPartyMembers() == 0 then
			wipe(players)
		end
		wipe(tempNames)
		for name in pairs(players) do
			if not UnitName(name) then
				players[name] = nil
			end
		end
		for i, v in pairs(ImpIgnoreIgnores[realm]) do
			local name = UnitName(v.name)
			local reason = v.reason
			if name and name ~= UNKNOWN and name ~= UNKNOWNOBJECT and not players[name] then
				tinsert(tempNames, name)
				players[name] = reason or ""
			end
		end
		if #tempNames > 0 then
			for i, name in pairs(tempNames) do
				names = names .. (i == #tempNames and #tempNames ~= 1 and " and " or " ") .. name .. (i == #tempNames and "" or ",")
			end
			StaticPopup_Show(partyIgnoreStatic, names)
		end
	elseif event == "VARIABLES_LOADED" then
		IgnoreListFrame:HookScript("OnShow", function(self)
			impSort()
		end)
		IgnoreListFrame:HookScript("OnHide", function(self)
			self.waitingForSort = 1
		end)
		ImpIgnoreIgnores = ImpIgnoreIgnores or {}
		ImpIgnoreIgnores[realm] = ImpIgnoreIgnores[realm] or {}
		ImpIgnoreIgnores["settings"] = ImpIgnoreIgnores["settings"] or {} -- global settings
		UpdateCheck()
--		ImpIgnoreIgnores["times"] = ImpIgnoreIgnores["times"] or {}
--		ImpIgnoreIgnores["times"][realm] = ImpIgnoreIgnores["times"][realm] or {}
		ImpIgnoreSettings = ImpIgnoreSettings or {} -- character settings - overrides global settings
		
--		ImpIgnoreIgnores["frames"] = events
		-- remove UnitName("player") and sanity checks
		for i, v in pairs(ImpIgnoreIgnores[realm]) do
			if v.name == pname then
				removeName(ImpIgnoreIgnores[realm], i)
--			else
--				ImpIgnoreIgnores["times"][realm][i] = ImpIgnoreIgnores["times"][realm][i] or time()
			end
		end
		RemoveGaps()
		
--		ImpIgnoreIgnores.Debug = events
	elseif event == "PLAYER_ENTERING_WORLD" then
		self:UnregisterEvent("PLAYER_ENTERING_WORLD")
		IgnoreList_Update()
		for event in pairs(events) do
			CollectFramesForEvent(event, GetFramesRegisteredForEvent(event))
			self:RegisterEvent(event)
		end
		FriendsFrameIgnorePlayerButton:SetScript("OnClick", function(self, button)
			if ( UnitCanCooperate("player", "target") and not UnitIsUnit("target", "player") and UnitIsPlayer("target") ) then
				AddIgnore(UnitName("target"));
			else
				StaticPopup_Show("ADD_IGNORE");
			end
		end)
		for i = 1, IGNORES_TO_DISPLAY do
			local f = _G["FriendsFrameIgnoreButton"..i]
			if f then
				f.menu = MenuClass:New()
				local m = f.menu
				m:AddItem("", nil, 1)
				m:AddItem("Reason", function(self)
					local i = m:GetAttribute(2, "ignoreIndex")
					AddNote(i)
				end)
				m:AddItem("Delete", FriendsFrame_UnIgnore)
			end
		end
	elseif event == "DUEL_REQUESTED" or event == "TRADE_REQUEST" or event == "GUILD_INVITE_REQUEST" or event == "PARTY_INVITE_REQUEST" then
		if ignored(requester) then
			invites[event]()
			blockedCount[requester] = (blockedCount[requester] or 0) + 1
--			print(event)
		end
	elseif event ~= "IGNORELIST_UPDATE" then
		if ignored(author) then
			blockedCount[author] = (blockedCount[author] or 0) + 1
			if event == "CHAT_MSG_WHISPER" then
				InformIgnored(author)
			end
		else
			for _, f in pairs(events[event]) do
				if f:GetName() == "celdummy" then
					f = Cellular -- This is only for me since I hacked Cellular to work with Guild chat.
				end
				eventHandler = f:GetScript("OnEvent")
				if eventHandler then
--					print("Sending to " .. f:GetName(), requester, author, ...)
					eventHandler(f, event, requester, author, ...)
				end
			end
		end
		IgnoreList_Update()
	end
end)

-- math.randomseed(time())
math.random(1, time())
-- change the message count on the ignore frame for column alignment purposes.
function II_Debug_FakeCount(count)
	blockedCount[ImpIgnoreIgnores[realm][math.random(1, #ImpIgnoreIgnores[realm])]] = count
end
