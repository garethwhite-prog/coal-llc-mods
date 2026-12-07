param(
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

$repo = "C:\Dev\coal-llc-mods"
$coalGameDir = "C:\Program Files (x86)\Steam\steamapps\common\Coal LLC\Coal LLC"

$hookRel = "mods-unpacked\gareth-mod_manager_mod\mods-unpacked\gareth-mod_manager_mod\extensions\scripts\Camera.hooks.gd"
$hookFull = Join-Path $repo $hookRel

if (-not (Test-Path $hookFull)) {
    throw "Target hook file not found: $hookFull"
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$newHookContent = @'
extends Object

const MIN_ZOOM: float = 0.50
const MAX_ZOOM: float = 2.40
const ZOOM_STEP: float = 0.08
const CAMERA_BOUND: int = 100000000

var _pan_offset: Vector2 = Vector2.ZERO
var _last_cam_id: int = 0

func _is_typing_in_ui(cam: Node) -> bool:
	var vp: Viewport = cam.get_viewport()
	if not vp:
		return false
	var focus_owner: Control = vp.gui_get_focus_owner()
	return (focus_owner is LineEdit) or (focus_owner is TextEdit)

func _unhandled_input(chain: ModLoaderHookChain, event: InputEvent) -> void:
	var cam = chain.reference_object
	if not is_instance_valid(cam) or not (cam is Camera2D):
		chain.execute_next([event])
		return

	var c2d: Camera2D = cam as Camera2D
	if not _is_typing_in_ui(c2d):
		if event.is_action_pressed("zoomIn") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed):
			_apply_safe_zoom(c2d, ZOOM_STEP)
		elif event.is_action_pressed("zoomOut") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed):
			_apply_safe_zoom(c2d, -ZOOM_STEP)
		elif event is InputEventPanGesture:
			_apply_safe_zoom(c2d, event.delta.y * 0.04)
		elif event is InputEventKey and event.pressed:
			if event.keycode == KEY_HOME:
				_pan_offset = Vector2.ZERO
			elif event.keycode == KEY_0 or event.keycode == KEY_KP_0:
				_pan_offset = Vector2.ZERO
				_reset_zoom(c2d)
			elif event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
				_apply_safe_zoom(c2d, -0.15)
			elif event.keycode == KEY_EQUAL or event.keycode == KEY_KP_ADD:
				_apply_safe_zoom(c2d, 0.15)

	chain.execute_next([event])

func _apply_safe_zoom(cam: Camera2D, amount: float) -> void:
	if not Gvars or not ("settings" in Gvars) or not Gvars.settings:
		return
	var cur: float = float(Gvars.settings.zoom_level)
	var new_zoom: float = clampf(cur + amount, MIN_ZOOM, MAX_ZOOM)
	Gvars.settings.zoom_level = new_zoom
	cam.zoom = Vector2(new_zoom, new_zoom)

func _reset_zoom(cam: Camera2D) -> void:
	if Gvars and ("settings" in Gvars) and Gvars.settings:
		Gvars.settings.zoom_level = 1.0
	cam.zoom = Vector2(1.0, 1.0)

func _resolve_active_player(cam: Camera2D) -> Node2D:
	var tree: SceneTree = cam.get_tree()
	if tree and tree.root:
		var game_node: Node = tree.root.get_node_or_null("Game")
		if game_node and ("player" in game_node) and is_instance_valid(game_node.player):
			var gp: Node = game_node.player
			if (gp is Node2D) and gp.is_inside_tree():
				if "TargetNode" in cam:
					cam.TargetNode = gp
				return gp as Node2D

	if tree:
		var players: Array = tree.get_nodes_in_group("player")
		for p in players:
			if is_instance_valid(p) and (p is Node2D) and p.is_inside_tree():
				if "TargetNode" in cam:
					cam.TargetNode = p
				return p as Node2D

	if ("TargetNode" in cam) and is_instance_valid(cam.TargetNode):
		var tn: Node = cam.TargetNode
		if (tn is Node2D) and tn.is_inside_tree():
			return tn as Node2D

	var sibling: Node = cam.get_node_or_null("../Player")
	if is_instance_valid(sibling) and (sibling is Node2D) and sibling.is_inside_tree():
		if "TargetNode" in cam:
			cam.TargetNode = sibling
		return sibling as Node2D

	if tree and tree.current_scene:
		var found: Node = tree.current_scene.find_child("Player", true, false)
		if is_instance_valid(found) and (found is Node2D) and found.is_inside_tree():
			if "TargetNode" in cam:
				cam.TargetNode = found
			return found as Node2D

	return null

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

	var target: Node2D = _resolve_active_player(c2d)
	if "free_move" in c2d:
		c2d.free_move = false

	if Gvars and ("settings" in Gvars) and Gvars.settings:
		var cur_zoom: float = float(Gvars.settings.zoom_level)
		if cur_zoom < MIN_ZOOM or cur_zoom > MAX_ZOOM:
			var clamped_zoom: float = clampf(cur_zoom, MIN_ZOOM, MAX_ZOOM)
			Gvars.settings.zoom_level = clamped_zoom
			c2d.zoom = Vector2(clamped_zoom, clamped_zoom)

	chain.execute_next([delta])

	var vp: Viewport = c2d.get_viewport()
	if vp:
		var active_cam: Camera2D = vp.get_camera_2d()
		if is_instance_valid(active_cam) and active_cam != c2d:
			active_cam.enabled = false

	c2d.enabled = true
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

	if is_instance_valid(target):
		c2d.global_position = target.global_position + _pan_offset
		c2d.force_update_scroll()
'@

$normalized = ($newHookContent -replace "`r`n", "`n").TrimEnd() + "`n"

foreach ($ln in ($normalized -split "`n")) {
    $tr = $ln.Trim()
    if ($tr.Length -eq 0 -or $tr.StartsWith("#")) { continue }
    if ($ln -match "^([ \t]+)") {
        if ($Matches[1].Contains(" ")) {
            throw "ABORTING: Leading space detected in tab-indented GDScript line: $ln"
        }
    }
}
Write-Host "[INDENT CHECK PASSED] Pure tab indentation verified on $hookRel" -ForegroundColor Green

if ($DryRun) {
    Write-Host "[DRY-RUN] Would update $hookFull" -ForegroundColor Yellow
} else {
    [System.IO.File]::WriteAllText($hookFull, $normalized, $utf8NoBom)
    Write-Host "[PATCHED] $hookFull" -ForegroundColor Green
}

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$modId = "gareth-mod_manager_mod"
$modOuterDir = Join-Path $repo "mods-unpacked\$modId"
$modInnerUnpacked = Join-Path $modOuterDir "mods-unpacked"

if (-not (Test-Path $modInnerUnpacked)) {
    throw "Expected inner mods-unpacked folder not found: $modInnerUnpacked"
}

$destZips = [System.Collections.Generic.List[string]]::new()
foreach ($dir in @(
    (Join-Path $coalGameDir "mods"),
    (Join-Path $coalGameDir "downloaded_mods"),
    (Join-Path $repo "mods"),
    (Join-Path $repo "dist")
)) {
    if (Test-Path $dir) {
        $zipCandidate = Join-Path $dir "$modId.zip"
        if ((Test-Path $zipCandidate) -or ($dir -like "*$repo*")) {
            if (-not $destZips.Contains($zipCandidate)) {
                $destZips.Add($zipCandidate)
            }
        }
    }
}

if ($DryRun) {
    Write-Host "[DRY-RUN] Would repack $modId.zip to $($destZips.Count) destination(s):" -ForegroundColor Yellow
    $destZips | ForEach-Object { Write-Host "  - $_" }
} else {
    $tmpZip = Join-Path $env:TEMP "$modId`_camfix_$(Get-Random).zip"
    if (Test-Path $tmpZip) { Remove-Item $tmpZip -Force }

    $archive = [System.IO.Compression.ZipFile]::Open($tmpZip, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        $files = Get-ChildItem -Path $modInnerUnpacked -Recurse -File
        foreach ($file in $files) {
            $fileFull = [string]$file.FullName
            $relEntry = $fileFull.Substring($modOuterDir.Length + 1).Replace('\', '/')
            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                $archive,
                $fileFull,
                $relEntry,
                [System.IO.Compression.CompressionLevel]::Optimal
            ) | Out-Null
        }
    } finally {
        $archive.Dispose()
    }

    foreach ($dz in $destZips) {
        $parentDir = Split-Path $dz -Parent
        if (-not (Test-Path $parentDir)) {
            New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
        }
        Copy-Item -Path $tmpZip -Destination $dz -Force
        Write-Host "[REPACKED ZIP] $dz" -ForegroundColor Green
    }

    Remove-Item $tmpZip -Force -ErrorAction SilentlyContinue
}