-- Tradekeeper by generalwrex. Created 2026-11-27.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Core/Scan.lua
-- Reads your recipes: which mats they use, which are gray, what they make.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

------------------------------------------------------------------------
-- Recipe scan: per character, per profession (cdb.prof[skillLine])
------------------------------------------------------------------------

function EnchantingName()
  return (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(7411))
    or (GetSpellInfo and GetSpellInfo(7411)) or "Enchanting"
end

local function ItemClass(id)
  if C_Item and C_Item.GetItemInfoInstant then return select(6, C_Item.GetItemInfoInstant(id)) end
  if GetItemInfoInstant then return select(6, GetItemInfoInstant(id)) end
end

-- Which sorted professions use this item, and how:
-- usable (non-gray recipe), old (only gray recipes), any (in any recipe, learned or not), made
function MatUse(id)
  local usable, old, any, made
  for line, d in pairs(cdb.prof or {}) do
    if ProfOn(line) then
      if d.usable[id] then usable = true end
      if d.old[id] then old = true end
      if d.all[id] then any = true end
      if d.made[id] then made = true end
    end
  end
  -- A profession this character has but hasn't read yet: your other characters' lists say what
  -- its recipes use (so it's known as a mat; nothing moves until this character reads its own)
  for line, c in pairs(db.profCache or {}) do
    local mine = cdb.prof and cdb.prof[line]
    if not (mine and mine.scanned) and KnowsProfession(line) and ProfOn(line) then
      if c.all and c.all[id] then any = true end
      if c.made and c.made[id] then made = true end
    end
  end
  return usable, old, any, made
end

-- Is this item a crafting mat Tradekeeper should move?
function IsMat(id)
  if not id then return false end
  if db.blacklist[id] or CAMP_ITEMS[id] or NOT_MATS[id] then return false end
  if TOOLS[id] then return db.bankTools and true or false end
  if db.overrides[id] then return true end
  if ProfOn(ENCHANTING_LINE) and (MATS[id] or RODS[id] or db.ranges[id]) then return true end
  local classID, subclassID = ItemClass(id)
  local recipeLine = FormulaLine(id)
  if classID == 9 or recipeLine then -- recipes and blueprints: only for professions you sort
    return recipeLine ~= nil and KnowsProfession(recipeLine) and ProfOn(recipeLine)
  end
  -- Never: consumables (potions, bandages, food, oils), weapons, armor
  if classID == 0 or classID == 2 or classID == 4 then return false end
  if classID ~= 7 and classID ~= 5 and classID ~= 15 then return false end
  -- Must actually be a reagent in one of your professions' recipes (learned or not).
  -- Things you make only count when a recipe also uses them (bolts, bars).
  local _, _, any = MatUse(id)
  if not any then return false end
  if classID == 7 and (subclassID == 12 or subclassID == 5 or subclassID == 6 or subclassID == 7
    or subclassID == 8 or subclassID == 9 or subclassID == 10) then
    return true -- enchanting, cloth, leather, metal & stone, cooking, herbs, elemental
  end
  return AnyPS(id, "allReagents") -- other reagents (Starwood, parts, dyes...), per profession
end

-- Recipe item ("Formula:", "Pattern:", "Plans:"...): which profession, or nil
-- Forever's camping Blueprints, and any recipe item whose type we don't know,
-- get their profession from the "Requires <profession> (N)" tooltip line.
local tipLine = {}
local function TooltipProfession(id)
  if tipLine[id] then return tipLine[id] end
  if not (C_TooltipInfo and C_TooltipInfo.GetItemByID) then return end
  local ok, data = pcall(InGlobal, C_TooltipInfo.GetItemByID, id)
  for _, l in ipairs(ok and data and data.lines or {}) do
    local text = l.leftText
    if text and text:find("%(%d+%)") then
      for line, p in pairs(PROFESSIONS) do
        if text:find(ProfName(line), 1, true) or text:find(p.name, 1, true) then
          tipLine[id] = line -- only remembered once found (the tooltip may not be loaded yet)
          return line
        end
      end
    end
  end
end

function IsBlueprint(id)
  return (ItemName(id) or ""):find("^Blueprint:") ~= nil
end

function FormulaLine(id)
  local classID, subclassID = ItemClass(id)
  if classID == 9 and FORMULA_LINE[subclassID] then return FORMULA_LINE[subclassID] end
  if classID == 9 or IsBlueprint(id) then return TooltipProfession(id) end
end
function IsFormula(id) return FormulaLine(id) ~= nil end

-- Reads a recipe item's tooltip: required skill and whether you already know it
function FormulaInfo(id)
  local line = FormulaLine(id)
  local pname = line and ProfName(line) or EnchantingName()
  local req, known
  local function check(text)
    if not text then return end
    if text == ITEM_SPELL_KNOWN or text:find("Already known") then known = true end
    local n = text:match("%((%d+)%)")
    if n and not req and text:find(pname, 1, true) then req = tonumber(n) end
  end
  if C_TooltipInfo and C_TooltipInfo.GetItemByID then
    local ok, data = pcall(InGlobal, C_TooltipInfo.GetItemByID, id)
    if not ok then data = nil end
    for _, l in ipairs(data and data.lines or {}) do check(l.leftText) end
  end
  return req, known, line
end

-- Which of your professions is the open window? (skill line, or nil)
function OpenWindowLine()
  local T = C_TradeSkillUI
  local mine = MyProfessions()
  if T and T.GetBaseProfessionInfo then
    local base = T.GetBaseProfessionInfo()
    if base then
      for _, key in ipairs({ "professionID", "parentProfessionID" }) do
        if base[key] and mine[base[key]] then return base[key] end
      end
      if base.professionName then
        for line, p in pairs(mine) do if p.name == base.professionName then return line end end
      end
    end
  end
  if T and T.GetTradeSkillLine then
    local lineID, name = T.GetTradeSkillLine()
    if lineID and mine[lineID] then return lineID end
    for line, p in pairs(mine) do if p.name == name then return line end end
  end
  if GetTradeSkillLine then
    local name = GetTradeSkillLine()
    for line, p in pairs(mine) do if p.name == name then return line end end
  end
end

-- Reads every recipe in the open window: usable, old, all, made, learned count
function ScanRetail()
  local T = C_TradeSkillUI
  if not (T and T.GetAllRecipeIDs and T.GetRecipeInfo) then return end
  if (T.IsTradeSkillLinked and T.IsTradeSkillLinked()) or (T.IsTradeSkillGuild and T.IsTradeSkillGuild())
    or (T.IsNPCCrafting and T.IsNPCCrafting()) then return end
  local usable, old, all, made, count = {}, {}, {}, {}, 0
  for _, recipeID in ipairs(T.GetAllRecipeIDs() or {}) do
    local info = T.GetRecipeInfo(recipeID)
    if info then
      local out
      if T.GetRecipeOutputItemData then
        local o = InGlobal(T.GetRecipeOutputItemData, recipeID)
        out = o and o.itemID
      end
      local sch = T.GetRecipeSchematic and InGlobal(T.GetRecipeSchematic, recipeID, false)
      if not out and sch then out = sch.outputItemID end
      if not out and T.GetRecipeItemLink then out = LinkID(T.GetRecipeItemLink(recipeID)) end
      if out then made[out] = true end
      local learned = info.learned
      if learned then count = count + 1 end
      local trivial = info.relativeDifficulty == 3 or info.difficulty == "trivial"
      local function add(id)
        if not id then return end
        all[id] = true
        if learned then if trivial then old[id] = true else usable[id] = true end end
      end
      if sch then
        for _, slot in ipairs(sch.reagentSlotSchematics or {}) do
          for _, r in ipairs(slot.reagents or {}) do add(r.itemID) end
        end
      elseif T.GetRecipeNumReagents then
        for i = 1, T.GetRecipeNumReagents(recipeID) or 0 do
          add(LinkID(T.GetRecipeReagentItemLink(recipeID, i)))
        end
      end
    end
  end
  return usable, old, count, all, made
end

-- Older-client profession windows (learned recipes only)
function ScanOld()
  local usable, old, count, made = {}, {}, 0, {}
  local function add(id, trivial)
    if not id then return end
    if trivial then old[id] = true else usable[id] = true end
  end
  if GetNumTradeSkills and GetTradeSkillLine then
    for i = 1, GetNumTradeSkills() do
      local _, kind = GetTradeSkillInfo(i)
      if kind and kind ~= "header" and kind ~= "subheader" then
        count = count + 1
        local out = LinkID(GetTradeSkillItemLink and GetTradeSkillItemLink(i))
        if out then made[out] = true end
        for j = 1, GetTradeSkillNumReagents(i) or 0 do
          add(LinkID(GetTradeSkillReagentItemLink(i, j)), kind == "trivial")
        end
      end
    end
    return usable, old, count, nil, made
  end
end

-- Old saves kept one Enchanting scan at the top level: move it under its profession
function MigrateScan()
  if cdb.scanned and cdb.usable and not (cdb.prof and cdb.prof[ENCHANTING_LINE]) then
    local d = ProfData(ENCHANTING_LINE)
    d.usable, d.old, d.all, d.made = cdb.usable or {}, cdb.old or {}, cdb.all or {}, cdb.made or {}
    d.scanned, d.skill = true, cdb.skill
  end
  cdb.scanned, cdb.usable, cdb.old, cdb.all, cdb.made, cdb.skill = nil, nil, nil, nil, nil, nil
end

function Scan()
  local line = OpenWindowLine()
  if not line then return end
  local usable, old, count, all, made = ScanRetail()
  if not usable then usable, old, count, all, made = ScanOld() end
  if not usable or count == 0 then return end -- list not loaded yet
  for id in pairs(usable) do old[id] = nil end -- used anywhere non-gray = still useful
  all = all or {}
  for id in pairs(usable) do all[id] = true end
  for id in pairs(old) do all[id] = true end
  local d = ProfData(line)
  for id in pairs(d.all or {}) do all[id] = true end -- keep reagents from earlier scans
  made = made or {}
  for id in pairs(d.made or {}) do made[id] = true end
  local changed = not d.scanned or CountKeys(usable) ~= CountKeys(d.usable or {})
    or CountKeys(old) ~= CountKeys(d.old or {})
  d.scanned, d.usable, d.old, d.all, d.made = true, usable, old, all, made
  d.skill, d.count = GetProfSkill(line), count
  -- Which items a profession's recipes use or make is the same for everyone: kept for all your
  -- characters too. (Useful / outgrown / too high depends on each character's skill: never shared.)
  db.profCache = db.profCache or {}
  local shared = db.profCache[line] or { all = {}, made = {} }
  for id in pairs(all) do shared.all[id] = true end
  for id in pairs(made) do shared.made[id] = true end
  db.profCache[line] = shared
  if changed and RefreshBagCategories then RefreshBagCategories() end
  if changed and not db.quiet then
    local mats, useful, outgrown = 0, 0, 0
    for id in pairs(all) do
      if IsMat(id) then
        mats = mats + 1
        if usable[id] then useful = useful + 1 elseif old[id] then outgrown = outgrown + 1 end
      end
    end
    Print(string.format("%s: read %d recipes. %d mats useful, %d outgrown, %d too high.",
      ProfName(line), count, useful, outgrown, mats - useful - outgrown))
  end
  if ns.RefreshPopout then Safely("menu refresh", ns.RefreshPopout) end
  if ns.UpdateProfButton then Safely("profession panel", RefreshProfPanel) end
end

-- Has any profession you sort been read yet?
function AnyScanned()
  for line, d in pairs(cdb.prof or {}) do if d.scanned and ProfOn(line) then return true end end
  return false
end

function QueueScan()
  if scanPending then return end
  scanPending = true
  C_Timer.After(0.5, function() scanPending = false; Scan() end)
end

ns.stamps = ns.stamps or {}
ns.stamps["Core/Scan.lua"] = "3.0.11"
