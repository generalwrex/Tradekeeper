-- Tradekeeper by generalwrex. Created 2026-12-01.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Core/Bagpainter.lua
-- Bag Painter (its own addon, optional) does the painting: areas, pins, Tidy, vendor areas, the
-- painting panel and the Layout window. Tradekeeper asks it where mats go and whether a slot is
-- their home, and tells it about professions so areas can hold "<Profession> mats".
-- Without it Tradekeeper still sorts (mats go to any free slot); the painting buttons and commands
-- say where to get it instead of doing nothing.
local ADDON, ns = ...; ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G }); setfenv(1, ns.env)

local function BP() return _G.Bagpainter end

BAGPAINTER_NOTE = "Install Bag Painter for the full experience: painted bank and bag areas, pins and Tidy."
function HasBagPainter() return BP() ~= nil end
-- A painting button or command without Bag Painter: say so instead of doing nothing
local function Missing()
  Print(BAGPAINTER_NOTE)
end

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
function TidyBank(manual) local b = BP(); if b then return b.Tidy(manual) end; if manual then Missing() end end

-- Areas (the Ctrl + Alt item menu edits them)
function Layout() local b = BP(); return b and b.Layout() or { zones = {}, slots = {}, pins = {} } end
function ZoneLabel(z) local b = BP(); return b and b.ZoneLabel(z) or "?" end
ns.RefreshLayout = function() local b = BP(); if b then b.Refresh() end end

-- Windows and painting
function ToggleBagPaint() local b = BP(); if b then return b.TogglePaint() end; Missing() end
function StartBagPaint() local b = BP(); if b then return b.StartPaint() end; Missing() end
function StopBagPaint() local b = BP(); if b then return b.StopPaint() end end
function BagPainting() local b = BP(); return b and b.Painting() or false end
function BagPaintWorks() local b = BP(); return b and b.PaintWorks() or false end
function BagPaintNote() local b = BP(); return b and b.PaintNote() or BAGPAINTER_NOTE end
function ToggleLayout() local b = BP(); if b then return b.ToggleLayout() end; Missing() end
function LayoutWindow() local b = BP(); return b and b.LayoutWindow() end
function ToggleMarks() local b = BP(); if b then return b.ToggleVendor() end; Missing() end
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
-- Without Bag Painter: say once (per account) where the rest of the features are
local function Hint()
  if BP() or not db or db.bagPainterHint then return end
  db.bagPainterHint = true
  Print(BAGPAINTER_NOTE)
end
local hooks = CreateFrame("Frame")
hooks:RegisterEvent("PLAYER_LOGIN")
hooks:SetScript("OnEvent", function()
  Safely("bag painter", GiveHooks)
  C_Timer.After(6, function() Safely("bag painter", Hint) end)
end)

ns.stamps = ns.stamps or {}
ns.stamps["Core/Bagpainter.lua"] = "3.0.12"
