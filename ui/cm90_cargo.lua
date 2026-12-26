-- Cheat Menu 9.0: cargo / drone bays of a spawned ship (Step 7 Cargo hold).
-- Own file of the feature. MD owns the queue and calls add_cargo / add_ammo;
-- here is only the engine compatibility filter IsUnitMacroCompatible.
-- MD signals CheatMenu90.DronesFor with the ship object. We answer one
-- event 'drone_macro' (macro id string) per compatible unit and always close
-- with 'drones_done' (count), even when the scan fails.

local C
local ffi
local candidate_cache = nil
local recipe_cache = {}

local function debug(msg)
  if DebugError then
    DebugError("[CM90] " .. tostring(msg))
  end
end

local function notify_md(control, payload)
  if AddUITriggeredEvent then
    AddUITriggeredEvent("CM90Cargo", control, payload)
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
  if type(obj) == "string" and ConvertStringTo64Bit then
    local sok, sid = pcall(ConvertStringTo64Bit, obj)
    if sok and sid then
      return sid
    end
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
    debug("HIGH Cargo ffi unavailable")
    return false
  end
  local cdefok, cdeferr = pcall(function()
    ffi.cdef[[
      typedef uint64_t UniverseID;
      uint32_t GetWares(const char** result, uint32_t resultlen, const char* tags, bool research, const char* licenceownerid, const char* exclusiontags);
      bool IsUnitMacroCompatible(UniverseID containerid, const char* macroname, const char* unitmacroname);
      uint32_t GetNumBuildResources(UniverseID containerid, UniverseID defensibleid, const char* macroname, const char* wareid);
      uint32_t GetBuildResources(UIWareInfo* result, uint32_t resultlen, UniverseID containerid, UniverseID defensibleid, const char* macroname, const char* wareid);
      uint32_t GetNumContainerBuildResources(UniverseID containerid);
      uint32_t GetContainerBuildResources(const char** result, uint32_t resultlen, UniverseID containerid);
      uint32_t GetNumBuildModules(UniverseID containerid);
      uint32_t GetBuildModules(UniverseID* result, uint32_t resultlen, UniverseID containerid);
      void GenerateShipLoadout2(UILoadout2* result, UniverseID containerid, UniverseID shipid, const char* macroname, float level);
      uint32_t GenerateShipLoadoutCounts2(UILoadoutCounts2* result, UniverseID containerid, UniverseID shipid, const char* macroname, float level);
      uint32_t GetLoadoutCounts2(UILoadoutCounts2* result, UniverseID defensibleid, const char* macroname, const char* loadoutid);
      void GetLoadout2(UILoadout2* result, UniverseID defensibleid, const char* macroname, const char* loadoutid);
    ]]
  end)
  if not cdefok then
    log_md('HIGH Cargo cdef FAIL err=' .. tostring(cdeferr))
  end
  C = ffi.C
  return true
end

local function fetch_wares(tag)
  local out = {}
  local cap = 2048
  local raw = ffi.new("const char*[?]", cap)
  local got = tonumber(C.GetWares(raw, cap, tag, false, "", "")) or 0
  for i = 0, math.min(got, cap) - 1 do
    local w = ffi_str(raw[i])
    if w ~= "" then
      out[#out + 1] = w
    end
  end
  return out, got
end

-- All library drone units as { ware = wareid, macro = unitmacroname }.
local function drone_candidates()
  if candidate_cache then
    return candidate_cache
  end
  local out = {}
  local seen = {}
  for _, tag in ipairs({ "drone", "unit" }) do
    local wares = fetch_wares(tag)
    for _, wid in ipairs(wares) do
      local ok, m = pcall(GetWareData, wid, "component")
      if not (ok and m and m ~= "") then
        ok, m = pcall(GetWareData, wid, "macro")
      end
      local um = (ok and m and m ~= "") and tostring(m) or ""
      if um ~= "" and not seen[um] then
        seen[um] = true
        out[#out + 1] = { ware = wid, macro = um }
      end
    end
    if #out > 0 then
      break
    end
  end
  candidate_cache = out
  return out
end

local function on_drones_for(_, obj)
  local count = 0
  local cands_n = 0
  local shipmacro = ""
  pcall(function()
    if not init_ffi() then
      error("no ffi")
    end
    local id = ship_id(obj)
    if not id then
      error("no ship id")
    end
    shipmacro = ship_macro(obj)
    local cands = drone_candidates()
    cands_n = #cands
    for _, c in ipairs(cands) do
      local cok, compat = pcall(C.IsUnitMacroCompatible, id, shipmacro, c.macro)
      if cok and compat then
        notify_md("drone_macro", c.macro)
        count = count + 1
      end
    end
  end)
  log_md("HIGH Cargo drone scan macro=" .. tostring(shipmacro) .. " candidates=" .. tostring(cands_n) .. " compat=" .. tostring(count))
  -- Always close: the MD queue must not stall on this cue.
  notify_md("drones_done", tostring(count))
end

-- Fixed expedition shipyard manifest. Each weight is a percentage of the
-- requested hold volume (50% / 100% of free cargo). No engine storage limits,
-- build recipes or module APIs take part in the CargoLimits plan.
local FALLBACK_WEIGHTS = {
  energycells = 28,
  hullparts = 18,
  advancedcomposites = 6,
  smartchips = 5,
  siliconcarbide = 4,
  metallicmicrolattice = 4,
  computronicsubstrate = 4,
  water = 4,
  engineparts = 3,
  weaponcomponents = 3,
  turretcomponents = 2,
  shieldcomponents = 2,
  advancedelectronics = 2,
  claytronics = 2,
  dronecomponents = 2,
  quantumtubes = 1,
  microchips = 1,
  missilecomponents = 1,
  fieldcoils = 6,
  antimatterconverters = 2,
}

local function mkbuf(ctype, n)
  n = tonumber(n) or 0
  if n < 1 then
    n = 1
  end
  return ffi.new(ctype .. "[?]", n)
end

local function alloc_loadout(counts)
  local lo = ffi.new("UILoadout")
  lo.weapons = mkbuf("UILoadoutMacroData", counts.numweapons)
  lo.numweapons = counts.numweapons
  lo.turrets = mkbuf("UILoadoutMacroData", counts.numturrets)
  lo.numturrets = counts.numturrets
  lo.shields = mkbuf("UILoadoutMacroData", counts.numshields)
  lo.numshields = counts.numshields
  lo.engines = mkbuf("UILoadoutMacroData", counts.numengines)
  lo.numengines = counts.numengines
  lo.turretgroups = mkbuf("UILoadoutGroupData", counts.numturretgroups)
  lo.numturretgroups = counts.numturretgroups
  lo.shieldgroups = mkbuf("UILoadoutGroupData", counts.numshieldgroups)
  lo.numshieldgroups = counts.numshieldgroups
  lo.ammo = mkbuf("UILoadoutAmmoData", counts.numammo)
  lo.numammo = counts.numammo
  lo.units = mkbuf("UILoadoutAmmoData", counts.numunits)
  lo.numunits = counts.numunits
  lo.software = mkbuf("UILoadoutSoftwareData", counts.numsoftware)
  lo.numsoftware = counts.numsoftware
  return lo
end

local function item_ware(macro)
  if not (GetMacroData and macro and macro ~= "") then
    return nil
  end
  local ok, w = pcall(GetMacroData, macro, "ware")
  if ok and w and w ~= "" then
    return tostring(w)
  end
  return nil
end

-- Build resources for one ware in the context of ship macro, summed times.
-- Build resources for one ware in the context of a LIVE shipyard container
-- (vanilla menu.getBuildResources passes menu.container, never 0).
-- Returns count of build-resource entries added, and sets err_out[1] on error.
local function read_build_resources(containerid, shipmacro, ware, times, weights, rule, err_out)
  local defids = { 0, containerid }
  for _, defid in ipairs(defids) do
    local n = 0
    local ok_n, err_n = pcall(function()
      n = tonumber(C.GetNumBuildResources(containerid, defid, shipmacro, ware)) or 0
    end)
    if not ok_n and err_out and not err_out[1] then
      err_out[1] = "GetNumBuildResources: " .. tostring(err_n)
    end
    if n > 0 then
      if n > 512 then n = 512 end
      local buf = mkbuf("UIWareInfo", n)
      local got = 0
      local ok = pcall(function()
        got = tonumber(C.GetBuildResources(buf, n, containerid, defid, shipmacro, ware)) or 0
      end)
      if ok and got > 0 then
        local list = {}
        for i = 0, math.min(got, n) - 1 do
          local amt = tonumber(buf[i].amount) or 0
          local rw = ffi_str(buf[i].ware)
          if amt > 0 and rw ~= "" then
            list[#list + 1] = { ware = rw, amount = amt }
          end
        end
        if #list > 0 then
          rule.add_weight(weights, list, times)
          return #list
        end
      elseif not ok and err_out and not err_out[1] then
        err_out[1] = "GetBuildResources failed for defid=" .. tostring(defid)
      end
    end
  end
  return 0
end

-- Max (level 1.0) factory loadout generated for purchase, plus hull recipe.
-- Returns only the number of components whose build recipe actually resolved.
local function accumulate_macro(containerid, macro, weights, rule, err_out)
  local items, hits = 0, 0
  local ok_lo, err_lo = pcall(function()
    if not (Helper and Helper.getLoadoutHelper2) then error("Helper.getLoadoutHelper2 missing") end
    local lo
    local ok_gen = pcall(function()
      lo = Helper.getLoadoutHelper2(C.GenerateShipLoadout2, C.GenerateShipLoadoutCounts2, "UILoadout2", containerid, 0, macro, 1.0)
    end)
    if not ok_gen or not lo then
      lo = Helper.getLoadoutHelper2(C.GetLoadout2, C.GetLoadoutCounts2, "UILoadout2", 0, macro, "default")
    end
    if lo then
      for _, pair in ipairs({ { "weapons", "numweapons" }, { "turrets", "numturrets" }, { "shields", "numshields" }, { "engines", "numengines" } }) do
        local arr = lo[pair[1]]
        local num = tonumber(lo[pair[2]]) or 0
        if arr then
          for i = 0, num - 1 do
            local w = item_ware(ffi_str(arr[i].macro))
            if w then
              items = items + 1
              hits = hits + read_build_resources(containerid, macro, w, 1, weights, rule, err_out)
            end
          end
        end
      end
    end
  end)
  if not ok_lo and err_out and not err_out[1] then
    err_out[1] = "GenerateShipLoadout2/GetLoadout2: " .. tostring(err_lo)
  end
  local hullware = item_ware(macro)
  if hullware then
    hits = hits + read_build_resources(containerid, macro, hullware, 1, weights, rule, err_out)
  end
  return hits, items
end

local function recipe_for(param, containerid)
  if not init_ffi() then
    error("cargo ffi init failed")
  end
  param = tostring(param or "")
  local ckey = param .. "@" .. tostring(containerid or 0)
  if recipe_cache[ckey] then
    return recipe_cache[ckey]
  end
  local rule = _G.CM90CargoRule
  local weights = {}
  local usedmacros = 0
  local totalitems = 0
  local err_out = {}
  local cid = containerid or 0
  if rule and param ~= "" then
    for mac in param:gmatch("([^|]+)") do
      local hits, items = accumulate_macro(cid, mac, weights, rule, err_out)
      if hits > 0 then
        usedmacros = usedmacros + 1
      end
      totalitems = totalitems + hits
    end
  end
  local source = "engine"
  if next(weights) == nil then
    source = "fallback-static"
    for wareid, weight in pairs(FALLBACK_WEIGHTS) do
      weights[wareid] = weight
    end
  end
  if rule then
    local has_water = true
    if GetWareData then
      local ok, n = pcall(GetWareData, "water", "name")
      has_water = ok and n and n ~= ""
    end
    if has_water then
      rule.ensure_share(weights, "water", 0.01)
    end
  end
  local list = {}
  for wareid, weight in pairs(weights) do
    if weight > 0 then
      list[#list + 1] = { wareid = wareid, weight = weight }
    end
  end
  table.sort(list, function(a, b) return a.weight > b.weight end)
  local totalw = 0
  for _, it in ipairs(list) do
    totalw = totalw + it.weight
  end
  log_md("HIGH Cargo recipe source=" .. source .. " macros=" .. tostring(usedmacros) .. " ref=" .. param .. " items=" .. tostring(#list) .. " totalw=" .. tostring(math.floor(totalw)) .. " water_w=" .. tostring(math.floor(weights.water or 0)) .. " modw=" .. tostring(totalitems) .. " err1=" .. tostring(err_out[1] or "none"))
  recipe_cache[ckey] = list
  return list
end

local function fallback_list()
  local weights = {}
  for wareid, weight in pairs(FALLBACK_WEIGHTS) do
    weights[wareid] = weight
  end
  local rule = _G.CM90CargoRule
  if rule then
    rule.ensure_share(weights, "water", 0.01)
  end
  local list = {}
  for wareid, weight in pairs(weights) do
    list[#list + 1] = { wareid = wareid, weight = weight }
  end
  table.sort(list, function(a, b) return a.weight > b.weight end)
  return list
end

local function on_cargo_recipe(_, macroid)
  local list = {}
  local ok, err = pcall(function()
    list = recipe_for(macroid)
  end)
  if not ok or #list == 0 then
    log_md("HIGH Cargo recipe error: " .. tostring(err) .. " -> hard fallback")
    list = fallback_list()
  end
  for _, it in ipairs(list) do
    notify_md("recipe_weight", it.weight)
    notify_md("recipe_ware", it.wareid)
  end
  notify_md("recipe_done", tostring(#list))
end

-- Ship storage plan of Logical station overview: GetWareProductionLimit is
-- the max of each storage bar in Helper.createLSOStorageNode. Candidates are
-- tradewares + pureresources (GetComponentData), economy wares and water.
local function free_cargo_m3(id)
  local budget = 0
  pcall(function()
    ffi.cdef[[
      uint32_t GetNumCargoTransportTypes(UniverseID containerid, bool aftertradeorders);
      uint32_t GetCargoTransportTypes(StorageInfo* result, uint32_t resultlen, UniverseID containerid, bool includeplayer, bool aftertradeorders);
    ]]
  end)
  local ok = pcall(function()
    local n = tonumber(C.GetNumCargoTransportTypes(id, false)) or 0
    if n <= 0 or n > 32 then
      error("bad n")
    end
    local buf = ffi.new("StorageInfo[?]", n)
    n = tonumber(C.GetCargoTransportTypes(buf, n, id, false, false)) or 0
    for i = 0, n - 1 do
      local cap = tonumber(buf[i].capacity) or 0
      local used = tonumber(buf[i].spaceused) or 0
      budget = budget + math.max(0, cap - used)
    end
  end)
  if budget <= 0 then
    budget = 20000000
  end
  return budget
end

-- Fixed manifest mode: split free cargo by explicit percentage weights. The
-- previous LSO/recipe discovery was unreliable on Olympus and omitted wares.
-- MD raise_lua_event supports ONLY a single 'param' (libraries/md.xsd).
-- Pack "shipid|ratio|refmstr" into param; the legacy refmstr is ignored.
local function on_cargo_limits(_, packed)
  local out = {}
  local budget = 0
  local m3plan = 0
  local ratio_v = 0.5
  local ok, err = pcall(function()
    if not init_ffi() then
      error("no ffi")
    end
    local s = tostring(packed or "")
    local shipstr, ratiostr = s:match("^([^|]+)|([^|]*)|")
    local id = ship_id(shipstr or s)
    if not id then
      error("no ship id from " .. s:sub(1, 40))
    end
    ratio_v = tonumber(ratiostr) or 0.5
    local rule = _G.CM90CargoRule
    if not rule or not rule.plan_targets then
      error("no rule.plan_targets")
    end
    budget = free_cargo_m3(id)
    local entries, vols = {}, {}
    for w, weight in pairs(FALLBACK_WEIGHTS) do
      local vok, vol = pcall(GetWareData, w, "volume")
      vol = (vok and tonumber(vol)) or 1
      if vol <= 0 then vol = 1 end
      vols[w] = vol
      entries[#entries + 1] = { ware = w, weight = weight, vol = vol }
    end
    table.sort(entries, function(a, b) return a.ware < b.ware end)
    local plan = rule.plan_targets(entries, budget, ratio_v)
    for _, p in ipairs(plan) do
      out[#out + 1] = p
      m3plan = m3plan + p.target * (vols[p.ware] or 1)
    end
    log_md("HIGH Cargo fixed manifest ratio=" .. tostring(ratio_v) .. " items=" .. tostring(#entries) .. " m3_plan=" .. tostring(math.floor(m3plan)))
  end)
  for _, it in ipairs(out) do
    notify_md("limit_amount", it.target)
    notify_md("limit_ware", it.ware)
  end
  log_md("HIGH Cargo limits scan ok=" .. tostring(ok) .. (ok and "" or (" err=" .. tostring(err))) .. " source=fixed-list budget_m3=" .. tostring(math.floor(budget)) .. " m3_plan=" .. tostring(math.floor(m3plan)) .. " out=" .. tostring(#out))
  notify_md("limits_done", tostring(#out))
end

local function init()
  debug("HIGH Cargo lua init")
  if not RegisterEvent then
    debug("HIGH Cargo RegisterEvent missing")
    return
  end
  RegisterEvent("CheatMenu90.DronesFor", on_drones_for)
  RegisterEvent("CheatMenu90.CargoRecipe", on_cargo_recipe)
  RegisterEvent("CheatMenu90.CargoLimits", on_cargo_limits)
  debug("HIGH Cargo lua ready")
end

if Register_OnLoad_Init then
  Register_OnLoad_Init(init, "cm90_cargo")
else
  init()
end
