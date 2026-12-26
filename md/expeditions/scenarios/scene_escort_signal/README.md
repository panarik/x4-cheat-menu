# Episode 1: The Signal Beneath the Static

> **SCENE 1 COMPLETE AND LIVE-VERIFIED (v1.83, 2026-12-26).** Full standalone run passed end-to-end via the `Scene 1` test button.
> End state: after both Xenon waves (phase-1 wave and phase-6 reinforcement wave) are destroyed and Mara lines 9-14 complete, the
> Mission Manager objective changes to `Fly within 20 km of Mara (Pilgrim)` and Mara plays line 16 (IFF link request); once the line
> finishes its holdtime and the player is within 20 km of Pilgrim, Mara plays line 15 and the objective becomes
> `Scene 1 complete: stay with Pilgrim (flight lead accepted)`. Scene 2 will cover the transfer flight and continuation of the escort.
> (The early draft paragraphs below describe initial v1.76 design; the current S-11..S-20 behavior above supersedes them.)
> Minor polish S-20 applied in sources after live pass: during stationary hold only Xenon hulls get the `-1.0` red relation boost;
> Terran hulls get `reset_relation_boost` so their natural positive standing to the player is unchanged (no `-0.3`/`-30` penalty).

## Implemented campaign start and Scene 1

The Episode 1 START button creates the scenario-owned Argon mission actor **Captain Mara Venn**, creates the native abortable plot **offer**, and verifies acceptance and mission/guidance registration. The initial objective remains the live-approved Sanctum Verge position `(180 km, 25 km, -220 km)`.

After arrival, Scene 1 creates one Terran Katana and two Kalis fighters, one Xenon M corvette and two S fighters, and the Argon research ship *Pilgrim* around the recorded Void Cloud POI. Before the first hull is spawned, the scene stores and temporarily replaces the global Terran/Xenon faction relation with `0.01` (after unlocking locked relations and writing both directions explicitly). Local ceasefire/reputation protection is only a secondary guard. Terran and Xenon leaders receive ordinary movement orders and their escorts follow them. Approaching the formation starts eight timed communications beats, including two noise-only Xenon transmissions from a scenario-owned drone actor. Kade withdraws while peace still holds; the saved global relation is then restored before the registered Xenon receive attack orders against *Pilgrim*.

Venn's six-line exchange leads to a native *Find and protect Pilgrim* objective. Entering 20 km escort range completes the Scene 1 hand-off and leaves the plot mission active for Scene 2, which is not implemented. *Pilgrim*'s destruction fails the mission. STOP, restart, failure and successful observation cleanup restore the saved global Terran/Xenon relation and remove scenario-owned ships and the noise actor; delayed watchers and dialogue beats are guarded by `$runid` and beat identity.

Source regression tests and MD XSD validation pass. **Live verification is still required** for safe NPC offsets in the hazard cloud, subtitle duration, ShowNoise presentation, actual ceasefire behaviour, Kade's withdrawal, Xenon pressure, escort-range completion, STOP and restart.

## Scene 1 microscene roadmap

Standalone runners live in `scene_escort_signal/microscenes/` and remain available in Expeditions → Microscenes. They use the current ahead/absolute placement arguments and have independent cleanup. New entries are appended, not replaced.

1. `microscene_terran_and_xenon_together` — six-ship formation, pre-spawn global Terran/Xenon neutrality with snapshot/restore and parallel movement.
2. `microscene_echo_observation_dialogue` — four Echo/Kade monitor exchanges and the survey-carrier pulse.
3. `microscene_xenon_noise_channel` — two machine-only ShowNoise transmissions with no human pilot.
4. `microscene_kade_withdrawal` — Echo leader withdraws, escorts follow, Xenon remain; the story calls its `Withdraw` library.
5. `microscene_pilgrim_reveal` — Pilgrim spawn, scan pulse, Betty and Venn's opening call; the story calls its `Spawn` library.
6. `microscene_xenon_intercept` — timed restoration of the saved global relation and three Xenon attack orders against Pilgrim.
7. `microscene_venn_dialogue` — isolated Mara Venn dialogue (lines 9-14 plus final IFF-approach line 16) with per-line `$holdtime` from `comm.Face`, stationary Pilgrim (Helios E).
8. `microscene_flight_lead_handoff` (`flight_lead_20km`) — mission objective `Fly within 20 km of Pilgrim` in Mission Manager, approach check and Mara line 15; mission removed on Stop.
9. `microscene_escort_pilgrim` (`escort_pilgrim`) — mission objective changes to `Escort Pilgrim` and Pilgrim departs on a long +X leg with travel drive enabled (`$noboost=false`).
   (Former combined microscene 7 `microscene_venn_flight_lead` was removed as a duplicate of split tests 7 and 8.)
9. `microscene_flight_lead_handoff` — isolated 20 km flight-lead range hand-off without dialogue delay: stationary Pilgrim 30 km ahead, 2 s range polling, line 15 on arrival.

Newly created ships receive a default `Wait` order (cancel_all_orders + create_order default=true) so faction jobs cannot pull them into Patrol; `ship.Move` and `ship.Follow` create persistent default orders.

## High concept

The player follows an unidentified survey signal into Sanctum Verge and finds a genuine Terran flight calmly manoeuvring beside Xenon ships. The Terran crews discuss a successful gate-authority handshake, refuse to engage the machines and withdraw without protecting the player. The signal was generated from a stolen *Pilgrim* authentication carrier, not transmitted by the researchers.

A damaged Argon research ship emerges from hiding with proof that the Xenon have learned to imitate the command language of the ancient gate network. Captain Venn reveals that the opening signal was copied from her dead escorts. The evidence points to a relay in Sanctum Verge. A Yaki cell led by Silas Rook intercepted the same discovery and uses stolen Terran credentials to make the researchers believe that the Terran government is hunting them.

The player escorts the researchers between distant Sanctum Verge rendezvous points, completes the relay transfer and follows its decoded route to **Adventure's Promise**. The final fleet action takes place around the real neutral **Xenon Power Array**, where Rook's exposed cell is destroyed. Long same-sector flights provide uninterrupted time for Venn, Kade, Ward and Rook to talk; the single transition to Adventure's Promise occurs only after the Sanctum route-critical conversations and transfer have completed. This is a genuine tactical victory: *Pilgrim*, the relay and the Power Array survive. It is also the result the wider Yaki organisation engineered. Rook was an ambitious, expendable rival inside their own ranks; his fleet, Terran cover and death were all useful. While the player protects the relay transfer, a hidden Yaki tap copies the missing Architects' authority fragment. The player removes a competing cell, weakens Terran's position and delivers knowledge the Yaki could not safely obtain themselves.

The final Yaki transmission openly mocks the manipulation. The mission still completes, but its strategic outcome is a Yaki victory and the start of the next conflict. The genuine Terran Echo operation remains suspicious: exposing Yaki does not exonerate Kade or prove that Ward knows her orders.

The Architects' relic is not shown. The monolith remains the finale of the campaign, where its independent knowledge can expose the deeper purpose of the Yaki theft.

## Principal cast

### Captain Mara Venn — research vessel *Pilgrim*

Venn commanded survey missions through the gate shutdown. She is calm, exacting and brave without being theatrical. Her crew died obtaining the first complete recording of a Xenon gate-authority handshake. She considers delivering that proof more important than her own survival, but refuses to spend other lives casually.

Venn already distrusts the Terran Secret Service. The episode progressively supplies reasons for that distrust. She is intelligent enough to distinguish sensor identity from proof, but every new discovery makes the Terran explanation harder to dismiss. The finale does not make her apologise for suspecting them.

### Lieutenant Iona Kade — genuine Terran Echo group

Kade leads the small Terran flight that generates the opening survey signal. Her ships carry real `terran` ownership; she is not Rook and does not use a false transponder. She treats the Xenon presence as an authorised experiment, orders weapons silence and knows enough about *Pilgrim* to replay its stolen authentication carrier.

Kade neither attacks the player nor explains herself. When the Xenon turn towards *Pilgrim*, she withdraws instead of defending the researchers. Her survival preserves direct evidence of Terran involvement without proving whether she serves Ward, a secret service cell or an independent Terran faction.

### Captain Silas Rook — Yaki cell commander, *Sovereign's Due*

Rook is a charismatic Yaki operative with enough autonomy to believe that the operation belongs to him. He believes the gate network created a permanent ruling class: whoever controls passage controls food, fleets and history. He wants the Architects' command layer for his own cell and sincerely calls it liberation. That ambition makes him useful to the wider Yaki organisation — and dangerous enough to sacrifice.

During the false-flag operation he speaks as a Terran interdiction commander. His ships initially broadcast Terran ownership, but before every attack they are switched back to `yaki`. The same pilot and the same communications persona continue speaking, so the player interprets the Yaki identity as an exposed Terran proxy or mercenary cover, not as proof that Terran is innocent. Rook does not know that his handlers have marked his entire cell as an acceptable loss.

### The Yaki handler — remote operation control

The handler is not another boss ship in the Power Array battle and never asks the player to spare Rook. Their role is concealed until the epilogue: a remote Yaki receiver copies the relay transfer, collects the authority fragment and leaves Rook to fight for a prize already taken. Only after the player resolves the remaining attackers does the handler open a channel and reveal that Rook's destruction was an internal purge purchased with the player's guns.

The handler's mockery is precise rather than cartoonish. They credit the player with weakening Terran credibility, eliminating a rival Yaki cell and completing the transfer that the Yaki could not perform openly. Their stolen knowledge and improved position create the next campaign conflict.

### Commander Elias Ward — genuine Terran patrol

Ward denies authorising the interception. He insists that the credentials were stolen and orders all parties to stand down. When Rook's ships fire on his patrol, Ward defends his crews. His return fire near *Pilgrim* only strengthens Venn's suspicion that Terran is eliminating witnesses.

Ward is neither exposed as the secret villain nor cleared. He survives as an untrusted witness for later episodes.

## Episode geography and flight rhythm

Scenes 1–4 remain in **Sanctum Verge** (`macro.cluster_722_sector001_macro`). The final battle and epilogue move to **Adventure's Promise** (`macro.cluster_721_sector001_macro`) after the relay reveals its destination. This preserves the long uninterrupted Sanctum flights while giving the finale a real, unique combat arena. No Hyperion-sector dependency is introduced.

| Story area | Position rule | Dramatic use |
|---|---|---|
| Signal rendezvous | Live-approved vertical slice: absolute `(180 km, 25 km, -220 km)` | Unknown signal and first approach; nearby natural fog can conceal the first POI |
| Void Cloud / Echo observation region | Absolute `(42.592 km, 40.408 km, -257.419 km)`, live `save_002`; safe NPC offsets pending | Natural fog and recurring shield-damage hazard; Terran-Xenon truce and damaged *Pilgrim* |
| Void Cloud 2 | Absolute `(26.047 km, 7.314 km, 31.913 km)`, live `save_003` | Second independent natural-fog POI; scene assignment and safe NPC offsets pending |
| White Cloud | Absolute `(121.413 km, -0.334 km, -4.651 km)`, live `save_004` | Dense white natural fog, no environmental damage; candidate for concealing an important story object |
| Asteroid Cloud | Absolute `(-20.209 km, 9.267 km, -9.235 km)`, live `save_005` | Densest observed field of large asteroids; scene assignment and safe navigation offsets pending |
| Void Cloud 3 | Absolute `(37.693 km, 10.333 km, 47.211 km)`, live `save_006` | Third independent void-fog POI in Sanctum Verge (~19.46 km from Void Cloud 2); scene assignment and safe NPC offsets pending |
| Destroyed escort field | Hundreds of kilometres from the opening, not an adjacent wave spawn | Quiet recorder recovery followed by interdiction |
| Deep-space flight lane | Long same-sector route with several dialogue beats | Ward/Kade suspicion, engine fault and pursuit |
| Sanctum relay region | Remote verified station or explicitly resolved alternative | Relay revelation, completed transfer and decoded route |
| Xenon Power Array, Adventure's Promise | Existing `xen_power_array_cluster_721_01`; GOD position `(-200 km, 0, 18 km)`, yaw 60° | Final three-phase fleet battle and Yaki epilogue |
| Central White Cloud, Circle of Deceit | Absolute `(0.763 km, 1.535 km, -1.585 km)` in `cluster_724_sector001_macro`, live `save_007` | Neighbor sector to Sanctum Verge; small white cloud at sector center (`~2.33 km` from origin). **Crowded and central: NO hostile placements (no enemy waves or combat ambushes)** |
| Dormant Gate, Circle of Deceit | Absolute `(-155.582 km, 0.500 km, -158.254 km)` in `cluster_724_sector001_macro`, `save_007` + map XML | Unused inactive gate `[0x395bc]` (`active="false"`, `mode_inactive`, no linked destination), yaw `-50°`; 222 km from crowded sector center. Candidate POI for scenario staging; **gate transit activation is not verified yet** |

Travel is part of the direction, not dead time to skip. Dialogue must be scheduled by route progress and communication completion, not by an assumed gate transition. The final cross-sector transition starts only after all route-critical Sanctum dialogue and the relay transfer are complete. Enemy waves must not appear directly on top of the player merely to fill the flight.

### Natural fog near the opening rendezvous

**Void Cloud is the recorded first POI.** In live `save_002` (2026-12-26), the player stood inside the user-selected natural fog and recurring shield-damage hazard in Sanctum Verge (`macro.cluster_722_sector001_macro`). The controlled ship was `[0x6a877]`, at local zone position `(-21408.490 m, -23592.369 m, -1418.896 m)` inside tempzone `[0x405a7da]` with sector offset `(64000 m, 64000 m, -256000 m)`. Therefore the absolute POI anchor is **`(42591.510 m, 40407.631 m, -257418.896 m)`**, rounded for direction to **`(42.592 km, 40.408 km, -257.419 km)`**. Source evidence is saved in `build/void_cloud_player.txt`.

This is a separate first-scene POI, not a replacement for the live-approved `(180 km, 25 km, -220 km)` campaign-start rendezvous. Prefer this existing environment instead of immediately creating a new region. The recurring shield damage is a user-observed environmental hazard: stage dialogue and ship placement to preserve tension without making the player, observation group or hidden *Pilgrim* take unavoidable lethal damage. Exact safe NPC offsets still require live direction. Per-object radar visibility remains an optional directional tool, not something the scenario may call directly.

**Void Cloud 2** is a second independent POI in the same sector, captured from live `save_003`. Ship `[0x6a877]` was in tempzone `[0x21ff69d]`, whose offset is zero, so its absolute anchor equals the local position: **`(26046.588 m, 7314.406 m, 31913.301 m)`**, or **`(26.047 km, 7.314 km, 31.913 km)`**. Source evidence is saved in `build/void_cloud_2_player.txt`. It is not a correction to Void Cloud 1. No story scene is assigned to it yet; safe NPC offsets and its future directional role remain open.

**White Cloud** is a third independent fog POI in Sanctum Verge, captured from live `save_004`. Ship `[0x6a877]` was in tempzone `[0x2189292]` at local `(17576.164 m, 1128.126 m, -14553.592 m)` with zone offset `(103837 m, -1462.369 m, 9902.969 m)`. Its absolute anchor is **`(121413.164 m, -334.243 m, -4650.623 m)`**, or **`(121.413 km, -0.334 km, -4.651 km)`**. The user reports dense white fog and **no environmental damage**, making it an excellent candidate for concealing an important story object. The object and final offsets are not assigned yet. Source evidence is saved in `build/white_cloud_player.txt`.

**Asteroid Cloud** is a separate POI in Sanctum Verge, captured from live `save_005`. Ship `[0x6a877]` was in tempzone `[0x61a0767]`, whose offset is zero. Its absolute anchor is **`(-20209.051 m, 9266.760 m, -9235.221 m)`**, or **`(-20.209 km, 9.267 km, -9.235 km)`**. The user reports the densest observed cloud of large asteroids surrounding the ship in every direction. No scene is assigned yet; navigation and NPC offsets must preserve safe routes through the field. Source evidence is saved in `build/asteroid_cloud_player.txt`.

**Void Cloud 3** is a fifth independent POI in Sanctum Verge, captured from live `save_006` (slot 6, 2026-12-26). The player-controlled ship `[0x9b8f0]` (`ship_bor_m_corvette_02_a_macro`) was in tempzone `[0x1a71e3]` at local `(836.652 m, -19443.143 m, 23382.217 m)` with zone offset `(36856.031 m, 29776.312 m, 23828.625 m)`. Its absolute anchor is **`(37692.683 m, 10333.169 m, 47210.842 m)`**, or **`(37.693 km, 10.333 km, 47.211 km)`**. It lies about `19.46 km` from Void Cloud 2 and `99.06 km` from White Cloud. No scene is assigned yet; safe NPC offsets and directional role are open. Source evidence is saved in `build/void_cloud_3_player.txt`.

### Neighboring sector POI: Central White Cloud in Circle of Deceit (no hostiles)

Captured from live `save_007` (slot 7, 2026-12-26): small white cloud in **Circle of Deceit** (`macro.cluster_724_sector001_macro`, sector name verified via `t/0001-l044.xml` entry `7240001`, owner `pioneers`), a neighboring location to scenario-start Sanctum Verge. Ship `[0x9b8f0]` stood in zone `[0x39451]` (`zone004_cluster_724_sector001_macro`) with zero zone offset, so absolute position equals local: **`(762.657 m, 1534.963 m, -1585.393 m)`**, or **`(0.763 km, 1.535 km, -1.585 km)`** — only `~2.33 km` from the sector origin, i.e. at the center of the system.

The user flagged it as **central and crowded** (dense surroundings); vanilla sector text `7240002` corroborates unusually high density of spaceship and orbital station wreckage (an old battleground with a methane-helium cloud and two dormant Jump Gates). **Direction rule: do NOT place hostile content here** — no enemy waves, Xenon ambushes or hostile NPC formations. Use only for non-combat beats (recon, atmospheric fly-through, observation or peaceful contact), and keep any story use aware of nearby wreck/traffic density. Source evidence: `build/circle_of_deceit_cloud_player.txt`.

### Inactive gate POI in Circle of Deceit (Dormant Gate anchor)

Recorded from live `save_007` plus vanilla `zones.xml` / `sectors.xml` (2026-12-26) after the user pointed out the unused inactive gate(s) in Circle of Deceit as a scenario-usable POI. Live inspection found **three** physical gates (`props_gates_anc_gate_macro`) in sector `cluster_724_sector001_macro`: two active (`[0x395be]` `clustergate724to722` — the direct active link to Sanctum Verge `722`, and `[0x3924f]` `clustergate724to115`) and **one inactive unlinked gate `[0x395bc]`** (`HWH-638`, port `connection_ClusterGate724To`, all animations `mode_inactive`, `<state active="false"/>` in map XML, and no `<connected>` destination). Note: lore string `7240002` mentions two dormant gates, but the live save contains only this one inactive gate.

Position math: Zone005 `[0x395bb]` offset in sector is `(-129500.2 m, 0, -126969.5 m)` (identical in save and `sectors.xml`); the gate offset inside Zone005 is `(-26081.8 m, 500 m, -31284.1 m)` (`zones.xml`). Absolute anchor is **`(-155582.0 m, 500.0 m, -158253.6 m)`**, or **`(-155.582 km, 0.500 km, -158.254 km)`**, with orientation yaw `-50.0°`. It sits **221.9 km from the sector origin** — far away from the crowded Central White Cloud, so it is not inside the congested-center area. Source evidence: `build/dormant_gate_circle_of_deceit.txt`.

**Usage boundary:** verified as a POI anchor and physical inactive-gate landmark for scenario staging. Using it as an *operating transit gate* (activating and linking it to a destination) is not proven yet — because `active="false"` and there is no `<connected>` partner, any gate-activation tool and test microscene must be built and verified separately before a scenario transit beat relies on it.

### User-verified scenery props for staging (spawned live via Scene UI)

The user personally spawned all of these through the mod's Scene window and confirmed their appearance; exact macro IDs are matched to `cm90_scene_ui_model.xml` and `log.txt` (`Scene create call ... exists=1`):

- `landmarks_gen_old_ringstation_macro` (Landmarks -> unknown -> `derelict_station`): gigantic ancient derelict station ruins. A `_pos` macro variant (`landmarks_gen_old_ringstation_pos_macro`) also spawned live.
- `landmarks_soh_condensatedispenser_01_macro` (Landmarks -> unknown -> `monument_s3station`): **Eye of the Beholder**, an active Architects structure. **User assigned it as the setting for a finale spectacle around this structure** (the relationship to the previously planned Adventure's Promise Power Array finale is a direction choice to reconcile when writing the finale). Via `create_object` macro it can be placed at our chosen anchor rather than GOD home cluster 504.
- `props_ter_gate_01_destroyed_macro` (`destroyed_gate`): destroyed gate prop. The user also notes we can spawn inactive gates at arbitrary coordinates; spawning gate scenery differs from linking live transit connections.
- Terran hulls from Brennan's Triumph (note reversed macro numbering): `brennanstriumph_wreck_01` = `env_debris_station_l_06_macro`, `_02` = `l_05`, `_03` = `l_04`, `_04` = `l_03`, `_05` = `l_01`.
- Xenon wrecks (Props tab): `landmarks_xen_xl_mothership_01_macro` (long-destroyed Xenon flagship) and `landmarks_xenon_crash_site_01_macro` (Xenon XL crashed into an asteroid). **Scene idea from the user: an EVA space-suit scene around the crash site where the player flies in a suit and searches for a container** (future tooling: suit-safe spawn anchor, container spawn, player-in-suit proximity check).

### Adventure's Promise anchor — verified vanilla resources

The finale uses the existing **Xenon Power Array**, looked up by GOD station entry `xen_power_array_cluster_721_01`. Vanilla places it in `macro.cluster_721_sector001_macro` at `(-200000m, 0, 18000m)`, yaw 60°, with construction plan `xen_power_array`, race `xenon` and owner `ownerless`. Setup explicitly disables docking. The scenario must not recolour it into a Yaki station, silently replace it with a generic station or create a duplicate.

The vanilla opportunity uses `macro.ship_xen_l_terraformer_01_a_macro` (Xenon H), owned by `xenon`, with a 0.7 Xenon loadout. Its destruction can produce `macro.sm_gen_lockbox_special_01_macro` containing `ware.inv_quantum_data_shard`. Vanilla spawns that H through `md.Setup.Xenon_Research_Opportunity` when the player leaves the selected target sector, so the scenario must find the live ship rather than assume it already exists or spawn a duplicate. If it is alive, it remains an independent Xenon guardian, not a Yaki ally. If it or the station is absent because the player already removed it, record the live state and stage around the resolved position; do not silently resurrect or duplicate the POI.

The Power Array is neutral scenery and a protected finale objective, not the Sanctum relay and not a second Architects' relic. Blue signal leaks and the quantum-shard reward remain vanilla set dressing/reward behaviour, not mission-critical switches.

### Tempting Fumes — live-route planning note

The user reports that neighbouring **Tempting Fumes** (`macro.cluster_723_sector001_macro`, not “Temping Fumes”) already contains many Kha'ak installations in the live game. Treat those installations as existing world scenery and potential natural hazards when planning Episode 1 travel: inspect their live positions, ownership and activity before placing a route, and do not spawn replacement hives or a synthetic Kha'ak battle for this episode.

The sector is directly gate-connected to Sanctum Verge. Vanilla also places the abandoned neutral **Xenon Data Sequencing Mainframe** there: GOD entry `xen_data_sequencing_mainframe_cluster_723_01`, position `(140 km, 0, -215 km)`, yaw −20°, owner `ownerless`, docking disabled. This makes Tempting Fumes a candidate for an intermediate travel/reconnaissance leg, but it is not automatically a mandatory detour or a replacement for the Sanctum relay or Adventure's Promise finale. Final route selection requires a live map/POI review and must preserve uninterrupted dialogue pacing.

### Relay Station binding blocker

The relay scene must use a real station appropriate to the live Sanctum Verge galaxy; it must not silently create a generic station and call it a DLC Relay Station. The previously verified named **Relay Station** (`{30227,501}`) belongs to the Terran Covert Operations plot in **Antigone Memorial** (`macro.cluster_28_sector001_macro`), so it does not solve the Sanctum Verge scene.

Before implementing that scene, identify an exact existing station in Sanctum Verge and record its object id, macro/construction plan and owner. If no suitable relay exists, stop and resolve the visual anchor with the user. The mission-offer vertical slice does not depend on this station.

## Global Terran-Xenon ceasefire rule (live-test revision)

The first live test proved that object-local tools are insufficient: all six ships spawned, immediate fighting occurred, `set_object_relation_behaviour` turned out to suppress relation changes on damage/kill rather than suppress hostility, and a follow-up list-accounting bug left all six ships alive after a false `formation_incomplete` cleanup. The opening therefore uses a **temporary global Terran/Xenon faction relation**, explicitly requested by the user.

1. Call `md.cm90_exp_faction_relation_tools.Set` (v2) with `faction.terran`, `faction.xenon` and value `0.01` **before the first ship is created**. Pattern from `setup_gamestarts.xml` plus DeadAir DynamicWars: snapshot `isrelationlocked`, unlock locked sides, write both directions unconditionally (`faction -> other` and `other -> faction`), verify real `relationto` values (`0.01` inside neutral range), then restore original lock flags (Xenon stays locked at the neutral value).
2. Require `$ok`, `$applied` and no remaining `hasrelation.enemy` in either direction. If not satisfied, restore the snapshot and abort before spawning.
3. Keep the returned `$before` snapshot in the owning scene/microscene runtime. Local `ceasefire.Arm/Disarm` remains only a reputation-change guard; its `cease_fire` action is momentary and is not the peace mechanism.
4. Accumulate owned ships in local lists with `append_to_list`, so partial failure cleanup always knows every created ship and removes all of them.
5. Standalone Stop, failed setup, restart, scene Abort/Cleanup and failure restore the saved relation through `faction.relation.Set` and `RestoreCeasefire`. The transition into Xenon hostility restores the old relation **before** Kade's withdrawal completes its hostile follow-through and **before** `PrepareHostile` Attack orders.
6. Player reputation toward factions is not set by this tool. While the observation is active, however, unrelated Terran and Xenon ships across the galaxy also share the temporarily neutral pair. Keeping the test window short and always cleaning up is therefore mandatory. This pair must not be given a global lock on all faction relations.

The scenario and microscenes must not call `set_faction_relation` directly; they use the public relation and restoration adapters. False-flag ownership switching remains governed by its own stricter rule below.

## False-flag ownership rule

The game engine supports changing a created ship's owner with `set_owner`. Vanilla follows ship ownership transfer with control-entity reinitialisation and a cease-fire.

The scenario uses this only as a staged deception:

1. Create scenario ships with `terran` ownership while they approach and transmit threats. They have no attack order during this phase.
2. Before any shot, switch those registered ships back to `yaki`, reinitialise control entities, preserve relation-change suppression and only then issue attack orders.
3. Keep the same ship, pilot and communications persona. The player sees Yaki IFF but believes these are Terran-backed proxies whose cover has been exposed.
4. Never change faction-to-faction relations. Never assign `terran` ownership to a ship while it attacks the player, *Pilgrim* or a genuine Terran ship.
5. STOP, restart, failure and scene cleanup must not leave any surviving false-flag ship under Terran ownership.

This requires a separately implemented and tested ownership tool. The scenario must not call `set_owner`, `reinitialise_control_entities`, `cease_fire` or order APIs directly.

## Episode structure

### Scene 1 — The signal that was not a distress call

**Mission objective:** Investigate the unidentified survey signal in Sanctum Verge.

The campaign offer does not name *Pilgrim*. It reports a repeating survey carrier with an impossible machine-response signature. The player expects a damaged transmitter or a research emergency. Instead, a genuine Terran flight and a small Xenon group move in parallel among the asteroids. Neither side fires. Kade's ships broadcast `terran` ownership from the first moment; this is not another false-flag approach.

The player can observe internal Terran traffic while remaining outside weapons range.

> **Echo Two:** Echo One, the machines are still inside our formation. Request permission to break off.

> **Kade:** Denied. Weapons stay cold. They are answering the carrier, not us.

> **Echo Two:** They acknowledged the second handshake. Terran navigation does not list that response.

> **Kade:** That is why we are here. Increase the survey carrier. Same Pilgrim authentication key.

The signal changes. A distant relay or gate structure answers with a structured pulse, but no Architects' relic appears. One of the observation Xenon opens a machine channel. The monitor shows communications noise, never a human pilot; the caption is **XENON // UNKNOWN ORIGIN**.

> **Xenon:** SURVEY CARRIER: AUTHENTICATED. TERRAN AUTHORITY CHAIN: ACCEPTED.

> **Xenon:** NETWORK ACCESS REQUEST: FORWARDED.

> **Echo Two:** We have a network response. Command will want the recording.

> **Kade:** Command gets the recording. Ward gets the version cleared for him. Echo group, cease transmission. We were never here.

The Terran signal stops. A scan reveals *Pilgrim* hidden near the asteroid region with a damaged engine wake and an unstable transponder. Kade withdraws as the Xenon turn their attention towards the research ship. The Terran flight does not fire on the Xenon and does not protect the player or *Pilgrim*.

Betty reports an incoming call. Venn's face appears on the monitor.

> **Venn:** Unidentified pilot, this is Captain Mara Venn of the survey vessel Pilgrim. If you followed that signal, you were not following me. My crew never transmitted it.

> **Venn:** That was my escort's authentication carrier. Someone took it from dead ships and taught the machines to answer it.

Venn initially treats the player as a possible Terran lure. She accepts help only after the player moves to intercept the approaching Xenon rather than joining Kade's withdrawal.

> **Venn:** We recorded a machine transmission at the edge of a dead gate. It was not a distress call. It was a command — and something ancient answered.

On approach, Venn transmits the original Xenon handshake followed by the old gate infrastructure's reply. It matches the carrier Kade replayed, but *Pilgrim* holds the complete recording and the dead escorts' flight recorders.

> **Venn:** The Xenon are not merely passing through the network anymore. They are learning how to ask it for permission. And somebody flying Terran colours already knows the words.

> **Venn:** My engines are burning hotter than my navigation computer can forgive. I need an escort before our shadow catches up.

**Transition:** Player enters escort range and protects *Pilgrim* during the first approach. Venn acknowledges the player as flight lead. Kade escapes with her version of the recording; her identity and command authority remain unresolved.

### Scene 2 — The Terran interdiction

**Mission objective:** Escort *Pilgrim* to the distant destroyed-escort field in Sanctum Verge.

At a field of destroyed survey drones, Venn asks for a short scan. This is a 20–30 second quiet beat before the pursuit.

> **Venn:** Those were my escorts. Twelve people who thought a survey mission would be dull. Hold position for a moment. Their flight recorders may tell us how the machines found us.

> **Venn:** The recording is intact. So is something else — a second signal, following ours. Pilot, we have been leading it by the hand.

Two S fighters and one M frigate approach under Terran ownership and do not fire. Their commander demands the recording.

> **Rook, as Terran commander:** Survey vessel Pilgrim, this is Terran Interdiction Command. Your data contains classified Xenon research. Power down and prepare for inspection.

> **Venn:** Since when does Terran Interdiction Command operate from stolen Commonwealth hulls?

> **Rook, as Terran commander:** Since Commonwealth space became a security concern, Captain. You have ten seconds.

Before the countdown ends, all three ships switch to `yaki`. Only then do they attack *Pilgrim*.

> **Venn:** Their transponders just changed. Yaki identifiers. So Terran is buying deniable guns again.

> **Rook, same pilot:** You were warned, Captain. The cover was for your benefit. The consequences are real.

**Transition:** Attackers destroyed; *Pilgrim* resumes the long flight towards the relay region. The Terran suspicion is established but not proven.

### Scene 3 — Two versions of Terran

**Mission objective:** Escort *Pilgrim* across Sanctum Verge to the remote relay approach.

A second group intercepts the flight lane under Terran ownership: one L destroyer and two S fighters. A genuine Terran patrol enters from another axis. Ward orders the supposed Terran interceptors to identify their command authority.

> **Ward:** Unidentified vessels, you are broadcasting invalid Terran credentials. Stand down and surrender your flight recorders.

> **Rook, as Terran commander:** Commander Ward. You are outside your operational clearance. Leave the area or be treated as compromised.

> **Venn:** Invalid credentials, Yaki guns and now two Terran commands threatening each other. Someone is cleaning house.

The interceptors switch to `yaki` before firing on both *Pilgrim* and Ward's patrol. Ward returns fire against the attackers. Neither the genuine Terran patrol nor the global Terran faction is ordered to attack the player.

> **Ward:** Pilgrim, we did not authorise this interception. Hold your fire. We are engaging the ships that stole our identifiers.

> **Venn:** Your identifiers. Your encryption. Your ships shooting across my bow. You will forgive me for finding your denial insufficient.

The following deep-space leg is deliberately long enough for the conversation to breathe. Venn pieces together the dead escorts' route, Ward challenges her interpretation and the player hears both without a gate loading screen interrupting them. The scenario does not spawn a fake Kha'ak battle and does not require clearing the sector.

A 25-second engine fault slows *Pilgrim* on the relay approach. Rook's pursuing ships pressure the escort while Ward protects his own surviving ships.

> **Venn:** Engine control is lying to me again. Twenty-five seconds. Keep them off my spine and I can give you the stars.

> **Ward:** We can cover the relay approach, but you must stop treating my patrol as hostile.

> **Venn:** Then give me one reason the Xenon ignored the ships carrying your credentials.

**Transition:** Player and *Pilgrim* arrive at the relay region. The next act starts only after arrival and completion of the route-critical dialogue. Ward follows by ordinary same-sector movement; no teleport or cross-sector escort rule is involved.

### Scene 4 — The signature in the relay

**Mission objective:** Bring *Pilgrim* to the verified existing Relay Station.

The relay region opens with deliberate silence after the long approach. The verified station is the visual anchor. *Pilgrim* approaches and begins a physical data transfer.

> **Venn:** Relay handshake accepted. I am giving it the recording. If the old network recognises this sequence, we will finally know where the Xenon found their teacher.

The returned data contains a route through Adventure's Promise towards a broken gate, an incomplete authority signature and an outer encryption wrapper matching the credentials used by Rook's false Terran ships. The relay identifies the Xenon Power Array as the next physical transmission point.

> **Venn:** There. A broken gate, and beneath it a second structure. Older than the gate. Much older.

> **Venn:** This is not a weapon aimed at a planet. It is permission aimed at every gate at once.

> **Ward:** That wrapper is not proof of Terran authorship. Those credentials were reported compromised.

> **Venn:** Then explain why the relay accepts them as the authority behind a Xenon command.

> **Rook, as Terran commander:** Because some doors should never be opened, Captain. You have brought us this far. Now step away from the relay.

The transfer completes before anyone fires. Rook's capital contacts converge on Adventure's Promise under Terran ownership. The mission objective changes to travel to the Xenon Power Array; *Pilgrim* and Ward follow through ordinary cross-sector movement. The battle begins there only after arrival and after every registered attacker has been switched to `yaki`.

### Scene 5 — The battle at Xenon Power Array

**Mission objective:** Protect *Pilgrim* and the Xenon Power Array; break Rook's attack.

The battle has three distinct phases around the existing neutral station. Every combat group is Yaki-owned before its attack order. The Terran IFF is used only during the non-combat approach. The living Xenon H is an independent guardian and may engage threats according to its own allegiance; it is never reassigned to Rook. Unknown to Venn and Rook, the Yaki handler's remote tap has already ridden the Sanctum relay handshake and copied the complete authority fragment; the player's protection of that transfer also protected the theft.

#### Phase A — The screen

One L destroyer, two M frigates and four S heavy fighters approach in two axes. The S group pressures the player; the M/L group targets *Pilgrim*. The Power Array is not invulnerable scenery.

> **Rook, same pilot:** All crews, take the power array intact. Burn the escort. Anyone who destroys that transmitter answers to me before the void does.

> **Venn:** Yaki transponders, Terran command keys and Xenon targeting data. Somebody assembled this ambush from three different lies.

Allied Argon reinforcements arrive only when *Pilgrim* falls below a verified damage threshold or the first enemy capital ship is destroyed: one L destroyer and two S fighters.

> **Argon reinforcement:** Argon response wing on scope. Pilgrim, we have your high side. Pilot, keep the power array clear.

Ward's surviving patrol defends itself and may engage Yaki targets, but it is not magically converted into a trusted player ally.

#### Phase B — The hammer

After the first L destroyer and the M screen are destroyed, Rook commits two L destroyers, two M frigates and four additional S fighters.

> **Rook:** You still need a government behind me, Venn. It makes the universe easier to survive. Keep looking for one while my gunners work.

> **Venn:** Second capital group. Do not chase the fighters — the destroyers are firing on the power array.

#### Phase C — *Sovereign's Due*

The XL Erlking enters with two M frigates and four S fighters. It is Rook's real combat flagship, fully equipped and Yaki-owned. Rook no longer pretends to be a Terran officer, but he still believes his handlers intend him to claim the Power Array's prize.

> **Rook:** Every gate is a leash. Every customs officer, every blockade, every starving colony — all of it exists because someone else owns the road. I intend to own it instead.

> **Venn:** Who taught you the command sequence, Rook? Who gave you Terran credentials and made the Xenon spare your ships?

> **Rook:** You are asking the right questions of the wrong dead man.

The final combat objective is to destroy *Sovereign's Due* while *Pilgrim* and the Power Array survive. Remaining escorts do not vanish.

### Scene 6 — The victory they sold us

**Mission objective:** Eliminate remaining attackers and secure the Xenon Power Array.

When Rook's flagship is destroyed, the relay completes its analysis. It proves that Rook commanded the attacking fleet. It does **not** prove who supplied the Terran credentials, why the Xenon spared the false-flag ships or who authored the original command wrapper.

> **Venn:** Flagship is breaking apart. His crews are abandoning ship. Let the pods go — this fight is over.

> **Ward:** You have Rook's fleet and his body. That should settle the question of who attacked you.

> **Venn:** It settles who fired the guns. Not who taught the Xenon to recognise his ships.

A surviving Xenon ship transmits one final machine message through the noise-only channel.

> **Xenon:** COMMAND AUTHORITY: LOST. SUCCESSOR CREDENTIALS: PENDING.

The relay then reports a second completed transfer. While the player defended *Pilgrim*, a remote Yaki receiver copied the full authority fragment, the broken-gate route and Kade's Terran handshake. Rook's local copy was deliberately incomplete: his handlers never intended him to leave with the prize.

An off-scene Yaki handler opens a human monitor channel. This is an epilogue communication, not a new invulnerable combatant or another attack wave.

> **Yaki handler:** You can stop shooting now, pilot. You have already done everything we needed.

> **Venn:** Identify yourself. That transfer was encrypted for Pilgrim.

> **Yaki handler:** And Rook paid for the encryption with his fleet. You paid for the time to read it. We accepted both contributions.

> **Yaki handler:** You thought you were hunting Terran's puppets. Instead you removed our undisciplined competitors, made Terran answer for our operation and delivered a language older than your governments. Thank you.

> **Ward:** You staged the interception. The credentials, the Xenon response — all of it.

> **Yaki handler:** Not all of it, Commander. Your Echo group was real. Keep denying that when your own command asks why its ships flew beside Xenon.

> **Venn:** You let Rook die for a copy of the data.

> **Yaki handler:** No, Captain. We let him die believing it was his. You made certain he could never take it back.

> **Yaki handler:** We have the next gate, the command fragment and a weaker Terran bloc. You have a rescued scientist and our sincere admiration. Try to be proud of the exchange.

The handler ends the call. Venn keeps the broken-gate coordinates, but now knows the Yaki hold the complete fragment and deliberately left her enough evidence to follow. Following it is dangerous and necessary, not an admission that the rescue was pointless.

> **Venn:** We saved my crew and the relay. Do not let them take that from you. But we were fighting on a board they built — and next time I want to see the hands moving the pieces.

The mission completes after the remaining attackers are destroyed or disengage through an explicitly implemented retreat rule. Its recorded outcome is a tactical success and a strategic Yaki victory, not `failed`. The next episode investigates the broken gates, pursues the stolen fragment and tests how much of the Terran-Xenon evidence was manufactured. The Kha'ak-hive-versus-Xenon episode follows later. In the campaign finale, the Architects' monolith independently exposes what the stolen authority is really for.

## Combat manifest — confirmed ship resources

| Role | Macro | Owner during combat | Count |
|---|---|---|---:|
| Research vessel *Pilgrim* (Helios E hull) | `macro.ship_par_l_trans_container_03_a_macro` | `argon` (hull model of Helios E) | 1 |
| Terran Echo group | Terran M/S resources require separate verification | `terran` | Direction: 1 M + 2 S |
| Echo observation Xenon | `macro.ship_xen_m_corvette_01_a_macro` + `macro.ship_xen_s_fighter_01_a_macro` | `xenon` | Direction: 1 M + 2 S |
| Sanctum Verge pursuit S | `macro.ship_arg_s_heavyfighter_01_a_macro` | `yaki` | 2 |
| Sanctum Verge pursuit M | `macro.ship_arg_m_frigate_01_a_macro` | `yaki` | 1 |
| Deep-space interception L | `macro.ship_arg_l_destroyer_01_a_macro` | `yaki` | 1 |
| Deep-space interception S | `macro.ship_arg_s_heavyfighter_01_a_macro` | `yaki` | 2 |
| Existing Power Array guardian | `macro.ship_xen_l_terraformer_01_a_macro` | `xenon` | 0 or 1, only if found alive; never duplicated |
| Power Array phase A | 1 L destroyer + `macro.ship_arg_m_frigate_01_a_macro` + S heavy fighters | `yaki` | 1 L + 2 M + 4 S |
| Allied response | 1 L destroyer + S heavy fighters | `argon` | 1 L + 2 S |
| Power Array phase B | 2 L destroyers + `macro.ship_arg_m_frigate_01_a_macro` + S heavy fighters | `yaki` | 2 L + 2 M + 4 S |
| Yaki flagship *Sovereign's Due* | `macro.ship_pir_xl_battleship_01_a_macro` | `yaki` | 1 |
| Flagship escort | `macro.ship_arg_m_frigate_01_a_macro` + S heavy fighters | `yaki` | 2 M + 4 S |

The Erlking resource is confirmed by the Cradle of Humanity `libraries/wares.xml` entry `ship_pir_xl_battleship_01_a`. The research Sonra Sentinel, Behemoth, Cerberus-class M frigate and Elite resources are confirmed by the base `libraries/wares.xml`. Ward's genuine Terran patrol composition requires separate resource verification before implementation.

This is a deliberately large fleet fight. Performance, simultaneous active attackers and loadout reliability require a separate live combat test. Counts are a direction target, not permission to bypass performance limits or create every ship in one frame.

## Mission objectives and outcomes

| Stage | Native Mission Manager objective | Completion / transition |
|---|---|---|
| Unknown signal | Investigate the survey signal in Sanctum Verge | Player observes the Terran-Xenon truce and Kade's withdrawal |
| Rendezvous | Find and protect *Pilgrim* | Player within escort range; Venn accepts the player |
| Evidence scan | Protect *Pilgrim* during recorder recovery | Scan complete; ownership switched; pursuit destroyed |
| Deep-space escort | Escort *Pilgrim* between distant Sanctum Verge positions | Required arrivals and route-critical dialogue completed |
| Relay transfer | Protect *Pilgrim* and the Sanctum relay | Transfer and route-critical dialogue complete; route to Adventure's Promise decoded |
| Final approach | Travel to the Xenon Power Array in Adventure's Promise | Player and *Pilgrim* arrive; ownership switched; ambush begins |
| Yaki screen | Protect *Pilgrim*/Power Array and destroy phase A capital group | Phase A tactical condition met |
| Yaki hammer | Protect *Pilgrim*/Power Array and destroy phase B | Phase B destroyed |
| Flagship | Destroy *Sovereign's Due*; protect *Pilgrim* and Power Array | Erlking destroyed |
| Resolution | Eliminate or resolve remaining attackers | Mission completed; Yaki handler reveals the successful theft |

| Outcome | Condition | Result |
|---|---|---|
| Tactical victory / strategic manipulation | Rook destroyed, research, relay and Power Array alive, remaining force resolved | `completed`; broken-gate coordinates recovered, but Yaki obtain the complete authority fragment, weaken Terran and eliminate Rook's rival cell |
| Research lost | *Pilgrim* destroyed | `failed`; no later combat phases |
| Relay lost | Verified Sanctum relay destroyed before transfer completion | `failed`; data route lost |
| Power Array lost | Existing Xenon Power Array destroyed during the finale | `failed`; final transmission point lost |
| Player abandons route | Explicit distance/time rule, tuned in live testing | Warning first, then `failed`; never an unexplained instant failure |
| Manual stop | Player presses STOP | `aborted`; no further acts; no surviving false-flag Terran owners |

## Communications

Human lines are English subtitle text for monitor communications with the relevant pilot's face. Xenon lines use a separate scenario-owned drone cue actor and the vanilla **ShowNoise** monitor presentation: no human pilot is attached to a Xenon ship and no human face is shown. The actor represents the machine transmission, not a literal crew member. A background showing the specific transmitting Xenon hull is an optional visual experiment, not a promised capability. There is no new voice acting and no text-to-speech assumption. Betty uses only existing recorded lines for incoming calls, hostiles and warnings.

Rook's monitor caption changes from **Terran Interdiction Command** to **Sovereign's Due** only in Phase C. His pilot and voice persona do not change when ownership changes. Kade and Ward use separate genuine Terran pilots; Echo Two's lines are ship-to-ship traffic within Kade's flight, not a Xenon speaking with a human face. The epilogue Yaki handler uses a separate human communications actor; the handler must not be attached to Rook, a Xenon ship or a new combat flagship.

Battle-critical objectives are duplicated in the Mission Manager. Long exchanges are split into readable subtitle units during implementation; this README preserves the screenplay, not final line ids.

## Technical implementation boundary

The old prototype MD must not be incrementally decorated with direct engine calls. The new implementation uses only public Expeditions tools. Missing operations — local ceasefire arm/disarm/cleanup, formation movement, long-route waypoint sequencing, cross-sector final approach, signal/scan beats, noise-only machine communications, ownership transfer, real station lookup by GOD entry, relay/Power Array protection, live Xenon H lookup, named ships, allied orders, retreat and phase bookkeeping — are separate tool or infrastructure tasks.

The scenario owns its acts, cast references, enemy groups and outcomes. It does not modify tools, other features or shared UI under the cover of narrative work.

## Implementation gates

1. Live-test the native mission cue/briefing chain independently of this episode.
2. Identify a suitable real Sanctum Verge station in the user's live galaxy; do not substitute the Antigone Memorial station without resolving the visual anchor.
3. Resolve the live Xenon Power Array by `xen_power_array_cluster_721_01` and inspect the existing H/POI state; do not create duplicates.
4. Verify Echo/Ward Terran resources and the observation Xenon group.
5. Live-test global Terran/Xenon pre-spawn neutrality, `relationto` before/after logs, Stop/failure restoration, restoration before the attack beat and removal of all six owned ships.
6. Implement and live-test ownership switching: Terran during non-combat approach, Yaki before attack, no global relation changes and no surviving false-flag owner after STOP/restart.
7. Verify Ward's defensive orders and ordinary same-sector movement.
8. Review the live Sanctum Verge–Tempting Fumes route and existing Kha'ak installations; prove long-route escort/arrival handling, waypoint sequencing, dialogue completion and loss conditions before the final gate transition.
9. Implement the signal observation and *Pilgrim* rendezvous before adding the deep-space route or final battle.
10. Prove the post-transfer cross-sector approach to Adventure's Promise and add the three Power Array combat phases only after their required tools are independently tested.
11. Live-test subtitle continuity during long flights, Kade's withdrawal, ownership switches, existing Xenon H allegiance, Erlking equipment, performance, defeat, STOP and restart.

## Campaign continuation

1. **The Signal Beneath the Static:** genuine Terran-Xenon observation truce, stolen *Pilgrim* signal, false Terran interdiction, long same-sector Sanctum Verge escort, relay transfer and final fleet battle around the existing Xenon Power Array in Adventure's Promise. The player destroys Rook's Yaki cell, but the Yaki handler reveals that this eliminated a rival and concealed the theft of the complete authority fragment. Terran remains implicated by its own unexplained Echo operation.
2. **Work at the Broken Gates:** pursue the stolen fragment to the relay's destination, knowing the route was deliberately left behind. Determine which parts of the Terran authority chain were replayed by Yaki and which came from Kade's real experiment.
3. **The Hive and the Machine:** enter a Kha'ak-hive-versus-Xenon battle and contest the next part of the authority signature while the Yaki exploit both sides to expand their position.
4. **The Architects' Relic:** the Xenon reach the monolith first and approach control of the gate network. The player must defend the relic and prevent activation; the monolith's independent knowledge exposes the deeper purpose and full cost of the Yaki manipulation.
