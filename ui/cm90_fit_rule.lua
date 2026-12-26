-- Pure fit decisions. No FFI, no MD, no ship.
-- The game file asks the engine which macros fit a slot, then calls this.

local function ware_mk(wareid)
  local s = tostring(wareid or "")
  local n = s:match("_mk(%d+)")
  if n then
    return tonumber(n) or 0
  end
  return 0
end

-- Rank of one compatible candidate. The engine UI exposes no per-module
-- dps/speed, so quality is a tuple: penalty class first (slow-charge
-- railguns lose to anything else), then ware price (the only quality
-- proxy the engine reports), then mk, then macro name for a stable order.
local function rank_candidate(row)
  local macro = tostring(row and row.macro or "")
  local penalty = 0
  if macro:find("railgun") then
    penalty = 1
  end
  return {
    penalty = penalty,
    price = tonumber(row and row.price) or 0,
    mk = tonumber(row and row.mk) or 0,
    macro = macro,
  }
end

-- Strict superiority for upgrade decisions: ignores the name tiebreak, so
-- an equal-tier module never churns against the standing one.
local function rank_strictly_better(a, b)
  if a.penalty ~= b.penalty then
    return a.penalty < b.penalty
  end
  if a.price ~= b.price then
    return a.price > b.price
  end
  return a.mk > b.mk
end

-- True when rank a beats current best rank b. Ties fall to the
-- lexicographically smaller macro name, so the pick never depends on the
-- order the engine listed the wares.
local function rank_better(a, b)
  if a.penalty ~= b.penalty then
    return a.penalty < b.penalty
  end
  if a.price ~= b.price then
    return a.price > b.price
  end
  if a.mk ~= b.mk then
    return a.mk > b.mk
  end
  return a.macro < b.macro
end

local function pick_best(candidates)
  local best_macro = nil
  local best_rank = nil
  local slotcompat = 0
  local groupcompat = 0
  local names = {}
  for i = 1, #(candidates or {}) do
    local row = candidates[i]
    local macro = row.macro
    if macro and macro ~= "" then
      if row.slotok then
        slotcompat = slotcompat + 1
      end
      if row.groupok then
        groupcompat = groupcompat + 1
      end
      if row.slotok or row.groupok then
        names[#names + 1] = macro
        local rank = rank_candidate(row)
        if best_rank == nil or rank_better(rank, best_rank) then
          best_rank = rank
          best_macro = macro
        end
      end
    end
  end
  return best_macro, slotcompat, groupcompat, names
end

local function slot_taken(fitting, name, slot)
  for i = 1, #(fitting or {}) do
    local row = fitting[i]
    if row.spec and row.spec.name == name and row.slot == slot then
      return true
    end
  end
  return false
end

local function merge_keep(fitting, extra)
  local out = {}
  for i = 1, #(fitting or {}) do
    out[#out + 1] = fitting[i]
  end
  for i = 1, #(extra or {}) do
    local row = extra[i]
    local name = row.spec and row.spec.name or ""
    if not slot_taken(out, name, row.slot) then
      out[#out + 1] = row
    end
  end
  return out
end

local function plan_slots(wanted)
  local plan = {
    engines = {},
    weapons = {},
    turrets = {},
    shields = {},
    thruster = "",
  }
  local box = {
    engine = plan.engines,
    weapon = plan.weapons,
    turret = plan.turrets,
    shield = plan.shields,
  }
  for i = 1, #(wanted or {}) do
    local row = wanted[i]
    local name = row.spec and row.spec.name or ""
    local macro = row.macro
    if name == "thruster" then
      if macro and macro ~= "" then
        plan.thruster = macro
      end
    elseif box[name] and macro and macro ~= "" then
      local list = box[name]
      list[#list + 1] = { slot = row.slot or 0, macro = macro }
    end
  end
  return plan
end

local function is_empty(current)
  return current == nil or current == ""
end

-- A weapon is missile-based only when the engine accepts at least one
-- missile for it. The predicate is injected so this rule stays game-free.
local function is_missile_weapon(weaponmacro, missilemacros, compatible)
  if not weaponmacro or weaponmacro == "" or type(compatible) ~= "function" then
    return false
  end
  for i = 1, #(missilemacros or {}) do
    if compatible(weaponmacro, missilemacros[i]) then
      return true
    end
  end
  return false
end

-- compat keeps today's mixed fit. guns rejects missile weapons; missiles
-- rejects everything else. Unknown modes deliberately behave like compat.
local function armament_allowed(missile, mode)
  if mode == "guns" then
    return missile ~= true
  end
  if mode == "missiles" then
    return missile == true
  end
  return true
end

local function filter_armament(candidates, mode)
  local out = {}
  for i = 1, #(candidates or {}) do
    local row = candidates[i]
    if armament_allowed(row.missile, mode) then
      out[#out + 1] = row
    end
  end
  return out
end

local function has_compatible(candidates)
  for i = 1, #(candidates or {}) do
    local row = candidates[i]
    if row.slotok or row.groupok then
      return true
    end
  end
  return false
end

-- Mode filter with native fallback. A slot that accepts only the other
-- armament kind (e.g. a missile-only launcher socket in guns mode) must
-- not stay empty: fall back to the unfiltered list so the slot gets its
-- native module. Second result marks the fallback.
local function armament_set(candidates, mode)
  local filtered = filter_armament(candidates, mode)
  if has_compatible(filtered) or not has_compatible(candidates) then
    return filtered, false
  end
  return candidates, true
end

-- One hull walk. Empty slot takes the best compatible macro.
-- A standing module is upgraded only when the best compatible candidate
-- strictly outranks it (price/mk/name); unique modded modules survive
-- because their slot accepts nothing else. Armament rejected by
-- guns/missiles mode is deliberately refit.
local function walk_hull(slots, mode)
  local picks = {}
  local occupied = {}
  for i = 1, #(slots or {}) do
    local slot = slots[i]
    local name = slot.name or (slot.spec and slot.spec.name) or ""
    local spec = slot.spec or { name = name }
    local armament = name == "weapon" or name == "turret"
    local keep = not is_empty(slot.current)
      and (not armament or armament_allowed(slot.currentmissile, mode))
    local candidates = slot.candidates
    local fallback = false
    if armament then
      candidates, fallback = armament_set(candidates, mode)
    end
    local best = pick_best(candidates)
    local upgraded = false
    if keep and best and best ~= slot.current then
      -- Rank the standing module against the best candidate.
      local bestrank = nil
      for c = 1, #(candidates or {}) do
        if candidates[c].macro == best then
          bestrank = rank_candidate(candidates[c])
          break
        end
      end
      if bestrank then
        local currank = rank_candidate({
          macro = slot.current,
          mk = slot.currentmk,
          price = slot.currentprice,
        })
        if rank_strictly_better(bestrank, currank) then
          upgraded = true
        end
      end
    end
    if upgraded then
      picks[#picks + 1] = {
        spec = spec,
        slot = slot.slot,
        path = slot.path or "",
        group = slot.group or "",
        macro = best,
        source = "found-upgrade",
      }
    elseif not keep then
      if best and best ~= "" then
        local source = is_empty(slot.current) and "found-compat" or "found-mode"
        if fallback then
          source = "found-native"
        end
        picks[#picks + 1] = {
          spec = spec,
          slot = slot.slot,
          path = slot.path or "",
          group = slot.group or "",
          macro = best,
          source = source,
        }
      end
    else
      occupied[#occupied + 1] = {
        spec = spec,
        slot = slot.slot,
        path = slot.path or "",
        group = slot.group or "",
        macro = slot.current,
        source = "found-occupied",
      }
    end
  end
  return merge_keep(picks, occupied)
end

local function unique_ids(list)
  local seen = {}
  local ids = {}
  for i = 1, #(list or {}) do
    local ware = tostring(list[i] or "")
    if ware ~= "" and not seen[ware] then
      seen[ware] = true
      ids[#ids + 1] = ware
    end
  end
  return ids
end

-- Best missile for one weapon slot. Candidates carry ok from the engine
-- compat check; ranked like any other module (price, mk, stable name).
local function pick_ammo_best(candidates)
  local best = nil
  local best_rank = nil
  for i = 1, #(candidates or {}) do
    local row = candidates[i]
    if row.ok and row.macro and row.macro ~= "" then
      local rank = rank_candidate(row)
      if best_rank == nil or rank_better(rank, best_rank) then
        best = row.macro
        best_rank = rank
      end
    end
  end
  return best
end

-- Ammo plan for a finished fitting list. One best missile per armed
-- weapon/turret slot, deduped across slots. Slots with no weapon or no
-- compatible missile contribute nothing.
local function plan_ammo(slots)
  local out = {}
  local seen = {}
  for i = 1, #(slots or {}) do
    local slot = slots[i]
    if slot.macro and slot.macro ~= "" then
      local best = pick_ammo_best(slot.candidates)
      if best and not seen[best] then
        seen[best] = true
        out[#out + 1] = { macro = best, amount = 0 }
      end
    end
  end
  return out
end

_G.CM90FitRule = {
  ware_mk = ware_mk,
  rank_candidate = rank_candidate,
  rank_better = rank_better,
  rank_strictly_better = rank_strictly_better,
  pick_best = pick_best,
  merge_keep = merge_keep,
  plan_slots = plan_slots,
  is_missile_weapon = is_missile_weapon,
  armament_allowed = armament_allowed,
  filter_armament = filter_armament,
  has_compatible = has_compatible,
  armament_set = armament_set,
  walk_hull = walk_hull,
  unique_ids = unique_ids,
  pick_ammo_best = pick_ammo_best,
  plan_ammo = plan_ammo,
}
