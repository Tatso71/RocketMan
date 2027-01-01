extends Node3D
const Geode = preload("res://arcade/falso_geode.gd")
const Flora = preload("res://arcade/cast/duna_wetland.gd")
const JAWS = preload("res://arcade/cast/geode_jaws.png")
const SHELL_Z := Flora.Wetland.BOULDER_Z+.27
const WIND_Z := 3.18
var swallow := 0.
var gravel := preload("res://arcade/cast/geode_gravel.gd").new()
var wind := MeshInstance3D.new()
var draft := ShaderMaterial.new()
var shell: Sprite3D
var lid: Sprite3D
var basin: Sprite3D

func _piece(tex: Texture2D,width: float,z: float) -> Sprite3D:
	var part := Sprite3D.new()
	part.texture = tex
	part.pixel_size = width/tex.get_width()
	part.position.z = z
	add_child(part)
	return part

func _jaw(rect: Rect2,width: float,z: float) -> Sprite3D:
	var tex := AtlasTexture.new()
	tex.atlas = JAWS
	tex.region = rect
	return _piece(tex,width,z)

func _init() -> void:
	# All parts of the shell stay behind the suit, even as the trap closes.
	shell = _piece(Flora.icon(Flora.Wetland.GEODES[0]),1.38,SHELL_Z)
	shell.position.y = .46
	basin = _jaw(Rect2(130,720,990,510),1.38,SHELL_Z+.01)
	basin.position.y = .31
	lid = _jaw(Rect2(240,0,782,540),1.24,SHELL_Z+.02)

	gravel.position.z = WIND_Z-.18
	add_child(gravel)
	var quad := QuadMesh.new()
	quad.size = Vector2(5.2,2.8)
	wind.mesh = quad
	wind.position = Vector3(0.,1.06,WIND_Z)
	wind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draft.shader = preload("res://arcade/cast/geode_wind.gdshader")
	wind.material_override = draft
	wind.visible = false
	add_child(wind)

func _air(gust: float,travel := 0.,curl := 0.,launch_side := 0.) -> void:
	wind.visible = gust>0.
	if not wind.visible:
		return
	draft.set_shader_parameter("gust",gust)
	draft.set_shader_parameter("travel",travel)
	draft.set_shader_parameter("curl",curl)
	draft.set_shader_parameter("launch_side",launch_side)

func sync(g: Geode,t: float) -> void:
	wind.visible = false
	swallow = 0.
	var lift := 0.
	var shake := 0.
	var heat := 0.
	var reveal := 0.
	var pull := -1.
	match g.state:
		Geode.State.PULL:
			var inhale := g.age/Geode.PULL_TIME
			pull = inhale
			_air(.75*smoothstep(0.,.32,inhale),2.*inhale*inhale)
			heat = smoothstep(0.,.26,g.age)
			shake = .025*heat
			lift = smoothstep(.05,.29,g.age)
			reveal = smoothstep(0.,.32,lift)
		Geode.State.SNAP_SHUT:
			var snap := g.age/Geode.SNAP
			var curl := smoothstep(0.,.37,snap)
			pull = 1.+snap
			_air((.75+.25*curl)*(1.-smoothstep(.67,.96,snap)),2.+4.*snap,curl)
			swallow = smoothstep(0.,.78,snap)
			lift = 1.-smoothstep(.35,.94,snap)
			reveal = 1.-smoothstep(.87,1.,snap)
		Geode.State.HOLD:
			swallow = 1.
			shake = .013+.052*(1.-smoothstep(.02,.16,g.idle))
			heat = .25+.16*sin(g.age*11.)
		Geode.State.REOPEN, Geode.State.SPIT:
			# Launch from the centre of the gust as the shell springs open.
			var launch := g.age
			if g.state==Geode.State.REOPEN:
				launch -= Geode.REOPEN
			var puff := smoothstep(-.08,0.,launch)*(1.-smoothstep(.065,.25,launch))
			_air(puff,3.8*(1.-pow(1.-clampf((launch+.05)/.30,0.,1.),2.)),.75,g.side)
			var covered := -.72*Geode.REOPEN
			reveal = smoothstep(-Geode.REOPEN,covered,launch)*(1.-smoothstep(.26,Geode.SPIT,launch))
			swallow = 1.-smoothstep(-.05,.16,launch)
			lift = smoothstep(covered,0.,launch)*(1.-smoothstep(.12,Geode.SPIT,launch))
	if pull>=0.:
		gravel.draw_in(g.gravel_reach,pull)
	else:
		gravel.visible = false
	position = Vector3(g.origin.x+shake*sin(t*92.),g.origin.y+shake*.45*absf(sin(t*73.)),0.)
	shell.modulate = Color(1.,1.-heat*.32,1.-heat*.65,1.-reveal)
	lid.modulate.a = reveal
	basin.modulate.a = reveal
	lid.position.y = .67+1.06*lift
	lid.rotation.z = -.16*g.side*lift
