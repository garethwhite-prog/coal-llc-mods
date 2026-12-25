<div align="center">

![Coal LLC Modding Suite](docs/media/banner_coal_llc_suite.jpg)

# Coal LLC Modding Suite

**A 60+ mod ecosystem of performance engineering, custom subterranean biomes, playable classes, heavy ordnance, autonomous workforces, and quality-of-life overhauls for [Coal LLC](https://store.steampowered.com/app/3361510/Coal_LLC/).**

[![Godot 4.4.1](https://img.shields.io/badge/Godot-4.4.1-478CBF?style=for-the-badge&logo=godotengine&logoColor=white)](https://godotengine.org/)
[![ModLoader 7.0.1](https://img.shields.io/badge/ModLoader-7.0.1-F59E0B?style=for-the-badge)](https://github.com/GodotModding/godot-mod-loader)
[![Nexus Mods Suite](https://img.shields.io/badge/Nexus_Mods-9_Official_Packs-DA8E35?style=for-the-badge)](https://www.nexusmods.com/games/coalllc/mods)
[![Wiki & Guide](https://img.shields.io/badge/Docs-Full_Mod_Wiki-10B981?style=for-the-badge)](docs/WIKI.md)
[![Buy Me a Coffee](https://img.shields.io/badge/Support_Devion_Ltd-Buy_Me_a_Coffee-FFDD00?style=for-the-badge&logo=buy-me-a-coffee&logoColor=black)](https://buymeacoffee.com/devionltd)

[Browse the Full Wiki](docs/WIKI.md) • [Coal LLC 2.0 (#37)](#-coal-llc-20--hd-remaster-144-fps-engine--controller-nexus-37) • [9 Official Nexus Packs](#-the-official-nexus-mod-packs) • [Install Guide](#-installation) • [Modding Contracts](#-core-engine-modding-contracts)

</div>

---

## 🔥 Coal LLC 2.0 — HD Remaster, 144 FPS Engine & Controller (Nexus #37)

[![Coal LLC 2.0](docs/media/coal_llc_2_0.jpg)](https://www.nexusmods.com/coalllc/mods/37)

**[Coal LLC 2.0 (Nexus #37)](https://www.nexusmods.com/coalllc/mods/37)** is a **100% standalone** next-generation remaster, performance engine, and twin-stick controller edition with **zero dependencies** and **zero file conflicts** with any other pack:

- **Complete HD Graphics, All Icons & Worlds Remaster (`gareth-visual_overhaul_mod` v3.0.0)**:
  - **21 HD 256×256 Weapon Class / Profession Emblems**, **16 HD 128×128 Faceted Gems, Metallic Ores & Cash**, and **7 HD 640×360 Painted Coal LLC 2.0 World Preview Banners** matching the remastered twilight alpine surface & glowing subterranean strata.
  - **Real-Time GPU xBR HD-2D Icon Upscaler Shader**: Sub-pixel diagonal corner smoothing, 3D metallic/crystal bevel lighting, rim gleam, and drop shadows applied automatically to EVERY remaining weapon, bonus, employee, trophy, and modded icon!
  - **Forged-Obsidian & Burnished-Gold Global HD UI Theme** replacing all flat cream/yellow panels, buttons, tabs, shops, Org Chart, and HUD boxes.
  - **Nano Banana HD Art & Vulkan Forward+ GPU FX**: HD Main Menu, Forged-Iron Logo, Seamless Alpine Sky Panorama, HD Explorer Backpack, HD Miner's Cottage, HD Coal Depot, GPU TileMap 3D rock relief & crystalline ore shimmer, HDR Bloom & ACES tonemapping, volumetric headlamp cone, hardware `PointLight2D`, GPU Compute particles, blast shockwaves, and high-refresh FPS unlock (**Settings → Graphics**).
- **Hardware Multi-Thread & 32 GB High-RAM Engine (`gareth-hardware_booster_mod` v2.2.0)**: Verified **115–144 FPS** late-game via 32 GB High-RAM predictive chunk caching (`86%+` hit rate) & resource pinning, multi-core `WorkerThreadPool` chunk generation, empty-chunk skip, pooled bullets & minigun anti-jam watchdog, 3 Hz QuestPoint polling, batched elemental overlays, O(1) loot merging, and frame-budgeted mega-bombs.
- **Full Twin-Stick Controller & Steam Deck Support (`gareth-controller_support_mod` v1.0.0)**: Fixes vanilla's broken cursor warping bug, adds Twin-Stick Radial Mining with Smart Block & Ore Aim-Assist, smooth viewport menu cursor, and Xbox/PS/Steam Deck prompts (**Settings → Controller**).

---

## 📦 The Official Nexus Mod Packs

All 60+ mods are organized into **9 modular Nexus Mods packs** (available as Vortex-ready All-In-One zips with zero cross-pack file overlap). **Coal LLC 2.0 (#37)**, **Universal Language Pack (#36)**, and **Pack 04 v1.4.0 (#31)** all work 100% standalone!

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
      <h3><a href="https://www.nexusmods.com/coalllc/mods/31">Pack 04 — Custom Classes &amp; Professions (v1.4.0)</a></h3>
      <p><b>10 mods (100% Standalone!):</b> Knight, full 15-tier Jedi, Bouncing Demolitionist, Rainbow Sinclairity, Void Siphon, Debt Executioner, Chrono-Industrialist, Gravitational Dreadnought, Tectonic Fracker, and Martial Legends — now with self-contained passive &amp; save/load hooks (fixes standalone pause/movement bug) and zip-safe textures.</p>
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
      <h3><a href="https://www.nexusmods.com/coalllc/mods/34">Pack 07 — Mining QoL &amp; Logistics (v2.7.0)</a></h3>
      <p><b>10 mods:</b> Streamlined pure QoL &amp; Logistics pack (zero conflict with Coal LLC 2.0): Emergency Ore Deposit v1.2 (F6/G), InfiniPlatform, Expanded Reach v1.1, Inventory Slots T4–10, Float-Safe Inventory Stacks T7–16, Chest Variance &amp; Booby Traps, Elemental Transmutation, Prospector's Beacon, Auto-Ladder, and Game Speed HUD.</p>
      <p><b>+ Standalone Flagships:</b> <a href="https://www.nexusmods.com/coalllc/mods/37"><b>Coal LLC 2.0 (Nexus #37)</b></a> (All HD Icons/Worlds/UI, 144 FPS High-RAM Engine &amp; Controller Support) &amp; <a href="https://www.nexusmods.com/coalllc/mods/36"><b>Universal Language Pack (Nexus #36)</b></a> (28 World Languages).</p>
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
