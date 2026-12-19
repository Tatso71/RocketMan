extends Resource
## Default cut shipped with the game. The editor can override it locally.
@export var shots: Dictionary
@export var dialogue: Dictionary
@export var ship_caption: Dictionary
@export var dialogue_counter: Dictionary

func configuration(overrides_path: String) -> ConfigFile:
	var config := ConfigFile.new()
	for section in ["shots","dialogue","ship_caption","dialogue_counter"]:
		var shipped: Dictionary = get(section).duplicate(true)
		for key in shipped:
			config.set_value(section,key,shipped[key])
	if overrides_path.is_empty():
		return config
	var overrides := ConfigFile.new()
	if overrides.load(overrides_path)==OK:
		for section in overrides.get_sections():
			for key in overrides.get_section_keys(section):
				config.set_value(section,key,overrides.get_value(section,key))
	return config

static func portal_settings(config: ConfigFile) -> Dictionary:
	var rise := _shot_number(config,"portal_rise",2.1,.5,20.)
	var close := _shot_number(config,"portal_close",1.25,.25,20.)
	var hold := _shot_number(config,"portal_hold",.85,0.,20.)
	var length := _shot_number(config,"portal_length",rise+hold+close,rise+close,60.)
	return {"rise":rise,"close":close,"length":length,
		"rise_curve":int(_shot_number(config,"rise_curve",3.,0.,3.)),
		"close_curve":int(_shot_number(config,"close_curve",3.,0.,3.))}

static func portal_progress(t: float, curve: int) -> float:
	var progress := clampf(t,0.,1.)
	match curve:
		1: return progress*progress
		2: return 1.-(1.-progress)*(1.-progress)
		3: return smoothstep(0.,1.,progress)
		_: return progress

static func _shot_number(config: ConfigFile,key: String,fallback: float,minimum: float,maximum: float) -> float:
	var value = config.get_value("shots",key,fallback)
	if typeof(value) in [TYPE_FLOAT,TYPE_INT] and is_finite(float(value)):
		return clampf(float(value),minimum,maximum)
	return clampf(fallback,minimum,maximum)
