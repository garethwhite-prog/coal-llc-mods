extends Object

const AUTO_PASSIVE_MOD := preload("res://mods-unpacked/nanobotz-autopassivechooser/mod_main.gd")
const EFFECT_SCENE := preload("res://mods-unpacked/nanobotz-autopassivechooser/scenes/effect_gain.tscn")

static var _cached_cfg: Object = null
static var _cfg_refresh_tick: int = 0
static var _active_toast: Node = null
static var _toast_repeat_count: int = 0
static var _toast_last_text: String = ""


func _process(chain: ModLoaderHookChain, delta: float) -> void:
	chain.execute_next([delta])

	var orig := chain.reference_object as ChoosePassive
	if not is_instance_valid(orig) or not orig.live or orig.choose_between.is_empty():
		return

	_cfg_refresh_tick += 1
	if _cached_cfg == null or (_cfg_refresh_tick % 60) == 1:
		_cached_cfg = AUTO_PASSIVE_MOD.get_or_create_config()

	var passive_order: Array = []
	var reroll_if_no_matches: bool = false
	if _cached_cfg and ("data" in _cached_cfg) and (_cached_cfg.data is Dictionary):
		passive_order = _cached_cfg.data.get("passive_order", [])
		reroll_if_no_matches = bool(_cached_cfg.data.get("reroll_if_no_matches", false))

	var idx: int = -1
	for passive in passive_order:
		if not passive.get("enabled", false):
			continue
		for i in range(0, mini(3, orig.choose_between.size())):
			var eff: String = orig.choose_between[i]
			if eff == passive.effect:
				var cur_val: float = 0.0
				if Gvars and ("passives" in Gvars) and Gvars.passives and (eff in Gvars.passives):
					cur_val = float(Gvars.passives.get(eff)) * 100.0
				elif Gvars and ("custom_passives" in Gvars) and (Gvars.custom_passives is Dictionary) and Gvars.custom_passives.has(eff):
					cur_val = float(Gvars.custom_passives[eff]) * 100.0
				var cap: float = float(passive.get("upTo", 0.0))
				if cap <= 0.0 or cur_val < cap:
					idx = i
					break
		if idx != -1:
			break

	var button_text: String = ""
	match idx:
		0:
			orig._on_button_pressed.call()
			button_text = orig.button.text
		1:
			orig._on_button_2_pressed.call()
			button_text = orig.button_2.text
		2:
			orig._on_button_3_pressed.call()
			button_text = orig.button_3.text
		_:
			if reroll_if_no_matches:
				orig._on_reroll_pressed.call()
				button_text = "Cash"

	if button_text != "":
		var player: Player = Game.player
		if is_instance_valid(player):
			if is_instance_valid(_active_toast) and _active_toast.is_inside_tree():
				if _toast_last_text == button_text:
					_toast_repeat_count += 1
					_active_toast.set_text("%s (x%d)" % [button_text, _toast_repeat_count])
				else:
					_toast_last_text = button_text
					_toast_repeat_count = 1
					_active_toast.set_text(button_text)
				if "time" in _active_toast:
					_active_toast.time = 0.0
				if "effect_text" in _active_toast and is_instance_valid(_active_toast.effect_text):
					_active_toast.effect_text.self_modulate.a = 1.0
					_active_toast.effect_text.position = Vector2(_active_toast.effect_text.position.x, -24.0)
			else:
				var effect_text: Node = EFFECT_SCENE.instantiate()
				player.add_child(effect_text)
				effect_text.set_text(button_text)
				_active_toast = effect_text
				_toast_last_text = button_text
				_toast_repeat_count = 1
