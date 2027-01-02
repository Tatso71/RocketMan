extends Node3D
## Distant silk is purely scenic. Attach every piece to a real ceiling.
var _threads: Dictionary[Vector2i,Sprite3D] = {}

func setup(world) -> void:
	var web := _woven_web()
	var pod := _cocoon()
	for spec in [Vector3i(-15,-2,0),Vector3i(6,-7,0),Vector3i(-5,-6,0),Vector3i(14,-12,0),
			Vector3i(-10,-1,1),Vector3i(-8,-1,2),Vector3i(-5,-1,3),Vector3i(9,-1,1),
			Vector3i(14,-2,3),Vector3i(-8,-6,2),Vector3i(0,-7,1),Vector3i(3,-7,2),Vector3i(12,-6,2),
			Vector3i(-6,-12,2),Vector3i(2,-11,3),Vector3i(4,-11,1)]:
		var cell := Vector2i(spec.x,spec.y)
		var thread := Sprite3D.new()
		thread.texture = web if not spec.z else pod
		thread.pixel_size = .0063 if not spec.z else .0036+.0006*spec.z
		if spec.z==0:
			var depth := 1
			while depth<5 and not world.cells.has(cell+Vector2i.UP*depth):
				depth += 1
			thread.scale.y = (depth-.67)/(462.*thread.pixel_size)
		thread.position = Vector3(spec.x+.5,spec.y+.12,-1.86)
		thread.offset.y = -thread.texture.get_height()*.5
		thread.flip_h = posmod(hash(cell),2)==0
		thread.modulate.a = .75 if not spec.z else .87
		add_child(thread)
		_threads[cell] = thread
	refresh(world)

func refresh(world) -> void:
	for cell in _threads:
		_threads[cell].visible = not world.silk_eggs.has(cell+Vector2i.UP) and world.cells.has(cell) and not world.cells.has(cell+Vector2i.UP)

func _texture(svg: String) -> Texture2D:
	var img := Image.new()
	img.load_svg_from_string(svg+"</svg>")
	img.fix_alpha_edges()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _cocoon() -> Texture2D:
	var svg := '<svg width="180" height="486" xmlns="http://www.w3.org/2000/svg"><defs><radialGradient id="a" cx=".35" cy=".35"><stop stop-color="#fffae2"/><stop offset="1" stop-color="#91ad8e"/></radialGradient></defs>'
	svg += '<path d="M90 0V242" stroke="#fffeda" stroke-width="4"/><path d="M90 229C90 282 20 321 27 399C35 490 149 490 153 399C159 320 90 282 90 229Z" fill="url(#a)" fill-opacity=".72" stroke="#fffedd" stroke-width="4"/>'
	for i in 12:
		svg += '<ellipse cx="90" cy="%d" rx="%d" ry="76" transform="rotate(%d 90 375)" fill="none" stroke="#fffddb" stroke-width="3" opacity=".65"/>'%[353+5*i,29+i%4*7,-31+i*6]
	return _texture(svg)

func _woven_web() -> Texture2D:
	var svg := '<svg width="800" height="462" xmlns="http://www.w3.org/2000/svg"><g stroke="#eafbd9" stroke-linecap="round" fill="none">'
	var center := Vector2(427,218)
	var points: Array[Vector2] = []
	for i in 14:
		var a := i*TAU/14.
		var ray := Vector2(1.34*cos(a),sin(a))
		var p := center + ray*(172.+23.*sin(i*2.7))
		points.append(p)
		var end := p
		if i in [2,5,9,12]:
			end += ray*((462.-p.y if ray.y>0 else -p.y)/ray.y)
		svg += '<path d="M427 218L%d %d" stroke-width="2.7"/>'%[end.x,end.y]
	for j in 7:
		var t := .09+.91*pow((j+1.)/7.,1.4)
		for i in points.size():
			var p := center.lerp(points[i-1],t)
			var q := center.lerp(points[i],t)
			var k := center.lerp((p+q)*.5,.87)
			svg += '<path d="M%d %dQ%d %d %d %d" stroke-width="2.35"/>'%[p.x,p.y,k.x,k.y,q.x,q.y]
			if posmod(i*2+j,9)==0:
				svg += '<circle cx="%d" cy="%d" r="3" fill="#ffffec"/>'%[p.x,p.y]
	return _texture(svg+"</g>")

# Render the fine strands behind the 3D pilot. Cache the static nest at rest.
var nests := {}
var remains := {}

# Keep dead mothers in front of their webs but behind the actual terrain mesh.
# Only the body goes into this viewport. The feeding brood stays in the playfield.
class Carcass extends Node2D:
	const SCALE := 112.
	const SIZE := 448
	var s
	var net
	var glow := GradientTexture2D.new()

	func _ready() -> void:
		glow.fill = GradientTexture2D.FILL_RADIAL
		glow.fill_from = Vector2(.5,.5)
		glow.fill_to = Vector2(1.,.5)
		glow.gradient = Gradient.new()
		glow.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.22),Color.TRANSPARENT])

	func screen(point: Vector2) -> Vector2:
		return Vector2.ONE*(SIZE*.5)+(point-net.mother.pos)*Vector2(SCALE,-SCALE)

	func halo(point: Vector2,radius: float,tint: Color) -> void:
		draw_texture_rect(glow,Rect2(point-Vector2.ONE*radius,Vector2.ONE*radius*2.),false,tint)

	func _draw() -> void:
		preload("res://arcade/concordia/widow_art.gd").draw(self,net,true)

func sync_remains(s,web) -> void:
	if not remains.has(web):
		var viewport := SubViewport.new()
		viewport.disable_3d = true
		viewport.transparent_bg = true
		viewport.size = Vector2i.ONE*Carcass.SIZE
		add_child(viewport)
		var painter := Carcass.new()
		painter.s = s
		painter.net = web
		viewport.add_child(painter)
		var card := Sprite3D.new()
		card.texture = viewport.get_texture()
		card.pixel_size = 1./Carcass.SCALE
		add_child(card)
		remains[web] = [card,viewport,painter]
	var nodes: Array = remains[web]
	var m = web.mother
	nodes[0].position = Vector3(m.pos.x,m.pos.y,-.85)
	if not m.feast_done or nodes[1].render_target_update_mode==SubViewport.UPDATE_WHEN_VISIBLE:
		nodes[1].render_target_update_mode = SubViewport.UPDATE_ONCE
		nodes[2].queue_redraw()


var egg_threads := {}

# Anchor the upper end inside the ceiling. The terrain masks the attachment
# along its actual mesh, including uneven edges and overhangs.
func bind_egg_threads(s) -> void:
	if s.silk_eggs.is_empty():
		return
	var silk := _texture('<svg width="64" height="320" xmlns="http://www.w3.org/2000/svg"><path d="M32 0V286" stroke="#deceaf" stroke-width="5"/><path d="M32 40Q30 201 9 289M32 40Q34 201 55 289" fill="none" stroke="#ad9e83" stroke-width="3"/>')
	for egg in s.silk_eggs:
		var thread := Sprite3D.new()
		thread.texture = silk
		thread.pixel_size = 1./256.
		thread.offset.y = -120.
		thread.position = Vector3(egg.anchor.x,egg.anchor.y,-1.45)
		add_child(thread)
		egg_threads[egg] = thread


func bind_nests(s) -> void:
	bind_egg_threads(s)
	for web in s.webs:
		var viewport := SubViewport.new()
		viewport.disable_3d = true
		viewport.transparent_bg = true
		# Include the outer silk strands beyond the three-cell nest.
		viewport.size = (web.area.size+Vector2i(2,1))*112
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(viewport)
		var painter := Node2D.new()
		viewport.add_child(painter)
		var center := Vector2(viewport.size)*.5
		painter.draw.connect(func(): web.draw(painter,center,112.,s.time,Color.WHITE))
		var card := Sprite3D.new()
		card.texture = viewport.get_texture()
		card.modulate = web.silk_color()
		card.pixel_size = 1./112.
		card.position = Vector3(web.hub.x,web.hub.y,-1.45)
		add_child(card)
		nests[web] = [card,viewport,painter,false]

func sync_nests(s) -> void:
	for egg in egg_threads:
		var thread: Sprite3D = egg_threads[egg]
		thread.visible = egg.hp>0
		thread.rotation.z = egg.angle
	for web in nests.keys():
		var nodes: Array = nests[web]
		if remains.has(web) and (not s.webs.has(web) or web.mother.hp>0):
			remains[web][0].queue_free()
			remains[web][1].queue_free()
			remains.erase(web)
		if not s.webs.has(web):
			nodes[0].queue_free()
			nodes[1].queue_free()
			nests.erase(web)
			continue
		if web.mother.hp==0:
			sync_remains(s,web)
		nodes[0].modulate = web.silk_color()
		if web.held or nodes[3]:
			nodes[3] = web.held
			nodes[1].render_target_update_mode = SubViewport.UPDATE_ONCE
			nodes[2].queue_redraw()
