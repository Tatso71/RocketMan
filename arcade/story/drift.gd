extends Node2D
## Dust in camera space. Project the same trajectories at any playback speed.
const WIDTH := 1280.
const HEIGHT := 720.
var cue := 0.
var turn := 0.
var clock := 0.
var density := 235
var chip_count := 14
var intensity := 1.
var drift_angle := 0.
var motes: Array[Vector3] = []
var halo := GradientTexture2D.new()

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7134
	for i in density:
		motes.append(Vector3(rng.randf()*WIDTH,rng.randf()*HEIGHT,rng.randf()))
	halo.width = 64
	halo.height = 64
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(.5,.5)
	halo.fill_to = Vector2(1.,.5)
	halo.gradient = Gradient.new()
	halo.gradient.offsets = PackedFloat32Array([0.,.17,.54,1.])
	halo.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.62),Color(1,1,1,.12),Color(1,1,1,0)])

func seek(t: float, event_time: float, pan: float) -> void:
	cue = event_time
	turn = pan
	clock = t
	queue_redraw()

func _draw() -> void:
	var push := smoothstep(7.,8.15,cue)
	var drift := clock+1.35*push-2.8*turn
	for i in motes.size():
		var m := motes[i]
		var depth := m.z*m.z
		var speed := 86.+depth*382.
		var velocity := Vector2(-1.,.04+.08*sin(i)).rotated(drift_angle)*speed
		var p := Vector2(fposmod(m.x+velocity.x*drift+60.,WIDTH+120.)-60.,
			fposmod(m.y+velocity.y*drift+50.,HEIGHT+100.)-50.)
		var dim := intensity*(1.-smoothstep(455.,539.,p.y)*smoothstep(283.,448.,p.x)*(1.-smoothstep(4.8,5.5,cue)))
		if dim<.01:
			continue
		if i<chip_count:
			_chip(p,2.+depth*12.,i,dim)
			continue
		var radius := .6+depth*2.7
		var tint := Color("acd9ff") if i%4 else Color("ffcd90")
		tint.a = dim*(.23+.14*sin(clock*2.+i)+.15*depth)
		var smear := speed*(.012+.039*sin(PI*push))
		var tail := p+Vector2(smear,-.08*smear).rotated(drift_angle)
		draw_line(p,tail,Color(tint,tint.a*.42),radius*.74,true)
		var size := Vector2(radius*4.+smear*.42,radius*4.)
		draw_texture_rect(halo,Rect2(p-size*.5,size),false,tint)
		draw_circle(p,radius*.37,tint,true,-1.,true)
	# Sparks carried out of the throat by the ship's wake.
	var age := cue-7.
	if age>0. and age<1.6:
		for i in mini(84,motes.size()):
			var dir := Vector2.from_angle(i*2.4)
			var distance := (age+.13)*(.4+motes[i].z)*720.
			var end := Vector2(812,317)+dir*distance
			var fade := 1.-smoothstep(.15,1.6,age)
			draw_line(end-dir*minf(92.,distance*.23),end,Color(.55,.88,1.,.43*fade),1.6,true)
			draw_circle(end,1.7,Color(1.,1.,1.,fade))

func _chip(p: Vector2, radius: float, id: int, alpha: float) -> void:
	var a := clock*(.34+.42*sin(id*3.))+id
	var vertices := PackedVector2Array()
	for i in 7:
		var v := Vector2.from_angle(TAU*i/7.)*radius*(.86+.25*sin(77.*i+id))
		v.y *= .66+.19*sin(a*2.)
		vertices.append(p+v.rotated(a))
	var ridge := p+Vector2(.16,-.16).rotated(a)*radius
	for i in 7:
		var v := vertices[i]
		var w := vertices[(i+1)%7]
		var light := pow(maxf(0.,(w-v).orthogonal().normalized().dot(Vector2(.6,-.8))),3.)
		var tint := Color("101127").lerp(Color("879bc3"),light*.82)
		draw_primitive([ridge,v,w],[Color(tint,alpha)],[])
		if light>.55:
			draw_line(v,w,Color(.68,.81,1.,.68*alpha),1.,true)
