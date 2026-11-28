-- Stockkeeper by generalwrex. Created 2026-11-27.
-- Read the LICENSE file before using any of this code.
-- Stockkeeper: Professions/Enchanting.lua
-- Enchanting: mat list, runed rods, max-level mats, skill.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

------------------------------------------------------------------------
-- Known mats: [itemID] = { min, max }  (fallback ranges, before a scan)
-- Any item the game lists as an Enchanting trade good also counts as a mat.
------------------------------------------------------------------------
MATS = {
  -- Vanilla (Forever caps at 300; 301 = never outgrown)
  [10940] = { 1,   175 }, -- Strange Dust
  [10938] = { 1,   110 }, -- Lesser Magic Essence
  [10939] = { 75,  150 }, -- Greater Magic Essence
  [10978] = { 70,  150 }, -- Small Glimmering Shard
  [11082] = { 150, 200 }, -- Greater Astral Essence
  [10998] = { 120, 180 }, -- Lesser Astral Essence
  [11083] = { 120, 200 }, -- Soul Dust
  [11084] = { 120, 185 }, -- Large Glimmering Shard
  [11138] = { 155, 210 }, -- Small Glowing Shard
  [11139] = { 175, 225 }, -- Large Glowing Shard
  [11137] = { 175, 250 }, -- Vision Dust
  [11134] = { 175, 235 }, -- Lesser Mystic Essence
  [11135] = { 200, 250 }, -- Greater Mystic Essence
  [11177] = { 200, 260 }, -- Small Radiant Shard
  [11178] = { 225, 275 }, -- Large Radiant Shard
  [11176] = { 225, 285 }, -- Dream Dust
  [11174] = { 225, 275 }, -- Lesser Nether Essence
  [11175] = { 250, 290 }, -- Greater Nether Essence
  [16204] = { 265, 301 }, -- Illusion Dust
  [16202] = { 265, 301 }, -- Lesser Eternal Essence
  [16203] = { 280, 301 }, -- Greater Eternal Essence
  [14343] = { 275, 301 }, -- Small Brilliant Shard
  [14344] = { 285, 301 }, -- Large Brilliant Shard
  [20725] = { 290, 301 }, -- Nexus Crystal
}
ns.MATS = MATS

-- Runed enchanting rods, lowest to highest. A rod is only banked once you own a higher one.
RODS = {
  [6218]  = 1, -- Runed Copper Rod
  [6339]  = 2, -- Runed Silver Rod
  [11130] = 3, -- Runed Golden Rod
  [11145] = 4, -- Runed Truesilver Rod
  [16207] = 5, -- Runed Arcanite Rod
}
ns.RODS = RODS

-- Max-level (artisan) mats, kept in bags when "Keep max-level mats" is on
TOP_MATS = {
  [16204] = true, -- Illusion Dust
  [16202] = true, -- Lesser Eternal Essence
  [16203] = true, -- Greater Eternal Essence
  [14343] = true, -- Small Brilliant Shard
  [14344] = true, -- Large Brilliant Shard
  [20725] = true, -- Nexus Crystal
}

-- Starting blacklist: never moved. Seeded once; you can remove any of these.
DEFAULT_BLACKLIST = {
  20744, -- Minor Wizard Oil
  20746, -- Lesser Wizard Oil
  20750, -- Wizard Oil
  20749, -- Brilliant Wizard Oil
  20745, -- Minor Mana Oil
  20747, -- Lesser Mana Oil
  20748, -- Brilliant Mana Oil
}

------------------------------------------------------------------------
-- Enchanting skill
------------------------------------------------------------------------
ENCHANTING_LINE = 333

function GetEnchantingSkill()
  if GetProfessions and GetProfessionInfo then
    local p1, p2 = GetProfessions()
    for _, idx in pairs({ p1 or false, p2 or false }) do
      if idx then
        local _, _, rank, maxRank, _, _, skillLine = GetProfessionInfo(idx)
        if skillLine == ENCHANTING_LINE then return rank, maxRank end
      end
    end
  end
  if GetNumSkillLines and GetSkillLineInfo then
    local wanted = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(7411))
      or (GetSpellInfo and GetSpellInfo(7411)) or "Enchanting"
    for i = 1, GetNumSkillLines() do
      local name, header, _, rank, _, _, maxRank = GetSkillLineInfo(i)
      if not header and name == wanted then return rank, maxRank end
    end
  end
end

-- highest rod tier you own (bags + bank if open), set before deciding

function FindBestRod(includeBank)
  local best
  local lists = { BagIDs() }
  if includeBank then lists[2] = BankIDs() end
  for _, list in ipairs(lists) do
    for _, bag in ipairs(list) do
      for slot = 1, (GetNumSlots(bag) or 0) do
        local tier = RODS[GetItemIDAt(bag, slot) or 0]
        if tier and (not best or tier > best) then best = tier end
      end
    end
  end
  return best
end

ns.stamps = ns.stamps or {}
ns.stamps["Professions/Enchanting.lua"] = "2.9.9"
