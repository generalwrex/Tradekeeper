-- Tradekeeper by generalwrex. Created 2026-11-27.
-- Read the LICENSE file before using any of this code.
-- Tradekeeper: Core/Mover.lua
-- Moves mats one at a time: swap, bank all, restore.

local ADDON, ns = ...
ns.env = ns.env or setmetatable({ ADDON = ADDON, ns = ns }, { __index = _G })
setfenv(1, ns.env)

------------------------------------------------------------------------
-- Mover: one item per tick so the server keeps up
------------------------------------------------------------------------
bankOpen = false

-- Bag Painter's auto tidy waits while we're moving (SetBusy), so the two never fight over slots
local function PainterBusy(on)
  local bp = _G.Bagpainter
  if bp and bp.SetBusy then pcall(bp.SetBusy, on) end
end

function StartTicker()
  PainterBusy(true)
  ticker = C_Timer.NewTicker(0.15, function()
    if not Safely("moving items", Step) then StopRun("Stopped after an error.") end
  end)
end

function StopRun(reason)
  if ticker then ticker:Cancel(); ticker = nil end
  PainterBusy(false)
  forceBankAll, forceRestore = nil, nil
  if not run then return end
  -- Only say something when something moved (or something stopped it)
  local moved = run.deposited + run.withdrawn + run.tidied + run.stacked + run.stocked + run.arranged > 0
  if (moved and not db.quiet) or reason then
    local parts = {}
    if run.deposited > 0 then parts[#parts + 1] = "put " .. run.deposited .. " in the bank" end
    if run.withdrawn > 0 then parts[#parts + 1] = "took " .. run.withdrawn .. " out" end
    if run.tidied > 0 then parts[#parts + 1] = "moved " .. run.tidied .. " into your reagent bag" end
    if run.stacked > 0 then parts[#parts + 1] = "stacked " .. run.stacked end
    if run.stocked > 0 then parts[#parts + 1] = "topped up stock targets (" .. run.stocked .. " moves)" end
    if run.arranged > 0 then parts[#parts + 1] = "put " .. run.arranged .. " where your layout says" end
    local msg = #parts > 0 and (table.concat(parts, ", ") .. ".") or ""
    if moved and run.deposited > 0 and next(cdb.stashed) then
      msg = msg .. " Bank All is holding some: Restore or /tk restore gets them back."
    end
    if reason then msg = msg .. (msg ~= "" and " " or "") .. reason end
    Print(msg)
  end
  run = nil
  if SnapshotBankSlots then Safely("bank slots", SnapshotBankSlots) end
  if ns.RefreshLayout then Safely("layout", ns.RefreshLayout) end
  if ns.UpdateButton then ns.UpdateButton() end
  if ns.RefreshLedger then Safely("ledger", ns.RefreshLedger) end
end

-- When a run is for one profession (its tab), only that profession's mats move
function InScope(id, line)
  line = line or (run and run.line)
  if not line and run and run.lines then
    for _, l in ipairs(ProfsFor(id)) do if run.lines[l] then return true end end
    return false
  end
  if not line then return true end
  local d = cdb.prof and cdb.prof[line]
  if d and d.all and d.all[id] then return true end
  if FormulaLine(id) == line then return true end
  if line == ENCHANTING_LINE and (MATS[id] or RODS[id] or db.ranges[id]) then return true end
  return false
end

-- Finds the next item in job.from that belongs in job.dest and has somewhere to go
function FindMove(job)
  local blocked
  for _, bag in ipairs(job.from) do
    if not job.onlyNormal or BagKind(bag) == "normal" then
      for slot = 1, (GetNumSlots(bag) or 0) do
        local id = GetItemIDAt(bag, slot)
        if id and IsMat(id) and InScope(id) then
          local key = bag .. ":" .. slot .. ":" .. id
          if not run.skip[key] and Decide(id, run.skill) == job.dest
            and not (job.onlyNormal and AtHome and AtHome(id, bag, slot)) then
            if IsLocked(bag, slot) then return "wait" end
            local dBag, dSlot, room = FindDest(id, job.to, job.opts, bag, slot)
            if dBag then return bag, slot, key, dBag, dSlot, room, id end
            blocked = true
          end
        end
      end
    end
  end
  return nil, blocked
end

function Step()
  if not run then return end
  -- Tidy: only the rearranging (your bags anywhere, the bank too when it's open)
  if run.layoutOnly then
    if run.moves >= 400 then return StopRun("Stopped after 400 moves.") end
    local res = RearrangeStep(true)
    if res == "wait" then return end
    if res then run.moves = run.moves + 1; run.arranged = run.arranged + 1; return end
    return StopRun()
  end
  if not bankOpen then return StopRun("Bank closed early.") end
  if run.moves >= 400 then return StopRun("Stopped after 400 moves.") end

  local bags, bank = BagIDs(), BankIDs()
  local special = db.useReagentBag
  local jobs = {
    { from = bags, to = DepositBankIDs(), dest = "bank", count = "deposited",
      full = "No room left in your chosen bank bags.",
      opts = { special = true, normal = true, keepOrder = next(db.bankBags) ~= nil, layout = true } },
    { from = bank, to = bags, dest = "bags", count = "withdrawn",
      full = "No room left in your bags (check the bag space settings).",
      opts = { special = special, normal = db.useNormalBags or not special, reserve = db.keepFree, layout = true } },
  }
  if db.tidyBags and special then
    jobs[#jobs + 1] = { from = bags, to = bags, dest = "bags", count = "tidied", onlyNormal = true,
      opts = { special = true, normal = false, layout = true } }
  end
  -- First: stock targets (top bags up to the target, bank the extra).
  -- A one-profession run leaves them alone; a restock run does only this.
  if run.stockOnly or (not run.line and not forceBankAll and not forceRestore
    and next(cdb.stock or {})) then
    local res = StockStep()
    if res == "wait" then return end
    if res then run.moves = run.moves + 1; run.stocked = run.stocked + 1; return end
    if run.stockOnly then return StopRun() end
  end
  local msgs = {}
  for _, job in ipairs(jobs) do
    local bag, slot, key, dBag, dSlot, room, id = FindMove(job)
    if bag == "wait" then return end -- items still locked from the last move
    if bag then
      if key == run.lastKey then
        run.tries = run.tries + 1
        if run.tries >= 3 then run.skip[key] = true; run.tries = 0; return end
      else
        run.lastKey, run.tries = key, 0
      end
      local count = SlotCount(bag, slot)
      if forceRestore and job.count == "withdrawn" then
        local want = cdb.stashed[id] or 0
        room = math.min(room or count, want)
      end
      local amount = math.min(room or count, count)
      if MoveItem(bag, slot, dBag, dSlot, room) then
        run.moves = run.moves + 1
        run[job.count] = run[job.count] + 1
        if job.count == "deposited" and (forceBankAll or AllPS(id, "bankAll")) then
          cdb.stashed[id] = (cdb.stashed[id] or 0) + amount
        elseif job.count == "withdrawn" and forceRestore then
          local left = (cdb.stashed[id] or 0) - amount
          cdb.stashed[id] = left > 0 and left or nil
        end
      end
      return
    elseif slot and job.full then
      msgs[#msgs + 1] = job.full
    end
  end
  -- Then: put what's already in the bank where your layout says (full sorts only)
  if not run.line and not forceRestore then
    local res = RearrangeStep()
    if res == "wait" then return end
    if res then run.moves = run.moves + 1; run.arranged = run.arranged + 1; return end
  end
  -- Last: merge half-stacks of the same mat in your bags
  if db.stackBags and not forceBankAll then
    local res = StackStep()
    if res == "wait" then return end
    if res then run.moves = run.moves + 1; run.stacked = run.stacked + 1; return end
  end
  StopRun(#msgs > 0 and table.concat(msgs, " ") or nil)
end

-- One stock-target move: bank the extra above a target, or take out what's
-- missing below it. Returns true if it moved, "wait" if items are still locked.
function StockStep()
  run.stockTries = run.stockTries or {}
  for id, target in pairs(cdb.stock) do
    if (run.stockTries[id] or 0) < 30 then
      local have = CountInBags(id)
      local from, to, want, opts
      if have > target then
        from, to, want = BagIDs(), DepositBankIDs(), have - target
        opts = { special = true, normal = true, layout = true }
      elseif have < target then
        from, to, want = AllBankIDs(), BagIDs(), target - have
        opts = { special = db.useReagentBag, normal = true, reserve = db.keepFree, layout = true }
      end
      if from then
        for _, bag in ipairs(from) do
          for slot = 1, (GetNumSlots(bag) or 0) do
            if GetItemIDAt(bag, slot) == id then
              if IsLocked(bag, slot) then return "wait" end
              local dBag, dSlot, room = FindDest(id, to, opts, bag, slot)
              if dBag then
                local count = SlotCount(bag, slot)
                local amount = math.min(count, want, room or count)
                run.stockTries[id] = (run.stockTries[id] or 0) + 1
                MoveItem(bag, slot, dBag, dSlot, amount < count and amount or room)
                return true
              end
            end
          end
        end
      end
    end
  end
end

-- Finds two partial stacks of the same mat in your bags and tops up the first
-- from the second. Returns true if it moved, "wait" if items are still locked.
function StackStep()
  local first = {}
  for _, bag in ipairs(BagIDs()) do
    for slot = 1, (GetNumSlots(bag) or 0) do
      local id = GetItemIDAt(bag, slot)
      if id and IsMat(id) and InScope(id) then
        local count, max = SlotCount(bag, slot), MaxStack(id)
        if count < max then
          if IsLocked(bag, slot) then return "wait" end
          local f = first[id]
          if f then
            -- the stack in its painted area (or pin) is the one that gets topped up
            if AtHome and AtHome(id, bag, slot) and not AtHome(id, f[1], f[2]) then
              local fCount = SlotCount(f[1], f[2])
              local room = max - count
              if room > 0 then
                MoveItem(f[1], f[2], bag, slot, room < fCount and room or nil)
                return true
              end
            end
            local room = max - SlotCount(f[1], f[2])
            if room > 0 then
              MoveItem(bag, slot, f[1], f[2], room < count and room or nil)
              return true
            end
          else
            first[id] = { bag, slot }
          end
        end
      end
    end
  end
end

-- opts.line: only that profession's mats. opts.stockOnly: only stock targets.
function Swap(manual, all, restore, opts)
  opts = opts or {}
  if opts.layoutOnly and not bankOpen and not InCombatLockdown() then
    if run then return end
    run = { moves = 0, deposited = 0, withdrawn = 0, tidied = 0, stacked = 0, stocked = 0, arranged = 0, skip = {}, tries = 0, layoutOnly = true }
    StartTicker()
    return
  end
  if not bankOpen then
    if manual then Print("Open your bank first.") end
    return
  end
  if InCombatLockdown() then
    if manual then Print("Can't move items in combat.") end
    return
  end
  if opts.layoutOnly then
    if run then return end
    run = { moves = 0, deposited = 0, withdrawn = 0, tidied = 0, stacked = 0, stocked = 0, arranged = 0, skip = {}, tries = 0, layoutOnly = true }
    StartTicker()
    return
  end
  local skill = GetProfSkill(ENCHANTING_LINE) or 0
  local any
  for line in pairs(MyProfessions()) do if PROFESSIONS[line] and ProfOn(line) then any = true end end
  if not any and not restore and not next(cdb.stock or {}) then
    if manual then Print("You don't have a crafting profession Tradekeeper sorts on this character.") end
    return
  end
  if run then return end
  if opts.stockOnly and not next(cdb.stock or {}) then
    if manual then Print("No stock targets yet. Drop a mat on the Keeper's Ledger to add one.") end
    return
  end
  if opts.line and not opts.stockOnly then
    if not KnowsProfession(opts.line) then
      if manual then Print("You don't know " .. ProfName(opts.line) .. " on this character.") end
      return
    end
    if not ProfOn(opts.line) then
      if manual then Print("Sorting is off for " .. ProfName(opts.line) .. " (right-click its tab to turn it on).") end
      return
    end
  end
  forceBankAll = all or nil
  forceRestore = restore or nil
  if restore then
    if not next(cdb.stashed) then
      forceRestore = nil
      return Print("Nothing to put back.")
    end
    local turnedOff = {}
    for line in pairs(MyProfessions()) do
      if (not opts.line or opts.line == line) and PS(line, "bankAll") then
        SetPS(line, "bankAll", false)
        turnedOff[#turnedOff + 1] = ProfName(line)
      end
    end
    if not opts.line then db.bankAll = false end
    if #turnedOff > 0 then
      Print("Turned off \"Always bank all\" for " .. table.concat(turnedOff, ", ") .. " so it doesn't put them right back.")
    end
  end
  if not opts.stockOnly and not AnyScanned() and not all and not restore then
    Print("Open your profession windows once so I can read your recipes.")
  end
  bestRod = FindBestRod(true)
  run = { skill = skill, moves = 0, deposited = 0, withdrawn = 0, tidied = 0, stacked = 0, stocked = 0, arranged = 0, skip = {}, tries = 0,
    line = not opts.stockOnly and opts.line or nil, lines = not opts.stockOnly and opts.lines or nil, stockOnly = opts.stockOnly or nil }
  StartTicker()
end
ns.Swap = Swap

ns.stamps = ns.stamps or {}
ns.stamps["Core/Mover.lua"] = "3.0.11"
