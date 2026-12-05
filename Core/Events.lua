-- Tradekeeper by generalwrex. Created 2026-11-27.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Core/Events.lua
-- Game events: loading, bank, guild bank, profession windows.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

------------------------------------------------------------------------
-- Events
------------------------------------------------------------------------
f = CreateFrame("Frame")
function SafeRegister(event) pcall(f.RegisterEvent, f, event) end
SafeRegister("ADDON_LOADED")
SafeRegister("BANKFRAME_OPENED")
SafeRegister("BANKFRAME_CLOSED")
SafeRegister("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
SafeRegister("PLAYER_INTERACTION_MANAGER_FRAME_HIDE")
SafeRegister("GUILDBANKFRAME_OPENED")
SafeRegister("BAG_UPDATE_DELAYED")
SafeRegister("PLAYER_LOGOUT")
SafeRegister("PLAYER_ENTERING_WORLD")
SafeRegister("GUILDBANKFRAME_CLOSED")
SafeRegister("MERCHANT_SHOW")
SafeRegister("MERCHANT_CLOSED")
for _, e in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED",
  "TRADE_SKILL_UPDATE", "CRAFT_SHOW", "CRAFT_UPDATE" }) do SafeRegister(e) end

BANKER = Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.Banker
GUILD_BANKER = Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.GuildBanker

function OnBankOpen()
  if bankOpen then return end
  bankOpen = true
  db.bankSizes = {}
  for i, bag in ipairs(AllBankIDs()) do db.bankSizes[i] = GetNumSlots(bag) or 0 end
  Safely("bank slots", SnapshotBankSlots)
  if ns.RefreshLayout then Safely("layout", ns.RefreshLayout) end
  if ns.RefreshBankBags then ns.RefreshBankBags() end
  UpdateButton()
  C_Timer.After(0.2, function() Safely("tab position", UpdateButton) end)
  UpdateMatsButton()
  -- Auto sort: only the professions that have it on
  local lines, all, any = {}, true, false
  for line in pairs(MyProfessions()) do
    if PROFESSIONS[line] and ProfOn(line) then
      if PS(line, "auto") then lines[line] = true; any = true else all = false end
    end
  end
  if any then C_Timer.After(0.3, function() Swap(false, false, false, (not all) and { lines = lines } or nil) end) end
  C_Timer.After(1, function() Safely("ledger", SnapshotChar) end)
end

function OnBankClose()
  Safely("ledger", SnapshotChar) -- last look at the bank while it's still readable
  bankOpen = false
  if run then StopRun() end
  if fetch and not (gbankOpen and GuildOK()) then StopFetch("Bank closed.") end
  UpdateMatsButton()
end

f:SetScript("OnEvent", function(_, event, arg1)
  if event == "ADDON_LOADED" then
    if arg1 ~= ADDON then return end
    _G.TradekeeperDB = _G.TradekeeperDB or {}
    db = TradekeeperDB
    for k, v in pairs(DEFAULTS) do
      if db[k] == nil then db[k] = type(v) == "table" and {} or v end
    end
    -- Bagnon already lists your characters' counts in item tooltips: ours start off then (once; the
    -- setting stays yours to turn back on)
    if not db.countsPicked then
      db.countsPicked = true
      local loaded = C_AddOns and C_AddOns.IsAddOnLoaded
      if loaded and (loaded("Bagnon") or loaded("BagBrother")) then db.ledgerTooltip = false end
    end
    if db.version ~= VERSION then
      db.errors = {}
      db.version = VERSION
    end
    if not db.blacklistSeeded then
      for _, id in ipairs(DEFAULT_BLACKLIST) do db.blacklist[id] = true end
      db.blacklistSeeded = true
    end
    for id, o in pairs(db.overrides) do
      if o == "ignore" then db.blacklist[id] = true; db.overrides[id] = nil end
    end
    _G.TradekeeperCharDB = _G.TradekeeperCharDB or {}
    cdb = TradekeeperCharDB
    cdb.stashed = cdb.stashed or {}
    cdb.prof = cdb.prof or {}
    cdb.stock = cdb.stock or {}   -- stock targets: [itemID] = amount to keep in bags
    HookTooltips()
    MigrateScan()
    BuildOptions()
    Safely("version check", StartVersionCheck)
    Safely("setup", MaybeShowSetup)
    f:UnregisterEvent("ADDON_LOADED")
  elseif event == "BANKFRAME_OPENED" then
    OnBankOpen()
  elseif event == "BANKFRAME_CLOSED" then
    OnBankClose()
  elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
    if arg1 == BANKER then OnBankOpen() end
    if GUILD_BANKER and arg1 == GUILD_BANKER then OnGuildBank(true) end
  elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
    if arg1 == BANKER then OnBankClose() end
    if GUILD_BANKER and arg1 == GUILD_BANKER then OnGuildBank(false) end
  elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYER_ENTERING_WORLD" then
    if db then QueueSnapshot() end
  elseif event == "PLAYER_LOGOUT" then
    if db then Safely("ledger", SnapshotChar) end
  elseif event == "MERCHANT_SHOW" then
    OnMerchant(true)
  elseif event == "MERCHANT_CLOSED" then
    OnMerchant(false)
  elseif event == "GUILDBANKFRAME_OPENED" then
    OnGuildBank(true)
  elseif event == "GUILDBANKFRAME_CLOSED" then
    OnGuildBank(false)
  elseif db and cdb then
    if event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_LIST_UPDATE" then
      C_Timer.After(0.2, function()
        Safely("Get Mats button", UpdateMatsButton)
        Safely("profession button", UpdateProfButton)
      end)
    end
    QueueScan()
  end
end)

do
  local rawOnEvent = f:GetScript("OnEvent")
  f:SetScript("OnEvent", function(self, event, ...) Safely(event, rawOnEvent, self, event, ...) end)
end

ns.stamps = ns.stamps or {}
ns.stamps["Core/Events.lua"] = "3.0.12"
