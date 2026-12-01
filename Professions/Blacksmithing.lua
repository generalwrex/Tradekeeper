-- Tradekeeper by generalwrex. Created 2026-11-28.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Professions/Blacksmithing.lua
-- Blacksmithing: skill line, tab, tools and vendor reagents.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

AddProfession(164, {
  name = "Blacksmithing",
  icon = "Interface\\Icons\\Trade_BlackSmithing",
  order = 4,       -- tab position in the menu
  formula = 4,     -- Recipe item subclass for its planss
  word = "plans",
  what = "Bars, stones, flux and gems: what your plans use comes out, old metals go in.",
  tools = {
    5956, -- Blacksmith Hammer
  },
  camp = {
    279944, -- Sharpening Wheel (20)
    279988, -- Anvil (140)
    279955, -- Master Forge (300)
  },
  vendor = {
    2880, -- Weak Flux
    3466, -- Strong Flux
  },
})

ns.stamps = ns.stamps or {}
ns.stamps["Professions/Blacksmithing.lua"] = "3.0.11"
