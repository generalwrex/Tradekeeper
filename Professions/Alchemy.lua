-- Tradekeeper by generalwrex. Created 2026-11-28.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Professions/Alchemy.lua
-- Alchemy: skill line, tab, tools and vendor reagents.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

AddProfession(171, {
  name = "Alchemy",
  icon = "Interface\\Icons\\Trade_Alchemy",
  order = 5,       -- tab position in the menu
  formula = 6,     -- Recipe item subclass for its recipes
  word = "recipe",
  what = "Herbs and vials: what your recipes use comes out, outgrown herbs go in.",
  tools = {}, -- Philosopher's Stone is an upgradable trinket on Forever, not a tool
  camp = {
    279956, -- Mana Well (20)
    279970, -- Fermenter (140)
    279990, -- Alchemy Laboratory (300)
  },
  vendor = {
    3371, -- Empty Vial
    3372, -- Leaded Vial
    8925, -- Crystal Vial
    18256, -- Imbued Vial
  },
})

ns.stamps = ns.stamps or {}
ns.stamps["Professions/Alchemy.lua"] = "3.0.12"
