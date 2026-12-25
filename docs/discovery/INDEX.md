# Coal LLC Modding Discovery Archive & Technical Dossier

This archive preserves empirical engine findings, scene-tree discoveries, hook contracts, and performance architecture across the Coal LLC Modding Suite (Godot 4.4.1 Forward+ Vulkan / ModLoader 7.0.1 / Coal LLC v1.4.1.1).

## Discovery Phase Index
- **Phase 01–15**: ModLoader 7.x lifecycle, manifest schemas, custom class registration.
- **Phase 16–25**: Subterranean strata, tilemap elemental loops (fire, water, poison).
- **Phase 26–30**: `ModHookPacker` compilation, script extensions vs hook chains.
- **Phase 31–35**: Viewport tracking, native end-of-day sequence, employee miner/collector routines.
- **Phase 36–40**: Elemental airstrike flight paths, inventory slot data structures, loot drop valuation.
- **Phase 41–43**: Division-by-zero 0g shop card bug, pre-run UI category decoupling, turret targeting.
- **Phase 44 (Performance Engine v2.0–v2.2)**: Multi-core `WorkerThreadPool` chunk generation, 32 GB High-RAM predictive background chunk cache & resource pinning, batched `TileEffectOverlay`, O(1) loot drop merging & physics sleep, empty-chunk `apply_tile_effects` skip, `Bullet` pooling + minigun `Timer` tick-floor anti-jam watchdog, 3 Hz `QuestPoint` polling throttle, and removal of per-frame `find_child("Player")` in `Stockpile.hooks.gd`.
- **Phase 45 (Balance & Data Integrity)**: Exponential Tier 1–15 curve alignment (`~2.5e+24` Onyx) across 21 mods, `IncreaseStackSizeFloat` int64 overflow fix (`-2.5e+19`), safe PNG buffer loading (`FileAccess.get_file_as_bytes` + RAM texture caching) eliminating `FileAccessZip` errors, and `ModManifest.authors` fix in `ModRegistry`.
- **Phase 46 (Vulkan GPU Visual Overhaul v1.0)**: `Game/WorldEnvironment` Forward+ HDR Glow & ACES filmic tonemapping scoped to `background_canvas_max_layer = 0` (keeping `GUICanvasLayer` layer 1 razor-sharp), full-screen `CanvasLayer` layer 0 post-process shader (`hint_screen_texture`) with depth-reactive subterranean lighting, volumetric miner headlamp cone, GPU blast shockwaves (`Bus.BombExplode(pos, radius)`), hardware `PointLight2D`, 100% GPU Compute `GPUParticles2D`, and high-refresh FPS unlock (`Engine.max_fps`).

## Key Engine Conventions
1. **Hook Chain Discipline**: Zero inline mutations on core scripts; use ModLoader Hook Chains exclusively, and put helper functions in `helpers/*.gd` (never extra functions inside `.hooks.gd` files).
2. **Tilemap Status API**:
   - Wetness: `tilemap.wet_tile_coords(cell)` and `tilemap.wetness.add_wet_tile(cell)`
   - Combustion: `tilemap.burn_tile(pos, dmg, ticks)` and `tilemap.fires.add_fire_tile(cell, dmg, ticks)`
   - Poison: `tilemap.poison_tile_coords(cell, dmg, ticks)` and `tilemap.poisons.add_poison_tile(cell, dmg, ticks)`
3. **Player Node Discovery (O(1) Fast Path)**: Access `Game.current_node.get_node_or_null("Player")` (cached per entity/shift) instead of calling `tree.root.find_child("Player", true, false)` or `get_nodes_in_group("player")` in `_process` / `_physics_process`!
4. **CanvasLayer Ordering**:
   - `ParallaxBackground`: layer `-100`
   - `MineRegion` world (`TileMapManager`, `Player`, `LootDrops`, `PointLight2D`, `GPUParticles2D`): layer `0`
   - `VisualOverhaulPostLayer` (`hint_screen_texture` post-process): layer `0`, `z_index = 4000`
   - `WorldEnvironment` HDR Glow (`background_canvas_max_layer = 0`): applies strictly to world layer `0`
   - `GUICanvasLayer` (HUD, Inventory, Settings): layer `1` (untouched & crisp)
   - `Game` transition overlay: layer `10`
5. **BuyEffect Signature**: Vanilla `BuyEffect` subclasses implement `func buy_effect(shop_item: Item, count: int) -> void:`.
