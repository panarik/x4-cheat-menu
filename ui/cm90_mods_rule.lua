-- Pure equipment-mod decisions. No FFI, no MD, no ship.
-- The bridge file asks the engine for wares/slots, then calls this.

-- The four classes the game installs on a live ship. Turrets take weapon mods.
local CLASSES = { "chassis", "engine", "shield", "weapon" }

local function is_class(name)
  for _, c in ipairs(CLASSES) do
    if c == name then
      return true
    end
  end
  return false
end

-- Parse "chassis=ware_a|engine=ware_b|" from MD into a class table.
-- Unknown classes and empty values are dropped; a missing class means "no mod".
local function parse_setmods(param)
  local out = {}
  local s = tostring(param or "")
  for pair in s:gmatch("([^|]+)") do
    local k, v = pair:match("^(%w+)=(.+)$")
    if k and v and is_class(k) and v ~= "" then
      out[k] = v
    end
  end
  return out
end

-- True when the parsed table carries at least one mod.
local function has_mods(mods)
  if type(mods) ~= "table" then
    return false
  end
  for _, c in ipairs(CLASSES) do
    if mods[c] and mods[c] ~= "" then
      return true
    end
  end
  return false
end

-- Quality tier label for dropdown rows. Unknown quality stays empty.
local function quality_name(q)
  q = tonumber(q) or 0
  if q == 1 then
    return "Basic"
  end
  if q == 2 then
    return "Advanced"
  end
  if q == 3 then
    return "Exceptional"
  end
  return ""
end

-- Dropdown label: quality first so an alphabetical sort groups the tiers.
-- "Basic Cloak — Radar Visibility". Missing property falls off.
-- Quality may be the tier number or an already localized tier name.
local function mod_label(name, property, quality)
  local base = tostring(name or "")
  local q = ""
  if type(quality) == "string" and quality ~= "" then
    q = quality
  else
    q = quality_name(quality)
  end
  if q ~= "" then
    base = q .. " " .. base
  end
  local prop = tostring(property or "")
  if prop ~= "" then
    return base .. " — " .. prop
  end
  return base
end

-- One mod ware goes to many targets: the shield groups and every installed
-- weapon/turret component. Chassis and engine are single calls on the hull.
-- Given raw engine answers, decide the install plan as data so the bridge
-- only iterates it.
local function plan_install(mods, shieldgroups, weaponcomponents)
  local plan = {}
  if type(mods) ~= "table" then
    return plan
  end
  if mods.chassis and mods.chassis ~= "" then
    plan[#plan + 1] = { kind = "chassis", ware = mods.chassis }
  end
  if mods.engine and mods.engine ~= "" then
    plan[#plan + 1] = { kind = "engine", ware = mods.engine }
  end
  if mods.shield and mods.shield ~= "" then
    for _, g in ipairs(shieldgroups or {}) do
      plan[#plan + 1] = { kind = "shield", ware = mods.shield, context = g.context, group = g.group or "" }
    end
  end
  if mods.weapon and mods.weapon ~= "" then
    for _, comp in ipairs(weaponcomponents or {}) do
      plan[#plan + 1] = { kind = "weapon", ware = mods.weapon, component = comp }
    end
  end
  return plan
end

-- Reroll target: the value that is already close enough to the best end of
-- the [lo, hi] range. Good end is hi when pos_effect, lo otherwise.
-- Top 10 percent of the span: a uniform roll hits it in about 1 try out of 10.
local function roll_target(lo, hi, pos_effect)
  lo = tonumber(lo) or 0
  hi = tonumber(hi) or 0
  local l = math.min(lo, hi)
  local h = math.max(lo, hi)
  if pos_effect == false then
    return l + 0.1 * (h - l)
  end
  return h - 0.1 * (h - l)
end

-- Did the roll land in the good top 10 percent?
local function roll_is_good(value, target, pos_effect)
  local v = tonumber(value)
  local t = tonumber(target)
  if v == nil or t == nil then
    return false
  end
  if pos_effect == false then
    return v <= t
  end
  return v >= t
end

_G.CM90ModsRule = {
  REROLL_TRIES = 10,
  CLASSES = CLASSES,
  is_class = is_class,
  parse_setmods = parse_setmods,
  has_mods = has_mods,
  quality_name = quality_name,
  mod_label = mod_label,
  plan_install = plan_install,
  roll_target = roll_target,
  roll_is_good = roll_is_good,
}
