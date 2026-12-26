-- Xenon Incursion scenario definition. Execution belongs to the shared orchestrator.
local R = assert(_G.CM90AdvRule, "CM90AdvRule must load before xenon_incursion")

R.register({
  id = "xenon",
  kind = "waves",
  label = "Xenon Incursion",
  desc = "Xenon battle group warps in out of nowhere: fighter screen, corvette packs, then destroyers.",
  facid = "xenon",
  rkeys = { "xenon" },
  waves = {
    { s = 8, m = 0, l = 0, xl = 0, time = 90, msg = "Expedition: Xenon fighter screen inbound!" },
    { s = 4, m = 3, l = 0, xl = 0, time = 120, msg = "Expedition wave 2: Xenon corvettes and fighters." },
    { s = 0, m = 2, l = 2, xl = 0, time = 420, msg = "Expedition final wave: Xenon destroyers closing in." },
  },
})
