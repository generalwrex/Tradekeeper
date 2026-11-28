-- Stockkeeper by generalwrex. Created 2026-11-27.
-- Read the LICENSE file before using any of this code.
-- Stockkeeper: UI/GetMats.lua
-- Get Mats: pulls a recipe's reagents from the bank or guild bank.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

------------------------------------------------------------------------
-- Get Mats: on a profession window, pull a recipe's reagents from the
-- bank and/or guild bank into your bags.
------------------------------------------------------------------------
gbankOpen = false
-- { needs = { [itemID] = left }, moved, ticker, ticks }

function CountInBags(id)
  local n = 0
  for _, bag in ipairs(BagIDs()) do
    for slot = 1, (GetNumSlots(bag) or 0) do
      if GetItemIDAt(bag, slot) == id then n = n + SlotCount(bag, slot) end
    end
  end
  return n
end

function AnyBagLocked()
  for _, bag in ipairs(BagIDs()) do
    for slot = 1, (GetNumSlots(bag) or 0) do
      if GetItemIDAt(bag, slot) and IsLocked(bag, slot) then return true end
    end
  end
end

-- Selected recipe in the profession window
function SelectedRecipeID()
  local form = ProfessionsFrame and ProfessionsFrame.CraftingPage and ProfessionsFrame.CraftingPage.SchematicForm
  if form then
    local info = (form.GetRecipeInfo and Try(form.GetRecipeInfo, form)) or form.currentRecipeInfo
    if info and info.recipeID then return info.recipeID end
    if form.transaction and form.transaction.GetRecipeID then return Try(form.transaction.GetRecipeID, form.transaction) end
  end
end

-- { [itemID] = amount needed for one craft }, basic (required) reagents only
function RecipeReagents(recipeID)
  local T = C_TradeSkillUI
  local out = {}
  local sch = T and T.GetRecipeSchematic and Try(InGlobal, T.GetRecipeSchematic, recipeID, false)
  for _, slot in ipairs(sch and sch.reagentSlotSchematics or {}) do
    local basic = slot.required or slot.reagentType == 1
    local r = slot.reagents and slot.reagents[1]
    if basic and r and r.itemID then out[r.itemID] = (out[r.itemID] or 0) + (slot.quantityRequired or 1) end
  end
  if not next(out) and T and T.GetRecipeNumReagents then
    for i = 1, (Try(T.GetRecipeNumReagents, recipeID) or 0) do
      local _, _, need = Try(T.GetRecipeReagentInfo, recipeID, i)
      local id = LinkID(Try(T.GetRecipeReagentItemLink, recipeID, i))
      if id then out[id] = (out[id] or 0) + (need or 1) end
    end
  end
  return out
end

function BagOpts()
  return { special = db.useReagentBag, normal = db.useNormalBags or not db.useReagentBag, reserve = db.keepFree }
end

-- One move from the bank. Returns true if it moved (or is waiting), false if nothing there.
function FetchFromBank(id, left)
  for _, bag in ipairs(AllBankIDs()) do
    for slot = 1, (GetNumSlots(bag) or 0) do
      if GetItemIDAt(bag, slot) == id then
        if IsLocked(bag, slot) then return "wait" end
        local dBag, dSlot, room = FindDest(id, BagIDs(), BagOpts())
        if not dBag then return "full" end
        local count = SlotCount(bag, slot)
        local amount = math.min(left, count, room or count)
        MoveItem(bag, slot, dBag, dSlot, amount < count and amount or room)
        return "moved", amount
      end
    end
  end
end

function GuildTabs()
  local tabs = {}
  for tab = 1, (Try(GetNumGuildBankTabs) or 0) do
    local _, _, viewable, _, _, remaining = Try(GetGuildBankTabInfo, tab)
    if viewable and (remaining == nil or remaining ~= 0) then tabs[#tabs + 1] = tab end
  end
  return tabs
end

function FetchFromGuild(id, left)
  local open, viewable, _, remaining = CurrentGuildTab()
  local tabs = (open and viewable and remaining ~= 0) and { open } or {}
  for _, tab in ipairs(tabs) do
    for slot = 1, (MAX_GUILDBANK_SLOTS_PER_TAB or 98) do
      if LinkID(Try(GetGuildBankItemLink, tab, slot)) == id then
        local _, count, locked = Try(GetGuildBankItemInfo, tab, slot)
        if locked then return "wait" end
        count = count or 1
        local dBag, dSlot, room = FindDest(id, BagIDs(), BagOpts())
        if not dBag then return "full" end
        local amount = math.min(left, count, room or count)
        if CursorHasItem() then ClearCursor() return "wait" end
        if amount < count then SplitGuildBankItem(tab, slot, amount) else PickupGuildBankItem(tab, slot) end
        PickupItem(dBag, dSlot)
        if CursorHasItem() then ClearCursor() end
        return "moved", amount
      end
    end
  end
end

function StopFetch(reason)
  if not fetch then return end
  if fetch.ticker then fetch.ticker:Cancel() end
  local missing = {}
  for id, left in pairs(fetch.needs) do
    if left > 0 then missing[#missing + 1] = left .. "x " .. ItemName(id) end
  end
  local msg = "Get Mats: took out " .. fetch.moved .. "."
  if #missing > 0 then msg = msg .. " Still missing: " .. table.concat(missing, ", ") .. "." end
  if reason then msg = msg .. " " .. reason end
  Print(msg)
  fetch = nil
end

function FetchStep()
  if not fetch then return end
  fetch.ticks = fetch.ticks + 1
  if fetch.ticks > 600 then return StopFetch("Stopped (took too long).") end
  if not bankOpen and not (gbankOpen and GuildOK()) then return StopFetch("Bank closed.") end
  if AnyBagLocked() then return end
  local full
  for id, left in pairs(fetch.needs) do
    if left > 0 then
      local res, amount
      if bankOpen then res, amount = FetchFromBank(id, left) end
      if not res and gbankOpen and GuildOK() then res, amount = FetchFromGuild(id, left) end
      if res == "wait" then return end
      if res == "moved" then
        fetch.needs[id] = left - amount
        fetch.moved = fetch.moved + amount
        return
      end
      if res == "full" then full = true end
      if not res then fetch.needs[id] = -left end -- none anywhere: remember as missing
    end
  end
  for id, left in pairs(fetch.needs) do if left < 0 then fetch.needs[id] = -left end end
  StopFetch(full and "Your bags are full (check bag space in the Stockkeeper menu)." or nil)
end

function GetMats(times)
  if fetch then return end
  if InCombatLockdown() then return Print("Can't move items in combat.") end
  if not bankOpen and not (gbankOpen and GuildOK()) then
    return Print("Open your bank" .. (GuildOK() and " or guild bank" or "") .. " first.")
  end
  local recipeID = SelectedRecipeID()
  if not recipeID then return Print("Pick a recipe first.") end
  times = math.max(1, tonumber(times) or 1)
  local needs, any = {}, false
  for id, per in pairs(RecipeReagents(recipeID)) do
    local want = per * times - CountInBags(id)
    if want > 0 then needs[id] = want; any = true end
  end
  if not any then return Print("You already have everything for " .. times .. "x.") end
  fetch = { needs = needs, moved = 0, ticks = 0 }
  fetch.ticker = C_Timer.NewTicker(0.15, function()
    if not Safely("get mats", FetchStep) then
      if fetch and fetch.ticker then fetch.ticker:Cancel() end
      fetch = nil
    end
  end)
end
ns.GetMats = GetMats

-- Get Mats may use the guild bank (set per profession, for the open window)
function GuildOK()
  return PS(OpenWindowLine and OpenWindowLine(), "useGuildBank") and true or false
end

function UpdateMatsButton()
  local form = ProfessionsFrame and ProfessionsFrame.CraftingPage and ProfessionsFrame.CraftingPage.SchematicForm
  if not form then return end
  if not matsButton then
    local b = CreateFrame("Button", "StockkeeperGetMats", form, "UIPanelButtonTemplate")
    b:SetSize(90, 22)
    b:SetText("Get Mats")
    b:SetPoint("BOTTOMLEFT", form, "BOTTOMLEFT", 12, 10)
    -- Count box with arrows on each side, like the window's own Create count
    local x = b:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    x:SetPoint("LEFT", b, "RIGHT", 6, 0)
    x:SetText("x")
    local function Arrow(dir)
      local a = CreateFrame("Button", nil, b)
      a:SetSize(24, 24)
      a:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. dir .. "Page-Up")
      a:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. dir .. "Page-Down")
      a:SetDisabledTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. dir .. "Page-Disabled")
      a:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
      return a
    end
    local down = Arrow("Prev")
    down:SetPoint("LEFT", x, "RIGHT", 2, 0)
    local box = CreateFrame("EditBox", nil, b, "InputBoxTemplate")
    box:SetSize(32, 20)
    box:SetPoint("LEFT", down, "RIGHT", 6, 0)
    box:SetAutoFocus(false)
    box:SetNumeric(true)
    box:SetMaxLetters(3)
    box:SetText("1")
    box:SetJustifyH("CENTER")
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    local up = Arrow("Next")
    up:SetPoint("LEFT", box, "RIGHT", 2, 0)
    local function Step(by)
      local n = math.max(1, math.min(999, (tonumber(box:GetText()) or 1) + by))
      box:SetText(tostring(n))
    end
    -- Hold an arrow to keep counting
    HoldRepeat(down, function() Step(-1) end)
    HoldRepeat(up, function() Step(1) end)
    b.up, b.down = up, down
    b.box = box
    b:SetScript("OnClick", function()
      Safely("Get Mats", GetMats, tonumber(box:GetText()) or 1)
    end)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:AddLine("Get Mats")
      GameTooltip:AddLine("Take this recipe's reagents out of your bank" .. (GuildOK() and " or guild bank" or "")
        .. ", enough for the number in the box (minus what you're carrying).", 1, 1, 1, true)
      GameTooltip:AddLine("The bank or guild bank has to be open.", 0.6, 0.6, 0.6, true)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    matsButton = b
    ns.matsButton = b
    Safely("theme controls", SkinControl, b, Palette().square)
  end
  matsButton:SetShown(PS(OpenWindowLine(), "getMatsButton") and true or false)
  matsButton:SetEnabled(bankOpen or (gbankOpen and GuildOK()))
end
ns.UpdateMatsButton = UpdateMatsButton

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
ns.stamps["UI/GetMats.lua"] = "2.9.8"
