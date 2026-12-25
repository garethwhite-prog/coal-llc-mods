# Current Active Sprint & Worklist

## 🔴 Open Bugs (Highest Priority)
* **[BUG-03]** Verify isolation between Henry Hoover (Player tool) and Drone Workforce (NPC automated entities).
* **[BUG-01]** Quadcopter Visuals: Await validation.

## 🟡 In Progress / Testing
* **[US-05]** Mod Store Central Registry: mod_catalog.json re-architected to mock GitHub Release API schema. Thomas and Drones now indexable. (Awaiting User Validation).
* **[BUG-02]** Passives UI: Bouncing Ball passives physically injected into passive_order.tscn node tree to bypass dynamic duplication limits. (Awaiting User Validation).
* **[US-01]** Thomas the Tank Engine: Base class deployed. (Awaiting graphic implementation logic).
* **[US-02]** Reach Expansion: Tune interaction distance to +1 tile (+24px) for stockpile, ore, and NPCs. Inject into Bonus Shop.

## 🟢 Completed (Pending Verification)
* **[GFX-01]** Coal LLC Remastered GPU Visual Overhaul (`gareth-visual_overhaul_mod` v1.0.0): Hardware Vulkan Forward+ HDR Bloom & ACES tonemapping (`background_canvas_max_layer = 0` keeping HUD crisp), depth-reactive subterranean lighting & directional miner headlamp shader, hardware `PointLight2D` lantern & blast flash, 100% GPU Compute `GPUParticles2D` motes/embers/starlight, blast shockwave distortion ripples, HD-2D ore micro-sharpening, and high-refresh FPS unlock (`60`–`240`/Unlimited + VSync) in Settings → Graphics.
* **[QOL-01]** Collector Fleet Manager (`gareth-collector_priority_mod` v2.0.0): Persisted JSON config, 5 strategies (Closest, Most Valuable with bounded rotating sample, Quota/Coal First, Random / Mixed Workforce per collector, and Specific Mineral Target across 15 ores/gems) plus Auto-Assist & Auto-Complete Tabatha Quests (vanilla + extended vacuum quests).
* **[PERF-03]** Late-Game Lag & Minigun Anti-Jam Fixes (`gareth-hardware_booster_mod` v2.1.0 + `gareth-weapon_workers_mod` v1.4.0): Empty-chunk skip in `TileMapManager.apply_tile_effects`, pooled bullets (`MAX_BULLET_POOL = 96`) with idle physics sleep, minigun `cooldown_time` clamp + damage fold-over + watchdog, throttled `QuestPoint.refresh_state()` (3 Hz), and cached player lookup + breakable-tile check in Weapon Workers.
* **[BAL-01]** Phase 2 Balance Pass (21 mods): Aligned all 9 standalone custom class mods (135 weapons, fixing Knight Sword hardcoded `70.0` damage bug and int64 tooltip overflow), all 4 ordnance lines (`more_nukes`, `hydrogen_bomb` r≤48, `neutron_bomb`, `grenade_mod`), `more_drills` T5–10, and `more_mortars` T6–10 to vanilla Coal LLC's Tier 1–15 exponential curve (`~2.5e+24` Onyx); wired dynamic scaling into `weapon_workers_mod`, `excavation_frenzy_mod`, `elemental_transmutation_mod`, `prospectors_beacon_mod`, `laser_beam_mod`, and `heavy_turrets_mod` (plus pooled turret audio & breakable tile targeting).
* **[PERF-01]** Hardware Multi-Thread & Performance Engine (`gareth-hardware_booster_mod` v2.0.0): Real `WorkerThreadPool` stratum-indexed chunk generation, batched wet/poison/fire overlays, O(1) loot drop merging, `ItemPickup2` physics sleep + chunkloader removal + broken modulo fix, throttled `load_chunks`, capped `MultiMiner.search_range`, and frame-budgeted mega-bombs.
* **[PERF-02]** Mod Suite Hot-Path & Log Spam Audit: Fixed `employee_passives_mod` (cached `LootDrops`, 4-tick throttled magnet), `vacuum_depot_mod`, `abyssal_trench_mod`, `lost_expedition_mod`, `tectonic_faultline_mod`, `seismic_hazards_mod`, `elemental_transmutation_mod` (also fixed double cash payout & bomb recursion), `prospectors_beacon_mod`, `chest_variance_mod`, `excavation_frenzy_mod`, `weapon_stacker_mod` (rate-capped with damage fold-over), `teletubbies_mod`, and `nanobotz-autopassivechooser` (coalesced single floating toast + zero log spam).
* **[BUG-08]** Negative Inventory Stacks (`-2.5e+19`): Fixed int64 overflow in `gareth-more_inventory_stacks_mod` v1.2.0 via `IncreaseStackSizeFloat` + automatic save-load sanitizer.
* **[BUG-09]** Emergency Deposit HUD Overlap & Custom Classes Collision: Moved Emergency Deposit label cleanly below the hotbar (`y=158`) and made `gareth-custom_classes_mod` v1.1.0 defer and preserve standalone 15-tier class mods.
* **[US-06]** Deep Layer Bonus Weapons: Mod scaffolded and hooked to Chest.gd to drop plasma rayguns past depth 50.
* **[US-07]** Mod Manager Search: LineEdit search bar dynamically injected via call_deferred.
* **[BUG-04]** Mod Uninstall: Store UI now correctly changes to "Restart Required" to reflect OS file locks.
* **[BUG-07]** Viewport/Camera Break: Global wait chain.execute_next enforced across ALL .hooks.gd files.
