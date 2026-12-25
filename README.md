<div align="center">

![Coal LLC Modding Suite](docs/media/banner_coal_llc_suite.jpg)

# Coal LLC Modding Suite

**A 60+ mod ecosystem of performance engineering, custom subterranean biomes, playable classes, heavy ordnance, autonomous workforces, and quality-of-life overhauls for [Coal LLC](https://store.steampowered.com/app/3361510/Coal_LLC/).**

[![Godot 4.4.1](https://img.shields.io/badge/Godot-4.4.1-478CBF?style=for-the-badge&logo=godotengine&logoColor=white)](https://godotengine.org/)
[![ModLoader 7.0.1](https://img.shields.io/badge/ModLoader-7.0.1-F59E0B?style=for-the-badge)](https://github.com/GodotModding/godot-mod-loader)
[![Nexus Mods Suite](https://img.shields.io/badge/Nexus_Mods-7_Official_Packs-DA8E35?style=for-the-badge)](https://www.nexusmods.com/games/coalllc/mods)
[![Wiki & Guide](https://img.shields.io/badge/Docs-Full_Mod_Wiki-10B981?style=for-the-badge)](docs/WIKI.md)

[Browse the Full Wiki](docs/WIKI.md) • [Performance Engine v2.0](#-hardware-multi-thread--performance-engine-v20) • [7 Official Nexus Packs](#-the-7-official-nexus-mod-packs) • [Install Guide](#-installation) • [Modding Contracts](#-core-engine-modding-contracts)

</div>

---

## ⚡ Hardware Multi-Thread & High-RAM Engine v2.2 + GPU Visual Overhaul

*Coal LLC* runs GDScript, SceneTree queries, TileMap generation, and 2D physics on a single main thread while leaving dedicated GPUs and system RAM nearly idle. **`gareth-hardware_booster_mod` v2.2.0** and **`gareth-visual_overhaul_mod` v1.0.0** (both in Pack 07) completely transform both performance and visual fidelity:

- **32 GB High-RAM Predictive Chunk Cache & Resource Pinning (v2.2.0)**: Auto-detects `>= 12 GB` RAM to pin core `.tres`/`.tscn`/mineral resources permanently in memory, predictively pre-generate subterranean chunks ahead of the miner on background `WorkerThreadPool` threads (with task-handle reaping), drain 2 chunks/tick, and write non-spammy 30s `[PerfTelemetry]` summaries + `[PerfSpike]` diagnostics to `godot.log`.

- **Stratum-Indexed Multi-Core Chunk Generation (`WorkerThreadPool`)**: Pre-indexes `GENERATIVE_TILES` by stratum (~12× fewer iterations per tile) and evaluates `FastNoiseLite.get_noise_3d()` in parallel across all logical CPU threads.
- **Late-Game Hot-Path & Minigun Fixes (v2.1.0)**: Skips empty chunks in `apply_tile_effects()`, caps and pools `Bullet` nodes (sleeping idle bullets off physics ticks), prevents high-fire-rate miniguns from jamming (`cooldown_time` clamp with damage fold-over + watchdog), and throttles `QuestPoint` inventory polling from 60 Hz to 3 Hz.
- **Batched Overlays, O(1) Loot Merging & Mega-Bombs**: Replaces per-tile Wet/Poison/Fire sprites with single-draw chunk overlays, merges stacked loot with physics sleep, removes dropped ore from `"chunkloaders"`, and budgets mega-bombs (`radius > 20`) across ticks.
- **Coal LLC Remastered — HD Graphics & Vulkan GPU Overhaul (`gareth-visual_overhaul_mod` v2.0.0)**: Transforms vanilla visuals with Nano Banana HD painted Main Menu & Forged-Iron Crystal Logo, seamless HD alpine sky panorama, real-time GPU HD-2D TileMap 3D bevel relief & crystalline ore shimmer shader, Forward+ HDR Bloom & ACES filmic tonemapping (in-mine world-only, crisp menus & HUD), depth-reactive subterranean lighting & volumetric headlamp flashlight cone, hardware `PointLight2D`, GPU Compute motes/embers/starlight, blast shockwaves, and high-refresh FPS unlock (60–240/Unlimited + VSync) via **Settings → Graphics**.

---

## 📦 The 7 Official Nexus Mod Packs

All 60+ mods are organized into **7 modular Nexus Mods packs** (available as All-In-One zips or individual Vortex optional files). Install **Pack 01** first as the shared framework.

<table>
  <tr>
    <td width="50%" valign="top">
      <a href="https://www.nexusmods.com/coalllc/mods/28">
        <img src="docs/media/pack_01_core_framework.jpg" alt="Pack 01: Core Framework & Save Suite" />
      </a>
      <h3><a href="https://www.nexusmods.com/coalllc/mods/28">Pack 01 — Core Framework &amp; Save Suite</a></h3>
      <p><b>Required Base (4 mods):</b> Universal Mod Manager &amp; Store, Shop Search/Filter, Settings Compatibility Bridge, 6-Slot Multi-Save Manager, and All-Time Career Leaderboards.</p>
    </td>
    <td width="50%" valign="top">
      <a href="https://www.nexusmods.com/coalllc/mods/29">
        <img src="docs/media/pack_02_beyond_onyx.jpg" alt="Pack 02: Beyond Onyx & Endgame Arsenal" />
      </a>
      <h3><a href="https://www.nexusmods.com/coalllc/mods/29">Pack 02 — Beyond Onyx &amp; Endgame Arsenal</a></h3>
      <p><b>10 mods:</b> Extends Onyx weapons from Tier 15 to Tier 25 (Obsidian → Omnium), Endgame Staffs &amp; Poison Guns, Bouncing Balls, Laser Beam, Water Spirit, Dual Multipliers, Excavation Frenzy, and FPS-Safe Weapon Stacker.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="https://www.nexusmods.com/coalllc/mods/30">
        <img src="docs/media/pack_03_heavy_ordnance.jpg" alt="Pack 03: Heavy Ordnance, Tanks & Airstrikes" />
      </a>
      <h3><a href="https://www.nexusmods.com/coalllc/mods/30">Pack 03 — Heavy Ordnance, Tanks &amp; Airstrikes</a></h3>
      <p><b>10 mods:</b> 45-Tank Incendiary/Caustic/Uranium Arsenal, Elemental Airstrike Triad + B-52 Carpet Bomber, Heavy Automated Turrets, Drills T5–10, Mortars T6–10, Bouncing Grenades, Tactical Nukes, Hydrogen &amp; Neutron Bombs.</p>
    </td>
    <td width="50%" valign="top">
      <a href="https://www.nexusmods.com/coalllc/mods/31">
        <img src="docs/media/pack_04_custom_classes.jpg" alt="Pack 04: Custom Classes & Professions Expansion" />
      </a>
      <h3><a href="https://www.nexusmods.com/coalllc/mods/31">Pack 04 — Custom Classes &amp; Professions</a></h3>
      <p><b>9+ mods:</b> Knight, Jedi, Bouncing Demolitionist, Rainbow Sinclairity, Void Siphon, Debt Executioner, Chrono-Industrialist, Gravitational Dreadnought, Tectonic Fracker, and Martial Legends (with non-colliding fallback suite).</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="https://www.nexusmods.com/coalllc/mods/32">
        <img src="docs/media/pack_05_custom_maps.jpg" alt="Pack 05: Custom Maps, Biomes & Seismic Hazards" />
      </a>
      <h3><a href="https://www.nexusmods.com/coalllc/mods/32">Pack 05 — Custom Maps, Biomes &amp; Hazards</a></h3>
      <p><b>7 mods:</b> 5 bespoke maps — <i>The Lost Expedition</i> (101), <i>Tectonic Faultline</i> (102), <i>The Living Canvas</i> (103), <i>The Abyssal Trench</i> (104), and <i>Diagonal Seams</i> (105) — plus Rock Layer Shifts 6–12 and Seismic Hazards.</p>
    </td>
    <td width="50%" valign="top">
      <a href="https://www.nexusmods.com/coalllc/mods/33">
        <img src="docs/media/pack_06_workforce_drones.jpg" alt="Pack 06: Workforce, Drones & Automation" />
      </a>
      <h3><a href="https://www.nexusmods.com/coalllc/mods/33">Pack 06 — Workforce, Drones &amp; Automation</a></h3>
      <p><b>9 mods:</b> Executive Miners, Cosmic Collectors, Monopoly-themed Weapon Workers, Quadcopter Drone Workforce, Expanded Employee Passives, Collector Priority v2.0 (Closest / Valuable / Quota / Random Mixed / Specific Mineral + Tabatha Quest Auto-Complete), Vacuum Depot, Buyable Vacuums, and Extended Vacuum Quests.</p>
    </td>
  </tr>
  <tr>
    <td colspan="2" align="center" valign="top">
      <a href="https://www.nexusmods.com/coalllc/mods/34">
        <img src="docs/media/pack_07_qol_performance.jpg" alt="Pack 07: Mining QoL, Logistics & Performance" width="60%" />
      </a>
      <h3><a href="https://www.nexusmods.com/coalllc/mods/34">Pack 07 — Mining QoL, Logistics &amp; Performance</a></h3>
      <p><b>13 mods:</b> Hardware Multi-Thread &amp; High-RAM Booster v2.2, Coal LLC Remastered HD Graphics &amp; GPU Overhaul v2.5, Full Twin-Stick Controller &amp; Steam Deck Support v1.0, Emergency Ore Deposit v1.2 (F6/G), InfiniPlatform, Expanded Reach v1.1, Inventory Slots T4–10, Float-Safe Inventory Stacks T7–16, Chest Variance &amp; Booby Traps, Elemental Transmutation, Prospector's Beacon, Auto-Ladder, and Game Speed HUD.</p>
      <p><b>+ Standalone Pack 08 (<a href="https://www.nexusmods.com/coalllc/mods/36">Nexus #36</a>):</b> <b>Universal Language Pack (28 Languages)</b> — Live translation switcher, 400+ compositional item translations, automatic Unicode CJK/Cyrillic/Arabic/Hindi font fallbacks, and open community JSON overrides.</p>
    </td>
  </tr>
</table>

> For the complete mod-by-mod directory, keybindings, performance tuning tips, and troubleshooting, see the **[Full Coal LLC Mod Suite Wiki](docs/WIKI.md)**.

---

## 🛠️ Installation

1. Install **Godot ModLoader 7.0.1** for *Coal LLC* (v1.4.1.1).
2. Download **[Pack 01: Core Framework & Save Suite](https://www.nexusmods.com/coalllc/mods/28)** and any additional packs via **Vortex** (using Der-Floh's Coal LLC Support extension) or manually copy the `.zip` files into `<Coal LLC>\Coal LLC\mods\`.
3. Whenever updating mods with new script hooks, delete `<Coal LLC>\Coal LLC\mod-hooks.zip` while the game is closed so ModLoader cleanly regenerates the hook cache on next launch.

---

## 📐 Core Engine Modding Contracts

1. **Sky Code Contract:** `lvl_from_global_pos(pos)` must return `-2` whenever `pos.y <= 0`. Returning positive rock tiers at or above ground level fills the sky and spawn point with solid bedrock.
2. **Tile Damage Signature:** Process tile damage via `tilemap.damageTileCoords(coords: Vector2i, damage: float)`. Passing non-primitive objects into argument 2 triggers an unhandled conversion abort.
3. **InputMap Restrictions:** Only query registered vanilla actions (`useItem`, `rightMouseClick`, `toggle_use_item`). Querying unregistered strings logs errors every physics tick.
4. **Chunk Bounds Protection:** Guard `TileMapManager.chunks_created.has(chunk_id)` before indexing to prevent dictionary lookup exceptions on unloaded chunks.
5. **Ordnance & Tween Lifecycles:** Decouple falling projectiles into standalone entities so freeing a launcher never breaks pending tween callbacks.
6. **Hot-Path Performance Contract:** Never call `find_child(..., true, false)`, `load(...)`, or `ModLoaderLog.info(...)` inside `_process`, `_physics_process`, `destroy_tile`, `damage_tile_idx`, or `lvl_from_global_pos`. Guard map hooks with an instant `if Gvars.level != <ID>` early return, and use `float` (`IncreaseStackSizeFloat`) rather than 64-bit `int` for stack upgrades above `9e+18`.

---

## 📚 Documentation Index

- **[docs/WIKI.md](docs/WIKI.md)** — Complete 60+ mod reference, pack guides, controls, and performance optimization guide.
- **[docs/ACTIVE_SPRINT_BOARD.md](docs/ACTIVE_SPRINT_BOARD.md)** — Current sprint status and recent releases.
- **[docs/KNOWN_REGRESSIONS_AND_MISTAKES.md](docs/KNOWN_REGRESSIONS_AND_MISTAKES.md)** — Verified engine gotchas and regression safeguards.
- **[nexus_publish_map.json](nexus_publish_map.json)** & **[mod_catalog.json](mod_catalog.json)** — Canonical Nexus Mods pack mapping and in-game Mod Store catalog.
