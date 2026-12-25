# BUG-03: Henry the Hoover Interaction with Drone Workforce Mod
**Status:** Resolved (`gareth-henry_the_hoover_mod` v1.1.0 & `gareth-drone_workforce_mod` v1.1.0)
**Component:** `gareth-henry_the_hoover_mod` vs `gareth-drone_workforce_mod`

**Description:**
Verify complete isolation between Henry the Hoover (player vacuum tool) and Drone Workforce (automated NPC miners & collectors).

**Resolution:**
- Confirmed zero hook overlap: `gareth-henry_the_hoover_mod` hooks `res://scenes/equipment/vacuum_cleaner.gd` exclusively, while `gareth-drone_workforce_mod` hooks `res://scenes/AutoMiners/employee_miner_2.gd` and `res://scripts/LootCollectorUFO.gd`.
- Fixed a real path bug found during audit: `vacuum_cleaner.hooks.gd` previously referenced `helpers/henry_texture_factory.gd` instead of `scripts/henry_texture_factory.gd`. Now uses `preload(...)` on the verified path and caches all 5 Numatic tier textures (Henry, Hetty, Harry, George, Charles) in RAM.
