-- Tradekeeper by generalwrex. Created 2026-11-30.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Core/Layout.lua
-- Bank layout: you paint areas of your bank (any bags, as many areas as you like) and say
-- what goes in each (a profession's mats, a list of items, or nothing: keep it clear).
-- Pins put one item in one exact slot. Deposits follow the layout; "Rearrange" also moves
-- what's already in the bank to where it belongs.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

-- Per character (each bank is different), kept with the character's other settings:
--   layout = { on, rearrange, full = "free" | "keep",
--              zones = { { id, name, line, items = { [itemID] = true }, color } },
--              slots = { ["tab:slot"] = zoneID },   -- tab = bank bag index, 1 = the bank itself
--              pins  = { [itemID] = "tab:slot" },
--              cols  = { [tab] = columns shown in the painter } }
-- How good a slot is for an item (higher wins; a move only ever goes to a better slot):
RANK_PIN, RANK_LISTED, RANK_PROF, RANK_FREE, RANK_WRONG = 4, 3, 2, 1, 0

ZONE_COLORS = {
  { 0.62, 0.42, 1.00 }, { 0.30, 0.75, 1.00 }, { 0.35, 0.90, 0.40 }, { 1.00, 0.80, 0.20 },
  { 1.00, 0.45, 0.30 }, { 1.00, 0.45, 0.80 }, { 0.40, 0.95, 0.85 }, { 0.80, 0.65, 0.45 },
  { 0.70, 0.90, 0.30 }, { 0.55, 0.55, 0.60 },
}

function Layout(key)
  local s = MySettings(key)
  local l = s.layout
  if not l then
    l = { on = false, rearrange = false, full = "free", zones = {}, slots = {}, pins = {}, cols = {}, nextId = 1 }
    s.layout = l
  end
  l.zones, l.slots, l.pins, l.cols = l.zones or {}, l.slots or {}, l.pins or {}, l.cols or {}
  l.nextId = l.nextId or 1
  return l
end

-- Is the layout in charge of where deposits go?
function LayoutOn()
  local l = Layout()
  return l.on and (next(l.slots) ~= nil or next(l.pins) ~= nil)
end

function SlotKey(tab, slot) return tab .. ":" .. slot end
function SplitKey(key)
  local tab, slot = key:match("^(%d+):(%d+)$")
  return tonumber(tab), tonumber(slot)
end

-- Bank bag index (1 = the bank) <-> container ID
function TabOf(bag)
  for i, b in ipairs(AllBankIDs()) do if b == bag then return i end end
end
function BagOfTab(tab) return AllBankIDs()[tab] end

function TabName(tab) return tab == 1 and "Bank" or ("Bag " .. (tab - 1)) end

function ZoneByID(id)
  for _, z in ipairs(Layout().zones) do if z.id == id then return z end end
end

function ZoneLabel(z)
  if not z then return "?" end
  if z.name and z.name ~= "" then return z.name end
  if z.line then return ProfName(z.line) end
  if next(z.items or {}) then return "My items" end
  return "Keep clear"
end

function ZoneColor(z)
  local c = ZONE_COLORS[((z and z.color or 1) - 1) % #ZONE_COLORS + 1]
  return c[1], c[2], c[3]
end

function NewZone(line)
  local l = Layout()
  local used = {}
  for _, z in ipairs(l.zones) do used[z.color or 0] = true end
  local color = 1
  while used[color] and color < #ZONE_COLORS do color = color + 1 end
  local z = { id = l.nextId, line = line, items = {}, color = color }
  l.nextId = l.nextId + 1
  l.zones[#l.zones + 1] = z
  return z
end

function DeleteZone(id)
  local l = Layout()
  for i, z in ipairs(l.zones) do if z.id == id then table.remove(l.zones, i) break end end
  for key, zid in pairs(l.slots) do if zid == id then l.slots[key] = nil end end
end

function ZoneSize(id)
  local n = 0
  for _, zid in pairs(Layout().slots) do if zid == id then n = n + 1 end end
  return n
end

-- Paint (or clear, with zoneID nil) one slot
function PaintSlot(tab, slot, zoneID)
  Layout().slots[SlotKey(tab, slot)] = zoneID
end

-- Pin an item to a slot (nil slot: unpin). One item per slot, one slot per item.
function PinItem(id, tab, slot)
  local pins = Layout().pins
  if not tab then pins[id] = nil return end
  local key = SlotKey(tab, slot)
  for other, k in pairs(pins) do if k == key then pins[other] = nil end end
  pins[id] = key
end

function PinnedAt(key)
  for id, k in pairs(Layout().pins) do if k == key then return id end end
end

-- Does this area want the item? RANK_LISTED (on its list), RANK_PROF (its profession uses it) or nil
function ZoneWants(z, id)
  if z.items and z.items[id] then return RANK_LISTED end
  if z.line then
    for _, line in ipairs(ProfsFor(id)) do if line == z.line then return RANK_PROF end end
  end
end

-- The item has a home: a pin or an area that wants it
function HasHome(id)
  local l = Layout()
  if l.pins[id] then return true end
  for _, z in ipairs(l.zones) do if ZoneWants(z, id) then return true end end
  return false
end

-- How good a slot is for an item
function SlotRank(id, key)
  local l = Layout()
  local pinned = PinnedAt(key)
  if pinned then return pinned == id and RANK_PIN or RANK_WRONG end
  local zid = l.slots[key]
  if not zid then return RANK_FREE end
  local z = ZoneByID(zid)
  if not z then return RANK_FREE end -- painted with an area that's gone
  return ZoneWants(z, id) or RANK_WRONG
end

-- Picks a bank slot for `id` by the layout: the best rank first (a partial stack before an
-- empty slot at the same rank). Painted areas work in any bank bag; free slots only come
-- from `list` (your picked bank bags). minRank: only slots at least this good.
function LayoutDest(id, list, opts, srcBag, srcSlot, minRank)
  local l = Layout()
  local floor = minRank or RANK_FREE
  if not minRank and l.full == "keep" and HasHome(id) then floor = RANK_PROF end
  local maxStack = MaxStack(id)
  local inList = {}
  for _, bag in ipairs(list) do inList[bag] = true end
  local all = AllBankIDs()
  for rank = RANK_PIN, floor, -1 do
    local bags = rank == RANK_FREE and list or all
    -- 1) top up a partial stack at this rank, 2) an empty slot at this rank
    for pass = 1, 2 do
      for _, bag in ipairs(bags) do
        local kind = BagKind(bag)
        local allowed = (kind == "normal" and opts.normal ~= false) or (kind ~= "normal" and opts.special ~= false)
        local tab = TabOf(bag)
        if tab and allowed and Fits(id, bag, kind) and (rank ~= RANK_FREE or inList[bag]) then
          for slot = 1, (GetNumSlots(bag) or 0) do
            if not (bag == srcBag and slot == srcSlot) and not IsLocked(bag, slot) then
              local here = GetItemIDAt(bag, slot)
              local fits
              if pass == 1 then fits = here == id and (maxStack - SlotCount(bag, slot)) > 0
              else fits = not here end
              if fits and SlotRank(id, SlotKey(tab, slot)) == rank then
                if pass == 1 then return bag, slot, maxStack - SlotCount(bag, slot) end
                return bag, slot
              end
            end
          end
        end
      end
    end
  end
end

-- One rearranging move inside the bank: something in a worse spot than it could be moves to
-- a better one (its pin, its area, or out of an area it doesn't belong in). Only ever moves
-- an item to a strictly better slot, so it always finishes.
-- Returns true if it moved, "wait" if items are still locked.
function RearrangeStep(force)
  local l = Layout()
  if not (l.on and (l.rearrange or force)) then return end
  run.layoutTries = run.layoutTries or {}
  local free = DepositBankIDs()
  for _, bag in ipairs(AllBankIDs()) do
    local tab = TabOf(bag)
    for slot = 1, (GetNumSlots(bag) or 0) do
      local id = GetItemIDAt(bag, slot)
      local key = tab and SlotKey(tab, slot)
      if id and key and (run.layoutTries[key] or 0) < 3 then
        local rank = SlotRank(id, key)
        -- only mats and items with a home get pulled in; anything sitting in a painted
        -- area it doesn't belong to gets moved out
        if rank < RANK_PIN and (rank == RANK_WRONG or (rank < RANK_LISTED and HasHome(id))) then
          local dBag, dSlot, room = LayoutDest(id, free, { normal = true, special = true }, bag, slot, rank + 1)
          if dBag then
            if IsLocked(bag, slot) then return "wait" end
            run.layoutTries[key] = (run.layoutTries[key] or 0) + 1
            MoveItem(bag, slot, dBag, dSlot, room)
            return true
          end
        end
      end
    end
  end
end

-- What's in each bank slot (for the painter's icons, also away from the bank)
function SnapshotBankSlots()
  if not bankOpen then return end
  cdb.bankSlots = {}
  for tab, bag in ipairs(AllBankIDs()) do
    local n = GetNumSlots(bag) or 0
    local t = { n = n }
    for slot = 1, n do t[slot] = GetItemIDAt(bag, slot) end
    cdb.bankSlots[tab] = t
  end
end

-- Columns the painter shows for a bank bag (you can change it to match your bank window)
function LayoutColumns(tab)
  local l = Layout()
  if l.cols[tab] then return l.cols[tab] end
  local n = (db.bankSizes and db.bankSizes[tab]) or 0
  if n >= 98 then return 14 elseif n >= 48 then return 12 elseif n >= 28 then return 7 end
  return 4
end

-- Copy another character's layout (areas, pins and settings) onto this character
function CopyLayout(fromKey)
  local src = db.charSettings and db.charSettings[fromKey] and db.charSettings[fromKey].layout
  if not src then return false end
  MySettings().layout = CopyDeep(src)
  Print(("Copied %s's bank layout."):format((fromKey:gsub("%-[^%-]*$", ""))))
  return true
end

function OtherCharsWithLayout()
  local list, me = {}, CharKey()
  for key, s in pairs(db.charSettings or {}) do
    if key ~= me and type(s) == "table" and type(s.layout) == "table"
      and (next(s.layout.slots or {}) or next(s.layout.pins or {})) then
      list[#list + 1] = { key = key, name = (key:gsub("%-[^%-]*$", "")) }
    end
  end
  table.sort(list, function(a, b) return a.name < b.name end)
  return list
end

-- Tidy the bank now: only the rearranging part of a sort
function TidyBank(manual)
  if not bankOpen then
    if manual then Print("Open your bank first.") end
    return
  end
  if not LayoutOn() then
    if manual then Print("Turn your bank layout on first (/tk layout).") end
    return
  end
  if run then return end
  Swap(manual, false, false, { layoutOnly = true })
end

ns.stamps = ns.stamps or {}
ns.stamps["Core/Layout.lua"] = "3.0.10"
