-- Tradekeeper by generalwrex. Created 2026-11-28.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Core/GuildBank.lua
-- Guild bank: open state, tab checks, and moving mats in and out of the open tab.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

-- Is the guild bank window open?
gbankOpen = false

local SLOTS = MAX_GUILDBANK_SLOTS_PER_TAB or 98
local grun, gticker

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

function GuildTabs()
  local tabs = {}
  for tab = 1, (Try(GetNumGuildBankTabs) or 0) do
    local _, _, viewable, _, _, remaining = Try(GetGuildBankTabInfo, tab)
    if viewable and (remaining == nil or remaining ~= 0) then tabs[#tabs + 1] = tab end
  end
  return tabs
end

-- Get Mats may use the guild bank (set per profession, for the open window)
function GuildOK()
  return PS(OpenWindowLine and OpenWindowLine(), "useGuildBank") and true or false
end

function OnGuildBank(open)
  gbankOpen = open
  if open then
    for _, tab in ipairs(GuildTabs()) do Try(QueryGuildBankTab, tab) end
  elseif fetch and not bankOpen then
    StopFetch("Guild bank closed.")
  end
  UpdateMatsButton()
  if open then C_Timer.After(0.5, function() Safely("guild button", UpdateGuildButton) end) end
end

ns.stamps = ns.stamps or {}
ns.stamps["Core/GuildBank.lua"] = "3.0.10"
