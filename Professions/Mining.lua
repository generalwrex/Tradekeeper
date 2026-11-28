-- Tradekeeper by generalwrex. Created 2026-11-28.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Professions/Mining.lua
-- Mining (gathering): skill line and tools.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

-- Smelting has a recipe window, so it gets read like the others (no tab).
AddProfession(186, {
  name = "Mining",
  icon = "Interface\\Icons\\Trade_Mining",
  gathering = true,  -- no tab in the menu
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
ns.stamps["Professions/Mining.lua"] = "3.0.4"
