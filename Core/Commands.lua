-- Tradekeeper by generalwrex. Created 2026-11-27.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Core/Commands.lua
-- Chat commands (/tk).

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

------------------------------------------------------------------------
-- Slash commands
------------------------------------------------------------------------
function ParseID(s)
  if not s then return end
  return tonumber(s:match("item:(%d+)")) or tonumber(s:match("^%s*(%d+)"))
end

function List()
  local skill = GetProfSkill(ENCHANTING_LINE) or 0
  bestRod = FindBestRod(bankOpen)
  Print("Mats you have and where they go:")
  local seen = {}
  local lists = { BagIDs() }
  if bankOpen then lists[2] = BankIDs() end
  for _, list in ipairs(lists) do
    for _, bag in ipairs(list) do
      for slot = 1, (GetNumSlots(bag) or 0) do
        local id = GetItemIDAt(bag, slot)
        if id and not seen[id] and IsMat(id) then
          seen[id] = true
          local dest, why = Decide(id, skill)
          print(string.format("  %s -> %s (%s)", ItemName(id), dest or "left alone", why or "?"))
        end
      end
    end
  end
  if not next(seen) then print("  none") end
end

-- The everyday ones. Everything else is in the menu; /tk help all lists the rest.
HELP = {
  "|cffffd100/tk|r  swap mats (at the bank), or open the menu",
  "|cffffd100/tk all|r  bank every mat  -  |cffffd100/tk restore|r  take them back out",
  "|cffffd100/tk why|r <item>  where an item goes and why",
  "|cffffd100/tk ledger|r  stock targets and your mats across characters",
  "|cffffd100/tk marks|r  things you marked to sell or destroy",
  "|cffffd100/tk layout|r  paint where things go in your bank and bags",
  "|cffffd100/tk tour|r  a quick tour  -  |cffffd100/tk setup|r  Simple or Advanced",
  "|cffffd100/tk about|r  -  |cffffd100/tk bug|r  report a problem",
}

HELP_ALL = {
  "|cffffd100Bank|r  /tk, /tk all, /tk restore, /tk list",
  "|cffffd100Ledger|r  /tk ledger, /tk keep <item> <amount> (0 removes)",
  "|cffffd100Marks|r  /tk marks (the lists), /tk sell [item], /tk destroy [item] (no item = click-to-mark mode)",
  "|cffffd100Items|r  /tk why, bags, bank, clear <item>, /tk blacklist [add/remove <item>]",
  "|cffffd100Layout|r  /tk layout (paint areas, pins), /tk paint (paint right on your bag windows), /tk tidy (put your bags, and the bank when open, in order now)",
  "|cffffd100Setup|r  /tk options, /tk theme classic/modern, /tk free <n>, /tk bankbag <n>",
  "|cffffd100Recipes|r  /tk open, /tk scan (with a profession window open), /tk mats <n>, /tk range <item> <min> <max>, /tk resetrange <item>",
  "|cffffd100Help|r  /tk tour, /tk setup, /tk about, /tk bug, /tk where",
  "<item> = a shift-clicked link or an item ID",
}

_G.SLASH_TRADEKEEPER1 = "/tk"
_G.SLASH_TRADEKEEPER2 = "/tradekeeper"
SlashCmdList.TRADEKEEPER = function(msg)
  msg = msg or ""
  local cmd, rest = msg:match("^%s*(%S*)%s*(.-)%s*$")
  cmd = (cmd or ""):lower()
  if cmd == "" then
    -- at the bank: swap. Anywhere else: the menu.
    if bankOpen then Swap(true)
    else ToggleMenuInWorld() end
  elseif cmd == "mats" then
    GetMats(tonumber(rest) or 1)
  elseif cmd == "ledger" then
    ToggleLedger()
  elseif (cmd == "sell" or cmd == "destroy") and not NeedModule("Marks") then
    return
  elseif (cmd == "sell" or cmd == "destroy") and rest:match("^%s*$") and not HoveredItem() then
    SetMarkMode(markMode ~= cmd and cmd or nil)
  elseif cmd == "sell" or cmd == "destroy" then
    local id = ParseID(rest) or HoveredItem()
    if not id then return Print("Usage: /tk " .. cmd .. " <item>, or hover an item and use the key you set (Key Bindings > AddOns > Tradekeeper).") end
    ToggleMark(id, cmd)
  elseif cmd == "marks" or cmd == "marked" then
    ToggleMarks()
  elseif cmd == "keep" then
    local id = ParseID(rest)
    if not id then return Print("Usage: /tk keep <item> <amount>  (0 removes it)") end
    local n
    if rest:find("item:") then
      n = tonumber(rest:match("|r%s*(%d+)%s*$") or rest:match("%]%s*(%d+)%s*$"))
    else
      n = tonumber(select(2, rest:match("^%s*(%d+)%s+(%d+)")))
    end
    if n == 0 then
      cdb.stock[id] = nil
      Print(ItemName(id) .. ": stock target removed.")
      if ns.RefreshLedger then ns.RefreshLedger() end
    else
      AddStock(id, n or 20)
    end
  elseif cmd == "layout" then
    ToggleLayout()
  elseif cmd == "paint" then
    ToggleBagPaint()
  elseif cmd == "tidy" and not NeedModule("Layout") then
    return
  elseif cmd == "tidy" then
    TidyBank(true)
  elseif cmd == "setup" then
    ShowSetup()
  elseif cmd == "tour" then
    StartTour()
  elseif cmd == "tabinfo" then
    ProfTabInfo()
  elseif cmd == "paintinfo" then
    BagPaintInfo()
  elseif cmd == "about" then
    ToggleAbout()
    print(IconTag(14) .. " Tradekeeper " .. VERSION .. " by " .. AUTHOR)
    -- Which version of each file actually loaded (spots stale copies)
    local names = {}
    for path in pairs(ns.stamps or {}) do names[#names + 1] = path end
    table.sort(names)
    local parts = {}
    for _, path in ipairs(names) do parts[#parts + 1] = path .. "=" .. ns.stamps[path] end
    print("Files loaded (" .. #names .. "/43): " .. table.concat(parts, ", "))
  elseif cmd == "open" then
    OpenProfession()
  elseif cmd == "theme" then
    local t = (rest or ""):lower()
    if t ~= "classic" and t ~= "modern" then
      return Print("Theme is " .. (db.theme or "classic") .. ". Usage: /tk theme classic|modern")
    end
    db.theme = t
    ApplyTheme()
    Print("Theme: " .. t .. ".")
  elseif cmd == "bug" then
    ShowBugReport()
  elseif cmd == "where" then
    local function pos(f) if not f or not f.GetLeft then return "missing" end
      return string.format("L%s B%s T%s shown=%s", tostring(f:GetLeft() and math.floor(f:GetLeft())),
        tostring(f:GetBottom() and math.floor(f:GetBottom())), tostring(f:GetTop() and math.floor(f:GetTop())), tostring((f:IsVisible()))) end
    Print("BankFrame " .. pos(BankFrame) .. " | money " .. pos(BankFrameMoneyFrame) .. " | button " .. pos(TradekeeperButton)
      .. " | screen h " .. math.floor(UIParent:GetHeight()))
  elseif cmd == "all" then
    Swap(true, true)
  elseif cmd == "restore" then
    Swap(true, false, true)
  elseif cmd == "options" or cmd == "config" then
    OpenOptions()
  elseif cmd == "list" then
    List()
  elseif cmd == "bankbag" or cmd == "bb" then
    local n = tonumber(rest)
    if not n then
      local t = {}
      for i in pairs(db.bankBags) do t[#t + 1] = i end
      table.sort(t)
      return Print("Depositing into bank bags: " .. (#t > 0 and table.concat(t, ", ") or "any") .. ". Usage: /tk bankbag <n>")
    end
    db.bankBags[n] = not db.bankBags[n] or nil
    Print("Bank bag " .. n .. (db.bankBags[n] and " will be used for mats." or " removed."))
  elseif cmd == "free" then
    local n = tonumber(rest)
    if not n then return Print("Keeping " .. db.keepFree .. " normal bag slots free. Usage: /tk free <n>") end
    db.keepFree = math.max(0, math.min(40, math.floor(n)))
    Print("Will keep " .. db.keepFree .. " normal bag slots free.")
  elseif cmd == "why" then
    local id = ParseID(rest)
    if not id then return Print("Give me an item link or ID.") end
    local classID, subclassID
    if C_Item and C_Item.GetItemInfoInstant then classID, subclassID = select(6, C_Item.GetItemInfoInstant(id)) end
    local skill = GetProfSkill(ENCHANTING_LINE) or 0
    bestRod = FindBestRod(bankOpen)
    if db.blacklist[id] then return Print(ItemName(id) .. " is blacklisted, never moved.") end
    if CAMP_ITEMS[id] then return Print(ItemName(id) .. " is a " .. ProfName(CAMP_ITEMS[id]) .. " camp object, never moved.") end
    if TOOLS[id] and not db.bankTools then return Print(ItemName(id) .. " is a profession tool, left alone (Settings: Bank profession tools).") end
    local dest, why = Decide(id, skill)
    local usable, old, any, made = MatUse(id)
    local users = {}
    for line, d in pairs(cdb.prof or {}) do if d.all[id] then users[#users + 1] = ProfName(line) end end
    Print(string.format("%s (id %d, class %s/%s): mat=%s, used by %s, made by you=%s -> %s (%s)",
      ItemName(id), id, tostring(classID), tostring(subclassID), tostring(IsMat(id)),
      #users > 0 and table.concat(users, ", ") or "none of your recipes", tostring(made or false),
      IsMat(id) and (dest or "left alone") or "not touched", IsMat(id) and (why or "?") or "not a mat"))
  elseif cmd == "scan" then
    Scan()
  elseif cmd == "bags" or cmd == "bank" then
    local id = ParseID(rest)
    if not id then return Print("Give me an item link or ID.") end
    db.overrides[id] = cmd
    db.blacklist[id] = nil
    Print(ItemName(id) .. ": always goes to your " .. cmd .. ".")
  elseif cmd == "ignore" or cmd == "blacklist" or cmd == "bl" then
    local sub, arg = rest:match("^(%S*)%s*(.-)$")
    sub = (sub or ""):lower()
    if cmd ~= "ignore" and (sub == "" or sub == "list") then
      Print("Blacklist (never moved):")
      local any
      for id in pairs(db.blacklist) do any = true; print("  " .. ItemName(id) .. " (" .. id .. ")") end
      if not any then print("  empty") end
      return
    end
    local remove = sub == "remove" or sub == "del"
    local id = ParseID(cmd == "ignore" and rest or ((sub == "add" or remove) and arg or rest))
    if not id then return Print("Usage: /tk blacklist add|remove <item>") end
    if remove then
      db.blacklist[id] = nil
      Print(ItemName(id) .. " removed from the blacklist.")
    else
      db.blacklist[id] = true
      db.overrides[id] = nil
      Print(ItemName(id) .. " blacklisted, it'll never be moved.")
    end
    if ns.RefreshBlacklist then ns.RefreshBlacklist() end
  elseif cmd == "clear" then
    local id = ParseID(rest)
    if not id then return Print("Give me an item link or ID.") end
    db.overrides[id] = nil
    Print(ItemName(id) .. ": bags/bank rule removed (blacklist is separate).")
  elseif cmd == "range" then
    local id = ParseID(rest)
    local mn, mx = rest:match("(%d+)%s+(%d+)%s*$")
    mn, mx = tonumber(mn), tonumber(mx)
    if not id or not mn or not mx or mn >= mx then
      return Print("Usage: /tk range <item> <min> <max>")
    end
    db.ranges[id] = { mn, mx }
    Print(string.format("%s: usable from %d, outgrown at %d.", ItemName(id), mn, mx))
  elseif cmd == "resetrange" then
    local id = ParseID(rest)
    if not id then return Print("Give me an item link or ID.") end
    db.ranges[id] = nil
    local r = MATS[id]
    Print(ItemName(id) .. ": " .. (r and string.format("back to %d-%d.", r[1], r[2]) or "removed."))
  else
    local all = cmd == "help" and (rest or ""):lower() == "all"
    Print(all and "All commands:" or "Commands (|cffffd100/tk help all|r for the rest):")
    for _, line in ipairs(all and HELP_ALL or HELP) do print("  " .. line) end
  end
end

do
  local rawSlash = SlashCmdList.TRADEKEEPER
  SlashCmdList.TRADEKEEPER = function(msg) Safely("/tk " .. tostring(msg or ""), rawSlash, msg) end
end

ns.stamps = ns.stamps or {}
ns.stamps["Core/Commands.lua"] = "3.0.11"
