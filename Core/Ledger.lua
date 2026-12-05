-- Tradekeeper by generalwrex. Created 2026-11-27.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Core/Ledger.lua
-- Keeper's Ledger: what mats each of your characters has (bags and bank),
-- and the "Other characters" lines in item tooltips.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

-- Forever gives characters a surname: UnitName("player") returns (first, surname)
function PlayerFullName()
  local first, last = UnitName("player")
  first = first or "?"
  if type(last) == "string" and last ~= "" then return first .. " " .. last end
  return first
end

-- Forever's GetRealmName() can come back empty: keep the last good one (this session, then the
-- last one saved) so the character key never flips and splits a character's settings
local goodRealm
function RealmName()
  local r = GetRealmName and GetRealmName()
  if type(r) == "string" and r ~= "" then
    goodRealm = r
    if db then db.lastRealm = r end
    return r
  end
  return goodRealm or (db and db.lastRealm) or "?"
end

function CharKey()
  return PlayerFullName() .. "-" .. RealmName()
end

-- Only crafting-type things go in the ledger (keeps saved data small)
function LedgerItem(id)
  if NOT_MATS[id] or TOOLS[id] or CAMP_ITEMS[id] then return false end
  if cdb and cdb.stock and cdb.stock[id] then return true end
  local classID = (C_Item and C_Item.GetItemInfoInstant and select(6, C_Item.GetItemInfoInstant(id)))
    or (GetItemInfoInstant and select(6, GetItemInfoInstant(id)))
  if classID == 7 or classID == 5 or classID == 9 then return true end
  -- Misc items (hearthstone, keys, pets...) only when a recipe of yours uses them
  if classID == 15 then
    local _, _, any = MatUse(id)
    return any and true or false
  end
  return false
end

local function CountList(list)
  local counts = {}
  for _, bag in ipairs(list) do
    for slot = 1, (GetNumSlots(bag) or 0) do
      local id = GetItemIDAt(bag, slot)
      if id and LedgerItem(id) then counts[id] = (counts[id] or 0) + SlotCount(bag, slot) end
    end
  end
  return counts
end

-- Save this character's counts (bank only while it's open, else keep the last look)
function SnapshotChar()
  if not db then return end
  db.chars = db.chars or {}
  -- Older saves keyed you by first name only: move that entry over
  local realm = RealmName()
  local oldKey = (UnitName("player") or "?") .. "-" .. realm
  if oldKey ~= CharKey() and db.chars[oldKey] and not db.chars[CharKey()] then
    db.chars[CharKey()], db.chars[oldKey] = db.chars[oldKey], nil
  end
  local c = db.chars[CharKey()] or {}
  local _, class = UnitClass("player")
  c.class, c.name = class, PlayerFullName()
  c.bags = CountList(BagIDs())
  if bankOpen then c.bank = CountList(AllBankIDs()); c.bankAt = time() end
  c.bank = c.bank or {}
  c.at = time()
  db.chars[CharKey()] = c
end

local snapPending
function QueueSnapshot()
  if snapPending then return end
  snapPending = true
  C_Timer.After(2, function() snapPending = false; Safely("ledger", SnapshotChar) end)
end

-- { { key, name, class, bags, bank }, ... } for one item, most first
function LedgerFor(id)
  local out = {}
  for key, c in pairs(db.chars or {}) do
    local b, k = (c.bags or {})[id] or 0, (c.bank or {})[id] or 0
    if b + k > 0 then out[#out + 1] = { key = key, name = c.name or key, class = c.class, bags = b, bank = k } end
  end
  table.sort(out, function(a, b) return a.bags + a.bank > b.bags + b.bank end)
  return out
end

-- Every item in the ledger with its total across characters
function LedgerTotals()
  local totals = {}
  for _, c in pairs(db.chars or {}) do
    for _, part in ipairs({ c.bags or {}, c.bank or {} }) do
      for id, n in pairs(part) do
        if LedgerItem(id) then totals[id] = (totals[id] or 0) + n end
      end
    end
  end
  return totals
end

function ClassColorName(name, class)
  local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
  if c then return string.format("|cff%02x%02x%02x%s|r", c.r * 255, c.g * 255, c.b * 255, name) end
  return name
end

-- Sell / destroy marks live in Core/Marks.lua

-- Item tooltips: how many each character has
-- The item under your mouse (from the last item tooltip shown)
local hoverID
function HoveredItem()
  if GameTooltip and GameTooltip:IsShown() then
    local _, link = GameTooltip:GetItem()
    return LinkID(link) or hoverID
  end
end

local function AddLedgerLines(tooltip, id)
  if tooltip == GameTooltip then hoverID = id end
  local mark = nil -- (marks were replaced by vendor areas)
  if mark == "sell" then
    tooltip:AddLine(IconTag(12) .. " Marked to sell", 1, 0.82, 0)
  elseif mark == "destroy" then
    tooltip:AddLine(IconTag(12) .. " Marked to destroy", 1, 0.33, 0.33)
  end
  if not (db and db.ledgerTooltip and ModuleOn("Ledger") and id) then return end
  local rows = LedgerFor(id)
  if #rows == 0 then return end
  local total = 0
  for _, r in ipairs(rows) do total = total + r.bags + r.bank end
  tooltip:AddLine(" ")
  tooltip:AddDoubleLine(IconTag(12) .. " Tradekeeper", "total " .. total, 1, 0.82, 0, 1, 1, 1)
  for i, r in ipairs(rows) do
    if i > 6 then tooltip:AddLine("  +" .. (#rows - 6) .. " more", 0.6, 0.6, 0.6) break end
    local where = {}
    if r.bags > 0 then where[#where + 1] = r.bags .. " bags" end
    if r.bank > 0 then where[#where + 1] = r.bank .. " bank" end
    tooltip:AddDoubleLine("  " .. ClassColorName(r.name, r.class), table.concat(where, ", "), 1, 1, 1, 0.8, 0.8, 0.8)
  end
  local target = cdb and cdb.stock and cdb.stock[id]
  if target then tooltip:AddLine("  Stock target here: " .. target, 0.25, 1, 0.25) end
end

function HookTooltips()
  if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
      Safely("tooltip", AddLedgerLines, tooltip, data and data.id)
    end)
  elseif GameTooltip and GameTooltip.HookScript then
    GameTooltip:HookScript("OnTooltipSetItem", function(tooltip)
      local _, link = tooltip:GetItem()
      Safely("tooltip", AddLedgerLines, tooltip, LinkID(link))
    end)
  end
end

ns.stamps = ns.stamps or {}
ns.stamps["Core/Ledger.lua"] = "3.0.12"
