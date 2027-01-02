extends Control
## A metre-gridded top-down editing surface. The simulation has Y pointing up.
signal painted(cell: Vector2i, first: bool, point: Vector2, snap: bool)
signal zoom_changed(pixels_per_metre: float)
signal stroke_finished
signal cursor_changed(cell: Vector2i)
const Belt = preload("res://arcade/belt.gd")
const Slabs = preload("res://arcade/rock/slab_tiles.gd")
var backdrop := Node2D.new()
var slabs := Node2D.new()
var _slab_finish := ""
const Map = preload("res://arcade/burrow.gd")
const VentArt = preload("res://arcade/cast/cirripede.gd")
const Lapilli = preload("res://arcade/lapilli.gd")
const Hazard = preload("res://arcade/hazard.gd")
const Visuals = preload("res://arcade/editor/visual_catalog.gd")
const Rocks = preload("res://assets/terrain/rock-atlas-v1.png")
const Blobs = preload("res://arcade/blobs.gd")
const Fungi = preload("res://arcade/electric_fungi.gd")
const COLORS := {
	0:Color("101c30"),1:Color("a06440"),2:Color("746b69"),3:Color("29b9dc"),
	4:Color("84c845"),5:Color("293f61"),6:Color("895b54"),7:Color("b8a698"),
	8:Color("736749"),9:Color("b672a2"),10:Color("e2d6c3"),11:Color("529ed5")
}
var world
var scale_px := 10.
var offset := Vector2.ZERO
const Jet = preload("res://arcade/sand_jet.gd")
const NO_SELECTION := Vector2i(-999,-999)
var sand_selected := NO_SELECTION
var worm_selected := Vector2.INF
var sand_tools_active := false
var sand_brush := false
var sand_preview := Vector3i(0,10,2)
var hover := Vector2i(-999,-999)
var painting := false
var panning := false
var pan_mode := false
var pan_button := MOUSE_BUTTON_NONE
var space_held := false
var previous := Vector2i.ZERO
var last_tuft := Vector2.ZERO
var grid := true
var show_objects := true
var brush_radius := 0
var steel_brush := 0
const Flora = preload("res://arcade/cast/duna_wetland.gd")
const Wetland = Flora.Wetland
var plant_factor := 1.
var flora_eraser := false
var grass_eraser := false
var brush_icon := ""
var rail_errors := {}
var bat_count := Hazard.Colony.COUNT
var liquid_preview: Array[Vector2i]=[]
var preview_volume:=1.0
var preview_fill:=false
var liquid_tint:=Color.WHITE
var gem_brush := false
var snap_gems := false
var brush_tint := Color.WHITE
var hover_point := Vector2.INF
var detail := true
var fit_px := 10.
var protected := {}
var flowers := {}
var preview_flower: Hazard.Spore
var hazard_links: Array[Vector2i] = []

func _ready() -> void:
	backdrop.show_behind_parent = true
	add_child(backdrop)
	backdrop.draw.connect(_draw_backdrop)
	backdrop.add_child(slabs)
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://arcade/editor/slab_preview.gdshader")
	slabs.material = finish
	slabs.draw.connect(_draw_slabs)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	resized.connect(func(): queue_redraw())

func fit() -> void:
	if world==null or size.x<=0.:
		return
	var left: int = world.PRACTICE_LEFT if world.practice_world else world.LEFT
	var right: int = world.PRACTICE_RIGHT+1 if world.practice_world else world.RIGHT
	var bottom: int = -9 if world.practice_world else world.BOTTOM
	if world.planet=="Duna":
		bottom = -17
		for cell: Vector2i in world.cells:
			bottom = mini(bottom,cell.y)
	var extent := Vector2(right-left,world.CEILING-bottom)
	scale_px = maxf(2.,minf((size.x-64.)/extent.x,(size.y-52.)/extent.y))
	offset = size*.5-Vector2((left+right)*.5,-(bottom+world.CEILING)*.5)*scale_px
	fit_px = scale_px
	zoom_changed.emit(scale_px)
	queue_redraw()

func to_screen(p: Vector2) -> Vector2:
	return offset+Vector2(p.x,-p.y)*scale_px

func cell_rect(c: Vector2i) -> Rect2:
	return Rect2(to_screen(Vector2(c)+Vector2(0,1)),Vector2.ONE*scale_px)

func cell_at(p: Vector2) -> Vector2i:
	var v := world_at(p)
	return Vector2i(v.floor())

func world_at(p: Vector2) -> Vector2:
	return (p-offset)/scale_px*Vector2(1,-1)

func zoom_at(pos: Vector2, factor: float) -> void:
	var next := clampf(scale_px*factor,2.,240.)
	offset = pos-(pos-offset)*next/scale_px
	scale_px = next
	zoom_changed.emit(scale_px)
	queue_redraw()

func set_pan_mode(value: bool) -> void:
	pan_mode = value
	mouse_default_cursor_shape = Control.CURSOR_DRAG if pan_mode or space_held else Control.CURSOR_CROSS
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey:
		return
	if event.keycode==KEY_SHIFT:
		queue_redraw()
		return
	if event.keycode!=KEY_SPACE:
		return
	var over := Rect2(Vector2.ZERO,size).has_point(get_local_mouse_position())
	if over or space_held:
		space_held = event.pressed
		set_pan_mode(pan_mode)
		get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMagnifyGesture:
		zoom_at(event.position,event.factor)
		accept_event()
		return
	if event is InputEventPanGesture:
		offset -= event.delta*24.
		queue_redraw()
		accept_event()
		return
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_LEFT,MOUSE_BUTTON_WHEEL_RIGHT]:
			var horizontal: bool = event.button_index in [MOUSE_BUTTON_WHEEL_LEFT,MOUSE_BUTTON_WHEEL_RIGHT]
			var positive: bool = event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_LEFT]
			if horizontal or (OS.get_name()=="macOS" and not (event.meta_pressed or event.ctrl_pressed)):
				var amount := (36. if positive else -36.)*maxf(.2,event.factor)
				offset += Vector2(amount,0) if horizontal else Vector2(0,amount)
				queue_redraw()
			else:
				zoom_at(event.position,1.18 if positive else 1./1.18)
		elif event.button_index==pan_button and not event.pressed:
			panning = false
			pan_button = MOUSE_BUTTON_NONE
			set_pan_mode(pan_mode)
		elif event.pressed and (event.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE] or
				(event.button_index==MOUSE_BUTTON_LEFT and (pan_mode or space_held or Input.is_key_pressed(KEY_SPACE)))):
			panning = true
			pan_button = event.button_index
			mouse_default_cursor_shape = Control.CURSOR_DRAG
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				painting = true
				previous = cell_at(event.position)
				last_tuft = world_at(event.position)
				painted.emit(previous,true,last_tuft,event.shift_pressed)
			elif painting:
				painting = false
				stroke_finished.emit()
		accept_event()
	elif event is InputEventMouseMotion:
		if panning:
			offset += event.relative
		hover = cell_at(event.position)
		hover_point = world_at(event.position)
		cursor_changed.emit(hover)
		if not panning and painting and brush_icon==Visuals.GRASS:
			# Space the stroke from the first click, independent of grid seams and mouse speed.
			const SPACING := .79
			if hover.y!=floori(last_tuft.y):
				last_tuft = hover_point
				painted.emit(hover,false,last_tuft,false)
			else:
				var count := floori(absf(hover_point.x-last_tuft.x)/SPACING)
				var step := signf(hover_point.x-last_tuft.x)*SPACING
				for i in count:
					last_tuft.x += step
					painted.emit(Vector2i(last_tuft.floor()),false,last_tuft,false)
			previous = hover
		elif not panning and painting and hover!=previous:
			var steps := maxi(absi(hover.x-previous.x),absi(hover.y-previous.y))
			for i in range(1,steps+1):
				var point := Vector2i(Vector2(previous).lerp(Vector2(hover),float(i)/steps).round())
				var at := Vector2(point)+Vector2(.5,.5)
				if grass_eraser:
					at.x = point.x+fposmod(hover_point.x,1.)
				painted.emit(point,false,at,false)
			previous = hover
		queue_redraw()
		accept_event()

func _world_rect(rect: Rect2) -> Rect2:
	return Rect2(to_screen(Vector2(rect.position.x,rect.end.y)),rect.size*scale_px)

func _marker(p: Vector2, color: Color, shape: String) -> void:
	var at := to_screen(p)
	var r := clampf(scale_px*.34,2.,16.)
	if shape=="diamond":
		draw_colored_polygon(PackedVector2Array([at+Vector2(0,-r),at+Vector2(r*.75,0),at+Vector2(0,r),at-Vector2(r*.75,0)]),color)
	else:
		draw_circle(at,r,color)
		draw_arc(at,r,0,TAU,16,Color("111a2b"),1.,true)

static func sprite(id: String) -> Texture2D:
	return Visuals.texture(id)

func _icon(p: Vector2, id: String, diameter: float, tint := Color.WHITE) -> void:
	var texture := sprite(id)
	if texture==null:
		return
	var center := to_screen(p)
	draw_texture_rect(texture,Rect2(center-Vector2.ONE*diameter*.5,Vector2.ONE*diameter),false,tint)

func _flora(at: Vector2, kind: String, tint := Color.WHITE, factor := 1.) -> void:
	var size := Vector2(1.,.35)
	var tex := sprite(kind)
	if kind==Visuals.GRASS and world.planet in ["Vulcania","Concordia"]:
		tex = Flora.gravel(at) if world.planet=="Vulcania" else Flora.Concordia.crop(Flora.Concordia.GRASS)
		size.x = Flora.Concordia.TUFT_WIDTH if world.planet=="Concordia" else 1.
		size.y = size.x*tex.get_height()/float(tex.get_width())
	if kind in Wetland.CRYSTALS:
		size = Vector2.ONE*2.4*factor
		draw_texture_rect(tex,Rect2(to_screen(at+Vector2(-1.2,1.92)*factor),size*scale_px),false,tint)
		return
	if kind!=Visuals.GRASS:
		size.x = Flora.width_for(kind)*factor
		size.y = size.x*tex.get_height()/tex.get_width()*Flora.height_factor(kind)
	var anchor := .94 if kind==Visuals.GRASS or kind in Flora.PLANTS or kind in Flora.Concordia.SPECIES else .90
	var rect := Rect2(to_screen(at-Vector2(.5*size.x,-anchor*size.y)),size*scale_px)
	if kind!=Visuals.GRASS and hash(at)%2==0:
		rect.size.x *= -1.
	draw_texture_rect(tex,rect,false,tint)

func _gem(p: Vector2, kind: String) -> void:
	var color: Color = Blobs.COLORS.get(kind,Color("f7c748") if kind=="gold" else Color("4deaff"))
	if not detail or scale_px<18.:
		_marker(p,color,"diamond")
		return
	var r := clampf(scale_px*.28,5.,34.)
	_icon(p,"blue_diamond" if kind=="blue" else "blob_"+kind,r*2.)

func _rock(rect: Rect2, cell: Vector2i, material: int) -> void:
	var ash: bool = world.practice_world and material in [Map.DIRT,Map.STONE]
	var base: Color = COLORS.get(material,Color.WHITE)
	if world.planet=="Concordia" and material in [Map.STONE,Map.DIRT]:
		base = Color("29544b" if material==Map.STONE else "739984")
	if ash:
		base = Slabs.ASH_HARD if material==Map.STONE else Slabs.ASH_SOFT
	draw_rect(rect,base)
	if not detail or scale_px<17. or material==Map.LANDING_PAD:
		return
	var variant := posmod(hash(cell),4)
	var alpha := smoothstep(17.,36.,scale_px)
	if material==Map.BRECCIA:
		var breccia := Visuals.breccia_texture(world.planet,world.practice_world,variant)
		if breccia:
			draw_texture_rect(breccia,rect,false,Color(1.,1.,1.,alpha))
		return
	var row := 0
	if material in [Map.STONE,Map.COMPACT] or world.practice_world:
		row = 1
	elif material==Map.CORE or world.planet=="Abisso":
		row = 2
	elif material in [Map.ROOTS,Map.SPORES] or world.planet=="Nox":
		row = 3
	var tile_size := Vector2(Rocks.get_size())/4.
	var source := Rect2(Vector2(variant,row)*tile_size+Vector2.ONE*3.,tile_size-Vector2.ONE*6.)
	var tint := Color(1.,1.,1.,alpha)
	if world.planet=="Concordia" and material in [Map.STONE,Map.DIRT]:
		source.position.y = tile_size.y+3.
		tint = Color(base.r*1.65,base.g*1.65,base.b*1.65,alpha)
	elif ash:
		tint = Color(base.r*1.52,base.g*1.52,base.b*1.52,alpha)
	elif material==Map.CORE:
		tint = Color(.72,.79,1.,alpha)
	draw_texture_rect_region(Rocks,rect,source,tint)
	if Map.ORES.has(material):
		draw_rect(rect,Color(COLORS[material],.22*alpha))
		_gem(Vector2(cell)+Vector2(.5,.5),Map.ORES[material])
		draw_rect(rect,Color(COLORS[material],.7),false,maxf(1.,scale_px*.035))

func _steel(rect: Rect2, finish: int, alpha := 1.) -> void:
	if detail and scale_px>=12.:
		draw_texture_rect(Visuals.steel_texture(finish),rect,false,Color(1.,1.,1.,alpha))
	else:
		var color := Color("928f93") if Map.STEEL_WIDTH[finish]>1 else Color("cbc1b7")
		draw_rect(rect,Color(color,alpha))
		if scale_px>=5. and finish!=Map.Steel.PLATE:
			draw_rect(rect.grow(-scale_px*.29),Color(Color("444050") if finish==Map.Steel.GRILLE else Color("a05026"),alpha))

func refresh_hazards() -> void:
	flowers.clear()
	hazard_links.clear()
	if world==null:
		return
	var field := Fungi.new(world.electric_caps)
	hazard_links.assign(field.preview_links(world))
	queue_redraw()

func _colony(at: Vector2, count: int, tint := Color.WHITE) -> void:
	var art := sprite("hazard:"+Hazard.BAT)
	var extent := Vector2(.42,.8)*scale_px
	for i in count:
		var p := to_screen(at+Hazard.Colony.slot(i,count))
		draw_texture_rect(art,Rect2(p-extent*.5,extent),false,tint)

func _rail(p: Vector2, kind: String, preview := false) -> void:
	var half := Hazard.Welder.RADIUS+.5
	var tint := Color("e59958")
	if preview:
		tint = Color("74f5d2") if rail_errors.is_empty() else Color("ffad66")
		var area := _world_rect(Rect2(p-Vector2(half,1.),Vector2(half*2.,1.)))
		draw_rect(area,Color(tint,.16))
		draw_rect(area,tint,false,2.)
		for cell: Vector2i in rail_errors:
			draw_rect(cell_rect(cell),Color("ff425574"))
			draw_rect(cell_rect(cell),Color("ff8592"),false,1.5)
	var start := to_screen(p+Vector2(-half,-.17))
	var end := to_screen(p+Vector2(half,-.17))
	draw_line(start,end,tint,maxf(2.,scale_px*.09))
	for at: Vector2 in [start,end]:
		draw_circle(at,maxf(2.,scale_px*.075),tint)
	_icon(p-Vector2(0,.5),"hazard:"+kind,maxf(9.,scale_px*.9),Color(1.,1.,1.,.72 if preview else 1.))

func _flower(at: Vector2, preview := false) -> void:
	var plant: Hazard.Spore
	if preview:
		if not preview_flower or preview_flower.center!=at:
			preview_flower = Hazard.Spore.new(at)
		plant = preview_flower
	else:
		if not flowers.has(at):
			flowers[at] = Hazard.Spore.new(at)
		plant = flowers[at]
	var tint := Color("bd74e4",.65 if preview else 1.)
	if scale_px>6.:
		for i in plant.roots.size():
			var line := PackedVector2Array()
			for v in plant.roots[i]:
				line.append(to_screen(v))
			draw_polyline(line,tint,maxf(1.,scale_px*.065),true)
			for j in plant.beads[i]:
				if plant.exposed(world,plant.roots[i][j]):
					if scale_px>=32.:
						for k in 5:
							draw_circle(line[j]+Vector2.from_angle(k*TAU/5.)*scale_px*.093,scale_px*.06,Color("cd93ff"))
					draw_circle(line[j],maxf(1.,scale_px*.065),Color.WHITE)
	_icon(at,"hazard:"+Hazard.Spore.NAME,maxf(9.,scale_px*Hazard.Spore.SIZE),Color(1.,1.,1.,tint.a))

func _hazards() -> void:
	for edge in hazard_links:
		if edge.x>=world.electric_caps.size() or edge.y>=world.electric_caps.size():
			continue
		var a: Vector2 = world.electric_caps[edge.x]
		var b: Vector2 = world.electric_caps[edge.y]
		draw_dashed_line(to_screen(a),to_screen(b),Color("ad78ffb5"),maxf(1.,scale_px*.035),maxf(3.,scale_px*.15),true,true)
	for p: Vector2 in world.electric_caps:
		if detail and scale_px>=18.:
			_icon(p,Visuals.ELECTRIC_FUNGUS,clampf(scale_px*1.65,14.,210.))
		else:
			_marker(p,Color("d4a0ff"),"circle")
	for cell: Vector2i in world.vents:
		var data: Array=world.vents[cell]
		var normal:=Vector2(Hazard.Vent.NORMALS[data[0]])
		var size_px:=maxf(6.,scale_px*.9)
		var align:=VentArt.alignment(data[1])
		align.x.y *= -1.
		align.origin.y *= -scale_px
		var anchor:=to_screen(Vector2(cell)+Vector2(.5,.5)-normal*.5)
		var offset:=Vector2(.28 if data[1]==1 else .33,.1 if data[1]==0 else 0.)
		draw_set_transform_matrix(Transform2D(-normal.angle(),anchor)*align.translated_local(offset*size_px))
		draw_texture_rect(Visuals.texture("vent:"+str(data[1])),Rect2(Vector2.ONE*size_px*-.5,Vector2.ONE*size_px),false)
		draw_set_transform(Vector2.ZERO)
	for kind in world.hazard_positions:
		for p: Vector2 in world.hazard_positions[kind]:
			if kind==Lapilli.NAME:
				var radius := maxf(6.,scale_px*.63)
				for j in 9:
					var v := Vector2.from_angle(j*TAU/9.)
					var dot := to_screen(p)+v*radius
					draw_line(dot-v.orthogonal()*radius*.4,dot,Color("d85426"),maxf(1.,radius*.11),true)
					draw_circle(dot,radius*.14,Color("ffb43d"),true,-1.,true)
				_icon(p,"hazard:"+kind,radius*1.35)
				continue
			if kind==Hazard.Geode.NAME:
				_flora(p,Wetland.GEODES[0])
				_marker(p+Vector2(0,.6),Color("ff5935"),"diamond")
				continue
			if kind==Hazard.Flea.NAME:
				var diameter := maxf(12.,scale_px*.72)
				var ink := Color(Hazard.Flea.COLORS[world.flea_colors.get(p,0)])
				_icon(p,"hazard:"+kind,diameter)
				for x in [-.18,.18]:
					for y in [-.08,.20]:
						draw_circle(to_screen(p)+Vector2(x,y)*diameter,diameter*.085,ink)
				continue
			if kind==Hazard.Spore.NAME:
				continue
			if kind in Hazard.Welder.TYPES:
				_rail(p,kind)
				continue
			if kind==Hazard.BAT:
				_colony(p,world.roost(p).count)
				continue
			if kind in Hazard.Bloom.SIZES:
				var height := Hazard.Bloom.height(Hazard.Bloom.SIZES[kind])
				_icon(p+Vector2(0,height*.5),"hazard:"+kind,height*scale_px)
				continue
			if kind==Hazard.Worm.NAME:
				_icon(p-Vector2(0,.5),"hazard:"+kind,maxf(10.,scale_px*.97))
				continue
			if kind==Hazard.RUMBLE:
				_icon(p,"hazard:"+kind,maxf(10.,scale_px*.97))
				continue
			if kind==Hazard.LAVA:
				var mouth := p-Vector2(0,.01)
				var depth: float = .01+world.reach(mouth,Vector2.UP,mouth.y-world.BOTTOM)
				if depth>.01:
					var from := to_screen(p)
					var to := to_screen(p-Vector2(0,depth))
					draw_line(from,to,Color("ff64153c"),maxf(3.,scale_px*.84),true)
					draw_dashed_line(from,to,Color("ffb448c0"),maxf(1.,scale_px*.055),maxf(4.,scale_px*.22),true,true)
			if detail and scale_px>=18.:
				var icon_center := p if kind in [Hazard.MOTH,Hazard.Jelly.NAME] else p+Vector2(0,.45) if kind not in [Hazard.LAVA,Hazard.SCORPION,Hazard.LIANA] else p-Vector2(0,.5)
				_icon(icon_center,"hazard:"+kind,scale_px*3.2 if kind==Hazard.LIANA else clampf(scale_px*1.65,14.,210.))
			else:
				_marker(p,Color("ff6940") if kind==Hazard.LAVA else Color("ffaf48"),"circle")

func _draw_backdrop() -> void:
	backdrop.draw_rect(Rect2(Vector2.ZERO,size),Color("0b1321"))
	if world==null:
		return
	var left: int = world.PRACTICE_LEFT if world.practice_world else world.LEFT
	var right: int = world.PRACTICE_RIGHT+1 if world.practice_world else world.RIGHT
	var bottom: int = -9 if world.practice_world else world.BOTTOM
	var bounds := _world_rect(Rect2(left,bottom,right-left,world.CEILING-bottom))
	backdrop.draw_rect(bounds,Color("20304a"))
	backdrop.draw_rect(_world_rect(Rect2(left,bottom,right-left,-bottom)),COLORS[0])

func _draw_slabs() -> void:
	if world==null or not slabs.visible:
		return
	var regions := Slabs.regions(world.cells,Map.CORE)
	var visible := Rect2(Vector2.ZERO,size)
	for cell: Vector2i in regions:
		if not visible.intersects(cell_rect(cell)):
			continue
		var region: Rect2i = regions[cell]
		var bits := Slabs.mask(world.cells,cell,Map.CORE)
		var variation := float(posmod(hash(region.position),256))/255.
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		var uvs := PackedVector2Array()
		for local in Slabs.outline(bits,cell,world.cells):
			var at := Vector2(cell)+local
			points.append(to_screen(at))
			colors.append(Color(clampf(local.x,0.,1.),clampf(local.y,0.,1.),variation,bits/255.))
			uvs.append(Slabs.projection(region,at))
		slabs.draw_polygon(points,colors,uvs)

func _sand_path(anchor: Vector2i, settings: Vector3i, preview: bool) -> void:
	var jet := Jet.new(anchor,settings)
	var tint := Color("ffcd69") if not preview else Color("75ffff")
	if not jet.valid(world) or world.cells.has(anchor):
		tint = Color("ff7558")
	jet.trace(world.cells)
	draw_rect(_world_rect(jet.area),Color(tint,.6),false,1.)
	for i in ceili(jet.width+jet.offset):
		var zone := jet.strip(i)
		if zone.has_area():
			draw_rect(_world_rect(zone),Color(tint,.23))
			var a := to_screen(Vector2(jet.mouth.x,zone.position.y) if jet.axis.x else Vector2(zone.position.x,jet.mouth.y))
			var b := to_screen(Vector2(jet.mouth.x,zone.end.y) if jet.axis.x else Vector2(zone.end.x,jet.mouth.y))
			draw_line(a,b,Color("221526"),5.,true)
			draw_line(a,b,tint,2.5,true)
	var at := cell_rect(anchor).get_center()
	if anchor==sand_selected:
		draw_arc(at,clampf(scale_px*.43,4.,16.)+3.,0.,TAU,32,Color.WHITE,2.,true)
	var forward := Vector2(jet.axis.x,-jet.axis.y)
	var side := forward.orthogonal()
	var r := clampf(scale_px*.43,4.,16.)
	draw_circle(at,r,Color("221526"))
	draw_arc(at,r,0.,TAU,24,tint,1.5,true)
	draw_colored_polygon(PackedVector2Array([at+.75*r*forward,at-r*.5*forward+r*.58*side,at-r*.5*forward-r*.58*side]),tint)

const PLATE_COLORS := {0:Color("ffad54"),4:Color("ff7198")}

func _draw() -> void:
	backdrop.queue_redraw()
	if world==null:
		slabs.visible = false
		return
	var finish_id: String = "Cenere" if world.practice_world else world.planet
	slabs.visible = detail and Slabs.FINISHES.has(finish_id)
	if slabs.visible and finish_id!=_slab_finish:
		_slab_finish = finish_id
		var finish: Dictionary = Slabs.FINISHES[finish_id]
		for key in finish:
			slabs.material.set_shader_parameter(key,finish[key])
	if slabs.visible:
		slabs.queue_redraw()
	var left: int = world.PRACTICE_LEFT if world.practice_world else world.LEFT
	var right: int = world.PRACTICE_RIGHT+1 if world.practice_world else world.RIGHT
	var bottom: int = -9 if world.practice_world else world.BOTTOM
	var bounds := _world_rect(Rect2(left,bottom,right-left,world.CEILING-bottom))
	if show_objects:
		for at: Vector2 in world.hazard_positions.get(Hazard.Spore.NAME,[]):
			_flower(at)
	if brush_icon=="hazard:"+Hazard.Spore.NAME and hover.x!=-999 and not pan_mode and not panning and not space_held and not world.occupied(hover):
		_flower(Vector2(hover)+Vector2(.5,.5),true)
	var visible := Rect2(Vector2.ZERO,size)
	for c: Vector2i in world.cells:
		var rect := cell_rect(c)
		if not visible.intersects(rect):
			continue
		if not (slabs.visible and world.cells[c]==Map.CORE):
			_rock(rect,c,world.cells[c])
	for c: Vector2i in world.steel:
		var rect := cell_rect(c)
		rect.size.x *= Map.STEEL_WIDTH[world.steel[c]]
		if visible.intersects(rect):
			_steel(rect,world.steel[c])
	for c: Vector2i in world.liquid.water:
		if world.cells.has(c):
			continue
		var rect := _world_rect(Rect2(Vector2(c),Vector2(1.,world.liquid.water[c])))
		draw_rect(rect,Map.Liquid.Catalog.TYPES[world.liquid.kinds[c]].color)
	# Keep editing possible even with no ambient light in the playable scene.
	if world.darkness>0:
		draw_rect(bounds,Color(.015,.022,.065,world.darkness*.006))
	if grid and scale_px>=7.:
		for x in range(left,right+1):
			draw_line(to_screen(Vector2(x,bottom)),to_screen(Vector2(x,world.CEILING)),Color("ffffff19"))
		for y in range(bottom,world.CEILING+1):
			draw_line(to_screen(Vector2(left,y)),to_screen(Vector2(right,y)),Color("ffffff19"))
	for c: Vector2i in protected:
		var rect := cell_rect(c)
		draw_rect(rect,Color("e8bb6530"))
		if scale_px>12.:
			draw_rect(rect,Color("ffd88b88"),false,1.)
	if world.practice_world:
		for y in range(-7,0):
			_draw_ladder(Vector2i(Map.SIDE_LADDER_X,y))
	for c: Vector2i in world.ladders:
		_draw_ladder(c)
	for c: Vector2i in world.silk_eggs:
		var egg := preload("res://arcade/concordia/egg.gd").new(c)
		draw_line(to_screen(egg.anchor),to_screen(egg.pos),Color("deceaf"),maxf(1.,scale_px*.03),true)
		preload("res://arcade/concordia/egg_art.gd").shell(self,egg,to_screen(egg.pos),scale_px)
	for area: Rect2i in world.webs.values():
		var net := preload("res://arcade/concordia/trap.gd").new(area)
		net.draw(self,to_screen(net.hub),scale_px,0.)
	for top: Vector2i in world.thermal_plates:
		var rect := cell_rect(top+Vector2i.UP)
		if not visible.intersects(rect):
			continue
		var phase: int = world.thermal_plates[top]
		var color: Color = PLATE_COLORS[phase]
		draw_rect(Rect2(rect.position,Vector2(scale_px,scale_px*.18)),color)
		if scale_px>=14.:
			var font_size := clampi(int(scale_px*.5),9,15)
			draw_rect(rect.grow(-scale_px*.18),Color("200e19db"))
			draw_string(ThemeDB.fallback_font,rect.position+Vector2(0,scale_px*.5+font_size*.36),"A" if phase==0 else "B",HORIZONTAL_ALIGNMENT_CENTER,scale_px,font_size,color)
	if show_objects:
		for p: Vector2 in world.site.diamonds:
			_gem(p,"blue")
		for gem in world.site.colored_diamonds:
			_gem(gem.p,gem.kind)
		for p in world.fissure_positions:
			_fissure(p)
		for item in world.site.nests:
			if item.get("respawn",true):
				_fissure(item.hole)
			_enemy(item.p,item.kind)
		if world.practice_world:
			_enemy(Map.PRACTICE_BLOB,"red")
		for cell: Vector2i in world.sticker_packs:
			var center := Vector2(cell)+Vector2(.5,.5)
			var n: int = world.sticker_packs[cell]
			_icon(center,"sticker_pack_"+str(n),scale_px*.96)
			if scale_px>=17.:
				var at := to_screen(center)+Vector2.ONE*scale_px*.23
				draw_circle(at,8.,Color("10182f"))
				draw_string(ThemeDB.fallback_font,at+Vector2(-7,4),str(n),HORIZONTAL_ALIGNMENT_CENTER,14,12,Color.WHITE)
		for kind in world.gadget_positions:
			_icon(world.gadget_positions[kind],Belt.pickup_icon(kind),scale_px*.83)
		if detail and scale_px>=18.:
			_icon(world.site.heart,"arcade_heart",scale_px*.68)
		else:
			_marker(world.site.heart,Color("ff87aa"),"diamond")
		for pool: Rect2 in world.gas_zones:
			draw_rect(_world_rect(pool),Color("c176dc30"))
		for fall: Rect2 in world.falls:
			draw_rect(_world_rect(fall),Color("70b9ee55"))
		for at: Vector2 in world.wetland:
			var kind: String = world.wetland[at]
			if kind==Flora.DRIP:
				_icon(at+Vector2(0,.5),kind,scale_px*.92)
			else:
				_flora(at,kind,Color.WHITE,world.plant_scales.get(at,1.))
		_hazards()
		for at: Vector2 in world.marsh_grass:
			_flora(at,Visuals.GRASS)
		for c: Vector2i in world.buds:
			_icon(Vector2(c)+Vector2(.5,.5),Visuals.BUD,maxf(10.,scale_px*3.2))
		for c: Vector2i in world.crystals:
			_icon(Vector2(c)+Vector2(.5,.45),world.crystals[c],maxf(10.,scale_px*.92))
		for species in world.creature_positions:
			var at: Vector2 = world.creature_positions[species]
			if detail and scale_px>=18.:
				_icon(at,"pet:"+species,scale_px*.9)
			else:
				_marker(at,Color("8ce19b"),"circle")
	# Permanent landing platform is visible even at overview zoom.
	var ship := to_screen(Vector2(Map.SHAFT,1.4))
	draw_circle(ship,maxf(4.,scale_px*1.35),Color("ecb35a"))
	draw_circle(ship,maxf(2.,scale_px*.72),Color("25384d"))
	var font := ThemeDB.fallback_font
	draw_string(font,ship+Vector2(8,-maxf(8.,scale_px*1.3)),"Nave",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("fbe5b6"))
	for x in range(left,right+1,5 if world.practice_world else 10):
		var p := to_screen(Vector2(x,0))
		draw_string(font,p+Vector2(3,-5),str(x),HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("a0b7ce"))
	for y in range(bottom,0,2 if world.practice_world else 5):
		var p := to_screen(Vector2(left,y))
		draw_string(font,p+Vector2(4,-3),str(y),HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("b1c6db"))
	draw_rect(bounds,Color("658299"),false,1.)
	if world.planet=="Duna":
		var preview: bool = sand_brush and not world.sand_jets.has(hover) and hover.x!=-999 and not pan_mode and not space_held and not panning
		if show_objects or sand_tools_active:
			for anchor in world.sand_jets:
				if anchor!=sand_selected:
					_sand_path(anchor,world.sand_jets[anchor],false)
			if world.sand_jets.has(sand_selected):
				_sand_path(sand_selected,world.sand_jets[sand_selected],true)
		if preview:
			_sand_path(hover,sand_preview,true)
		if worm_selected.is_finite():
			var origin := to_screen(worm_selected-Vector2(0,.5))
			var metres: int = world.worm_hearing.get(worm_selected,Hazard.Worm.HEARING)
			draw_arc(origin,metres*scale_px,0.,TAU,160,Color("ffbf64bc"),2.,true)
			draw_arc(origin,scale_px*.54,0.,TAU,36,Color("ffbf64"),2.,true)
	if hover.x!=-999 and not pan_mode and not space_held and not panning:
		var welder := brush_icon.trim_prefix("hazard:")
		if welder in Hazard.Welder.TYPES:
			_rail(Vector2(hover)+Vector2(.5,1.),welder,true)
			return
		for c in liquid_preview:
			var amount:=1. if preview_fill and c.y<hover.y else preview_volume
			draw_rect(_world_rect(Rect2(Vector2(c),Vector2(1.,amount))),Color(liquid_tint,.46))
		if hover_point.is_finite() and (flora_eraser or brush_icon==Visuals.GRASS or brush_icon in Wetland.species(world)):
			var base := Wetland.root(hover,hover_point)
			if flora_eraser:
				var target := Wetland.nearest(world.marsh_grass if grass_eraser else world.wetland,base)
				if target.is_finite():
					if not grass_eraser and world.planet=="Vulcania":
						_flora(target,world.wetland[target],Color(1.,.34,.26,.88),world.plant_scales.get(target,1.))
					draw_circle(to_screen(target),6.,Color("ff745c"),false,2.,true)
					return
			else:
				var valid := Wetland.supported(world,hover,brush_icon)
				if valid:
					_flora(base,brush_icon,Color(1.,1.,1.,.72),plant_factor)
				draw_circle(to_screen(base),3.,Color("6fe9ff") if valid else Color("ff745c"))
				return
		var rect := cell_rect(hover-Vector2i(brush_radius,0)).grow(0.)
		rect = Rect2(rect.position-Vector2(0,brush_radius*scale_px),Vector2.ONE*scale_px*(2*brush_radius+1))
		if steel_brush:
			rect.size.x *= Map.STEEL_WIDTH[steel_brush]
			if brush_radius==0:
				_steel(rect,steel_brush,.68)
		draw_rect(rect,Color("6fe9ff"),false,2.)
		if welder!=Hazard.Spore.NAME and not brush_icon.is_empty() and hover_point.is_finite() and scale_px>=15.:
			var blob_brush := brush_icon.begins_with("enemy:")
			var centered := brush_icon =="ombra_crystal" or blob_brush or (gem_brush and (snap_gems or Input.is_key_pressed(KEY_SHIFT)))
			var point := Vector2(hover)+Vector2(.5,.5) if centered else hover_point
			var diameter := clampf(scale_px*1.40,14.,230.) if blob_brush else minf(scale_px*.8,70.)
			if brush_icon=="hazard:"+Hazard.BAT:
				_colony(Vector2(hover)+Vector2(.5,1.),bat_count,Color.WHITE*.75)
			else:
				_icon(point,brush_icon,diameter,Color(brush_tint,.6))

func _fissure(p: Vector2) -> void:
	if detail and scale_px>=18.:
		_icon(p,"blob_fissure",clampf(scale_px*1.15,14.,190.))
	else:
		_marker(p,Color("ffbe75"),"circle")

func _enemy(p: Vector2, kind: String) -> void:
	p = Vector2(p.floor())+Vector2(.5,.5)
	if not detail or scale_px<18.:
		_marker(p,Blobs.COLORS.get(kind,Color("f97487")),"circle")
		return
	var diameter := clampf(scale_px*1.40,14.,230.)
	_icon(p,"enemy:"+kind,diameter)

func _draw_ladder(c: Vector2i) -> void:
	var r := cell_rect(c)
	var a := r.position+Vector2(r.size.x*.25,0)
	var b := r.position+Vector2(r.size.x*.75,0)
	var tint := Color("f6c563")
	draw_line(a,a+Vector2(0,r.size.y),tint,maxf(1.,scale_px*.085))
	draw_line(b,b+Vector2(0,r.size.y),tint,maxf(1.,scale_px*.085))
	for i in 3:
		var y := (i+.5)*r.size.y/3.
		draw_line(a+Vector2(0,y),b+Vector2(0,y),tint,maxf(1.,scale_px*.07))
