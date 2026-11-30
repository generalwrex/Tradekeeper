-- Tradekeeper by generalwrex. Created 2026-11-30.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: UI/Setup.lua
-- First-run setup: Simple or Advanced, then a few everyday choices, then (if you want)
-- the tour. /tk setup runs it again.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

local W, H = 460, 400
local setupWindow

function SetMode(mode)
  db.mode = mode
  if ns.RefreshPopout then Safely("menu", ns.RefreshPopout) end
end

-- Sort automatically for every profession this character has
local function AutoAll()
  for line in pairs(MyProfessions()) do
    if PROFESSIONS[line] and not PS(line, "auto") then return false end
  end
  return true
end
local function SetAutoAll(on)
  for _, line in ipairs(PROF_ORDER) do SetPS(line, "auto", on and true or false) end
end

local function BigChoice(parent, title, text, onClick)
  local b = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  b:SetSize(196, 130)
  if b.SetBackdrop then
    b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    b:SetBackdropColor(0.1, 0.1, 0.12, 0.9)
    b:SetBackdropBorderColor(1, 0.82, 0, 0.9)
  end
  local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetPoint("TOPLEFT", 3, -3); hl:SetPoint("BOTTOMRIGHT", -3, 3)
  hl:SetColorTexture(1, 0.82, 0, 0.12)
  b.title = b:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  b.title:SetPoint("TOP", 0, -12)
  b.title:SetText(title)
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.text:SetPoint("TOPLEFT", 12, -40)
  b.text:SetWidth(172)
  b.text:SetJustifyH("LEFT")
  b.text:SetText(text)
  b:SetScript("OnClick", function() Safely("setup", onClick) end)
  return b
end

local function BuildSetup()
  local ok, w = pcall(CreateFrame, "Frame", "TradekeeperSetup", UIParent, "PortraitFrameTemplate")
  if not (ok and w) then
    w = CreateFrame("Frame", "TradekeeperSetup", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    if w.SetBackdrop then
      w:SetBackdrop({ edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 } })
    end
    local close = CreateFrame("Button", nil, w, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
  end
  if w.SetTitle then w:SetTitle("Welcome to Tradekeeper") end
  if w.SetPortraitToAsset then w:SetPortraitToAsset(ICON)
  elseif w.SetPortraitTextureRaw then w:SetPortraitTextureRaw(ICON) end
  w:SetSize(W, H)
  w:SetPoint("CENTER", 0, 60)
  TopWindow(w)
  w:SetMovable(true)
  w:EnableMouse(true)
  w:RegisterForDrag("LeftButton")
  w:SetScript("OnDragStart", w.StartMoving)
  w:SetScript("OnDragStop", w.StopMovingOrSizing)
  w:SetClampedToScreen(true)
  w:Hide()
  local base = w:CreateTexture(nil, "BACKGROUND", nil, -7)
  base:SetPoint("TOPLEFT", 2, -2)
  base:SetPoint("BOTTOMRIGHT", -2, 2)
  themed.bases[base] = true
  themed.windows[w] = true
  themed.roots[w] = true
  w:HookScript("OnShow", function() Safely("theme", ApplyTheme) end)
  -- closing it any way counts as done (the defaults stay)
  w:HookScript("OnHide", function() if not db.mode then db.mode = "simple" end end)

  -- Page 1: how much do you want to see?
  local p1 = CreateFrame("Frame", nil, w)
  p1:SetPoint("TOPLEFT", 0, -56)
  p1:SetPoint("BOTTOMRIGHT", 0, 0)
  local hello = p1:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  hello:SetPoint("TOPLEFT", 24, -8)
  hello:SetWidth(W - 48)
  hello:SetJustifyH("LEFT")
  hello:SetText("Tradekeeper sorts your crafting mats when you open the bank: what your recipes use comes to your bags, the rest goes to the bank.\n\nHow much do you want to see?")
  local simple = BigChoice(p1, "Simple", "Good defaults and fewer buttons. Open the bank and it just works.\n\nYou can switch any time in Settings.", function()
    SetMode("simple"); w.ShowPage(2)
  end)
  simple:SetPoint("TOPLEFT", 24, -96)
  local adv = BigChoice(p1, "Advanced", "Everything: pick bank bags, paint a layout for your bank and bags, copy settings between characters, extra settings and commands.", function()
    SetMode("advanced"); w.ShowPage(2)
  end)
  adv:SetPoint("TOPRIGHT", -24, -96)
  w.simpleChoice, w.advancedChoice = simple, adv

  -- Page 2: a few choices
  local p2 = CreateFrame("Frame", nil, w)
  p2:SetPoint("TOPLEFT", 0, -56)
  p2:SetPoint("BOTTOMRIGHT", 0, 0)
  local head = p2:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  head:SetPoint("TOPLEFT", 24, -8)
  head:SetWidth(W - 48)
  head:SetJustifyH("LEFT")
  head:SetText("A few choices (all of these are in the menu or Settings later):")
  local rows = {}
  local function Row(label, tip, get, set)
    local r = ToggleRow(p2, nil, label, tip)
    r.get, r.set = get, set
    r:SetWidth(W - 48)
    r:SetPoint("TOPLEFT", 24, -36 - #rows * (ROW_H + 4))
    rows[#rows + 1] = r
    return r
  end
  Row("Sort when I open the bank", "Every profession of this character sorts by itself when you open the bank. Off: click the button in the menu.",
    AutoAll, function() SetAutoAll(not AutoAll()) end)
  Row("Open Marked Items at vendors", "Things you mark to sell or destroy get offered at any vendor. Nothing happens until you click.",
    function() return db.vendorAsk end, function() db.vendorAsk = not db.vendorAsk end)
  Row("Tell me when a new version is out", "Only the version number is ever sent to other players.",
    function() return db.versionCheck end, function() db.versionCheck = not db.versionCheck; Safely("version check", UpdateVersionCheck) end)
  Row("Show the chat summary", "A line in chat saying what moved (nothing when nothing moved).",
    function() return not db.quiet end, function() db.quiet = not db.quiet end)
  local themeLabel = p2:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  themeLabel:SetPoint("TOPLEFT", 24, -36 - #rows * (ROW_H + 4) - 10)
  themeLabel:SetText("Look")
  w.themeButtons = {}
  for i, t in ipairs({ { "classic", "Classic" }, { "modern", "Modern" } }) do
    local b = SmallButton(p2, t[2], 100, function()
      db.theme = t[1]
      Safely("theme", ApplyTheme)
      w.RefreshPage2()
    end)
    b:SetPoint("LEFT", themeLabel, "RIGHT", 16 + (i - 1) * 104, 0)
    b.key, b.label = t[1], t[2]
    w.themeButtons[i] = b
  end
  local back = SmallButton(p2, "Back", 80, function() w.ShowPage(1) end, nil, 24)
  back:SetPoint("BOTTOMLEFT", 24, 20)
  local done = SmallButton(p2, "Done", 90, function() db.tourSeen = true; w:Hide() end, nil, 24)
  done:SetPoint("BOTTOMRIGHT", -24, 20)
  local tour = SmallButton(p2, "Show me around", 130, function() w:Hide(); StartTour() end, function(t)
    t:AddLine("Show me around")
    t:AddLine("A short tour of the Tradekeeper menu (takes a minute). Settings > Show me around runs it again.", 1, 1, 1, true)
  end, 24)
  tour:SetPoint("RIGHT", done, "LEFT", -6, 0)
  w.tourButton = tour

  function w.RefreshPage2()
    for _, r in ipairs(rows) do r:Refresh() end
    for _, b in ipairs(w.themeButtons) do
      local on = (db.theme or "classic") == b.key
      if on then b:LockHighlight() else b:UnlockHighlight() end
      b:SetText((on and "> " or "") .. b.label)
    end
  end
  function w.ShowPage(n)
    p1:SetShown(n == 1)
    p2:SetShown(n == 2)
    if n == 2 then w.RefreshPage2() end
  end
  w.page1, w.page2 = p1, p2
  w.ShowPage(1)
  tinsert(UISpecialFrames, "TradekeeperSetup")
  setupWindow = w
  return w
end

function ShowSetup()
  local w = setupWindow or BuildSetup()
  w.ShowPage(1)
  w:Show()
end

-- First time on this account: open after login settles
function MaybeShowSetup()
  if db.mode then return end
  C_Timer.After(3, function()
    Safely("setup", function()
      if db.mode or InCombatLockdown() then return end
      ShowSetup()
    end)
  end)
end

ns.stamps = ns.stamps or {}
ns.stamps["UI/Setup.lua"] = "3.0.10"
