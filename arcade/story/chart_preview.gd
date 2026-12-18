extends "res://arcade/instruments.gd"

func _ready() -> void:
	super()
	chart.preview_coordinates = true
	chart.begin("Cenere")
	chart.completion["Cenere"] = 100
	selected = 1 + chart.start

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	_panels.begin_draw()
	chart.draw(self)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_tree().quit()
		return
	if chart.test_click(event,get_tree()):
		return
	if chart.handle(event):
		var clicked: int = chart.take_click()
		if clicked >= 0:
			selected = clicked + 1
			chart.inspected = clicked
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in [chart.BACK, chart.LEVEL, chart.RESET]:
			if chart.button(i).has_point(event.position):
				if i == chart.BACK:
					get_tree().quit()
				else:
					selected = i
					chart.choose(i)
				return
