# Global Architecture Ledger

- **Published Suite Scope**: 61 Nexus-published mods across 7 modular packs (Nexus IDs 28–34) + standalone community add-ons (`henry_the_hoover_mod`, `scrap_and_delivery_mod`, `donkey_kong_mod`, `teletubbies_mod`, `thomas_tank_engine_mod`, `nanobotz-autopassivechooser`).
- **UI Canvas Intercepts**: `MainMenu`, `level_select`, `settings_2` (Collector tab + Graphics tab), `management_screen`, `InventoryWindow`.
- **Core Engine Intercepts**: `TileMapManager`, `TileMapChunk`, `Game.gd`, `player_2.gd`, `Bullet.gd`, `loot_drops.gd`, `ItemPickup2.gd`, `LootCollectorUFO.gd`, `multi_miner.gd`, `quest_point.gd`, `Stockpile.gd`.
- **Resolved Architectural Sync Points**:
  - `drone_workforce_mod` hides `Sprites` (`visible = false`) on `employee_miner_2` and `Models` on `LootCollectorUFO`, sharing 2 cached static GPU textures.
  - `ModRegistry` reads `m.authors` directly on ModLoader 7.x `ModManifest` Resources (with `extra.godot.authors` and namespace fallbacks) and categorizes all 60+ mods accurately.
  - `HardwarePerformanceEngine` v2.2.0 auto-detects `>= 12 GB` RAM (`32 GB` target PC) to enable startup resource pinning and background `WorkerThreadPool` predictive chunk pre-generation (with task-handle reaping and 30s telemetry summaries in `godot.log`).
  - `VisualOverhaulController` v1.0.0 runs on Vulkan Forward+ (`Game/WorldEnvironment` layer 0 + full-screen shader + `PointLight2D` + `GPUParticles2D`) with live controls in **Settings → Graphics**.
