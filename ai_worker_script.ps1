# Fix-CameraViewportDetachment.ps1
# Fixes the ChoosePassive + AutoPassiveChooser frame-order pause starvation bug that froze CameraMain._process()
# while Player._physics_process() kept moving, unlocks Gvars.settings.camera_max_zoom (0.50..15.0, 0-reset = 5.0),
# clears MineRegion limit_top = -500 clamping, runs Test-ModSuitePreFlight.ps1, and deploys gareth-mod_manager_mod.zip.

param(
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"
$repo = "C:\Dev\coal-llc-mods"
$coalGameDir = "C:\Program Files (x86)\Steam\steamapps\common\Coal LLC\Coal LLC"
$hookRel = "mods-unpacked\gareth-mod_manager_mod\mods-unpacked\gareth-mod_manager_mod\extensions\scripts\Camera.hooks.gd"
$hookFull = Join-Path $repo $hookRel

if (-not (Test-Path $hookFull)) {
    throw "Camera.hooks.gd not found at $hookFull"
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$fixedCameraHook = @'
extends Object

const MIN_ZOOM: float = 0.50
const MAX_ZOOM: float = 15.0
const DEFAULT_ZOOM: float = 5.0
const ZOOM_STEP: float = 0.25
const CAMERA_BOUND: int = 100000000

var _pan_offset: Vector2 = Vector2.ZERO
var _last_cam_id: int = 0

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

func _resolve_sibling_player(cam: Camera2D) -> Node2D:
	var sibling: Node = cam.get_node_or_null("../Player")
	if is_instance_valid(sibling) and (sibling is Node2D) and sibling.is_inside_tree():
		if "TargetNode" in cam:
			cam.TargetNode = sibling
		return sibling as Node2D

	if ("TargetNode" in cam) and is_instance_valid(cam.TargetNode):
		var tn: Node = cam.TargetNode
		if (tn is Node2D) and tn.is_inside_tree():
			return tn as Node2D

	var tree: SceneTree = cam.get_tree()
	if tree and tree.current_scene:
		var found: Node = tree.current_scene.find_child("Player", true, false)
		if is_instance_valid(found) and (found is Node2D) and found.is_inside_tree():
			if "TargetNode" in cam:
				cam.TargetNode = found
			return found as Node2D

	return null

func _lock_camera_to_miner(c2d: Camera2D) -> void:
	# CRITICAL: ChoosePassive spawns during _physics_process and sets get_tree().paused = true,
	# while AutoPassiveChooser unpauses later in _process (inside GUICanvasLayer, AFTER CameraMain).
	# Setting PROCESS_MODE_ALWAYS prevents CameraMain._process() from ever being starved across frames.
	if c2d.process_mode != Node.PROCESS_MODE_ALWAYS:
		c2d.process_mode = Node.PROCESS_MODE_ALWAYS

	if "free_move" in c2d:
		c2d.free_move = false

	var vp: Viewport = c2d.get_viewport()
	if vp:
		var active_cam: Camera2D = vp.get_camera_2d()
		if is_instance_valid(active_cam) and active_cam != c2d:
			active_cam.enabled = false

	c2d.enabled = true
	c2d.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	c2d.limit_left = -CAMERA_BOUND
	c2d.limit_right = CAMERA_BOUND
	c2d.limit_top = -CAMERA_BOUND
	c2d.limit_bottom = CAMERA_BOUND
	c2d.drag_horizontal_enabled = false
	c2d.drag_vertical_enabled = false
	c2d.position_smoothing_enabled = false
	c2d.offset = Vector2.ZERO
	if not c2d.is_current():
		c2d.make_current()

	var target: Node2D = _resolve_sibling_player(c2d)
	if is_instance_valid(target):
		c2d.global_position = target.global_position + _pan_offset
		c2d.reset_smoothing()
		c2d.force_update_scroll()

func _apply_safe_zoom(cam: Camera2D, amount: float) -> void:
	if not Gvars or not ("settings" in Gvars) or not Gvars.settings:
		return
	_ensure_zoom_bounds_unlocked()
	var cur: float = float(Gvars.settings.zoom_level)
	# Scale step smoothly so zooming feels natural both at 0.5x wide-view and 5.0x..15.0x close-up
	var scaled_step: float = amount * maxf(0.4, cur / DEFAULT_ZOOM)
	var new_zoom: float = clampf(cur + scaled_step, MIN_ZOOM, MAX_ZOOM)
	Gvars.settings.zoom_level = new_zoom
	cam.zoom = Vector2(new_zoom, new_zoom)
	_lock_camera_to_miner(cam)

func _reset_zoom(cam: Camera2D) -> void:
	_ensure_zoom_bounds_unlocked()
	_pan_offset = Vector2.ZERO
	if Gvars and ("settings" in Gvars) and Gvars.settings:
		Gvars.settings.zoom_level = DEFAULT_ZOOM
	cam.zoom = Vector2(DEFAULT_ZOOM, DEFAULT_ZOOM)
	_lock_camera_to_miner(cam)

func _unhandled_input(chain: ModLoaderHookChain, event: InputEvent) -> void:
	var cam = chain.reference_object
	if not is_instance_valid(cam) or not (cam is Camera2D):
		chain.execute_next([event])
		return

	var c2d: Camera2D = cam as Camera2D
	if c2d.process_mode != Node.PROCESS_MODE_ALWAYS:
		c2d.process_mode = Node.PROCESS_MODE_ALWAYS

	if _is_typing_in_ui(c2d):
		chain.execute_next([event])
		return

	_ensure_zoom_bounds_unlocked()

	if event.is_action_pressed("zoomIn") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed):
		_apply_safe_zoom(c2d, ZOOM_STEP)
		return
	elif event.is_action_pressed("zoomOut") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed):
		_apply_safe_zoom(c2d, -ZOOM_STEP)
		return
	elif event is InputEventPanGesture:
		_apply_safe_zoom(c2d, event.delta.y * 0.15)
		return
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_HOME:
			_pan_offset = Vector2.ZERO
			_lock_camera_to_miner(c2d)
			return
		elif event.keycode == KEY_0 or event.keycode == KEY_KP_0:
			_reset_zoom(c2d)
			return
		elif event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
			_apply_safe_zoom(c2d, -0.5)
			return
		elif event.keycode == KEY_EQUAL or event.keycode == KEY_KP_ADD:
			_apply_safe_zoom(c2d, 0.5)
			return

	chain.execute_next([event])

func _process(chain: ModLoaderHookChain, delta: float) -> void:
	var cam = chain.reference_object
	if not is_instance_valid(cam) or not (cam is Camera2D):
		chain.execute_next([delta])
		return

	var c2d: Camera2D = cam as Camera2D
	var cid: int = c2d.get_instance_id()
	if cid != _last_cam_id:
		_last_cam_id = cid
		_pan_offset = Vector2.ZERO

	_ensure_zoom_bounds_unlocked()
	if "free_move" in c2d:
		c2d.free_move = false

	if Gvars and ("settings" in Gvars) and Gvars.settings:
		var cur_zoom: float = float(Gvars.settings.zoom_level)
		if cur_zoom < MIN_ZOOM or cur_zoom > MAX_ZOOM:
			var clamped_zoom: float = clampf(cur_zoom, MIN_ZOOM, MAX_ZOOM)
			Gvars.settings.zoom_level = clamped_zoom
			c2d.zoom = Vector2(clamped_zoom, clamped_zoom)

	chain.execute_next([delta])

	_lock_camera_to_miner(c2d)
'@

$normalized = ($fixedCameraHook -replace "`r`n", "`n").TrimEnd() + "`n"

# Pure-tab indentation check
foreach ($ln in ($normalized -split "`n")) {
    $tr = $ln.Trim()
    if ($tr.Length -eq 0 -or $tr.StartsWith("#")) { continue }
    if ($ln -match "^([ \t]+)" -and $Matches[1].Contains(" ")) {
        throw "ABORTING: Leading space detected in tab-indented GDScript line: $ln"
    }
}
Write-Host "[INDENT CHECK PASSED] Pure tab indentation verified on $hookRel" -ForegroundColor Green

if ($DryRun) {
    Write-Host "[DRY-RUN] Would write fixed $hookFull and repack gareth-mod_manager_mod.zip" -ForegroundColor Yellow
    return
}

Stop-Process -Name "Coal LLC*" -Force -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 500

[System.IO.File]::WriteAllText($hookFull, $normalized, $utf8NoBom)
Write-Host "[PATCHED] $hookFull" -ForegroundColor Green

# Run Pre-Flight Validator if present
$preFlight = Join-Path $repo "Test-ModSuitePreFlight.ps1"
if (Test-Path $preFlight) {
    Write-Host "Running Test-ModSuitePreFlight.ps1..." -ForegroundColor Cyan
    & powershell -NoProfile -ExecutionPolicy Bypass -File $preFlight
    if ($LASTEXITCODE -ne 0) {
        throw "Test-ModSuitePreFlight.ps1 reported a validation error!"
    }
}

# Repack gareth-mod_manager_mod.zip across all 4 destinations
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$modId = "gareth-mod_manager_mod"
$modOuterDir = Join-Path $repo "mods-unpacked\$modId"
$tmpZip = Join-Path $env:TEMP "$modId`_fixed_$(Get-Random).zip"
if (Test-Path $tmpZip) { Remove-Item $tmpZip -Force }

$archive = [System.IO.Compression.ZipFile]::Open($tmpZip, [System.IO.Compression.ZipArchiveMode]::Create)
try {
    $files = Get-ChildItem -Path (Join-Path $modOuterDir "mods-unpacked") -Recurse -File
    foreach ($file in $files) {
        $relEntry = $file.FullName.Substring($modOuterDir.Length + 1).Replace('\', '/')
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
            $archive,
            $file.FullName,
            $relEntry,
            [System.IO.Compression.CompressionLevel]::Optimal
        ) | Out-Null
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
        Write-Host "[REPACKED ZIP] $dest" -ForegroundColor Green
    }
}
Remove-Item $tmpZip -Force -ErrorAction SilentlyContinue

Write-Host "`n=== CAMERA VIEWPORT FIX DEPLOYED SUCCESSFULLY ===" -ForegroundColor Green