-- Found modules. Do not call the preset path.
-- Bridge: CM90Fit.install_found(api, id, macro, mode).
-- Empty slots and wrong-type occupied armament are scanned by the fit bridge.
-- Kept occupied macros stay in the ware list because generate_loadout replaces the whole kit.
-- MD event is found_apply. It reads md.$cm90.$foundwares only.

_G.CM90Fit = _G.CM90Fit or {}

function _G.CM90Fit.install_found(api, id, macro, mode)
  mode = mode or "compat"
  local fitting = api.collect_found_picks(id, macro, mode)
  local ammokit = api.collect_ammo_kit(fitting)
  api.set_pending(id, fitting, ammokit)
  api.log_before_install("found-modules", fitting, " mode=" .. mode)
  if api.LOG_ONLY then
    api.log_md("HIGH Fit install skipped LOG_ONLY n=" .. #fitting)
    api.finish_stage3(id, macro, fitting, ammokit)
    return
  end
  local wares = api.ware_ids_for(fitting, ammokit)
  if #wares < 1 then
    api.log_md("HIGH Fit result FAIL no-wares")
    api.finish_stage3(id, macro, fitting, ammokit)
    return
  end
  api.log_md("HIGH Fit defer md wares mode=found-modules wares=" .. #wares)
  api.send_ware_apply("found-modules", wares, "found_apply", ammokit)
end
