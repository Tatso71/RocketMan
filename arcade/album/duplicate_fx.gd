extends Node2D

const TINT := {"blue":"21caff","green":"7aff63","red":"ff465d","violet":"cc61ff","gold":"ffce29"}
var amount := 1
var age := 0.
var color := Color.WHITE

func play_at(center: Vector2, t: float, reward: Dictionary) -> void:
	position = center
	scale = Vector2.ONE*get_viewport_rect().size.y/720.
	age = t
	color = Color(TINT[reward.gem])
	amount = reward.amount
	show()
	queue_redraw()

func puff(center: Vector2, t: float, radius: float) -> void:
	if t<=0. or t>=1.:
		return
	for i in 22:
		var dir := Vector2.from_angle(i*2.4)
		var at := center+dir*radius*(.35+.65*(i%5)/4.)*ease(t,.35)+Vector2.UP*32*t
		var r := radius*.22*(1.-t)*(.6+.4*sin(i*7.))
		draw_circle(at,r,Color(color.lightened(.55),.53*(1.-t)))
		draw_circle(at+Vector2.UP*r*.3,r*.72,Color(1,1,1,.28*(1.-t)))
		var spark := at+dir*radius*.24
		for axis in [Vector2.RIGHT,Vector2.UP]:
			draw_line(spark-axis*r*.38,spark+axis*r*.38,Color(1,1,.9,1.-t),2.,true)

func caption(text: String, center: Vector2, alpha: float) -> void:
	var font := ThemeDB.fallback_font
	var start := center+Vector2(-160,11)
	draw_string_outline(font,start,text,HORIZONTAL_ALIGNMENT_CENTER,320,32,10,Color(Color("141832"),alpha))
	draw_string(font,start,text,HORIZONTAL_ALIGNMENT_CENTER,320,32,Color(Color("fff1a4"),alpha))

func _draw() -> void:
	puff(Vector2.ZERO,(age-.61)/.67,150.)
	var fly := smoothstep(1.4,1.91,age)
	var at := Vector2(26.*sin(fly*PI),-248.*fly)
	var r := 48.*smoothstep(.92,1.13,age)*(1.-smoothstep(1.7,1.88,age))
	if r>0.:
		for i in 10:
			draw_circle(at,r*(1.+i*.12),Color(color,.045))
		var ring := PackedVector2Array([Vector2(0,-1),Vector2(.8,-.35),Vector2(.6,.4),Vector2(0,1),Vector2(-.6,.4),Vector2(-.8,-.35)])
		for i in 6:
			var a := at+ring[i]*r
			var b := at+ring[(i+1)%6]*r
			draw_colored_polygon([a,b,at-Vector2(0,.15*r)],color.lerp(Color.WHITE,[.48,.06,0.,.26,.12,.87][i]))
			draw_line(a,b,Color.WHITE,2.,true)
		caption("+%d"%amount,at+Vector2(76,0),smoothstep(.92,1.1,age)*(1.-smoothstep(1.7,1.88,age)))
	if age>.61 and age<1.73:
		caption("Carta doppia",Vector2.UP*74.*smoothstep(.82,1.12,age),
			smoothstep(.61,.76,age)*(1.-smoothstep(1.39,1.73,age)))
	puff(Vector2(0,-248),(age-1.68)/.52,74.)
