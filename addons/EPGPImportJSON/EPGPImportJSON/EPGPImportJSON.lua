-- GuildEPGP_JSON — WotLK 3.3.5a
-- В одному аддоні:
-- 1) Експорт гільдійного roster'а у JSON (/grjson, /guildjson)
-- 2) Імпорт EPGP з JSON у officer notes (/epgpimport)

-------------------------------------------------
-- Спільні утиліти
-------------------------------------------------

local function escape_str(s)
  s = s or ""
  s = s:gsub("\\", "\\\\")
       :gsub("\"", "\\\"")
       :gsub("\b", "\\b")
       :gsub("\f", "\\f")
       :gsub("\n", "\\n")
       :gsub("\r", "\\r")
       :gsub("\t", "\\t")
  return s
end

local function trim(s)
  if not s then return "" end
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

-------------------------------------------------
-- ЧАСТИНА 1. ЕКСПОРТ ROSTER У JSON
-- Команди: /grjson, /guildjson
-------------------------------------------------

local EXPORT_ADDON = "GuildRosterJSON"

local function encode_array_of_objects(rows)
  local parts = {}
  table.insert(parts, "[")
  for i, r in ipairs(rows) do
    local item = string.format(
      "{\"name\":\"%s\",\"note\":\"%s\",\"officerNote\":\"%s\"}",
      escape_str(r.name or ""),
      escape_str(r.note or ""),
      escape_str(r.officerNote or "")
    )
    table.insert(parts, item)
    if i < #rows then table.insert(parts, ",") end
  end
  table.insert(parts, "]")
  return table.concat(parts)
end

-- UI: просте вікно з великим EditBox для JSON
local function createExportViewer()
  local f = CreateFrame("Frame", "GuildRosterJSONFrame", UIParent)
  f:SetSize(700, 400)
  f:SetPoint("CENTER")
  f:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 }
  })
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)

  local title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  title:SetPoint("TOP", 0, -16)
  title:SetText("GuildRosterJSON — скопіюйте текст і вставте куди треба")

  local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", -5, -5)

  local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 16, -40)
  scroll:SetPoint("BOTTOMRIGHT", -36, 16)

  local edit = CreateFrame("EditBox", nil, scroll)
  edit:SetMultiLine(true)
  edit:SetFontObject(ChatFontNormal)
  edit:SetWidth(650)
  edit:SetAutoFocus(true)
  edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

  scroll:SetScrollChild(edit)

  f.edit = edit
  f:Hide()
  return f
end

local exportViewer -- lazy init

local function showExportJSON(text)
  if not exportViewer then exportViewer = createExportViewer() end
  exportViewer:Show()
  exportViewer.edit:SetText(text or "")
  exportViewer.edit:HighlightText()
  exportViewer.edit:SetFocus()
end

local function collectGuildRoster()
  local rows = {}
  local n = GetNumGuildMembers()
  for i = 1, n do
    -- name, rank, rankIndex, level, class, zone, note, officernote, online, status
    local name, _, _, _, _, _, note, officernote = GetGuildRosterInfo(i)
    table.insert(rows, {
      name = name or "",
      note = note or "",
      officerNote = officernote or "",
    })
  end
  return rows
end

local exportPending = false

local function startExportScan()
  if not IsInGuild() then
    print("|cffff5555"..EXPORT_ADDON..":|r Ви не в гільдії.")
    return
  end
  exportPending = true
  SetGuildRosterShowOffline(true)
  GuildRoster()
  print("|cff55ff55"..EXPORT_ADDON..":|r Сканую гільдію…")
end

local exportFrame = CreateFrame("Frame")
exportFrame:RegisterEvent("PLAYER_LOGIN")
exportFrame:RegisterEvent("GUILD_ROSTER_UPDATE")
exportFrame:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then
    -- Slash commands: /grjson, /guildjson
    SLASH_GUILDROSTERJSON1 = "/grjson"
    SLASH_GUILDROSTERJSON2 = "/guildjson"
    SlashCmdList["GUILDROSTERJSON"] = function(msg)
      local cmd = msg and msg:lower():match("^%s*(%S+)")
      if cmd == "save" then
        exportPending = true
        SetGuildRosterShowOffline(true)
        GuildRoster()
        print("|cff55ff55"..EXPORT_ADDON..":|r Оновлюю та зберігаю у SavedVariables…")
      else
        startExportScan()
      end
    end
    print("|cff55ff55"..EXPORT_ADDON..":|r Команди: /grjson або /guildjson. Додатково: '/grjson save'")
  elseif event == "GUILD_ROSTER_UPDATE" and exportPending then
    exportPending = false
    local rows = collectGuildRoster()
    local json = encode_array_of_objects(rows)
    GuildRosterJSON_Last = json -- SavedVariables snapshot
    showExportJSON(json)
    local canOfficer = CanViewOfficerNote and CanViewOfficerNote()
    if not canOfficer then
      print("|cffffff55"..EXPORT_ADDON..":|r У вас немає доступу до офіцерських нотаток. Поле 'officerNote' буде порожнім.")
    end
    print("|cff55ff55"..EXPORT_ADDON..":|r Готово. Дані також у SavedVariables: GuildRosterJSON_Last")
  end
end)

-------------------------------------------------
-- ЧАСТИНА 2. ІМПОРТ EPGP З JSON
-- Команда: /epgpimport
-------------------------------------------------

local IMPORT_ADDON = "EPGPImportJSON"
local ui

-------------------------------------------------
-- JSON decode (рядки тільки)
-------------------------------------------------

local function unescape_str(s)
  return (s:gsub("\\b", "\b")
           :gsub("\\f", "\f")
           :gsub("\\n", "\n")
           :gsub("\\r", "\r")
           :gsub("\\t", "\t")
           :gsub('\\"', '"')
           :gsub("\\\\", "\\"))
end

local function decode_json_array_of_objects(txt)
  if type(txt) ~= "string" then return nil, "JSON must be string" end
  txt = txt:gsub("%s+", "")
  if not txt:match("^%[.*%]$") then return nil, "Expected top-level array []" end
  local arr, pos, N = {}, 2, #txt
  while pos <= N - 1 do
    if txt:sub(pos,pos) == "," then pos = pos + 1 end
    if txt:sub(pos,pos) == "]" then break end
    if txt:sub(pos,pos) ~= "{" then return nil, "Expected object {" end
    pos = pos + 1
    local obj = {}
    while pos <= N do
      if txt:sub(pos,pos) == "}" then pos = pos + 1; break end
      if txt:sub(pos,pos) ~= '"' then return nil, "Expected key string" end
      -- read key
      local i, key, esc = pos + 1, {}, false
      while i <= N do
        local c = txt:sub(i,i)
        if esc then table.insert(key, "\\"..c); esc = false
        elseif c == "\\" then esc = true
        elseif c == '"' then break
        else table.insert(key, c) end
        i = i + 1
      end
      if i > N then return nil, "Unclosed key string" end
      local keyStr = table.concat(key); pos = i + 1
      if txt:sub(pos,pos) ~= ":" then return nil, "Expected :" end
      pos = pos + 1
      if txt:sub(pos,pos) ~= '"' then return nil, "Expected value string" end
      -- read value
      i, esc = pos + 1, false
      local val = {}
      while i <= N do
        local c = txt:sub(i,i)
        if esc then table.insert(val, "\\"..c); esc = false
        elseif c == "\\" then esc = true
        elseif c == '"' then break
        else table.insert(val, c) end
        i = i + 1
      end
      if i > N then return nil, "Unclosed value string" end
      local valStr = unescape_str(table.concat(val))
      pos = i + 1
      obj[keyStr] = valStr
      if txt:sub(pos,pos) == "," then pos = pos + 1 end
    end
    table.insert(arr, obj)
    if txt:sub(pos,pos) == "," then pos = pos + 1 end
  end
  return arr
end

-------------------------------------------------
-- UI для імпорту
-------------------------------------------------

local function createImportUI()
  local f = CreateFrame("Frame", "EPGPImportJSONFrame", UIParent)
  f:SetSize(800, 520)
  f:SetPoint("CENTER")
  f:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 }
  })
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  f:Hide()

  local title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
  title:SetPoint("TOP", 0, -14)
  title:SetText("EPGP Import JSON")

  local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", -5, -5)

  local jsonLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  jsonLabel:SetPoint("TOPLEFT", 20, -44)
  jsonLabel:SetText("Вставте JSON зі старого сервера:")

  -- JSON input
  local jsonScroll = CreateFrame("ScrollFrame", "EPGP_JSON_Scroll", f, "UIPanelScrollFrameTemplate")
  jsonScroll:SetPoint("TOPLEFT", 20, -60)
  jsonScroll:SetSize(500, 260)

  local jsonEdit = CreateFrame("EditBox", "EPGP_JSON_Edit", jsonScroll)
  jsonEdit:SetPoint("TOPLEFT")
  jsonEdit:SetWidth(480)
  jsonEdit:SetHeight(2000)
  jsonEdit:SetMultiLine(true)
  jsonEdit:SetFontObject(ChatFontNormal)
  jsonEdit:SetAutoFocus(false)
  jsonEdit:EnableMouse(true)
  jsonEdit:SetScript("OnEscapePressed", jsonEdit.ClearFocus)
  jsonEdit:SetScript("OnTextChanged", function()
    jsonScroll:UpdateScrollChildRect()
  end)
  jsonScroll:SetScrollChild(jsonEdit)

  local logLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  logLabel:SetPoint("TOPLEFT", 20, -330)
  logLabel:SetText("Прев’ю змін:")

  -- Log output
  local logScroll = CreateFrame("ScrollFrame", "EPGP_LOG_Scroll", f, "UIPanelScrollFrameTemplate")
  logScroll:SetPoint("TOPLEFT", 20, -346)
  logScroll:SetSize(760, 140)

  local logEdit = CreateFrame("EditBox", "EPGP_LOG_Edit", logScroll)
  logEdit:SetPoint("TOPLEFT")
  logEdit:SetWidth(740)
  logEdit:SetHeight(1000)
  logEdit:SetMultiLine(true)
  logEdit:SetFontObject(ChatFontNormal)
  logEdit:SetAutoFocus(false)
  logEdit:EnableMouse(true)
  logEdit:SetScript("OnEscapePressed", logEdit.ClearFocus)
  logEdit:SetScript("OnTextChanged", function()
    logScroll:UpdateScrollChildRect()
  end)
  logScroll:SetScrollChild(logEdit)

  -- Buttons
  local previewBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  previewBtn:SetSize(120, 24)
  previewBtn:SetPoint("TOPLEFT", 540, -60)
  previewBtn:SetText("Прев’ю")

  local applyBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  applyBtn:SetSize(120, 24)
  applyBtn:SetPoint("TOPLEFT", 540, -92)
  applyBtn:SetText("Застосувати")

  f.jsonEdit   = jsonEdit
  f.logEdit    = logEdit
  f.previewBtn = previewBtn
  f.applyBtn   = applyBtn
  return f
end

-------------------------------------------------
-- Збір даних гільдії для імпорту
-------------------------------------------------

local function snapshotGuild()
  SetGuildRosterShowOffline(true)
  GuildRoster()
  local n = GetNumGuildMembers()
  local rows = {}
  for i = 1, n do
    local name, _, _, _, _, _, note, officernote = GetGuildRosterInfo(i)
    table.insert(rows, {
      index = i,
      name = name or "",
      note = trim(note),
      officerNote = officernote or "",
    })
  end
  return rows
end

-------------------------------------------------
-- Побудова плану змін
-------------------------------------------------

local function buildPlan(importArr, guildRows)
  local function lc(s) return (trim(s):lower()) end

  -- oldName -> epgp string
  local sourceByName = {}
  for _, o in ipairs(importArr) do
    local k = trim(o.name)
    if k ~= "" and o.officerNote and o.officerNote ~= "" then
      sourceByName[k] = o.officerNote
    end
  end

  -- групи за public note (на новому сервері тут лежить старий нік)
  local groups = {}   -- oldName -> { members = {...} }
  for _, r in ipairs(guildRows) do
    local key = trim(r.note)
    if key ~= "" then
      groups[key] = groups[key] or { members = {} }
      table.insert(groups[key].members, r)
    end
  end

  local plan = {}
  local groupsMatched, membersPlanned = 0, 0

  for oldName, g in pairs(groups) do
    local epgpStr = sourceByName[oldName]
    if epgpStr then
      groupsMatched = groupsMatched + 1

      -- 1) пошук точного збігу імені
      local exactMain
      for _, r in ipairs(g.members) do
        if lc(r.name) == lc(oldName) then
          exactMain = r
        end
      end

      local mainRowForSetEPGP = nil
      local mainNameForTwins = nil

      if exactMain then
        mainNameForTwins = exactMain.name
        if trim(exactMain.officerNote) == "" then
          mainRowForSetEPGP = exactMain
        else
          mainRowForSetEPGP = nil
        end
      else
        -- 2) без точного збігу: перший із порожньою оф нотаткою стає мейном
        for _, r in ipairs(g.members) do
          if trim(r.officerNote) == "" then
            mainRowForSetEPGP = r
            mainNameForTwins = r.name
            break
          end
        end
      end

      if mainRowForSetEPGP then
        table.insert(plan, {
          type = "setEPGP",
          index = mainRowForSetEPGP.index,
          targetName = mainRowForSetEPGP.name,
          value = epgpStr,
          reason = "main for "..oldName.." (EPGP import)",
        })
        membersPlanned = membersPlanned + 1
      end

      if mainNameForTwins then
        for _, r in ipairs(g.members) do
          if r.name ~= mainNameForTwins and trim(r.officerNote) == "" then
            table.insert(plan, {
              type = "setTwin",
              index = r.index,
              targetName = r.name,
              value = mainNameForTwins,
              reason = "twin of "..mainNameForTwins.." (old "..oldName..")",
            })
            membersPlanned = membersPlanned + 1
          end
        end
      end
    end
  end

  return plan, groupsMatched, membersPlanned
end

local function planToText(plan, groupsMatched, membersPlanned, importCount, guildCount)
  if #plan == 0 then
    return ("Змін немає. Імпорт JSON записів: %d. Членів гільдії: %d. Зіставлених груп: %d."):format(importCount or 0, guildCount or 0, groupsMatched or 0)
  end
  local t = {}
  table.insert(t, ("Заплановано змін: %d. Зіставлених груп: %d. Записів до зміни: %d."):format(#plan, groupsMatched or 0, membersPlanned or 0))
  for _, s in ipairs(plan) do
    if s.type == "setEPGP" then
      table.insert(t, ("[EPGP] %s <= \"%s\"  (%s)"):format(s.targetName, s.value, s.reason))
    else
      table.insert(t, ("[Twin] %s <= \"%s\"  (%s)"):format(s.targetName, s.value, s.reason))
    end
  end
  return table.concat(t, "\n")
end

-------------------------------------------------
-- Застосування плану
-------------------------------------------------

local function applyPlan(plan)
  for _, step in ipairs(plan) do
    local _, _, _, _, _, _, _, currentOfficer = GetGuildRosterInfo(step.index)
    if trim(currentOfficer) == "" then
      GuildRosterSetOfficerNote(step.index, step.value)
    end
  end
  GuildRoster()
end

-------------------------------------------------
-- Обробники кнопок імпорту
-------------------------------------------------

local function doPreview()
  if not IsInGuild() then ui.logEdit:SetText("Помилка: ви не в гільдії."); return end
  local raw = ui.jsonEdit:GetText() or ""
  local arr, err = decode_json_array_of_objects(raw)
  if not arr then ui.logEdit:SetText("Помилка JSON: "..tostring(err)); return end
  local guildRows = snapshotGuild()
  local plan, groupsMatched, membersPlanned = buildPlan(arr, guildRows)
  ui.logEdit:SetText(planToText(plan, groupsMatched, membersPlanned, #arr, #guildRows))
end

local function doApply()
  if not IsInGuild() then ui.logEdit:SetText("Помилка: ви не в гільдії."); return end
  if not (CanEditOfficerNote and CanEditOfficerNote()) then
    ui.logEdit:SetText("Помилка: немає права змінювати офіцерські нотатки.")
    return
  end
  local raw = ui.jsonEdit:GetText() or ""
  local arr, err = decode_json_array_of_objects(raw)
  if not arr then ui.logEdit:SetText("Помилка JSON: "..tostring(err)); return end
  local guildRows = snapshotGuild()
  local plan, groupsMatched, membersPlanned = buildPlan(arr, guildRows)
  if #plan == 0 then
    ui.logEdit:SetText(planToText(plan, groupsMatched, membersPlanned, #arr, #guildRows))
    return
  end
  EPGPImportJSON_Last = raw
  applyPlan(plan)
  ui.logEdit:SetText("Застосовано.\n\n"..planToText(plan, groupsMatched, membersPlanned, #arr, #guildRows))
end

-------------------------------------------------
-- Ініціалізація імпорту
-------------------------------------------------

local importFrame = CreateFrame("Frame")
importFrame:RegisterEvent("PLAYER_LOGIN")
importFrame:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then
    ui = createImportUI()
    ui.previewBtn:SetScript("OnClick", doPreview)
    ui.applyBtn:SetScript("OnClick", doApply)

    SLASH_EPGPIMPORTJSON1 = "/epgpimport"
    SlashCmdList["EPGPIMPORTJSON"] = function()
      ui:Show()
      if EPGPImportJSON_Last and (ui.jsonEdit:GetText() or "") == "" then
        ui.jsonEdit:SetText(EPGPImportJSON_Last)
      end
      ui.jsonEdit:SetCursorPosition(0)
      ui.jsonEdit:SetFocus()
      print("|cff55ff55"..IMPORT_ADDON..":|r Прев’ю рахує план одразу. Застосування пише лише у порожні officer notes.")
    end

    print("|cff55ff55"..IMPORT_ADDON..":|r Команда: /epgpimport")
  end
end)
