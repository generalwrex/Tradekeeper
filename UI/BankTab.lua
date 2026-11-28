-- Tradekeeper by generalwrex. Created 2026-11-28.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: UI/BankTab.lua
-- The side tab on the bank window, dressed in the bank's own tab art.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

TAB_ICON = ICON

-- A side tab on the bank's right edge, under any tabs already there
-- The bank's own side tab (the chest): an unnamed button on the bank frame
-- with Background, Icon and SelectedTexture parts
function FindBankSideTab(bank)
  for _, child in ipairs({ bank:GetChildren() }) do
    if child ~= button and type(rawget(child, "Icon")) == "table" and type(rawget(child, "Background")) == "table"
      and type(rawget(child, "SelectedTexture")) == "table" then
      return child
    end
  end
end

-- Copy one texture's art, layer, size and anchors from the bank's tab onto ours
function CopyTabPiece(src, srcTab, dstTab, layer)
  local _, sub = src:GetDrawLayer()
  local t = dstTab:CreateTexture(nil, layer or src:GetDrawLayer(), nil, sub)
  local atlas = src.GetAtlas and src:GetAtlas()
  if atlas then t:SetAtlas(atlas) else
    t:SetTexture(src:GetTexture())
    t:SetTexCoord(src:GetTexCoord())
  end
  t:SetVertexColor(src:GetVertexColor())
  t:SetBlendMode(src:GetBlendMode())
  t:SetSize(src:GetSize())
  for i = 1, src:GetNumPoints() do
    local point, rel, relPoint, x, y = src:GetPoint(i)
    -- anything that points at their tab or one of its pieces points at our tab
    if rel == nil or rel == srcTab or (rel.GetParent and rel:GetParent() == srcTab) then rel = dstTab end
    t:SetPoint(point, rel, relPoint, x, y)
  end
  return t
end

-- Put our icon exactly where the chest icon sits inside its tab, measured on
-- screen (the game sizes that icon by its edges, not a fixed size)
function AlignTabIcon(tab)
  local icon = tab.skIcon
  local src = BankFrame and FindBankSideTab(BankFrame)
  if not (icon and src) then return end
  -- Copy the chest icon's exact anchors, pointing every reference at our own
  -- pieces (their tab -> ours, their background -> ours, their icon -> ours)
  local map = { [src] = tab, [src.Background] = rawget(tab, "skBg") or tab, [src.Icon] = icon }
  if rawget(src, "SelectedTexture") and rawget(tab, "skSelected") then map[src.SelectedTexture] = tab.skSelected end
  local function Copy(from, to)
    to:ClearAllPoints()
    local w, h = from:GetSize()
    if w and w > 0 and h and h > 0 then to:SetSize(w, h) end
    local n = from:GetNumPoints() or 0
    for k = 1, n do
      local point, rel, relPoint, x, y = from:GetPoint(k)
      to:SetPoint(point, map[rel] or tab, relPoint, x, y)
    end
    if n == 0 then to:SetAllPoints(tab) end
  end
  Copy(src.Icon, icon)
  -- Same mask as theirs, so the picture is trimmed to the frame's shape
  local mask = rawget(src, "Mask")
  if type(mask) == "table" and icon.AddMaskTexture and not rawget(tab, "skMask") then
    local ok, m = pcall(tab.CreateMaskTexture, tab)
    if ok and m then
      local atlas = mask.GetAtlas and mask:GetAtlas()
      if atlas then m:SetAtlas(atlas) else m:SetTexture(mask:GetTexture(), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") end
      icon:AddMaskTexture(m)
      tab.skMask = m
    end
  end
  if rawget(tab, "skMask") then Copy(mask, tab.skMask) end
end

-- Dress our tab in the bank tab's art. Returns true if it worked.
function StyleTabLikeBank(tab)
  if rawget(tab, "skStyled") then return true end
  local src = BankFrame and FindBankSideTab(BankFrame)
  if not src then return false end
  if tab.SetBackdrop then tab:SetBackdrop(nil) end
  tab:SetSize(src:GetSize())
  tab.skBg = CopyTabPiece(src.Background, src, tab)
  tab.skSelected = CopyTabPiece(src.SelectedTexture, src, tab)
  tab.skSelected:Hide()
  if type(rawget(src, "HighlightTexture")) == "table" then
    CopyTabPiece(src.HighlightTexture, src, tab, "HIGHLIGHT")
  end
  local icon = tab.skIcon
  icon:SetTexCoord(0, 1, 0, 1)
  AlignTabIcon(tab)
  if tab.skHl then tab.skHl:Hide() end
  tab.skStyled = true
  return true
end

function MakeTab(parent, name)
  local tab = CreateFrame("CheckButton", name or "TradekeeperButton", parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  tab:SetSize(56, 56)
  tab:SetFrameStrata("HIGH")
  tab:SetFrameLevel((parent:GetFrameLevel() or 1) + 20)
  if tab.SetBackdrop then
    -- A thick gold frame like the bank's own side tab
    tab:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
      edgeSize = 20, insets = { left = 5, right = 5, top = 5, bottom = 5 } })
    tab:SetBackdropColor(0.05, 0.05, 0.06, 1)
  end
  local icon = tab:CreateTexture(nil, "ARTWORK")
  icon:SetPoint("TOPLEFT", 7, -7)
  icon:SetPoint("BOTTOMRIGHT", -7, 7)
  icon:SetTexture(TAB_ICON)
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  tab.skIcon = icon
  local hl = tab:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints(icon)
  hl:SetColorTexture(1, 1, 1, 0.12)
  tab.skHl = hl
  -- Classic: the gold frame, a bit dimmer while the menu is closed.
  -- Modern: the theme's accent (open) or gray (closed).
  local function Tint(self, on)
    if rawget(self, "skStyled") then
      -- bank-tab art: show its selected glow while the menu is open
      if self.skSelected then self.skSelected:SetShown(on and true or false) end
      return
    end
    if not self.SetBackdropBorderColor then return end
    local pal = Palette()
    if pal.flat then
      local c = on and pal.edge or pal.edgeOff
      self:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    elseif on then
      self:SetBackdropBorderColor(1, 1, 1, 1)
    else
      self:SetBackdropBorderColor(0.7, 0.7, 0.7, 1)
    end
  end
  hooksecurefunc(tab, "SetChecked", Tint)
  tab.skTint = Tint
  return tab
end

-- Near the bottom of the bank's right edge, clear of its other side tabs.
-- The bank frame is narrower than its art, so line up with the close button,
-- which sits on the visible edge.
function PlaceTab(parent)
  Safely("tab art", StyleTabLikeBank, button)
  if rawget(button, "skStyled") then Safely("tab icon", AlignTabIcon, button) end
  button:ClearAllPoints()
  local x = 0
  local close = rawget(parent, "CloseButton") or _G.BankFrameCloseButton
  local closeRight, right = close and close.GetRight and close:GetRight(), parent:GetRight()
  if closeRight and right then x = closeRight - right + 1 end
  button:SetPoint("BOTTOMLEFT", parent, "BOTTOMRIGHT", x, 40)
end

ns.stamps = ns.stamps or {}
ns.stamps["UI/BankTab.lua"] = "3.0.2"
