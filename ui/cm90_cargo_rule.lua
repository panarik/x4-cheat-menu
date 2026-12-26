-- Pure cargo recipe math. No FFI, no MD, no ship.

-- Add a build recipe of one item into the running weight table.
-- resources: list of { ware = wareid, amount = number }; times = how many of
-- that item the build consumes. Only positive amounts count.
local function add_weight(weights, resources, times)
  local t = tonumber(times) or 0
  if t <= 0 or type(resources) ~= "table" then
    return weights
  end
  for _, r in ipairs(resources) do
    local ware = tostring(r and r.ware or "")
    local amount = tonumber(r and r.amount) or 0
    if ware ~= "" and amount > 0 then
      weights[ware] = (tonumber(weights[ware]) or 0) + amount * t
    end
  end
  return weights
end

-- Units of one ware to load so its m3 share equals its recipe weight share.
-- maxunits = cargo.{ware}.max on an empty hold: it is proportional to
-- (hold volume / unit volume of ware), so maxunits * (weight / totalweight)
-- lands exactly on that volume share without knowing either volume.
local function want_units(maxunits, weight, totalweight, have)
  local m = tonumber(maxunits) or 0
  local w = tonumber(weight) or 0
  local tw = tonumber(totalweight) or 0
  local h = tonumber(have) or 0
  if m <= 0 or w <= 0 or tw <= 0 then
    return 0
  end
  local target = math.floor(m * w / tw)
  local want = target - h
  if want < 0 then
    return 0
  end
  return want
end

-- Guarantee a ware at least `share` of total weight (0 < share < 1). Used
-- for water: a non-Boron reference hull recipe never asks for water, but a
-- yard on expedition that builds Boron hulls needs it in the hold.
local function ensure_share(weights, ware, share)
  local s = tonumber(share) or 0
  if type(weights) ~= "table" or ware == nil or s <= 0 or s >= 1 then
    return weights
  end
  local total = 0
  for _, v in pairs(weights) do
    total = total + (tonumber(v) or 0)
  end
  if total <= 0 then
    return weights
  end
  local target = total * s / (1 - s)
  local cur = tonumber(weights[ware]) or 0
  if cur < target then
    weights[ware] = target
  end
  return weights
end

-- Units to add for a share (ratio 0..1) of a planned storage limit.
local function want_for_plan(limit, have, ratio)
  local l = tonumber(limit) or 0
  local h = tonumber(have) or 0
  local rt = tonumber(ratio)
  if rt == nil or rt < 0 then
    rt = 1
  end
  if rt > 1 then
    rt = 1
  end
  local target = math.floor(l * rt)
  local want = target - h
  if want < 0 then
    return 0
  end
  return want
end

-- Fixed-manifest hold plan. entries: { ware = id, weight = volume share,
-- vol = m3 per unit }. Every positive-weight ware receives its proportional
-- share of budget_m3 * ratio; storage limits and build recipes are irrelevant.
local function plan_targets(entries, budget_m3, ratio)
  local b = math.max(0, tonumber(budget_m3) or 0)
  local rt = tonumber(ratio) or 1
  if rt <= 0 then rt = 0.5 end
  if rt > 1 then rt = 1 end
  local totalweight = 0
  for _, e in ipairs(entries or {}) do
    totalweight = totalweight + math.max(0, tonumber(e.weight) or 0)
  end
  local out = {}
  if b <= 0 or totalweight <= 0 then return out end
  for _, e in ipairs(entries or {}) do
    local weight = math.max(0, tonumber(e.weight) or 0)
    local vol = tonumber(e.vol) or 1
    if vol <= 0 then vol = 1 end
    local target = math.floor((b * rt * weight / totalweight) / vol)
    if target > 0 then
      out[#out + 1] = { ware = e.ware, target = target }
    end
  end
  return out
end

_G.CM90CargoRule = {
  add_weight = add_weight,
  want_units = want_units,
  ensure_share = ensure_share,
  want_for_plan = want_for_plan,
  plan_targets = plan_targets,
}
