-- Cheat Menu 9.0: shared Fit frame.
-- Preset lives in cm90_fit_preset.lua. Found modules live in cm90_fit_found.lua.
-- This file is the snapshot, the log, and the job.mode bridge. Do not put a mode install back here.

local LOG_ONLY = false

local C
local ffi
local job = { mode = "compat", loadoutid = "" }
local warepool = {}
local has_ammo_setter = false
local pending_by_ship = {}

local function debug(msg)
  if DebugError then
    DebugError("[CM90] " .. tostring(msg))
  end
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

local function notify_md(control, payload)
  if AddUITriggeredEvent then
    AddUITriggeredEvent("CM90Fit", control, payload)
  end
end

local function log_md(line)
  line = tostring(line or "")
  debug(line)
  notify_md("log", line)
end

local function init_ffi()
  if C then
    return true
  end
  local ok
  ok, ffi = pcall(require, "ffi")
  if not ok or not ffi then
    debug("HIGH Fit ffi unavailable")
    return false
  end
  pcall(function()
    ffi.cdef[[
      typedef uint64_t UniverseID;
      typedef struct {
        const char* id;
        const char* name;
        const char* iconid;
        bool deleteable;
      } UILoadoutInfo;
      typedef struct {
        const char* path;
        const char* group;
      } UpgradeGroup;
      typedef struct {
        const char* macro;
        const char* upgradetypename;
        size_t slot;
        bool optional;
      } UILoadoutMacroData;
      typedef struct {
        const char* macro;
        const char* path;
        const char* group;
        uint32_t count;
        bool optional;
      } UILoadoutGroupData;
      typedef struct {
        const char* macro;
        uint32_t amount;
        bool optional;
      } UILoadoutAmmoData;
      typedef struct {
        const char* ware;
      } UILoadoutSoftwareData;
      typedef struct {
        const char* macro;
        bool optional;
      } UILoadoutVirtualMacroData;
      typedef struct {
        const char* ware;
        const char* macro;
        int amount;
      } UIWareInfo;
      typedef struct {
        UILoadoutMacroData* weapons;
        uint32_t numweapons;
        UILoadoutMacroData* turrets;
        uint32_t numturrets;
        UILoadoutMacroData* shields;
        uint32_t numshields;
        UILoadoutMacroData* engines;
        uint32_t numengines;
        UILoadoutGroupData* turretgroups;
        uint32_t numturretgroups;
        UILoadoutGroupData* shieldgroups;
        uint32_t numshieldgroups;
        UILoadoutAmmoData* ammo;
        uint32_t numammo;
        UILoadoutAmmoData* units;
        uint32_t numunits;
        UILoadoutSoftwareData* software;
        uint32_t numsoftware;
        UILoadoutVirtualMacroData thruster;
      } UILoadout;
      typedef struct {
        uint32_t numweapons;
        uint32_t numturrets;
        uint32_t numshields;
        uint32_t numengines;
        uint32_t numturretgroups;
        uint32_t numshieldgroups;
        uint32_t numammo;
        uint32_t numunits;
        uint32_t numsoftware;
      } UILoadoutCounts;
      size_t GetNumUpgradeSlots(UniverseID destructibleid, const char* macroname, const char* upgradetypename);
      size_t GetNumVirtualUpgradeSlots(UniverseID objectid, const char* macroname, const char* upgradetypename);
      const char* GetUpgradeSlotCurrentMacro(UniverseID defensibleid, UniverseID moduleid, const char* upgradetypename, size_t slot);
      const char* GetVirtualUpgradeSlotCurrentMacro(UniverseID defensibleid, const char* upgradetypename, size_t slot);
      UpgradeGroup GetUpgradeSlotGroup(UniverseID destructibleid, const char* macroname, const char* upgradetypename, size_t slot);
      uint32_t GetNumUpgradeGroups(UniverseID destructibleid, const char* macroname);
      uint32_t GetUpgradeGroups(UpgradeGroup* result, uint32_t resultlen, UniverseID destructibleid, const char* macroname);
      bool IsUpgradeMacroCompatible(UniverseID defensibleid, UniverseID moduleid, const char* macroname, bool ismodule, const char* upgradetypename, size_t slot, const char* upgrademacroname);
      bool IsUpgradeGroupMacroCompatible(UniverseID destructibleid, const char* macroname, const char* path, const char* group, const char* upgradetypename, const char* upgrademacroname);
      bool IsVirtualUpgradeMacroCompatible(UniverseID defensibleid, const char* macroname, const char* upgradetypename, size_t slot, const char* upgrademacroname);
      bool IsAmmoMacroCompatible(const char* weaponmacroname, const char* ammomacroname);
      uint32_t GetNumLoadoutsInfo(UniverseID componentid, const char* macroname);
      uint32_t GetLoadoutsInfo(UILoadoutInfo* result, uint32_t resultlen, UniverseID componentid, const char* macroname);
      bool HasDefaultLoadout(const char* macroname);
      uint32_t GetNumWares(const char* tags, bool research, const char* licenceownerid, const char* exclusiontags);
      uint32_t GetWares(const char** result, uint32_t resultlen, const char* tags, bool research, const char* licenceownerid, const char* exclusiontags);
      void GetCurrentLoadoutCounts(UILoadoutCounts* result, UniverseID defensibleid, UniverseID moduleid);
      void GetCurrentLoadout(UILoadout* result, UniverseID defensibleid, UniverseID moduleid);
      uint32_t GetLoadoutCounts(UILoadoutCounts* result, UniverseID defensibleid, const char* macroname, const char* loadoutid);
      void GetLoadout(UILoadout* result, UniverseID defensibleid, const char* macroname, const char* loadoutid);
      void SaveLoadout(const char* macroname, UILoadout uiloadout, const char* source, const char* id, bool overwrite, const char* name, const char* desc);
      uint32_t GetMissileCargo(UIWareInfo* result, uint32_t resultlen, UniverseID containerid);
      UniverseID GetUpgradeSlotCurrentComponent(UniverseID destructibleid, const char* upgradetypename, size_t slot);
      bool SetAmmoOfWeapon(UniverseID weaponid, const char* newammomacro);
    ]]
  end)
  C = ffi.C
  has_ammo_setter = pcall(function()
    return C.SetAmmoOfWeapon
  end)
  log_md("HIGH Fit ammo=" .. tostring(has_ammo_setter)
    .. " LOG_ONLY=" .. tostring(LOG_ONLY))
  return true
end

local SLOT_TYPES = {
  { name = "engine", tags = "engine", virtual = false },
  { name = "shield", tags = "shield", virtual = false },
  { name = "weapon", tags = "weapon", virtual = false },
  { name = "turret", tags = "turret", virtual = false },
  { name = "thruster", tags = "thruster", virtual = true },
}

local function buf(ctype, n)
  n = tonumber(n) or 0
  if n < 1 then
    n = 1
  end
  return ffi.new(ctype .. "[?]", n)
end

local function alloc_loadout(counts)
  local lo = ffi.new("UILoadout")
  lo.weapons = buf("UILoadoutMacroData", counts.numweapons)
  lo.numweapons = counts.numweapons
  lo.turrets = buf("UILoadoutMacroData", counts.numturrets)
  lo.numturrets = counts.numturrets
  lo.shields = buf("UILoadoutMacroData", counts.numshields)
  lo.numshields = counts.numshields
  lo.engines = buf("UILoadoutMacroData", counts.numengines)
  lo.numengines = counts.numengines
  lo.turretgroups = buf("UILoadoutGroupData", counts.numturretgroups)
  lo.numturretgroups = counts.numturretgroups
  lo.shieldgroups = buf("UILoadoutGroupData", counts.numshieldgroups)
  lo.numshieldgroups = counts.numshieldgroups
  lo.ammo = buf("UILoadoutAmmoData", counts.numammo)
  lo.numammo = counts.numammo
  lo.units = buf("UILoadoutAmmoData", counts.numunits)
  lo.numunits = counts.numunits
  lo.software = buf("UILoadoutSoftwareData", counts.numsoftware)
  lo.numsoftware = counts.numsoftware
  return lo
end

local function log_chunks(prefix, items)
  if not items or #items < 1 then
    log_md(prefix .. " n=0")
    return
  end
  local i = 1
  local part = 1
  while i <= #items do
    local chunk = {}
    local n = 0
    while i <= #items and n < 12 do
      chunk[#chunk + 1] = items[i]
      i = i + 1
      n = n + 1
    end
    log_md(prefix .. " n=" .. #items .. " [" .. part .. "] " .. table.concat(chunk, ","))
    part = part + 1
  end
end

local function dump_macro_arr(prefix, kind, arr, n)
  n = tonumber(n) or 0
  log_md(prefix .. " " .. kind .. " count=" .. n)
  for i = 0, n - 1 do
    local row = arr[i]
    log_md(prefix .. " " .. kind .. " i=" .. i
      .. " slot=" .. tostring(tonumber(row.slot) or 0)
      .. " optional=" .. tostring(row.optional)
      .. " type=" .. ffi_str(row.upgradetypename)
      .. " macro=" .. ffi_str(row.macro))
  end
end

local function dump_group_arr(prefix, kind, arr, n)
  n = tonumber(n) or 0
  log_md(prefix .. " " .. kind .. " count=" .. n)
  for i = 0, n - 1 do
    local row = arr[i]
    log_md(prefix .. " " .. kind .. " i=" .. i
      .. " path=" .. ffi_str(row.path)
      .. " group=" .. ffi_str(row.group)
      .. " count=" .. tostring(tonumber(row.count) or 0)
      .. " optional=" .. tostring(row.optional)
      .. " macro=" .. ffi_str(row.macro))
  end
end

local function dump_ammo_arr(prefix, kind, arr, n)
  n = tonumber(n) or 0
  log_md(prefix .. " " .. kind .. " count=" .. n)
  for i = 0, n - 1 do
    local row = arr[i]
    log_md(prefix .. " " .. kind .. " i=" .. i
      .. " amount=" .. tostring(tonumber(row.amount) or 0)
      .. " optional=" .. tostring(row.optional)
      .. " macro=" .. ffi_str(row.macro))
  end
end

local function dump_software_arr(prefix, arr, n)
  n = tonumber(n) or 0
  log_md(prefix .. " software count=" .. n)
  for i = 0, n - 1 do
    log_md(prefix .. " software i=" .. i .. " ware=" .. ffi_str(arr[i].ware))
  end
end

local function dump_loadout(prefix, lo, counts)
  log_md(prefix .. " counts"
    .. " weapons=" .. tostring(tonumber(counts.numweapons) or 0)
    .. " turrets=" .. tostring(tonumber(counts.numturrets) or 0)
    .. " shields=" .. tostring(tonumber(counts.numshields) or 0)
    .. " engines=" .. tostring(tonumber(counts.numengines) or 0)
    .. " turretgroups=" .. tostring(tonumber(counts.numturretgroups) or 0)
    .. " shieldgroups=" .. tostring(tonumber(counts.numshieldgroups) or 0)
    .. " ammo=" .. tostring(tonumber(counts.numammo) or 0)
    .. " units=" .. tostring(tonumber(counts.numunits) or 0)
    .. " software=" .. tostring(tonumber(counts.numsoftware) or 0))
  dump_macro_arr(prefix, "engine", lo.engines, lo.numengines)
  dump_macro_arr(prefix, "weapon", lo.weapons, lo.numweapons)
  dump_macro_arr(prefix, "turret", lo.turrets, lo.numturrets)
  dump_macro_arr(prefix, "shield", lo.shields, lo.numshields)
  dump_group_arr(prefix, "turretgroup", lo.turretgroups, lo.numturretgroups)
  dump_group_arr(prefix, "shieldgroup", lo.shieldgroups, lo.numshieldgroups)
  dump_ammo_arr(prefix, "ammo", lo.ammo, lo.numammo)
  dump_ammo_arr(prefix, "units", lo.units, lo.numunits)
  dump_software_arr(prefix, lo.software, lo.numsoftware)
  log_md(prefix .. " thruster optional=" .. tostring(lo.thruster.optional)
    .. " macro=" .. ffi_str(lo.thruster.macro))
end

local function dump_current_loadout(id, label)
  local counts = ffi.new("UILoadoutCounts")
  local ok = pcall(function()
    C.GetCurrentLoadoutCounts(counts, id, 0)
  end)
  if not ok then
    log_md("LOW Fit " .. label .. " GetCurrentLoadoutCounts FAIL")
    return
  end
  local lo = alloc_loadout(counts)
  ok = pcall(function()
    C.GetCurrentLoadout(lo, id, 0)
  end)
  if not ok then
    log_md("LOW Fit " .. label .. " GetCurrentLoadout FAIL")
    return
  end
  dump_loadout("LOW Fit " .. label .. " current", lo, counts)
end

local function dump_named_loadout(id, shipmacro, loadoutid, label)
  local counts = ffi.new("UILoadoutCounts")
  local ok = pcall(function()
    C.GetLoadoutCounts(counts, id or 0, shipmacro or "", loadoutid)
  end)
  if not ok then
    log_md("LOW Fit " .. label .. " GetLoadoutCounts FAIL id=" .. tostring(loadoutid))
    return false
  end
  local lo = alloc_loadout(counts)
  ok = pcall(function()
    C.GetLoadout(lo, id or 0, shipmacro or "", loadoutid)
  end)
  if not ok then
    log_md("LOW Fit " .. label .. " GetLoadout FAIL id=" .. tostring(loadoutid))
    return false
  end
  dump_loadout("LOW Fit " .. label .. " namedkit id=" .. tostring(loadoutid), lo, counts)
  return true
end

local function num_slots(id, macro, spec)
  local n = 0
  local ok
  if spec.virtual then
    ok, n = pcall(function()
      return tonumber(C.GetNumVirtualUpgradeSlots(id, macro, spec.name)) or 0
    end)
  else
    ok, n = pcall(function()
      return tonumber(C.GetNumUpgradeSlots(id, macro, spec.name)) or 0
    end)
  end
  if not ok then
    return 0
  end
  return n
end

local function current_macro(id, spec, slot)
  local ok, p
  if spec.virtual then
    ok, p = pcall(function()
      return C.GetVirtualUpgradeSlotCurrentMacro(id, spec.name, slot)
    end)
  else
    ok, p = pcall(function()
      return C.GetUpgradeSlotCurrentMacro(id, 0, spec.name, slot)
    end)
  end
  if not ok or p == nil then
    return ""
  end
  return ffi_str(p)
end

local function slot_group(id, shipmacro, spec, slot)
  if spec.virtual then
    return "", ""
  end
  local ok, g = pcall(function()
    return C.GetUpgradeSlotGroup(id, shipmacro or "", spec.name, slot)
  end)
  if not ok or g == nil then
    return "", ""
  end
  return ffi_str(g.path), ffi_str(g.group)
end

local function compatible_slot(id, shipmacro, spec, slot, cand)
  local ok, yes
  if spec.virtual then
    ok, yes = pcall(function()
      return C.IsVirtualUpgradeMacroCompatible(id, shipmacro, spec.name, slot, cand)
    end)
  else
    ok, yes = pcall(function()
      return C.IsUpgradeMacroCompatible(id, 0, shipmacro, false, spec.name, slot, cand)
    end)
  end
  return ok and yes
end

local function compatible_group(id, shipmacro, spec, path, group, cand)
  if spec.virtual or path == "" or group == "" then
    return false
  end
  local ok, yes = pcall(function()
    return C.IsUpgradeGroupMacroCompatible(id, shipmacro, path, group, spec.name, cand)
  end)
  return ok and yes
end

local function ammo_compatible(weaponmacro, ammomacro)
  local ok, yes = pcall(function()
    return C.IsAmmoMacroCompatible(weaponmacro, ammomacro)
  end)
  return ok and yes
end

local function ware_macro(wareid)
  if GetWareData then
    local ok, m = pcall(GetWareData, wareid, "component")
    if ok and m and m ~= "" then
      return m
    end
    ok, m = pcall(GetWareData, wareid, "macro")
    if ok and m and m ~= "" then
      return m
    end
  end
  if type(wareid) == "string" and wareid:match("_macro$") then
    return wareid
  end
  return tostring(wareid or "")
end

local function ware_mk(wareid)
  return _G.CM90FitRule.ware_mk(wareid)
end

-- Ware price is the only quality signal the engine reports per module.
local function ware_price(wareid)
  if GetWareData then
    local ok, v = pcall(GetWareData, wareid, "maxprice")
    if ok and tonumber(v) and tonumber(v) > 0 then
      return tonumber(v)
    end
    ok, v = pcall(GetWareData, wareid, "minprice")
    if ok and tonumber(v) and tonumber(v) > 0 then
      return tonumber(v)
    end
  end
  return 0
end

-- The macro carries its own mk (used by the game UI). Modded macros
-- without mk fall back to the _mkN suffix of the ware id.
local function macro_mk(macro, wareid)
  if GetMacroData and macro and macro ~= "" then
    local ok, v = pcall(GetMacroData, macro, "mk")
    if ok and tonumber(v) then
      return tonumber(v)
    end
  end
  return ware_mk(wareid)
end

-- Price of an installed macro: macro -> ware -> ware price.
local function macro_price(macro)
  if GetMacroData and macro and macro ~= "" then
    local ok, ware = pcall(GetMacroData, macro, "ware")
    if ok and ware and ware ~= "" then
      return ware_price(ware)
    end
  end
  return 0
end

local function list_wares(tags)
  if warepool[tags] then
    return warepool[tags]
  end
  local out = {}
  local ok, n = pcall(function()
    return tonumber(C.GetNumWares(tags, false, "", "")) or 0
  end)
  if not ok then
    log_md("LOW Fit warepool tag=" .. tags .. " GetNumWares FAIL")
    warepool[tags] = out
    return out
  end
  local cap = n
  if cap > 400 then
    cap = 400
  end
  if n < 1 then
    log_md("LOW Fit warepool tag=" .. tags .. " n=0")
    warepool[tags] = out
    return out
  end
  local raw = ffi.new("const char*[?]", cap)
  local got = 0
  ok, got = pcall(function()
    return tonumber(C.GetWares(raw, cap, tags, false, "", "")) or 0
  end)
  if not ok then
    log_md("LOW Fit warepool tag=" .. tags .. " GetWares FAIL n=" .. tostring(n))
    warepool[tags] = out
    return out
  end
  local macros = {}
  for i = 0, got - 1 do
    local id = ffi_str(raw[i])
    if id ~= "" then
      out[#out + 1] = id
      macros[#macros + 1] = ware_macro(id)
    end
  end
  log_md("LOW Fit warepool tag=" .. tags .. " n=" .. tostring(n) .. " got=" .. tostring(got) .. " truncated=" .. tostring(n > cap))
  log_md("HIGH Fit pretenders tag=" .. tags .. " n=" .. tostring(got) .. " truncated=" .. tostring(n > cap))
  log_chunks("LOW Fit warepool tag=" .. tags .. " wares", out)
  log_chunks("LOW Fit warepool tag=" .. tags .. " macros", macros)
  warepool[tags] = out
  return out
end

local function dump_upgrade_groups(id, shipmacro, label)
  local n = 0
  local ok
  ok, n = pcall(function()
    return tonumber(C.GetNumUpgradeGroups(id, shipmacro or "")) or 0
  end)
  if not ok then
    log_md("LOW Fit " .. label .. " GetNumUpgradeGroups FAIL")
    return
  end
  log_md("LOW Fit " .. label .. " groups n=" .. tostring(n))
  if n < 1 then
    return
  end
  local arr = buf("UpgradeGroup", n)
  local got = 0
  ok, got = pcall(function()
    return tonumber(C.GetUpgradeGroups(arr, n, id, shipmacro or "")) or 0
  end)
  if not ok then
    log_md("LOW Fit " .. label .. " GetUpgradeGroups FAIL")
    return
  end
  for i = 0, got - 1 do
    log_md("LOW Fit " .. label .. " group i=" .. i
      .. " path=" .. ffi_str(arr[i].path)
      .. " group=" .. ffi_str(arr[i].group))
  end
end

local function snapshot(id, shipmacro, label)
  local filled = 0
  local empty = 0
  log_md("HIGH Fit " .. label .. " macro=" .. tostring(shipmacro))
  for t = 1, #SLOT_TYPES do
    local spec = SLOT_TYPES[t]
    local n = num_slots(id, shipmacro, spec)
    local f, e = 0, 0
    for slot = 1, n do
      local cur = current_macro(id, spec, slot)
      local path, group = slot_group(id, shipmacro, spec, slot)
      if cur == "" then
        e = e + 1
        empty = empty + 1
        log_md("MID Fit " .. label .. " " .. spec.name .. " slot=" .. slot
          .. " path=" .. path .. " group=" .. group .. " empty")
      else
        f = f + 1
        filled = filled + 1
        log_md("MID Fit " .. label .. " " .. spec.name .. " slot=" .. slot
          .. " path=" .. path .. " group=" .. group .. " macro=" .. cur)
      end
    end
    log_md("HIGH Fit " .. label .. " " .. spec.name .. " slots=" .. n .. " filled=" .. f .. " empty=" .. e)
  end
  log_md("HIGH Fit " .. label .. " total filled=" .. filled .. " empty=" .. empty)
  return filled, empty
end

local function candidate_rows(id, shipmacro, spec, slot, path, group, wares, missile_kind, mode)
  local rows = {}
  for i = 1, #wares do
    local cand = ware_macro(wares[i])
    if cand and cand ~= "" then
      local row = {
        macro = cand,
        mk = macro_mk(cand, wares[i]),
        price = ware_price(wares[i]),
        slotok = compatible_slot(id, shipmacro, spec, slot, cand),
        groupok = compatible_group(id, shipmacro, spec, path, group, cand),
      }
      if missile_kind then
        row.missile = missile_kind(cand)
      end
      rows[#rows + 1] = row
    end
  end
  return rows
end

local function scan_candidates(id, shipmacro, spec, slot, path, group, wares)
  return _G.CM90FitRule.pick_best(candidate_rows(id, shipmacro, spec, slot, path, group, wares))
end

local function spec_by_name(name)
  name = tostring(name or "")
  for t = 1, #SLOT_TYPES do
    if SLOT_TYPES[t].name == name then
      return SLOT_TYPES[t]
    end
  end
  return { name = name, tags = name, virtual = (name == "thruster") }
end

local function slot_key(spec, slot)
  return spec.name .. ":" .. tostring(slot)
end

local function collect_found_picks(id, shipmacro, mode)
  mode = mode or "compat"
  log_md("HIGH Fit pretenders start mode=" .. mode)
  local missile_kind = nil
  if mode == "guns" or mode == "missiles" then
    local missilemacros = {}
    local missiles = list_wares("missile")
    for i = 1, #missiles do
      local cand = ware_macro(missiles[i])
      if cand ~= "" then
        missilemacros[#missilemacros + 1] = cand
      end
    end
    local cache = {}
    missile_kind = function(weaponmacro)
      if cache[weaponmacro] == nil then
        cache[weaponmacro] = _G.CM90FitRule.is_missile_weapon(
          weaponmacro, missilemacros, ammo_compatible)
      end
      return cache[weaponmacro]
    end
  end
  local slots = {}
  for t = 1, #SLOT_TYPES do
    local spec = SLOT_TYPES[t]
    local armament = spec.name == "weapon" or spec.name == "turret"
    local wares = list_wares(spec.tags)
    local n = num_slots(id, shipmacro, spec)
    for slot = 1, n do
      local cur = current_macro(id, spec, slot)
      local path, group = slot_group(id, shipmacro, spec, slot)
      local currentmissile = nil
      if armament and missile_kind and cur ~= "" then
        currentmissile = missile_kind(cur)
      end
      local replace = armament and cur ~= ""
        and not _G.CM90FitRule.armament_allowed(currentmissile, mode)
      -- Candidates are built for every slot: an occupied slot can be
      -- upgraded when a compatible candidate strictly outranks the
      -- standing module (walk_hull decides).
      local candidates = candidate_rows(id, shipmacro, spec, slot, path, group, wares,
        armament and missile_kind or nil, armament and mode or nil)
      local display = candidates
      local fallback = false
      if armament then
        display, fallback = _G.CM90FitRule.armament_set(candidates, mode)
      end
      local pick, slotcompat, groupcompat, names = _G.CM90FitRule.pick_best(display)
      log_md("MID Fit compat " .. spec.name .. " slot=" .. slot
        .. " path=" .. path .. " group=" .. group
        .. " slotcompat=" .. slotcompat
        .. " groupcompat=" .. groupcompat
        .. " mode=" .. mode
        .. " replace=" .. tostring(replace)
        .. " occupied=" .. tostring(cur ~= "")
        .. " fallback=" .. tostring(fallback)
        .. " pick=" .. tostring(pick))
      for r = 1, #candidates do
        local cr = candidates[r]
        if cr.slotok or cr.groupok then
          local rank = _G.CM90FitRule.rank_candidate(cr)
          log_md("LOW Fit rank " .. spec.name .. " slot=" .. slot
            .. " macro=" .. cr.macro
            .. " price=" .. tostring(rank.price)
            .. " mk=" .. tostring(rank.mk)
            .. " penalty=" .. tostring(rank.penalty))
        end
      end
      log_chunks("LOW Fit candidates " .. spec.name .. " slot=" .. slot, names)
      if pick then
        local picked = nil
        for r = 1, #candidates do
          if candidates[r].macro == pick then
            picked = candidates[r]
            break
          end
        end
        log_md("HIGH Fit fitting pick " .. spec.name .. " slot=" .. slot
          .. " macro=" .. pick
          .. " price=" .. tostring(picked and picked.price or "?")
          .. " mk=" .. tostring(picked and picked.mk or "?")
          .. " compat=" .. slotcompat .. " mode=" .. mode)
      else
        log_md("MID Fit none " .. spec.name .. " slot=" .. slot .. " path=" .. path
          .. " group=" .. group .. " mode=" .. mode)
      end
      slots[#slots + 1] = {
        spec = spec,
        name = spec.name,
        slot = slot,
        current = cur,
        currentmissile = currentmissile,
        currentmk = macro_mk(cur, nil),
        currentprice = macro_price(cur),
        path = path,
        group = group,
        candidates = candidates,
      }
    end
  end
  local picks = _G.CM90FitRule.walk_hull(slots, mode)
  for p = 1, #picks do
    log_md("HIGH Fit fitting result " .. (picks[p].spec and picks[p].spec.name or "?")
      .. " slot=" .. tostring(picks[p].slot)
      .. " macro=" .. tostring(picks[p].macro)
      .. " source=" .. tostring(picks[p].source))
  end
  log_md("HIGH Fit fitting n=" .. #picks .. " mode=" .. mode)
  return picks
end

-- Occupied slots. Found path only.
-- generate_loadout replaces the whole loadout. A module already on the hull
-- is wiped unless its ware is in the list. Keep the current macro; do not
-- replace it with a higher _mk candidate.
local function collect_occupied(id, shipmacro)
  local picks = {}
  for t = 1, #SLOT_TYPES do
    local spec = SLOT_TYPES[t]
    local n = num_slots(id, shipmacro, spec)
    for slot = 1, n do
      local cur = current_macro(id, spec, slot)
      if cur ~= "" then
        local path, group = slot_group(id, shipmacro, spec, slot)
        log_md("HIGH Fit found occupied keep " .. spec.name .. " slot=" .. slot
          .. " macro=" .. cur)
        picks[#picks + 1] = {
          spec = spec,
          slot = slot,
          path = path,
          group = group,
          macro = cur,
          source = "found-occupied",
        }
      end
    end
  end
  return picks
end

-- Occupied virtual slots (thruster). Found path only.
-- generate_loadout replaces the whole loadout, so a thruster already on the naked hull
-- is wiped unless its ware is in the list. Empty-slot picks never see it.
local function collect_occupied_virtual(id, shipmacro)
  local picks = {}
  for t = 1, #SLOT_TYPES do
    local spec = SLOT_TYPES[t]
    if spec.virtual then
      local wares = list_wares(spec.tags)
      local n = num_slots(id, shipmacro, spec)
      for slot = 1, n do
        local cur = current_macro(id, spec, slot)
        if cur ~= "" then
          local path, group = slot_group(id, shipmacro, spec, slot)
          local pick, slotcompat, groupcompat, names = scan_candidates(id, shipmacro, spec, slot, path, group, wares)
          log_md("MID Fit compat " .. spec.name .. " slot=" .. slot
            .. " occupied=" .. cur
            .. " path=" .. path .. " group=" .. group
            .. " slotcompat=" .. slotcompat
            .. " groupcompat=" .. groupcompat
            .. " pick=" .. tostring(pick))
          log_chunks("LOW Fit candidates " .. spec.name .. " slot=" .. slot, names)
          local macro = pick or cur
          log_md("HIGH Fit fitting pick " .. spec.name .. " slot=" .. slot
            .. " macro=" .. macro .. " compat=" .. slotcompat .. " src=occupied-virtual")
          picks[#picks + 1] = {
            spec = spec,
            slot = slot,
            path = path,
            group = group,
            macro = macro,
            source = "found-virtual",
          }
        end
      end
    end
  end
  return picks
end

local function copy_macro_rows(arr, n, fallback)
  local out = {}
  n = tonumber(n) or 0
  for i = 0, n - 1 do
    local typ = ffi_str(arr[i].upgradetypename)
    if typ == "" then
      typ = fallback
    end
    out[#out + 1] = {
      type = typ,
      slot = tonumber(arr[i].slot) or 0,
      macro = ffi_str(arr[i].macro),
    }
  end
  return out
end

local function copy_group_rows(arr, n, fallback)
  local out = {}
  n = tonumber(n) or 0
  for i = 0, n - 1 do
    out[#out + 1] = {
      type = fallback,
      path = ffi_str(arr[i].path),
      group = ffi_str(arr[i].group),
      count = tonumber(arr[i].count) or 0,
      macro = ffi_str(arr[i].macro),
    }
  end
  return out
end

local function read_named_kit(id, shipmacro, loadoutid)
  local counts = ffi.new("UILoadoutCounts")
  local ok = pcall(function()
    C.GetLoadoutCounts(counts, id or 0, shipmacro or "", loadoutid)
  end)
  if not ok then
    log_md("LOW Fit kit GetLoadoutCounts FAIL id=" .. tostring(loadoutid))
    return nil
  end
  local lo = alloc_loadout(counts)
  ok = pcall(function()
    C.GetLoadout(lo, id or 0, shipmacro or "", loadoutid)
  end)
  if not ok then
    log_md("LOW Fit kit GetLoadout FAIL id=" .. tostring(loadoutid))
    return nil
  end
  dump_loadout("LOW Fit before-install namedkit id=" .. tostring(loadoutid), lo, counts)
  return {
    macros = (function()
      local rows = {}
      local chunk = copy_macro_rows(lo.engines, lo.numengines, "engine")
      for i = 1, #chunk do
        rows[#rows + 1] = chunk[i]
      end
      chunk = copy_macro_rows(lo.weapons, lo.numweapons, "weapon")
      for i = 1, #chunk do
        rows[#rows + 1] = chunk[i]
      end
      chunk = copy_macro_rows(lo.turrets, lo.numturrets, "turret")
      for i = 1, #chunk do
        rows[#rows + 1] = chunk[i]
      end
      chunk = copy_macro_rows(lo.shields, lo.numshields, "shield")
      for i = 1, #chunk do
        rows[#rows + 1] = chunk[i]
      end
      return rows
    end)(),
    groups = (function()
      local rows = copy_group_rows(lo.turretgroups, lo.numturretgroups, "turret")
      local shields = copy_group_rows(lo.shieldgroups, lo.numshieldgroups, "shield")
      for i = 1, #shields do
        rows[#rows + 1] = shields[i]
      end
      return rows
    end)(),
    ammo = (function()
      local rows = {}
      local n = tonumber(lo.numammo) or 0
      for i = 0, n - 1 do
        rows[#rows + 1] = {
          macro = ffi_str(lo.ammo[i].macro),
          amount = tonumber(lo.ammo[i].amount) or 0,
        }
      end
      return rows
    end)(),
    thruster = ffi_str(lo.thruster.macro),
    software = (function()
      local rows = {}
      local n = tonumber(lo.numsoftware) or 0
      for i = 0, n - 1 do
        rows[#rows + 1] = ffi_str(lo.software[i].ware)
      end
      return rows
    end)(),
  }
end

local function find_slot_for_macro(id, shipmacro, spec, macroname, used)
  local n = num_slots(id, shipmacro, spec)
  local empty_hit = nil
  local any_hit = nil
  for slot = 1, n do
    if not used[slot_key(spec, slot)] then
      if compatible_slot(id, shipmacro, spec, slot, macroname) then
        if not any_hit then
          any_hit = slot
        end
        if current_macro(id, spec, slot) == "" and not empty_hit then
          empty_hit = slot
        end
      end
    end
  end
  return empty_hit or any_hit
end

local function collect_preset_wanted(id, shipmacro, loadoutid)
  local kit = read_named_kit(id, shipmacro, loadoutid)
  local wanted = {}
  if not kit then
    log_md("HIGH Fit kit abort: named loadout unreadable id=" .. tostring(loadoutid))
    return wanted
  end
  local used = {}
  for i = 1, #kit.macros do
    local row = kit.macros[i]
    if row.macro ~= "" then
      local spec = spec_by_name(row.type)
      local slot = tonumber(row.slot) or 0
      if slot < 1 or used[slot_key(spec, slot)] then
        slot = find_slot_for_macro(id, shipmacro, spec, row.macro, used) or 0
      end
      if slot < 1 then
        log_md("HIGH Fit preset unmatched type=" .. spec.name .. " macro=" .. row.macro)
      else
        used[slot_key(spec, slot)] = true
        wanted[#wanted + 1] = {
          spec = spec,
          slot = slot,
          macro = row.macro,
          source = "preset-slot",
        }
      end
    end
  end
  for i = 1, #kit.groups do
    local g = kit.groups[i]
    if g.macro ~= "" then
      local spec = spec_by_name(g.type)
      local n = num_slots(id, shipmacro, spec)
      local placed = 0
      local need = g.count
      if need < 1 then
        need = n
      end
      for slot = 1, n do
        if placed >= need then
          break
        end
        local path, group = slot_group(id, shipmacro, spec, slot)
        if path == g.path and group == g.group and not used[slot_key(spec, slot)] then
          used[slot_key(spec, slot)] = true
          wanted[#wanted + 1] = {
            spec = spec,
            slot = slot,
            path = path,
            group = group,
            macro = g.macro,
            source = "preset-group",
          }
          placed = placed + 1
        end
      end
      if placed < g.count then
        log_md("HIGH Fit preset group short type=" .. spec.name
          .. " path=" .. g.path .. " group=" .. g.group
          .. " want=" .. tostring(g.count) .. " placed=" .. tostring(placed)
          .. " macro=" .. g.macro)
      end
    end
  end
  if kit.thruster ~= "" then
    local spec = spec_by_name("thruster")
    wanted[#wanted + 1] = {
      spec = spec,
      slot = 1,
      macro = kit.thruster,
      source = "preset-thruster",
    }
  end
  log_md("HIGH Fit kit preset id=" .. tostring(loadoutid)
    .. " slots=" .. #wanted
    .. " groups=" .. #kit.groups
    .. " ammo=" .. #kit.ammo
    .. " thruster=" .. kit.thruster)
  return wanted, kit
end

local function macro_to_ware(macroname)
  macroname = tostring(macroname or "")
  if macroname == "" then
    return ""
  end
  if GetMacroData then
    local ok, w = pcall(GetMacroData, macroname, "ware")
    if ok and w and w ~= "" then
      return tostring(w)
    end
  end
  for _, list in pairs(warepool) do
    for i = 1, #list do
      if ware_macro(list[i]) == macroname then
        return list[i]
      end
    end
  end
  return macroname:gsub("_macro$", "")
end

local function install_wanted(id, wanted, overwrite)
  if LOG_ONLY then
    log_md("HIGH Fit install skipped LOG_ONLY n=" .. #wanted)
    return 0, #wanted
  end
  log_md("HIGH Fit install via loadout n=" .. #wanted)
  return 0, #wanted
end

local function ware_ids_for(wanted, kit)
  local raw = {}
  for i = 1, #(wanted or {}) do
    raw[#raw + 1] = macro_to_ware(wanted[i].macro)
  end
  if kit then
    raw[#raw + 1] = macro_to_ware(kit.thruster)
    for i = 1, #(kit.ammo or {}) do
      raw[#raw + 1] = macro_to_ware(kit.ammo[i].macro)
    end
    for i = 1, #(kit.software or {}) do
      raw[#raw + 1] = kit.software[i]
    end
  end
  return _G.CM90FitRule.unique_ids(raw)
end

local function send_ammo_apply(kit)
  local ammo = kit and kit.ammo or {}
  log_md("HIGH Fit md-ammo n=" .. #ammo)
  for i = 1, #ammo do
    local ware = macro_to_ware(ammo[i].macro)
    log_md("LOW Fit md-ammo i=" .. i .. " id=" .. ware)
    notify_md("found_ammo", ware)
  end
end

local function send_ware_apply(mode, wares, control, kit)
  local clear_name = "found_clear"
  local ware_name = "found_ware"
  if mode == "preset" then
    clear_name = "preset_clear"
    ware_name = "preset_ware"
  end
  log_md("HIGH Fit md-wares mode=" .. mode .. " n=" .. #wares .. " control=" .. tostring(control))
  notify_md(clear_name, "1")
  if mode ~= "preset" then
    send_ammo_apply(kit)
  end
  for i = 1, #wares do
    log_md("LOW Fit md-ware i=" .. i .. " id=" .. wares[i])
    notify_md(ware_name, wares[i])
  end
  notify_md(control, tostring(#wares))
end

local function verify_wanted(id, wanted)
  local ok_n = 0
  local miss_n = 0
  if not wanted then
    log_md("HIGH Fit verify skip: no kit")
    log_md("HIGH Fit result FAIL no-kit")
    return
  end
  for i = 1, #wanted do
    local row = wanted[i]
    local got = current_macro(id, row.spec, row.slot)
    if got == row.macro then
      ok_n = ok_n + 1
      log_md("MID Fit verify-ok " .. row.spec.name .. " slot=" .. row.slot
        .. " macro=" .. row.macro .. " src=" .. tostring(row.source))
    else
      miss_n = miss_n + 1
      log_md("HIGH Fit verify-miss " .. row.spec.name .. " slot=" .. row.slot
        .. " want=" .. row.macro .. " got=" .. tostring(got) .. " src=" .. tostring(row.source))
    end
  end
  log_md("HIGH Fit verify n=" .. #wanted .. " ok=" .. ok_n .. " miss=" .. miss_n)
  if #wanted < 1 then
    log_md("HIGH Fit result FAIL empty-wanted")
  elseif miss_n < 1 then
    log_md("HIGH Fit result SUCCESS n=" .. #wanted .. " ok=" .. ok_n)
  else
    log_md("HIGH Fit result FAIL miss=" .. miss_n .. " ok=" .. ok_n .. " n=" .. #wanted)
  end
end

local function try_ammo(id, shipmacro, kit)
  if not kit or not kit.ammo then
    return
  end
  if not has_ammo_setter then
    log_md("HIGH Fit ammo skip: no SetAmmoOfWeapon")
    return
  end
  local kinds = {
    { name = "weapon", virtual = false },
    { name = "turret", virtual = false },
  }
  local placed = 0
  for a = 1, #kit.ammo do
    local ammomacro = kit.ammo[a].macro
    if ammomacro ~= "" then
      for k = 1, #kinds do
        local spec = kinds[k]
        local n = num_slots(id, shipmacro, spec)
        for slot = 1, n do
          local weapon = current_macro(id, spec, slot)
          if weapon ~= "" and ammo_compatible(weapon, ammomacro) then
            local comp = 0
            local okc
            okc, comp = pcall(function()
              return C.GetUpgradeSlotCurrentComponent(id, spec.name, slot)
            end)
            if okc and comp and comp ~= 0 then
              local ok, res = pcall(function()
                return C.SetAmmoOfWeapon(comp, ammomacro)
              end)
              if ok and res then
                placed = placed + 1
                log_md("HIGH Fit ammo-ok " .. spec.name .. " slot=" .. slot
                  .. " weapon=" .. weapon .. " ammo=" .. ammomacro)
              else
                log_md("HIGH Fit ammo-fail " .. spec.name .. " slot=" .. slot
                  .. " weapon=" .. weapon .. " ammo=" .. ammomacro
                  .. " pcall=" .. tostring(ok) .. " ret=" .. tostring(res))
              end
            end
          end
        end
      end
    end
  end
  log_md("HIGH Fit ammo placed=" .. placed .. " kit=" .. #kit.ammo)
end

local function dump_missile_cargo(id, label)
  local arr = buf("UIWareInfo", 64)
  local got = 0
  local ok
  ok, got = pcall(function()
    return tonumber(C.GetMissileCargo(arr, 64, id)) or 0
  end)
  if not ok then
    log_md("LOW Fit " .. label .. " GetMissileCargo FAIL")
    return
  end
  log_md("LOW Fit " .. label .. " missilecargo n=" .. tostring(got))
  for i = 0, got - 1 do
    log_md("LOW Fit " .. label .. " missilecargo i=" .. i
      .. " ware=" .. ffi_str(arr[i].ware)
      .. " macro=" .. ffi_str(arr[i].macro)
      .. " amount=" .. tostring(tonumber(arr[i].amount) or 0))
  end
end

-- Ammo kit for the found path. Takes the finished fitting list, asks the
-- engine which missiles fit each armed weapon/turret slot, and lets the pure
-- rule pick the best unique set. The result feeds ware_ids_for (so the
-- missiles reach generate_loadout) and try_ammo (so weapons get their ammo).
local function collect_ammo_kit(wanted)
  local missiles = list_wares("missile")
  local slots = {}
  for i = 1, #(wanted or {}) do
    local row = wanted[i]
    local name = row.spec and row.spec.name or ""
    if (name == "weapon" or name == "turret") and row.macro and row.macro ~= "" then
      local candidates = {}
      for m = 1, #missiles do
        local cand = ware_macro(missiles[m])
        if cand ~= "" then
          candidates[#candidates + 1] = {
            macro = cand,
            mk = macro_mk(cand, missiles[m]),
            price = ware_price(missiles[m]),
            ok = ammo_compatible(row.macro, cand),
          }
        end
      end
      slots[#slots + 1] = { macro = row.macro, candidates = candidates }
    end
  end
  local ammo = _G.CM90FitRule.plan_ammo(slots)
  for a = 1, #ammo do
    log_md("HIGH Fit ammo pick macro=" .. ammo[a].macro)
  end
  return { ammo = ammo, thruster = nil, software = nil }
end

local function log_ammo(id, shipmacro, label)
  label = label or "ammo"
  dump_missile_cargo(id, label)
  local missiles = list_wares("missile")
  local kinds = {
    { name = "weapon", virtual = false },
    { name = "turret", virtual = false },
  }
  for k = 1, #kinds do
    local spec = kinds[k]
    local n = num_slots(id, shipmacro, spec)
    for slot = 1, n do
      local cur = current_macro(id, spec, slot)
      if cur ~= "" then
        local names = {}
        for i = 1, #missiles do
          local cand = ware_macro(missiles[i])
          if cand ~= "" and ammo_compatible(cur, cand) then
            names[#names + 1] = cand
          end
        end
        log_md("MID Fit ammo " .. spec.name .. " slot=" .. slot
          .. " weapon=" .. cur .. " compat=" .. #names)
        log_chunks("LOW Fit ammo candidates " .. spec.name .. " slot=" .. slot, names)
      else
        log_md("MID Fit ammo " .. spec.name .. " slot=" .. slot .. " skip empty weapon")
      end
    end
  end
end

local function on_list(_, macroid)
  macroid = tostring(macroid or "")
  debug("HIGH Fit ListLoadouts macro=" .. macroid)
  warepool = {}
  if not init_ffi() or macroid == "" then
    notify_md("presets_ready", "0")
    return
  end
  local n = 0
  local ok
  ok, n = pcall(function()
    return tonumber(C.GetNumLoadoutsInfo(0, macroid)) or 0
  end)
  if not ok then
    n = 0
  end
  local hasdef = false
  pcall(function()
    hasdef = C.HasDefaultLoadout(macroid) and true or false
  end)
  log_md("HIGH Fit loadouts macro=" .. macroid .. " n=" .. tostring(n) .. " hasDefault=" .. tostring(hasdef))
  if n < 1 then
    notify_md("presets_ready", "0")
    return
  end
  if n > 16 then
    n = 16
  end
  local info = ffi.new("UILoadoutInfo[?]", n)
  local got = 0
  ok, got = pcall(function()
    return tonumber(C.GetLoadoutsInfo(info, n, 0, macroid)) or 0
  end)
  if not ok then
    got = 0
  end
  local sent = 0
  local rows = {}
  for i = 0, got - 1 do
    local id = ffi_str(info[i].id)
    if id ~= "" then
      local name = ffi_str(info[i].name)
      local del = false
      pcall(function()
        del = info[i].deleteable and true or false
      end)
      local kind = "author"
      if id:match("^player_") or del then
        kind = "player"
      end
      if name == "" then
        name = id
      end
      rows[#rows + 1] = { kind = kind, id = id, name = name, del = del }
      log_md("MID Fit named loadout kind=" .. kind .. " id=" .. id .. " name=" .. name .. " deleteable=" .. tostring(del))
    end
  end
  for r = 1, #rows do
    local row = rows[r]
    notify_md("preset_kind", row.kind)
    notify_md("preset", row.id)
    notify_md("preset_name", row.name)
    sent = sent + 1
  end
  notify_md("presets_ready", tostring(sent))
  for r = 1, #rows do
    dump_named_loadout(0, macroid, rows[r].id, "list")
  end
end

local function on_job(_, payload)
  payload = tostring(payload or "compat")
  if payload:sub(1, 7) == "preset|" then
    job.mode = "preset"
    job.loadoutid = payload:sub(8)
  elseif payload == "guns" or payload == "missiles" then
    job.mode = payload
    job.loadoutid = ""
  else
    job.mode = "compat"
    job.loadoutid = ""
  end
  debug("HIGH Fit job mode=" .. job.mode .. " id=" .. job.loadoutid)
end

local function log_before_install(mode, wanted, extra)
  extra = extra or ""
  log_md("HIGH Fit before-install mode=" .. mode .. " n=" .. #wanted .. extra)
  for i = 1, #wanted do
    local row = wanted[i]
    log_md("HIGH Fit before-install " .. row.spec.name .. " slot=" .. row.slot
      .. " macro=" .. tostring(row.macro)
      .. " path=" .. tostring(row.path or "")
      .. " group=" .. tostring(row.group or ""))
  end
end

local function finish_stage3(id, shipmacro, wanted, kit)
  try_ammo(id, shipmacro, kit)
  log_ammo(id, shipmacro, "after-install")
  log_md("HIGH Fit after-install")
  dump_current_loadout(id, "after-install")
  snapshot(id, shipmacro, "after-install")
  verify_wanted(id, wanted)
end

local function on_fit_verify(_, obj)
  if not init_ffi() then
    log_md("HIGH Fit verify abort: no ffi")
    log_md("HIGH Fit result FAIL no-ffi")
    return
  end
  local id = ship_id(obj)
  local macro = ship_macro(obj)
  if not id then
    log_md("HIGH Fit verify abort: no ship id")
    log_md("HIGH Fit result FAIL no-ship")
    return
  end
  log_md("HIGH Fit after-install after md apply mode=" .. job.mode .. " loadout=" .. job.loadoutid)
  local remembered = pending_by_ship[tostring(id)]
  pending_by_ship[tostring(id)] = nil
  local wanted = remembered and remembered.wanted or nil
  local kit = remembered and remembered.kit or nil
  finish_stage3(id, macro, wanted, kit)
end

local function fit_api()
  return {
    log_md = log_md,
    job = job,
    LOG_ONLY = LOG_ONLY,
    collect_preset_wanted = collect_preset_wanted,
    log_before_install = log_before_install,
    finish_stage3 = finish_stage3,
    install_wanted = install_wanted,
    notify_md = notify_md,
    ware_ids_for = ware_ids_for,
    send_ware_apply = send_ware_apply,
    collect_found_picks = collect_found_picks,
    collect_ammo_kit = collect_ammo_kit,
    collect_occupied_virtual = collect_occupied_virtual,
    collect_occupied = collect_occupied,
    set_pending = function(id, wanted, kit)
      pending_by_ship[tostring(id)] = { wanted = wanted, kit = kit }
    end,
  }
end

local function on_fit(_, obj)
  if not init_ffi() then
    log_md("HIGH Fit abort: no ffi")
    log_md("HIGH Fit result FAIL no-ffi")
    return
  end
  local id = ship_id(obj)
  local macro = ship_macro(obj)
  if not id then
    log_md("HIGH Fit abort: no ship id")
    log_md("HIGH Fit result FAIL no-ship")
    return
  end
  local hasdef = false
  pcall(function()
    hasdef = C.HasDefaultLoadout(macro) and true or false
  end)
  log_md("HIGH Fit naked start LOG_ONLY=" .. tostring(LOG_ONLY)
    .. " mode=" .. job.mode
    .. " loadout=" .. job.loadoutid
    .. " hasDefault=" .. tostring(hasdef)
    .. " macro=" .. tostring(macro))
  dump_current_loadout(id, "naked")
  dump_upgrade_groups(id, macro, "naked")
  local naked_filled, naked_empty = snapshot(id, macro, "naked")
  log_md("HIGH Fit naked done filled=" .. tostring(naked_filled) .. " empty=" .. tostring(naked_empty))
  log_ammo(id, macro, "naked")
  local api = fit_api()
  if job.mode == "preset" and job.loadoutid ~= "" then
    if not (_G.CM90Fit and _G.CM90Fit.install_preset) then
      log_md("HIGH Fit result FAIL preset-bridge")
      return
    end
    _G.CM90Fit.install_preset(api, id, macro)
    return
  end
  if not (_G.CM90Fit and _G.CM90Fit.install_found) then
    log_md("HIGH Fit result FAIL found-bridge")
    return
  end
  _G.CM90Fit.install_found(api, id, macro, job.mode)
end

local function init()
  debug("HIGH Fit lua init LOG_ONLY=" .. tostring(LOG_ONLY))
  if not RegisterEvent then
    debug("HIGH Fit RegisterEvent missing")
    return
  end
  RegisterEvent("CheatMenu90.ListLoadouts", on_list)
  RegisterEvent("CheatMenu90.SetJob", on_job)
  RegisterEvent("CheatMenu90.Fit", on_fit)
  RegisterEvent("CheatMenu90.FitVerify", on_fit_verify)
  debug("HIGH Fit lua ready")
end

if Register_OnLoad_Init then
  Register_OnLoad_Init(init, "cm90_fit")
else
  init()
end
