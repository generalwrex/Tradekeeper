-- Tradekeeper by generalwrex. Created 2026-11-28.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Professions/Skinning.lua
-- Skinning (gathering): skill line, tab, tools and camp objects.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

AddProfession(393, {
  name = "Skinning",
  icon = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01",
  gathering = true,
  order = 11,      -- tab position in the menu (after the crafting ones)
  what = "Hides and leather: what your recipes use comes out, outgrown hides go in.",
  tools = {
    7005, -- Skinning Knife
  },
  camp = {
    279979, -- Camp Chair (20)
    279969, -- Field Guide (140)
    279938, -- Trapper's Workbench (300)
  },
})

ns.stamps = ns.stamps or {}
ns.stamps["Professions/Skinning.lua"] = "3.0.12"
