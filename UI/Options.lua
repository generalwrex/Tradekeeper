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
  window:SetSize(440, 800)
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
  local opts = {
    { "button", "Show the Tradekeeper tab on the bank window" },
    { "profTab", "Show the Tradekeeper tab on profession windows" },
    { "guildButton", "Show the Tradekeeper tab on the guild bank" },
    { "sellTooltip", "Show your sell and destroy marks in tooltips" },
    { "sellButton", "Coin button in the menu (Marked Items)" },
    { "vendorAsk", "Open Marked Items at vendors (when marked things are in bags)" },
    { "bagClickMenu", "Ctrl + Alt + right-click a bag item for Tradekeeper's menu" },
    { "showErrors", "Also mention errors in chat (always saved for /tk bug)" },
    { "ledgerTooltip", "Show your characters' counts in item tooltips" },
    { "matchBankBg", "Menu uses the bank's background (off = plain dark)" },
    { "allProfTabs", "Show tabs for professions this character doesn't have" },
    { "bankTools", "Bank profession tools (Forever doesn't need them in your bags)" },
    { "worldMenu", "/tk away from the bank opens the menu (off = this window)" },
    { "versionCheck", "Tell me when a newer Tradekeeper is out" },
  }
  local prev = sub
  for _, o in ipairs(opts) do
    local key, label = o[1], o[2]
    local cb = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    cb:SetSize(26, 26) -- the template's 32 px doesn't leave room for the blacklist below
    cb:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", prev == sub and -2 or 0, prev == sub and -12 or -1)
    local text = cb.Text or cb.text or cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:ClearAllPoints()
    text:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    text:SetText(label)
    cb:SetScript("OnShow", function(self) Safely("settings", function() self:SetChecked(db[key]) end) end)
    cb:SetScript("OnClick", function(self)
      db[key] = self:GetChecked() and true or false
      if key == "button" then UpdateButton() end
      if key == "sellButton" and ns.RefreshPopout then Safely("menu", ns.RefreshPopout) end
      if key == "guildButton" and ns.UpdateGuildButton then Safely("guild button", ns.UpdateGuildButton) end
      if key == "profTab" and ns.UpdateProfButton then
        if not db.profTab and MenuShownOn and ProfessionsFrame and MenuShownOn(ProfessionsFrame) then popout:Hide() end
        Safely("profession tab", ns.UpdateProfButton)
      end
      if key == "matchBankBg" and ns.ApplyBackground then ns.ApplyBackground() end
      if key == "allProfTabs" and ns.RefreshPopout then Safely("menu", ns.RefreshPopout) end
      if key == "versionCheck" then Safely("version check", UpdateVersionCheck) end
    end)
    prev = cb
  end

  -- Theme
  local themeLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  themeLabel:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 2, -14)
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
  local MAX_ROWS = 10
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
ns.stamps["UI/Options.lua"] = "3.0.10"
