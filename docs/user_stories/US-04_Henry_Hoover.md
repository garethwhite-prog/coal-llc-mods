# US-04: Henry the Hoover Visuals & Audio Rate Limit
**Status:** Completed (`gareth-henry_the_hoover_mod` v1.1.0)
**Mod:** `gareth-henry_the_hoover_mod`

**Description:**
As a player, I want the vacuum cleaner to look like an authentic Numatic Henry 200 and not spam audio when gobbling ore.

**Acceptance Criteria:**
- [x] Replace procedural face with Numatic pixel art across all 5 tiers (Henry Red, Hetty Pink, Harry Blue, George Green, Charles Yellow) cached in RAM (`HenryTextureFactory._tier_tex_cache`).
- [x] Fixed hook script path (`scripts/henry_texture_factory.gd`) so visuals load reliably without errors.
- [x] Add a 1.0s cooldown rate-limit to the gobble audio on item pickup.
