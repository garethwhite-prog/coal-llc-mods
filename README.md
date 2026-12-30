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

**[Coal LLC 2.0 — Next-Gen Sequel Edition (Nexus #37)](https://www.nexusmods.com/coalllc/mods/37)** is a **100% standalone** 5-mod sequel overhaul with **zero dependencies** and **zero file conflicts** with any other pack:

- **Industrial Automation: Conveyors, Blast Furnaces, Thumpers & Pylons (`gareth-industrial_automation_mod` v1.0.0)**: Permanently redeployable **Mag-Lev Conveyor Belts** (+65% miner speed & rapid ore transport), **Subterranean Blast Furnaces** (2.25× refined cash smelting + 100% automatic Coal Quota credit!), **Seismic Thumper Rigs** (automated 4.5-tile rock crushers scaling with Pickaxe & Day tier), and **Quantum Deposit Pylons** (deep-mine teleportation to Stockpile + 35% Purity Bonus).
- **Roguelite Boardroom Directives & Live Flash Contracts (`gareth-roguelite_directives_mod` v1.0.0)**: 3-Card **Boardroom Corporate Relic Drafts** (12 build-defining synergies including *Molten Overclock*, *Venture Capital Compound Interest*, *Singularity Gravity Harness*, *Geological Resonance*, *Chrono-Shift Charter*, and *Executive Golden Parachute*) plus live mid-shift **HQ Flash Contracts** awarding scaled cash bounties & Passive Upgrade Scrolls!
- **Complete Living World, Geode Gem TileSet, RPG Tier-Rarity Arsenal & All-HD Graphics Remaster (`gareth-visual_overhaul_mod` v4.1.0)**:
  - **64×64 Sculpted Geode Gem & Layer-Border TileSet Remaster** across all 12 subterranean strata, normalized `16×16` HD world ore pickups, and compact `38%`-opacity translucent stockpile deposit wisps.
  - **Dynamic Day → Golden-Hour → Starlit Dusk Shift Cycle** (auto-kindling warm surface lanterns at sunset), **5 Subterranean Depth Biomes** with discovery banners, **RPG Tier-Rarity Glowing Shop Cards**, and tactile explosion micro-trauma.
  - **All 30 Forged-Gold Weapon Class Emblems** (21 vanilla + all 9 custom classes), **All 12 Hand-Painted Nano Banana HD-2D World Select Previews** (7 vanilla + all 5 Pack 05 custom maps!), **16 HD Faceted Gems & Metallic Ores**, **Real-Time GPU xBR HD-2D Icon Upscaler Shader**, Forged-Obsidian & Gold UI Theme, and Nano Banana HD Main Menu, Horizon-Locked Sky, Cottage, Depot, Research Caravan, Doghouse, Mushroom Cottage, Alpine Pines & Brass HUD Stopwatch (**Settings → Graphics**).
- **32 GB High-RAM 144 FPS Engine & `F3` Telemetry Overlay (`gareth-hardware_booster_mod` v3.0.0)**: Verified **115–144 FPS** late-game via 32 GB High-RAM predictive chunk cache, `WorkerThreadPool` chunk gen, adaptive frame-time governor, pooled bullets & minigun anti-jam fix, batched overlays, O(1) loot merging, mega-bombs, and a toggleable **`F3` Live Engine Telemetry HUD**.
- **Full Twin-Stick Controller & Steam Deck Support (`gareth-controller_support_mod` v1.0.0)**: Twin-Stick Radial Mining with Smart Block & Ore Aim-Assist, smooth viewport menu cursor, and Xbox/PS/Steam Deck prompts (**Settings → Controller**).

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
      <h3><a href="https://www.nexusmods.com/coalllc/mods/29">Pack 02 — Beyond Onyx &amp; Endgame Arsenal (v1.4.0)</a></h3>
      <p><b>10 mods:</b> Extends Onyx weapons from Tier 15 to Tier 25 (Obsidian → Omnium), Endgame Staffs &amp; Poison Guns, Bouncing Balls, Laser Beam, <b>Elemental Spirits v2.0 (45 tiers: Water, Fire &amp; Poison simultaneous orbitals!)</b>, Dual Multipliers, Excavation Frenzy, and FPS-Safe Weapon Stacker.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="https://www.nexusmods.com/coalllc/mods/30">
        <img src="docs/media/pack_03_heavy_ordnance.jpg" alt="Pack 03: Heavy Ordnance, Tanks & Airstrikes" />
      </a>
      <h3><a href="https://www.nexusmods.com/coalllc/mods/30">Pack 03 — Heavy Ordnance, Tanks &amp; Airstrikes (v1.4.0)</a></h3>
      <p><b>10 mods:</b> 45-Tank Incendiary/Caustic/Uranium Arsenal, Elemental Airstrike Triad + B-52 Carpet Bomber, <b>Heavy Automated Turrets v2.0 (HD Armored Tripod, Rotating Twin-Barrel Cannon, Laser Sight &amp; Tracer VFX!)</b>, Drills T5–10, Mortars T6–10, Bouncing Grenades, Tactical Nukes, Hydrogen &amp; Neutron Bombs.</p>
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
      <h3><a href="https://www.nexusmods.com/coalllc/mods/32">Pack 05 — Custom Maps, Biomes &amp; Hazards (v1.5.0)</a></h3>
      <p><b>9 mods:</b> 7 bespoke maps with hand-painted Nano Banana HD-2D World Select geological cross-sections — <i>Lost Expedition</i> (101), <i>Tectonic Faultline</i> (102), <i>The Living Canvas</i> (103), <i>The Abyssal Trench</i> (104), <i>Diagonal Seams</i> (105), <i>Voxel Overworld</i> (106, Minecraft-style blocky strata &amp; caves), and <i>Windows XP Bliss</i> (107, iconic blue sky, cumulus clouds &amp; rolling green hills) — plus Rock Layer Shifts 6–12 and Seismic Hazards.</p>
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
      <h3><a href="https://www.nexusmods.com/coalllc/mods/34">Pack 07 — Mining QoL &amp; Logistics (v2.8.0)</a></h3>
      <p><b>11 mods:</b> Streamlined pure QoL &amp; Logistics pack (zero conflict with Coal LLC 2.0): Daytime Scrap &amp; Amazon Same-Day Delivery v1.1 (Hotkey B, 10s parachute drops &amp; 50% ore scrap), Emergency Ore Deposit v1.2 (F6/G), InfiniPlatform, Expanded Reach v1.1, Inventory Slots T4–10, Float-Safe Inventory Stacks T7–16, Chest Variance &amp; Booby Traps, Elemental Transmutation, Prospector's Beacon, Auto-Ladder, and Game Speed HUD.</p>
      <p><b>+ Standalone Flagships:</b> <a href="https://www.nexusmods.com/coalllc/mods/37"><b>Coal LLC 2.0 (Nexus #37)</b></a> (All HD Icons/Worlds/UI, 144 FPS High-RAM Engine &amp; Controller Support) &amp; <a href="https://www.nexusmods.com/coalllc/mods/36"><b>Universal Language Pack (Nexus #36)</b></a> (28 World Languages).</p>
    </td>
  </tr>
</table>

> For the complete mod-by-mod directory, keybindings, performance tuning tips, and troubleshooting, see the **[Full Coal LLC Mod Suite Wiki](docs/WIKI.md)**.

---

## 🛠️ Installation

### Option A — 1-Click Windows Auto-Installer (No Vortex Required!)
Open **PowerShell** and paste this single line (or double-click [`Install-CoalLLC-2.0.bat`](Install-CoalLLC-2.0.bat)):
```powershell
irm https://raw.githubusercontent.com/garethwhite-prog/coal-llc-mods/main/Install-CoalLLC-2.0.ps1 | iex
```
It automatically locates your Steam *Coal LLC* library, lets you choose **Coal LLC 2.0 Essential** or the **Complete 9-Pack Suite (69 mods)**, verifies every `.zip`, and clears stale hook caches!

### Option B — Vortex / Manual Install
1. Install **Godot ModLoader 7.0.1** for *Coal LLC* (v1.4.1.1).
2. Download **[Coal LLC 2.0 (#37)](https://www.nexusmods.com/coalllc/mods/37)** and any additional packs via **Vortex** (using Der-Floh's Coal LLC Support extension) or manually copy the flat `.zip` files into `<Coal LLC>\Coal LLC\mods\` (do **not** extract).
3. All flat AIO packs include our embedded **`SafeModHookPacker`**, which automatically generates a crash-proof `mod-hooks.zip` on your first launch — **simply close and relaunch *Coal LLC* once** after installing or updating so all new hooks and Main Menu buttons activate!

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
