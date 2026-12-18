extends Node3D

const Cast = preload("res://arcade/cast/actors.gd")
const Looks = preload("res://arcade/cast/wardrobe.gd")
const MOVES := ["Riposo","Corsa","Volo","Scala","Nuoto","Mira"]
var cast := Cast.new()
var pilot: Cast.Puppet
var drone: Cast.Puppet
var current := [1,1]
var selectors: Array[OptionButton] = []
var move := 1
var time := 0.
var facing := 1.
var camera := Camera3D.new()

func _ready() -> void:
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.6
	camera.position.z = 8
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("101e39")
	add_child(camera)
	var ui := CanvasLayer.new()
	add_child(ui)
	var bar := HBoxContainer.new()
	ui.add_child(bar)
	bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.position = Vector2(get_viewport().get_visible_rect().size.x*.5,28)
	bar.add_theme_constant_override("separation",12)
	for i in 2:
		var picker := OptionButton.new()
		bar.add_child(picker)
		selectors.append(picker)
		for j in Looks.SETS.size():
			picker.add_item("%s  %02d   %s" % [["Pilota","Robbie"][i],j,Looks.SETS[j][i]])
		picker.item_selected.connect(_select.bind(i))
	var motion := OptionButton.new()
	for title in MOVES:
		motion.add_item(title)
	motion.select(move)
	motion.item_selected.connect(func(index): move = index)
	bar.add_child(motion)
	_button(bar,"Gira",func(): facing *= -1.)
	_button(bar,"In spedizione",_play)
	var footer := HBoxContainer.new()
	ui.add_child(footer)
	footer.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	footer.grow_horizontal = Control.GROW_DIRECTION_BOTH
	footer.position = get_viewport().get_visible_rect().size*Vector2(.5,1)-Vector2(0,72)
	_button(footer,"‹",_step.bind(-1))
	for j in range(1,21):
		_button(footer,"%02d" % j,_pair.bind(j))
	_button(footer,"›",_step.bind(1))
	_pair(1)

func _button(row: HBoxContainer, title: String, action: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(42,40)
	button.pressed.connect(action)
	row.add_child(button)

func _step(delta: int) -> void:
	_pair(wrapi(current[0]+delta,1,21))

func _pair(index: int) -> void:
	for i in 2:
		_select(index,i)

func _select(index: int, slot: int) -> void:
	current[slot] = index
	selectors[slot].select(index)
	if slot == 0:
		if pilot:
			pilot.queue_free()
		pilot = cast.make("hero",index)
		add_child(pilot)
	else:
		if drone:
			drone.queue_free()
		drone = cast.make("robbie",index)
		add_child(drone)

func _play() -> void:
	get_tree().set_meta("look_hero",current[0])
	get_tree().set_meta("look_robbie",current[1])
	get_tree().change_scene_to_file("res://arcade/ocra.tscn")

func _process(delta: float) -> void:
	time += delta
	var speed := Vector2(4*facing,0) if move==1 or move==4 else Vector2.ZERO
	if move==3:
		speed.y = 2.
	pilot.climbing = move==3
	pilot.swimming = move==4
	# Stride derives foot contacts from world displacement. Track with the camera.
	if pilot.climbing:
		pilot.position.x = .5
		pilot.position.y += speed.y*delta
	else:
		pilot.position.x += speed.x*delta
		pilot.position.y = 0.
	var unit := .75 if pilot.climbing else 1.
	pilot.scale = Vector3.ONE*unit
	drone.scale = Vector3.ONE*unit
	camera.size = 4.6*unit
	camera.position.y = pilot.position.y
	camera.position.x = pilot.position.x+.65*facing*unit
	drone.position = pilot.position+Vector3(1.95*facing,.53,0)*unit
	var aim := Vector2(facing,.8*sin(time*2) if move==5 else -.24).normalized()
	pilot.pose(time,speed,facing,move in [0,1,5],move==2,aim,.9 if move==5 else 0.,0.,0.)
	drone.pose(time,speed,facing,false,false,aim,0.,0.,0.)
