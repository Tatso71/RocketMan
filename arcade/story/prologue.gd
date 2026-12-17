extends CanvasLayer
## All animation is sampled from one clock, including the shader and the engine plumes.
const Cabin = preload("res://arcade/vista/cabin.gd")
const Text = preload("res://arcade/story/text.gd")
const CONFIG := "user://prologue.cfg"
var opening := 11.
var panorama := 17.
var hold := 3.
var breakout: float:
	get: return opening+2.1
var duration: float:
	get: return breakout+2.2+panorama+hold+2.2
var editor := HBoxContainer.new()
var scrub := HSlider.new()
const SIZE := Vector2(1280,720)
var drift := preload("res://arcade/story/drift.gd").new()
var space := ShaderMaterial.new()
var cabin := Cabin.new()
var pivot := Node3D.new()
var plumes: Array[MeshInstance3D] = []
var sound := AudioStreamPlayer.new()
var clock := 0.
var subtitles := Node2D.new()
var location: Label
var galaxy: Label
var fade := ColorRect.new()
signal finished

func _ready() -> void:
	layer = 50
	var sky := ColorRect.new()
	sky.size = SIZE
	space.shader = preload("res://arcade/story/space.gdshader")
	sky.material = space
	add_child(sky)
	_build_ship()
	add_child(drift)
	add_child(subtitles)
	location = _caption(&"INTRO_LOCATION",23,3,548,Color("a7dee9"),false)
	galaxy = _caption(&"INTRO_GALAXY",37,4,589,Color("ffede0"),true)
	fade.color = Color.BLACK
	fade.size = SIZE
	add_child(fade)
	add_child(sound)
	_controls()
	_replay()

func _caption(key: StringName, px: int, tracking: int, y: float, ink: Color, bold: bool) -> Label:
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["Avenir Next","Century Gothic","DejaVu Sans"])
	face.font_weight = 600 if bold else 500
	var spaced := FontVariation.new()
	spaced.base_font = face
	spaced.spacing_glyph = tracking
	spaced.variation_transform = Transform2D(Vector2(1.09,0),Vector2.DOWN,Vector2.ZERO)
	var label := Label.new()
	label.text = Text.line(key).to_upper()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_font_override("font",spaced)
	while px>14 and spaced.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>1080.:
		px -= 1
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",ink)
	label.add_theme_color_override("font_shadow_color",Color("020520"))
	label.add_theme_constant_override("shadow_outline_size",5)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.position = Vector2(85,y)
	label.size = Vector2(1110,60)
	subtitles.add_child(label)
	return label

func _build_ship() -> void:
	var frame := SubViewportContainer.new()
	frame.size = SIZE
	add_child(frame)
	var stage := SubViewport.new()
	stage.size = Vector2i(SIZE)
	stage.transparent_bg = true
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	frame.add_child(stage)
	var camera := Camera3D.new()
	camera.fov = 42.
	stage.add_child(camera)
	stage.add_child(pivot)
	cabin.build(pivot,false)
	cabin.lander.position = Vector3(0,-1.78,0)
	for side in [-1,1]:
		var jet := MeshInstance3D.new()
		jet.mesh = QuadMesh.new()
		jet.material_override = ShaderMaterial.new()
		jet.material_override.shader = preload("res://arcade/story/thrust.gdshader")
		cabin.lander.add_child(jet)
		jet.position = Vector3(.92*side,0.,0.)
		plumes.append(jet)

func _controls() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CONFIG)
	editor.position = Vector2(32,32)
	editor.add_theme_constant_override("separation",12)
	add_child(editor)
	for key in ["opening","panorama","hold"]:
		var label := Label.new()
		label.text = Text.line(key.to_upper())
		editor.add_child(label)
		var box := SpinBox.new()
		box.min_value = 5. if key!="hold" else 0.
		box.max_value = 40.
		box.step = .5
		box.suffix = "s"
		var value = cfg.get_value("shots",key,get(key))
		box.value = value if typeof(value) in [TYPE_FLOAT,TYPE_INT] else get(key)
		set(key,box.value)
		box.value_changed.connect(func(v): set(key,v))
		editor.add_child(box)
	var save := Button.new()
	save.text = Text.line("SAVE_PLAY")
	save.pressed.connect(func():
		for key in ["opening","panorama","hold"]:
			cfg.set_value("shots",key,get(key))
		if cfg.save(CONFIG)==OK:
			editor.hide()
			_replay()
		else:
			save.text = Text.line("SAVE_ERROR"))
	editor.add_child(save)
	scrub.custom_minimum_size.x = 275
	scrub.step = .01
	scrub.value_changed.connect(seek)
	editor.add_child(scrub)
	editor.hide()

func toggle_editor() -> void:
	editor.visible = not editor.visible
	if editor.visible:
		sound.stop()
		scrub.max_value = duration
		scrub.set_value_no_signal(clock)
	else:
		_play_audio()

func _play_audio() -> void:
	sound.stream = preload("res://arcade/story/score.gd").build(duration,breakout)
	sound.play(clock)

func _replay() -> void:
	seek(0.)
	_play_audio()

func seek(t: float) -> void:
	clock = t
	var cue := t-breakout+7.
	var turn := smoothstep(breakout+2.2,breakout+2.2+panorama,t)
	drift.seek(t,cue,turn)
	space.set_shader_parameter("cue",cue)
	space.set_shader_parameter("yaw",.84*turn-.05*smoothstep(0.,opening,t))
	space.set_shader_parameter("seconds",t)
	fade.color.a = 1.-smoothstep(0.,1.05,t)+smoothstep(duration-.77,duration,t)
	location.modulate.a = smoothstep(1.05,1.9,t)*(1.-smoothstep(4.5,5.25,cue))
	galaxy.modulate.a = smoothstep(1.62,2.52,t)*(1.-smoothstep(4.65,5.36,cue))
	pivot.visible = t>=breakout
	if not pivot.visible:
		return
	var u := t-breakout
	# Perspective approach, followed by counter-thrust and a dive out of frame.
	var launch := smoothstep(0.,.77,u)
	var brake := smoothstep(.73,2.18,u)
	var dive := maxf(0.,t-duration+2.2)
	var z := 1./lerpf(1./180.,1./7.8,launch)+brake*4.4+turn*17.+dive*dive*5.
	var height := 2.*z*tan(deg_to_rad(21.))
	var x := .239-.49*launch+.31*brake+.34*turn-.088*dive*dive
	var y := .06-.075*launch+.13*brake+.01*turn-.235*dive*dive
	pivot.position = Vector3(x*height,y*height,-z)
	pivot.rotation = Vector3(.13*cos(u*3.5)-.17*turn-.15*dive,-.26+.51*brake-.45*turn-.15*dive,
		.94*exp(-u*.96)*cos(u*3.8)+.14*turn+.14*dive)
	cabin.animate(t)
	var thrust := .24+smoothstep(.42,.79,u)*1.6*(1.-smoothstep(.86,1.72,u))+.65*dive
	for jet in plumes:
		var length := thrust*(1.9+.14*sin(t*49.+jet.position.x))
		jet.scale = Vector3(1.65,length,1.)
		jet.position.y = .31-length*.5
		jet.material_override.set_shader_parameter("seconds",t)

func _process(dt: float) -> void:
	if editor.visible:
		scrub.max_value = duration
		return
	seek(clock+dt)
	if clock>=duration:
		set_process(false)
		finished.emit()

func _exit_tree() -> void:
	sound.stop()
