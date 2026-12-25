# BUG-05: Mod Manager Displays 'By Community' for Official Mods
**Status:** Resolved (`gareth-mod_manager_mod` v2.2.0)
**Component:** `gareth-mod_manager_mod` (`scripts/mod_registry.gd`)

**Description:**
Official Gareth White mods displayed `"by Community"` in the in-game Mod Manager even though their `manifest.json` files specified `"authors": ["Gareth White"]`.

**Root Cause & Resolution:**
- Godot ModLoader 7.0.1 parses `manifest.json` into a `ModManifest` Resource where `authors` is exposed directly as `m.authors` (`PackedStringArray`), NOT `m.extra.godot.authors`.
- Updated `ModRegistry._dict_from_manifest()` to read `m.authors` first, fall back to `m.extra.godot.authors` for raw JSON dicts, and fall back to namespace (`gareth` → `"Gareth White"`, `der_floh` → `"Der-Floh"`, `nanobotz` → `"NanobotZ"`).
- Also updated `_determine_category()` so all 60+ suite mods (including `visual_overhaul_mod`, `drone_workforce_mod`, `reach_expansion_mod`, and all 9 custom classes) sort into their proper categories.
