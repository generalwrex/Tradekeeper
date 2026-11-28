-- Stockkeeper by generalwrex. Created 2026-11-27.
-- Read the LICENSE file before using any of this code.
-- Stockkeeper: UI/Bug.lua
-- /stk bug: a copyable report for CurseForge comments.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

------------------------------------------------------------------------
-- Bug report: copy box for a CurseForge comment
------------------------------------------------------------------------
function BugReportText()
  local lines = {}
  local function Add(t) lines[#lines + 1] = t end
  local build, buildNumber, _, interface = GetBuildInfo()
  Add("What I was doing: ")
  Add("")
  Add(("Stockkeeper %s · game %s (%s, interface %s) · %s"):format(VERSION, build or "?", buildNumber or "?",
    tostring(interface or "?"), GetLocale and GetLocale() or "?"))
  local stored = 0
  for _ in pairs(cdb and cdb.stashed or {}) do stored = stored + 1 end
  local profs = {}
  for line, p in pairs(MyProfessions()) do
    local d = cdb and cdb.prof and cdb.prof[line]
    profs[#profs + 1] = ("%s %s/%s%s%s"):format(p.name or line, tostring(p.rank), tostring(p.max),
      d and d.scanned and " read" or "", ProfOn(line) and "" or " off")
  end
  table.sort(profs)
  local targets = 0
  for _ in pairs(cdb and cdb.stock or {}) do targets = targets + 1 end
  Add(("Stock targets %d · characters in ledger %d"):format(targets, (function() local n = 0 for _ in pairs(db.chars or {}) do n = n + 1 end return n end)()))
  Add(("%s · stored %d · bank open %s"):format(#profs > 0 and table.concat(profs, ", ") or "no professions",
    stored, tostring(bankOpen)))
  local keys = {}
  for k, v in pairs(db) do if type(v) ~= "table" then keys[#keys + 1] = k .. "=" .. tostring(v) end end
  table.sort(keys)
  Add("Settings: " .. table.concat(keys, ", "))
  local loaded = {}
  if C_AddOns and C_AddOns.GetNumAddOns then
    for i = 1, C_AddOns.GetNumAddOns() do
      local name = C_AddOns.GetAddOnInfo(i)
      if name and name ~= ADDON and C_AddOns.IsAddOnLoaded(i) then loaded[#loaded + 1] = name end
    end
  end
  table.sort(loaded)
  local shown = {}
  for i = 1, math.min(#loaded, 25) do shown[i] = loaded[i] end
  Add(("Other addons (%d): %s%s"):format(#loaded, #shown > 0 and table.concat(shown, ", ") or "none",
    #loaded > 25 and (", +%d more"):format(#loaded - 25) or ""))
  local errors = db.errors or {}
  if #errors == 0 then
    Add("Errors: none caught")
  else
    Add(("Errors (last %d of %d):"):format(math.min(#errors, 5), #errors))
    for i = math.max(1, #errors - 4), #errors do
      local e = errors[i]
      Add(("- %s %s: %s"):format(date("%m-%d %H:%M", e.at or 0), tostring(e.where), tostring(e.error):sub(1, 220)))
    end
  end
  return table.concat(lines, "\n")
end

function ShowBugReport()
  if not bugWindow then
    local w = CreateFrame("Frame", "StockkeeperBugWindow", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    w:SetSize(520, 340)
    w:SetPoint("CENTER")
    w:SetFrameStrata("DIALOG")
    w:SetMovable(true)
    w:EnableMouse(true)
    w:RegisterForDrag("LeftButton")
    w:SetScript("OnDragStart", w.StartMoving)
    w:SetScript("OnDragStop", w.StopMovingOrSizing)
    if w.SetBackdrop then
      w:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32, edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 } })
    end
    local title = w:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    title:SetPoint("TOP", 0, -14)
    title:SetText("Stockkeeper Bug Report")
    local hint = w:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hint:SetPoint("TOP", title, "BOTTOM", 0, -4)
    hint:SetText("Write what you were doing on the first line, then Ctrl+A, Ctrl+C.")
    local close = CreateFrame("Button", nil, w, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    local scroll = CreateFrame("ScrollFrame", nil, w, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 18, -50)
    scroll:SetPoint("BOTTOMRIGHT", -36, 18)
    local box = CreateFrame("EditBox", nil, scroll)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetFontObject("ChatFontNormal")
    box:SetWidth(460)
    box:SetScript("OnEscapePressed", function() w:Hide() end)
    scroll:SetScrollChild(box)
    w.box = box
    tinsert(UISpecialFrames, "StockkeeperBugWindow")
    bugWindow = w
    themed.roots[w] = true
    Safely("theme controls", SkinControls, w, Palette().square)
  end
  bugWindow.box:SetText(BugReportText())
  bugWindow:Show()
  bugWindow.box:SetFocus()
  bugWindow.box:HighlightText()
end

ns.stamps = ns.stamps or {}
ns.stamps["UI/Bug.lua"] = "2.9.8"
