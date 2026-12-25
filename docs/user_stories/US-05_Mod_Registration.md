# US-05: Mod Store Registration & Passive Routing
**Status:** Completed (`gareth-mod_manager_mod` v2.2.0 + `mod_catalog.json`)
**Mod:** `gareth-mod_manager_mod`

**Description:**
As a player, I want all newly developed mods (Quadcopters, Henry Hoover, Thomas the Tank, Reach Expansion, GPU Visual Overhaul) to appear cleanly in the Mod Manager and Mod Store with accurate author attribution and categories, and Bouncing Ball upgrades configurable in the Passive Order menu.

**Acceptance Criteria:**
- [x] Dynamically enumerate all installed mods from `ModLoaderStore.mod_data` with proper `m.authors` extraction (`BUG-05` fixed) and complete category mapping (`mod_registry.gd` v2.2.0).
- [x] Register all suite mods (including `gareth-visual_overhaul_mod`, `gareth-drone_workforce_mod`, `gareth-thomas_tank_engine_mod`, `gareth-reach_expansion_mod`) in `mod_catalog.json`.
- [x] Inject `ball_blast_damage`, `ball_blast_radius`, and `ball_fire_rate` into the Passive Order UI (`BUG-02` fixed).
