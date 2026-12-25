extends RefCounted

const CUSTOM_PASSIVE_DEFAULTS: Dictionary = {
	"sword_damage": 0.05,
	"sword_speed": 0.05,
	"sword_range": 0.05,
	"jedi_saber_damage": 0.05,
	"jedi_swing_rate": 0.05,
	"jedi_cleave_reach": 0.05,
	"chrono_tick_rate": 0.05,
	"chrono_shockwave_damage": 0.05,
	"chrono_stasis_duration": 0.05,
	"exec_damage": 0.05,
	"exec_fire_rate": 0.05,
	"exec_bounty": 0.05,
	"dread_shell_damage": 0.05,
	"dread_fire_rate": 0.05,
	"dread_impact_radius": 0.05,
	"sinclair_melt_damage": 0.05,
	"sinclair_beam_width": 0.05,
	"sinclair_spectrum_ticks": 0.05,
	"fracker_pulse_damage": 0.05,
	"fracker_seam_resonance": 0.05,
	"fracker_fire_rate": 0.05,
	"void_implosion_damage": 0.05,
	"void_pull_radius": 0.05,
	"void_event_horizon": 0.05,
	"ball_blast_radius": 0.05,
	"ball_blast_damage": 0.05,
	"ball_fire_rate": 0.05,
	"employee_miner_range": 0.05,
	"employee_miner_pickup_speed": 0.05,
	"collector_range": 0.05
}

const SAFE_FALLBACK_PASSIVES: Array[String] = [
	"player_sprint_speed",
	"player_jump_velocity",
	"player_climb_speed"
]

static func has_custom_choice(screen: Object) -> bool:
	if not is_instance_valid(screen) or not ("choose_between" in screen):
		return false
	for opt in screen.choose_between:
		if opt == null or not screen.ALL_PASSIVES.has(str(opt)):
			return true
	return false

static func sanitize_choices(screen: Object) -> void:
	if not is_instance_valid(screen) or not ("choose_between" in screen):
		return
	var choices: Array = screen.choose_between
	while choices.size() < 3:
		choices.append(SAFE_FALLBACK_PASSIVES[choices.size() % SAFE_FALLBACK_PASSIVES.size()])
	for i in range(3):
		if choices[i] == null or str(choices[i]) == "":
			choices[i] = SAFE_FALLBACK_PASSIVES[i % SAFE_FALLBACK_PASSIVES.size()]
	screen.choose_between = choices

static func apply_button_labels(screen: Object) -> void:
	sanitize_choices(screen)
	var buttons: Array = [screen.button, screen.button_2, screen.button_3]
	for i in range(0, min(3, screen.choose_between.size())):
		var stat_name: String = str(screen.choose_between[i])
		var base_val: float = 0.05
		if screen.ALL_PASSIVES.has(stat_name):
			base_val = float(screen.ALL_PASSIVES[stat_name])
		elif CUSTOM_PASSIVE_DEFAULTS.has(stat_name):
			base_val = float(CUSTOM_PASSIVE_DEFAULTS[stat_name])
		var pct_str: String = str(screen.multiplier * (base_val * 100.0))
		if is_instance_valid(buttons[i]):
			buttons[i].text = "Increase " + stat_name.replace("_", " ").capitalize() + " +" + pct_str + "%"

static func handle_button_click(chain: ModLoaderHookChain, button_idx: int) -> void:
	var screen = chain.reference_object
	if not is_instance_valid(screen) or not screen.live or not ("choose_between" in screen):
		return
	sanitize_choices(screen)
	if button_idx >= screen.choose_between.size():
		chain.execute_next([])
		return

	var stat_name: String = str(screen.choose_between[button_idx])
	if screen.ALL_PASSIVES.has(stat_name):
		chain.execute_next([])
		return

	screen.live = false
	var base_val: float = float(CUSTOM_PASSIVE_DEFAULTS.get(stat_name, 0.05))
	var add_amount: float = screen.multiplier * base_val

	if Gvars and ("passives" in Gvars) and Gvars.passives:
		var p: Resource = Gvars.passives
		var cur_meta: float = float(p.get_meta(stat_name)) if p.has_meta(stat_name) else 0.0
		p.set_meta(stat_name, cur_meta + add_amount)
		var adj_stat: String = "adjusted_" + stat_name
		var cur_adj: float = float(p.get_meta(adj_stat)) if p.has_meta(adj_stat) else 0.0
		p.set_meta(adj_stat, cur_adj + add_amount)

	if Gvars:
		if not ("custom_passives" in Gvars) or Gvars.get("custom_passives") == null:
			Gvars.set("custom_passives", {})
		var cp = Gvars.get("custom_passives")
		if cp is Dictionary:
			cp[stat_name] = float(cp.get(stat_name, 0.0)) + add_amount

	screen.get_tree().paused = false
	screen.queue_free()

static func sanitize_resources_to_save(gvars: Object) -> void:
	if is_instance_valid(gvars) and ("resources_to_save" in gvars) and (gvars.resources_to_save is Array):
		var clean_res: Array = []
		for r in gvars.resources_to_save:
			if is_instance_valid(r) and ("resource_path" in r) and str(r.resource_path) != "" and ResourceLoader.exists(r.resource_path):
				clean_res.append(r)
		gvars.resources_to_save = clean_res

static func save_custom_profession(result: Dictionary, gvars: Object) -> Dictionary:
	if not result.has("Gvars"):
		result["Gvars"] = {}
	if is_instance_valid(gvars) and ("profession" in gvars) and gvars.profession and ("profession_manager" in gvars) and gvars.profession_manager:
		var pm = gvars.profession_manager
		for p_id in pm.all_professions.keys():
			if pm.all_professions[p_id]["profession"] == gvars.profession:
				result["Gvars"]["profession"] = p_id
				break
	return result

static func load_custom_profession(gvars: Object, save: Dictionary) -> void:
	if not is_instance_valid(gvars) or not ("profession_manager" in gvars) or not gvars.profession_manager:
		return
	var pm = gvars.profession_manager
	if save.has("Gvars") and save["Gvars"].has("profession"):
		var saved_id: int = int(save["Gvars"]["profession"])
		if pm.all_professions.has(saved_id):
			gvars.profession = pm.all_professions[saved_id]["profession"]
			return
	if gvars.profession == null and pm.all_professions.has(0):
		gvars.profession = pm.all_professions[0]["profession"]
