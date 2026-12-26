-- Scenario registry and pure wave math for Expeditions. No FFI, no MD, no menu.
-- Scenario definitions live one per file in ui/expeditions/scenarios/.

local SCENARIOS = {}

local function by_id(sid)
  for _, sc in ipairs(SCENARIOS) do
    if sc.id == sid then return sc end
  end
  return nil
end

local function register(sc)
  if type(sc) ~= "table" then return nil, "scenario must be a table" end
  if type(sc.id) ~= "string" or sc.id == "" then return nil, "scenario id missing" end
  if by_id(sc.id) then return nil, "duplicate scenario id: " .. sc.id end
  if type(sc.label) ~= "string" or sc.label == "" then return nil, "scenario label missing: " .. sc.id end
  if type(sc.facid) ~= "string" or sc.facid == "" then return nil, "scenario faction missing: " .. sc.id end
  if type(sc.rkeys) ~= "table" or #sc.rkeys == 0 then return nil, "scenario race buckets missing: " .. sc.id end
  if type(sc.waves) ~= "table" then return nil, "scenario waves missing: " .. sc.id end
  SCENARIOS[#SCENARIOS + 1] = sc
  return sc
end

-- Fallback chain for a requested hull size class.
local function fallback_sizes(size)
  if size == "xl" then return { "xl", "l", "m" } end
  if size == "l" then return { "l", "m", "xl" } end
  if size == "m" then return { "m", "s", "l" } end
  return { "s", "m" }
end

-- Parse "k1:12,k2:5;k3:4;;k4:1;" -> { s = { {key=..., n=...}, ... }, m = ..., l = ..., xl = ... }
local function parse_avail(str)
  local out = { s = {}, m = {}, l = {}, xl = {} }
  local sizes = { "s", "m", "l", "xl" }
  local segs = {}
  for seg in (tostring(str or "") .. ";"):gmatch("([^;]*);") do
    segs[#segs + 1] = seg
  end
  for i, sz in ipairs(sizes) do
    local seg = segs[i] or ""
    for pair in (seg .. ","):gmatch("([^,]*),") do
      local k, n = pair:match("^([^:]+):(%d+)$")
      local cnt = tonumber(n) or 0
      if k and k ~= "" and cnt > 0 then
        out[sz][#out[sz] + 1] = { key = k, n = cnt }
      end
    end
  end
  return out
end

-- Build flat per-ship spawn instructions for a wave given available buckets.
-- avail: { s = {{key=, n=},...}, m = ..., l = ..., xl = ... }
local function plan_wave(sid, wave_idx, avail)
  local sc = by_id(sid)
  local w = sc and sc.waves[tonumber(wave_idx) or 0]
  local items = {}
  local want_total = 0
  if not w or type(avail) ~= "table" then
    return { items = items, shortfall = 0, bad = true }
  end
  local cursors = { s = 0, m = 0, l = 0, xl = 0 }
  for _, sz in ipairs({ "s", "m", "l", "xl" }) do
    local want = tonumber(w[sz]) or 0
    want_total = want_total + want
    for _ = 1, want do
      local picked = nil
      for _, eff in ipairs(fallback_sizes(sz)) do
        local lst = avail[eff]
        if lst and #lst > 0 then
          cursors[eff] = (cursors[eff] or 0) + 1
          local b = lst[((cursors[eff] - 1) % #lst) + 1]
          picked = { key = b.key, size = eff }
          break
        end
      end
      if picked then
        items[#items + 1] = picked
      end
    end
  end
  return { items = items, shortfall = math.max(0, want_total - #items), bad = false }
end

-- Wave progression: intermediate wave advances on wipe or timeout; final only on wipe.
local function wave_decision(alive, wave_idx, wave_count, expired)
  local a = tonumber(alive) or 0
  local wi = tonumber(wave_idx) or 1
  local wc = tonumber(wave_count) or 1
  if wi >= wc then
    return (a <= 0) and "done" or "wait"
  end
  if a <= 0 or expired then
    return "next"
  end
  return "wait"
end


-- Betty (ship computer, voice page 10002) pre-recorded lines. Every line id below
-- was verified against an existing voice-l007/10002/comm/<id>.ogg file in game
-- archives (03.cat) AND a simple non-composite text entry on page 10002.
local BETTY_NEWS = {
  comm_open = { 22 },                 -- "Incoming call"
  comm_close = { 28 },                -- "Connection interrupted"
  hostiles = { 22, 505 },             -- "Incoming call" + "Hostiles detected"
  wave_reinforce = { 1, 30224520 },   -- "Attention" + "Approaching warning / proximity alert"
  final_wave = { 2, 30251205 },       -- "Warning!" + "Warning: security breach"
  boss_wave = { 3, 505 },             -- "Danger!" + "Hostiles detected"
  victory = { 145 },                  -- "Control established"
  attention = { 1 },
  scan_anomaly = { 506 },             -- "Anomaly detected"
}

local function betty_lines(key)
  return BETTY_NEWS[key] or BETTY_NEWS.attention
end

_G.CM90AdvRule = {
  scenarios = function() return SCENARIOS end,
  by_id = by_id,
  register = register,
  fallback_sizes = fallback_sizes,
  parse_avail = parse_avail,
  plan_wave = plan_wave,
  wave_decision = wave_decision,
  betty_lines = betty_lines,
  betty_keys = function() return { 'comm_open', 'comm_close', 'hostiles', 'wave_reinforce', 'final_wave', 'boss_wave', 'victory', 'attention', 'scan_anomaly' } end,
}
