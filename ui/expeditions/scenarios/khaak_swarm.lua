-- Kha'ak Swarm scenario definition. Execution belongs to the shared orchestrator.
local R = assert(_G.CM90AdvRule, "CM90AdvRule must load before khaak_swarm")

R.register({
  id = "khaak",
  kind = "waves",
  label = "Kha'ak Swarm",
  desc = "Dense Kha'ak swarm waves with heavy broodships at the end. Built for area-of-effect survival fights.",
  facid = "khaak",
  rkeys = { "khaak" },
  waves = {
    { s = 10, m = 0, l = 0, xl = 0, time = 90, msg = "Expedition: Kha'ak swarm detected!" },
    { s = 6, m = 4, l = 0, xl = 0, time = 120, msg = "Expedition wave 2: Kha'ak reinforcements." },
    { s = 0, m = 5, l = 1, xl = 0, time = 420, msg = "Expedition final wave: Kha'ak heavy brood." },
  },
})
