-- Tradekeeper by generalwrex. Created 2026-11-28.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Professions/Tailoring.lua
-- Tailoring: skill line, tab, tools and vendor reagents.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

-- Thread and dyes are shared with Leatherworking (one list is enough).
AddProfession(197, {
  name = "Tailoring",
  icon = "Interface\\Icons\\Trade_Tailoring",
  order = 2,       -- tab position in the menu
  formula = 2,     -- Recipe item subclass for its patterns
  word = "pattern",
  what = "Cloth, bolts, thread and dyes: what your patterns use comes out, outgrown cloth goes in.",
  tools = {},
  camp = {
    279972, -- Faction Banner, Horde (20)
    279973, -- Faction Banner, Alliance (20)
    279943, -- Spinning Wheel (140)
    279959, -- Loom (300)
  },
  vendor = {
    2320, -- Coarse Thread
    2321, -- Fine Thread
    4291, -- Silken Thread
    8343, -- Heavy Silken Thread
    14341, -- Rune Thread
    2324, -- Bleach
    2325, -- Black Dye
    2604, -- Red Dye
    2605, -- Green Dye
    4340, -- Gray Dye
    4341, -- Yellow Dye
    4342, -- Purple Dye
    6260, -- Blue Dye
    6261, -- Orange Dye
    10290, -- Pink Dye
  },
})

ns.stamps = ns.stamps or {}
ns.stamps["Professions/Tailoring.lua"] = "3.0.11"
