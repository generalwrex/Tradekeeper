-- Tradekeeper by generalwrex. Created 2026-11-27.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: UI/ProfPanel.lua
-- A side tab on the profession window, like the one on the bank, that opens
-- the same Tradekeeper menu to its right (so settings work away from the bank).

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

local profTab, lastWindowLine

-- The menu follows the profession window when you switch professions there,
-- but leaves you free to click other tabs in the menu
function RefreshProfPanel()
  local host = ProfessionsFrame
  if not (host and MenuShownOn and MenuShownOn(host)) then
    if profTab then profTab:SetChecked(false) end
    return
  end
  local line = OpenWindowLine and OpenWindowLine()
  if line and PROFESSIONS[line] and line ~= lastWindowLine then
    lastWindowLine = line
    db.barProf = line
  end
  RefreshPopout()
  profTab:SetChecked(true)
end

-- Bottom of the window's right edge, below the profession tabs
local function PlaceProfTab(host)
  Safely("tab art", StyleTabLikeBank, profTab)
  if rawget(profTab, "skStyled") then Safely("tab icon", AlignTabIcon, profTab) end
  profTab:ClearAllPoints()
  local x = 0
  local close = rawget(host, "CloseButton")
  local closeRight, right = close and close.GetRight and close:GetRight(), host:GetRight()
  if closeRight and right then x = closeRight - right + 1 end
  profTab:SetPoint("BOTTOMLEFT", host, "BOTTOMRIGHT", x, 40)
end

local function OpenMenuHere(host)
  lastWindowLine = OpenWindowLine and OpenWindowLine()
  ShowMenuBeside(host, lastWindowLine)
  -- start past our tab (and the profession tabs above it)
  local right, edge = host:GetRight(), profTab:GetRight()
  if right and edge then
    popout:ClearAllPoints()
    popout:SetPoint("TOPLEFT", host, "TOPRIGHT", math.max(8, edge - right + 6), 0)
  end
  profTab:SetChecked(true)
end

function UpdateProfButton()
  local host = ProfessionsFrame
  if not host then return end
  if not profTab then
    profTab = MakeTab(host, "TradekeeperProfTab")
    profTab:SetScript("OnClick", function(self)
      Safely("Tradekeeper tab", function()
        if MenuShownOn(host) then
          popout:Hide()
          self:SetChecked(false)
        else
          OpenMenuHere(host)
        end
      end)
    end)
    profTab:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine("Tradekeeper")
      GameTooltip:AddLine("Click: show or hide the menu for this profession", 1, 1, 1, true)
      GameTooltip:Show()
    end)
    profTab:SetScript("OnLeave", GameTooltip_Hide)
    host:HookScript("OnHide", function() if profTab then profTab:SetChecked(false) end end)
  end
  PlaceProfTab(host)
  profTab:SetShown(db.profTab and true or false)
  RefreshProfPanel()
end
ns.UpdateProfButton = UpdateProfButton

ns.stamps = ns.stamps or {}
ns.stamps["UI/ProfPanel.lua"] = "3.0.6"
