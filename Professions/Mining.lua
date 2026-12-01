-- Tradekeeper by generalwrex. Created 2026-11-28.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Professions/Mining.lua
-- Mining (gathering): skill line, tab, tools and camp objects.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

-- Smelting has a recipe window, so it gets read like the others (no tab).
AddProfession(186, {
  name = "Mining",
  icon = "Interface\\Icons\\Trade_Mining",
  gathering = true,
  order = 9,      -- tab position in the menu (after the crafting ones)
  what = "Ore, bars and stone: what your smelting uses comes out, outgrown ore goes in.",
  tools = {
    2901, -- Mining Pick
  },
  camp = {
    279960, -- Lodestone (20)
    279948, -- Rock Garden (140)
    279952, -- Molten Foundry (300)
  },
})

ns.stamps = ns.stamps or {}
ns.stamps["Professions/Mining.lua"] = "3.0.11"
