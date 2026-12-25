# US-02: Reach Expansion Bonus Shop Integration
**Status:** Completed (`gareth-reach_expansion_mod` v1.1.0)
**Mod:** `gareth-reach_expansion_mod`

**Description:**
As a player, I want to purchase the Reach Expansion perk in the Bonus Shop so I can interact with stockpiles, ores, and NPCs from further away.

**Acceptance Criteria:**
- [x] Tune interaction distance to +1 tile (+24px) for stockpile deposit and NPC dialogues (using O(1) cached `Game.current_node.get_node_or_null("Player")` instead of per-frame `find_child`).
- [x] Register `"Reach Expansion (+1 Tile)"` as a rare, non-scaling Bonus Shop perk (`$15,000`, `buy_reach_expansion.gd` implementing `BuyEffect.buy_effect`).
- [x] Read `Gvars.passives.get_meta("player_reach_bonus", 0.0)` consistently across `Stockpile.hooks.gd` and `quest_scene_manager.hooks.gd`.
