-- Test contact: one armed M ship, Betty announcement and captain face comm.
local R = assert(_G.CM90AdvRule, "CM90AdvRule must load before test_contact")

R.register({
  id = "test",
  kind = "test_contact",
  label = "Test contact",
  desc = "One nearby hostile M ship with full loadout, Betty announcement and captain face communication.",
  facid = "scaleplate",
  rkeys = { "argon", "teladi", "split", "paranid", "boron" },
  waves = {},
})
