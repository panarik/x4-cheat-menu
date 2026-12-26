-- Campaign episode 1: a native-mission escort with two scripted attacks.
local R = assert(_G.CM90AdvRule, "CM90AdvRule must load before escort_signal")

R.register({
  id = "escort",
  kind = "story_escort",
  label = "Episode 1: Escort the Signal",
  desc = "Escort a research vessel to an abandoned relay, survive a Buccaneer ambush and protect the crew during a Xenon attack.",
  facid = "xenon",
  rkeys = { "argon" },
  waves = {},
})
