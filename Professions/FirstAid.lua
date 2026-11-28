-- Tradekeeper by generalwrex. Created 2026-11-28.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Professions/FirstAid.lua
-- First Aid: skill line, tab, tools and vendor reagents.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

AddProfession(129, {
  name = "First Aid",
  icon = "Interface\\Icons\\Spell_Holy_SealOfSacrifice",
  order = 8,       -- tab position in the menu
  formula = 7,     -- Recipe item subclass for its manuals
  word = "manual",
  what = "Cloth, spices and curative mats: what your bandages and potions use comes out.",
  tools = {},
  vendor = {},
})

ns.stamps = ns.stamps or {}
ns.stamps["Professions/FirstAid.lua"] = "3.0.2"
