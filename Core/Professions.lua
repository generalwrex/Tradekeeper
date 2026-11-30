-- Tradekeeper by generalwrex. Created 2026-11-27.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Core/Professions.lua
-- Shared profession logic. Each profession's own data is in Professions\.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

-- Camping (Forever): every profession, gathering ones too, crafts camp objects;
-- their reagents come from the recipe scan like any other recipe, Blueprints
-- are recognized in Core/Scan.lua (FormulaLine), camping wood is in Cooking.lua.
-- Every profession has its own file in Professions\ and registers itself
-- here with AddProfession. These tables are built from those files.
PROFESSIONS = {}     -- [skillLine] = { name, icon, formula, what, order, gathering }
PROF_ORDER = {}      -- skill lines that get a tab in the menu, in tab order
RECIPE_WORD = {}     -- [skillLine] = what it calls its recipe items
FORMULA_LINE = {}    -- Recipe item subclass -> skill line
TOOLS = {}           -- profession tools: never moved, unless "Bank profession tools" is on
                     -- (Forever doesn't need them in your bags)
CAMP_ITEMS = {}      -- camping objects and campfire kits: never moved either
VENDOR_REAGENTS = {} -- vendor-bought reagents: with "Keep vendor reagents" on, they stay in your bags

-- Settings that only belong to some professions: { key, label, tooltip, perProf }
PROF_SPECIAL = {
  default = {
    { "keepVendor", "Keep vendor reagents", "Thread, vials, flux, salt, spices, dyes and bleach stay in your bags, even when outgrown.", true },
  },
}

-- def: name, icon, order (tab position; none = no tab), formula (Recipe
-- item subclass), word (what its recipe items are called), what (tab tooltip),
-- tools, camp and vendor (item ID lists), special (its own settings), gathering
function AddProfession(line, def)
  PROFESSIONS[line] = { name = def.name, icon = def.icon, formula = def.formula, what = def.what,
    order = def.order, gathering = def.gathering }
  if def.word then RECIPE_WORD[line] = def.word end
  if def.formula then FORMULA_LINE[def.formula] = line end
  for _, id in ipairs(def.tools or {}) do TOOLS[id] = true end
  for _, id in ipairs(def.camp or {}) do CAMP_ITEMS[id] = line end
  for _, id in ipairs(def.vendor or {}) do VENDOR_REAGENTS[id] = true end
  if def.special then PROF_SPECIAL[line] = def.special end
  if def.order then
    PROF_ORDER[#PROF_ORDER + 1] = line
    table.sort(PROF_ORDER, function(a, b) return PROFESSIONS[a].order < PROFESSIONS[b].order end)
  end
end

function RecipeWord(line) return RECIPE_WORD[line] or "recipe" end

-- Never mats, never in the ledger, even if a recipe somewhere lists them.
-- Add to this when something odd shows up.
NOT_MATS = {
  [6948] = true,   -- Hearthstone
  [6265] = true,   -- Soul Shard
  [5060] = true,   -- Thieves' Tools
  [5175] = true, [5176] = true, [5177] = true, [5178] = true, -- shaman totems
}

function SpecialFor(line) return PROF_SPECIAL[line] or PROF_SPECIAL.default end

-- Your professions, primary and secondary: { [skillLine] = { name, rank, max } }
function MyProfessions()
  local out = {}
  if GetProfessions and GetProfessionInfo then
    for _, idx in pairs({ GetProfessions() }) do
      if idx then
        local name, _, rank, maxRank, _, _, line = GetProfessionInfo(idx)
        if line then out[line] = { name = name, rank = rank, max = maxRank } end
      end
    end
  end
  -- Secondary skills the list above may leave out (First Aid on newer clients):
  -- ask the skill line itself
  if C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID then
    for line in pairs(PROFESSIONS) do
      if not out[line] then
        local info = Try(C_SkillInfo.GetSkillLineInfoByID, line)
        if type(info) == "table" and (info.maxRank or 0) > 0 then
          out[line] = { name = info.name or PROFESSIONS[line].name, rank = info.rank or 0, max = info.maxRank }
        end
      end
    end
  end
  return out
end

function KnowsProfession(line) return MyProfessions()[line] ~= nil end

function GetProfSkill(line)
  local p = MyProfessions()[line]
  if p then return p.rank, p.max end
end

function ProfName(line)
  local p = MyProfessions()[line]
  return (p and p.name) or (PROFESSIONS[line] and PROFESSIONS[line].name) or ("Profession " .. tostring(line))
end

-- Profession settings are per character: two characters with the same profession may use it
-- differently. They're kept in the account's saved data under each character's name, so one
-- character can copy another's (only when you ask):
--   db.charSettings["First Surname-Realm"] = { prof = { [line] = { key = value } }, on = { [line] = false } }
-- A character's first time here starts from the settings shared by everyone before 3.0.9.
local function Copy(t)
  if type(t) ~= "table" then return t end
  local c = {}
  for k, v in pairs(t) do c[k] = Copy(v) end
  return c
end
CopyDeep = Copy

function MySettings(key)
  db.charSettings = db.charSettings or {}
  key = key or CharKey()
  local s = db.charSettings[key]
  if not s then
    s = { prof = Copy(db.profSettings or {}), on = Copy(db.profOn or {}) }
    db.charSettings[key] = s
  end
  s.prof, s.on = s.prof or {}, s.on or {}
  return s
end

-- Is Tradekeeper sorting this profession's mats? (you have it and didn't turn it off)
function ProfOn(line)
  return MySettings().on[line] ~= false
end

function SetProfOn(line, on)
  MySettings().on[line] = (not on) and false or nil
end

-- A setting for one profession on this character: its own value if set, else the default
function PS(line, key)
  local s = line and MySettings().prof[line]
  if s and s[key] ~= nil then return s[key] end
  return db[key]
end

function SetPS(line, key, value)
  local mine = MySettings().prof
  mine[line] = mine[line] or {}
  mine[line][key] = value
end

-- Your other characters that have their own settings for this profession: { { key, name } }
function OtherCharsWithSettings(line)
  local list, me = {}, CharKey()
  for key, s in pairs(db.charSettings or {}) do
    if key ~= me and type(s) == "table" and type(s.prof) == "table" and s.prof[line] and next(s.prof[line]) then
      list[#list + 1] = { key = key, name = (key:gsub("%-[^%-]*$", "")) }
    end
  end
  table.sort(list, function(a, b) return a.name < b.name end)
  return list
end

-- Copy another character's settings for one profession onto this character
function CopyProfSettings(fromKey, line)
  local src = db.charSettings and db.charSettings[fromKey]
  if not (src and src.prof and src.prof[line]) then return false end
  local me = MySettings()
  me.prof[line] = Copy(src.prof[line])
  me.on[line] = src.on and src.on[line]
  Print(("Copied %s's %s settings."):format((fromKey:gsub("%-[^%-]*$", "")), ProfName(line)))
  return true
end

-- Every setting that's kept per profession
PER_PROF_KEYS = { "auto", "withdrawUsable", "depositAbove", "depositOutgrown", "bankFormulas",
  "allReagents", "bankAll", "getMatsButton", "useGuildBank", "guildOutgrown", "guildAbove", "keepVendor", "keepTopMats", "bankOldRods" }

-- Copies one profession's settings to every profession on this character
function ApplyToAll(from)
  if not from then return end
  for _, key in ipairs(PER_PROF_KEYS) do
    local v = PS(from, key) and true or false
    for _, line in ipairs(PROF_ORDER) do
      if line ~= from then SetPS(line, key, v) end
    end
  end
  Print(ProfName(from) .. "'s settings now apply to every profession.")
end

-- Which of your sorted professions use this item (reagent, recipe item, or rod)
function ProfsFor(id)
  local out = {}
  for line, d in pairs(cdb.prof or {}) do
    if ProfOn(line) and d.all and d.all[id] then out[#out + 1] = line end
  end
  local fl = FormulaLine and FormulaLine(id)
  if fl and ProfOn(fl) then out[#out + 1] = fl end
  if #out == 0 and ProfOn(333) and ((MATS and MATS[id]) or (RODS and RODS[id]) or db.ranges[id]) then
    out[1] = 333
  end
  return out
end

-- True when every profession that uses it agrees on this setting
function AllPS(id, key)
  local lines = ProfsFor(id)
  if #lines == 0 then return false end
  for _, l in ipairs(lines) do if not PS(l, key) then return false end end
  return true
end

-- True when any profession that uses it has this setting on
function AnyPS(id, key)
  for _, l in ipairs(ProfsFor(id)) do if PS(l, key) then return true end end
  return false
end

-- Saved scan for one profession on this character
function ProfData(line)
  cdb.prof = cdb.prof or {}
  local d = cdb.prof[line]
  if not d then
    d = { usable = {}, old = {}, all = {}, made = {} }
    cdb.prof[line] = d
  end
  return d
end

ns.stamps = ns.stamps or {}
ns.stamps["Core/Professions.lua"] = "3.0.10"
