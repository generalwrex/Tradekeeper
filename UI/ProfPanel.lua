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

------------------------------------------------------------------------
-- The profession window's own side tabs (one per profession), so ours can wear the same art
------------------------------------------------------------------------

-- Buttons sitting just past the window's right edge, top to bottom
function FindProfSideTabs(host)
  local right = host:GetRight()
  if not right then return {} end
  local found, seen = {}, {}
  local function Check(f)
    if not f or seen[f] or f == profTab then return end
    seen[f] = true
    if not (f.IsObjectType and f.IsShown and f:IsShown()) then return end
    -- Forever's side tabs (ProfessionsFrame.ProfessionsOverviewTab and friends) carry the same
    -- pieces as the bank's tab: Background, Icon, SelectedTexture. Match those first.
    local function Tex(k) local r = rawget(f, k) return type(r) == "table" and r.GetObjectType and r:GetObjectType() == "Texture" end
    if Tex("Icon") and (Tex("Background") or Tex("SelectedTexture")) then
      local left, hostLeft, w, h = f:GetLeft(), host:GetLeft(), f:GetWidth(), f:GetHeight()
      if left and hostLeft and w and h and w >= 24 and w <= 80 and h >= 24 and h <= 80
        and left > hostLeft + host:GetWidth() * 0.5 then found[#found + 1] = f end
      return
    end
    if not (f:IsObjectType("Button") or f:IsObjectType("CheckButton")) then return end
    local left, w, h = f:GetLeft(), f:GetWidth(), f:GetHeight()
    if left and w and h and left >= right - 12 and left <= right + 40 and w >= 24 and w <= 80 and h >= 24 and h <= 80 then
      found[#found + 1] = f
    end
  end
  local function Walk(parent, depth)
    for _, child in ipairs({ parent:GetChildren() }) do
      Check(child)
      if depth > 0 then Walk(child, depth - 1) end
    end
  end
  -- Forever names them: ProfessionsFrame.ProfessionsOverviewTab, .Professions1Tab, .Professions2Tab...
  for _, key in ipairs({ "ProfessionsOverviewTab" }) do
    local t = rawget(host, key)
    if type(t) == "table" and t.IsShown and t:IsShown() then seen[t] = true; found[#found + 1] = t end
  end
  for i = 1, 16 do
    local t = rawget(host, "Professions" .. i .. "Tab")
    if type(t) == "table" and t.IsShown and t:IsShown() then seen[t] = true; found[#found + 1] = t end
  end
  if #found == 0 then Walk(host, 2) end
  -- On Forever these tabs don't live inside the window: look at every frame on screen,
  -- keeping buttons in the window's height range (not above or below it)
  if #found == 0 and EnumerateFrames then
    local top, bottom = host:GetTop(), host:GetBottom()
    local f = EnumerateFrames()
    while f do
      if top and bottom and not (f.IsForbidden and f:IsForbidden()) then
        local ft = f.GetTop and f:GetTop()
        if ft and ft <= top + 4 and ft >= bottom then Check(f) end
      end
      f = EnumerateFrames(f)
    end
  end
  -- ours and the menu never count
  for i = #found, 1, -1 do
    local f = found[i]
    if f == profTab or (popout and (f == popout or f:GetParent() == popout)) then table.remove(found, i) end
  end
  table.sort(found, function(a, b) return (a:GetTop() or 0) > (b:GetTop() or 0) end)
  return found
end

-- The picture in a tab: its Icon key, or the ARTWORK texture showing an icon file
local function TabIcon(src)
  for _, key in ipairs({ "Icon", "icon", "IconTexture" }) do
    local r = rawget(src, key)
    if type(r) == "table" and r.GetObjectType and r:GetObjectType() == "Texture" then return r end
  end
  for _, r in ipairs({ src:GetRegions() }) do
    if r:GetObjectType() == "Texture" and r:GetDrawLayer() == "ARTWORK" then
      local tex = r:GetTexture()
      if type(tex) == "number" or (type(tex) == "string" and tex:lower():find("icons")) then return r end
    end
  end
end

-- Rebuild one of the window's tabs on ours, piece by piece: every texture of theirs (by atlas
-- when it has one) at the exact spot it sits on their tab, then our icon where theirs is,
-- trimmed by the same mask. Measured on screen (their anchors point at their own pieces).
-- Anything from the plain look (backdrop border + dark fill) is hidden first.
function StyleTabLikeProfTab(tab, src)
  local sw, sh = src:GetSize()
  local key = math.floor((sw or 0) + 0.5) .. "x" .. math.floor((sh or 0) + 0.5)
  if rawget(tab, "skProfStyled") == src and rawget(tab, "skProfSize") == key then return true end
  local sl, st = src:GetLeft(), src:GetTop()
  if not (sl and st and sw and sw > 0) then return false end
  -- same scale as theirs, so their sizes and offsets mean the same on ours
  local parent = tab:GetParent()
  local pe, se = parent and parent:GetEffectiveScale(), src:GetEffectiveScale()
  if type(pe) == "number" and pe > 0 and type(se) == "number" and se > 0 then tab:SetScale(se / pe) end
  tab:SetSize(sw, sh)
  -- clear the plain look and any earlier copy
  if tab.SetBackdrop then pcall(tab.SetBackdrop, tab, nil) end
  local mine = tab.skIcon
  for _, r in ipairs({ tab:GetRegions() }) do
    if r ~= mine and r.Hide then r:Hide() end
  end
  if rawget(tab, "skMask") and mine.RemoveMaskTexture then pcall(mine.RemoveMaskTexture, mine, tab.skMask) end
  tab.skMask, tab.skSelected = nil, nil

  local function Rect(r)
    local l, t, rr, b = r:GetLeft(), r:GetTop(), r:GetRight(), r:GetBottom()
    if not (l and t and rr and b) or rr - l <= 0 or t - b <= 0 then return nil end
    return l - sl, t - st, rr - l, t - b
  end
  local function Place(t, r)
    local x, y, w, h = Rect(r)
    t:ClearAllPoints()
    if x then t:SetPoint("TOPLEFT", tab, "TOPLEFT", x, y); t:SetSize(w, h) else t:SetAllPoints(tab) end
  end

  local icon = TabIcon(src)
  local selected = rawget(src, "SelectedTexture") or (src.GetCheckedTexture and src:GetCheckedTexture())
  local hl = rawget(src, "HighlightTexture") or (src.GetHighlightTexture and src:GetHighlightTexture())
  local glow = rawget(src, "TabGlow")
  local copied = {}
  for _, r in ipairs({ src:GetRegions() }) do
    if r ~= icon and r ~= glow and r:GetObjectType() == "Texture" then
      local atlas = r.GetAtlas and r:GetAtlas()
      local isSel = r == selected or (atlas and atlas:find("selected"))
      local isHl = r == hl or select(1, r:GetDrawLayer()) == "HIGHLIGHT"
      if r:IsShown() or isSel or isHl then
        local layer, sub = r:GetDrawLayer()
        local t = tab:CreateTexture(nil, isHl and "HIGHLIGHT" or layer, nil, sub)
        if atlas then t:SetAtlas(atlas) else t:SetTexture(r:GetTexture()); t:SetTexCoord(r:GetTexCoord()) end
        t:SetVertexColor(r:GetVertexColor())
        t:SetBlendMode(r:GetBlendMode())
        Place(t, r)
        copied[#copied + 1] = t
        if isSel and not isHl then tab.skSelected = t; t:Hide() end
      end
    end
  end
  tab.skCopied = copied

  if icon and mine then
    mine:Show()
    mine:SetTexCoord(icon:GetTexCoord())
    mine:SetDrawLayer(icon:GetDrawLayer())
    Place(mine, icon)
    local mask = rawget(src, "Mask") or (icon.GetNumMaskTextures and icon:GetNumMaskTextures() > 0 and icon:GetMaskTexture(1))
    if type(mask) == "table" and mine.AddMaskTexture then
      local ok, m = pcall(tab.CreateMaskTexture, tab)
      if ok and m then
        local atlas = mask.GetAtlas and mask:GetAtlas()
        if atlas then m:SetAtlas(atlas) else m:SetTexture(mask:GetTexture(), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") end
        Place(m, mask)
        mine:AddMaskTexture(m)
        tab.skMask = m
        tab.skProfMask = true
      end
    end
  end
  tab.skStyled = true
  tab.skProfStyled = src
  tab.skProfSize = key
  return true
end

-- /tk tabinfo: what the window's tabs are made of (for fixing the look)
function ProfTabInfo()
  local host = ProfessionsFrame
  if not (host and host:IsShown()) then return Print("Open a profession window first.") end
  local tabs = FindProfSideTabs(host)
  Print(("Profession window side tabs found: %d"):format(#tabs))
  for i, t in ipairs(tabs) do
    local parent = t:GetParent()
    print(("%d. %s %s %dx%d top %d parent %s"):format(i, tostring(t:GetName()), t:GetObjectType(), t:GetWidth() or 0, t:GetHeight() or 0, t:GetTop() or 0,
      tostring(parent and (parent:GetName() or parent:GetObjectType()))))
    if i == #tabs then
      for _, r in ipairs({ t:GetRegions() }) do
        if r:GetObjectType() == "Texture" then
          local layer, sub = r:GetDrawLayer()
          print(("   %s %s %s %dx%d atlas=%s tex=%s"):format(layer, tostring(sub), r:IsShown() and "shown" or "hidden",
            r:GetWidth() or 0, r:GetHeight() or 0, tostring(r:GetAtlas()), tostring(r:GetTexture())))
        end
      end
      for _, c in ipairs({ t:GetChildren() }) do print("   child " .. tostring(c:GetName()) .. " " .. c:GetObjectType()) end
    end
  end
  if profTab then print("Ours copies: " .. tostring(rawget(profTab, "skProfStyled") and (rawget(profTab, "skProfStyled"):GetName() or "a tab") or "nothing (plain look)")) end
  -- side by side: their last tab vs ours (rects relative to each tab's top-left, in screen pixels)
  local function Dump(label, t, icon, mask)
    if not t then return end
    local e = t:GetEffectiveScale()
    local function R(r)
      if not (r and r.GetLeft and r:GetLeft()) then return "none" end
      local re = r.GetEffectiveScale and r:GetEffectiveScale() or e
      return ("%.0f,%.0f %.0fx%.0f"):format(r:GetLeft() * re - t:GetLeft() * e, r:GetTop() * re - t:GetTop() * e,
        (r:GetRight() - r:GetLeft()) * re, (r:GetTop() - r:GetBottom()) * re)
    end
    print(("%s: scale %.2f eff %.2f strata %s lvl %d size %s"):format(label, t:GetScale(), e, t:GetFrameStrata(), t:GetFrameLevel(), R(t)))
    if icon then
      local l, s = icon:GetDrawLayer()
      print(("  icon %s layer %s/%s masks %d tex %s"):format(R(icon), l, tostring(s), icon.GetNumMaskTextures and icon:GetNumMaskTextures() or -1, tostring(icon:GetTexture())))
    end
    if mask then print(("  mask %s atlas %s tex %s"):format(R(mask), tostring(mask.GetAtlas and mask:GetAtlas()), tostring(mask:GetTexture()))) end
    for _, r in ipairs({ t:GetRegions() }) do
      if r ~= icon and r ~= mask and r:GetObjectType() == "Texture" and r:IsShown() then
        local l, s = r:GetDrawLayer()
        print(("  tex %s layer %s/%s atlas %s"):format(R(r), l, tostring(s), tostring(r:GetAtlas())))
      end
    end
  end
  local last = tabs[#tabs]
  if last then
    local icon = TabIcon(last)
    Dump("Theirs", last, icon, rawget(last, "Mask") or (icon and icon.GetNumMaskTextures and icon:GetNumMaskTextures() > 0 and icon:GetMaskTexture(1)))
  end
  if profTab then Dump("Ours", profTab, profTab.skIcon, rawget(profTab, "skMask")) end
end

-- Bottom of the window's right edge (he wants it there), wearing the window's own tab art
-- and in their column. The window builds its tabs a moment after it opens, so until they
-- exist we keep looking (RetryProfTab) instead of settling for the plain look.
local retrying
local function PlaceProfTab(host)
  local tabs = FindProfSideTabs(host)
  local last = tabs[#tabs]
  local x
  if last and Safely("tab art", StyleTabLikeProfTab, profTab, last) and rawget(profTab, "skProfStyled") then
    if rawget(profTab, "skBg") then profTab.skBg:Hide() end
    -- same layer as theirs, so the window's border covers our tab's inner edge like it does theirs
    if last.GetFrameStrata then
      profTab:SetFrameStrata(last:GetFrameStrata())
      profTab:SetFrameLevel(last:GetFrameLevel() or profTab:GetFrameLevel())
    end
    -- their tabs get their final height after we first copy them: keep matching it
    local w, h = last:GetSize()
    if w and w > 0 and h and h > 0 then profTab:SetSize(w, h) end
    if not rawget(last, "skSizeHooked") and last.HookScript then
      last.skSizeHooked = true
      last:HookScript("OnSizeChanged", function(self, nw, nh)
        if profTab and rawget(profTab, "skProfStyled") == self and nw and nw > 0 and nh and nh > 0 then
          Safely("tab art", StyleTabLikeProfTab, profTab, self)
        end
      end)
    end
    local left, right = last:GetLeft(), host:GetRight()
    if left and right then
      -- in our own (possibly scaled) units
      local function Eff(f) local e = f.GetEffectiveScale and f:GetEffectiveScale() return type(e) == "number" and e > 0 and e or 1 end
      x = (left * Eff(last) - right * Eff(host)) / Eff(profTab)
    end
  elseif not rawget(profTab, "skProfStyled") then
    Safely("tab art", StyleTabLikeBank, profTab)
    if rawget(profTab, "skStyled") then Safely("tab icon", AlignTabIcon, profTab) end
  end
  if not x then
    x = 0
    local close = rawget(host, "CloseButton")
    local closeRight, right = close and close.GetRight and close:GetRight(), host:GetRight()
    if closeRight and right then x = closeRight - right + 1 end
  end
  profTab:ClearAllPoints()
  profTab:SetPoint("BOTTOMLEFT", host, "BOTTOMRIGHT", x, 40)
  return last ~= nil
end

local function RetryProfTab(host, tries)
  if retrying or rawget(profTab, "skProfStyled") then return end
  retrying = true
  local n = 0
  local function Try()
    n = n + 1
    if not host:IsShown() or rawget(profTab, "skProfStyled") then retrying = false return end
    Safely("profession tab", PlaceProfTab, host)
    if rawget(profTab, "skProfStyled") or n >= (tries or 20) then retrying = false return end
    C_Timer.After(0.25, Try)
  end
  C_Timer.After(0.05, Try)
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
    host:HookScript("OnShow", function()
      if not profTab then return end
      RetryProfTab(host)
      -- once more after the window settles (their tabs' final size)
      C_Timer.After(0.5, function() if host:IsShown() then Safely("profession tab", PlaceProfTab, host) end end)
    end)
  end
  PlaceProfTab(host)
  RetryProfTab(host)
  profTab:SetShown(db.profTab and true or false)
  RefreshProfPanel()
end
ns.UpdateProfButton = UpdateProfButton

ns.stamps = ns.stamps or {}
ns.stamps["UI/ProfPanel.lua"] = "3.0.10"
