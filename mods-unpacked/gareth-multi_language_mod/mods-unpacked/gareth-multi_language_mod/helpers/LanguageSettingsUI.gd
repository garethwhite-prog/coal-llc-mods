class_name LanguageSettingsUI
extends RefCounted

const CFG := preload("res://mods-unpacked/gareth-multi_language_mod/helpers/LanguageConfig.gd")
const ENGINE := preload("res://mods-unpacked/gareth-multi_language_mod/helpers/TranslationEngine.gd")

static func build_language_tab(settings: Node) -> void:
	if not is_instance_valid(settings) or not ("tab_container" in settings):
		return
	var tc = settings.tab_container
	if tc.has_node("Language"):
		return
	CFG.ensure_loaded()

	var tab := PanelContainer.new()
	tab.name = "Language"

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	tab.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "Universal Language Pack (28 Languages)"
	title.add_theme_font_size_override("font_size", 20)
	title.modulate = Color(0.45, 0.90, 1.0)
	vbox.add_child(title)

	var desc := Label.new()
	desc.text = "Instantly translates menus, HUD, quotas, shops, settings, professions, and 400+ equipment & ore items live with automatic Unicode font fallbacks (Latin, Cyrillic, Greek, Japanese, Korean, Chinese, Thai, Arabic, Hindi)."
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(desc)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vbox.add_child(row)

	var lbl := Label.new()
	lbl.text = "Display Language:"
	lbl.custom_minimum_size = Vector2(180, 0)
	row.add_child(lbl)

	var opt := OptionButton.new()
	opt.name = "LanguageSelectorOption"
	var langs: Array = CFG.get_available_languages()
	var sel_idx: int = 0
	for i in range(langs.size()):
		var entry: Dictionary = langs[i]
		opt.add_item(str(entry["label"]), i)
		if str(entry["code"]) == CFG.language_code:
			sel_idx = i
	opt.selected = sel_idx
	row.add_child(opt)

	var status_lbl := Label.new()
	status_lbl.modulate = Color(0.65, 0.95, 0.72)
	var st: Dictionary = ENGINE.get_loaded_stats()
	status_lbl.text = "Active: %s  |  Loaded %d phrases, %d material tiers, %d equipment/ore nouns." % [
		str(st["code"]), int(st["phrases"]), int(st["tiers"]), int(st["nouns"])
	]
	vbox.add_child(status_lbl)

	opt.item_selected.connect(func(idx: int):
		if idx >= 0 and idx < langs.size():
			var code: String = str(langs[idx]["code"])
			CFG.set_language(code)
			var st2: Dictionary = ENGINE.get_loaded_stats()
			status_lbl.text = "Active: %s  |  Loaded %d phrases, %d material tiers, %d equipment/ore nouns." % [
				str(st2["code"]), int(st2["phrases"]), int(st2["tiers"]), int(st2["nouns"])
			]
	)

	vbox.add_child(HSeparator.new())

	var comm_lbl := Label.new()
	comm_lbl.text = "Community Translations: Drop any custom <code>.json file into user://coal_llc_translations/ to override or add a new language."
	comm_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(comm_lbl)

	var export_btn := Button.new()
	export_btn.text = "Export Editable Language Template JSON"
	export_btn.custom_minimum_size = Vector2(320, 36)
	export_btn.pressed.connect(func():
		var exported: String = ENGINE.export_template_json()
		status_lbl.text = "Template exported to: " + exported
	)
	vbox.add_child(export_btn)

	tc.add_child(tab)
