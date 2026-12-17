extends Node
## One running expedition, interrupted only at safe story cues.
const Text = preload("res://arcade/story/text.gd")
const PLAY := preload("res://arcade/ocra.tscn")
const SCENES := {&"prologue":preload("res://arcade/story/prologue.gd")}
enum Track { STORY, GAME }
var track := Track.GAME
var clip: CanvasLayer
var completed := {}
var pending: Array[StringName] = []
var game_root := Node.new()

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--lang="):
			Text.select(arg.trim_prefix("--lang="))
	add_child(game_root)
	request_story(&"prologue")
	_process(0.)
	if "--edit-intro" in OS.get_cmdline_user_args():
		clip.toggle_editor()

func request_story(id: StringName) -> bool:
	if not SCENES.has(id) or completed.has(id) or pending.has(id):
		return false
	pending.append(id)
	return true

func _process(_dt: float) -> void:
	if track==Track.STORY or pending.is_empty():
		return
	if game_root.get_child_count():
		var game = game_root.get_child(0)
		if game.input_disabled or game.hud.in_transit or game.hud.paused or game.s.ended:
			return
		game_root.process_mode = PROCESS_MODE_DISABLED
		game.input_disabled = true
		game.hide()
		game.hud.hide()
		game.audio.pause_music(true)
		game.audio.intake(false,0.)
		game.queued.clear()
		game.wait_fire_release = true
	var id := pending.pop_front() as StringName
	completed[id] = true
	track = Track.STORY
	clip = SCENES[id].new()
	clip.finished.connect(resume_game,CONNECT_ONE_SHOT)
	add_child(clip)

func resume_game(skipped := false) -> void:
	if track!=Track.STORY:
		return
	track = Track.GAME
	clip.hide()
	clip.queue_free()
	clip = null
	if not game_root.get_child_count():
		var first = PLAY.instantiate()
		if not skipped:
			first.landing_left = first.LANDING_SECONDS
		game_root.add_child(first)
	else:
		var game = game_root.get_child(0)
		game.input_disabled = false
		game.show()
		game.hud.show()
		game.audio.pause_music(false)
		game_root.process_mode = PROCESS_MODE_INHERIT

func _input(event: InputEvent) -> void:
	if track!=Track.STORY or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey and event.keycode==KEY_F2:
		clip.toggle_editor()
		get_viewport().set_input_as_handled()
		return
	if clip.editor.visible:
		if event is InputEventKey and event.keycode==KEY_SPACE:
			var focused := get_viewport().gui_get_focus_owner()
			if not (focused is LineEdit and focused.is_editing()) and not focused is TextEdit:
				clip.toggle_preview_playback()
				get_viewport().set_input_as_handled()
		return
	if (event is InputEventKey and event.keycode in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER]) \
			or (event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_A,JOY_BUTTON_START]):
		get_viewport().set_input_as_handled()
		resume_game.call_deferred(true)
