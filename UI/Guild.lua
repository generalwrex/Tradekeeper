-- Stockkeeper by generalwrex. Created 2026-11-28.
-- Read the LICENSE file before using any of this code.
-- Stockkeeper: UI/Guild.lua
-- Guild bank, on the tab you have open: put outgrown and too-high mats in it
-- (from the menu beside it), and top stock targets up from it (Restock now).
-- Only when you press a button, since anything you put in belongs to the guild.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

local SLOTS = MAX_GUILDBANK_SLOTS_PER_TAB or 98
local grun, gticker, gbutton

function CurrentGuildTab()
  local tab = Try(GetCurrentGuildBankTab)
  if not tab or tab < 1 then return end
  local _, _, viewable, canDeposit, _, remaining = Try(GetGuildBankTabInfo, tab)
  return tab, viewable, canDeposit, remaining
end

local function GuildItem(tab, slot)
  local id = LinkID(Try(GetGuildBankItemLink, tab, slot))
  local _, count, locked = Try(GetGuildBankItemInfo, tab, slot)
  return id, count or (id and 1 or 0), locked
end

-- "outgrown" or "too-high" when this mat should go to the guild bank
function GuildCategory(id)
  if not IsMat(id) or IsFormula(id) or RODS[id] then return end
  if cdb.stock and cdb.stock[id] then return end
  if Decide(id, GetProfSkill(ENCHANTING_LINE) or 0) == "bags" then return end
  local old, high = {}, {}
  for line, d in pairs(cdb.prof or {}) do
    if ProfOn(line) and d.all and d.all[id] then
      if d.usable[id] then return end
      if d.old[id] then old[#old + 1] = line else high[#high + 1] = line end
    end
  end
  local function All(list, key) for _, l in ipairs(list) do if not PS(l, key) then return false end end return true end
  if #old > 0 then return All(old, "guildOutgrown") and "outgrown" or nil end
  if #high > 0 then return All(high, "guildAbove") and "too-high" or nil end
end

-- Does this mat belong to the profession (when the run is for one)?
local function ForLine(id, line)
  if not line then return true end
  for _, l in ipairs(ProfsFor(id)) do if l == line then return true end end
  return false
end

-- How much there is to do on the open tab: deposits (for one profession), stock top-ups
function GuildPreview(line)
  local deposits, restock = 0, 0
  for _, bag in ipairs(BagIDs()) do
    for slot = 1, (GetNumSlots(bag) or 0) do
      local id = GetItemIDAt(bag, slot)
      if id and GuildCategory(id) and ForLine(id, line) then deposits = deposits + 1 end
    end
  end
  local tab = CurrentGuildTab()
  if db.guildStock and tab then
    for id, target in pairs(cdb.stock or {}) do
      if CountInBags(id) < target then
        for slot = 1, SLOTS do
          if GuildItem(tab, slot) == id then restock = restock + 1 break end
        end
      end
    end
  end
  return deposits, restock
end

local function StopGuild(reason)
  if gticker then gticker:Cancel(); gticker = nil end
  if not grun then return end
  local parts = {}
  if grun.deposited > 0 then parts[#parts + 1] = "put " .. grun.deposited .. " in the guild bank" end
  if grun.withdrawn > 0 then parts[#parts + 1] = "took " .. grun.withdrawn .. " out for stock targets" end
  if #parts == 0 and not reason then
    reason = grun.stockOnly and "Nothing to top up from this guild bank tab."
      or ("Nothing to put in this guild bank tab: no outgrown or too-high "
        .. (grun.line and (ProfName(grun.line) .. " ") or "") .. "mats in your bags.")
  end
  local msg = #parts > 0 and (table.concat(parts, ", ") .. ".") or ""
  if reason then msg = msg .. (msg ~= "" and " " or "") .. reason end
  Print(msg)
  grun = nil
  UpdateGuildButton()
end

-- One stock top-up from the open tab. true = moved/waiting, nil = nothing to do
local function GuildStockStep(tab, remaining)
  if not grun.stockOnly or not db.guildStock or remaining == 0 then return end
  for id, target in pairs(cdb.stock or {}) do
    local want = target - CountInBags(id)
    if want > 0 and (grun.tries[id] or 0) < 20 then
      for slot = 1, SLOTS do
        local gid, count, locked = GuildItem(tab, slot)
        if gid == id then
          if locked then return true end
          local dBag, dSlot, room = FindDest(id, BagIDs(), BagOpts())
          if not dBag then return end
          local amount = math.min(want, count, room or count)
          if CursorHasItem() then ClearCursor() return true end
          grun.tries[id] = (grun.tries[id] or 0) + 1
          if amount < count then SplitGuildBankItem(tab, slot, amount) else PickupGuildBankItem(tab, slot) end
          PickupItem(dBag, dSlot)
          if CursorHasItem() then ClearCursor() end
          grun.withdrawn = grun.withdrawn + 1
          return true
        end
      end
    end
  end
end

-- A spot on the open tab: a partial stack it fits on whole, else an empty slot
local function GuildDest(tab, id, count)
  local empty
  for slot = 1, SLOTS do
    local gid, have, locked = GuildItem(tab, slot)
    if not gid then
      empty = empty or slot
    elseif gid == id and not locked and have + count <= MaxStack(id) then
      return slot
    end
  end
  return empty
end

local function GuildDepositStep(tab)
  for _, bag in ipairs(BagIDs()) do
    for slot = 1, (GetNumSlots(bag) or 0) do
      local id = GetItemIDAt(bag, slot)
      local key = id and (bag .. ":" .. slot .. ":" .. id)
      if id and not grun.skip[key] and GuildCategory(id) and ForLine(id, grun.line) then
        if IsLocked(bag, slot) then return true end
        local dest = GuildDest(tab, id, SlotCount(bag, slot))
        if not dest then return "full" end
        if CursorHasItem() then ClearCursor() return true end
        grun.tries[key] = (grun.tries[key] or 0) + 1
        if grun.tries[key] > 3 then grun.skip[key] = true return true end
        PickupItem(bag, slot)
        PickupGuildBankItem(tab, dest)
        if CursorHasItem() then ClearCursor() end
        grun.deposited = grun.deposited + 1
        return true
      end
    end
  end
end

local function GuildStep()
  if not grun then return end
  if not gbankOpen then return StopGuild("Guild bank closed.") end
  if grun.moves >= 300 then return StopGuild("Stopped after 300 moves.") end
  local tab, viewable, canDeposit, remaining = CurrentGuildTab()
  if not (tab and viewable) then return StopGuild("Can't see this guild bank tab.") end
  if tab ~= grun.tab then return StopGuild("You switched tabs.") end
  grun.moves = grun.moves + 1
  if GuildStockStep(tab, remaining) then return end
  if grun.stockOnly then return StopGuild() end
  if canDeposit then
    local res = GuildDepositStep(tab)
    if res == "full" then return StopGuild("This guild bank tab is full.") end
    if res then return end
  else
    return StopGuild("You can't deposit in this guild bank tab.")
  end
  StopGuild()
end

-- opts.line: one profession's mats. opts.stockOnly: only top up stock targets.
function GuildSwap(opts)
  opts = opts or {}
  if not gbankOpen then return Print("Open the guild bank first.") end
  if opts.stockOnly and not db.guildStock then return Print("Restocking from the guild bank is off (Guild Bank rows in the menu).") end
  if InCombatLockdown() then return Print("Can't move items in combat.") end
  if grun then return end
  local tab = CurrentGuildTab()
  if not tab then return Print("Pick a guild bank tab first.") end
  grun = { tab = tab, moves = 0, deposited = 0, withdrawn = 0, tries = {}, skip = {},
    line = (not opts.stockOnly) and opts.line or nil, stockOnly = opts.stockOnly or nil }
  gticker = C_Timer.NewTicker(0.35, function()
    if not Safely("guild bank", GuildStep) then StopGuild("Stopped after an error.") end
  end)
end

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
  local holder = CreateFrame("Frame", "StockkeeperGuildTab", host)
  holder:SetSize(src:GetSize())
  local b = CreateFrame("CheckButton", "StockkeeperGuildTabButton", holder)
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
  local function Tex(get, set, mode)
    local r = get and get(sbtn)
    local tex = r and (r.GetAtlas and r:GetAtlas() or r:GetTexture())
    if tex then set(b, tex, mode) end
  end
  Tex(sbtn.GetNormalTexture, b.SetNormalTexture)
  Tex(sbtn.GetPushedTexture, b.SetPushedTexture)
  Tex(sbtn.GetHighlightTexture, b.SetHighlightTexture, "ADD")
  if sbtn.GetCheckedTexture then Tex(sbtn.GetCheckedTexture, b.SetCheckedTexture) end
  local our = b:CreateTexture(nil, "ARTWORK")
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
      gbutton = MakeTab(host, "StockkeeperGuildTab")
      gbutton:SetSize(44, 44)
      gholder = gbutton
    end
    gbutton:SetScript("OnClick", function(self)
      Safely("Stockkeeper tab", function()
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
      GameTooltip:AddLine("Stockkeeper")
      GameTooltip:AddLine("Click: show or hide the menu for this guild bank tab", 1, 1, 1, true)
      GameTooltip:Show()
    end)
    gbutton:SetScript("OnLeave", GameTooltip_Hide)
    host:HookScript("OnHide", function() if gbutton then gbutton:SetChecked(false) end end)
  end
  PlaceGuildTab(host)
  gholder:SetShown(db.guildButton and true or false)
  gbutton:SetChecked(MenuShownOn(host) and true or false)
  if MenuShownOn(host) then RefreshPopout() end
end
ns.UpdateGuildButton = UpdateGuildButton

-- Keep the count fresh while the guild bank is open
local ev = CreateFrame("Frame")
ev:RegisterEvent("GUILDBANKBAGSLOTS_CHANGED")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
ev:SetScript("OnEvent", function()
  if gbankOpen and db and cdb then Safely("guild button", UpdateGuildButton) end
end)

ns.stamps = ns.stamps or {}
ns.stamps["UI/Guild.lua"] = "2.9.8"
