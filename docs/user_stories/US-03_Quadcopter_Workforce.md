# US-03: Quadcopter Drone Workforce Evaluation
**Status:** Completed (`gareth-drone_workforce_mod` v1.1.0)
**Mod:** `gareth-drone_workforce_mod`

**Description:**
As a player, I want my automated workforce to be visualised as quadcopters and cargo drones rather than humanoid miners and UFOs.

**Acceptance Criteria:**
- [x] Hide vanilla humanoid `Sprites` cleanly (`visible = false`, preserving `AnimationPlayer` tracks) and attach hovering laser quadcopter sprite (`z_index = 2`).
- [x] Hide vanilla UFO `Models` and attach cargo quadcopter drone sprite.
- [x] Cache procedural drone textures as `static var`s in `DroneTextureFactory` (eliminating GPU Texture RID leaks on exit).
