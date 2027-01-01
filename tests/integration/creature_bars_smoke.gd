extends SceneTree

class Bars extends "res://arcade/sparks.gd":
	var fills := []
	func segment(a: Vector2,b: Vector2,tint: Color,width: float) -> void:
		if width==6. and tint!=Color("54324a"):
			fills.append([a,b,tint])

func _initialize():
	var bars := Bars.new()
	bars.s = bars.Rush.new("Vulcania",1,2,false,false,false,{})
	for capacity in [3,5]:
		bars.fills.clear()
		bars._health_ticks(Vector2.ZERO,capacity,capacity-.5)
		assert(bars.fills.size()==capacity)
		assert(bars.fills[-1][1].x-bars.fills[-1][0].x==5.)
		assert(bars.fills[1][0].x-bars.fills[0][0].x==12.)
		assert(bars.fills[-1][2]==bars.HEALTH_PINK)
		var stats := {"wounds":1.5,"heal":bars.Regen.HEAL_DELAY+bars.Regen.HEAL_TIME/6.}
		bars.fills.clear()
		bars._enemy_health_bar(Vector2.ZERO,stats,capacity)
		assert(bars.fills[-2][2]==bars.HEALTH_PINK)
		assert(bars.fills[-1][0]==bars.fills[-2][1])
		var green: Color = bars.fills[-1][2]
		assert(green.g>green.r and green.g>green.b)
		bars.s.time += .125
		bars.fills.clear()
		bars._enemy_health_bar(Vector2.ZERO,stats,capacity)
		assert(bars.fills[-1][2]!=green)
		bars.s.time = 0.
		bars.Regen.wound(stats,capacity)
		bars.fills.clear()
		bars._enemy_health_bar(Vector2.ZERO,stats,capacity)
		assert(bars.fills[-1][2]==bars.HEALTH_PINK)
	bars.free()
	print("Creature bars OK")
	quit()
