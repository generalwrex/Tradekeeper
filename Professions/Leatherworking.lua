-- Tradekeeper by generalwrex. Created 2026-11-28.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Professions/Leatherworking.lua
-- Leatherworking: skill line, tab, tools and vendor reagents.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

-- Thread and dyes are listed in Tailoring.lua.
AddProfession(165, {
  name = "Leatherworking",
  icon = "Interface\\Icons\\Trade_LeatherWorking",
  order = 3,       -- tab position in the menu
  formula = 1,     -- Recipe item subclass for its patterns
  word = "pattern",
  what = "Leather, hides, salt and thread: what your patterns use comes out, old leather goes in.",
  tools = {},
  camp = {
    279978, -- Camp Tent (20)
    279941, -- Tanning Rack (125)
    279945, -- Sewing Machine (300)
  },
  vendor = {
    4289, -- Salt
  },
})

ns.stamps = ns.stamps or {}
ns.stamps["Professions/Leatherworking.lua"] = "3.0.11"
