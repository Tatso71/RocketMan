extends "res://arcade/instruments.gd"

const DESTINATION := 1
const CONFIRM_RECT := Rect2(945,515,240,54)
var route_selected := false

func _ready() -> void:
	super()
	chart.centres[0] = Vector2(260,432)
	chart.centres[DESTINATION] = Vector2(607,220)

func _draw() -> void:
	_panels.begin_draw()
	chart.draw_departure(self,DESTINATION,route_selected)

func destination_at(point: Vector2) -> bool:
	return chart.VIEW.has_point(point) and point.distance_to(chart.project(chart.centres[DESTINATION])) <= 74.*chart.zoom
