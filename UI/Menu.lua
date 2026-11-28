-- Stockkeeper by generalwrex. Created 2026-11-27.
-- Read the LICENSE file before using any of this code.
-- Stockkeeper: UI/Menu.lua
-- The menu beside the bank and the tab that opens it.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

------------------------------------------------------------------------
-- Bank window button
------------------------------------------------------------------------
-- A "Stockkeeper" tab on the bank window opens a quick-access panel.
-- defined with the settings window below

-- Menu sections: { key, label, tooltip }
SECTIONS = {
  { title = "Sorting", toggles = {
    { "auto", "Auto on bank open", "Sort this profession's mats every time you open the bank.", perProf = true },
    { "withdrawUsable", "Take out useful", "Mats your recipes use (not gray) come out to your bags." , perProf = true },
    { "depositAbove", "Bank too-high", "Mats only used by recipes you don't know yet go to the bank." , perProf = true },
    { "depositOutgrown", "Bank outgrown", "Mats only your gray recipes use go to the bank." , perProf = true },
    { "bankFormulas", "Bank recipes", "Formulas, patterns, plans, schematics, recipes and manuals you can't learn yet go to the bank." , perProf = true },
    { "allReagents", "Other reagents", "Also sort reagents that aren't cloth, leather, metal, herbs, meat or enchanting mats (Starwood, parts and such). Never things you make that no recipe uses.", perProf = true },
    { "bankAll", "Always bank all", "Every one of this profession's mats goes to the bank each visit (your best rod stays). Restore puts them back.", perProf = true },
    { "quiet", "Chat summary", "Say in chat what got moved (nothing is said when nothing moved).", invert = true },
  } },
  { title = "Your Bags", toggles = {
    { "useReagentBag", "Reagent bag first", "Mats go into your reagent bag and enchanting bags before normal bags." },
    { "useNormalBags", "Use normal bags", "When the reagent bag is full, use normal bags too." },
    { "tidyBags", "Tidy reagent bag", "Move useful mats from normal bags into your reagent bag." },
    { "stackBags", "Stack mats", "After a swap, merge half-stacks of the same mat in your bags into full ones." },
  }, stepper = true },
  { title = "Get Mats", toggles = {
    { "getMatsButton", "Button on recipes", "Show Get Mats in this profession's window.", perProf = true },
  } },
  -- Only shown when the menu is open beside the guild bank
  { title = "Guild Bank", guild = true, toggles = {
    { "guildOutgrown", "Put outgrown in", "The button above puts mats only your gray recipes use in the guild bank tab you have open.", perProf = true },
    { "guildAbove", "Put too-high in", "The button above puts mats only used by recipes you don't know yet in the guild bank tab you have open.", perProf = true },
    { "useGuildBank", "Get Mats from it", "Get Mats may take from the guild bank tab you have open (shows in the guild log, counts toward your daily limit).", perProf = true },
    { "guildStock", "Restock from it", "Restock now (Keeper's Ledger) tops your stock targets up from the guild bank tab you have open." },
  } },
}

INNER = 360
COL_W = 178
ROW_H = 18

function SmallButton(parent, text, width, onClick, tip, height)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(width, height or 22)
  b:SetText(text)
  if onClick then b:SetScript("OnClick", function(...) Safely("button " .. text, onClick, ...) end) end
  if tip then
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      tip(GameTooltip)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
  end
  return b
end

-- Press: step once. Hold: keep stepping after a short pause, faster the longer you hold.
function HoldRepeat(b, step)
  local ticker, started
  local function Stop()
    if ticker then ticker:Cancel(); ticker = nil end
    started = nil
  end
  b:SetScript("OnMouseDown", function(self, mouse)
    if mouse ~= "LeftButton" or (self.IsEnabled and not self:IsEnabled()) then return end
    Safely("hold step", step)
    Stop()
    started = GetTime()
    local count = 0
    ticker = C_Timer.NewTicker(0.05, function()
      local held = GetTime() - (started or GetTime())
      if held < 0.4 then return end
      count = count + 1
      local every = held > 1.5 and 1 or 2      -- faster after a second and a half
      if count % every == 0 then Safely("hold step", step) end
    end)
  end)
  b:SetScript("OnMouseUp", Stop)
  b:SetScript("OnHide", Stop)
  b:HookScript("OnLeave", Stop)
end

-- Bronze section plate like "General" on the character window (game template when it exists)
function SectionHeader(parent, text)
  local ok, header = pcall(CreateFrame, "Frame", nil, parent, "CharacterStatFrameCategoryTemplate")
  if ok and header and type(rawget(header, "Title")) == "table" then
    header.Title:SetText(text)
  else
    header = CreateFrame("Frame", nil, parent)
    local background = header:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.35, 0.22, 0.08, 0.85)
    header.skPlain = background
    local title = header:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    title:SetPoint("CENTER", 0, 0)
    title:SetText(text)
    header.Title = title
  end
  header:SetSize(INNER, 22)
  themed.headers[header] = true
  return header
end

-- A toggle as a striped "Label ...... on" row; click it to flip
function ToggleRow(parent, key, label, tip, onChange)
  local row = CreateFrame("Button", nil, parent)
  row:SetSize(COL_W, ROW_H)
  local stripe = row:CreateTexture(nil, "BACKGROUND")
  stripe:SetAllPoints()
  themed.stripes[stripe] = true
  local hl = row:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, 0.08)
  row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  row.label:SetPoint("LEFT", 6, 0)
  row.label:SetText(label)
  row.value = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  row.value:SetPoint("RIGHT", -6, 0)
  row.value:SetJustifyH("RIGHT")
  function row:Refresh()
    local on
    if self.get then on = self.get() else on = db[key] end
    self.value:SetText(on and "|cff40ff40on|r" or "|cff808080off|r")
  end
  row:SetScript("OnClick", function(self)
    Safely("toggle " .. label, function()
      if self.set then self.set() else db[key] = not db[key] end
      if onChange then onChange() end
      self:Refresh()
    end)
  end)
  if tip then
    row:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine(label)
      GameTooltip:AddLine(tip, 1, 1, 1, true)
      if self.perProfNote then GameTooltip:AddLine(self.perProfNote(), 0.25, 1, 0.25, true) end
      GameTooltip:AddLine("Click to turn " .. ((self.get and self.get() or (not self.get and db[key])) and "off" or "on"), 0.6, 0.6, 0.6)
      GameTooltip:Show()
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
  end
  return row
end

-- How many stacks a Swap would move right now (bank must be open)
function PreviewCounts()
  if not bankOpen then return end
  local skill = GetProfSkill(ENCHANTING_LINE) or 0
  bestRod = FindBestRod(true)
  local line = SelectedProf()
  local toBank, toBags = 0, 0
  for _, bag in ipairs(BagIDs()) do
    for slot = 1, (GetNumSlots(bag) or 0) do
      local id = GetItemIDAt(bag, slot)
      if id and IsMat(id) and InScope(id, line) and Decide(id, skill) == "bank" then toBank = toBank + 1 end
    end
  end
  for _, bag in ipairs(BankIDs()) do
    for slot = 1, (GetNumSlots(bag) or 0) do
      local id = GetItemIDAt(bag, slot)
      if id and IsMat(id) and InScope(id, line) and Decide(id, skill) == "bags" then toBags = toBags + 1 end
    end
  end
  return toBank, toBags
end

-- The profession picked in the menu's tabs (falls back to your first one)
function SelectedProf()
  local mine = MyProfessions()
  if mine[db.barProf] and PROFESSIONS[db.barProf] then return db.barProf end
  for _, line in ipairs(PROF_ORDER) do if mine[line] then return line end end
  return db.barProf
end

function RefreshPopout()
  if not popout or not popout:IsShown() then return end
  if popout.sellBtn then popout.sellBtn:SetShown(db.sellButton and true or false) end
  local guildMode = MenuOnGuild()
  for _, f in ipairs(popout.normalFrames or {}) do f:SetShown(not guildMode) end
  for _, f in ipairs(popout.guildFrames or {}) do f:SetShown(guildMode) end
  popout.note:ClearAllPoints()
  popout.note:SetPoint("TOPLEFT", popout.x0, guildMode and popout.guildNoteY or popout.noteY)
  for _, row in ipairs(popout.rows) do row:Refresh() end
  popout.freeValue:SetText(db.keepFree)

  -- bank bag rows
  local sizes = db.bankSizes or {}
  local known = next(sizes) ~= nil
  local shown = 0
  for i, row in ipairs(popout.bankRows) do
    local n = sizes[i]
    local show = not guildMode and ((not known and i <= 2) or (n and n > 0))
    row:SetShown(show and true or false)
    if show then
      shown = shown + 1
      row:ClearAllPoints()
      local col, line = (shown - 1) % 2, math.floor((shown - 1) / 2)
      row:SetPoint("TOPLEFT", popout.bankHeader, "BOTTOMLEFT", col * (COL_W + 4), -4 - line * ROW_H)
      row.label:SetText((i == 1 and "Bank" or ("Bag " .. (i - 1))) .. (n and (" |cff999999(" .. n .. ")|r") or ""))
      row:Refresh()
    end
  end
  local lines = math.max(1, math.ceil(shown / 2))
  popout.overflowRow:ClearAllPoints()
  popout.overflowRow:SetPoint("TOPLEFT", popout.bankHeader, "BOTTOMLEFT", 0, -4 - lines * ROW_H)
  popout.overflowRow:Refresh()

  local stored = 0
  for _ in pairs(cdb.stashed) do stored = stored + 1 end
  popout.restore:SetEnabled(stored > 0)
  popout.restore:SetText(stored > 0 and ("Restore (" .. stored .. ")") or "Restore")

  -- Skill bar: the profession picked last (or your first one)
  local mine = MyProfessions()
  local barLine = mine[SelectedProf()] and SelectedProf() or nil
  local skill, maxSkill
  if barLine then skill, maxSkill = GetProfSkill(barLine) end
  local bar = popout.skillBar
  bar:SetMinMaxValues(0, (maxSkill and maxSkill > 0) and maxSkill or 1)
  bar:SetValue(skill or 0)
  bar.left:SetText(barLine and ProfName(barLine) or "No crafting profession")
  bar.right:SetText(skill and (skill .. " / " .. (maxSkill or "?")) or "")
  for _, tab in ipairs(popout.profTabs or {}) do tab:Refresh() end
  -- Profession-only settings for the selected tab
  local special = SpecialFor(SelectedProf())
  for i, row in ipairs(popout.specialRows or {}) do
    local spec = special[i]
    row.spec = spec
    row:SetShown(spec ~= nil and not guildMode)
    if spec then
      local key, perProf = spec[1], spec[4]
      row.label:SetText(spec[2])
      row.get = function() if perProf then return PS(SelectedProf(), key) and true or false end return db[key] and true or false end
      row.perProfNote = perProf and function() return "Only for " .. ProfName(SelectedProf()) .. "." end or nil
      row.set = function()
        if perProf then local l = SelectedProf(); SetPS(l, key, not PS(l, key)) else db[key] = not db[key] end
      end
      row:Refresh()
    end
  end
  if popout.sortHeader and rawget(popout.sortHeader, "Title") then
    popout.sortHeader.Title:SetText(barLine and ("Sorting: " .. ProfName(barLine)) or "Sorting")
  end
  if popout.swap then popout.swap:SetText("Swap " .. ProfName(SelectedProf()) .. " mats") end
  -- Beside the guild bank: the main button works on the open guild bank tab
  local guild = MenuOnGuild()
  -- Moving needs the bank; away from it the menu is for settings
  for _, b in ipairs({ popout.swap, popout.allBtn, popout.restore }) do
    if b and b.SetEnabled then b:SetEnabled((bankOpen and not guild) and true or false) end
  end
  if stored == 0 then popout.restore:SetEnabled(false) end
  popout.allBtn:SetShown(not guild)
  popout.restore:SetShown(not guild)

  local toBank, toBags = PreviewCounts()
  if guild then
    popout.swap:SetEnabled(gbankOpen and true or false)
    local deposits = GuildPreview(SelectedProf())
    local label = ProfName(SelectedProf()) .. " mats to this guild tab"
    popout.swap:SetText(deposits > 0 and (label .. " (" .. deposits .. ")") or label)
    popout.summary:SetText(deposits == 0 and "|cff40ff40Nothing for this guild tab|r"
      or string.format("|cffffffff%d|r to this guild tab", deposits))
  elseif toBank then
    local total = toBank + toBags
    popout.summary:SetText(total == 0 and "|cff40ff40All sorted|r"
      or string.format("|cffffffff%d|r to bank  |cffffffff%d|r to take out", toBank, toBags))
    local label = "Swap " .. ProfName(SelectedProf()) .. " mats"
    popout.swap:SetText(total > 0 and (label .. " (" .. total .. ")") or label)
  else
    popout.summary:SetText(bankOpen and "" or "|cff999999Open your bank to move mats|r")
  end

  local note
  local unread = {}
  for _, line in ipairs(PROF_ORDER) do
    if mine[line] and ProfOn(line) and not (cdb.prof[line] and cdb.prof[line].scanned) then unread[#unread + 1] = ProfName(line) end
  end
  if #unread > 0 then note = "Open " .. table.concat(unread, ", ") .. " once so I can read the recipes."
  elseif stored > 0 then note = stored .. " kinds of mats stored by Bank All. Restore takes them back out."
  else note = "Click a row to turn it on or off. Hover for details." end
  popout.note:SetText(note)

  if guildMode then
    popout.note:SetText("Only the guild bank tab you have open is used. Anything you put in belongs to the guild.")
    popout:SetHeight(popout.guildHeight)
  else
    popout:SetHeight(popout.baseHeight + (lines - 1) * ROW_H)
  end
end
ns.RefreshPopout = RefreshPopout

-- The game's portrait window (like the character window); plain dialog if missing
function MakeWindow(parent)
  local ok, frame = pcall(CreateFrame, "Frame", "StockkeeperPopout", parent, "PortraitFrameTemplate")
  if ok and frame then
    if type(frame.SetTitle) == "function" then frame:SetTitle("Stockkeeper") end
    if type(frame.SetPortraitToAsset) == "function" then
      frame:SetPortraitToAsset(ICON)
    elseif type(frame.SetPortraitTextureRaw) == "function" then
      frame:SetPortraitTextureRaw(ICON)
    end
    return frame
  end
  frame = CreateFrame("Frame", "StockkeeperPopout", parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  if frame.SetBackdrop then
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32, edgeSize = 24,
      insets = { left = 6, right = 6, top = 6, bottom = 6 } })
    frame:SetBackdropColor(0, 0, 0, 0)
  end
  local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOP", 0, -10)
  title:SetText("Stockkeeper")
  frame.skTitle = title
  local portrait = frame:CreateTexture(nil, "ARTWORK")
  portrait:SetSize(36, 36)
  portrait:SetPoint("TOPLEFT", 10, -10)
  portrait:SetTexture(ICON)
  local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", -4, -4)
  frame.CloseButton = close
  return frame
end


function IconButton(parent, size, texture, onClick, tipFn, active)
  local b = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  b:SetSize(size, size)
  if b.SetBackdrop then
    b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
  end
  themed.tabs[b] = active
  local icon = b:CreateTexture(nil, "ARTWORK")
  icon:SetPoint("TOPLEFT", 3, -3)
  icon:SetPoint("BOTTOMRIGHT", -3, 3)
  icon:SetTexture(texture)
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  b.icon = icon
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints(icon)
  hl:SetColorTexture(1, 1, 1, 0.12)
  if onClick then b:SetScript("OnClick", function(...) Safely("icon button", onClick, ...) end) end
  if tipFn then
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      tipFn(GameTooltip)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
  end
  return b
end

-- The bank window's own background texture (its Bg), nothing else
function FindBankBackground(bank)
  for _, key in ipairs({ "Bg", "Background", "bg" }) do
    local r = rawget(bank, key)
    if type(r) == "table" and r.GetObjectType and r:GetObjectType() == "Texture" then return r end
  end
end

-- Use the bank's background on the menu (Classic), over the solid backing
function ApplyBackground(p)
  local bg = p.skBg
  if not bg then return end
  local src = db.matchBankBg and not Palette().flat and BankFrame and FindBankBackground(BankFrame)
  if src then
    local atlas = src.GetAtlas and src:GetAtlas()
    if atlas then
      bg:SetAtlas(atlas)
    else
      bg:SetTexture(src:GetTexture())
      bg:SetTexCoord(src:GetTexCoord())
      if src.GetHorizTile then bg:SetHorizTile(src:GetHorizTile()) end
      if src.GetVertTile then bg:SetVertTile(src:GetVertTile()) end
    end
    bg:SetVertexColor(src:GetVertexColor())
    bg:SetAlpha(1)
    bg:Show()
  else
    bg:Hide()
  end
end
ns.ApplyBackground = function() if popout then Safely("menu background", ApplyBackground, popout) end end


-- Opens a profession window (Enchanting by default)
function OpenProfession(skillLine, name)
  skillLine = skillLine or ENCHANTING_LINE
  name = name or "Enchanting"
  if not KnowsProfession(skillLine) then return Print("You don't have " .. name .. " on this character.") end
  if C_TradeSkillUI and C_TradeSkillUI.OpenTradeSkill then
    C_TradeSkillUI.OpenTradeSkill(skillLine)
  else
    Print("Open " .. name .. " from your spellbook.")
  end
end
ns.OpenProfession = OpenProfession

function BuildPopout(parent)
  local p = MakeWindow(parent)
  p:SetWidth(400)
  p:SetFrameStrata("HIGH")
  p:EnableMouse(true)
  p:Hide()

  -- Opaque backing like the character window, plus optional bank art (Classic)
  local base = p:CreateTexture(nil, "BACKGROUND", nil, -7)
  base:SetPoint("TOPLEFT", 2, -2)
  base:SetPoint("BOTTOMRIGHT", -2, 2)
  themed.bases[base] = true
  local bg = p:CreateTexture(nil, "BACKGROUND", nil, -6)
  bg:SetPoint("TOPLEFT", 2, -2)
  bg:SetPoint("BOTTOMRIGHT", -2, 2)
  bg:Hide()
  p.skBg = bg

  local close = rawget(p, "CloseButton")
  if type(close) == "table" and close.HookScript then
    close:HookScript("OnClick", function()
      if p.host == BankFrame then db.popoutOpen = false end
      if ns.UpdateButton then ns.UpdateButton() end
    end)
  end

  -- Summary under the title, with small icon buttons on the right
  local summary = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  summary:SetPoint("TOP", 0, -32)
  p.summary = summary
  local gear = IconButton(p, 20, "Interface\\Icons\\INV_Misc_Gear_01", function() OpenOptions() end, function(t)
    t:AddLine("Settings")
    t:AddLine("Blacklist, theme and other settings.", 1, 1, 1, true)
  end, true)
  gear:SetPoint("TOPRIGHT", -14, -30)
  local aboutBtn = IconButton(p, 20, "Interface\\Icons\\INV_Misc_QuestionMark", function() ToggleAbout() end, function(t)
    t:AddLine("About Stockkeeper")
  end, true)
  aboutBtn:SetPoint("RIGHT", gear, "LEFT", -4, 0)
  local ledgerBtn = IconButton(p, 20, "Interface\\Icons\\INV_Misc_Book_09", function() ToggleLedger() end, function(t)
    t:AddLine("Keeper's Ledger")
    t:AddLine("Stock targets, and your mats across all your characters.", 1, 1, 1, true)
  end, true)
  ledgerBtn:SetPoint("RIGHT", aboutBtn, "LEFT", -4, 0)
  local sellBtn = IconButton(p, 20, "Interface\\Icons\\INV_Misc_Coin_01", function() SetSellMode(not sellMode) end, function(t)
    t:AddLine("Mark safe to sell")
    t:AddLine("Click, then click items in your bags to mark (or unmark) them. Works with bag addons. Click again or press Escape to stop.", 1, 1, 1, true)
  end, true)
  sellBtn:SetPoint("RIGHT", ledgerBtn, "LEFT", -4, 0)
  p.sellBtn = sellBtn

  -- Skill bar
  local x0 = 20
  local bar = CreateFrame("StatusBar", nil, p)
  bar:SetSize(INNER, 16)
  bar:SetPoint("TOPLEFT", x0, -62)
  bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  bar:SetMinMaxValues(0, 1)
  local barBg = bar:CreateTexture(nil, "BACKGROUND")
  barBg:SetAllPoints()
  barBg:SetColorTexture(0.12, 0.12, 0.14, 1)
  local barEdge = bar:CreateTexture(nil, "BORDER")
  barEdge:SetPoint("TOPLEFT", -1, 1)
  barEdge:SetPoint("BOTTOMRIGHT", 1, -1)
  barEdge:SetColorTexture(0, 0, 0, 0.9)
  local function BarLabel(point, x, justify)
    local label = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint(point, x, 0)
    label:SetJustifyH(justify)
    local font, size = label:GetFont()
    if font then label:SetFont(font, size, "OUTLINE") end
    return label
  end
  bar.left = BarLabel("LEFT", 6, "LEFT")
  bar.right = BarLabel("RIGHT", -8, "RIGHT")
  themed.bars[bar] = true
  p.skillBar = bar

  -- Profession tabs: left-click opens it, right-click turns its sorting on/off
  local tabSize = 34
  local gap = (INNER - #PROF_ORDER * tabSize) / (#PROF_ORDER - 1)
  p.profTabs = {}
  for i, line in ipairs(PROF_ORDER) do
    local info = PROFESSIONS[line]
    local tab = IconButton(p, tabSize, info.icon, nil, function(t)
      local name = ProfName(line)
      t:AddLine(name)
      t:AddLine(info.what, 1, 1, 1, true)
      if KnowsProfession(line) then
        local d = cdb.prof[line]
        t:AddLine("Sorting: " .. (ProfOn(line) and "|cff40ff40on|r" or "|cff808080off|r")
          .. ((ProfOn(line) and not (d and d.scanned)) and "  |cffff8040(open it once so I can read its recipes)|r" or ""), 1, 1, 1)
        t:AddLine((SelectedProf() == line and ("Click to open " .. name) or "Click to show its settings, click again to open it")
          .. "  -  Right-click to turn sorting " .. (ProfOn(line) and "off" or "on"), 0.6, 0.6, 0.6, true)
        t:AddLine("Its own settings: the Stockkeeper button in the " .. name .. " window", 0.6, 0.6, 0.6, true)
      else
        t:AddLine("You don't have " .. name .. " on this character", 0.6, 0.6, 0.6)
      end
    end, function() return KnowsProfession(line) and ProfOn(line) end)
    tab:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    tab:SetScript("OnClick", function(self, mouse)
      Safely("profession tab", function()
        if mouse == "RightButton" then
          if ProfOn(line) then db.profOn[line] = false else db.profOn[line] = nil end
          RefreshPopout()
        elseif SelectedProf() ~= line then
          db.barProf = line          -- first click: select it
          RefreshPopout()
        else
          OpenProfession(line, ProfName(line)) -- already selected: open it
        end
        if self:IsMouseOver() and self:GetScript("OnEnter") then self:GetScript("OnEnter")(self) end
      end)
    end)
    function tab:Refresh()
      local live = KnowsProfession(line) and ProfOn(line)
      local selected = SelectedProf() == line
      self.icon:SetDesaturated(not live)
      self.icon:SetAlpha(live and 1 or 0.45)
      if not rawget(self, "skSel") then
        self.skSel = self:CreateTexture(nil, "OVERLAY")
        self.skSel:SetPoint("TOPLEFT", -3, 3)
        self.skSel:SetPoint("BOTTOMRIGHT", 3, -3)
        self.skSel:SetTexture("Interface\\Buttons\\CheckButtonHilight")
        self.skSel:SetBlendMode("ADD")
      end
      self.skSel:SetShown(selected)
      local pal = Palette()
      local c = selected and pal.edge or (live and { 0.55, 0.45, 0.2 } or pal.edgeOff)
      if self.SetBackdropBorderColor then self:SetBackdropBorderColor(c[1], c[2], c[3], 1) end
    end
    tab:SetPoint("TOPLEFT", x0 + (i - 1) * (tabSize + gap), -86)
    p.profTabs[i] = tab
  end

  -- Main action + secondary buttons
  local swap = SmallButton(p, "Swap mats", INNER, function()
    if MenuOnGuild() then return GuildSwap({ line = SelectedProf() }) end
    Swap(true, false, false, { line = SelectedProf() })
  end, function(t)
    if MenuOnGuild() then
      t:AddLine(ProfName(SelectedProf()) .. " mats to this guild tab")
      t:AddLine("Puts your outgrown and too-high " .. ProfName(SelectedProf()) .. " mats in the guild bank tab you have open (see the Guild rows below).", 1, 1, 1, true)
      t:AddLine("Anything you put in belongs to the guild.", 1, 0.5, 0.25, true)
      return
    end
    t:AddLine("Swap " .. ProfName(SelectedProf()) .. " mats")
    t:AddLine("Useful " .. ProfName(SelectedProf()) .. " mats to your bags, the rest to the bank. Other professions and stock targets are left alone.", 1, 1, 1, true)
  end, 26)
  swap:SetPoint("TOPLEFT", x0, -128)
  p.swap = swap
  local half = (INNER - 6) / 2
  local all; all = SmallButton(p, "Bank All", half, function() Swap(true, true, false, { line = SelectedProf() }) end, function(t)
    t:AddLine("Bank All")
    t:AddLine("Every " .. ProfName(SelectedProf()) .. " mat to the bank, this once. Restore puts them back. Shift-click the bank tab to bank every profession's mats.", 1, 1, 1, true)
  end)
  all:SetPoint("TOPLEFT", swap, "BOTTOMLEFT", 0, -6)
  p.allBtn = all
  local restore = SmallButton(p, "Restore", half, function() Swap(true, false, true, { line = SelectedProf() }) end, function(t)
    t:AddLine("Restore")
    t:AddLine("Take back out the " .. ProfName(SelectedProf()) .. " mats Bank All put in. /stk restore gets everything.", 1, 1, 1, true)
    for id, n in pairs(cdb.stashed) do t:AddDoubleLine(ItemName(id), n, 1, 1, 1, 1, 1, 1) end
  end)
  restore:SetPoint("LEFT", all, "RIGHT", 6, 0)
  p.restore = restore

  -- Sections
  p.rows = {}
  p.normalFrames, p.guildFrames = {}, {}
  -- the guild section sits right under the main button (Bank All / Restore are hidden there)
  local y, gy = -194, -162
  local function OnToggle()
    RefreshPopout()
    if ns.UpdateMatsButton then ns.UpdateMatsButton() end
  end
  for _, section in ipairs(SECTIONS) do
    local group = section.guild and p.guildFrames or p.normalFrames
    local outer = y
    if section.guild then y = gy end
    local header = SectionHeader(p, section.title)
    group[#group + 1] = header
    if section.title == "Sorting" then
      p.sortHeader = header
      local apply = SmallButton(header, "Apply to all", 84, function()
        ApplyToAll(SelectedProf())
        OnToggle()
      end, function(t)
        t:AddLine("Apply to all")
        t:AddLine("Copy " .. ProfName(SelectedProf()) .. "'s settings (Sorting, Get Mats and its extras) to every profession.", 1, 1, 1, true)
      end, 18)
      apply:SetPoint("RIGHT", header, "RIGHT", -4, 0)
    end
    header:SetPoint("TOPLEFT", x0, y)
    y = y - 26
    for i, o in ipairs(section.toggles) do
      local row = ToggleRow(p, o[1], o[2], o[3], OnToggle)
      if o.perProf then
        local key = o[1]
        row.get = function() return PS(SelectedProf(), key) and true or false end
        row.set = function() local l = SelectedProf(); SetPS(l, key, not PS(l, key)) end
        row.perProfNote = function() return "Only for " .. ProfName(SelectedProf()) .. "." end
      end
      if o.invert then
        local key = o[1]
        row.get = function() return not db[key] end
        row.set = function() db[key] = not db[key] end
      end
      local col, line = (i - 1) % 2, math.floor((i - 1) / 2)
      row:SetPoint("TOPLEFT", x0 + col * (COL_W + 4), y - line * ROW_H)
      p.rows[#p.rows + 1] = row
      group[#group + 1] = row
    end
    y = y - math.ceil(#section.toggles / 2) * ROW_H
    if section.title == "Sorting" then
      -- One line for the selected profession's own settings
      p.specialRows = {}
      for i = 1, 2 do
        local row = ToggleRow(p, nil, "", nil, OnToggle)
        row:SetPoint("TOPLEFT", x0 + (i - 1) * (COL_W + 4), y)
        row.label:SetTextColor(0.55, 0.85, 1)
        row:SetScript("OnEnter", function(self)
          if not self.spec then return end
          GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
          GameTooltip:AddLine(self.spec[2])
          GameTooltip:AddLine(self.spec[3], 1, 1, 1, true)
          GameTooltip:AddLine("Only for " .. ProfName(SelectedProf()), 0.55, 0.85, 1)
          GameTooltip:Show()
        end)
        row:SetScript("OnLeave", GameTooltip_Hide)
        p.specialRows[i] = row
      end
      y = y - ROW_H
    end
    if section.stepper then
      local row = CreateFrame("Frame", nil, p)
      row:SetSize(INNER, 22)
      row:SetPoint("TOPLEFT", x0, y - 2)
      group[#group + 1] = row
      local stripe = row:CreateTexture(nil, "BACKGROUND")
      stripe:SetAllPoints()
      themed.stripes[stripe] = true
      local label = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
      label:SetPoint("LEFT", 6, 0)
      label:SetText("Normal bag slots to keep free")
      local plus = SmallButton(row, "+", 22, nil, nil, 18)
      HoldRepeat(plus, function() db.keepFree = math.min(40, db.keepFree + 1); RefreshPopout() end)
      plus:SetPoint("RIGHT", -2, 0)
      local value = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      value:SetPoint("RIGHT", plus, "LEFT", -8, 0)
      p.freeValue = value
      local minus = SmallButton(row, "-", 22, nil, nil, 18)
      HoldRepeat(minus, function() db.keepFree = math.max(0, db.keepFree - 1); RefreshPopout() end)
      minus:SetPoint("RIGHT", value, "LEFT", -8, 0)
      y = y - 26
    end
    y = y - 8
    if section.guild then gy, y = y, outer end
  end

  -- Bank bags
  local bankHeader = SectionHeader(p, "Bank Bags for Mats")
  bankHeader:SetPoint("TOPLEFT", x0, y)
  p.bankHeader = bankHeader
  p.normalFrames[#p.normalFrames + 1] = bankHeader
  p.bankRows = {}
  for i = 1, 12 do
    local row = ToggleRow(p, nil, "", "Put mats in this bank bag. With none picked, any bag is used.", OnToggle)
    row.get = function() return db.bankBags[i] and true or false end
    row.set = function() db.bankBags[i] = not db.bankBags[i] or nil end
    p.bankRows[i] = row
  end
  p.overflowRow = ToggleRow(p, "bankOverflow", "Use other bags when full",
    "When your picked bank bags are full, use the rest.", OnToggle)
  p.overflowRow:SetWidth(INNER)
  p.rows[#p.rows + 1] = p.overflowRow
  p.normalFrames[#p.normalFrames + 1] = p.overflowRow
  y = y - 26 - ROW_H - ROW_H - 6

  -- Note at the bottom (yellow, like Scrollkeeper's)
  local note = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  note:SetPoint("TOPLEFT", x0, y)
  note:SetWidth(INNER)
  note:SetJustifyH("LEFT")
  p.note = note
  p.noteY, p.guildNoteY, p.x0 = y, gy, x0
  p.guildHeight = -(gy - 28)
  y = y - 28

  p.baseHeight = -y
  p:SetHeight(p.baseHeight)
  themed.windows[p] = true
  themed.roots[p] = true
  p:SetScript("OnShow", function(self)
    Safely("menu theme", ApplyTheme)
    Safely("menu refresh", RefreshPopout)
  end)
  return p
end

TAB_ICON = ICON

-- A side tab on the bank's right edge, under any tabs already there
-- The bank's own side tab (the chest): an unnamed button on the bank frame
-- with Background, Icon and SelectedTexture parts
function FindBankSideTab(bank)
  for _, child in ipairs({ bank:GetChildren() }) do
    if child ~= button and type(rawget(child, "Icon")) == "table" and type(rawget(child, "Background")) == "table"
      and type(rawget(child, "SelectedTexture")) == "table" then
      return child
    end
  end
end

-- Copy one texture's art, layer, size and anchors from the bank's tab onto ours
function CopyTabPiece(src, srcTab, dstTab, layer)
  local _, sub = src:GetDrawLayer()
  local t = dstTab:CreateTexture(nil, layer or src:GetDrawLayer(), nil, sub)
  local atlas = src.GetAtlas and src:GetAtlas()
  if atlas then t:SetAtlas(atlas) else
    t:SetTexture(src:GetTexture())
    t:SetTexCoord(src:GetTexCoord())
  end
  t:SetVertexColor(src:GetVertexColor())
  t:SetBlendMode(src:GetBlendMode())
  t:SetSize(src:GetSize())
  for i = 1, src:GetNumPoints() do
    local point, rel, relPoint, x, y = src:GetPoint(i)
    -- anything that points at their tab or one of its pieces points at our tab
    if rel == nil or rel == srcTab or (rel.GetParent and rel:GetParent() == srcTab) then rel = dstTab end
    t:SetPoint(point, rel, relPoint, x, y)
  end
  return t
end

-- Put our icon exactly where the chest icon sits inside its tab, measured on
-- screen (the game sizes that icon by its edges, not a fixed size)
function AlignTabIcon(tab)
  local icon = tab.skIcon
  local src = BankFrame and FindBankSideTab(BankFrame)
  if not (icon and src) then return end
  -- Copy the chest icon's exact anchors, pointing every reference at our own
  -- pieces (their tab -> ours, their background -> ours, their icon -> ours)
  local map = { [src] = tab, [src.Background] = rawget(tab, "skBg") or tab, [src.Icon] = icon }
  if rawget(src, "SelectedTexture") and rawget(tab, "skSelected") then map[src.SelectedTexture] = tab.skSelected end
  local function Copy(from, to)
    to:ClearAllPoints()
    local w, h = from:GetSize()
    if w and w > 0 and h and h > 0 then to:SetSize(w, h) end
    local n = from:GetNumPoints() or 0
    for k = 1, n do
      local point, rel, relPoint, x, y = from:GetPoint(k)
      to:SetPoint(point, map[rel] or tab, relPoint, x, y)
    end
    if n == 0 then to:SetAllPoints(tab) end
  end
  Copy(src.Icon, icon)
  -- Same mask as theirs, so the picture is trimmed to the frame's shape
  local mask = rawget(src, "Mask")
  if type(mask) == "table" and icon.AddMaskTexture and not rawget(tab, "skMask") then
    local ok, m = pcall(tab.CreateMaskTexture, tab)
    if ok and m then
      local atlas = mask.GetAtlas and mask:GetAtlas()
      if atlas then m:SetAtlas(atlas) else m:SetTexture(mask:GetTexture(), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") end
      icon:AddMaskTexture(m)
      tab.skMask = m
    end
  end
  if rawget(tab, "skMask") then Copy(mask, tab.skMask) end
end

-- Dress our tab in the bank tab's art. Returns true if it worked.
function StyleTabLikeBank(tab)
  if rawget(tab, "skStyled") then return true end
  local src = BankFrame and FindBankSideTab(BankFrame)
  if not src then return false end
  if tab.SetBackdrop then tab:SetBackdrop(nil) end
  tab:SetSize(src:GetSize())
  tab.skBg = CopyTabPiece(src.Background, src, tab)
  tab.skSelected = CopyTabPiece(src.SelectedTexture, src, tab)
  tab.skSelected:Hide()
  if type(rawget(src, "HighlightTexture")) == "table" then
    CopyTabPiece(src.HighlightTexture, src, tab, "HIGHLIGHT")
  end
  local icon = tab.skIcon
  icon:SetTexCoord(0, 1, 0, 1)
  AlignTabIcon(tab)
  if tab.skHl then tab.skHl:Hide() end
  tab.skStyled = true
  return true
end

function MakeTab(parent, name)
  local tab = CreateFrame("CheckButton", name or "StockkeeperButton", parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  tab:SetSize(56, 56)
  tab:SetFrameStrata("HIGH")
  tab:SetFrameLevel((parent:GetFrameLevel() or 1) + 20)
  if tab.SetBackdrop then
    -- A thick gold frame like the bank's own side tab
    tab:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
      edgeSize = 20, insets = { left = 5, right = 5, top = 5, bottom = 5 } })
    tab:SetBackdropColor(0.05, 0.05, 0.06, 1)
  end
  local icon = tab:CreateTexture(nil, "ARTWORK")
  icon:SetPoint("TOPLEFT", 7, -7)
  icon:SetPoint("BOTTOMRIGHT", -7, 7)
  icon:SetTexture(TAB_ICON)
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  tab.skIcon = icon
  local hl = tab:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints(icon)
  hl:SetColorTexture(1, 1, 1, 0.12)
  tab.skHl = hl
  -- Classic: the gold frame, a bit dimmer while the menu is closed.
  -- Modern: the theme's accent (open) or gray (closed).
  local function Tint(self, on)
    if rawget(self, "skStyled") then
      -- bank-tab art: show its selected glow while the menu is open
      if self.skSelected then self.skSelected:SetShown(on and true or false) end
      return
    end
    if not self.SetBackdropBorderColor then return end
    local pal = Palette()
    if pal.flat then
      local c = on and pal.edge or pal.edgeOff
      self:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    elseif on then
      self:SetBackdropBorderColor(1, 1, 1, 1)
    else
      self:SetBackdropBorderColor(0.7, 0.7, 0.7, 1)
    end
  end
  hooksecurefunc(tab, "SetChecked", Tint)
  tab.skTint = Tint
  return tab
end

-- Near the bottom of the bank's right edge, clear of its other side tabs.
-- The bank frame is narrower than its art, so line up with the close button,
-- which sits on the visible edge.
function PlaceTab(parent)
  Safely("tab art", StyleTabLikeBank, button)
  if rawget(button, "skStyled") then Safely("tab icon", AlignTabIcon, button) end
  button:ClearAllPoints()
  local x = 0
  local close = rawget(parent, "CloseButton") or _G.BankFrameCloseButton
  local closeRight, right = close and close.GetRight and close:GetRight(), parent:GetRight()
  if closeRight and right then x = closeRight - right + 1 end
  button:SetPoint("BOTTOMLEFT", parent, "BOTTOMRIGHT", x, 40)
end

-- The menu starts just past the side tabs (ours and the bank's chest tab),
-- measured on screen, since the bank frame's edge sits inside its art
function PlacePopout(parent)
  if not popout then return end
  local right = parent:GetRight()
  local edge = button and button:IsShown() and button:GetRight()
  local chest = FindBankSideTab and FindBankSideTab(parent)
  local chestRight = chest and chest:GetRight()
  if chestRight and (not edge or chestRight > edge) then edge = chestRight end
  local x = 56
  if right and edge then x = math.max(8, edge - right + 6) end
  popout:ClearAllPoints()
  popout:SetPoint("TOPLEFT", parent, "TOPRIGHT", x, 0)
end

function EnsurePopout()
  if not popout then popout = BuildPopout(BankFrame or UIParent) end
  return popout
end

-- The same menu, opened beside another window (a profession window)
function ShowMenuBeside(host, line)
  if not host then return end
  EnsurePopout()
  if line then db.barProf = line end
  popout:SetParent(host)
  popout:SetFrameStrata("HIGH")
  popout:ClearAllPoints()
  popout:SetPoint("TOPLEFT", host, "TOPRIGHT", 4, 0)
  popout.host = host
  popout:Show()
  RefreshPopout()
end

function MenuShownOn(host)
  return popout and popout:IsShown() and popout.host == host
end

function MenuOnGuild()
  return GuildBankFrame and popout and popout.host == GuildBankFrame or false
end

function UpdateButton()
  local parent = BankFrame
  if not parent then return end
  -- Open beside a profession window (and the bank is closed): leave it there
  if popout and popout.host and popout.host ~= parent and popout:IsShown() and not bankOpen then
    return RefreshPopout()
  end
  if not button then
    button = MakeTab(parent)
    EnsurePopout()
    button:SetScript("OnClick", function()
      Safely("Stockkeeper tab", function()
        if IsShiftKeyDown() then
          button:SetChecked(popout:IsShown())
          return Swap(true, true)
        end
        popout:SetShown(not popout:IsShown())
        db.popoutOpen = popout:IsShown()
        button:SetChecked(popout:IsShown())
      end)
    end)
    button:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine("Stockkeeper")
      GameTooltip:AddLine("Click: show or hide the menu", 1, 1, 1)
      GameTooltip:AddLine("Shift-click: bank all mats this once", 1, 0.82, 0)
      GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
  end
  PlaceTab(parent)
  popout:SetParent(parent)
  popout:SetFrameStrata("HIGH")
  popout.host = parent
  PlacePopout(parent)
  button:SetShown(db.button)
  popout:SetShown(db.button and db.popoutOpen and true or false)
  button:SetChecked(popout:IsShown())
  RefreshPopout()
end
ns.UpdateButton = UpdateButton

ns.stamps = ns.stamps or {}
ns.stamps["UI/Menu.lua"] = "2.9.9"
