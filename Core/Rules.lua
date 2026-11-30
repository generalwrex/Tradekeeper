-- Tradekeeper by generalwrex. Created 2026-11-27.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Core/Rules.lua
-- Decides where each mat goes: bags, bank or left alone.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

------------------------------------------------------------------------
-- Decide where a mat belongs: "bags", "bank", or nil (leave it)
------------------------------------------------------------------------
function GetRange(id)
  return db.ranges[id] or MATS[id]
end

-- forceBankAll: set for a one-time "bank everything" run
-- forceRestore: set while putting back what "bank all" stored

-- skill: your Enchanting skill (used by Enchanting's own rules and its fallback ranges)
function Decide(id, skill)
  skill = skill or GetProfSkill(ENCHANTING_LINE) or 0
  local o = db.overrides[id]
  if o == "ignore" then return nil, "ignored" end
  if o == "bags" or o == "bank" then return o, "your rule" end
  if TOOLS[id] then return db.bankTools and "bank" or nil, "profession tool (Forever doesn't need it in your bags)" end
  if forceRestore then
    return (cdb.stashed[id] or 0) > 0 and "bags" or nil, "stored by bank all"
  end
  if forceBankAll and not RODS[id] then return "bank", "bank all" end
  if cdb.stock and cdb.stock[id] then return nil, "stock target: keep " .. cdb.stock[id] .. " in bags" end
  local alwaysBank = AllPS(id, "bankAll")
  if alwaysBank and not RODS[id] then return "bank", "always bank all is on" end
  if PS(ENCHANTING_LINE, "keepTopMats") and TOP_MATS[id] then return "bags", "max-level mat" end
  if RODS[id] then
    if bestRod and RODS[id] < bestRod then
      return (PS(ENCHANTING_LINE, "bankOldRods") or alwaysBank or forceBankAll) and "bank" or nil, "you have a better rod"
    end
    return "bags", "your best rod"
  end
  if IsFormula(id) then
    local req, known, line = FormulaInfo(id)
    local pname = line and ProfName(line) or "that profession"
    local word = IsBlueprint(id) and "blueprint" or RecipeWord(line)
    if known then return nil, word .. " you already know" end
    local have = line and GetProfSkill(line) or 0
    if req and have < req then
      return PS(line, "bankFormulas") and "bank" or nil, pname .. " " .. word .. " needs " .. req
    end
    return PS(line, "withdrawUsable") and "bags" or nil, pname .. " " .. word .. " you can learn"
  end
  -- Vendor reagents stay in bags for professions that use them (if that's on)
  if VENDOR_REAGENTS[id] then
    for pline, d in pairs(cdb.prof or {}) do
      if ProfOn(pline) and d.all[id] and PS(pline, "keepVendor") then
        return "bags", "vendor reagent for " .. ProfName(pline)
      end
    end
  end
  -- Each profession that uses it has its say (with its own settings)
  local usable, old, high = {}, {}, {}
  for pline, d in pairs(cdb.prof or {}) do
    if ProfOn(pline) and d.all[id] then
      if d.usable[id] then usable[#usable + 1] = pline
      elseif d.old[id] then old[#old + 1] = pline
      else high[#high + 1] = pline end
    end
  end
  local function All(list, key) for _, l in ipairs(list) do if not PS(l, key) then return false end end return true end
  if #usable > 0 then
    for _, l in ipairs(usable) do
      if PS(l, "withdrawUsable") then return "bags", "used by your " .. ProfName(l) .. " recipes" end
    end
    return nil, "used by your recipes (taking out is off)"
  elseif #old > 0 then
    return All(old, "depositOutgrown") and "bank" or nil, "only in gray recipes"
  elseif #high > 0 then
    return All(high, "depositAbove") and "bank" or nil, "not in any recipe you know yet"
  end
  -- Enchanting before its first scan: rough skill ranges
  local d = cdb.prof and cdb.prof[ENCHANTING_LINE]
  if d and d.scanned then return nil end
  local r = GetRange(id)
  if not r then return nil end
  if skill < r[1] then
    return PS(ENCHANTING_LINE, "depositAbove") and "bank" or nil, "above your skill (" .. r[1] .. ")"
  elseif skill >= r[2] then
    return PS(ENCHANTING_LINE, "depositOutgrown") and "bank" or nil, "outgrown (" .. r[2] .. ")"
  else
    return PS(ENCHANTING_LINE, "withdrawUsable") and "bags" or nil, "usable"
  end
end

ns.stamps = ns.stamps or {}
ns.stamps["Core/Rules.lua"] = "3.0.10"
