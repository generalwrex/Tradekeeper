-- Tradekeeper by generalwrex. Created 2026-11-27.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Core/Init.lua
-- Settings, saved data, chat output and safe calls.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

-- Some game functions look up mixins (ColorMixin and friends) in the caller's
-- own namespace without falling back to the globals, so keep copies here.
for key, value in pairs(_G) do
  if type(key) == "string" and key:sub(-5) == "Mixin" and type(value) == "table" then rawset(ns.env, key, value) end
end

-- Call a game function from the normal global namespace (for APIs that build
-- mixin objects, like tooltip data)
-- (No tail calls here: a tail call drops this function from the stack, and
-- the game would see our namespace as the caller again.)
local runGlobal = function(fn, ...)
  local r = { fn(...) }
  return unpack(r, 1, table.maxn(r))
end
setfenv(runGlobal, _G)
function InGlobal(fn, ...)
  local r = { runGlobal(fn, ...) }
  return unpack(r, 1, table.maxn(r))
end

-- About: who made it, where to find them, who helped
AUTHOR = "Natop (generalwrex)"
AUTHOR_CHARACTER = "Archmage Naage"
-- Everyone who helped, and what for: { "Name", "what they did" }
CREDITS = {
}

function AboutText()
  local lines = {
    IconTag(16) .. " |cffffd100Tradekeeper|r " .. VERSION .. " by |cffffffff" .. AUTHOR .. "|r",
    "In game: |cff69ccf0" .. AUTHOR_CHARACTER .. "|r (PvE). Say hi!",
    "Part of the Keeper family, with Scrollkeeper.",
  }
  local newest = NewestVersionHeard and NewestVersionHeard()
  if newest then lines[#lines + 1] = "|cff40ff40A newer version is out: " .. newest .. "|r" end
  if #CREDITS > 0 then
    lines[#lines + 1] = " "
    lines[#lines + 1] = "|cffffd100Thanks to|r"
    for _, c in ipairs(CREDITS) do lines[#lines + 1] = "  |cffffffff" .. c[1] .. "|r - " .. c[2] end
  end
  return table.concat(lines, "\n")
end

DEFAULTS = {
  auto = true,            -- swap automatically when the bank opens
  depositAbove = true,    -- bank mats above your skill
  depositOutgrown = true, -- bank mats you've outgrown
  withdrawUsable = true,  -- pull usable mats out of the bank
  allReagents = true,     -- also move non-dust reagents used by Enchanting recipes
  bankOldRods = true,     -- bank a runed rod once you own a higher one
  bankFormulas = true,    -- bank Enchanting formulas you can't learn yet
  useReagentBag = true,   -- withdraw into the reagent bag / enchanting bags first
  useNormalBags = true,   -- overflow into normal bags when those are full
  keepFree = 2,           -- never fill your normal bags below this many free slots
  tidyBags = true,        -- move usable mats from normal bags into the reagent bag
  stackBags = true,       -- merge half-stacks of the same mat in your bags
  profOn = {},            -- before 3.0.9 (shared): a character's first time starts from it
  keepVendor = true,      -- vendor reagents (thread, vials, flux...) stay in bags
  profSettings = {},      -- before 3.0.9 (shared): a character's first time starts from it
  charSettings = {},      -- per character: ["First Surname-Realm"] = { prof = { [line] = {...} }, on = { [line] = false } }
  profCache = {},         -- [skillLine] = { all = {}, made = {} }: what its recipes use/make, from any of your characters
  barProf = 333,          -- which profession the menu's skill bar shows
  ledgerTooltip = true,   -- show your characters' counts in item tooltips
  chars = {},             -- Keeper's Ledger: [Name-Realm] = { class, bags = {}, bank = {} }
  keepTopMats = false,    -- always keep max-level mats in bags
  bankAll = false,        -- bank every mat (keeps your best runed rod)
  bankBags = {},          -- [bank tab index, 1 = first] = true; empty = any bank tab
  bankOverflow = true,    -- use other bank bags when your picked ones are full
  getMatsButton = true,   -- Get Mats button on profession windows
  matchBankBg = true,     -- menu uses the bank window's background art (Classic)
  theme = "classic",      -- "classic" or "modern"
  useGuildBank = true,    -- Get Mats may take from the guild bank too
  button = true,          -- show the tab on the bank window
  profTab = true,         -- show the tab on profession windows
  moduleLedger = true,    -- modules (Settings, Modules): see MODULES below
  moduleMarks = true,
  moduleLayout = true,
  moduleGetMats = true,
  moduleGuild = true,
  guildStock = true,      -- guild bank button tops stock targets up from the open tab
  guildOutgrown = true,   -- guild bank button deposits outgrown mats (per profession)
  guildAbove = true,      -- guild bank button deposits too-high mats (per profession)
  sellTooltip = true,     -- show your sell / destroy marks in tooltips
  vendorAsk = true,       -- at a vendor, open the vendor list when your vendor areas have something
  tidyAfterCleanup = true, -- the game's Clean Up Bags is followed by Tidy (painted areas, pins)
  layoutPaintBags = true, -- opening Layout starts painting right on your bags (game bags, Bagnon)
  bagCategories = true,   -- BetterBags: add "<Profession> mats", "To sell" and "To destroy" categories
  bagClickMenu = true,    -- Ctrl + Alt + right-click a bag item: Tradekeeper's item menu
  quiet = false,          -- hide the summary message
  allProfTabs = false,    -- menu shows tabs for professions you don't have too
  bankTools = false,      -- bank profession tools (Forever doesn't need them in your bags)
  showErrors = false,     -- also mention errors in chat (always saved for /tk bug)
  -- mode = "simple" | "advanced": picked in the setup (nil until then = everything shows)
  tourSeen = false,       -- the tour was shown (or skipped)
  overrides = {},         -- [itemID] = "bags" | "bank"
  blacklist = {},         -- [itemID] = true, never moved
  forSale = {},           -- [itemID] = true, marked to sell (sold at a vendor when you click Sell)
  toDestroy = {},         -- [itemID] = true, marked to destroy (only when you click Destroy)
  ranges = {},            -- [itemID] = { min, max } (your edits)
}

ICON = "Interface\\AddOns\\Tradekeeper\\Media\\Icon3"

-- Simple mode: fewer buttons and settings (everything still works through /tk commands)
function IsSimple() return db and db.mode == "simple" or false end

-- Modules: the parts you can switch off in Settings (saved as db["module" .. key] = false).
-- Off = its windows, buttons, tooltips and commands go away. Sorting itself is never a module.
MODULES = {
  { "Ledger", "Keeper's Ledger", "Your mats across characters, and their counts in item tooltips. Stock targets keep working (the menu and /tk keep)." },
  { "Marks", "Vendor areas", "To vendor and To destroy areas, and the vendor list that opens at vendors (sell or destroy what's in them, you confirm first)." },
  { "Layout", "Paint my bags", "Painting where things go in your bags and bank (areas, pins, Tidy). Off: things just go to free slots." },
  { "GetMats", "Get Mats", "The Get Mats button and count on profession windows." },
  { "Guild", "Guild bank", "The Tradekeeper tab and menu on the guild bank." },
}
function ModuleOn(key) return not (db and db["module" .. key] == false) end
-- For commands and buttons: true when the module is on, otherwise says it's off and returns false
function NeedModule(key)
  if ModuleOn(key) then return true end
  for _, m in ipairs(MODULES) do
    if m[1] == key then Print(m[2] .. " is turned off (Settings, Modules).") end
  end
  return false
end
function IconTag(size) return "|T" .. ICON .. ":" .. (size or 14) .. "|t" end
ns.IconTag = IconTag
PREFIX = IconTag(14) .. " |cff9d7cffTradekeeper:|r "
function Print(msg) print(PREFIX .. msg) end

VERSION = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version"))
  or (GetAddOnMetadata and GetAddOnMetadata(ADDON, "Version")) or "?"

------------------------------------------------------------------------
-- Safe calls
------------------------------------------------------------------------

-- Call a game function that may not exist. Returns nil on any failure.
function Try(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d, e, f, g = pcall(fn, ...)
  if ok then return a, b, c, d, e, f, g end
end
ns.Try = Try

-- Run one of our own functions. If it breaks, save the error (for /tk bug)
-- and tell the player once.
shownErrors = {}

-- Save an error for /tk bug (and say so in chat only if that's turned on)
function RecordError(label, err)
  err = tostring(err)
  if TradekeeperDB then
    TradekeeperDB.errors = TradekeeperDB.errors or {}
    local list = TradekeeperDB.errors
    list[#list + 1] = { at = time(), where = tostring(label), error = err }
    while #list > 30 do table.remove(list, 1) end
  end
  if TradekeeperDB and TradekeeperDB.showErrors and not shownErrors[err] then
    shownErrors[err] = true
    Print("|cffff5555error in " .. tostring(label) .. ":|r " .. err .. " |cff999999(/tk bug to report)|r")
  end
end

-- Run one of our own functions. Anything that breaks goes to our grabber
-- (/tk bug), not the game's error window: thrown errors via pcall, and
-- errors the game reports while our code runs via a borrowed error handler.
local depth = 0
function Safely(label, fn, ...)
  local prev
  if depth == 0 and geterrorhandler and seterrorhandler then
    prev = geterrorhandler()
    pcall(seterrorhandler, function(msg) RecordError(label, msg) end)
  end
  depth = depth + 1
  local ok, err = pcall(fn, ...)
  depth = depth - 1
  if prev then pcall(seterrorhandler, prev) end
  if ok then return true end
  RecordError(label, err)
  return false
end
ns.Safely = Safely

ns.stamps = ns.stamps or {}
ns.stamps["Core/Init.lua"] = "3.0.11"
