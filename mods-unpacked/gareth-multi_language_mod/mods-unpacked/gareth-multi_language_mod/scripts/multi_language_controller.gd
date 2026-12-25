extends Node

const CFG := preload("res://mods-unpacked/gareth-multi_language_mod/helpers/LanguageConfig.gd")
const ENGINE := preload("res://mods-unpacked/gareth-multi_language_mod/helpers/TranslationEngine.gd")

var _scan_timer: float = 0.0
var _tracked_scene: Node = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	CFG.ensure_loaded()
	CFG.active_controller = self
	reload_language()
	set_process(true)

func reload_language() -> void:
	ENGINE.load_language(CFG.language_code)
	ENGINE.translate_game_resources()
	if get_tree() and get_tree().root:
		ENGINE.translate_tree(get_tree().root)

func _process(delta: float) -> void:
	if CFG.language_code == "en":
		return
	var cur: Node = null
	if Game and ("current_node" in Game) and is_instance_valid(Game.current_node):
		cur = Game.current_node
	if cur != _tracked_scene:
		_tracked_scene = cur
		_scan_timer = 0.0
		if is_instance_valid(cur):
			ENGINE.translate_tree.call_deferred(cur)
		return

	_scan_timer += delta
	if _scan_timer >= 0.45:
		_scan_timer = 0.0
		if is_instance_valid(_tracked_scene):
			ENGINE.translate_tree(_tracked_scene)
