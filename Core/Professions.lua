-- Stockkeeper by generalwrex. Created 2026-11-27.
-- Read the LICENSE file before using any of this code.
-- Stockkeeper: Core/Professions.lua
-- Every profession Stockkeeper knows: skill lines, names, icons, formula types, tools.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

-- Crafting professions shown as tabs, in tab order. formula = Recipe item subclass.
PROF_ORDER = { 333, 197, 165, 164, 171, 202, 185, 129 }
PROFESSIONS = {
  [333] = { name = "Enchanting", icon = "Interface\\Icons\\Trade_Engraving", formula = 8,
    what = "Dusts, essences, shards, runed rods and formulas." },
  [197] = { name = "Tailoring", icon = "Interface\\Icons\\Trade_Tailoring", formula = 2,
    what = "Cloth, bolts, thread and dyes: what your patterns use comes out, outgrown cloth goes in." },
  [165] = { name = "Leatherworking", icon = "Interface\\Icons\\Trade_LeatherWorking", formula = 1,
    what = "Leather, hides, salt and thread: what your patterns use comes out, old leather goes in." },
  [164] = { name = "Blacksmithing", icon = "Interface\\Icons\\Trade_BlackSmithing", formula = 4,
    what = "Bars, stones, flux and gems: what your plans use comes out, old metals go in." },
  [171] = { name = "Alchemy", icon = "Interface\\Icons\\Trade_Alchemy", formula = 6,
    what = "Herbs and vials: what your recipes use comes out, outgrown herbs go in." },
  [202] = { name = "Engineering", icon = "Interface\\Icons\\Trade_Engineering", formula = 3,
    what = "Bars, parts, powders and gems: what your schematics use comes out, old parts go in." },
  [185] = { name = "Cooking", icon = "Interface\\Icons\\INV_Misc_Food_15", formula = 5,
    what = "Meat, fish and spices: what your recipes use comes out, meat that only makes gray food goes in." },
  [129] = { name = "First Aid", icon = "Interface\\Icons\\Spell_Holy_SealOfSacrifice", formula = 7,
    what = "Cloth, spices and curative mats: what your bandages and potions use comes out." },
  -- Gathering skills with their own recipe windows (smelting, etc.): scanned, no tab
  [186] = { name = "Mining", icon = "Interface\\Icons\\Trade_Mining" },
}

-- What each profession calls its recipe items
RECIPE_WORD = { [333] = "formula", [197] = "pattern", [165] = "pattern", [164] = "plans",
  [171] = "recipe", [202] = "schematic", [185] = "recipe", [129] = "manual" }
function RecipeWord(line) return RECIPE_WORD[line] or "recipe" end

-- Recipe item subclass -> skill line
FORMULA_LINE = {}
for line, p in pairs(PROFESSIONS) do if p.formula then FORMULA_LINE[p.formula] = line end end

-- Tools: never moved (you need them in your bags to craft)
TOOLS = {
  [5956] = true,  -- Blacksmith Hammer
  [6219] = true,  -- Arclight Spanner
  [10498] = true, -- Gyromatic Micro-Adjustor
  [2901] = true,  -- Mining Pick
  [7005] = true,  -- Skinning Knife
  [4471] = true,  -- Flint and Tinder
  [9149] = true,  -- Philosopher's Stone
}

-- Never mats, never in the ledger, even if a recipe somewhere lists them.
-- Add to this when something odd shows up.
NOT_MATS = {
  [6948] = true,   -- Hearthstone
  [6265] = true,   -- Soul Shard
  [6256] = true,   -- Fishing Pole
  [6365] = true,   -- Strong Fishing Pole
  [6366] = true,   -- Darkwood Fishing Pole
  [6367] = true,   -- Big Iron Fishing Pole
  [12225] = true,  -- Blump Family Fishing Pole
  [19022] = true,  -- Nat Pagle's Extreme Angler FC-5000
  [19970] = true,  -- Arcanite Fishing Pole
  [5060] = true,   -- Thieves' Tools
  [5175] = true, [5176] = true, [5177] = true, [5178] = true, -- shaman totems
}

-- Vendor-bought reagents (thread, vials, flux, salt, spices, dyes...). With
-- "Keep vendor reagents" on, these stay in your bags for professions that use them.
VENDOR_REAGENTS = {
  [2320] = true, [2321] = true, [4291] = true, [8343] = true, [14341] = true, -- threads
  [4289] = true,                                                              -- Salt
  [3371] = true, [3372] = true, [8925] = true, [18256] = true,                -- vials
  [2880] = true, [3466] = true,                                               -- flux
  [2678] = true, [2692] = true, [3713] = true,                                -- spices
  [2324] = true, [2325] = true, [2604] = true, [2605] = true, [4340] = true, [4341] = true,
  [4342] = true, [6260] = true, [6261] = true, [10290] = true,                -- bleach and dyes
  [4470] = true, [159] = true, [1179] = true,                                 -- Simple Wood, waters, milk
}

-- Settings that only belong to some professions: { key, label, tooltip, perProf }
PROF_SPECIAL = {
  [333] = {
    { "keepTopMats", "Keep max-level", "Illusion Dust, Eternal Essences, Brilliant Shards and Nexus Crystals always stay in your bags.", true },
    { "bankOldRods", "Bank old rods", "Bank a runed rod once you own the next one up. Your best rod always stays.", true },
  },
  default = {
    { "keepVendor", "Keep vendor reagents", "Thread, vials, flux, salt, spices, dyes and bleach stay in your bags, even when outgrown.", true },
  },
}
function SpecialFor(line) return PROF_SPECIAL[line] or PROF_SPECIAL.default end

-- Your professions: { [skillLine] = { name, rank, max } }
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

-- Is Stockkeeper sorting this profession's mats? (you have it and didn't turn it off)
function ProfOn(line)
  return db.profOn[line] ~= false
end

-- A setting for one profession: its own value if set there, else the main one
function PS(line, key)
  local s = line and db.profSettings[line]
  if s and s[key] ~= nil then return s[key] end
  return db[key]
end

function SetPS(line, key, value)
  db.profSettings[line] = db.profSettings[line] or {}
  db.profSettings[line][key] = value
end

-- Every setting that's kept per profession
PER_PROF_KEYS = { "auto", "withdrawUsable", "depositAbove", "depositOutgrown", "bankFormulas",
  "allReagents", "bankAll", "getMatsButton", "useGuildBank", "guildOutgrown", "guildAbove", "keepVendor", "keepTopMats", "bankOldRods" }

-- Copies one profession's settings to every profession (and the defaults)
function ApplyToAll(from)
  if not from then return end
  for _, key in ipairs(PER_PROF_KEYS) do
    local v = PS(from, key) and true or false
    db[key] = v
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
ns.stamps["Core/Professions.lua"] = "2.9.9"
