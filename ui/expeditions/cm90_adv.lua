-- Expeditions Lua bridge. Sends scenario metadata and pure wave plans to MD.
-- Single-param UI events follow project convention (event.param3 payload).

local function notify_md(control, payload)
  if AddUITriggeredEvent then
    AddUITriggeredEvent("CM90Adv", control, payload)
  end
end

local function log_md(line)
  notify_md("adv_log", tostring(line or ""))
end

local function rule()
  return _G.CM90AdvRule
end

-- param: scenario id. Answers meta events then 'adv_ready'.
local function on_adv_prepare(_, sid)
  local r = rule()
  sid = tostring(sid or "")
  if not r then
    log_md("HIGH Adv lua error no rule module")
    notify_md("adv_ready", "0")
    return
  end
  local sc = r.by_id(sid)
  if not sc then
    log_md("HIGH Adv lua bad scenario " .. sid)
    notify_md("adv_ready", "0")
    return
  end
  notify_md("adv_fac", sc.facid)
  for _, rk in ipairs(sc.rkeys) do
    notify_md("adv_rkey", rk)
  end
  for _, w in ipairs(sc.waves) do
    notify_md("adv_wave_time", math.floor(tonumber(w.time) or 90))
    notify_md("adv_wave_msg", tostring(w.msg))
  end
  log_md("HIGH Adv lua prepared sid=" .. sid .. " waves=" .. tostring(#sc.waves))
  notify_md("adv_ready", "1")
end

-- param: "sid|wave|availstr". Answers size+key pairs then 'adv_plan_done'.
local function on_adv_plan(_, packed)
  local r = rule()
  local s = tostring(packed or "")
  local sid, wave, availstr = s:match("^([^|]+)|([^|]*)|(.*)$")
  local out = { items = {}, shortfall = 0 }
  if r and sid then
    local ok, res = pcall(function()
      return r.plan_wave(sid, tonumber(wave) or 1, r.parse_avail(availstr or ""))
    end)
    if ok and res then
      out = res
    else
      log_md("HIGH Adv plan error " .. tostring(res))
    end
  end
  for _, it in ipairs(out.items) do
    notify_md("adv_size", it.size)
    notify_md("adv_key", it.key)
  end
  log_md("HIGH Adv lua plan sid=" .. tostring(sid) .. " wave=" .. tostring(wave) .. " items=" .. tostring(#out.items) .. " shortfall=" .. tostring(out.shortfall or 0))
  notify_md("adv_plan_done", tostring(#out.items))
end

local function init()
  if RegisterEvent then
    RegisterEvent("CheatMenu90.AdvPrepare", on_adv_prepare)
    RegisterEvent("CheatMenu90.AdvPlan", on_adv_plan)
  end
  log_md("HIGH Adv lua ready")
end

if Register_OnLoad_Init then
  Register_OnLoad_Init(init, "cm90_adv")
else
  init()
end
