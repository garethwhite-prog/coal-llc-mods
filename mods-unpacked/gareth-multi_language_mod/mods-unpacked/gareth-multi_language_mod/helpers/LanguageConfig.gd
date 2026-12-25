class_name LanguageConfig
extends RefCounted

const CONFIG_PATH := "user://multi_language_config.json"
const USER_OVERRIDE_DIR := "user://coal_llc_translations"

const BUILTIN_LANGUAGES: Array = [
	{"code": "en", "label": "English (Original)"},
	{"code": "de", "label": "Deutsch (German)"},
	{"code": "fr", "label": "Français (French)"},
	{"code": "es", "label": "Español (Spanish)"},
	{"code": "pt", "label": "Português (Portuguese)"},
	{"code": "it", "label": "Italiano (Italian)"},
	{"code": "nl", "label": "Nederlands (Dutch)"},
	{"code": "pl", "label": "Polski (Polish)"},
	{"code": "ru", "label": "Русский (Russian)"},
	{"code": "uk", "label": "Українська (Ukrainian)"},
	{"code": "tr", "label": "Türkçe (Turkish)"},
	{"code": "cs", "label": "Čeština (Czech)"},
	{"code": "sv", "label": "Svenska (Swedish)"},
	{"code": "da", "label": "Dansk (Danish)"},
	{"code": "no", "label": "Norsk (Norwegian)"},
	{"code": "fi", "label": "Suomi (Finnish)"},
	{"code": "hu", "label": "Magyar (Hungarian)"},
	{"code": "ro", "label": "Română (Romanian)"},
	{"code": "el", "label": "Ελληνικά (Greek)"},
	{"code": "ja", "label": "日本語 (Japanese)"},
	{"code": "ko", "label": "한국어 (Korean)"},
	{"code": "zh_CN", "label": "简体中文 (Simplified Chinese)"},
	{"code": "zh_TW", "label": "繁體中文 (Traditional Chinese)"},
	{"code": "vi", "label": "Tiếng Việt (Vietnamese)"},
	{"code": "id", "label": "Bahasa Indonesia (Indonesian)"},
	{"code": "th", "label": "ไทย (Thai)"},
	{"code": "ar", "label": "العربية (Arabic)"},
	{"code": "hi", "label": "हिन्दी (Hindi)"}
]

static var _loaded: bool = false
static var language_code: String = "en"
static var active_controller: Node = null

static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(CONFIG_PATH):
		save_config()
		return
	var f := FileAccess.open(CONFIG_PATH, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		language_code = str(parsed.get("language_code", "en"))

static func save_config() -> void:
	var f := FileAccess.open(CONFIG_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"language_code": language_code}, "\t"))
		f.close()

static func set_language(code: String) -> void:
	ensure_loaded()
	language_code = code
	save_config()
	if is_instance_valid(active_controller) and active_controller.has_method("reload_language"):
		active_controller.reload_language()

static func get_available_languages() -> Array:
	var result: Array = []
	var seen: Dictionary = {}
	for entry in BUILTIN_LANGUAGES:
		result.append(entry)
		seen[str(entry["code"])] = true

	# Discover any community-added custom language JSON files in user://coal_llc_translations/
	if DirAccess.dir_exists_absolute(USER_OVERRIDE_DIR):
		var d := DirAccess.open(USER_OVERRIDE_DIR)
		if d:
			d.list_dir_begin()
			var fname: String = d.get_next()
			while fname != "":
				if not d.current_is_dir() and fname.ends_with(".json") and fname != "custom_template.json":
					var code: String = fname.get_basename()
					if not seen.has(code):
						var lbl: String = code + " (Community JSON)"
						var f := FileAccess.open(USER_OVERRIDE_DIR + "/" + fname, FileAccess.READ)
						if f:
							var p = JSON.parse_string(f.get_as_text())
							f.close()
							if typeof(p) == TYPE_DICTIONARY and p.has("name"):
								lbl = str(p["name"]) + " (Custom)"
						result.append({"code": code, "label": lbl})
						seen[code] = true
				fname = d.get_next()
			d.list_dir_end()
	return result
