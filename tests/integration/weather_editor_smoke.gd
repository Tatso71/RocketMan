extends SceneTree

const Design = preload("res://arcade/editor/map_design.gd")
const Rush = preload("res://arcade/rush.gd")
const Mine = preload("res://arcade/vulcania_mine.gd")
const Sand = preload("res://arcade/duna_storm.gd")
const Storm = preload("res://arcade/fulmen_storm.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var editor = load("res://arcade/editor/map_editor.tscn").instantiate()
	editor.draft_directory = "user://weather-editor-test-"+str(Time.get_ticks_usec())
	editor.published_directory = editor.draft_directory
	root.add_child(editor)
	assert(not editor.weather_row.visible)
	for planet in ["Duna","Vulcania","Fulmen"]:
		editor._switch_planet(Design.WORLDS.find(planet))
		assert(editor.weather_row.visible)
		var original: float = editor.world.event_interval
		editor.interval.value = 25.5
		editor._undo()
		assert(is_equal_approx(editor.world.event_interval,original))
		editor._redo()
		assert(editor.interval.value==25.5)
		var patch = JSON.parse_string(JSON.stringify(Design.build_patch(editor.base,editor.world)))
		var s := Rush.new(planet,1,1,false,false,false,patch)
		assert(s.world.event_interval==25.5)
		if planet=="Duna":
			assert(s.sandstorm.period==25.5)
			assert(Sand.force(12.,s.sandstorm.period)==0.)
			assert(Sand.force(24.,s.sandstorm.period)==1.)
			assert(Sand.warning(21.5,s.sandstorm.period)>0.)
		elif planet=="Vulcania":
			assert(Mine.tremor(16.2,s.world.event_interval)==0.)
			assert(Mine.tremor(29.7+Mine.warmup(s.world.event_interval),s.world.event_interval)==1.)
		else:
			for hit in Storm.HITS:
				var at := Storm.strike(hit.x,s.world.event_interval)+25.5
				assert(Storm.ages(at+.01,25.5)[int(hit.y)]<.02)
				assert(Storm.crosses(at+Storm.DELAY+3./Storm.SPEED+.005,.01,-3.,-3.,25.5))
		editor.interval.value = editor.interval.min_value
		assert(editor.world.event_interval==editor.interval.min_value)
		editor.weather_row.get_child(-1).pressed.emit()
		assert(is_equal_approx(editor.world.event_interval,original))
		assert(not Design.build_patch(editor.base,editor.world).has("event_interval"))
	print("Weather editor OK")
	quit()
