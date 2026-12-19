extends RefCounted
## Player preferences are independent from a campaign's orbital checkpoint.
const Text = preload("res://arcade/story/text.gd")
const CONFIG := "user://arcade-menu.cfg"
const MODES := [&"MODE_EASY",&"MODE_NORMAL",&"MODE_HARD",&"MODE_EXTREME"]
const MODE_DESCRIPTIONS := [&"MODE_EASY_DESC",&"MODE_NORMAL_DESC",&"MODE_HARD_DESC",&"MODE_EXTREME_DESC"]
const LANGUAGES := ["it","en"]

var path := CONFIG
var difficulty := 1
var music := 1.
var effects := 1.
var language := "it"
var last_launch := -1

func load_preferences() -> void:
	var config := ConfigFile.new()
	if config.load(path)==OK:
		difficulty = clampi(int(config.get_value("game","difficulty",1)),0,MODES.size()-1)
		music = clampf(float(config.get_value("audio","music",1.)),0.,1.)
		effects = clampf(float(config.get_value("audio","effects",1.)),0.,1.)
		language = String(config.get_value("game","language","it"))
		last_launch = int(config.get_value("game","last_launch",-1))
		if not language in LANGUAGES:
			language = "it"
	apply()

func apply() -> void:
	Text.select(language)
	_set_volume(&"Music",music)
	_set_volume(&"Effects",effects)

func save() -> Error:
	var config := ConfigFile.new()
	config.set_value("game","difficulty",difficulty)
	config.set_value("game","language",language)
	config.set_value("game","last_launch",last_launch)
	config.set_value("audio","music",music)
	config.set_value("audio","effects",effects)
	return config.save(path)

func _set_volume(bus: StringName,volume: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index<0:
		return
	AudioServer.set_bus_mute(index,volume<=0.)
	AudioServer.set_bus_volume_db(index,linear_to_db(maxf(volume,.0001)))
