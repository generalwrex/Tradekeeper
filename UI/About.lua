-- Tradekeeper by generalwrex. Created 2026-11-27.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: UI/About.lua
-- The About window: who made it, where to find them, who helped.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

local aboutWindow

local function BuildAbout()
  local ok, w = pcall(CreateFrame, "Frame", "TradekeeperAbout", UIParent, "PortraitFrameTemplate")
  if not (ok and w) then
    w = CreateFrame("Frame", "TradekeeperAbout", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    if w.SetBackdrop then
      w:SetBackdrop({ edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 } })
    end
    local close = CreateFrame("Button", nil, w, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
  end
  if w.SetTitle then w:SetTitle("About Tradekeeper") end
  if w.SetPortraitToAsset then w:SetPortraitToAsset(ICON)
  elseif w.SetPortraitTextureRaw then w:SetPortraitTextureRaw(ICON) end
  w:SetSize(340, 200)
  w:SetPoint("CENTER")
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

  local text = w:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  text:SetPoint("TOPLEFT", 24, -70)
  text:SetWidth(292)
  text:SetJustifyH("LEFT")
  text:SetSpacing(4)
  w.text = text

  -- Discord link: a box you can copy from (Ctrl+C), typing doesn't change it
  local label = w:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  label:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -12)
  label:SetText("Help and chat on Discord (click, then Ctrl+C):")
  local link = CreateFrame("EditBox", nil, w, "InputBoxTemplate")
  link:SetSize(286, 20)
  link:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 6, -4)
  link:SetAutoFocus(false)
  link:SetFontObject("ChatFontNormal")
  local function Reset(self) self:SetText(DISCORD_URL); self:SetCursorPosition(0) end
  link:SetScript("OnTextChanged", function(self, user) if user then Reset(self); self:HighlightText() end end)
  link:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  link:SetScript("OnEditFocusLost", function(self) self:HighlightText(0, 0) end)
  link:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  link:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  Reset(link)
  w.discord = link

  w:SetScript("OnShow", function(self)
    Safely("about", function()
      ApplyTheme()
      self.text:SetText(AboutText())
      Reset(self.discord)
      self:SetHeight(math.max(200, (self.text:GetStringHeight() or 80) + 150))
    end)
  end)
  tinsert(UISpecialFrames, "TradekeeperAbout")
  aboutWindow = w
end

function ToggleAbout()
  if not aboutWindow then BuildAbout() end
  aboutWindow:SetShown(not aboutWindow:IsShown())
end
ns.ToggleAbout = ToggleAbout

ns.stamps = ns.stamps or {}
ns.stamps["UI/About.lua"] = "3.0.12"
