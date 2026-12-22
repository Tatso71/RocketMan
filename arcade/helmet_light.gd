extends RefCounted

const SAMPLES := 768
const CRYSTALS := [Vector2(-2.78,.32),Vector2(-5.4,-4.65),Vector2(4.95,-4.62),Vector2(-2.7,-9.6)]
const MIMIC := 2
const FLASH_SECONDS := .62
const COOLDOWN := 4.
const CORE := .96
var direction := Vector2.RIGHT
var axes := PackedVector2Array()
var lit := true
var wide := false
var deep := false
var ultraviolet := false
var last_flash := -COOLDOWN
var dirty := true
var eye := Vector2.INF
const GLOW_RADIUS := 2.45
var withdrawn := [false,false,false,false]
const CrystalMotion = preload("res://arcade/crystal_motion.gd")
var clusters: Array[CrystalMotion] = []
var power := Vector4.ONE
var reach := 5.2
var mask := SubViewport.new()
var material := ShaderMaterial.new()
var depths := Image.create(SAMPLES,1+CRYSTALS.size(),false,Image.FORMAT_RF)
var rays := ImageTexture.create_from_image(depths)

func setup(parent: Node) -> void:
	for i in CRYSTALS.size():
		clusters.append(CrystalMotion.new())
	for i in SAMPLES:
		axes.append(Vector2.from_angle((i+.5)*TAU/SAMPLES))
	mask.disable_3d = true
	mask.transparent_bg = true
	mask.size = Vector2i(960,540)
	mask.render_target_update_mode = SubViewport.UPDATE_DISABLED
	parent.add_child(mask)
	var plane := ColorRect.new()
	plane.size = mask.size
	material.shader = preload("res://arcade/helmet_light.gdshader")
	material.set_shader_parameter("rays",rays)
	material.set_shader_parameter("glow_radius",GLOW_RADIUS)
	material.set_shader_parameter("crystals",PackedVector2Array(CRYSTALS))
	plane.material = material
	mask.add_child(plane)

func command(key: int, now: float) -> bool:
	match key:
		KEY_F: lit = not lit
		KEY_G: wide = not wide
		KEY_H: deep = not deep
		KEY_U: ultraviolet = not ultraviolet
		KEY_V:
			if now-last_flash>=COOLDOWN:
				last_flash = now
		_: return false
	return true

func _cast(world, source: Vector2, row: int, maximum: float) -> void:
	for i in SAMPLES:
		var dir := axes[i]
		depths.set_pixel(i,row,Color(world.reach(source,dir,maximum),0,0))

func illuminated(s, p: Vector2, direct := false) -> bool:
	var edge := CORE if direct else (.50 if wide else .87)
	return lit and eye.distance_to(p)<reach and eye.direction_to(p).dot(direction)>=edge and s.world.clear_path(eye,p)

func sync(s, focus: Vector2, dt: float, target := Vector2.INF) -> void:
	mask.render_target_update_mode = SubViewport.UPDATE_ONCE
	var origin: Vector2 = s.pos+Vector2(.16*s.facing,.42)
	if dirty:
		for i in CRYSTALS.size():
			_cast(s.world,CRYSTALS[i],i+1,GLOW_RADIUS)
	if dirty or origin!=eye:
		eye = origin
		_cast(s.world,eye,0,10.)
		rays.update(depths)
		dirty = false
	direction = s.aim
	if target.is_finite() and s.pos.distance_to(target)>.7:
		direction = eye.direction_to(target)
	reach = s.belt.lamp_range(3 if deep else 0)
	for i in CRYSTALS.size():
		var p: Vector2 = CRYSTALS[i]
		var threshold := 2.8 if withdrawn[i] else 2.3
		withdrawn[i] = s.pos.distance_to(p)<threshold and s.world.clear_path(s.pos,p)
		var hide: bool = withdrawn[i] or (i==MIMIC and illuminated(s,p,true))
		clusters[i].advance(hide,dt)
		power[i] = clusters[i].power
	material.set_shader_parameter("crystal_power",power)
	material.set_shader_parameter("focus",focus)
	material.set_shader_parameter("pilot",s.pos)
	material.set_shader_parameter("eye",eye)
	material.set_shader_parameter("aim",direction)
	material.set_shader_parameter("lit",lit)
	material.set_shader_parameter("reach",reach)
	material.set_shader_parameter("edge",.50 if wide else .87)
	material.set_shader_parameter("uv_filter",ultraviolet and lit)
	material.set_shader_parameter("flash",1.-smoothstep(.06,FLASH_SECONDS,s.time-last_flash))

func _cluster(h, i: int) -> void:
	var p: Vector2 = CRYSTALS[i]
	if h.s.world.solid(p):
		return
	var base: Vector2 = h.screen(p)+Vector2(0,16)
	var motion := clusters[i]
	h.halo(base-Vector2(0,15),78.,Color(.58,.14,1.,.7*motion.power))
	for j in 3:
		var root := base+Vector2((j-1)*8,0)
		var height := motion.heights[j]
		if height<1.:
			continue
		var tip := root+Vector2((j-1)*10*minf(1.,height/CrystalMotion.HEIGHTS[j]),-height)
		var knee := root.lerp(tip,.7)
		var side := Vector2(6,0)
		h.fill_shape([root-side,knee-side,tip,root],Color("8757fc"))
		h.fill_shape([root,knee,tip,knee+side,root+side],Color("d886ff"))
		h.fill_shape([knee-side,tip,knee+side,knee],Color("fff0ff"))
	h.fill_shape([base+Vector2(-21,2),base+Vector2(-10,-5),base+Vector2(12,-4),base+Vector2(18,3)],Color("442f78"))
	if i==MIMIC and ultraviolet and illuminated(h.s,p):
		for j in 5:
			h.disc(base+Vector2((j-2)*6,abs(j-2)*2-6),2.6,Color("65fff0"))

func draw(h) -> void:
	if not eye.is_finite():
		return
	for i in CRYSTALS.size():
		_cluster(h,i)
	if ultraviolet and lit:
		for i in 16:
			var p := Vector2(-1.+i*.47,-4.6+.12*sin(i*.7))
			if illuminated(h.s,p):
				var point: Vector2 = h.screen(p)+Vector2(0,4 if i%2 else -4)
				h.halo(point,12,Color("42ffce95"))
				h.disc(point,2.4,Color("7dffce"))
				h.disc(point+Vector2(4,-2),1.6,Color("dcffef"))
	h.draw_texture_rect(mask.get_texture(),Rect2(0,0,1280,720),false)
	# Keep the tiny chips readable even as their own light goes out.
	for i in clusters.size():
		if not h.s.world.solid(CRYSTALS[i]):
			clusters[i].debris(h,h.screen(CRYSTALS[i])+Vector2(0,16))
	if h.paused or h.in_transit or h.s.ended:
		return
	var wait := maxf(0.,last_flash+COOLDOWN-h.s.time)
	var labels := ["F   Torcia","G   Grandangolo","H   Profondità","U   Ultravioletto","V   Flash" if wait<=0. else "V   %.1f s"%wait]
	var active := [lit,wide,deep,ultraviolet,wait<=0.]
	for i in labels.size():
		var rect := Rect2(255+155*i,604,148,34)
		h.box(rect,9,Color("164c60") if active[i] else Color("10192e"))
		h.title(labels[i],rect.get_center(),14,Color("82ffea") if active[i] else Color("b1bdd4"))
