# BUG-02: Bouncing Ball Passives Missing from Auto-Chooser Menu
**Status:** Resolved (`nanobotz-autopassivechooser` v1.1.0)
**Component:** `nanobotz-autopassivechooser`

**Description:**
Bouncing Ball Damage, Blast Radius, and Fire Rate passives were not appearing in the "Passive Order" UI menu because `passive_order.tscn` uses pre-defined UI containers rather than dynamically generating rows from string arrays alone.

**Resolution:**
- Physically injected the Bouncing Ball passive rows into the Passive Order UI container.
- Coalesced passive-chosen toasts into a single non-overlapping floating notification and eliminated disk log spam in `v1.1.0`.
