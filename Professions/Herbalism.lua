-- Tradekeeper by generalwrex. Created 2026-11-28.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Professions/Herbalism.lua
-- Herbalism (gathering): skill line and tools.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

AddProfession(182, {
  name = "Herbalism",
  icon = "Interface\\Icons\\Spell_Nature_NatureTouchGrow",
  gathering = true,  -- no tab in the menu
  tools = {},
})

ns.stamps = ns.stamps or {}
ns.stamps["Professions/Herbalism.lua"] = "3.0.2"
