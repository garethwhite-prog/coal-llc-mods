# BUG-04: Cannot Uninstall Mod via Mod Store
**Status:** Resolved (`gareth-mod_manager_mod` v2.1.0+)
**Component:** `gareth-mod_manager_mod` (`mod_store_client.gd` / `mod_store_view.gd`)

**Description:**
Removing an active mod zip while Coal LLC is running fails on Windows because Godot's resource loader holds a file lock on mounted `.zip` archives.

**Resolution:**
- Implemented `.pending_delete` staging processed on next boot before ModLoader mounts zips, and updated the Store UI button state to display **"Restart Required"** cleanly when an OS file lock is detected.
