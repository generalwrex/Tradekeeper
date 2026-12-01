-- Tradekeeper by generalwrex. Created 2026-11-28.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Professions/Engineering.lua
-- Engineering: skill line, tab, tools and vendor reagents.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

AddProfession(202, {
  name = "Engineering",
  icon = "Interface\\Icons\\Trade_Engineering",
  order = 6,       -- tab position in the menu
  formula = 3,     -- Recipe item subclass for its schematics
  word = "schematic",
  what = "Bars, parts, powders and gems: what your schematics use comes out, old parts go in.",
  tools = {
    6219, -- Arclight Spanner
    10498, -- Gyromatic Micro-Adjustor
  },
  camp = {
    279950, -- Reagent Bot (20)
    279949, -- Repair Bot (140)
    279989, -- Anarchist's Workbench (300)
  },
  vendor = {},
})

ns.stamps = ns.stamps or {}
ns.stamps["Professions/Engineering.lua"] = "3.0.11"
