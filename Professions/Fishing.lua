-- Tradekeeper by generalwrex. Created 2026-11-28.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Professions/Fishing.lua
-- Fishing (gathering): skill line, tab, tools and camp objects.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

-- Poles are tools: never moved, never in the ledger.
AddProfession(356, {
  name = "Fishing",
  icon = "Interface\\Icons\\Trade_Fishing",
  gathering = true,
  order = 12,      -- tab position in the menu (after the crafting ones)
  what = "Fish and lures: what your recipes use comes out, the rest goes in.",
  formula = 9,     -- Recipe item subclass for fishing recipes
  tools = {
    6256, -- Fishing Pole
    6365, -- Strong Fishing Pole
    6366, -- Darkwood Fishing Pole
    6367, -- Big Iron Fishing Pole
    12225, -- Blump Family Fishing Pole
    19022, -- Nat Pagle's Extreme Angler FC-5000
    19970, -- Arcanite Fishing Pole
  },
  camp = {
    279967, -- Fish Bowl (20)
    279965, -- Fishing Rack (140)
    279966, -- Fishing Hut (300)
  },
})

ns.stamps = ns.stamps or {}
ns.stamps["Professions/Fishing.lua"] = "3.0.12"
