class_name Words
## All texts in English, German, Arabic and Persian (data/words.json, made by tools/book.mjs from the old game's lists).

const LANGS := { en = "English", de = "Deutsch", ar = "العربية", fa = "فارسی" }

static var _all: Dictionary = load("res://data/words.json").data
static var lang := "en"


## The phone's language if we have it, else English.
static func use(code: String) -> void:
	if code == "": code = OS.get_locale_language()
	lang = code if LANGS.has(code) else "en"


static func right_to_left() -> bool:
	return lang == "ar" or lang == "fa"


static func t(key: String, values := {}) -> String:
	if not _all.has(key): return key
	var text: String = _all[key].get(lang, _all[key].en)
	for name: String in values: text = text.replace("{%s}" % name, str(values[name]))
	return text
