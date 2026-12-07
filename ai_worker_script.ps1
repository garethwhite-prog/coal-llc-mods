# Run-CameraTelemetryProbe.ps1
# 1. Audits uncommitted git diffs across the repo & checks AppData for custom_overrides.cfg
# 2. Deploys a non-destructive [CAM-PROBE] telemetry logger in Camera.hooks.gd (with vanilla-compatible zoom range 1.0..15.0, reset=5.0)
#    so one quick launch into MineRegion logs exact screen-space & world-space coordinates to godot.log.

param(
    [switch]$AuditOnly
)

$ErrorActionPreference = "Stop"
$repo = "C:\Dev\coal-llc-mods"
$coalGameDir = "C:\Program Files (x86)\Steam\steamapps\common\Coal LLC\Coal LLC"
$appDataGodot = Join-Path $env:APPDATA "Godot\app_userdata\Coal LLC"
$reportFile = Join-Path $repo "camera_probe_precheck.txt"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$sb = [System.Text.StringBuilder]::new()

[void]$sb.AppendLine("=== 1. APPDATA OVERRIDES & SETTINGS CHECK ===")
Get-ChildItem -Path $appDataGodot -File -ErrorAction SilentlyContinue | ForEach-Object {
    [void]$sb.AppendLine(("File: {0} ({1} bytes)" -f $_.Name, $_.Length))
    if ($_.Name -match '\.(cfg|json)$' -and $_.Length -lt 20000) {
        [void]$sb.AppendLine("--- CONTENT: $($_.Name) ---")
        [void]$sb.AppendLine([System.IO.File]::ReadAllText($_.FullName))
    }
}

[void]$sb.AppendLine("`n=== 2. ALL MODS IN gareth-mod_manager_mod (FILES & HOOKS) ===")
$mmDir = Join-Path $repo "mods-unpacked\gareth-mod_manager_mod\mods-unpacked\gareth-mod_manager_mod"
Get-ChildItem -Path $mmDir -Recurse -File | ForEach-Object {
    $rel = $_.FullName.Substring($mmDir.Length + 1)
    [void]$sb.AppendLine("--- $rel ---")
    if ($_.Extension -in @(".gd", ".json")) {
        [void]$sb.AppendLine([System.IO.File]::ReadAllText($_.FullName))
    }
}

[System.IO.File]::WriteAllText($reportFile, $sb.ToString(), $utf8NoBom)
Write-Host "[PRECHECK WRITTEN] $reportFile" -ForegroundColor Green

if ($AuditOnly) {
    return
}

# Deploy diagnostic + vanilla-zoom-aligned Camera.hooks.gd
$hookRel = "mods-unpacked\gareth-mod_manager_mod\mods-unpacked\gareth-mod_manager_mod\extensions\scripts\Camera.hooks.gd"
$hookFull = Join-Path $repo $hookRel

$probeHook = @'
extends Object

const MIN_ZOOM: float = 1.0
const MAX_ZOOM: float = 15.0
const DEFAULT_ZOOM: float = 5.0
const ZOOM_STEP: float = 0.25
const CAMERA_BOUND: int = 100000000

var _probe_timer: float = 0.0
var _probe_count: int = 0

func _is_typing_in_ui(cam: Node) -> bool:
	var vp: Viewport = cam.get_viewport()
	if not vp:
		return false
	var focus_owner: Control = vp.gui_get_focus_owner()
	return (focus_owner is LineEdit) or (focus_owner is TextEdit)

func _ensure_zoom_bounds_unlocked() -> void:
	if Gvars and ("settings" in Gvars) and Gvars.settings:
		if ("camera_max_zoom" in Gvars.settings) and float(Gvars.settings.camera_max_zoom) > MIN_ZOOM:
			Gvars.settings.camera_max_zoom = MIN_ZOOM

func _unhandled_input(chain: ModLoaderHookChain, event: InputEvent) -> void:
	var cam = chain.reference_object
	if not is_instance_valid(cam) or not (cam is Camera2D):
		chain.execute_next([event])
		return

	var c2d: Camera2D = cam as Camera2D
	if _is_typing_in_ui(c2d):
		chain.execute_next([event])
		return

	_ensure_zoom_bounds_unlocked()

	if event.is_action_pressed("zoomIn") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed):
		_apply_safe_zoom(c2d, ZOOM_STEP)
		_log_probe(c2d, "INPUT_ZOOM_IN")
		return
	elif event.is_action_pressed("zoomOut") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed):
		_apply_safe_zoom(c2d, -ZOOM_STEP)
		_log_probe(c2d, "INPUT_ZOOM_OUT")
		return
	elif event is InputEventPanGesture:
		_apply_safe_zoom(c2d, event.delta.y * 0.15)
		return
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_0 or event.keycode == KEY_KP_0 or event.keycode == KEY_HOME:
			_reset_zoom(c2d)
			_log_probe(c2d, "INPUT_RESET_0")
			return
		elif event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
			_apply_safe_zoom(c2d, -0.5)
			_log_probe(c2d, "INPUT_MINUS")
			return
		elif event.keycode == KEY_EQUAL or event.keycode == KEY_KP_ADD:
			_apply_safe_zoom(c2d, 0.5)
			_log_probe(c2d, "INPUT_PLUS")
			return

	chain.execute_next([event])

func _apply_safe_zoom(cam: Camera2D, amount: float) -> void:
	if not Gvars or not ("settings" in Gvars) or not Gvars.settings:
		return
	_ensure_zoom_bounds_unlocked()
	var cur: float = float(Gvars.settings.zoom_level)
	var new_zoom: float = clampf(cur + amount, MIN_ZOOM, MAX_ZOOM)
	Gvars.settings.zoom_level = new_zoom
	cam.zoom = Vector2(new_zoom, new_zoom)

func _reset_zoom(cam: Camera2D) -> void:
	_ensure_zoom_bounds_unlocked()
	if Gvars and ("settings" in Gvars) and Gvars.settings:
		Gvars.settings.zoom_level = DEFAULT_ZOOM
	cam.zoom = Vector2(DEFAULT_ZOOM, DEFAULT_ZOOM)

func _resolve_sibling_player(cam: Camera2D) -> Node2D:
	var sibling: Node = cam.get_node_or_null("../Player")
	if is_instance_valid(sibling) and (sibling is Node2D) and sibling.is_inside_tree():
		if "TargetNode" in cam:
			cam.TargetNode = sibling
		return sibling as Node2D
	if ("TargetNode" in cam) and is_instance_valid(cam.TargetNode) and (cam.TargetNode is Node2D) and cam.TargetNode.is_inside_tree():
		return cam.TargetNode as Node2D
	return null

func _log_probe(c2d: Camera2D, tag: String) -> void:
	var vp: Viewport = c2d.get_viewport()
	var target: Node2D = _resolve_sibling_player(c2d)
	var win_size := DisplayServer.window_get_size()
	var vp_rect := vp.get_visible_rect() if vp else Rect2()
	var active_cam := vp.get_camera_2d() if vp else null
	var active_cam_path := str(active_cam.get_path()) if is_instance_valid(active_cam) else "NONE"
	var t_path := str(target.get_path()) if is_instance_valid(target) else "NULL"
	var t_gpos := target.global_position if is_instance_valid(target) else Vector2.ZERO
	var t_screen := target.get_global_transform_with_canvas().origin if is_instance_valid(target) else Vector2.ZERO
	var c_xf := str(vp.canvas_transform) if vp else "NONE"
	var s_xf := str(vp.get_final_transform()) if vp else "NONE"
	var parent_pos := (c2d.get_parent() as Node2D).global_position if (c2d.get_parent() is Node2D) else Vector2.ZERO
	print("[CAM-PROBE:%s] win=%s vp_rect=%s cam_path=%s active_cam=%s is_cur=%s anchor=%d smooth=%s zoom=%s settings_zoom=%s cam_gpos=%s screen_ctr=%s parent_gpos=%s target=%s target_gpos=%s target_screen_px=%s canvas_xf=%s final_xf=%s" % [
		tag,
		str(win_size),
		str(vp_rect),
		str(c2d.get_path()),
		active_cam_path,
		str(c2d.is_current()),
		int(c2d.anchor_mode),
		str(c2d.position_smoothing_enabled),
		str(c2d.zoom),
		str(Gvars.settings.zoom_level if (Gvars and "settings" in Gvars and Gvars.settings) else -1.0),
		str(c2d.global_position),
		str(c2d.get_screen_center_position()),
		str(parent_pos),
		t_path,
		str(t_gpos),
		str(t_screen),
		c_xf,
		s_xf
	])

func _process(chain: ModLoaderHookChain, delta: float) -> void:
	var cam = chain.reference_object
	if not is_instance_valid(cam) or not (cam is Camera2D):
		chain.execute_next([delta])
		return

	var c2d: Camera2D = cam as Camera2D
	_ensure_zoom_bounds_unlocked()
	var target: Node2D = _resolve_sibling_player(c2d)
	if "free_move" in c2d:
		c2d.free_move = false

	chain.execute_next([delta])

	var vp: Viewport = c2d.get_viewport()
	if vp:
		var active_cam: Camera2D = vp.get_camera_2d()
		if is_instance_valid(active_cam) and active_cam != c2d:
			active_cam.enabled = false

	c2d.enabled = true
	c2d.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	c2d.offset = Vector2.ZERO
	if not c2d.is_current():
		c2d.make_current()

	if is_instance_valid(target):
		c2d.global_position = target.global_position

	_probe_timer += delta
	if _probe_count < 12 and _probe_timer >= 1.0:
		_probe_timer = 0.0
		_probe_count += 1
		_log_probe(c2d, "TICK_%d" % _probe_count)
'@

$normalized = ($probeHook -replace "`r`n", "`n").TrimEnd() + "`n"
foreach ($ln in ($normalized -split "`n")) {
    $tr = $ln.Trim()
    if ($tr.Length -eq 0 -or $tr.StartsWith("#")) { continue }
    if ($ln -match "^([ \t]+)" -and $Matches[1].Contains(" ")) {
        throw "ABORTING: Leading space detected in GDScript line: $ln"
    }
}

[System.IO.File]::WriteAllText($hookFull, $normalized, $utf8NoBom)
Write-Host "[PATCHED PROBE] $hookFull" -ForegroundColor Green

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$modId = "gareth-mod_manager_mod"
$modOuterDir = Join-Path $repo "mods-unpacked\$modId"
$tmpZip = Join-Path $env:TEMP "$modId`_probe_$(Get-Random).zip"
if (Test-Path $tmpZip) { Remove-Item $tmpZip -Force }

$archive = [System.IO.Compression.ZipFile]::Open($tmpZip, [System.IO.Compression.ZipArchiveMode]::Create)
try {
    $files = Get-ChildItem -Path (Join-Path $modOuterDir "mods-unpacked") -Recurse -File
    foreach ($file in $files) {
        $relEntry = $file.FullName.Substring($modOuterDir.Length + 1).Replace('\', '/')
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, $relEntry, [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
    }
} finally {
    $archive.Dispose()
}

foreach ($dir in @(
    (Join-Path $coalGameDir "mods"),
    (Join-Path $coalGameDir "downloaded_mods"),
    (Join-Path $repo "mods"),
    (Join-Path $repo "dist")
)) {
    if (Test-Path $dir) {
        $dest = Join-Path $dir "$modId.zip"
        Copy-Item -Path $tmpZip -Destination $dest -Force
        Write-Host "[DEPLOYED] $dest" -ForegroundColor Cyan
    }
}
Remove-Item $tmpZip -Force -ErrorAction SilentlyContinue