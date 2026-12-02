-- Tradekeeper by generalwrex. Created 2026-11-27.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: UI/Ledger.lua
-- The Keeper's Ledger window: stock targets, and your mats across characters.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

local ledger
local W, PAD = 420, 20
local LW = W - PAD * 2
local STOCK_ROWS = 7
local LIST_ROW_H = 18

local function ItemIcon(id)
  return (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id))
    or (GetItemIcon and GetItemIcon(id)) or "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function ItemTooltip(owner, id, extra)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:SetItemByID(id)
  if extra then extra(GameTooltip) end
  GameTooltip:Show()
end

local function StripeRow(parent, w, h)
  local row = CreateFrame("Button", nil, parent)
  row:SetSize(w, h)
  local stripe = row:CreateTexture(nil, "BACKGROUND")
  stripe:SetAllPoints()
  themed.stripes[stripe] = true
  local hl = row:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, 0.08)
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(h - 2, h - 2)
  row.icon:SetPoint("LEFT", 2, 0)
  row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
  row.name:SetJustifyH("LEFT")
  row.value = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  row.value:SetJustifyH("RIGHT")
  return row
end

function RefreshLedger()
  if not (ledger and ledger:IsShown()) then return end
  -- Stock targets
  local ids = {}
  for id in pairs(cdb.stock) do ids[#ids + 1] = id end
  table.sort(ids, function(a, b) return ItemName(a) < ItemName(b) end)
  for i, row in ipairs(ledger.stockRows) do
    local id = ids[i]
    row.id = id
    row:SetShown(id ~= nil)
    if id then
      row.icon:SetTexture(ItemIcon(id))
      row.name:SetText(ItemName(id))
      local have, target = CountInBags(id), cdb.stock[id]
      local color = have == target and "|cff40ff40" or (have < target and "|cffff8040" or "|cffffff00")
      row.value:SetText(color .. have .. "|r / " .. target)
    end
  end
  ledger.stockMore:SetText(#ids > STOCK_ROWS and ("+" .. (#ids - STOCK_ROWS) .. " more (/tk keep)") or
    (#ids == 0 and "|cff999999Drop an item on the box to keep a set amount in your bags.|r" or ""))

  -- Across characters
  local filter = (ledger.search:GetText() or ""):lower()
  local totals = LedgerTotals()
  local list = {}
  for id, n in pairs(totals) do
    local name = ItemName(id)
    local score = filter == "" and 0 or FuzzyScore(name, filter)
    if score then list[#list + 1] = { id = id, name = name, n = n, score = score } end
  end
  table.sort(list, function(a, b)
    if a.score ~= b.score then return a.score < b.score end
    return a.name < b.name
  end)
  local content = ledger.listContent
  ledger.listRows = rawget(ledger, "listRows") or {}
  for i, e in ipairs(list) do
    local row = ledger.listRows[i]
    if not row then
      row = StripeRow(content, LW - 24, LIST_ROW_H)
      row:SetPoint("TOPLEFT", 0, -(i - 1) * LIST_ROW_H)
      row.value:SetPoint("RIGHT", -6, 0)
      -- Long names stop (with "...") before the count instead of running into it
      row.name:SetPoint("RIGHT", row.value, "LEFT", -8, 0)
      row.name:SetWordWrap(false)
      row:SetScript("OnEnter", function(self)
        ItemTooltip(self, self.id, function(t)
          t:AddLine("Right-click: " .. (IsMarkedForSale(self.id) and "unmark" or "mark to sell"), 0.6, 0.6, 0.6)
        end)
      end)
      row:SetScript("OnLeave", GameTooltip_Hide)
      row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      row:SetScript("OnClick", function(self, mouse)
        if mouse == "RightButton" and self.id then
          Safely("safe to sell", ToggleForSale, self.id)
          if self:IsMouseOver() and self:GetScript("OnEnter") then self:GetScript("OnEnter")(self) end
        end
      end)
      ledger.listRows[i] = row
    end
    row.id = e.id
    row.icon:SetTexture(ItemIcon(e.id))
    local mark = MarkOf(e.id)
    row.name:SetText(e.name .. (mark == "sell" and "  |cffffd100(to sell)|r" or mark == "destroy" and "  |cffff5555(to destroy)|r" or ""))
    local mine = 0
    local c = db.chars[CharKey()]
    if c then mine = ((c.bags or {})[e.id] or 0) + ((c.bank or {})[e.id] or 0) end
    row.value:SetText((mine > 0 and ("|cffffffff" .. mine .. "|r here, ") or "") .. e.n .. " total")
    row:Show()
  end
  for i = #list + 1, #ledger.listRows do ledger.listRows[i]:Hide() end
  content:SetHeight(math.max(1, #list * LIST_ROW_H))
  local chars = 0
  for _ in pairs(db.chars or {}) do chars = chars + 1 end
  ledger.listNote:SetText(#list .. " items across " .. chars .. " characters. Log in each one (and open its bank) to add it.")
end
ns.RefreshLedger = RefreshLedger

-- Only crafting mats can get a stock target: anything a recipe of yours uses
function CanStock(id)
  if not id then return false end
  if db.blacklist[id] then return false, "it's on your blacklist" end
  if IsMat(id) or VENDOR_REAGENTS[id] then return true end
  local _, _, any = MatUse(id)
  if any then return true end
  if not AnyScanned() then return false, "open your profession windows once so I know your recipes" end
  return false, "none of your recipes use it"
end

function AddStock(id, amount)
  if not id then return end
  local ok, why = CanStock(id)
  if not ok then
    Print(ItemName(id) .. " can't be a stock target: " .. why .. ".")
    return
  end
  cdb.stock[id] = math.max(1, amount or cdb.stock[id] or 20)
  Print(ItemName(id) .. ": keeping " .. cdb.stock[id] .. " in your bags.")
  RefreshLedger()
end
ns.AddStock = AddStock

local function BuildLedger()
  local ok, w = pcall(CreateFrame, "Frame", "TradekeeperLedger", UIParent, "PortraitFrameTemplate")
  if not (ok and w) then
    w = CreateFrame("Frame", "TradekeeperLedger", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    if w.SetBackdrop then
      w:SetBackdrop({ edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 } })
    end
    local close = CreateFrame("Button", nil, w, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
  end
  if w.SetTitle then w:SetTitle("Keeper's Ledger") end
  if w.SetPortraitToAsset then w:SetPortraitToAsset(ICON)
  elseif w.SetPortraitTextureRaw then w:SetPortraitTextureRaw(ICON) end
  w:SetSize(W, 560)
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
  themed.roots[w] = true

  -- Stock targets
  local y = -66
  local stockHeader = SectionHeader(w, "Stock Targets")
  stockHeader:SetWidth(LW)
  stockHeader:SetPoint("TOPLEFT", PAD, y)
  y = y - 28
  local drop = SmallButton(w, "Drop a mat", 104, function()
    local kind, id = GetCursorInfo()
    if kind == "item" and id then ClearCursor(); AddStock(id, 20) end
  end, function(t)
    t:AddLine("Add a stock target")
    t:AddLine("Drop a crafting mat here (starts at 20). Each bank visit tops your bags up to the target and banks the extra.", 1, 1, 1, true)
  end)
  drop:SetPoint("TOPLEFT", PAD, y)
  drop:SetScript("OnReceiveDrag", function()
    Safely("stock drop", function()
      local kind, id = GetCursorInfo()
      if kind == "item" and id then ClearCursor(); AddStock(id, 20) end
    end)
  end)
  -- Or type a name: fuzzy matches from your mats and recipes
  local find = CreateFrame("EditBox", nil, w, "InputBoxTemplate")
  find:SetSize(140, 20)
  find:SetPoint("LEFT", drop, "RIGHT", 12, 0)
  find:SetAutoFocus(false)
  local findHint = find:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  findHint:SetPoint("LEFT", 4, 0)
  findHint:SetText("or type a mat...")
  local pick = CreateFrame("Frame", nil, w, BackdropTemplateMixin and "BackdropTemplate" or nil)
  pick:SetPoint("TOPLEFT", find, "BOTTOMLEFT", -6, -2)
  pick:SetSize(260, 4)
  pick:SetFrameStrata("FULLSCREEN_DIALOG")
  if pick.SetBackdrop then
    pick:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    pick:SetBackdropColor(0.05, 0.05, 0.06, 0.97)
    pick:SetBackdropBorderColor(1, 0.82, 0, 1)
  end
  pick:Hide()
  pick.rows = {}
  local PICK_ROWS = 8
  for i = 1, PICK_ROWS do
    local row = StripeRow(pick, 252, 18)
    row:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 18)
    row:SetScript("OnClick", function(self)
      if self.id then AddStock(self.id, 20) end
      find:SetText("")
      find:ClearFocus()
      pick:Hide()
    end)
    row:SetScript("OnEnter", function(self) if self.id then ItemTooltip(self, self.id) end end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    pick.rows[i] = row
  end
  local function Candidates()
    local ids = {}
    for id in pairs(LedgerTotals()) do ids[id] = true end
    for _, d in pairs(cdb.prof or {}) do
      for id in pairs(d.all or {}) do if not NOT_MATS[id] then ids[id] = true end end
    end
    -- mats your other characters' professions use, too (shared recipe lists)
    for line, c in pairs(db.profCache or {}) do
      if KnowsProfession(line) then
        for id in pairs(c.all or {}) do if not NOT_MATS[id] then ids[id] = true end end
      end
    end
    return ids
  end
  local function UpdatePick()
    local q = (find:GetText() or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    findHint:SetShown(q == "")
    if q == "" then pick:Hide() return end
    local found = {}
    for id in pairs(Candidates()) do
      local name = ItemName(id)
      if name and not name:find("^item:") then
        local score = FuzzyScore(name, q)
        if score then found[#found + 1] = { id = id, name = name, score = score } end
      end
    end
    table.sort(found, function(a, b)
      if a.score ~= b.score then return a.score < b.score end
      return a.name < b.name
    end)
    for i, row in ipairs(pick.rows) do
      local e = found[i]
      row.id = e and e.id
      row:SetShown(e ~= nil)
      if e then
        row.icon:SetTexture(ItemIcon(e.id))
        row.name:SetText(e.name .. (cdb.stock[e.id] and "  |cff999999(already a target)|r" or ""))
      end
    end
    local n = math.min(#found, PICK_ROWS)
    if n == 0 then pick:Hide() return end
    pick:SetHeight(8 + n * 18)
    pick:Show()
  end
  find:SetScript("OnTextChanged", function() Safely("ledger find", UpdatePick) end)
  find:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus(); pick:Hide() end)
  find:SetScript("OnEnterPressed", function(self)
    local first = pick:IsShown() and pick.rows[1].id
    if first then AddStock(first, 20) end
    self:SetText("")
    self:ClearFocus()
    pick:Hide()
  end)
  find:SetScript("OnEditFocusLost", function()
    C_Timer.After(0.25, function() if not find:HasFocus() then pick:Hide() end end)
  end)
  find:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("Add a stock target by name")
    GameTooltip:AddLine("Type part of a mat's name, then click it (or press Enter for the top one). Starts at 20.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  find:SetScript("OnLeave", GameTooltip_Hide)
  w.find = find

  local restock = SmallButton(w, "Restock now", 104, function()
    if gbankOpen and not bankOpen then return GuildSwap({ stockOnly = true }) end
    Swap(true, false, false, { stockOnly = true })
  end, function(t)
    t:AddLine("Restock now")
    t:AddLine("Top your bags up to your targets from the bank (and bank the extra). This only touches stock targets. They also top up when the bank opens. At the guild bank it takes from the tab you have open.", 1, 1, 1, true)
  end)
  restock:SetPoint("TOPRIGHT", w, "TOPRIGHT", -PAD, y)
  y = y - 28
  w.stockRows = {}
  for i = 1, STOCK_ROWS do
    local row = StripeRow(w, LW, 20)
    row:SetPoint("TOPLEFT", PAD, y - (i - 1) * 20)
    local del = SmallButton(row, "x", 20, function()
      if row.id then cdb.stock[row.id] = nil; RefreshLedger() end
    end, nil, 16)
    del:SetPoint("RIGHT", -2, 0)
    local plus = SmallButton(row, "+", 20, nil, nil, 16)
    plus:SetPoint("RIGHT", del, "LEFT", -6, 0)
    HoldRepeat(plus, function() if row.id then cdb.stock[row.id] = math.min(9999, cdb.stock[row.id] + 1); RefreshLedger() end end)
    local minus = SmallButton(row, "-", 20, nil, nil, 16)
    minus:SetPoint("RIGHT", plus, "LEFT", -2, 0)
    HoldRepeat(minus, function() if row.id then cdb.stock[row.id] = math.max(1, cdb.stock[row.id] - 1); RefreshLedger() end end)
    row.value:SetPoint("RIGHT", minus, "LEFT", -8, 0)
    row.name:SetPoint("RIGHT", row.value, "LEFT", -8, 0)
    row.name:SetWordWrap(false)
    row:SetScript("OnEnter", function(self)
      if self.id then ItemTooltip(self, self.id, function(t)
        t:AddLine(" ")
        t:AddLine("Keep " .. cdb.stock[self.id] .. " in your bags. Hold - or + to change it faster.", 0.25, 1, 0.25, true)
      end) end
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    w.stockRows[i] = row
  end
  y = y - STOCK_ROWS * 20 - 4
  local more = w:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  more:SetPoint("TOPLEFT", PAD, y)
  more:SetWidth(LW)
  more:SetJustifyH("LEFT")
  w.stockMore = more
  y = y - 22

  -- Across characters
  local charHeader = SectionHeader(w, "Across Your Characters")
  charHeader:SetWidth(LW)
  charHeader:SetPoint("TOPLEFT", PAD, y)
  y = y - 28
  local search = CreateFrame("EditBox", nil, w, "InputBoxTemplate")
  search:SetSize(160, 20)
  search:SetPoint("TOPLEFT", PAD + 6, y)
  search:SetAutoFocus(false)
  search:SetScript("OnTextChanged", function() Safely("ledger search", RefreshLedger) end)
  search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  local hint = search:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  hint:SetPoint("LEFT", 4, 0)
  hint:SetText("Search...")
  search:HookScript("OnTextChanged", function(self) hint:SetShown((self:GetText() or "") == "") end)
  w.search = search
  local function DropSale()
    local kind, id = GetCursorInfo()
    if kind == "item" and id then ClearCursor(); ToggleForSale(id) return end
    ToggleMarks()
  end
  local sale = SmallButton(w, "Marked items", 150, DropSale, function(t)
    t:AddLine("Marked items")
    t:AddLine("Your lists of things to sell and to destroy. At a vendor Tradekeeper offers to sell and destroy them (only when you click).", 1, 1, 1, true)
    t:AddLine("Drop an item here to mark it to sell, right-click it in the list below, or hover it and press your Tradekeeper key (Key Bindings > AddOns).", 0.6, 0.6, 0.6, true)
  end)
  w.saleButton = sale
  sale:SetPoint("TOPRIGHT", w, "TOPRIGHT", -PAD, y + 1)
  sale:SetScript("OnReceiveDrag", function() Safely("safe to sell", DropSale) end)
  y = y - 26
  local scroll = CreateFrame("ScrollFrame", nil, w, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", PAD, y)
  scroll:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -PAD - 22, 40)
  local content = CreateFrame("Frame", nil, scroll)
  content:SetSize(LW - 24, 1)
  scroll:SetScrollChild(content)
  w.listContent = content
  local note = w:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  note:SetPoint("BOTTOMLEFT", PAD, 16)
  note:SetWidth(LW)
  note:SetJustifyH("LEFT")
  w.listNote = note

  w:SetScript("OnShow", function()
    Safely("ledger", function()
      SnapshotChar()
      ApplyTheme()
      RefreshLedger()
    end)
  end)
  tinsert(UISpecialFrames, "TradekeeperLedger")
  ledger = w
end

function ToggleLedger()
  if not NeedModule("Ledger") then return end
  if not ledger then BuildLedger() end
  ledger:SetShown(not ledger:IsShown())
end
ns.ToggleLedger = ToggleLedger

-- Alt + right-click an item in your bags (or bank): a small Tradekeeper menu
local function ItemMenu(id)
  local name = ItemName(id)
  if MenuUtil and MenuUtil.CreateContextMenu then
    MenuUtil.CreateContextMenu(UIParent, function(_, root)
      root:CreateTitle(name)
      local mark = MarkOf(id)
      if ModuleOn("Marks") then
        root:CreateButton(mark == "sell" and "Unmark (to sell)" or "Mark to sell", function() Safely("marks", ToggleForSale, id) end)
        root:CreateButton(mark == "destroy" and "Unmark (to destroy)" or "Mark to destroy", function() Safely("marks", ToggleDestroy, id) end)
      end
      if cdb.stock[id] then
        root:CreateButton("Remove stock target (" .. cdb.stock[id] .. ")", function() Safely("stock target", function()
          cdb.stock[id] = nil
          Print(name .. ": stock target removed.")
          RefreshLedger()
        end) end)
      elseif CanStock(id) then
        root:CreateButton("Keep 20 in bags (stock target)", function() Safely("stock target", AddStock, id, 20) end)
      end
      -- bank layout: put it on an area's list
      local zones = Layout().zones
      if db.bagCategories and BagCategoriesActive and BagCategoriesActive() then
        local left = db.catExclude and db.catExclude[id]
        root:CreateButton(left and "Back in BetterBags categories" or "Leave out of BetterBags categories", function() Safely("bag categories", function()
          db.catExclude = db.catExclude or {}
          db.catExclude[id] = (not left) or nil
          Print(name .. (left and " is back in Tradekeeper's BetterBags categories." or " is left out of Tradekeeper's BetterBags categories."))
          RefreshBagCategories()
        end) end)
      end
      if #zones > 0 and ModuleOn("Layout") then
        local sub = root:CreateButton("Bank area")
        local keepOut = root:CreateButton("Keep out of area")
        for _, z in ipairs(zones) do
          local out = z.exclude and z.exclude[id]
          keepOut:CreateButton((out and "Allow in " or "Keep out of ") .. ZoneLabel(z), function() Safely("bank area", function()
            z.exclude = z.exclude or {}
            z.exclude[id] = (not out) or nil
            if not out and z.items then z.items[id] = nil end
            Print(name .. (out and " can go to " or " stays out of ") .. ZoneLabel(z) .. ".")
            if ns.RefreshLayout then ns.RefreshLayout() end
          end) end)
        end
        for _, z in ipairs(zones) do
          local listed = z.items[id]
          sub:CreateButton((listed and "Take off " or "Add to ") .. ZoneLabel(z), function() Safely("bank area", function()
            z.items[id] = (not listed) or nil
            Print(name .. (listed and " taken off " or " now goes to ") .. ZoneLabel(z) .. ".")
            if ns.RefreshLayout then ns.RefreshLayout() end
          end) end)
        end
      end
    end)
  else
    ToggleForSale(id)
  end
end

-- Key binding (Key Bindings > AddOns > Tradekeeper): hover any item, press the key.
-- Works with any bag addon, since it only reads the tooltip.
_G.BINDING_HEADER_TRADEKEEPER = "Tradekeeper"
_G.BINDING_NAME_TRADEKEEPER_MARKSALE = "Mark hovered item to sell"
_G.BINDING_NAME_TRADEKEEPER_MARKDESTROY = "Mark hovered item to destroy"
_G.BINDING_NAME_TRADEKEEPER_MARKS = "Open Marked Items"
_G.BINDING_NAME_TRADEKEEPER_ITEMMENU = "Tradekeeper menu for hovered item"
_G.TradekeeperMarkHovered = function()
  Safely("marks", function()
    local id = HoveredItem()
    if id then ToggleForSale(id) else Print("Hover an item first.") end
  end)
end
_G.TradekeeperMarkHoveredDestroy = function()
  Safely("marks", function()
    local id = HoveredItem()
    if id then ToggleDestroy(id) else Print("Hover an item first.") end
  end)
end
_G.TradekeeperToggleMarks = function() Safely("marks", ToggleMarks) end
_G.TradekeeperMenuHovered = function()
  Safely("item menu", function()
    local id = HoveredItem()
    if id then ItemMenu(id) else Print("Hover an item first.") end
  end)
end

-- Ctrl + Alt + right-click in the default bags (Alt + right-click alone is
-- often taken by other addons)
if type(HandleModifiedItemClick) == "function" then
  hooksecurefunc("HandleModifiedItemClick", function(link)
    if not (db and db.bagClickMenu and IsAltKeyDown() and IsControlKeyDown() and not IsShiftKeyDown()) then return end
    if GetMouseButtonClicked and GetMouseButtonClicked() ~= "RightButton" then return end
    local id = LinkID(link)
    if id then Safely("item menu", ItemMenu, id) end
  end)
end

-- Marking mode: click items in your bags to mark them (to sell or to destroy). Bag addons
-- pick items up the same way the game's bags do, so this works with them too:
-- whatever you pick up gets marked and goes straight back.
sellMode = false
markMode = nil -- "sell" | "destroy" while marking
local banner
local function Banner()
  if banner then return banner end
  local b = CreateFrame("Button", "TradekeeperSellMode", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  b:SetSize(360, 34)
  b:SetPoint("TOP", 0, -120)
  b:SetFrameStrata("FULLSCREEN_DIALOG")
  if b.SetBackdrop then
    b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    b:SetBackdropColor(0.05, 0.05, 0.06, 0.95)
    b:SetBackdropBorderColor(1, 0.82, 0, 1)
  end
  local text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  text:SetPoint("CENTER")
  b.text = text
  local sub = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  sub:SetPoint("TOP", b, "BOTTOM", 0, -2)
  sub:SetText("Click here or press Escape when you're done")
  b:SetScript("OnClick", function() SetMarkMode(nil) end)
  b:EnableKeyboard(true)
  b:SetPropagateKeyboardInput(true)
  b:SetScript("OnKeyDown", function(self, key)
    if key == "ESCAPE" then
      self:SetPropagateKeyboardInput(false)
      SetMarkMode(nil)
      C_Timer.After(0, function() self:SetPropagateKeyboardInput(true) end)
    end
  end)
  b:Hide()
  banner = b
  return b
end

-- kind: "sell", "destroy" or nil (stop)
function SetMarkMode(kind)
  if kind and InCombatLockdown() then return Print("Not in combat.") end
  markMode = kind
  sellMode = kind ~= nil
  local b = Banner()
  if kind then
    b.text:SetText(IconTag(16) .. " Click items in your bags to mark them " .. MARK_KINDS[kind].color .. MARK_KINDS[kind].label .. "|r")
  end
  b:SetShown(sellMode)
  if ns.RefreshMarks then Safely("marks", ns.RefreshMarks) end
end
function SetSellMode(on) SetMarkMode(on and "sell" or nil) end

local function OnPickup(bag, slot)
  if not sellMode then return end
  local id = GetItemIDAt(bag, slot)
  if CursorHasItem() then ClearCursor() end
  if id then Safely("marks", ToggleMark, id, markMode or "sell") end
end
if C_Container and C_Container.PickupContainerItem then
  hooksecurefunc(C_Container, "PickupContainerItem", OnPickup)
elseif type(PickupContainerItem) == "function" then
  hooksecurefunc("PickupContainerItem", OnPickup)
end

-- Show it in tooltips while marking
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
    if sellMode and tooltip == GameTooltip and data and data.id then
      local kind = markMode or "sell"
      tooltip:AddLine("Click to " .. (MarkOf(data.id) == kind and "unmark" or ("mark " .. MARK_KINDS[kind].label)), 0.25, 1, 0.25)
    end
  end)
end

_G.BINDING_NAME_TRADEKEEPER_SELLMODE = "Start or stop marking items to sell"
_G.TradekeeperToggleSellMode = function() Safely("sell mode", function() SetSellMode(not sellMode) end) end

ns.stamps = ns.stamps or {}
ns.stamps["UI/Ledger.lua"] = "3.0.11"
