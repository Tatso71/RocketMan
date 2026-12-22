extends CanvasLayer
## Local development hub for the independent arcade experience.
const Director = preload("res://arcade/story/director.tscn")
const Title = preload("res://arcade/story/title_menu.tscn")
const Editor = preload("res://arcade/editor/map_editor.tscn")
const Game = preload("res://arcade/ocra.tscn")
const Design = preload("res://arcade/editor/map_design.gd")
var menu := Control.new()
var selection := OptionButton.new()
var session: Node
var map_editor
var exit_layer: CanvasLayer
var story_button: Button

func _ready() -> void:
	layer = 80
	add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("0a1225")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(center)
	var panel := VBoxContainer.new()
	panel.custom_minimum_size.x = 560
	panel.add_theme_constant_override("separation",10)
	center.add_child(panel)
	var title := Label.new()
	title.text = "ROCKETMAN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",46)
	title.add_theme_color_override("font_color",Color("ffcc83"))
	panel.add_child(title)
	var hint := Label.new()
	hint.text = "Scegli cosa vuoi giocare o modificare"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color("a5c4db")
	panel.add_child(hint)
	story_button = _add_button(panel,"Gioca la storia",func(): _start_story("story"),true)
	_add_button(panel,"Editor cutscene",func(): _start_story("cutscene"))
	_add_button(panel,"Carta stellare",func(): _start_story("chart"))
	_add_button(panel,"Editor livelli",_start_editor)
	_add_button(panel,"Ombra · Prova torcia",_start_ombra)
	var trial := HBoxContainer.new()
	panel.add_child(trial)
	for name in Design.PLAYABLE:
		selection.add_item(name)
	selection.selected = 1
	selection.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trial.add_child(selection)
	var launch := _add_button(trial,"▶ Prova pianeta",_start_planet)
	launch.custom_minimum_size.x = 240
	var footer := Label.new()
	footer.text = "Anteprime e prove usano una spedizione temporanea."
	footer.modulate = Color("9bb2cb")
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(footer)
	story_button.grab_focus()

func _add_button(parent: Container, title: String, on_press: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 54 if primary else 44
	button.add_theme_font_size_override("font_size",20 if primary else 17)
	for state in ["normal","hover","pressed","focus"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(10)
		style.bg_color = Color("c79555") if primary else Color("203650")
		if state=="hover":
			style.bg_color = style.bg_color.lightened(.12)
		elif state=="pressed":
			style.bg_color = style.bg_color.darkened(.12)
		elif state=="focus":
			style.draw_center = false
			style.set_border_width_all(2)
			style.border_color = Color("70ebea")
		button.add_theme_stylebox_override(state,style)
	button.pressed.connect(on_press)
	parent.add_child(button)
	return button

func _prepare() -> void:
	if session!=null:
		return
	menu.hide()
	session = Node.new()
	add_child(session)
	exit_layer = CanvasLayer.new()
	exit_layer.layer = 100
	add_child(exit_layer)
	var back := Button.new()
	back.text = "← Launcher"
	back.position = Vector2(561,8)
	back.custom_minimum_size = Vector2(158,30)
	back.pressed.connect(_return)
	exit_layer.add_child(back)

func _start_story(mode: String) -> void:
	_prepare()
	if mode=="story":
		session.add_child(Title.instantiate())
		return
	var director = Director.instantiate()
	session.add_child(director)
	if mode=="chart":
		director._open_test_chart()
		director.game_root.get_child(0).map_preview = true
	elif mode=="cutscene":
		director._open_editor()

func _start_ombra() -> void:
	_prepare()
	session.add_child(preload("res://arcade/ombra_trial.tscn").instantiate())

func _start_planet() -> void:
	_prepare()
	var name: String = Design.PLAYABLE[selection.selected]
	var game = Game.instantiate()
	game.destination = "Ocra" if name=="Cenere" else name
	game.training_requested = name=="Cenere"
	game.expedition_requested = name=="Ocra"
	game.map_preview = true
	session.add_child(game)

func _start_editor() -> void:
	menu.hide()
	if not is_instance_valid(map_editor):
		map_editor = Editor.instantiate()
		map_editor.launcher_requested.connect(_return)
		add_child(map_editor)
	else:
		map_editor.process_mode = Node.PROCESS_MODE_INHERIT
		map_editor.root_ui.show()

func _return() -> void:
	if is_instance_valid(map_editor):
		map_editor.root_ui.hide()
		map_editor.process_mode = Node.PROCESS_MODE_DISABLED
	if session!=null:
		session.process_mode = Node.PROCESS_MODE_DISABLED
		session.queue_free()
		session = null
	if exit_layer!=null:
		exit_layer.queue_free()
		exit_layer = null
	menu.show()
	story_button.grab_focus()
