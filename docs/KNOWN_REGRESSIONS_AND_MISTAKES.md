# Known Regressions, Mistakes & Safeguards

This dossier tracks identified defects, the underlying engine root-cause, and regression assertions enforced by automated test runners.

## 1. ModRegistry Interface Contract
- **Symptom**: 5,000+ physics errors (`Nonexistent function 'is_mod_active_for_run' in base 'GDScript'`).
- **Root Cause**: Omitting `static func is_mod_active_for_run(mod_key: String) -> bool` from `mod_registry.gd`.

## 2. Block Hit / Damage Desync
- **Symptom**: Blocks appear to take damage and instantly "heal" on the subsequent hit.
- **Root Cause**: Physics frame termination due to unhandled GDScript exceptions in player or chunk hooks.

## 3. In-Game Stage Gating
- **Symptom**: HUD widgets (Speed, Amazon) either permanently invisible or overlapping Main Menu.
- **Root Cause**: Assuming `Gconsts.Stages._IN_GAME` exists (vanilla enum uses `_MINE_REGION = 2`).

## 4. 0g Shop Item Division by Zero
- **Symptom**: Crash on purchase.
- **Root Cause**: Unhandled 0 item prices. Guarded by `itemBuyPrice = max(1.0, val)`.

## 5. Engine Arity Limits (`Object.get`)
- **Symptom**: Fatal parse error `Expected at most 1 but received 2 for get()`.
- **Root Cause**: Passing a default value to `Object.get()`. `Dictionary.get()` and `Object.get_meta()` take 2; `Object.get()` strictly takes 1.

## 6. Scene Tree Locks (`add_child`)
- **Symptom**: `Parent node is busy setting up children, add_child() failed.`
- **Root Cause**: Using `add_child()` directly inside a `_ready()` hook while the node is still mounting.
- **Safeguard**: Always use `call_deferred("add_child", node)` in setup phases.

## 7. Asynchronous Coroutines (`change_stage`)
- **Symptom**: Camera zooms out infinitely, player dumped out of viewport.
- **Root Cause**: Calling `chain.execute_next()` without `await` on a vanilla function that uses coroutines.
- **Safeguard**: Any hook modifying `Game.gd:change_stage` must use `await chain.execute_next_async(...)`.

## 8. ModLoader File Locks
- **Symptom**: ModLoader aborts zip generation, silently disabling ALL mods.
- **Root Cause**: Godot background processes locking `mod-hooks.zip` or syntax parse errors blocking compilation.

## 9. Mod Store & Manager Visibility
- **Symptom**: New mods do not appear in the Mod Manager or Mod Store UI.
- **Root Cause**: Failing to include the mod in `mod_catalog.json` or category mapping in `mod_registry.gd` within `gareth-mod_manager_mod`.

## 10. Missing Passives in Mod Settings
- **Symptom**: New passive upgrade paths do not appear in the 'Passive Order' tab.
- **Root Cause**: The AutoPassiveChooser UI binds to `Gvars.profession_manager` and static rows in `passive_order.tscn`. New passives must be added both to `unlocked_passives` and the Passive Order UI container.

## 11. Community Meta Tagging (`ModManifest.authors`)
- **Symptom**: Official Gareth White mods displayed as `"by Community"` in the Mod Manager UI.
- **Root Cause**: Godot ModLoader 7.x exposes `authors` directly on `ModManifest` Resources (`m.authors`), not under `m.extra.godot.authors`.
- **Safeguard**: `ModRegistry._dict_from_manifest()` (`gareth-mod_manager_mod` v2.2.0) checks `m.authors` first, falls back to `m.extra.godot.authors`, and then namespace (`gareth` → `"Gareth White"`).

## 12. Single-Thread Frame Choke (SceneTree Scans, Sprite2D Storms & Disk Log Spam)
- **Symptom**: Severe lag and choppy frame pacing while Task Manager shows low total CPU (~10%), low RAM, and low GPU utilization.
- **Root Cause**: Godot 4 executes GDScript, SceneTree walks, and 2D physics on one main thread. Hot-path `find_child("LootDrops", true, false)` per employee (`employee_passives_mod`), per-frame `find_child("Player", true, false)` (`reach_expansion_mod`), per-tile `Sprite2D` effect nodes, vanilla `ItemPickup2.gd`'s inverted `if tick % 40:` merge loop, `ItemPickup2` belonging to `"chunkloaders"` with `can_sleep = false`, unindexed 192-tile chunk generation, and thousands of `ModLoaderLog.info()` disk writes saturated the main thread.
- **Safeguard**: Enforced via `gareth-hardware_booster_mod` v2.2.0 (`WorkerThreadPool` stratum-indexed chunk gen, 32 GB High-RAM predictive background chunk cache & resource pinning, batched `TileEffectOverlay`, O(1) loot merging, physics sleep + chunkloader removal, throttled `load_chunks`, frame-budgeted mega-bombs, and 30s `[PerfTelemetry]` logs) plus cached/silent hot-path hooks across the suite.

## 13. Signed 64-Bit Integer Overflow on High-Tier Inventory Stacks
- **Symptom**: Inventory slots show negative counts such as `-2.50649e+19`.
- **Root Cause**: Vanilla `IncreaseStackSize` exports `@export var max_stack_to_add: int`, which overflows signed int64 above `9.22e+18` on `more_inventory_stacks_mod` tiers 14–16 (`5E+19` to `5E+22`).
- **Safeguard**: `gareth-more_inventory_stacks_mod` v1.2.0 routes tiers 11–16 through `IncreaseStackSizeFloat` (`float`) and auto-repairs negative `maxStack`/slot counts in `Inventory.load_save`.

## 14. Minigun Stopping / Firing Jam & Unbounded Bullet Pool
- **Symptom**: Miniguns stop firing permanently once stacked fire-rate modifiers get very high, while hundreds of inactive `Bullet` nodes keep ticking `_physics_process`.
- **Root Cause**: `player_2.gd` sets `ready_to_shoot = false` before `gun_cooldown.start()` with `wait_time < 0.03s` (below 1 physics tick), stalling the Godot `Timer`, while `Bullet.gd` never disabled `_physics_process` on `turn_off()` and spawned unlimited nodes.
- **Safeguard**: `gareth-hardware_booster_mod` v2.1.0+ clamps `cooldown_time >= 0.035s` (folding excess fire rate into `bullet_damage`), runs an anti-jam watchdog, sleeps idle bullets, and pools `"bullets"` at `MAX_BULLET_POOL = 96`.

## 15. Per-Frame SceneTree Searches, ZIP Image Loading & Worker Handle Leaks
- **Symptom**: Late-game FPS drops on large mines (`Stockpile.hooks.gd` calling `tree.root.find_child("Player", true, false)` every frame), `ERR_FILE_CORRUPT` / `zfile is null` errors when calling `Image.load_from_file("res://...")` on mounted mod zips (`ball_15_onyx.png`), and GPU `Texture` RID leaks on exit (`drone_workforce_mod`).
- **Safeguard**: Cache `Game.current_node.get_node_or_null("Player")` in O(1), load mod PNGs via `ResourceLoader.load()` / `FileAccess.get_file_as_bytes()` + `img.load_png_from_buffer()` with static RAM texture caches, share procedural `ImageTexture`s across entities, and always reap `WorkerThreadPool` task IDs via `wait_for_task_completion()`.
