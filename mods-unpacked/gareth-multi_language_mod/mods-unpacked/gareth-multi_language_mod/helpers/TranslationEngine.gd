class_name CoalTranslationEngine
extends RefCounted

const CFG := preload("res://mods-unpacked/gareth-multi_language_mod/helpers/LanguageConfig.gd")
const PACK_DIR := "res://mods-unpacked/gareth-multi_language_mod/translations/"

static var _active_code: String = "en"
static var _phrases: Dictionary = {}        # lowercase English -> localized
static var _patterns: Dictionary = {}       # template key -> localized template with {0}, {1}
static var _tiers: Dictionary = {}          # lowercase English tier -> localized tier
static var _nouns: Dictionary = {}          # lowercase English noun -> localized noun
static var _tier_keys_sorted: Array[String] = []
static var _noun_keys_sorted: Array[String] = []
static var _cache: Dictionary = {}
static var _fonts_patched: bool = false

static var _re_cash: RegEx = null
static var _re_day: RegEx = null
static var _re_start_day: RegEx = null
static var _re_deposit: RegEx = null
static var _re_quota: RegEx = null
static var _re_progress: RegEx = null
static var _re_total: RegEx = null
static var _re_bonus: RegEx = null
static var _re_prof: RegEx = null
static var _re_resume: RegEx = null
static var _re_shift: RegEx = null

static func _ensure_regexes() -> void:
	if _re_cash != null:
		return
	_re_cash = _make_re("^Cash:\\s*(.+)$")
	_re_day = _make_re("^Day\\s+(\\d+)$")
	_re_start_day = _make_re("^Start Day\\s+(\\d+)$")
	_re_deposit = _make_re("^Deposit\\s+(.+?)\\s+coal\\s+in\\s+stockpile$")
	_re_quota = _make_re("^(?:Upcoming Coal Quota|Next coal quota):\\s*(.+)$")
	_re_progress = _make_re("^Progress:\\s*(.+?)\\s*/\\s*(.+)$")
	_re_total = _make_re("^Total:\\s*(.+)$")
	_re_bonus = _make_re("^Day Bonus:\\s*(.+)$")
	_re_prof = _make_re("^Profession:\\s*(.+)$")
	_re_resume = _make_re("^Resume Profile \\(Slot (\\d+)\\)$")
	_re_shift = _make_re("^Shift Rock Layers\\s+(\\d+)$")

static func _make_re(pat: String) -> RegEx:
	var r := RegEx.new()
	r.compile(pat)
	return r

static func install_unicode_font_fallbacks() -> void:
	if _fonts_patched:
		return
	_fonts_patched = true
	if not ResourceLoader.exists("res://resources_UI/MainTheme.tres"):
		return
	var theme: Theme = load("res://resources_UI/MainTheme.tres")
	if not theme:
		return

	var sys_font := SystemFont.new()
	sys_font.font_names = PackedStringArray([
		"Segoe UI",
		"Microsoft YaHei",
		"Meiryo",
		"Malgun Gothic",
		"Leelawadee UI",
		"Nirmala UI",
		"Tahoma",
		"Noto Sans",
		"Arial"
	])
	sys_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY

	var base_font: Font = theme.default_font
	if base_font == null and ResourceLoader.exists("res://assets/Fonts/Gantari-SemiBold.ttf"):
		base_font = load("res://assets/Fonts/Gantari-SemiBold.ttf")

	if base_font != null:
		var fv := FontVariation.new()
		fv.base_font = base_font
		fv.fallbacks = [sys_font]
		theme.default_font = fv
		for rtl_prop in ["normal_font", "bold_font", "italics_font", "bold_italics_font", "mono_font"]:
			var rf: Font = theme.get_font(rtl_prop, "RichTextLabel")
			if rf != null:
				var rfv := FontVariation.new()
				rfv.base_font = rf
				rfv.fallbacks = [sys_font]
				theme.set_font(rtl_prop, "RichTextLabel", rfv)

static func load_language(code: String) -> void:
	_ensure_regexes()
	_active_code = code
	_phrases.clear()
	_patterns.clear()
	_tiers.clear()
	_nouns.clear()
	_tier_keys_sorted.clear()
	_noun_keys_sorted.clear()
	_cache.clear()

	if code == "en" or code.is_empty():
		return

	install_unicode_font_fallbacks()

	var builtin_path: String = PACK_DIR + code + ".json"
	if FileAccess.file_exists(builtin_path):
		_merge_json_file(builtin_path)

	var override_path: String = CFG.USER_OVERRIDE_DIR + "/" + code + ".json"
	if FileAccess.file_exists(override_path):
		_merge_json_file(override_path)

	# Sort tier & noun keys longest-first for greedy compositional matching
	for k in _tiers.keys():
		_tier_keys_sorted.append(str(k))
	_tier_keys_sorted.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())

	for k in _nouns.keys():
		_noun_keys_sorted.append(str(k))
	_noun_keys_sorted.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())

static func _merge_json_file(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var ph = parsed.get("phrases", {})
	if typeof(ph) == TYPE_DICTIONARY:
		for k in ph.keys():
			_phrases[str(k).strip_edges().to_lower()] = str(ph[k])
	var pt = parsed.get("patterns", {})
	if typeof(pt) == TYPE_DICTIONARY:
		for k in pt.keys():
			_patterns[str(k)] = str(pt[k])
	var tr = parsed.get("tiers", {})
	if typeof(tr) == TYPE_DICTIONARY:
		for k in tr.keys():
			_tiers[str(k).strip_edges().to_lower()] = str(tr[k])
	var nn = parsed.get("nouns", {})
	if typeof(nn) == TYPE_DICTIONARY:
		for k in nn.keys():
			_nouns[str(k).strip_edges().to_lower()] = str(nn[k])

static func get_loaded_stats() -> Dictionary:
	return {
		"code": _active_code,
		"phrases": _phrases.size(),
		"tiers": _tiers.size(),
		"nouns": _nouns.size(),
		"cached": _cache.size()
	}

static func translate_text(raw: String) -> String:
	if _active_code == "en" or raw.is_empty():
		return raw
	if _cache.has(raw):
		return str(_cache[raw])

	var out: String = _translate_multiline(raw)
	if _cache.size() < 4096:
		_cache[raw] = out
	return out

static func _translate_multiline(raw: String) -> String:
	if "\n" in raw:
		var lines: PackedStringArray = raw.split("\n")
		var res_lines: PackedStringArray = PackedStringArray()
		for ln in lines:
			res_lines.append(_translate_single_line(ln))
		return "\n".join(res_lines)
	return _translate_single_line(raw)

static func _translate_single_line(line: String) -> String:
	var stripped: String = line.strip_edges()
	if stripped.is_empty():
		return line

	# Preserve simple BBCode prefix/suffix wrappers (e.g. [b]...[/b], [i]..., [center][b]...[/b])
	var bb_prefix: String = ""
	var bb_suffix: String = ""
	var inner: String = stripped
	while inner.begins_with("["):
		var close_idx: int = inner.find("]")
		if close_idx == -1 or close_idx > 24:
			break
		bb_prefix += inner.substr(0, close_idx + 1)
		inner = inner.substr(close_idx + 1)
	while inner.ends_with("]"):
		var open_idx: int = inner.rfind("[/")
		if open_idx == -1 or (inner.length() - open_idx) > 16:
			break
		bb_suffix = inner.substr(open_idx) + bb_suffix
		inner = inner.substr(0, open_idx)

	var core: String = inner.strip_edges()
	if core.is_empty():
		return line

	var translated: String = _translate_core(core)
	if translated == core:
		return line

	# Preserve leading/trailing spaces if original button had padding spaces like " Start Day 5 "
	var lead_sp: String = " " if line.begins_with(" ") else ""
	var trail_sp: String = " " if line.ends_with(" ") else ""
	return lead_sp + bb_prefix + translated + bb_suffix + trail_sp

static func _translate_core(core: String) -> String:
	var low: String = core.to_lower()
	if _phrases.has(low):
		return str(_phrases[low])

	# Dynamic numeric/template patterns
	var m: RegExMatch = _re_cash.search(core)
	if m and _patterns.has("cash"):
		return str(_patterns["cash"]).replace("{0}", m.get_string(1))

	m = _re_start_day.search(core)
	if m and _patterns.has("start_day"):
		return str(_patterns["start_day"]).replace("{0}", m.get_string(1))

	m = _re_day.search(core)
	if m and _patterns.has("day"):
		return str(_patterns["day"]).replace("{0}", m.get_string(1))

	m = _re_deposit.search(core)
	if m and _patterns.has("deposit_coal"):
		return str(_patterns["deposit_coal"]).replace("{0}", m.get_string(1))

	m = _re_quota.search(core)
	if m and _patterns.has("quota"):
		return str(_patterns["quota"]).replace("{0}", m.get_string(1))

	m = _re_progress.search(core)
	if m and _patterns.has("progress"):
		return str(_patterns["progress"]).replace("{0}", m.get_string(1)).replace("{1}", m.get_string(2))

	m = _re_total.search(core)
	if m and _patterns.has("total"):
		return str(_patterns["total"]).replace("{0}", m.get_string(1))

	m = _re_bonus.search(core)
	if m and _patterns.has("day_bonus"):
		return str(_patterns["day_bonus"]).replace("{0}", m.get_string(1))

	m = _re_prof.search(core)
	if m and _patterns.has("profession"):
		var p_val: String = m.get_string(1).strip_edges()
		var p_tr: String = _translate_core(p_val)
		return str(_patterns["profession"]).replace("{0}", p_tr)

	m = _re_resume.search(core)
	if m and _patterns.has("resume_slot"):
		return str(_patterns["resume_slot"]).replace("{0}", m.get_string(1))

	m = _re_shift.search(core)
	if m and _patterns.has("shift_layers"):
		return str(_patterns["shift_layers"]).replace("{0}", m.get_string(1))

	# Compositional "<Tier> <Noun>" translation for 400+ vanilla & modded equipment/ore items!
	for tk in _tier_keys_sorted:
		var prefix_sp: String = tk + " "
		if low.begins_with(prefix_sp):
			var rest: String = low.substr(prefix_sp.length()).strip_edges()
			if _nouns.has(rest):
				var join_fmt: String = str(_patterns.get("tier_noun", "{0} {1}"))
				return join_fmt.replace("{0}", str(_tiers[tk])).replace("{1}", str(_nouns[rest]))

	if _nouns.has(low):
		return str(_nouns[low])

	return core

static func translate_game_resources() -> void:
	# Translate registered Items & Professions losslessly
	var item_unlocks = load("res://resources/unlockable_items/scripts/item_unlocks.tres")
	if item_unlocks:
		for arr_prop in ["all_items", "all_equipment_items", "all_bonus_items"]:
			if arr_prop in item_unlocks:
				var arr = item_unlocks.get(arr_prop)
				if arr is Array:
					for item in arr:
						if item is Resource and ("itemName" in item):
							if not item.has_meta("i18n_orig_name"):
								item.set_meta("i18n_orig_name", str(item.itemName))
							var orig_n: String = str(item.get_meta("i18n_orig_name"))
							item.itemName = orig_n if _active_code == "en" else translate_text(orig_n)

	if Gvars and ("profession_manager" in Gvars) and Gvars.profession_manager:
		var pm = Gvars.profession_manager
		if "all_professions" in pm and pm.all_professions is Dictionary:
			for pid in pm.all_professions.keys():
				var entry = pm.all_professions[pid]
				if entry is Dictionary and entry.has("profession") and entry["profession"]:
					var p = entry["profession"]
					if "profession_name" in p:
						if not p.has_meta("i18n_orig_name"):
							p.set_meta("i18n_orig_name", str(p.profession_name))
						var oname: String = str(p.get_meta("i18n_orig_name"))
						p.profession_name = oname if _active_code == "en" else translate_text(oname)

static func translate_tree(root: Node) -> void:
	if not is_instance_valid(root):
		return
	var is_en: bool = (_active_code == "en")
	var stack: Array = [root]
	var visited: int = 0
	while not stack.is_empty() and visited < 2200:
		var n: Node = stack.pop_back()
		if not is_instance_valid(n):
			continue
		visited += 1

		# Never scramble the Language selector itself so the user can always pick any language!
		if n.name == "LanguageSelectorOption" or n.name == "Language":
			continue

		if n is Label or n is Button or n is RichTextLabel:
			var cur_txt: String = str(n.text)
			var last_applied: String = str(n.get_meta("i18n_last", "")) if n.has_meta("i18n_last") else ""
			if not n.has_meta("i18n_orig") or (cur_txt != last_applied and cur_txt != str(n.get_meta("i18n_orig"))):
				n.set_meta("i18n_orig", cur_txt)
			var orig: String = str(n.get_meta("i18n_orig"))
			var desired: String = orig if is_en else translate_text(orig)
			if cur_txt != desired:
				n.text = desired
			n.set_meta("i18n_last", desired)

		if n is TabContainer:
			var tc := n as TabContainer
			for ti in range(tc.get_tab_count()):
				var meta_o: String = "i18n_tab_orig_" + str(ti)
				var meta_l: String = "i18n_tab_last_" + str(ti)
				var cur_t: String = tc.get_tab_title(ti)
				var last_t: String = str(tc.get_meta(meta_l, "")) if tc.has_meta(meta_l) else ""
				if not tc.has_meta(meta_o) or (cur_t != last_t and cur_t != str(tc.get_meta(meta_o))):
					tc.set_meta(meta_o, cur_t)
				var ot: String = str(tc.get_meta(meta_o))
				var dt: String = ot if is_en else translate_text(ot)
				if cur_t != dt:
					tc.set_tab_title(ti, dt)
				tc.set_meta(meta_l, dt)

		if n is LineEdit:
			var le := n as LineEdit
			var cur_ph: String = le.placeholder_text
			if not cur_ph.is_empty():
				var last_ph: String = str(le.get_meta("i18n_ph_last", "")) if le.has_meta("i18n_ph_last") else ""
				if not le.has_meta("i18n_ph_orig") or (cur_ph != last_ph and cur_ph != str(le.get_meta("i18n_ph_orig"))):
					le.set_meta("i18n_ph_orig", cur_ph)
				var oph: String = str(le.get_meta("i18n_ph_orig"))
				var dph: String = oph if is_en else translate_text(oph)
				if cur_ph != dph:
					le.placeholder_text = dph
				le.set_meta("i18n_ph_last", dph)

		for ch in n.get_children():
			stack.append(ch)

static func export_template_json() -> String:
	DirAccess.make_dir_recursive_absolute(CFG.USER_OVERRIDE_DIR)
	var out_path: String = CFG.USER_OVERRIDE_DIR + "/custom_template.json"
	var sample_path: String = PACK_DIR + "de.json"
	if FileAccess.file_exists(sample_path):
		var f_in := FileAccess.open(sample_path, FileAccess.READ)
		if f_in:
			var parsed = JSON.parse_string(f_in.get_as_text())
			f_in.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				var tmpl := {
					"code": "custom",
					"name": "My Custom Language",
					"phrases": {},
					"patterns": parsed.get("patterns", {}),
					"tiers": {},
					"nouns": {}
				}
				var ph = parsed.get("phrases", {})
				for k in ph.keys():
					tmpl["phrases"][k] = k
				var tr = parsed.get("tiers", {})
				for k in tr.keys():
					tmpl["tiers"][k] = k
				var nn = parsed.get("nouns", {})
				for k in nn.keys():
					tmpl["nouns"][k] = k
				var f_out := FileAccess.open(out_path, FileAccess.WRITE)
				if f_out:
					f_out.store_string(JSON.stringify(tmpl, "\t"))
					f_out.close()
	return ProjectSettings.globalize_path(out_path)
