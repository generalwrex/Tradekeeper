-- Tradekeeper by generalwrex. Created 2026-11-28.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Professions/Cooking.lua
-- Cooking: skill line, tab, tools and vendor reagents.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

-- Cooking also builds the campfires for camping (Basic, Journeyman, Expert).
AddProfession(185, {
  name = "Cooking",
  icon = "Interface\\Icons\\INV_Misc_Food_15",
  order = 7,       -- tab position in the menu
  formula = 5,     -- Recipe item subclass for its recipes
  word = "recipe",
  what = "Meat, fish and spices: what your recipes use comes out, meat that only makes gray food goes in.",
  tools = {
    4471, -- Flint and Tinder
  },
  camp = {
    279981, -- Basic Campfire Kit (Cooking 1)
    279961, -- Journeyman Campfire Kit (Cooking 90)
    279974, -- Expert Campfire Kit (Cooking 200)
    279957, -- Cookie's Feast (140)
    279982, -- Iron Oven (300)
  },
  vendor = {
    2678, -- Mild Spices
    2692, -- Hot Spices
    3713, -- Soothing Spices
    159, -- Refreshing Spring Water
    1179, -- Ice Cold Milk
    4470, -- Simple Wood (Basic Campfire)
    11291, -- Star Wood (Journeyman Campfire, also runed rods)
    272941, -- Thick Logs (Expert Campfire, new in Forever)
  },
})

ns.stamps = ns.stamps or {}
ns.stamps["Professions/Cooking.lua"] = "3.0.11"
