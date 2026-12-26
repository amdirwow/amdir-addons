--[[
    Equipence
    Copyright (c) 2026 s0high. All rights reserved.

    Source-available proprietary software. See LICENSE for terms.
]]

--@class Engine<ns>
local AddOnName, Engine = ...;

--@natives<lua,wow>
local format = string.format;
local print = print;
local tostring = tostring;
local select = select;
local CreateFrame = CreateFrame;

--@libs<ns>
local Aegis = LibStub("Aegis-2.0");
local Options = LibStub("Aegis-Settings-1.0");
Engine.Aegis = Aegis;
Engine.Options = Options;

--@metadata<engine>
local C_AddOns = Aegis:GetNamespace("C_AddOns");

Engine.Name    = AddOnName;
Engine.Title   = C_AddOns.GetAddOnMetadata(AddOnName, "Title");
Engine.Author  = C_AddOns.GetAddOnMetadata(AddOnName, "Author");
Engine.Version = C_AddOns.GetAddOnMetadata(AddOnName, "Version");
Engine.Notes   = C_AddOns.GetAddOnMetadata(AddOnName, "Notes");
Engine.Website = C_AddOns.GetAddOnMetadata(AddOnName, "X-Website");

--@namespaces<engine>
Engine.Shared  = Engine.Shared or {};
Engine.Modules = Engine.Modules or {};

--@media
local MEDIA_PREFIX = ("Interface\\AddOns\\%s\\Media\\"):format(AddOnName);

Engine.Media = Engine.Media or {
	ITEM_BORDER = MEDIA_PREFIX .. "Textures\\WhiteIconFrame",
	ROUND_BORDER = MEDIA_PREFIX .. "Textures\\Icon-RoundBorder",
	ROUND_SOCKET_BACKDROP = MEDIA_PREFIX .. "Textures\\Icon-RoundBackdrop",
};

--@debug<engine>
local LOG_PREFIX = AddOnName .. " \194\187 ";

Engine.Debug = false; -- enable locally when debugging

function Engine:Log(msg, ...)
	if select("#", ...) > 0 then
		print(LOG_PREFIX .. format(msg, ...));
	else
		print(LOG_PREFIX .. tostring(msg));
	end
end

function Engine:DebugLog(msg, ...)
	if self.Debug then
		self:Log("|cff804a00[DEBUG]|r " .. msg, ...);
	end
end

Aegis:SetLogger({
	Log = function(level, msg, ...)
		local prefix = "|cff33ccff[Aegis:" .. level .. "]|r " .. msg;
		if level == "DEBUG" then
			Engine:DebugLog(prefix, ...);
		else
			Engine:Log(prefix, ...);
		end
	end
});

Aegis:SetDebugEnabled(Engine.Debug);

--@initializing<addon>
local EngineLoader = CreateFrame("Frame");
EngineLoader:SetScript("OnEvent", function(self, event, name)
	if event == "ADDON_LOADED" and name == AddOnName then
		Engine.Localization:Init();
		Engine.Database:Init();

	elseif event == "PLAYER_LOGIN" then
		Engine.Controllers:Init();
		Engine.SettingsController:Init(Engine.Controllers.CharacterController, Engine.SettingsDefinitions);

		self:UnregisterAllEvents();
		self:SetScript("OnEvent", nil);
	end
end);

EngineLoader:RegisterEvent("ADDON_LOADED");
EngineLoader:RegisterEvent("PLAYER_LOGIN");