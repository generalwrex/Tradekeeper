-- Tradekeeper by generalwrex. Created 2026-11-28.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: UI/Guild.lua
-- Guild bank, on the tab you have open: put outgrown and too-high mats in it
-- (from the menu beside it), and top stock targets up from it (Restock now).
-- Only when you press a button, since anything you put in belongs to the guild.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

local gbutton

-- A side tab on the guild bank, like the bank's, that opens the same menu
-- Copy one texture region from their tab to ours, pointing anchors at our pieces
local function CopyRegion(r, parent, map)
  if not (r and r.GetObjectType and r:GetObjectType() == "Texture") then return end
  local layer, sub = r:GetDrawLayer()
  local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
  local atlas = r.GetAtlas and r:GetAtlas()
  if atlas then t:SetAtlas(atlas) else
    local tex = r:GetTexture()
    if tex then t:SetTexture(tex) end
    local a, b, c, d, e, f, g, h = r:GetTexCoord()
    if a then t:SetTexCoord(a, b, c, d, e, f, g, h) end
  end
  t:SetVertexColor(r:GetVertexColor())
  t:SetBlendMode(r:GetBlendMode() or "BLEND")
  t:SetAlpha(r:GetAlpha() or 1)
  local w, h = r:GetSize()
  if w and w > 0 and h and h > 0 then t:SetSize(w, h) end
  local n = r:GetNumPoints() or 0
  for k = 1, n do
    local point, rel, relPoint, x, y = r:GetPoint(k)
    t:SetPoint(point, map[rel] or parent, relPoint, x, y)
  end
  if n == 0 then t:SetAllPoints(parent) end
  t:SetShown(r:IsShown())
  return t
end

-- Our tab, built from the guild bank's own first tab so it has the same frame
-- and border. Returns the holder frame and the clickable button, or nil.
local function CloneGuildTab(host)
  local src = _G.GuildBankTab1
  local sbtn = src and (rawget(src, "Button") or _G[(src:GetName() or "") .. "Button"])
  if not (src and sbtn) then return end
  local holder = CreateFrame("Frame", "TradekeeperGuildTab", host)
  holder:SetSize(src:GetSize())
  local b = CreateFrame("CheckButton", "TradekeeperGuildTabButton", holder)
  b:SetSize(sbtn:GetSize())
  local map = { [src] = holder, [sbtn] = b }
  for k = 1, (sbtn:GetNumPoints() or 0) do
    local point, rel, relPoint, x, y = sbtn:GetPoint(k)
    b:SetPoint(point, map[rel] or holder, relPoint, x, y)
  end
  if (sbtn:GetNumPoints() or 0) == 0 then b:SetPoint("CENTER") end
  for _, r in ipairs({ src:GetRegions() }) do CopyRegion(r, holder, map) end
  local icon = rawget(sbtn, "IconTexture") or rawget(sbtn, "icon") or _G[(sbtn:GetName() or "") .. "IconTexture"]
  for _, r in ipairs({ sbtn:GetRegions() }) do
    if r ~= icon and r ~= sbtn:GetNormalTexture() and r ~= sbtn:GetHighlightTexture()
      and r ~= (sbtn.GetCheckedTexture and sbtn:GetCheckedTexture()) and r ~= sbtn:GetPushedTexture() then
      CopyRegion(r, b, map)
    end
  end
  -- Their normal / pushed / highlight / checked art. An atlas has to go through a texture object:
  -- handing its name to Set*Texture as if it were a file draws garbage (the black checked tab).
  -- Their blend mode is copied too: the checked glow is a file drawn with ADD, and drawn plain
  -- its black background covered our icon (seen in game 2026-12-02).
  local function Tex(get, set, getMine, mode)
    local r = get and get(sbtn)
    if not r then return end
    mode = (r.GetBlendMode and r:GetBlendMode()) or mode
    local atlas = r.GetAtlas and r:GetAtlas()
    if atlas then
      local t = b:CreateTexture()
      t:SetAtlas(atlas)
      set(b, t)
    else
      local tex = r:GetTexture()
      if not tex then return end
      set(b, tex)
    end
    local mine = getMine and getMine(b)
    if not mine then return end
    if mode and mine.SetBlendMode then mine:SetBlendMode(mode) end
    -- Same size and spot as theirs: their frame art (UI-Quickslot2) is 60x60 hanging past the
    -- 36x34 button; squeezed to the button it showed a tiny image in a black ring (seen in game).
    local n = r.GetNumPoints and r:GetNumPoints() or 0
    if n > 0 then
      mine:ClearAllPoints()
      mine:SetSize(r:GetSize())
      for k = 1, n do
        local point, rel, relPoint, x, y = r:GetPoint(k)
        mine:SetPoint(point, map[rel] or b, relPoint, x, y)
      end
    end
    if r.GetDrawLayer and mine.SetDrawLayer then
      local layer, sub = r:GetDrawLayer()
      if layer then mine:SetDrawLayer(layer, sub or 0) end
    end
  end
  Tex(sbtn.GetNormalTexture, b.SetNormalTexture, b.GetNormalTexture)
  Tex(sbtn.GetPushedTexture, b.SetPushedTexture, b.GetPushedTexture)
  Tex(sbtn.GetHighlightTexture, b.SetHighlightTexture, b.GetHighlightTexture, "ADD")
  if sbtn.GetCheckedTexture then Tex(sbtn.GetCheckedTexture, b.SetCheckedTexture, b.GetCheckedTexture, "ADD") end
  -- Their icon sits on BORDER, under the frame art: ours goes on the same layer
  local our = b:CreateTexture(nil, (icon and icon.GetDrawLayer and icon:GetDrawLayer()) or "ARTWORK")
  if icon then
    our:SetSize(icon:GetSize())
    for k = 1, (icon:GetNumPoints() or 0) do
      local point, rel, relPoint, x, y = icon:GetPoint(k)
      our:SetPoint(point, map[rel] or b, relPoint, x, y)
    end
    if (icon:GetNumPoints() or 0) == 0 then our:SetAllPoints(b) end
  else
    our:SetAllPoints(b)
  end
  our:SetTexture(TAB_ICON)
  b.skIcon = our
  return holder, b
end

local gholder
local function PlaceGuildTab(host)
  -- Same line as the guild bank's own side tabs, near the bottom
  local ref = _G.GuildBankTab1
  gholder:ClearAllPoints()
  local left, right = ref and ref:GetLeft(), host:GetRight()
  local x = (left and right) and (left - right) or 0
  gholder:SetPoint("BOTTOMLEFT", host, "BOTTOMRIGHT", x, 40)
end

function UpdateGuildButton()
  local host = GuildBankFrame
  if not host then return end
  if not gbutton then
    local ok, holder, b = pcall(CloneGuildTab, host)
    if ok and holder then
      gholder, gbutton = holder, b
    else
      -- fallback: our own small framed tab
      gbutton = MakeTab(host, "TradekeeperGuildTab")
      gbutton:SetSize(44, 44)
      gholder = gbutton
    end
    gbutton:SetScript("OnClick", function(self)
      Safely("Tradekeeper tab", function()
        if MenuShownOn(host) then
          popout:Hide()
          self:SetChecked(false)
        else
          ShowMenuBeside(host)
          local right, edge = host:GetRight(), gholder:GetRight()
          if right and edge then
            popout:ClearAllPoints()
            popout:SetPoint("TOPLEFT", host, "TOPRIGHT", math.max(8, edge - right + 6), 0)
          end
          self:SetChecked(true)
        end
      end)
    end)
    gbutton:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine("Tradekeeper")
      GameTooltip:AddLine("Click: show or hide the menu for this guild bank tab", 1, 1, 1, true)
      GameTooltip:Show()
    end)
    gbutton:SetScript("OnLeave", GameTooltip_Hide)
    host:HookScript("OnHide", function() if gbutton then gbutton:SetChecked(false) end end)
  end
  PlaceGuildTab(host)
  gholder:SetShown(ModuleOn("Guild"))
  gbutton:SetChecked(MenuShownOn(host) and true or false)
  if MenuShownOn(host) then RefreshPopout() end
end
ns.UpdateGuildButton = UpdateGuildButton

-- /tk guildtabinfo: the guild bank's first side tab next to ours, piece by piece (for fixing the look)
function GuildTabInfo()
  local function R(f)
    if not f then return "none" end
    local w, h = f:GetSize()
    local l, b2, rw, rh = f:GetRect()
    return ("%.0fx%.0f rect %s"):format(w or 0, h or 0, l and ("%.0f,%.0f %.0fx%.0f"):format(l, b2, rw, rh) or "-")
  end
  local function Regions(label, f)
    if not f then return Print(label .. ": none") end
    Print(("%s %s: %s, %s/%d, scale %.2f"):format(label, f:GetName() or "?", R(f), f:GetFrameStrata(), f:GetFrameLevel(), f:GetEffectiveScale()))
    for _, r in ipairs({ f:GetRegions() }) do
      if r.GetObjectType and r:GetObjectType() == "Texture" then
        local layer, sub = r:GetDrawLayer()
        Print(("   tex %s %s/%s atlas=%s file=%s %s shown=%s a=%.2f"):format(r:GetName() or "-", tostring(layer), tostring(sub),
          tostring(r.GetAtlas and r:GetAtlas()), tostring(r:GetTexture()), R(r), tostring(r:IsShown()), r:GetAlpha() or 0))
      end
    end
    for _, g in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetCheckedTexture" }) do
      -- one piece failing (seen in game) shouldn't stop the rest of the report
      local ok, err = pcall(function()
        local t = f[g] and f[g](f)
        if t then Print(("   %s: atlas=%s file=%s blend=%s %s"):format(g:sub(4), tostring(t.GetAtlas and t:GetAtlas()),
          tostring(t:GetTexture()), tostring(t.GetBlendMode and t:GetBlendMode()), R(t))) end
      end)
      if not ok then Print("   " .. g:sub(4) .. ": couldn't read (" .. tostring(err) .. ")") end
    end
  end
  local src = _G.GuildBankTab1
  local sbtn = src and (rawget(src, "Button") or _G[(src:GetName() or "") .. "Button"])
  Regions("Theirs", src)
  Regions("Their button", sbtn)
  local icon = sbtn and (rawget(sbtn, "IconTexture") or rawget(sbtn, "icon") or _G[(sbtn:GetName() or "") .. "IconTexture"])
  Print("Their icon: " .. (icon and R(icon) or "not found"))
  Regions("Ours", gholder)
  Regions("Our button", gbutton)
  Print("Our icon: " .. ((gbutton and gbutton.skIcon) and (R(gbutton.skIcon) .. " file=" .. tostring(gbutton.skIcon:GetTexture())) or "none"))
end

-- Keep the count fresh while the guild bank is open
local ev = CreateFrame("Frame")
ev:RegisterEvent("GUILDBANKBAGSLOTS_CHANGED")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
ev:SetScript("OnEvent", function()
  if gbankOpen and db and cdb then Safely("guild button", UpdateGuildButton) end
end)

ns.stamps = ns.stamps or {}
ns.stamps["UI/Guild.lua"] = "3.0.11"
