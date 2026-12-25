# BUG-01: Quadcopter / Drone Overrides Failing to Render
**Status:** Resolved (`gareth-drone_workforce_mod` v1.1.0)
**Component:** `gareth-drone_workforce_mod`

**Description:**
Active miners needed to visually transform into quadcopters during shifts without breaking `AnimationPlayer` tracks, and per-spawn procedural texture generation was leaking GPU `Texture` RIDs on exit (`godot.log`: `96 RIDs of type "Texture" were leaked`).

**Resolution:**
- Verified vanilla scene trees in `_dump/`: `employee_miner_2.tscn` uses a `Sprites` container animated by `AnimationPlayer`, and `LootCollectorUFO.tscn` uses a `Models` container.
- Updated `employee_miner_2.hooks.gd` to hide `Sprites.visible = false` (instead of `queue_free()`, which invalidated animation tracks) and render `MinerDroneSprite` at `z_index = 2`.
- Cached `_miner_tex_cache` and `_cargo_tex_cache` as `static var`s in `DroneTextureFactory` so all miners and cargo drones share 2 GPU textures total (eliminating the exit RID leak).
