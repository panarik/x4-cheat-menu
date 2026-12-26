-- Terran Strike Force scenario definition. Execution belongs to the shared orchestrator.
local R = assert(_G.CM90AdvRule, "CM90AdvRule must load before terran_strike_force")

R.register({
  id = "terran",
  kind = "waves",
  label = "Terran Strike Force",
  desc = "Terran heavy fleet engagement up to a flagship. Shoot back freely: their destruction costs you no reputation.",
  facid = "terran",
  rkeys = { "terran" },
  waves = {
    { s = 4, m = 2, l = 0, xl = 0, time = 90, msg = "Expedition: Terran strike vanguard ahead." },
    { s = 0, m = 4, l = 0, xl = 0, time = 120, msg = "Expedition wave 2: Terran frigates engaging." },
    { s = 0, m = 2, l = 1, xl = 1, time = 480, msg = "Expedition final wave: Terran capital taskforce." },
  },
})
