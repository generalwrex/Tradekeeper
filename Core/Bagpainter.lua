-- Tradekeeper by generalwrex. Created 2026-12-01.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Core/Bagpainter.lua
-- Bag Painter (its own addon, required) does the painting: areas, pins, Tidy, vendor areas, the
-- painting panel and the Layout window. Tradekeeper asks it where mats go and whether a slot is
-- their home, and tells it about professions so areas can hold "<Profession> mats".
local ADDON, ns = ...; ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G }); setfenv(1, ns.env)

local function BP() return _G.Bagpainter end

-- Placement, used by the mover
function LayoutOn() local b = BP(); return b and b.LayoutOn() or false end
function LayoutDest(...) local b = BP(); if b then return b.LayoutDest(...) end end
function AtHome(...) local b = BP(); return b and b.AtHome(...) or false end
function HasHome(...) local b = BP(); return b and b.HasHome(...) or false end
-- One rearranging move inside our own run (Bag Painter keeps its tries in our run table)
function RearrangeStep(force)
  local b = BP()
  if not b then return nil end
  return b.RearrangeStep(force, run, bankOpen and true or false)
end
function SnapshotBankSlots() local b = BP(); if b then return b.SnapshotBankSlots() end end
function TidyBank(manual) local b = BP(); if b then return b.Tidy(manual) end end

-- Areas (the Ctrl + Alt item menu edits them)
function Layout() local b = BP(); return b and b.Layout() or { zones = {}, slots = {}, pins = {} } end
function ZoneLabel(z) local b = BP(); return b and b.ZoneLabel(z) or "?" end
ns.RefreshLayout = function() local b = BP(); if b then b.Refresh() end end

-- Windows and painting
function ToggleBagPaint() local b = BP(); if b then return b.TogglePaint() end end
function StartBagPaint() local b = BP(); if b then return b.StartPaint() end end
function StopBagPaint() local b = BP(); if b then return b.StopPaint() end end
function BagPainting() local b = BP(); return b and b.Painting() or false end
function BagPaintWorks() local b = BP(); return b and b.PaintWorks() or false end
function BagPaintNote() local b = BP(); return b and b.PaintNote() or "Bag Painter isn't loaded." end
function ToggleLayout() local b = BP(); if b then return b.ToggleLayout() end end
function LayoutWindow() local b = BP(); return b and b.LayoutWindow() end
function ToggleMarks() local b = BP(); if b then return b.ToggleVendor() end end
function StartPaintTour() local b = BP(); if b then return b.StartTour() end end
-- Vendors: Bag Painter watches them itself
function OnMerchant() end
-- Old per-item marks live in Bag Painter now (vendor areas replaced them)
function MarkOf() return nil end

-- Tell Bag Painter about professions, the ledger and the menu
local function GiveHooks()
  local b = BP()
  if not b then return end
  b.SetHooks({
    ProfsFor = ProfsFor, MyProfessions = MyProfessions, ProfName = ProfName, ProfOn = ProfOn,
    PROF_ORDER = PROF_ORDER, LedgerTotals = LedgerTotals, RefreshBagCategories = RefreshBagCategories,
    ToggleLedger = ToggleLedger, SelectedProf = SelectedProf,
  })
end
local hooks = CreateFrame("Frame")
hooks:RegisterEvent("PLAYER_LOGIN")
hooks:SetScript("OnEvent", function() Safely("bag painter", GiveHooks) end)

ns.stamps = ns.stamps or {}
ns.stamps["Core/Bagpainter.lua"] = "3.0.11"
