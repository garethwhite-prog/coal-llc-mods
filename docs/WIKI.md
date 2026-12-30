# Coal LLC Modding Suite — Official Wiki

![Coal LLC Modding Suite](media/banner_coal_llc_suite.jpg)

Welcome to the official documentation and reference wiki for **Gareth's Coal LLC Modding Suite** (Godot 4.4.1 / Godot ModLoader 7.0.1 / Coal LLC v1.4.1.1).

---

## Table of Contents

1. [Quick Start & Installation](#1-quick-start--installation)
2. [Performance & FPS Optimization Guide](#2-performance--fps-optimization-guide)
3. [Pack 01: Core Framework & Save Suite](#pack-01--core-framework--save-suite-nexus-28)
4. [Pack 02: Beyond Onyx & Endgame Arsenal](#pack-02--beyond-onyx--endgame-arsenal-nexus-29)
5. [Pack 03: Heavy Ordnance, Tanks & Airstrikes](#pack-03--heavy-ordnance-tanks--airstrikes-nexus-30)
6. [Pack 04: Custom Classes & Professions](#pack-04--custom-classes--professions-nexus-31)
7. [Pack 05: Custom Maps, Biomes & Hazards](#pack-05--custom-maps-biomes--hazards-nexus-32)
8. [Pack 06: Workforce, Drones & Automation](#pack-06--workforce-drones--automation-nexus-33)
9. [Pack 07: Mining QoL, Logistics & Performance](#pack-07--mining-qol-logistics--performance-nexus-34)
10. [Bonus & Standalone Community Mods](#10-bonus--standalone-community-mods)
11. [Hotkeys & Controls Cheat Sheet](#11-hotkeys--controls-cheat-sheet)
12. [Troubleshooting & Verification](#12-troubleshooting--verification)

---

## 1. Quick Start & Installation

### Requirements
- **Coal LLC** v1.4.1.1 (Steam)
- **Godot ModLoader** v7.0.1
- **Pack 01 (`Core Framework & Save Suite`)** installed first as the base dependency

### Installing via Vortex (Recommended)
1. Install Der-Floh's *Coal LLC* Vortex support extension.
2. Download **[Pack 01: Core Framework & Save Suite](https://www.nexusmods.com/coalllc/mods/28)** and any additional packs (2–7).
3. Choose either the **All-In-One (AIO)** Main File or pick individual mod `.zip` archives under **Optional Files**.

### Updating Mods & Clearing the Hook Cache
Whenever a mod adds or edits `.hooks.gd` files, close *Coal LLC* completely and delete:
```text
<SteamLibrary>\steamapps\common\Coal LLC\Coal LLC\mod-hooks.zip
```
ModLoader will rebuild `mod-hooks.zip` cleanly on the next launch.

---

## 2. Performance & FPS Optimization Guide

If *Coal LLC* feels choppy while Task Manager reports low total CPU (~10%) and low GPU utilization, you are hitting **Godot 4's single main-thread bottleneck** (GDScript + SceneTree + 2D Physics capped at 60 FPS).

### What `gareth-hardware_booster_mod` v2.2.0 Fixes Automatically
| Bottleneck | Vanilla / Legacy Behaviour | Hardware Booster v2.2.0 Optimization |
| :--- | :--- | :--- |
| **Chunk Generation Stutter** | Loops through all 192 `GENERATIVE_TILES` per tile (~307k iterations per 40×40 chunk) on the main thread. | Pre-indexes tiles by stratum (~12× fewer iterations), evaluates `FastNoiseLite` across CPU cores via `WorkerThreadPool`, and on `>= 12 GB` RAM PCs **predictively pre-generates chunks into RAM** ahead of the player (with startup `.tres`/`.tscn` resource pinning & 30s `[PerfTelemetry]` diagnostics). |
| **Elemental Effect Node Storms** | Spawns a separate `Sprite2D` node for every wet, poisoned, or burning tile (10,000–30,000+ nodes). | Batches all wet/poison/fire tiles per chunk into a single `TileEffectOverlay` draw pass. |
| **Ore Drop Physics Lag** | Spawns 10–20 `RigidBody2D` drops per ore block, puts every drop in `"chunkloaders"` with `can_sleep = false`, and runs `mergeWithNeighbours()` 39/40 frames due to a vanilla modulo bug. | O(1) immediate drop merging into single stacked drops, removes ore from `"chunkloaders"`, enables `can_sleep = true`, and fixes the merge modulo to 1/45 frames. |
| **Mega-Bomb Freezes** | Radius 66–144 bombs loop over 13,000–65,000 tiles synchronously in 1 frame. | Queues blasts with `radius > 20` into a frame-budgeted shockwave processor (1,400 tiles/physics tick). |
| **Per-Frame Scans** | `load_chunks()`, `LootDrops._process()`, and `LootCollectorUFO` label formatting run every single frame; idle miners scan `search_range = 1000`. | Throttles chunk & loot freeze scans, caches `StateLabel` formatting, removes `print()` spam, and caps `MultiMiner.search_range` to 64 tiles. |

### Recommended Third-Party Config Settings
- **`der_floh-game_limits_mod`**: Keep `chunks_per_frame` at **`1`** (values like `4` multiply chunk generation hitches by 4×).
- **`der_floh-passive_drop_mod`**: Keep `chance_non_ore` at **`0.0`** (or `≤ 2%`). Setting non-ore rock to `100%` triggers hundreds of passive drops per second, saturating UI and game balance.

---

## Pack 01 — Core Framework & Save Suite (Nexus #28)

![Pack 01: Core Framework & Save Suite](media/pack_01_core_framework.jpg)

| Mod ID | Version | Description |
| :--- | :--- | :--- |
| `gareth-mod_manager_mod` | `v2.2.1` | In-game Mod Manager & Store with live search, accurate `ModManifest.authors` attribution, 9-category grouping, centered title plaque, physical staging downloads, shop search/sort/affordable filters, and camera zoom improvements. |
| `gareth-mod_settings_mod` | `v1.1.0` | Settings menu compatibility bridge for Gareth suite tabs. |
| `gareth-multisave_mod` | `v2.2.0` | 6 isolated career save slots with independent run configs and progression/badge restore. |
| `gareth-leaderboard_mod` | `v2.0.0` | All-time high scores and career records tracker accessible from the Main Menu & Settings. |

---

## Pack 02 — Beyond Onyx & Endgame Arsenal (Nexus #29)

![Pack 02: Beyond Onyx & Endgame Arsenal](media/pack_02_beyond_onyx.jpg)

| Mod ID | Version | Description |
| :--- | :--- | :--- |
| `gareth-beyond_onyx_mod` | `v1.0.0` | Extends all vanilla & custom Tier 15 Onyx weapons up to Tier 25 (*Obsidian* through *Omnium*) with scaled damage, capped AOE/rates, and colour-tinted icons. |
| `gareth-endgame_arsenal_mod` | `v1.0.0` | Unlocks vanilla Tiers 12–15 Magic Staffs and all 15 Caustic Poison Guns in the equipment shop. |
| `gareth-deep_layer_weapons_mod` | `v1.1.0` | Deep strata bonus endgame weapon drops (safe dynamic equipment lookup, zero missing-scene errors). |
| `gareth-bouncing_ball_mod` | `v1.3.0` | 15 tiers of ricocheting kinetic demolition spheres with blast shockwaves (buffered PNG loader + RAM texture cache). |
| `gareth-laser_beam_mod` | `v1.1.0` | Continuous high-energy collimated laser beam weapon. |
| `gareth-plasma_raygun_mod` | `v1.0.0` | Experimental plasma raygun module. |
| `gareth-water_spirit_mod` | `v2.0.0` | **Elemental Spirits Suite (45 Tiers):** 15 Water Spirits (Wet), 15 Fire Spirits (Burning), and 15 Poison Spirits (Caustic) with 64×64 HD-2D winged sprites — all 3 elements can orbit you simultaneously in a 120° triad! |
| `gareth-weapon_stacker_mod` | `v1.2.0` | Scales miniguns and water guns with stack count while capping bursts at 16 bullets / 0.06s (folding excess fire rate into damage to protect FPS). |
| `gareth-dual_multipliers_mod` | `v1.0.0` | Adds secondary passive scaling (`drill_speed`, `axe_speed`, `gun_rate`) for quadratic late-game progression. |
| `gareth-excavation_frenzy_mod` | `v1.2.0` | 5-hit mining combo buffing swing speed and unleashing shockwaves (zero log spam). |

---

## Pack 03 — Heavy Ordnance, Tanks & Airstrikes (Nexus #30)

![Pack 03: Heavy Ordnance, Tanks & Airstrikes](media/pack_03_heavy_ordnance.jpg)

| Mod ID | Version | Description |
| :--- | :--- | :--- |
| `gareth-tank_arsenal_mod` | `v1.1.0` | 45 tiered Incendiary, Caustic, and Depleted Uranium tanks with dynamic elemental passive scaling. |
| `gareth-elemental_airstrikes_mod` | `v1.0.0` | Consumable radios: Dragon Strike (Fire), Water Bomber (Wet), Agent Orange (Poison), and B-52 Carpet Bomber. |
| `gareth-heavy_turrets_mod` | `v2.0.0` | Deployable armored twin-barrel mining turret with 64×64 HD tripod base & tracking head, recoil kickback, laser sightline, glowing kinetic tracer beams, and muzzle/impact VFX (14-tile radius, scales with Pickaxe & Miner Damage). |
| `gareth-more_drills_mod` | `v1.1.0` | Drills Tiers 5–10 scaling from 100K up to 50B damage. |
| `gareth-more_mortars_mod` | `v1.1.0` | Mortar Guns Tiers 6–10 scaling from 7.5M up to 500B damage. |
| `gareth-grenade_mod` | `v1.1.0` | 15 tiers of bouncing timed-fuse grenades. |
| `gareth-more_nukes_mod` | `v1.1.0` | 15 tiers of Tactical Nukes (up to 66-tile radius). |
| `gareth-hydrogen_bomb_mod` | `v2.1.0` | 15 tiers of massive cavern excavation Hydrogen Bombs (up to 144-tile radius; frame-budgeted cleanly with Hardware Booster v2.0). |
| `gareth-neutron_bomb_mod` | `v2.1.0` | 15 tiers of compact, extreme-yield Neutron Bombs for shattering dense bedrock. |
| `gareth-heavy_bombs_mod` | `v1.0.0` | Heavy demolition bomb framework. |

---

## Pack 04 — Custom Classes & Professions (Nexus #31)

![Pack 04: Custom Classes & Professions](media/pack_04_custom_classes.jpg)

| Mod ID | Version | Description |
| :--- | :--- | :--- |
| `gareth-custom_classes_mod` | `v1.1.0` | Fallback 9-Class Suite registration (deferred so standalone 15-tier class mods always take priority without overwriting). |
| `gareth-knight_class_mod` | `v1.1.0` | Chivalric blade specialist with 15 sword tiers cleaving wide 180° arcs. |
| `gareth-jedi_class_mod` | `v1.2.0` | Energy saber wielder across 15 mineral tiers. |
| `gareth-martial_legends_mod` | `v1.0.0` | Extends Martial Artist with Tyson, Van Damme, and Chuck Norris signature equipment. |
| `gareth-chrono_industrialist_mod` | `v1.3.0` | Temporal harvester firing golden-cyan Chronometric Pulse Beams, center-anchored 12-tick Clockwork Stasis Fields every 6th strike, Temporal Echo aftershocks, and live `+1s CHRONO` shift-clock rewinds (15 tiers). |
| `gareth-debt_executioner_mod` | `v1.2.0` | High-risk corporate enforcer starting at `-\$50M` debt with 15 rotary minigun tiers. |
| `gareth-grav_dreadnought_mod` | `v1.2.0` | Heavy exo-suit fortress wielding 15 orbital cannon tiers. |
| `gareth-sinclairity_class_mod` | `v1.2.0` | Spectral optics miner firing continuous prismatic beams across 15 tiers. |
| `gareth-tectonic_fracker_mod` | `v1.3.0` | Acoustic fracture pulse miner shattering entire continuous ore seams (15 tiers). |
| `gareth-void_siphon_mod` | `v1.2.0` | Gravitational singularity core harvester pulling ore inward across 15 tiers. |

---

## Pack 05 — Custom Maps, Biomes & Hazards (Nexus #32)

![Pack 05: Custom Maps, Biomes & Hazards](media/pack_05_custom_maps.jpg)

![Pack 05 Bespoke HD-2D World Select Geological Cross-Sections](media/pack05_custom_worlds_hd_showcase.jpg)

| Mod ID | Version | Map ID | Description |
| :--- | :--- | :--- | :--- |
| `gareth-lost_expedition_mod` | `v1.2.0` | `101` | Subterranean cryo-abyss featuring buried shelters, unexploded ordnance (UXO), Cryo-Pod survivor rescues, and Nano Banana HD-2D World Select cross-section. |
| `gareth-tectonic_faultline_mod` | `v1.2.0` | `102` | Active seismic rift with vertical magma chasms, high-pressure magma siphons, elemental tick acceleration, and HD-2D World Select cross-section. |
| `gareth-living_canvas_mod` | `v1.1.0` | `103` | Image-to-strata mosaic quarry — import any PNG/photo directly into playable subterranean strata, with rainbow mosaic HD-2D World Select cross-section! |
| `gareth-abyssal_trench_mod` | `v1.2.0` | `104` | Underwater twilight sapphire & basalt trench featuring hydrothermal black-smoker vents and HD-2D World Select cross-section. |
| `gareth-diagonal_map_mod` | `v1.1.0` | `105` | 45-degree rotated diagonal ore strata with standalone compatibility and HD-2D World Select cross-section. |
| `gareth-minecraft_map_mod` | `v1.0.0` | `106` | **Voxel Overworld** — Minecraft-inspired blocky dirt, stone, deepslate, and magma strata with carved subterranean caves and HD-2D World Select cross-section. |
| `gareth-xp_bliss_map_mod` | `v1.0.0` | `107` | **Windows XP Bliss** — Iconic cerulean sky, puffy white cloud pockets, and sweeping emerald-green rolling hills sculpted into the quarry strata with HD-2D World Select cross-section. |
| `gareth-more_layer_shifts_mod` | `v1.1.0` | — | Extends Shift Rock Layers from 6 up to 12 for deeper stratum progression. |
| `gareth-seismic_hazards_mod` | `v1.2.0` | — | Seismic hazards framework (zero-overhead idle mode). |

---

## Pack 06 — Workforce, Drones & Automation (Nexus #33)

![Pack 06: Workforce, Drones & Automation](media/pack_06_workforce_drones.jpg)

| Mod ID | Version | Description |
| :--- | :--- | :--- |
| `gareth-more_employees_mod` | `v1.1.1` | Executive Miner tiers (Executive VP, Managing Director, Chief Mining Officer, Titan Miner). |
| `gareth-more_collectors_mod` | `v1.1.1` | Cosmic Collector tiers (Vortex, Quantum, Abyssal, Singularity Collectors). |
| `gareth-weapon_workers_mod` | `v1.6.0` | Monopoly-themed Title Deed × Pokemon Card Weapon Workers chart with Chain-Promotion Calculator, wingman spawn beside player, max-10-per-type Overcharge power stacking (`+15%/tier`, faster rate, glowing beams/auras), dynamic `pickaxe_strength` scaling, and buffered icons. |
| `gareth-employee_passives_mod` | `v1.1.0` | Adds Employee Miner Range, Miner Pickup Speed, and Collector Magnet Range passives (cached `LootDrops` + throttled magnet pull). |
| `gareth-drone_workforce_mod` | `v2.0.0` | Replaces walking miners with Nano Banana 256×256 HD laser quadcopter drones and UFOs with HD amber-gold cargo quadcopters (RAM-cached textures). |
| `gareth-collector_priority_mod` | `v2.0.0` | Settings → **Collector** fleet manager: Closest, Most Valuable, Quota (Coal First), Random / Mixed Workforce (different priorities per collector), Specific Mineral Target (15 ores/gems), and Auto-Assist & Complete Tabatha Quests. |
| `gareth-vacuum_depot_mod` | `v1.1.0` | Collectors deposit directly into the vacuum nozzle when it is closer than the surface stockpile (cached nozzle reference). |
| `gareth-buyable_vacuums_mod` | `v1.0.0` | Makes Vacuum upgrades directly purchasable in the Bonus Shop up to Level 8 (600 tiles). |
| `gareth-more_vacuum_quests_mod` | `v1.1.0` | Extends Tabatha's NPC questline through Uranium, Moonstone, Onyx, and Abyssal vacuums. |

---

## Coal LLC 2.0 — Next-Gen Sequel Edition (Nexus #37, v3.0.0)

![Coal LLC 2.0](media/coal_llc_2_0.jpg)

| Mod ID | Version | Description |
| :--- | :--- | :--- |
| `gareth-industrial_automation_mod` | `v1.0.0` | **Subterranean Industrial Automation**: Permanently redeployable **Mag-Lev Conveyor Belts** (+65% sprint boost & rapid ore propulsion), **Subterranean Blast Furnaces** (2.25× refined cash smelting + 100% automatic Coal Quota credit), **Seismic Thumper Rigs** (automated 4.5-tile rock crushers), and **Quantum Deposit Pylons** (deep-mine teleportation + 35% Purity Bonus). |
| `gareth-roguelite_directives_mod` | `v1.0.0` | **Roguelite Boardroom Directives & Flash Contracts**: 3-card **Boardroom Corporate Relic Drafts** (12 build-defining synergies including *Molten Overclock*, *Venture Capital Compound Interest*, *Singularity Gravity Harness*, *Geological Resonance*, *Chrono-Shift Charter*, and *Executive Golden Parachute*) plus live mid-shift **HQ Flash Contracts** awarding cash bounties & Passive Upgrade Scrolls. |
| `gareth-visual_overhaul_mod` | `v4.0.0` | **Complete Living World, RPG Tier-Rarity Arsenal & All-HD Graphics Remaster**: Dynamic Day → Sunset → Starlit Dusk sky & evening surface lanterns, 5 Subterranean Depth Biomes with discovery banners, RPG Tier-Rarity glowing shop cards, all 30 Forged-Gold Weapon Class Emblems (21 vanilla + 9 custom), 7 Hand-Painted Nano Banana World Select Previews, 16 HD Faceted Gems/Ores, GPU xBR HD-2D Icon Shader, Forged-Obsidian & Gold UI Theme, Horizon-Locked Sky, HD Cottage/Depot/Caravan/Doghouse/Mushroom/Alpine Trees/Stopwatch, and Vulkan Forward+ HDR Bloom/Lighting/Shockwaves (**Settings → Graphics**). |
| `gareth-hardware_booster_mod` | `v3.0.0` | **Real Godot 4 High-RAM 144 FPS Engine + `F3` Telemetry Overlay** (`WorkerThreadPool` chunk gen, 32 GB High-RAM predictive chunk cache & resource pinning, adaptive frame-time governor, empty-chunk skip, pooled bullets & minigun anti-jam watchdog, batched overlays, O(1) loot merging, mega-bombs, and toggleable `F3` Live Engine Telemetry HUD). |
| `gareth-controller_support_mod` | `v1.0.0` | **Full Twin-Stick Controller & Steam Deck Support**: Fixes vanilla's world-vs-screen cursor teleport bug, adds Twin-Stick Radial Mining with Smart Block & Ore Aim-Assist, smooth accelerated menu virtual cursor, Xbox/PS/Steam Deck prompts, and live **Settings → Controller** tuning. |

---

## Universal Language Pack — 28 World Languages (Nexus #36)

| Mod ID | Version | Description |
| :--- | :--- | :--- |
| `gareth-multi_language_mod` | `v1.0.0` | **100% Standalone 28-Language Pack**: Live switcher (**Settings → Language**), 28 built-in languages (DE, FR, ES, PT, IT, NL, PL, RU, UK, TR, CS, SV, DA, NO, FI, HU, RO, EL, JA, KO, ZH-CN, ZH-TW, VI, ID, TH, AR, HI, EN), compositional 400+ item translator, automatic Unicode OS font fallbacks, and open `user://coal_llc_translations/` JSON overrides. |

---

## Pack 07 — Mining QoL & Logistics (Nexus #34, v2.8.0)

![Pack 07: Mining QoL & Logistics](media/pack_07_qol_performance.jpg)

| Mod ID | Version | Description |
| :--- | :--- | :--- |
| `gareth-scrap_and_delivery_mod` | `v1.1.0` | **Daytime Scrap & Amazon Same-Day Delivery** (`B` hotkey + docked HUD button): 10-second mid-shift parachute supply drops (bombs, drills, ladders, lanterns, pickaxes) and 50% daytime ore scrap recycling from the backpack. |
| `gareth-emergency_deposit_mod` | `v1.2.0` | Emergency ore teleport beacon (`F6` / `G`): banks 25% of carried ore straight to stockpile from anywhere (HUD cleanly hidden outside mines). |
| `gareth-infini_platform_mod` | `v1.0.0` | Builds a continuous horizontal bridge across open gaps up to solid walls (max 200 blocks). |
| `gareth-reach_expansion_mod` | `v1.1.0` | Rare Bonus Shop perk (`$15,000`) expanding stockpile and NPC interaction reach by +1 tile (+24px) with O(1) cached player lookup. |
| `gareth-more_inventory_slots_mod` | `v1.1.0` | Inventory slot expansions Tiers 4–10 (+20 to +250 slots) with scrollable inventory window. |
| `gareth-more_inventory_stacks_mod` | `v1.2.0` | Stack size upgrades Tiers 7–16 using `IncreaseStackSizeFloat` (fixes 64-bit integer overflow past `9e+18` and auto-repairs negative stacks on save load!). |
| `gareth-chest_variance_mod` | `v1.1.0` | Dynamic ±2 chest tier variance, custom weapon scroll seeding, and 3% booby-trap explosions. |
| `gareth-elemental_transmutation_mod` | `v1.3.0` | Destroying burned/poisoned tiles transmutes them into bonus cash payouts and localized thermal bursts (recursion-safe, single payout). |
| `gareth-prospectors_beacon_mod` | `v1.3.0` | Periodic acoustic pulses near the player chipping surrounding strata (zero log spam). |
| `gareth-game_speed_mod` | `v1.0.0` | In-game simulation speed HUD (`0.5x`–`2.0x`, `[` / `]`) plus emergency shift finisher (`F8`). |
| `gareth-auto_ladder_mod` | `v1.0.0` | Center-column auto-ladder helper. |

---

## 10. Bonus & Standalone Community Mods

- **`gareth-henry_the_hoover_mod`** (`v2.0.0`) — Nano Banana 256×256 HD Numatic Henry/Hetty/Harry/George/Charles 5-tier vacuum cleaner reskin (RAM-cached hue-shifted tiers + 1.0s audio rate limit).
- **`gareth-donkey_kong_mod`** (`v1.0.0`) — Surface gorilla hazard tossing rolling stun barrels down shafts.
- **`gareth-teletubbies_mod`** (`v1.1.0`) — Noo-Noo vacuum reskin, Baby Sun timer, and colourful workforce reskins (cached per-entity tinting).
- **`gareth-thomas_tank_engine_mod`** (`v1.0.0`) — Playable mine-floor shuttle railway overhaul.
- **`nanobotz-autopassivechooser`** (`v1.1.0`) — Auto-opens chests and chooses passives based on your priority list (optimized with single coalesced floating toast and zero disk log spam).

---

## 11. Hotkeys & Controls Cheat Sheet

| Key | Action | Mod |
| :--- | :--- | :--- |
| `[` / `]` | Decrease / Increase game speed (`0.5x`–`2.0x`) | `gareth-game_speed_mod` |
| `F8` | Finish current day shift immediately | `gareth-game_speed_mod` |
| `F6` or `G` | Emergency Deposit (teleports 25% of carried ore to stockpile) | `gareth-emergency_deposit_mod` |
| `B` | Open Amazon Emergency Supply Drop catalog | `gareth-scrap_and_delivery_mod` |
| `Home` / `0` / `+` / `-` | Recenter camera on miner / Reset zoom / Zoom in & out | `gareth-mod_manager_mod` |

---

## 12. Troubleshooting & Verification

- **Game doesn't load new hooks after updating**: Close *Coal LLC*, delete `Coal LLC\mod-hooks.zip`, and relaunch.
- **Negative item counts in an older save**: Update to `gareth-more_inventory_stacks_mod` v1.2.0 — loading the save automatically repairs negative `maxStack` and negative slot counts.
- **Developer Pre-Flight Check**: Run `.\Test-ModSuitePreFlight.ps1` from the repository root to verify UTF-8 without BOM, indentation, format specifiers, preload paths, and strict GDScript 4 typing across all unpacked mods.
