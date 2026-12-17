extends RefCounted
## Story text is independent of the scene clock. Keep existing Italian as default.
const TABLES := {
	"it":preload("res://arcade/story/text/it.tres"),
	"en":preload("res://arcade/story/text/en.tres")
}
static var language := "it"

static func select(locale: String) -> void:
	var code := locale.replace("-","_").get_slice("_",0).to_lower()
	language = code if TABLES.has(code) else "it"

static func line(key: StringName) -> String:
	var table: Translation = TABLES.get(language,TABLES.it)
	var translated := table.get_message(key)
	if translated==&"":
		translated = TABLES.it.get_message(key)
	return String(translated if translated!=&"" else key)
