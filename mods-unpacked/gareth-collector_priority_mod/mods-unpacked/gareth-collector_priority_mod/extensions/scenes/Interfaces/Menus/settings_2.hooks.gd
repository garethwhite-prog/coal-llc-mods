extends Object

const HELPER := preload("res://mods-unpacked/gareth-collector_priority_mod/helpers/CollectorPriorityHelper.gd")

func _ready(chain: ModLoaderHookChain) -> void:
	chain.execute_next([])
	var settings = chain.reference_object
	if not is_instance_valid(settings) or not ("tab_container" in settings):
		return

	var tc = settings.tab_container
	if tc.has_node("Collector"):
		return

	var tab := PanelContainer.new()
	tab.name = "Collector"

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	tab.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "Collector UFO Retrieval Priority"
	title.add_theme_font_size_override("font_size", 20)
	title.modulate = Color(1.0, 0.85, 0.3)
	vbox.add_child(title)

	var desc := Label.new()
	desc.text = "Configure how Collector UFOs prioritize dropped ore and gems, and optionally auto-complete Tabatha's vacuum quests."
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.modulate = Color(0.85, 0.85, 0.85)
	vbox.add_child(desc)

	var mode_lbl := Label.new()
	mode_lbl.text = "Fleet Priority Strategy:"
	vbox.add_child(mode_lbl)

	var opt := OptionButton.new()
	opt.add_item("Closest Ore First (Vanilla Default)", 0)
	opt.add_item("Most Valuable First (Gems & High Tier > Coal)", 1)
	opt.add_item("Quota Priority (Coal First for Day Target)", 2)
	opt.add_item("Random / Mixed Workforce (Each Collector Uses a Different Priority)", 3)
	opt.add_item("Specific Mineral / Ore Target (Choose Below)", 4)
	opt.selected = HELPER.get_mode()
	vbox.add_child(opt)

	var mineral_row := HBoxContainer.new()
	mineral_row.add_theme_constant_override("separation", 12)
	vbox.add_child(mineral_row)

	var min_lbl := Label.new()
	min_lbl.text = "Target Mineral / Gem:"
	mineral_row.add_child(min_lbl)

	var min_opt := OptionButton.new()
	var saved_min: String = HELPER.get_target_mineral_id()
	var selected_min_idx: int = 0
	for i in range(HELPER.MINERAL_OPTIONS.size()):
		var entry: Dictionary = HELPER.MINERAL_OPTIONS[i]
		min_opt.add_item(str(entry["label"]), i)
		if str(entry["id"]).to_lower() == saved_min.to_lower():
			selected_min_idx = i
	min_opt.selected = selected_min_idx
	min_opt.disabled = (HELPER.get_mode() != 4)
	min_opt.item_selected.connect(func(idx: int):
		if idx >= 0 and idx < HELPER.MINERAL_OPTIONS.size():
			HELPER.set_target_mineral_id(str(HELPER.MINERAL_OPTIONS[idx]["id"]))
	)
	mineral_row.add_child(min_opt)

	opt.item_selected.connect(func(idx: int):
		HELPER.set_mode(idx)
		min_opt.disabled = (idx != 4)
	)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	var tabatha_chk := CheckButton.new()
	tabatha_chk.text = "Auto-Assist & Complete Tabatha Quests (Collectors Prioritize & Deliver Quest Gems)"
	tabatha_chk.button_pressed = HELPER.get_tabatha_assist()
	tabatha_chk.toggled.connect(func(pressed: bool):
		HELPER.set_tabatha_assist(pressed)
	)
	vbox.add_child(tabatha_chk)

	var tabatha_hint := Label.new()
	tabatha_hint.text = "When enabled, collectors prioritize Tabatha's active/available quest gem (including extended vacuum quests) and automatically deliver it to complete her questline and unlock vacuum upgrades."
	tabatha_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tabatha_hint.modulate = Color(0.65, 0.9, 1.0)
	vbox.add_child(tabatha_hint)

	tc.add_child(tab)
	tc.call_deferred("move_child", tab, 7)
