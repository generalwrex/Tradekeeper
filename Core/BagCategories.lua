-- Tradekeeper by generalwrex. Created 2026-12-01.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Core/BagCategories.lua
-- BetterBags groups your items by category instead of by bag slot, so painting slots makes no
-- sense there. Instead Tradekeeper hands BetterBags its own categories: each profession's mats
-- ("Tailoring mats"), and the items you marked to sell or to destroy. Optional (setting
-- bagCategories), and only when BetterBags is loaded; nothing here runs without it.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

local categories, contexts -- BetterBags' Categories and Context modules, once found
local pending

local function FindBetterBags()
  local ace = _G.LibStub and _G.LibStub("AceAddon-3.0", true)
  local bb = ace and ace:GetAddon("BetterBags", true)
  if not bb then return end
  return bb:GetModule("Categories", true), bb:GetModule("Context", true)
end

-- The category Tradekeeper gives an item in BetterBags, or nil to leave it to BetterBags
function TradekeeperCategory(id)
  if not (id and db and db.bagCategories) then return nil end
  local mark = ModuleOn("Marks") and MarkOf(id)
  if mark == "sell" then return "To sell" end
  if mark == "destroy" then return "To destroy" end
  if db.catExclude and db.catExclude[id] then return nil end -- you left it out (Ctrl + Alt item menu)
  if not IsMat(id) then return nil end
  local uses = {}
  for _, line in ipairs(ProfsFor(id)) do uses[line] = true end
  local mine = MyProfessions()
  for _, line in ipairs(PROF_ORDER) do
    if uses[line] and mine[line] then return ProfName(line) .. " mats" end
  end
end

-- BetterBags asks once per item and keeps the answer, so after marks, scans or the setting
-- change we ask it to sort everything again (batched: one redo however many changes)
function RefreshBagCategories()
  if not (categories and contexts) or pending then return end
  pending = true
  C_Timer.After(0.5, function()
    pending = false
    Safely("bag categories", function()
      if categories.ReprocessAllItems then categories:ReprocessAllItems(contexts:New("Tradekeeper")) end
    end)
  end)
end

function StartBagCategories()
  if categories then return end
  local loaded = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("BetterBags")
  if not loaded then return end
  local cats, ctx = FindBetterBags()
  if not (cats and cats.RegisterCategoryFunction) then return end
  categories, contexts = cats, ctx
  cats:RegisterCategoryFunction("Tradekeeper", function(data)
    local info = data and data.itemInfo
    local ok, name = pcall(TradekeeperCategory, info and info.itemID)
    if ok then return name end
  end)
end

-- Is the BetterBags hookup live? (for the Settings row and /tk about)
function BagCategoriesActive() return categories ~= nil end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() Safely("bag categories", StartBagCategories) end)

ns.stamps = ns.stamps or {}
ns.stamps["Core/BagCategories.lua"] = "3.0.12"
