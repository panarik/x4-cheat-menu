-- Pirate Raid scenario definition. Execution belongs to the shared orchestrator.
local R = assert(_G.CM90AdvRule, "CM90AdvRule must load before pirate_raid")

R.register({
  id = "pirate",
  kind = "waves",
  label = "Pirate Raid",
  desc = "Three escalating waves of pirate raiders: fighters, corvettes, then a heavy strike group. No reputation loss.",
  facid = "buccaneers",
  rkeys = { "pirate", "argon", "paranid", "teladi", "split" },
  waves = {
    { s = 6, m = 0, l = 0, xl = 0, time = 90, msg = "Expedition: pirate ambush! Interceptors on approach." },
    { s = 4, m = 3, l = 0, xl = 0, time = 120, msg = "Expedition wave 2: pirate corvettes joining." },
    { s = 0, m = 3, l = 1, xl = 0, time = 360, msg = "Expedition final wave: heavy pirate strike group." },
  },
})
