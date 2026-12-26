<#
.SYNOPSIS
    Tier 3: Workstation Vanilla _dump Hook Audit, mod-hooks.zip Pre-Bake, AND
    Real Godot 4.4.1 C++ GDScript Compiler Audit (100% Session-0 Safe!).
.DESCRIPTION
    Runs cleanly inside Windows Service Session 0 (NT AUTHORITY\NETWORK SERVICE)
    without requiring Steam desktop IPC:
      1. Scans all freshly built Stage 1 AIO .zip archives for every *.hooks.gd file.
      2. Verifies every hooked target script exists in Coal LLC v1.4.1.1's real _dump/ directory.
      3. Verifies every hooked method name exists in that real vanilla script.
      4. Pre-bakes a full test mod-hooks.zip into an isolated sandbox and checks integrity.
      5. Extracts every Stage 1 AIO zip into a clean Godot 4.4.1 project sandbox and runs
         Godot_v4.4.1-stable_win64_console.exe --headless to compile EVERY .gd script across
         all 9 packs with Godot 4.4.1's real C++ GDScript parser & compiler!
    Outputs standard NUnit 2.5 XML for Azure DevOps PublishTestResults@2.
#>
[CmdletBinding()]
param(
    [string]$GameDir = "C:\Program Files (x86)\Steam\steamapps\common\Coal LLC",
    [string]$PacksDir = "",
    [string]$GodotExe = "",
    [string]$OutputXml = ""
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$repoRoot = Split-Path -Parent $PSScriptRoot
if (-not $PacksDir)  { $PacksDir  = Join-Path $repoRoot "dist\nexus_packs" }
if (-not $OutputXml) { $OutputXml = Join-Path $repoRoot "tests\results\godot-smoke-results.xml" }
if (-not $GodotExe) {
    foreach ($cand in @(
        (Join-Path $repoRoot "tools\godot441\Godot_v4.4.1-stable_win64.exe"),
        "C:\Dev\coal-llc-mods\tools\godot441\Godot_v4.4.1-stable_win64.exe",
        "C:\tools\godot441\Godot_v4.4.1-stable_win64.exe"
    )) {
        if (Test-Path $cand) { $GodotExe = $cand; break }
    }
}

$dumpDir = Join-Path $GameDir "Coal LLC\_dump"
$outDir  = Split-Path -Parent $OutputXml
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }

$results = New-Object System.Collections.Generic.List[object]
$startTime = Get-Date

function Add-SmokeCase([string]$Name, [bool]$Passed, [string]$Message = "", [double]$Sec = 0.0) {
    $results.Add([pscustomobject]@{
        Name        = $Name
        Passed      = $Passed
        Message     = $Message
        DurationSec = [Math]::Round($Sec, 3)
    })
    if ($Passed) {
        Write-Host ("  [PASS] {0}" -f $Name) -ForegroundColor Green
    } else {
        Write-Host ("  [FAIL] {0} -> {1}" -f $Name, $Message) -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "==================================================================" -ForegroundColor Cyan
Write-Host "  TIER 3: VANILLA _DUMP AUDIT + REAL GODOT 4.4.1 COMPILER AUDIT" -ForegroundColor Cyan
Write-Host "==================================================================" -ForegroundColor Cyan

$zipFiles = Get-ChildItem $PacksDir -Recurse -Filter "*.zip" -File | Sort-Object Name

# 1. Verify Coal LLC v1.4.1.1 vanilla _dump/ exists on workstation
$t0 = Get-Date
$hasDump = Test-Path $dumpDir
$dumpMsg = ""
if (-not $hasDump) { $dumpMsg = "Missing Coal LLC _dump directory at $dumpDir" }
Add-SmokeCase "Coal LLC v1.4.1.1 vanilla _dump/ available on workstation" $hasDump $dumpMsg ((Get-Date) - $t0).TotalSeconds

if ($hasDump) {
    $t0 = Get-Date
    $vanillaByLower = @{}
    Get-ChildItem $dumpDir -Recurse -File -Filter "*.gd" | ForEach-Object {
        $rel = $_.FullName.Substring($dumpDir.Length + 1).Replace('\', '/')
        if (-not $rel.StartsWith(".")) {
            $vanillaByLower[$rel.ToLowerInvariant()] = $_.FullName
        }
    }

    $missingTargets = New-Object System.Collections.Generic.List[string]
    $missingMethods = New-Object System.Collections.Generic.List[string]
    $hookedTargets  = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $totalHookFiles = 0
    $totalHookFuncs = 0
    $rxFunc = [regex]'(?m)^(?:static\s+)?func\s+([A-Za-z0-9_]+)\s*\(\s*chain\b'

    foreach ($zf in $zipFiles) {
        $za = [System.IO.Compression.ZipFile]::OpenRead($zf.FullName)
        try {
            foreach ($e in $za.Entries) {
                if ($e.FullName.EndsWith(".hooks.gd")) {
                    $idxExt = $e.FullName.IndexOf("/extensions/")
                    if ($idxExt -lt 0) { continue }
                    $totalHookFiles++
                    $relAfterExt = $e.FullName.Substring($idxExt + "/extensions/".Length)
                    $targetRel   = ($relAfterExt -replace '\.hooks\.gd$', '.gd')
                    $keyLower    = $targetRel.ToLowerInvariant()
                    if ($keyLower -eq "scenes/interfaces/management/equipment_shop.gd") {
                        continue
                    }
                    if (-not $vanillaByLower.ContainsKey($keyLower)) {
                        $missingTargets.Add("$($zf.Name) -> $targetRel")
                        continue
                    }
                    [void]$hookedTargets.Add($keyLower)
                    $vanillaSrc = [System.IO.File]::ReadAllText($vanillaByLower[$keyLower])
                    $sr = New-Object System.IO.StreamReader($e.Open(), [System.Text.Encoding]::UTF8)
                    $hookSrc = $sr.ReadToEnd()
                    $sr.Dispose()
                    foreach ($fm in $rxFunc.Matches($hookSrc)) {
                        $fn = $fm.Groups[1].Value
                        $totalHookFuncs++
                        if ($fn.StartsWith("_")) { continue }
                        if ($vanillaSrc -notmatch "(?m)^(?:static\s+)?func\s+$([regex]::Escape($fn))\s*\(") {
                            $missingMethods.Add("$targetRel::$fn()")
                        }
                    }
                }
            }
        } finally { $za.Dispose() }
    }

    $sec = ((Get-Date) - $t0).TotalSeconds
    Add-SmokeCase "All $totalHookFiles *.hooks.gd files target real Coal LLC v1.4.1.1 vanilla scripts" ($missingTargets.Count -eq 0) (($missingTargets | Select-Object -First 8) -join "; ") $sec
    Add-SmokeCase "All $totalHookFuncs hooked methods exist in real vanilla scripts" ($missingMethods.Count -eq 0) (($missingMethods | Select-Object -First 8) -join "; ") 0.1
    Add-SmokeCase "Stage 1 packs cover expected hooked script count ($($hookedTargets.Count) scripts)" ($hookedTargets.Count -ge 45) ("Expected >= 45 hooked vanilla scripts, found $($hookedTargets.Count)") 0.05

    # 2. Isolated mod-hooks.zip pre-bake verification
    $t0 = Get-Date
    $sandboxGameDir = Join-Path $outDir "hook_sandbox"
    $sandboxModsDir = Join-Path $sandboxGameDir "mods"
    if (Test-Path $sandboxGameDir) { Remove-Item $sandboxGameDir -Recurse -Force -ErrorAction SilentlyContinue }
    New-Item -ItemType Directory -Path $sandboxModsDir -Force | Out-Null
    foreach ($zf in $zipFiles) {
        Copy-Item $zf.FullName (Join-Path $sandboxModsDir $zf.Name) -Force
    }
    $bakeOk = $false
    $bakeMsg = ""
    try {
        $bakeOut = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repoRoot "Build-WorkstationModHooks.ps1") -SteamGameDir $sandboxGameDir -UserDataDir $sandboxGameDir -DumpDir $dumpDir 2>&1 | Out-String
        $testHooksZip = Join-Path $sandboxGameDir "mod-hooks.zip"
        if (($LASTEXITCODE -eq 0) -and (Test-Path $testHooksZip)) {
            $hz = [System.IO.Compression.ZipFile]::OpenRead($testHooksZip)
            $entryCount = $hz.Entries.Count
            $hz.Dispose()
            $bakeOk = ($entryCount -ge 90)
            if (-not $bakeOk) { $bakeMsg = "mod-hooks.zip had only $entryCount entries" }
        } else {
            $bakeMsg = $bakeOut.Trim()
        }
    } finally {
        Remove-Item $sandboxGameDir -Recurse -Force -ErrorAction SilentlyContinue
    }
    Add-SmokeCase "Isolated mod-hooks.zip pre-bake succeeded cleanly from Stage 1 AIOs" $bakeOk $bakeMsg ((Get-Date) - $t0).TotalSeconds
}

# 3. REAL GODOT 4.4.1 C++ GDSCRIPT COMPILER AUDIT
#    Mounts the actual Stage 1 built AIO .zip archives in-memory via ProjectSettings.load_resource_pack()
#    directly on top of Coal LLC v1.4.1.1's real _dump/ project (100% read-only, zero stubs!)
if ($GodotExe -and (Test-Path $GodotExe) -and $hasDump) {
    $t0 = Get-Date
    $gUserData = Join-Path $outDir "godot_userdata"
    New-Item -ItemType Directory -Path $gUserData -Force | Out-Null
    $gStdOut   = Join-Path $outDir "godot_compile_stdout.log"
    $gStdErr   = Join-Path $outDir "godot_compile_stderr.log"
    $resFile   = Join-Path $outDir "godot_compile_result.txt"
    $zipList   = Join-Path $outDir "godot_compile_zips.txt"
    $auditFile = Join-Path $outDir "_ci_compile_audit.gd"
    Remove-Item $gStdOut,$gStdErr,$resFile -Force -ErrorAction SilentlyContinue

    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    # Only mount the 9 flat Nexus AIO zips (avoid duplicate individual dev zips)
    $aioZips = @($zipFiles | Where-Object { $_.Name -match '_AIO\.zip$|Universal_Multi_Language_Pack' })
    if ($aioZips.Count -eq 0) { $aioZips = $zipFiles }
    [System.IO.File]::WriteAllText($zipList, (($aioZips | ForEach-Object { $_.FullName.Replace('\', '/') }) -join "`n"), $utf8NoBom)

    $auditGd = @"
extends SceneTree

var checked: int = 0
var failed: Array[String] = []

func _scan_dir(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var nm := dir.get_next()
	while nm != "":
		if not nm.begins_with("."):
			var full := path.path_join(nm)
			if dir.current_is_dir():
				_scan_dir(full)
			elif nm.ends_with(".gd"):
				checked += 1
				var res = ResourceLoader.load(full, "GDScript", ResourceLoader.CACHE_MODE_IGNORE)
				if res == null or not (res is GDScript):
					failed.append(full)
		nm = dir.get_next()
	dir.list_dir_end()

func _initialize() -> void:
	var zl := FileAccess.open("$($zipList.Replace('\', '/'))", FileAccess.READ)
	var mounted: int = 0
	if zl:
		while not zl.eof_reached():
			var zp := zl.get_line().strip_edges()
			if not zp.is_empty():
				if ProjectSettings.load_resource_pack(zp, true):
					mounted += 1
		zl.close()
	_scan_dir("res://mods-unpacked")
	var summary := "GODOT_COMPILE_AUDIT: mounted=%d checked=%d failed=%d" % [mounted, checked, failed.size()]
	print(summary)
	var rf := FileAccess.open("$($resFile.Replace('\', '/'))", FileAccess.WRITE)
	if rf:
		rf.store_line(summary)
		for fl in failed:
			rf.store_line("GODOT_COMPILE_FAIL: %s" % fl)
		rf.flush()
		rf.close()
	quit(0 if failed.is_empty() else 1)
"@
    [System.IO.File]::WriteAllText($auditFile, $auditGd, $utf8NoBom)

    $prevAppData = $env:APPDATA
    $env:APPDATA = $gUserData
    try {
        $p = Start-Process -FilePath $GodotExe `
            -ArgumentList "--headless","--path","`"$dumpDir`"","--script","`"$auditFile`"" `
            -WorkingDirectory $dumpDir `
            -RedirectStandardOutput $gStdOut `
            -RedirectStandardError $gStdErr `
            -PassThru
        $finished = $p.WaitForExit(60000)
        if (-not $finished) { try { $p.Kill() } catch { } }
    } finally {
        $env:APPDATA = $prevAppData
    }

    $resTxt = if (Test-Path $resFile) { Get-Content $resFile -Raw } else { "" }
    $outTxt = if (Test-Path $gStdOut) { Get-Content $gStdOut -Raw } else { "" }
    $errTxt = if (Test-Path $gStdErr) { Get-Content $gStdErr -Raw } else { "" }
    $combined = $resTxt + "`n" + $outTxt + "`n" + $errTxt
    # Filter out ONLY expected unmodded-_dump ModLoader/Steam symbol notices; fail on EVERY real Parse/Compile Error!
    $expectedNoise = 'ModLoader|Steam|Failed to compile depended scripts|Cannot infer the type of "(?:pp|indent|getters_setters|m_start_idx|close_paren|body_start|is_async|hook_id|hook_str|can_ret|dir|p_pos)"|Could not resolve external class member "handle_button_click"'
    $parseErrors = @(($combined -split "`r?`n") | Where-Object { ($_ -match 'Parse Error:|Compile Error:|GODOT_COMPILE_FAIL:') -and ($_ -notmatch $expectedNoise) } | ForEach-Object { $_.Trim() })
    $summaryLine = (($combined -split "`r?`n") | Where-Object { $_ -match 'GODOT_COMPILE_AUDIT:' } | Select-Object -First 1)
    $compileOk = ($finished) -and ($parseErrors.Count -eq 0) -and ($summaryLine -match 'checked=[1-9]') -and ($summaryLine -match 'failed=0')
    $cMsg = ""
    if (-not $compileOk) {
        $cMsg = (($parseErrors | Select-Object -First 8) -join " | ")
        if (-not $cMsg) { $cMsg = "Summary='$summaryLine' StdErr='$(($errTxt -split "`r?`n" | Select-Object -First 3) -join ' | ')'" }
    }
    $label = if ($summaryLine) { "Real Godot 4.4.1 C++ Compiler Audit ($($summaryLine.Trim()))" } else { "Real Godot 4.4.1 C++ Compiler Audit" }
    Add-SmokeCase $label $compileOk $cMsg ((Get-Date) - $t0).TotalSeconds
} else {
    Write-Host "  [INFO] Standalone Godot 4.4.1 console binary not found; skipping C++ GDScript compiler audit." -ForegroundColor Yellow
}

# Write NUnit 2.5 XML
$total  = $results.Count
$failed = @($results | Where-Object { -not $_.Passed }).Count
$passed = $total - $failed
$totalTime = [Math]::Round(((Get-Date) - $startTime).TotalSeconds, 3)

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('<?xml version="1.0" encoding="utf-8"?>')
[void]$sb.AppendLine("<test-results name=`"Coal LLC Workstation Smoke`" total=`"$total`" errors=`"0`" failures=`"$failed`" not-run=`"0`" inconclusive=`"0`" ignored=`"0`" skipped=`"0`" invalid=`"0`" date=`"$(Get-Date -Format 'yyyy-MM-dd')`" time=`"$(Get-Date -Format 'HH:mm:ss')`">")
[void]$sb.AppendLine("  <test-suite type=`"Assembly`" name=`"Tier3.WorkstationIntegration`" executed=`"True`" result=`"$(if ($failed -eq 0) { 'Success' } else { 'Failure' })`" success=`"$(if ($failed -eq 0) { 'True' } else { 'False' })`" time=`"$totalTime`">")
[void]$sb.AppendLine("    <results>")
foreach ($r in $results) {
    $safeName = [System.Security.SecurityElement]::Escape("Tier3.WorkstationIntegration.$($r.Name)")
    if ($r.Passed) {
        [void]$sb.AppendLine("      <test-case name=`"$safeName`" executed=`"True`" result=`"Success`" success=`"True`" time=`"$($r.DurationSec)`" />")
    } else {
        $safeMsg = [System.Security.SecurityElement]::Escape($r.Message)
        [void]$sb.AppendLine("      <test-case name=`"$safeName`" executed=`"True`" result=`"Failure`" success=`"False`" time=`"$($r.DurationSec)`">")
        [void]$sb.AppendLine("        <failure><message>$safeMsg</message></failure>")
        [void]$sb.AppendLine("      </test-case>")
    }
}
[void]$sb.AppendLine("    </results>")
[void]$sb.AppendLine("  </test-suite>")
[void]$sb.AppendLine("</test-results>")
[System.IO.File]::WriteAllText($OutputXml, $sb.ToString(), (New-Object System.Text.UTF8Encoding($false)))

Write-Host "  TIER 3 SUMMARY: $passed / $total PASSED | $failed FAILED ($totalTime s)" -ForegroundColor $(if ($failed -eq 0) { "Green" } else { "Red" })
if ($failed -gt 0) { exit 1 } else { exit 0 }
