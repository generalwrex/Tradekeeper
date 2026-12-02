-- Tradekeeper by generalwrex. Created 2026-11-27.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: UI/Options.lua
-- The settings window: theme, blacklist and more.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

------------------------------------------------------------------------
-- Settings window
------------------------------------------------------------------------
function BuildOptions()
  -- Its own window (opened from the cog in the menu), not the game's AddOns page
  local ok, window = pcall(CreateFrame, "Frame", "TradekeeperSettings", UIParent, "PortraitFrameTemplate")
  if not (ok and window) then
    window = CreateFrame("Frame", "TradekeeperSettings", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    if window.SetBackdrop then
      window:SetBackdrop({ edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 } })
    end
    local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
  end
  if window.SetTitle then window:SetTitle("Tradekeeper Settings") end
  if window.SetPortraitToAsset then window:SetPortraitToAsset(ICON)
  elseif window.SetPortraitTextureRaw then window:SetPortraitTextureRaw(ICON) end
  window:SetSize(440, 814)
  window:SetPoint("CENTER")
  TopWindow(window)
  window:SetMovable(true)
  window:EnableMouse(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart", window.StartMoving)
  window:SetScript("OnDragStop", window.StopMovingOrSizing)
  window:SetClampedToScreen(true)
  window:Hide()
  local base = window:CreateTexture(nil, "BACKGROUND", nil, -7)
  base:SetPoint("TOPLEFT", 2, -2)
  base:SetPoint("BOTTOMRIGHT", -2, 2)
  themed.bases[base] = true
  themed.windows[window] = true
  themed.roots[window] = true
  window:HookScript("OnShow", function() Safely("theme", ApplyTheme) end)
  tinsert(UISpecialFrames, "TradekeeperSettings")
  settingsWindow = window

  local panel = CreateFrame("Frame", nil, window)
  panel:SetPoint("TOPLEFT", 8, -50)
  panel:SetPoint("BOTTOMRIGHT", -8, 8)
  panel.name = "Tradekeeper"

  local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 16, -16)
  title:SetText(IconTag(20) .. " Tradekeeper")

  local sub = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
  sub:SetWidth(390)
  sub:SetJustifyH("LEFT")
  sub:SetText("Bank options are in the Tradekeeper menu (the tab on the bank window).")

  -- Everything else lives in the Tradekeeper menu on the bank window.
  -- Same striped "Label ...... on" rows as the menu (one per line; details in the tooltip)
  local opts = {
    { "button", "Tab on the bank window", "The Tradekeeper tab beside the bank. Off: /tk at the bank still works." },
    { "profTab", "Tab on profession windows", "The Tradekeeper tab beside profession windows, and the menu next to them." },
    { "vendorAsk", "Vendor list at vendors", "At a vendor, when your To vendor / To destroy areas have something in them, the vendor list opens beside it. Nothing happens until you click." },
    { "tidyAfterCleanup", "Clean Up Bags runs Tidy", "After the game's Clean Up Bags (or the bank's), Tidy puts your painted areas and pinned items back. Only with your layout on." },
    { "layoutPaintBags", "Layout paints on your bags", "Opening Layout starts painting right on your open bags (the game's bags or Bagnon). Off: use the Paint on my bags button.", advanced = true },
    { "bagCategories", "BetterBags categories", "With BetterBags: your mats get a category per profession (\"Tailoring mats\"). Does nothing without BetterBags." },
    { "bagClickMenu", "Ctrl + Alt + right-click item menu", "Ctrl + Alt + right-click a bag item for Tradekeeper's menu (mark, blacklist, stock target, bank area).", advanced = true },
    { "showErrors", "Errors in chat", "Also mention errors in chat. They're always saved for /tk bug.", advanced = true },
    { "matchBankBg", "Menu uses the bank's background", "Off: a plain dark background.", advanced = true },
    { "allProfTabs", "Tabs for professions you don't have", "Show every profession's tab. Ones you don't have are just for looking.", advanced = true },
    { "bankTools", "Bank profession tools", "Forever doesn't need tools in your bags, so they can go to the bank. Camp objects always stay.", advanced = true },
    { "ledgerTooltip", "Character counts in tooltips", "Item tooltips list how many each of your characters has (bags and bank). Starts off if you have Bagnon, since it shows these too." },
  }
  local prev = sub
  local boxes = {}
  local ROW_W = 392
  for _, o in ipairs(opts) do
    local key, label, tip = o[1], o[2], o[3]
    local cb
    cb = ToggleRow(panel, key, label, tip, function()
      if key == "button" then UpdateButton() end
      if key == "profTab" and ns.UpdateProfButton then
        if not db.profTab and MenuShownOn and ProfessionsFrame and MenuShownOn(ProfessionsFrame) then popout:Hide() end
        Safely("profession tab", ns.UpdateProfButton)
      end
      if key == "matchBankBg" and ns.ApplyBackground then ns.ApplyBackground() end
      if key == "allProfTabs" and ns.RefreshPopout then Safely("menu", ns.RefreshPopout) end
      if key == "bagCategories" and RefreshBagCategories then RefreshBagCategories() end
    end)
    cb:SetWidth(ROW_W)
    cb:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, prev == sub and -12 or -2)
    boxes[#boxes + 1] = { cb = cb, advanced = o.advanced }
    prev = cb
  end

  -- Modules: switch off whole parts you don't use (two columns)
  local modTitle = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  modTitle:SetText("Modules")
  local modRows = {}
  local function ModuleChanged()
    UpdateButton()
    if ns.RefreshPopout then Safely("menu", ns.RefreshPopout) end
    if ns.UpdateGuildButton then Safely("guild button", ns.UpdateGuildButton) end
    if UpdateMatsButton then Safely("get mats", UpdateMatsButton) end
    if RefreshBagCategories then RefreshBagCategories() end
    -- a window whose module was just switched off closes
    for name, key in pairs({ TradekeeperLedger = "Ledger", TradekeeperMarks = "Marks", TradekeeperLayout = "Layout" }) do
      if _G[name] and not ModuleOn(key) then _G[name]:Hide() end
    end
    if not ModuleOn("Layout") and BagPainting and BagPainting() then StopBagPaint() end
  end
  for i, m in ipairs(MODULES) do
    local row = ToggleRow(panel, "module" .. m[1], m[2], m[3], ModuleChanged)
    row:SetWidth(ROW_W / 2 - 2)
    row.col = (i - 1) % 2
    modRows[#modRows + 1] = row
  end
  local function PlaceModules(after)
    modTitle:ClearAllPoints()
    modTitle:SetPoint("TOPLEFT", after, "BOTTOMLEFT", 2, -12)
    for i, row in ipairs(modRows) do
      row:ClearAllPoints()
      local line = math.floor((i - 1) / 2)
      row:SetPoint("TOPLEFT", modTitle, "BOTTOMLEFT", -2 + row.col * (ROW_W / 2 + 2), -6 - line * (ROW_H + 2))
      row:Refresh()
    end
  end
  local modLast = modRows[#modRows - (#modRows % 2 == 0 and 1 or 0)] -- a row on the last line, left column
  PlaceModules(prev)

  -- Simple hides the advanced ones (the rest close up)
  local lastBox = modLast
  local function LayoutBoxes()
    local p = sub
    local hidden = 0
    for _, b in ipairs(boxes) do
      if b.advanced and IsSimple() then hidden = hidden + 1 end
    end
    -- the window closes up too (no empty gap at the bottom in Simple)
    window:SetHeight(814 - hidden * (ROW_H + 2))
    for _, b in ipairs(boxes) do
      local show = not (b.advanced and IsSimple())
      b.cb:SetShown(show)
      if show then
        b.cb:ClearAllPoints()
        b.cb:SetPoint("TOPLEFT", p, "BOTTOMLEFT", 0, p == sub and -12 or -2)
        b.cb:Refresh()
        p = b.cb
      end
    end
    PlaceModules(p)
  end
  panel:HookScript("OnShow", function() Safely("settings", LayoutBoxes) end)

  -- Theme
  local themeLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  themeLabel:SetPoint("TOPLEFT", lastBox, "BOTTOMLEFT", 2, -14)
  themeLabel:SetText("Theme")
  local themeButtons = {}
  local function RefreshThemeButtons()
    for key, b in pairs(themeButtons) do
      if db.theme == key then b:LockHighlight() else b:UnlockHighlight() end
      b:SetText((db.theme == key and "> " or "") .. b.label)
    end
  end
  for i, t in ipairs({ { "classic", "Classic" }, { "modern", "Modern" } }) do
    local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    b:SetSize(100, 22)
    b.label = t[2]
    b:SetPoint("LEFT", themeLabel, "RIGHT", 12 + (i - 1) * 104, 0)
    b:SetScript("OnClick", function()
      db.theme = t[1]
      Safely("theme", ApplyTheme)
      RefreshThemeButtons()
    end)
    themeButtons[t[1]] = b
  end
  panel:HookScript("OnShow", function() Safely("settings theme", RefreshThemeButtons) end)
  prev = themeLabel

  -- Simple or Advanced
  local modeLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  modeLabel:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -16)
  modeLabel:SetText("Mode")
  local modeButtons = {}
  local function RefreshModeButtons()
    for key, b in pairs(modeButtons) do
      local on = (db.mode or "advanced") == key
      if on then b:LockHighlight() else b:UnlockHighlight() end
      b:SetText((on and "> " or "") .. b.label)
    end
  end
  for i, t in ipairs({ { "simple", "Simple" }, { "advanced", "Advanced" } }) do
    local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    b:SetSize(100, 22)
    b.label = t[2]
    b:SetPoint("LEFT", themeButtons.classic, "LEFT", (i - 1) * 104, 0)
    b:SetPoint("TOP", modeLabel, "TOP", 0, 4)
    b:SetScript("OnClick", function()
      SetMode(t[1])
      RefreshModeButtons()
      LayoutBoxes()
    end)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:AddLine(t[2])
      GameTooltip:AddLine(t[1] == "simple" and "Fewer buttons and settings, good defaults. Everything still works with /tk commands."
        or "Everything: bank bag picks, layouts, copying between characters and the extra settings.", 1, 1, 1, true)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    modeButtons[t[1]] = b
  end
  panel:HookScript("OnShow", function() Safely("settings mode", RefreshModeButtons) end)
  local tourBtn = SmallButton(panel, "Show me around", 120, function() window:Hide(); StartTour() end)
  tourBtn:SetPoint("TOPLEFT", modeLabel, "BOTTOMLEFT", 0, -10)
  local setupBtn = SmallButton(panel, "Setup again", 100, function() window:Hide(); ShowSetup() end)
  setupBtn:SetPoint("LEFT", tourBtn, "RIGHT", 4, 0)
  prev = tourBtn

  -- Blacklist
  local blTitle = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  blTitle:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 2, -16)
  blTitle:SetText("Blacklist (never moved)")

  local drop = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  drop:SetSize(220, 24)
  drop:SetPoint("TOPLEFT", blTitle, "BOTTOMLEFT", 0, -6)
  drop:SetText("Drop an item here to blacklist it")
  local function TakeCursor()
    local kind, id = GetCursorInfo()
    if kind == "item" and id then
      db.blacklist[id] = true
      db.overrides[id] = nil
      ClearCursor()
      Print(ItemName(id) .. " blacklisted, it'll never be moved.")
      ns.RefreshBlacklist()
    end
  end
  drop:SetScript("OnReceiveDrag", TakeCursor)
  drop:SetScript("OnClick", TakeCursor)

  local rows = {}
  local MAX_ROWS = 8
  for i = 1, MAX_ROWS do
    local row = CreateFrame("Button", nil, panel)
    row:SetSize(320, 16)
    row:SetPoint("TOPLEFT", drop, "BOTTOMLEFT", 4, -6 - (i - 1) * 16)
    row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.text:SetPoint("LEFT")
    row:SetScript("OnClick", function(self)
      if self.id then
        db.blacklist[self.id] = nil
        Print(ItemName(self.id) .. " removed from the blacklist.")
        ns.RefreshBlacklist()
      end
    end)
    row:SetScript("OnEnter", function(self)
      if not self.id then return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetItemByID(self.id)
      GameTooltip:AddLine("Click to remove from the blacklist", 0.6, 0.6, 0.6)
      GameTooltip:Show()
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    rows[i] = row
  end
  local more = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  more:SetPoint("TOPLEFT", rows[MAX_ROWS], "BOTTOMLEFT", 0, -2)

  function ns.RefreshBlacklist()
    local ids = {}
    for id in pairs(db.blacklist) do ids[#ids + 1] = id end
    table.sort(ids, function(a, b) return ItemName(a) < ItemName(b) end)
    for i, row in ipairs(rows) do
      local id = ids[i]
      row.id = id
      row.text:SetText(id and ("|cffff6060x|r  " .. ItemName(id)) or "")
      row:SetShown(id ~= nil)
    end
    more:SetText(#ids > MAX_ROWS and ("...and " .. (#ids - MAX_ROWS) .. " more (/tk blacklist)") or
      (#ids == 0 and "Empty" or ""))
  end
  panel:HookScript("OnShow", function() Safely("settings blacklist", ns.RefreshBlacklist) end)

  local help = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  help:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 24, 16)
  help:SetJustifyH("LEFT")
  help:SetText("Per-item rules and skill ranges: type /tk help")


end

function OpenOptions()
  if not settingsWindow then return end
  settingsWindow:SetShown(not settingsWindow:IsShown())
end

ns.stamps = ns.stamps or {}
ns.stamps["UI/Options.lua"] = "3.0.11"
