extends RefCounted

const SAMPLES := 768
const Design = preload("res://arcade/editor/map_design.gd")
var trial := false
var enabled := false
var sources: Array[Vector2] = []
var mimics := {}
var visible: Array[int] = []
var glows: SubViewport
var lamps := {}
var revision := 0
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
var withdrawn: Array[bool] = []
const CrystalMotion = preload("res://arcade/crystal_motion.gd")
var clusters: Array[CrystalMotion] = []

var reach := 5.2
var mask: SubViewport
var material := ShaderMaterial.new()
var depths := Image.create(SAMPLES,1,false,Image.FORMAT_RF)
var rays := ImageTexture.create_from_image(depths)

func setup(parent: Node, world) -> void:
	enabled = world.darkness>0
	lit = enabled
	for c: Vector2i in world.crystals:
		if world.crystals[c]==Design.MIMIC:
			mimics[sources.size()] = true
		sources.append(Vector2(c)+Vector2(.5,.3))
	for i in sources.size():
		withdrawn.append(false)
		clusters.append(CrystalMotion.new())
	if not enabled:
		return
	mask = SubViewport.new()
	glows = SubViewport.new()
	glows.disable_3d = true
	glows.size = Vector2i(640,360)
	glows.transparent_bg = true
	glows.render_target_update_mode = SubViewport.UPDATE_DISABLED
	parent.add_child(glows)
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
	material.set_shader_parameter("ambient_darkness",world.darkness*.01)
	material.set_shader_parameter("glows",glows.get_texture())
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

# Draw each visible halo once in a small light buffer. The full-screen pass
# samples it once regardless of how many crystals the map contains.
func _glow(world, i: int, focus: Vector2) -> void:
	var lamp: ColorRect = lamps.get(i)
	if not lamp:
		lamp = ColorRect.new()
		lamp.size = Vector2.ONE*GLOW_RADIUS*2.*glows.size.y/12.6
		lamp.material = ShaderMaterial.new()
		lamp.material.shader = preload("res://arcade/crystal_glow.gdshader")
		lamp.material.set_shader_parameter("radius",GLOW_RADIUS)
		glows.add_child(lamp)
		lamps[i] = lamp
	if lamp.get_meta("revision",-1)!=revision:
		var shadow := Image.create(256,1,false,Image.FORMAT_RF)
		for j in 256:
			var dir := axes[3*j+1]
			shadow.set_pixel(j,0,Color(world.reach(sources[i],dir,GLOW_RADIUS),0,0))
		lamp.material.set_shader_parameter("shadow",ImageTexture.create_from_image(shadow))
		lamp.set_meta("revision",revision)
	lamp.position = (Vector2(glows.size)-lamp.size)*.5+(sources[i]-focus)*Vector2(1,-1)*glows.size.y/12.6
	lamp.material.set_shader_parameter("power",clusters[i].power)
	lamp.show()

func illuminated(s, p: Vector2, direct := false) -> bool:
	var edge := CORE if direct else (.50 if wide else .87)
	return lit and eye.distance_to(p)<reach and eye.direction_to(p).dot(direction)>=edge and s.world.clear_path(eye,p)

func sync(s, focus: Vector2, dt: float, target := Vector2.INF, lens := Vector2.INF) -> void:
	var origin: Vector2 = s.pos+Vector2(.16*s.facing,.42)
	if lens.is_finite():
		var axis: Vector2 = s.pos.direction_to(lens)
		var gap: float = s.world.reach(s.pos,axis,s.pos.distance_to(lens))
		origin = s.pos+axis*maxf(0.,gap-.015)
	if enabled:
		mask.render_target_update_mode = SubViewport.UPDATE_ONCE
		glows.render_target_update_mode = SubViewport.UPDATE_ONCE
		if dirty:
			revision += 1
		if dirty or origin!=eye:
			for i in SAMPLES:
				depths.set_pixel(i,0,Color(s.world.reach(origin,axes[i],10.),0,0))
			rays.update(depths)
		for i in visible:
			lamps[i].hide()
	eye = origin
	dirty = false
	visible.clear()
	direction = s.aim
	if target.is_finite() and s.pos.distance_to(target)>.7:
		direction = eye.direction_to(target)
	reach = s.belt.lamp_range(3 if deep else 0)
	var bounds := Rect2(focus-Vector2(11.2,6.3),Vector2(22.4,12.6)).grow(GLOW_RADIUS)
	for i in sources.size():
		var p := sources[i]
		if not bounds.has_point(p) or s.world.solid(p):
			continue
		visible.append(i)
		var threshold := 2.8 if withdrawn[i] else 2.3
		withdrawn[i] = s.pos.distance_to(p)<threshold and s.world.clear_path(s.pos,p)
		var mimic := mimics.has(i)
		var hide: bool = withdrawn[i] or (enabled and mimic and illuminated(s,p,true))
		if hide and not trial and dt>0. and bounds.grow(-GLOW_RADIUS).has_point(p):
			s.album.record(Design.MIMIC if mimic else Design.CRYSTAL,s.world.planet)
		clusters[i].advance(hide,dt)
		if enabled:
			_glow(s.world,i,focus)
	if not enabled:
		return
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
	var p: Vector2 = sources[i]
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
	if mimics.has(i) and ultraviolet and illuminated(h.s,p):
		for j in 5:
			h.disc(base+Vector2((j-2)*6,abs(j-2)*2-6),2.6,Color("65fff0"))

func draw(h) -> void:
	if not eye.is_finite():
		return
	for i in visible:
		_cluster(h,i)
	if trial and ultraviolet and lit:
		for i in 16:
			var p := Vector2(-1.+i*.47,-4.6+.12*sin(i*.7))
			if illuminated(h.s,p):
				var point: Vector2 = h.screen(p)+Vector2(0,4 if i%2 else -4)
				h.halo(point,12,Color("42ffce95"))
				h.disc(point,2.4,Color("7dffce"))
				h.disc(point+Vector2(4,-2),1.6,Color("dcffef"))
	if enabled:
		h.draw_texture_rect(mask.get_texture(),Rect2(0,0,1280,720),false)
	# Keep the tiny chips readable even as their own light goes out.
	for i in visible:
		if not h.s.world.solid(sources[i]):
			clusters[i].debris(h,h.screen(sources[i])+Vector2(0,16))
	if not enabled or h.paused or h.in_transit or h.s.ended:
		return
	var wait := maxf(0.,last_flash+COOLDOWN-h.s.time)
	var labels := ["F   Torcia","G   Grandangolo","H   Profondità","U   Ultravioletto","V   Flash" if wait<=0. else "V   %.1f s"%wait]
	var active := [lit,wide,deep,ultraviolet,wait<=0.]
	for i in labels.size():
		var rect := Rect2(255+155*i,604,148,34)
		h.box(rect,9,Color("164c60") if active[i] else Color("10192e"))
		h.title(labels[i],rect.get_center(),14,Color("82ffea") if active[i] else Color("b1bdd4"))
