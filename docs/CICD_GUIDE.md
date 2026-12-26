# Coal LLC Mod Suite — Automated Testing & Azure DevOps CI/CD Guide

This repository includes a **3-Tier Automated Test Suite** and a **3-Stage Azure DevOps CI/CD Pipeline** (`azure-pipelines.yml`).

---

## Local 1-Command Test Runner

Run all enabled test tiers locally before pushing or releasing:

```powershell
# Run Tiers 1, 2, and 3 (Static Linter + Vortex Archive Integrity + Real Godot 4.4.1 Headless Smoke)
.\Run-AllTests.ps1

# Rebuild all 9 Vortex-safe AIOs first, then run Tiers 1–3
.\Run-AllTests.ps1 -RebuildFirst

# Fast CI-only check (skip launching Godot if Coal LLC is currently open)
.\Run-AllTests.ps1 -SkipGodotSmoke
```

---

## What Each Test Tier Verifies

| Tier | Script | What It Catches |
| :--- | :--- | :--- |
| **Tier 1** | `tests/Test-ModSuite.ps1` | Missing/invalid `manifest.json`, UTF-8 BOMs, self-referencing `class_name.new()` inside ModLoader zips, helper functions inside `*.hooks.gd`, Sky Code Contract (`pos.y <= 0 -> -2`), and full `Test-ModSuitePreFlight.ps1` checks. |
| **Tier 2** | `tests/Test-ModSuite.ps1` | Simulates Der-Floh's Vortex repacker (`0` stray entries outside `mods-unpacked/<pack_id>/`, `0` nested `.zip` archives) and validates every `res://mods-unpacked/...` reference inside every `.gd` file across all 9 packs. |
| **Tier 3** | `tests/Test-GodotBootSmoke.ps1` | Launches the real `Coal LLC.exe --headless --quit-after 240`, lets Godot 4.4.1 + ModLoader 7.0.1 compile and mount all mods, and fails if `godot.log` or `modloader.log` reports any `Compile Error`, `Parse Error`, `Failed to load script`, or `SCRIPT ERROR`. |

---

## Azure DevOps CI/CD (`devion-ltd/coal-llc`)

1. **Stage 1 (`CI_Validate_And_Build`)** runs on `windows-latest` on every push/PR:
   - Runs `Build-NexusFlatAIOs.ps1` + `tests/Test-ModSuite.ps1`
   - Publishes NUnit XML results to the **Azure DevOps Tests** tab
   - Publishes all 9 verified `.zip` archives + `Install-CoalLLC-2.0.bat` as `coal-llc-mods-release`
2. **Stage 2 (`Godot_Headless_Smoke_Test`, optional)** runs on a self-hosted Windows workstation agent (`CoalLLC-Workstation`) when pipeline variable `RunGodotSmokeTest = true`:
   - Runs `tests/Test-GodotBootSmoke.ps1` against your real Steam *Coal LLC* install and publishes NUnit smoke results.
3. **Stage 3 (`CD_Release_Bundle`)** runs on `main` / `v*` tags:
   - Generates `RELEASE_MANIFEST.json` (SHA-256 checksums & sizes) + `NEXUS_UPLOAD_CHECKLIST.md` and publishes the `nexus-release-bundle` artifact.
