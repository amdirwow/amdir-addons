local mod = Chatter:NewModule("Editbox History", "AceHook-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Chatter")
mod.modName = L["Edit Box History"]

local history, enabled, rebuilding
local DEBUG = false
local defaults = { realm = { history = {} } }
local states = {}
local originalScripts = {}
local nativeHistoryUnsupported = {}
local BrowseHistory, RebuildAllNativeHistories

local function Debug(message)
	if not DEBUG then return end
	if DEFAULT_CHAT_FRAME then
		DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffChatterHistory:|r " .. tostring(message))
	end
end

local function EditBoxName(editBox)
	if not editBox then return "nil" end
	return editBox.GetName and editBox:GetName() or tostring(editBox)
end

local function AddEditBoxCandidate(list, editBox)
	if not editBox then return end
	for _, existing in ipairs(list) do
		if existing == editBox then
			return
		end
	end
	tinsert(list, editBox)
end

local function GetEditBoxes()
	local boxes = {}
	AddEditBoxCandidate(boxes, _G.ChatFrameEditBox)
	AddEditBoxCandidate(boxes, DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox)

	for i = 1, NUM_CHAT_WINDOWS do
		AddEditBoxCandidate(boxes, _G["ChatFrame" .. i .. "EditBox"])
	end

	return boxes
end

local function ResetState(editBox)
	if not editBox then return end
	local state = states[editBox]
	if state then
		state.index = nil
		state.draft = nil
		state.browsing = nil
	end
end

local function ResetAllStates()
	local count = 0
	for editBox in pairs(states) do
		ResetState(editBox)
		count = count + 1
	end
	for _, editBox in ipairs(GetEditBoxes()) do
		ResetState(editBox)
	end
	if RebuildAllNativeHistories then
		RebuildAllNativeHistories()
	end
	Debug("reset all states, tracked=" .. count)
end

local function GetState(editBox)
	local state = states[editBox]
	if not state then
		state = {}
		states[editBox] = state
	end
	return state
end

local function NormalizeLine(line)
	line = line or ""
	line = string.gsub(line, "^%s+", "")
	line = string.gsub(line, "%s+$", "")
	return line
end

local function SaveLine(line, maxLines)
	line = NormalizeLine(line)
	if line == "" then return end

	for i = #history, 1, -1 do
		if history[i] == line then
			tremove(history, i)
		end
	end

	tinsert(history, line)

	maxLines = maxLines or 32
	while #history > maxLines do
		tremove(history, 1)
	end
end

local function SanitizeHistory(maxLines)
	local clean = {}

	for _, line in ipairs(history) do
		line = NormalizeLine(line)
		if line ~= "" then
			for i = #clean, 1, -1 do
				if clean[i] == line then
					tremove(clean, i)
				end
			end
			tinsert(clean, line)
		end
	end

	maxLines = maxLines or 32
	while #clean > maxLines do
		tremove(clean, 1)
	end

	wipe(history)
	for i, line in ipairs(clean) do
		history[i] = line
	end
end

local function SetEditBoxText(editBox, text)
	text = text or ""
	editBox:SetText(text)
	editBox:SetCursorPosition(strlen(text))
end

local function RebuildEditBoxHistory(editBox)
	if not editBox or not history then return end
	if not editBox.ClearHistory or not editBox.AddHistoryLine then
		if not nativeHistoryUnsupported[editBox] then
			nativeHistoryUnsupported[editBox] = true
			Debug("native history rebuild unsupported for " .. EditBoxName(editBox))
		end
		return
	end

	rebuilding = true
	local ok, err = pcall(function()
		editBox:ClearHistory()
		for _, line in ipairs(history) do
			editBox:AddHistoryLine(line)
		end
	end)
	rebuilding = false

	if ok then
		Debug("rebuilt native history for " .. EditBoxName(editBox) .. ", lines=" .. #history)
	else
		Debug("native history rebuild failed for " .. EditBoxName(editBox) .. ": " .. tostring(err))
	end
end

RebuildAllNativeHistories = function()
	for _, editBox in ipairs(GetEditBoxes()) do
		RebuildEditBoxHistory(editBox)
	end
end

local function HandleHistoryKey(editBox, key)
	if (key == "UP" or key == "DOWN") and not IsAltKeyDown() then
		return BrowseHistory(editBox, key)
	end
	return false
end

BrowseHistory = function(editBox, direction)
	if not history or #history == 0 then
		Debug("arrow " .. tostring(direction) .. " ignored: empty history, box=" .. EditBoxName(editBox))
		return false
	end

	local state = GetState(editBox)
	if not state.browsing then
		state.browsing = true
		state.draft = editBox:GetText() or ""
		state.index = #history + 1
		Debug("start browse " .. tostring(direction) .. ", box=" .. EditBoxName(editBox) .. ", history=" .. #history .. ", draft='" .. tostring(state.draft) .. "'")
	else
		Debug("continue browse " .. tostring(direction) .. ", box=" .. EditBoxName(editBox) .. ", index=" .. tostring(state.index) .. ", history=" .. #history)
	end

	if direction == "UP" then
		state.index = math.max(1, (state.index or (#history + 1)) - 1)
		SetEditBoxText(editBox, history[state.index])
		Debug("show index=" .. state.index .. "/" .. #history .. ", text='" .. tostring(history[state.index]) .. "'")
		return true
	elseif direction == "DOWN" then
		state.index = math.min(#history + 1, (state.index or #history) + 1)
		if state.index > #history then
			SetEditBoxText(editBox, state.draft or "")
			state.index = nil
			state.draft = nil
			state.browsing = nil
			Debug("restore draft and stop browse")
		else
			SetEditBoxText(editBox, history[state.index])
			Debug("show index=" .. state.index .. "/" .. #history .. ", text='" .. tostring(history[state.index]) .. "'")
		end
		return true
	end

	return false
end

function mod:OnInitialize()
	self.db = Chatter.db:RegisterNamespace("Editbox History", defaults)
	history = self.db.realm.history
end

function mod:HookEditBox(editBox)
	if not editBox or (self.hooks and self.hooks[editBox]) then return end
	Debug("hook editbox " .. EditBoxName(editBox))

	if editBox.AddHistoryLine then
		self:SecureHook(editBox, "AddHistoryLine")
	end

	if editBox.GetScript and editBox.SetScript then
		originalScripts[editBox] = originalScripts[editBox] or {}
		if editBox.HasScript and editBox:HasScript("OnKeyDown") and originalScripts[editBox].OnKeyDown == nil then
			originalScripts[editBox].OnKeyDown = editBox:GetScript("OnKeyDown") or false
			editBox:SetScript("OnKeyDown", function(frame, key)
				return mod:DirectOnKeyDown(frame, key)
			end)
			Debug("set direct OnKeyDown for " .. EditBoxName(editBox))
		end
	end

	if editBox.HasScript and editBox:HasScript("OnEnterPressed") then
		self:SecureHookScript(editBox, "OnEnterPressed", "ResetEditBoxState")
	end
	if editBox.HasScript and editBox:HasScript("OnEscapePressed") then
		self:SecureHookScript(editBox, "OnEscapePressed", "ResetEditBoxState")
	end
	if editBox.HasScript and editBox:HasScript("OnEditFocusGained") then
		self:SecureHookScript(editBox, "OnEditFocusGained", "ResetEditBoxState")
	end
	if editBox.HasScript and editBox:HasScript("OnEditFocusLost") then
		self:SecureHookScript(editBox, "OnEditFocusLost", "ResetEditBoxState")
	end
	if editBox.HasScript and editBox:HasScript("OnHide") then
		self:SecureHookScript(editBox, "OnHide", "ResetEditBoxState")
	end
end

function mod:OnEnable()
	enabled = false
	SanitizeHistory(32)
	Debug("enabled, saved history=" .. #history)

	if _G.ChatFrame_OpenChat and not self:IsHooked("ChatFrame_OpenChat") then
		self:RawHook("ChatFrame_OpenChat", true)
		Debug("hook global ChatFrame_OpenChat")
	end
	if _G.ChatEdit_ActivateChat and not self:IsHooked("ChatEdit_ActivateChat") then
		self:RawHook("ChatEdit_ActivateChat", true)
		Debug("hook global ChatEdit_ActivateChat")
	end
	if _G.ChatEdit_DeactivateChat and not self:IsHooked("ChatEdit_DeactivateChat") then
		self:RawHook("ChatEdit_DeactivateChat", true)
		Debug("hook global ChatEdit_DeactivateChat")
	end
	if _G.ChatEdit_OnEnterPressed and not self:IsHooked("ChatEdit_OnEnterPressed") then
		self:RawHook("ChatEdit_OnEnterPressed", true)
		Debug("hook global ChatEdit_OnEnterPressed")
	end
	if _G.ChatEdit_OnEscapePressed and not self:IsHooked("ChatEdit_OnEscapePressed") then
		self:RawHook("ChatEdit_OnEscapePressed", true)
		Debug("hook global ChatEdit_OnEscapePressed")
	end
	if _G.ChatEdit_OnArrowPressed and not self:IsHooked("ChatEdit_OnArrowPressed") then
		self:RawHook("ChatEdit_OnArrowPressed", true)
		Debug("hook global ChatEdit_OnArrowPressed")
	end

	for _, editBox in ipairs(GetEditBoxes()) do
		self:HookEditBox(editBox)
		ResetState(editBox)
	end
	RebuildAllNativeHistories()

	enabled = true
end

function mod:ChatFrame_OpenChat(text, chatFrame)
	Debug("global ChatFrame_OpenChat text='" .. tostring(text or "") .. "'")
	local result = self.hooks.ChatFrame_OpenChat(text, chatFrame)
	ResetAllStates()
	return result
end

function mod:ChatEdit_ActivateChat(editBox)
	Debug("global ChatEdit_ActivateChat box=" .. EditBoxName(editBox))
	local result = self.hooks.ChatEdit_ActivateChat(editBox)
	ResetAllStates()
	return result
end

function mod:ChatEdit_DeactivateChat(editBox)
	Debug("global ChatEdit_DeactivateChat box=" .. EditBoxName(editBox))
	local result = self.hooks.ChatEdit_DeactivateChat(editBox)
	ResetAllStates()
	return result
end

function mod:ChatEdit_OnEnterPressed(editBox)
	Debug("global ChatEdit_OnEnterPressed box=" .. EditBoxName(editBox) .. ", text='" .. tostring(editBox and editBox.GetText and editBox:GetText() or "") .. "'")
	local result = self.hooks.ChatEdit_OnEnterPressed(editBox)
	ResetAllStates()
	return result
end

function mod:ChatEdit_OnEscapePressed(editBox)
	Debug("global ChatEdit_OnEscapePressed box=" .. EditBoxName(editBox))
	local result = self.hooks.ChatEdit_OnEscapePressed(editBox)
	ResetAllStates()
	return result
end

function mod:ChatEdit_OnArrowPressed(editBox, key)
	Debug("global ChatEdit_OnArrowPressed key=" .. tostring(key) .. ", box=" .. EditBoxName(editBox))
	if HandleHistoryKey(editBox, key) then
		return
	end

	return self.hooks.ChatEdit_OnArrowPressed(editBox, key)
end

function mod:AddHistoryLine(object, line)
	if rebuilding or not self:IsEnabled() or not enabled then return end
	SaveLine(line, object and object.GetHistoryLines and object:GetHistoryLines() or 32)
	Debug("save line box=" .. EditBoxName(object) .. ", history=" .. #history .. ", line='" .. tostring(NormalizeLine(line)) .. "'")
	ResetAllStates()
end

function mod:OnArrowPressed(editBox, key)
	Debug("script OnArrowPressed key=" .. tostring(key) .. ", box=" .. EditBoxName(editBox))
	if HandleHistoryKey(editBox, key) then
		return
	end

	if self.hooks and self.hooks[editBox] and self.hooks[editBox].OnArrowPressed then
		return self.hooks[editBox].OnArrowPressed(editBox, key)
	end
end

function mod:OnKeyDown(editBox, key)
	Debug("script OnKeyDown key=" .. tostring(key) .. ", box=" .. EditBoxName(editBox))
	if HandleHistoryKey(editBox, key) then
		return
	end

	if self.hooks and self.hooks[editBox] and self.hooks[editBox].OnKeyDown then
		return self.hooks[editBox].OnKeyDown(editBox, key)
	end
end

function mod:DirectOnKeyDown(editBox, key)
	Debug("direct OnKeyDown key=" .. tostring(key) .. ", box=" .. EditBoxName(editBox))
	if HandleHistoryKey(editBox, key) then
		return
	end

	local original = originalScripts[editBox] and originalScripts[editBox].OnKeyDown
	if original then
		return original(editBox, key)
	end
end

function mod:ResetEditBoxState(editBox)
	Debug("script reset from box=" .. EditBoxName(editBox))
	ResetAllStates()
end

function mod:Info()
	return L["Remembers the history of the editbox across sessions."]
end
