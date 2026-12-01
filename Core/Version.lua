-- Tradekeeper by generalwrex. Created 2026-11-30.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Core/Version.lua
-- "A newer Tradekeeper is out": the only thing Tradekeeper says to other players is its version
-- number (MortarStack's Version module, on a hidden channel plus guild and group). Always on, no setting.
local ADDON, ns = ...; ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G }); setfenv(1, ns.env)

VERSION_CHANNEL = "TradekeeperNet"
versionCheck = nil

function StartVersionCheck()
  local MS = _G.MortarStack
  if versionCheck or not (MS and MS:Has("Version")) then return end
  versionCheck = MS:Get("Version").New({
    prefix = "Tradekeeper",
    channel = VERSION_CHANNEL,
    name = "Tradekeeper",
    version = VERSION,
    enabled = function() return true end, -- always on (he decided 2026-11-30); only the version number is sent
    print = Print,
    safely = Safely,
    notice = "A newer %s is out: |cffffffff%s|r (you have %s). Grab it from CurseForge.",
  })
  versionCheck.Start()
  _G.TradekeeperVersionCheck = versionCheck  -- for tools: stats and announcing a release
end

-- The setting changed: join or leave the hidden channel
function UpdateVersionCheck()
  if versionCheck then versionCheck.Update() end
end

-- For About: the newest version heard from other players, if newer than ours
function NewestVersionHeard()
  return versionCheck and versionCheck.Newest()
end

ns.stamps = ns.stamps or {}
ns.stamps["Core/Version.lua"] = "3.0.10"
