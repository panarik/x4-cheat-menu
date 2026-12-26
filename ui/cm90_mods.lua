-- Cheat Menu 9.0: equipment mods (Step 6 Upgrades).
-- Own file of the feature. Pure decisions live in cm90_mods_rule.lua.
-- MD raises CheatMenu90.CatMod per library ware (tag.equipmentmod); we answer
-- with class/quality/label/ware for the dropdown catalog. On_Fit raises
-- CheatMenu90.SetMods with the four picks; after each hull is fitted the fit
-- MD raises CheatMenu90.Mods and we install on the live ship.

local C
local ffi
local job_mods = {}

local function debug(msg)
  if DebugError then
    DebugError("[CM90] " .. tostring(msg))
  end
end

local function notify_md(control, payload)
  if AddUITriggeredEvent then
    AddUITriggeredEvent("CM90Mods", control, payload)
  end
end

local function log_md(line)
  line = tostring(line or "")
  debug(line)
  notify_md("log", line)
end

local function ffi_str(p)
  if p == nil then
    return ""
  end
  local ok, s = pcall(function()
    return ffi.string(p)
  end)
  if ok and s then
    return s
  end
  return tostring(p)
end

local function ship_id(obj)
  if not obj then
    return nil
  end
  if ConvertIDTo64Bit then
    local ok, id = pcall(ConvertIDTo64Bit, obj)
    if ok and id and id ~= 0 then
      return id
    end
  end
  if type(obj) == "cdata" then
    return obj
  end
  return nil
end

local function ship_macro(obj)
  if GetComponentData then
    local ok, macro = pcall(GetComponentData, obj, "macro")
    if ok and macro and macro ~= "" then
      return macro
    end
  end
  return ""
end

local function init_ffi()
  if C then
    return true
  end
  local ok
  ok, ffi = pcall(require, "ffi")
  if not ok or not ffi then
    debug("HIGH Mod ffi unavailable")
    return false
  end
  pcall(function()
    ffi.cdef[[
      typedef uint64_t UniverseID;
      typedef struct {
        UniverseID context;
        const char* group;
        UniverseID component;
      } ShieldGroup;
      typedef struct {
        const char* PropertyType;
        float MinValueFloat;
        float MaxValueFloat;
        uint32_t MinValueUINT;
        uint32_t MaxValueUINT;
        uint32_t BonusMax;
        float BonusChance;
      } EquipmentModInfo;
      uint32_t GetNumShieldGroups(UniverseID defensibleid);
      uint32_t GetShieldGroups(ShieldGroup* result, uint32_t resultlen, UniverseID defensibleid);
      size_t GetNumUpgradeSlots(UniverseID destructibleid, const char* macroname, const char* upgradetypename);
      UniverseID GetUpgradeSlotCurrentComponent(UniverseID destructibleid, const char* upgradetypename, size_t slot);
      const char* GetEquipmentModPropertyName(const char* wareid);
      EquipmentModInfo GetEquipmentModInfo(const char* wareid);
      bool InstallShipMod(UniverseID shipid, const char* wareid);
      bool InstallEngineMod(UniverseID objectid, const char* wareid);
      bool InstallShieldMod(UniverseID defensibleid, UniverseID contextid, const char* group, const char* wareid);
      bool InstallWeaponMod(UniverseID weaponid, const char* wareid);
      void DismantleShipMod(UniverseID shipid);
      void DismantleEngineMod(UniverseID objectid);
      void DismantleShieldMod(UniverseID defensibleid, UniverseID contextid, const char* group);
      void DismantleWeaponMod(UniverseID weaponid);
    ]]
  end)
  C = ffi.C
  return true
end

-- MD sends one library ware id (tag.equipmentmod). Answer with the four
-- fields the dropdown needs, in order; mod_ware closes the row.
local function on_cat_mod(_, wareid)
  wareid = tostring(wareid or "")
  if wareid == "" then
    return
  end
  local modclass, modquality, name = "", 0, wareid
  if GetWareData then
    local ok, c, q, n = pcall(GetWareData, wareid, "modclass", "modquality", "name")
    if ok then
      modclass = tostring(c or "")
      modquality = tonumber(q) or 0
      if n and n ~= "" then
        name = n
      end
    end
  end
  local property = ""
  if init_ffi() then
    pcall(function()
      property = ffi_str(C.GetEquipmentModPropertyName(wareid))
    end)
  end
  -- Localized tier name from the mod t-file (ids 9052..9054); the rule
  -- falls back to its own English name when ReadText has nothing.
  local quality = modquality
  local qnum = tonumber(modquality) or 0
  if ReadText and qnum >= 1 and qnum <= 3 then
    local ok, s = pcall(ReadText, 357423, 9051 + qnum)
    if ok and s and s ~= "" then
      quality = s
    end
  end
  -- GetWareData "name" already carries quality and mod type, e.g.
  -- "Bandolier (Missile Capacity Mod - Basic Quality)". Use it as is; the
  -- composed label stays only for a fallback nameless ware.
  local label = tostring(name or wareid)
  if label == "" or label == wareid then
    local rule = _G.CM90ModsRule
    if rule then
      label = rule.mod_label(name, property, quality)
    end
  end
  log_md("LOW Mod cat ware=" .. wareid .. " class=" .. modclass .. " quality=" .. tostring(modquality) .. " label=" .. label)
  notify_md("mod_class", modclass)
  notify_md("mod_quality", tostring(modquality))
  notify_md("mod_label", label)
  notify_md("mod_ware", wareid)
end

local function on_set_mods(_, param)
  local rule = _G.CM90ModsRule
  if rule then
    job_mods = rule.parse_setmods(param)
  else
    job_mods = {}
  end
  log_md("HIGH Mod set param=" .. tostring(param)
    .. " chassis=" .. tostring(job_mods.chassis)
    .. " engine=" .. tostring(job_mods.engine)
    .. " shield=" .. tostring(job_mods.shield)
    .. " weapon=" .. tostring(job_mods.weapon))
end

local function shield_groups(id)
  local out = {}
  local n = 0
  pcall(function()
    n = tonumber(C.GetNumShieldGroups(id)) or 0
  end)
  if n < 1 then
    return out
  end
  local b = ffi.new("ShieldGroup[?]", n)
  n = tonumber(C.GetShieldGroups(b, n, id)) or 0
  for i = 0, n - 1 do
    out[#out + 1] = { context = b[i].context, group = ffi_str(b[i].group) }
  end
  return out
end

local function weapon_components(id, macro)
  local out = {}
  for _, typename in ipairs({ "weapon", "turret" }) do
    local n = 0
    pcall(function()
      n = tonumber(C.GetNumUpgradeSlots(id, macro, typename)) or 0
    end)
    for slot = 0, n - 1 do
      local ok, comp = pcall(C.GetUpgradeSlotCurrentComponent, id, typename, slot)
      if ok and comp and comp ~= 0 then
        out[#out + 1] = comp
      end
    end
  end
  return out
end

local function install_once(step, id)
  if step.kind == "chassis" then
    return pcall(C.InstallShipMod, id, step.ware)
  elseif step.kind == "engine" then
    return pcall(C.InstallEngineMod, id, step.ware)
  elseif step.kind == "shield" then
    return pcall(C.InstallShieldMod, id, step.context, step.group, step.ware)
  elseif step.kind == "weapon" then
    return pcall(C.InstallWeaponMod, step.component, step.ware)
  end
  return false, false
end

local function dismantle_once(step, id)
  if step.kind == "chassis" then
    pcall(C.DismantleShipMod, id)
  elseif step.kind == "engine" then
    pcall(C.DismantleEngineMod, id)
  elseif step.kind == "shield" then
    pcall(C.DismantleShieldMod, id, step.context, step.group)
  elseif step.kind == "weapon" then
    pcall(C.DismantleWeaponMod, step.component)
  end
end

-- Read the main factor of the mod that is actually installed. Uses the
-- game's own Helper.getInstalledModInfo, so chassis, shield, engine and
-- weapon readback all go through one code path. Returns number or nil.
local function read_roll(step, id)
  if not (Helper and type(Helper.getInstalledModInfo) == "function") then
    return nil
  end
  local ok, hasmod, info
  if step.kind == "chassis" then
    ok, hasmod, info = pcall(Helper.getInstalledModInfo, "ship", id)
  elseif step.kind == "engine" then
    ok, hasmod, info = pcall(Helper.getInstalledModInfo, "engine", id)
  elseif step.kind == "shield" then
    ok, hasmod, info = pcall(Helper.getInstalledModInfo, "shield", id, step.context, step.group)
  else
    ok, hasmod, info = pcall(Helper.getInstalledModInfo, "weapon", step.component)
  end
  if not (ok and hasmod and info) then
    return nil, nil
  end
  local vok, ptype, v = pcall(function()
    local k = info.PropertyType
    return tostring(k), tonumber(info[k])
  end)
  if not vok or not v then
    return nil, nil
  end
  return v, ptype
end

local function pos_effect_for(kind, ptype)
  local modclass = (kind == "chassis") and "ship" or kind
  if not (Helper and Helper.modProperties and ptype) then
    return true
  end
  local ok, pos = pcall(function()
    for _, p in ipairs(Helper.modProperties[modclass] or {}) do
      if p.key == ptype then
        return p.pos_effect ~= false
      end
    end
    return nil
  end)
  if ok and type(pos) == "boolean" then
    return pos
  end
  return true
end

local function target_for(ware, pos_effect)
  local ok, lo, hi = pcall(function()
    local d = C.GetEquipmentModInfo(ware)
    local mf, xf = tonumber(d.MinValueFloat), tonumber(d.MaxValueFloat)
    if mf and xf and (mf ~= 0 or xf ~= 0) then
      return math.min(mf, xf), math.max(mf, xf)
    end
    local mu, xu = tonumber(d.MinValueUINT), tonumber(d.MaxValueUINT)
    return math.min(mu or 0, xu or 0), math.max(mu or 0, xu or 0)
  end)
  if ok and lo and hi then
    local rule = _G.CM90ModsRule
    return rule.roll_target(lo, hi, pos_effect)
  end
  return nil
end

local function reroll_step(step, id)
  local rule = _G.CM90ModsRule
  local maxtries = tonumber(rule and rule.REROLL_TRIES) or 10
  local tries, value, target, hit, final_ok, pos = 0, nil, nil, false, false, true
  for attempt = 1, maxtries do
    if attempt > 1 then
      dismantle_once(step, id)
    end
    local ok, res = install_once(step, id)
    final_ok = (ok and res) and true or false
    tries = attempt
    if final_ok then
      local v, ptype = read_roll(step, id)
      value = v
      if v == nil then
        -- No readback for this target: rerolling blindly would only
        -- overwrite with another unknown roll, so stop after one install.
        break
      end
      if target == nil then
        pos = pos_effect_for(step.kind, ptype)
        target = target_for(step.ware, pos)
      end
      if target and rule.roll_is_good(value, target, pos) then
        hit = true
        break
      end
    end
  end
  log_md("HIGH Mod reroll kind=" .. tostring(step.kind) .. " ware=" .. tostring(step.ware)
    .. " tries=" .. tostring(tries) .. " value=" .. tostring(value)
    .. " target=" .. tostring(target) .. " hit=" .. tostring(hit))
  return final_ok
end

local function on_mods(_, obj)
  local rule = _G.CM90ModsRule
  if not (rule and rule.has_mods(job_mods)) then
    log_md("HIGH Mod skip: no mods selected")
    return
  end
  if not init_ffi() then
    log_md("HIGH Mod result FAIL no-ffi")
    return
  end
  local id = ship_id(obj)
  local macro = ship_macro(obj)
  if not id then
    log_md("HIGH Mod result FAIL no-ship")
    return
  end
  local plan = rule.plan_install(job_mods, shield_groups(id), weapon_components(id, macro))
  log_md("HIGH Mod start ship=" .. tostring(obj) .. " steps=" .. tostring(#plan))
  local okcount, failcount = 0, 0
  for _, step in ipairs(plan) do
    if reroll_step(step, id) then
      okcount = okcount + 1
    else
      failcount = failcount + 1
      log_md("HIGH Mod fail kind=" .. tostring(step.kind) .. " ware=" .. tostring(step.ware)
        .. " group=" .. tostring(step.group))
    end
  end
  log_md("HIGH Mod result ship=" .. tostring(obj) .. " ok=" .. tostring(okcount) .. " fail=" .. tostring(failcount))
end

local function init()
  debug("HIGH Mod lua init")
  if not RegisterEvent then
    debug("HIGH Mod RegisterEvent missing")
    return
  end
  RegisterEvent("CheatMenu90.CatMod", on_cat_mod)
  RegisterEvent("CheatMenu90.SetMods", on_set_mods)
  RegisterEvent("CheatMenu90.Mods", on_mods)
  debug("HIGH Mod lua ready")
end

if Register_OnLoad_Init then
  Register_OnLoad_Init(init, "cm90_mods")
else
  init()
end
